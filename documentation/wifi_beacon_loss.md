# Intermittent Wi-Fi on the SM-T380

If Wi-Fi connects but the tablet becomes unreachable for minutes at a time,
check the system log for repeated `CTRL-EVENT-BEACON-LOSS` messages. This
workaround applies to an already associated `wcn36xx` device. For problems
during WCNSS calibration, see [kernel bring-up](kernel_mainlining.md).

## Check power saving

With `iw` installed, run `iw dev` to confirm the interface name, then run
`iw dev wlan0 get power_save`. If power saving is already off, skip this
workaround.

## Try disabling power saving on wlan0

On a tablet managed by NetworkManager, save the following as
`/etc/NetworkManager/conf.d/60-gta2swifi-wifi-powersave.conf`. Adjust the
interface name if needed. This affects all Wi-Fi profiles on that interface
that use the default power saving setting. An explicit profile setting takes
precedence.

```ini
[connection-gta2swifi-wifi-powersave]
match-device=interface-name:wlan0
wifi.powersave=2
```

From a local console, run `nmcli general reload conf` and reconnect to Wi-Fi.
Reconnecting will interrupt an SSH session over Wi-Fi. Confirm that
`iw dev wlan0 get power_save` reports `Power save: off`. Compare reachability
and beacon loss over a similar interval on the same access point.

To revert, remove the file, reload the configuration and reconnect.
Check the power saving setting again.

## Measurements

On two externally powered SM-T380 tablets, we saw
97 and 175 beacon loss events in roughly 12 hours. The access point sent
about 10 beacons per second.

| Tablet | Beacons received per second before | After disabling power saving |
| --- | ---: | ---: |
| A | 1.50 | 8.78 |
| B | 1.78 | 9.36 |

Each tablet answered 24 of 24 reachability checks over the next two hours.
These observations come from a separate SM-T380 build. Battery
impact remains unmeasured.
