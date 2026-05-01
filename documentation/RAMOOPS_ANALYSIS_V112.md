# Ramoops Analysis - v112 (2026-02-25)

## Summary
The "proper" boot test with full command line reached the `postmarketos-ondev` (Initial Setup) screen, but USB still failed to establish a link. `stmfts` (Touchscreen) is completely absent from the log.

## Key Findings

### 1. Missing Drivers
- **Touchscreen (stmfts)**: Not a single mention in the kernel log. 
    - *Hypothesis*: The I2C bus it's on (`i2c-11`) is initialized, but the device doesn't probe. This could be due to missing power from a MUIC regulator or the MUIC itself (`i2c-4`) not being set up to allow I2C passthrough.
- **USB PHY/Link**: `ci_hdrc_msm` probes successfully at `[    2.130575]`, but no "Link Up" occurs.
    - *Hypothesis*: Physical path is blocked. GPIO 100 (Hub) or GPIO 131 (Pericom) state is incorrect for host-to-device communication.

### 2. File System / GPT
- **Resize Success**: `[   10.746115] [pmOS-rd]: The filesystem on /dev/loop0p2 is now 2710518 (4k) blocks long.`
    - The initramfs successfully resized the monolithic rootfs to fill the `userdata` space.

### 3. Display
- **Blacklist Effective**: The `initcall_blacklist=msm_drm_register` worked as intended. The "fetching" console is likely rendered by `simpledrm`.
- **tfb Error**: `tfb_acquire_fb() failed with error code: 7`. This is standard when the DRM driver is disabled and we're relying on the bootloader's splash.

## Strategy: Invert USB Hub Power
The current `usb_hub_en` is `enable-active-high` on GPIO 100. Many Samsung devices use an active-low reset or enable for the hub. 

### Change:
- In `gta2swifi_pmos_manual.dts`:
    - Remove `enable-active-high` from `usb_hub_en`.
    - Change GPIO flag to `GPIO_ACTIVE_LOW`.
    - (Optional) Check if `pericom_en` needs similar inversion (it's currently active-low).

## Next Steps
1. Modify `gta2swifi_pmos_manual.dts` to invert `usb_hub_en`.
2. Rebuild and test.
