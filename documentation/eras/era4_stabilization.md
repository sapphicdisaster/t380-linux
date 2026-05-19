# Era 4: The Great Shield & System Stabilization (May 2026)

Reaching the kernel was only the beginning. Early userspace sessions were unstable: load averages above 10.0, D-Bus timeouts, PTY deadlocks, and random system freezes that appeared unrelated to each other. Ramoops analysis eventually pointed to a common root cause — the kernel was silently corrupting the Qualcomm Inter-Processor Communication (IPC) stack by treating reserved SMEM memory as general-purpose RAM.

### The Great Shield

The MSM8917's 2GB physical memory space contains a large block of addresses that cannot be safely accessed by Linux: TrustZone regions, modem firmware RAM, proprietary IPC shared memory, and peripheral DMA windows. These had to be precisely mapped and excluded in the Device Tree's `reserved-memory` block.

The critical mistake was a 5MB `other_ext_region` definition that overlapped with `smem@86300000` — the core Qualcomm shared memory region used by every IPC driver. Once the overlap was corrected, the hardware mailbox states stabilized and system performance immediately recovered.

"The Great Shield" refers to the final memory reservation architecture:

| Region | Address Range | Purpose |
|---|---|---|
| System RAM | `0x80000000–0x859fffff` | Linux kernel + userspace |
| Danger Zone A | `0x85a00000–0x86300000` | TrustZone / SBOOT reserved (`no-map`) |
| SMEM Hole | `0x86300000–0x86400000` | Qualcomm IPC shared memory |
| Danger Zone B | `0x86400000–0x93000000` | TZ / peripherals (`no-map`) |
| Modem Shared | `0x93000000–0x99000000` | Modem firmware RAM (`no-map`) |
| The Great Shield | `0x99000000–0xaf980000` | Bulk hardware reservation (`no-map`) |
| Ramoops | `0xaf980000–0xaf9fffff` | Kernel panic / console logs |

### Peripheral Integration

With the memory architecture stable, the peripheral integration phase began in earnest. Key challenges in this era:

**WCNSS Wi-Fi:** The mainline `wcnss_ctrl` driver has an architectural deadlock with Samsung's WCN3660B firmware — the driver waits for a `CBC_COMPLETE_IND` signal before probing `wcn36xx`, but the Samsung firmware will not emit that signal until `wcn36xx` has already opened its `WLAN_CTRL` SMD channel. The fix inverts the populate/wait order. Additionally, the firmware's NV calibration handshake requires the `CAN_RECEIVE_CALDATA` flag on *all* NV fragments (not just the last), and the Iris RF transceiver needs to stay powered through the entire calibration sequence — a goto-label bug in `wcnss_start()` was powering it off prematurely.

**USB Networking:** Frequent interface drops during the rootfs pivot were traced to NetworkManager claiming the `usb0` gadget interface. Resolved with a static NetworkManager unmanaged configuration and MAC address locking to prevent address randomization across reboots.

**SM5703 MFD:** The Silicon Mitus SM5703 is the tablet's power management hub — charger, fuel gauge, and MUIC in one device. The mainline kernel API had shifted since any prior SM5703 port existed, requiring a full migration of the `power_supply_config` and `fwnode` APIs. The fuel gauge additionally uses little-endian byte ordering for its registers, which is non-standard for I2C power devices and required an explicit `regmap` configuration override.

**I2C bit-shift anomaly:** A systematic 1-bit right-shift was observed on all bit-banged I2C buses — writing `0xAA` (10101010b) read back as `0x55` (01010101b). Root-caused to RC rise-time latency on the pull-up resistors: the SDA line hadn't charged to the logic-high threshold before the first bit was sampled. Fixed by increasing `delay-us` in the DTS for all `i2c-gpio` nodes.

> **Technical reference:** [Hardware Analysis](../hardware_analysis.md) (memory map, I2C anomalies, SM5703 detail), [Kernel Mainlining](../kernel_mainlining.md) (WCNSS, USB, storage fixes)
