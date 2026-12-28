#!/bin/bash

#Requirement: zenity, xinput, networkmanager, pulseaudio or pipewire-pulse
#Authors: Nizam (nizam@europe.com), Lanchon (https://github.com/Lanchon)

ENABLE_FAN_MODE=1

VPC_SYSFS_ROOT="/sys/bus/platform/devices"

find_vpc_device() {
    local sysfs_root="${1:-$VPC_SYSFS_ROOT}"
    local candidate attribute
    for candidate in "$sysfs_root"/VPC2004:*; do
        [[ -d "$candidate" ]] || continue
        for attribute in conservation_mode usb_charging fan_mode fn_lock; do
            if [[ -e "$candidate/$attribute" ]]; then
                printf '%s\n' "$candidate"
                return 0
            fi
        done
    done
    return 1
}

VPC_DIR=""
touchpad_id=""

has_vpc_attribute() {
    [[ -n "$VPC_DIR" && -f "$VPC_DIR/$1" ]]
}

get_conservation_mode_status() {
    cat "$VPC_DIR/conservation_mode" | awk '{print ($1 == "1") ? "On" : "Off"}'
}

get_usb_charging_status() {
    cat "$VPC_DIR/usb_charging" | awk '{print ($1 == "1") ? "On" : "Off"}'
}

get_fan_mode_status() {
    cat "$VPC_DIR/fan_mode" | awk '{
        if ($1 == "133" || $1 == "0") print "Super Silent";
        else if ($1 == "1") print "Standard";
        else if ($1 == "2") print "Dust Cleaning";
        else if ($1 == "4") print "Efficient Thermal Dissipation";
    }'
}

get_fn_lock_status() {
    cat "$VPC_DIR/fn_lock" | awk '{print ($1 == "1") ? "Off" : "On"}'
}

get_camera_status() {
    lsmod | grep -q 'uvcvideo' && echo "On" || echo "Off"
}

get_microphone_status() {
    pactl get-source-mute @DEFAULT_SOURCE@ | awk '{print ($2 == "yes") ? "Muted" : "Active"}'
}

get_touchpad_status() {
    xinput --list-props "$touchpad_id" | grep "Device Enabled" | cut -d ':' -f2 | awk '{print ($1 == "1") ? "On" : "Off"}'
}

get_wifi_status() {
    nmcli radio wifi | awk '{print ($1 == "enabled") ? "On" : "Off"}'
}

SUBMENU_ON="Activate"
SUBMENU_OFF="Deactivate"

show_submenu() {
    local title="$1"
    local status="$2"
    zenity --list --title "$title" --text "Status: $status" --column "Menu" "${@:3}"
}

show_submenu_on_off() {
    show_submenu "$@" "$SUBMENU_ON" "$SUBMENU_OFF"
}

append_menu_options() {
    local -n options_ref="$1"
    has_vpc_attribute conservation_mode && options_ref+=("Conservation Mode" "$(get_conservation_mode_status)")
    has_vpc_attribute usb_charging && options_ref+=("Always-On USB" "$(get_usb_charging_status)")
    has_vpc_attribute fan_mode && test "$ENABLE_FAN_MODE" = 1 && options_ref+=("Fan Mode" "$(get_fan_mode_status)")
    has_vpc_attribute fn_lock && options_ref+=("FN Lock" "$(get_fn_lock_status)")
    modinfo -n uvcvideo >/dev/null && options_ref+=("Camera" "$(get_camera_status)")
    which pactl >/dev/null && options_ref+=("Microphone" "$(get_microphone_status)")
    test -n "$touchpad_id" && options_ref+=("Touchpad" "$(get_touchpad_status)")
    which nmcli >/dev/null && options_ref+=("WiFi" "$(get_wifi_status)")
}

main() {
    while :; do
        local options=()
        append_menu_options options

        local menu="$(zenity --list --title "Lenovo Vantage" --text "Select function:" --column "Function" --column "Status" "${options[@]}" --height 340 --width 350)"
        case "$menu" in
            "Conservation Mode")
                local submenu="$(show_submenu_on_off "Conservation Mode" "$(get_conservation_mode_status)")"
                case "$submenu" in
                    "$SUBMENU_ON") echo "1" | pkexec tee "$VPC_DIR/conservation_mode" ;;
                    "$SUBMENU_OFF") echo "0" | pkexec tee "$VPC_DIR/conservation_mode" ;;
                esac
                ;;
            "Always-On USB")
                local submenu="$(show_submenu_on_off "Always-On USB" "$(get_usb_charging_status)")"
                case "$submenu" in
                    "$SUBMENU_ON") echo "1" | pkexec tee "$VPC_DIR/usb_charging" ;;
                    "$SUBMENU_OFF") echo "0" | pkexec tee "$VPC_DIR/usb_charging" ;;
                esac
                ;;
            "Fan Mode")
                local submenu="$(show_submenu "Fan Mode" "$(get_fan_mode_status)" --height 250 --width 300 \
                    "Super Silent" \
                    "Standard" \
                    "Dust Cleaning" \
                    "Efficient Thermal Dissipation" \
                )"
                case "$submenu" in
                    "Super Silent") echo "0" | pkexec tee "$VPC_DIR/fan_mode" ;;
                    "Standard") echo "1" | pkexec tee "$VPC_DIR/fan_mode" ;;
                    "Dust Cleaning") echo "2" | pkexec tee "$VPC_DIR/fan_mode" ;;
                    "Efficient Thermal Dissipation") echo "4" | pkexec tee "$VPC_DIR/fan_mode" ;;
                esac
                ;;
            "FN Lock")
                local submenu="$(show_submenu_on_off "FN Lock" "$(get_fn_lock_status)")"
                case "$submenu" in
                    "$SUBMENU_ON") echo "0" | pkexec tee "$VPC_DIR/fn_lock" ;;
                    "$SUBMENU_OFF") echo "1" | pkexec tee "$VPC_DIR/fn_lock" ;;
                esac
                ;;
            "Camera")
                local submenu="$(show_submenu_on_off "Camera" "$(get_camera_status)")"
                case "$submenu" in
                    "$SUBMENU_ON") pkexec modprobe uvcvideo ;;
                    "$SUBMENU_OFF") pkexec modprobe -r uvcvideo ;;
                esac
                ;;
            "Microphone")
                local submenu="$(show_submenu "Microphone" "$(get_microphone_status)" \
                    "Mute" \
                    "Unmute" \
                )"
                case "$submenu" in
                    "Mute") pactl set-source-mute @DEFAULT_SOURCE@ 1 ;;
                    "Unmute") pactl set-source-mute @DEFAULT_SOURCE@ 0 ;;
                esac
                ;;
            "Touchpad")
                local submenu="$(show_submenu_on_off "Touchpad" "$(get_touchpad_status)")"
                case "$submenu" in
                    "$SUBMENU_ON") xinput enable "$touchpad_id" ;;
                    "$SUBMENU_OFF") xinput disable "$touchpad_id" ;;
                esac
                ;;
            "WiFi")
                local submenu="$(show_submenu_on_off "WiFi" "$(get_wifi_status)")"
                case "$submenu" in
                    "$SUBMENU_ON") nmcli radio wifi on ;;
                    "$SUBMENU_OFF") nmcli radio wifi off ;;
                esac
                ;;
            *)
                break
                ;;
        esac
    done
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    if VPC_DIR="$(find_vpc_device)"; then
        :
    else
        VPC_DIR=""
    fi
    touchpad_id="$(xinput list | grep "Touchpad" | cut -d '=' -f2 | awk '{print $1}')"
    main "$@"
fi
