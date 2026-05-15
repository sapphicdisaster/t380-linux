# USB & Peripheral Research — 2026-04-25

## Summary of Findings

This session focused on identifying and resolving a critical USB networking regression on the Samsung gta2swifi (SM-T380) running mainline Linux. The regression was traced to a combination of missing hardware nodes and property mismatches in the manual DTS.

### 1. USB Regression Root Cause
- **Problem**: USB networking interface was missing on the host, despite `ci_hdrc_msm` probing successfully.
- **Forensics**:
    - Identified a dangling `extcon = <&usb_vbus>;` reference in `gta2swifi_pmos_manual.dts` with no corresponding definition for `usb_vbus`.
    - Found that the kernel now requires an extcon signal (`CONFIG_EXTCON_USB_DUMMY=y`) to enable the peripheral stack.
- **Regression Analysis**: The hardware MUIC configuration was lost during Step 11/12 restoration from the `centered_success` baseline, which lacked these later refinements.

### 2. Hardware MUIC Restoration
- **Restore (Layer 2)**: Re-integrated the bit-banged **`i2c_8`** bus using **GPIO 16 (SDA)** and **GPIO 17 (SCL)**.
- **MUIC Node**: Restored the **`muic: muic@25`** node (`siliconmitus,sm5703-muic`) with its interrupt on **GPIO 28** and **switch-gpios** on **GPIO 40**.
- **Result**: The USB controller now has a "proper" hardware-backed extcon to detect cable insertion and VBUS presence.

### 3. USB & PHY Property Alignment
- **PHY Style**: Reverted the `&usb` node to use **`usb-phy = <&usb_hs_phy>;`** instead of the mainline `phys` style. This property is required by the specific `ci-hdrc-msm` driver variant in use.
- **Mode Enforcement**: Kept `dr_mode = "peripheral"` to ensure the controller enters the correct state regardless of CC logic (S2MM005) status.

### 4. Step 10 Peripheral Audit (Verified)
- **Power Rails**: Confirmed `L5`, `L6`, `L7`, `L13`, and `L15` are all set to `always-on` in `rpm_requests`.
- **Mux/Hub Enablement**: Verified `pericom_en` (GPIO 131) and `usb_hub_en` (GPIO 100) regulators are correctly defined and active.
- **Touchscreen**: Verified **1600x2560** resolution for `stmfts`.
- **DSI PHY**: Verified `vddio-supply` linkage to `pm8937_l6`.

### 5. Build System Synchronization
- **Device Bump**: `device-samsung-gta2swifi` pkgrel 111 → **112**.
- **Kernel Bump**: `linux-postmarketos-qcom-msm8917` pkgrel 105 → **106**.
- **DTS Propagation**: Confirmed `rebuild_all.sh` correctly copies the root `gta2swifi_pmos_manual.dts` to the kernel tree during the build.

## Expected Outcome
The next build will contain a fully valid device tree that provides the kernel with the necessary hardware triggers to initialize the USB gadget stack. Functional SSH connectivity at `172.16.42.1` is expected to be restored.

### 7. lk2nd Shim Breakthrough (SBOOT Bypass)
- **Problem**: Samsung's SBOOT rigorously verified the DTB, causing a "Can't get fdt" or "device tree address failed" error when attempting to boot monolithic `lk2nd` images.
- **The Breakthrough**: Successfully bypassed SBOOT verification using a **Two-Stage Shim** approach.
    - **Stage 1 (Shim)**: A minimal `lk2nd` build with **zero internal DTBs**. It relies on an external **QCDT Multi-DTB Image** (Golden Image) containing the original stock firmware DTBs. SBOOT verifies the "Golden" QCDT and allows execution.
    - **Stage 2 (Payload)**: The full `lk2nd` binary with its own **bundled Monolithic DTB**. This stage is chainloaded by Stage 1, effectively bypassing the primary bootloader's DTB restrictions.
