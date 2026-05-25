# S2MM005 Technical Implementation Details

This document details the configuration and operations of the Silicon Mitus S2MM005 Type-C Common Control Interface Chip (CCIC) driver.

## 1. I2C Protocol (16-bit Addressing)
The S2MM005 CCIC utilizes 16-bit register addressing. Standard 8-bit SMBus commands are incompatible and fail to communicate with the chip. 

Each valid transaction must be executed as a single `i2c_transfer` containing two discrete messages. The first message writes the 2-byte register address in big-endian format (for example, the address `0x1234` is transmitted as `0x12` followed by `0x34`). The second message reads the N-byte data payload.

## 2. Hardware Version Verification (Register 0x0000)
To verify communication, the driver reads the hardware version from register `0x0000`. The expected target value is `0x04 0x00 0x00 0x00` (defined as `HW_VERSION_2` in the vendor driver). If the read sequence returns `0xFF` or `0x00` across all bytes, it indicates that the chip is held in reset or that the I2C bus lines are misaligned.

## 3. Reset Timing Constraints
The hardware mandates a settling time before registering commands. After releasing the physical `hard_reset` line (returning the pins to their default pinctrl state), a minimum delay of 20ms is required before issuing the first I2C transaction. The driver enforces a 100ms delay to guarantee stabilization across different temperatures.

## 4. Firmware Flash Procedure
Updating the CCIC firmware requires entering a dedicated flash mode. Writing the command `0x10` to register `0x0010` halts normal MCU operation and switches the controller to flash state. To verify the physical connection status independent of active firmware, the driver monitors GPIO 48, which triggers an interrupt when a Type-C cable is physically attached.

---

## 5. Outstanding R&D Challenge

The driver structure and hardware communication protocol are verified. The remaining integration blocker is firmware extraction. Solving this is part of an ongoing side project to fully mainline the S2MM005 for postmarketOS. Community input is welcome.

### CCIC Firmware Binary Extraction
* Symptom: Verifying the CCIC flashing routine requires extracting the official Silicon Mitus firmware binaries from the Samsung stock ROM package (`AP_T380DXS4CUD3_...tar.md5`).
* Investigation: Attempting to decompress `system.img.ext4.lz4` using `lz4 -d` triggers "Error 26: invalid frame" due to a proprietary Samsung checksum/footer appended to the LZ4 stream. The resulting output is truncated (~2.8 GiB of the expected ~3.4 GiB), causing `simg2img` to fail with "Failed to read sparse file".
* Planned Action: Bypass the footer validation via `lz4cat` pipeline extraction, or locate the raw firmware payload directly by grepping for the `0x05 0xd2 0x00 0x05` sparse header magic in the truncated file and extracting via `dd`.
