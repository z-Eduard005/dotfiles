#!/bin/bash

ICON_DIR="$HOME/.config/waybar/assets/icons-active"

vpn_active() {
    nmcli -t -f TYPE,STATE con show --active 2>/dev/null | grep -qE ':(vpn|wireguard):(connected|activated)' && return 0
    # standalone tunnels (wg-quick, openvpn CLI, tailscale, protonvpn app, zerotier, ppp)
    ip -o link show up 2>/dev/null | grep -qiE '^[0-9]+: (tun|wg|tailscale|proton|ppp|ipsec)[0-9]*:|vpn' && return 0
    return 1
}

essid=$(nmcli -t -f NAME,TYPE con show --active 2>/dev/null | awk -F: '$2 ~ /wireless/ {print $1; exit}')

# live signal from the driver: nmcli's AP list rescans and blocks for seconds
wifi_dev=$(nmcli -t -f DEVICE,TYPE,STATE dev 2>/dev/null | awk -F: '$2 == "wifi" && $3 == "connected" {print $1; exit}')
signal=0
if [ -n "$wifi_dev" ]; then
    dbm=$(iw dev "$wifi_dev" link 2>/dev/null | awk '/signal:/ {print int($2); exit}')
    if [ -n "$dbm" ]; then
        signal=$(((dbm + 100) * 2))
        [ "$signal" -lt 0 ] && signal=0
        [ "$signal" -gt 100 ] && signal=100
    fi
fi

if [ -z "$essid" ]; then
    if nmcli -t -f TYPE,STATE dev 2>/dev/null | grep -q "^ethernet:connected"; then
        if vpn_active; then
            echo "$ICON_DIR/wifi-cog.svg"
            echo "Ethernet (VPN)"
        else
            echo "$ICON_DIR/ethernet-port.svg"
            echo "Ethernet"
        fi
        exit 0
    fi
    if [ "$(nmcli radio wifi 2>/dev/null)" = "disabled" ]; then
        echo "$ICON_DIR/wifi-off.svg"
        echo "Wi-Fi disabled"
    else
        echo "$ICON_DIR/wifi-sync.svg"
        echo "Disconnected"
    fi
    exit 0
fi

if [ "${signal:-0}" -le 25 ]; then
    icon="wifi-zero.svg"
elif [ "${signal:-0}" -le 50 ]; then
    icon="wifi-low.svg"
elif [ "${signal:-0}" -le 75 ]; then
    icon="wifi-high.svg"
else
    icon="wifi.svg"
fi

if vpn_active; then
    icon="wifi-cog.svg"
    suffix=" (VPN)"
fi

echo "$ICON_DIR/$icon"
echo "${essid} ${signal:-0}%${suffix:-}"
