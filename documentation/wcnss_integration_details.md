# WCNSS Integration Details (Phase 4)

## DTS Changes (`gta2swifi_pmos_manual.dts`)

### 1. APCS Mailbox Controller
Added the APCS mailbox node to enable Inter-Processor Communication (IPC).
```dts
&soc {
	apcs: mailbox@b011000 {
		compatible = "qcom,msm8916-apcs-kpss-global", "syscon";
		reg = <0x0b011000 0x1000>;
		#mbox-cells = <1>;
	};
};
```

### 2. SMD-Edge & WCNSS Control
Integrated the `smd-edge` child node into `&wcnss` to facilitate the Pronto subsystem handshake.
```dts
&wcnss {
	smd-edge {
		interrupts = <GIC_SPI 142 IRQ_TYPE_EDGE_RISING>;
		mboxes = <&apcs 17>;
		qcom,smd-edge = <6>;
		qcom,ipc = <&apcs 8 17>;
		label = "pronto";

		wcnss_ctrl: wcnss {
			compatible = "qcom,wcnss";
			qcom,smd-channels = "WCNSS_CTRL";
			qcom,channel-intr = <1>;
		};
	};
};
```

### 3. Reserved Memory Labels
Added labels to `reserved-memory` nodes to fix compilation errors:
- `wcnss_fw_region`
- `modem_region`
- `adsp_fw_region`
- `venus_region`
- `ramoops`

---

## Kernel Configuration Changes
Modified `pmbootstrap_work/pmaports/device/testing/linux-postmarketos-qcom-msm8917/config-postmarketos-qcom-msm8917.aarch64`:
- `CONFIG_QCOM_WCNSS_PIL=m`: Enables Peripheral Image Loader.
- `CONFIG_QCOM_WCNSS_CTRL=m`: Enables WCNSS Control driver.
- `CONFIG_WCN36XX=m`: Mainline WCN36xx Wi-Fi driver.
- `CONFIG_WCN36XX_DEBUGFS=y`: Debug support for Wi-Fi.

---

## Userland Integration (`device-samsung-gta2swifi`)

### APKBUILD Dependencies
Added packages to `depends` for a better XFCE experience:
- `network-manager-applet`
- `blueman`
- `bluez`
- `bluez-openrc`

### deviceinfo
Added `deviceinfo_modules_init="wcn36xx"` to ensure the Wi-Fi driver loads automatically on boot.
