# Pawkets: App Store Review Notes & Tester Mission Guide

This document is formatted specifically according to the store submission and user testing directives in *The Beginner's Field Guide: Build Your First Mobile App*.

---

## Part 1: App Store & Google Play Reviewer Notes

When submitting **Pawkets** to the Apple App Store Review or Google Play Console internal track, paste the following note into the **App Review Information** or **Testing Instructions** field:

```text
App Name: Pawkets
Version: 1.2.0 (Build 24)
Category: Productivity / Health & Habits

Overview:
Pawkets is a habit tracker where users maintain real-world habits to care for and evolve an interactive pocket pet companion.

Demo / Test Account Access:
The app supports instant guest mode with zero signup friction. Tap "Continue as Guest" on the launch screen to immediately enter the app with pre-populated sample habit data.

To test authenticated account sync:
- Test Email: reviewer-demo@pawkets.app
- Test Password: TestPassword123!

In-App Purchases (StoreKit / Google Play Billing):
- Pro features can be previewed by navigating to Profile -> Upgrade to Pro.
- A "Restore Purchases" button is present in the header of the Pro upgrade screen.
- Terms of Use and Privacy Policy links are present on both the Pro upgrade screen and the Profile settings page.

Permissions:
- Notifications: The app uses a soft pre-permission dialogue explaining why reminders are needed before the system permission dialogue appears. Toggling notifications is available under Profile -> Daily Reminders.
```

---

## Part 2: First-Cohort Tester Mission Script

When sending the APK or TestFlight build to your initial group of 5 to 10 testers, avoid asking open-ended questions like *"What do you think?"*. Instead, provide this structured 3-part mission:

### Mission 1: The First 3 Minutes (Onboarding & First Habit)
- **Goal**: Measure friction and comprehension.
- **Task**: Launch Pawkets, complete the tutorial overview, and create one real habit that you want to complete today.
- **Feedback Question**: "Was it clear what happened when your habit was saved? Did anything feel confusing or cluttered?"

### Mission 2: Quest Completion & Pet Interaction
- **Goal**: Test core gamification feedback loop.
- **Task**: Tap the checkbox on your habit to complete it. Then tap the companion pet in the Home arena. Tap "Feed" using the XP treats you just earned.
- **Feedback Question**: "Did the checkmark animation feel responsive? Did the pet animation feel natural?"

### Mission 3: Theme Switch & Visual Polish
- **Goal**: Verify visual readability across modes.
- **Task**: Go to Profile, switch the theme between Light and Dark mode, and scroll through the Quests and Leaderboard tabs.
- **Feedback Question**: "Were all text labels easy to read in both themes? Did you see any cramped cards, strange colors, or overflowing text?"
