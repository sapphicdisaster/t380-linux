# Ramoops Analysis - v107 (2026-02-24)

## Overview
This log represents a boot where the RPM/SMD communication was partially restored, allowing the USB controller and regulators to probe, but with persistent warnings and clock sync issues.

## Critical Errors & Warnings

### 1. RPM/SMD Mailbox Parse Errors
Despite reverting the DTS to stock-like configuration, the driver still reports an inability to parse `mboxes`.
```text
[    1.833105]  remoteproc:smd-edge: mbox_request_channel: can't parse "mboxes" property
[    1.840347] qcom-smsm smsm: mbox_request_channel: can't parse "mboxes" property
```
*   **Significance**: These appear to be non-fatal fallbacks to `qcom,ipc`, but indicate that the upstream driver is checking for a newer binding that we aren't providing.

### 2. Clock Controller Sync State Pending
The `gcc-msm8917` controller is unable to complete `sync_state()`.
```text
[   13.704643] gcc-msm8917 1800000.clock-controller: sync_state() pending due to e3000.rng
[   13.715405] gcc-msm8917 1800000.clock-controller: sync_state() pending due to 1a00000.display-subsystem
[   13.740970] gcc-msm8917 1800000.clock-controller: sync_state() pending due to 1d00000.venus
```
*   **Significance**: `sync_state` stays pending until all consumers of the clock controller have probed.
    *   `e3000.rng`: Likely the random number generator.
    *   `1a00000.display-subsystem`: MDSS/DSI.
    *   `1d00000.venus`: Video hardware.
*   **Impact**: If clocks don't sync, the kernel might keep boot-clocks on or fail to gate unused ones, potentially causing power/stability issues later.

### 3. Touchscreen (stmfts) Probe Failure
```text
[   17.788361] WARNING: CPU: 1 PID: 50 at drivers/regulator/core.c:2450 _regulator_put+0x4c/0x54
...
[   17.789525] stmfts 1-0049: probe with driver stmfts failed with error -110
```
*   **Significance**: Error `-110` is `ETIMEDOUT`.
*   **Analysis**: The regulator warning during probe suggests the driver is trying to free regulators that weren't correctly set up or were already put. The timeout indicates the chip isn't responding on the I2C bus. This is likely due to the `eldo2` (vsp) or `tsp_io`/`tsp_avdd` regulators not providing power, even if the kernel thinks they are "on".

### 4. Video Subsystem (Venus) Failure
```text
[   14.876063] qcom-venus 1d00000.venus: failed to lookup reserved memory-region
[   14.891356] qcom-venus 1d00000.venus: fail to load video firmware
[   14.914443] qcom-venus 1d00000.venus: probe with driver qcom-venus failed with error -22
```
*   **Significance**: Venus is failing because it can't find its memory or firmware. This explains why it's blocking the clock sync.

## USB Status
*   **Probe**: `ci_hdrc_msm_probe: success` at `[1.948087]`.
*   **Gadget**: `Setting up USB gadget through configfs` at `[3.449788]`.
*   **Result**: Gadget starts, but no physical "Link Up" is seen by the host.

## Hypotheses
1.  **VBUS Detection**: The USB controller thinks there is no cable connected because it's not receiving a VBUS notification (requires `extcon` or forced role).
2.  **Clock Stability**: The pending `sync_state` for the display/venus might be leaving the global clock controller in an inconsistent state that affects the USB PHY clocks.
