#!/bin/bash
# build_aut0rotate.sh - Build the custom autorotation daemon and XFCE plugin

BASE_DIR="$WORKSPACE_ROOT"
PMB="pmbootstrap -c $BASE_DIR/pmbootstrap.cfg \
    -p $BASE_DIR/pmbootstrap_work/pmaports \
    -w $BASE_DIR/pmbootstrap_work/pmbootstrap"

AUT0ROTATE_SRC="$BASE_DIR/aut0rotate"

echo "--- [1/3] Pre-fetching Cargo dependencies (Host) ---"
cd "$AUT0ROTATE_SRC"
cargo fetch
cd aut0rotate-plugin && cargo fetch
cd "$BASE_DIR"

echo "--- [2/3] Updating checksums ---"
$PMB checksum aut0rotate

echo "--- [3/3] Building aut0rotate via pmbootstrap (aarch64) ---"
$PMB build aut0rotate --src="$AUT0ROTATE_SRC" --arch aarch64 --force

echo "--- BUILD COMPLETE ---"
