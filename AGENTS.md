# ovos-i2csound

A Bash script, a systemd unit, a udev rule and two configuration files that set up I2C sound HATs on a Raspberry Pi. There is no Python package and nothing on PyPI.

## Map

| Path | Content |
| :--- | :--- |
| `ovos-i2csound` | The detection and setup script |
| `install.sh` | Copies the files onto the host, apt-based systems only |
| `i2csound.service` | Oneshot unit that runs the script |
| `99-i2c.rules` | udev rule that starts the service |
| `i2c.conf` | Loads `i2c-dev` |
| `bcm2835-alsa.conf` | Sound card index options |
| `tests/test_dkms.sh` | Runs the script against a fake root and fake tools |
| `docs/` | User documentation, start at `docs/index.md` |

## Commands

From `.github/workflows/test.yml`, which runs on pull requests to `dev`:

```bash
bash -n ovos-i2csound
bash tests/test_dkms.sh
```

`.github/workflows/lint.yml` runs actionlint over the workflow files through `OpenVoiceOS/gh-automations`. Ruff and pre-commit are off.

Check the docs against the scripts:

```bash
python3 docs/check_examples.py
```

## Rules that the tests enforce

- With no DKMS driver, the script loads the board overlay and writes the board name.
- With a DKMS driver for the Mark 1, ReSpeaker 2-mic or SJ-201, the script loads no overlay for that board.
- An LED-only SJ-201 module or the AIY Vision Bonnet module does not stop the audio setup.
- The module of one board does not stop the setup of another board.

## Test seams

- `I2CSOUND_ROOT` is a prefix for the `/sys`, `/proc` and `/etc` paths. Use `$ROOT` for each new read of these paths.
- The test fakes `dtoverlay`, `amixer`, `sleep` and `i2cdetect` through `PATH`. A command with an absolute path has no fake.
