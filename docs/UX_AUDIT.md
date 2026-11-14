# Pawkets — UX & Architecture Audit (Phase 1)

Date: 2026-09-25
Scope: full codebase, docs, backend, Android config, tests.
Method: independent audits of presentation, domain/data, and backend/security, cross-checked against the source.

---

## 1. Current strengths (preserve)

1. **Color token discipline.** `GameTheme` is referenced ~540×; screens are near-pure token users. `account_details_screen.dart` builds private `_dark/_muted/_primary/_surface` helpers that make dark mode correct by construction.
2. **Circadian pet atmosphere.** Time-of-day glow + mood-driven breathing/blink/tilt (`pet_canvas.dart`) is the app's signature — alive without demanding interaction.
3. **Semantics on critical paths** (dashboard pet, XP bar, habit rows, filter pills). Rare for a game-flavored app.
4. **Non-destructive gestures.** Swipe toggles/actions but never deletes (`confirmDismiss` returns `false`).
5. **Loading/empty/error matrix.** Skeletons, contextual empty copy, real leaderboard retry.
6. **Haptics as choreography, user-gated.** `FeedbackService` + `HapticChoreography` centralized and toggleable.
7. **One-tap habit seeding.** Ritual starters, NLP chip, curated routines.
8. **Opt-in-only ads** with debug-safe IDs; interstitials implemented but never fired.
9. **Local auth hardening.** PBKDF2 100k + legacy upgrade, constant-time OTP, expiry, attempt caps, lockout, disposable-domain blocklist, 30-day session.
10. **Immutable model layer** with defensive round-tripping; `GameConstants` well documented.

## 2. UX problems

| # | Problem | Where |
|---|---|---|
| U1 | Onboarding is 3 full screens + mid-flow login push; ~2 min before first habit | `onboarding_flow.dart` |
| U2 | Onboarding promises "Zero ads, no punitive streaks" — both false | `onboarding_flow.dart:363`, `habits_provider.dart:42` |
| U3 | Up to **3 blocking dialogs** before the user sees a habit (milestone, adventure, make-up) | `dashboard_screen.dart:45-142` |
| U4 | Home filters Morning/Afternoon/Evening **always empty** — creation never sets `timeOfDay` | `create_habit_page.dart:325,755` → `habits_provider.dart:192` |
| U5 | Home list capped at 4 pending habits; rest behind "View All" | `dashboard_screen.dart:225` |
| U6 | Two ad/rewards affordances within 60 px | `dashboard_screen.dart:516,561` |
| U7 | Back gesture silently discards a 1200-line habit form (no `PopScope` anywhere) | `create_habit_page.dart` |
| U8 | Every XP/streak number silently renders in the **wrong font** (`JetBrains Mono` requested, `JetBrainsMono` declared) | `pubspec.yaml:83` vs 31 call sites |
| U9 | XP cap reached → habit still checks but grants 0 with **no notice** | `habits_provider.dart:144-147` |
| U10 | Untoggling costs treats/XP with no undo affordance | `habits_provider.dart:176-177` |
| U11 | Duplicate title "Today's Habits" on two tabs; Habits tab shows weekly/monthly under it | `habits_screen.dart:133`, `dashboard_screen.dart:589` |
| U12 | Settings is one long scroll of mixed concerns; dead-end "Streak Shields" tile | `profile_screen.dart`, `account_details_screen.dart:612` |
| U13 | Support/Contact page unreachable although privacy policy promises it | `contact_page.dart`, `privacy_policy_page.dart:91` |
| U14 | Notification copy is gamified/robotic ("Streak: 12 days!", "Time for: X") | `notification_service.dart:115,177` |
| U15 | 10 dead components (`habit_row`, `app_loader`, `status_bar`, `spring_button`, …) | lib/ui |
| U16 | Leaderboard uses a raw spinner though a skeleton exists; zero `Semantics` | `leaderboard_screen.dart:155` |
| U17 | `pref write inside build()` on every nav rebuild | `main_navigation_screen.dart:71` |

## 3. Architectural problems (block the desired UX)

