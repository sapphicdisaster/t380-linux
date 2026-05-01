# LK2ND Instrumentation Advancement: The Magenta Barrier

This document tracks our deterministic debugging of the `lk2nd` -> `PostmarketOS Kernel` handover. We use visual pixel markers and Ramoops log markers to identify the exact point of failure.

## Current Visual Code Sequence (aboot.c)

The following sequence is observed during a successful "Storage Boot" (extlinux) path:

| Color | Hex | Stage | Description |
|-------|-----|-------|-------------|
| **Blue** | `0x0000FF` | `extlinux.c` | Loading finished, calling `boot_linux`. |
| **Cyan** | `0x00FFFF` | `aboot.c` Entry | Entered `boot_linux` handover function. |
| **Purple** | `0x800080` | Forced 64-bit | Entered PMOS-specific 64-bit handover logic. |
| **White** | `0xFFFFFF` | DT Update Done | Device Tree patching successful. |
| **Dark Gray** | `0x777777` | Tags Done | ATAGS/FDT pointer finalized. |
| **Slate Gray**| `0x555555` | VB Done | Verified Boot teardown complete. |
| **Blue** | `0x0000FF` | Target Uninit | `target_uninit()` completed (hardware teardown). |
| **Green** | `0x00FF00` | Platform Uninit | `platform_uninit()` completed (clock/interrupt teardown). |
| **Orange** | `0xFFA500` | Final Setup | Caches/MMU about to be disabled. |
| **Magenta** | `0xFF00FF` | Final Jump | `scm_elexec_call` is being invoked. |

## 2026-04-26: Handover Robustness Implementation

We have implemented the following changes to bypass the "Magenta Barrier" and ensure data consistency during the storage boot path.

### Implementation Details

1.  **Ramoops Relocation (FIXED Hypo #1)**:
    *   Moved `pmos_debug` buffer from `0xaf000000` to `0xaf980000`.
    *   `0xaf000000` is verified as a "Danger Zone" that causes immediate reboots if accessed.
    *   `0xaf980000` is verified as safe, accessible, and persistent memory.
    *   Updated `oem ramoops pmos` to stage from the new address.

2.  **Cache Consistency (The "Storage Boot" Gap)**:
    *   **Observation**: `fastboot boot` (loading to RAM via USB) worked perfectly, but storage boot (loading via eMMC `memmove`) crashed at Magenta.
    *   **Hypothesis**: The kernel/tags data moved into position by `lk2nd` during storage boot remained in the L1/L2 caches and was not visible to the 64-bit CPU state after the SCM jump.
    *   **Fix**: Added explicit `arch_clean_invalidate_cache_range` calls for the **Kernel (32MB)** and **Tags (2MB)** ranges immediately before the jump.

3.  **Teardown Sequence Refinement**:
    *   Moved all `pixel_marker` and `ramoops_marker` calls to occur *before* `arch_disable_cache()` and `arch_disable_mmu()`.
    *   Removed `mdelay()` calls after the MMU is disabled to prevent potential CPU hangs in the "teardown" state.

### Updated Visual Code Sequence (aboot.c)

| Color | Hex | Stage | Description |
|-------|-----|-------|-------------|
| **Blue** | `0x0000FF` | `extlinux.c` | Loading finished, calling `boot_linux`. |
| **Cyan** | `0x00FFFF` | `aboot.c` Entry | Entered `boot_linux` handover function. |
| **Purple** | `0x800080` | Forced 64-bit | Entered PMOS-specific 64-bit handover logic. |
| **White** | `0xFFFFFF` | DT Update Done | Device Tree patching successful. |
| **Dark Gray** | `0x777777` | Tags Done | ATAGS/FDT pointer finalized. |
| **Slate Gray**| `0x555555` | VB Done | Verified Boot teardown complete. |
| **Blue** | `0x0000FF` | Target Uninit | `target_uninit()` completed. |
| **Green** | `0x00FF00` | Platform Uninit | `platform_uninit()` completed. |
| **Orange** | `0xFFA500` | Final Setup | Preparation for jump. |
| **Magenta** | `0xFF00FF` | Final Jump | **NEW**: Cache flushed, markers written, SCM jump. |

## Next Steps
1.  **Execute Build**: Run `quick_rebuild.sh` to generate the updated `emmc_appsboot.mbn`.
2.  **Verify Breadcrumbs**: If the Magenta crash persists, capture the Ramoops log from `0xaf980000` to see the "FORCED_JUMP_64" marker.

