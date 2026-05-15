# RPM and APCS Investigation

## Findings from Xiaomi Rolex (MSM8917)
The Xiaomi Rolex (`msm8917-xiaomi-rolex.dts`) uses the base `msm8917.dtsi` without overriding the APCS or RPM configurations. This confirms that the standard layout should work for our chipset:
- **APCS:** `mailbox@b011000` with compatible `qcom,msm8939-apcs-kpss-global`.
- **RPM:** `remoteproc` node with `qcom,msm8917-rpm-proc`.
- **SMD-RPM:** `rpm-requests` subnode under `smd-edge` with `qcom,rpm-msm8917`.

## Investigation Plan

### 1. The APCS (Mailbox) Investigation
The APCS must register as a controller before the RPM or WCNSS can use it.

- **Check for Device Presence:**
  `ls /sys/bus/platform/devices/ | grep -E "mailbox|apcs"`
  If it shows up as `b011000.mailbox`, it exists in the DT. If not, the DT node isn't even being picked up.

- **Check Driver Binding:**
  `ls -l /sys/bus/platform/devices/*.mailbox/driver`
  If this symlink is missing, the driver matched the node but the `probe()` function failed or was never called.

- **Check for Resource Conflicts:**
  `cat /proc/iomem | grep b011000`
  If another driver (like gcc or a generic syscon) has already claimed this address, the APCS driver will fail silently or return `-EBUSY`.

- **Forcing Debug Output:**
  If your kernel has `CONFIG_DYNAMIC_DEBUG`, you can force the mailbox framework to talk:
  `echo 'file mailbox.c +p' > /sys/kernel/debug/dynamic_debug/control`
  `echo 'file qcom-apcs-ipc-mailbox.c +p' > /sys/kernel/debug/dynamic_debug/control`

### 2. The RPM (Resource Power Manager) Investigation
The RPM is a child of the SMD (Shared Memory Device) transport in mainline.

- **Verify SMEM (The Foundation):**
  RPM and SMSM depend on Shared Memory. If SMEM isn't up, nothing else will work.
  `ls /sys/kernel/debug/smem/`
  `cat /sys/kernel/debug/smem/stats` (Check for "item" counts; if 0, SMEM is broken).

- **Verify RPM Device Node:**
  `ls /sys/bus/platform/devices/ | grep rpm`
  Look for `smd-rpm` or similar.

- **Check for Deferred Probes (The most likely culprit):**
  `cat /sys/kernel/debug/devices_deferred`
  If `smd-rpm` is in this list, it’s waiting for a resource (likely the mailbox or a specific clock).

- **Check Interrupts:**
  `cat /proc/interrupts | grep -i rpm`
  If you see the RPM interrupt (likely 168) but the count is 0, the kernel isn't hearing the RPM's "handshake" signal.

### 3. SMSM (Shared Memory State Machine)
SMSM handles the simple "doorbell" bits for WCNSS.

- **Check SMSM State:**
  `cat /sys/kernel/debug/smsm/state`
  This will show you the bitmask of current processor states. If this file doesn't exist, the `qcom_smsm` driver didn't probe.

## Summary Checklist for SSH:
- **Is the hardware there?** `cat /proc/device-tree/soc/mailbox@b011000/status` (Should be okay).
- **Is the driver there?** `zcat /proc/config.gz | grep -E "QCOM_APCS|QCOM_SMD_RPM"`.
- **Is something else using the registers?** Check `/proc/iomem`.
- **Is the mailbox class created?** `ls /sys/class/mailbox`.
