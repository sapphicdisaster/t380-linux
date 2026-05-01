# Deep Dive: eMMC Quiescence in lk2nd

## Objective
Investigate if the eMMC (SDHC1) controller is properly quiesced before the AArch64 handover. An active DMA engine or pending interrupts can cause TrustZone to reject the CPU state transition, leading to a silent hang or immediate reset.

## Current Teardown Sequence (`target_uninit`)
In `target/msm8952/init.c`:
1.  `mmc_put_card_to_sleep(dev)`: Sends CMD7 (deselect) and CMD5 (sleep) to the eMMC card.
2.  `sdhci_mode_disable(&dev->host)`: Clears the `HC_MODE` bit in the MSM-specific `SDCC_MCI_HC_MODE` register.

## Identified Risks

### 1. Active Interrupts
During initialization, `sdhci_error_status_enable` is called, which enables all normal and error interrupt statuses and signals:
-   `SDHCI_NRML_INT_STS_EN_REG` (0x34)
-   `SDHCI_ERR_INT_STS_EN_REG` (0x36)
-   `SDHCI_NRML_INT_SIG_EN_REG` (0x38)
-   `SDHCI_ERR_INT_SIG_EN_REG` (0x3A)

There is **no matching disable function**. If an interrupt is pending or the signals are still enabled, TrustZone may trap the transition.

### 2. DMA / ADMA State
The controller is put into ADMA mode during `sdhci_init` via `sdhci_set_adma_mode`.
-   The `SDHCI_HOST_CTRL1_REG` (0x28) likely still has the DMA select bits set.
-   The `SDHCI_TRANS_MODE_REG` (0x0C) might still have `SDHCI_DMA_EN` (Bit 0) set from the last kernel/ramdisk load.
-   The ADMA descriptor address remains in `SDHCI_ADM_ADDR_REG` (0x58).

### 3. Controller Reset
Standard `sdhci_reset(host, SDHCI_SOFT_RESET)` is only used during error recovery and initialization. It is **not called** during `target_uninit`. A full software reset of the SDHC core is the most reliable way to ensure quiescence.

### 4. Clock & Power
The SDHC clocks and bus power are not explicitly disabled during `target_uninit`. While `sdhci_mode_disable` touches the MSM power control block, it doesn't shut down the source clocks from the GCC.

## Proposed "Hard Quiesce" Strategy
Implement a new `sdhci_quiesce()` function that performs the following:
1.  **Mask all interrupts:** Write 0 to all `INT_STS_EN` and `INT_SIG_EN` registers.
2.  **Stop DMA:** Clear `SDHCI_DMA_EN` in `SDHCI_TRANS_MODE_REG`.
3.  **Software Reset:** Issue `sdhci_reset(host, SDHCI_SOFT_RESET)` to return the controller to its power-on state.
4.  **Disable HC Mode:** (Already done by `sdhci_mode_disable`).

## Experimental Results (April 2026)

### 1. Hard Quiesce Implementation
The following "Hard Quiesce" sequence was implemented in `target_uninit`:
- All SDHCI interrupts masked (Signals and Status).
- DMA Enable cleared in `SDHCI_TRANS_MODE_REG`.
- Full `SDHCI_SOFT_RESET` issued to the controller.
**Result:** Double `SMC_JUMP_START` persisted (seen as single after `oem ramoops zap`), indicating the hardware state of the eMMC controller is likely not the primary cause of the rejection, or a reset is required at a higher level (e.g. GCC).

### 2. DTB and Memory Validation
- Forced the use of **appended DTB** from the kernel image, bypassing any potential `dt.img` mismatch.
- Explicitly added `arch_clean_invalidate_cache_range` for both `tags` (DTB) and `ramdisk` memory regions before the handover.
**Result:** No change. Handover still resets immediately inside the monitor call.

### 3. Ramoops Integrity
- Implemented `oem ramoops zap` to clear the buffer between runs.
- Confirmed that the device reaches `FINAL_JUMP_START` and logs `SMC_JUMP_START` exactly once before control is lost and the system resets back to `lk2nd`.

## Hypothesis: Partition/eMMC Corruption
There is a possibility that the primary `boot` partition on the eMMC has latent hardware issues or that the way `aboot` reads from it differs subtly from `fastboot boot`. 
- **Next Test:** Attempt to flash the same `standalone-pmos.img` to the `recovery` partition and boot from there to isolate partition-specific issues.

---
*Note: We named this function `sdhci_quiesce` because we like the word "quiesce". In other contexts, this might be referred to as a "state clear".*

