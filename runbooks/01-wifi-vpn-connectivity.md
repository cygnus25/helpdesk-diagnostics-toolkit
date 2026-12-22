# SOP-01: Wi-Fi & VPN Connectivity Troubleshooting

- **Category:** Network / Access (ITIL Incident)
- **Target SLA:** Priority 3 — First response 30m, resolution 4h
- **Escalation:** Network Engineering if gateway/AP outage affects > 3 users

## Symptoms
- "No Internet, secured" or drops every few minutes
- VPN fails to connect, hangs at "Authenticating", or connects with no internal access

## Triage Checklist
1. **Run `diagnose-endpoint.ps1`** and attach the generated Markdown summary to the ticket.
2. **Isolate scope (1 user vs. site):** Ask if nearby users or the user's phone on the same SSID are affected.
3. **Check IP & gateway:**
   - APIPA address (`169.254.x.x`) → DHCP lease failure. Run `ipconfig /release && ipconfig /renew`.
   - Valid IP, gateway unreachable → forget/rejoin SSID, toggle airplane mode, update Wi-Fi driver.
4. **Check DNS vs. IP reachability:**
   - IP reachable (`Test-NetConnection 1.1.1.1 -Port 443`) but domain fails → follow `05-dns-browser-cache.md`.
5. **VPN checks:**
   - Verify system clock skew (`w32tm /query /status`) — MFA/SAML tokens fail if clock drifts > 5 min.
   - Verify MFA prompt wasn't missed on phone; sign out of VPN client and re-authenticate.
   - Split-tunnel/DNS conflict → check active adapters for stale virtual NICs.

## Resolution & Closure Notes (Template)
- **Root cause:** *(e.g. stale DHCP lease / clock skew / expired VPN profile)*
- **Action taken:** *(commands run + confirmed user can reach internal portal)*
- **Escalation artifact:** Attached `endpoint-report-*.md` and timestamped VPN error code.
