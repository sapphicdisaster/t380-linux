# S2MM005 Driver Implementation Plan

## 1. DTS Consolidation (Phase 1)
- [x] Disable \`i2c-11\` (Bit-banged Fuel Gauge).
- [x] Enable \`&blsp1_i2c2\` at \`0x78b6000\`.
- [x] Move \`fuelgauge@71\` under \`&blsp1_i2c2\`.
- [x] Verify battery monitoring still works on the hardware bus.
- [x] Resolve I2C matching conflict with S2MM005 address 0x33.

## 2. Driver Skeleton (Phase 2)
- [x] Create \`s2mm005.c\` in kernel tree.
- [x] Implement \`i2c_driver\` probe/remove.
- [x] Define \`pinctrl\` states for \`hard_reset\`.
- [x] Implement \`s2mm005_hard_reset()\` using dynamic pinctrl states.

## 3. Firmware & Role Detection (Phase 3)
- [x] Verify I2C connectivity (Read HW Version 0x0000).
- [x] Implement "Enter Flash Mode" sequence (Register 0x0001).
- [x] Implement \`request_firmware_nowait()\` logic.
- [x] Package firmware in \`initramfs\` for early-probe access.
- [x] Add I2C firmware upload sequence from vendor source.
- [x] Implement robust verification (double-read, micro-delays, retries).
- [x] Harden I2C physical layer (DTS pinctrl \`bias-pull-up\`, 100kHz clock).
- [ ] Resolve Persistent Flash Verification Failure (Error at 0x1008).
- [ ] Audit I2C QUP bus for bit-shift anomalies (Reference \`i2c_map.md\`).
- [ ] Initialize CCIC and check for ACKs.
- [ ] Implement IRQ handler for CC line changes.

## Current Debugging & Findings (2026-05-17)

### 1. Flash Verification Anomaly (Address 0x1008)
- **Symptom**: Flashing completes 100%, but verification consistently fails at `0x1008`.
- **Data Mismatch**:
    - **Expected (W)**: `0x00006209`
    - **Actual (V)**: `0x00005469`
- **Analysis**: The value `0x5469` is ASCII for "**Ti**" (or "**iT**"). This is a hardware-enforced "Magic Header" protection. Address `0x1000` is the boundary between the 4KB bootloader and the main firmware partition. The chip is rejecting the write to this sector.

### 2. Vendor Implementation Audit
Based on `samsung-kernel-djb77/drivers/ccic/s2mm005_fw.c`:
- **Flash Ready Packet**: `{ 0x02, 0x01, 0x30, 0x50, 0x01 }` sent to register `0x10` is mandatory before entering flash mode.
- **Enter Flash Mode**: Write `0x10` to reg `0x10`. Wait for status `0x80` (FLASH_MODE_FLASH) at reg `0x24`.
- **Erase Command**: Opcode `0x44` written to reg `0x10`. Requires 200ms delay.
- **Flash Write**: Opcode `0x42` (Write) + `0x04` (Long) followed by address and data.
- **Verify Read**: Opcode `0x42` (Write) + `0x40` (Long Read) to set address, then read from `0x14` after writing `0xAA` to `0x10`.
- **MCU Interrupt Clear**: Vendor uses `s2mm005_write_byte_16(i2c, 0x10, 0x1)` which implies a 16-bit register address protocol for certain management tasks.

### 3. Hypotheses for Verification Failure
- **Write Rejection**: The chip requires a specific "MCU Halt" or "Unlock" sequence (potentially `0x2D` security key) to allow overwriting the `0x5469` header.
- **Sector Alignment**: The binary might need a specific alignment or padding at the `0x1000` boundary that our current `s2mm005.bin` (extracted from C-array) lacks.
- **Endianness Confusion**: The S2MM005 uses mixed-endianness. While operational registers are standard, the flash payload might require a 16-bit word swap to satisfy the internal validation logic.

### 4. Summary of Created .bin Issues
- **Write-Block at 0x1008**: Our created `.bin` fails immediately at the start of the main partition. The chip refuses to overwrite the internal "Ti" (`0x5469`) header.
- **Inert Mitigation**: 16-bit byte-swapping and the `0x2D` security key had no effect on the readback value, suggesting the write was physically rejected by the flash controller.
- **Source Ambiguity**: The binary was constructed from a C-array in the vendor kernel. It's possible the array lacks mandatory trailer information (e.g., CRC at `0xEFF8`) or uses a different sector start offset than our presumed `0x1000`.
- **Erase Gap**: The global erase command (`0x44`) may not be clearing the main partition header due to missing "Flash Ready" state packets or improper MCU state control.

## 5. Extcon & Power (Phase 5)
- [ ] Allocate `extcon_dev`.
- [ ] Report `EXTCON_USB_HOST` on OTG attach.
- [ ] Link `extcon` in DTS to `&usb` and `&muic`.
- [ ] Verify SM5703 triggers `VBUS_BOOST` automatically.
