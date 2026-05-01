# LK2ND Full Comparison: lk2nd-v0id vs. lk2nd-github

This document tracks the differences between our custom `lk2nd-v0id` and the upstream `lk2nd-github` repository to identify the source of the display handover regression.

## Comparison Results

### `app/aboot/aboot.c`
- **Reverted**: Forced 64-bit boot.

### `platform/msm_shared/dev_tree.c`
- **Reverted**: Dynamic creation of `/memory` and `/chosen` nodes.

---

### `app/aboot/aboot.c`

- **Ramoops Instrumentation**: `lk2nd-v0id` is heavily instrumented with `ramoops_marker` calls throughout the `boot_linux` function to provide detailed boot-time tracing. The upstream version has no such instrumentation.
- **Forced 64-bit Boot**: `lk2nd-v0id` unconditionally forces `boot_type |= BOOT_ARM64;`, whereas the upstream version determines the architecture by inspecting the kernel header (`IS_ARM64(kptr)`).
- **Cache Management**:
    - `lk2nd-v0id` explicitly cleans the cache for the kernel (`arch_clean_invalidate_cache_range((addr_t)kernel, (32 * 1024 * 1024))`) and for tags/ramdisk before the final jump.
    - The upstream version does not perform these explicit cache cleaning operations in `boot_linux`.
- **Display Shutdown**: `lk2nd-v0id` has the `target_display_shutdown()` call commented out with `// DEBUG: Keep display ON`.
- **Cmdline Update Logic**: The `update_cmdline2` function in `lk2nd-v0id` has simplified logic compared to upstream, directly calling `lk2nd_device_update_cmdline` if `WITH_LK2ND_DEVICE` is enabled.
- **Kernel Pointer Handling**: `lk2nd-v0id` uses the virtual address for the kernel pointer (`struct kernel64_hdr *kptr = (struct kernel64_hdr*)kernel;`), while upstream uses the physical address (`struct kernel64_hdr *kptr = ((struct kernel64_hdr*)(PA((addr_t)kernel)));`).
- **Included Headers**: `lk2nd-v0id` includes `../../lk2nd/boot/boot.h`.

---

### `platform/msm_shared/scm.c`

- **Parameter Relocation**:
    - `lk2nd-v0id` relocates the `el1_system_param` struct to a hardcoded address in HLOS RAM (`0x833ff000`).
    - The upstream `lk2nd-github` uses a `static` allocation, placing the parameters in `lk2nd`'s BSS segment.
- **Cache Management**: `lk2nd-v0id` adds an explicit `arch_clean_invalidate_cache_range` call to flush the `el1_system_param` struct to main memory before the SMC call. This is absent in the upstream version.
- **Ramoops Instrumentation**: `lk2nd-v0id` adds a `ramoops_marker("SMC_JUMP_START")` just before the `scm_call` or `scm_call2`.
- **Error Reporting**: `lk2nd-v0id` comments out the `dprintf` call that would report a failed SCM call, while the upstream version leaves it active.
- **Included Headers**: `lk2nd-v0id` includes `<qtimer.h>`.

---

### `platform/msm_shared/dev_tree.c`

- **Ramoops Instrumentation**: `lk2nd-v0id` is heavily instrumented with `ramoops_marker` calls to trace device tree operations, including error conditions.
- **Dynamic Node Creation**:
    - `lk2nd-v0id` dynamically creates the `/memory` and `/chosen` nodes if they are not found in the device tree (`fdt_add_subnode`).
    - The upstream version treats a missing `/memory` or `/chosen` node as a fatal error.
- **Included Headers**: `lk2nd-v0id` declares `extern void ramoops_marker(const char *msg);`.

---
