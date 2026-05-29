# SM-T380 Porting Journey: Documentation Hub

This document chronicles the reverse-engineering and mainlining effort for the Samsung Galaxy Tab A 8.0 (2017), a device powered by the Qualcomm MSM8917 SoC. The project represented a fundamental transition from a heavily restricted, vendor-locked Android environment to a fully functional postmarketOS installation running a modern mainline Linux kernel. Navigating this path required more than simple driver porting; it necessitated a deep-stack investigation into the device's silicon-level behaviour — from bypassing the rigid constraints of Samsung's Secure Boot (SBOOT) to reverse-engineering the proprietary TrustZone handover mechanisms that govern the transition from 32-bit bootloaders to 64-bit kernels.

> **Device:** Samsung Galaxy Tab A 8.0 (2017) — `gta2swifi` / SM-T380
> **SoC:** Qualcomm MSM8917 (Snapdragon 425)

---

## How to Navigate This Documentation

If you are new to the project, read in this order:

1. **[`../README.md`](../README.md)** — Quick orientation: what works, how to build, how to flash.
2. **This file** — Project eras and capability summary. Links to all technical deep-dives.
3. **The deep-dive documents** (listed below) — Specific subsystem references for contributors and kernel developers.

The `eras/` subdirectory contains narrative documents describing each phase of the port in chronological order. They are a good read if you want to understand *why* things are structured the way they are, not just *what* was built.

---

## Project Eras

- [Era 1: Initial Bringup & Hardware Verification (January 2026)](eras/era1_bringup.md)
- [Era 2: The SBOOT/lk2nd Breakthrough (February 2026)](eras/era2_sboot.md)
- [Era 3: 32-to-64 Bit Handover & Architectural Debugging (April 2026)](eras/era3_handover.md)
- [Era 4: The Great Shield & System Stabilization (May 2026)](eras/era4_stabilization.md)

---

## Current Capabilities & Technical Summary

The SM-T380 port has progressed from a non-booting device to a functional postmarketOS tablet. The table below shows what changed between the first successful kernel boot and the current state:

| Feature | First Boot (v96) | Current State |
|---|---|---|
| **Boot Mode** | `fastboot boot` only | Standalone eMMC boot |
| **Kernel** | AArch64 (early handover) | AArch64 (stable, shielded memory) |
| **Display** | Static/snow (SimpleFB) | Centered console (custom DRM driver) |
| **Touch** | Non-functional | STMFTS verified, multi-touch working |
| **Networking** | Unstable USB | Stable USB (MAC-locked) |
| **Wireless** | Disabled | WCNSS Wi-Fi + Bluetooth functional |
| **Power** | No power management | SM5703 MFD (charger, fuel gauge, MUIC) |

---

## Technical Deep-Dives

For hardware addresses, register values, driver implementation notes, and investigative findings:

- **[Hardware Analysis & Reverse-Engineering](hardware_analysis.md)**
  Memory map ("The Great Shield"), I2C bus topology and anomalies, SM5703 MFD deep-dive, GPIO mapping, hardware ID matrix.

- **[Bootloader & TrustZone Architecture](bootloader_and_trustzone.md)**
  SBOOT bypass mechanics, `lk2nd` implementation, SMC jump sequence, 32-to-64-bit handover protocol, the "Pixel Marker" bare-metal debug system.

- **[Kernel Mainlining & Driver Porting](kernel_mainlining.md)**
  DTS porting strategy, custom DRM panel driver, WCNSS Wi-Fi calibration handshake, USB/MUIC role-switching, pinctrl and storage fixes.

- **[USB-C Power Delivery & S2MM005 Controller](s2mm005_pd_controller.md)**
  I2C 16-bit register protocol, hardware version mapping, reset timings, firmware flash verification details, and outstanding firmware extraction blocker.

- **[Technical Roadmap](roadmap.md)**
  Outstanding engineering items and future work: `lk2nd_void` upstreaming/permanence and unresolved bootloader-level issues.

- **[Glossary](glossary.md)**
  Definitions for all acronyms and technical terms used across this documentation.

---

*Last updated: 2026-05-19. Narrative synthesized from 40+ archival research sessions.*
