# Ramoops Log Analysis

## Log: Feb 20, 2026 (v91)

### Summary
`BREAKTHROUGH`: **SIMPLEDRM PROBE SUCCESSFUL** at the centered address.
**Achievements**:
- **Probe**: `simpledrm` successfully probed `a80006a8.framebuffer`.
- **Mapping**: `[drm] Initialized simpledrm 1.0.0 for a80006a8.framebuffer on minor 0`.
- **Console**: Successfully switched to colour frame buffer device `100x80`.
- **Regression**: `tfb_acquire_fb()` still fails with error code 7 in initramfs.
- **Root Cause (Hypothesis)**: `tfblib` requires 32bpp (XRGB8888), but the kernel is in 24bpp (RGB888).

### v91 Analysis
The 1-page `no-map` shield correctly protected the splash region during boot, and removing `memory-region` from the manual DTS (in a previous step, then restored) wasn't necessary as long as the shield is correct. The color regression in v88 was indeed due to the rebuild using `r8g8b8` when `g8b8r8` is the true hardware format.

## Log: Feb 20, 2026 (v87)

### Summary
`SUCCESS`: **PERFECT CONSOLE** achieved.
**Achievements**:
- **Offset**: `0xa80006a8` (1704 byte offset) is perfectly centered.
- **Color**: `r8g8b8` provides perfect colors at this offset.
- **Console**: `earlycon=simplefb` is stable with a single-page `no-map` shield.
- **Next Step**: Investigate `simpledrm` handover and why the 1-page shield avoids the "mixed range" error that bit us in v77.

## Log: Feb 20, 2026 (v86-take2)

### Summary
`BREAKTHROUGH`: `earlycon` is fully restored and the display shows the **CORRECT COLORS**. This is the first time since v74 that we have a functional console with proper visual alignment and format.
**Achievements**:
- `earlycon=simplefb` successfully mapped and displayed output.
- Framebuffer alignment at `0xa8010000` (64KB offset) is correct and stable.
- Colors are now accurate, implying the `r8g8b8` format and bitfields are being respected.
- Stale image issue resolved by adding `pmbootstrap install` to the rebuild script.

### v86-take2 Analysis (Pending Log Pull)
- Verify `ramoops` initialization status (expecting success without -22).
- Check `simpledrm` probe status.
- Analyze why the color fixed itself (likely the combination of alignment and correct mapping attributes).

## Log: Feb 20, 2026 (v86-take1 / v85 Stale)

### Summary
`BOOT SUCCESS / MAPPING CONFLICT`: The kernel successfully reached `systemd` and mounted the rootfs, but `earlycon` and `simpledrm` failed to display.
**Root Cause**: `simpledrm` still failed to map the memory despite the 64KB alignment: `memremap attempted on ram 0xa8010000`.
**Observations**:
- Command line is clean (no `ramoops.*` parameters).
- `ramoops` probe failed with `-22` (already initialized). This confirms the `ramoops` driver is being initialized twice (likely once via built-in module parameters and once via DT).
- `simpledrm` warning: `memremap attempted on ram 0x00000000a8010000 size: 0x3f0000`.
- `msm` DRM driver initialized but failed with `INTF0_UNDER_RUN` and virtual address space errors.
- `stmfts` touchscreen failed with `-110` (ETIMEDOUT).
- **Reserved Memory Overlap**: `qseecom@85b00000` overlaps with `other_ext_region@86100000`. This needs fixing to prevent memory corruption or instability.

### Critical Observations
- **Earlycon/Display Regression**: `earlycon` (which was functional up to v74) remains missing, and the display is completely blank with no DRM activity. This indicates a fundamental breakage in how the kernel maps the bootloader-provided framebuffer.
- The alignment to `0xa8010000` did not resolve the `memremap` issue. The kernel sees the entire region from `0xa8001000` to the end of RAM as "Normal RAM" in the memory map.
- `simpledrm` uses `devm_memremap`, which strictly forbids mapping "System RAM" unless it's a specific type.
- `ramoops` double-init: Even with the cmdline cleared, the driver reports "using module parameters". This suggests the kernel config has hardcoded defaults for `ramoops`.

