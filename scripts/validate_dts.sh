#!/bin/bash
# DTS Validation Script for gta2swifi
# Usage: ./validate_dts.sh <dts_file>

DTS_FILE=${1:-gta2swifi_pmos_manual.dts}
KERNEL_DIR="linux-msm89x7"
TMP_PREPROCESSED="temp_preprocessed.dts"

echo "Preprocessing $DTS_FILE..."
cpp -nostdinc -I "$KERNEL_DIR/include" -I "$KERNEL_DIR/arch/arm64/boot/dts/qcom" -I "$KERNEL_DIR/arch/arm64/boot/dts" -x assembler-with-cpp "$DTS_FILE" "$TMP_PREPROCESSED"

if [ $? -ne 0 ]; then
    echo "CPP failed!"
    exit 1
fi

echo "Compiling $TMP_PREPROCESSED with dtc..."
dtc -I dts -O dtb -p 1024 -i "$KERNEL_DIR/arch/arm64/boot/dts/qcom" -o /dev/null "$TMP_PREPROCESSED"

if [ $? -ne 0 ]; then
    echo "DTC failed!"
    exit 1
fi

echo "DTS is valid!"
rm "$TMP_PREPROCESSED"
