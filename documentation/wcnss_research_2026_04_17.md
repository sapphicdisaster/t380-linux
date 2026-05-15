# WCNSS Research — 2026-04-17

## Summary of Findings

This session focused on Build #88 through Build #91 of the WCNSS WiFi port for the Samsung SM-T380 (MSM8917). We resolved the initial clock acquisition failure but encountered a persistent hang in the cold boot sequence.

### 1. Clock & SSBI (Build #88, #89)
- **Problem**: Build #88 failed because the `&wcnss` node in `gta2swifi_pmos_manual.dts` lacked the `xo` clock binding for `RPM_SMD_BB_CLK1`.
- **Fix**: Added `RPM_SMD_BB_CLK1` to the DTS.
- **Result**: `BB_CLK1` is now successfully acquired and enabled transiently during `configure_iris`.
- **Finding**: The SSBI bus is functional. It returns chip ID `0x0400` (WCN3660B) consistently. Although documentation suggested `0x5111` (WCN3620), the `0x0400` response is consistent and valid for the Pronto V3 path on this SoC variant.

### 2. Chip ID Acceptance (Build #90)
- **Problem**: The driver treated `0x0400` as "unexpected," potentially causing a state mismatch.
- **Fix**: Updated `qcom_wcnss.c` to recognize `WCNSS_IRIS_WCN3660B (0x0400)` as valid.
- **Result**: Initialization proceeds to the SMD handshake and NV delivery phase.

### 3. NV Download & Cal Handshake (Build #91)
- **Problem**: The cold boot sequence hangs for 30s after NV delivery without sending `UPLOAD_CAL_REQ`.
- **Forensics**: Inspection of the stock firmware binary (`wcnss.b06`) strings revealed:
  - `WCNSSCTRL_ProcessNVDownloadReq: Apps can receive CalData %d`
  - `WCNSSCTRL_ProcessNVDownloadReq: Apps can not receive CalData %d`
- **Discovery**: Comparing with `djb77` (`wcnss_wlan.c`), the stock driver sets the `CAN_RECEIVE_CALDATA` flag (`0x8000`) on **every** fragment of the NV download. Our mainline driver only set it on the *last* fragment.
- **Fix**: Updated `wcnss_ctrl.c` to apply `0x8000` to all fragments.
- **Result**: Handshake still hangs. The firmware accepts the NV (status=2) and VBATT indication but fails to initiate the calibration upload.

### 4. Firmware & Configuration Audit
- **Source**: Firmware is loaded from the `apnhlos` partition (mounted via `msm-firmware-loader` to `/run/msm-firmware-loader/target`).
- **INI Mismatch**: The stock `WCNSS_qcom_cfg.ini` is significantly more complex than our bridge config. Key differences include:
  - `gApKeepAlivePeriod=10` (vs 20)
  - `gNeighborScanChannelMinTime=80` (vs 20)
  - `gNeighborScanChannelMaxTime=90` (vs 30)
  - `gVhtChannelWidth=2` (missing in custom)
  - `gEnableModulatedDTIM=3` (vs 2)
- **Missing Bits**:
  - `NVBIN_DLND_BIT` (`BIT(25)`) in the PMU `spare_out` register. Mainline sets it, but we should verify the address is correct for MSM8917.
  - `WCNSS_PM_CONFIG_REQ` (0x0b): `djb77` sends this if `qcom,wcnss-pm` is in DTS. It is missing from both stock and custom DTS, but the firmware contains a handler for it.

### 5. Confirmed Major Regression: Display & Touch
- **Status**: **CRITICAL**. Display and Touchscreen (STMFTS) are no longer functional, even with WCNSS theoretically disabled.
- **Display Symptom**: Black screen immediately after earlycon (simplefb) handover. DRM/DSI driver is silent or failing to acquire clocks (`pclk`, `byte`).
- **Touch Symptom**: `STMFTS: Mailbox Reset failed: -6` (ENXIO). I2C communication or power-up failure.
- **Finding**: Build #93 failed to disable WCNSS in the kernel binary, but confirmed that the regression exists alongside the WCNSS initialization.

## Hypotheses for Regression

1.  **Regulator Overlap**: WCNSS uses `vddpx-supply = <&pm8937_l5>`. Looking at the DTS, `l5` is a 1.8V regulator. If WCNSS driver (even if failing) is misconfiguring `l5`, it could starve other 1.8V components (like DSI or I2C/Touch).
2.  **Clock Conflict**: Adding `RPM_SMD_BB_CLK1` to `&wcnss` might have side effects on the RPM clock hierarchy that affect the DSI PHY's ability to generate `pclk` and `byte` clocks.
3.  **Pinctrl/GPIO Conflict**: The `wcnss` active pins might overlap with DSI or I2C GPIOs.

