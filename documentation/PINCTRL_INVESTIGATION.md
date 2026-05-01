# Pinctrl Investigation & Strategy - Samsung SM-T380 (gta2swifi)

## Summary of Findings (2026-02-01)

### Build System Artifact: "tlmm not found"
A build error reporting `Label or path mdss_dsi0 not found` and `tlmm not found` was identified as an artifact of the `APKBUILD` process. The `prepare()` function was copying a standalone DTS from `pmaports` over the source tree, breaking include paths. 
- **Fix:** Disabled the `cp` operations in `APKBUILD` and used `pmbootstrap build --src` to build directly from the correctly configured local source tree.

### SimpleFB Format Regression
While `lk2nd` reports the format as `b8g8r8` (24bpp), the mainline kernel's `simplefb` driver appears to reject this string with error `-22` (Invalid argument). 
- **Fix:** Switched to `r8g8b8` in the DTS. If this still fails, `a8r8g8b8` (32bpp) should be attempted as some drivers expect 32-bit alignment even for 24-bit data.

### Required Clock Frequencies
The MMC controllers (`sdhci_msm`) and the USB HS PHY were deferring probe indefinitely due to missing `xo` and `sleep` clocks.
- **Fix:** Defined `clock-frequency = <19200000>;` for `&xo_board` and `clock-frequency = <32768>;` for `&sleep_clk` in the device DTS to satisfy the dependencies of the GCC (Global Clock Controller).

### Reserved Memory & Label Mapping
- **Overlaps:** Fixed overlaps between `sec_debug`, `klog`, `qseecom`, and `ss_plog` by using exact offsets from the stock memory map.
- **Labels:** Confirmed that the `linux-msm89x7` tree requires standard labels like `&mpss_mem`, `&adsp_mem`, and `&wcnss_mem` for property merging.

## Rev05 Hardware Alignment (2026-03-03)

### Hardware Identifier Breakthrough
Analysis of `fastboot oem parsed-tags` and comparison with stock firmware revealed that the device is actually **Hardware Revision 05** (`qcom,board-id = <0x08 0x05>`), not Rev02 as previously assumed.

### Touchscreen Physical Mapping (Rev05)
The **Rev05 stock DTS** confirms a different physical wiring for the touchscreen compared to the Rev02 documentation:
- **Rev05 Bus:** **Hardware I2C3 (`&blsp1_i2c3`)** at address `0x78b7000`.
- **GPIOs:** **GPIO 10 (SDA)** and **GPIO 11 (SCL)**.
- **Verification:** `i2c-1` is successfully linked to the hardware QUP controller at `78b7000`. `i2cdetect -y -r 1` confirms a responsive device at `0x49`.

### Pinctrl & Power Alignment
1.  **I2C Optimization:** Increased `blsp1_i2c3` frequency to **400kHz** to match stock Rev05 timing.
2.  **ID/Reset Pins:** Identified GPIO 24 and GPIO 43 as critical identification/strapping pins (`stm,tsp-id1` and `stm,tsp-id2` in stock).
    - **Fix:** Assigned `tsp_id_default` (driving both high) to the `touchscreen@49` node's `pinctrl-0`.
3.  **Regulator Verification:** Confirmed `tsp_io` (VDD 1.8V) and `tsp_avdd` (AVDD 3.0V) are correctly mapped to **GPIO 91** and **GPIO 92** respectively.
    - **Fix:** Added `tsp_id_default` to the touchscreen's active pinctrl state to ensure the chip is taken out of any power-on reset state.

### STMFTS Driver Debugging
Despite the hardware being responsive to `i2cdetect`, the `stmfts` driver initially failed with `-110` (ETIMEDOUT).
- **Recent Progress:** Successfully read chip info (`0x80`) after migrating the driver to **raw `i2c_transfer`** with a split write-delay-read sequence (10ms delay). 
- **Current Data:** Chip info read as `36 70 01 00 96 19 00 00`.
- **Status:** I2C communication is verified; debugging continues for subsequent command timeouts during probe.

### Final Resolution Steps
1.  **lk2nd Alignment:** Updated the `lk2nd` bundled DTS to Rev05 with 400kHz I2C3 and ID pin pinctrl.
2.  **Kernel DTS Migration:**
    - Moved the `stmfts` touchscreen node to `&blsp1_i2c3`.
    - Enabled `blsp1_i2c3` with correct pinctrl (GPIO 10/11, function `blsp_i2c3`).
    - Assigned ID pins (GPIO 24/43) to the touchscreen pinctrl.
3.  **Interrupt Confirmation:** Confirmed **GPIO 65** is the correct interrupt line.

---

## Rev05 DTS Alignment & STMFTS Debugging (2026-03-04)

### TSP Interrupt & ID Pin Alignment
Comparing our manual DTS with the **Stock Rev05 DTS** (`dtsanalysis/stock_rev05.dts`) revealed subtle pinctrl mismatches that may have contributed to the `0xa0` command timeout.

