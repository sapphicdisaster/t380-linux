# Build and Deployment Commands for Samsung gta2swifi

> **IMPORTANT:** The **Build** and **Install** steps are interactive (requiring sudo authentication and user input) and cannot be run headless. The developer **MUST** run these manually in a terminal. The cleanup and export steps can be automated.

## 1. Build Kernel Package
We build the kernel using the local source tree to ensure all DTS dependencies are resolved correctly.

```bash
pmbootstrap --no-ccache build linux-postmarketos-qcom-msm8917 --force --src=linux-msm89x7
```

### Arguments Explained:
*   `--src=linux-msm89x7`: **CRITICAL.** Forces the build to use the local kernel source directory instead of downloading the remote tarball defined in `APKBUILD`. This fixes the `Label or path tlmm not found` error by ensuring the build uses the correct `msm8917.dtsi` (present locally) which defines the necessary pinctrl labels, rather than a potentially stale or incompatible version from upstream.
*   `--force`: Compels `pmbootstrap` to rebuild the package even if it appears up-to-date. This is essential when modifying local source files or DTS overlays without bumping the package version in `APKBUILD`.
*   `--no-ccache`: Disables the compiler cache. While slower, this guarantees that we are not reusing stale object files from previous failed builds, ensuring a clean compilation of the new DTS changes.

## 2. Build Device Package
After the kernel is built, we rebuild the device package to ensure it pulls in the latest kernel and DTB.

```bash
pmbootstrap --no-ccache build device-samsung-gta2swifi --force
```

### Arguments Explained:
*   `--force`: Ensures the device package is rebuilt to link against the newly built kernel package, even if the device package version hasn't changed.
*   `--no-ccache`: consistency with the kernel build step.

## 3. Install to Image
Installs the packages into a rootfs image with the specified user password.

```bash
pmbootstrap install --password "4411"
```

## 4. Clear Previous Images
Ensure the export directory is clean before generating new artifacts.

```bash
# Clean up the images directory
rm -rf /media/skye/Expanse/postmarket/pmbootstrap_work/pmbootstrap/images/*
```

## 5. Custom Export Step (Generate Artifacts)

Generate the flashable images to the export directory.

```bash
pmbootstrap export /media/skye/Expanse/postmarket/pmbootstrap_work/pmbootstrap/images
```

## 6. Custom Flash & Boot Step (Deployment)

Once exported, use `fastboot` to boot or flash the device.



```bash

# Boot the kernel temporarily (for testing)

fastboot boot /media/skye/Expanse/postmarket/pmbootstrap_work/pmbootstrap/images/boot.img --cmdline "console=ttyMSM0,115200n8 console=tty0 earlycon=simplefb pmos_nosplash ramoops.mem_address=0xaf980000 ramoops.mem_size=0x80000 ramoops.record_size=0x20000 ramoops.console_size=0x20000 root=PARTLABEL=userdata rw rootwait"





# Flash the system image to the userdata partition

fastboot flash userdata /media/skye/Expanse/postmarket/pmbootstrap_work/pmbootstrap/images/samsung-gta2swifi.img

```
