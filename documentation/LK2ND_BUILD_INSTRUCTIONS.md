# lk2nd Shim Build Instructions (v78+)

This document details the process for building the two-stage `lk2nd` shim for the Samsung Galaxy Tab A 8.0 (SM-T380), incorporating recent improvements in display geometry and memory alignment.

## 1. Prerequisites
- **Toolchain:** `arm-none-eabi-gcc` (tested with 14.2.1).
- **Source Repositories:**
    - `lk2nd-stage1`: Minimal shim to bypass SBOOT.
    - `lk2nd-t380`: Full payload with hardware initialization.
- **Support Files:**
    - `golden-dt.img`: QCDT image containing legacy DTBs for SBOOT verification.
    - `mkbootimg`: Located in `lk2nd-t380/lk2nd/scripts/mkbootimg`.

## 2. DTS Configuration (Payload)
Before building Stage 2, ensure `lk2nd-t380/lk2nd/device/dts/msm8952/msm8917-samsung-gta2swifi.dts` is updated with:
- **Geometry:** `768x1280` (replacing 800x1280).
- **Splash Split:** `splash_reserved@a8000000` (0x1000, no-map) and `splash_region@a8001000` (0x3ff000).
- **Framebuffer:** Added `framebuffer0` node matching kernel parameters (stride 2304, format g8b8r8).

## 3. Build Stage 2 (The Payload)
This build bundles the custom DTB directly into the `lk2nd` binary.
```bash
cd lk2nd-t380
make lk2nd-msm8952-t380 
  LK2ND_BUNDLE_DTB=msm8917-samsung-gta2swifi.dtb 
  TOOLCHAIN_PREFIX=arm-none-eabi-
cp build-lk2nd-msm8952-t380/lk.bin-dtb ../lk2nd-stage2.bin
```

## 4. Prepare Stage 1 (The Shim)
Stage 1 is typically a clean build without a bundled DTB.
```bash
# Example if building from scratch:
# cd lk2nd-stage1 && make lk2nd-msm8952-t380 TOOLCHAIN_PREFIX=arm-none-eabi-
cp lk2nd-stage1/build-lk2nd-msm8952-t380/lk.bin lk2nd-stage1.bin
```

## 5. Final Assembly (v78)
The images must be combined using specific Samsung bootloader offsets.
```bash
./lk2nd-t380/lk2nd/scripts/mkbootimg 
  --kernel lk2nd-stage1.bin 
  --ramdisk lk2nd-stage2.bin 
  --qcdt golden-dt.img 
  --cmdline "console=ttyMSM0,115200,n8" 
  --base 0x80000000 
  --pagesize 2048 
  --kernel_offset 0x00008000 
  --ramdisk_offset 0x02000000 
  --tags_offset 0x01e00000 
  -o shim-boot-v78.img
```

## 6. Deployment
```bash
heimdall flash --BOOT shim-boot-v78.img
```