- **GPIO 65 (Interrupt):** 
    - **Previous:** `bias-pull-up`.
    - **New:** **`bias-disable`** (matching stock `tsp_int_active`).
    - **Observation:** Even with `bias-disable`, the pin measures `high` in `/sys/kernel/debug/gpio`, confirming the `stmfts` chip is actively driving the line or an external pull-up exists on the Rev05 board.
- **GPIO 24/43 (ID Pins):** 
    - **Previous:** `bias-pull-up`.
    - **New:** **`bias-disable`** (matching stock `tsp_id` default state). Both remain `output-high`.

### Driver Instrumentation & Timing
To diagnose the `-110` (ETIMEDOUT) during `STMFTS_SYSTEM_RESET` (0xa0), the following changes were made to `stmfts.c`:
1.  **Clearing Read:** Added a manual event read (command `0x86`) *before* sending the reset command to clear any stale states in the chip's buffer.
2.  **Increased Delay:** Bumped the pre-reset delay to **100ms**.
3.  **ISR Logging:** Added `pr_info` to `stmfts_irq_handler` to explicitly log "Interrupt triggered!" when the hardware pulls the line.
4.  **Raw Data Logging:** Added hex-dumping of the 32-byte event buffer in `stmfts_read_events`.

### Current Status
- **I2C Communication:** Rock-solid for `0x80` (Chip Info).
- **Blocker:** The chip is not pulling GPIO 65 low after the `0xa0` command. We are testing if `bias-disable` on the SoC side allows the chip to signal correctly or if the `IRQ_TYPE_EDGE_FALLING` trigger is required to catch a brief pulse.

---

## Historical Investigation (Jan 31, 2026)

### SDC (Storage) Pin Configuration Issue
We encountered persistent errors during boot regarding the SD card controller pins:
`msm8917-pinctrl 1000000.pinctrl: invalid function sdc1 in map table`

#### Root Cause
The mainline `pinctrl-msm8917.c` driver defines `SDC_PINGROUP` for `sdc1_clk`, `sdc1_cmd`, etc., but it appears to lack the corresponding generic function definitions in the `msm8917_functions` array. The device tree tries to assign the function `sdc1` to these pins, but the driver does not recognize `sdc1` as a valid mux function.

#### Resolution Strategy: Fix Driver (Verified Feb 10, 2026)
Initially, we used an "Adopt-Pinctrl" strategy to bypass errors by deleting pinctrl properties in the DTS. However, we have now implemented a proper fix by patching the kernel driver.

#### Root Cause (Confirmed)
The mainline `pinctrl-msm8917.c` driver was missing the `sdc1`, `sdc2`, and `qdsd` function definitions in its internal mux table, even though it defined the pins. This caused the kernel to reject any DTS node attempting to use these functions.

#### Implementation (Kernel Patch)
We modified `drivers/pinctrl/qcom/pinctrl-msm8917.c` to:
1.  Add `msm_mux_sdc1`, `msm_mux_sdc2`, and `msm_mux_qdsd` to the `msm8917_functions` enum and array.
2.  Define group arrays for these functions (e.g., `sdc1_groups`).
3.  Update the `SDC_PINGROUP` macro to correctly populate the `.funcs` and `.nfuncs` fields of the pingroup structure.
4.  Apply these functions to the corresponding SDC and QDSD groups.

#### Result
The "Adopt-Pinctrl" workaround is **OBSOLETE**. The DTS now uses standard pinctrl linking for `&sdhc_1` and `&sdhc_2`, ensuring proper voltage and drive strength configuration by the kernel.

### Display Horizontal Offset & Stride
Logs from `lk2nd` revealed:
`MDP continuous splash detected: pipe RGB_0, base: 0xa8001000, stride: 2400, src: 800x1280`

The previous 3200 stride was incorrect for this panel's 24bpp mode (800 * 3 = 2400). We updated `simple-framebuffer` to use `stride = <2400>`.

### MMC Supply Name Porting
The stock/legacy DTS used `vdd-supply` and `vdd-io-supply`. Mainline drivers expect `vmmc-supply` and `vqmmc-supply`. 

### Label Mismatches (tlmm vs msmgpio)
We confirmed that for the Affenull (`linux-msm89x7`) kernel, the **ONLY** valid labels are:
- `&tlmm` (Pin controller)
- `&mdss_dsi0` (DSI controller)
- `&mdss_dsi0_out` (DSI endpoint)

---



## Storage & Voltage Investigation (2026-02-08)



### SDHCI Pin Mapping

The SDHCI controllers require explicit pinctrl linking to avoid "power_noreg" warnings and probe failures. 

- **SDHC1 (eMMC)**: Linked to `&sdc1_default` and `&sdc1_sleep`.

- **SDHC2 (SD)**: Linked to `&sdc2_default` and `&sdc2_sleep`.



### Regulator Mapping (Verified via Stock DTS)

Stock phandle mapping revealed custom regulator configurations for the Samsung variant:

- **SDHC1 vmmc-supply**: `eldo2` (Fixed regulator enabled by PMIC GPIO 7).

- **SDHC1 vqmmc-supply**: `pm8937_l5` (1.8V).

- **SDHC2 vmmc-supply**: `pm8937_l22` (2.8V).

