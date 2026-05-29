# Technical Deep-Dive: Bootloader & TrustZone Architecture

This document details the reverse-engineering of the SM-T380 boot chain, focusing on the Secure Boot (SBOOT) bypass and the 32-to-64 bit TrustZone handover.

## 1. Single-Stage Boot Architecture (`lk2nd_v0id`)

Samsung's SBOOT performs a cryptographic validation and magic-bit signature check on the Device Tree Blob (DTB) before execution. The device uses a specialized single-stage bootloader, `lk2nd_v0id`.

This image is flashed directly to the `boot` partition and contains the original stock firmware DTBs bundled in a Multi-DTB QCDT table. SBOOT verifies these original "golden signatures", allowing `lk2nd` to execute. Once running, `lk2nd` operates with unprivileged authority to initialize the primary hardware components, establish a standard Fastboot interface, and prepare the system environment for the mainline Linux kernel.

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
| `x2` | Physical Address of Parameter Block (`0x80055000` via `.bss`) |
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
- **Cache Consistency (The "Magenta Barrier")**: While loading the kernel via USB (`fastboot boot`) worked perfectly, loading from eMMC storage crashed during the final jump (the screen turned Magenta, but never progressed). The hypothesis was that the kernel and tags data moved into position by `lk2nd` remained stuck in the L1/L2 caches and were invisible to the 64-bit CPU state after the SCM jump. This was resolved by adding explicit `arch_clean_invalidate_cache_range` flush commands for the Kernel (32MB) and Tags (2MB) immediately before the SCM jump.

---

## 4. TrustZone SCM Handover Interpretation

The final `ramoops` and visual trace logs confirmed the successful transition:

```text
[lk2nd] DT_MEM_CREATED: Success
[lk2nd] DT_CHOSEN_CREATED: Success
[lk2nd] FINAL_JUMP_START: Relocating to 0x80000000
[lk2nd] CACHE_CLEAN_DONE
[lk2nd] SMC_JUMP_START (Executing scm_call2)
[64-bit Stub] Block rendered (Handover Stable)
```

**Interpretation of Data & Subsequent Boot:**
- `DT_MEM_CREATED` and `DT_CHOSEN_CREATED` confirm the "Red Barrier" was successfully bypassed autonomously.
- `CACHE_CLEAN_DONE` proves that our explicit cache flushes for the kernel and tags succeeded, breaking the "Magenta Barrier".
- The final `Block rendered (Handover Stable)` log indicates the 64-bit jump executed flawlessly. 

Following this sequence, the XPU constraints were satisfied, `lk2nd` dropped out of memory, and execution was successfully handed over to the mainline PostmarketOS Linux kernel booted directly from the device's eMMC storage.
