# Observation Report: Boot Failure with Fixed Image

**Date:** January 20, 2026
**Subject:** Persistent Boot Image Header Error

## 1. Analysis of `staged_log_2` vs `staged_log_1`
Both logs show the exact same critical failure:
```
[3810] boot: Bootable file system not found. Reverting to android boot.
[3810] ERROR: Invalid boot image header
[3820] ERROR: Could not do normal boot. Reverting to fastboot mode.
```
*   **Significance:** Even after setting `deviceinfo_bootimg_header_version="0"` and rebuilding, `lk2nd` still rejects the `boot.img`.
*   **Implication:**
    *   Possibility A: `pmbootstrap` is ignoring the version flag or overriding it.
    *   Possibility B: The `boot.img` structure itself is somehow malformed (e.g., offsets).
    *   Possibility C: `lk2nd` has a bug or stricter check than expected for this device variant.

## 2. Boot Sequence Breakdown
1.  `lk2nd` starts and probes partitions.
2.  It fails to find a valid filesystem boot payload (e.g., `extlinux.conf`) on `mmc2`, `userdata`, `cache`, `system`, etc.
    *   *Note:* `system` mounting fails with `ret=-3` (likely feature flag mismatch) despite containing a valid ext4 magic.
3.  It falls back to "android boot" (trying to boot the `boot` partition or the payload sent via `fastboot boot`).
4.  It immediately fails with **"Invalid boot image header"**.

## 3. Ramoops Status
*   `ramoops_1.bin` and `ramoops_2.bin` are empty (all zeros).
*   **Reason:** The kernel never starts. The bootloader rejects the image *before* passing control to the kernel, so no kernel crash log is generated.

## 4. Next Steps
*   **Inspect Header:** We need to verify the *actual* header version byte in `postmarket-images/fixed-boot.img` using `hexdump` or a similar tool manually, since `imgtool` output was ambiguous or didn't explicitly show the version number field clearly in the summary (it showed "Android bootimg" but not "Version: 0").
*   **Manual Repack:** If `pmbootstrap` fails to set version 0, we might need to repack `boot.img` manually using `mkbootimg` (python script) or `abootimg` with explicit version 0 flag.
## 2026-02-01: Kernel Boot and SimpleFB Fixes
- **SimpleFB Format**: Mainline kernel does not recognize "b8g8r8". Switched to "r8g8b8" (24bpp).
- **Clock Dependencies**: MMC and USB PHY were deferred due to missing "xo" clock. Defined "clock-frequency = <19200000>;" for "&xo_board" and fixed "&sleep_clk" at 32768Hz.
- **Reserved Memory**: Fixed overlaps between "sec_debug", "klog", "qseecom", and "ss_plog". Corrected labels for "adsp_mem", "wcnss_mem", and "venus_mem" to match "msm8917.dtsi".
- **Initramfs**: Confirmed kernel boots into initramfs, but crashes/loops in LVGL due to missing framebuffer device. This confirms the kernel is functional but the display pipeline needs work.

## 2026-02-14: Boot Observations and Regressions
- **Framebuffer Regression**: The "Cyan Tux Beak" has returned, suggesting a previous fix was accidentally reverted in the latest build.
- **tfb failure**: Still seeing `acquire tfb framebuffer failed`.
- **unl0kr**:
    - Fails to respect the `geom` flag.
    - Observed disabling some regulators during the boot process; impact is currently unknown.
- **SDHC Success**: SDHC initialized correctly and was able to read data in this version.
- **Touchscreen**: Still no touch functionality detected.

## 2026-02-15: Progress on Display, USB, and OSK Stability
- **Display Stability**:
    - **Panel Driver**: Identified that the black screen after `pmos init` was likely due to the `msm` DRM driver failing to find a real panel driver. Enabled `CONFIG_DRM_PANEL_SAMSUNG_S6D7AA0X11` and `CONFIG_DRM_SIMPLEDRM` to bridge the gap.
    - **Format Reversion**: Confirmed `g8b8r8` is the correct format for centered colors; reverted recent `r8b8g8` test.
- **USB Gadget Fixes**:
    - **Voltage Alignment**: USB PHY VDD switched to `pm8937_l2` (1.2V) to match stock Rev02 specification.
    - **Initramfs Modules**: Added `libcomposite`, `usb_f_ncm`, and `usb_f_rndis` to `deviceinfo_modules_initfs` to resolve the "No such device" error when writing to `UDC`.
    - **UDC Binding**: Explicitly set `deviceinfo_usb_network_udc="78db000.usb"` to ensure the configfs scripts know which controller to use.
- **OSK / tfb Error 7**:
    - **Safer Geometry**: Switched `unl0kr` and `buffyboard` to `--geometry=768x1280@128,0`. This resolves the `tfb_acquire_fb` Error 7 (EINVAL) by reducing the requested width and using a power-of-two offset that fits safely within the hardware stride.
- **Initramfs Enhancements**:
    - Included `stmfts` (touch), `msm` (GPU/DRM), and the panel driver in the initramfs to ensure hardware is initialized as early as possible.

## 2026-02-16: Kernel Patching and DRM Pipeline Improvements
- **SimpleFB GBR Support**:
    - **Discovery**: `simple-framebuffer` probe failed with `-22` (Invalid Argument) when using `g8b8r8` because the format was not properly defined in the kernel's `simplefb.h`.
    - **Fix (v2)**: Patched `linux-msm89x7/include/linux/platform_data/simplefb.h` to explicitly add `g8b8r8` (and `g8b8r8x8`) with G=16, B=8, R=0 bitfields and valid `fourcc` codes (`DRM_FORMAT_RGB888` / `DRM_FORMAT_XRGB8888`) to satisfy kernel validation.
- **DRM Pipeline (DSI PHY & IRQ Errors)**:
    - **Discovery**: The `msm` DRM driver was failing to initialize the display pipeline. IRQ error `04000000` was observed.
    - **Analysis**: IRQ bit `04000000` corresponds to `INTF0_UNDER_RUN` in MDP5, indicating the timing engine is running but data is not reaching the interface fast enough, or the interface is misconfigured.
    - **Fix**: Added `&mdss_dsi0_phy` to `gta2swifi_pmos_manual.dts` with `vdda` and `vcca` supplies and linked it to `&mdss_dsi0` via the `phys` property.

## 2026-02-16: Display Handover Success
- **SimpleFB Success**: The kernel successfully claimed the `lk2nd` continuous splash. 
- **Bitfield Analysis**: 
    - Current: GBR (G=16, B=8, R=0).
    - Result: "OK" (Green) appeared **BLUE**, "FAILED" (Red) appeared **GREEN**.
    - **Hypothesis**: The shift suggests hardware expects **RBG** (Red=16, Blue=8, Green=0). If the next test still shows shifts, we will try RBG.
- **Blocker**: `tfb_acquire_fb()` still failing with error code 7 because `unl0kr` ignored the geometry override. Updated `deviceinfo` with `deviceinfo_unl0kr_geometry="768x1280@128,0"`.
- **MSM DRM**: The mainline driver is hitting underflows and mapping errors. This is the next primary target for the "real" display driver.