### v86 Plan (Applied)
- **Restore Console (Priority)**: Re-applied `no-map` to `splash_region@a8010000` in both manual and lk2nd DTS. This forces I/O mapping for `earlycon` and `simpledrm`.
- **Ramoops Cleanup**: Removed `ramoops` nodes from DTS to resolve the double-init error (-22) by letting the kernel's module/built-in parameters handle it.
- **Overlap Fix**: Disabled the conflicting `qseecom` nodes in the manual and lk2nd DTS.

### v86 Validation
- Run `./quick_rebuild.sh`.
- Boot with `fastboot boot images/boot.img` and manual cmdline.
- Check for `earlycon` output and successful `pstore/ramoops` registration.


## Log: Feb 20, 2026 (v84)

### Summary
`BOOT SUCCESS / DISPLAY REGRESSION`: The kernel successfully booted to `systemd` and mounted the rootfs, but the display remained black.
**Root Cause**: `simpledrm` failed to probe due to a `memremap` warning: `memremap attempted on ram 0xa8001000`.
**Observations**:
- Rootfs mounted via `loop0p2` on `mmcblk0p48`.
- `systemd` started successfully.
- `msm` DRM driver attempted to load but hit `INTF0_UNDER_RUN` (04000000) and failed with `framebuffer is not in virtual address space`.
- `stmfts` touchscreen failed with `-110` (ETIMEDOUT) and regulator warnings.
- `ramoops` probe failed with `-22` (EINVAL) because it was "already initialized" (likely double-init from cmdline and DT).

### Critical Observations
- The "Split Horizon" at `0xa8001000` prevented the early freeze, allowing the kernel to boot fully.
- `no-map` on the splash region is causing `memremap` to reject the mapping as "RAM" in a way that `simpledrm` doesn't like, or `lk2nd` is reporting this region as RAM in the memory map, causing a conflict with the `reserved-memory` node.
- `earlycon` was not visible, likely due to the same mapping conflict or `stdout-path` redirection issues.

### v85 Plan
- **Alignment**: Align `splash_region` to a larger boundary (e.g., 64KB or 1MB) to avoid page-attribute conflicts.
- **Mappable Splash**: Try removing `no-map` from `splash_region@a8001000` now that `splash_reserved@a8000000` is shielding the header. If it's not `no-map`, `simpledrm` should be able to map it as RAM.
- **Ramoops Cleanup**: Remove Ramoops from the kernel command line to let the DT node handle it exclusively, avoiding the `-22` collision.

## Log: Feb 19, 2026 (v80)

### Summary
`BOOT FREEZE`: The kernel failed to boot and wrote NO logs to ramoops. 
**Root Cause**: `splash_region@a8001000` was missing the `no-map` attribute in the previous build (v80 attempt). This caused the kernel to map the framebuffer as cached System RAM in the linear range, triggering an immediate bus hang (frozen display).

### Critical Observations
- `earlycon=simplefb` requires the memory to be treated as I/O (not RAM) to avoid coherency conflicts that crash the MSM bus.
- **Split Horizon Fix**: Both the Page 0 (`splash_reserved`) and Page 1+ (`splash_region`) MUST be `no-map`.

## Log: Feb 20, 2026 (v83)

### Summary
`NO HANDOVER`: The kernel booted but the simple-framebuffer console did not appear (frozen at lk2nd text).
**Analysis**: Using a single 4MB `no-map` block shielded the entire region, but might have prevented the `simple-framebuffer` driver from correctly mapping the memory it needed (since it was all `no-map`).

