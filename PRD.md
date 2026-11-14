# Product Requirements Document (PRD) — Pawkets

**Document Version:** 2.0.0  
**Status:** Approved  
**Author:** Product & Architecture Team  
**Design Synthesis:** CollectUI (Curated UI Patterns & Routine Feeds) + Uizard (Intelligent Autodesigner & Modular Prototyping)  
**Visual Aesthetic:** Living Paper ("Dusk Meadow" Palette)  
**Target Platform:** Mobile (Flutter / Android API 24+, iOS 13+)

---

## 1. Executive Summary & Product Vision

### 1.1 Vision Statement
**Pawkets** is an intentional, gamified habit-tracking companion designed to cultivate consistency through empathy rather than punishment. By pairing personal discipline with a living, evolving pocket companion, habit building is reframed from a transactional chore into a nurturing relationship.

### 1.2 Core Value Proposition
- **Emotional Attachment Over Guilt:** Missed habits affect companion vitality and energy without brutally erasing user history or penalizing users with harsh punitive mechanics.
- **Living Paper Aesthetic:** Tactile warmth, ink-like typography (Fraunces serif & DM Sans), and organic procedural vector graphics on parchment canvas — strictly rejecting generic corporate dashboard tropes, glassmorphism, and neon gradients.
- **Offline-First & Sovereign:** 100% functional without an internet connection, paired with optional zero-friction Supabase Cloud Vault backup and restore.
- **Intelligent Creation & Curation:** Combining the curated component elegance of **CollectUI** with the effortless natural-language generation power of **Uizard** to remove all cognitive friction from habit creation.

---

## 2. CollectUI & Uizard Synthesis

| Source Dimension | Core Influence | Pawkets Implementation |
|---|---|---|
| **CollectUI** | • Daily curated interface galleries<br>• Modular component cards<br>• Clean category-driven discovery<br>• High-contrast micro-interactions<br>• Intentional empty states | • **Curated Ritual Gallery:** Pre-designed habit bundles (Atomic Morning, Deep Focus, Sleep Haven) categorized by focus area with difficulty, duration, and companion impact indicators.<br>• **Modular Habit Cards:** Content-aligned cards with subtle surface elevation, interactive completion rings, and clean state shifts.<br>• **Category Navigation Trays:** Clean horizontal filter pills with smooth spring transitions. |
| **Uizard** | • Autodesigner (Prompt-to-UI)<br>• Rapid frictionless creation<br>• Wireframe-level clarity<br>• Theme adaptation & presets<br>• "If you can slide/tap, you can build" | • **Habit Autodesigner (Natural Language Parsing):** Users type or dictate freeform phrases (e.g., *"Drink 2L water every day at 8am"* or *"Deep work weekdays"*) and the engine instantly parses title, frequency, category, and XP.<br>• **Routine Generator:** Prompt-assisted generation of balanced 3-5 habit stacks.<br>• **Instant Preview & One-Tap Adoption:** Preview full routine impacts on companion energy before committing. |

---

## 3. Target Audience & User Personas

### 3.1 Primary Personas
1. **The Overwhelmed Self-Improver (Maya, 26, Junior Designer)**
   - *Pain Point:* Gets intimidated by complex productivity tools (Notion, Habitica). Abandons trackers after breaking a 3-day streak due to burnout and guilt.
   - *Pawkets Solution:* Low-friction natural language input, comforting Living Paper aesthetics, and empathetic streak shields.
2. **The Mindful Technologist (Liam, 34, Senior Engineer)**
   - *Pain Point:* Dislikes ad-cluttered, privacy-invasive apps that require constant internet connections and force social pressure.
   - *Pawkets Solution:* Local-first storage, zero forced ads, complete JSON export/import, and beautiful procedural vector rendering.
3. **The Routine Architect (Elena, 29, Freelance Writer)**
   - *Pain Point:* Struggles to stack habits systematically; doesn't know what habits pair effectively together.
   - *Pawkets Solution:* CollectUI-inspired curated routine bundles and Uizard-inspired Routine Autodesigner.

---

## 4. Feature Specifications

### 4.1 Interactive Companion Sanctuary
- **11 Unique Species:** Red Panda, Forest Fox, Snow Leopard, Storm Eagle, Crystal Golem, Ember Wolf, Phantom Cat, Tide Serpent, Iron Bear, Void Drake, Cyber Lynx.
- **5 Evolutionary Stages:** Egg (Lv 1–2), Hatchling (Lv 3–6), Baby (Lv 7–14), Adult (Lv 15–24), Ascended (Lv 25+).
- **Procedural Vector Engine:** Custom Flutter `Canvas` renderer with organic breathing cycles, natural blinking, pupillary tracking, and haptic affection responses on tap.
- **Pet Vitality & Energy Loop:** Habit completion directly restores pet energy; energy fuels 6-hour wilderness adventures that return with lore discoveries and treat drops.

