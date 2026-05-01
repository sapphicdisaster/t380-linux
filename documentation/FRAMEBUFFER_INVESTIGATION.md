# Framebuffer Investigation - Samsung SM-T380 (gta2swifi)

## Source of Truth (Canonical Files)
- **Active DTS**: `linux-msm89x7/arch/arm64/boot/dts/qcom/apq8017-samsung-gta2swifi-rev02.dts`
- **Canonical DTB**: `qcom/apq8017-samsung-gta2swifi-rev02.dtb`
- **Note**: Redundant non-rev02 files have been removed from source and Makefile to ensure consistency.

## Configuration History & Results

| Date | Stride | Format | Address | Result |
|---|---|---|---|---|
| Feb 5 | 2880 | g8b8r8 (4cc=0) | a8001000 | **Freeze**: simpledrm EINVAL (-22) due to lack of FourCC. |
| Feb 6 | 2880 | g8b8r8 | a8001000 | **Banded overlaying**: Multiple Green Tuxes. |
| Feb 6 | 3840 | g8b8r8x8 | a8001000 | **Greyscale**: 4-8x bands, likely channel mismatch. |
| Feb 6 | 3200 | g8b8r8x8 | a8001000 | **Greyscale**: 4-8x bands, right resolution. |
| Feb 6 | 2400 | g8b8r8 | a8001000 | **Clean Image**: 20% Shift Right, Wrapping, Yellow-Green Tux. |
| Feb 6 | 2400 | r8g8b8 | a8000000 | **Offset Right**: Cyan Tux (Wrong Colors). |
| Feb 7 | 2560 | g8b8r8 | a8000000 | **Diagonal lines**: TV Static (Phase mismatch). |
| Feb 7 | 2400 | g8b8r8 | a80001e0 | **Enforced Offset (+480b)**: ~50% Right Shift (Split). |
| Feb 7 | 2400 | g8b8r8 | a7fffe20 | **Three Tuxes**: Alignment/Danger Zone Error. |
| Feb 7 | 2400 | g8b8r8 | a7fffec0 | **Freeze/Reboot**: simplefb failed to reserve memory (-12). |
| Feb 7 | 2880 | g8b8r8 | a8000000 | **Ten Tuxes**: Very Banded. |
| Feb 7 | 2400 | g8b8r8 | a8000780 | **Wraparound (+1920b)**: Almost perfect, 5 chars wrap on left. |
| Feb 7 | 2400 | g8b8r8 | a8000800 | **Misaligned (+2048b)**: **Blue Tux**, 7.1 chars wrap. |
| Feb 7 | 2400 | g8b8r8 | a80006c0 | **Aligned (+1728b)**: **Centered**, ~1 char wrap on LEFT. Colors correct. |
| Feb 8 | 2400 | g8b8r8 | a8000600 | **Overshoot (+1536b)**: ~2.1 chars wrap on RIGHT. Buffyboard offset ignored. |
| Feb 8 | 2400 | g8b8r8 | a8000660 | **Under-correction (+1632b)**: ~30px wrap on RIGHT. OSK failed (error 7). |
| Feb 8 | 2400 | g8b8r8 | a80006a8 | **SUCCESS (+1704b)**: **Perfectly centered console.** Colors correct. |
| Feb 14 | 2400 | g8b8r8 | a80006a8 | **FIXED**: Reverted format to g8b8r8. Centered & correct colors. |
| Feb 14 | 2400 | r8b8g8 | a80006a8 | **Testing**: Swapping Green and Red channels per user request. |
| Feb 16 | 2400 | g8b8r8 | a80006a8 | **v64**: GBR success. Handover OK. Colors still shifted. |
| Feb 16 | 2400 | r8b8g8 | a80006a8 | **v67**: Still shifted. OSK Error 7 persists with 768px. |

### The 32bpp / Error 7 Hypothesis (Feb 17, 2026)
- **Problem**: `tfb_acquire_fb()` returns Error 7 (`EINVAL`) despite correct `768x1280` geometry.
- **Hypothesis**: `tfblib` (used by `unl0kr`) may have a hard requirement for 32bpp (XRGB8888). Since the kernel is currently configured for 24bpp (`g8r8b8`), the `FBIOPUT_VSCREENINFO` ioctl fails when `unl0kr` tries to enforce 32bpp.
- **Planned Test (v70)**: 
    - Change `framebuffer0` format to `a8r8g8b8` (32bpp).
    - Update `stride` to `3072` (768 * 4).
    - **Note**: This will likely cause visual "shredding" or color distortion because the underlying hardware/lk2nd buffer is still 24bpp (stride 2400), but it will verify if bit-depth is the cause of Error 7.

