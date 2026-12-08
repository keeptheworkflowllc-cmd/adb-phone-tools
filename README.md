# ADB phone tools

Small utilities for keeping a Windows laptop connected to an Android
phone over ADB Wi-Fi, and for booting scrcpy in one click. MIT licensed
(see LICENSE).

## termux-scripts

`adb-wifi-info.sh` — run it in Termux on the phone to show the phone's
wireless debugging (ADB over Wi-Fi) IP address and port, and the
`adb connect` command for the laptop. Needs a one-time
`pm grant com.termux android.permission.DUMP` (see its README).

## adb-scrcpy-oneclick

One double-click connects ADB to the phone and starts scrcpy. The
one-click boot disconnects stale offline entries, finds the live phone
over mDNS (with a last-known IP:port fallback you set in the script),
restores the MobileMCP `adb reverse` forward, and starts scrcpy.
`Get-AdbWirelessInfo` shows the phone's wireless debugging address and
copies the `adb connect` command to the clipboard.

## Setup

Both tools assume `adb` from Android platform-tools and (for scrcpy)
scrcpy installed on the laptop. The example IP addresses in the READMEs
and scripts are placeholders (`192.168.1.100:12345`) — replace them with
your phone's actual wireless debugging address. The IP and port change
after a reboot or re-pair, so update them when the link goes stale.
