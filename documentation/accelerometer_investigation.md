# SM-T380 Accelerometer Investigation

## Hardware Identity
- **Part Name:** K2HH (Samsung OEM Designation)
- **Actual Hardware:** STMicroelectronics **LIS2HH12** 3-axis accelerometer.
- **Chip ID:** 0x41 (WHO_AM_I register 0x0F).
- **Function:** Provides raw gravity vectors for screen rotation and motion detection. 
- **Gyroscope:** Note that the LIS2HH12 is an accelerometer only. Stock DTS (r05) does not show a dedicated gyroscope, suggesting the SM-T380 relies on the accelerometer for orientation.

## Connectivity (r05 DTS)
- **Bus:** Bitbang I2C bus (`i2c-gpio`) on **GPIO 20 (SDA)** and **GPIO 21 (SCL)**.
- **Slave Address:** **0x1D**.
- **Interrupt:** **GPIO 42** (Mapped to `tlmm`).
- **Power Rails:** Likely 1.8V (VDD/VDDIO), shared with other sensor/logic rails.

## Linux Driver Status
- **Driver:** Mainline `st_accel_i2c` driver (IIO subsystem).
- **Compatible String:** `st,lis2hh12`.
- **Kernel Config:** `CONFIG_IIO_ST_ACCEL_I2C_3AXIS` is already enabled as a module (`m`) in the current kernel build.

## Implementation Plan
1. **Define I2C-GPIO Bus:** Add a new `i2c-gpio` node in `gta2swifi_pmos_manual.dts` using GPIO 20 and 21.
2. **Add Accelerometer Node:** Define the `accelerometer@1d` node within the new I2C bus.
3. **Configure Interrupts:** Map GPIO 42 as the interrupt source.
4. **Mount Matrix:** We may need to define a `mount-matrix` to align the sensor axes with the screen orientation (Landscape-primary tablet vs Portrait-primary logic).

## Implementation (v128)
- **Status:** **COMPLETED**.
- **DTS Node:** Added to `gta2swifi_pmos_manual.dts` on I2C bus 22.
- **Project:** Integrated with the [aut0rotate](./aut0rotate/) user-space daemon for automatic screen rotation.
- **Mount Matrix:** Configured for the SM-T380 tablet form factor.

## Jitter & Orientation Stability (v138)

### The "Flat Table" Problem
When the tablet is placed flat on a table, the gravity vector is primarily along the Z-axis. The X and Y values become extremely small (noise-floor level). Standard arctan2 calculations for orientation become highly unstable in this state, causing the screen to "jitter" or flip rapidly between orientations.

### Magnitude Deadzone Research
- **Upright Magnitude:** When the tablet is held vertically (any orientation), the combined magnitude of the X and Y axes (`sqrt(x^2 + y^2)`) is typically >15,000.
- **Flat Magnitude:** When flat, the X/Y magnitude drops below 2,000.
- **Stable Threshold:** Empirical testing determined that **8,000.0** is the ideal threshold (deadzone) to distinguish between "active rotation intent" and "flat-surface noise."

### Implementation
The `aut0rotate` daemon now calculates the magnitude of the XY plane:
```rust
let xy_mag = ((x * x + y * y) as f64).sqrt();
if xy_mag < 8000.0 {
    // Ignore changes: Tablet is too flat for reliable rotation
    return;
}
```
This ensures the screen stays locked in its last known stable orientation when the device is laid flat.

## References (Stock r05 DTS)
- `k2hh-i2c@1D` compatible with `k2hh-i2c`.
- SDA: GPIO 20, SCL: GPIO 21.
- IRQ: GPIO 42.
