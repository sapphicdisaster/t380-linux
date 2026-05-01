# Ramoops Analysis v113

## Summary
- **Success**: Kernel reaches userspace (SystemD/Login shell).
- **USB**: `ci_hdrc_msm` probes successfully, but no physical link is detected despite Hub GPIO (100) inversion.
- **Touch (stmfts)**: Completely absent from logs. No probe attempts or timeouts.
- **Stability**: Severe bit-flips/corruption in the log confirms the `0xaf980000` region is being clobbered by the OS due to lack of reservation.
- **Memory**: An overlap was detected between `other_ext_region` and `smem`.

## Key Log Excerpts (Reconstructed from Corrupted Text)
- `[    0.000000] Machine model: Samsung Galaxy Tab A 8.0 (2017)`
- `[    0.000000] OF: reserved mem: OVERLAP DETECTED! other_ext_region@86100000 ... overlaps with smem@86300000`
- `[    2.066589] ci_hdrc_msm_probe: starting probe for /soc@0/usb@78db000`
- `[    2.132715] ci_hdrc_msm_probe: success`
- **Total absence of `stmfts` or `i2c` errors related to the touchscreen.**

## Observations
1. **USB Hub**: Inverting GPIO 100 to active-low did not trigger a link. This suggests either:
   - The GPIO is not 100.
   - The Hub requires more than just one enable pin (MUIC passthrough).
   - The PHY is not being powered correctly despite `always-on` regulators.
2. **Touchscreen**: The silence is suspicious. It might be disabled by a status property or missing an I2C controller dependency.
3. **Log Corruption**: The `DBGC` markers and character replacements (`physic`l`, `Lilux`) indicate we are reading from memory that is being actively used by the OS as cache or general heap.
