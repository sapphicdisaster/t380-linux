# LK2ND Shim Architecture & Internal Logic

This document provides an in-depth look at the two-stage `lk2nd` shim used on the Samsung Galaxy Tab A 8.0 (SM-T380). This architecture is necessary to bypass Samsung's SBOOT verification while providing a mainline-compatible boot environment.

## 1. Two-Stage Design

The "Shim" consists of two distinct builds of `lk2nd` packed into a single `boot.img`.

### Stage 1: The Shim (`lk2nd-pmos`)
*   **Purpose:** Satisfy SBOOT's signature and QCDT requirements.
*   **Role:** Acts as the primary "kernel" from SBOOT's perspective.
*   **Logic:** Contains "Hidden Payload" logic. It does not initialize hardware or attempt to boot a kernel from disk. Instead, it looks for Stage 2 in its own ramdisk area.

### Stage 2: The Payload (`lk2nd-t380`)
*   **Purpose:** Perform actual hardware initialization and OS booting.
*   **Role:** Acts as the "real" bootloader.
*   **Logic:** Contains the full device database, custom bundled DTS (Rev05), and partition scanning logic (including nested GPT support).

## 2. The Boot Flow

1.  **SBOOT** verifies the `QCDT` table and signature of the `boot.img`.
2.  **SBOOT** loads Stage 1 into memory at `0x80008000` and Stage 2 (which it thinks is a ramdisk) at `0x82000000`.
3.  **Stage 1** executes. It calls `lk2nd_load_hidden_payload()` and `lk2nd_try_payload_boot()`.
4.  **Stage 1** performs a `boot_linux()` jump to Stage 2 at `0x82000000`.
5.  **Stage 2** executes. It initializes the display (Centering fix), sets up clocks/regulators, and enters its own `aboot_init`.

## 3. Hidden Payload Logic (`lk2nd/boot/boot.c`)

In Stage 1, the following functions are critical:
*   `lk2nd_load_hidden_payload()`: Identifies the memory region where Stage 2 was loaded by SBOOT.
*   `lk2nd_try_payload_boot()`: Verifies the Stage 2 header and jumps to it as if it were a Linux kernel.

## 4. Manual Interruption Logic (2026-03-02 Update)

Previously, Stage 2 was configured to automatically call `lk2nd_boot()` in `aboot_init`. This triggered an immediate scan of the disk and a handover to the mainline kernel's `extlinux.conf`. 

Because this happened almost instantly, users could not hold the Volume Down key fast enough to enter the `lk2nd` fastboot menu.

### The Fix:
We modified `lk2nd-t380/app/aboot/aboot.c` to remove the automatic `lk2nd_boot()` call:

```c
// lk2nd-t380/app/aboot/aboot.c

normal_boot:
    if (!boot_into_fastboot)
    {
        /* 
         * REMOVED: lk2nd_boot() was here, causing immediate handover.
         * Now it proceeds to the standard aboot flow which drops to fastboot 
         * if no hardware keys are held, or if the boot-from-mmc fails.
         */
        
        if (target_is_emmc_boot())
        {
            // ... standard android boot flow ...
        }
    }
```

Now, Stage 2 will stop at the **Fastboot Menu**, giving the user time to:
1.  **Continue:** Manually trigger the disk boot (handover).
2.  **Fastboot:** Perform manual `fastboot boot` operations.
3.  **Recovery:** Boot into the recovery partition.

## 5. Build & Assembly Summary

To maintain this architecture, the shim must be assembled with specific offsets:

```bash
mkbootimg 
  --kernel lk2nd-stage1.bin 
  --ramdisk lk2nd-stage2.bin 
  --qcdt dt.img 
  --base 0x80000000 
  --pagesize 2048 
  --kernel_offset 0x00008000 
  --ramdisk_offset 0x02000000 
  --tags_offset 0x01e00000 
  -o shim-pmos-boot.img
```

*   `kernel_offset`: `0x8000` (Loads Stage 1 at `0x80008000`).
*   `ramdisk_offset`: `0x02000000` (Loads Stage 2 at `0x82000000`).
