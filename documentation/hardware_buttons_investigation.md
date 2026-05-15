# SM-T380 Hardware Buttons & Input Investigation

## Physical Buttons

### GPIO Keys
These are handled by the standard `gpio-keys` driver in Linux.
- **Home Key:**
  - GPIO: **128** (Stock DTS: `0x80`)
  - Label: `home_key`
  - Linux Key Code: `172` (`KEY_HOMEPAGE` / `0xac`)
  - Pinctrl: `0x17d`, `0x17e`
- **Volume Up:**
  - GPIO: **127** (Stock DTS: `0x7f`)
  - Label: `volume_up`
  - Linux Key Code: `115` (`KEY_VOLUMEUP` / `0x73`)

### PMIC Keys (PM8937)
These are handled via the `qcom,qpnp-power-on` (PON) block on the PMIC.
- **Power Key:**
  - PON Type: `0` (`pon_1`)
  - Linux Key Code: `116` (`KEY_POWER` / `0x74`)
- **Volume Down:**
  - PON Type: `1` (`pon_2`)
  - Linux Key Code: `114` (`KEY_VOLUMEDOWN` / `0x72`)

## Capacitive Touchkeys (Back / Recents)
The SM-T380 uses capacitive keys flanking the Home button.
- **Controller:** Integrated into the **STMicroelectronics Touchscreen** (`stm,fts_touch`).
- **Configuration:** `stm,num_touchkey = <2>`.
- **Driver:** Handled by the touchscreen driver; events are typically reported as standard key presses (Back/AppSwitch) via the same input device as the touch panel.

## Headphone Jack (Earjack)
- **Compatible:** `sec_jack` (Samsung proprietary wrapper).
- **Detection GPIO:** **61** (Stock DTS: `0x3d`).
- **Button/Key GPIO:** **93** (Stock DTS: `0x5d`).
- **Pinctrl:**
  - Detect: `gpio61`
  - Switch: `gpio93`
- **Audio Integration:** Connected to the PM8937 internal codec (`cajon_codec`).

## LEDs & Backlight
- **Touchkey Backlight:**
  - Likely controlled via **GPIO 8** (initialized as `output-high`).
  - Possibly related to `svc_leds_i2c` node which references GPIO 12 and 13 (I2C) for a dedicated LED controller (though no specific chip is named in the top-level node).
- **Camera Flash/Torch:**
  - Controller: **SM5703 MFD** (`siliconmitus,sm5703-fled`).
  - LED1 GPIO: **34** (`0x22`).
  - LED2 GPIO: **33** (`0x21`).
- **Display Backlight:**
  - Handled by the PM8937 WLED (White LED) controller.
  - Compatible: `qcom,qpnp-wled`.

## Hall Sensor (Magnetic Cover)
- **Compatible:** `hall`.
- **Interrupt:** **GPIO 46** (Stock DTS: `0x2e`).
- **Function:** Detects magnetic flip covers to sleep/wake the screen.
