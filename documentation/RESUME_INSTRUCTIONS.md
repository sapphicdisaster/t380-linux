# Resume Instructions — WCNSS WiFi Port (PostmarketOS / Samsung gta2swifi)

> **Note**: This is a long-running project with a focus on experimentation and steady progress. No pressure — just a gentle amble forward through building C drivers and compiling kernels with a cup of tea. ☕

## Current State — Step 16: Standalone Boot & Performance Diagnosis (pkgrel=115)

**STATUS**: **UI and Networking are functional, but system performance is critically degraded.** 
- **Networking**: Stable SSH at `172.16.42.1` (Password: `4411`).
- **UI**: `onboard` and `xfce4-terminal` functional. Redrawing is snappy, but app logic is stalled.
- **Load**: **Load Average > 10.0** on an idle system. IPC (D-Bus) timeouts observed (e.g., Power Manager).
- **Standalone Boot**: Fails with `ERR_DT_MEM_OFF` in Ramoops.

**CURRENT FOCUS**: 
1. **Performance**: Identify what is pinning the Load Average at 10.0 (eMMC latency? Interrupt storm?).
2. **Standalone**: Resolve the `ERR_DT_MEM_OFF` by auditing DTB/Tags offsets.

---

## Current Objective: Performance Recovery & Standalone Handoff

### Step 16: Diagnostic Phase
| Goal | Strategy |
|---|---|
| **Load Diagnosis** | **Priority #1.** Identify the cause of the 10.0+ load. Check `top` for high CPU or `iostat` for disk wait. Monitor `dmesg` for interrupt floods (e.g., `stmfts` or WCNSS). |
| **DTB Handoff Fix** | Investigate the `ERR_DT_MEM_OFF`. Note that Ramoops shows `lk2nd` searching for `/wrp0p44//postmarket-apq8017-samsung-gta2swifi-rev02.dtb`, which may be a legacy artifact or mapping error. |
| **extlinux Audit** | **DONE.** Verified that `/boot/extlinux/extlinux.conf` on the device is correct and matches our manual debug command line. |
| **Overlap Fix** | Resolve the `other_ext_region` / `smem` overlap in the DTS. |

---

## Handover Checklist for Next Agent

1.  **System Status**:
    - **Load Average**: ~10.0. SSH commands like `dmesg` or `cat` on large files may stall.
    - **Networking**: Stable. Use `-o ConnectTimeout=10` for SSH.
    - **Ramoops Findings (v146)**: Trace shows `JUMPING_TO_KERNEL` -> `ERR_DT_MEM_OFF`. Path: `/wrp0p44//postmarket-apq8017-samsung-gta2swifi-rev02.dtb`.
2.  **Verified Boot Cmdline**:
    ```bash
    fastboot boot images/boot.img --cmdline "console=ttyMSM0,115200n8 console=tty0 earlycon=simplefb pmos_nosplash clk_ignore_unused pd_ignore_unused initcall_blacklist=msm_drm_register dr_mode=peripheral ramoops.mem_address=0xaf980000 ramoops.mem_size=0x80000 ramoops.record_size=0x20000 ramoops.console_size=0x20000 root=PARTLABEL=userdata rw rootwait"
    ```
3.  **Key Package Versions**:
    - `device-samsung-gta2swifi`: v1-r115.
    - `postmarketos-initramfs`: v3.9.6-r1.

---

## Archive: Previous Steps & Checklists

<details>
<summary>Step 15: Onboard Persistence & UI Polish</summary>

1.  **System Status**:
    - **Networking**: Stable. SSH to `172.16.42.1` (Password: `4411`).
    - **UI**: Functional. `onboard` autostarts and snaps to bottom. `xfce4-terminal` is installed.
    - **Persistence**: Rootfs is flashed to internal `userdata`.
2.  **Ramoops Findings (v146)**:
    - Trace: `JUMPING_TO_KERNEL` -> `ERR_DT_MEM_OFF`.
    - Indication: `lk2nd` fails to hand off the DTB correctly during `fastboot continue`.
</details>

<details>
<summary>Step 14: USB Networking & initramfs MAC Locking</summary>

1.  **Network Status**:
    - SSH: `ssh skye@172.16.42.1` (Password: `4411`). Stable.
    - MACs: `ba:ad:f0:0d:ca:fe` (Host) / `de:ad:be:ef:ca:fe` (Device).
2.  **Verified Boot Cmdline**:
    ```bash
    fastboot boot images/boot.img --cmdline "console=ttyMSM0,115200n8 console=tty0 earlycon=simplefb pmos_nosplash clk_ignore_unused pd_ignore_unused initcall_blacklist=msm_drm_register dr_mode=peripheral ramoops.mem_address=0xaf980000 ramoops.mem_size=0x80000 ramoops.record_size=0x20000 ramoops.console_size=0x20000 root=PARTLABEL=userdata rw rootwait"
    ```
</details>

<details>
<summary>Step 13: Ramoops Analysis & Framebuffer Recovery</summary>

1.  **Boot Method (Verified Success)**:
    ```bash
    fastboot boot images/boot.img --cmdline "console=ttyMSM0,115200n8 console=tty0 earlycon=simplefb pmos_nosplash clk_ignore_unused pd_ignore_unused initcall_blacklist=msm_drm_register dr_mode=peripheral ramoops.mem_address=0xaf980000 ramoops.mem_size=0x80000 ramoops.record_size=0x20000 ramoops.console_size=0x20000 root=PARTLABEL=userdata rw rootwait"
    ```
2.  **Ramoops Retrieval**:
    ```bash
    ./collect_ramoops.sh
    # Latest log is in ramoops_v144_strings.txt (or higher)
    ```
3.  **Key Log Observations**:
    - `[pmOS-rd]` starts DHCP server on `usb0` at `172.16.42.1`.
    - `systemd` takes over, but SSH hangs.
    - `unl0kr` reports `tfb_acquire_fb()` failed with error 7 (OS/earlycon otherwise fine).
    - `stmfts` touchscreen reporting errors `0x0dec00d0ba`.
</details>

---

## Key Files
- `pmbootstrap.cfg` (Extra packages & user settings)
- `pmbootstrap_work/pmaports/device/testing/linux-postmarketos-qcom-msm8917/config-postmarketos-qcom-msm8917.aarch64`
- `gta2swifi_pmos_manual.dts` (Active DTS)
- `RESEARCH_STANDALONE_BOOT_2026-05-01.md` (Active Investigation)
- `HISTORY.md` (Build log)
