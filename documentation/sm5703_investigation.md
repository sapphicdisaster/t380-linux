# SM5703 Power Management Investigation

## Hardware Overview
The Samsung Galaxy Tab A 8.0 (2017) [gta2swifi] utilizes the **Silicon Mitus SM5703** Multi-Function Device (MFD). This chip manages:
- **Battery Charging** (I2C)
- **Fuel Gauge** (I2C address 0x71)
- **MUIC** (Micro-USB Interface Controller, I2C address 0x25)
- **Regulators** (LDOs/Bucks)

## Current Status (May 2026)
- **Mainline Support:** Functional. The MFD core (`sm5703-core.c`), Regulators (`sm5703-regulator.c`), and Fuel Gauge (`sm5703-fg.c`) are successfully probing in the `linux-msm89x7` fork.
- **MUIC:** Handled by `drivers/extcon/extcon-sm5502.c`. Updated in May 2026 to include SM5703-specific initialization (Periodic ADC scan, unmasked interrupts).
- **USB Host (OTG):** Under active investigation. The 5V boost regulator (`VBUS_BOOST`) is registered but needs manual GPIO 40 toggling to reach the port. Physical detection is likely dependent on the S2MM005 CCIC.
- **I2C Stability:** Bit-shift issues mitigated by slowing buses to 50kHz (`delay-us = 10`).

## Reference Implementation (djb77 Kernel 3.18.71)
The stock Samsung kernel provides the full implementation:
- `drivers/battery/sm5703_fuelgauge.c`: Handles voltage tracking and SOC calculation.
- `drivers/battery/sm5703_charger.c`: Manages charging states, current limits, and OTG.
- `drivers/battery/sec_battery.c`: A massive (9k+ lines) Samsung-specific wrapper that integrates the fuel gauge and charger into the Linux `power_supply` class.
- `drivers/muic/universal/muic_regmap_sm5703.c`: Register maps for the MUIC component.

## Porting Strategy
To enable battery reporting and charging status in Linux, we need to:
1. **Port the Fuel Gauge:** Adapt `sm5703_fuelgauge.c` to the modern I2C/Power Supply frameworks.
2. **Port the Charger:** Adapt `sm5703_charger.c`.
3. **Handle sec-battery:** Decouple the drivers from the heavy `sec_battery.c` wrapper and use standard Linux `power_supply` properties (percentage, voltage, current, status).
4. **Update DTS:** Ensure correct IRQ and GPIO mappings for the ported drivers.

## Files to Sync from DJB
- `drivers/battery/sm5703_fuelgauge.c`
- `drivers/battery/sm5703_charger.c`
- `include/linux/battery/sm5703_fuelgauge.h` (and charger equivalent)
