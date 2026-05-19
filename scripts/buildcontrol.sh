#!/bin/bash
# buildcontrol.sh — task-based build orchestrator for gta2swifi
#
# Usage:
#   ./buildcontrol.sh            — run all tasks in default order
#   ./buildcontrol.sh zap build  — run specific tasks in order
#
# Tasks:
#   zap      — shutdown and clear build chroots (CLEAN STATE)
#   checksum — update APKBUILD sha512sums
#   sync     — copy manual DTS/DTSI to kernel tree
#   index    — refresh package index
#   build    — compile kernel and device packages
#   install  * generate rootfs and initramfs
#   export   — copy images to ./images/

set -e

PMB="pmbootstrap -c $WORKSPACE_ROOT/pmbootstrap.cfg \
    -p $WORKSPACE_ROOT/pmbootstrap_work/pmaports \
    -w $WORKSPACE_ROOT/pmbootstrap_work/pmbootstrap"

# Default tasks if no arguments provided
TASKS=${*:-"zap checksum sync index build install export"}

for TASK in $TASKS; do
    case $TASK in
        zap)
            echo "--- [zap] Shutting down and clearing chroots ---"
            $PMB shutdown
            $PMB zap
            ;;
        checksum)
            echo "--- [checksum] Updating APKBUILD hashes ---"
            $PMB checksum linux-postmarketos-qcom-msm8917
            $PMB checksum device-samsung-gta2swifi
            $PMB checksum postmarketos-initramfs
            ;;
        sync)
            echo "--- [sync] Propagating DTS to kernel tree ---"
            cp $WORKSPACE_ROOT/gta2swifi_pmos_manual.dts \
               $WORKSPACE_ROOT/linux-msm89x7/arch/arm64/boot/dts/qcom/msm8917-samsung-gta2swifi.dts
            cp $WORKSPACE_ROOT/gta2swifi_wcnss_pronto.dtsi \
               $WORKSPACE_ROOT/linux-msm89x7/arch/arm64/boot/dts/qcom/gta2swifi_wcnss_pronto.dtsi
            ;;
        index)
            echo "--- [index] Refreshing package repository index ---"
            $PMB index
            ;;
        build)
            echo "--- [build] Compiling packages ---"
            $PMB --no-ccache build linux-postmarketos-qcom-msm8917 --force \
                --src=$WORKSPACE_ROOT/linux-msm89x7
            $PMB --no-ccache build device-samsung-gta2swifi --force
            $PMB build postmarketos-initramfs --force
            # Rebuild helper packages
            $PMB build --arch aarch64 py3-libevdev --force
            $PMB build --arch aarch64 py3-udev --force
            $PMB index
            ;;
        install)
            echo "--- [install] Generating rootfs and initramfs ---"
            $PMB install --password "CHANGEME"
            ;;
        export)
            echo "--- [export] Exporting images to ./images/ ---"
            $PMB export $WORKSPACE_ROOT/images/
            ;;
        *)
            echo "ERROR: Unknown task '$TASK'"
            echo "Available tasks: zap, checksum, sync, index, build, install, export"
            exit 1
            ;;
    esac
done

echo "--- DONE ---"
