# USB Host (OTG) Implementation Plan - Samsung gta2swifi (T380)

## Overview
This document outlines the strategy for enabling USB Host (OTG) functionality on the Samsung Galaxy Tab A 8.0 (2017). The implementation involves driver modifications for the SM5703 MFD and Device Tree (DTS) updates to link the MUIC extcon and VBUS boost regulator.

## 1. Driver Modifications (linux-msm89x7)

### SM5703 Regulator (VBUS Boost)
The current `sm5703-regulator.c` driver lacks support for the 5V VBUS boost required for OTG.
- **Action**: Add a new regulator definition `VBUS` to `sm5703-regulator.c`.
- **Register Logic**:
    - **Enable**: Set `SM5703_OPERATION_MODE_USB_OTG_MODE` (0x07) in `SM5703_CNTL` (0x0C).
    - **Disable**: Set `SM5703_OPERATION_MODE_CHARGING_ON` (0x05) or `SUSPEND` (0x00) in `SM5703_CNTL`.
    - **Voltage**: Ensure `FLEDCNTL6` (0x19) is set to `SM5703_BSTOUT_5P0` (0x0A) for 5.0V output.
- **Implementation**: Since the `CNTL` register is shared with `USBLDO1/2`, the driver must use `regmap_update_bits` to handle the mode bits (0-2) without disturbing the LDO enable bits (6-7).

### Extcon SM5502
The `extcon-sm5502.c` driver already supports `siliconmitus,sm5703-muic`.
- **Verification**: Ensure it correctly handles `EXTCON_USB_HOST` events when a Grounded ID (or OTG cable) is detected. Based on Samsung source, the SM5703 ADC maps `0x00` (GND) to OTG.

## 2. Device Tree (DTS) Architecture

### USB Controller (`&usb`)
- **Mode**: Change `dr_mode = "peripheral";` to `dr_mode = "otg";`.
- **Extcon Linkage**: Add `extcon` property pointing to the MUIC.
    ```dts
    extcon = <&muic>, <&muic>; // Index 0: VBUS (Peripheral), Index 1: ID (Host)
    ```
    *Note: The ChipIdea core (ci_hdrc) requires separate indices for VBUS and ID. Since the SM5703 handles both, it is listed twice to register notifiers for both roles.*
- **VBUS Supply**: Add `vbus-supply` pointing to the new SM5703 VBUS regulator.
    ```dts
    vbus-supply = <&sm5703_vbus>;
    ```

### SM5703 MFD (`sm5703mfd@49`)
- **VBUS Regulator**: Add the `vbus` child node under `regulators`.
    ```dts
    sm5703_vbus: vbus {
        regulator-name = "VBUS_BOOST";
        regulator-min-microvolt = <5000000>;
        regulator-max-microvolt = <5000000>;
    };
    ```

## 3. Architectural Responses

### Type-C CC vs. Legacy ID
The SM5703 in the T380 handles role detection even in the presence of an S2MM005 CCIC. The existing `muic@25` node on Bus 8 is already verified to detect cable insertion. For OTG, it relies on the internal ADC/CC logic of the SM5703 to report a Host-mode event to the kernel via the standard `extcon-sm5502` driver.

### Extcon Consumer Linkage
In the `linux-msm89x7` kernel (ChipIdea MSM), the `extcon` and `vbus-supply` properties are parsed by the **controller node** (`ci_hdrc_msm`), not the PHY. Placing them in the `&usb` node is the correct architectural path for this specific implementation.

### VBUS Enablement Sequence
VBUS boost is primarily controlled by the `SM5703_CNTL` register's operation mode. While Samsung kernels mention a Flash LED (FLED) boost notification, the core enablement is tied to the `USB_OTG_MODE` bitfield. No external GPIO toggle is strictly required if the SM5703 is configured in OTG mode, as it will internally route the boost output to VBUS.

## 4. Risks & Mitigations
- **I2C Stability**: The SM5703 resides on a bit-banged bus (Bus 12/GPIO 18,19). The bus is already slowed to 50kHz (`delay-us = 10`) to mitigate the I2C bit-shift anomaly.
- **VBUS Back-power**: Ensure the `vbus` regulator is not enabled while a charger is connected. The ChipIdea driver handles this via the `extcon` state.
