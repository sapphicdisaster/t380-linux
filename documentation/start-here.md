# Start Here

This document provides a quick overview of the project's documentation structure. Start with the **Resume Instructions** to get up to speed with the current task.

## Primary Entry Points

*   **[RESUME_INSTRUCTIONS.md](RESUME_INSTRUCTIONS.md)** - **READ THIS FIRST.** Current status, immediate next steps, and specific commands for build/boot.
*   **[task.md](task.md)** - High-level project tracker and roadmap.
*   **[HISTORY.md](HISTORY.md)** - Chronological log of significant milestones and architectural decisions.

## Build & Deployment

*   **[build-commands.md](build-commands.md)** - **Full build sequence**, including device package build and custom export + flash steps.
*   **[pmos-img-setup.md](pmos-img-setup.md)** - Instructions for assembling "shim" boot images.
*   **[SHIM_EXPLAINER.md](SHIM_EXPLAINER.md)** - Technical background on why we use `lk2nd` -> PMOS chainloading.
*   **[SHIM_REPLICATION_STEPS.md](SHIM_REPLICATION_STEPS.md)** - Concrete steps to reproduce the shim boot environment.

## Investigation & Debugging

*   **[FRAMEBUFFER_INVESTIGATION.md](FRAMEBUFFER_INVESTIGATION.md)** - Tracking the display initialization, stride/format issues, and simpledrm.
*   **[PINCTRL_INVESTIGATION.md](PINCTRL_INVESTIGATION.md)** - Record of the "Adopt-Pinctrl" strategy and bypassing storage pin errors.
*   **[MEMORY_MAP.md](MEMORY_MAP.md)** - Reference for device memory layout, including Ramoops and reserved regions.
*   **[CLOCK_PORTING_STRATEGY.md](CLOCK_PORTING_STRATEGY.md)** - Planning and status for porting Samsung-specific clocks to mainline.
*   **[RAMOOPS_LOG_ANALYSIS.md](RAMOOPS_LOG_ANALYSIS.md)** & **[RAMOOPS_DEEP_DIVE.md](RAMOOPS_DEEP_DIVE.md)** - Deep dives into kernel crash logs.
*   **[troubleshooting.md](troubleshooting.md)** - Common errors and their resolutions.

## Package Configuration

*   **Kernel APKBUILD:** `pmbootstrap_work/pmbootstrap/cache_git/pmaports/device/testing/linux-postmarketos-qcom-msm8917/APKBUILD`
*   **Device APKBUILD:** `pmbootstrap_work/pmbootstrap/cache_git/pmaports/device/testing/device-samsung-gta2swifi/APKBUILD`

## Hardware & DTS Reference

*   **[dts_porting_plan.md](dts_porting_plan.md)** - Strategy for moving from legacy/vendor DTS to mainline.
*   **[dts_comparison_report.md](dts_comparison_report.md)** - Comparison between stock and mainline device trees.
*   **[BOOT_SUCCESS.md](BOOT_SUCCESS.md)** - Documentation of the first successful boot parameters.
*   **[ramoops_overview.md](ramoops_overview.md)** - General info on Ramoops configuration.
*   **Stock Rev05 DTS:** `dtsanalysis/stock_rev05.dts` (matches board id)
*   **PMOS Manual DTS:** `gta2swifi_pmos_manual.dts` (active development)
*   **lk2nd v2 DTS:** `lk2nd-t380/lk2nd/device/dts/msm8952/msm8917-samsung-gta2swifi.dts` (bundles with lk2nd)

## Archive & Meta

*   **[SESSION_SUMMARY.md](SESSION_SUMMARY.md)** - Summaries of previous work sessions.
*   **[summary.md](summary.md)** - Condensed project summary.
*   **[observation.md](observation.md)** - Miscellaneous notes and hardware observations.
*   **[package-create-instruct.md](package-create-instruct.md)** - Instructions for creating new packages.
*   **[brain-2026-01-20.md](brain-2026-01-20.md)** - Brainstorming and notes from specific dates.