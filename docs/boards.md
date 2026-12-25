# Boards
<!-- agent-hint
covers: which boards ovos-i2csound supports, how it detects each board and what it does for the board
source: ovos-i2csound, tests/test_dkms.sh
generated: no
verify: python3 docs/check_examples.py
see: platform-file.md
-->

This page lists the supported boards, the detection conditions and the setup actions.

## Detection

The script probes I2C bus 1 with `i2cdetect`. An address answers when `i2cdetect` shows the address or `UU`. `UU` means that a kernel driver holds the address.

| Board | I2C addresses | Condition | Name |
| :--- | :--- | :--- | :--- |
| Mark 1 | `0x1a` | The faceplate replies on `/dev/ttyAMA0` | `MARK1` |
| WM8960 2-mic HAT, for example ReSpeaker 2-mic | `0x1a`, `0x3b` | `0x1a` answers, `0x3b` does not, and no faceplate replies | `WM8960` |
| ReSpeaker 4-mic | `0x3b`, `0x35` | `0x3b` answers and `0x35` does not | `RESPEAKER4` |
| ReSpeaker 6-mic | `0x3b`, `0x35` | Both answer | `RESPEAKER6` |
| Adafruit amplifier | `0x4b` | It answers | `ADAFRUIT` |
| SJ-201 revision 6 (Mark 2) | `0x2f`, `0x04` | Both answer | `SJ201V6` |
| SJ-201 revision 10 (Mark 2) | `0x2f`, `0x04` | `0x2f` answers and `0x04` does not | `SJ201V10` |
| AIY Voice Bonnet | `0x52` | It answers | `AIYVOICEBONNET` |
| HiFiBerry DAC+ Pro | `0x4d` | It answers | `HIFIBERRYPRO` |

The name goes into the [platform file](platform-file.md).

Without a DKMS driver, the script finds a Mark 1 through its faceplate. It sends `system.version` to `/dev/ttyAMA0`. It waits up to 3 seconds for a reply that contains `Command`. If `0x1a` answers and no such reply comes, the script treats the board as a WM8960 HAT.

If more than one board matches, the script handles each one in the order of the table. The platform file holds the name of the last one.

## Setup actions

| Name | Overlays | Mixer card | Other actions |
| :--- | :--- | :--- | :--- |
| `MARK1` | `proto-codec` | `sndrpiproto` | Sets the faceplate eyes to gray and clears the mouth text |
| `WM8960` | `wm8960-soundcard`, `wm8960-button-overlay` | `wm8960soundcard` | None |
| `RESPEAKER4` | `seeed-4mic-voicecard` | `seeed4micvoicec` | None |
| `RESPEAKER6` | `seeed-8mic-voicecard` | `seeed8micvoicec` | None |
| `ADAFRUIT` | None | None | Writes 30 to `0x4b` with `i2cset`, to set the maximum volume |
| `SJ201V6`, `SJ201V10` | `xvf3510`, `sj201`, `sj201-pi5`, `sj201-rev10-pwm-fan-overlay`, `sj201-rev10-pwm-fan-overlay-pi5`, `sj201-buttons-overlay`, `sj201-buttons-overlay-pi5` | None | See [SJ-201](#sj-201) |
| `AIYVOICEBONNET` | `aiy-voicebonnet` | `aiyvoicebonnet` | None |
| `HIFIBERRYPRO` | `hifiberry-dacplus-pro` | None | If `0x60` also answers, enables the headphone jack with `i2cset` |

The script loads overlays with `dtoverlay` and sets mixer controls with `amixer`. It does not check the result of these commands or of `i2cset`. The platform file shows what the script detected, not that the setup worked.

## Raspberry Pi model

The script reads the model from `/proc/device-tree/model` and looks for `Pi 3`, `Pi 4` or `Pi 5`. The model changes two setups:

- On a Pi 3, the 4-mic setup writes 3 to mixer controls 5 to 8. On other models it writes 13.
- On a Pi 5, the SJ-201 setup loads the `-pi5` variant of the button overlay. On revision 10, it also loads the `-pi5` variant of the fan overlay. It loads `sj201-pi5` only when the kernel release does not contain `6.6.`.

## SJ-201

When no DKMS driver owns the board, the script does these steps:

1. On a kernel release that contains `6.6.`, it loads `xvf3510`. On other kernels, it loads `sj201`, or `sj201-pi5` on a Pi 5.
2. It boots the XVF3510 with `/usr/libexec/xvf3510-flash` and the firmware `/usr/lib/firmware/xvf3510/app_xvf3510_int_spi_boot_v4_2_0.bin`.
3. It starts the amplifier with `/usr/bin/tas5806-init`.
4. On revision 6, it runs `/usr/bin/sj201-reset-led` and sets the fan to low speed. On revision 10, it loads the fan overlay.
5. It loads the button overlay.

**Warning:** `install.sh` installs none of these tools, firmware files or overlays. Your system must supply them. A comment in the script says that the SJ-201 setup needs the [VocalFusion drivers](https://github.com/OpenVoiceOS/VocalFusionDriver).

## Boards with a DKMS driver

A DKMS package can drive a board from the kernel. Then the script adds no overlay and runs no mixer command for that board. It also does not boot the XVF3510, start the SJ-201 amplifier or write to the faceplate. It prints the reason and writes the board name to the platform file.

| Name | The DKMS driver is present when one of these exists |
| :--- | :--- |
| `MARK1` | The module `mark1_audio`, or the serial driver `mark1-faceplate` |
| `WM8960` | The module `respeaker_2mic_audio` or `respeaker_2mic` |
| `SJ201` | The module `snd_soc_sj201`, or the ALSA card `sj201` |

The script looks for these signals only after the board address answers. The `SJ201` row covers `SJ201V6` and `SJ201V10`.

---
[← Install](install.md) · [Home](index.md) · [Platform file →](platform-file.md)
