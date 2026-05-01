# Status: Bootloop Debugging & DTB Cleanup

## Current Situation
*   **Kernel:** `linux-postmarketos-qcom-msm89x7` (Mainline-based).
*   **DTB:** Custom `gta2swifi_pmos.dts` (Clean Source).
    *   **Structure:** Root nodes fixed (not nested in soc).
    *   **Parity:** Reserved memory and RPM regulators extracted from Stock Rev02/LK2nd tags.
    *   **VSP:** Using `msmgpio87_vreg` (GPIO 87) matching Stock Rev02.
*   **Boot Behavior:** Device enters bootloop. `ramoops` empty.
*   **Next Step:** Build kernel with new Clean DTB, Flash, and Test.

## Parity Report
*   **Reserved Memory:**
    *   Stock Rev02 and LK2nd Detected tags show consistent regions.
    *   `splash_region` at `0xa8000000` (size `0x300000`).
    *   `modem_region` at `0x86800000` (size `0x5a00000`) with `no-map`.
    *   PMOS DTS updated to match these exactly.
*   **Board ID:**
    *   Hardware is Rev02 (per Stock DTB analysis).
    *   `lk2nd` detects Rev00 (`0x08 0x00`).
    *   PMOS DTS uses `<0x08 0x00>` to ensure `lk2nd` selects it.
*   **SPMI Regulators:**
    *   Stock Rev02 `qcom,rpm-smd` block extracted and injected into PMOS DTS.
    *   Should fix any power collapse issues.

## SPMI Report
*   Previous `fastboot oem debug spmi-regulators` showed `l10` (PLL) disabled.
*   New DTB includes full stock regulator config, which should enable necessary rails.

## Planned Actions
1.  **Build Kernel:** User running `pmbootstrap build`.
2.  **Flash:**
    *   `pmbootstrap export` -> `boot.img` (or split).
    *   Extract `system` (boot) partition.
    *   Inject `extlinux.conf` (if needed, or rely on `lk2nd` scanning? We are using `extlinux.conf`).
    *   Flash `system` and `userdata`.
3.  **Verify:**
    *   Check for `simplefb` text.
    *   Check `ramoops` (if crash persists).

## Current Progress (Feb 27, 2026)
- **USB Peripheral Link**: **SUCCESS**. SSH access established at `172.16.42.1`.
- **Display**: OSK is visible, though initramfs reports `tfb_acquire_fb()` EINVAL.
- **RPM/SMD**: Fixed `mboxes` property; communication stable.
- **Touchscreen**: `stmfts` identified but failing to probe due to missing power (`tsp_avdd`).
- **Build**: Current blocker is a duplicate label error in DTS after a clean environment setup.

## Next Steps
1.  Fix duplicate labels (`wcnss_mem`, `venus_mem`) in `gta2swifi_pmos_manual.dts`.
2.  Rebuild kernel and verify `stmfts` probe with new `tsp_avdd` regulator.
3.  Investigate display stride/format to resolve `tfb_acquire_fb()` error.

