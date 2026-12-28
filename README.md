# Lenovo Vantage for Linux
This shell script helps you to provide [Lenovo Vantage](https://www.lenovo.com/us/en/software/vantage) in GNU/Linux operating system.

## :rocket: Features
![image](images/main_menu.png)
* Conservation Mode (Limit battery charge to prolong its life)
* Always-On USB (Enable USB power output when the system is in low-power modes)
* Thermal/Fan Mode (Quiet, balanced and performance modes)
* FN Key Lock
* Camera Privacy Switch
* Microphone Privacy Switch
* Touchpad Switch
* Wi-Fi Switch

## Legion Slim 5 16APH8 compatibility

Platform controls are discovered from the Linux `VPC2004:*` sysfs device and are
shown only when the corresponding kernel attributes are present. Availability
depends on the running kernel and firmware; the model's specifications alone do
not guarantee a control is supported. This application does not configure
NVIDIA GPU power limits or infer them from reported power readings.

To verify support on the laptop, inspect the kernel-exposed files before using
the app:

```bash
printf 'Kernel: '; uname -r
shopt -s nullglob
for device in /sys/bus/platform/devices/VPC2004:*; do
    [[ -d "$device" ]] || continue
    printf 'Device: %s\n' "$device"
    for attribute in conservation_mode usb_charging fan_mode fn_lock; do
        if [[ -r "$device/$attribute" ]]; then
            printf '%s: ' "$attribute"
            cat "$device/$attribute"
        fi
    done
done
```

The app should show only the platform controls for files found above. If no
device or attributes appear, those controls are unavailable through the
running kernel/firmware. Do not write values directly to sysfs to probe support;
the values and available controls must be confirmed on the actual laptop.

## :computer: Installation

First of all, you need to clone the repository with this command:
```bash
git clone https://github.com/niizam/vantage.git
cd vantage
```
Then you can easily run this command:

```bash
sudo make install
```
Run "Lenovo Vantage" from your applications list.

## :hotsprings: Uninstall
To uninstall Lenovo Vantage, you can just run this:

```bash
sudo make uninstall
```

## Development / Tests

Run the focused VPC discovery tests, shell syntax checks, and whitespace check
with:

```bash
make test
```

## :warning: Requirements
* `zenity`
* `xorg-xinput` or `xinput`
* `networkmanager`
* `pulseaudio` or `pipewire-pulse`


if they are not already installed, you can install them using your package manager.

For Arch Linux:
```bash
sudo pacman -S zenity xorg-xinput networkmanager
``` 
For Debian derivatives (Ubuntu, Mint, Pop!_OS, etc):
```bash
sudo apt install zenity xinput
```
For Fedora:
```bash
sudo dnf install zenity xinput NetworkManager pipewire-pulseaudio
```
---
