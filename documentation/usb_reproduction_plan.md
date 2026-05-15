# USB Host Detection Reproduction Plan

## Objective
Isolate why the USB gadget (`ncm.usb0`) initializes in `initramfs` but fails to be enumerated by the host PC, despite `ci_hdrc` probing successfully.

## Current State
- **Device**: Samsung Galaxy Tab A 8.0 (2017) SM-T380 (gta2swifi)
- **Kernel**: 6.x Mainline (PostmarketOS)
- **USB Controller**: ChipIdea (`ci_hdrc_msm`)
- **Connector**: USB Type-C (uses CC lines for role/VBUS detection)
- **Symptoms**:
    - `ci_hdrc_msm_probe: success`
    - `Setting up USB gadget through configfs` (OK)
    - `HOST MAC ...` (OK)
    - Host `lsusb`: Device **not found**.
    - `dmesg` (Device): No "Link Up" or VBUS interrupt.

## Hypotheses
1.  **Extcon Blindness**: The controller is sitting blind because it's not receiving an `extcon` state change from the Type-C/CC logic (S2MM005 or similar).
2.  **Role Switching**: Without a working CC logic driver, the hardware defaults to a state where the PHY is isolated or in the wrong role.
3.  **MUIC/TCPC State**: The S2MM005 or MUIC-universal logic needs initialization to route the USB signals correctly to the Type-C port.

## Reproduction Steps
1.  **Baseline (In Progress)**: Boot with `reg_vbus_fixed` override in `gta2swifi_pmos_manual.dts`.
    - `vbus-supply = <&reg_vbus_fixed>;`
    - `/delete-property/ usb-role-switch;`
    - `dr_mode = "peripheral";`
2.  **Verification**: Check if host sees the device with this hardcoded configuration.

## Action Plan (Advanced)
1.  **Identify TCPC**: Search stock DTS for `s2mm005`, `s2mu004`, or `pericom`.
    - Initial findings suggest `usbpd-s2mm005@33` and `pericom,usb-type-c`.
2.  **Search Extcon usage**: Find `extcon = <&...>` in stock DTS to see what informs the USB controller.
3.  **Mainline Path**:
    - **Path A**: If simple GPIOs are used, employ `extcon-usb-gpio`.
    - **Path B**: If proprietary (S2MM005), search for mainline driver support or community implementations.
