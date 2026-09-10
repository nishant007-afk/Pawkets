# Pawkets Design System & Architecture Specification (`DESIGN.md`)

This document defines the foundational UI/UX standards, components, interaction patterns, and architecture rules for **Pawkets**, aligned with the principles of *The Beginner's Field Guide: Build Your First Mobile App*.

---

## 1. Core Design Principles

1. **Airy, Modern, Card-Light Surfaces**:
   - Avoid heavy boxed cards inside other boxed cards. Use clean, subtle borders (`0.8dp - 1.0dp`), generous whitespace, and tonal background contrast.
2. **Clear Information Hierarchy**:
   - Every screen has one unambiguous primary action (e.g. "Save Quest", "Adopt Companion", "Feed Treats").
   - Never communicate status solely through color; always pair color with an icon or clear text label.
3. **Tactile Delight Without Distraction**:
   - Subtle spring scaling on interactions (`0.98` on habit cards, `0.93` on pet tap) and clean micro-haptic feedback.
4. **Resilient Under Non-Ideal Conditions**:
   - Every flow must handle offline modes, network latency, zero-item states, unapproved permissions, and dynamic font sizes gracefully.

---

## 2. Design Foundations & Tokens

### Color Palette (GameTheme)
- **Dark Surfaces**:
  - Background: `#090D16`
  - Base Surface: `#0F1626`
  - Card Surface: `#141E33`
  - Subtle Border: `#18233B` / Regular Border: `#223254`
  - Primary Text: `#F8FAFC` / Secondary Text: `#94A3B8` / Muted Text: `#64748B`
- **Light Surfaces**:
  - Background: `#F8FAFC`
  - Base Surface: `#FFFFFF`
  - Card Surface: `#F1F5F9`
  - Border: `#E2E8F0`
  - Primary Text: `#0F172A` / Secondary Text: `#475569` / Muted Text: `#94A3B8`
- **Functional Accents**:
  - Primary Brand: `#4F46E5` (Indigo) / `#6366F1` (Indigo Light)
  - Gold / Prestige / Pro: `#F59E0B`
  - Emerald / Success / Completed: `#10B981`
  - Ruby / Error / Streak Flame: `#EF4444`
  - Cyan / Energy / XP Events: `#06B6D4`

### Typography & Spacing Scale
- **Display**: 28sp, Bold 900, Letter-spacing -0.6 (Page titles)
- **Headline**: 20sp, Bold 800, Letter-spacing -0.3 (Section & Modal titles)
- **Subhead**: 16sp - 17sp, SemiBold 700 (Card titles, names)
- **Body**: 13sp - 14sp, Regular/Medium (Descriptions, content)
- **Caption / Eyebrow**: 11sp - 12sp, ExtraBold 800, Letter-spacing 0.8 (All-caps section tags)
- **Grid Spacing**: 4dp, 8dp, 12dp, 16dp, 20dp, 24dp. Outer horizontal margins are strictly **16dp or 20dp**.

---

## 3. The 7 Required Screen States

Every user journey in Pawkets must implement all 7 states:
1. **Default / Populated State**: Clean typography, clear hierarchy, high-contrast badges.
2. **Empty State**: Friendly explanatory copy with a prominent primary CTA button (e.g. "No habit quests yet. Tap + to start!").
3. **Loading State**: Non-blocking indicator or shimmer; never freeze user gestures.
4. **Error State**: Actionable recovery steps in plain language with a "Retry" or "Dismiss" button.
5. **Success / Feedback State**: Non-intrusive floating SnackBar, confetti/sparkle animation, and haptic feedback.
6. **Disabled State**: Opacity reduced to `0.45` with touch interactions disabled until form validation passes.
7. **Permission State**: Pre-permission in-app dialog explaining *why* access is required before requesting OS permissions.

---

## 4. Mobile Ergonomics & Accessibility Rules

- **Minimum Touch Targets**: All buttons, icons, switches, and chips must have at least **44x44dp** effective tappable bounds.
- **Dynamic Text Scaling**: Text widgets must allow natural expansion or use `maxLines` with `TextOverflow.ellipsis` without horizontal clipping.
- **Keyboard Protection**: All forms must be housed within scrollable views with sufficient bottom padding so the soft keyboard never hides the submit button.
- **Destructive Actions**: Account deletion, local reset, or quest deletion must require explicit confirmation.

---

## 5. Explicit Anti-Patterns ("Do Not" List)

1. **DO NOT** nest boxed cards inside boxed cards. Use clean dividers or subtle tonal containers instead.
2. **DO NOT** prompt for system permissions (notifications, camera) without showing an in-app explanatory context first.
3. **DO NOT** leave unconstrained horizontal text next to `Expanded` widgets in `Row` layouts (prevents single-letter column squishing).
4. **DO NOT** use emojis in application code or UI labels. Use Material Icons with appropriate semantic colors.
5. **DO NOT** hardcode dark backgrounds onto native launch windows while Flutter defaults to light theme.
6. **DO NOT** offer digital subscriptions or pro unlocks without a functioning "Restore Purchases" button and clear cancellation terms.