| # | Problem | Impact |
|---|---|---|
| A1 | **Streak engine uses daily math for weekly/monthly habits** | weekly/monthly streaks can never exceed 1 |
| A2 | **Streak shields do nothing** — next completion resets to 1 anyway; and rollover drains 1 shield *per habit per launch* | headline feature is broken + punishing |
| A3 | **XP leak**: undo claw-back gated differently from grant gate; energy never reversed; double-XP asymmetry | leaderboard corruption, energy farming |
| A4 | **Sync POST-only against TEXT PKs, no upsert** → permanent 409 loop, queue never drains, data frozen at first write | sync fundamentally broken |
| A5 | **RLS `COALESCE(auth.uid(), id)` + anon-only client** → always-true policies; backups world-readable | critical security hole |
| A6 | Notifications scheduled in **UTC** (tz never initialized); no `POST_NOTIFICATIONS`; scheduled only at creation; action buttons are stubs | reminders don't fire correctly |
| A7 | **No guest → account data migration**; account deletion clears active email *before* wiping, so data survives; cloud restore runs *before* password check | data loss + data exposure |
| A8 | Side effects in provider `build()` (sync network calls, prefs writes) across 5 files | nondeterminism, constant network churn |
| A9 | Category vocabulary mismatch: parser/templates use `mindfulness/learning/productivity`, model uses `focus/mind/discipline` | habits land in wrong bucket |
| A10 | Rollover runs once per process; no lifecycle/midnight handling | long sessions never roll over |
| A11 | DNS-probe connectivity on main isolate before every request + 5 min timer | jank, battery, false positives |
| A12 | Tests cover none of: rollover, shields, cap/undo, sync, export/import, OTP limits | regressions ship silently |

## 4. Technical debt — resolved 2026-09-25

- ~~180+ hardcoded `fontFamily:` strings~~ → all 176 now use `GameTextStyles` family consts (`displayFamily`/`bodyFamily`/`monoFamily`); guarded by a discipline test.
- ~~No motion tokens~~ → `GameMotion` aliases the recurring durations (80/150/200/300/500 ms) and every common curve (`standard`, `exit`, `overshoot`, `emphasized`). Deliberate one-off durations (timers, network, big reveals) stay literal on purpose.
- ~~Radius soup~~ → `GameRadius` scale (`sm 8` / `md 10` / `lg 12` / `xl 16` / `xxl 24` / `pill 9999`) covers 141 of 179 sites; hairline and specialty radii (2–6, 14, 15…) remain literal intentionally.
- ~~Unbounded `completedDates` growth~~ → 730-day retention applied in the rollover pass; trims never cut into the active streak run (`Habit.withOldDatesTrimmed`), and `bestStreak` is stored, not re-derived.
- ~~Date-scoped keys never garbage-collected~~ → `StorageService.pruneDateScopedKeys()` runs once per rollover day (keeps 7 days of ad-limit and recovery-banner markers).
- ~~Duplicate `reload()` fan-out ×6 in auth~~ → single `_reloadProvidersFromStorage()` helper. ~~Duplicate password validators~~ → dead `SecurityUtils.validatePassword` removed; `AuthNotifier.validatePasswordComplexity` is the one live validator.
- ~~Docs drift~~ → README now says PBKDF2 (100k), queued-push + restore (not "bidirectional sync"); synthesis diagram no longer says SQLite.

Accepted (not worth the churn): full JSON re-encode of habit blobs on toggle — payload is small (≤20 habits) and prefs writes are async-batched.

## 5. Rebuild decision table (Section 45)

