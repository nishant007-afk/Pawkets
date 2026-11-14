# Input Validation Remediation & Hardening Plan

**Application**: Pawkets (Habit Pet)  
**Status**: Implemented & Verified  

---

## 1. Action Items
1. **Centralized Sanitizer Helper**:
   - Provide `SecurityUtils.sanitizeText(String?, {int maxLength})` across the application.
   - Strip all null bytes (`\x00`) and ASCII control codes (`\x00-\x1F\x7F`).
   - Clamp string length to configured maximums.
   - *Status*: Implemented in `lib/core/security/security_utils.dart`.
2. **Apply Across All Form Controllers**:
   - `CreateHabitPage._submit`: habit title capped at 80 characters.
   - `HabitQuickActionSheet._save`: title capped at 80, notes capped at 300 characters.
   - `ContactPage._sendMessage`: message capped at 1,000 characters, validated with `SecurityUtils.isValidEmail`.
   - *Status*: Implemented and verified.
