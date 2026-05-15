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
- [ ] Implement "Enter Flash Mode" sequence (Register 0x0001).
- [ ] Implement \`request_firmware_nowait()\` logic.
- [ ] Add I2C firmware upload sequence from vendor source.
- [ ] Initialize CCIC and check for ACKs.
- [ ] Implement IRQ handler for CC line changes.

## 4. Extcon & Power (Phase 4)
- [ ] Allocate `extcon_dev`.
- [ ] Report `EXTCON_USB_HOST` on OTG attach.
- [ ] Link `extcon` in DTS to `&usb` and `&muic`.
- [ ] Verify SM5703 triggers `VBUS_BOOST` automatically.