### v84 Plan
- **Split Horizon (Corrected)**: 
    - `splash_reserved@a8000000` (size `0x1000`, `no-map`): Protects the sboot/watchdog header.
    - `splash_region@a8001000` (size `0x3ff000`, MAPPABLE): Allows `simpledrm` and `simplefb` to map the pixels.
- **Node Placement**: Keep `framebuffer0` inside `chosen` at `0xa8001000`.
- **Goal**: Restore SimpleFB display by providing a mappable region that doesn't conflict with the Page 0 shield.

## Log: Feb 19, 2026 (v79)

### Summary
`simpledrm` FAILURE: Probing failed with a `memremap` mixed range error. The kernel detected an attempt to map a region (`0xa80006a8`) that likely overlaps or conflicts with the `no-map` splash_reserved region. `msm` DRM driver still initializes but fails with `INTF0_UNDER_RUN` and virtual address space errors.

### Critical Observations

#### 1. Memremap Mixed Range Error
```
[    1.654877] simpledrm: probing device a80006a8.framebuffer
[    1.648287] simple-framebuffer a80006a8.framebuffer: [drm] preferring "memory-region" over "reg" property
[    1.663743] ------------[ cut here ]------------
[    1.673347] memremap attempted on mixed range 0x00000000a80006a8 size: 0x3ff958
[    1.678060] WARNING: CPU: 1 PID: 1 at kernel/iomem.c:79 memremap+0x270/0x2a0
```
*   **Analysis**: The `simpledrm` driver is trying to map the framebuffer memory starting at `0xa80006a8`. Because this address falls within the page started by the `splash_reserved@a8000000` (which is `no-map`), the kernel's memory management layer rejects it as a "mixed range".
*   **Impact**: `simpledrm` failed to initialize, resulting in NO display output during the kernel boot process (except for what `lk2nd` left behind).

#### 2. Persistent MSM Underflow
```
[   28.902735] [drm:mdp5_irq_error_handler [msm]] *ERROR* errors: 04000000
[   28.919150] Console: switching to colour frame buffer device 100x80
[   28.919177] fb0: sys_imageblit: framebuffer is not in virtual address space.
```
*   **Analysis**: The `msm` driver still hits `INTF0_UNDER_RUN`. The "framebuffer is not in virtual address space" error confirms the driver cannot access the memory, likely for the same reason `simpledrm` failed (conflicting reservation types/attributes).

#### 3. v80 Plan
*   **Fix DTS Geometry**: The `framebuffer0` node is currently at `@a8001000` but the driver is probing at `a80006a8`? (Wait, checking DTS... DTS says `@a8001000`).
*   **Check DTS inconsistency**: The log shows `a80006a8.framebuffer` probing, but the `gta2swifi_pmos_manual.dts` read earlier had `framebuffer0: framebuffer@a8001000`. This implies the flashed DTB might not match the manual DTS or `lk2nd` is rewriting it.
*   **Resolution**: Align `splash_reserved` and `splash_region` to 64KB or 1MB boundaries to avoid any page-level mixed attribute conflicts.

## Log: Feb 17, 2026 (v75)

### Summary
`simpledrm` Handover Progress: `simpledrm` successfully probed with `memory-region`, but **offset is wrong** (30% right shift + wrap). Kernel console visible but colors still wrong. `simpledrm` reported `format RG24 not supported` and `No compatible format found`, likely falling back to a default. `msm` driver still fails mapping stolen memory.

### Critical Observations

#### 1. Offset Regression (memory-region vs reg)
*   **Observation**: `simpledrm` reported `preferring "memory-region" over "reg" property`.
*   **Result**: The hardware scanout starts at `0xa80006a8`, but `simpledrm` is mapping from the start of the `memory-region` (`0xa8000000`). This causes the ~1.7KB (30% width) shift observed by the user.
*   **Fix**: We must split the `splash_region` reserved memory node so that the mappable region starts exactly at the framebuffer offset.