- **SDHC2 vqmmc-supply**: `pm8937_l12` (1.8V - 2.95V).

- **Display vsp-supply**: `vsp_supply` (Fixed regulator enabled by SoC GPIO 94).



### Display Pinctrl (Corrected)

- **Reset GPIO**: SoC GPIO 60.

- **VSP Enable**: SoC GPIO 94.

- **DSI Pins**: GPIOs 60, 98, 115, 133 (Standard MDSS DSI).

### USB Pin Mapping (Verified Feb 25, 2026)
USB connectivity relies on several SoC GPIOs for PHY control, Type-C role switching, and hub management:
- **USB PHY Reset**: SoC GPIO 61 (phy_reset).
- **USB PHY Core**: SoC GPIO 98.
- **USB PHY AHB**: SoC GPIO 115.
- **Type-C Enable (Pericom)**: SoC GPIO 131. In stock `rev02`, this is `pericom,enb-gpio`. We drive it **LOW** via `pericom_en` regulator to enable the mux.
- **USB Mode Select**: SoC GPIO 130. Used in stock for mode detection.
- **USB Hub Reset**: SoC GPIO 100. Used for `usb2533_hub_reset`. We drive it **HIGH** via `usb_hub_en` regulator to take the hub out of reset.

These are managed by the `&usb_hs_phy`, `&usb`, and custom `regulator-fixed` nodes in the manual DTS.


### RPM & Touchscreen Refinement (Feb 26, 2026 - Turn 3)

#### SMSM Index & Mailbox Fix
The previous Turn 2 fix for `mboxes` in `msm8917.dtsi` still resulted in parse errors.
- **Problem**: `wcnss@6` was out-of-bounds for the 4-entry `mboxes` list. `apps@0` failed because of the `<0>` NULL phandle.
- **Fix**: 
    - Changed `wcnss@6` to `wcnss@3` (matching stock Processor ID 3).
    - Added `mpss@2` (Modem) node.
    - Updated `mboxes` to `<0>, <&apcs 13>, <&apcs 12>, <&apcs 19>;`. 
    - While `apps@0` (index 0) still returns a parse error due to the NULL phandle, the remote processor mailboxes (ADSP, Modem, WCNSS) are now correctly indexed and should initialize.

#### Touchscreen ETIMEDOUT Fixes
The `stmfts` probe failed with error `-110` (ETIMEDOUT).
- **I2C Speed**: Reduced `blsp1_i2c3` frequency from 400kHz to **100kHz**, matching stock configuration.
- **Identification Pins**: Added `tsp_id_default` pinctrl for GPIO 24 and GPIO 43. These were set to `output-high` with `bias-pull-up` as they are used for chip identification/enable in stock.

---

### RPM Mailbox & Touchscreen Power Refinement (Feb 26, 2026 - Turn 2)

#### RPM Mailbox (SMSM) Correction
The SoC `msm8917.dtsi` was using `<0 0>` to represent null mailboxes in the `mboxes` property. This caused an `of_parse_phandle_with_args` failure, breaking the RPM communication channel.
- **Fix**: Updated `mboxes` to use `<0>` for null entries (e.g., `mboxes = <0>, <&apcs 13>, <0>, <&apcs 19>;`), which aligns with the kernel's expectation for `#mbox-cells = <1>`.

#### Touchscreen Reset Conflict
Manual DTS previously assigned GPIO 60 as `reset-gpios` for the touchscreen. 
- **Conflict**: GPIO 60 is actually the **Display Reset** in stock hardware. The `stmfts` touchscreen on this device does not appear to use a dedicated reset GPIO in its active state (relying on I2C software reset and power-cycling).
- **Fix**: Removed `reset-gpios` from the `touchscreen@49` node to prevent hardware contention with the display.

#### Touchscreen Power (L10)
Stock DTS revealed a 2.8V supply (`vcc_28` / `l10`) in addition to the 1.8V (`tsp_io`) and 3.0V (`tsp_avdd`) regulators.
- **Action**: Set `pm8937_l10` to `regulator-always-on` to ensure the chip has all necessary voltage rails before I2C communication is attempted.

#### Storage Status
- **Success**: SD Card (`sdhc2`) is fully functional. Confirmed successful mount of `/dev/mmcblk0p1` via SSH.

---

### Touchscreen Regulator & Pinctrl Refinement (Feb 26, 2026)

#### Observation
The `stmfts` touchscreen driver failed to communicate with the hardware on I2C3 (mapped as `i2c-2`), and the `tsp_avdd` regulator was missing from the `/sys/class/regulator` list.

#### Root Cause
1. **Pinctrl Conflict**: Both `tsp_io` (GPIO 91) and `tsp_avdd` (GPIO 92) regulators were sharing a single `tsp_vregs_default` pinctrl node. While the kernel allows multiple users of a pinctrl node, it can cause issues if one regulator attempts to reconfigure the state while the other is active.
2. **GPIO Contention**: GPIO 92 was being held in an "input/low" state by the hardware/pinctrl framework, preventing the `regulator-fixed` driver from successfully driving it "high" to enable power.

