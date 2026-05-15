# SM5703 Power Management Investigation

## Architectural Discovery: Little Endian Fuel Gauge
During the validation of the SM5703 fuel gauge, it was discovered that the device uses **Little Endian** (LE) byte ordering for its 16-bit register words. This is atypical for many I2C power devices which often default to Big Endian (BE).

### Consequence of Mismatch
When using the default `regmap` configuration (which typically assumes BE or no specific swap), reading register `0x07` (Voltage) with value `0x3A04` resulted in the kernel interpreting it as `0x44` (68 decimal) because it took the first byte received (`0x04`) and swapped it to the high position. Correcting to `REGMAP_ENDIAN_LITTLE` resolved this.

## Register Mapping (Verified)
The current `sm5703-fg.c` driver was found to have incorrect register addresses compared to the actual hardware response and vendor implementation.

| Property | Register Address (Verified) | Scaling Logic |
| :--- | :--- | :--- |
| SOC (Capacity) | `0x05` | High byte: Integer %, Low byte: Fractional |
| Voltage (Now) | `0x07` | Bits 8-10: Integer V, Bits 0-7: Fractional (1/256) |
| Current (Now) | `0x08` | Bit 15: Sign, Bits 8-10: Integer mA, Bits 0-7: Fractional |
| Temperature | `0x09` | Bit 15: Sign, Bits 8-14: Integer, Bits 0-7: Fractional |

## Charger Investigation
The charger reports `Discharging` despite `online=1` and `VBUSOK` (STATUS5=0x20) being set.
- **CNTL (0x0C)**: `0x55` (Operation Mode: Charging ON).
- **STATUS3 (0x0A)**: `0x00` (Indicates `CHGON` bit is 0).
- **Status1 (0x08)**: `0x08`.

Next steps include identifying why `STATUS3_CHGON` is not asserting despite the command to turn it on.
