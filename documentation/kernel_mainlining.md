# Technical Deep-Dive: Kernel Mainlining & Driver Porting

This document details the Linux kernel development and driver implementation efforts for the Samsung SM-T380 (gta2swifi).

## 1. Display Pipeline & Custom DRM Driver

Achieving a stable, centered console required the development of a custom DRM panel driver and precise framebuffer alignment.

### Panel Driver: `samsung-s6d7aa0x11`
- **Driver Location**: `drivers/gpu/drm/panel/panel-samsung-s6d7aa0x11.c`
- **Technical Logic**: Implements specific MIPI-DSI initialization sequences extracted from vendor binaries.
- **Timing Parameters**:
    - **Resolution**: 800x1280 (Hardware), 768x1280 (Mainline Safe Range).
    - **Reset Delays**: 20ms (Assert), 120ms (Deassert).

### Framebuffer Alignment & "The 1704 Byte Offset"
The hardware initialized by `lk2nd` results in a pixel-data start at address `0xa80006a8`. This non-page-aligned offset was handled using a "Splash Region Split" strategy in the Device Tree:
1. **`splash_reserved@a8000000`**: Size `0x6a8`. Marked `no-map` to satisfy the kernel's page-alignment rules.
2. **`splash_region@a80006a8`**: Size `0x3ff958`. The actual pixel buffer, now perfectly aligned with the start of the `simple-framebuffer` mapping.

---

## 2. WCNSS (Wi-Fi) Subsystem Bring-up

Bringing up the WCN3660B wireless chip required deep-stack alignment of the power plane and interrupt doorbell mechanism.

### Hardware Plane Alignment
- **Iris RF Transceiver**: Discovered that Iris Digital (`vdddig`) and WCNSS I/O (`vddpx`) must both be routed to **L5 (1.8V)**. 
- **Memory Crossbar**: Required the re-enablement of **L3** (`regulator-l3-level-ao`) in the RPM regulator node.
- **Outcome**: Correct power routing allowed the Iris transceiver to ACK firmware wake commands, unblocking the boot sequence.

### Doorbell & SMSM Fix
- **The Problem**: A malformed `mboxes` property in the base SoC DTSI prevented the "apps" processor from signaling the firmware.
- **The Solution**: Explicitly mapped the APCS mailboxes for the SMD/SMP2P edges (`qcom,ipc = <&apcs 17 0>`).
- **Samsung Strictness**: Injected a valid `local-mac-address` into the DTS to prevent the firmware from rejecting the calibration (NV) payload due to randomization.

---

## 3. USB Connectivity & Role Switching

USB functionality depends on the coordination between the DWC3 controller, the HS PHY, and the SM5703 MUIC.

### USB Gadget Stability
- **PHY Power**: Aligned VDD to `pm8937_l2` (1.2V).
- **Binding**: Specified `ci_hdrc.0` as the UDC in `deviceinfo` and pre-loaded `usb_f_ncm` in initramfs to ensure stable SSH recovery links.

### MUIC & OTG (Host Mode)
- **Role Detection**: The SM5703 MUIC (Address `0x25`) on bit-banged I2C8 handles cable detection.
- **VBUS Boost**: Enabling USB Host mode requires the SM5703 to boost VBUS to 5V, managed via a fixed-regulator node linked to the MUIC's enable GPIO.

---

## 4. Kernel Pinctrl & Storage Fixes

### The "sdc1/2" Function Patch
The mainline `pinctrl-msm8917.c` driver was found to be missing the dedicated `sdc1` and `sdc2` mux functions.
- **Action**: Patched the kernel driver to add these functions to the mux table and updated the `SDC_PINGROUP` macro.
- **DTS Enforcement**: Corrected a common trap where the kernel defaults to the "gpio" function for SDC pins. Every state in the DTS now explicitly enforces `function = "sdc1"` to ensure the storage controller maintains authority over the pins.
