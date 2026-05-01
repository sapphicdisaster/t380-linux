#!/bin/bash
# collect_custom_ramoops.sh — Captures the custom pmos ramoops console output

# Get latest version from raw bin files
LAST_VER=$(ls ramoops_v*_raw.bin 2>/dev/null | sed -E 's/.*_v([0-9]+)_raw.bin/\1/' | sort -n | tail -1)
if [ -z "$LAST_VER" ]; then
    VERSION="v1"
else
    VERSION="v$LAST_VER"
fi

RAW_BIN="ramoops_${VERSION}_pmos_raw.bin"
STRINGS_TXT="ramoops_${VERSION}_pmos_strings.txt"

echo "Targeting version: $VERSION (matching raw ramoops)"
echo "Staging PMOS Ramoops..."
fastboot oem ramoops pmos
if [ $? -ne 0 ]; then
    echo "Error: Failed to stage PMOS Ramoops."
    exit 1
fi

echo "Downloading PMOS Ramoops..."
fastboot get_staged "$RAW_BIN"
if [ $? -ne 0 ]; then
    echo "Error: Failed to download staged data."
    exit 1
fi

echo "Extracting strings..."
strings "$RAW_BIN" > "$STRINGS_TXT"
echo "Done. Saved to $STRINGS_TXT and $RAW_BIN"
