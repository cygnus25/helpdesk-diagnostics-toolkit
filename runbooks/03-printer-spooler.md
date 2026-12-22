# SOP-03: Printer & Print Spooler Troubleshooting

- **Category:** End-User Hardware / Peripherals
- **Target SLA:** Priority 3 (single user) / Priority 2 (shared office queue outage)
- **Escalation:** Facilities / Printer vendor for hardware jams or toner/fuser faults

## Symptoms
- Jobs stuck in "Printing" or "Error — Sent to printer"
- Printer shows Offline despite power/network LED on
- `diagnose-endpoint.ps1` flags `Spooler` service as `Stopped`

## Triage Checklist
1. **Check physical status & queue scope:** Confirm paper/toner/tray errors and whether other users can print.
2. **Check Print Spooler service (elevated PowerShell):**
   ```powershell
   Get-Service Spooler
   Restart-Service Spooler
   ```
3. **Clear stuck spool jobs** (only if queue stays jammed):
   ```powershell
   Stop-Service Spooler -Force
   Remove-Item "$env:SystemRoot\System32\spool\PRINTERS\*" -Force
   Start-Service Spooler
   ```
4. **Verify network printer reachability:** `Test-NetConnection <printer-ip> -Port 9100`.
5. **Driver / WSD mismatch:** Prefer a standard TCP/IP port over WSD; reinstall the vendor universal driver if corrupted after a Windows update.

## Resolution & Closure Notes (Template)
- **Queue / printer:** `<name / IP>`
- **Action taken:** Restarted Spooler / cleared stuck job / remapped TCP/IP port
- **Verification:** Test page printed and confirmed by user.