### 4.2 Habit Autodesigner (Uizard-Inspired)
- **Natural Language Parsing Engine (`HabitParser`):**
  - Instant client-side decomposition of user prompt into:
    - `title`: Core habit name stripped of temporal keywords.
    - `frequency`: Daily, Weekly, Monthly, Weekdays, Weekends.
    - `time`: Scheduled reminder time (e.g., "8:00 AM").
    - `category`: Health, Focus, Mind, Discipline, Fitness, Creativity.
    - `xpReward`: Easy (+15 XP), Medium (+30 XP), Hard (+50 XP).
- **Live Autodesign Feedback Box:**
  - Real-time badges showing detected frequency, category, and scheduled time as the user types.
  - One-tap quick prompts for immediate inspiration (e.g., *"Morning Yoga at 7am"*, *"Read 20 pages every night"*).

### 4.3 Curated Rituals & Routines Gallery (CollectUI-Inspired)
- **Categorized Feed:**
  - *Morning Momentum:* Atomic Morning, Hydration Kickstart, Dawn Focus.
  - *Deep Work & Craft:* Deep Focus Protocol, Digital Minimalism, Writing Flow.
  - *Evening Wind-Down:* Sleep Haven, Mindful Reflection, Twilight Reset.
  - *Vitality & Energy:* Natural Energy Boost, Posture & Movement, Sunlight Circuit.
- **Bundle Cards:**
  - Detailed routine cards displaying bundled habits, total daily XP, estimated duration, and target life domain.
  - One-tap "Adopt Full Routine" or multi-select custom subset.

### 4.4 Flexible Habit Tracking & Streak Engine
- **Lifecycle Frequencies:** Daily, Weekly, and Monthly recurring schedules with automatic midnight rollover.
- **Empathetic Streak Math:**
  - Streak shields automatically protect active streaks during missed days.
  - Zero fake history injection; transparent and honest tracking.
- **Milestone Celebrations:**
  - Landmark celebrations reserved for landmark days (3, 7, 14, 30, 100 days) to prevent reward fatigue.

### 4.5 Cloud Vault & Data Sovereignty
- **Offline-First Resilience:** 100% operational via SharedPreferences with per-user key isolation.
- **Bidirectional Cloud Sync:** Merges progress with Supabase PostgREST endpoints seamlessly when connected.
- **Full Portability:** One-click JSON data export and import for complete user ownership.

---

## 5. UI/UX Design System: "Living Paper"

### 5.1 Color Tokens ("Dusk Meadow")
- `canvas` (`#FAF7F2`): Warm parchment base; never stark cold white (`#FFFFFF`).
- `surface` (`#FFFFFF`): Elevated card surface with subtle organic warmth.
- `surface-raised` (`#F5F0E8`): Natural card elevation through tint shifts rather than heavy drop shadows.
- `ink` (`#1A1612`): Near-black primary text; softens contrast fatigue.
- `ink-muted` (`#7A6E62`): Warm secondary text for subtitles and metadata.
- `sprout` (`#4A7C59`): Sole primary action color (growth, vitality, progression).
- `ember` (`#C45D3E`): Warm burnt sienna for urgency, missed habits, and warnings.
- `sun` (`#D4A843`): Aged gold for XP, rewards, and milestones.

### 5.2 Typography System
- **Display Headings:** *Fraunces* (Soft serif variable font, Optical Size axis). Warm, editorial, and character-rich.
- **Body & Controls:** *DM Sans* (Clean geometric sans with gentle humanist curves).
- **Numbers & Metrics:** *JetBrains Mono* (Fixed-width for precision alignment of streaks, XP, and timers).

### 5.3 Anti-Slop Principles
- **No Gradients as Decoration:** Solid, high-contrast, tactile fills only.
- **No Glassmorphism:** Paper elevation through tint layering.
- **No Emojis as System Icons:** Custom vector icons and typography only.
- **Maximum 3 Colors Per Screen:** Visual hierarchy governed by typography weight and surface tinting.

---

## 6. Non-Functional Requirements

1. **Performance:** Smooth 60/120 FPS rendering on modern Android/iOS hardware; companion canvas procedural painting under 4ms per frame.
2. **Privacy:** Zero third-party analytics trackers; local-first storage; salted SHA-256 password hashing.
3. **Accessibility:** Minimum touch targets of 48x48dp; minimum contrast ratio of 4.5:1 for body copy against parchment canvas.
4. **Reliability:** 100% offline functionality for habit logging, pet care, and routine building.

---

## 7. Release Roadmap

- **v1.2.0 (Current):** 11 companion species, 5 stages, offline-first sync, Brevo OTP authentication, AdMob vault.
- **v1.3.0 (CollectUI + Uizard Synthesis):**
  - Integrated Habit Autodesigner with natural language parsing.
  - Curated Routine Gallery with 1-tap routine adoption.
  - Enhanced routine explorer in `CreateHabitPage` and `HabitsScreen`.
- **v1.4.0 (Community & Social):**
  - Mutual friend streaks.
  - Local companion widget enhancements.
