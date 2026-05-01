# lk2nd Continue Debug Research - 2026-04-26

## Context
The device crashes when trying to boot from storage (`fastboot continue`). We instrumented the final jump sequence in `aboot.c` with colors:
- **Yellow**: After cache flush
- **Red**: After cache disable
- **Light Blue**: After MMU disable

## Observation
The last color seen on the screen is **Red**, followed by a crash before **Light Blue** is shown.

## Analysis
The execution flow is:
1. `arch_disable_cache(UCACHE);`
2. `pixel_marker(0xFF0000); ramoops_marker("CACHE_DISABLED");` -> This **SUCCEEDS** (Red is visible).
3. `arch_disable_mmu();`
4. `pixel_marker(0x00A5FF); ramoops_marker("MMU_DISABLED");` -> This **FAILS** (Light Blue is not seen).

This indicates the crash happens either:
- **Inside `arch_disable_mmu()`**: While clearing the `CR_M` bit in `SCTLR`, or during the subsequent `dsb()`/`isb()` sequence.
- **During the transition from MMU ON to MMU OFF**: The CPU might fetch an invalid instruction due to pipeline syncing issues or execution address mismatch.
- **Inside `pixel_marker(0x00A5FF)` / `ramoops_marker`**: Because the MMU is now OFF, all physical memory accesses are treated as Strongly Ordered or Device memory by the ARM architecture. Unaligned accesses will cause a Data Abort. Furthermore, calling C functions involves stack operations, and calling `arch_clean_invalidate_cache_range` inside `pixel_marker` with caches disabled could also be causing an exception.

## Next Deterministic Debug Step
We need to determine if `arch_disable_mmu()` completes successfully or if the crash is strictly caused by the subsequent `pixel_marker` call.

To do this without relying on complex C functions (which might crash due to MMU-off memory access rules), we will use a **Raw Framebuffer Write** immediately after `arch_disable_mmu()`. 

We will inject a tight, aligned C loop that writes a distinct color (e.g., Orange `0xFF8000`) directly to the framebuffer physical address (`0xa8001000`) without any function calls, cache flushes, or stack pointer manipulation.

### Implementation Plan
In `lk2nd-stage1/app/aboot/aboot.c` in `boot_linux()`:

```c
#if ARM_WITH_MMU
	arch_disable_mmu();
#endif

	// RAW FRAMEBUFFER WRITE (MMU IS OFF - PHYSICAL ADDRESSING)
	// Write Orange (0xFF8000) directly to physical FB.
	// BGR format -> [0] = 0x00, [1] = 0x80, [2] = 0xFF
	volatile uint8_t *fb_raw = (volatile uint8_t *)0xa8001000;
	for (int i = 0; i < 4000; i++) {
		*fb_raw++ = 0x00; // B
		*fb_raw++ = 0x80; // G
		*fb_raw++ = 0xFF; // R
	}
```

If Orange appears, `arch_disable_mmu()` succeeded, and the crash was in `pixel_marker` or `scm_elexec_call`. If Orange does not appear, the crash is strictly inside `arch_disable_mmu()` or the immediate pipeline flush that follows it.

## Raw FB Test Results (2026-04-26)
The user performed the test. The final colors observed were **Red** followed by **Grey**. **Orange was not seen.**

This implies that execution reached the `Red` marker (caches disabled), but never successfully wrote Orange to the physical framebuffer. This points strongly to a failure *during* `arch_disable_mmu()` or the immediate pipeline flush that follows it.

### Ramoops Log Corruption
We extracted the `ramoops` log using `fastboot oem ramoops pmos && fastboot get_staged lk2nd_log.bin`. The output was highly unexpected:

```text
BOOT_LINUX_ENTRY
K:0x80000000 P:0x80000000 M:0x644d5241
FORCED_64_BIT_MODE
DT_UPDATE_DONE
ate_encoder
!168BGV
N4r60020ConstRegisterVisitorE
...
r600_translate_blend_function
evergreen_is_format_supported
...
[Massive list of foreign words and frequency counts]
```

