# Regulator Map (Samsung gta2swifi / msm8917)

This document tracks the mapping of PMIC (PM8937/PM8917) regulators to hardware components and their required settings.

## Core Rails

| Regulator | Name (Vendor) | Voltage (V) | Components | Notes |
|-----------|---------------|-------------|------------|-------|
| `pm8937_s1` | `pm8917_s1` | 1.0V - 1.225V | | |
| `pm8937_s2` | `pm8917_s2_level` | 0.5V - 1.35V | `vddcx` (WCNSS) | **CX Rail**. Added to manual DTS. |
| `pm8937_s3` | `pm8917_s3` | 1.3V | | |
| `pm8937_s4` | `pm8917_s4` | 2.05V | | |
| `pm8937_l2` | `pm8917_l2` | 1.2V | | `always-on` |
| `pm8937_l3` | `pm8917_l3_level_ao` | 1.0V - 1.35V | `vddmx` (WCNSS) | **MX Rail**. Added to manual DTS. |
| `pm8937_l5` | `pm8917_l5` | 1.8V | eMMC `vqmmc`, WCNSS `vddpx`, `iris-vdddig` | **CRITICAL**. Must be `always-on`. |
| `pm8937_l6` | `pm8917_l6` | 1.8V | | `always-on` |
| `pm8937_l7` | `pm8917_l7` | 1.8V | WCNSS `iris-vddxo` | `always-on` |
| `pm8937_l8` | `pm8917_l8` | 2.85V - 2.9V | eMMC `vmmc` | |
| `pm8937_l9` | `pm8917_l9` | 3.0V - 3.3V | WCNSS `iris-vddpa` | |
| `pm8937_l10` | `pm8917_l10` | 2.8V - 3.0V | | |
| `pm8937_l11` | `pm8917_l11` | 2.95V | SD Card `vmmc` | |
| `pm8937_l13` | `pm8917_l13` | 3.075V | | `always-on` |
| `pm8937_l15` | `pm8917_l15` | 1.8V - 3.3V | | `always-on` |
| `pm8937_l19` | `pm8917_l19` | 1.3V | WCNSS `iris-vddrfa` | 1.225V - 1.35V |

## WCNSS Specific Requirements

According to Phase 3 Audit and `djb77` vendor DTS:
- **`vddcx`**: `pm8917_s2_level`
- **`vddmx`**: `pm8917_l3_level_ao`
- **`vddpx`**: `pm8917_l5` (1.8V)
- **`iris-vddxo`**: `pm8917_l7` (1.8V)
- **`iris-vddrfa`**: `pm8917_l19` (1.3V)
- **`iris-vddpa`**: `pm8917_l9` (3.3V)
- **`iris-vdddig`**: `pm8917_l5` (1.8V)

## Hardening Strategy
- **`pm8937_l5`**: This rail is shared between eMMC (IO) and WCNSS. Any dip in L5 will cause eMMC to hang, leading to a system-wide freeze or crash. It is marked `always-on`.
- **`pm8937_l2`, `l6`, `l7`, `l13`, `l15`**: These are also marked `always-on` to maintain system stability during regulator transitions.
