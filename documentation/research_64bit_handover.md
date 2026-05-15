# Research: 32-bit to 64-bit TrustZone Handover (Samsung T380)

## Context
The Samsung SM-T380 (`msm8917`) uses a 32-bit bootloader (`SBOOT` -> `lk2nd`). To boot a 64-bit Linux kernel, it must perform a secure monitor call (`scm_call2`) to TrustZone (Milestone call) to transition the CPU into AArch64 mode.

## Verified Facts
1.  **Transition Mechanism**: The `SCM_SVC_MILESTONE_32_64_ID` (Service 0x01, Command 0x02) is the correct API.
2.  **Memory Protection (XPU)**: TrustZone's Memory Protection Unit (XPU) blocks access to the bootloader's internal memory (`0x8fxxxxxx`). SCM parameters MUST be located in HLOS (High-Level OS) RAM.
3.  **Parameter Relocation**: Relocating the `el1_system_param` struct to `0x80001000` (verified HLOS RAM) allows TrustZone to read the transition parameters without hanging.
4.  **AArch64 Execution**: A custom 64-bit ARM stub successfully executed from `0x80000000`, producing a visual "Massive Purple Block" on the framebuffer. This confirms the 32-to-64 bit jump is functional.

## Current Stalling Point (The Real Kernel)
Despite the stub working, booting the real Linux kernel (`0x80080000`) results in a hang at the `scm_call2` threshold (Light Blue marker).

### Ruled Out (Next Steps/Investigation)
*   **Command Line Bloat**: Bypassing `lk2nd`'s automatic command line additions (using a "Clean" raw string from `extlinux.conf`) did NOT resolve the hang.
*   **Cache Incoherence**: A thorough 32MB cache clean for the kernel image before the jump did NOT resolve the hang.

## Hypotheses for Kernel Hang
1.  **DTB Access Block**: The Device Tree (DTB) is typically loaded at `0x82000000`. It is possible TrustZone is stalling while trying to read/verify the DTB address passed in `el1_x0`.
2.  **Hardware State Mismatch**: `fastboot boot` (which works) might leave the hardware (clocks, regulators) in a different state than an eMMC boot through `lk2nd`.
3.  **Kernel Entry Point Verification**: TrustZone might be performing additional checks on the entry point (`0x80080000`) that it didn't do for the stub at `0x80000000`.

## Next Tactical Steps
1.  **Stub at Kernel Entry**: Copy the successful 64-bit stub to `0x80080000` and attempt the jump. This rules out address-specific protection for the kernel region.
2.  **Null DTB Boot**: Attempt to boot the kernel with `el1_x0 = 0`. This rules out TrustZone-related stalls during DTB verification.
3.  **Regulator/Clock Sync**: Compare the state of critical regulators and clocks (especially for the storage and display) between the working `fastboot boot` and the failing eMMC boot.
