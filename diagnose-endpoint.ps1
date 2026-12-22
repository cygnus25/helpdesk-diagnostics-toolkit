<#
.SYNOPSIS
    Read-only Windows endpoint health-check script for Tier-1 IT Support / Service Desk triage.
.DESCRIPTION
    Collects system specs, uptime, disk/memory/CPU usage, network/DNS/gateway reachability,
    key Windows services, and recent Critical/Error Event Log entries, then writes a
    ticket-ready Markdown summary suitable for ServiceNow / Jira Service Management.
.PARAMETER OutputPath
    Optional path for the generated Markdown report. Defaults to .\endpoint-report-<timestamp>.md.
.PARAMETER TestHost
    DNS name to verify external name resolution. Defaults to www.microsoft.com.
.PARAMETER EventHours
    How many hours back to scan System/Application Event Logs. Defaults to 24.
.PARAMETER Mock
    Run without querying live system logs/network (used for CI / safe demos).
.EXAMPLE
    .\diagnose-endpoint.ps1 -OutputPath .\ticket-summary.md
#>
[CmdletBinding()]
param(
    [string]$OutputPath = "",
    [string]$TestHost = "www.microsoft.com",
    [int]$EventHours = 24,
    [switch]$Mock
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "SilentlyContinue"

$Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss zzz"
$FileStamp = Get-Date -Format "yyyyMMdd-HHmmss"
if (-not $OutputPath) {
    $OutputPath = Join-Path (Get-Location) "endpoint-report-$FileStamp.md"
}

$Flags = New-Object System.Collections.Generic.List[string]

function Get-StatusIcon {
    param([bool]$Ok)
    if ($Ok) { return "OK" } else { return "CHECK" }
}

if ($Mock) {
    $ComputerName = "SAMPLE-LAPTOP-01"
    $OsName = "Microsoft Windows 11 Pro (Mock)"
    $OsVersion = "10.0.22631"
    $UptimeStr = "4d 6h 18m"
    $RamSummary = "10.8 GB / 16.0 GB (67.5% used)"
    $DiskRows = @(
        "| ``C:`` | 184.2 GB free | 476.0 GB | 38.7% | OK |"
    )
    $TopCpuRows = @(
        "| ``Code`` | 1245 MB | 18.4 s |",
        "| ``msedge`` | 980 MB | 14.1 s |"
    )
    $AdapterRows = @(
        "| Wi-Fi | Up | 192.168.1.42 | 192.168.1.1 | 192.168.1.1 |"
    )
    $DnsStatus = "OK (resolved $TestHost)"
    $GwStatus = "OK (192.168.1.1 reachable)"
    $SvcRows = @(
        "| ``Dnscache`` | Running | OK |",
        "| ``Dhcp`` | Running | OK |",
        "| ``Spooler`` | Stopped | CHECK |"
    )
    $Flags.Add("Print Spooler service (``Spooler``) is Stopped — see ``runbooks/03-printer-spooler.md``.")
    $EventRows = @(
        "| System | Error | 10016 | Sample DCOM warning (mock mode) |"
    )
} else {
    $ComputerName = $env:COMPUTERNAME
    $Os = Get-CimInstance -ClassName Win32_OperatingSystem
    $OsName = if ($Os) { $Os.Caption } else { "Windows (unknown)" }
    $OsVersion = if ($Os) { $Os.Version } else { "n/a" }

    if ($Os -and $Os.LastBootUpTime) {
        $Uptime = (Get-Date) - $Os.LastBootUpTime
        $UptimeStr = "{0}d {1}h {2}m" -f $Uptime.Days, $Uptime.Hours, $Uptime.Minutes
        if ($Uptime.TotalDays -ge 14) {
            $Flags.Add("Uptime is $UptimeStr (>= 14 days) — recommend reboot before deep troubleshooting.")
        }
    } else {
        $UptimeStr = "n/a"
    }

    if ($Os -and $Os.TotalVisibleMemorySize -gt 0) {
        $TotalGb = [math]::Round($Os.TotalVisibleMemorySize / 1MB, 1)
        $FreeGb = [math]::Round($Os.FreePhysicalMemory / 1MB, 1)
        $UsedGb = [math]::Round($TotalGb - $FreeGb, 1)
        $UsedPct = [math]::Round(($UsedGb / $TotalGb) * 100, 1)
        $RamSummary = "$UsedGb GB / $TotalGb GB ($UsedPct% used)"
        if ($UsedPct -ge 85) {
            $Flags.Add("High RAM usage ($UsedPct%) — review top memory processes below.")
        }
    } else {
        $RamSummary = "n/a"
    }

    $DiskRows = @()
    $Disks = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DriveType=3"
    foreach ($d in $Disks) {
        if ($d.Size -gt 0) {
            $FreeG = [math]::Round($d.FreeSpace / 1GB, 1)
            $SizeG = [math]::Round($d.Size / 1GB, 1)
            $FreePct = [math]::Round(($d.FreeSpace / $d.Size) * 100, 1)
            $State = Get-StatusIcon ($FreePct -ge 15)
            if ($FreePct -lt 15) {
                $Flags.Add("Low disk space on ``$($d.DeviceID)`` ($FreePct% free, $FreeG GB).")
            }
            $DiskRows += "| ``$($d.DeviceID)`` | $FreeG GB free | $SizeG GB | $FreePct% | $State |"
        }
    }
    if (-not $DiskRows) { $DiskRows = @("| n/a | - | - | - | CHECK |") }

    $TopCpuRows = @()
    $Procs = Get-Process | Sort-Object -Property WorkingSet64 -Descending | Select-Object -First 5
    foreach ($p in $Procs) {
        $MemMb = [math]::Round($p.WorkingSet64 / 1MB, 1)
        $CpuS = if ($null -ne $p.CPU) { [math]::Round($p.CPU, 1) } else { 0.0 }
        $TopCpuRows += "| ``$($p.ProcessName)`` | $MemMb MB | $CpuS s |"
    }

    $AdapterRows = @()
    $Gateways = @()
    $NetConfigs = Get-NetIPConfiguration | Where-Object { $_.NetAdapter.Status -eq "Up" }
    foreach ($nc in $NetConfigs) {
        $Ip = ($nc.IPv4Address | Select-Object -First 1).IPAddress
        $Gw = ($nc.IPv4DefaultGateway | Select-Object -First 1).NextHop
        $Dns = ($nc.DNSServer | Where-Object { $_.AddressFamily -eq 2 } | Select-Object -ExpandProperty ServerAddresses) -join ", "
        if ($Gw) { $Gateways += $Gw }
        $AdapterRows += "| $($nc.InterfaceAlias) | Up | $(if ($Ip) { $Ip } else { '-' }) | $(if ($Gw) { $Gw } else { '-' }) | $(if ($Dns) { $Dns } else { '-' }) |"
    }
    if (-not $AdapterRows) {
        $AdapterRows = @("| (none Up) | Down | - | - | - |")
        $Flags.Add("No active network adapter detected — see ``runbooks/01-wifi-vpn-connectivity.md``.")
    }

    $GwOk = $false
    if ($Gateways.Count -gt 0) {
        $Gw0 = $Gateways[0]
        $GwOk = Test-Connection -ComputerName $Gw0 -Count 1 -Quiet
        $GwStatus = if ($GwOk) { "OK ($Gw0 reachable)" } else { "CHECK ($Gw0 unreachable)" }
        if (-not $GwOk) {
            $Flags.Add("Default gateway ``$Gw0`` did not respond to ping — see ``runbooks/01-wifi-vpn-connectivity.md``.")
        }
    } else {
        $GwStatus = "CHECK (no default gateway)"
    }

    $DnsRes = Resolve-DnsName -Name $TestHost -Type A -ErrorAction SilentlyContinue
    if ($DnsRes) {
        $DnsStatus = "OK (resolved $TestHost)"
    } else {
        $DnsStatus = "CHECK (failed to resolve $TestHost)"
        $Flags.Add("DNS resolution failed for ``$TestHost`` — see ``runbooks/05-dns-browser-cache.md``.")
    }

    $CoreServices = @("Dnscache", "Dhcp", "WlanSvc", "LanmanWorkstation", "Spooler", "wuauserv", "EventLog", "mpssvc")
    $SvcRows = @()
    foreach ($svcName in $CoreServices) {
        $s = Get-Service -Name $svcName -ErrorAction SilentlyContinue
        if ($s) {
            $Ok = ($s.Status -eq "Running") -or ($svcName -eq "wuauserv")
            $State = Get-StatusIcon $Ok
            if (-not $Ok -and $svcName -eq "Spooler") {
                $Flags.Add("Print Spooler (``Spooler``) is $($s.Status) — see ``runbooks/03-printer-spooler.md``.")
            } elseif (-not $Ok -and $svcName -eq "mpssvc") {
                $Flags.Add("Windows Defender Firewall (``mpssvc``) is $($s.Status) — escalate immediately.")
            }
            $SvcRows += "| ``$svcName`` | $($s.Status) | $State |"
        }
    }

    $Since = (Get-Date).AddHours(-$EventHours)
    $EventRows = @()
    $Evs = Get-WinEvent -FilterHashtable @{ LogName = @("System", "Application"); Level = @(1, 2); StartTime = $Since } -MaxEvents 10 -ErrorAction SilentlyContinue
    foreach ($e in $Evs) {
        $Msg = ($e.Message -replace "\r|\n", " ")
        if ($Msg.Length -gt 110) { $Msg = $Msg.Substring(0, 110) + "..." }
        $Msg = $Msg -replace "\|", "\|"
        $EventRows += "| $($e.LogName) | $($e.LevelDisplayName) | $($e.Id) | $Msg |"
    }
    if (-not $EventRows) {
        $EventRows = @("| System/Application | - | - | No Critical/Error events in last ${EventHours}h |")
    }
}

$FlagBlock = if ($Flags.Count -gt 0) {
    ($Flags | ForEach-Object { "- $_" }) -join "`n"
} else {
    "- No automated warning flags detected."
}

$Report = @"
# Endpoint Diagnostic Ticket Summary

- **Collected:** $Timestamp
- **Host:** ``$ComputerName``
- **OS:** $OsName ($OsVersion)
- **Uptime:** $UptimeStr
- **Memory:** $RamSummary
- **Gateway check:** $GwStatus
- **DNS check:** $DnsStatus

## Automated Triage Flags

$FlagBlock

## Disk Space

| Drive | Free | Total | Free % | Status |
| :--- | ---: | ---: | ---: | :--- |
$($DiskRows -join "`n")

## Top Memory Processes

| Process | Memory | CPU Time |
| :--- | ---: | ---: |
$($TopCpuRows -join "`n")

## Active Network Adapters

| Adapter | Status | IPv4 | Gateway | DNS |
| :--- | :--- | :--- | :--- | :--- |
$($AdapterRows -join "`n")

## Core Windows Services

| Service | State | Status |
| :--- | :--- | :--- |
$($SvcRows -join "`n")

## Recent Critical/Error Events (last ${EventHours}h)

| Log | Level | Event ID | Summary |
| :--- | :--- | ---: | :--- |
$($EventRows -join "`n")

---
*Generated by ``diagnose-endpoint.ps1`` (read-only; no system settings modified).*
"@

$Report | Set-Content -Path $OutputPath -Encoding UTF8
Write-Host "Saved diagnostic ticket summary -> $OutputPath"
Write-Host "Flags found: $($Flags.Count)"
