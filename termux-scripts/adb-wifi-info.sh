#!/data/data/com.termux/files/usr/bin/bash
# adb-wifi-info.sh — show the phone's wireless debugging (ADB over Wi-Fi)
# IP address and port without opening Settings.
#
# One-time setup (run once from the laptop over an existing ADB link):
#   adb shell pm grant com.termux android.permission.DUMP
# Without that grant, dumpsys prints nothing useful and the port
# cannot be read.
#
# Usage:
#   bash ~/adb-wifi-info.sh
# (or: chmod +x adb-wifi-info.sh && ./adb-wifi-info.sh)

# --- 1. Is wireless debugging on? -----------------------------------------
ADB_WIFI="$(settings get global adb_wifi_enabled 2>/dev/null)"

# --- 2. Wi-Fi IP address ----------------------------------------------------
IP=""
if command -v ip >/dev/null 2>&1; then
    IP="$(ip -4 addr show wlan0 2>/dev/null \
        | awk '/inet / { sub(/\/.*/, "", $2); print $2; exit }')"
fi
if [ -z "$IP" ]; then
    # Secondary source: DHCP property (works even without iproute2).
    IP="$(getprop dhcp.wlan0.ipaddress 2>/dev/null)"
fi

# --- 3. Wireless debugging port ---------------------------------------------
# The port comes from dumpsys adb -> adb_wifi.tls_port.
# Do NOT use getprop service.adb.tls.port — adbd ignores that legacy
# property and it returns nothing or 0.
DUMPSYS_BIN="/system/bin/dumpsys"
[ -x "$DUMPSYS_BIN" ] || DUMPSYS_BIN="dumpsys"

PORT=""
NEED_GRANT=0
DUMPSYS_OUT="$("$DUMPSYS_BIN" adb 2>&1)"
if printf '%s\n' "$DUMPSYS_OUT" | grep -qiE 'permission denial|requires android\.permission\.DUMP|SecurityException'; then
    NEED_GRANT=1
elif [ -z "$DUMPSYS_OUT" ]; then
    NEED_GRANT=1
else
    PORT="$(printf '%s\n' "$DUMPSYS_OUT" \
        | grep 'adb_wifi.tls_port' | head -n 1 \
        | grep -oE '[0-9]+' | head -n 1)"
fi

# --- 4. Report ---------------------------------------------------------------
echo "Wireless debugging (ADB over Wi-Fi)"
echo "------------------------------------"

if [ "$ADB_WIFI" = "1" ]; then
    echo "Wireless debugging: ON"
elif [ "$ADB_WIFI" = "0" ]; then
    echo "Wireless debugging: OFF"
    echo "  Turn it on in Developer options > Wireless debugging."
else
    echo "Wireless debugging: unknown (could not read adb_wifi_enabled)"
fi

if [ -n "$IP" ]; then
    echo "Wi-Fi IP:           $IP"
else
    echo "Wi-Fi IP:           not found (is Wi-Fi on and connected?)"
fi
if ! command -v ip >/dev/null 2>&1; then
    echo "NOTE: 'ip' is not installed — install it with: pkg install iproute2"
    echo "      (The IP above, if any, came from the DHCP property instead.)"
fi

if [ "$NEED_GRANT" = "1" ]; then
    echo "Port:               unknown — dumpsys needs the DUMP permission."
    echo "  Run this once from the laptop over ADB:"
    echo "    adb shell pm grant com.termux android.permission.DUMP"
elif [ -n "$PORT" ] && [ "$PORT" != "0" ]; then
    echo "Port:               $PORT"
else
    echo "Port:               not listening (wireless debugging may be off)"
fi

echo ""
if [ "$ADB_WIFI" = "1" ] && [ -n "$IP" ] && [ -n "$PORT" ] && [ "$PORT" != "0" ]; then
    echo "Connect from the laptop with:"
    echo "  adb connect ${IP}:${PORT}"
else
    echo "No adb connect command available yet — fix the items above first."
fi
