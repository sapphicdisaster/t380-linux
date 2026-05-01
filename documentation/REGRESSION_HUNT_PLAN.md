# Regression Hunt Plan: Samsung gta2swifi (lk2nd-v0id)

## Objective
Identify the specific code change in `lk2nd-v0id` causing the `simplefb` display handover failure and subsequent 16s watchdog reboot on the Samsung gta2swifi by methodically reverting customizations back to the upstream `lk2nd-github` behavior.

## Current Status
- **Phase 1 (Cache Management):** Completed. Removed explicit `arch_clean_invalidate_cache_range` calls that were suspected of interfering with handoff.
- **Phase 2 (SCM Relocation):** Completed. Reverted `el1_system_param` to static BSS allocation, matching upstream and removing custom memory mapping dependencies.
- **Phase 3 (Display Shutdown):** Completed. Verified and ensured `target_display_shutdown()` behavior is consistent with upstream where necessary.
- **Reverted:** Forced 64-bit boot (`aboot.c`).
- **Reverted:** Dynamic `/memory` and `/chosen` node creation (`dev_tree.c`).

## Next Steps

### Verification
1. **Build:** Execute `./build-lk2nd-v0id.sh`.
2. **Flash:** Flash `standalone-pmos.img` using `heimdall`.
3. **Boot:** Monitor for `simplefb` handover and check Ramoops logs.
4. **Compare:** If boot still fails, compare behavior to the previous "blue screen" state.

### Potential Phase 4: Revert SDHCI Quiesce
- **Target:** `lk2nd-v0id/platform/msm_shared/sdhci.c` and `lk2nd-v0id/target/msm8952/init.c`
- **Action:** Remove the custom `sdhci_quiesce()` implementation and the call to it.
- **Rationale:** While intended to ensure a clean state, it might be disabling hardware that the kernel expects to be in a specific state or causing a hang during the final teardown.

## Verification
After each phase, we will:
1. Build `lk2nd-v0id`.
2. Flash using `heimdall`.
3. Boot and monitor logs via `fastboot oem ramoops pmos` and standard kernel `simplefb` output.
