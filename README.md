# Pawkets

Pawkets is a habit tracker with a little pet that grows as habits are completed. Completing habits earns XP to feed and level up the pet, with streaks to protect.

## What's in the app

- **Habits**: daily, weekly, and monthly habits with categories, XP rewards, reminders, and archive support.
- **Calendar view**: pick a day in the habits calendar to see what was completed on that date. The selected day moves to today when the day changes.
- **Streaks**: per-habit streak tracking, streak shields, milestone celebrations, and a streak playbook sheet.
- **Pet companion**: 11 species, 5 evolution stages, feeding, adventures, and a procedural pet canvas.
- **Home widget**: Android widget shows pet level, streak, daily progress, and how many habits are left in the current time window.
- **Offline-first storage**: local storage with cloud backup/sync support.
- **Auth and account**: email/password, Google sign-in, OTP verification, profile/settings.

## Tech

- Flutter / Dart (`sdk: ^3.13.2`)
- Riverpod for state management
- `shared_preferences` + secure storage for local data
- Firebase messaging/core
- Local notifications
- Supabase config/migrations for backend features
- Google Mobile Ads (rewarded ads)
- Home Widget for Android widget

## Project layout

```text
lib/
  core/        constants, theme, haptics, security
  data/        habit templates
  models/      habit, pet, profile, auth, leaderboard
  providers/   app/auth/habits/pet/profile state
  services/    storage, sync, notifications, widget, ads, etc.
  ui/
    dialogs/
    screens/
    widgets/
android/       Android app + home widget
ios/           iOS app
supabase/      SQL migrations
test/          tests
```

## Running locally

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Build APK

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

## Notes

- The release build currently uses the debug signing config in `android/app/build.gradle.kts`.
- Some features depend on Firebase/Supabase/AdMob/Brevo configuration files and credentials.
