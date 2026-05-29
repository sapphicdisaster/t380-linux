# Technical Deep-Dive: Hardware Analysis & Reverse-Engineering

This document consolidates the technical specifications and hardware findings for the Samsung SM-T380 (gta2swifi) reverse-engineering effort.

## 1. Physical Memory Architecture ("The Great Shield")

Stabilizing the MSM8917 platform required a precise mapping of the system's 2GB RAM to prevent conflicts with proprietary subsystem regions. "The Great Shield" is the resulting Device Tree layout designed to ensure kernel isolation.

| Region | Physical Address Range | Purpose | Attributes |
|---|---|---|---|
| System RAM | `0x80000000 - 0x859fffff` | Linux Kernel / Userspace | Writable |
| Danger Zone (A) | `0x85a00000 - 0x86300000` | Reserved (TrustZone/SBOOT) | `no-map` |
| IPC Smem Hole | `0x86300000 - 0x86400000` | Qualcomm Inter-Processor Comm | Driver Access |
| Danger Zone (B) | `0x86400000 - 0x93000000` | Reserved (TZ/Peripherals) | `no-map` |
| Modem Shared | `0x93000000 - 0x99000000` | Modem Firmware RAM | `no-map` |
| The Great Shield | `0x99000000 - 0xaf980000` | Bulk Hardware Reservation | `no-map` |
| Ramoops | `0xaf980000 - 0xaf9fffff` | Kernel Panic/Console Logs | `no-map` |

### Ramoops Configuration
To capture diagnostic logs during kernel panics, a Ramoops memory region is configured at base address `0xaf980000`. The allocated memory uses a record size of `0x20000` (128KB), a console size of `0x20000` (128KB), and an FTrace size of `0x20000` (128KB).

#### Investigation Anecdote: The Mystery of the Italian RAM
During early bring-up, debugging early-boot watchdog resets was complicated by stale data in the ramoops buffer. Dumps retrieved via `fastboot oem ramoops raw` from the default bootloader dump locations (`0x86000000` and `0x85c00000`) consistently contained Italian translation strings from NetworkManager and PolicyKit rather than kernel panic logs. This indicated that the kernel was hanging extremely early in the boot sequence—before the `pstore/ramoops` driver could initialize and clear the buffer—leaving RAM populated with cached pages from previous OS boot cycles.

---

## 2. I2C Bus & Component Mapping

The SM-T380 utilises a mix of hardware Qualcomm Universal Peripheral (QUP) controllers and bit-banged GPIO buses.

### Hardware Busses (QUP BLSP)
- **I2C1 (`78b6000`)**: Kept unused and internal.
- **I2C2 (`78b7000`)**: Configured for the SM5703 fuel gauge at address `0x71`.
- **I2C3 (`78b8000`)**: Configured as the primary peripheral bus. It connects the STMFTS touchscreen at address `0x49`.
- **I2C4 (`78b9000`)**: Configured for the S2MM005 USB-C Power Delivery controller at address `0x33`.

### Bit-Banged Busses (i2c-gpio)
- **I2C8**: Utilizes GPIO 16 (SDA) and GPIO 17 (SCL) to map the SM5703 MUIC interface at address `0x25`.
- **I2C12**: Utilizes GPIO 18 (SDA) and GPIO 19 (SCL) to map the SM5703 Multi-Function Device (MFD) at address `0x49`, which hosts the charger subnode.
- **I2C22**: Utilizes GPIO 20 (SDA) and GPIO 21 (SCL) to map the LIS2HH12 accelerometer at address `0x1d`.

### I2C Anomalies Problem-Solving Loops

#### Bit-Shift Bug
- **Symptom**: Systematic 1-bit right-shifts were observed on bit-banged buses during write/read verification (e.g., writing `0xAA` returned `0x55`).
- **Investigation**: Scope captures and timing analysis traced this behavior to RC rise-time latency on the physical pull-up resistors. The SDA line was being sampled before it could charge to the logic-high voltage threshold.
- **Resolution**: Increased the `i2c-gpio,delay-us` configuration in the DTS to slow the transition speed, ensuring sufficient rise-time before sampling.

#### SM5703 Fuel Gauge Endianness
- **Symptom**: Early reads from the SM5703 fuel gauge register produced impossible voltage values (e.g., 68V).
- **Investigation**: Register comparisons with typical I2C power management devices indicated that the SM5703 fuel gauge utilizes Little Endian byte ordering, which is atypical for this device class.
- **Resolution**: Configured a `regmap_config` byte-swap override in the driver layer to align the multi-byte register read sequences.

---

## 3. SM5703 Multi-Function Device (MFD)

The Silicon Mitus SM5703 is the power management hub for the tablet, combining charger, fuel gauge, and MUIC functions.
- **MFD (Main)**: Located at address `0x49` on bit-banged `i2c_12` (GPIO 18/19). This device node serves as the parent for the regulator and charger subnodes.
- **Charger**: Managed as a subnode of the MFD device via `sm5703-charger`. The S2MM005 Type-C Common Control Interface Chip (CCIC), which occupies address `0x33` on `blsp1_i2c4`, is a separate device documented in [s2mm005_pd_controller.md](s2mm005_pd_controller.md).
- **Fuel Gauge**: Located at address `0x71` on `blsp1_i2c2` and requires Little Endian parsing.
- **MUIC**: Located at address `0x25` on `i2c_8`. It is responsible for cable detection and USB OTG/Peripheral role switching. Its interrupt is mapped to GPIO 28, and it utilizes an `extcon` link to signal state updates to the `ci_hdrc` USB controller.

---

## 4. PMIC Regulator Hardening & Shared Rails

The MSM8917 platform on the SM-T380 relies on a PM8917 PMIC. Tracing and auditing the power rails revealed that the `pm8917_l5` LDO rail (1.8V) is shared between the eMMC I/O (`vqmmc`) and the WCNSS digital/IO lines (`vddpx` and `iris-vdddig`).

### Shared Rail Transient Drops
* Symptom: The system would randomly freeze or crash during intensive disk write activities (such as flashing large partitions via fastboot) or during Wi-Fi firmware loading.
* Investigation: Oscilloscope traces and power management logs showed that active power-state transitions on the WCNSS subsystem or sudden high current draw from eMMC writes caused transient voltage drops on `L5`. This starved the eMMC controller, breaking bus synchronization and triggering hardware watchdog resets.
* Resolution: Hardened the power configuration by marking `pm8917_l5` and other critical shared rails (such as `l2`, `l6`, `l7`, `l13`, and `l15`) as `always-on` in the manual DTS. This prevents the kernel's regulator framework from dynamically scaling or disabling these rails, stabilizing the platform under load.

---

## 5. Hardware ID & Revision Matrix

Silicon and board revisions were verified via sysfs audits:

| Component | Identifier / Register Value |
|---|---|
| Board ID | `0x08 0x05` (Hardware Revision 05) |
| SoC ID | `307` (Qualcomm MSM8917) |
| PMIC ID | `0x10019` (Qualcomm PM8937) |

### Pinout Mapping
The primary hardware peripheral control pins are assigned as follows:

| Signal | GPIO Assignment |
|---|---|
| Display Reset | GPIO 60 |
| USB PHY Reset | GPIO 61 |
| Touchscreen IRQ | GPIO 65 |
| Touchscreen VDD Enable (IO) | GPIO 91 |
| Touchscreen AVDD Enable | GPIO 92 |
| USB Hub Enable | GPIO 100 |
