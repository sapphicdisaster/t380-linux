# Samsung SM-T380 (gta2swifi) Memory Map Analysis

Determined via `fastboot oem debug readl` probing on 2026-01-26.

## RAM Regions

| Start Address | End Address | Status | Notes |
|---------------|-------------|--------|-------|
| `0x80000000` | `0x859fffff` | **Accessible** | Block 1 (~90MB). Contains `sec_log` and `sec_dbg`. |
| `0x85a00000` | `0xaf97ffff` | **BLOCKED** | **Danger Zone.** Any read/write causes immediate reboot (TZ/Watchdog). |
| `0xaf980000` | `0xaf9fffff` | **Accessible** | Block 2 (512KB). contains `gsettings` / `polkit` remnants. |
| `0xafa00000` | `0xbfffffff` | **BLOCKED** | Further high memory inaccessible. |

## Specialized Regions (from `parsed-tags` / `lk2nd`)

- **`sec_dbg`**: `0x85000000` (Size: `0x1ff000`) - Accessible.
- **`sec_log`**: `0x85200000` (Size: `0x200000`) - Accessible.
- **`ss_plog`**: `0x85c00000` - **BLOCKED** (Inside Danger Zone).
- **`ramoops` (Stock)**: `0x86000000` - **BLOCKED** (Inside Danger Zone).
- **lk2nd** Detected Ramoops:
    - **Base**: `0xaf980000` (Accessible)
    - **Console**: `0xaf9c0000` (Accessible)
    - **Note**: Confirmed via `fastboot oem ramoops raw` + `get_staged` fetching data from `0xaf980000`.


## Continuous Splash / Framebuffer Regions

The bootloader (`lk2nd`) provides a continuous splash at `0xa8000000`. Probing has shown that the actual image data starts at an offset.

| Region Name | Start Address | Size | Mapping | Notes |
|-------------|---------------|------|---------|-------|
| `splash_reserved` | `0xa8000000` | `0x6a8` | `no-map` | **Critical.** Touching this early in boot causes lk2nd freeze. |
| `splash_region` | `0xa80006a8` | `0x3ff958` | Mappable | Contains the actual `simple-framebuffer` pixels. |

## Research: The "Mixed Range" remap failure (Feb 19, 2026)
- **Problem**: Splitting the region into `no-map` (header) and `mappable` (pixels) caused `memremap attempted on mixed range` warning and driver failure.
- **Watchdog Bite**: Mapping any part of the splash region (`0xa8000000-0xac000000`) as cached System RAM (linear mapping) causes an immediate bus hang or watchdog bite.
- **Handover Strategy (v84)**:
    - **Page 0 (0xa8000000-0xa8000fff)**: `no-map`. Shield for lk2nd header/sboot/watchdog combo.
    - **Page 1+ (0xa8001000-0xac000000)**: **Mappable** (no `no-map`). Used for `simple-framebuffer` and `simpledrm`.
    - **Result**: `earlycon=simplefb` should be stable. `simpledrm` should successfully `memremap` Page 1 without mixed-range errors because Page 1 is fully mappable and page-aligned.

## lk2nd Fastboot MMIO Probe Baseline (2026-03-13)

Captured from the known-good `shim-pmos-boot-new.img` fastboot shell using **single isolated** `fastboot oem debug readl` commands only.

| Address | Block | Result | Notes |
|---------|-------|--------|-------|
| `0x078b0000` | UART2 / BLSP1 UART1 | `0x00000000` | Safe baseline probe. |
| `0x078db000` | USB OTG | `0x0042fa05` | USB controller is readable in working lk2nd. |
| `0x07824900` | SDHC1 / eMMC | `0x00000020` | eMMC window readable. |
| `0x07864900` | SDHC2 / SD slot | **Immediate reboot** | Treat as unsafe/protected until proven otherwise. |
| `0x078b7000` | BLSP1 I2C3 | `0x00000000` | I2C window readable. |
| `0x01000000` | TLMM | `0x00000001` | GPIO/TLMM window readable. |
| `0x01800000` | GCC | `0x00000000` | Clock controller base readable. |
| `0x01a00000` | MDSS | `0x100f0000` | Display subsystem base readable. |
| `0x01a94000` | DSI controller | `0x10040002` | DSI controller readable. |
| `0x01a94400` | DSI PHY | `0x00000001` | DSI PHY readable. |
| `0x0200f000` | SPMI arbiter | `0x20010000` | Matches `oem log` `pmic_arb_ver`. |
| `0x0200f004` | SPMI arbiter + 0x4 | `0x00000002` | Stable adjacent read. |
| `0x0200f008` | SPMI arbiter + 0x8 | `0x00000001` | Stable adjacent read. |
| `0x004ab000` | PSHOLD / restart | `0x00000001` | Restart block readable. |
| `0x08600000` | IMEM base | `0xc1f8db40` | IMEM readable. |
| `0x0860065c` | IMEM restart reason | `0x00000000` | No reboot reason latched at capture time. |

### Practical takeaway

- The early windows most relevant to lk2nd bring-up (USB, TLMM, GCC, MDSS, DSI, SPMI, IMEM) are readable and stable in the known-good path.
- SDHC2 remains special-case dangerous and should not be used as a general "is MMIO alive?" probe.
- This makes the current `lk2nd-mono` failure look more like an early sequencing / device-init problem than a blanket MMIO accessibility problem.

## Conclusion for Ramoops
The current configuration using `0x85c00000` is located inside a TrustZone-protected or otherwise restricted memory region, explaining why no logs are captured and why the device might be rebooting if the kernel attempts to write there.

**Recommendation**: Move Ramoops to `0xaf980000` to align with the accessible memory region where `lk2nd` already expects to find logs.
