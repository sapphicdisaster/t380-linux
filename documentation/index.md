# SM-T380 (gta2swifi) Porting Journey: Bare Metal to Linux Tablet

This document chronicles the exhaustive reverse-engineering and mainlining effort for the Samsung Galaxy Tab A 8.0 (2017), a device powered by the Qualcomm MSM8917 SoC. The project represents a fundamental transition from a heavily restricted, vendor-locked Android environment to a fully functional postmarketOS installation running a modern mainline Linux kernel. Navigating this path required more than simple driver porting; it necessitated a deep-stack investigation into the device's silicon-level behavior, from bypassing the rigid constraints of Samsung's Secure Boot (SBOOT) to reverse-engineering the proprietary TrustZone handover mechanisms that govern the transition from 32-bit bootloaders to 64-bit kernels. Each milestone—from the first stable framebuffer to the stabilization of the high-speed interconnects—was achieved through a rigorous process of empirical testing and architectural deduction.

*Competency Highlight: Reverse-Engineering & Architectural Analysis*
*The success of this port was predicated on the ability to interpret legacy vendor blobs and extract meaning from undocumented hardware states where traditional documentation was non-existent. By systematically auditing the behavioral patterns of Samsung's SBOOT and analyzing the TrustZone memory protection units (XPU), I was able to design and implement a non-standard two-stage bootloader solution—the lk2nd shim. This specialized workaround allowed for the subversion of secure boot constraints, granting unprivileged control over the hardware without compromising the chain of trust required for initial execution, ultimately enabling the execution of unsigned mainline payloads.*

## Project Eras

- [Era 1: Initial Bringup & Hardware Verification (January 2026)](eras/era1_bringup.md)
- [Era 2: The SBOOT/lk2nd Breakthrough (The Shim) (February 2026)](eras/era2_sboot.md)
- [Era 3: 32-to-64 Bit Handover & Architectural Debugging (April 2026)](eras/era3_handover.md)
- [Era 4: The Great Shield & System Stabilization (May 2026)](eras/era4_stabilization.md)

## Current Capabilities & Technical Summary

The SM-T380 port has progressed from a non-booting "brick" to a functional postmarketOS installation. The comparison below highlights the technical evolution of the project:

| Feature | Initial Success (v96) | Current State (Active) |
|---|---|---|
| **Boot Mode** | `fastboot boot` only | Standalone eMMC Boot |
| **Kernel** | AArch64 (Early Handover) | AArch64 (Stable + Shielded) |
| **Display** | Static/Snow (SimpleFB) | Centered Console (Custom DRM) |
| **Touch** | Non-Functional | STMFTS (I2C2) Verified |
| **Networking** | Unstable USB | Stable USB (MAC-Locked) |
| **Wireless** | Disabled | WCNSS Firmware Linked |

---

## Technical Deep-Dives

For detailed hardware addresses, register values, and investigative logs, refer to the following specialized knowledgebase sections:

- [**Hardware Analysis & Reverse-Engineering**](hardware_analysis.md): Memory maps, I2C anomalies, component ID matrices, and the SM5703 MFD deep-dive.
- [**Bootloader & TrustZone Architecture**](bootloader_and_trustzone.md): `lk2nd` shim implementation, SMC jump logs, and the 32-to-64 bit handover mechanics.
- [**Kernel Mainlining & Driver Porting**](kernel_mainlining.md): DTS porting strategy, custom DRM panel development, WCNSS bring-up, and USB/MUIC role-switching.

---
*Last updated: 2026-05-18. Narrative synthesized from 40+ archival research logs.*
