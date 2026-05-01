# Ramoops Analysis - v111 (2026-02-25)

## Summary
The kernel successfully reached userspace (`systemd`), but USB connectivity remains down on the host. The log shows that the Pericom mux was initialized, but there are no further USB events (like Link Up) after the initial gadget setup.

## Key Findings

### 1. USB & Pericom Mux
- **Regulator**: `[    0.070220] pericom-en enforce active low on GPIO handle`.
    - Confirmation: The `pericom_en` regulator node was processed, and it enforced the "active low" polarity for GPIO 131.
- **Controller**: `[    1.920164] ci_hdrc_msm_probe: starting probe for /soc@0/usb@78db000` ... `[    1.932827] ci_hdrc_msm_probe: success`.
    - The controller and its 2 clocks are successfully initialized.
- **Gadget Setup**: `[    3.431520] [pmOS-rd]: Setting up USB gadget through configfs`.
    - The initramfs successfully configured the NCM gadget.
- **MISSING**: No "Link Up" or "High Speed" messages. No VBUS interrupts detected.

### 2. Touchscreen (stmfts)
- **Status**: NO MENTION in this log.
- **Inference**: Since the log ends shortly after `systemd` start, and `grep` for `stmfts` returned nothing, it's possible the driver didn't even attempt to probe, or it failed silently/differently than in v110.

### 3. Display / Framebuffer
- **Error**: `[    3.567838] [pmOS-rd]: tfb_acquire_fb() failed with error code: 7`.
    - This explains why there's no visual shell; the initramfs failed to acquire the framebuffer. 
    - However, `simpledrm` was initialized: `[    1.630854] [drm] Initialized simpledrm 1.0.0 for a80006a8.framebuffer on minor 0`.

### 4. Storage / GPT
- **GPT Mismatch**: `[    5.306611] GPT:Primary header thinks Alt. header is not at the end of the disk.`
    - This is due to the image being flashed to a larger partition (`userdata`). The initramfs attempted to fix this.
- **Mount Success**: Both `boot` and `root` were successfully mounted from `loop0` (the monolithic image).

## Hypotheses for USB Failure
1. **USB Hub Reset**: We drove GPIO 100 HIGH for `usb_hub_en`. If it's active-low reset, it should be LOW.
2. **Pericom Mux State**: Even with the regulator "enabled", the mux might be in the wrong mode (e.g., UART instead of USB) if it requires specific CC logic we haven't implemented.
3. **VBUS Power**: `reg_vbus_fixed` is present, but if the hardware requires a physical pull-up on a specific pin to "see" the host, we might be missing it.

## Next Steps
- Try flipping `usb_hub_en` (GPIO 100) polarity or driving it LOW.
- Check `gta2swifi_pmos_manual.dts` for the `usb_hub_en` polarity.
- Inspect the `stmfts` node again to see why it didn't show up in logs.
