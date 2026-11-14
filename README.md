# Pawkets

Pawkets is an intentional, gamified habit-tracking companion application built with Flutter. It pairs daily personal consistency with living, evolving pocket companions that grow, discover, and react to your discipline.

Synthesizing the clean, component-first curation of **CollectUI** with the effortless natural-language intelligence of **Uizard**, Pawkets brings an intuitive routine builder and curated inspiration gallery to a warm, distraction-free **Living Paper** aesthetic.

---

## Key Highlights & Innovations

### 1. Uizard-Inspired Habit Autodesigner
- **Natural Language Parsing:** Type freeform phrases like *"Drink 2L water every day at 8am"* or *"Deep focus on weekdays"*; the on-device parsing engine (`HabitParser`) instantly extracts title, category, frequency, scheduled time, and XP tier.
- **Instant Preview & One-Tap Creation:** Interactive real-time badges confirm detected attributes with zero tedious form-filling.
- **Intelligent Routine Bundling:** Asks for broader goals (e.g., *"improve sleep"*) and surfaces matching multi-habit stacks ready to adopt.

### 2. CollectUI-Inspired Curated Ritual Gallery
- **Categorized Inspiration Feeds:** Explore scientifically backed routines and individual rituals divided by domain:
  - 🌅 **Morning Momentum** (Atomic Morning, Hydration Kickstart, Morning Movement)
  - ⚡ **Deep Focus & Craft** (Deep Focus Protocol, Phone-Free Sprint, Daily Reading)
  - 🌙 **Evening Sanctuary** (Sleep Haven, Mindful Reflection, Screen Curfew)
  - 🌿 **Vitality & Health** (Posture Reset, Energy Boost, Daily Steps)
- **Modular Component Cards:** Clean, tactile cards with high-contrast typography, clear XP metrics, and direct adoption flows.

### 3. Interactive Companion Sanctuary
- **11 Unique Species:** Red Panda, Forest Fox, Snow Leopard, Storm Eagle, Crystal Golem, Ember Wolf, Phantom Cat, Tide Serpent, Iron Bear, Void Drake, Cyber Lynx.
- **5 Evolutionary Stages:** Egg (Lv 1–2), Hatchling (Lv 3–6), Baby (Lv 7–14), Adult (Lv 15–24), Ascended (Lv 25+).
- **Custom Procedural Vector Canvas:** Rendered dynamically on a Flutter `CustomPainter` canvas with organic breathing cycles, natural blinking, eye tracking, and haptic affection responses.
- **Empathetic Growth Loop:** Habit completions feed the companion and restore vitality; companion energy powers 6-hour wilderness adventures that return with lore discoveries and treat drops.

### 4. Flexible Habit Tracking & Streak Engine
- **Lifecycle Frequencies:** Daily, Weekly, and Monthly schedules with automatic midnight rollover.
- **Streak Shield Protection:** Empathetic protection shields safeguard active streaks when unexpected life events occur.
- **Anti-Cheat Verification:** Daily completion caps prevent artificial leaderboard inflation while maintaining honest tracking.
- **Milestone Celebrations:** Milestone moments at 3, 7, 14, 30, and 100 days.

### 5. Offline-First Cloud Vault & Security
- **100% Offline-First:** Operates seamlessly without an internet connection using local storage with per-user key isolation.
- **Supabase Cloud Vault:** Offline-first cloud backup with queued background push and one-tap restore across devices.
- **Data Sovereignty:** Full JSON export and import options so users own their data completely.
- **Hardened Authentication:** Google Sign-In, Brevo-backed transactional 6-digit email OTPs, and salted PBKDF2 password hashing (100k iterations).

---

## Design System: "Living Paper"

Pawkets explicitly rejects generic SaaS tropes, dark purple/indigo gradients, emojis-as-icons, and glassmorphism. It uses the tactile, editorial **Dusk Meadow** palette:

| Token | Hex | Role |
|---|---|---|
| `canvas` | `#FAF7F2` | Warm parchment background |
| `surface` | `#FFFFFF` | Card surface |
| `surface-raised` | `#F5F0E8` | Subtle elevation through tint layering |
| `ink` | `#1A1612` | High-contrast near-black primary text |
| `ink-muted` | `#7A6E62` | Secondary text |
| `sprout` | `#4A7C59` | Primary action color (growth, life) |
| `ember` | `#C45D3E` | Urgency, missed habits, warnings |
| `sun` | `#D4A843` | Rewards, gold, milestones |

### Typography Pairing
- **Display:** *Fraunces* (Soft serif variable font with optical size axis)
- **Body:** *DM Sans* (Warm geometric sans)
- **Metrics & Numbers:** *JetBrains Mono* (Fixed-width for precision)

