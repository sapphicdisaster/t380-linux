# I2C Bit-Shift Anomaly Report

## Symptom
A consistent 1-bit right shift has been observed when interacting with certain registers on the SM5703 MFD (Bus 3) and Fuel Gauge (Bus 0).

### Observed Behavior
- **Register 0x0C (CNTL)**: Writing `0xAA` (`10101010`) results in a read-back of `0x55` (`01010101`).
- **Register 0x0E (CHGCNTL1)**: Writing `0x01`, `0x02`, `0x04` results in correct read-backs.
- **Fuel Gauge (Bus 0)**: Initial voltage readings showed `6.2V`, which is mathematically consistent with a bit-shift or scaling error when compared to a previous valid reading of `4.2V`.

## Root Cause Hypotheses

### 1. SDA/SCL Timing (Hold Time)
The `i2c-gpio` (bit-banged) driver may be changing the SDA state too close to the SCL falling edge. If the SM5703 is sensitive to SDA hold time, it may sample the "previous" bit during a read or write operation.
- **Evidence**: `i2c-gpio,delay-us = <2>` is set in the DTS, which might be too aggressive for the rise-time of these specific GPIO lines.

### 2. GPIO Drive Strength & Open-Drain Conflict
`dmesg` reports: `gpio-518 (i2c-11): enforced open drain please flag it properly in DT`.
The kernel is forcing open-drain mode. If the physical hardware lacks sufficiently strong pull-up resistors, the signal rise-time might be too slow for the 2us delay, leading to sampled errors.

### 3. Register-Specific Sensitivity
The fact that `0x0C` shifts while `0x0E` does not suggests that certain register operations within the SM5703 may take slightly longer or have different buffering logic, making them more susceptible to timing jitter.

## Recommended Fixes
1. **Increase `i2c-gpio,delay-us`**: Relax the timing to `5us` or `10us` to see if the shift disappears.
2. **Explicit Pinctrl**: Define explicit `bias-pull-up` and `drive-strength` in the DTS for the I2C GPIOs to assist the open-drain transition.
3. **SDA Hold Time**: Check if the `i2c-gpio` driver supports an explicit `sda-hold-time-ns` property (standard in hardware I2C controllers, but may need careful implementation in bit-banging).
