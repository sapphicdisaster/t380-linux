# RESUME INSTRUCTIONS: S2MM005 CCIC Firmware Flashing (2026-05-13)

## Current Status: Firmware Integrated & Flashing Logic Implemented
- **I2C & IRQ Verified**: Connectivity at `0x33` on Bus 4 is stable. IRQ 48 is requested and triggering upon commands.
- **Firmware Extracted**: Generated `s2mm005.bin` (29920 bytes) from vendor header `BOOT_FLASH_FW_BOOT5_GTA2S.h` using `extract_fw.py`.
- **Driver Updated**: Ported flashing routines (`s2mm005_flash_write`, `s2mm005_verify_flash`, etc.) and implemented `request_firmware_nowait()` callback in `linux-msm89x7/drivers/usb/typec/s2mm005.c`.
- **Package Integrated**: Updated `device-samsung-gta2swifi` APKBUILD to install the firmware to `/lib/firmware/usbpd/s2mm005.bin`.
- **IRQ Storm Fix**: Updated `s2mm005_irq` in `s2mm005.c` to read interrupt status register `0x0030` and clear the interrupt via command register `0x0010`.
- **Package Versioning**: Bumped `pkgrel` for `linux-postmarketos-qcom-msm8917` to 123 to ensure rebuild.

## Pending User Action
- **Full Rebuild & Install**: Run `./rebuild_all.sh step1 step3` to compile the updated driver and deploy the firmware to the device.

## Next Steps (Upon Completion)
1.  **Verify Firmware Load**:
    - Check `dmesg` for "Firmware loaded, size 29920. Starting flash process...".
    - Monitor "Flash status: 0xXX" to see if it transitions to `0x80` (FLASH_MODE_FLASH).
2.  **Monitor Flashing Progress**:
    - Look for "Starting flash write...", "Flashing... XX%", and "Verifying flash...".
    - Confirm "Writing trailer and finalizing..." followed by the hard reset.
3.  **Phase 4 (Role Detection & Extcon)**:
    - Once firmware is successfully flashed and running, implement role reporting via Extcon to enable VBUS boost.
4.  **Pending Code Changes**:
    - Finalize `s2mm005_hard_reset` with a post-reset `usleep_range(20000, 21000)` outside of the I2C locked section.