# Technical Research Findings Summary

This document summarizes key hardware-specific findings for the SM-T380 (gta2swifi).

## I2C Bit-Shift Anomaly
- **Symptom:** A consistent 1-bit right shift when interacting with registers on Bus 3 (SM5703) and Bus 0 (Fuel Gauge).
- **Cause:** Likely timing jitter or SDA hold-time sensitivity in the `i2c-gpio` bit-banging driver.
- **Mitigation:** Increase `i2c-gpio,delay-us` to `5` or `10` in the DTS.
- **Details:** See [I2C_BIT_SHIFT_ANOMALY.md](./I2C_BIT_SHIFT_ANOMALY.md)

## Accelerometer Jitter (Flat Mode)
- **Symptom:** Unstable orientation calculation when the tablet is laid flat.
- **Research:** When flat, the XY gravity magnitude drops below 2,000, while upright it is >15,000.
- **Solution:** Implement a magnitude deadzone of **8,000.0**.
- **Implementation:** `aut0rotate` filters changes unless `sqrt(x^2 + y^2) > 8000.0`.
- **Details:** See [ACCELEROMETER_INVESTIGATION.md](./ACCELEROMETER_INVESTIGATION.md)
