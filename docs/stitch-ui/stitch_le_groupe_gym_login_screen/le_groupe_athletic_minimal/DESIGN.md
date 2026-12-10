---
name: Le Groupe Athletic Minimal
colors:
  surface: '#f8f9ff'
  surface-dim: '#cbdbf5'
  surface-bright: '#f8f9ff'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#eff4ff'
  surface-container: '#e5eeff'
  surface-container-high: '#dce9ff'
  surface-container-highest: '#d3e4fe'
  on-surface: '#0b1c30'
  on-surface-variant: '#44474e'
  inverse-surface: '#213145'
  inverse-on-surface: '#eaf1ff'
  outline: '#74777f'
  outline-variant: '#c4c6cf'
  surface-tint: '#465f88'
  primary: '#002046'
  on-primary: '#ffffff'
  primary-container: '#1b365d'
  on-primary-container: '#87a0cd'
  inverse-primary: '#aec7f7'
  secondary: '#b3253a'
  on-secondary: '#ffffff'
  secondary-container: '#ff5e6d'
  on-secondary-container: '#640016'
  tertiary: '#321c00'
  on-tertiary: '#ffffff'
  tertiary-container: '#4f2f00'
  on-tertiary-container: '#c6965e'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#d6e3ff'
  primary-fixed-dim: '#aec7f7'
  on-primary-fixed: '#001b3d'
  on-primary-fixed-variant: '#2e476f'
  secondary-fixed: '#ffdada'
  secondary-fixed-dim: '#ffb3b4'
  on-secondary-fixed: '#40000b'
  on-secondary-fixed-variant: '#910325'
  tertiary-fixed: '#ffddb9'
  tertiary-fixed-dim: '#f1bd81'
  on-tertiary-fixed: '#2b1700'
  on-tertiary-fixed-variant: '#623f0f'
  background: '#f8f9ff'
  on-background: '#0b1c30'
  surface-variant: '#d3e4fe'
typography:
  display:
    fontFamily: Plus Jakarta Sans
    fontSize: 48px
    fontWeight: '800'
    lineHeight: 56px
    letterSpacing: -0.03em
  display-mobile:
    fontFamily: Plus Jakarta Sans
    fontSize: 36px
    fontWeight: '800'
    lineHeight: 44px
    letterSpacing: -0.02em
  headline-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 32px
    fontWeight: '700'
    lineHeight: 40px
    letterSpacing: -0.02em
  headline-lg-mobile:
    fontFamily: Plus Jakarta Sans
    fontSize: 26px
    fontWeight: '700'
    lineHeight: 34px
    letterSpacing: -0.01em
  headline-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 24px
    fontWeight: '700'
    lineHeight: 32px
    letterSpacing: -0.01em
  headline-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 20px
    fontWeight: '600'
    lineHeight: 28px
    letterSpacing: 0em
  title-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 16px
    fontWeight: '600'
    lineHeight: 24px
    letterSpacing: 0em
  body-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 26px
    letterSpacing: 0em
  body-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 22px
    letterSpacing: 0em
  label-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 13px
    fontWeight: '600'
    lineHeight: 18px
    letterSpacing: 0.02em
  label-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 11px
    fontWeight: '700'
    lineHeight: 16px
    letterSpacing: 0.05em
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  gutter: 1.5rem
  gutter-mobile: 1rem
  margin: 2rem
  margin-mobile: 1rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 1rem
  space-lg: 1.5rem
  space-xl: 2rem
---

## Brand & Style
The design system establishes a clean, disciplined, athletic visual identity built on clarity, high contrast, and structural precision. Designed for premium fitness tracking and gym administration, the aesthetic avoids performance clichés—strictly omitting dark modes, neon accents, saturated glow filters, and decorative drop-shadows.

The personality balances collegiate authority with functional minimalism:
- **Tone:** Authoritative, disciplined, modern, and direct.
- **Visual Style:** Minimalist, flat architectural composition. Depth is expressed purely through solid white foreground cards resting against an off-white canvas, framed with crisp 1px borders.
- **Emotional Impact:** Promotes mental focus, physical progress, and accountability without sensory overload or visual noise.

## Colors
The palette is calibrated strictly for daylight legibility and crisp structural hierarchy.

### Core Swatches
- **Primary Navy (`#1B365D`):** Primary branding color used for structural headings, key metrics, navigation bars, and emphasized data points.
- **Action Crimson (`#B8293D`):** Solid matte crimson accent reserved strictly for high-priority interactive touchpoints: primary call-to-action buttons, active workout triggers, progress badges, and destructive confirmations.
- **Muted Slate (`#64748B`):** Neutral text color for secondary labels, body explanations, timestamps, and table metadata.
- **Surface Canvas (`#F8F9FA`):** Architectural light grey background providing natural contrast for pure white modules.
- **Card Surface (`#FFFFFF`):** High-clarity pure white fill for modules, cards, and input panels.
- **Border Stroke (`#E2E8F0`):** Uniform 1px hairline divider for cards, table rows, and input states.