#### Resolution
1. **Split Pinctrl**: Divided `tsp_vregs_default` into two separate nodes: `tsp_vreg_io_default` (GPIO 91) and `tsp_vreg_avdd_default` (GPIO 92). This ensures granular control over each regulator's pinctrl state.
2. **Corrected Indentation**: Fixed indentation issues in the manual DTS that might have affected the parsing of the `tsp_avdd` node.
3. **Always-On Enforcement**: Kept both regulators as `regulator-always-on` to ensure the touchscreen is powered immediately upon boot, bypassing any deferred probe or power-management issues during early initialization.
4. **QUP Conflict**: Explicitly disabled `blsp1_spi3` in the DTS. Since SPI3 and I2C3 share the same physical QUP hardware address (`78b7000`), disabling the unused SPI node prevents resource contention within the QUP controller.

---

## Final Resolution: SDC Pinctrl & Storage (Feb 10, 2026)

### The "GPIO Function" Trap (Updated Feb 11, 2026)
Investigation of Ramoops logs (`ramoops_v59_strings.txt`) revealed that the pinctrl driver was still rejecting the states even after the driver patch:
`msm8917-pinctrl 1000000.pinctrl: invalid group "sdc1_clk" for function "gpio"`

**Discovery:** 
1.  Dedicated SDC pins on the MSM8917 do **not** support the generic "gpio" function.
2.  In `msm8917.dtsi`, the `sdc1_default` nodes were missing the `function` property. When this property is missing, the kernel driver defaults to "gpio", which then fails for these specific pins.
3.  Explicitly setting `function = "gpio"` in sleep states (as previously attempted in some nodes) is also invalid for these pins.

**Final Fix:**
1.  **DTS Explicit Overrides:** Redefined `sdc1_default`, `sdc1_sleep`, `sdc2_default`, and `sdc2_sleep` inside the `&tlmm` block of `gta2swifi_pmos_manual.dts`.
2.  **Function Enforcement:** Every subnode (`clk-pins`, `cmd-pins`, `data-pins`) now explicitly sets `function = "sdc1"` (or `"sdc2"`), even in the `sleep` state. This satisfies the driver's requirement that these pins always be mapped to their dedicated controller function.
3.  **Build Sync:** Updated `rebuild_all.sh` to ensure `gta2swifi_pmos_manual.dts` is synced to the kernel tree as `apq8017-samsung-gta2swifi-rev02.dts` before compilation, as the build system was previously using an unpatched version from the tree.

### Regulator Parity (Rev02) (Corrected)
- **SDHC2 (SD Card) VMMC:** Corrected to `vmmc-supply = <&pm8937_l11>;` (2.95V) based on `phandle = <0x6e>` in stock DTS. Previous use of `l22` was based on an incorrect mapping.

## Stock Rev02 Regulator & Pinctrl Mapping (Verified Feb 11, 2026)

Based on direct analysis of `temp_samfw/stock_rev02.dts`:

### SDHCI Regulators
- **SDHC1 (eMMC - 7824900):**
    - `vmmc-supply`: `phandle <0x10d>` -> `rpm-regulator-ldoa8` -> `pm8917_l8` (2.9V).
    - `vqmmc-supply`: `phandle <0xcf>` -> `rpm-regulator-ldoa5` -> `pm8917_l5` (1.8V).
- **SDHC2 (SD Card - 7864900):**
    - `vmmc-supply`: `phandle <0x6e>` -> `rpm-regulator-ldoa11` -> `pm8917_l11` (2.95V).
    - `vqmmc-supply`: `phandle <0x6f>` -> `rpm-regulator-ldoa12` -> `pm8917_l12` (1.8V-2.95V).

### Touchscreen (STM FingerTip)
- **Compatible:** `st,stmfts`
- **I2C Bus:** `blsp1_i2c3` (`0x78b7000`) at address `0x49`.
- **Regulators:**
    - `vdd-supply` ("tsp_io"): `phandle <0xe8>` -> Fixed Regulator (GPIO 91).
    - `avdd-supply` ("tsp_avdd"): `phandle <0xe9>` -> Fixed Regulator (GPIO 92).
- **GPIOs:**
    - **Interrupt:** GPIO 65 (`IRQ_TYPE_LEVEL_LOW`).
    - **Reset:** GPIO 64.
- **Pinctrl:** Uses `gpio64` and `gpio65` with specific drive strengths (Active: 8mA/Pull-Up, Suspend: 2mA/Pull-Down).

### Other Key Regulators
- **Display VSP:** `eldo2` (Fixed Regulator, GPIO 7) -> `linux,phandle <0xce>`.
- **MDSS DSI0:**
    - `vdd-supply`: `pm8937_l17` (2.8V).
    - `vdda-supply`: `pm8937_l2` (1.2V).
    - `vddio-supply`: `pm8937_l6` (1.8V).
    - `vddlcd-supply`: `pm8937_l15` (1.8V-3.3V).

---

## New Discovery: Touchscreen Integration (ST-Microelectronics FingerTip)

