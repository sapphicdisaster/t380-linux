#!/bin/bash
# flash_all.sh - Flash gta2swifi PostmarketOS images
#
# Usage:
#   ./scripts/flash_all.sh              - Flashes OS images via Fastboot
#   ./scripts/flash_all.sh --bootloader - Flashes lk2nd_v0id via Heimdall (Download Mode)
#
# Flashes the rootfs to 'userdata' and the boot image to 'system'.
# This follows the 'fastboot-bootpart' convention where lk2nd 
# looks for the boot partition in the 'system' slot.

IMAGES_DIR="$(cd "$(dirname "$0")/.." && pwd)/images"

if [ "$1" == "--bootloader" ]; then
    echo "--- Flashing lk2nd_v0id Bootloader ---"
    echo "Please ensure your device is in Samsung Download Mode (Power + Vol Down + Home)."
    echo "Waiting for device..."
    heimdall flash --BOOT "$IMAGES_DIR/lk2nd_v0id.img"
    echo "--- BOOTLOADER FLASH COMPLETE ---"
    echo "The device will reboot. Once it enters Fastboot mode, run this script without arguments to flash the OS."
    exit 0
fi

echo "--- Flashing Rootfs to Userdata ---"
fastboot flash userdata "$IMAGES_DIR/samsung-gta2swifi-root.img"

echo "--- Flashing Boot Image to System ---"
fastboot flash system "$IMAGES_DIR/samsung-gta2swifi-boot.img"

echo "--- FLASH COMPLETE, REBOOTING ---"
fastboot reboot
