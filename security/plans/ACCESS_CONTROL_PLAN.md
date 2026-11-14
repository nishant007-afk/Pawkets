# Access Control Remediation & Prevention Plan

**Application**: Pawkets (Habit Pet)  
**Status**: Implemented & Verified  

---

## 1. Action Items
1. **Enforce Daily Ad Reward Capacities**:
   - Cap Food Treats at 3 rewards per 24-hour cycle.
   - Cap Streak Shields at 1 reward per 24-hour cycle (max capacity 5 shields total).
   - Display explicit "DAILY LIMIT (X/Y)" feedback to users when capped.
   - *Status*: Implemented in `RewardedAdDialog` and `StorageService`.
2. **Prevent Leaderboard XP Manipulation**:
   - Database RLS check constraints verify `weekly_xp >= 0` and `pet_level <= 100`.
   - Anti-cheat logic in `HabitsNotifier` caps daily progress at 15 habit completions.
   - *Status*: Verified.
