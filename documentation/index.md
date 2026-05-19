# SM-T380 (gta2swifi) Porting Journey: Bare Metal to Linux Tablet

This document chronicles the exhaustive reverse-engineering and mainlining effort for the Samsung Galaxy Tab A 8.0 (2017), a device powered by the Qualcomm MSM8917 SoC. The project represents a fundamental transition from a heavily restricted, vendor-locked Android environment to a fully functional postmarketOS installation running a modern mainline Linux kernel. Navigating this path required more than simple driver porting; it necessitated a deep-stack investigation into the device's silicon-level behavior, from bypassing the rigid constraints of Samsung's Secure Boot (SBOOT) to reverse-engineering the proprietary TrustZone handover mechanisms that govern the transition from 32-bit bootloaders to 64-bit kernels. Each milestone—from the first stable framebuffer to the stabilization of the high-speed interconnects—was achieved through a rigorous process of empirical testing and architectural deduction.

*Competency Highlight: Reverse-Engineering & Architectural Analysis*
*The success of this port was predicated on the ability to interpret legacy vendor blobs and extract meaning from undocumented hardware states where traditional documentation was non-existent. By systematically auditing the behavioral patterns of Samsung's SBOOT and analyzing the TrustZone memory protection units (XPU), I was able to design and implement a non-standard two-stage bootloader solution—the lk2nd shim. This specialized workaround allowed for the subversion of secure boot constraints, granting unprivileged control over the hardware without compromising the chain of trust required for initial execution, ultimately enabling the execution of unsigned mainline payloads.*

## Era 1: Initial Bringup & Hardware Verification (January 2026)

The project began with the critical task of verifying the underlying hardware platform and mapping the physical environment of the MSM8917. Before any kernel code could be written, it was necessary to confirm the component IDs and voltage rails that differ between the various Samsung regional variants. Utilizing a TWRP-based recovery environment, I performed a series of low-level probes using `i2cdetect` and sysfs audits to confirm the identity of the primary peripherals, including the touchscreen, fuel gauge, and MUIC. This initial research phase also involved extracting the legacy Device Tree Blobs (DTB) from the stock firmware to analyze the vendor's clock and regulator configurations—data that would serve as the "Source of Truth" for the mainline implementation.

*Competency Highlight: Hardware Probing & Environment Mapping*
*Effective hardware mainlining starts at the physical layer. By utilizing pre-existing recovery environments like TWRP as a diagnostic bridge, I was able to verify hardware addresses and regulator states directly from the shell. This empirical verification ensured that the subsequent Device Tree development was grounded in observed hardware reality rather than theoretical vendor specifications, preventing the potential for hardware damage due to misconfigured voltage rails during early bring-up.*

### The First Stable Framebuffer
One of the earliest and most significant hurdles was the "static/snow" display issue. The device's MIPI-DSI panel required a highly specific initialization sequence and precise timing tuning that the generic simple-framebuffer could not provide. To resolve this, I implemented a custom DRM panel driver (`panel-samsung-s6d7aa0x11.c`) based on timing parameters reverse-engineered from the vendor DTB. This driver included the necessary MIPI sequences for power management and reset delays (20ms assert / 120ms deassert), eventually producing the first stable framebuffer and confirming that the display pipeline was fully under our control.

## Era 2: The SBOOT/lk2nd Breakthrough (The Shim) (February 2026)

Progress was nearly halted by the absolute strictness of Samsung’s SBOOT bootloader, which performed rigorous signature and magic-bit verification on the Device Tree Blob (DTB). Any modification to the DTB—essential for mainline hardware support—resulted in an immediate "Can't get fdt" error and boot failure. To subvert this restriction, I developed a two-stage "Shim" boot strategy. Stage 1 consists of a minimal `lk2nd` build that utilizes the original, unmodified stock QCDT image to satisfy SBOOT’s early checks. This shim then detects a secondary payload (Stage 2) packed as a ramdisk, which contains the full `lk2nd` binary and our custom monolithic DTB. Because Stage 2 is launched by our own code rather than the secure bootloader, it effectively bypasses the signature checks, allowing us to initialize the hardware with full authority.

