# lk2nd Shim Boot Explainer (SM-T380)

This document explains the breakthrough "Shim" method used to bypass the strict SBOOT (Secure Bootloader) verification on the Samsung Galaxy Tab A 8.0 2017.

## The Challenge: SBOOT Strictness
Samsung's SBOOT on this device performs a rigorous check on the Device Tree Blob (DTB) before executing the kernel. If the DTB doesn't match the expected hardware revision or structure (Magic Bits), it fails with `Can't get fdt`. Our custom monolithic DTB, while better for hardware support, does not satisfy these early SBOOT checks.

## The Solution: Two-Stage "Shim" Boot
We split the bootloader into two distinct stages packed into a single `boot.img`.

### Stage 1: The Shim (Minimal lk2nd)
- **Purpose**: Satisfy SBOOT and hand off control.
- **DTB**: Uses a **Multi-DTB QCDT Image** containing the original stock firmware DTBs. SBOOT sees the valid "Golden" signature and rev-matching IDs and allows the boot.
- **Logic**: A "Shim Logic" patch in `lk2nd/boot/boot.c` detects the presence of a ramdisk (which is actually Stage 2) and immediately jumps to it, skipping its own storage initialization to avoid hangs.

### Stage 2: The Payload (Full lk2nd)
- **Purpose**: Initialize hardware correctly and boot the OS.
- **DTB**: Bundled inside the binary (`LK2ND_BUNDLE_DTB`). It contains our **Custom Monolithic DTB** with the RPM regulator fixes.
- **Execution**: Since it is launched by Stage 1 (not SBOOT), it bypasses SBOOT's DTB verification and uses its own bundled DTB to gain full hardware access (eMMC, SD card).

## Image Structure
The resulting `boot.img` is composed as follows:
1. **Header**: Offsets calibrated for MSM8917 (Base `0x80000000`).
2. **Kernel (Stage 1)**: The minimal shim code.
3. **Ramdisk (Stage 2)**: The full `lk2nd` binary (Stage 2 is treated as the ramdisk of Stage 1).
4. **DTB**: The QCDT multi-DTB table (Appended via `mkbootimg --qcdt`).

## Current Status
Passing SBOOT is confirmed. Control is successfully reaching Stage 2. The next hurdle is ensuring Stage 2 initializes the eMMC and SD card correctly using the RPM regulators defined in the monolithic DTS without triggering SPMI traps.
