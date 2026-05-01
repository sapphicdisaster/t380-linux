# pmbootstrap Commands for Samsung GTA2SWIFI (SM-T380)

Run these commands from anywhere (pmbootstrap is now in your PATH and configured).

## 1. Build Kernel & Device Tree
Rebuilds the kernel package.
- `--no-ccache`: Disables compiler cache to prevent stale object issues.
- `--force`: Ensures rebuild even if version matches.

```bash
pmbootstrap build --no-ccache --force linux-postmarketos-qcom-msm8917
```

## 2. Build Device Package
Rebuilds the device package configuration.

```bash
pmbootstrap build --force device-samsung-gta2swifi
```

## 3. Create Image (Install)
Generates the system image.
- `--password "123123"`: Sets the default user password non-interactively.

```bash
pmbootstrap install --password "123123"
```

## 4. Export Images
Exports the generated boot and rootfs images from the build chroot to a temporary directory (`/tmp/postmarketOS-export`).

```bash
pmbootstrap export
```

## 5. Copy to Workspace
Moves the exported images to your local project folder for flashing or analysis.

```bash
cp /tmp/postmarketOS-export/* postmarket-images/
```

## Note on Environment
`pmbootstrap` command is linked to `pmbootstrap_repo/pmbootstrap.py` and uses `~/.config/pmbootstrap.cfg` (symlinked to `pmbootstrap.cfg` in this directory).