**Interpretation:**
1.  The log correctly recorded events up to `DT_UPDATE_DONE`.
2.  The `CACHE_FLUSH_DONE`, `CACHE_DISABLED`, and `MMU_DISABLED` markers are completely missing.
3.  Instead of our markers, the buffer (`0xaf980000`) contains random garbage: Radeon/r600 DRM driver symbols and what looks like dictionaries from a completely different context (likely residual data in RAM from a previous boot or host machine transfer).
4.  **Critical Deduction**: The memory region `0xaf980000` is being overwritten or corrupted immediately after `DT_UPDATE_DONE`. The visual sequence still shows Red, meaning execution *does* continue past DT patching, but our `ramoops_marker` is either writing to the wrong place or being instantly overwritten.

### Next Steps: Ramoops Relocation and Validation
Before we can trust our debug markers, we must find a safe memory region that isn't being trampled by the payload decompressor or DTB patching process. 
1. We have relocated Ramoops to `0xaf9c0000` (512KB offset from the base of Block 2).
2. We have updated `util.c` and `aboot.c` to use this new address.
3. We will now re-run the Raw FB write test to see if we can get clean logs and observe the Orange marker.

## Final Isolation Strategy (Raw-Only Trace)
**Observation**: The device consistently crashes at the "Red" marker (Cache Disabled). 

**Technical Analysis**:
- Both `pixel_marker()` and `ramoops_marker()` call `arch_clean_invalidate_cache_range()`.
- Performing cache maintenance operations (like cleaning by MVA) on a disabled cache is architecturally hazardous and often leads to an undefined state or external abort.
- The "Red-Grey" crash sequence confirms that `pixel_marker(RED)` and `ramoops_marker("CACHE_DISABLED")` are likely the very instructions triggering the reboot.

**Next Deterministic Step**:
We will strip the final handover sequence of all complex C functions. We will use direct, raw, cache-less physical memory writes to the framebuffer to trace execution.

### Instrumented Execution Flow:
1. **Yellow Strip**: Drawn directly to physical FB *after* `arch_disable_cache(UCACHE)`.
2. **Orange Strip**: Drawn *inside* `arch_disable_mmu()` (before bit clear).
3. **Cyan Strip**: Drawn *inside* `arch_disable_mmu()` (after bit clear and critical `isb` barrier).
4. **Green Strip**: Drawn *after* returning to `aboot.c`.

This "naked" trace will definitively prove if the crash is caused by the diagnostic functions or the actual hardware transition.

## Ramoops Analysis: DT Patching Failure
**Observation**: The extracted ramoops log shows the following trace:
```
ERR_DT_MEM_OFF
DT_UPDATE_DONE
DT_FAIL_CODE:-1
```

**Technical Findings**:
- The error code `-1` corresponds to `FDT_ERR_NOTFOUND` in `libfdt`.
- The marker `ERR_DT_MEM_OFF` points exactly to:
  ```c
  ret = fdt_path_offset(fdt, "/memory");
  ```
- This confirms that the Device Tree being used (`golden-dt.img` or the one passed by lk2nd) does not contain a top-level `/memory` node.
- Since `lk2nd` requires this node to patch memory banks (critical for 64-bit handover), the boot process halts with a Red screen.

**Next Step**:
Modify `platform/msm_shared/dev_tree.c` to automatically create the `/memory` node using `fdt_add_subnode` if it is missing, rather than returning an error. This will make the patching process more robust against varying DTB structures.

## Breakthrough: Red Barrier Solved
**Observation**: The device no longer reboots during the handover. Instead, it displays a steady four-bar trace:
- **Orange**: `arch_disable_mmu` entry (MMU ON).
- **Cyan**: `arch_disable_mmu` exit (MMU OFF).
- **Yellow**: Caches disabled.
- **Green**: Returned to `aboot.c`.

**Technical Conclusion**:
- The **Red Barrier** crash was definitively caused by the Device Tree patching failure (missing `/memory` node).
- The MMU transition (32-bit physical mode) is stable and verified by the Green bar.
- The system now **hangs** inside `scm_elexec_call`. This is progress: we have moved from a hardware crash/reboot to a state where we are successfully reaching the final jump to TrustZone.