### Hardware Mapping
Based on analysis of the Samsung Stock DTS (`stock_rev02.dts`), the touchscreen was identified as an **STM FingerTip** device.

- **Bus:** `&blsp1_i2c3` (I2C Address `0x49`).
- **Compatible:** `st,stmfts`.
- **Interrupt:** SoC GPIO 65 (`IRQ_TYPE_LEVEL_LOW`).
- **Reset:** SoC GPIO 64.
- **Pinctrl:** Linked to `tsp_int_default` (GPIO 65/64).

### Power Management
The touchscreen uses two dedicated fixed regulators enabled via SoC GPIOs:
- **tsp_io (VDD):** SoC GPIO 91.
- **tsp_avdd (AVDD):** SoC GPIO 92.

Both are configured as `regulator-fixed` and set to `regulator-boot-on` to ensure early initialization during the boot process.

### Regulator Stability & Shutdown Prevention (Feb 14, 2026)
Logs revealed that several critical regulators were being disabled by the kernel's regulator framework at ~32 seconds into boot, likely due to being unused by any probed driver at that stage.
- **Affected Regulators**: `tlmm94_vreg` (Display Enable?), `eldo2` (VSP), `tsp_io`, and `tsp_avdd`.
- **Fix**: Applied `regulator-always-on;` to these nodes in `gta2swifi_pmos_manual.dts` to ensure power remains stable throughout the initramfs and early userspace stages.

### I2C3 (Touchscreen) Pinctrl (Feb 15, 2026)
- **Observation**: `stmfts` probe failed with `-110` (Timeout).
- **Discovery**: The `&blsp1_i2c3` node in `gta2swifi_pmos_manual.dts` was missing `pinctrl` links, even though the pins (GPIO 10, 11) are defined in the SoC DTSI.
- **Fix**: Added `pinctrl-0 = <&blsp1_i2c3_default>;` and `pinctrl-names = "default";` to the `&blsp1_i2c3` node to ensure the I2C bus is correctly muxed.

### USB PHY Reset & Connectivity (Verified Feb 15, 2026)
- **Observation**: USB Gadget failing to bind to UDC (`write error: No such device`).
- **Correction (PHY Power)**: Based on `stock_rev02.dts` phandle `0x11`, the USB PHY VDD supply is linked to `&pm8937_l2` (1.2V), not `s1`. 
- **Correction (Mode)**: Setting `dr_mode = "peripheral";` in the `&usb` node improved gadget stability during initial binding.
- **Update (Feb 16)**: `ci_hdrc_msm` probe succeeded, but core `ci_hdrc.0` is deferred (`reason unknown`). 
- **Pinctrl/GPIO**: USB connectivity relies on the following SoC GPIOs for the PHY and controller:
    - **USB PHY Reset**: SoC GPIO 61 (phy_reset). 
    - **USB PHY Core**: SoC GPIO 98.
    - **USB PHY AHB**: SoC GPIO 115.
- **Status**: Gadget modules (`libcomposite`, `usb_f_ncm`) now specified in `deviceinfo` to ensure early UDC availability.

## Stock Rev02 Touchscreen GPIO & Pinctrl Mapping (Verified Feb 22, 2026)

Detailed analysis of `temp_samfw/stock_rev02.dts` (Hardware Rev02) reveals the following configuration for the **STM FingerTip** touchscreen:

### Core GPIOs
- **Interrupt (tsp_int):** SoC GPIO 65 (`IRQ_TYPE_LEVEL_LOW`).
- **Reset:** Not explicitly defined as a single `reset-gpio` property in the stock `touchscreen@49` node, but managed via pinctrl/state transitions. (Manual DTS currently uses GPIO 64, which is `CAM_VDIG` in stock - **Potential Conflict**).
- **TSP ID (tsp_id):** SoC GPIO 24 and SoC GPIO 43 (used in `pinctrl-2` "default" state).

### Power Regulators (Fixed)
- **tsp_io (VDD):** SoC GPIO 91 (`regulator-fixed`).
- **tsp_avdd (AVDD):** SoC GPIO 92 (`regulator-fixed`).

### Pinctrl States (Stock Phandles)
- **pinctrl-0 ("on_state"):** Phandles `0xe8` (GPIO 65) and `0xe9` (GPIO 91, 92).
- **pinctrl-1 ("off_state"):** Phandles `0xea` (GPIO 65) and `0xeb` (GPIO 91, 92).
- **pinctrl-2 ("default"):** Phandles `0xec` (GPIO 24, 43) and `0xed` (GPIO 91, 92).

### Observations & Conflicts
1. **Reset Pin:** The manual DTS reset pin `tlmm 64` is assigned to Camera VDIG in stock. We should verify if a dedicated reset pin exists or if power-cycling `91/92` is the intended reset mechanism.
2. **I2C3 Bus:** Stock uses standard QUP I2C configuration at `0x78b7000`.
3. **TSP ID Pins:** GPIO 24 and 43 are actively managed in the "default" pinctrl state, likely for hardware identification or strapping.

