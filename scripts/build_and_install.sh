#!/bin/bash
set -e

# 1. Build the kernel from local source
echo "--- Building Kernel ---"
pmbootstrap -c /media/skye/Expanse/postmarket/pmbootstrap.cfg \
            -p /media/skye/Expanse/postmarket/pmbootstrap_work/pmaports \
            -w /media/skye/Expanse/postmarket/pmbootstrap_work/pmbootstrap \
            --no-ccache build linux-postmarketos-qcom-msm8917 --force \
            --src=/media/skye/Expanse/postmarket/linux-msm89x7

# 2. Build the device package
echo "--- Building Device Package ---"
pmbootstrap -c /media/skye/Expanse/postmarket/pmbootstrap.cfg \
            -p /media/skye/Expanse/postmarket/pmbootstrap_work/pmaports \
            -w /media/skye/Expanse/postmarket/pmbootstrap_work/pmbootstrap \
            build device-samsung-gta2swifi --force

# 3. Install and Export
echo "--- Installing and Exporting ---"
pmbootstrap -c /media/skye/Expanse/postmarket/pmbootstrap.cfg \
            -p /media/skye/Expanse/postmarket/pmbootstrap_work/pmaports \
            -w /media/skye/Expanse/postmarket/pmbootstrap_work/pmbootstrap \
            install --password "4411"

pmbootstrap -c /media/skye/Expanse/postmarket/pmbootstrap.cfg \
            -p /media/skye/Expanse/postmarket/pmbootstrap_work/pmaports \
            -w /media/skye/Expanse/postmarket/pmbootstrap_work/pmbootstrap \
            export /media/skye/Expanse/postmarket/images/

echo "--- Build Complete ---"
echo "Boot with:"
echo "fastboot boot /media/skye/Expanse/postmarket/images/boot.img --cmdline \"console=ttyMSM0,115200n8 console=tty0 earlycon=simplefb pmos_nosplash ramoops.mem_address=0xaf980000 ramoops.mem_size=0x80000 ramoops.record_size=0x20000 ramoops.console_size=0x20000 clk_ignore_unused pd_ignore_unused\""
