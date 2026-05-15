# Project Timeline — Samsung gta2swifi (SM-T380) PostmarketOS Port

A chronological record of what was built and researched, from initial bringup to peripheral integration. Ordered oldest → newest.

---

## Era 1: Initial Bringup (January 2026)

### 2026-01-13 — Display & Kernel Bringup
- **Focus**: Resolving the "snow/static" display issue on first boot attempts.
- Wrote a custom DRM panel driver and tuned device tree timings to produce a usable framebuffer.
- **Doc**: [`snow_summary.md`](snow_summary.md)

### 2026-01-22 — DTS Porting Strategy
- **Focus**: Planning the migration from the vendor/stock Samsung DTS to a mainline-compatible device tree.
- Identified which nodes needed to be ported, which could be dropped, and how to handle hardware-specific quirks.
- **Doc**: [`dts_porting_plan.md`](dts_porting_plan.md)

### 2026-01-26 — Memory Map Probed
- **Focus**: Physical memory layout determined via `fastboot oem debug readl`.
- Established RAM region boundaries critical for reserved-memory shielding.
- **Doc**: [`memory_map.md`](memory_map.md) *(written 2026-03-13, data from 2026-01-26)*

### 2026-01-28 — Build Environment Troubleshooting
- **Focus**: Cataloguing `pmbootstrap` and chroot build failures encountered during early iterations.
- Covers dependency issues, sccache pitfalls, and kernel config sync problems.
- **Doc**: [`build_troubleshooting.md`](build_troubleshooting.md)

### 2026-02-01 — Build Commands Reference
- **Focus**: Instructions for building the kernel package and assembling boot images.
- **Doc**: [`build_commands.md`](build_commands.md)

---

## Era 2: First Boot Success (February 2026)

### 2026-02-22 — First Login Shell (v96 Milestone) 🎉
- **Focus**: Documenting the first fully successful boot to a postmarketOS login shell.
- Confirmed working: kernel boot, initramfs handoff, USB networking (`172.16.42.1`).
- **Doc**: [`success_v96.md`](success_v96.md)

### 2026-02-24 — Clock Porting Strategy
- **Focus**: Planning the port of Samsung-specific RPM clocks (`RPM_SMD_*`) to mainline clock bindings.
- **Doc**: [`clock_porting_strategy.md`](clock_porting_strategy.md)

### 2026-02-25 — 3-Prong Victory Strategy & USB Reproduction Plan
- **Focus**: Defined three parallel tracks (Ramoops, eMMC boot, USB gadget) needed for a fully debuggable system.
- USB reproduction plan isolated why `ci_hdrc` probed successfully but the host PC couldn't enumerate the device.
- **Docs**: [`strategy_3prong.md`](strategy_3prong.md), [`usb_reproduction_plan.md`](usb_reproduction_plan.md)

---

## Era 3: RPM, WCNSS & Memory Shielding (March 2026)

### 2026-03-11 — RPM & APCS Investigation
- **Focus**: Cross-referencing the Xiaomi Rolex (MSM8917) DTS to confirm correct APCS mailbox and RPM remoteproc layout for the T380.
- **Doc**: [`rpm_apcs_investigation.md`](rpm_apcs_investigation.md)

### 2026-03-13 — WCNSS Porting Plan & Memory Map Reference
- **Focus**: Drafted the strategy for bringing up the WCN3660B wireless subsystem — analysing the vendor DTS dump for firmware memory regions, regulator names, and clock IDs.
- Memory map document finalised from January probe data.
- **Docs**: [`wcnss_porting_plan.md`](wcnss_porting_plan.md), [`memory_map.md`](memory_map.md)

---

## Era 4: Connectivity Deep Dive (April 2026 — Early)

### 2026-04-08 — Connectivity Mega-Doc
- **Focus**: Large consolidated document covering USB gadget, USB host (OTG), WCNSS Wi-Fi, and Bluetooth subsystem status and investigations.
- **Doc**: [`connectivity.md`](connectivity.md) ⚠️ *mega-doc (~30KB)*

### 2026-04-17 — WCNSS Cold Boot Research (Builds #88–#91)
- **Focus**: Resolved clock acquisition failure (`BB_CLK1`), confirmed SSBI bus returns WCN3660B chip ID `0x0400`, traced a 30s hang in the NV download / calibration handshake.
- **Doc**: [`wcnss_research_2026_04_17.md`](wcnss_research_2026_04_17.md)

### 2026-04-20 — DTS Regression Analysis
- **Focus**: Tracked regressions introduced across DTS revisions; established a bisection strategy to identify which node change broke display/touch stability.
- **Doc**: [`dts_regression_analysis.md`](dts_regression_analysis.md)

---

## Era 5: eMMC Boot & Handover (April 2026 — Late)

### 2026-04-25 — USB Regression Fix & Storage Boot Research
- **Focus**: Fixed a USB networking regression caused by a dangling `extcon` reference; restored the MUIC hardware node. Began research into enabling standalone eMMC boot.
- **Docs**: [`usb_research_2026_04_25.md`](usb_research_2026_04_25.md), [`storage_boot_research.md`](storage_boot_research.md)