#### 2. Format Rejection
```
[    1.662757] simple-framebuffer a80006a8.framebuffer: [drm] format RG24 little-endian (0x34324752) not supported
[    1.670123] simple-framebuffer a80006a8.framebuffer: [drm] No compatible format found
```
*   **Analysis**: Despite being a standard format, `simpledrm` or the `drm_client_setup` layer is rejecting `RGB888` (RG24).
*   **Discovery**: `drm_sysfb_build_fourcc_list` only adds the native format and `XRGB8888`. If the native format is rejected by the plane init, things break.

#### 3. v76 Plan
*   **Split Splash Region**: 
    - `splash_reserved@a8000000`: `0xa8000000` size `0x6a8` (`no-map`).
    - `splash_region@a80006a8`: `0xa80006a8` size `0x3ff958`.
*   **Correct Color**: User requested checking all 24-bit permutations. 
*   **Fix USB**: Check missing regulators for `ci_hdrc`.

## Log: Feb 17, 2026 (v74)

### Summary
`simpledrm` SUCCESS: Probed using `memory-region = <&splash_region>`. Console output was visible but appeared "short" and colors were still shifted (g8r8b8). `msm` DRM driver initialized but failed with virtual address space error. OSK Error 7 persists.

### Critical Observations

#### 1. SimpleDRM Success
```
[    1.644815] simpledrm: probing device framebuffer@a80006a8
[    1.648720] [drm] Initialized simpledrm 1.0.0 for framebuffer@a80006a8 on minor 0
[    1.697459] Console: switching to colour frame buffer device 96x80
[    1.735077] simple-framebuffer framebuffer@a80006a8: [drm] fb0: simpledrmdrmfb frame buffer device
```
*   **Analysis**: `memory-region` correctly bypasses the `reg` conflict. However, the display appearing "short" suggests `simpledrm` might be ignoring the `0x6a8` offset when mapping the region, starting at `0x00` instead.

#### 2. DRM Handover Failure (msm driver)
```
[   21.536691] [drm:mdp5_irq_error_handler [msm]] *ERROR* errors: 04000000
[   21.553261] Console: switching to colour frame buffer device 100x80
[   21.553287] fb0: sys_imageblit: framebuffer is not in virtual address space.
```
*   **Analysis**: `INTF0_UNDER_RUN` persists. The virtual address error implies the `msm` driver cannot access the `splash_region` even with `iommu-addresses` present. This might be due to `no-map` being strictly enforced by the IOMMU or the `msm` driver requiring a different mapping strategy.

#### 3. v75 Plan
*   **Test BGR format**: `b8g8r8` (maps to `DRM_FORMAT_BGR888`).
*   **Restore `reg`**: Keep `reg` alongside `memory-region` in DTS to ensure the `0x6a8` offset is respected for geometry calculation.
*   **Coverage**: Added `r8b8g8`, `g8r8b8`, `g8b8r8` to `simplefb.h` to ensure all 24-bit permutations have valid FourCC codes.

## Log: Feb 17, 2026 (v69)

### Summary
Confirmed kernel build `Tue Feb 17 01:01:59 UTC 2026` was booted. `768x1280` width is correctly recognized (`Console: switching to colour frame buffer device 96x80`), but `tfb_acquire_fb()` Error 7 persists. Colors remain shifted in `g8r8b8` mode. `msm` DRM driver initialized on `minor 1` but failed mapping stolen memory.

### Critical Observations

#### 1. Framebuffer Mapping Failure
```
[   21.377106] [drm:mdp5_irq_error_handler [msm]] *ERROR* errors: 04000000
[   21.393724] Console: switching to colour frame buffer device 100x80
[   21.393750] fb0: sys_imageblit: framebuffer is not in virtual address space.
```
*   **Analysis**: The `msm` driver attempted to take over from `simpledrm` but failed to map the framebuffer memory into virtual space. This usually indicates an IOMMU conflict or missing `iommu-addresses` in the `reserved-memory` node.
*   **Result**: Blank screen after handover.

