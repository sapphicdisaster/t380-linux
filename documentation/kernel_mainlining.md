# Technical Deep-Dive: Kernel Mainlining & Driver Porting

This document details the Linux kernel development and driver implementation efforts for the Samsung SM-T380 (gta2swifi).

## 1. Display Pipeline & Custom DRM Driver

Achieving a stable, centered console required developing a custom Direct Rendering Manager (DRM) panel driver and aligning the non-page-aligned boot framebuffer.

### Panel Driver: `samsung-s6d7aa0x11`
The panel driver is located at `drivers/gpu/drm/panel/panel-samsung-s6d7aa0x11.c` in the kernel tree. It implements specific Mobile Industry Processor Interface — Display Serial Interface (MIPI-DSI) initialization sequences extracted from the vendor binaries. The panel uses an 800×1280 hardware resolution (with a mainline safe range of 768×1280), and requires a 20ms reset assertion delay followed by a 120ms deassertion delay.

### Framebuffer Alignment Problem-Solving Loop
* Symptom: Early kernel console boots displayed scrambled graphics, frozen bootloader text, or failed to initialize the display when handing over to `simplefb`/`simpledrm`.
* Investigation: Ramoops logs revealed `memremap attempted on mixed range 0x00000000a80006a8`. The continuous splash framebuffer initialized by `lk2nd` starts pixel data at physical address `0xa80006a8` (a 1704-byte offset from `0xa8000000`). Because this address falls within the first page of the reserved memory region (which is marked `no-map` to protect the SBOOT watchdog and initialization headers), the kernel's memory management subsystem detected conflicting page attributes (cacheable RAM vs. `no-map` I/O) on the same page boundary, rejecting the mapping.
* Resolution: A page-aligned "Splash Region Split" strategy was implemented in the Device Tree. The non-mappable `splash_reserved@A8000000` node was expanded to cover the entire first 4KB page (`size = <0x1000>`, marked `no-map`), shielding the critical headers and resolving page-attribute conflicts. The mappable `splash_region` was shifted to the page boundary at `0xA8001000` (`size = <0x3FF000>`). This allowed `simplefb` to map the framebuffer cleanly, while the display alignment was restored by forcing a hardware-level geometry offset in the userspace configuration.

---

## 2. WCNSS (Wi-Fi) Subsystem Bring-up

Bringing up the WCN3660B wireless chip required aligning the power plane and fixing the interrupt doorbell configuration.

### Hardware Power Plane Problem-Solving Loop
- **Symptom**: During pilot boot stages, the WCNSS co-processor timed out and crashed when firmware loading commenced.
- **Investigation**: Audits of the Samsung vendor schematics revealed that both the Iris digital voltage (`vdddig`) and the WCNSS I/O voltage (`vddpx`) must be routed to the same power rail, L5 (1.8V). Additionally, the RPM regulator node required L3 (`regulator-l3-level-ao`) to remain enabled.
- **Resolution**: Aligned the regulator mappings in the Device Tree. With correct power routing, the Iris transceiver acknowledged firmware commands, resolving the boot-stage timeout.

### Doorbell, SMSM, and NV Payload Validation
The base SoC DTSI carried a malformed `mboxes` property for the Shared Memory State Machine (SMSM) node, which prevented the main processor from signalling the co-processor. This was corrected by explicitly mapping the APCS mailboxes for the Shared Memory Driver / Shared Memory Point-to-Point (SMD/SMP2P) edges. 

However, even with the doorbell ringing, the firmware rejected the NV Push payload (Request 55) and triggered a watchdog crash.
- **Symptom**: WCNSS crash during NV Push (Request 55).
- **Investigation**: Logs revealed the mainline `wcn36xx` driver was generating a randomized "Locally Administered" MAC address. Samsung's WCNSS firmware is notoriously strict and refuses to acknowledge a calibration payload containing a randomized MAC Organizationally Unique Identifier (OUI). The mainline driver lacks the proprietary parser for the Samsung dictionary file.
- **Resolution**: Injected a valid, non-randomized `local-mac-address` into the Device Tree `&wcnss` node. This overrides the driver's randomized fallback, allowing the firmware to recognize the valid OUI, acknowledge Request 55, and successfully initialize the `wlan0` interface.

---

## 3. USB Connectivity

USB functionality depends on the coordination between the DWC3 controller, the HS PHY, and the SM5703 MUIC.

### USB Gadget Stability
To ensure stable gadget operation, the USB PHY VDD was aligned to `pm8937_l2` (1.2V). The device configuration binds the USB Device Controller (UDC) to `ci_hdrc.0` in `deviceinfo`, and `usb_f_ncm` is pre-loaded in the initramfs to establish a recovery link over SSH during early boot stages.

---

## 4. Kernel Pinctrl & Subsystem Fixes

### The "sdc1/2" Function Problem-Solving Loop
- **Symptom**: Storage interfaces failed to register, or fell back to low-performance GPIO modes when booting.
- **Investigation**: Code review of `pinctrl-msm8917.c` in the mainline kernel revealed that the driver was missing the dedicated `sdc1` and `sdc2` multiplexing functions in its pin group tables.
- **Resolution**: Patched the kernel pinctrl driver to add these functions to the mux table and updated the `SDC_PINGROUP` macro. The Device Tree was also updated to explicitly enforce the `function = "sdc1"` parameter for the SDC pin states to ensure that the storage controller maintains direct authority over the pins.

### STM FingerTip Touchscreen Pinctrl & Power
- **Symptom**: The `stmfts` touchscreen driver failed to probe with a `-110` (ETIMEDOUT) error, remaining unresponsive on the I2C bus.
- **Investigation**: The hardware I2C pins were missing proper pinctrl muxing. Furthermore, the `tsp_io` (VDD) and `tsp_avdd` (AVDD) regulators were conflicting because they shared a single pinctrl node, and the kernel was disabling them mid-boot due to delayed driver initialization.
- **Resolution**: Separated the regulator GPIOs into distinct pinctrl nodes (`tsp_vreg_io_default` and `tsp_vreg_avdd_default`) and explicitly marked them `regulator-always-on` in the DTS. Added explicit I2C pinctrl links for the bus. This stabilized power delivery and enabled successful I2C communication with the touchscreen.
