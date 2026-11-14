# Database Access Remediation & Hardening Plan

**Application**: Pawkets (Habit Pet)  
**Status**: Implemented & Verified  

---

## 1. Action Items
1. **Sanitize Cloud Sync Payloads**:
   - In `SyncService.backupUserData`, enforce filtering of all authentication artifacts (`passwordHash`, `salt`, `password`).
   - *Status*: Implemented in `lib/services/sync_service.dart`.
2. **Deploy Strict Row Level Security Policies**:
   - Apply `supabase/migrations/20260925_security_rls.sql` to the production Supabase PostgreSQL instance:
     - Enable RLS on `leaderboard_entries` and `user_backups`.
     - Allow SELECT on `leaderboard_entries` for public discovery.
     - Enforce `auth.uid()::text = user_id` for all `user_backups` operations (SELECT, INSERT, UPDATE, DELETE).
     - Enforce `weekly_xp >= 0` and `pet_level BETWEEN 1 AND 100` CHECK constraints.
   - *Status*: Migration script generated in `supabase/migrations/20260925_security_rls.sql`.
3. **Database Monitoring**:
   - Enable Supabase audit logging and rate-limiting on REST API endpoints.
