# Technical Deep-Dive: Bootloader & TrustZone Architecture

This document details the reverse-engineering of the SM-T380 boot chain, focusing on the Secure Boot (SBOOT) bypass and the 32-to-64 bit TrustZone handover.

## 1. The SBOOT "Shim" Bypass

Samsung's SBOOT performs a cryptographic validation and magic-bit signature check on the Device Tree Blob (DTB) before execution. Modifying the DTB directly triggers an immediate boot failure. To satisfy SBOOT while booting a mainline-compatible system, a two-stage bootloader architecture was implemented.

### Stage 1: Minimal lk2nd (The Shim)
Stage 1 is a minimal Android `boot.img` containing the original stock firmware DTBs in a Multi-DTB QCDT table. SBOOT verifies these original signatures, allowing the initial execution. The primary role of Stage 1 is to satisfy the bootloader chain of trust and immediately transition to Stage 2.

### Stage 2: Full lk2nd (The Payload)
Stage 2 is packed directly as the ramdisk of Stage 1. It utilizes a monolithic custom DTB bundled inside the binary (`LK2ND_BUNDLE_DTB`). Executing with unprivileged authority, this stage initializes the primary hardware components and prepares the system environment for the Linux kernel.

---

## 2. 32-to-64 Bit AArch64 Handover

The transition from the 32-bit `lk2nd` environment to the AArch64 Linux kernel requires a Secure Monitor Call (SMC).

### Relocation Problem-Solving Loop
- **Symptom**: During early development, the transition to AArch64 was plagued by silent resets, leaving no ramoops console output or serial logs.
- **Investigation**: Analysis of the MSM8917 memory maps indicated that the TrustZone Memory Protection Units (XPUs) block execution of code or parameter access from the bootloader's memory region (`0x8F600000` range).
- **Resolution**: The jump stub and SCM parameters must be relocated to standard HLOS memory at `0x80000000` before the monitor call is issued. Once this relocation was implemented, the XPU checks passed and the kernel jump succeeded.

### Handover Mechanics
The handover relies on the SMC ID `0x32000012` (SIP Command). The arguments and register states passed to TrustZone are structured as follows:

| Parameter | Value / Description |
|---|---|
| `x0` | SMC ID (`0x32000012`) |
| `x1` | Argument Count / Type |
| `x2` | Physical Address of Parameter Block (`0x80001000`) |
| `elr` | Kernel Entry Point (`0x80000000`) |

---

## 3. "Pixel Marker" Diagnostic Trace

To debug the handover transition without serial console access, a bare-metal framebuffer trace system was developed using direct physical writes to the screen.

### Trace Sequence (Visual Markers)
Solid color bands are written directly to the physical splash framebuffer (`0xa8000000`) using raw 32-bit register writes to map execution flow:

| Color | Execution Stage | Description |
|---|---|---|
| Orange | `arch_disable_mmu` | Entry into the MMU disable sequence. |
| Cyan | MMU Disabled | Successful transition to 32-bit physical mode. |
| Yellow | Caches Disabled | System cache teardown complete. |
| Green | `aboot.c` Return | Return to the primary bootloader logic. |
| Magenta | `scm_elexec_execute` | Entry into the execution stub. |
| Light Blue | `scm_call2` | Execution of the ARMv8 monitor call path. |

### Critical Handover Findings
Two main constraints were identified and resolved during this phase:
- **Device Tree Node Integrity**: A system reboot (the "Red Barrier") occurred because `libfdt` failed to find a `/memory` node in the Device Tree. This was fixed by having `lk2nd` autonomously create the missing `/memory` and `/chosen` nodes prior to the handover.
- **Unaligned Access Risks**: Calling standard C functions (like the diagnostic `pixel_marker`) with the MMU disabled proved hazardous due to potential unaligned stack accesses and cache-maintenance traps.

---

## 4. TrustZone SCM Handover Log

```text
[lk2nd] DT_MEM_CREATED: Success
[lk2nd] DT_CHOSEN_CREATED: Success
[lk2nd] FINAL_JUMP_START: Relocating to 0x80000000
[lk2nd] CACHE_CLEAN_DONE
[lk2nd] SMC_JUMP_START (Executing scm_call2)
[64-bit Stub] Block rendered (Handover Stable)
```
