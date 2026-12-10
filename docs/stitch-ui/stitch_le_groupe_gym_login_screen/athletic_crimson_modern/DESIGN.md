---
name: Athletic Crimson Modern
colors:
  surface: '#101319'
  surface-dim: '#101319'
  surface-bright: '#363940'
  surface-container-lowest: '#0b0e14'
  surface-container-low: '#191c22'
  surface-container: '#1d2026'
  surface-container-high: '#272a31'
  surface-container-highest: '#32353b'
  on-surface: '#e1e2eb'
  on-surface-variant: '#e4bebc'
  inverse-surface: '#e1e2eb'
  inverse-on-surface: '#2d3037'
  outline: '#ab8987'
  outline-variant: '#5b403f'
  surface-tint: '#ffb3b0'
  primary: '#ffb3b0'
  on-primary: '#680010'
  primary-container: '#c82333'
  on-primary-container: '#ffe0df'
  inverse-primary: '#ba172b'
  secondary: '#a9c7ff'
  on-secondary: '#063061'
  secondary-container: '#28497b'
  on-secondary-container: '#9ab9f2'
  tertiary: '#a5c8ff'
  on-tertiary: '#00315f'
  tertiary-container: '#0068bf'
  on-tertiary-container: '#dce8ff'
  error: '#ffb4ab'
  on-error: '#690005'
  error-container: '#93000a'
  on-error-container: '#ffdad6'
  primary-fixed: '#ffdad8'
  primary-fixed-dim: '#ffb3b0'
  on-primary-fixed: '#410006'
  on-primary-fixed-variant: '#93001b'
  secondary-fixed: '#d6e3ff'
  secondary-fixed-dim: '#a9c7ff'
  on-secondary-fixed: '#001b3d'
  on-secondary-fixed-variant: '#254778'
  tertiary-fixed: '#d4e3ff'
  tertiary-fixed-dim: '#a5c8ff'
  on-tertiary-fixed: '#001c3a'
  on-tertiary-fixed-variant: '#004786'
  background: '#101319'
  on-background: '#e1e2eb'
  surface-variant: '#32353b'
typography:
  display-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 40px
    fontWeight: '800'
    lineHeight: 48px
  display-mobile:
    fontFamily: Plus Jakarta Sans
    fontSize: 32px
    fontWeight: '800'
    lineHeight: 40px
  headline-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 28px
    fontWeight: '700'
    lineHeight: 36px
  headline-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 22px
    fontWeight: '700'
    lineHeight: 28px
  headline-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 18px
    fontWeight: '600'
    lineHeight: 24px
  body-lg:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
  body-md:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
  body-sm:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '400'
    lineHeight: 16px
  label-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 14px
    fontWeight: '700'
    lineHeight: 20px
  label-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 12px
    fontWeight: '600'
    lineHeight: 16px
  label-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 11px
    fontWeight: '600'
    lineHeight: 14px
  metric-stat:
    fontFamily: Plus Jakarta Sans
    fontSize: 36px
    fontWeight: '800'
    lineHeight: 40px
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  gutter: 1rem
  margin: 1.25rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 1rem
  space-lg: 1.5rem
  space-xl: 2rem
---

## Brand & Style
The design system embodies an uncompromising, performance-driven athletic philosophy built for intense focus, agility, and precision. Tailored for mobile-first gym members and high-performance training, it projects discipline, energy, and premium utility. 

Drawing from modern high-contrast minimalism infused with athletic technical wear aesthetics, the visual environment utilizes deep charcoal substrates illuminated by sharp crimson action points and subtle electric blue indicators. The emotional takeaway is empowering, tactical, and distraction-free: interfaces prioritize immediate telemetry, tactile feedback, and frictionless navigation under rigorous training environments.

## Colors
The color architecture relies on a strictly managed dark-mode hierarchy engineered to preserve ocular comfort in low-lit gym settings while delivering maximum contrast for key metrics.

- **Background & Canvas (`#0F1218`):** Deep charcoal black serving as the foundational surface, eliminating pure black eye-strain while amplifying contrast.
- **Surfaces & Cards (`#1A202C`):** Dark slate applied to modules, cards, and input backgrounds to establish clear tactile layers above the canvas.
- **Primary Accent (`#C82333`):** High-intensity crimson red reserved strictly for primary calls-to-action, active workout triggers, progress peaks, and destructive alerts. Accompanied by controlled red-spectrum luminescence.
- **Secondary Accent (`#2B4C7E`):** Structured slate blue for secondary framing, inactive segment controls, badges, and contextual dividers.
- **Tertiary Highlight (`#1E90FF`):** Electric blue for technical telemetry, live tracking pulses, biometric timers, and data visualization overlays.
- **Text & Content:** Crisp white (`#FFFFFF`) for primary typography ensuring AAA legibility; muted cool grey (`#CBD5E1`) for supporting metadata, labels, and iconography.

## Typography
Typography is split into two complementary roles: **Plus Jakarta Sans** provides punchy, athletic geometry for headers, telemetry metrics, and high-impact action labels, while **Inter** delivers neutral, highly legible execution for instructions, descriptions, and data feeds.

