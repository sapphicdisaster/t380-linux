# PostmarketOS Mainline Port for Samsung Galaxy Tab A 8.0 (2017) - SM-T380

This repository documents the comprehensive journey of porting PostmarketOS (mainline) to the Samsung Galaxy Tab A 8.0 2017 (gta2swifi/apq8017).

## 1. Introduction
The Samsung SM-T380 is based on the Qualcomm MSM8917 (Snapdragon 425) platform. This port aims to replace the legacy Samsung/Android kernel with a close-to-mainline Linux kernel, utilizing the `lk2nd` bootloader shim to bridge the gap between Samsung's proprietary boot flow and standard Linux booting.

## 2. Stock Analysis & Bootloader Unlocking
Before any porting could begin, we had to understand the device's original state.
- **Decompilation**: We extracted and decompiled the stock boot image and Device Tree Blob (DTB) to understand the partition layout, memory map, and regulator configuration.
- **Unlocking**: The bootloader was unlocked using standard Samsung methods (OEM Unlock in Developer Options + Download Mode trigger).
- **TWRP**: We installed TWRP to gain shell access and explore the partition structure in a live environment, verifying partition labels like `system`, `userdata`, and `boot`.

## 3. Hardware Discovery & SBOOT Challenges
Using TWRP and decompiled assets, we mapped the hardware:
- **Partitions**: Identified critical partitions via `/dev/block/by-name/`.
- **SBOOT Strictness**: Samsung's Secure Bootloader (SBOOT) performs rigorous checks on the DTB. If the DTB doesn't match the expected hardware revision or "Magic Bits," it fails with `Can't get fdt`. Our custom monolithic DTB, while necessary for mainline support, initially failed these early checks.

## 4. The "Shim" Bootloader Breakthrough (lk2nd)
To bypass SBOOT's restrictions, we implemented a two-stage "Shim" boot process:
- **Stage 1 (Minimal lk2nd)**: This minimal binary satisfies SBOOT by using a **Multi-DTB QCDT Image** containing original stock firmware DTBs. SBOOT sees the valid "Golden" signatures and allows the boot.
- **Stage 2 (Full lk2nd Payload)**: Stage 1 detects a "ramdisk" (which is actually the full `lk2nd` binary) and immediately jumps to it. This second stage uses our **Custom Monolithic DTB** (bundled via `LK2ND_BUNDLE_DTB`), gaining full hardware access (eMMC, SD card) while bypassing SBOOT's verification.
- **Result**: We now have a standard Fastboot interface provided by `lk2nd` that can boot mainline Linux kernels.

## 5. Device Tree (DTS) Re-Engineering
The most complex phase involved creating a mainline-compatible Device Tree:
- **Conversion**: Manually converted the monolithic vendor DTS into a structured, mainline-style DTS (`gta2swifi_pmos.dts`).
- **Reserved Memory**: Extracted exact regions from stock (`splash_region` @ `0xa8000000`, `modem_region` @ `0x86800000`) to ensure parity.
- **SPMI Regulators**: Injected the full stock `qcom,rpm-smd` block to enable critical rails like `l10` (PLL) which were previously disabled.
- **VSP Fix**: Corrected the VSP regulator for the display, changing the GPIO from 87 to 94 to match hardware reality.
- **Memory Map Safety**: Relocated Ramoops to `0xaf980000` after discovering that the stock `0x86000000` region is TrustZone-protected and triggers immediate reboots.

## 6. PostmarketOS Build System (pmbootstrap)
Integration into the `pmbootstrap` ecosystem involved:
- **Device Package**: `device-samsung-gta2swifi` with `deviceinfo` configuring flash offsets (Base `0x80000000`), `earlycon=simplefb`, and the `extlinux` boot method.
- **Kernel Package**: `linux-postmarketos-qcom-msm8917` (v6.4-rc4 mainline fork).
- **Troubleshooting**: Resolved significant hurdles with Alpine `APKBUILD` syntax and kernel subpackage naming conventions that were causing `pmbootstrap init` to fail.

## 7. Flashing & Partitioning Strategy
Due to the device's quirks and SBOOT size restrictions:
- **Boot Partition**: Houses the `lk2nd` shim image.
- **Userdata Partition**: Houses the full PostmarketOS rootfs image. 
- **The userdata Decision**: We flash the full rootfs to `userdata` to provide ample space and avoid the complexities of Samsung's native `system` partition limits. `lk2nd` is configured to find the kernel and initramfs here via `extlinux.conf`.

## 8. Debugging & Memory Forensics (Ramoops)
Retrieving logs from a device with no display required deep forensics:
- **Ramoops Recovery**: Using `fastboot oem ramoops raw` and `get_staged`, we capture `dmesg` from the safe `0xaf980000` region.
- **Current Blockers**:
    - **Pinctrl**: Early logs showed `invalid function sdc1 in map table`, preventing eMMC/SD initialization.
    - **Display**: `simple-framebuffer` initially failed to acquire memory because it was conflicting with other reserved regions.

## 9. Current Status & Next Steps
**Focus: Strengthening Display & Initramfs**
- **Custom Panel Driver**: Built a custom `panel-samsung-s6d7aa0x11.c` driver and updated the DTS compatible string to `samsung,s6d7aa0x11-tv080wxm`.
- **DTS Optimization**: Enabled `mdp`, `mdss_dsi0_phy`, and `mdss_dsi0` nodes, resolving label mismatch errors (`&dsi0`) between local trees and the build environment.
- **Goal**: Successfully reach the PostmarketOS initramfs shell and initialize the display to show the boot splash.

---
*For detailed technical resolutions, see [troubleshooting.md](troubleshooting.md).*