### 2026-04-27 — 32→64-bit TrustZone Handover Research
- **Focus**: Documented the SCM Milestone call mechanism used by `lk2nd` to transition from 32-bit bootloader to AArch64 kernel.
- **Doc**: [`research_64bit_handover.md`](research_64bit_handover.md)

### 2026-04-28 — Deterministic Handover Testing (Golden Baseline)
- **Focus**: Confirmed a "Golden Baseline" via `fastboot boot`; identified the smoking-gun difference between working `fastboot boot` and failing eMMC boot paths.
- **Doc**: [`research_det_2026_04_27.md`](research_det_2026_04_27.md)

### 2026-04-29 — Codebase Audit & SCM AArch64 Documentation
- **Focus**: Full audit of the out-of-tree kernel source; detailed write-up of the AArch64 transition mechanism, SMC call sequence, and TrustZone register protocol.
- **Docs**: [`codebase_audit.md`](codebase_audit.md), [`scm_aarch64_handover.md`](scm_aarch64_handover.md)

### 2026-04-30 — Boot Failure Post-Mortem (2026-04-29)
- **Focus**: Investigated a blue-screen hang after `lk2nd` reaches `FINAL_JUMP_START`/`SMC_JUMP_START` — no kernel ramoops captured, pointing to a pre-kernel handover fault.
- **Doc**: [`research_boot_failure_2026_04_29.md`](research_boot_failure_2026_04_29.md)

### 2026-05-01 — Standalone Boot Failure (`ERR_DT_MEM_OFF`)
- **Focus**: Identified why `fastboot boot` works while `fastboot continue` (eMMC) fails with `ERR_DT_MEM_OFF` in ramoops.
- **Doc**: [`research_standalone_boot_2026_05_01.md`](research_standalone_boot_2026_05_01.md)

---

## Era 6: WCNSS Restoration & Network Recovery (May 2026 — Week 1)

### 2026-05-02 — WCNSS Restoration Plan, Integration Details, Network Debug, Regulator Map
- **Focus**: Cautious re-enablement plan for WCNSS after Great Shield stabilisation; concrete DTS changes for Phase 4 WCNSS integration; USB networking recovery plan; full PMIC regulator-to-hardware mapping reference.
- **Docs**: [`wcnss_restoration_plan.md`](wcnss_restoration_plan.md), [`wcnss_integration_details.md`](wcnss_integration_details.md), [`network_debug_plan.md`](network_debug_plan.md), [`regulator_map.md`](regulator_map.md)

### 2026-05-04 — Hardware Buttons Investigation
- **Focus**: GPIO mapping for hardware buttons (Power, Vol+/−) using the `gpio-keys` driver.
- **Doc**: [`hardware_buttons_investigation.md`](hardware_buttons_investigation.md)

---

## Era 7: Peripheral Integration (May 2026 — Week 2)

### 2026-05-07 — Audio Plan, Accelerometer, I2C Bit-Shift Bug, SM5703 Power
- **Focus**: Multiple parallel investigations:
  - Audio bring-up implementation plan.
  - Accelerometer (likely LIS2HH12) GPIO and I2C mapping.
  - Root-cause of systematic 1-bit right-shift on bit-banged I2C buses (RC rise-time latency; fix: increase `delay-us`).
  - SM5703 fuel gauge Little Endian discovery (non-standard for I2C devices).
- **Docs**: [`audio_implementation_plan.md`](audio_implementation_plan.md), [`accelerometer_investigation.md`](accelerometer_investigation.md), [`i2c_bit_shift_anomaly.md`](i2c_bit_shift_anomaly.md), [`sm5703_power_investigation.md`](sm5703_power_investigation.md), [`technical_findings_summary.md`](technical_findings_summary.md)

### 2026-05-08 — USB Host (OTG) Implementation
- **Focus**: Strategy and driver modifications to enable USB Host mode via SM5703 MUIC extcon and VBUS boost regulator.
- **Doc**: [`usb_host_implementation.md`](usb_host_implementation.md)

### 2026-05-09 — SM5703 & USB Deep Dives
- **Focus**: Full SM5703 MFD hardware overview (charger, fuel gauge, MUIC, regulator); USB gadget and touchscreen subsystem investigation.
- **Docs**: [`sm5703_investigation.md`](sm5703_investigation.md), [`usb_investigation.md`](usb_investigation.md)

### 2026-05-10 — I2C Bus Mapping
- **Focus**: Live I2C bus mapping (SM5703, MUIC, etc.) verified via `i2cdetect`.
- **Doc**: [`i2c_map.md`](i2c_map.md)

### 2026-05-14 — I2C Resolution
- **Focus**: Resolution of the legacy I2C name-based matching conflict between Fuel Gauge and CCIC.
- **Doc**: [`i2c_resolution.md`](i2c_resolution.md)
