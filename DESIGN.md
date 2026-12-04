---
name: PalengkeGo
description: "Mobile Wet Market Pre-Order & Stall Finder"
colors:
  market-green: "#173C32"
  market-green-dark: "#A8D7B5"
  turmeric-light: "#8A6100"
  turmeric-dark: "#F5C84C"
  seafood-blue: "#2E7186"
  seafood-blue-dark: "#9AD4E2"
  coral: "#B74639"
  coral-dark: "#FFB4A9"
  canvas-light: "#F1F5EE"
  canvas-dark: "#101813"
  surface-light: "#FFFFFF"
  surface-dark: "#18231D"
  raised-surface-dark: "#1D2A23"
  ink-light: "#19251F"
  ink-dark: "#E5EEE7"
  muted-ink-light: "#53635A"
  muted-ink-dark: "#C1CEC4"
  outline-variant-light: "#CBD6CC"
  outline-variant-dark: "#425249"
typography:
  headline:
    fontFamily: "Roboto, Android system sans-serif"
    fontSize: "24sp"
    fontWeight: 700
  title:
    fontFamily: "Roboto, Android system sans-serif"
    fontSize: "16sp"
    fontWeight: 600
  body:
    fontFamily: "Roboto, Android system sans-serif"
    fontSize: "14sp"
    fontWeight: 400
  label:
    fontFamily: "Roboto, Android system sans-serif"
    fontSize: "11sp"
    fontWeight: 700
rounded:
  input: "14dp"
  button: "13dp"
  chip: "12dp"
  card: "16dp"
  stall-card: "18dp"
spacing:
  xsmall: "4dp"
  small: "8dp"
  medium: "12dp"
  field: "14dp"
  standard: "16dp"
  grid-gap: "10dp"
  large: "20dp"
  xlarge: "24dp"
components:
  button-primary:
    backgroundColor: "{colors.market-green}"
    textColor: "{colors.surface-light}"
    rounded: "{rounded.button}"
    height: "48dp"
  button-outlined:
    backgroundColor: "transparent"
    textColor: "{colors.market-green}"
    rounded: "{rounded.button}"
    size: "48dp minimum"
  input-default:
    backgroundColor: "{colors.surface-light}"
    textColor: "{colors.ink-light}"
    rounded: "{rounded.input}"
    padding: "13dp 14dp"
  filter-chip:
    backgroundColor: "{colors.surface-light}"
    textColor: "{colors.ink-light}"
    rounded: "{rounded.chip}"
  card-default:
    backgroundColor: "{colors.surface-light}"
    textColor: "{colors.ink-light}"
    rounded: "{rounded.card}"
---

# Design System: PalengkeGo

## Overview

**Creative North Star: "The Market Tally"**

PalengkeGo's shipped interface uses a practical market-board language: a deep green Android shell, clean surfaces, clear grouping, and market section labels that keep category and place close to the item being considered. Material 3 supplies the familiar controls and default type system; brand character comes through the green palette, restrained turmeric and coral accents, and the supplied stall illustrations.

The same restrained hierarchy extends into buyer ordering, vendor inventory and packing, administrator review, and authentication. This system documents the UI that is in the Flutter code, not a promise that every screen currently shares every market-board detail. The logo and sample marketplace content are product assets; prices, availability, and stall records remain demonstration data rather than verified live market information.

**Key Characteristics:**
- Market-green framing with pale light surfaces and a distinct dark scheme.
- Material 3 controls, system typography, and Android navigation affordances.
- Compact, content-first cards with visible section and location information.
- Turmeric for category emphasis and coral for error or unavailable states.

## Colors

The palette pairs a stable market green with scheme-aware turmeric, seafood blue, and coral; light and dark values are separately specified in the frontmatter.

### Primary
- **Market Green:** The primary brand role and light-mode app bar; dark mode switches the primary role to a readable pale green.

### Secondary
- **Turmeric:** Category emphasis and secondary actions. Light mode uses a darker gold for contrast; dark mode uses the brighter amber.

### Tertiary
- **Seafood Blue:** The tertiary section-badge color, with a lighter role in dark mode.

### Neutral
- **Pale Market Canvas:** Light scaffold background; dark mode uses a near-black green canvas.
- **Clean Surface:** Light cards and fields are white; dark surfaces step from the deep app surface to a raised green-charcoal card/input surface.
- **Market Ink:** Primary text uses a dark green-black in light mode and a pale green-white in dark mode.
- **Soft Outline:** Borders and secondary text use scheme-specific green-gray values.

### Named Rules
**The Scheme-Pair Rule.** Resolve UI color through the active light or dark Material scheme. Do not carry light-only surface or text colors into dark components.

**The Section-Color Rule.** Use the section badge mapping already in code—vegetables to primary, meat to error, seafood to tertiary, fruits to secondary. Do not assign new meanings to these accents.

## Typography

**Display Font:** Android system sans-serif (Roboto on the primary Android platform; no custom font is bundled).
**Body Font:** Android system sans-serif, using the Material 3 text theme.
**Label/Mono Font:** No distinct label or monospaced family is configured.

**Character:** Compact, familiar system typography prioritizes quick scanning over editorial display styling. Most screen text uses Material 3 text roles with local weight adjustments; occasional small labels and data values use explicit sizes.