| Area | Decision | Rationale |
|---|---|---|
| Navigation | **Refactor** | Tab shell is fine; fix pref-write-in-build, add back guards, remove dead surfaces |
| Design system | **Refactor** | Colors good; add type/radius/motion tokens, fix mono family, kill hardcoded fonts |
| Onboarding | **Rebuild** | 3 screens → 1–2; honest copy; defer account creation |
| Home | **Rebuild** | Time-of-day sections, no modal pile-up, one rewards affordance, complete-all-day list |
| Habit system | **Refactor** model / **Rebuild** engine | Model is solid; streak/rollover/shield/XP engine is wrong |
| Pet | **Refactor** | Fix happiness floor, energy reversal, dead APIs, claim gating |
| XP | **Refactor** | Fix grant/undo symmetry, cap feedback, double-XP accounting |
| Streaks | **Rebuild** | A1/A2/A3/A10 |
| Notifications | **Rebuild** | tz, permissions, reschedule policy, real actions, calm copy |
| Local storage | **Refactor** | Guest migration, delete ordering, key GC, defaults consistency |
| Sync | **Replace** | Upsert, real connectivity, no build side-effects, honest weekly XP |
| Authentication | **Refactor** | Restore-after-auth, OTP limits everywhere, single session abstraction |
| Backend | **Rebuild** | RLS that actually scopes, upsert support, weekly reset, missing tables |
| Settings | **Rebuild** | Group by user need; remove dead tiles |
| Export/import | **Refactor** | Import must restore profile block; sanitize pasted JSON |
| Testing | **Rebuild** | Cover engine, sync, auth lifecycle, export/import |

## 6. Features removed or reduced

- **Dead code**: `spring_button`/`SpringPresets`, `habit_row`, `status_bar`, `app_loader`, `screen_preview_mockup`, `pawkets_app_bar`, `pawkets_chip`, `ad_banner_widget` + interstitial path, `homeHabitsProvider`, `remoteConfigProvider` enforcement, `addPetXp`/`deductPetXp`, unused notification APIs.
- **Adventures**: kept but de-emphasized (no more blocking discovery dialog on open; discovery surfaces when user visits the pet).
- **Leaderboard**: retained but moved out of the primary daily loop — competition must never compete with "what do I need to do today".
- **Make-up / shield popups**: converted from modal interruptions into inline, calm recovery messaging.

## 7. North-star checks used for every decision

> "I opened Pawkets to take care of my habits, and I feel a little better after using it."

- Does this screen answer *one* obvious question?
- Does this mechanic add pressure or remove it?
- Is the user ever punished, shamed, or interrupted for being human?
- Can the app be used fully offline without a scary error?
- Would removing this feature make the app better? If yes, remove it.

---

## 8. Completion status (2026-09-26)

| Track | Status | Notes |
|---|---|---|
| U1–U17 | Done | Onboarding rebuild, honest copy, home rebuild (recovery banner, no modal pile-up, full-day list), time-of-day picker, `PopScope` back guard, mono font fix, XP-cap/undo feedback, settings restructure, contact tile, calm notification copy, dead components removed, leaderboard skeleton + Semantics, pref-write-in-build fix |
| A1–A12 | Done | Streak/shield/XP engines, sync replace, RLS/ownership migration, notification digest rebuild, guest migration + delete ordering, category vocab, connectivity, rollover on resume, test coverage |
| OTP cadence | Done | 5/hour cap on all three flows + 60s interval on registration; duplicate check reports before the cadence message; `resetOtpCadence()` keeps tests isolated |
| Export/import | Done | `BackupCodec` parse-then-apply restores profile, pet and habits; oversize / garbage / corrupt backups rejected without partial writes |
| Section 4 debt (D track) | Done | Design tokens (`GameTextStyles` families, `GameRadius`, `GameMotion`), completedDates retention, date-key GC, auth dedupe, docs drift — one-off durations/hairline radii intentionally literal |
| Final audit round | Done | Sync offline-safety + leaderboard-fallback tests, design-token discipline tests, storage-hygiene tests, service tests (adventure, widget sync, telemetry), toggle-feedback UX tests (undo/redo, cap notice, milestone dedup), component tests (habit card, particles, discovery/evolution dialogs, quick-action sheet); fixed disposed-`ref` crash in quick-action sheet UNDO snackbars; removed unused `flutter_animate`; `dart format` enforced |
| RLS migration deploy | Pending | `supabase/migrations/20260925_security_rls.sql` still needs running against the live project |

Verified: `flutter analyze` clean, `flutter test` 97/97 passing, `dart format` clean, line coverage 51% (5101/10014) with no file of ≥20 lines at 0%.
