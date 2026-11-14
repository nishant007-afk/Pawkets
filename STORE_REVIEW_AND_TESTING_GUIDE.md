# Pawkets: App Store Review Notes & Tester Mission Guide

This document is formatted specifically according to the store submission and user testing directives in *The Beginner's Field Guide: Build Your First Mobile App*.

---

## Part 1: App Store & Google Play Reviewer Notes

When submitting **Pawkets** to Apple App Store Review or Google Play Console internal testing tracks, provide the following information:

```text
App Name: Pawkets
Version: 1.2.0 (Build 24)
Category: Productivity / Health & Habits

Overview:
Pawkets is a gamified habit tracker where users maintain real-world daily habits to care for and evolve an interactive pocket companion.

Demo / Test Account Access:
The app supports instant guest mode with zero signup friction. Tap "Continue as Guest" on the launch screen to immediately enter the app. New accounts start with an empty quest list and a Level 1 companion.

Provide reviewer credentials privately in Play Console / App Store Connect (never commit passwords to source).

Monetization & Ads:
- Pawkets contains NO paywalls, in-app purchases, or subscription fees. All features, habits, and companions are 100% free.
- AdMob banner ads appear in a non-intrusive 320x50 container below the fold.
- Rewarded video ads are player-opt-in inside the Reward Vault (Profile / Home header), awarding a 2X XP boost (10 mins), companion food treats (+60 XP), and streak protection shields.
- Official Google AdMob test IDs are configured automatically in debug builds to prevent policy violations.

Permissions:
- Notifications: The app uses a soft in-app pre-permission dialog explaining reminders under Profile -> Daily Reminders. No OS-level notification permission is requested in this build.
- Local Storage: Uses sandboxed SharedPreferences for offline-first resilience.
```

---

## Part 2: Comprehensive QA Testing Checklist

### 1. Authentication & Security
- **Guest Access**: Tap "Continue as Guest" -> enters Dashboard immediately without blocking dialogs.
- **Registration with Brevo OTP**:
  - Enter name, email, and compliant password (8+ chars, uppercase, lowercase, special character).
  - Submit -> 6-digit OTP dispatched via Brevo transactional API.
  - Enter 6 digits in `OtpDigitInput` -> account confirmed and initial Level 1 companion provisioned.
- **Password Change**: Request OTP in Account Details -> verify code -> update password hash in database.
- **Account Deletion**: Request deletion OTP -> verify code -> all user data purged from device and cloud.

### 2. Habit Lifecycle & Streak Engine
- **Daily Habits**: Check off today -> streak increments by 1. Check off again -> untoggles cleanly and adjusts XP.
- **Weekly & Monthly Habits**: Complete within current week/month cycle -> remains marked done without streak corruption or draining shields on midnight rollover.
- **Anti-Cheat Cap**: Check off more than 15 habits in a calendar day -> excess completions award 0 XP to prevent leaderboard farming.
- **Streak Shield Protection**: Simulate missing a day -> active streak shield absorbs streak loss and protects streak count.

### 3. Companion Sanctuary & Evolution
- **11 Species Selector**: Select Red Panda, Forest Fox, Snow Leopard, Storm Eagle, Crystal Golem, Ember Wolf, Phantom Cat, Tide Serpent, Iron Bear, Void Drake, or Cyber Lynx in Sanctuary.
- **Affection Double-Tap**: Double-tap companion on Dashboard -> joyful scale bounce with floating affection hearts and +5% happiness.
- **Feeding & Evolution**: Complete quests to earn treat-bank XP, then feed treats -> XP bar fills -> Level Up modal triggers with burst particles and evolutionary stage progression (Egg -> Hatchling -> Baby -> Adult -> Ascended).

### 4. Reward Vault
- **2X Daily XP Boost**: Tap Watch in Reward Vault -> activates 10-minute double XP countdown timer.
- **Treat Refill**: Tap Watch -> adds +60 food treat XP to feed bag.
- **Streak Shield**: Tap Watch -> adds +1 shield (capped at 5).

### 5. Cloud Vault Sync & Data Portability
- **Cloud Backup**: Tap Cloud Vault Backup -> syncs profile, companion, and quests to Supabase.
- **Cloud Restore**: Tap Cloud Vault Restore -> pulls down remote backup and reloads Riverpod state.
- **JSON Export / Import**: Tap Export Data -> copy full JSON payload to clipboard. Tap Import Data -> paste valid JSON -> re-establishes entire account state.

---

## Part 3: First-Cohort Tester Mission Script

### Service configuration

Brevo credentials stay on the server-side transactional-email gateway. The app
sends OTP and support payloads only to the HTTPS gateway configured through
`TRANSACTIONAL_EMAIL_URL`; never ship a Brevo API key in an APK, IPA, or Dart
define. Supabase requests use the configured public anon key as a bearer token
and still require correct Row Level Security policies.

When sharing APK or TestFlight builds with external testers, assign these 3 targeted missions:

### Mission 1: The First 3 Minutes (Onboarding & First Quest)
- **Objective**: Measure onboarding clarity and quest creation speed.
- **Action**: Launch Pawkets, complete or skip the tutorial, and tap the + button to create a real habit for today.
- **Feedback Question**: "Was the quest difficulty and category auto-detection intuitive? Did saving the quest feel instantaneous?"

### Mission 2: Quest Completion & Companion Feeding
- **Objective**: Validate the core game-loop satisfaction and haptics.
- **Action**: Mark your quest as done, return to the Home arena, and feed your companion treats to level it up. Double tap the pet to show affection.
- **Feedback Question**: "Did the checkmark and level-up feedback feel rewarding? Did the companion vector animation feel fluid?"

### Mission 3: Theme Switch & Cloud Vault Backup
- **Objective**: Verify dual-theme visual polish and offline-to-online data resilience.
- **Action**: Open Profile, toggle between Light and Dark mode, tap Cloud Vault Backup, and inspect the Leaderboard standings.
- **Feedback Question**: "Were all text elements readable across both themes? Did you observe any visual glitches, emojis, or clipped cards?"