*Competency Highlight: Bootloader Development & Chain of Trust Subversion*
*Navigating proprietary secure boot environments requires a deep understanding of the bootchain's verification sequence. By identifying the exact moment SBOOT relinquishes control, I was able to architect a multi-stage handover that satisfies the vendor's security requirements while simultaneously injecting a custom, unprivileged execution environment. This "Shim" method proved to be the foundational breakthrough that unblocked all subsequent kernel development, turning a locked-down device into a viable R&D platform.*

## Era 3: 32-to-64 Bit Handover & Architectural Debugging (April 2026)

With a stable bootloader in place, the primary challenge shifted to the architectural transition from the 32-bit `lk2nd` environment to the 64-bit AArch64 Linux kernel. This handover was initially plagued by silent resets and hardware hangs that eluded standard serial debugging. To gain visibility into the pre-kernel state, I implemented a "Pixel Marker" diagnostic system—a bare-metal tracing technique that writes raw color bands directly to the physical framebuffer. By stripping away all complex C functions and operating entirely with the MMU and caches disabled, I could trace the execution flow through the critical Secure Monitor Call (SMC) that triggers the jump to the 64-bit world.

### Bypassing TrustZone XPUs
The pixel trace revealed a persistent hang at the threshold of the TrustZone jump. Systematic testing indicated that the MSM8917’s TrustZone implementation utilizes Memory Protection Units (XPU) to block the execution of code or the reading of parameters located within the bootloader’s own memory region. The final breakthrough came when I relocated the 64-bit jump stub and the SCM parameters to standard High-Level OS (HLOS) memory at `0x80000000`. This strategic relocation bypassed the XPU restrictions, successfully achieving the first confirmed jump into the 64-bit kernel and resolving the "Red Barrier" that had blocked progress for weeks.

*Competency Highlight: AArch64 Architectural Debugging & TrustZone Analysis*
*Debugging at the instruction-set boundary requires a granular understanding of CPU state transitions and exception levels. The development of the "Pixel Marker" system allowed for deterministic tracing in an environment where no other diagnostic tools could function. Furthermore, the analysis of XPU-induced hangs demonstrates a high-level competency in navigating SoC-specific security architectures, enabling the successful coordination of the complex state handoff required for modern AArch64 Linux platforms.*

## Era 4: The Great Shield & System Stabilization (May 2026)

Reaching the kernel was only the first step toward a functional tablet. Early userspace performance was crippled by high load averages (10.0+), D-Bus timeouts, and random system deadlocks. Through a meticulous audit of the Ramoops logs and memory maps, I identified that the kernel was inadvertently clobbering proprietary Qualcomm Inter-Processor Communication (IPC) regions. Specifically, the "Smem" hole at `0x86300000` was being treated as general-purpose RAM, leading to corruption of the hardware mailbox states. To resolve this, I architected "The Great Shield"—a comprehensive memory reservation strategy that formally isolated these "Danger Zones" within the Device Tree, ensuring that the kernel respects the strict boundaries required for SoC stability.

### Network Recovery & Userspace Responsiveness
With the memory overlaps resolved, system performance normalized, allowing for the stabilization of the USB networking stack. Frequent interface drops during the rootfs pivot were traced to NetworkManager conflicts and randomized MAC addresses. I implemented a MAC-locking strategy and custom NetworkManager configurations to ensure a persistent SSH link throughout the boot sequence. This stabilized connectivity enabled the final push into peripheral integration, including the bring-up of the Silicon Mitus SM5703 MUIC and the STMFTS touchscreen, transforming the device from a headless research board into a responsive Linux tablet.

*Competency Highlight: Advanced Memory Management & System Orchestration*
*Maintaining system stability on complex SoCs requires an expert-level understanding of shared memory architectures and inter-processor communication. By designing "The Great Shield," I demonstrated the ability to diagnose and mitigate low-level resource contention that typically plagues experimental ports. This phase of the project also highlighted my proficiency in Linux system orchestration—managing the complex interplay between kernel drivers, initramfs scripts, and userspace daemons to deliver a cohesive and stable end-user experience.*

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
