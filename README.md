# PostmarketOS Mainline Port — Samsung Galaxy Tab A 8.0 (2017) SM-T380

**Device codename:** `gta2swifi` | **SoC:** Qualcomm MSM8917 (Snapdragon 425) | **Target OS:** postmarketOS (mainline Linux)

> Boot images are too large for GitHub and are hosted externally.
> The external download folder (on Mega.nz) contains the rootfs, kernel, and the required `lk2nd_v0id.img` bootloader.
> [Download pre-built images here](https://mega.nz/folder/PJZB1RRb#4KolJbYV037NeViuyYVgPA)


---

## What this is

This repository contains the device tree source, kernel configuration fragments, build scripts, and porting documentation for a mainline Linux port to the **Samsung Galaxy Tab A 8.0 (2017)**. The goal: give a perfectly functional 2017 tablet a second life running a real, up-to-date Linux kernel instead of its abandoned Android 9 installation.


While the Qualcomm Snapdragon 425 (MSM8917) enjoys community mainline support via the `msm89x7-mainline` project, the platform is heavily fragmented. There were no upstream device trees for the SM-T380, and near-match devices (like Samsung phones of the same era) were wired fundamentally differently. The SM-T380 features a unique USB-C Power Delivery controller instead of micro-USB, different PMIC routing, a Wi-Fi-only non-modem configuration, and different RAM/GPU geometries. Every working subsystem documented here had to be reverse-engineered from first principles using only Samsung's vendor kernel source drops and empirical testing.

For the full technical story, start with the **[documentation index](documentation/index.md)**.

---

## Current Status

| Subsystem | Status | Notes |
|---|---|---|
| Boot (standalone eMMC) | ✅ Working | Single-stage `lk2nd_void` |
| Display (XFCE desktop) | ✅ Working | Custom DRM panel driver (`s6d7aa0x11`) |
| Touchscreen | ✅ Working | STMFTS — required Samsung-specific protocol port |
| Hardware Buttons | ✅ Working | Power, Vol+/− mapped via `gpio-keys` |
| USB Networking | ✅ Working | MAC-locked for stable SSH |
| Wi-Fi | ✅ Working | WCN3660B via WCNSS — required deep calibration handshake work |
| Bluetooth | ✅ Working | Staged platform population to satisfy Samsung firmware ordering |
| Power Management | ✅ Working | SM5703 MFD: charger, fuel gauge, MUIC all probing |
| Auto-rotation | ✅ Working | Accelerometer-driven userspace service (`aut0rotate`) |
| Audio | 🔧 In Progress | ASoC/ALSA DTS bindings drafted, not yet verified, need to confirm pipewire integration and 3.5mm port access. [SM-T380 routing notes and reference profile](documentation/audio/README.md) |
| USB Host (OTG) | 🔧 In Progress | MUIC role-switching implemented, VBUS boost pending |
| S2MM005 (USB-C PD) | 🔧 In Progress | Firmware loads; final verify step failing (I2C bus anomaly suspected) |

---

## The Engineering Challenge

Getting Linux running on this tablet required solving several interlocking problems that don't appear in standard porting guides:

**Samsung's SBOOT** performs a cryptographic check on the Device Tree Blob before allowing execution. Any modification — including adding a single mainline node — produces an immediate boot failure. This was bypassed by implementing a custom build of `lk2nd` that satisfies SBOOT's QCDT validation using original stock firmware DTBs, then loads our mainline-compatible DTS at runtime.

**The 32→64-bit TrustZone handover** from `lk2nd` (32-bit ARM) to the Linux kernel (AArch64) is governed by a Secure Monitor Call (`0x32000012`) whose parameters must be relocated to standard HLOS memory before the call is issued — the MSM8917's TrustZone Memory Protection Units block execution from the bootloader's own memory range. Debugging this required implementing a bare-metal "Pixel Marker" trace system that writes colour bands directly to the physical framebuffer, since no serial port is available during the transition.

**The memory layout** is a minefield. The MSM8917 has a large block of RAM (`0x85A00000–0xAF980000`) that must be carefully carved into TrustZone regions, IPC shared memory holes, modem firmware space, and ramoops — all marked `no-map` in the device tree. Getting this wrong results in silent corruption of the Qualcomm IPC stack and system-wide deadlocks.

**Every peripheral had a quirk.** The WCNSS Wi-Fi calibration handshake has a protocol deadlock in the mainline driver that required patching. The SM5703 fuel gauge uses little-endian byte ordering (atypical for I2C power devices). The bit-banged I2C buses had a systematic 1-bit right-shift caused by RC rise-time latency. The display framebuffer starts at a non-page-aligned offset (`0xA80006A8`) requiring a split reservation strategy.

*Responsible disclosure: this port was developed during an extended Wuxia (Chinese martial arts fantasy) phase. Certain variables, memory regions, and conceptual components — such as "The Great Shield" or "The Golden Core" — are named accordingly.*

---

## Boot Architecture

The tablet boots via a **single-stage `lk2nd_void` image** flashed to the `boot` partition:

1. Samsung's SBOOT verifies the boot image using a Multi-DTB QCDT table that contains the original stock firmware DTBs ("Golden signatures"). The check passes.
2. `lk2nd` intercepts control, providing a standard Fastboot interface.
3. `lk2nd` reads `extlinux.conf` from the `userdata` partition and boots our **custom monolithic DTS** (`gta2swifi_pmos_manual.dts`) and kernel from the `system` partition, bypassing SBOOT's strict DTB verification entirely.

Because `lk2nd` occupies the physical `boot` partition, the postmarketOS kernel boot image is flashed to the `system` partition (following the `fastboot-bootpart` convention). The root filesystem lives on the `userdata` partition.

> The two-stage "shim" architecture documented in the project history was a development tool used to iterate on the DTS while determining exactly what SBOOT accepted. It is retired; the single-stage approach above is the current and final boot flow.

---

## Build & Deploy

The build pipeline uses **`buildcontrol.sh`**, a task-based orchestrator around `pmbootstrap`.

### Prerequisites
- `pmbootstrap` installed and in `$PATH`
- `$WORKSPACE_ROOT` set to the directory containing this repository and the `linux-msm89x7` kernel source
- `pmbootstrap.cfg` configured (copy from repo root, edit `$WORKSPACE_ROOT` references)

### Build

```bash
# Full clean rebuild (recommended for first build)
./scripts/buildcontrol.sh zap checksum sync index build install export

# Incremental rebuild (kernel changes only)
./scripts/buildcontrol.sh sync build install export

# Individual tasks
./scripts/buildcontrol.sh build        # compile kernel + device packages
./scripts/buildcontrol.sh install      # generate rootfs + initramfs
./scripts/buildcontrol.sh export       # copy images to ./images/
```

### Flash

1. **Bootloader Installation (One-time step):**
   Boot the tablet into Samsung Download Mode (Power + Vol Down + Home) and flash the `lk2nd_v0id` bootloader image to the `BOOT` partition using Heimdall (or Odin on Windows):
   ```bash
   heimdall flash --BOOT images/lk2nd_v0id.img
   ```
2. **OS Installation:**
   Once `lk2nd` is installed, reboot the device. It will automatically enter Fastboot mode. Then run:
   ```bash
   ./scripts/flash_all.sh
   ```

**Partition layout:**
| Partition | Contents |
|---|---|
| `boot` | `lk2nd_void` shim image (`boot.img`) — contains stock QCDT to satisfy SBOOT |
| `system` | PostmarketOS kernel boot image |
| `userdata` | Full postmarketOS root filesystem; `lk2nd` reads `extlinux.conf` from here |

---

## Documentation

The `documentation/` directory contains technical deep-dives distilled from 40+ research sessions. Start here:

- **[documentation/index.md](documentation/index.md)** — Project eras, capability summary, and links to all technical references.

### Key references

| Topic | Document |
|---|---|
| Bootloader & TrustZone architecture | [`bootloader_and_trustzone.md`](documentation/bootloader_and_trustzone.md) |
| Hardware analysis & memory map | [`hardware_analysis.md`](documentation/hardware_analysis.md) |
| Kernel mainlining & driver porting | [`kernel_mainlining.md`](documentation/kernel_mainlining.md) |
| USB-C PD & S2MM005 controller | [`s2mm005_pd_controller.md`](documentation/s2mm005_pd_controller.md) |

---

## Repository Layout

```
t380-linux/
├── LICENSE                       # GPL-2.0 License file
├── gta2swifi_pmos_manual.dts     # Active device tree source (primary development file)
├── gta2swifi_wcnss_pronto.dtsi   # WCNSS/Wi-Fi device tree include
├── pmbootstrap.cfg               # pmbootstrap configuration (edit paths before use)
├── device-APKBUILD               # Alpine package build for device package
├── linux-APKBUILD                # Alpine package build for kernel
├── deviceinfo                    # postmarketOS device metadata
├── documentation/                # Technical deep-dives and project narrative
│   ├── index.md                  # Start here
│   ├── bootloader_and_trustzone.md
│   ├── hardware_analysis.md
│   ├── kernel_mainlining.md
│   ├── s2mm005_technical_details.md # USB-C Power Delivery controller details
│   └── eras/                     # Per-era narrative docs
└── scripts/                      # Build and flash scripts
    ├── buildcontrol.sh           # Primary build orchestrator
    ├── flash_all.sh              # Heimdall flash script
    └── rebuild_all.sh            # Legacy sequential build (preserved)
```

---

## License

The device tree source, build scripts, and documentation in this repository are released under the **GNU General Public License v2.0 only** (`GPL-2.0-only`), consistent with the mainline Linux kernel.

The custom DRM panel driver (`panel-samsung-s6d7aa0x11.c`) and any other kernel driver code submitted against the mainline kernel tree inherits the `GPL-2.0-only` license of the kernel itself.

See [`LICENSE`](LICENSE) for the full license text.