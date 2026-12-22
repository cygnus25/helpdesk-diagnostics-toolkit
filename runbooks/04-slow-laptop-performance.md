# SOP-04: Slow Laptop & High Resource Usage

- **Category:** Endpoint Performance
- **Target SLA:** Priority 3
- **Escalation:** Asset / Hardware team if disk SMART health fails or battery swells

## Symptoms
- Boot takes > 2 minutes, UI freezes, fan runs constantly
- `diagnose-endpoint.ps1` flags **uptime >= 14 days**, **RAM >= 85%**, or **disk free < 15%**

## Triage Checklist
1. **Check uptime first:** Many "slow laptop" tickets come from multi-week uptime + pending Windows Updates. Save work and reboot cleanly.
2. **Review disk space (< 15% free slows SSDs & breaks updates):**
   - Clear Temp files, Downloads review (with user approval), and run Storage Sense / Disk Cleanup.
3. **Review Top Memory / CPU processes** from the diagnostic report:
   - Common culprits: runaway browser tabs/extensions, Teams cache, stalled update worker, duplicate sync clients.
4. **Trim startup impact:** Task Manager → Startup apps → disable non-essential auto-launchers.
5. **Check system file / update health** (elevated, only if crashing persists):
   - `sfc /scannow`
   - Review Critical/Error Event IDs (`6008`, `41`, disk `7`/`11`) for hardware failure signs.

## Resolution & Closure Notes (Template)
- **Before → After:** Uptime, free disk %, RAM % (from `diagnose-endpoint.ps1`)
- **Action taken:** *(reboot / freed GB / disabled startup apps / escalated hardware)*
