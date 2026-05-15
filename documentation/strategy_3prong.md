# 3-Prong Victory Strategy

To achieve a debuggable and functional system, we must solve three independent failures.

## Prong 1: Stable Ramoops (The "Eyes")
**Goal**: Get clean, uncorrupted kernel logs from userspace reboots.
- **Action**: Add `ramoops` to the `reserved-memory` node in DTS with the `no-map` property.
- **Action**: Fix the `other_ext_region` overlap to prevent memory corruption at boot.
- **Outcome**: 100% reliable logs to diagnose Prongs 2 and 3.

## Prong 2: Working Touchscreen (The "Hands")
**Goal**: Interact with the device UI directly.
- **Status**: Silent. No probe.
- **Action**: Verify `i2c-11` (GPIO 6/7) configuration.
- **Action**: Check MUIC (`i2c-4`) for any power-gate or passthrough setting.
- **Action**: Ensure `stmfts` driver is actually enabled in the kernel config (verify `CONFIG_TOUCHSCREEN_STMFTS`).
- **Outcome**: On-device interaction.

## Prong 3: Working USB Link (The "Bridge")
**Goal**: SSH access and `dmesg` streaming.
- **Status**: `ci_hdrc` probes but is "blind" to the host.
- **Action**: Re-verify physical trace/schematic for USB Hub enable. (GPIO 100? GPIO 131? GPIO 129?).
- **Action**: Check USB PHY status in `/sys/kernel/debug/usb` (if reachable).
- **Action**: Experiment with `dr_mode` and VBUS detection logic.
- **Outcome**: Full development access via `ssh`.

## Next Immediate Steps
1. Apply DTS Reservation for Ramoops.
2. Verify `CONFIG_TOUCHSCREEN_STMFTS` in kernel config.
3. Research SM-T380 MUIC/USB routing specifics.
