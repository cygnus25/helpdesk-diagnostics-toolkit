# Helpdesk Diagnostics Toolkit & ITIL Runbooks

Read-only Windows endpoint health-check script and five Tier-1 IT Support / Service Desk SOP runbooks built for fast, repeatable ticket triage in ServiceNow or Jira Service Management.

![Helpdesk Diagnostics Toolkit: read-only triage flags and five Tier-1 ITIL SOP runbooks](assets/helpdesk-toolkit-overview.svg)

> [!NOTE]
> `diagnose-endpoint.ps1` is strictly **read-only** — it never modifies system settings, services, registry keys, or user files.

## What Is Included

| File | Purpose |
| :--- | :--- |
| `diagnose-endpoint.ps1` | Collects OS/uptime, RAM, disk free %, top memory processes, IPv4/gateway/DNS checks, core Windows services, and recent Critical/Error Event Log entries into a ticket-ready Markdown report |
| `sample-report.md` | Example generated ticket summary produced via `-Mock` |
| `runbooks/01-wifi-vpn-connectivity.md` | SOP-01: Wi-Fi drops, APIPA/DHCP failures, clock skew, and VPN triage |
| `runbooks/02-mfa-reset-lockout.md` | SOP-02: Identity verification gate, account lockout checks, and safe MFA resets |
| `runbooks/03-printer-spooler.md` | SOP-03: Stuck print queues, `Spooler` restarts, and TCP/IP port checks |
| `runbooks/04-slow-laptop-performance.md` | SOP-04: Uptime, disk pressure, startup impact, and Event ID hardware checks |
| `runbooks/05-dns-browser-cache.md` | SOP-05: DNS isolation, cache flush, proxy/hosts checks, and TLS escalation |

## Quick Start

### Run a live read-only endpoint check
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\diagnose-endpoint.ps1 -OutputPath .\ticket-summary.md
```

### Run offline demo mode
```powershell
.\diagnose-endpoint.ps1 -Mock -OutputPath .\sample-report.md
```

### Parameters

| Flag | Default | Description |
| :--- | :--- | :--- |
| `-OutputPath` | `.\endpoint-report-<timestamp>.md` | Destination Markdown file |
| `-TestHost` | `www.microsoft.com` | Hostname used to verify external DNS resolution |
| `-EventHours` | `24` | Lookback window for System/Application Critical & Error events |
| `-Mock` | off | Generates deterministic sample output without querying the host |

## Automated Triage Flags

The generated report surfaces common Tier-1 culprits automatically at the top of the ticket note and links straight to the matching runbook:

- Uptime `>= 14` days
- RAM usage `>= 85%`
- Any fixed drive below `15%` free space
- Missing active network adapter, unreachable gateway, or failed DNS lookup
- Stopped `Spooler` service or disabled Windows Defender Firewall (`mpssvc`)

> [!IMPORTANT]
> When following `SOP-02` (MFA reset / lockout), always complete out-of-band identity verification and review sign-in logs before unlocking or resetting MFA. Escalate suspicious impossible travel or MFA-fatigue bursts straight to SOC.
