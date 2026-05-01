# USB & Touchscreen Investigation (SM-T380)

## Overview
This document tracks the investigation into the USB (Peripheral/Gadget) and Touchscreen (`stmfts`) subsystems on the Samsung Galaxy Tab A 8.0 (2017) running mainline Linux (postmarketOS).

## USB Subsystem (2026-02-26)

### Current Status
- **Resolved**: Functional USB Peripheral/Gadget link. SSH established at `172.16.42.1`.
- **Strategy**: 
    - Forced `dr_mode = "peripheral"` to bypass the missing Type-C CC controller (S2MM005).
    - Hard-enabled physical routing via fixed regulators:
        - `pericom_en`: GPIO 131 (Active LOW) - Type-C Mux routing.
        - `usb_hub_en`: GPIO 100 (Active HIGH) - USB Hub power.
    - Set PHY regulators `pm8937_l7` (1.8V) and `l13` (3.075V) to `always-on`.

### Configuration Details
- **Controller**: `ci_hdrc_msm` (ChipIdea).
- **UDC**: `ci_hdrc.0`.
- **Function**: `ncm.usb0` (configured via PMOS `deviceinfo`).
- **Pinctrl**: Standard `usb_hs_default`.

## Touchscreen Subsystem (stmfts)

### Current Status
- **I2C Timeout**: The `stmfts` driver probes but fails to communicate (`-110`).
- **Configuration (Verified Rev02)**:
    - **Bus**: `blsp1_i2c3` (0x78b7000), mapped as `i2c-2` in sysfs.
    - **Regulators**:
        - `tsp_io`: GPIO 91 (1.8V).
        - `tsp_avdd`: GPIO 92 (3.0V).
    - **Interrupt**: GPIO 65.
    - **Touch ID**: GPIO 24, 43.
- **Hypothesis (2026-02-26)**:
    - Potential conflict with `blsp1_spi3` (same physical address `78b7000`). Explicitly disabled in DTS.
    - Missing pinctrl on regulator GPIOs (91, 92) preventing proper output driving. Added `tsp_vregs_default`.


### Action Plan
1.  **Fix USB First**: A working USB network (SSH) is required to debug the touchscreen driver interactively (dmesg, i2c-tools).
2.  **Regulator Verification**: Once RPM is working (via USB fix), verify `l6` and `l10` voltages and states.