#### 2. USB Deferral
```
[   12.053133] ci_hdrc_msm_probe: success
[   12.065679] platform ci_hdrc.0: deferred probe pending: (reason unknown)
```
*   **Analysis**: The MSM-specific wrapper for the USB controller probed, but the core `ci_hdrc` device is stuck. This is often due to a missing regulator (e.g., `usb_otg_vdd`) or an uninitialized PHY clock that isn't explicitly listed.

#### 3. Color Swap
*   **Current (v69)**: `g8r8b8` (R=8, G=16, B=0).
*   **Results**: User reports colors still shifted (BLUE/GREEN). This implies the format name/mapping in `simplefb.h` or the DTS is being ignored or overridden.

## Log: Feb 16, 2026 (v67)

### Summary
The `768x1280` geometry fix was correctly applied and recognized by the kernel (`Console: switching to colour frame buffer device 96x80`), but `tfb_acquire_fb()` still fails with Error 7 (`EINVAL`). Colors remained shifted in `r8b8g8` mode.

### Critical Observations

#### 1. OSK Error 7 Persistence
```
[    3.500150] [pmOS-rd]: Setting framebuffer mode to: U:768x1280p-0
[    3.590863] [pmOS-rd]: tfb_acquire_fb() failed with error code: 7
```
*   **Analysis**: Even with the correct width, the `fbdev` ioctl is rejected. This might be due to `tfblib` requesting 32bpp while the hardware/kernel is in 24bpp mode.
*   **Next step**: If 24bpp permutations don't fix the OSK, we may need to try forced 32bpp or investigate `tfblib` defaults.

#### 2. Color Swap Failure
*   **Current (v67)**: `r8b8g8` (R=16, G=0, B=8).
*   **Results**: User reports it "still appears GBR".
*   **New Hypothesis**: Hardware Byte Order is Blue-Red-Green (**BRG**).
    *   Byte 0 (Bit 0) = Blue.
    *   Byte 1 (Bit 8) = Red.
    *   Byte 2 (Bit 16) = Green.
*   **Next Test**: `g8r8b8` (R=8, G=16, B=0).

## Log: Feb 16, 2026 (v65)

### Summary
Confirmed that `800x1280` was hardcoded in the panel driver and manual DTS, causing `tfb` Error 7 (`EINVAL`) despite `deviceinfo` overrides. Colors still shifted in GBR mode.

### Critical Observations

#### 1. Geometry Override Failure
```
[    3.490125] [pmOS-rd]: Setting framebuffer mode to: U:800x1280p-0
[    3.583628] [pmOS-rd]: tfb_abquire_fb() failed with error code: 7
```
*   **Analysis**: The `simple-framebuffer` node in the manual DTS was overriding the `deviceinfo` intent. `tfblib` refuses to initialize if the requested mode doesn't match the hardware mode provided by the kernel (which was reporting 800px).
*   **Fix**: Updated `panel-samsung-s6d7aa0x11.c` and `gta2swifi_pmos_manual.dts` to use **768x1280**.

#### 2. Color Swap Hypothesis
*   **Current (v65)**: GBR (G=16, B=8, R=0).
*   **Results**: Green appeared Blue, Red appeared Green.
*   **Hypothesis**: Bit 16=Blue, Bit 8=Red, Bit 0=Green.
*   **Next Test**: RBG (Red=16, Blue=8, Green=0).

## Log: Feb 16, 2026 (v64)

### Summary
Critical success in the kernel display handoff. The custom SimpleFB GBR patch correctly identified the format, allowing `simple-framebuffer` to successfully probe and hand over the continuous splash to `simpledrm`. However, `tfblib` (unl0kr) still fails due to geometry mismatches, and the full `msm` DRM driver is experiencing underflows and virtual mapping errors.

### Critical Observations

