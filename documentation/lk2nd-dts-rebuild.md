# lk2nd DTS Rebuild Task

## Objective
Rebuild the `lk2nd` bundled Device Tree Source (DTS) so it aligns with the **current working pmOS manual DTS at repo root** (`gta2swifi_pmos_manual.dts`) while retaining `lk2nd`-specific configurations required for bootloader use. The target direction is a new `lk2nd-mono` tree copied from the current `lk2nd-t380` working tree, followed by an upstream review against GitHub `lk2nd`, not more ad hoc edits inside the existing `lk2nd-t380` payload tree.

## Observations (Current State)
1.  **Source of Truth**: `rebuild_all.sh` copies `gta2swifi_pmos_manual.dts` from the repository root into the kernel tree before pmOS builds. That root file is the live hardware baseline.
2.  **No dtsanalysis Manual Copy**: `dtsanalysis/` does not currently contain `gta2swifi_pmos_manual.dts`, so we should avoid assuming that folder holds the latest working manual DTS.
3.  **Partial Stage 2 Editing**: The existing `lk2nd-t380/lk2nd/device/dts/msm8952/msm8917-samsung-gta2swifi.dts` contains partial exploratory cleanup and should not be treated as authoritative.
4.  **Legacy vs. Upstream Conflicts**: The eventual lk2nd DTS still needs a careful blend of mainline-derived hardware state and lk2nd-compatible legacy bootloader bindings.
    *   **USB**: pmOS uses `usb_hs_phy` / `dr_mode`, but lk2nd may still require legacy `qcom,hsusb-otg` for fastboot.
    *   **Includes**: pmOS gets SoC and PMIC structure from `msm8917.dtsi` / `pm8937.dtsi`; lk2nd needs a monolithic file with inline definitions plus lk2nd headers.
5.  **Known Divergence**: The current lk2nd DTS still has `qcom,board-id = <0x8 0x0>`, while the live pmOS DTS uses Rev05: `<0x08 0x05>`.
6.  **Storage Wrapper Requirement**: The final monolithic lk2nd must keep or improve the custom nested GPT support in `lk2nd/hw/bdev/wrapper.c`, because `boot` and `root` are leaf partitions inside the `userdata` eMMC partition.
7.  **SBOOT Approval Path Requirement**: The final design still needs the SBOOT-approved DT attachment path (Golden/QCDT) so boot verification succeeds before lk2nd switches to its own bundled DTS.

## Latest Findings (2026-03-12)
1.  **Live Baseline**: The working hardware state lives in repo-root `gta2swifi_pmos_manual.dts`, not in the older `gta2swifi_lk2nd_clean.dts` note alone.
2.  **Storage Nodes in Live DTS**:
    *   `sdhc_1` uses `vmmc-supply = <&pm8937_l8>;` and `vqmmc-supply = <&pm8937_l5>;`
    *   `sdhc_2` uses `cd-gpios = <&tlmm 67 1>;`, `vmmc-supply = <&pm8937_l11>;`, and `vqmmc-supply = <&pm8937_l12>;`
3.  **Regulators in Live DTS**:
    *   The working pmOS DTS defines regulator state under `&rpm_requests`.
    *   `pm8937_l6` and `pm8937_l10` are marked `regulator-always-on`.
    *   `lk2nd-t380/target/msm8952/init.c` already contains RPM-related regulator enabling and must be preserved/reviewed while porting the DTS.
4.  **Display / Memory**:
    *   The live DTS uses Rev05 board-id `<0x08 0x05>`.
    *   It carries the working `framebuffer0`, `splash_reserved`, and `splash_region` layout.
5.  **Tree Layout Direction**:
    *   The new monolithic work should happen in a fresh `lk2nd-mono` copy of `lk2nd-t380`.
6.  **Upstream Connectivity**:
    *   `lk2nd-t380` already has an `upstream` remote pointed at `https://github.com/msm8916-mainline/lk2nd`, so we can inspect upstream changes before modifying the new tree.
7.  **Memory Map Sync Requirement**:
    *   The approved DT path and the real lk2nd bundled DTS must match on critical memory-map and identity details.
    *   At minimum this includes `splash_reserved`, `splash_region`, framebuffer placement, board/revision identity, RPM phandle consistency, and the spliced SMEM / reserved-memory layout.

