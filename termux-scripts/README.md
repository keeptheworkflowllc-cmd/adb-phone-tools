# adb-wifi-info.sh

Shows the phone's wireless debugging (ADB over Wi-Fi) IP address and port
without opening Settings. Run it in Termux whenever the laptop's ADB link
goes stale (the port changes after a reboot / re-pair, and the IP can change
too), then use the printed `adb connect` command from the laptop.

## One-time setup

Termux needs the DUMP permission before `dumpsys` returns anything useful.
Run this **once** from the laptop over an existing ADB link:

```sh
adb shell pm grant com.termux android.permission.DUMP
```

You can also run it through the phone-control bridge's `shell_exec` tool
(which is ADB shell). The grant survives reboots; it is lost only if Termux
is uninstalled. Without it, the script prints the grant command for you.

The Wi-Fi IP comes from `ip addr show wlan0` (iproute2). If `ip` is not
installed, install it once in Termux:

```sh
pkg install iproute2
```

The script falls back to the DHCP property if `ip` is missing, but
`iproute2` is the reliable path.

## Getting the script onto the phone

Copy `adb-wifi-info.sh` into Termux's home directory. For example, if it is
in the Downloads folder:

```sh
cp ~/storage/downloads/adb-wifi-info.sh ~/adb-wifi-info.sh
```

## Run it

```sh
bash ~/adb-wifi-info.sh
```

(Or make it executable once with `chmod +x ~/adb-wifi-info.sh` and run
`~/adb-wifi-info.sh` directly.)

## What it prints

```
Wireless debugging (ADB over Wi-Fi)
------------------------------------
Wireless debugging: ON
Wi-Fi IP:           192.168.1.100
Port:               12345

Connect from the laptop with:
  adb connect 192.168.1.100:12345
```

It also prints the wireless-debugging on/off state. If wireless debugging
is off, it says so and tells you to turn it on in Developer options. If the
DUMP grant is missing, it prints the one-time grant command instead of a
port.

## Known limits

- Needs the one-time `pm grant ... DUMP` (see above). Plain Termux without
  the grant gets nothing useful from privileged `dumpsys`.
- The port comes from `/system/bin/dumpsys adb` (`adb_wifi.tls_port`).
  Do NOT use `getprop service.adb.tls.port` — it is a legacy property that
  adbd ignores and it returns nothing or 0.
- The IP and port change after a reboot or re-pair, so run the script fresh
  each time the laptop's ADB link goes stale.
- There is no clipboard copy: `termux-clipboard-set` needs the Termux:API
  app, which is not installed on this phone. The script only displays the
  values; copy the `adb connect` line by hand (or long-press in Termux).
- If the phone is not on Wi-Fi, there is no IP to show.