### USB PHY Structure (Mainline Compatibility)
- **Observation**: `ci_hdrc_msm` was failing to probe the core `ci_hdrc.0` device because the PHY was not properly structured in the DTS.
- **Fix**: Moved the `usb_hs_phy` node into a `ulpi` child node inside `&usb`. This structure is required by the `ci_hdrc_msm` driver to correctly identify the PHY type and initialize the interface.
- **Clock/Reset IDs**: Used numerical indices for clocks (`144`, `142`) and resets (`2`, `4`) in the `usb_hs_phy` node to ensure compatibility with the kernel's `dt-bindings`.

### Touchscreen Cleanup (STM FingerTip)
- **Reset Pin Conflict**: GPIO 64 was identified as `CAM_VDIG` in the stock `rev02` DTS, not a touchscreen reset pin. The `stmfts` driver does not use a reset GPIO (it uses I2C software reset).
- **Fix**: Removed `reset-gpios` from the `touchscreen@49` node to avoid conflicts with camera power.
- **ID Pins (tsp_id)**: Added SoC GPIO 24 and 43 to the `&tlmm` node as `tsp_id_default`. These pins are used in the "default" pinctrl state in stock `rev02` for hardware identification.
- **Status**: Communication currently timing out (`-110`). Power regulators (`91`, `92`) and Interrupt (`65`) are verified, but the device remains unresponsive on the I2C bus.

---

## Display & Panel Integration (Feb 15, 2026)

### S6D7AA0X11 Panel Driver
- **Discovery**: The kernel was missing the specific `S6D7AA0X11` panel driver, which resulted in a black screen after the initial `simplefb` splash.
- **Fix**: Enabled `CONFIG_DRM_PANEL_SAMSUNG_S6D7AA0X11=m` and `CONFIG_DRM_SIMPLEDRM=y` in the kernel configuration.
- **DTS Compatibility**: The `dsi_panel` node now uses `compatible = "samsung,s6d7aa0x11-tv080wxm", "lk2nd,panel";` to match the mainline driver.

### OSK & Buffyboard Geometry
- **Discovery**: `tfb_acquire_fb()` failed with Error 7 (EINVAL) when using 800px width with an offset.
- **Fix**: Implemented "Safer Range" `--geometry=768x1280@128,0` for both `unl0kr` and `buffyboard` to ensure the memory range stays within the 960px hardware scanline limit.
- **Update (Feb 16)**: Even with kernel accepting `768x1280`, `tfb` still returns Error 7. Investigating bit-depth mismatch (24 vs 32).

### SimpleFB GBR Format Patch (Feb 16, 2026)
- **Problem**: Kernel rejected `format = "g8b8r8"` with error `-22` (Invalid Argument).
- **Root Cause**: The mainline `simplefb.h` header lacked a proper definition for the GBR color order used by `lk2nd` on this device.
- **Fix**: Patched `include/linux/platform_data/simplefb.h` to add `g8b8r8` (24bpp) and `g8b8r8x8` (32bpp) with correct bitfield offsets.
- **Color Test (v68)**: Switching to `g8r8b8` (R=8, G=16, B=0) to test **BRG** hardware byte order.

### DSI PHY & Controller Linkage
- **Observation**: `msm` DRM driver failed to initialize the display pipeline.
- **Fix**: Explicitly defined `&mdss_dsi0_phy` in the board DTS with `vdda-supply` and `vcca-supply` (both linked to `&pm8937_l2`). Linked the PHY to the controller using `phys = <&mdss_dsi0_phy>;` in the `&mdss_dsi0` node.

---

## Breakthrough: MUIC, Touchscreen & Stable Logs (Feb 25, 2026)

### Prong 1: Ramoops & Memory Stability
- **Problem**: Ramoops logs were heavily corrupted with bit-flips (e.g., "Lilux vepsion") and often clobbered by the OS.
- **Root Cause**: The memory region `0xaf980000` was not reserved in the DTS, leading the kernel to use it as general RAM.
- **Fix**: Added an explicit `ramoops@af980000` node to the `reserved-memory` section with the `no-map` property.
- **Overlaps**: Fixed a 512KB overlap between `other_ext_region` and `smem` by reducing `other_ext_region` size to `0x200000`.

### Prong 2: Touchscreen (STM FingerTip) Pinctrl
- **Observation**: The `stmfts` driver was silent in logs and unresponsive on the I2C bus.
- **Discovery**: The `&blsp1_i2c3` node was missing its pinctrl definition for the hardware I2C pins (GPIO 10, 11).
- **Fix**: Added `blsp1_i2c3_default` pinctrl to the `&tlmm` node and linked it to `&blsp1_i2c3`.
- **Reset**: Added `reset-gpios = <&tlmm 60 1>;` back to the node based on stock `rev02` behavior (even though the driver uses software reset, the hardware line needs to be held high).

