# Audio Implementation Plan: Samsung gta2swifi

## Objective
Enable full audio functionality on the Samsung Galaxy Tab A 8.0 (2017) running postmarketOS by configuring the mainline QDSP6 sound architecture, switching the audio backend to PipeWire, and ensuring correct ALSA Use Case Manager (UCM) routing.

## 1. Device Tree Configuration (DTS)
We will port the audio nodes from the Samsung/DJB kernel to the mainline `msm8916-qdsp6-sndcard` structure within `gta2swifi_pmos_manual.dts`.

*   **Sound Card Node (`&sound`)**:
    *   Set `compatible = "qcom,msm8916-qdsp6-sndcard"`.
    *   Set the `model = "msm8952-snd-card"` (or similar to match the expected UCM profile).
    *   Define the `audio-routing` map translating the stock configuration:
        *   `AMIC1` -> Internal Handset Mic
        *   `AMIC2` -> Headset Mic
        *   `AMIC3` -> Secondary/Noise Cancelling Mic
        *   Speaker routed through the internal analog codec.
*   **Codec Nodes**:
    *   Enable `&lpass_codec` (Internal Digital Codec).
    *   Enable `&wcd_codec` (Internal Analog Codec) and ensure its power supplies (like `vdd-cdc-io`, etc.) are mapped to the correct regulators (e.g., `pm8937_l5`).
*   **Jack Detection**:
    *   Implement 3.5mm jack detection using the mainline standard. We will either pass `jack-gpios = <&tlmm 61 GPIO_ACTIVE_LOW>` to the sound card node, or implement a `gpio-keys` node using `linux,code = <SW_HEADPHONE_INSERT>` depending on the exact mainline machine driver capabilities.
    *   Map the headset button (GPIO 93) to a `gpio-keys` node with `KEY_MEDIA` or `KEY_PLAYPAUSE`.
*   **Pinctrl**:
    *   Add configurations for the Primary Digital Mic (PDM) lines (GPIO 69-73) and the earjack GPIOs.

## 2. Audio Subsystem Migration (PipeWire)
The rootfs currently defaults to PulseAudio via XFCE/postmarketOS defaults. We will explicitly migrate to PipeWire.

*   **APKBUILD Update**: Modify `pmbootstrap_work/pmaports/device/testing/device-samsung-gta2swifi/APKBUILD`.
*   **Dependencies**: 
    *   Add `pipewire`, `wireplumber`, and `pipewire-pulse` to replace PulseAudio components.
    *   If necessary, explicitly conflict or replace `postmarketos-base-ui-audio-backend-pulseaudio` with `postmarketos-base-ui-audio-backend-pipewire`.

## 3. ALSA UCM Configuration
PipeWire relies on ALSA UCM to understand the hardware routing (e.g., switching between speaker and headphones).

*   **Baseline**: We will use the generic `msm8916-qdsp6-sndcard` UCM profile provided by the upstream `alsa-ucm-conf` package.
*   **Verification**: Ensure `alsa-ucm-conf` is listed as a dependency in the device package.
*   **Post-Boot Testing**: Once booted, we will use `alsaucm` and `wpctl` (WirePlumber) to verify that the profiles load correctly and audio routes to the correct physical outputs.

## Verification & Rollback
1.  **Rebuild**: Run `./rebuild_all.sh` to generate the new DTS and updated rootfs packages.
2.  **Flash**: Flash the resulting boot/system images.
3.  **Test**: 
    *   Run `dmesg | grep -iE "snd|audio|q6|lpass"` to verify the sound card registers without probe failures.
    *   Run `wpctl status` to verify PipeWire sees the audio sinks/sources.
    *   Play a test tone via `pw-play` to the speaker and headphones.
4.  **Rollback**: If the audio subsystem causes a bootloop (e.g., due to ADSP firmware crashes), we will revert the DTS `status = "okay"` flags for the `&sound` and `&lpass_codec` nodes.