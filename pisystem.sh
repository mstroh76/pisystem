#!/bin/sh
# Show OS / architecture / Pi hardware / bus state for WiringPi release tests.
# Login use: only run on an interactive shell.
case $- in
	*i*) ;;
	*) return 0 2>/dev/null || exit 0 ;;
esac

# Aligned "label   value" line.
row() { printf '%-15s%s\n' "$1" "$2"; }

echo "------------------------------------"
echo "             Pi system              "
echo "------------------------------------"

# --- Pi model / revision ---
[ -r /proc/device-tree/model ] && model=$(tr -d '\0' < /proc/device-tree/model 2>/dev/null)
row "Model:" "${model:-unknown}"
rev=$(grep -m1 '^Revision' /proc/cpuinfo 2>/dev/null | awk '{print $3}')
# Debian arm64 kernels have no "Revision" in /proc/cpuinfo: read it from the device tree
if [ -z "$rev" ] && [ -r /proc/device-tree/system/linux,revision ]; then
	rev=$(od -An -tx1 /proc/device-tree/system/linux,revision | tr -d ' \n' | sed 's/^0*//')
fi
[ -n "$rev" ] && row "Revision:" "$rev"

# --- OS ---
if command -v lsb_release >/dev/null 2>&1; then
	row "OS:" "$(lsb_release -ds) ($(lsb_release -cs))"
else
	# Fallback without lsb_release
	. /etc/os-release 2>/dev/null
	row "OS:" "${PRETTY_NAME:-unknown}"
fi
row "Kernel:" "$(uname -rmo)"

# --- Architecture: kernel vs userland (armhf 32 vs aarch64 64) ---
kbits=$(getconf LONG_BIT 2>/dev/null)
lself=$(readlink -f /bin/ls 2>/dev/null || echo /bin/ls)
uland=$(file -L "$lself" 2>/dev/null | grep -oE 'ELF (32|64)-bit' | head -n1)
row "Arch:" "${kbits}-bit kernel ($(uname -m))"
row "Userland:" "${uland:-unknown}  ($lself)"
if command -v dpkg >/dev/null 2>&1; then
	foreign=$(dpkg --print-foreign-architectures 2>/dev/null | tr '\n' ' ')
	row "dpkg arch:" "$(dpkg --print-architecture)${foreign:+  [foreign: $foreign]}"
fi

# --- WiringPi ---
if command -v gpio >/dev/null 2>&1; then
	wpver=$(gpio -v 2>/dev/null | sed -n 's/^gpio version: *//p' | head -n1)
	gbin=$(command -v gpio)
	# ARM ISA (v6/v7) only matters for 32-bit armhf builds
	if command -v readelf >/dev/null 2>&1 && file -L "$gbin" 2>/dev/null | grep -q 'ELF 32-bit'; then
		armv=$(readelf -A "$gbin" 2>/dev/null | sed -n 's/.*Tag_CPU_arch: *//p' | head -n1)
		[ -n "$armv" ] && wpver="$wpver ($armv)"
	fi
	row "WiringPi:" "$wpver"
fi

# --- I2C / SPI state ---
# config.txt path (Bookworm: /boot/firmware, older: /boot)
cfg=/boot/firmware/config.txt
[ -f "$cfg" ] || cfg=/boot/config.txt

# $1=label  $2=dev glob  $3=config.txt param  $4=kernel module
# Sets st, dev, param, mod for one bus.
bus_status() {
	devs=$(ls $2 2>/dev/null | tr '\n' ' ' | sed 's/ *$//')
	if [ -n "$devs" ]; then st="ENABLED"; else st="disabled"; fi
	dev="[dev: ${devs:-none}]"
	param="-"
	[ -f "$cfg" ] && grep -Eq "^\s*dtparam=$3(=on)?\s*$" "$cfg" && param="config.txt=on"
	[ -f "$cfg" ] && grep -Eq "^\s*dtparam=$3=off\s*$" "$cfg" && param="config.txt=off"
	param="[$param]"
	mod="-"
	lsmod 2>/dev/null | grep -q "^$4" && mod="module=$4"
	mod="[$mod]"
}

bus_status "I2C:" "/dev/i2c-*"   "i2c_arm" "i2c_bcm2835"
i2c_st=$st; i2c_dev=$dev; i2c_param=$param; i2c_mod=$mod
bus_status "SPI:" "/dev/spidev*" "spi"     "spi_bcm2835"
spi_st=$st; spi_dev=$dev; spi_param=$param; spi_mod=$mod

# Column widths from the longer of both rows, so they line up without wide gaps.
w_dev=${#i2c_dev};     [ ${#spi_dev} -gt $w_dev ] && w_dev=${#spi_dev}
w_param=${#i2c_param}; [ ${#spi_param} -gt $w_param ] && w_param=${#spi_param}
printf '%-15s%-9s%-*s %-*s %s\n' "I2C:" "$i2c_st" "$w_dev" "$i2c_dev" "$w_param" "$i2c_param" "$i2c_mod"
printf '%-15s%-9s%-*s %-*s %s\n' "SPI:" "$spi_st" "$w_dev" "$spi_dev" "$w_param" "$spi_param" "$spi_mod"
echo ""
