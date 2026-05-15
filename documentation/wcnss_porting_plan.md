# WCNSS Porting Plan - Samsung Galaxy Tab A 8.0 (2017)

## Phase 1: Analyzing the djb77 Dump for WCNSS
The dump contains the "hardware truth" as Samsung configured it. Look for these specific values:
- **Memory Regions:** Search for `wcnss` or `iris` in the `reserved-memory` section.
  - Verify if the `wcnss_fw_region` (FW) and `wcnss_mem` (Stack/Data) match current DTS addresses. If the firmware is loaded into the wrong offset, the PIL (Peripheral Image Loader) will fail silently.
- **Regulator Names:** Look for the `vdd-wcnss` or `vdd-wcn-mx` handles.
  - Confirm which PMIC LDOs are used. Usually, it's a combination of a digital supply (e.g., `l17`) and an analog supply (e.g., `l7`).
- **Clock IDs:** Find the `xo` and `rf_clk` references. On 8917, the WCNSS usually needs a "clock handoff" from the RPM.

## Phase 2: The WCNSS DTS Implementation
When re-enabling the node, use this configuration to ensure it uses the now-functional Mailbox and RPM infrastructure:
```dts
&wcnss {
    status = "okay";
    
    /* 1. Remote Processor setup */
    mboxes = <&apcs 13>; /* 13 is the typical bit index for WCNSS on 8917 */
    mbox-names = "wcnss"; /* Check if driver expects 'wcnss' or 'hlos' */
    
    /* 2. State Machine Handshaking */
    qcom,smem-states = <&wcnss_smp2p_out 0>;
    qcom,smem-state-names = "stop";
    
    /* 3. Power Requirements (References the now-working RPM) */
    vddpx-supply = <&pm8917_l7>;  /* Verify indices against djb77 */
    vddcx-supply = <&pm8917_s3>;  /* Digital core */
    vddmx-supply = <&pm8917_l5>;  /* Memory rail */
};
```

## Phase 3: Investigation Results (2026-03-12)
- **Status:** **CRASH LOOP**.
- **Handshake Success:** The WCNSS is now communicating over SMD. `dmesg` reports: `qcom_wcnss_ctrl ...: WCNSS Version 1.5 1.2`.
- **The Stale-Mate:** 
  - Log: `expected cold boot completion`.
  - Error: `qcom-wcnss-pil ...: fatal error received: dog.c:1684:Watchdog detects task starvation`.
- **Clock Analysis:**
  - `cat /sys/kernel/debug/clk/clk_summary | grep rf_clk2`
  - Result: `rf_clk2` exists and is linked to `a204000.remoteproc.iris`, but **enable_count is 0**.
  - **Deduction:** The kernel has the clock mapping, but the WCNSS driver is not successfully "voting" for the clock to turn on, or the RPM is not acknowledging the request.

## Phase 4: Revised Strategy for "Task Starvation"
1. **Pinctrl Verification:** The WCNSS and Iris chips often require specific "Active" vs "Sleep" pinctrl states for the XO and RF signals to pass through the SoC pins.
2. **Voltage Thresholds:** The `expected cold boot completion` hang often happens if the Iris LDOs (l7, l19, l9) are enabled but haven't reached the specific microvolt levels required by the firmware's internal calibration.
3. **Alternative RF Clock:** Verify if this specific board revision uses `rf_clk1` instead of `rf_clk2`.
