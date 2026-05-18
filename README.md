# PostmarketOS Mainline Port for Samsung Galaxy Tab A 8.0 (2017) - SM-T380

This repository documents the comprehensive journey and source configurations for porting PostmarketOS (mainline) to the Samsung Galaxy Tab A 8.0 2017 (gta2swifi/apq8017).

> **Note:** Binary boot images are too large for GitHub and are hosted externally. [Download them here](#) *(insert Mega.nz link here)*.

## 1. Introduction
The Samsung SM-T380 is based on the Qualcomm MSM8917 (Snapdragon 425) platform. This port replaces the legacy Android kernel with a close-to-mainline Linux kernel, utilizing the `lk2nd` bootloader to bridge the gap between Samsung's proprietary boot flow and standard Linux booting.

## 2. Current Status
**Status:** Bootable with functional UI and Networking.
- **Working:** Display (XFCE), Touchscreen, eMMC, USB Networking (Gadget), Wi-Fi (WCNSS), bluetooth.
- **In Progress:** Peripheral integration (I2C, Fuel Gauge, S2MM005 CCIC Type-C controller). Audio control. 

## 3. The `lk2nd_void` Boot Architecture
Samsung's Secure Bootloader (SBOOT) performs rigorous checks on the DTB. Early iterations of this port used a complex dual-stage shim to bypass this by first loading a monolithic dtb ported from the stock device tree, then bootstrapping a clean(ish) custom dtb. That second dtb evolved into my primary one.

We now use a **single-stage `lk2nd` image**:
- The bootloader satisfies SBOOT by bundling a Multi-DTB QCDT Image containing original stock firmware DTBs (i refer to these as "Golden" signatures in my docs).
- `lk2nd` intercepts the boot process, providing a standard Fastboot interface and loading our **Custom Monolithic DTB** (`gta2swifi_pmos_manual.dts`).
- This bypasses SBOOT's strict hardware/magic-bit verification while granting full access to standard Linux boot protocols.

## 4. Build & Deployment
The build system relies on `pmbootstrap`. Scripts are provided to show the build sequence:

1. Copy `pmbootstrap.cfg` to your environment (edit paths as needed).
2. Run `./scripts/rebuild_all.sh` to compile the kernel, device package, and assemble the rootfs. //needs update to new orchestrator
3. Flash using `./scripts/flash_all.sh`

### Flashing Strategy
- **boot**: Houses the `lk2nd_void` shim boot image (`boot.img`). //note has its own dtb to pass SBOOT
- **system**: Houses the postmarket boot image.
- **userdata**: Houses the full PostmarketOS rootfs image (`samsung-gta2swifi-root.img`). `lk2nd` reads `extlinux.conf` from this partition to boot the mainline kernel.

## 5. Documentation & Forensics
The `documentation/` folder contains a wealth of forensic debugging logs, memory maps, and technical deep-dives from the porting process. //note - pare down for release, moving docs to archive, and re-writing a comprehensive subset with distilled knowledgebase.
/* move to my personal readme
Start with:
- **[documentation/start_here.md](documentation/start_here.md)** — Project navigation.
- **[documentation/index.md](documentation/index.md)** — Chronological index of all research documents.
- **[documentation/memory_map.md](documentation/memory_map.md)** — Critical memory regions (including the TrustZone "Danger Zone").
*/
## 6. License
This port and its accompanying documentation are released under the [GPLv3 License](LICENSE) (or the applicable GPL license of the mainline Linux kernel). //note - check!

---
*For detailed technical resolutions, see the `documentation/` directory.*