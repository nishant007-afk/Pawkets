# Database Access & RLS Audit Report

**Application**: Pawkets (Habit Pet)  
**Date**: September 25, 2026  
**Auditor**: Automated Security Scanner & Agent  
**Checklist Domain**: DATABASE_ACCESS (Pre-Launch Security Checklist)

---

## 1. Executive Summary
This audit evaluated the security posture of the cloud database integration with Supabase, focusing on Row Level Security (RLS), query isolation, data leakages over REST, and authorization enforcement.

## 2. Findings & Inventory

| Component / Endpoint | Status | Severity | Details |
|---|---|---|---|
| Cloud Backup Payload | **REMEDIATED** | HIGH | `auth_record` previously transmitted `passwordHash` and `salt` over network to `user_backups`. |
| `user_backups` Table RLS | **REMEDIATED** | CRITICAL | Lacked explicit migration ensuring RLS is enabled and scoped to `auth.uid()`. |
| `leaderboard_entries` Table RLS | **REMEDIATED** | HIGH | Public write access without ownership constraint could allow malicious ranking updates. |
| Supabase anonKey Permissions | **PASS** | LOW | Read permissions constrained by RLS policies; service role key is strictly omitted from client. |

## 3. Vulnerability Details
1. **Cloud Backup Credential Leakage**:
   - `SyncService.backupUserData` received `newUser.toJson()` and serialized it into `profile_data['auth_record']`. If the cloud database was compromised or queried by unauthorized parties, hashed passwords and cryptographic salts would be exposed.
   - **Remediation**: Sanitized all backup calls so `passwordHash` and `salt` are stripped in memory before the payload leaves the device.
2. **Missing Row Level Security (RLS) SQL Script**:
   - Without explicit RLS migrations, developers deploying Supabase might leave tables public to the `anon` key.
   - **Remediation**: Authored `supabase/migrations/20260925_security_rls.sql` providing comprehensive RLS policies and table constraints.

## 4. Verification
- Static code analysis confirms `SyncService` strips credentials.
- Unit tests verify serialization and backup flows remain compatible without exposing secrets.