### Hierarchy
- **Headline** (700, 24sp): Market-board page heading via `headlineSmall`.
- **Title** (600–700, 16sp): Card and section titles via `titleMedium`/`titleSmall`.
- **Body** (400, 14sp): Supporting and routine information through the Material body roles.
- **Label** (600–700, 11–14sp): Compact category, status, and action labels; use the Material label roles where available.

### Named Rules
**The Role-First Type Rule.** Start from the Material 3 text role and adjust weight for hierarchy; avoid introducing a second display face or a screen-specific scale.

## Layout

The app is built for Android phones and uses scrollable, vertically ordered surfaces. On the buyer market board, the heading and short supporting line lead into a full-width search field, side-by-side city and barangay selectors, a horizontally scrollable section-chip row, then the stall grid. Cards keep the stall name, section badge, market, barangay/city, and the “View stall” action together.

The stall grid uses two columns below 720 logical pixels of available width and three at or above that threshold, with 10dp inter-card gaps and 12dp grid padding. Other observed screens are primarily single-column scroll views or lists. Vendor inventory fields switch between a narrow stacked arrangement and a wider row as local width permits. Authentication forms use a safe-area-aware scroll view; buyer stall detail keeps the order action in a bottom safe-area region when ordering is available. The reusable spacing values in the frontmatter are common measured intervals, not a mandate to force every screen onto a rigid grid.

## Elevation & Depth

Depth is restrained and Material-led: the shared card theme uses a subtle elevation and an outline, while the stall card raises its elevation slightly and clips its contents. Themed surfaces do most of the separation work, especially in dark mode. No custom motion or shadow vocabulary is defined globally.

### Named Rules
**The Outline-Plus-Tone Rule.** Separate cards and fields with the theme's surface and outline roles; keep shadows subtle rather than using a hard offset shadow.

## Shapes

Controls and cards use gently rounded, Material-style rectangles rather than sharp editorial geometry. Inputs, chips, buttons, and cards have related but distinct radii; stall cards have a slightly softer outer corner and clip their image and ink response to that boundary. Borders use the active outline variant. Keep those shapes consistent instead of adding decorative outlines or hard-edged shadow treatments.

## Components

### Buttons
- **Character:** Familiar Material actions with a confident filled primary and a clear outlined alternative.
- **Shape:** The shared button radius is `{rounded.button}`; filled actions have a 48dp minimum height and outlined actions a 48dp minimum size.
- **Primary:** Uses the current scheme's primary/on-primary colors. The default filled-button theme is bold; use filled buttons for the principal action.
- **Outlined:** Uses the scheme outline and primary text. Preserve the comfortable minimum target.
- **State:** The app relies on Material button state behavior; there is no project-specific hover or transition system.

### Chips
- **Character:** Compact, horizontally scrollable market-section filters.
- **Style:** ChoiceChips use a white/raised dark surface when unselected, the primary container when selected, and an outline-variant border. The section badge is a separate, non-interactive stamp with a low-opacity section-color fill.
- **State:** The selected state is explicit and conveyed through both the Material selected treatment and its check indicator.

### Cards / Containers
- **Corner Style:** Shared cards use `{rounded.card}`; market stall cards use `{rounded.stall-card}`.
- **Background:** White in light mode and raised green-charcoal in dark mode; the outer scaffold and app surface are separate theme roles.
- **Shadow Strategy:** Low shared elevation; the stall card has a modest local override. See Elevation & Depth.
- **Border:** A one-pixel outline-variant edge; the stall-card border is softened slightly.
- **Internal Padding:** Common card interiors use 9–14dp, depending on content density.

### Inputs / Fields
- **Style:** Filled white/raised-dark surfaces with an outline and `{rounded.input}` corners. Inputs use compact horizontal/vertical insets from the theme.
- **Focus:** The border changes to primary and increases to 2dp.
- **Error / Disabled:** Error borders use the error role; disabled controls use Material's state behavior.

### Navigation
- **Style:** Standard Material app bars; the branded app-bar title combines the supplied logo with a one-line ellipsized title. The administrator surface uses a Material `NavigationDrawer`. Theme mode follows Android system preference.
- **Mobile treatment:** Use native Material navigation and safe-area behavior already present in the relevant surface; no global bottom navigation bar is configured.

### Market Section Badge
The badge maps the market's four sections to existing scheme roles, places a small Material icon beside the section label, and uses a softly tinted background. Keep it a compact category identifier, not a status or promotional badge.

### Stall Card
The buyer board card combines the stall illustration, name, section stamp, market and barangay/city, plus an explicit “View stall” action. “Featured” and “Closed” labels appear only when their corresponding stall state is present.

### Product Price Card
Product name and price-per-unit form the primary reading order; stock or out-of-stock status follows, with a `Pre-Order` action at the trailing edge. The action is disabled when the product is unavailable or ordering is not permitted.

## Do's and Don'ts

### Do:
- **Do** use the light/dark color pairs in the frontmatter according to the active theme; the app follows system theme mode.
- **Do** keep section, market, barangay/city, price, unit, and stock details adjacent to their product or stall.
- **Do** use the supplied logo and stall-section illustrations where those assets are already used.
- **Do** preserve the demonstration-data truth: sample prices, stock, and stall records are not authoritative live listings.
- **Do** use standard Material 3 controls and retain touch-friendly button sizing.

### Don't:
- **Don't** claim that demonstration listings, prices, or stock are live or verified.
- **Don't** blur buyer, vendor, and administrator workflows or permissions.
- **Don't** introduce a custom display font, unrelated accent colors, or non-Material navigation patterns without a confirmed system change.
