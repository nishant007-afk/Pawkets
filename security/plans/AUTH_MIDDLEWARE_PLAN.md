# Authentication Middleware Remediation & Hardening Plan

**Application**: Pawkets (Habit Pet)  
**Status**: Implemented & Verified  

---

## 1. Action Items
1. **Implement Constant-Time OTP Verification**:
   - Utilize `SecurityUtils.constantTimeEquals(inputHash, correctCodeHash)` across:
     - `verifyOtpAndCompleteSignUp`
     - `verifyOtpAndChangePassword`
     - `verifyOtpAndDeleteAccount`
   - *Status*: Implemented in `lib/providers/auth_provider.dart`.
2. **Persistent Lockout Backing**:
   - Ensure `SecureStorageService` persists failed login attempts and lockout timestamps via encrypted storage (`AndroidKeyStore` / `iOS Keychain`).
   - *Status*: Verified.
3. **Session Invalidation**:
   - Clear session keys on sign-out and account deletion (`storage.saveActiveSessionUserEmail(null)`, `storage.saveSessionLastActive(null)`).
   - *Status*: Verified.
