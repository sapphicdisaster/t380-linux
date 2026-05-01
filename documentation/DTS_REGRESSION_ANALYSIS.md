# DTS Regression Analysis — Display Blackscreen Isolation

## Context
Following the addition of WCNSS (WiFi) nodes and related infrastructure (RPM regulators, SMSM, etc.), the device now boots to a black screen (SimpleFB) even when WCNSS is disabled in the kernel config. Build #93 confirms that disabling the driver is insufficient; the DTS itself contains the regression.

**Root Cause Note**: The regression occurred while focusing intensively on WCNSS porting. Accidental pinctrl and regulator redefinitions were introduced, which became difficult to isolate because WCNSS itself was causing task starvation (see `dog.c`), blocking the UI from initializing and preventing real-time troubleshooting of the display state.

## Comparison Baseline
- **Success Baseline**: `gta2swifi_pmos_manual_centered_success.dts`
- **Regression State**: `dts_examination_wcnss.dts` (Snapshot of Build #93 state)

## Diagnostic Strategy
We will revert changes in discrete blocks to identify the conflict.

### Step 1: Board ID & Reserved Memory
- [x] Revert Board ID to include all observed variants (`0x01` through `0x05`). Note: Primarily for manual boot select (future implementation).
- [x] Revert `reserved-memory` nodes (consolidated `other_ext_region`). Note: Investigated as a "grey area" potential conflict.

### Step 2: WCNSS Peripheral Infrastructure
- [x] Remove `&wcnss`, `&wcnss_ctrl`, and `smsm_manual`.
- [x] Revert `&apcs`, `&rpm`, and `&tcsr_mutex` redefinitions.
- [x] Sanitize `rpm_requests` (removed `always-on`/`boot-on` flags and `l3` rail).

### Step 3: Pinctrl & Reset Logic
- [x] Revert `&tlmm` block to the "Success" state.
- [x] Grouped `gpio64` and `gpio65` back into `tsp_int_default`.
- [x] Set `bias-pull-up` for touch pins.
- [x] Removed `tsp_id_default` and `tsp_vreg_*` pinctrl nodes.
- [x] Restored full `sdc2_default` pin definitions.
- [x] Updated `stmfts` touchscreen node (interrupt type and pinctrl).

### Step 4: Reserved Memory Parity
- [x] Remove `/delete-node/` block from top of DTS.
- [x] Revert `reserved-memory` to exact success baseline (contiguous `other_ext_region@86100000`).
- [x] Remove `protected@80000000`.
- [x] Strip explicit labels (`mpss_mem:`, etc.) from reserved nodes.
- [x] Remove `ramoops` from DTS for total parity.

## Findings Log
| Patch Step | Change Summary | Result | Notes |
|---|---|---|---|
| Initial | Build #93 (All WCNSS nodes present) | **Black Screen** | dmesg shows SimpleFB initialized but no output. |
| Step 1 | Board ID (01-05) & Consolidated Memory | **Black Screen** | Broadened Board ID compatibility; Memory split reverted as a "grey area" precaution. |
| Step 2 | Total WCNSS Removal & Regulator Sanitization | **Black Screen** | Stripped all WiFi infra and aggressive power flags. |
| Step 3 | Pinctrl Sanitization | **Black Screen** | Reverted TLMM to success baseline; grouping touch pins and fixing SD card pinctrl. |
| Step 3 (Retry) | SMSM Label Restoration | **Black Screen** | Restored `smsm_manual` to provide labels for SoC dtsi phandles while keeping WCNSS functionally disabled. |
| Step 3 (Retry 2) | DTS Syntax Ordering Fix | **Black Screen** | Reordered DTS to ensure properties precede subnodes (moved `smsm_manual` after root properties). |
| Step 4 | Reserved Memory Parity | **Black Screen** | Reverted memory map to exact baseline. Resulted in `OVERLAP DETECTED` in dmesg (other_ext vs smem) and Venus firmware failure due to missing labels. |
| Step 5 | Memory Map Refinement | **VALIDATED** | Re-applied hole-out logic and restored driver labels. Implemented `validate_dts.sh`. |
| Step 6 | Total DTS Revert (Success Baseline) | **CRASH** | Restored `centered_success.dts`. Device crashed completely. |
| Step 7 | Memory Sanitization & Recovery Boot | **STABLE** | Used `fastboot oem debug writel` to clear RAM. System reached systemd, but display remained black. |
| Step 8 | Aligned Display Restoration | **SUCCESS** | Moved `framebuffer0` to root `/`, re-added `memory-region` link. Console restored. |
| Step 9 | WCNSS Cleanup & Service Debug | **STABLE** | Definitive WCNSS deactivation. Kernel stable, but services (USB/UI) failed. |
| Step 10 | Surgical Service Restoration | **STABLE** | Restored Pericom/Hub regulators. Kernel stable, but services still failed. |
| Step 11 | SoC IPC Restoration (Before WCNSS) | **SUCCESS (Baseline Restore)** | **Root Cause**: Reverted incorrect `msm8917.dtsi` changes. Restored `gta2swifi_pmos_manual.dts` from `centered_success` baseline. Manually disabled `mdss`, `mdss_dsi0`, and `mdss_dsi0_phy` to ensure `simpledrm` handover works for X11. Re-added Step 10 peripheral fixes (USB Hub/Pericom GPIOs, L5-L15 always-on, stmfts 1600x2560). |
| Step 12 | Baseline Archive | **SUCCESS** | Archived functional artifacts (boot.img, rootfs, DTS) in `archives/step13_baseline/`. Display is working (console/X11), but USB networking is missing. |
| Summary | Current State | **DRM FIXED / USB DOWN** | Display restored. USB network interface is missing on host. Moving to USB peripheral debugging. |

## Recovery Plan: Display Restoration
To resolve the black screen and instability, we will implement the following:

1.  **Kernel Config (The Missing Link)**:
    -   Re-enable `CONFIG_FB_SIMPLE=y`.
    -   Verify `CONFIG_SYSFB_SIMPLEFB=y`.
    -   This allows `simplefb` to function while `simpledrm` is blacklisted.

2.  **DTS Stability Nodes**:
    -   **Protected RAM**: Restore `protected@80000000` (`no-map`, size `0x1000`). This protects the first page of RAM from TZ watchdog bites during early boot handover.
    -   **Samsung SMEM**: Restore `sec_smem` in `&soc` (`compatible = "samsung,sec-smem"`). 

3.  **Memory Map Sanitization**:
    -   **Hole-Out**: Ensure `other_ext_region` does not overlap `smem@86300000`. 
    -   **Mappable Splash**: Ensure `splash_region` is `no-map` (as per baseline success).

4.  **Display Handover Audit**:
    -   Remove `memory-region = <&splash_region>` from `framebuffer0` node to let the driver rely on the `reg` property, avoiding `memremap` mixed-range warnings observed in history.