| Feb 17 | 3072 | a8r8g8b8 | a80006a8 | **v70**: **FREEZE** in lk2nd before kernel start. |
| Feb 17 | 2400 | g8r8b8 | a80006a8 | **v71**: **FREEZE** in lk2nd. Confirmed `no-map` is mandatory for boot. |
| Feb 17 | 2400 | g8r8b8 | a80006a8 | **v72**: Booted! `simpledrm` failed to acquire memory (overlap with splash_region). |
| Feb 17 | 2400 | g8r8b8 | splash_region | **v73**: Switching to `memory-region = <&splash_region>` to resolve `simpledrm` probe failure. |
| Feb 17 | 2400 | b8g8r8 | splash_region | **v75**: `simpledrm` handover progressed! But **30% right shift** because `memory-region` started at `0xa8000000`. |
| Feb 17 | 2400 | g8b8r8 | splash_region (split) | **v76**: **FREEZE** in lk2nd. Refined split in v77. |
| Feb 18 | 2400 | g8b8r8 | splash_region (split) | **v77**: **FAILED**. `memremap attempted on mixed range` @ 0xa80006a8. |

### The Splash Region Split (Feb 17, 2026)
- **Problem**: `simpledrm` ignores the `reg` property when `memory-region` is present, mapping the entire region from its start. This caused a 30% shift (the 1704 byte offset).
- **Solution**: Split the reserved memory node.
    - `splash_reserved`: `0xa8000000` (Size `0x6a8`). Marked `no-map` to satisfy bootloader/TZ constraints.
    - `splash_region`: `0xa80006a8` (Size `0x3ff958`). Mappable by kernel drivers.
- **Goal**: Align the 0-offset of the `simple-framebuffer` driver with the actual start of pixel data in hardware.
- **Update (Feb 18)**: `v77` failed because `0xa80006a8` is not page-aligned and sits next to `no-map`. The kernel refuses to remap "mixed ranges" (different attributes on the same page boundary).
- **Strategy (v78)**: Expand `splash_reserved` to cover the entire first page (`0x1000` bytes) to satisfy alignment constraints.

## Final Verified Configuration (Mainline Linux)
- **Base Address**: `0xa80006a8`
- **Stride**: `2400`
- **Width**: `768` (Safer Range)
- **Height**: `1280`
- **Format**: `g8r8b8` (BRG Testing)

## Investigation Log

### The tfb "Error 7" Discovery
- **Evidence**: Ramoops revealed `tfb_acquire_fb() failed with error code: 7`.
- **Update (Feb 16)**: Moving to **768px** width did NOT resolve Error 7.
- **Hypothesis**: Bit-depth mismatch. `tfblib` may be requesting 32bpp (XRGB8888) while kernel is in 24bpp (RGB888).

### MSM DRM Mainline Errors
- **INTF0_UNDER_RUN**: IRQ `04000000` indicates MDP is underflowing.
- **Mapping Error**: `fb0: sys_imageblit: framebuffer is not in virtual address space`.
- **Cause**: Potential IOMMU mapping failure or `reserved-memory` node missing `iommu-addresses` or proper mapping flags.

### Centering the Console
- **Refinement**: 1728 bytes was 8px (1 char) too far Left. 1632 bytes was 30px too far Right.
- **Correction**: 1728 - 24 bytes (8px) = **1704 bytes**.
- **Alignment**: 1704 is divisible by 3 (568), so colors will remain correct.

## Current Strategy (Active)
- **Format**: `g8b8r8`.
- **Stride**: `2400`.
- **Address**: `0xa80006a8` (Offset 1704).
- **OSK Fix**: Using "Safer Range" `--geometry=768x1280@128,0` in pmaport source templates.
### Buffyboard/Unl0kr Investigation
- **Observation**: The `--geometry` flag in `init_functions.sh` was ignored in the previous build.
- **Action**: Patched BOTH `buffyboard` and `unl0kr` in the **pmaport source templates** (`pmbootstrap_work/pmaports/...`).
    - `pmbootstrap_work/pmaports/main/postmarketos-initramfs/init_functions.sh`: Added `--geometry=800x1280@160,0` to `buffyboard`.
    - `pmbootstrap_work/pmaports/main/unl0kr/unlock.sh`: Added `--geometry=800x1280@160,0` to `unl0kr`.
- **Theory**: This will force the build process to include the offset in the final initramfs.

## Current Strategy (Active)
- **Format**: `g8b8r8`.
- **Stride**: `2400`.
- **Address**: `0xa8000660` (Offset 1632).
- **OSK Fix**: Hardware-level 160px offset enforced in pmaport source.

### 2026-02-14: Color Regression and Persistent tfb Failures
- **Color Regression**: The latest image shows a **Cyan Tux Beak**, indicating that the format may have switched back to `r8g8b8` (or similar) from the successful `g8b8r8`, or some other color-swapping logic was reverted.
- **tfb Failure**: `tfb_acquire_fb()` continues to fail with error code 7 in initramfs. 
- **Regulator Shutdown**: Log shows `eldo2` (VSP) being disabled during boot, which might affect display stability after initial kernel splash.