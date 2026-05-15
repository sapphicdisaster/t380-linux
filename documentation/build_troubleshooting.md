# Technical Troubleshooting Log

This document preserves the detailed technical challenges and resolutions encountered during the initial build configuration of PostmarketOS for the Samsung SM-T380.

## 1. Kernel Subpackage Mismatch and `pmbootstrap init` `StopIteration`

**Problem:** Initially, `pmbootstrap init` failed with a `StopIteration` error. This occurred because the device's `APKBUILD` defined kernel-related subpackages (e.g., `kernel-extlinux`, `kernel-efi`) using boot method names, while `pmbootstrap`'s internal logic expected these subpackage names to represent actual kernel *flavors* that matched `deviceinfo_kernel_flavor`. The system was unable to reconcile the `deviceinfo_kernel_flavor` (initially `samsung-gta2swifi`, later `qcom-msm8917`) with the available kernel subpackages.

**Solution:**
- Updated the `deviceinfo` file for `device-samsung-gta2swifi` to set `kernel_flavor="postmarketos-qcom-msm8917"`. This value directly matches the `_flavor` defined in the `linux-postmarketos-qcom-msm8917/APKBUILD`.
- Modified the `device-samsung-gta2swifi/APKBUILD` to include a new subpackage, `$pkgname-kernel-default:_kernel_default`. The `_kernel_default()` function was defined to depend on `linux-postmarketos-qcom-msm8917` and relevant boot components. This change ensures that `pmbootstrap init` presents a clear "default" kernel option that maps directly to the desired kernel package.

**Key Learning:** `pmbootstrap` derives its "Available kernels" options from subpackages named `device-<device>-kernel-XYZ`, where `XYZ` must represent a kernel *flavor* (e.g., "default", "mainline", "downstream") rather than a boot method (e.g., "extlinux", "efi"). The `deviceinfo_kernel_flavor` must align with the kernel's internal `_flavor` definition.

## 2. `APKBUILD` Syntax Errors

**Problem:** During modifications to `device-samsung-gta2swifi/APKBUILD`, `pmbootstrap checksum` failed with "syntax error: unexpected `(`". This indicated `abuild` (Alpine Linux's package build utility, used by `pmbootstrap`) was encountering invalid shell syntax.

**Solution:**
- Corrected the `subpackages` array syntax from `subpackages=([ ... ])` to `subpackages=" ... "` (a space-separated string, typically with each entry on a new line for readability).
- Corrected the `sha512sums` variable from `sha512sums=( )` to `sha512sums=""`. Although `=( )` is valid bash for an empty array, `abuild` expects a string representation.

**Key Learning:** `APKBUILD` files, despite being shell scripts, have specific syntax conventions enforced by `abuild` that may differ from general bash scripting, particularly for array declarations.

## 3. Missing Bootloader Package Dependency

**Problem:** `pmbootstrap install` failed with `ERROR: unable to select packages: postmarketos-base-ui-extlinux (no such package)`. This occurred because the `_kernel_default()` subpackage was declared with a dependency on `postmarketos-base-ui-extlinux`, which is not a valid or existing package in the `pmaports` tree.

**Solution:**
- Identified that `lk2nd-msm8916` is the appropriate bootloader package for `MSM8917`-based devices (as `MSM8917` is a derivative of `MSM8916`).
- Modified the `_kernel_default()` function's `depends` line in `device-samsung-gta2swifi/APKBUILD` to correctly specify `lk2nd-msm8916` as a dependency.

**Key Learning:** Always verify the existence and correct naming of package dependencies within the `pmaports` tree, especially for device-specific boot components.

## 4. Stale Package Metadata and Build Caching

**Problem:** After correcting `APKBUILD` dependencies (e.g., changing `postmarketos-base-ui-extlinux` to `lk2nd-msm8916`), subsequent `pmbootstrap install` attempts still reported the old dependency error. This happened because `pmbootstrap` was using a cached, outdated version of the device package.

**Solution:**
- Executed `pmbootstrap build device-samsung-gta2swifi --force` to explicitly force a rebuild of the device package, ensuring the latest `APKBUILD` changes were incorporated.
- Followed by `pmbootstrap index` to refresh the local package repository index.

**Key Learning:** `pmbootstrap`'s build system relies on `pkgver` and `pkgrel` to determine if a package needs rebuilding. When modifying dependencies within an `APKBUILD` without incrementing these, a `--force` flag is necessary with `pmbootstrap build` to ensure the changes are applied.

## 5. `mkfs.ext4` Failure: Device in Use

**Problem:** `pmbootstrap install` failed with `ERROR: Command failed (exit code 1): (native) % mkfs.ext4 -F -q -L pmOS_root /dev/installp2`. The underlying message from `mkfs.ext4` was "/dev/installp2 is apparently in use by the system; will not make a filesystem here!". This indicated that the target partition (`/dev/sdc2`) was mounted or otherwise active, preventing formatting. Partitioning warnings from `parted` ("unable to inform the kernel of the change... because it/they are in use") further confirmed this.

**Solution:**
- Explicitly ensured the target device (`/dev/sdc`) and all its partitions were unmounted using `sudo umount /dev/sdc*`.
- Thoroughly wiped all existing filesystem signatures and partition tables from `/dev/sdc` using `sudo wipefs --all --force /dev/sdc`. This ensures a clean slate, preventing signature collisions or issues with lingering kernel references.

**Key Learning:** For destructive disk operations like partitioning and formatting, ensure the target device is completely idle and free of any active mounts or old filesystem metadata. Manual wiping tools like `wipefs` can be crucial for resolving persistent "device in use" errors.

## 6. Password Setting Loop (`passwd: Authentication token manipulation error`)

**Problem:** Initially, during `pmbootstrap install`, the process would get stuck in a loop attempting to set the user's password, failing with "passwd: Authentication token manipulation error". This occurred despite using the `--password` flag, which is designed for non-interactive password setting.

**Solution:** While the `--password` flag was the correct mechanism, the repeated failure was ultimately a symptom of the underlying disk formatting issue (Problem 5). Once the `mkfs.ext4` error was resolved by thoroughly wiping `/dev/sdc`, the `pmbootstrap install --password "CHANGEME"` command successfully set the password non-interactively. The "Authentication token manipulation error" likely stemmed from `chpasswd` failing in a corrupted or improperly prepared chroot environment caused by the unformatable partition.

**Key Learning:** Intermittent errors during the installation process can mask the root cause. A stable and correctly prepared disk is fundamental for subsequent steps like chroot setup and password configuration to succeed.

## 7. DTS Label Mismatch (`mdss_dsi0` vs `dsi0`)

**Problem:** The kernel build failed with `Label or path mdss_dsi0 not found`. This occurred because the `msm8917.dtsi` file in the specific kernel commit used by `pmbootstrap` (`2b87f911...`) defines the DSI node as `dsi0: dsi@1a94000` (nested within `mdss`), whereas our local `linux-msm89x7` reference repository (and thus our developed DTS) used `mdss_dsi0`.

**Solution:**
- Verified the *actual* node definition by fetching the `msm8917.dtsi` content directly from the specific commit hash used in the `APKBUILD`.
- Updated `apq8017-samsung-gta2swifi-rev02.dts` to use `&dsi0` and `&dsi0_out` labels, matching the build environment's source tree.

**Key Learning:** When working with multiple kernel trees or specific commits in `APKBUILD`, always verify that the Device Tree includes (`.dtsi`) in the build environment match your local reference. Label names can vary between kernel versions or forks.
