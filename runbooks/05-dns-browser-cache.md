# SOP-05: DNS Resolution & Browser Cache Troubleshooting

- **Category:** Network / Applications
- **Target SLA:** Priority 3
- **Escalation:** Network/Cloud team if internal DNS records or TLS certs are expired/misconfigured

## Symptoms
- Specific internal/external sites fail with `DNS_PROBE_FINISHED_NXDOMAIN`, `ERR_NAME_NOT_RESOLVED`, or sudden redirect loops
- Ping to IP works, but hostname fails
- `diagnose-endpoint.ps1` flags DNS check failure

## Triage Checklist
1. **Verify if DNS fails globally or for one hostname:**
   ```powershell
   Resolve-DnsName internal.example.com
   Resolve-DnsName www.microsoft.com -Server 1.1.1.1
   ```
   - Public resolver works, default DNS fails → DHCP/VPN DNS server issue.
2. **Flush local DNS cache:**
   ```powershell
   ipconfig /flushdns
   ```
3. **Test clean browser session:** Try an Incognito/InPrivate window (isolates corrupt cookies, HSTS cache, or broken browser extensions).
4. **Check system proxy & hosts file:** Verify no leftover proxy setting or stale manual override in `C:\Windows\System32\drivers\etc\hosts`.
5. **If TLS/certificate warning appears:** Do **not** tell the user to click through; capture the cert issuer/expiry date and escalate to Security/Infra.

## Resolution & Closure Notes (Template)
- **Affected domain:** `<hostname>`
- **Action taken:** Flushed DNS / cleared site cookies / confirmed cert valid
- **Confirmed:** User loaded target site cleanly in normal browser session.
