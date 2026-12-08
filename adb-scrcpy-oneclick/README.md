# ADB scrcpy one-click boot

One double-click connects ADB to the phone and starts scrcpy. No more typing
`adb connect` and `adb disconnect` by hand every time the IP or port changes.

## The two scripts in this folder

- **Start-Scrcpy-OneClick.cmd** — the 1-click boot. Disconnects stale offline
  entries, finds the live phone, restores the MobileMCP forward, starts scrcpy.
- **Get-AdbWirelessInfo.cmd** — shows the phone's wireless debugging address
  and copies the `adb connect IP:port` command to the clipboard. Use it when
  you need the address to type by hand (for example, to pair, or to update
  the `$LastKnown` fallback in the one-click script). It reads the address
  from `adb mdns services`, so no existing connection is needed. It also
  shows the pairing address when one is advertised. The 6-digit pairing
  code itself is only on the phone screen and cannot be read by a script.

## What the one-click boot does

1. **Disconnects stale offline entries.** Old IP:port addresses pile up in
   `adb devices` after reboots and re-pairs. Those are what cause scrcpy's
   "Multiple ADB devices" error. The script removes every entry that is
   `offline` before doing anything else.
2. **Finds the live phone.** The phone usually shows up on its own over mDNS
   (serial looks like `adb-R5CW13953DD-2Gdz41._adb-tls-connect._tcp`) once
   Wireless debugging is on and the laptop is on the same Wi-Fi.
3. **Fallback.** If no live device is found, it tries the last known
   IP:port (`$LastKnown` at the top of the .ps1, currently
   192.168.1.100:12345). The IP and port change after a reboot or re-pair,
   so update that line if the fallback stops working.
4. **Restores the MobileMCP forward** (`adb reverse tcp:17692 tcp:17692`)
   so the phone app can reach the hub. Harmless if MobileMCP is not in use.
5. **Starts scrcpy** on that device (`scrcpy -s <serial>`).

## How to use

1. Extract this folder to a folder on your laptop, for example
   `C:\Users\<you>\Documents\adb-scrcpy-oneclick\`
   (any folder works, the .cmd finds the .ps1 next to it).
2. Double-click **Start-Scrcpy-OneClick.cmd**.
3. scrcpy opens. Keep the window open while scrcpy runs; closing it ends
   scrcpy.

Requirements: adb at `C:\Program Files (x86)\platform-tools\adb.exe` and
scrcpy installed (winget). The script finds scrcpy on the PATH, next to adb,
or in the WinGet packages folder.

## If it says "Phone not found"

On the phone, check:
1. Wi-Fi is ON and on the same network as the laptop.
2. Developer options -> Wireless debugging is ON.
3. If you rebooted or re-paired, the IP/port changed. Read the current
   **IP address & Port** from Wireless debugging, then run once by hand:
   `adb connect <IP>:<port>`
   and run this script again. Or update `$LastKnown` at the top of
   `Start-Scrcpy-OneClick.ps1` to the new address.

## What it does NOT do

- It cannot re-pair the phone. Pairing needs the 6-digit code from the phone
  screen, which a script cannot read. If the pairing itself is stale, pair
  again on the phone (Developer options -> Wireless debugging -> Pair device
  with pairing code), then run this script.
- It does not start the phone-control bridge or any tunnel. It only fixes
  the ADB link and boots scrcpy.
