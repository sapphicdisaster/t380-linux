#!/bin/bash
# rebuild_authoritative.sh - Authoritative Kernel Reconstruction Protocol
# Optimized for Direct-Path Injection and Nuclear Brute-Force Sync.

set -e

# --- CONFIGURATION ---
PMB_BIN="pmbootstrap -c /media/skye/Expanse/postmarket/pmbootstrap.cfg -p /media/skye/Expanse/postmarket/pmbootstrap_work/pmaports -w /media/skye/Expanse/postmarket/pmbootstrap_work/pmbootstrap"
KERNEL_SRC="/media/skye/Expanse/postmarket/linux-msm89x7"
PACKAGES_DIR="/media/skye/Expanse/postmarket/pmbootstrap_work/pmbootstrap/packages"
CHROOT_NATIVE="/media/skye/Expanse/postmarket/pmbootstrap_work/pmbootstrap/chroot_native"
IMAGES_DIR="/media/skye/Expanse/postmarket/images"

# Current pkgrels from APKBUILDs
KERNEL_REL="66"
DEVICE_REL="84"

echo "[0/6] CLEARING STALE MOUNTS..."
$PMB_BIN shutdown
echo "All chroots and mounts unlinked."

echo "[1/6] CLEANING PREVIOUS BUILD STATE..."
$PMB_BIN chroot -- rm -rf /home/pmos/.ccache
$PMB_BIN chroot -- rm -rf /home/pmos/build/src 
$PMB_BIN chroot -- rm -rf /tmp/pmbootstrap-local-source-copy

# NUCLEAR WIPE: Clear stale distfiles to ensure fresh source
sudo rm -rf "$PACKAGES_DIR"/../cache_distfiles/linux-postmarketos-qcom-msm8917*
sudo rm -rf "$PACKAGES_DIR"/../cache_distfiles/device-samsung-gta2swifi*

# ARCHITECTURAL RE-LINK PROTECTION: Kill host and chroot objects (.o and .ko)
cd "$KERNEL_SRC"
rm -f drivers/net/wireless/ath/wcn36xx/*.o
rm -f drivers/net/wireless/ath/wcn36xx/*.ko

# Search and destroy in chroot build areas
$PMB_BIN chroot -- find /home/pmos/build -name "smd.o" -delete 2>/dev/null || true
$PMB_BIN chroot -- find /home/pmos/build -name "main.o" -delete 2>/dev/null || true
$PMB_BIN chroot -- find /home/pmos/build -name "wcn36xx.ko" -delete 2>/dev/null || true

echo "Internal caches obliterated and WCN36XX objects/modules purged."

echo "[2/6] EXECUTING KERNEL BUILD AND SOURCE INJECTION..."
# pmbootstrap build --src handles the sync from host to chroot automatically.
$PMB_BIN --no-ccache build linux-postmarketos-qcom-msm8917 --src="$KERNEL_SRC" --force
$PMB_BIN --no-ccache build device-samsung-gta2swifi --force

echo "[3/6] BRIDGING REPOSITORY SILOS (Edge -> systemd-edge)..."
sudo mkdir -p "$PACKAGES_DIR"/systemd-edge/aarch64/

# Locate the absolute newest APKs by modification time
LATEST_APK=$(ls -t "$PACKAGES_DIR"/edge/aarch64/linux-postmarketos-qcom-msm8917-*-r${KERNEL_REL}.apk 2>/dev/null | head -n 1)
LATEST_DEVICE_APK=$(ls -t "$PACKAGES_DIR"/edge/aarch64/device-samsung-gta2swifi-*-r${DEVICE_REL}.apk 2>/dev/null | head -n 1)

if [ -z "$LATEST_APK" ]; then
    echo "ERROR: Could not find kernel APK in $PACKAGES_DIR/edge/aarch64/"
    exit 1
fi

echo "IDENTIFIED NEWEST APK: $(basename "$LATEST_APK")"

# PRE-INSTALL INTEGRITY CHECK (Two-Stage Built-in Absence & Module Presence)
echo "VERIFYING COMPILER OUTPUT BEFORE INSTALL..."

# 1. ABSENCE CHECK: Ensure driver is NOT built into the kernel binary
if tar -xOf "$LATEST_APK" boot/vmlinuz 2>/dev/null | zgrep -q "WCN36XX-LIVE-v66"; then
    echo "CRITICAL: String (WCN36XX-LIVE-v66) found in vmlinuz! Driver is still built-in."
    exit 1
fi
echo "ABSENCE PASSED: Driver is no longer built-in."

# 2. PRESENCE CHECK: Confirm driver is correctly built as a module
if tar -xOf "$LATEST_APK" lib/modules/6.17.8-msm8917/kernel/drivers/net/wireless/ath/wcn36xx/wcn36xx.ko 2>/dev/null | grep -q "WCN36XX-LIVE-v66"; then
    echo "MODULE PRESENCE PASSED: WCN36XX-LIVE-v66 identified in wcn36xx.ko."
else
    echo "CRITICAL: String (WCN36XX-LIVE-v66) NOT found in wcn36xx.ko!"
    exit 1
fi

# 3. MARKER CHECK 
if tar -xOf "$LATEST_APK" lib/modules/6.17.8-msm8917/kernel/drivers/net/wireless/ath/wcn36xx/wcn36xx.ko 2>/dev/null | grep -q "PHASE-13-LIVE"; then
    echo "ARCH-CHECK PASSED in wcn36xx.ko."
else
    echo "CRITICAL: ARCH-CHECK marker NOT found in wcn36xx.ko!"
    exit 1
fi

sudo cp -f "$LATEST_APK" "$PACKAGES_DIR"/systemd-edge/aarch64/
sudo cp -f "$LATEST_DEVICE_APK" "$PACKAGES_DIR"/systemd-edge/aarch64/

# Fix ownership so pmbootstrap's internal 'pmos' user can index them
sudo chown -R 12345:12345 "$PACKAGES_DIR"/systemd-edge/
echo "Silo bridged and permissions aligned."

echo "[4/6] RE-INDEXING AUTHORITATIVE POOL..."
$PMB_BIN index

echo "[5/6] EXECUTING SURGICAL INSTALL..."
$PMB_BIN install --password "4411"

echo "[6/6] EXPORTING FINAL IMAGES..."
$PMB_BIN export "$IMAGES_DIR"

echo "------------------------------------------------------------"
echo "VERIFYING FINAL BINARY INTEGRITY IN ROOTFS..."
ROOTFS_DIR="$PACKAGES_DIR"/../chroot_rootfs_samsung-gta2swifi
if [ -d "$ROOTFS_DIR" ]; then
    # Search for the string in boot/ and lib/modules/
    STRINGS_ROOTFS=$(sudo grep -ar "ARCH-CHECK" "$ROOTFS_DIR/boot" "$ROOTFS_DIR/lib/modules" 2>/dev/null | head -n 1 || true)
else
    echo "ERROR: Final rootfs chroot not found at $ROOTFS_DIR"
    exit 1
fi

if [ -n "$STRINGS_ROOTFS" ]; then
    echo "SUCCESS: Instrumentation present in final rootfs: $STRINGS_ROOTFS"
    echo "FLASH AUTHORIZED."
else
    echo "FAIL: APK was good, but ROOTFS is stale. Indexing/Install desync."
fi
