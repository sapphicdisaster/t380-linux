## 2026-04-30: Step 13 - USB Networking Recovery & Improvement (SUCCESS)
- **USB Networking Fixed**: Successfully restored stable USB networking by locking MAC addresses to `ba:ad:f0:0d:ca:fe` (Host) and `de:ad:be:ef:ca:fe` (Device). 
- **NetworkManager Conflict Resolved**: Added `99-unmanaged-usb0.conf` to prevent NetworkManager from tearing down the `usb0` interface during rootfs pivot.
- **Initramfs Patch**: Updated `postmarketos-initramfs` to support device-side MAC locking via `deviceinfo`.
- **Package Updates**: Added `xfce4-terminal` to `device-samsung-gta2swifi` dependencies.
- **Result**: **STABLE SSH ACCESS**. The device successfully boots to userspace and maintains connectivity at `172.16.42.1`.

## 2026-04-30: Ramoops Log Capture & Analysis
- **Success**: Captured full kernel log via Ramoops at `0xaf980000`.
- **Finding**: Confirmed `unl0kr` framebuffer acquisition error (code 7) is a non-blocking bug; UI and console are functional.
- **Finding**: Identified memory overlap between `other_ext_region` and `smem` as a potential stability risk.

## 2026-05-01: Step 16 - Standalone Boot & Performance Recovery

### Critical Findings & Fixes
1. **Memory Overlap (IPC Failure)**:
   - **Issue**: `other_ext_region@86100000` was defined as 7MB, overlapping with `smem@86300000` (the core Qualcomm IPC region).
   - **Impact**: Caused system-wide performance degradation (Load 10.0+), D-Bus timeouts, and TTY/PTMX deadlocks.
   - **Fix**: Shrunk `other_ext_region` to 2MB to clear the `smem` range.
2. **Ramoops Stabilization**:
   - **Issue**: Kernel was Oopsing (`memcpy_toio`) when writing to Ramoops because the memory wasn't formally reserved in the DTS.
   - **Fix**: Added `ramoops@af980000` (512KB) to the `reserved-memory` node in the DTS.
3. **Partition Priority Conflict**:
   - **Issue**: Ramoops (v146) showed `lk2nd` was booting from `wrp0p44` (System) instead of `wrp0p47` (Userdata), loading a stale, malformed DTB.
   - **Fix**: Erased the `system` partition (`fastboot erase system`) to force `lk2nd` to use the modern PMOS installation on `userdata`.

### Status
- **DTS**: Updated and ready for rebuild.
- **Internal Storage**: Cleaned of legacy artifacts.
- **Goal**: Achieve a standalone boot with sub-1.0 load average.

## 2026-05-01: Step 16 - Memory Shielding & IPC Restoration (SUCCESS)

### Final Memory Architecture
- **Accessible Block 1**: `0x80000000 - 0x859fffff` (System RAM).
- **Danger Zone Shield (Part A)**: `0x85a00000 - 0x86300000` (Reserved).
- **IPC Hole (Smem)**: `0x86300000 - 0x86400000` (Accessed by SoC driver).
- **Danger Zone Shield (Part B)**: `0x86400000 - 0x93000000` (Reserved).
- **Modem Shared Region**: `0x93000000 - 0x99000000` (Reserved).
- **The Great Shield**: `0x99000000 - 0xaf980000` (Reserved).
- **Ramoops**: `0xaf980000 - 0xaf9fffff` (Reserved).

### Results
- **Stability**: No more instant panics. The kernel properly respects the "Danger Zone" boundaries.
- **Performance**: Expected Load Average < 1.0 (to be confirmed once userspace settles).
