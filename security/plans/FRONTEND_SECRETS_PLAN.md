# Frontend Secrets Remediation & Hardening Plan

**Application**: Pawkets (Habit Pet)  
**Status**: Implemented & Verified  

---

## 1. Action Items
1. **Eliminate Plaintext Credential Caching**:
   - Store active user records and pending OTP states in secure memory during runtime.
   - Route all disk persistence strictly through `SecureStorageService` (EncryptedSharedPreferences with AES-256 GCM).
   - Automatically purge legacy `hp_users_db_cache_v1` and `hp_pending_otp_v1` keys from `SharedPreferences`.
   - *Status*: Implemented in `StorageService`.
2. **Enforce Hardware-Backed Keystore**:
   - Utilize `AndroidOptions(encryptedSharedPreferences: true)` on Android and Keychain accessibility attributes on iOS.
   - *Status*: Verified in `SecureStorageService`.
3. **Prevent Network Downgrade Attacks**:
   - Maintain `cleartextTrafficPermitted="false"` in `network_security_config.xml`.
   - *Status*: Verified.
