# lk2nd Rebuild & Debug Documentation - Samsung SM-T380 (gta2swifi)

## Overview
This document tracks the customizations made to `lk2nd` (Stage 2) to enable reliable autonomous booting and hardware initialization for the Samsung Galaxy Tab A 8.0 (2017) **Rev05** hardware.

---

## 1. lk2nd Customizations (The "Mainline Force" Patch)

### Command Line Sanitization
**File:** `lk2nd-t380/lk2nd/device/device.c`
**Change:** Modified `lk2nd_device_update_cmdline` to ignore the stock SBOOT command line when a mainline kernel is detected (absence of `BOOT_ANDROID` or `BOOT_LK2ND` flags).
**Reason:** SBOOT passes "pollution" (e.g., `sec_log`, `vmalloc=340M`) that causes mainline kernels to freeze during the `fastboot continue` handover.

### Hardware Revision Alignment
**File:** `lk2nd-t380/lk2nd/device/dts/msm8952/msm8917-samsung-gta2swifi.dts`
**Change:** Updated `qcom,board-id` to `<0x08 0x05>` (Rev05).
**Reason:** Device hardware reports as Rev05. Matching this ID ensures `lk2nd` correctly selects our mainline-compatible DTB instead of falling back to the stock Samsung one.

### Nested GPT Support
**File:** `lk2nd-t380/lk2nd/hw/bdev/wrapper.c`
**Change:** Hardcoded scanning for a nested GPT inside the `userdata` partition (index 47). Added a "boot" label for the `pmOS_boot` slice at sector 2048.
**Reason:** Allows `lk2nd` to find and boot from the postmarketOS installation inside the `userdata` partition.

---

## 2. Working Debug Boot Command

When booting manually via `fastboot boot`, the following command ensures stability and provides maximum logging:

```bash
fastboot boot images/boot.img --cmdline "console=ttyMSM0,115200n8 console=tty0 earlycon=simplefb pmos_nosplash clk_ignore_unused pd_ignore_unused initcall_blacklist=msm_drm_register dr_mode=peripheral"
```

### Key Flags Explained:
- `earlycon=simplefb`: Provides kernel logs even before the main display driver initializes.
- `clk_ignore_unused` / `pd_ignore_unused`: **CRITICAL**. Prevents the kernel from turning off clocks/power domains that it doesn't yet have drivers for, which otherwise causes a black screen during boot.
- `initcall_blacklist=msm_drm_register`: Used to prevent the DRM driver from taking over while we debug the framebuffer/panel.
- `dr_mode=peripheral`: Forces USB into gadget mode for SSH access.

---

## 3. Debug Observations & Discoveries

### Handover Freeze
- **Observation:** `fastboot continue` would freeze immediately after the "Rowing" or "lk2nd" screen.
- **Root Cause:** SBOOT command line pollution and a `board-id` mismatch (Rev02 vs Rev05) caused `lk2nd` to pass an incompatible vendor DTB to the kernel.

### Touchscreen Physical Mapping
- **Hardware Revision:** Rev05.
- **Bus Correction:** The `stmfts` touchscreen is physically wired to **I2C3** (`78b7000`, GPIO 10/11), not I2C2 as previously assumed. 
- **Status:** `lk2nd` now initializes I2C3 in the Stage 2 DTB to ensure the bus is active for the kernel.

### Framebuffer Alignment
- **Address:** `0xa80006a8` (SimpleFB).
- **Format:** `g8b8r8` (BGR).
- **Status:** Working and stable across `lk2nd` and Mainline.

---

## 4. Rebuild Procedure

To apply changes and flash the shim:
1.  Update `lk2nd-t380/lk2nd/device/dts/msm8952/msm8917-samsung-gta2swifi.dts`.
2.  Run the build:
    ```bash
    cd lk2nd-t380 && make lk2nd-msm8952-t380 LK2ND_BUNDLE_DTB=msm8917-samsung-gta2swifi.dtb TOOLCHAIN_PREFIX=arm-none-eabi-
    ```
3. Assemble the shim (packs lk2nd as kernel + pmos boot.img as ramdisk):
   ```bash
   python3 ./lk2nd-t380/lk2nd/scripts/mkbootimg \
     --kernel lk2nd-t380/build-lk2nd-msm8952-t380/lk.bin-dtb \
     --ramdisk images/boot.img \
     --qcdt dt.img \
     --cmdline "console=ttyMSM0,115200n8 console=tty0 earlycon=simplefb pmos_nosplash clk_ignore_unused pd_ignore_unused dr_mode=peripheral" \
     --base 0x80000000 \
     --pagesize 2048 \
     --kernel_offset 0x00008000 \
     --ramdisk_offset 0x02000000 \
     --tags_offset 0x01e00000 \
     -o shim-pmos-boot.img
   ```
4. Flash via Heimdall (Download Mode):
   ```bash
   heimdall flash --BOOT shim-pmos-boot.img
   ```
