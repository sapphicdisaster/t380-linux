# I2C Matching Conflict Resolution (SM5703-FG vs S2MM005)

## Issue
The Fuel Gauge driver (`sm5703-fg`) was incorrectly binding to the Type-C CCIC address (`0x33` on I2C4) via legacy I2C name-based matching, causing a naming collision in sysfs (Error -17) and preventing future CCIC driver attachment.

## Changes Applied

### 1. Fuel Gauge Driver (`linux-msm89x7/drivers/power/supply/sm5703-fg.c`)
- **Strict OF Matching**: Removed the `i2c_device_id` table. The driver now relies exclusively on `of_match_table`.
- **Dynamic Naming**: Switched from a hardcoded power supply name to a dynamically generated one (`sm5703-fg-%s`, using `dev_name()`). This ensures that even in multi-instance scenarios, sysfs namespace collisions are avoided.
- **Removed Static Desc**: The `power_supply_desc` is now allocated per-device via `devm_kzalloc` during probe.

### 2. Device Tree (`gta2swifi_pmos_manual.dts`)
- **Node Renaming**: Renamed `usb-pd@33` to `s2mm005@33`.
- **Compatible Isolation**: Changed compatible from `sec-s2mm005,i2c` to `samsung,s2mm005` to eliminate any string overlap or suffix-based matching that might trigger legacy fallbacks.

## Verification Status
- [x] DTS Validated
- [x] Ghost probe eliminated (Verified: Driver only bound to 2-0071)
- [x] S2MM005 address 0x33 unclaimed (Verified: i2cdetect shows 33, not UU)
- [x] Dynamic naming confirmed (Verified: /sys/class/power_supply/sm5703-fg-2-0071)
