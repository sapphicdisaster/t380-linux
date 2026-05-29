# Era 1: Initial Bringup & Hardware Verification (January 2026)

The project began with a fundamental question: what hardware is actually in this tablet? Samsung's regional variants of the SM-T380 differ in cellular/Wi-Fi configuration and board revision, and the vendor kernel source is not guaranteed to match the exact production hardware. Before writing a single line of device tree code, the physical environment had to be verified.

Using a Team Win Recovery Project (TWRP)-based recovery environment as a diagnostic bridge, the primary peripherals were probed directly from the shell: `i2cdetect` scans across all four Qualcomm Universal Peripheral (QUP) buses confirmed the touchscreen, fuel gauge, and MUIC addresses. Sysfs audits from the running vendor kernel confirmed the Power Management Integrated Circuit (PMIC) ID (`PM8937 / 0x10019`) and board revision (`0x08 0x05` — Rev05, *not* Rev02 as documented in earlier community references). The stock firmware DTBs were extracted and decompiled to use as the "source of truth" for clock and regulator configurations, since no mainline binding documentation existed for the MSM8917 peripherals at the time.

### The First Stable Framebuffer

The first significant hurdle was the "static/snow" display issue. The Mobile Industry Processor Interface — Display Serial Interface (MIPI-DSI) panel (`Samsung S6D7AA0X11`) required a precise initialization sequence and specific reset timing that the generic SimpleFB path could not satisfy. A custom Direct Rendering Manager (DRM) panel driver was written (`panel-samsung-s6d7aa0x11.c`) based on timing parameters extracted from the vendor DTB: 800×1280 hardware resolution, 20ms reset assert, 120ms deassert. This produced the first stable framebuffer and confirmed the display pipeline was under full software control.

> **Continues in:** [Era 2 — The SBOOT/lk2nd Breakthrough](era2_sboot.md)

> **Technical reference:** [Hardware Analysis](../hardware_analysis.md) (hardware IDs, I2C topology), [Kernel Mainlining](../kernel_mainlining.md) (DRM driver details)