- Numerical telemetry (heart rate, sets, reps, weight counters) uses tight tabular figure formatting in `Plus Jakarta Sans` to prevent layout shift during active tracking.
- Letter spacing is tightened on large titles (`-0.02em`) for an athletic, locked-in aesthetic and slightly expanded on uppercase labels (`+0.05em`) for immediate readability during movement.
- Large titles scale down via `display-mobile` to maintain balanced line wrapping on compact handheld screens.

## Layout & Spacing
The layout relies on a mobile-first fluid column structure engineered for single-thumb ergonomics and quick visual scanning.

- **Grid Architecture:** 4-column fluid layout on mobile devices (`< 768px`) with `1.25rem` screen edge margins and `1rem` column gutters. Expanding to 8 columns on tablets with standard center-max constraint of `640px` for workout execution views to avoid wide finger reach.
- **Rhythm & Touch Standards:** Spacing follows an 8pt base metric. Minimum vertical touch targets strictly adhere to `54px` across all interactive elements (inputs, CTA buttons, quick toggles) ensuring error-free operation with sweaty or chalked hands.
- **Reflow & Anchors:** Fixed bottom navigation and primary session CTAs pin directly into the mobile safe area, leaving the central viewport for vertical scroll feeds and interactive workout schedules.

## Elevation & Depth
Elevation eschews conventional multi-layer drop shadows in favor of tonal surface stepping paired with selective luminous neon dispersion.

- **Base Elevation (0):** The deep charcoal floor (`#0F1218`) sits at the lowest level.
- **Surface Elevation (1):** Containers, workout row items, and card modules utilize dark slate (`#1A202C`) accompanied by an ultra-subtle border stroke (`1px solid rgba(255, 255, 255, 0.06)`).
- **Raised Elevation (2):** Sticky headers, floating metric monitors, and modal action sheets rise via a dark slate layer elevated by a soft ambient shadow (`0 8px 24px rgba(0, 0, 0, 0.45)`).
- **Luminous Crimson Glow:** Active primary buttons and live state indicators cast a focused energy glow (`0 0 20px rgba(200, 35, 51, 0.40)`), creating intense visual contrast against the dark background.

## Shapes
A balanced roundedness level of `2` defines the tactical, modern geometry across the interface:
- **Base Components (Inputs, Chips, List Rows):** Consistent `0.5rem` to `0.75rem` (8px to 12px) curvature, providing an ergonomic, smooth touch profile without feeling overly bubbly or soft.
- **Cards & Metric Panels:** Standardized `1rem` (`rounded-lg`) corner radius to create clear content grouping.
- **Modals & Bottom Drawers:** `1.5rem` (`rounded-xl`) on top leading edges for clean slide-up transitions.
- **Pills & Status Indicators:** Fully rounded (`9999px`) badges reserved exclusively for numeric chips, workout tags, and live timer states.

## Components

### Buttons & CTAs
- **Primary Action Button:** Height fixed to 54px. Crimson red background (`#C82333`), text in high-contrast crisp white (`#FFFFFF`) using `label-lg`. Curvature set to 12px. Features a signature dynamic crimson drop glow (`0 4px 16px rgba(200, 35, 51, 0.35)`). Active/pressed state dims background to `#A71D2A` and condenses glow.
- **Secondary Button:** 54px touch target. Background transparent with a slate blue border (`1.5px solid #2B4C7E`), text in crisp white.
- **Ghost/Tertiary Action:** Borderless, cool grey text (`#CBD5E1`) with subtle hover/press state using `rgba(255, 255, 255, 0.05)`.

### Input Fields & Controls
- **Text & Metric Inputs:** 54px height, dark slate fill (`#1A202C`), 12px border radius. Border is a muted stroke (`1px solid rgba(255, 255, 255, 0.1)`). On focus: border shifts to vibrant crimson red with a low-intensity outer red focus ring (`0 0 0 3px rgba(200, 35, 51, 0.2)`).
- **Value Steppers (Sets/Reps/Weight):** Integrated segmented blocks within inputs featuring large `+` and `-` touch triggers (minimum 44x44px target zone).

### Cards & Workout Containers
- **Content Cards:** Constructed from `#1A202C` surfaces with 16px (`rounded-lg`) corners. Internal padding utilizes `space-md` (16px). Divided with ultra-subtle dividers (`rgba(255, 255, 255, 0.06)`).
- **Active Workout Card:** Accented with a 3px vertical crimson red left border stripe and subtle radial red background gradient bleed (`rgba(200, 35, 51, 0.08)` to transparent).

### Chips & Filter Badges
- **Category & Muscle Group Filters:** Height 36px, fully pill-shaped. Inactive: `#1A202C` with cool grey text. Active: crimson red fill with crisp white text, or electric blue fill for biometric tracking tags.

### Selection Controls (Checkboxes & Radios)
- **Checkboxes (Set Completion):** Sized at 28x28px inside a 54px row target. Unchecked: 2px border in slate blue (`#2B4C7E`) over `#1A202C`. Checked: solid `#C82333` fill with bold white checkmark and instantaneous haptic vibration.
- **Radio Buttons:** Sized at 24x24px, inner glowing crimson dot when active.

### Specialized Fitness Components
- **Telemetry Metric Tile:** Minimalist tile displaying numerical stats (BPM, calories, current load) utilizing `metric-stat` font styling with electric blue highlight icons.
- **Workout Timer Bar:** Sticky bottom progression component, featuring a glowing crimson progress line across the top edge of a high-blur dark slate panel.