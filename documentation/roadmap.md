# Technical Roadmap

This document captures outstanding engineering items and future work for the SM-T380 port. These are tracked separately from the primary documentation as they represent ongoing or planned work rather than resolved findings.

---

## 1. `lk2nd_void` — Permanence & Upstreaming

The custom `lk2nd_void` build currently exists as a set of uncommitted modifications on top of the upstream `lk2nd` repository. It is in "git porcelain" state — the changes are applied but not formally structured as a patch series or fork.

### What was changed
The key divergences from upstream `lk2nd` are documented in the project archive and include:

* **Forced AArch64 boot**: `lk2nd_void` unconditionally sets `BOOT_ARM64` rather than inspecting the kernel header. This is required for the MSM8917 handover.
* **Cache management**: Explicit `arch_clean_invalidate_cache_range` calls are added for the kernel image and `el1_system_param` struct before the SMC jump.
* **SCM parameter relocation**: The `lk2nd` bootloader base is shifted to HLOS memory (`0x80000000`), naturally placing the `el1_system_param` struct into standard HLOS `.bss` memory. This allows TrustZone to access it without XPU violations.
* **Dynamic DT node creation**: `/memory` and `/chosen` nodes are created autonomously if absent in the DTB, rather than treating their absence as a fatal error.
* **Ramoops instrumentation**: `ramoops_marker` calls are embedded throughout `aboot.c`, `dev_tree.c`, and `scm.c` for boot-stage tracing without a serial console.

### Planned Work
The goal is to structure these changes as a clean, rebased patch series on top of upstream `lk2nd`, suitable for upstreaming or at minimum as a stable, versioned fork. The ramoops instrumentation should be conditionally compiled behind a debug flag to keep production builds clean.

---

## 2. Fastboot Flash Framebuffer Corruption

During intensive `fastboot flash userdata` operations, the display framebuffer dissolves into colorful static. Fastboot completes successfully, but the visual state is corrupted until reboot. This is a quality-of-life issue — it does not affect functionality — but understanding the root cause is useful for any future work on the bootloader.

* Symptom: Display static begins during the flash write phase and persists until the device reboots.
* Hypotheses:
  1. The bootloader's fastboot implementation uses a large RAM staging buffer for sparse images. If this buffer overlaps with the continuous splash framebuffer region (around `0xa8000000`), incoming flash data overwrites active pixel memory.
  2. Heavy sustained eMMC write throughput saturates the system bus, starving the MDP display controller's fetch cycles and causing a synchronization failure.
* Planned Action: Pull the bootloader OEM log immediately after corruption to check for memory violation or reset events. Cross-reference the fastboot RAM staging address with the known framebuffer address range.

---

## 3. Peripheral Hardware Verification

While most peripherals are stable, the I2C configuration for the LIS2HH12 accelerometer needs final verification against the datasheet or via `i2cdetect` to confirm whether its 7-bit address is indeed `0x1d` (as currently defined and working in the DTS) or `0x1e` (as originally noted in early research logs).