#### 1. SimpleFB to SimpleDRM Handoff (SUCCESS)
```
[    1.650729] simpledrm: probing device a80006a8.framebuffer
[    1.654967] [drm] Initialized simpledrm 1.0.0 for a80006a8.framebuffer on minor 0
[    1.706037] Console: switching to colour frame buffer device 100x80
[    1.746188] simple-framebuffer a80006a8.framebuffer: [drm] fb0: simpledrmdrmfb frame buffer device
```
*   **Status:** **Resolved**. The previous `-22` (Invalid Argument) error was fixed by adding valid `DRM_FORMAT_RGB888` fourcc codes to the GBR format definitions in `simplefb.h`.
*   **Color Correction:** Handover is stable. "OK" is now BLUE and "FAILED" is GREEN, confirming the GBR bitfields are being respected by the `fbdev` compatibility layer.

#### 2. OSK / tfb Error 7 (REGRESSION)
```
[    3.517253] [pmOS-rd]: Setting framebuffer mode to: U:800x1280p-0
[    3.607705] [pmOS-rd]: tfb_acquire_fb() failed with error code: 7
```
*   **Status:** **Ongoing**. Despite previous "Safer Range" documentation, `unl0kr` still attempted to use `800x1280`.
*   **Analysis:** Error 7 (`EINVAL`) persists when the 800px width is requested. We must verify why the `deviceinfo` geometry override was not picked up by the initramfs.

#### 3. Mainline MSM DRM (FAILED)
```
[   21.506015] [drm:mdp5_irq_error_handler [msm]] *ERROR* errors: 04000000
[   21.522290] fb0: sys_imageblit: framebuffer is not in virtual address space.
```
*   **Status:** **Blocker**. The `msm` driver (on `minor 1`) is conflicting with the stolen memory or the timing engine. 
*   **Analysis:** IRQ `04000000` is `INTF0_UNDER_RUN`. This means the MDP is attempting to pull data for the display but the bus or memory isn't delivering it fast enough, possibly due to missing interconnect/bandwidth voting or a misconfigured DSI PHY.

## Log: Feb 15, 2026 (v61)

### Summary
The system boots significantly further, successfully mounting the pmOS root from eMMC via a loop device. USB Gadget initialization and Display (tfb/unl0kr) remain the primary blockers.

### Critical Observations

#### 1. Storage (SUCCESS)
```
[    2.050822] mmcblk1: mmc1:0001 AJTD4R 14.7 GiB
[    2.070708]  mmcblk1: p1 p2 p3 ... p48
...
[    6.375374] EXT4-fs (loop0p2): mounted filesystem 71e5943f-ffe3-4ade-b59a-72d0bbe656b7 r/w with ordered data mode.
```
*   **Status:** **Resolved**. The eMMC (`mmcblk1`) is fully detected with 48 partitions. The initramfs successfully mounts the subpartition `mmcblk1p48` and then mounts the pmOS root from `loop0p2`.
*   **Insight:** The previous "pmOS_root not found" was likely due to timing or lack of `clk_ignore_unused`.

#### 2. Display (SimpleFB / tfb)
```
[    3.624860] [pmOS-rd]: tfb_acquire_fb() failed with error code: 7
[    6.266245] [pmOS-rd]: tfb_acquire_fb() failed with error code: 7
```
*   **Status:** **Ongoing**. Despite forcing the geometry to `@0,0` in `init_functions.sh`, `tfb` (Tiny Framebuffer library used by unl0kr) still returns Error 7 (`EINVAL`).
*   **Analysis:** This usually means the `FBIOPUT_VSCREENINFO` ioctl rejected the parameters. Since the kernel log shows `simple-framebuffer a80006a8.framebuffer: format=g8b8r8, mode=800x1280x24`, the hardware is in 24-bit mode. unl0kr might be trying to request a 32-bit mode or a stride that the simplefb driver doesn't like.

