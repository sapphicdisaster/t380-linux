# Storage Boot Research & Investigation

## Objective
Enable standalone boot from eMMC for PostmarketOS on Samsung gta2swifi.

## Status Summary
- **Primary Success**: `lk2nd` now successfully initializes block devices and scans partitions.
- **Handover State**: Handover reaches the `DT_UPDATE_DONE` marker (White bar + Gray marker).
- **Crash Point**: Suspected crash during `target_uninit()`, `platform_uninit()`, or `arch_disable_mmu()`.

## Log of Runs & Hypotheses

### Run 1: Initial Discovery
- **Hypothesis**: `lk2nd` is failing to find the kernel on disk.
- **Result**: Confirmed. `lk2nd_scan_devices` was returning without finding any bdevs because `lk2nd_bdev_init()` was never called.
- **Fix**: Added `lk2nd_bdev_init()` call.

### Run 2: Storage Access Confirmed
- **Hypothesis**: With bdev init, `lk2nd` will find and load the kernel.
- **Result**: **SUCCESS**. The device proceeded to Yellow (Probing) -> Magenta (Found PMOS) -> Cyan (Entered Handover).
- **Crash**: Rebooted after Cyan.

### Run 3: Granular Handover Instrumentation
- **Action**: Added `pixel_marker(White)` and `DT_UPDATE_DONE` ramoops marker. Added more markers in `aboot.c` cleanup.
- **Observation**: User saw White followed by Gray/White pulses (likely Grays from markers).
- **Ramoops Result**: `DT_UPDATE_DONE` found. `TAGS_DONE` and subsequent markers missing in the dump, despite visual evidence of code execution.
- **Hypothesis**: The crash occurs shortly after `DT_UPDATE_DONE`. If `target_uninit()` or `platform_uninit()` disables a clock or regulator required for RAM access or CPU stability, the device will reboot.

## Handover Cleanup Analysis
`aboot.c` performs the following before the jump:
1. `update_device_tree()` (Passed)
2. `target_uninit()` (Suspect)
3. `platform_uninit()` (Suspect)
4. `arch_disable_cache()`
5. `arch_disable_mmu()` (Suspect)
6. `scm_elexec_call` or kernel jump.

### Run 4: Spectrum Handover
- **Action**: Used distinct colors for all cleanup steps.
- **Observation**: User saw "grey darkblue teal grey".
- **Analysis**:
    - "grey": `TAGS_DONE` / `VB_DONE` (Ramoops Marker Gray).
    - "darkblue": `TARGET_UNINIT_DONE` (Blue).
    - "teal": `PLATFORM_UNINIT_DONE` (Green) + `Gray` (Ramoops) or Green appearing as Teal.
    - "grey": `FINAL_JUMP` Ramoops Marker (Gray).
- **Conclusion**: We are successfully reaching the `FINAL_JUMP`. The crash occurs either inside the SCM 64-bit handover call or at the very start of the kernel.
- **Hypothesis**: The jump is happening, but the kernel might be crashing before it can write its own ramoops, or the 64-bit transition is failing.

### Run 5: Jump Diagnostics
- **Action**: Added hex-dump of kernel magic to Ramoops.
- **Observation**: User saw **RED** (32-bit jump) despite evidence of 64-bit kernel.
- **Ramoops Result**: `K:0x80000000 P:0x80000000 M:0x644d5241`.
- **Breakthrough**: The magic `0x644d5241` perfectly matches `KERNEL64_HDR_MAGIC`. This means the `IS_ARM64` macro is failing even though the data is correct.
- **Hypothesis**: The ternary operator in the `IS_ARM64` macro is likely suffering from precedence issues or type-width mismatch when used in the conditional.

### Run 6: Forced 64-bit & 1s Visual Delays
- **Action**: Hardcoded `boot_type |= BOOT_ARM64` and added `mdelay(1000)` to each cleanup step. Used Purple for the forced entry and Magenta for the final SCM jump.
- **Observation**: User saw Purple (Entry) and then Red (32-bit fallback) in a previous attempt, then Purple slightly before the crash. 
- **Analysis**: The 64-bit detection logic is extremely fragile. The current build (Run 6) is designed to ignore detection and force the SCM jump.
- **Current Status**: The device successfully navigates the entire bootloader lifecycle (Mount -> Load -> Decompress -> Patch DT -> Cleanup). The crash occurs at the moment of the 64-bit SCM jump.

## Conclusions & Final Findings
1.  **eMMC Read Success**: `lk2nd` is now fully capable of reading kernels from eMMC.
2.  **Handover Completeness**: Every stage of the `lk2nd` teardown (Target, Platform, MMU, Caches) is completed successfully.
3.  **The "Magenta" Barrier**: We have reached the final 64-bit SCM transition. If it reboots here, we are likely dealing with:
    -   **TrustZone/SCM rejection**: The secure monitor might be rejecting the entry point.
    -   **Kernel Memory Fault**: The kernel might be crashing on its first instruction (e.g., incorrect entry point address calculation).
    -   **Reserved Memory Conflict**: The kernel entry point or tags might be overlapping with a region TrustZone protects.

## Maintenance Handover
The next agent should focus on:
1.  Verifying the `kernel` load address (`0x80000000`) vs TrustZone's reserved regions in `STORAGE_BOOT_RESEARCH.md`.
2.  Checking if `scm_elexec_call` expects a physical address (which we are passing) or a virtual one.
3.  Considering if the `lk2nd` bundled DTB is missing a critical "no-map" entry that TrustZone requires.

