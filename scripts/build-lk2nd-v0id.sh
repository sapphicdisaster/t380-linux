#!/bin/bash
set -e

# build-lk2nd-v0id.sh
# Automates rebuilding lk2nd-v0id and assembling the standalone image for gta2swifi.

echo "--- Building lk2nd-v0id ---"
cd lk2nd-v0id
make -j$(nproc) TOOLCHAIN_PREFIX=arm-none-eabi- lk2nd-msm8952-t380
cd ..

if [ ! -f "golden-dt.img" ]; then
    echo "ERROR: golden-dt.img not found in root directory!"
    exit 1
fi

echo "--- Assembling standalone-pmos.img ---"
./lk2nd-v0id/lk2nd/scripts/mkbootimg \
  --kernel lk2nd-v0id/build-lk2nd-msm8952-t380/lk.bin \
  --qcdt golden-dt.img \
  --base 0x80000000 \
  --pagesize 2048 \
  --kernel_offset 0x00000000 \
  --tags_offset 0x01e00000 \
  -o standalone-pmos.img

echo "--- Build Complete: standalone-pmos.img ---"
ls -l standalone-pmos.img
