# Research: Deterministic Handover Testing (2026-04-27/28)

## Summary
We have achieved a **Golden Baseline** via `fastboot boot`, confirming the kernel is fully functional and establishing its working memory map and command line requirements. Ramoops from failing eMMC boots confirmed that `lk2nd` survives all logic and enters the TrustZone hardware handover (`SMC_JUMP_START`).

**Smoking Gun Discovery (2026-04-28):**
A critical conflict was identified in the eMMC boot path. `lk2nd` was hardcoded to place AArch64 transition parameters at `0x80001000`, which **silently overwrote the first 4KB of the kernel binary** when loaded at `0x80000000`. This corruption has been resolved by relocating parameters to `0x833ff000`.

## Baseline Metrics (Working USB Boot)
- **Kernel Entry**: `0x80000000` (Loaded at base, alignment to 2MB)
- **DTB Offset**: `0x03400000` (from base) -> `0x83400000` (Enforced by `ABOOT_FORCE_TAGS_ADDR`)
- **Ramdisk Offset**: `0x03600000` (from base) -> `0x83600000` (Enforced by `ABOOT_FORCE_RAMDISK_ADDR`)
- **Command Line**: Minimal, no `androidboot` prefixes.

## Test Results

| Test ID | Kernel Entry | DTB Offset | Cmdline | Result | Conclusion |
|:---|:---|:---|:---|:---|:---|
| **T260427-E** | `0x80080000` | `0x80002000` | Standard | **HANG** | Transition works; `androidboot` flags suspected. |
| **T260427-F** | `0x80080000` | `0x80002000` | Clean | **PANIC** | Proves `0x80002000` safe for DTB. |
| **T260428-A** | `0x80000000` | `0x83400000` | Clean | **SMC_JUMP**| Relocated SCM params to `0x833ff000`. Reached TZ handover. |
| **T260428-B** | `0x80080000` | `0x83400000` | Clean | **SMC_JUMP**| Aligned with Golden Baseline. Still freezes at handover. |

## Hypothesis Archive
1. **Androidboot Pollution**: The suspicion that `androidboot.*` parameters triggered conflicting legacy initialization paths. (Addressed via `BOOT_LK2ND` flag).
2. **Kernel Corruption**: The discovery that `0x80001000` parameter block was overwriting the kernel binary. (Solved).
3. **DTB Visibility**: The theory that high memory DTB addresses were blocked. (Refuted by Golden Baseline success at `0x83400000`).
4. **Kernel Alignment**: The theory that `0x80000000` was rejected by TZ. (Refuted by T260428-B; `0x80080000` also freezes).

## Final Strategy
1.  **Command Line Parity**: Force "Clean" command line via `BOOT_LK2ND`.
2.  **Memory Alignment**: Align with Golden Baseline (`0x83400000` tags, `0x83600000` ramdisk).
3.  **No-Corruption Zone**: Relocate SCM parameters to `0x833ff000`.
4.  **Deterministic Teardown**: Investigate hardware state differences (clocks/SDHC) between USB and eMMC boot paths.

