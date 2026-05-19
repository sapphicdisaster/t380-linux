# Technical Deep-Dive: Hardware Analysis & Reverse-Engineering

This document consolidates the technical specifications and hardware findings for the Samsung SM-T380 (gta2swifi) reverse-engineering effort.

## 1. Physical Memory Architecture ("The Great Shield")

Stabilizing the MSM8917 required a precise mapping of the system's 2GB RAM to avoid collision with proprietary subsystem regions. "The Great Shield" is the resulting Device Tree architecture that ensures kernel isolation.

| Region | Physical Address Range | Purpose | Attributes |
|---|---|---|---|
| **System RAM** | `0x80000000 - 0x859fffff` | Linux Kernel / Userspace | Writable |
| **Danger Zone (A)** | `0x85a00000 - 0x86300000` | Reserved (TrustZone/SBOOT) | `no-map` |
| **IPC Smem Hole** | `0x86300000 - 0x86400000` | Qualcomm Inter-Processor Comm | Driver Access |
| **Danger Zone (B)** | `0x86400000 - 0x93000000` | Reserved (TZ/Peripherals) | `no-map` |
| **Modem Shared** | `0x93000000 - 0x99000000` | Modem Firmware RAM | `no-map` |
| **The Great Shield** | `0x99000000 - 0xaf980000` | Bulk Hardware Reservation | `no-map` |
| **Ramoops** | `0xaf980000 - 0xaf9fffff` | Kernel Panic/Console Logs | `no-map` |

### Ramoops Configuration
- **Base Address**: `0xaf980000`
- **Record Size**: `0x20000` (128KB)
- **Console Size**: `0x20000` (128KB)
- **FTrace Size**: `0x20000` (128KB)

---

## 2. I2C Bus & Component Mapping

The SM-T380 utilizes a mix of hardware QUP controllers and bit-banged GPIO buses.

### Hardware Busses (QUP BLSP)
- **I2C1 (`78b6000`)**: Unused / Internal.
- **I2C2 (`78b7000`)**: Primary Peripheral Bus.
    - **Touchscreen (STMFTS)**: Address `0x49`. GPIO 10 (SDA), 11 (SCL).
    - **Fuel Gauge (SM5703)**: Address `0x71`. 
- **I2C3 (`78b8000`)**: Accelerometer (LIS2HH12). Address `0x1e`.

### Bit-Banged Busses (i2c-gpio)
- **I2C8 (GPIO 16/17)**: MUIC Interface.
    - **MUIC (SM5703)**: Address `0x25`. 

### Key Findings: I2C Anomalies
1. **The Bit-Shift Bug**: Systematic 1-bit right-shifts were observed on bit-banged buses. Root-caused to RC rise-time latency on the pull-up resistors.
    - **Fix**: Increased `i2c-gpio,delay-us` to ensure sufficient voltage threshold before sampling.
2. **SM5703 Endianness**: Discovered the SM5703 fuel gauge uses **Little Endian** byte ordering for its registers, which is atypical for I2C power management devices.

---

## 3. SM5703 Multi-Function Device (MFD)

The Silicon Mitus SM5703 is the central power management hub for the tablet, handling charging, fuel gauging, and MUIC duties.

- **Charger (I2C Address `0x33` - Bus 4)**: Managed via `sm5703-charger`.
- **Fuel Gauge (Address `0x71`)**: Requires `regmap_config` override for Little Endian.
- **MUIC (Address `0x25`)**: Responsible for USB OTG/Peripheral role switching and cable detection.
    - **Interrupt**: GPIO 28.
    - **Extcon Link**: Crucial for triggering the `ci_hdrc` USB controller state changes.

---

## 4. Hardware ID & Revision Matrix

- **Board ID**: `0x08 0x05` (Confirmed Hardware Revision 05).
- **SoC ID**: `307` (MSM8917/APQ8017).
- **PMIC ID**: `0x10019` (PM8937).

### Component GPIO Mapping
- **Display Reset**: GPIO 60.
- **USB PHY Reset**: GPIO 61.
- **Touchscreen IRQ**: GPIO 65.
- **Touchscreen VDD Enable (IO)**: GPIO 91.
- **Touchscreen AVDD Enable**: GPIO 92.
- **USB Hub Enable**: GPIO 100.
