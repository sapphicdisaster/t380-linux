# WCNSS Restoration & Wireless Capability Plan

## Background & Motivation
The recent "Great Shield" memory layout fix successfully stabilized the kernel and restored Qualcomm IPC functionality via `smem`. With the system load normalized, we can now safely resume efforts to enable wireless capabilities (Wi-Fi and Bluetooth) via the WCNSS subsystem (WCN3660B). 

**Historical Context:**
- **Previous Progress**: You successfully enabled WCNSS at the DTS level, achieving proper memory mapping (`wcnss_fw_region`) and clock allocation (`RPM_SMD_BB_CLK1`).
- **OS-Level Failure**: The OS-level bring-up failed. The driver experienced severe watchdog bites (`dog.c:1684:Watchdog detects task starvation`) and a 30-second timeout deadlock.
- **Root Cause**: The mainline driver's probe sequence (`of_platform_populate`) waited for `CBC_COMPLETE_IND`, while the firmware waited for `wcn36xx` to open the `WLAN_CTRL` rpmsg channel. Additionally, WCNSS enablement introduced severe regressions in Display and Touch stability, likely due to shared power rails.

## Scope & Impact
This plan outlines a cautious, step-by-step approach to re-integrating the WCNSS driver, ensuring that we do not regress on the newly achieved system stability. 

## Proposed Solution
1. **Regulator & Clock Audit**: We suspect the previous Display/Touch regression was caused by WCNSS misconfiguring a shared regulator (e.g., `l5`, a 1.8V supply) or disrupting the RPM clock hierarchy (`RPM_SMD_BB_CLK1` / `rf_clk`). We will cross-reference the known-good `djb77` vendor dump for exact voltage thresholds and clock assignments (checking if `rf_clk1` is used instead of `rf_clk2`).
2. **Firmware Handshake Fix**: The WCNSS driver hangs waiting for `UPLOAD_CAL_REQ`. Previous research identified that `CAN_RECEIVE_CALDATA` (`0x8000`) might need to be set differently or that `NVBIN_DLND_BIT` in the PMU `spare_out` register is missing. We will implement these fixes in the `qcom_wcnss_ctrl.c` mainline driver.
3. **Iterative Enablement**: We will re-enable the `&wcnss` node in the DTS, initially without the Wi-Fi/Bluetooth sub-nodes, to isolate PIL (Peripheral Image Loader) and SMD handshake stability before bringing up the actual network interfaces.

## Implementation Steps
### Phase 1: Baseline Stability Verification
- Confirm the Load Average remains < 1.0 and IPC is fully functional.

### Phase 2: Baseline Git Repository Establishment
- Create a new subfolder (e.g., `t380-linux`).
- Consolidate the active DTS (`gta2swifi_pmos_manual.dts`), `pmbootstrap.cfg`, custom scripts, documentation, and tooling (`dtsanalysis`).
- Initialize a git repository (`git init`) with the user's authorship.
- Push the baseline repository to `192.168.31.252:3000` as a new `t380-linux` repo to secure our known-good state before introducing WCNSS changes.

### Phase 3: `djb77` Vendor Comparison [DONE]
- Audit complete. Identified S2/L3 voltage mismatch and L5 sharing conflict.
- Verified mailbox bit 17 for WCNSS against upstream `msm8916.dtsi`.

### Phase 4: Driver Patching & Infrastructure [DONE]
- Modified `gta2swifi_pmos_manual.dts` with APCS mailbox and smd-edge nodes.
- Enabled `CONFIG_QCOM_WCNSS_PIL`, `CONFIG_QCOM_WCNSS_CTRL`, and `CONFIG_WCN36XX` in kernel config.
- Added Wi-Fi/Bluetooth userland dependencies and auto-load modules.

### Phase 5: Phased DTS Re-enablement [IN PROGRESS]
- Re-enable the core `&wcnss` node in `gta2swifi_pmos_manual.dts`.
- Rebuild kernel and device packages.
- Flash and verify that Display, Touch, and Load Average remain stable.
- Monitor `dmesg` for PIL handshake.

### Phase 6: Wireless Bring-up
- If Phase 5 is successful, enable the Wi-Fi (`qcom,wcnss-wlan`) and Bluetooth (`qcom,wcnss-bt`) sub-nodes.
- Verify network interfaces (`wlan0`) and Bluetooth attachment.

## Verification & Testing
- Monitor `dmesg` for `qcom-wcnss-pil` and `qcom_wcnss_ctrl` initialization logs.
- Verify that Display and Touch (STMFTS) remain fully functional.
- Test Wi-Fi scanning (`iw dev wlan0 scan`).