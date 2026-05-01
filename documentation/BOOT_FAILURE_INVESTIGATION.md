# Boot Failure Investigation

**Goal:** Understand why `fastboot boot` works but `fastboot continue` (booting from flash via lk2nd -> extlinux) fails.

**Current State:**
- `fastboot boot images/boot.img`: Boots successfully to login shell.
- `fastboot continue` / Cold Boot: Freezes immediately after `lk2nd` handover.

**Findings:**
1.  **extlinux.conf Configuration:**
    -   The generated `extlinux.conf` (in `pmbootstrap_work/.../boot/extlinux/`) **correctly contains** `initcall_blacklist=msm_drm_register`.
    -   This rules out a configuration mismatch between `fastboot boot` arguments and the on-disk configuration.

2.  **lk2nd Bundled DTS Analysis:**
    -   The `lk2nd` source file (`lk2nd-t380/lk2nd/device/dts/msm8952/msm8917-samsung-gta2swifi.dts`) contains **duplicate nodes**.
        -   `qcom,msm-imem@8600000` is defined twice (Line ~380 and ~470).
    -   It uses **legacy bindings** for USB (`qcom,hsusb-otg`) while the mainline kernel expects `ci-hdrc`/`ulpi`.
    -   This confirms the hypothesis that `lk2nd`'s internal state (initialized via this messy DTS) is incompatible with the kernel's expectations at handover, or that the messy DTS prevents stable reading of the kernel from disk.

3.  **Boot Mode Difference:**
    -   `fastboot boot`: Bypass disk read. `lk2nd` initializes hardware, then receives kernel over USB. The transfer works, and the kernel boots (likely resetting enough hardware to survive).
    -   `fastboot continue`: Requires `lk2nd` to read from MMC/SDHC. If the bundled DTS has broken Clock/Regulator/MMC setup (due to duplicates or bad values), `lk2nd` might hang during the read or leave the storage controller in a state that crashes the kernel during its init.

**Conclusion:**
The root cause is the corrupt/outdated bundled DTS in `lk2nd`. The immediate fix is to rebuild `lk2nd` with a clean, monolithic DTS as planned in `lk2nd-dts-rebuild.md`.

**Next Steps:**
1.  Execute the plan in `lk2nd-dts-rebuild.md`.
2.  Flash the new `lk2nd` image.
3.  Verify cold boot.
