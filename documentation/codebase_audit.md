# Codebase Audit: lk2nd-v0id vs. Upstream (2026-04-29)

## Executive Summary
An exhaustive audit was performed comparing `lk2nd-v0id` against the archived `lk2nd-github` upstream. The goal was to ensure no critical stability logic or hardware initializations were stripped during the specialization of `v0id` as a shim.

## Findings by Category

### 1. Platform & Shared Drivers (`platform/msm_shared/`)
- **SCM Logic:** 
    - `v0id` originally split the 64-bit handover into setup/execute phases. This has been reverted to the upstream-style atomic `scm_elexec_call` for stability.
    - All core SCM transport functions (`scm_call`, `scm_call2`) are identical to upstream.
- **SDHCI/MMC:**
    - `v0id` contains improved diagnostic logging for MMC timeouts.
    - `sdhci.c` in `v0id` avoids a potential hard-hang on power-up by signalling the power event for diagnostics instead of waiting indefinitely.
    - **Note:** Neither upstream nor `v0id` implement an `sdhci_uninit` function.
- **Regulators:**
    - `v0id` includes expanded LDO definitions (LDO7-10, 16, 19-23) required for the MSM8917/T380 PMIC configuration. Upstream is missing these.

### 2. Architecture (`arch/arm/`)
- **MMU Disable:** 
    - `v0id`'s `arch_disable_mmu()` includes an `isb` (Instruction Synchronization Barrier) and pipeline flush. This is a critical stability addition missing in upstream that prevents race conditions during the transition to physical addressing.

### 3. lk2nd Core & Boot Logic (`lk2nd/`)
- **Shim Logic:**
    - `v0id` contains logic to handle missing ramdisk/tags pointers from SBOOT (Samsung's primary bootloader), ensuring a fallback to `0x82000000` for Stage 2.
- **Boot FS Scanning:**
    - `v0id` adds `ramoops_marker` instrumentation throughout `boot.c` and `extlinux.c` to provide visibility into the transition process.

## Conclusion
`lk2nd-v0id` is a superior implementation for the MSM8917/T380 target. It contains all relevant upstream stability fixes plus target-specific power management and diagnostic improvements. The transition hang is confirmed NOT to be a result of missing upstream code.

## Recommendations
- **Maintain the `isb` in `mmu.c`**: It is technically more correct for AArch32->AArch64 transitions.
- **Keep Regulator changes**: Required for T380 peripheral power.
- **Focus on SDHC2 State**: Since neither version "uninits" SDHC, the fact that `v0id` initializes it during eMMC boot is the primary suspect for the transition hang.
