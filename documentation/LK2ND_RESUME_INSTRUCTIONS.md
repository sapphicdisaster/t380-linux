# LK2ND Resume Instructions: Standalone Storage Boot (Samsung gta2swifi)

## Project Status: Regression Hunt (2026-04-30)
We are currently performing a methodical regression hunt by reverting custom `lk2nd-v0id` modifications back to upstream `lk2nd` behavior to identify the cause of the display handover failure.

### Recently Reverted (Regression Hunt)
- **SCM Parameter Relocation (Reverted)**: Restored static `.bss` allocation for `el1_system_param`. Removed explicit relocation to `0x833ff000`.
- **Cache Management (Reverted)**: Removed explicit `arch_clean_invalidate_cache_range` calls in `boot_linux` and `scm_elexec_call` that were not in upstream.
- **Display Shutdown (Reverted)**: Restored standard display shutdown behavior in `aboot.c`.
- **Address Alignment**: Confirmed `0x80000000` as the baseline kernel address.

### Current State & Active Blocker
The device still exhibits a blue screen and reboots after 16 seconds. We are verifying if these reversions restore the display handover or change the failure mode.

## Next Steps: Verification
1. **Rebuild**: `./build-lk2nd-v0id.sh`
2. **Flash**: `heimdall flash --BOOT standalone-pmos.img`
3. **Analyze**: Check Ramoops for `JUMPING_TO_KERNEL` and `SMC_JUMP_START`.

## Diagnostics & Retrieval
To retrieve the execution trace after a hang:
1. Reboot to fastboot.
2. Run the retrieval sequence:
   ```bash
   # 1. Clear for next run (BEFORE boot)
   fastboot oem ramoops zap
   
   # 2. Boot and wait for hang
   fastboot continue
   
   # 3. Retrieve (AFTER reboot)
   fastboot oem ramoops pmos && fastboot get_staged ramoops.bin && strings ramoops.bin | grep -aiE "BIO_MMC_REG|SCAN_START|BOOT_START|LOADING|JUMPING|BOOT_LINUX|DT_|TAGS|VB_|TARGET_|PLATFORM_|FINAL_|JUMP:|SMC_JUMP_START|K:0x|Linux version"
   ```

## Development Workflow
Use the **v0id (standalone)** build path.
```bash
./build-lk2nd-v0id.sh
```

## Reference Files
- `REGRESSION_HUNT_PLAN.md`: Current step-by-step hunt strategy.
- `lk2nd-v0id/platform/msm_shared/scm.c`: Recently reverted SCM logic.
- `lk2nd-v0id/app/aboot/aboot.c`: Core boot sequence and cache handling.

---

# Historical Breakthroughs (Now being selectively reverted for hunt)
- **eMMC Partition Discovery**: `lk2nd` probes `/boot/extlinux/` on eMMC.
- **Hard Quiesce Implemented**: Added `sdhci_quiesce()` (Candidate for Phase 4 reversion).
- **Ramoops Marker Safety**: Conditional cache flushes for markers.


---

# Historical Archive (Old project status)

## Project Status: The "Absolute Threshold" Reached (2026-04-28)
We have successfully reached the final hardware transition point. The system now completes all `lk2nd` logic in physical mode and enters TrustZone for the AArch64 jump.

### Archive Breakthroughs (Solved)
- **SMC Handover Verified**: Ramoops confirmed `SMC_JUMP_START` (when using 0x80080000).
- **Smoking Gun Solved**: Parameters relocated to `0x833ff000`.
- **Memory Alignment Parity**: `extlinux.c` matched `fastboot boot` (Tags 0x83400000, Ramdisk 0x83600000).
- **Red Barrier Solved**: Missing `/memory` node handled.
