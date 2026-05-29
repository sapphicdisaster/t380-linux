# Era 3: 32-to-64 Bit Handover & Architectural Debugging (April 2026)

With a working bootloader, the challenge shifted to the architectural transition itself: `lk2nd` runs as 32-bit ARM, but the mainline Linux kernel runs as 64-bit AArch64. The handover is performed via a Secure Monitor Call (`SMC ID 0x32000012`), which asks TrustZone to jump to the kernel entry point at a given physical address.

This handover was initially plagued by silent resets — the device would power-cycle with no ramoops output, no serial logs, nothing. The core problem: the MSM8917's TrustZone implementation uses Memory Protection Units (XPUs) to block execution of code or parameter access from the bootloader's own memory region (`0x8F600000`–`0x8F6FFFFF`). The kernel was never being reached because the SCM call parameters were being placed in blocked memory.

### The Pixel Marker System

With no serial port available during the TrustZone transition, debugging required an alternative approach: a bare-metal framebuffer trace system. Solid colour bands were written directly to the physical splash framebuffer (`0xa8000000`) using raw 32-bit register writes — no C library, no function calls, no stack — allowing execution flow to be traced visually after each boot attempt.

The colour sequence confirmed exactly where execution stalled, and identified that the SCM jump stub and its parameters needed to be relocated to standard HLOS memory at `0x80000000` before the call was issued. Once relocated, the XPU checks passed, and the first confirmed jump into the 64-bit kernel succeeded.

A second issue discovered during this phase: `lk2nd` was failing to construct a valid `/memory` node in the Device Tree before the handover. The fix required explicitly creating both `/memory` and `/chosen` nodes inside `lk2nd` prior to the SMC call, which `libfdt` then required to proceed.

> **Continues in:** [Era 4 — The Great Shield & System Stabilization](era4_stabilization.md)

> **Technical reference:** [Bootloader & TrustZone Architecture](../bootloader_and_trustzone.md) (full SCM parameter table, pixel marker trace log)