### Prong 3: USB MUIC (Silicon Mitus SM5703)
- **Problem**: USB controller (`ci_hdrc`) probed but remained "blind" to host connections (no "Link Up").
- **Discovery (Stock DTS)**: The MUIC (Micro-USB IC) is an **SM5703** located on a separate bit-banged I2C bus (`i2c@8`) using **GPIO 16 (SDA)** and **GPIO 17 (SCL)**.
- **Fix (Bus)**: Defined `i2c-8` in the DTS using `i2c-gpio`.
- **Fix (MUIC)**: Added `muic: muic@25` node with `compatible = "siliconmitus,sm5703-muic"` and interrupt on **GPIO 28**.
- **Fix (Link)**: Added `extcon = <&muic>;` to the `&usb` node to allow the controller to receive cable-plugged events from the MUIC.
- **Hub Control**: Re-verified GPIO 100 as the USB Hub enable pin.

---

## Touchscreen & Hardware I2C Breakthrough (Feb 27, 2026)

### Correct I2C Bus for Touchscreen (Rev02)
Analysis of the stock `rev02` DTS compared against our bitbanged configuration revealed a critical mismatch in I2C bus usage.

- **Discovery:** The touchscreen (`@49`) is physically located on **Hardware I2C2 (blsp1_i2c2)**, which uses **GPIO 6 (SDA)** and **GPIO 7 (SCL)**.
- **Conflict:** We were previously using these pins for a bitbanged `i2c_11` bus.
- **Resolution:**
    1.  **Disabled `i2c_11`** bitbanged node.
    2.  **Enabled `&blsp1_i2c2`** hardware node.
    3.  Added **`blsp1_i2c2_default`** pinctrl (GPIO 6/7, function `blsp_i2c2`).
    4.  Moved the **`stmfts`** touchscreen node to `&blsp1_i2c2`.
- **Interrupt:** Re-confirmed **GPIO 65** as the correct interrupt line (`stm,irq_gpio` in stock).

### Fuel Gauge Migration
The SM5703 fuel gauge was also located on the bitbanged `i2c_11` (GPIO 6/7).
- **Action:** Moved the `sm5703-fuelgauge@71` node to the newly enabled hardware **`&blsp1_i2c2`** bus.

### SMSM Mailbox Format Fix
The `qcom-smsm` driver was failing to parse the `mboxes` property in `msm8917.dtsi`.
- **Root Cause:** The driver expects a 5-entry array representing the remote processors. Our 4-entry and incorrect cell-count formats were rejected.
- **Fix:** Updated `mboxes` to the 5-entry format: `mboxes = <0>, <0>, <&apcs 13>, <&apcs 12>, <&apcs 19>;`. This matches the standard Qualcomm layout where index 2 is ADSP, 3 is Modem, and 4 is WCNSS.

### Touchscreen Probe Status
- **Current Error:** `stmfts 2-0049: probe failed with error -110` (ETIMEDOUT).
- **Hypothesis:** While the bus and pins are now correct, the chip might be held in reset or lacking a clock that depends on the RPM/SMD link (which was broken until the SMSM fix above).

---

## WCNSS & Iris Hardware Plane Alignment (2026-03-17)

### Hardware Plane Bottleneck (Layer 2)
Investigation into the WCNSS firmware hang identified a critical power routing mismatch. The firmware was timing out during Iris RF initialization because the physical transceiver was electrically dead.

- **Discovery:** In the **Stock Rev05 DTB**, both the Iris Digital rail (`vdddig`) and the WCNSS I/O rail (`vddpx`) are physically tied to **L5 (1.8V)**. Our manual DTS previously pointed these to L6.
- **Vddmx Mapping:** Stock uses **L3** (`regulator-l3-level-ao`) for the Memory Crossbar logic. This rail was missing from the manual DTS.

### Surgical DTS Updates
1.  **Regulator Definition:** Added `pm8937_l3` (950mV-1225mV) to the RPM regulators node to provide the correct memory logic voltage.
2.  **Parent WCNSS PIL Power:**
    - `vddpx-supply = <&pm8937_l5>;` (1.8V - Corrected).
    - `vddmx-supply = <&pm8937_l3>;` (Logic Crossbar - Added).
    - `vddcx-supply = <&pm8937_l23>;` (Core Logic - Aligned to 1.2V).
3.  **Iris RF Sub-Node:**
    - `vdddig-supply = <&pm8937_l5>;` (Digital core power - Corrected).
    - Confirmed `vddxo` (L7), `vddrfa` (L19), and `vddpa` (L9) mappings.

### Protocol Layer Verification (Layer 1)
To ensure the SMSM handshake remains stable during this hardware transition, the legacy IPC mapping for MSM8917 was re-verified.
- **IPC Stability:** The WCNSS processor is **Host 4**. To prevent the kernel from hanging while searching for a non-existent Host 3 (Reserved/TZ), `qcom,ipc-3` is deliberately omitted, and `qcom,ipc-4 = <&apcs 19 0>;` is used for WCNSS communication.

### Expected Outcome
With L5 routed to the Iris digital core, the transceiver will now physically ACK the wake commands sent by the firmware, allowing the system to proceed past the handshake phase and into the `wcn36xx` NV push (Request 55).

---

## WCNSS Data Link & Power Plane Doorbell Breakthrough (2026-03-18)

