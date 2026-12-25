# Platform file
<!-- agent-hint
covers: the path, the values and the lifetime of the i2c_platform file, and the programs that read it
source: ovos-i2csound, install.sh
generated: no
verify: python3 docs/check_examples.py
see: boards.md
-->

A program reads `/etc/OpenVoiceOS/i2c_platform` to learn which board the script detected.

## Lifetime

The file holds one line with the name of the board. The script deletes the file at the start of each run. It writes the file only when it detects a supported board.

The directory `/etc/OpenVoiceOS` must exist. `install.sh` creates it. Without the directory, the script prints an error and writes no file.

## Values

The script writes one of these names:

- `MARK1`
- `WM8960`
- `RESPEAKER4`
- `RESPEAKER6`
- `ADAFRUIT`
- `SJ201V6`
- `SJ201V10`
- `AIYVOICEBONNET`
- `HIFIBERRYPRO`

[Boards](boards.md) tells which board each name stands for.

## Read the file

```bash
cat /etc/OpenVoiceOS/i2c_platform
```

If the file does not exist, the script found no supported board, or did not run.

## Programs that read it

- [raspovos-audio-setup](https://github.com/OpenVoiceOS/raspovos-audio-setup): its `soundcard-autoconfigure` and `combine-sinks` scripts read the name.
- [ovos-PHAL-plugin-dotstar](https://github.com/OpenVoiceOS/ovos-PHAL-plugin-dotstar): it uses the name to choose the LED wiring of `WM8960`, `RESPEAKER4` and `RESPEAKER6`.
- [ovos-PHAL-plugin-mk2-v6-fan-control](https://github.com/OpenVoiceOS/ovos-PHAL-plugin-mk2-v6-fan-control): it loads when the file holds `SJ201V6`. Without that value, it probes the board itself. This plugin is archived. The drivers in [mycroft-sj201-dkms](https://github.com/OpenVoiceOS/mycroft-sj201-dkms) control the fan instead.

---
[← Boards](boards.md) · [Home](index.md)
