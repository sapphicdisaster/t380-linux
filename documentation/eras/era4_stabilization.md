# Era 4: The Great Shield & System Stabilization (May 2026)

Reaching the kernel was only the beginning. Early userspace sessions were unstable: load averages above 10.0, D-Bus timeouts, PTY deadlocks, and random system freezes occurred. Ramoops analysis eventually pointed to a common root cause — the kernel was silently corrupting the Qualcomm Inter-Processor Communication (IPC) stack by treating reserved SMEM memory as general-purpose RAM.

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

With the memory architecture stabilized, the peripheral integration phase began in earnest. The bring-up of the primary subsystems was structured around resolving several distinct R&D challenges.

#### WCNSS Wi-Fi Deadlock
The mainline `wcnss_ctrl` driver had an architectural deadlock with Samsung's WCN3660B firmware. The driver expected to wait for a `CBC_COMPLETE_IND` signal before populating the `wcn36xx` platform device. However, the Samsung firmware requires `wcn36xx` to open its `WLAN_CTRL` SMD channel before it will complete calibration and emit `CBC_COMPLETE_IND`. The deadlock was resolved by inverting the device population and waiting sequence. Additionally, the firmware handshake requires the `CAN_RECEIVE_CALDATA` flag on all calibration fragments rather than only the final fragment, and the Iris digital RF transceiver power routing was corrected to prevent premature shutdown caused by a goto-label bug in `wcnss_start()`.

#### USB Networking Stability
Frequent interface drops during the rootfs pivot were traced to NetworkManager attempting to manage the `usb0` gadget interface. This was resolved by implementing a static NetworkManager unmanaged configuration and enforcing MAC address locking to prevent interface randomization during reboots.

#### SM5703 Multi-Function Device Migration
The Silicon Mitus SM5703 PMIC coordinates charging, fuel gauge, and MUIC functions. Because the mainline APIs had evolved significantly since the vendor driver was written, the subsystem was migrated to the modern `power_supply_config` and `fwnode` interfaces. The fuel gauge registration was patched to override standard I2C big-endian register expectations to support the chip's little-endian registers.

#### I2C GPIO Bus Bit-Shift
A systematic 1-bit right-shift was observed on all bit-banged I2C buses. Writing the byte `0xAA` (10101010b) returned `0x55` (01010101b). This was root-caused to RC rise-time latency on the pull-up resistors, where the SDA line was sampled before it could reach the logic-high threshold. The issue was resolved by increasing the `delay-us` parameter in the Device Tree to slow down bus transactions and ensure voltage stabilization.

> **Technical reference:** [Hardware Analysis](../hardware_analysis.md) (memory map, I2C anomalies, SM5703 detail), [Kernel Mainlining](../kernel_mainlining.md) (WCNSS, USB, storage fixes)
