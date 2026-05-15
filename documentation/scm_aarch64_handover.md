# AArch64 Transition Documentation (SCM Handover)

This document details the mechanism used to transition from the 32-bit `lk2nd` bootloader to a 64-bit AArch64 Linux kernel on Qualcomm MSM8917/MSM8952 platforms.

## Core Mechanism: SCM Milestone Call

The transition is performed via a Secure Channel Manager (SCM) call to the TrustZone (TZ) monitor. The specific service used is the "Milestone" transition which reconfigures the CPU state and jumps to a 64-bit entry point.

### Constants
- **Service ID:** `SCM_SVC_MILESTONE_32_64_ID` (0x2)
- **Command ID:** `SCM_SVC_MILESTONE_CMD_ID` (0x1)

### Parameter Structure: `el1_system_param`
The monitor expects a specific structure containing the register states for the 64-bit world:

```c
typedef struct {
    uint64_t el1_x0;    // DTB physical address (passed in x0)
    uint64_t el1_x1;
    uint64_t el1_x2;
    uint64_t el1_x3;
    uint64_t el1_x4;
    uint64_t el1_x5;
    uint64_t el1_x6;
    uint64_t el1_x7;
    uint64_t el1_x8;
    uint64_t el1_elr;   // Kernel entry point (physical address)
} el1_system_param;
```

## Handover Workflow

The handover must occur in a very specific sequence to avoid TrustZone traps or bus hangs:

1. **Platform Uninit:** Call `platform_uninit()` to stop timers and quiesce simple peripherals.
2. **Cache Management:** 
    - Disable L1/L2 caches (`arch_disable_cache(UCACHE)`).
    - Ensure the `el1_system_param` structure and the Kernel/DTB regions are flushed to main memory.
3. **MMU Disable:** Disable the MMU (`arch_disable_mmu()`). This is critical as the monitor call expects physical addresses and runs without the AArch32 page tables.
4. **SMC Execution:** Execute the `smc #0` instruction with `r0=1`, `r1=phys_addr_of_context_id`, and `r2=phys_addr_of_scm_command`.

## Implementation in `lk2nd-v0id`

### `scm_elexec_call(paddr_t kernel_entry, paddr_t dtb_offset)`
- Located in `platform/msm_shared/scm.c`.
- Uses a `static` aligned `el1_system_param` to ensure the memory is resident and correctly formatted.
- Handles both legacy `scm_call` (AArch32 style) and `scm_call2` (ARMv8 SMC ID style) depending on what the TrustZone firmware reports as supported via `is_scm_armv8_support()`.

### `aboot.c` Integration
The final jump in `aboot.c` looks like this:

```c
platform_uninit();
arch_disable_cache(UCACHE);
#if ARM_WITH_MMU
arch_disable_mmu();
#endif
scm_elexec_call((paddr_t)kernel, tags_phys);
```

## Troubleshooting

- **Silent Hang at `SMC_JUMP_START`:** 
    - Often caused by the MMU being ON when the SCM call is made.
    - Can be caused by hardware peripherals (like SDHC) being in an "active" state that TrustZone considers unsafe for transition.
    - Ensure the Kernel load address is 2MB aligned (e.g., `0x80080000`).
- **Warm Reset/Reboot:**
    - TrustZone may reject the call if parameters are not flushed to memory (Cache issues).
    - Memory corruption of the `el1_system_param` block.