- **Golden QCDT Discovery**: Identified that the tablet's SBOOT requires a specific DTB table signature. Discovered a working mapping of 5 legacy DTBs covering revisions 0x0 through 0x5.
    - **SM-T380 ID Mapping**: The device reports `Platform ID: 307, Hardware ID: 0x8, Subtype: 0`.
    - **SBOOT Error Signature**: Discovered that a `FAILED (remote: 'dtb not found')` error when using `fastboot boot` actually indicates an SBOOT-level parsing failure (rejection of the QCDT structure), whereas lk2nd typically reports `Getting device tree address failed` if it matches the rev but fails to load.
- **Trap Avoidance**:
    - **WCNSS removal**: Removed the `wcnss_region` from the Monolithic DTS as it resides in a "Danger Zone" (`0x85a00000 - 0xaf97ffff`) where any access triggers an immediate watchdog reboot.
    - **SDHC2 disabling**: Disabled the SD card slot MMIO range in Stage 2 to prevent early initialization reboots.
- **Result**: Successfully reached the **lk2nd splash screen** and confirmed stable eMMC access.
- **Transition to Standalone (v0id)**: Since Stage 1 is fully SBOOT-compatible and provides hardware visibility, Stage 2 has been retired. The loader has been refitted into a standalone primary bootloader identified as **`lk2nd-v0id`**.
- **Current Blocker**: The device reboots during the transition to the PMOS kernel payload. This indicates the issue is likely a payload/DTS conflict rather than a bootloader handoff failure.

### 8. Granular Handover Debugging (2026-04-26)
To isolate the exact point of failure during the "fastboot continue" (storage boot) sequence, we instrumented `aboot.c` with deterministic visual markers after the initial **Magenta** jump preparation.

**Observed Sequence:**
1.  **Green**: Platform Uninit Done.
2.  **Gray Block**: Tags and Security markers.
3.  **Blue**: Target Uninit.
4.  **Loop (Yellow, Blue, Gray) * 6**: eMMC partition scanning and label probing.
5.  **Magenta**: Final Jump Preparation (Caches Flushed, Ramoops Written).
6.  **Gray Block**: Final teardown markers.
7.  **Blue**: Re-entry into `boot_linux` from `lk2nd_boot_label`.
8.  **Gray**: Tags Ready (Post-Magenta).
9.  **Cyan**: `boot_linux` Entry.
10. **2x Gray**: Tags Ready / VB Done markers.
11. **Purple**: Forced 64-bit mode.
12. **Gray**: DT Update Done.
13. **White**: Device Tree Patching Success.
14. **Grey**: Tags Ready.
15. **Red**: **LAST VISIBLE COLOR.** Cache Disabled.
16. **Crash/Reboot**: Occurs before the **Light Blue** (MMU Disabled) marker is reached.

**Hypothesis: The "Red" Crash**
The crash occurs immediately after `arch_disable_cache(UCACHE)` but before the `arch_disable_mmu()` block completes (as **Light Blue** is never seen). 

- **State**: Caches are OFF. MMU is still ON (initially).
- **Failure Point**: The device hangs or reboots during the transition from cached/mapped execution to non-cached execution, or specifically during the `arch_disable_mmu()` call.
- **Potential Causes**:
    1.  **Instruction Fetch Failure**: Once caches are disabled, the CPU must fetch instructions directly from RAM. If the memory containing the current code (around `arch_disable_mmu`) was not properly flushed/mapped as Write-Through, the CPU might fetch garbage or stale data.
    2.  **MMU/Physical Mismatch**: Although `lk2nd` uses 1:1 mapping, the actual `arch_disable_mmu` implementation (assembly) might be performing operations that rely on a specific cache state or memory ordering that is violated once `UCACHE` is disabled.
    3.  **Stack Corruption**: If the stack resides in a region that behaves differently with caches disabled (e.g. requires explicit barriers), the `bl arch_disable_mmu` might fail to return or corrupt the PC.

**Next Diagnostic Step**: Move the **Light Blue** marker *inside* the MMU disable block or immediately before it to see if we can catch the exact instruction. If Red is the absolute end, the problem is likely the act of disabling caches while executing in that specific RAM region.
