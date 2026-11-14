# CollectUI & Uizard Synthesis Architecture — Pawkets

**Authors:** Pawkets Design & Engineering Core  
**Date:** September 2026  
**Reference Sources:** [CollectUI](https://collectui.com/) & [Uizard](https://uizard.io/)  
**Design Philosophy:** "Living Paper" / "Dusk Meadow"

---

## 1. Overview & Strategy

When evaluating top-tier digital product experiences, **CollectUI** and **Uizard** represent two complementary pinnacles:

1. **CollectUI (The Gold Standard of Curated Inspiration & UI Pattern Hygiene):**
   - Clean, modular UI cards with meticulous spacing.
   - Categorized component exploration (by function, rhythm, and domain).
   - High-contrast visual hierarchy that allows content to be the hero.
   - Purposeful empty states, subtle hover/active states, and zero visual clutter.

2. **Uizard (The Pioneer of AI Autodesign & Low-Friction Prototyping):**
   - Natural language input translated directly into structured layouts and workflows.
   - "Autodesigner" mindset: reducing decision fatigue by generating balanced sets from a single prompt.
   - High accessibility ("if you can use slides, you can build").
   - Instant preview before commitment.

### The Pawkets Synthesis
Rather than blindly copying generic web UI tropes (like purple neon glows or glassmorphism), Pawkets fuses the **aesthetic elegance and curated categorization of CollectUI** with the **frictionless intelligence and rapid creation flow of Uizard**, all executed strictly within Pawkets' signature **"Living Paper"** design system.

---

## 2. CollectUI Innovations Adapted for Pawkets

### 2.1 Curated Daily Ritual Gallery
- **Inspiration Feed:** In `CreateHabitPage` and `HabitsScreen`, users can browse curated habit stacks and individual rituals categorized into:
  - 🌅 **Morning Momentum** (e.g., Hydration, Stretching, Gratitude)
  - ⚡ **Deep Focus & Craft** (e.g., 25-min Sprint, Phone-Free Hour, Reading)
  - 🌙 **Evening Sanctuary** (e.g., Screen Curfew, Reflection, Wind-Down)
  - 🌿 **Vitality & Health** (e.g., Step Goals, Posture Reset, Protein Intake)
- **Design Pattern:**
  - Asymmetric card layout: Hero bundle card + clean compact individual ritual pills.
  - Tactile paper surfaces (`#FFFFFF` on `#FAF7F2`) with `0 1px 3px rgba(26,22,18,0.06)` elevation.
  - Clear metadata badges: XP reward tier, estimated time, and pet energy contribution.

### 2.2 Modular Card Architecture
- Every habit item in the feed acts as an autonomous, self-contained interactive component:
  - **One-Tap Completion:** Circular progress ring with custom leaf/sprout icon that fills on tap.
  - **Spring Animation:** Organic physical spring physics on interaction.
  - **Progressive Disclosure:** Tapping the card opens a streamlined quick-action sheet (`HabitQuickActionSheet`) for editing, notifications, or archiving.

---

## 3. Uizard Innovations Adapted for Pawkets

### 3.1 Smart Habit Autodesigner (Prompt-to-Habit)
- **The Problem:** Traditional habit apps force users through tedious multi-step forms: select title → choose category → set frequency → configure reminders → pick difficulty.
- **The Uizard Solution in Pawkets:**
  - A prominent, elegant natural-language input field powered by on-device intelligence (`HabitParser`).
  - Users simply type: *"Walk dog every morning at 7am"* or *"Deep focus on weekdays"*.
  - The engine instantly and reactively parses:
    - **Title:** "Walk dog"
    - **Frequency:** `daily` (or `weekdays`)
    - **Scheduled Reminder:** `7:00 AM`
    - **Category:** `fitness`
    - **XP / Difficulty:** Auto-balanced based on action intensity.
  - Real-time chip feedback appears directly beneath the input, confirming what was understood before the user taps "Create".

### 3.2 Routine Bundle Autodesign
- When a user types a broader intention like *"I want better focus"* or *"help me sleep"*, the engine detects the theme and suggests a complete, balanced routine bundle from `HabitTemplates`.
- Users can preview the full routine, customize individual items, and adopt it in one tap.

---

## 4. Screen-by-Screen Flow & Integration

```mermaid
flowchart TD
    Dashboard["Dashboard / Sanctuary"] -->|Tap '+ New Habit'| CreatePage["Create Habit Page"]
    
    subgraph CreatePage_Architecture["Create Habit Page (CollectUI + Uizard Synthesis)"]
        Autodesigner["Uizard-Inspired Habit Autodesigner\n(Natural Language Prompt Box)"]
        Parser["On-Device HabitParser\n(Auto-detects title, time, frequency, category)"]
        LiveChips["Live Feedback Chips\n(Frequency Pill, Category Badge, Reminder Time)"]
        
        CuratedGallery["CollectUI-Inspired Curated Gallery\n(Atomic Morning, Deep Focus, Sleep Haven...)"]
        
        Autodesigner --> Parser --> LiveChips
        CuratedGallery -->|1-Tap Pick| Parser
    end
    
    CreatePage_Architecture -->|Tap 'Add Habit' or 'Adopt Routine'| HabitsState["Riverpod HabitsProvider & Local SharedPreferences"]
    HabitsState -->|Immediate Refresh| Dashboard
    HabitsState -->|Synchronize| CloudVault["Supabase Cloud Vault (Offline-First)"]
```

---

## 5. Technical Implementation Blueprint

1. **Natural Language Parser (`lib/services/habit_parser.dart`):**
   - High-speed regex and token matching for temporal, categorical, and intensity qualifiers.
   - 100% offline, zero latency, zero cloud dependency.
2. **Template Library (`lib/data/habit_templates.dart`):**
   - Scientifically sound habit stacks based on James Clear's *Atomic Habits* and BJ Fogg's *Tiny Habits*.
3. **Creation UI (`lib/ui/screens/create_habit_page.dart`):**
   - Interactive prompt bar with live chips.
   - Curated routine carousel with preview sheets.
4. **Haptic & Visual Feedback (`lib/services/feedback_service.dart`):**
   - Tactile light and medium impact haptics corresponding to parsing recognition and habit adoption.
