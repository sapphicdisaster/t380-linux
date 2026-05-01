# Shim Bootloader Replication Instructions (SM-T380 Breakthrough)

This document outlines the steps to replicate the successful SBOOT bypass using the "Shim" chainloading method.

## 1. Prerequisites
- `lk2nd` source code with the Shim Logic patch applied to `lk2nd/boot/boot.c`.
- `dtbTool` (LineageOS variant).
- `mkbootimg` (from the lk2nd repository).
- The 5 "Golden" legacy DTBs from Phase 14.

## 2. Build Stage 2 (The Payload)
This is the full bootloader that contains the custom monolithic DTB for hardware initialization.
```bash
make lk2nd-msm8952-t380 LK2ND_BUNDLE_DTB=msm8952/msm8917-samsung-gta2swifi.dtb TOOLCHAIN_PREFIX=arm-none-eabi-
cp build-lk2nd-msm8952-t380/lk.bin-dtb lk2nd-stage2.bin
```

## 3. Build Stage 1 (The Shim)
This is the minimal bootloader that satisfies SBOOT verification and jumps to Stage 2.
```bash
# Clean previous build
rm -rf build-lk2nd-msm8952-t380/
make lk2nd-msm8952-t380 TOOLCHAIN_PREFIX=arm-none-eabi-
cp build-lk2nd-msm8952-t380/lk.bin lk2nd-stage1.bin
```

## 4. Create the QCDT Multi-DTB Image
SBOOT requires a valid DTB table. Pack all legacy DTBs into a QCDT image.
```bash
./dtbtool -o dt.img -s 2048 path/to/legacy_dtbs/
```

## 5. Final Assembly
Combine everything into the final `boot.img` using the precise offsets required by the T380 platform.
```bash
./mkbootimg \
  --kernel lk2nd-stage1.bin \
  --ramdisk lk2nd-stage2.bin \
  --qcdt dt.img \
  --cmdline "console=ttyMSM0,115200,n8" \
  --base 0x80000000 \
  --pagesize 2048 \
  --kernel_offset 0x00008000 \
  --ramdisk_offset 0x02000000 \
  --tags_offset 0x01e00000 \
  -o shim-boot-multi.img
```

## 6. Flashing
```bash
heimdall flash --BOOT shim-boot-multi.img
```

## Technical Logic
- **SBOOT Verification:** SBOOT sees the `QCDT` table and the `qcom,board-id` matches, so it allows the boot.
- **Stage 1 Execution:** Starts at `0x80008000`. It detects the ramdisk (Stage 2) at `0x82000000` via the `/chosen` node entries populated by SBOOT.
- **Handoff:** Stage 1 performs a `boot_linux` jump to `0x82000000`.
- **Stage 2 Execution:** Starts with its own bundled Monolithic DTB, bypassing the broken stock DTB passed by Stage 1.

## Version History
- **v78 (2026-02-19):** Updated Stage 2 DTS with 768x1280 geometry and page-aligned splash reserved regions to fix kernel handover Error 7. Added `framebuffer0` node.
- **See also:** [LK2ND_BUILD_INSTRUCTIONS.md](LK2ND_BUILD_INSTRUCTIONS.md) for full v78 build steps.
