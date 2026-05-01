# lk2nd Development History (Samsung T380)

This document tracks the evolution of the two-stage `lk2nd` shim for the Samsung Galaxy Tab A 8.0 (2017).

## 1. Storage & Regulator Successes
*   **eMMC (sdhc1):** Successfully enabled via `LDO8` (2.9V).
*   **SD Card (sdhc2):** Fixed initialization by correcting the hardcoded 8-bit bus width to the physical 4-bit width.
*   **Regulator Logic:** Refactored Stage 2 to use the RPM (Resource Power Manager) via `regulator_enable(REG_LDO...)` instead of direct SPMI register writes, bypassing hardware access blocks.
*   **Partition Detection:** Implemented a custom "GPT-in-GPT" parser in `lk2nd/hw/bdev/wrapper.c`. This allows `lk2nd` to dynamically find `pmOS_boot` and `pmOS_root` inside the `userdata` partition without hardcoded offsets.

## 2. Shim Jump Attempts (Stage 1 -> Stage 2)
We are currently working on the transition from Stage 1 (loaded as the Android Kernel) to Stage 2 (loaded as the Android Ramdisk).

### Attempts:
*   **v78 - v90:** Attempted to use the standard `lk2nd` shim logic. Found that Stage 1 was jumping too early (before tags were parsed) or failing to find the ramdisk address.
*   **v94 - v100:** Improved tag parsing (ATAGS/DTB). Confirmed that Samsung's `SBOOT` does not consistently pass the ramdisk address in the Device Tree `linux,initrd-start` property.
*   **v101 - v111:** Implemented a hardcoded fallback jump to `0x82000000` (the expected ramdisk load address for this device). Added a 2-second "Rescue Window" in Stage 1 to allow entering Stage 1 Fastboot via keys.

### Current Failure State:
*   Stage 1 initializes correctly and reaches the rescue window.
*   When the jump to `0x82000000` is attempted, the device reboots or hangs on a black screen.
*   **Hypothesis:** Stage 2 is built to run at `0x80000000` (MEMBASE), but it is loaded at `0x82000000`. Stage 1's `boot_linux()` or manual jump may not be handling the relocation or MMU re-mapping correctly.

## 3. Planned Next Steps
1.  **Relocation Verification:** Confirm if Stage 2 needs to be manually copied from `0x82000000` to `0x80000000` before the jump.
2.  **Binary Integrity:** Use `fastboot oem debug readl` to verify the actual bytes at `0x82000000` to ensure Stage 2 is loaded correctly by `SBOOT`.
3.  **Boot Path Sync:** Clean up `aboot.c` in Stage 1 to use the same logic as the "Continue" command for the jump, ensuring the environment is clean.
4.  **Ramoops Porting:** Port the persistent RAM log (ramoops) region to Stage 2 so we can capture the crash logs across reboots.