## Requirements for New DTS
The new DTS must be a **monolithic** file (since `lk2nd` lacks the pmOS include stack) that combines:
1.  **lk2nd Headers**: `#include <skeleton64.dtsi>` and `#include <lk2nd.dtsi>`.
2.  **Hardware Definitions**: From repo-root `gta2swifi_pmos_manual.dts`, specifically:
    *   **Clocks**: `xo_board` (19.2MHz) and `sleep_clk` (32kHz) as `fixed-clock`.
    *   **Memory Map**: `splash_region` at `0xa8001000` with `no-map`.
    *   **Framebuffer**: `framebuffer0` at `0xa80006a8` (simple-framebuffer) with correct stride/format.
    *   **SDHC**: `sdhc_1` and `sdhc_2` with correct regulators and `cd-gpios` for SD card.
    *   **Touchscreen**: `stmfts` on the corrected bus.
3.  **lk2nd Compatibility**:
    *   **USB**: Must likely keep `qcom,hsusb-otg` for `lk2nd` fastboot support.
    *   **Pinctrl**: Add `pinctrl` nodes for SDHC (`sdc1_default`, `sdc2_default`, `sdc2_cd_default`) if not implicitly handled by legacy initialization.
    *   **Storage Wrapper**: Must preserve or improve the nested GPT leaf-partition logic so `pmOS_boot` and `pmOS_root` remain bootable from `userdata`.
    *   **SBOOT Handoff Model**: Must remain attached to the approved Golden/QCDT DT path, then switch to the internal bundled DTS once SBOOT is satisfied.

## Plan
1.  **Create `lk2nd-mono`**:
    *   Copy the current `lk2nd-t380` working tree to `lk2nd-mono`.
    *   Treat `lk2nd-t380` as the reference tree and `lk2nd-mono` as the new monolithic working tree.
2.  **Review upstream before DTS surgery**:
    *   Inspect the configured GitHub `upstream` remote.
    *   Merge or selectively port useful upstream changes into `lk2nd-mono`.
    *   Resolve conflicts without losing device-specific work.
3.  **Preserve custom storage boot logic**:
    *   Carry forward the nested GPT support in `lk2nd/hw/bdev/wrapper.c`.
    *   Keep the logic that scans `userdata`, publishes `pmOS_boot` / `pmOS_root`, and marks those devices as leaf devices.
4.  **Preserve the SBOOT-approved DT path**:
    *   Keep the Golden/QCDT attachment that SBOOT approves.
    *   Ensure lk2nd switches to the real bundled DTS after verification passes.
5.  **Derive the new bundled DTS from the live manual DTS**:
    *   Start from repo-root `gta2swifi_pmos_manual.dts`.
    *   Convert/include whatever is needed so it becomes a valid monolithic lk2nd DTS.
6.  **Adapt for lk2nd compatibility**:
    *   Preserve lk2nd headers and inline SoC definitions.
    *   Keep or reintroduce legacy bootloader-specific USB/fastboot bindings as needed.
    *   Preserve current code-side RPM handling in `target/msm8952/init.c`.
    *   Keep the memory map synchronized with the approved DT path so SBOOT and handoff do not fail.
7.  **Integrate**:
    *   Replace the bundled DTS inside `lk2nd-mono` only.
8.  **Build**:
    *   Rebuild `lk2nd-mono` using the lk2nd build flow, not the pmOS `rebuild_all.sh` flow.
9.  **Test**:
    *   User performs manual rebuild/flash in a separate shell.
    *   Verify boot to lk2nd, storage init, and kernel handover.

## References
- `gta2swifi_pmos_manual.dts`: Current working pmOS hardware baseline used by `rebuild_all.sh`
- `rebuild_all.sh`: Proof of which DTS pmOS currently consumes
- `lk2nd-t380/lk2nd/device/dts/msm8952/msm8917-samsung-gta2swifi.dts`: Current partial lk2nd bundled DTS
- `lk2nd-t380/target/msm8952/init.c`: Existing RPM-related code-side handling
- `lk2nd-t380/lk2nd/hw/bdev/wrapper.c`: Nested GPT / leaf-partition support that must be preserved
