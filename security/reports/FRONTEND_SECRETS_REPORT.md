# Frontend Secrets & Client-Side Storage Audit Report

**Application**: Pawkets (Habit Pet)  
**Date**: September 25, 2026  
**Auditor**: Automated Security Scanner & Agent  
**Checklist Domain**: FRONTEND_SECRETS (Pre-Launch Security Checklist)

---

## 1. Executive Summary
This audit evaluated the security of data at rest on mobile client devices, the exposure of API secrets in compiled client artifacts, network transport configurations, and OS-level backup protection.

## 2. Findings & Inventory

| Inspection Area | Status | Severity | Details |
|---|---|---|---|
| Plaintext Credential Storage | **REMEDIATED** | CRITICAL | `StorageService` previously mirrored `usersDb` (hashes & salts) and `pendingOtp` to unencrypted SharedPreferences. |
| Android Keystore Integration | **PASS** | HIGH | `SecureStorageService` utilizes hardware-backed `EncryptedSharedPreferences`. |
| Android OS Backup | **PASS** | HIGH | `android:allowBackup="false"` configured; `data_extraction_rules.xml` excludes auth files. |
| Cleartext HTTP Traffic | **PASS** | HIGH | `network_security_config.xml` blocks all unencrypted cleartext HTTP (`cleartextTrafficPermitted="false"`). |
| Hardcoded Provider Secrets | **PASS** | HIGH | Zero transactional email API keys or database master keys embedded in binaries. |
| R8 Shrinking & ProGuard | **PASS** | MEDIUM | `proguard-rules.pro` keeps necessary reflection targets while stripping unused symbols. |

## 3. Vulnerability Details & Remediation
- **Critical Finding: Plaintext SharedPreferences Credential Caching**:
  - `StorageService` cached the user database JSON (`hp_users_db_cache_v1`) and active OTP codes (`hp_pending_otp_v1`) into standard Android `SharedPreferences`.
  - On rooted devices, ADB backups, or local inspection, an attacker could extract password hashes, salts, and active OTP PINs.
  - **Remediation**:
    1. Redesigned `StorageService` to maintain credentials in memory during execution.
    2. Persist credentials exclusively via `SecureStorageService` (Android KeyStore / iOS Keychain).
    3. Added proactive migration logic that permanently deletes legacy `hp_users_db_cache_v1` and `hp_pending_otp_v1` from `SharedPreferences`.

## 4. Verification
- Code review confirms no credentials are saved to `_prefs.setString()`.
- Tests pass with in-memory caching backed by encrypted storage.
