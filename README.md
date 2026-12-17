# pisystem

A tiny POSIX shell script that prints a compact system summary when you log in
to a Raspberry Pi. Built for multi-board test setups where you need to be sure
which Pi, which OS bitness, and which WiringPi build you are actually on.

## What it shows

- Board model and revision (`/proc/device-tree/model`, `/proc/cpuinfo`; on Debian arm64 the revision
  comes from `/proc/device-tree/system/linux,revision`)
- OS name and codename (`lsb_release`, falls back to `/etc/os-release`)
- Kernel vs userland architecture — catches the 64-bit-kernel / 32-bit-userland case
- `dpkg` native and foreign architectures
- WiringPi version; for 32-bit builds also the ARM ISA (`v6` / `v7`)
- I2C and SPI state: live `/dev` nodes, `config.txt` param, kernel module
  (columns are as wide as the longest entry of both rows)

## Example

```
------------------------------------
             Pi system              
------------------------------------
Model:         Raspberry Pi 4 Model B Rev 1.1
Revision:      c03111
OS:            Raspbian GNU/Linux 13 (trixie) (trixie)
Kernel:        6.12.62+rpt-rpi-v8 aarch64 GNU/Linux
Arch:          32-bit kernel (aarch64)
Userland:      ELF 32-bit  (/usr/bin/ls)
dpkg arch:     armhf  [foreign: arm64 ]
WiringPi:      3.19 (v6)
I2C:           ENABLED  [dev: /dev/i2c-1 /dev/i2c-20 /dev/i2c-21] [config.txt=on] [module=i2c_bcm2835]
SPI:           ENABLED  [dev: /dev/spidev0.0 /dev/spidev0.1]      [config.txt=on] [module=spi_bcm2835]
```

## Install

Download it straight into `/etc/profile.d/` so it runs for every login shell:

```sh
sudo curl -fsSL https://raw.githubusercontent.com/mstroh76/pisystem/main/pisystem.sh -o /etc/profile.d/pisystem.sh
```

Open a new login shell to see it, or test right away with:

```sh
. /etc/profile.d/pisystem.sh
```

The script is sourced, not executed, so no execute bit is needed.
Non-interactive shells (scp, rsync, cron) are skipped automatically.

To uninstall: `sudo rm /etc/profile.d/pisystem.sh`

## Requirements

Standard Raspberry Pi OS tools. `readelf` (binutils) is optional and only used
for the WiringPi v6/v7 detection.

## License

MIT — see [LICENSE](LICENSE).
