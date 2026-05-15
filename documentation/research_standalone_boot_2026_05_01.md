# Research: Standalone Boot Failure (ERR_DT_MEM_OFF) - 2026-05-01

## Objective
Identify why `fastboot boot` (manual handover) works while `fastboot continue` (lk2nd storage boot) fails with `ERR_DT_MEM_OFF` in Ramoops.

## Current Hypotheses
1. **DTB Placement Conflict**: `lk2nd` might be placing the DTB at an offset that conflicts with the kernel's decompression or execution address when loading from disk.
2. **extlinux.conf Discrepancy**: The command line or DTB path in `extlinux.conf` might differ from the manual `fastboot boot` command, or it might be trying to load a DTB that `lk2nd` doesn't like.
3. **Tags Offset Conflict**: `deviceinfo_flash_offset_tags` might be set to a value that `lk2nd` treats as "out of bounds" or "misaligned" for this specific memory map.
4. **lk2nd Memory Map Drift**: When loading from disk, `lk2nd` might be using a slightly different memory layout than when receiving a boot image over USB.

## Diagnostic Data

### extlinux.conf (Targeting)
- [ ] Read `/boot/extlinux/extlinux.conf` from device.
- [ ] Compare `APPEND` line with the successful manual cmdline.
- [ ] Verify `FDT` path.

### Memory Map Audit
- [ ] Check `deviceinfo` offsets.
- [ ] Compare offsets against `MEMORY_MAP.md`.

### Ramoops (v146) Trace
```
JUMPING_TO_KERNEL
ERR_DT_MEM_OFF
```
This error in `lk2nd` (specifically in `aboot.c` or `lk2nd` handover logic) usually means the calculated address for the DTB is either 0 or outside the allowed range defined in `lk2nd`.

## Investigation Log
- **2026-05-01**: Successfully verified stable USB networking and UI.
- **2026-05-01**: Attempted to read `extlinux.conf` via SSH; command stalled. 

## 2026-05-01: Memory Shielding Success
- **Hypothesis Verified**: The instant panics were caused by the kernel attempting to use forbidden "Danger Zone" RAM as general System RAM.
- **Fix Verified**: The "Great Shield" (`0x99000000 - 0xaf980000`) combined with surgical splits around `smem` has stabilized the boot process.
- **Next Step**: Verify Load Average and standalone boot handover again now that the kernel is stable.
