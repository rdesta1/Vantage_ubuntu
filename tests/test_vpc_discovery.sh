#!/usr/bin/env bash
set -eo pipefail

source "$(dirname "$0")/../vantage.sh"

tmpdir="$(mktemp -d)"
trap 'rm -rf -- "$tmpdir"' EXIT

fail() {
    printf 'FAIL: %s\n' "$1" >&2
    exit 1
}

contains_option() {
    local expected="$1"
    local option
    for option in "${options[@]}"; do
        [[ "$option" == "$expected" ]] && return 0
    done
    return 1
}

assert_option_present() {
    contains_option "$1" || fail "expected menu option: $1"
}

assert_option_absent() {
    if contains_option "$1"; then
        fail "unexpected menu option: $1"
    fi
}

modinfo() { return 0; }
lsmod() { printf 'Module Size Used by\nuvcvideo 123 0\n'; }
pactl() { printf 'Mute: no\n'; }
nmcli() { printf 'enabled\n'; }
xinput() {
    if [[ "$1" == "--list-props" ]]; then
        printf 'Device Enabled (1): 1\n'
    fi
}
which() {
    [[ "$1" == "pactl" || "$1" == "nmcli" ]]
}

sysfs_root="$tmpdir/platform/devices"
mkdir -p "$sysfs_root/VPC2005:00" "$sysfs_root/VPC2004-without-colon"
printf '1\n' > "$sysfs_root/VPC2005:00/conservation_mode"
printf '1\n' > "$sysfs_root/VPC2004-without-colon/conservation_mode"

if device="$(find_vpc_device "$sysfs_root")"; then
    fail "matched a device without the VPC2004: name"
fi

mkdir -p "$sysfs_root/VPC2004:00"
printf '1\n' > "$sysfs_root/VPC2004:00/unknown_attribute"
if device="$(find_vpc_device "$sysfs_root")"; then
    fail "matched a VPC device without a supported attribute"
fi

printf '1\n' > "$sysfs_root/VPC2004:00/conservation_mode"
printf '0\n' > "$sysfs_root/VPC2004:00/fan_mode"
device="$(find_vpc_device "$sysfs_root")"
[[ "$device" == "$sysfs_root/VPC2004:00" ]] || fail "did not find the matching VPC2004 device"

VPC_DIR=""
touchpad_id="9"
options=()
append_menu_options options
assert_option_absent "Conservation Mode"
assert_option_absent "Always-On USB"
assert_option_absent "Fan Mode"
assert_option_absent "FN Lock"
assert_option_present "Camera"
assert_option_present "Microphone"
assert_option_present "Touchpad"
assert_option_present "WiFi"

VPC_DIR="$device"
options=()
append_menu_options options
assert_option_present "Conservation Mode"
assert_option_present "Fan Mode"
assert_option_absent "Always-On USB"
assert_option_absent "FN Lock"
assert_option_present "Camera"
assert_option_present "Microphone"
assert_option_present "Touchpad"
assert_option_present "WiFi"

empty_root="$tmpdir/empty"
mkdir -p "$empty_root"
if device="$(find_vpc_device "$empty_root")"; then
    fail "found a VPC device in an empty sysfs root"
fi

printf 'VPC discovery tests passed\n'
