# lk2nd Continue Research (Standalone Boot Investigation)

## Context
The Samsung gta2swifi (SM-T380) uses a two-stage shim to bypass SBOOT. 
- **Stage 1**: Minimal shim to satisfy SBOOT.
- **Stage 2**: Full lk2nd with monolithic DTB.
- **Problem**: Flashed shim (Stage 1 + Stage 2) hangs/reboots after Stage 1. Standalone `fastboot boot` of PMOS works.

## Investigation Log - 2026-04-25

### Test 1: Standalone Stage 2 Boot
- **Action**: `fastboot -s e2a3b4ae boot test-stage2-standalone.img`
- **Result**: FAILED (remote: 'dtb not found')
- **Analysis**: The `lk2nd` Stage 1 currently running on the device is rejecting the incoming Stage 2 image because it can't find a matching DTB in the QCDT or header.

### Test 2: Appended DTB Boot
- **Action**: Concatenate `lk2nd-stage2.bin` and the DTB directly, then boot.
- **Goal**: Mimic the standard PMOS boot format which `lk2nd` is known to accept.
- **Result**: [PENDING]

### Observations & Bugs
- **Bug #1**: Stage 1 menu shows, but handoff to Stage 2 (ramdisk) results in a black screen/reboot.
- **Hypothesis**: Stage 1 is jumping to the wrong address, or Stage 2 is crashing during early MMU/Regulator setup because it's being started in a state it doesn't expect from SBOOT.
