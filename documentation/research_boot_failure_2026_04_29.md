# Research: Boot Failure & Display Handover (2026-04-29)

## Context
Recent `fastboot boot` attempts with the instrumented `lk2nd-v0id` shim fail with a blue screen/hang after approximately 16 seconds. No kernel logs are captured in `ramoops`, although `lk2nd` markers up to `FINAL_JUMP_START` and `SMC_JUMP_START` are present.

---

## Test Round 1: Ramoops Verification & Trace Analysis

### Hypothesis
The `ramoops` configuration in `lk2nd-v0id` is misaligned with the PMOS kernel/cmdline, or the instrumentation itself is causing a regression in the `aboot` transition logic.

### Observations
1.  **Ramoops Mismatch**: `lk2nd-v0id` DTB uses `0x86000000`, while PMOS uses `0xaf980000`.
2.  **Instrumentation Trace**:
    - `lk2nd` reaches `JUMPING_TO_KERNEL`.
    - `aboot.c` (inside `boot_linux`) logs `FINAL_JUMP_START` and `JUMP: K:80000000 T:83400000`.
    - `aboot.c` successfully reaches `SMC_JUMP_START` inside `scm_elexec_call`.
3.  **SHIM JUMP Logic**: `aboot_init` in `lk2nd-v0id` contains a custom "SHIM JUMP WINDOW" that waits 2s and then jumps to `0x82000000`. This was confirmed to not be executing during `fastboot boot` as `reboot_mode` skips it.

### Result
Device reboots/bluescreens after ~16s. No kernel entry confirmed via ramoops. The system hangs *during* or *immediately after* the TrustZone `SMC_JUMP_START` call.

---

## Test Round 2: Discovered lk2nd command-line requirements

### Hypothesis
The `simplefb` and `ramoops` passthrough logic in the current `lk2nd-v0id` branch is gated behind specific command-line flags. Analysis of `simplefb.c` and `ramoops.c` shows `lk2nd.pass-simplefb` and `lk2nd.pass-ramoops` are mandatory.

### Result
Passed `lk2nd.pass-simplefb` and `lk2nd.pass-ramoops=zap` in the command line. The crash behavior remained identical (hang at `SMC_JUMP_START`). `simplefb` display handover did not occur, indicating the crash happens before the kernel can initialize the earlycon.

---

## Test Round 3: Regression in SCM Parameter Relocation (Smoking Gun)

### Hypothesis
According to previous research documents (`RESEARCH_DET_2026-04-27.md` and `SCM_AARCH64_HANDOVER.md`), TrustZone's Memory Protection Unit (XPU) blocks access to the bootloader's internal memory (`0x8F6xxxxx`). The SCM parameters (`el1_system_param`) *must* be located in HLOS RAM, and a previous fix explicitly relocated them to `0x833ff000`.

However, analysis of the current `lk2nd-v0id/platform/msm_shared/scm.c` code reveals that this critical fix is missing. The parameters are currently defined as:
```c
static el1_system_param param __attribute__((aligned(0x1000)));
```
This places the parameters back into the `lk2nd` BSS segment (protected memory). TrustZone attempts to read this protected memory during the SMC call, triggering an access violation and the subsequent hang/reboot.

### Planned Action (Deterministic Test)
1.  **Code Modification**: Edit `scm_elexec_call` in `lk2nd-v0id/platform/msm_shared/scm.c` to explicitly relocate the `el1_system_param` to `0x833ff000` (the previously verified safe HLOS RAM location).
2.  **Rebuild**: Rebuild the `lk2nd-v0id` shim using `./build-lk2nd-v0id.sh`.
3.  **Boot**: Run `fastboot boot` with the new instrumented shim and the full debug command line.
4.  **Observe**: Check if `simplefb` successfully initializes and if kernel logs appear in the `ramoops` buffer, confirming TrustZone handover success.