**Current Blocker: The scm_elexec_call Hang**
The system is sitting at the threshold of the 64-bit world. Potential causes for the hang:
1. **Entry Point Alignment**: The kernel is at `0x80000000`. We need to verify if this overlaps with TrustZone or other reserved regions.
2. **Tags Location**: `tags_phys` must be valid for the 64-bit kernel.
3. **TZ Compatibility**: `scm_elexec_call` might need specific parameters or a different SMC ID for this SoC (MSM8917/8937).

Next Step:
Research `scm_elexec_call` and `scm.c` to verify the SMC arguments and check for any architectural requirements (like specific CPU state) before the jump.

## Final Verification: Handover Stability
**Trace Analysis**:
- `DT_MEM_CREATED`: Success (Autonomously fixed missing memory node).
- `DT_CHOSEN_CREATED`: Success (Autonomously fixed missing chosen node).
- `TAGS_DONE` / `VB_DONE`: Success.
- `FINAL_JUMP_START`: Success.
- `CACHE_CLEAN_DONE`: Success.

**Conclusion**:
The execution is 100% stable through all C-code logic. The system successfully cleans all caches and reaches the threshold of the hardware transition. The hang occurs after `CACHE_CLEAN_DONE`, specifically at the TrustZone jump.

## Test Result (2026-04-26): SMC Parameters and dprintf Isolation

**Test Objective:** Verify if the hang in `scm_elexec_execute` is caused by passing virtual addresses (instead of physical) to TrustZone, or if calling `dprintf` with the MMU off is triggering a Data Abort.

**Execution:**
- Updated `scm.c` to use `PA((addr_t)&scm_elexec_param)` to ensure TrustZone receives the physical address of the parameters.
- Disabled `dprintf` in `scm_elexec_execute` to prevent MMU-off data aborts.
- Added raw framebuffer markers inside `scm_elexec_execute`: Magenta (Pink) at entry, Light Blue in the ARMv8 `scm_call2` path, and Orange in the legacy path.

**Observations:**
- **Visuals:** The user reported a new color phase: Orange, Cyan, Yellow, Green, Magenta, Blue.
- The appearance of Magenta and Blue confirms that execution successfully entered `scm_elexec_execute` and took the ARMv8 path.
- The system hung at Blue.

**Conclusion:**
- The system is hanging **inside** the `scm_call2` execution itself, or immediately before it, while inside the ARMv8 path.
- TrustZone is not returning an error to `aboot`; it is either stalling the CPU or forcing a silent reboot/hang before the call completes.
- **Next Step (Post-Maintenance):** Investigate `scm_call2` entry points and the SMC arguments being passed. Verify if `x1` (SMC args) or `x0` (SIP command) requires further adjustment for the `msm8917` platform-specific TrustZone.

## Test Result (2026-04-27): Kernel-Space Relocation - SUCCESS

**Test Objective:** Verify 32-to-64 bit transition by relocating the jump stub and parameters to standard HLOS memory (`0x80000000`).

**Execution:**
- Relocated enhanced ARM64 stub to `0x80000000`.
- Relocated `el1_system_param` to `0x80001000`.
- Updated SCM `x2` to point to `0x80001000`.
- Sequence observed: Orange -> Cyan -> Green -> Magenta -> Light Blue -> **Massive Block**.

**Observations:**
- **The 64-bit jump is WORKING.**
- The massive block appeared, confirming execution of the relocated ARM64 stub.
- The block appeared "grey with vertical rainbow/magenta bars," which is consistent with writing 32-bit pixel data from a 64-bit stub without accounting for the exact display stride/format (or a byte-ordering shift in 64-bit mode).
- Ramoops buffer was found to contain binary patterns (`ff00 ff80`), indicating that the diagnostic log region was likely overwritten or uninitialized in this state.

**Conclusion:**
The "Relocation" was the missing piece. TrustZone on the MSM8917/8937 likely has memory protection units (XPU) that prevent it from reading SCM parameters or jumping to code located within the bootloader's own memory range (`0x8F6xxxxx`). By moving the handover to `0x80000000`, we bypassed this restriction.

**Next Step:**
Now that the transition is proven, we will revert the stub and point the `elr` back to the actual kernel entry point, ensuring the kernel and its parameters are correctly placed in the verified `0x80000000` region.
