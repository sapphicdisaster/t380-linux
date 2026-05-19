# Technical Deep-Dive: Bootloader & TrustZone Architecture

This document details the reverse-engineering of the SM-T380 boot chain, including the Secure Boot (SBOOT) bypass and the 32-to-64 bit TrustZone handover.

## 1. The SBOOT "Shim" Bypass

Samsung's SBOOT performs a rigorous magic-bit and signature check on the Device Tree Blob (DTB) before execution. To bypass this, I implemented a two-stage bootloader architecture.

### Stage 1: Minimal lk2nd (The Shim)
- **Image Type**: Android `boot.img`.
- **DTB**: Multi-DTB QCDT table containing stock firmware DTBs. SBOOT verifies these and allows the jump.
- **Function**: Satisfies the chain of trust and immediately jumps to Stage 2.

### Stage 2: Full lk2nd (The Payload)
- **Location**: Packed as the ramdisk of Stage 1.
- **DTB**: Monolithic custom DTB bundled inside the binary (`LK2ND_BUNDLE_DTB`).
- **Function**: Executes with unprivileged authority, initializing the hardware and preparing the Linux kernel environment.

---

## 2. 32-to-64 Bit AArch64 Handover

The transition from the 32-bit `lk2nd` environment to the 64-bit Linux kernel is facilitated by a Secure Monitor Call (SMC).

### Handover Mechanics
- **SMC ID**: `0x32000012` (SIP Command).
- **Relocation Breakthrough**: Discovered that the TrustZone Memory Protection Units (XPU) block execution from the bootloader's memory range (`0x8F6xxxxx`).
- **Solution**: The jump stub and SCM parameters must be relocated to standard HLOS memory at **`0x80000000`** before the monitor call is issued.

### SCM Parameter Structure
| Parameter | Value / Description |
|---|---|
| **`x0`** | SMC ID (`0x32000012`) |
| **`x1`** | Argument Count / Type |
| **`x2`** | Physical Address of Parameter Block (`0x80001000`) |
| **`elr`** | Kernel Entry Point (`0x80000000`) |

---

## 3. "Pixel Marker" Diagnostic Trace

To debug the handover without serial logs, I developed a bare-metal trace system using direct physical writes to the framebuffer.

### Trace Sequence (Visual Markers)
- **Orange**: Entry into `arch_disable_mmu`.
- **Cyan**: Successful MMU disable (Transition to 32-bit physical mode).
- **Yellow**: Caches disabled.
- **Green**: Return to `aboot.c` logic.
- **Magenta**: Entry into `scm_elexec_execute`.
- **Light Blue**: Execution of the ARMv8 `scm_call2` path.

### Critical Findings
- **The Red Barrier**: A system reboot triggered by `libfdt` failing to find a `/memory` node in the Device Tree.
    - **Fix**: Autonomously creating the missing `/memory` and `/chosen` nodes in `lk2nd` before the handover.
- **Unaligned Access**: Confirmed that calling standard C functions (like `pixel_marker`) with the MMU off is hazardous due to potential unaligned stack accesses and cache-maintenance traps.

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
