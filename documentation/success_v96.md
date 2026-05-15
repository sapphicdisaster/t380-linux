# Success Report - v96 (Login Shell Reached!)

## Major Milestone
On Sunday, February 22, 2026, we successfully reached the **postmarketOS login shell** on the Samsung Galaxy Tab A 8.0 (2017) (gta2swifi/msm8917).

## Achievements
1.  **Banding Resolved:** Fixed the visual distortion by reverting the framebuffer width to 800px and stride to 2400 in the DTS.
2.  **DRM Conflict Solved:** Effectively disabled the conflicting `msm` DRM driver using `initcall_blacklist=msm_drm_register`.
3.  **Kernel Stability:** The kernel now boots completely through the pmOS initramfs stages and reaches the final systemd target.
4.  **Visual Verification:** The device screen displays the standard pmOS login prompt ("samsung-gta2swifi login:").

## Current Status
- **Display:** Working via `simple-framebuffer`.
- **Keyboard/Input:** Not working (Touchscreen driver `stmfts` failing to probe with error -110).
- **USB Network:** Not initialized (UDC core reports "Resource busy").

## Next Steps
- **USB Gadget:** Investigate the `ci_hdrc` probe and UDC availability to enable SSH access.
- **Input:** Fix the `stmfts` touchscreen driver (I2C timeout/regulator issues).
- **Audio/WiFi/Sensors:** Remaining hardware enablement.

**DTS Backup:** `gta2swifi_pmos_manual_centered_success.dts` updated with this working configuration.
