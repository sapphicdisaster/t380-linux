#!/bin/bash
# rebuild_all.sh — modular build script for gta2swifi PostmarketOS
#
# Usage:
#   ./rebuild_all.sh            — run all steps
#   ./rebuild_all.sh step3      — run from step 3 onwards
#   ./rebuild_all.sh step3 step4  — run only steps 3 and 4
#
# Steps:
#   step0  — checksum both packages
#   step1  — sync DTS + build kernel, device, initramfs packages
#   step2  — zap chroots
#   step3  — install rootfs
#   step4  — export images

set -e

PMB="pmbootstrap -c /media/skye/Expanse/postmarket/pmbootstrap.cfg \
    -p /media/skye/Expanse/postmarket/pmbootstrap_work/pmaports \
    -w /media/skye/Expanse/postmarket/pmbootstrap_work/pmbootstrap"

# Determine which steps to run
if [ $# -eq 0 ]; then
    STEPS="step0 step1 step2 step3 step4"
else
    STEPS="$*"
fi

should_run() { echo "$STEPS" | grep -qw "$1"; }

# ── Step 0: Checksums ────────────────────────────────────────────────────────
if should_run step0; then
    echo "--- [step0] Checksumming packages ---"
    $PMB checksum linux-postmarketos-qcom-msm8917
    $PMB checksum device-samsung-gta2swifi
    $PMB checksum postmarketos-initramfs
fi

# ── Step 1: Build packages ───────────────────────────────────────────────────
if should_run step1; then
    echo "--- [step1] Syncing DTS ---"
    cp /media/skye/Expanse/postmarket/gta2swifi_pmos_manual.dts \
       /media/skye/Expanse/postmarket/linux-msm89x7/arch/arm64/boot/dts/qcom/msm8917-samsung-gta2swifi.dts
    cp /media/skye/Expanse/postmarket/gta2swifi_wcnss_pronto.dtsi \
       /media/skye/Expanse/postmarket/linux-msm89x7/arch/arm64/boot/dts/qcom/gta2swifi_wcnss_pronto.dtsi

    echo "--- [step1] Building kernel ---"
    $PMB --no-ccache build linux-postmarketos-qcom-msm8917 --force \
        --src=/media/skye/Expanse/postmarket/linux-msm89x7

    echo "--- [step1] Building device package ---"
    $PMB --no-ccache build device-samsung-gta2swifi --force

    echo "--- [step1] Building OSK/initramfs packages ---"
    $PMB build postmarketos-initramfs --force

    echo "--- [step1] Building Python3/py3 conflict overrides ---"
    $PMB build --arch aarch64 py3-libevdev --force
    $PMB build --arch aarch64 py3-udev --force
fi

# ── Step 2: Zap ──────────────────────────────────────────────────────────────
if should_run step2; then
    echo "--- [step2] Zapping chroots ---"
    $PMB zap
fi

# ── Step 3: Install ──────────────────────────────────────────────────────────
if should_run step3; then
    echo "--- [step3] Installing rootfs ---"
    $PMB install --password "4411"
fi

# ── Step 4: Export ───────────────────────────────────────────────────────────
if should_run step4; then
    echo "--- [step4] Exporting images ---"
    $PMB export /media/skye/Expanse/postmarket/images/
fi

echo "--- DONE ---"