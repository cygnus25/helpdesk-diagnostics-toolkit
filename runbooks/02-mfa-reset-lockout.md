# SOP-02: MFA Reset & Account Lockout Triage

- **Category:** Identity & Access Management (IAM)
- **Target SLA:** Priority 2 (if locked out of work) — First response 15m
- **Escalation:** Security Operations (SOC) immediately if suspicious impossible travel or repeated unknown MFA pushes occur

## Security Verification Gate (Mandatory)
**Never reset MFA or issue a temporary access pass without identity verification.**
1. Verify caller identity via an **out-of-band approved method** (manager callback, HR directory photo/phone match, or in-person ID check).
2. Check recent sign-in logs for **unusual country, unknown device, or MFA-fatigue bursts**. If suspicious → **STOP, do not re-enable**, escalate to SOC as potential Account Takeover (ATO).

## Triage Checklist
1. **Account lockout:** Check AD / Entra ID sign-in logs for the source host triggering bad passwords (often a cached phone email app, mapped drive, or old RDP session).
2. **Lost / new phone (MFA reset):**
   - Confirm identity (above).
   - Revoke old sessions / sign out user from all active sessions.
   - Require re-registration on next sign-in (prefer phishing-resistant MFA / FIDO2 or Authenticator app number matching over SMS).
3. **Authenticator out of sync:** Check phone time is set to automatic network time.

## Resolution & Closure Notes (Template)
- **Identity verification method logged:** *(without storing secrets/codes!)*
- **Sign-in log check:** Clean / Escalated to SOC Ticket `#...`
- **Confirmed:** User signed in cleanly and re-registered MFA.
