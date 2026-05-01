# How to Create a Local Package in PostmarketOS

This guide explains how to properly create or modify a package locally without it being overwritten by upstream `pmaports` during the build process.

## 1. Locate the Package
Packages are located in `pmaports/`. Find the package you want to modify (e.g., `device/testing/linux-postmarketos-qcom-msm8917`).

## 2. Copy to Local Repository (Optional but Recommended)
If you are making significant changes, it's safer to work on a copy or ensure your changes are in the `pmaports` directory that `pmbootstrap` is using.

## 3. Modify the Source Files
- **DTS/Code Changes:** Apply your changes to the source files (e.g., `.dts`, `.c`).
- **Patches:** If the package uses patches, add your patch to the package directory and add it to `source=` in `APKBUILD`.

## 4. Update Checksums
After modifying files listed in `source=`, you must update the checksums in `APKBUILD`.
```bash
pmbootstrap checksum <package-name>
```

## 5. Build with Local Sources (The Critical Part)
To force `pmbootstrap` to use your local source files instead of fetching from upstream/cache, use the `--src` flag pointing to your local source directory (e.g., your kernel tree).

```bash
pmbootstrap --no-ccache build <package-name> --src /path/to/your/local/source --force
```
*   `--no-ccache`: Prevents using cached objects that might be stale.
*   `--src`: explicitly tells pmbootstrap to build from the provided local directory.
*   `--force`: Forces the build even if the package version hasn't changed.

## 6. Verify the Package
After building, verify the package was created successfully.
```bash
ls -l $(pmbootstrap config work)/packages/edge/<arch>/<package-name>*.apk
```

## Common Pitfalls
- **Overwritten Changes:** If you modify files in the `work/cache_git/pmaports` directory, they might be reset if `pmbootstrap pull` is run.
- **Stale Cache:** Always use `--force` and `--no-ccache` when iterating on local kernel/DTS changes to ensure your latest edits are picked up.
