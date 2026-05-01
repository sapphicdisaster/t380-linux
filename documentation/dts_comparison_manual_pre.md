# DTS Analysis Report

| Severity | Node | Message |
| :--- | :--- | :--- |
## Vital Signs (Magic)

| Severity | Node | Message |
| :--- | :--- | :--- |
| ✅ OK | `['0x08', '0x02']` | Magic: qcom,board-id Match |
| ✅ OK | `Verified numerically` | Magic: qcom,msm-id Match (Soft) |
| ✅ OK | `Present` | Magic: Found Node '/sec-debug' |
| ✅ OK | `Present` | Magic: Found Node '/input_booster' |
| 🔴 CRITICAL | `This node may be required for SBOOT security checks.` | Magic: Missing Samsung Node '/soc/sec_smem' |
| ✅ OK | `Present` | Magic: Found Node '/firmware/android' |
| ✅ OK | `Present` | Magic: Found Node '/chosen' |

## Functional Parity (SDHCI, PMIC, USB)

| Severity | Node | Message |
| :--- | :--- | :--- |
| 🔴 CRITICAL | `Target Node `sdhci@7824900` (/soc/sdhci@7824900) is missing in Custom DTS` | Missing Parity Target |
| 🔴 CRITICAL | `Target Node `sdhci@7864900` (/soc/sdhci@7864900) is missing in Custom DTS` | Missing Parity Target |
| 🟡 MEDIUM | ``usb@78db000:compatible` Legacy ['qcom,hsusb-otg'] != Custom ['qcom,ci-hdrc']` | Parity Gap: Value Mismatch |
| 🟡 MEDIUM | ``usb@78db000:reg` Legacy ['0x78db000', '0x400', '0x6c000', '0x200'] != Custom ['0x078db000', '0x200', '0x078db200', '0x200']` | Parity Gap: Value Mismatch |
| 🟠 HIGH | ``usb@78db000` missing `reg-names`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `#address-cells`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `#size-cells`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `ranges`` | Parity Gap: Missing Property |
| 🟡 MEDIUM | ``usb@78db000:interrupts` Legacy ['0x00', '0x86', '0x00', '0x00', '0x8c', '0x00'] != Custom ['0', '134', '4', '0', '140', '4']` | Parity Gap: Value Mismatch |
| 🟠 HIGH | ``usb@78db000` missing `interrupt-names`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `hsusb_vdd_dig-supply`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `HSUSB_1p8-supply`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `HSUSB_3p3-supply`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `qcom,vdd-voltage-level`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `qcom,hsusb-otg-phy-type`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `qcom,hsusb-otg-mode`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `qcom,hsusb-otg-otg-control`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `qcom,dp-manual-pullup`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `qcom,hsusb-otg-mpm-dpsehv-int`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `qcom,hsusb-otg-mpm-dmsehv-int`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `qcom,phy-dvdd-always-on`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `qcom,boost-sysclk-with-streaming`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `qcom,axi-prefetch-enable`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `qcom,enable-sdp-typec-current-limit`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `qcom,hsusb-otg-delay-lpm`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `qcom,msm-bus,name`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `qcom,msm-bus,num-cases`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `qcom,msm-bus,num-paths`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `qcom,msm-bus,vectors-KBps`` | Parity Gap: Missing Property |
| 🟡 MEDIUM | ``usb@78db000:clocks` Legacy ['0x10', '0x72ce8032', '0x10', '0xa11972e5', '0x10', '0x6caa736f', '0x10', '0xea410834', '0x10', '0x34b7821b', '0x10', '0x11d6a74e', '0x10', '0x996884d5', '0x10', '0x47179d', '0x10', '0xe13808fd', '0x10', '0x79bca5cc'] != Custom ['&gcc', '143', '&gcc', '145']` | Parity Gap: Value Mismatch |
| 🟡 MEDIUM | ``usb@78db000:clock-names` Legacy ['iface_clk', 'core_clk', 'sleep_clk', 'bimc_clk', 'snoc_clk', 'pcnoc_clk', 'phy_reset_clk', 'phy_por_clk', 'phy_csr_clk', 'xo'] != Custom ['iface', 'core']` | Parity Gap: Value Mismatch |
| 🟠 HIGH | ``usb@78db000` missing `qcom,bus-clk-rate`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `qcom,max-nominal-sysclk-rate`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing `qcom,hsusb-otg-phy-init-seq`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``usb@78db000` missing child `qcom,usbbam@78c4000`` | Parity Gap: Missing Child Node |
| 🔴 CRITICAL | `Target Node `pm8937@1` (/soc/qcom,spmi@200f000/qcom,pm8937@1) is missing in Custom DTS` | Missing Parity Target |
| 🟡 MEDIUM | ``i2c@78b7000:compatible` Legacy ['qcom,i2c-msm-v2'] != Custom ['qcom,i2c-qup-v2.2.1']` | Parity Gap: Value Mismatch |
| 🟠 HIGH | ``i2c@78b7000` missing `reg-names`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``i2c@78b7000` missing `interrupt-names`` | Parity Gap: Missing Property |
| 🟡 MEDIUM | ``i2c@78b7000:interrupts` Legacy ['0x00', '0x61', '0x00'] != Custom ['0', '97', '4']` | Parity Gap: Value Mismatch |
| 🟠 HIGH | ``i2c@78b7000` missing `qcom,clk-freq-out`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``i2c@78b7000` missing `qcom,clk-freq-in`` | Parity Gap: Missing Property |
| 🟡 MEDIUM | ``i2c@78b7000:clock-names` Legacy ['iface_clk', 'core_clk'] != Custom ['core', 'iface']` | Parity Gap: Value Mismatch |
| 🟡 MEDIUM | ``i2c@78b7000:clocks` Legacy ['0x10', '0x8caa5b4f', '0x10', '0x9e25ac82'] != Custom ['&gcc', '44', '&gcc', '39']` | Parity Gap: Value Mismatch |
| 🟠 HIGH | ``i2c@78b7000` missing `qcom,noise-rjct-scl`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``i2c@78b7000` missing `qcom,noise-rjct-sda`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``i2c@78b7000` missing `qcom,master-id`` | Parity Gap: Missing Property |
| 🟡 MEDIUM | ``i2c@78b7000:dmas` Legacy ['0xde', '0x08', '0x40', '0x20000020', '0x20', '0xde', '0x09', '0x20', '0x20000020', '0x20'] != Custom ['&blsp1_dma', '8', '&blsp1_dma', '9']` | Parity Gap: Value Mismatch |
| 🟡 MEDIUM | ``i2c@78b7000:status` Legacy ['ok'] != Custom ['disabled']` | Parity Gap: Value Mismatch |
| 🟠 HIGH | ``i2c@78b7000` missing child `touchscreen@49`` | Parity Gap: Missing Child Node |
| 🟡 MEDIUM | ``i2c@78b8000:compatible` Legacy ['qcom,i2c-msm-v2'] != Custom ['qcom,i2c-qup-v2.2.1']` | Parity Gap: Value Mismatch |
| 🟠 HIGH | ``i2c@78b8000` missing `reg-names`` | Parity Gap: Missing Property |
| 🟡 MEDIUM | ``i2c@78b8000:reg` Legacy ['0x78b8000', '0x600'] != Custom ['0x078b8000', '0x500']` | Parity Gap: Value Mismatch |
| 🟠 HIGH | ``i2c@78b8000` missing `interrupt-names`` | Parity Gap: Missing Property |
| 🟡 MEDIUM | ``i2c@78b8000:interrupts` Legacy ['0x00', '0x62', '0x00'] != Custom ['0', '98', '4']` | Parity Gap: Value Mismatch |
| 🟠 HIGH | ``i2c@78b8000` missing `qcom,clk-freq-out`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``i2c@78b8000` missing `qcom,clk-freq-in`` | Parity Gap: Missing Property |
| 🟡 MEDIUM | ``i2c@78b8000:clock-names` Legacy ['iface_clk', 'core_clk'] != Custom ['core', 'iface']` | Parity Gap: Value Mismatch |
| 🟡 MEDIUM | ``i2c@78b8000:clocks` Legacy ['0x10', '0x8caa5b4f', '0x10', '0xd7f40f6f'] != Custom ['&gcc', '46', '&gcc', '39']` | Parity Gap: Value Mismatch |
| 🟠 HIGH | ``i2c@78b8000` missing `qcom,noise-rjct-scl`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``i2c@78b8000` missing `qcom,noise-rjct-sda`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``i2c@78b8000` missing `qcom,master-id`` | Parity Gap: Missing Property |
| 🟡 MEDIUM | ``i2c@78b8000:dmas` Legacy ['0xde', '0x0a', '0x40', '0x20000020', '0x20', '0xde', '0x0b', '0x20', '0x20000020', '0x20'] != Custom ['&blsp1_dma', '10', '&blsp1_dma', '11']` | Parity Gap: Value Mismatch |
| 🟡 MEDIUM | ``i2c@78b8000:status` Legacy ['ok'] != Custom ['disabled']` | Parity Gap: Value Mismatch |
| 🟠 HIGH | ``i2c@78b8000` missing `pinctrl-2`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``i2c@78b8000` missing `pinctrl-3`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``i2c@78b8000` missing child `usbpd-s2mm005@33`` | Parity Gap: Missing Child Node |
| 🟡 MEDIUM | ``i2c@78b6000:compatible` Legacy ['qcom,i2c-msm-v2'] != Custom ['qcom,i2c-qup-v2.2.1']` | Parity Gap: Value Mismatch |
| 🟠 HIGH | ``i2c@78b6000` missing `reg-names`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``i2c@78b6000` missing `interrupt-names`` | Parity Gap: Missing Property |
| 🟡 MEDIUM | ``i2c@78b6000:interrupts` Legacy ['0x00', '0x60', '0x00'] != Custom ['0', '96', '4']` | Parity Gap: Value Mismatch |
| 🟠 HIGH | ``i2c@78b6000` missing `qcom,clk-freq-out`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``i2c@78b6000` missing `qcom,clk-freq-in`` | Parity Gap: Missing Property |
| 🟡 MEDIUM | ``i2c@78b6000:clock-names` Legacy ['iface_clk', 'core_clk'] != Custom ['core', 'iface']` | Parity Gap: Value Mismatch |
| 🟡 MEDIUM | ``i2c@78b6000:clocks` Legacy ['0x10', '0x8caa5b4f', '0x10', '0x1076f220'] != Custom ['&gcc', '42', '&gcc', '39']` | Parity Gap: Value Mismatch |
| 🟠 HIGH | ``i2c@78b6000` missing `qcom,noise-rjct-scl`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``i2c@78b6000` missing `qcom,noise-rjct-sda`` | Parity Gap: Missing Property |
| 🟠 HIGH | ``i2c@78b6000` missing `qcom,master-id`` | Parity Gap: Missing Property |
| 🟡 MEDIUM | ``i2c@78b6000:dmas` Legacy ['0xde', '0x06', '0x40', '0x20000020', '0x20', '0xde', '0x07', '0x20', '0x20000020', '0x20'] != Custom ['&blsp1_dma', '6', '&blsp1_dma', '7']` | Parity Gap: Value Mismatch |
| 🟠 HIGH | ``i2c@78b6000` missing child `pericom-type-c@1d`` | Parity Gap: Missing Child Node |
| 🟠 HIGH | ``i2c@78b6000` missing child `wsa881x-i2c-codec@44`` | Parity Gap: Missing Child Node |
| 🟠 HIGH | ``i2c@78b6000` missing child `wsa881x-i2c-codec@f`` | Parity Gap: Missing Child Node |
| 🟠 HIGH | ``i2c@78b6000` missing child `wsa881x-i2c-codec@45`` | Parity Gap: Missing Child Node |
| 🟠 HIGH | ``i2c@78b6000` missing child `wsa881x-i2c-codec@e`` | Parity Gap: Missing Child Node |
| 🔴 CRITICAL | `Target Node `i2c@7af6000` (/soc/i2c@7af6000) is missing in Custom DTS` | Missing Parity Target |

## Deep Analysis (All Other Mismatches)

| Severity | Node | Message |
| :--- | :--- | :--- |
| 🟠 HIGH | `Legacy L1 -> Custom Path /` | Missing Property 'qcom,pmic-id' |
| 🟡 MEDIUM | `Legacy L1 (['qcom,apq8017-mtp', 'qcom,apq8017', 'qcom,mtp']) != Custom L1 (['samsung,gta2swifi', 'qcom,msm8917'])` | Property 'compatible' Mismatch |
| 🟡 MEDIUM | `Legacy L1 (['Samsung', 'GTA2SWIFI', 'PROJECT', 'Rev02']) != Custom L1 (['Samsung', 'Galaxy', 'Tab', 'A', '8.0', '(2017)'])` | Property 'model' Mismatch |
| 🔴 CRITICAL | `Legacy L11161 (/memory) missing in Custom` | Missing Node 'memory' |
| 🟠 HIGH | `Legacy L107 -> Custom Path /cpus/cpu@102` | Missing Property 'qcom,acc' |
| 🟡 MEDIUM | `Legacy L107 (['0x08']) != Custom L98 (['&l2_0'])` | Property 'next-level-cache' Mismatch |
| 🟠 HIGH | `Legacy L107 -> Custom Path /cpus/cpu@102` | Missing Property 'qcom,limits-info' |
| 🟠 HIGH | `Legacy L107 -> Custom Path /cpus/cpu@102` | Missing Property 'cpu-release-addr' |
| 🔴 CRITICAL | `Legacy L119 (/cpus/cpu@102/l1-icache) missing in Custom` | Missing Node 'l1-icache' |
| 🔴 CRITICAL | `Legacy L126 (/cpus/cpu@102/l1-dcache) missing in Custom` | Missing Node 'l1-dcache' |
| 🟠 HIGH | `Legacy L44 -> Custom Path /cpus/cpu@100` | Missing Property 'qcom,acc' |
| 🟡 MEDIUM | `Legacy L44 (['0x08']) != Custom L66 (['&l2_0'])` | Property 'next-level-cache' Mismatch |
| 🟠 HIGH | `Legacy L44 -> Custom Path /cpus/cpu@100` | Missing Property 'qcom,limits-info' |
| 🟠 HIGH | `Legacy L44 -> Custom Path /cpus/cpu@100` | Missing Property 'cpu-release-addr' |
| 🔴 CRITICAL | `Legacy L65 (/cpus/cpu@100/l1-icache) missing in Custom` | Missing Node 'l1-icache' |
| 🟠 HIGH | `Legacy L56 -> Custom Path /cpus/cpu@100/l2-cache` | Missing Property 'qcom,dump-size' |
| 🟠 HIGH | `Legacy L56 -> Custom Path /cpus/cpu@100/l2-cache` | Missing Property 'power-domain' |
| 🟡 MEDIUM | `Legacy L56 (['arm,arch-cache']) != Custom L78 (['cache'])` | Property 'compatible' Mismatch |
| 🔴 CRITICAL | `Legacy L72 (/cpus/cpu@100/l1-dcache) missing in Custom` | Missing Node 'l1-dcache' |
| 🟠 HIGH | `Legacy L80 -> Custom Path /cpus/cpu@101` | Missing Property 'qcom,acc' |
| 🟡 MEDIUM | `Legacy L80 (['0x08']) != Custom L85 (['&l2_0'])` | Property 'next-level-cache' Mismatch |
| 🟠 HIGH | `Legacy L80 -> Custom Path /cpus/cpu@101` | Missing Property 'qcom,limits-info' |
| 🟠 HIGH | `Legacy L80 -> Custom Path /cpus/cpu@101` | Missing Property 'cpu-release-addr' |
| 🔴 CRITICAL | `Legacy L92 (/cpus/cpu@101/l1-icache) missing in Custom` | Missing Node 'l1-icache' |
| 🔴 CRITICAL | `Legacy L99 (/cpus/cpu@101/l1-dcache) missing in Custom` | Missing Node 'l1-dcache' |
| 🟠 HIGH | `Legacy L134 -> Custom Path /cpus/cpu@103` | Missing Property 'qcom,acc' |
| 🟡 MEDIUM | `Legacy L134 (['0x08']) != Custom L111 (['&l2_0'])` | Property 'next-level-cache' Mismatch |
| 🟠 HIGH | `Legacy L134 -> Custom Path /cpus/cpu@103` | Missing Property 'qcom,limits-info' |
| 🟠 HIGH | `Legacy L134 -> Custom Path /cpus/cpu@103` | Missing Property 'cpu-release-addr' |
| 🔴 CRITICAL | `Legacy L146 (/cpus/cpu@103/l1-icache) missing in Custom` | Missing Node 'l1-icache' |
| 🔴 CRITICAL | `Legacy L153 (/cpus/cpu@103/l1-dcache) missing in Custom` | Missing Node 'l1-dcache' |
| 🔴 CRITICAL | `Legacy L24 (/cpus/cpu-map/cluster1) missing in Custom` | Missing Node 'cluster1' |
| 🔴 CRITICAL | `Legacy L11575 (/i2c@11) missing in Custom` | Missing Node 'i2c@11' |
| 🔴 CRITICAL | `Legacy L162 (/soc) missing in Custom` | Missing Node 'soc' |

