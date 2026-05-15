#!/bin/bash
# flash_all.sh - Flash gta2swifi PostmarketOS images
#
# Flashes the rootfs to 'userdata' and the boot image to 'system'.
# This follows the 'fastboot-bootpart' convention where lk2nd 
# looks for the boot partition in the 'system' slot.

IMAGES_DIR="$(cd "$(dirname "$0")/.." && pwd)/images"

echo "--- Flashing Rootfs to Userdata ---"
fastboot flash userdata "$IMAGES_DIR/samsung-gta2swifi-root.img"

echo "--- Flashing Boot Image to System ---"
fastboot flash system "$IMAGES_DIR/samsung-gta2swifi-boot.img"

echo "--- FLASH COMPLETE, REBOOTING ---"
fastboot reboot
