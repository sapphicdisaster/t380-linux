#!/bin/bash

# Determine version
if [ -n "$1" ]; then
    VERSION="v$1"
else
    # Find the highest vXXX in files like ramoops_vXXX_raw.bin or RAMOOPS_ANALYSIS_VXXX.md
    # and increment it.
    LAST_VER=$(ls ramoops_v*_raw.bin 2>/dev/null | sed -E 's/.*_v([0-9]+)_raw.bin/\1/' | sort -n | tail -1)
    if [ -z "$LAST_VER" ]; then
        # Check ANALYSIS files if no bin files found
        LAST_VER=$(ls RAMOOPS_ANALYSIS_V*.md 2>/dev/null | sed -E 's/.*_V([0-9]+).md/\1/' | sort -n | tail -1)
    fi
    
    if [ -z "$LAST_VER" ]; then
        VERSION="v1"
    else
        VERSION="v$((LAST_VER + 1))"
    fi
fi

RAW_BIN="ramoops_${VERSION}_raw.bin"
STRINGS_TXT="ramoops_${VERSION}_strings.txt"

echo "Targeting version: $VERSION"
echo "Staging Ramoops..."
fastboot oem ramoops raw
if [ $? -ne 0 ]; then
    echo "Error: Failed to stage Ramoops. Is the device in fastboot mode?"
    exit 1
fi

echo "Downloading Ramoops..."
fastboot get_staged "$RAW_BIN"
if [ $? -ne 0 ]; then
    echo "Error: Failed to download staged data."
    exit 1
fi

echo "Extracting strings..."
strings "$RAW_BIN" > "$STRINGS_TXT"
echo "Done. Saved to $STRINGS_TXT and $RAW_BIN"

echo ""
echo "--- TIP ---"
echo "Currently ramoops isn't perfectly aligned due to the device's memory constraints,"
echo "see memory map doc for more info. In the meantime, read the kernel log by"
echo "grepping for the first four and last four instances of lines starting with [,"
echo "find the start and end of 'valid timestamps' with your own understanding,"
echo "and read the full output between those lines, then document it in a ramoops markdown doc."
