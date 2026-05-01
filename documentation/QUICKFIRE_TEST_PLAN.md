# Quickfire Testing Plan - Samsung SM-T380 (gta2swifi)

## Objective
Restore the "Known Good" state where `earlycon=simplefb` is visible and the kernel boots past the initial bus hang, then iterate successively to enable `simpledrm` without regressions.

## Reference Documentation
- **[MEMORY_MAP.md](MEMORY_MAP.md)**: Details on the "Danger Zone" and Splash offsets.
- **[PINCTRL_INVESTIGATION.md](PINCTRL_INVESTIGATION.md)**: SDC pin functions and muxing.
- **[FRAMEBUFFER_INVESTIGATION.md](FRAMEBUFFER_INVESTIGATION.md)**: Stride, Format, and SimpleDRM handover history.
- **[RAMOOPS_LOG_ANALYSIS.md](RAMOOPS_LOG_ANALYSIS.md)**: Chronological failure/success states.

## The "Known Good" Baseline (Attempt 1)
To isolate the regression, we will revert to the exact memory/display state of **v74**, which was the last version where SimpleDRM successfully probed and the console was visible.

**Baseline Settings:**
- `framebuffer0`: Inside `chosen`.
- Geometry: `800x1280`, Stride `2400`, Format `r8g8b8`.
- Memory: Single `splash_region@a8000000` (Size `0x300000`) with `no-map`.
- **Note**: The user noted that "full no-map" previously worked for SimpleFB.

## Successive Iteration Plan
Once baseline is restored (Kernel console visible):
1. **vB1**: Introduce `iommu-addresses` to the `no-map` region.
2. **vB2**: Test 768x1280 geometry (Stride 2304) inside `no-map`.
3. **vB3**: Attempt "Split Horizon" again, but with 64KB alignment (0xa8010000) instead of 4KB to see if the IOMMU is more forgiving.

## Automation Script: `quick_rebuild.sh`
This script skips the time-consuming rootfs installation and OSK rebuilds, focusing only on syncing the DTS and exporting a new `boot.img`.

```bash
#!/bin/bash
set -e
# 1. Sync DTS
cp gta2swifi_pmos_manual.dts linux-msm89x7/arch/arm64/boot/dts/qcom/apq8017-samsung-gta2swifi-rev02.dts

# 2. Build Kernel
pmbootstrap build linux-postmarketos-qcom-msm8917 --force --src=linux-msm89x7

# 3. Export boot.img
pmbootstrap export images/
```

## Testing Workflow
1. Apply change to `gta2swifi_pmos_manual.dts`.
2. Run `./quick_rebuild.sh`.
3. `fastboot boot images/boot.img` (Skip flashing userdata unless initramfs changes).
4. Observe display / Pull Ramoops.