### The "Silent Doorbell" (Layer 3 - Data Link)
Despite successful L3/L5 power initialization, the `wcn36xx` driver reported a timeout during the NV Push payload (Req 55). Architectural analysis identified a failure in the **Interrupt Doorbell** mechanism.

- **Problem:** The APPS processor sends a doorbell interrupt to WCNSS to signal that data is waiting in shared memory. Due to the malformed `mboxes` inheritance in the base `msm8917.dtsi`, the doorbell was never reaching the firmware.
- **Consequence:** The firmware remained idle, eventually triggering a hardware watchdog timeout (`dog.c:1684`) after ~56 seconds of silence.

### Surgical IPC Overrides
Applied strict APCS mailbox mapping for the MSM8917 wireless subsystem:
1.  **SMD Edge (Data/Control):** Overrode `smd-edge` inside `&wcnss` with `qcom,ipc = <&apcs 17 0>;`.
2.  **SMP2P Edge (Power States):** Overrode the root-level `&{/smp2p-wcnss}` node with `qcom,ipc = <&apcs 18 0>;`.
3.  **Mbox Detox:** Explicitly deleted the `/mboxes` properties in both nodes to prevent the kernel from attempting to use the broken generic mailbox core.

### NV Binary Verification
Confirmed that `WCNSS_qcom_wlan_nv.bin` is correctly bundled in the `device-samsung-gta2swifi` package. This ensures that once the doorbell unblocks the data plane, the firmware receives the Samsung-specific calibration data required for MAC initialization.

---

## Architectural Revert & Firmware Payload Pivot (2026-03-18)

### SMD/SMP2P Revert (Layer 3)
The attempt to use legacy `qcom,ipc` overrides for the SMD and SMP2P data links resulted in a complete severance of the WCNSS communication channels (Error -12: "remote side did not enter open state").

- **Correction:** The `qcom_smd` and `qcom_smp2p` drivers strictly require the generic `mboxes` framework to ring the hardware doorbell. The previous success in receiving the "WCNSS Version" string proves that the mailbox framework is functional for these specific nodes.
- **Action:** Reverted `smd-edge` and `smp2p-wcnss` to their original `mboxes` configuration. The `smsm_manual` fix remains in place as it address a driver-specific legacy fallback bug.

### Shift to Application Payload (Layer 4)
With the data link layer restored, the investigation pivots to why Request 55 (NV Push) triggers a timeout/watchdog crash.

- **Hypothesis:** Samsung's WCNSS firmware is notoriously strict regarding the radio calibration (NV) payload. If it receives a "Generic" payload due to a missing or mismatched binary, it aborts initialization and triggers the watchdog.
- **Audit:** Verified the `WCNSS_qcom_wlan_nv.bin` (29,816 bytes) in the `pmaports` directory. The binary contains structured calibration data, confirming it is not a generic placeholder.
- **Next Steps:** Ensure the kernel is correctly loading this Samsung-specific binary during the `wcn36xx` probe.

---

## WCNSS MAC Address Injection Strategy (2026-03-18)

### Architectural Gap: MAC Randomization vs. Samsung Strictness
Despite the presence of the stock NV binary, the firmware continued to reject Request 55 (NV Push). Analysis of the logs revealed that the `wcn36xx` driver was generating a randomized "Locally Administered" MAC address (02:xx:xx:xx:xx:xx).

- **Problem:** Samsung's WCNSS firmware is cryptographically and structurally strict. It refuses to acknowledge a calibration payload containing a randomized/invalid MAC OUI, leading to a silent hang and watchdog crash.
- **Discovery:** In a mainline environment, the `wcn36xx` driver lacks the proprietary parser for the Samsung dictionary (`.dat`) file. It relies entirely on the Device Tree to provide a valid MAC address before the NV push.
- **Action:** 
    - Injected `local-mac-address = [ 00 11 22 33 44 55 ];` into the `&wcnss` node in `gta2swifi_pmos_manual.dts`.
    - Removed the redundant `WCNSS_wlan_dictionary.dat` from the package as it is a null-operation in mainline.
    - Incremented `pkgrel` to `62`.

### Expected Outcome
By providing a structurally valid, non-randomized MAC address via DTS, the driver will override its randomized fallback. The firmware should recognize the valid OUI within the NV payload, successfully acknowledge Request 55, and initialize the `wlan0` interface.

---

## Package Propagation & Propagation Bump (2026-03-18)

### Build System Synchronization
To ensure that all structural DTS and firmware changes (Iris power routing, SMSM handshake, MAC injection) are correctly propagated into the `boot.img`, a coordinated `pkgrel` bump was performed across the core packages.

- **Action:**
    - Incremented `linux-postmarketos-qcom-msm8917` `pkgrel` to **45**.
    - Incremented `device-samsung-gta2swifi` `pkgrel` to **63**.
    - Re-verified all `sha512sums` in both `APKBUILD` files.
- **Verification:** This forces `pmbootstrap` to rebuild the kernel and the device package from the local source, ensuring the `gta2swifi_pmos_manual.dts` and the `WCNSS_qcom_wlan_nv.bin` are definitively included in the final image.
