# Habit Pet — Design Direction

## Product Identity

A habit tracker where your pet companion grows, evolves, and reacts to your daily consistency. Not a gamified spreadsheet — a living relationship between you and a digital creature that depends on you showing up.

**One emotional adjective:** Nurturing

**Anti-identity:** Not Habitica (no pixel art RPG cosplay), not Finch (no kawaii pastel), not a corporate productivity dashboard.

---

## Visual Direction: "Modern Cozy Pop"

Warm, welcoming, energetic, and clean. The interface feels like a joyful daily ritual companion — crisp porcelain surfaces, high-contrast typography, energetic mint/emerald accents, sunny honey gold for streaks, and soft coral hearts for vitality.

---

## Color System

### Palette: "Modern Cozy Pop" (Light & Dark)

#### Light Mode
| Token | Hex | Role |
|---|---|---|
| `canvas` | `#F8FAFC` | Page background — clean warm pearl porcelain |
| `surface` | `#FFFFFF` | Card surface — pure white |
| `surface-raised` | `#F1F5F9` | Elevated card / pill background (Slate 100) |
| `surface-border` | `#E2E8F0` | Clean subtle border (Slate 200) |
| `text-primary` | `#0F172A` | Primary text — rich deep slate 900 (crisp contrast) |
| `text-secondary` | `#475569` | Secondary text — slate 600 |
| `text-muted` | `#94A3B8` | Tertiary text & placeholders — slate 400 |
| `primary` | `#10B981` | Primary action — vibrant mint / emerald (growth, success) |
| `primary-light` | `#34D399` | Mint 400 — luminous highlights |
| `primary-dark` | `#059669` | Emerald 600 |
| `accent-gold` | `#F59E0B` | Streaks, XP, level-ups — sunny honey amber |
| `accent-ruby` | `#F43F5E` | Urgency, missed habits, alerts — warm coral rose |
| `accent-heart` | `#FB7185` | Pet affection, vitality, feeding — soft rose coral |
| `accent-cyan` | `#06B6D4` | Information, adventures — cyan 500 |

#### Dark Mode (Obsidian Midnight)
| Token | Hex | Role |
|---|---|---|
| `dark-background` | `#0B0F19` | Deep midnight obsidian slate |
| `dark-surface` | `#111827` | Slate 900 — base dark surface |
| `dark-surface-card` | `#1E293B` | Slate 800 — distinct elevated card surface |
| `dark-surface-elevated` | `#334155` | Slate 700 — modals and floating layers |
| `dark-surface-border` | `#334155` | Slate 700 — high-contrast crisp border |
| `dark-text-primary` | `#F8FAFC` | Pristine high-contrast text |
| `dark-text-secondary` | `#CBD5E1` | Slate 300 — clear, readable secondary text |
| `dark-text-muted` | `#94A3B8` | Slate 400 — placeholders and captions |
| `dark-primary` | `#10B981` / `#34D399` | Luminous emerald/mint accents that pop |

---

## Typography

### Font Pairing

| Role | Font | Weight | Why |
|---|---|---|---|
| Display & Headings | **DM Sans** | 700-800 | Clean, friendly geometric rounded sans-serif with modern punch. |
| Body & Subtitles | **DM Sans** | 400-600 | Clean geometric sans with warmth and excellent readability. |
| Monospace | **JetBrains Mono** | 500-700 | Strictly for XP numbers, streak counts, stats. |

### Type Scale (modular 1.25)

| Token | Size | Line Height | Use |
|---|---|---|---|
| `display-lg` | 36px | 1.1 | Hero moments, pet name |
| `display-md` | 28px | 1.2 | Section headers |
| `display-sm` | 22px | 1.3 | Card titles |
| `body-lg` | 18px | 1.5 | Primary body |
| `body` | 15px | 1.6 | Default body |
| `body-sm` | 13px | 1.5 | Captions, metadata |
| `mono` | 20px | 1.0 | XP counters, streak numbers |

### Typography Rules
1. Headlines are NEVER bold+centered+gray-subtitle. Left-aligned or asymmetric.
2. Streak numbers and XP use Fraunces 900 at oversized scale — they're the hero.
3. Body text max-width: 48ch. Never full-width paragraphs.
4. One dominant type moment per screen. Everything else defers.

---

## Spacing & Layout

### Spacing Scale (4px base)

`4 / 8 / 12 / 16 / 20 / 24 / 32 / 40 / 48 / 64 / 80 / 96`

### Layout Rules
1. **Asymmetric grids.** Never perfectly centered 2-col or 3-col. Use 5/7 or 4/8 splits.
2. **Breathing room.** Section gaps: 48-64px. Card padding: 20-24px. Never cramped.
3. **No shadows for depth.** Use surface tint shifts (canvas → surface-raised → surface) for layering.
4. **Border radius scale:** 
   - Buttons/pills: `9999px` (fully rounded)
   - Cards: `16px`
   - Inputs: `12px`
   - Tags/badges: `8px`
   - Pet avatar: `24px` (soft square)