#### 3. USB Gadget (FAILED)
```
[    3.505148] [pmOS-rd]: cat: can't open '/config/usb_gadget/g1/UDC': No such file or directory
...
[    9.185082] systemd[1]: Starting Load Kernel Modules...
ash: write error: No such device
  Couldn't write new UDC
```
*   **Status:** **Blocker**. The `/config/usb_gadget/g1` directory exists, but the `UDC` attribute cannot be written to. This implies either the UDC driver (likely `dwc3` or `ci_hdrc`) hasn't probed successfully or the gadget configuration is missing a required component (like a string or function) that prevents binding.

#### 4. Touchscreen (stmfts)
```
[   17.332289]  _regulator_put+0x4c/0x54 (P)
[   17.701372] stmfts 1-0049: probe with driver stmfts failed with error -110
```
*   **Status:** **Investigating**. The `stmfts` touchscreen driver fails with `-110` (ETIMEDOUT). There are also regulator warnings during probe. This suggests the I2C communication is failing, possibly due to incorrect pinctrl or power state.

## Log: Jan 31, 2026 (Boot Attempt v28)

### Summary
The kernel booted with the updated `0xa8001000` framebuffer address. However, critical issues persist with storage and display initialization.

### Critical Errors

#### 1. Storage (SDHCI/MMC)
```
[    1.985961] msm8917-pinctrl 1000000.pinctrl: invalid function sdc1 in map table
[    2.005451] msm8917-pinctrl 1000000.pinctrl: invalid group "sdc1_clk" for function "gpio"
...
[    2.878361] mmc1: Invalid vdd 0x10
[    2.895596] WARNING: CPU: 0 PID: 48 at drivers/mmc/host/sdhci.c:2129 sdhci_set_power_noreg+0xf8/0x27c
```
*   **Analysis:** The `pinctrl-msm8917` driver explicitly rejects the `sdc1` and `sdc2` pin configurations. Examination of the driver source (`pinctrl-msm8917.c`) reveals that while `SDC_PINGROUP` macros are used, the corresponding **functions** (e.g., `msm_mux_sdc1`) are likely missing or mismatched in the `msm8917_functions` array. This causes the pinctrl subsystem to fail, leaving the SDHCI controller in an invalid state (hence the `Invalid vdd` panic).
*   **Resolution:** We are removing `pinctrl-0` and `pinctrl-1` properties from the `sdhc_1` and `sdhc_2` nodes in the DTS. We will rely on the bootloader (`lk2nd`) to configure these pins correctly before the kernel starts.

#### 2. Display (Simple Framebuffer)
```
[    1.667451] simple-framebuffer a8001000.framebuffer: [drm] preferring "memory-region" over "reg" property
[    1.671183] [drm] Initialized simpledrm 1.0.0 for a8001000.framebuffer on minor 0
...
[    6.506742] [pmOS-rd]: tfb_acquire_fb() failed with error code: 7
```
*   **Analysis:** The framebuffer was successfully registered at the new address `0xa8001000`. However, the visual output is still skewed (shifted right) and has the wrong color format (blue penguin).
    *   **Skew:** Likely a stride mismatch. The previous stride `3200` (800 * 4) might be incorrect if the hardware scanline padding is different. We will try to adjust this or check if `lk2nd` is passing a different stride.
    *   **Color:** The "blue penguin" indicates an RGB vs BGR mismatch.
*   **Resolution:** Changing the format in DTS from `a8r8g8b8` to `a8b8g8r8` to correct the colors.

#### 3. Power Management (Clocks)
*   **Observation:** The display and other peripherals may shut down if their clocks are deemed "unused" by the kernel during late boot.
*   **Resolution:** Added `clk_ignore_unused` and `pd_ignore_unused` to the kernel command line to prevent aggressive power gating of critical clocks required by the display and eMMC before their drivers fully claim them.

## Previous Logs
(Older logs archived)