---

## Documentation

- **[Product Requirements Document (PRD.md)](PRD.md):** Complete specifications, user personas, functional requirements, and roadmap.
- **[Design Direction (DESIGN.md)](DESIGN.md):** Complete visual design tokens, component rules, and anti-slop guidelines.
- **[CollectUI & Uizard Synthesis (docs/collectui-uizard-synthesis.md)](docs/collectui-uizard-synthesis.md):** Architectural breakdown of curated galleries and autodesign flows.
- **[Store Review & Testing Guide](STORE_REVIEW_AND_TESTING_GUIDE.md):** Play Store / App Store reviewer credentials and test accounts.

---

## Project Structure

```text
lib/
├── core/
│   ├── constants/
│   │   ├── brevo_config.dart          # Transactional email configuration
│   │   ├── game_constants.dart        # Game balance, species, rank tiers, XP curves
│   │   └── supabase_config.dart       # Supabase URL and public API credentials
│   ├── haptics/                       # Tactile vibration choreography
│   ├── physics/                       # Custom spring animation presets
│   └── theme/
│       └── game_theme.dart            # Dusk Meadow palette, typography, button styles
├── data/
│   └── habit_templates.dart           # Curated habit bundles (CollectUI inspiration)
├── models/
│   ├── auth_user.dart                 # Authenticated user model
│   ├── habit.dart                     # Habit model, streak math, frequency rules
│   ├── leaderboard_entry.dart         # Global leaderboard rank entry
│   ├── pet.dart                       # Companion entity, stages, evolution states
│   └── user_profile.dart              # User profile, streak shields, XP boosts
├── providers/
│   ├── app_providers.dart             # Riverpod providers for categories and theme
│   ├── auth_provider.dart             # Authentication state & Brevo OTP verification
│   ├── habits_provider.dart           # Habit state, completions, streaks, and archiving
│   ├── pet_provider.dart              # Companion state, feeding, and evolution
│   └── profile_provider.dart          # User profile state & settings
├── services/
│   ├── adventure_service.dart         # Companion 6-hour exploration & reward logic
│   ├── ad_service.dart                # AdMob banner and rewarded ad management
│   ├── email_service.dart             # Brevo transactional email dispatcher
│   ├── feedback_service.dart          # Haptic tap patterns and clean synthesized audio
│   ├── habit_parser.dart              # Natural-language habit autodesigner (Uizard inspiration)
│   ├── notification_service.dart      # Local notification scheduler for daily habits
│   ├── remote_config_service.dart     # Supabase remote feature flags
│   ├── storage_service.dart           # Offline persistence with user-scoped storage keys
│   ├── sync_service.dart              # Supabase PostgREST sync and Cloud Vault backups
│   └── widget_service.dart            # Home screen companion widget integration
└── ui/
    ├── dialogs/                       # Adventure, milestone, and make-up dialogs
    ├── screens/
    │   ├── account_details_screen.dart # Profile editing, password change, deletion
    │   ├── auth_page.dart              # Login, register, Brevo OTP entry, Google Sign-In
    │   ├── contact_page.dart           # In-app support ticket dispatcher
    │   ├── create_habit_page.dart      # Autodesigner & curated habit creation
    │   ├── dashboard_screen.dart       # Sanctuary arena, companion canvas, daily feed
    │   ├── habits_screen.dart          # Habit library, category filters, search
    │   ├── leaderboard_screen.dart     # Live global standings and league badges
    │   ├── main_navigation_screen.dart # Bottom navigation bar container
    │   ├── onboarding_flow.dart        # 3-step introductory walkthrough & egg hatch
    │   ├── pet_garden_screen.dart      # Companion selector across all 11 species
    │   └── profile_screen.dart         # Settings, Cloud Vault, data export/import
    └── widgets/
        ├── habit_card.dart             # Tactile habit card with spring physics
        ├── habit_row.dart              # Minimal list habit row
        ├── pawkets_brand_logo.dart     # Clean vector brand mark
        ├── pet_canvas.dart             # Procedural companion rendering engine
        └── rank_badge.dart             # Tier-based league badge widget
```

---

## Getting Started

### Prerequisites
- Flutter SDK 3.13+
- Dart SDK 3.13+
- Android Studio / VS Code with Flutter extensions
- Android device/emulator (API 24+) or iOS Simulator (iOS 13+)

### Installation & Run

```bash
# Clone the repository
git clone https://github.com/your-repo/habit_pet.git
cd habit_pet

# Install Flutter dependencies
flutter pub get

# Run static analysis
flutter analyze --no-pub

# Run the automated test suite
flutter test

# Run the app locally
flutter run
```

---

## License

Copyright 2026 Pawkets. All rights reserved.