5. **One full-bleed section per scroll.** Break the contained rhythm periodically.

---

## Component Design

### Cards
- No visible borders. Depth from `surface-raised` background on `canvas`.
- No shadow-lg. Maximum: `0 1px 3px rgba(26,22,18,0.06)` for lifted state only.
- Content-aligned padding: text-heavy cards get 24px, image-heavy get 16px.
- Never stack 3 identical cards. Vary: one large + two small, or asymmetric grid.

### Buttons
- Primary: `sprout` background, white text, `9999px` radius, 48px height.
- Secondary: `surface-raised` background, `ink` text, same radius.
- Ghost: no background, `sprout` text, underline on hover.
- No gradient buttons. Ever.
- Button text is action-verb-first: "Start tracking" not "Get started"

### Progress Indicators
- **Pet mood ring:** A circular progress around the pet avatar that shifts color (sprout → sun → ember) based on daily completion %. THIS is the hero element, not a number.
- **Streak flame:** Custom illustrated flame, not emoji 🔥. Fills with `sun` color as streak grows.
- **Habit check:** Tap → custom animation (sprout growing, leaf unfurling). NOT a checkbox. NOT a generic checkmark.
- **Calendar heatmap:** GitHub-style but warm — `canvas` base, `sprout-light` to `sprout` gradient for completion density.

### Navigation
- Bottom tab bar: 4 tabs max. Icons are custom-drawn, not lucide/phosphor.
- Active state: icon color shifts to `sprout` + subtle pill background.
- No floating action button. The primary action (log habit) lives in the habit card itself.

---

## Gamification System: "The Bond"

Your pet grows through YOUR consistency. Not XP bars — relationship.

### Core Mechanics

| Mechanic | How It Works | Visual |
|---|---|---|
| **Bond Level** | Increases with daily streaks. 7 days = Level 2, 30 = Level 5, etc. | Pet evolves visually (egg → baby → companion → mature) |
| **Mood** | Reflects today's completion. 100% = happy, 50% = neutral, 0% = sad. | Pet expression changes + dashboard tint shifts |
| **Growth Points** | Earned per habit. 1 point = 1 leaf on pet's tree. | Visual tree grows beside pet |
| **Streak Shield** | Earned at 14-day streak. Protects from one miss. | Shield icon in pet's accessories |
| **Quest** | Weekly challenge. Complete 5/7 days of a habit = unlock reward. | Scroll/reward chest visual |

### What We DON'T Do
- No HP loss for missing habits. Your pet doesn't punish you.
- No gold/coin economy. This isn't an RPG shop.
- No party/guild social pressure. Optional sharing only.
- No loot boxes or random rewards. Every reward is earned and visible.

### Pet Evolution Stages

| Level | Stage | Visual Description |
|---|---|---|
| 1 | Seed | A small glowing seed in soil. Subtle pulse animation. |
| 2 | Sprout | Tiny green shoot. First leaves appear. |
| 3 | Sapling | Small tree with 3-5 leaves. Bird visits occasionally. |
| 4 | Companion | Full small tree with a creature nestled in branches. |
| 5 | Guardian | Large tree, creature is larger, confident. Background shifts. |
| 6+ | Elder | Ancient tree, creature has accessories from achievements. |

---

## Interaction Design

### Micro-Interactions (150ms ease-out)
- **Habit complete:** Leaf grows from habit card → floats to pet's tree → pet does happy animation.
- **Streak milestone:** Pet does unique celebration animation. Screen briefly fills with falling leaves.
- **Mood shift:** Background tint crossfades over 300ms. Pet expression morphs.
- **Pull to refresh:** Pet peeks from bottom of screen, then ducks back.

### Transitions
- Page transitions: slide-from-right (200ms).
- Modal transitions: fade + scale from 0.95 to 1 (200ms).
- List items: stagger entrance (50ms delay between items).
- `prefers-reduced-motion`: all animations collapse to instant state changes.

### Haptics
- Habit complete: light impact.
- Streak milestone: medium impact.
- Pet evolution: heavy impact + notification.

---

## Anti-Slop Checklist (Pre-Delivery)

Before any screen ships, verify:

- [ ] No purple/indigo gradient anywhere
- [ ] No centered hero with badge pill pattern
- [ ] No three identical cards in a row
- [ ] No Inter/Roboto used未经思考
- [ ] No glassmorphism decoration
- [ ] No emoji used as icons (custom SVG only)
- [ ] No generic copy ("Elevate", "Unlock", "Seamlessly")
- [ ] No shadow-lg for depth (use surface tint)
- [ ] No perfectly symmetric layouts
- [ ] No gradient buttons
- [ ] Color used sparingly — max 3 per screen
- [ ] One dominant type moment per screen
- [ ] All animations respect prefers-reduced-motion
- [ ] Touch targets minimum 44x44px
- [ ] Contrast ratio WCAG AA (4.5:1 body, 3:1 large)

---

## Screen Anatomy

### Today View (Primary Screen)
```
┌─────────────────────────────┐
│  [Pet Avatar + Mood Ring]   │  ← Hero: asymmetric placement, NOT centered
│  "Good morning, [name]"    │  ← Fraunces display-sm, left-aligned
│  🌱 12-day streak          │  ← Custom flame icon, mono font
├─────────────────────────────┤
│  Today's Habits             │  ← Section label: DM Sans 500, ink-muted
│  ┌─────────────────────┐   │
│  │ 🌿 Meditate    ✓   │   │  ← Tap to complete, leaf animation
│  │    Morning · 10min  │   │
│  └─────────────────────┘   │
│  ┌─────────────────────┐   │
│  │ 📖 Read 30 pages ○ │   │
│  │    Evening · 30min  │   │
│  └─────────────────────┘   │
│  ┌─────────────────────┐   │
│  │ 💧 Drink water  ●○○│   │  ← Counter type: visual dots
│  │    All day · 8/8    │   │
│  └─────────────────────┘   │
├─────────────────────────────┤
│  Weekly Progress            │  ← Small heatmap, 7 columns
│  ▇▇▇▇▇▇▇                  │
└─────────────────────────────┘
```

### Pet View
```
┌─────────────────────────────┐
│                             │
│     [PET ILLUSTRATION]      │  ← Large, centered, breathing animation
│     Bond Level 3            │
│     "You're doing great!"   │  ← Dynamic based on mood
│                             │
│  ┌──────┐ ┌──────┐ ┌──────┐│
│  │Leaves│ │Quest │ │Shield││  ← Growth, active quest, streak shields
│  │  24  │ │ 5/7  │ │  1   ││
│  └──────┘ └──────┘ └──────┘│
│                             │
│  Evolution Progress         │
│  [===------] 60% to next   │
└─────────────────────────────┘
```

---

## File Structure for Implementation

```
src/
├── tokens/
│   ├── colors.css          # CSS custom properties
│   ├── typography.css      # Font faces + type scale
│   ├── spacing.css         # Spacing scale
│   └── animations.css      # Keyframes + transition tokens
├── components/
│   ├── HabitCard/          # Habit display + completion animation
│   ├── PetAvatar/          # Pet illustration + mood ring
│   ├── StreakFlame/        # Custom streak indicator
│   ├── GrowthTree/         # Visual progress tree
│   ├── MoodRing/           # Circular progress around pet
│   ├── CalendarHeatmap/    # GitHub-style warm heatmap
│   └── BottomNav/          # Custom icon navigation
├── screens/
│   ├── Today/              # Primary daily view
│   ├── Pet/                # Pet detail + evolution
│   ├── Stats/              # Analytics (Loop-inspired)
│   └── Settings/           # Preferences
└── lib/
    ├── habit.ts            # Habit CRUD + scoring
    ├── pet.ts              # Pet state + evolution logic
    └── streak.ts           # Streak calculation + shields
```

---

## CollectUI & Uizard Component Patterns (Living Paper Edition)

### 1. Curated Routine Showcase (CollectUI-Inspired)
- **Visual Structure:** Parchment-layered cards with zero drop-shadow; depth achieved by shifting from `canvas` (`#FAF7F2`) to `surface` (`#FFFFFF`).
- **Typography:** Routine title in *Fraunces* serif with compact *DM Sans* description and *JetBrains Mono* habit counters.
- **Micro-Interactions:** Tapping any routine item previews individual attributes with soft light haptics (`FeedbackService.lightTap()`).
- **One-Tap Routine Adoption:** Secondary button in `surface-raised` with dark ink text adds the entire bundle into the active schedule without page reloads.

### 2. Habit Autodesigner (Uizard-Inspired)
- **Natural Language Parsing:** Single floating-label input box with hint text: *"e.g. Drink 2L water every morning at 8am"*.
- **Live Recognition Chip:** As the user enters text, a subtle `sprout-light` tint container appears immediately beneath the field confirming:
  `Autodesigned: [Category] • [Frequency] • [Time]`
- **Zero Configuration Burden:** Auto-selects corresponding frequency and category tabs without requiring manual toggles.
- **Anti-Slop Compliance:** No AI buzzword gradients or purple glowing borders. The feature feels like an attentive, quiet assistant scribbling in your journal.
