# Ramoops Overview - V20/V21/V22 Analysis

## Critical Failures
- **USB**: `cat: can't open '/config/usb_gadget/g1/UDC': No such file or directory` (UDC not registered).
- **Display**: `tfb_acquire_fb() failed with error code: 7`.
- **Filesystem**: `ERROR: Detected unsupported 'ext2' filesystem (/dev/mapper/mmcblk0p48p2)`.

## Analysis & Insights

### 1. Ramoops Overwrite
- **Issue**: Ramoops at `0xaf980000` was being overwritten with process memory (shared library symbols).
- **Cause**: The region was NOT reserved in the DTS `reserved-memory` node, allowing the kernel's buddy allocator to use it for general allocations.
- **Fix**: Added `ramoops@af980000` to the DTS and marked it as reserved.

### 2. USB Probe Failure
- **Issue**: `ci_hdrc_msm` was not probing, and no debug prints appeared.
- **Cause**: USB PHY driver (`phy-qcom-usb-hs-28nm`) requires supplies named `vdd`, `vdda1p8`, and `vdda3p3`. Our DTS used `v1p8-supply` and `v3p3-supply`.
- **Fix**: Aligned supply names in DTS with driver expectations.

### 3. Filesystem Detection (ext2)
- **Issue**: Initramfs detects rootfs as `ext2` and rejects it.
- **Cause**: Kernel might be missing `CONFIG_EXT4_USE_FOR_EXT23=y`, preventing the `ext4` driver from handling filesystems identified as `ext2`.
- **Fix**: Enable `CONFIG_EXT4_USE_FOR_EXT23` in kernel config.

### 4. Display Initialization
- **Issue**: `tfb_acquire_fb()` error 7.
- **Cause**: Potential missing pinctrl for DSI and backlight (BL_IC).
- **Fix**: Added `mdss_dsi_active`, `mdss_te_active`, and `mdss_blic_active` pinctrl nodes to the DTS.## V23 Analysis Details
### Memory Overlaps (Critical)
[    0.000000] OF: reserved mem: OVERLAP DETECTED!
[    0.000000] OF: reserved mem: OVERLAP DETECTED!
[    0.000000] OF: reserved mem: OVERLAP DETECTED!
[    0.000000] OF: reserved mem: OVERLAP DETECTED!
[    0.000000] OF: reserved mem: OVERLAP DETECTED!
[    0.000000] OF: reserved mem: OVERLAP DETECTED!

### Driver Probes
- **Pinctrl/USB**: Our custom `pr_err` debug prints are STILL MISSING. This implies the kernel being booted does not contain our C changes, or the drivers are not matched at all.
- **Ramoops**: `ramoops: already initialized` and `probe failed with error -22`. This suggests a conflict between the command-line ramoops params and the new DTS node.

### Full V23 Error/Warning List
[    0.000000] OF: reserved mem: OVERLAP DETECTED!
[    0.000000] reserved@85b00000 (0x0000000085b00000--0x0000000086300000) overlaps with ss_plog@85c00000 (0x0000000085c00000--0x0000000086000000)
[    0.000000] OF: reserved mem: OVERLAP DETECTED!
[    0.000000] other_exp_region@86100000 (0x0000000086100000--0x0000000086800000) overlaps with smem@86300000 (0x0000000086300000--0x0000000086400000)
[    0.000000] OF: reserved mem: OVERLAP DETECTED!
[    0.000000] mpss@86800000 (0x0000000086800000--0x000000008bd00000) overlaps with modem_region@86800000 (0x0000000086800000--0x000000008c200000)
[    0.000000] OF: reserved mem: OVERLAP DETECTED!
[    0.000000] modem_region@86800000 (0x0000000086800000--0x000000008c200000) overlaps with adsp@8bd00000 (0x000000008bd00000--0x000000008ce00000)
[    0.000000] OF: reserved mem: OVERLAP DETECTED!
[    0.000000] adsp@8bd00000 (0x000000008bd00000--0x000000008ce00000) overlaps with adsp_fw_region@8c200000 (0x000000008c200000--0x000000008da00000)
[    0.000000] OF: reserved mem: OVERLAP DETECTED!
[    0.000000] adsp_fw_region@8c200000 (0x000000008c200000--0x000000008da00000) overlaps with wcnss@8ce00000 (0x000000008ce00000--0x000000008d500000)
[    0.000000] psci: [Firmware Bug]: failed to set PC mode: -1
[    0.030703] ramoops: already initialized
[    0.030726] ramoops: probe of af980000.ramoops failed with error -22
[    0.054216] psci: [Firmware Bug]: failed to set OSI mode: -1
[    4.202698] [pmOS-rd]: tfb_acquire_fb() failed with error code: 7
[    6.563723] [pmOS-rd]: GPT: Use GNU Parted to correct GPT errors.
[    7.479472] [pmOS-rd]: Warning: Not all of the space available to /dev/mmcblk0p48 appears to be used, you can fix the GPT to use all of the space (an extra 18919384 blocks) or continue with the current setting? 
[    7.557103] [pmOS-rd]: Warning: Not all of the space available to /dev/mmcblk0p48 appears to be used, you can fix the GPT to use all of the space (an extra 18919384 blocks) or continue with the current setting? 
[    7.645783] [pmOS-rd]: Error: Partition(s) 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64 on /dev/mmcblk0p48 have been written, but we have been unable to inform the kernel of the change, probably because it/they are in use.  As a result, the old partition(s) will remain in use.  You should reboot now before making further changes.
[    7.809366] [pmOS-rd]: tfb_acquire_fb() failed with error code: 7
[    7.823797] [pmOS-rd]: WARNING: Can not resize 'ext2' filesystem (/dev/mapper/mmcblk0p48p2).
[    7.867662] [pmOS-rd]: ERROR: Detected unsupported 'ext2' filesystem (/dev/mapper/mmcblk0p48p2).
[    7.897940] [pmOS-rd]: tfb_acquire_fb() failed with error code: 7
[    8.627823] [pmOS-rd]: ash: write error: No such device
[    8.760706] [pmOS-rd]: ash: write error: No such device
g_option_error_quark
g_error_new
g_error_free
g_clear_error
__stack_chk_fail
Failed to show notification: %s
__stack_chk_fail
strerror_r
ferror_unlocked
Unknown system error
write error
error reading %s
read error
tfb_acquire_fb() failed with error code: 7
GPT: Use GNU Parted to correct GPT errors.
Warning: Not all of the space available to /dev/mmcblk0p48 appears to be used, you can fix the GPT to use all of the space (an extra 18919384 blocks) or continue with the current setting? 
Warning: Not all of the space available to /dev/mmcblk0p48 appears to be used, you can fix the GPT to use all of the space (an extra 18919384 blocks) or continue with the current setting? 
Error: Partition(s) 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64 on /dev/mmcblk0p48 have been written, but we have been unable to inform the kernel of the change, probably because it/they are in use.  As a result, the old partition(s) will remain in use.  You should reboot now before making further changes.
tfb_acquire_fb() failed with error code: 7
WARNING: Can not resize 'ext2' filesystem (/dev/mapper/mmcblk0p48p2).
ERROR: Detected unsupported 'ext2' filesystem (/dev/mapper/mmcblk0p48p2).
tfb_acquire_fb() failed with error code: 7
ash: write error: No such device
ash: write error: No such device
