# Start Here — Samsung gta2swifi (SM-T380) PostmarketOS Port

Quick navigation for contributors and AI agents. Read top-to-bottom on first visit.

---

## Current Status

- **[resume_instructions.md](resume_instructions.md)** — **Read this first.** Active task, immediate next steps, and device state.
- **[history.md](history.md)** — Chronological milestone log (66KB, the full story).
- **[agents.md](agents.md)** — Hardware facts, workspace rules, and pitfall reference for AI agents and contributors.

---

## Build & Deploy

The build pipeline uses the task-based `buildcontrol.sh` orchestrator for flexible, clean builds. The legacy `rebuild_all.sh` is preserved for compatibility. Deployment uses `flash_all.sh`.

| Step | Command | What it does |
|------|---------|--------------|
| Build | `./buildcontrol.sh` | Task-based build of kernel, device package, and boot image |
| Legacy Build | `./rebuild_all.sh` (stages 0–4) | Sequential build script |
| Deploy | `./flash_all.sh` | Flashes the built image to device |

- **Orchestrator Guide**: [documentation/build_control.md](documentation/build_control.md)
- **Kernel APKBUILD**: `pmbootstrap_work/pmaports/device/testing/linux-postmarketos-qcom-msm8917/APKBUILD`
- **Device APKBUILD**: `pmbootstrap_work/pmaports/device/testing/device-samsung-gta2swifi/APKBUILD`

---

## Boot Architecture

The device boots via a single-stage `lk2nd_void` image. The old dual-stage lk2nd → PMOS chainload shim is retired.

| File | Role |
|------|------|
| `gta2swifi_pmos_manual.dts` | Active development DTS |
| `dtsanalysis/stock_rev05.dts` | Stock Samsung Rev05 DTS (hardware reference) |
| `lk2nd-v0id/` | lk2nd_void bootloader source |

---

## Documentation Index

The `documentation/` folder contains all detailed investigation and research docs. See these two files for navigation:

- **[documentation/index.md](documentation/index.md)** — Every doc with a one-line summary, ordered chronologically.
- **[documentation/timeline.md](documentation/timeline.md)** — Narrative timeline of what was built when.

### Key references (quick links)

| Topic | Doc |
|-------|-----|
| Memory map & Danger Zone | [memory_map.md](documentation/memory_map.md) |
| I2C bus layout | [i2c_map.md](documentation/i2c_map.md) |
| DTS porting strategy | [dts_porting_plan.md](documentation/dts_porting_plan.md) |
| Clock porting | [clock_porting_strategy.md](documentation/clock_porting_strategy.md) |
| Regulator map | [regulator_map.md](documentation/regulator_map.md) |
| Build troubleshooting | [build_troubleshooting.md](documentation/build_troubleshooting.md) |
| Connectivity (mega-doc) | [connectivity.md](documentation/connectivity.md) |

---

## Active Work (Root-level)

These files are at the workspace root because they relate to in-progress work:

- `s2mm005_plan.md` — S2MM005 CCIC driver implementation plan
- `s2mm005_technical_details.md` — S2MM005 I2C protocol and technical details
- `s2mm005_binary_build.md` — Firmware binary extraction for pmbootstrap

---

## Archive

The `archive/` folder contains historical docs from earlier phases of the port (shim architecture, old ramoops analyses, past resume instructions, etc.). These are preserved for reference but are not actively maintained.