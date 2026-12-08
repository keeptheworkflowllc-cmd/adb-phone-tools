# Get-AdbWirelessInfo.ps1
# Shows the phone's wireless debugging address and copies it to the clipboard.
#
# How it works:
#   Runs `adb mdns services`, which lists the phone's wireless debugging
#   addresses over mDNS. No existing ADB connection is needed.
#   - _adb-tls-connect._tcp  = the address for `adb connect` (the one you need).
#   - _adb-tls-pairing._tcp  = the address for `adb pair` (temporary, single-use).
#   The script shows both, and copies the `adb connect <IP>:<port>` command
#   to the Windows clipboard so you can paste it straight into a terminal.
#
# Why not getprop service.adb.tls.port?
#   That property is a legacy one adbd ignores. It returns nothing or 0 and
#   can need root. The real port comes from mDNS (this script) or from
#   `dumpsys adb` -> adb_wifi.tls_port (needs an existing connection).
#
# The pairing code cannot be read by a script. It is only on the phone
# screen and changes every time. For a fresh pair, read the 6-digit code
# off the phone and run `adb pair <pairing-address>` by hand.
#
# If it finds nothing:
#   - The phone's Wi-Fi is off, or it is on a different network than the laptop.
#   - Wireless debugging is off (Developer options -> Wireless debugging).
#   - mDNS is blocked on this network.
#   In that case, read the IP address & Port from the Wireless debugging
#   screen on the phone.
#
# Run by double-clicking Get-AdbWirelessInfo.cmd.

$ErrorActionPreference = "Stop"

$AdbPath = "C:\Program Files (x86)\platform-tools\adb.exe"

if (-not (Test-Path $AdbPath)) {
    Write-Output "adb not found at $AdbPath. Install Android platform-tools first."
    Write-Output "Press any key to close."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}

Write-Output "== Wireless debugging info =="
Write-Output "Discovering the phone over mDNS (adb mdns services)..."
Write-Output ""

$out = & $AdbPath mdns services 2>&1 | Out-String

$connectAddr = $null
$pairAddr = $null
foreach ($line in ($out -split "`r?`n")) {
    $line = $line.Trim()
    if (-not $line) { continue }
    $parts = $line -split "\s+"
    # Format: <service-name> <service-type> <IP:port>
    if ($parts.Count -ge 3) {
        $type = $parts[1]
        $addr = $parts[2]
        if ($type -eq "_adb-tls-connect._tcp" -and -not $connectAddr) {
            $connectAddr = $addr
        }
        elseif ($type -eq "_adb-tls-pairing._tcp" -and -not $pairAddr) {
            $pairAddr = $addr
        }
    }
}

if (-not $connectAddr -and -not $pairAddr) {
    Write-Output "No wireless debugging services found."
    Write-Output ""
    Write-Output "Check on the phone:"
    Write-Output "  1. Wi-Fi is ON and on the same network as the laptop."
    Write-Output "  2. Developer options -> Wireless debugging is ON."
    Write-Output "  3. mDNS is not blocked on this network."
    Write-Output ""
    Write-Output "If it still finds nothing, read the IP address & Port from the"
    Write-Output "Wireless debugging screen on the phone."
    Write-Output ""
    Write-Output "Press any key to close."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}

if ($connectAddr) {
    $connectCmd = "adb connect $connectAddr"
    Write-Output "Connect address:  $connectAddr"
    Write-Output "Command:          $connectCmd"
    Write-Output ""
    Set-Clipboard -Value $connectCmd
    Write-Output "Copied to clipboard: $connectCmd"
    Write-Output "(Paste it into PowerShell to connect.)"
}
else {
    Write-Output "Connect address:  (not advertised right now)"
    Write-Output "The phone is showing a pairing service but no connect service."
    Write-Output "It may not be paired yet, or Wireless debugging just turned on."
}

if ($pairAddr) {
    Write-Output ""
    Write-Output "Pairing address:  $pairAddr"
    Write-Output "Command:          adb pair $pairAddr"
    Write-Output "(Only for a fresh pair. The 6-digit code is on the phone screen;"
    Write-Output " it cannot be read by a script.)"
}

Write-Output ""
Write-Output "Press any key to close."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
