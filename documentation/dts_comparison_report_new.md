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
| 🔴 CRITICAL | `Target Node `usb@78db000` (/soc/usb@78db000) is missing in Custom DTS` | Missing Parity Target |
| 🔴 CRITICAL | `Target Node `pm8937@1` (/soc/qcom,spmi@200f000/qcom,pm8937@1) is missing in Custom DTS` | Missing Parity Target |
| 🔴 CRITICAL | `Target Node `i2c@78b7000` (/soc/i2c@78b7000) is missing in Custom DTS` | Missing Parity Target |
| 🔴 CRITICAL | `Target Node `i2c@78b8000` (/soc/i2c@78b8000) is missing in Custom DTS` | Missing Parity Target |
| 🔴 CRITICAL | `Target Node `i2c@78b6000` (/soc/i2c@78b6000) is missing in Custom DTS` | Missing Parity Target |
| 🔴 CRITICAL | `Target Node `i2c@7af6000` (/soc/i2c@7af6000) is missing in Custom DTS` | Missing Parity Target |

## Deep Analysis (All Other Mismatches)

| Severity | Node | Message |
| :--- | :--- | :--- |
| 🟠 HIGH | `Legacy L1 -> Custom Path /` | Missing Property '#size-cells' |
| 🟡 MEDIUM | `Legacy L1 (['Samsung', 'GTA2SWIFI', 'PROJECT', 'Rev02']) != Custom L1 (['Samsung', 'Galaxy', 'Tab', 'A', '8.0', '(2017)'])` | Property 'model' Mismatch |
| 🟠 HIGH | `Legacy L1 -> Custom Path /` | Missing Property '#address-cells' |
| 🟠 HIGH | `Legacy L1 -> Custom Path /` | Missing Property 'interrupt-parent' |
| 🟡 MEDIUM | `Legacy L1 (['qcom,apq8017-mtp', 'qcom,apq8017', 'qcom,mtp']) != Custom L1 (['samsung,gta2swifi', 'qcom,msm8917'])` | Property 'compatible' Mismatch |
| 🟠 HIGH | `Legacy L1 -> Custom Path /` | Missing Property 'qcom,pmic-id' |
| 🟠 HIGH | `Legacy L11131 -> Custom Path /chosen` | Missing Property 'bootargs' |
| 🔴 CRITICAL | `Legacy L160 (/soc) missing in Custom` | Missing Node 'soc' |
| 🔴 CRITICAL | `Legacy L11159 (/memory) missing in Custom` | Missing Node 'memory' |
| 🔴 CRITICAL | `Legacy L11573 (/i2c@11) missing in Custom` | Missing Node 'i2c@11' |
| 🔴 CRITICAL | `Legacy L11269 (/reserved-memory/splash_region@83000000) missing in Custom` | Missing Node 'splash_region@83000000' |
| 🔴 CRITICAL | `Legacy L11198 (/reserved-memory/other_ext_region@0) missing in Custom` | Missing Node 'other_ext_region@0' |
| 🔴 CRITICAL | `Legacy L11242 (/reserved-memory/secure_region@0) missing in Custom` | Missing Node 'secure_region@0' |
| 🔴 CRITICAL | `Legacy L11218 (/reserved-memory/adsp_fw_region@0) missing in Custom` | Missing Node 'adsp_fw_region@0' |
| 🔴 CRITICAL | `Legacy L11210 (/reserved-memory/modem_region@0) missing in Custom` | Missing Node 'modem_region@0' |
| 🔴 CRITICAL | `Legacy L11260 (/reserved-memory/adsp_region@0) missing in Custom` | Missing Node 'adsp_region@0' |
| 🔴 CRITICAL | `Legacy L11290 (/reserved-memory/lk_region@0) missing in Custom` | Missing Node 'lk_region@0' |
| 🔴 CRITICAL | `Legacy L11204 (/reserved-memory/tzapp_region@0) missing in Custom` | Missing Node 'tzapp_region@0' |
| 🔴 CRITICAL | `Legacy L11305 (/reserved-memory/modem_shared_mem_region@0x93000000) missing in Custom` | Missing Node 'modem_shared_mem_region@0x93000000' |
| 🔴 CRITICAL | `Legacy L11295 (/reserved-memory/sec_debug_region@0) missing in Custom` | Missing Node 'sec_debug_region@0' |
| 🔴 CRITICAL | `Legacy L11300 (/reserved-memory/klog_region@0) missing in Custom` | Missing Node 'klog_region@0' |
| 🔴 CRITICAL | `Legacy L11281 (/reserved-memory/ramoops@86000000) missing in Custom` | Missing Node 'ramoops@86000000' |
| 🔴 CRITICAL | `Legacy L11226 (/reserved-memory/wcnss_fw_region@0) missing in Custom` | Missing Node 'wcnss_fw_region@0' |
| 🔴 CRITICAL | `Legacy L11275 (/reserved-memory/ss_plog@85C00000) missing in Custom` | Missing Node 'ss_plog@85C00000' |
| 🔴 CRITICAL | `Legacy L11251 (/reserved-memory/qseecom_region@0) missing in Custom` | Missing Node 'qseecom_region@0' |
| 🔴 CRITICAL | `Legacy L11234 (/reserved-memory/venus_region@0) missing in Custom` | Missing Node 'venus_region@0' |
| 🔴 CRITICAL | `Legacy L13 (/cpus) missing in Custom` | Missing Node 'cpus' |
| 🔴 CRITICAL | `Legacy L11386 (/input_booster/booster_key@8) missing in Custom` | Missing Node 'booster_key@8' |
| 🔴 CRITICAL | `Legacy L11353 (/input_booster/booster_key@4) missing in Custom` | Missing Node 'booster_key@4' |
| 🔴 CRITICAL | `Legacy L11364 (/input_booster/booster_key@6) missing in Custom` | Missing Node 'booster_key@6' |
| 🔴 CRITICAL | `Legacy L11331 (/input_booster/booster_key@2) missing in Custom` | Missing Node 'booster_key@2' |
| 🔴 CRITICAL | `Legacy L11375 (/input_booster/booster_key@7) missing in Custom` | Missing Node 'booster_key@7' |
| 🔴 CRITICAL | `Legacy L11342 (/input_booster/booster_key@3) missing in Custom` | Missing Node 'booster_key@3' |
| 🔴 CRITICAL | `Legacy L11320 (/input_booster/booster_key@1) missing in Custom` | Missing Node 'booster_key@1' |
| 🟡 MEDIUM | `Legacy L11526 (['0x1b', '0x81', '0x00']) != Custom L406 (['&msmgpio', '0x81', '0x00'])` | Property 'battery,chg_gpio_en' Mismatch |

