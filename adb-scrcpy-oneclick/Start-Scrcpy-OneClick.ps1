# Start-Scrcpy-OneClick.ps1
# One-click ADB connect + scrcpy boot.
#
# What it does:
#   1. Disconnects stale OFFLINE ADB entries (IP:port addresses left over from
#      old pairings). Those are what cause scrcpy's "Multiple ADB devices" error.
#   2. Finds the live phone. The phone usually shows up on its own over mDNS
#      (serial looks like adb-R5CW13953DD-2Gdz41._adb-tls-connect._tcp) once
#      Wireless debugging is on and the laptop is on the same Wi-Fi.
#   3. If no live device is found, tries the last known IP:port as a fallback.
#   4. Restores the MobileMCP reverse forward (tcp:17692) so the phone app can
#      reach the hub.
#   5. Starts scrcpy on that device.
#
# If it reports "Phone not found": on the phone, turn Wi-Fi on, turn Wireless
# debugging on (Developer options), make sure both are on the same Wi-Fi. If you
# rebooted or re-paired, the IP/port changed. Read the current IP address &
# Port from Wireless debugging and update $LastKnown below, or run
#   adb connect <IP>:<port>
# once by hand, then run this script again.
#
# Run by double-clicking Start-Scrcpy-OneClick.cmd. Keep the window open while
# scrcpy runs; closing it ends scrcpy.

$ErrorActionPreference = "Stop"

$AdbPath = "C:\Program Files (x86)\platform-tools\adb.exe"

# Last known phone address, used only as a fallback if no live device is found.
# The IP and port change after a reboot or re-pair. Update this if the fallback
# stops working (current as of Dec 7: 192.168.1.100:12345).
$LastKnown = "192.168.1.100:12345"

function Find-Scrcpy {
    # 1. On the PATH (a winget install usually puts it there).
    $cmd = Get-Command scrcpy -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    # 2. Next to adb in platform-tools.
    $p = "C:\Program Files (x86)\platform-tools\scrcpy.exe"
    if (Test-Path $p) { return $p }
    # 3. Winget packages folder.
    $hit = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Recurse -Filter "scrcpy.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($hit) { return $hit.FullName }
    return $null
}

function Get-AdbDevice {
    $out = & $AdbPath devices 2>&1 | Out-String
    $devices = @()
    foreach ($line in ($out -split "`r?`n")) {
        $line = $line.Trim()
        if (-not $line -or $line -match "^List of devices") { continue }
        $parts = $line -split "\s+"
        if ($parts.Count -ge 2) {
            $devices += [PSCustomObject]@{ Serial = $parts[0]; State = $parts[1] }
        }
    }
    return $devices
}

Write-Output "== Scrcpy 1-click boot =="

if (-not (Test-Path $AdbPath)) {
    Write-Output "adb not found at $AdbPath. Install Android platform-tools first."
    Write-Output "Press any key to close."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}

$ScrcpyPath = Find-Scrcpy
if (-not $ScrcpyPath) {
    Write-Output "scrcpy not found. Install it with: winget install Genymobile.scrcpy"
    Write-Output "Press any key to close."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}

# 1. Disconnect stale offline IP:port entries.
$devices = Get-AdbDevice
$stale = $devices | Where-Object { $_.State -eq "offline" -and $_.Serial -match "^\d+\.\d+\.\d+\.\d+:\d+$" }
foreach ($s in $stale) {
    Write-Output "Disconnecting stale offline entry: $($s.Serial)"
    & $AdbPath disconnect $s.Serial | Out-Null
}

# 2. Find a live device.
$devices = Get-AdbDevice
$live = $devices | Where-Object { $_.State -eq "device" } | Select-Object -First 1

# 3. Fallback: try the last known address.
if (-not $live) {
    Write-Output "No live device found. Trying last known address: $LastKnown"
    & $AdbPath connect $LastKnown | Out-Null
    Start-Sleep -Seconds 2
    $devices = Get-AdbDevice
    $live = $devices | Where-Object { $_.State -eq "device" } | Select-Object -First 1
}

if (-not $live) {
    Write-Output ""
    Write-Output "Phone not found. Check on the phone:"
    Write-Output "  1. Wi-Fi is ON and on the same network as the laptop."
    Write-Output "  2. Developer options -> Wireless debugging is ON."
    Write-Output "  3. If you rebooted or re-paired, the IP/port changed. Read the current"
    Write-Output "     IP address & Port from Wireless debugging, then run:"
    Write-Output "       adb connect <IP>:<port>"
    Write-Output "     and run this script again (or update `$LastKnown in this file)."
    Write-Output ""
    Write-Output "Press any key to close."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}

Write-Output "Live device: $($live.Serial)"

# 4. Restore the MobileMCP reverse forward (harmless if MobileMCP is not in use).
& $AdbPath -s $live.Serial reverse tcp:17692 tcp:17692 2>$null | Out-Null

# 5. Start scrcpy on that device.
Write-Output "Starting scrcpy on $($live.Serial) ..."
& $ScrcpyPath -s $live.Serial
