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


## USB Host (OTG) Investigation (May 2026)

### Current Status
- **Goal**: Enable USB Host mode (OTG) for peripherals (mice, keyboards, etc.).
- **Progress**: Verified that the SM5703 MFD can be manually triggered to provide 5V boost via I2C, but no physical voltage is reaching the OTG cable/mouse. The MUIC (SM5703 variant) is now initialized with periodic ADC scanning and unmasked interrupts, but ADC still reports `0x1f`.
- **Revision Note**: The device is confirmed to be **Rev05**.

### Key Findings
1.  **MUIC (SM5703/SM5502) ADC Anomaly**:
    - The MUIC at 0x25 on Bus 2 (kernel `i2c-2`) was reporting `0x1f` (Floating).
    - **Driver Update**: Added `sm5703_data` to `extcon-sm5502.c` with vendor-aligned init:
        - Unmasked Attach/Detach/OVP events (`INTMASK1 = 0xDC`).
        - Unmasked all INT2 events (`INTMASK2 = 0x00`).
        - Enabled Periodic ADC scan (`MANUAL_SW2 = 0x02`).
    - **Result**: Even after rebuild, ADC remains `0x1f` with a mouse connected. This suggests the MUIC is physically "blind" to the ID pin or the S2MM005 CCIC is handling the role detection.

2.  **S2MM005 CCIC (Type-C Controller)**:
    - Vendor Rev05 DTS reveals an **S2MM005** CCIC at address `0x33` on I2C Bus 4.
    - This chip likely handles Type-C CC detection and role switching, potentially bypassing or gatekeeping the MUIC's ID detection.
    - **Mainline Status**: Currently bypassed/disabled in our DTS. Role switching is forced via MUIC/extcon software handoff.

3.  **MFD (SM5703) Regulator/OTG Control**:
    - The MFD at 0x49 on Bus 4 (kernel `i2c-4`) controls the 5V boost.
    - **VBUS_BOOST**: Manual injection of `0x0C = 0x07` (OTG) and `0x19 = 0x0A` (5V Boost) does not light up the OTG cable.
    - **Switching Logic**: Vendor uses `muic,sm570x_switch_gpio = <&tlmm 40 0>;` (GPIO 40). Toggling this might be required to bridge the boost to VBUS.

4.  **USB Controller (ChipIdea)**:
    - `OTGSC` register reads `0x09343120`.
    - **ID Bit (Bit 8)**: `1` (B-device), confirming the controller is still in Peripheral mode.

### Action Plan
1.  **GPIO 40 Audit**: Manually toggle GPIO 40 via sysfs to see if it enables VBUS power.
2.  **S2MM005 Research**: Investigate if the S2MM005 needs to be initialized or if it's holding the CC pins in a state that prevents OTG detection.
3.  **Manual Extcon Override**: Force the `extcon` state to `USB-HOST=1` in software and see if the controller switches to host mode, then check if it enables the `sm5703_vbus` regulator automatically.
4.  **Physical VBUS Check**: Use a multimeter (if possible) or check the `STATUS5` (0x6B) register on the MFD for `VBUSOK`.
