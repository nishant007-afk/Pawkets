# Rate Limiting & Abuse Prevention Plan

**Application**: Pawkets (Habit Pet)  
**Status**: Implemented & Verified  

---

## 1. Action Items
1. **Multi-Tier Rate Limiting Architecture**:
   - **Tier 1 (Client & Device)**:
     - 5 OTP requests per hour per email.
     - 5 OTP failed attempts before code invalidation.
     - Progressive login attempt lockout stored in encrypted storage.
   - **Tier 2 (Game Mechanics)**:
     - 15 maximum habit completions scored per day.
     - 1 double XP ad reward per day.
     - 3 food treat ad rewards per day.
     - 1 streak shield ad reward per day (max 5 capacity).
   - **Tier 3 (Cloud Database)**:
     - Check constraints enforcing `weekly_xp >= 0` and `pet_level <= 100`.
   - *Status*: Implemented across all layers.
