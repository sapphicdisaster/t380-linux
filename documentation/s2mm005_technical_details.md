# S2MM005 Technical Implementation Details

## I2C Protocol (16-bit Addressing)
The S2MM005 CCIC uses 16-bit register addressing. Standard 8-bit SMBus commands will fail.
- **Transaction**: Must be a single `i2c_transfer` with two messages:
  1. Write 2-byte register address (Big-Endian).
  2. Read N-byte data.
- **Big-Endian**: Address `0x1234` must be sent as `0x12` then `0x34`.

## Expected HW Version (Register 0x0000)
- **Target**: `0x04 0x00 0x00 0x00` (`HW_VERSION_2` in vendor code).
- **Failure**: `0xFF` or `0x00` across all bytes indicates the chip is held in reset or the I2C bus is misaligned.

## Reset Timing
- **Settling Time**: Minimum 20ms delay required after releasing `hard_reset` (returning to `default` pinctrl) before first I2C access. Current driver uses 100ms for safety.

## Firmware Flash Hurdle
- **Enter Flash Mode**: Send command `0x10` to Register `0x0010` to enter "Flash Mode" before uploading the firmware payload.
- **ACK Check**: Interrupt GPIO 48 should trigger when an OTG cable is attached, even without firmware, confirming physical monitoring.
