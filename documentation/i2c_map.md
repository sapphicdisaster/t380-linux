# I2C Bus Mapping (Samsung gta2swifi Rev05)

## Live System State (Current)
*Verified via `i2cdetect -l` and `readlink` on 2026-05-09*

| Logical Bus | Physical Address / Type | DT Alias (Internal) | Key Devices | Physical Pins | Notes |
|-------------|-------------------------|---------------------|-------------|---------------|-------|
| `i2c-0`     | Bit-banged              | `i2c-11`            | FG (0x71)   | GPIO 6,7      | SM5703 Fuel Gauge |
| `i2c-1`     | Bit-banged              | `i2c-22`            | Accel (0x1d)| GPIO 20,21    | LIS2HH12 |
| `i2c-2`     | Bit-banged              | `i2c-8`             | MUIC (0x25) | GPIO 16,17    | SM5703 MUIC |
| `i2c-3`     | Bit-banged              | `i2c-12`            | MFD (0x49)  | GPIO 18,19    | SM5703 Core/Charger |
| `i2c-4`     | `78b7000.i2c` (QUP)     | `i2c-3`             | TSP (0x49)  | GPIO 10,11    | STMFTS Touchscreen |

## Target DTS Mapping (Planned)
*Defined in `gta2swifi_pmos_manual.dts` aliases*

| Alias | Controller Address | Primary Device | Physical Pins | Notes |
|-------|--------------------|----------------|---------------|-------|
| `i2c2`| `0x78b6000` (QUP)  | Pericom (0x1d) | GPIO 6,7      | **Conflict with FG bit-bang!** Needs resolution. |
| `i2c3`| `0x78b7000` (QUP)  | TSP (0x49)     | GPIO 10,11    | STMFTS Touchscreen |
| `i2c4`| `0x78b8000` (QUP)  | CCIC (0x33)    | GPIO 14,15    | S2MM005 (Target for OTG fix) |

## Hardware Controller Details (QUP)

- **I2C2 (0x78b6000)**: Defined as `i2c2` alias. Shares pins with `i2c-0` bit-bang. 
- **I2C3 (0x78b7000)**: Active as `i2c-4` (currently), Target `i2c-3`.
- **I2C4 (0x78b8000)**: Target `i2c-4`. Physically connected to S2MM005 CCIC.

## Pending Actions
1. **Enable `&blsp1_i2c4`** in manual DTS for CCIC communication.
2. **Resolve Pin Conflict**: I2C2 (Hardware) vs i2c-11 (Bit-bang) on GPIO 6,7. 
3. **Verify CCIC (0x33)**: Scan new `i2c-4` after rebuild to confirm S2MM005 is alive.

## SM5703 MFD Diagnostic Registers (Bus i2c-3 / 0x49)

| Register | Name | Bit | Description |
|----------|------|-----|-------------|
| `0x08`   | STATUS1 | `0x40` | `OTGFAIL`: Boost converter failed/shorted |
| `0x6B`   | STATUS5 | `0x20` | `VBUSOK`: VBUS is within valid range |
| `0x6B`   | STATUS5 | `0x40` | `VBUSUVLO`: VBUS Under-Voltage Lockout |
| `0x6B`   | STATUS5 | `0x80` | `VBUSOVP`: VBUS Over-Voltage Protection |
| `0x0C`   | CNTL    | `0:2`  | `OP_MODE`: 0x7 = USB OTG Mode |
