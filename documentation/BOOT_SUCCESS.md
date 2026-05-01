# Boot Success - Samsung SM-T380 (gta2swifi)

## Current Status (Feb 11, 2026)



We have successfully refined the boot process, resolving driver-level pinctrl errors and integrating the initial touchscreen definitions.



### Key Refinements

- **Pinctrl Driver Patch:** `drivers/pinctrl/qcom/pinctrl-msm8917.c` now supports `sdc1/2` mux functions.

- **SDC GPIO Trap:** Discovery that SDC pins do not support "gpio" function even in sleep. Enforced `function = "sdc1/2"` in DTS for all states.

- **Touchscreen Node:** Integrated `st,stmfts` on `blsp1_i2c3` with dedicated `tsp_io` and `tsp_avdd` fixed regulators.



### Current Blockers

- **TCXO Clock Dependency:** MMC controllers are deferring probe due to `TCXO clk not present (-517)`. 

- **SimpleFB Regression:** `tfb_acquire_fb()` failing with error code 7 in initramfs, though the kernel console remains visible.

- **Touch Not Probing:** `stmfts` is not yet visible in the logs, likely due to bus or power sequencing issues.



### Instructions for Next Session

1.  **Clock Tree Investigation:** Identify why `xo_board` or the `TCXO` clock handle is not being provided to the sdhci controllers.

2.  **Framebuffer Fix:** Debug `tfb` failure in initramfs; confirm if `stride` or `format` changes caused the error 7.

3.  **Touch Power:** Verify `tsp_io` and `tsp_avdd` regulators are correctly enabled during the early probe phase.
