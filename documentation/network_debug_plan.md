# USB Networking Recovery & Improvement Plan

## Objective
Restore stable USB networking (`ssh skye@172.16.42.1`) which is currently dropping after the initramfs hands over to userspace, lock the USB gadget MAC addresses to "fun" predictable values to prevent host enumeration churn, and add the missing terminal emulator for on-device debugging.

## Background & Motivation
- **The Issue:** Ramoops logs confirm `usb0` comes up successfully in initramfs (`pmOS-rd`) and starts a DHCP server. However, once the pivot to the root filesystem occurs and `systemd`/`NetworkManager` take over, the connection drops and hangs.
- **The Strategy:** The most likely culprit is NetworkManager re-configuring or tearing down the `usb0` interface. We will configure NetworkManager to ignore `usb0`. Additionally, the MAC address changes on every boot, annoying the host OS. We will lock the MACs. Finally, `unl0kr` is throwing error 7, but the underlying OS is fine; adding a terminal emulator will allow on-device use.

## Phase 1: Terminal Dependencies & MAC Locking
1.  **APKBUILD Update:**
    - Edit `pmbootstrap_work/pmaports/device/testing/device-samsung-gta2swifi/APKBUILD`.
    - Add `xfce4-terminal` to the `depends=` list to resolve the missing dependency.
    - Increment `pkgrel` (113 -> 114).
2.  **MAC Address Research & Locking:**
    - Investigate the postmarketOS initramfs source (`pmb` or `deviceinfo` docs) for static MAC address configuration.
    - Attempt to use `deviceinfo_usb_network_mac_host="ba:ad:f0:0d:ca:fe"` and `deviceinfo_usb_network_mac_device="de:ad:be:ef:ca:fe"`.
    - If `deviceinfo` does not support this natively, explore passing MAC addresses via the kernel command line (`g_ether.host_addr=...`) or modifying the `configfs` setup.

## Phase 2: NetworkManager Unmanaged Rule
1.  **Investigate Current Behavior:**
    - Optional: Use `chroot` into the PMOS rootfs image (`pmbootstrap chroot`) to check `/etc/NetworkManager` and existing `usb0` config.
2.  **Apply NM Rule:**
    - We need to instruct NetworkManager to leave `usb0` alone. This is typically done by adding a `.conf` file to `/etc/NetworkManager/conf.d/` (e.g., `99-unmanaged-usb0.conf` with `[keyfile] unmanaged-devices=interface-name:usb0`).
    - **Implementation method:** We can add this file to the `device-samsung-gta2swifi` package. Create the file in the device package directory and add it to `source=` and the `package()` function in `APKBUILD`.

## Phase 3: Build and Verification
1.  **Checksum and Build:**
    - Run `pmbootstrap checksum device-samsung-gta2swifi` to update hashes.
    - Ask the user to run the build command (`./rebuild_all.sh` or `pmbootstrap build device-samsung-gta2swifi`).
2.  **Flash & Boot:**
    - Boot the new image via `fastboot boot images/boot.img`.
3.  **Verify:**
    - Ensure the host sees the predictable MAC address (`ba:ad:f0:0d:ca:fe`).
    - Attempt SSH connection (`ssh skye@172.16.42.1`). It should persist past the initramfs stage.
    - Verify `xfce4-terminal` is available and the UI is fully functional despite the `unl0kr` bug.
