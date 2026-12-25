# ovos-i2csound
<!-- agent-hint
covers: what ovos-i2csound does, how to install it, and where each detail is documented
source: ovos-i2csound, install.sh, i2csound.service, 99-i2c.rules
generated: no
verify: python3 docs/check_examples.py
see: docs/index.md
-->

ovos-i2csound detects and configures I2C sound HATs on a Raspberry Pi. It is a shell script that systemd runs at boot. It finds the attached board and sets up ALSA for that board.

## Install

The install script needs an apt-based system with systemd. It must run as root. Enable the I2C bus of the Raspberry Pi first.

```bash
git clone https://github.com/OpenVoiceOS/ovos-i2csound
cd ovos-i2csound
sudo ./install.sh
sudo reboot
```

The script asks for confirmation before it copies the files. It ends with this line:

```text
Installation complete. Please reboot your system to apply changes.
```

## Check the result

After the reboot, read the name of the detected board:

```bash
cat /etc/OpenVoiceOS/i2c_platform
```

On a WM8960 2-mic HAT, the output is:

```text
WM8960
```

A missing file means that the script found no supported board, or did not run.

## Boards with a DKMS driver

A DKMS driver can already drive the Mark 1, the ReSpeaker 2-mic or the SJ-201 board. Then the script does not set up that board, but it still writes the board name. See [Boards with a DKMS driver](docs/boards.md#boards-with-a-dkms-driver).

## Documentation

| Page | What you get there |
| :--- | :--- |
| [Install](docs/install.md) | The requirements, the installed files, manual install and logs |
| [Boards](docs/boards.md) | The supported boards, how the script detects them and DKMS drivers |
| [Platform file](docs/platform-file.md) | The values of `i2c_platform` and the programs that read it |
| [OVOS technical manual: i2c sound and audio setup](https://openvoiceos.github.io/beta-technical-manual/i2c-sound/) | ovos-i2csound and the other audio setup tools of OVOS |

## Contribute

Report problems in the [issue tracker](https://github.com/OpenVoiceOS/ovos-i2csound/issues/). [Pull requests](https://github.com/OpenVoiceOS/ovos-i2csound/pulls/) that add boards are welcome.

## Related projects

- [ovos-i2c-detection](https://github.com/OpenVoiceOS/ovos-i2c-detection): a Python library that tells a program which board is attached.
- [raspovos-audio-setup](https://github.com/OpenVoiceOS/raspovos-audio-setup): audio configuration scripts that read the platform file.
- [ovos-PHAL-plugin-dotstar](https://github.com/OpenVoiceOS/ovos-PHAL-plugin-dotstar): PHAL plugin for DotStar LEDs on sound HATs.
- [mycroft-sj201-dkms](https://github.com/OpenVoiceOS/mycroft-sj201-dkms): kernel drivers for the SJ-201 board of the Mark 2. On revision 6, they also control the fan.
- [ovos-tools](https://github.com/OpenVoiceOS/ovos-tools): shell helpers for OVOS devices.

## License

See [LICENSE](LICENSE).