### Rules of Usage
- Avoid any color gradients or tinted glows. All fills and strokes are 100% solid flat fills.
- Crimson is an accent reserved for actionable focal points; it must never be used as a large-area background fill.

## Typography
Plus Jakarta Sans delivers contemporary geometric precision with sturdy letterforms that preserve athletic authority.

### Hierarchy & Alignment
- **Headings (Display, Headline-LG, Headline-MD):** Rendered in Deep Navy (`#1B365D`) using bold and extra-bold weights with tight negative letter-spacing for athletic punch.
- **Body:** Standardized at 14px and 16px with generous line heights to facilitate effortless scanning between exercise sets.
- **Labels & Microcopy:** Rendered in Slate Grey (`#64748B`) or uppercase tracking (`0.05em`) for set counters, reps, status indicators, and column headers.

## Layout & Spacing
The layout leverages an 8px rhythmic grid configured as a 12-column responsive layout for dashboard and workout routines.

### Breakpoints & Reflow
- **Desktop (1200px+):** 12 columns, 24px (`1.5rem`) gutters, 32px (`2rem`) margins. Max container constraint capped at 1320px for wide displays.
- **Tablet (768px – 1199px):** 8 columns, 16px (`1rem`) gutters, 24px (`1.5rem`) margins. Cards collapse from 3-up to 2-up patterns.
- **Mobile (&lt; 768px):** 4 columns, 16px (`1rem`) gutters, 16px (`1rem`) horizontal page margins. Layout reflows into single-column vertical stacks.

### Density & Rhythms
- Card internal padding is uniformly set to 24px (`space-lg`) on desktop and 16px (`space-md`) on mobile.
- Tight micro-spacings (4px to 8px) pair metrics with their respective unit labels (e.g., `185` + `lbs`).

## Elevation & Depth
Elevation is rendered without skeuomorphic shadows, ambient colored blurs, or glow effects.

### Structural Layering
- **Surface Elevation Zero (Canvas):** Solid off-white `#F8F9FA`. Serves as the base backing for all screens.
- **Surface Elevation One (Cards & Containers):** Pure solid white `#FFFFFF`, bound by a crisp hairline stroke of `1px solid #E2E8F0`. No box shadows.
- **Active State / Popover Layer:** Dropdowns, dialogs, and navigation drawers maintain a white `#FFFFFF` surface with a dual structural boundary: a `1px solid #E2E8F0` border supplemented by a clean, neutral, non-diffused offset line `0 4px 12px rgba(27, 54, 93, 0.06)`.

## Shapes
Geometry is disciplined, using controlled rounding to soften utility while preserving an architectural, athletic stance.

### Corner Radius Standards
- **Containers & Cards:** Strict 12px corner radius (`rounded-lg`).
- **Buttons, Form Inputs, & Selects:** Strict 10px corner radius (`rounded-[10px]`).
- **Chips, Tags, & Status Badges:** 6px corner radius (`rounded-sm`).
- **Circular Indicators:** Avatars and radial exercise completion rings maintain full circle geometry (`rounded-full`).

## Components

### Buttons
- **Primary Action:** Solid Crimson (`#B8293D`) background, white text, 10px border radius, no border, no shadow. Hover state shifts to `#9E2233`.
- **Secondary / Neutral:** Pure white background, Primary Navy text (`#1B365D`), 1px solid `#E2E8F0` border, 10px radius. Hover changes border to `#1B365D`.
- **Ghost:** Transparent background, Navy text, 10px radius. Hover fills with `#F1F5F9`.

### Cards & Panels
- **Standard Card:** `#FFFFFF` background, 1px solid `#E2E8F0`, 12px border radius, 24px internal padding.
- **Selected / Active Card (e.g., Active Routine):** Pure white background with a reinforced 2px border in `#1B365D`.

### Form Fields & Inputs
- **Text Inputs & Dropdowns:** Solid white background, 10px radius, 1px solid `#E2E8F0`, 12px vertical by 16px horizontal padding.
- **Focus State:** 1px solid `#1B365D` stroke (no diffuse outer glow).
- **Placeholder Text:** `#64748B` in Regular 14px.

### Selection Controls
- **Checkboxes & Radios:** 18px dimensions, 1px solid `#CBD5E1`. When selected, fills with solid `#B8293D` holding a crisp white check icon.
- **Filter Chips:** 6px corner radius, `#FFFFFF` background, 1px solid `#E2E8F0` border. Active chips display `#1B365D` fill with white text.

### Data & Fitness Metrics
- **Stat Tile:** Large numerical display in Navy (`#1B365D`, bold, 32px), accompanied by an uppercase 11px label in Slate (`#64748B`, tracking 0.05em).
- **Progress Bar:** Flat 8px height track in `#E2E8F0` filled with solid `#B8293D` (no gradients or animated pulse shines).