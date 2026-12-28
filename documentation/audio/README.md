# SM-T380 audio routing

On a separate SM-T380 build we heard playback through the internal speaker
and recorded a 700 Hz test tone through the built-in microphone. The key
was to give the speaker its own playback stream and use the input labelled
`Mic2` for capture.

The [reference HiFi profile](HiFi.conf) is here for comparison during
bring-up. The published device tree currently lacks the required sound
links. The device package does not install this file.

## Routes on the tested build

| Path | PCM on card N | Routing |
| --- | --- | --- |
| Internal speaker | `hw:N,2` | MultiMedia3 → QUAT_MI2S_RX → TFA9890, mono, left input |
| Built-in microphone | `hw:N,1` | AMIC3 → ADC2 MUX INP3 → DEC1 → TERT_MI2S_TX → MultiMedia2, mono at 48 kHz |
| Codec playback | `hw:N,0` | MultiMedia1 → PRI_MI2S_RX, reserved for the codec |

Set both playback routes in the HiFi verb before opening a stream.
On the tested build, the kernel binds the back end when the stream opens.
Changing it in the speaker enable sequence came too late and left the first
open silent after boot or headphone use.

The speaker device disables the earpiece, speaker DAC and line out.
The built-in mic uses GPIO 99 for bias. The test tone was present on
Mic2 and absent on Mic1.

## Check the board support first

- The tested tree binds `nxp,tfa9890` at address `0x34` on `blsp2_i2c2`
  with the sound prefix `Speaker`. The kernel needs the TFA989x driver.
- The speaker DAI link connects `QUATERNARY_MI2S_RX` to that codec.
  The Q6 AFE port uses `qcom,sd-lines = <0>` and the sound card selects
  the quaternary MI2S pins.
- Check the [clock and mux changes in the related kernel](https://github.com/akprof2000/samsung-t385-postmarketos/blob/e6bca89d3f8fc306895c60b213bae740df2a4bb4/kernel/0012-quat-mi2s-clk-id.patch)
  against the kernel in use. The quaternary port needs its own bit clock.

Before opening a stream, check `cat /proc/asound/pcm` and
`amixer -c N controls` with the actual card number. Compare the PCM
numbering and mixer names with the profile. A missing quaternary playback
control warrants checking the kernel links first.

The tested build retains the SM-T385 card name `samsung-gta2slte` and its
[UCM card configuration](https://github.com/akprof2000/samsung-t385-postmarketos/tree/e6bca89d3f8fc306895c60b213bae740df2a4bb4/device).
The profile uses the shared `msm8953-wcd` UCM sequences. The inherited
earpiece, headset and voice controls are included for reference. Jack
detection, PipeWire integration and the routes on this project's image
still need hardware verification.

**Speaker protection** is absent on the tested Linux build. The profile
provides no volume limit. Establish protection before enabling playback
by default.

The profile is adapted from akprof2000's SM-T385 device package under
the [MIT license](LICENSE).
