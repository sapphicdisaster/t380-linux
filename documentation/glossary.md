# Glossary

This glossary defines abbreviations and technical terms used throughout the SM-T380 port documentation. Each term is expanded on first use within each document; this file serves as a central reference.

---

| Term | Full Name / Definition |
|---|---|
| CCIC | Common Control Interface Controller. Protocol used by the S2MM005 to manage USB Power Delivery policy. |
| DRM | Direct Rendering Manager. The Linux kernel subsystem for GPU and display pipeline management. |
| DTS / DTB | Device Tree Source (human-readable) / Device Tree Blob (compiled binary). Describes hardware topology to the Linux kernel. |
| MIPI-DSI | Mobile Industry Processor Interface — Display Serial Interface. High-speed serial protocol between an SoC and a display panel. |
| MFD | Multi-Function Device. A Linux kernel abstraction for ICs that expose multiple independent sub-drivers (e.g., the SM5703 charger, fuel gauge, and MUIC as a single MFD). |
| MUIC | Micro USB IC. Despite the name, the SM5703 MUIC handles cable detection and OTG/Peripheral role switching for USB-C on the SM-T380. |
| OUI | Organizationally Unique Identifier. The first 3 bytes of a MAC address, identifying the device manufacturer. |
| PMIC | Power Management Integrated Circuit. On the SM-T380: Qualcomm PM8937. |
| QCDT | Qualcomm Device Tree. A multi-image format bundling multiple DTBs into a single boot image, with hardware ID-based selection at runtime. |
| QUP | Qualcomm Universal Peripheral. The BLSP (Bus Layer Serial Peripheral) block implementing I2C, SPI, and UART controllers on Qualcomm SoCs. |
| ramoops | A Linux kernel mechanism for persisting console and panic logs in a pre-allocated memory region, survives reboots for post-mortem analysis. |
| SBOOT | Samsung's Secure Boot bootloader stage. Performs cryptographic verification of the Device Tree Blob before allowing kernel execution. |
| SMC | Secure Monitor Call. An ARM instruction (`smc #0`) that transfers control to TrustZone firmware. |
| SMSM | Shared Memory State Machine. Qualcomm IPC mechanism for signalling state transitions between processors. |
| SMP2P | Shared Memory Point-to-Point. A Qualcomm IPC transport for inter-processor doorbell and state signalling. |
| TWRP | Team Win Recovery Project. A custom Android recovery environment; used in this project as a diagnostic shell for hardware probing during initial bring-up. |
| UDC | USB Device Controller. The kernel driver interface used by the USB gadget framework. |
| WCNSS | Wireless Connectivity Sub-System. The Qualcomm co-processor managing Wi-Fi and Bluetooth firmware on MSM89x7 SoCs. |
| XPU | eXclusive Protect Unit. Qualcomm TrustZone hardware blocks that restrict memory access to specific execution modes, enforcing memory isolation between firmware domains. |
| lk2nd | An open-source second-stage bootloader by the msm8916-mainline project. Used here as a SBOOT-bypass shim that loads the mainline DTS from the userdata partition. |
