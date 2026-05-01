# Flash Debug: Display Corruption During Flash

## Symptom
During `fastboot flash userdata`, the display framebuffer dissolves into colorful static (flicker/snow). Fastboot remains operational, but the visual state of the device is corrupted until a reboot.

## Observation (Feb 1, 2026)
This behavior is common on devices using `lk2nd` or continuous splash when the bootloader's flash implementation shares memory or resources with the display subsystem.

### Potential Root Causes
1.  **RAM Buffer Overlap:** Fastboot uses a large RAM buffer to stage sparse images (like `userdata`). If this buffer overlaps with the display framebuffer address (detected by `lk2nd` as being around `0xa8000000` or similar), the flash process will overwrite the pixel data.
2.  **Bus Saturation/IRQ Interference:** The heavy eMMC write activity during a multi-gigabyte flash might saturate the system bus or cause enough delay in the display controller's (MDP) fetch cycle to cause a synchronization failure.
3.  **Power Draw:** The peak power consumption of the eMMC during sustained writes might cause a minor voltage dip on the shared rails (like `LDO5` or `LDO6`) that the display panel is sensitive to, especially if it's in a low-power "splash" state.

## Log Analysis
To investigate, we pull the OEM log immediately after the corruption occurs to see if the bootloader reports any memory violations or resets.

### Flash Strategy (SM-T380)

- **`userdata` Partition:** We flash the full disk image (`images/samsung-gta2swifi.img`) to this partition. This image is a GPT-partitioned file that contains both the **boot** (kernel/initramfs) and **root** partitions for the OS.
- **`boot` Partition:** This physical partition houses the **lk2nd shim**. We **NEVER** flash to this partition during standard development cycles, as overwriting it would remove the bootloader shim required for mainline kernel support.

### Commands Used:
```bash
# Flash the full OS image to the userdata partition
fastboot flash userdata images/samsung-gta2swifi.img
fastboot reboot
```
