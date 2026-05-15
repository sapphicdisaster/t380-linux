# S2MM005 Firmware Binary Extraction & Integration Plan

## Objective
Generate the `s2mm005.bin` firmware file from the vendor driver's C array and bundle it into the `device-samsung-gta2swifi` pmbootstrap package.

## Background & Motivation
The mainline driver expects the CCIC firmware to be available via `request_firmware_nowait` at `usbpd/s2mm005.bin`. Currently, this file does not exist in our tree. The Samsung vendor driver embeds the firmware directly in a C header file (`BOOT_FLASH_FW_BOOT5_GTA2S.h`) as a byte array. We need to extract this array, save it as a binary file, and ensure it gets installed to `/lib/firmware/usbpd/s2mm005.bin` on the rootfs.

## Scope & Impact
- Adds a small Python extraction script to generate the firmware binary.
- Modifies the device package `device-samsung-gta2swifi` to include and install the firmware.
- No direct changes to the kernel driver are needed (we already updated it to request `usbpd/s2mm005.bin`).

## Proposed Solution
1. **Extraction Script**: Create a short Python script that reads `samsung-kernel-djb77/include/linux/ccic/BOOT_FLASH_FW_BOOT5_GTA2S.h`, parses the hex values inside the `BOOT_FLASH_FW_BOOT5[]` array, and writes them to a binary file `s2mm005.bin`.
2. **Firmware Integration**: Move the generated `s2mm005.bin` to `pmbootstrap_work/pmaports/device/testing/device-samsung-gta2swifi/firmware/usbpd/s2mm005.bin`.
3. **APKBUILD Update**: Update the `APKBUILD` of `device-samsung-gta2swifi` to include the new firmware file in the `source` variable, run `pmbootstrap checksum`, and use the `install` command in the `package()` function to copy it to `/lib/firmware/usbpd/`.

## Implementation Progress
1.  [x] **Extraction Script**: Created `extract_fw.py` to parse `BOOT_FLASH_FW_BOOT5_GTA2S.h`.
2.  [x] **Binary Generation**: Ran script, produced `s2mm005.bin` (29920 bytes).
3.  [x] **Package Preparation**: Created `firmware/usbpd/` in `device-samsung-gta2swifi` and moved binary.
4.  [x] **APKBUILD Update**: Modified `APKBUILD` to source and install `s2mm005.bin`.
5.  [x] **Checksumming**: Ran `./rebuild_all.sh step0` to update `sha512sums`.
6.  [ ] **Build & Deploy**: Pending execution of `./rebuild_all.sh step1 step3`.

## Verification Steps
1.  **Check File on Device**:
    ```bash
    ls -l /lib/firmware/usbpd/s2mm005.bin
    ```
2.  **Monitor dmesg**:
    Watch for the following sequence:
    - `s2mm005 4-0033: Firmware loaded, size 29920.`
    - `s2mm005 4-0033: Flash status: 0x80, retry 0` (Indicates entry into Flash Mode)
    - `s2mm005 4-0033: Starting flash write from offset 0x1000`
    - `s2mm005 4-0033: Flashing... XX%`
    - `s2mm005 4-0033: Verifying flash...`
    - `s2mm005 4-0033: Writing trailer and finalizing...`
    - `s2mm005 4-0033: performing hard reset via pinctrl`

## Verification
- SSH into the device and check that `/lib/firmware/usbpd/s2mm005.bin` exists and has the correct file size.
- Reboot and check `dmesg` to verify that the CCIC driver successfully loads the firmware and completes the flash process.
