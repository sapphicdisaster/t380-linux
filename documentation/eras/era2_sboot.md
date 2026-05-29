# Era 2: The SBOOT/lk2nd Breakthrough (February 2026)

With hardware verified and an early DRM driver working, the next problem was fundamental: Samsung's SBOOT bootloader cryptographically validated the Device Tree Blob before allowing execution. Any modification to the DTB — including adding a single mainline binding node — triggered an immediate "Can't get fdt" boot failure. Standard postmarketOS porting assumes an arbitrary DTB can be passed to the kernel. On this device, that assumption was false.

The solution was a custom build of [`lk2nd`](https://github.com/msm8916-mainline/lk2nd) configured to carry the original stock Qualcomm Device Tree (QCDT) image (containing Samsung's unmodified firmware DTBs) inside the boot image. SBOOT validated these "Golden" DTBs and allowed execution. Once `lk2nd` had control, it loaded the mainline-compatible custom DTS from the `userdata` partition via `extlinux.conf`, completely bypassing SBOOT's DTB checks.

During development, a two-stage "shim" variant was used to iterate faster: Stage 1 was a minimal `lk2nd` build purely for satisfying SBOOT, and Stage 2 (packed as the ramdisk) was a full `lk2nd` with the custom DTS bundled inside. This let us change the DTS without reassembling the SBOOT-facing image on every iteration. Once the boot architecture was stable, the shim was consolidated into the single-stage approach used today.

The first successful boot to a postmarketOS login shell (`v96 milestone`) was confirmed in this era — USB networking at `172.16.42.1`, initramfs handoff complete.

> **Continues in:** [Era 3 — 32-to-64 Bit Handover](era3_handover.md)

> **Technical reference:** [Bootloader & TrustZone Architecture](../bootloader_and_trustzone.md) (full SBOOT bypass and shim mechanics)
