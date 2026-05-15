# Clock Porting Strategy & Status (SM-T380)

## Current Status (2026-02-24)
- **Warning**: `gcc-msm8917 1800000.clock-controller: sync_state() pending due to ...`
- **Blockers**:
    1. `e3000.rng` (Random Number Generator)
    2. `1a00000.display-subsystem` (MDSS/DSI)
    3. `1d00000.venus` (Video Subsystem)

## Analysis
The `sync_state` callback is delayed until all consumers of the clock controller have successfully probed. This prevents the kernel from gating unused clocks, which can lead to power drain or instability if the bootloader left clocks in an odd state.

### 1. RNG (`e3000.rng`)
- **Issue**: Likely waiting for a clock that isn't being provided or a secure monitor call that fails.
- **Action**: Check `qcom,msm-rng` binding and required clocks in `msm8917.dtsi`.

### 2. Display (`1a00000.display-subsystem`)
- **Issue**: The `mdss` node probes, but the `dsi` or `panel` children might be failing or deferring.
- **Log Evidence**: `simple-framebuffer` works, but `msm_drm` is blacklisted.
- **Action**: Once `msm_drm` is enabled, this should resolve if the panel driver is correct.

### 3. Venus (`1d00000.venus`)
- **Issue**: `failed to lookup reserved memory-region`.
- **Log Evidence**: `qcom-venus 1d00000.venus: probe with driver qcom-venus failed with error -22`.
- **Action**: Verify `venus_region` in `reserved-memory` matches the expected size and address for the firmware.

## Plan
1.  **Prioritize USB**: Ensure stable USB/SSH before tackling complex subsystems like Video/Display.
2.  **Ignore for Now**: These warnings are non-fatal for initial boot and USB enablement.
3.  **Future Cleanup**: Address each consumer one by one after valid shell access.
