# Documentation Index — Samsung gta2swifi (SM-T380) PostmarketOS Port

All documents in the `documentation/` folder, ordered **chronologically** (oldest → newest). Each entry includes a one-line summary and the document path.

> This port targets the **Samsung Galaxy Tab A 8.0 (2017) SM-T380** running mainline Linux via PostmarketOS on the Qualcomm MSM8917 SoC.

For a narrative walkthrough of the project's progression, see [`timeline.md`](timeline.md).

---

## Index

| # | File | Date | Summary |
|---|------|------|---------|
| 1 | [`snow_summary.md`](snow_summary.md) | 2026-01-13 | Session notes from resolving the initial "snow/static" display issue; covers custom DRM panel driver work and device tree timing tuning. |
| 2 | [`dts_porting_plan.md`](dts_porting_plan.md) | 2026-01-22 | Strategy and file inventory for migrating the device tree from the stock Samsung kernel to a mainline-compatible DTS. |
| 3 | [`build_troubleshooting.md`](build_troubleshooting.md) | 2026-01-28 | Catalogue of `pmbootstrap` and chroot build failures with their resolutions; covers sccache, dependency, and kernel config sync issues. |
| 4 | [`build_commands.md`](build_commands.md) | 2026-02-01 | Instructions for building the kernel package and assembling boot images. |
| 5 | [`success_v96.md`](success_v96.md) | 2026-02-22 | **Milestone doc.** Records the first successful boot to a postmarketOS login shell (build v96), confirming working USB networking and initramfs handoff. |
| 6 | [`clock_porting_strategy.md`](clock_porting_strategy.md) | 2026-02-24 | Planning document for porting Samsung-specific RPM clocks (`RPM_SMD_*`) to mainline clock bindings. |
| 7 | [`strategy_3prong.md`](strategy_3prong.md) | 2026-02-25 | Defines three parallel tracks (Ramoops, eMMC boot, USB gadget) required to achieve a fully debuggable and functional system. |
| 8 | [`usb_reproduction_plan.md`](usb_reproduction_plan.md) | 2026-02-25 | Isolates why the USB gadget (`ncm.usb0`) initialises in initramfs but fails host enumeration, despite `ci_hdrc` probing successfully. |
| 9 | [`rpm_apcs_investigation.md`](rpm_apcs_investigation.md) | 2026-03-11 | Cross-references Xiaomi Rolex (MSM8917) DTS to confirm correct APCS mailbox and RPM remoteproc configuration for the T380. |
| 10 | [`memory_map.md`](memory_map.md) | 2026-03-13 | Reference for the device's physical RAM layout, probed via `fastboot oem debug readl`; essential for reserved-memory shielding. |
| 11 | [`wcnss_porting_plan.md`](wcnss_porting_plan.md) | 2026-03-13 | Strategy for bringing up the WCN3660B wireless subsystem: firmware memory regions, regulator names, and clock IDs from the vendor DTS dump. |
| 12 | [`connectivity.md`](connectivity.md) | 2026-04-08 | **⚠️ Mega-doc (~30KB).** Large consolidated reference covering USB gadget/host, WCNSS Wi-Fi, and Bluetooth subsystem status and investigations. |
| 13 | [`wcnss_research_2026_04_17.md`](wcnss_research_2026_04_17.md) | 2026-04-17 | Research log for WCNSS builds #88–#91; resolved clock acquisition, confirmed WCN3660B chip ID (`0x0400`), traced 30s NV calibration hang. |
| 14 | [`dts_regression_analysis.md`](dts_regression_analysis.md) | 2026-04-20 | Tracks DTS regressions across revisions and establishes a bisection strategy to identify which node change broke display/touch stability. |
| 15 | [`usb_research_2026_04_25.md`](usb_research_2026_04_25.md) | 2026-04-25 | Fixes a USB networking regression caused by a dangling `extcon` reference; restores the MUIC hardware node and USB PHY property alignment. |
| 16 | [`storage_boot_research.md`](storage_boot_research.md) | 2026-04-25 | Research into enabling standalone eMMC boot for postmarketOS; documents the gap between working `fastboot boot` and failing storage boots. |
| 17 | [`research_64bit_handover.md`](research_64bit_handover.md) | 2026-04-27 | Documents the SCM Milestone call that transitions from the 32-bit `lk2nd` bootloader to a 64-bit AArch64 Linux kernel. |
| 18 | [`research_det_2026_04_27.md`](research_det_2026_04_27.md) | 2026-04-28 | Confirms the "Golden Baseline" via `fastboot boot` and identifies the smoking-gun difference between working and failing eMMC boot paths. |
| 19 | [`codebase_audit.md`](codebase_audit.md) | 2026-04-29 | Full audit of the out-of-tree kernel source — inventories custom drivers, patches, and config fragments in the porting tree. |
| 20 | [`scm_aarch64_handover.md`](scm_aarch64_handover.md) | 2026-04-29 | Detailed write-up of the AArch64 transition: SMC call sequence, TrustZone register protocol, and the role of `lk2nd` as the 32-bit shim. |
| 21 | [`research_boot_failure_2026_04_29.md`](research_boot_failure_2026_04_29.md) | 2026-04-30 | Post-mortem of a blue-screen hang after `lk2nd` reaches `FINAL_JUMP_START` with no kernel ramoops, pointing to a pre-kernel handover fault. |
| 22 | [`research_standalone_boot_2026_05_01.md`](research_standalone_boot_2026_05_01.md) | 2026-05-01 | Identifies why `fastboot continue` (eMMC) fails with `ERR_DT_MEM_OFF` in ramoops while `fastboot boot` works. |
| 23 | [`wcnss_restoration_plan.md`](wcnss_restoration_plan.md) | 2026-05-02 | Cautious re-enablement plan for WCNSS after the Great Shield memory fix; avoids regressing display/touch stability on shared power rails. |
| 24 | [`wcnss_integration_details.md`](wcnss_integration_details.md) | 2026-05-02 | Concrete DTS changes for Phase 4 WCNSS integration: APCS mailbox node, SMD-edge child, and WCNSS control bindings. |
| 25 | [`network_debug_plan.md`](network_debug_plan.md) | 2026-05-02 | Plan to restore stable USB networking post-initramfs handoff, lock gadget MAC addresses, and add an on-device terminal emulator. |
| 26 | [`regulator_map.md`](regulator_map.md) | 2026-05-02 | Reference table mapping PMIC (PM8937/PM8917) regulators to hardware components with required voltage and current settings. |
| 27 | [`hardware_buttons_investigation.md`](hardware_buttons_investigation.md) | 2026-05-04 | GPIO mapping for the hardware buttons (Power, Vol+, Vol−) for use with the standard `gpio-keys` kernel driver. |
| 28 | [`audio_implementation_plan.md`](audio_implementation_plan.md) | 2026-05-07 | Implementation plan for bringing up audio on the T380; covers ALSA/ASoC driver requirements and DTS codec bindings. |
| 29 | [`accelerometer_investigation.md`](accelerometer_investigation.md) | 2026-05-07 | GPIO and I2C mapping investigation for the onboard accelerometer sensor. |
| 30 | [`i2c_bit_shift_anomaly.md`](i2c_bit_shift_anomaly.md) | 2026-05-07 | Root-cause analysis of a systematic 1-bit right-shift on bit-banged I2C buses; fix is to increase `delay-us` to allow pull-up RC rise time. |
| 31 | [`sm5703_power_investigation.md`](sm5703_power_investigation.md) | 2026-05-07 | Discovers the SM5703 fuel gauge uses Little Endian byte ordering — atypical for I2C power devices — and corrects the `regmap_config`. |
| 32 | [`technical_findings_summary.md`](technical_findings_summary.md) | 2026-05-07 | Condensed summary of key hardware-specific findings for the SM-T380, including the I2C bit-shift anomaly and I2C bus ghosting. |
| 33 | [`usb_host_implementation.md`](usb_host_implementation.md) | 2026-05-08 | Strategy and driver modifications for enabling USB Host (OTG) mode via SM5703 MUIC extcon and VBUS boost regulator. |
| 34 | [`sm5703_investigation.md`](sm5703_investigation.md) | 2026-05-09 | Full hardware overview of the SM5703 MFD: charger (I2C), fuel gauge (`0x71`), MUIC (`0x25`), and regulator subsystems. |
| 35 | [`usb_investigation.md`](usb_investigation.md) | 2026-05-09 | Investigation into the USB gadget (peripheral) and touchscreen (`stmfts`) subsystems, including extcon blindness and role-switching issues. |

---

*Last updated: 2026-05-15. Total documents: 34 (excluding `index.md` and `timeline.md`).*
| 36 | [`i2c_map.md`](i2c_map.md) | 2026-05-10 | Live I2C bus mapping (SM5703, MUIC, etc.) verified via `i2cdetect`. |
| 37 | [`i2c_resolution.md`](i2c_resolution.md) | 2026-05-14 | Resolution of the legacy I2C name-based matching conflict between Fuel Gauge and CCIC. |
