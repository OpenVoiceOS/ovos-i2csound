# Install
<!-- agent-hint
covers: how to install ovos-i2csound, which files go where, what starts the script and where its log is
source: install.sh, i2csound.service, 99-i2c.rules, i2c.conf, bcm2835-alsa.conf, ovos-i2csound
generated: no
verify: python3 docs/check_examples.py
see: boards.md
-->

This page gives the requirements, the two ways to install, and the checks after a boot.

## Requirements

- A Raspberry Pi with the I2C bus enabled. The script probes bus 1, and the service needs `/dev/i2c-1`. `install.sh` does not enable the bus. You can enable it with `dtparam=i2c_arm=on` in `config.txt`.
- systemd and udev, which start the script.
- The commands `i2cdetect`, `i2cset`, `dtoverlay` and `amixer`. `install.sh` installs only the `i2c-tools` package, which gives `i2cdetect` and `i2cset`.
- The overlays and drivers for your board. `install.sh` installs none of them. See [Boards](boards.md).

## Install with the script

The script uses `dpkg` and `apt`, so it needs an apt-based system.

1. Clone the repository: `git clone https://github.com/OpenVoiceOS/ovos-i2csound`
2. Go into the directory: `cd ovos-i2csound`. The script copies the files from the current directory.
3. Run the script: `sudo ./install.sh`
4. Answer `y` to the confirmation question.
5. Reboot: `sudo reboot`

To skip the confirmation question, run `sudo ./install.sh --auto`. After the install, you can delete the directory.

## Installed files

`install.sh` copies these files and makes `/usr/libexec/ovos-i2csound` executable.

| File | Target | Purpose |
| :--- | :--- | :--- |
| `i2c.conf` | `/etc/modules-load.d/i2c.conf` | Loads the `i2c-dev` module |
| `bcm2835-alsa.conf` | `/etc/modules-load.d/bcm2835-alsa.conf` | Sound card index options |
| `99-i2c.rules` | `/usr/lib/udev/rules.d/99-i2c.rules` | Starts the service when an `i2c-dev` device appears |
| `i2csound.service` | `/etc/systemd/system/i2csound.service` | Runs the script one time |
| `ovos-i2csound` | `/usr/libexec/ovos-i2csound` | Detects and sets up the board |

It also creates the directory `/etc/OpenVoiceOS`, which holds the [platform file](platform-file.md).

**Warning:** `bcm2835-alsa.conf` holds `options` lines in `modprobe.d` syntax. A file in `/etc/modules-load.d/` is a list of module names. Do not rely on this file to set the order of the sound cards.

## Manual install

1. Install `i2c-tools`.
2. Copy each file in the table to its target.
3. Make the script executable: `sudo chmod +x /usr/libexec/ovos-i2csound`
4. Create the directory: `sudo mkdir /etc/OpenVoiceOS`
5. Reboot.

## How the script starts

The udev rule asks systemd to start `i2csound.service` when an `i2c-dev` device appears. The service starts after `dev-i2c\x2d1.device` and `systemd-modules-load.service`, and needs both. It is a `oneshot` service that runs `/usr/libexec/ovos-i2csound`.

The service has no `[Install]` section, so you do not enable it with `systemctl enable`. The script takes no arguments.

## Read the log

The script prints one detection result for each I2C device that it probes. It also prints what it sets up. Read the log of the service:

```bash
journalctl -u i2csound.service
```

If the log is empty, make sure that `/dev/i2c-1` exists.

---
[Home](index.md) · [Boards →](boards.md)
