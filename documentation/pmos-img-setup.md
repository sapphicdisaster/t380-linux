# PostmarketOS Shim Image Assembly Instructions

This document details the steps to create a "shimmed" boot image (`shim-boot-pmos.img`) that chains `lk2nd` (Stage 1) to a standard PostmarketOS boot image (Stage 2).

## 1. Prerequisites

Ensure you have the following components available:

*   **Stage 2 Bootloader (`lk2nd-stage2.bin`):** Obtain this by copying the full lk2nd binary with bundled DTB:
    ```bash
    cp lk2nd-stage1/build-lk2nd-msm8952-t380/lk.bin-dtb lk2nd-stage2.bin
    ```
*   **Stage 2 Payload (`postmarket-images/boot.img`):** The target PostmarketOS boot image you wish to load.
*   **QCDT Image (`shim_workspace/dt.img`):** The packed legacy device tree image required for SBOOT verification.
*   **mkbootimg:** The tool to pack the image (found in `lk2nd-stage1/lk2nd/scripts/mkbootimg`).

## 2. Assembly Command

Run the following command from the project root to assemble the image. This uses the specific offsets required for the Samsung SM-T380 platform.

```bash
python3 ./lk2nd-stage1/lk2nd/scripts/mkbootimg \
  --kernel lk2nd-stage2.bin \
  --ramdisk postmarket-images/boot.img \
  --qcdt shim_workspace/dt.img \
  --cmdline "console=ttyMSM0,115200,n8" \
  --base 0x80000000 \
  --pagesize 2048 \
  --kernel_offset 0x00008000 \
  --ramdisk_offset 0x02000000 \
  --tags_offset 0x01e00000 \
  -o shim-boot-pmos-v2.img
```

## 3. Flashing

To flash the resulting image to the device:

```bash
heimdall flash --BOOT shim-boot-pmos-v2.img
```

