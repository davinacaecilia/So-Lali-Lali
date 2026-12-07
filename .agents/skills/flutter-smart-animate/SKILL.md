---
name: flutter-smart-animate
description: >-
  Design and implement silky, Figma Smart Animate-style transitions and
  choreographed UI motion in Flutter (single-canvas morphs, curved Hero
  flights, staggered form reveals, and zero-jank preloading). Use when the
  user asks for smooth splash-to-home/login transitions, motion-graphic UI
  entrances, or complains that a Flutter animation feels stiff, abrupt, or
  jarring.
---

# Flutter Smart Animate

Create continuous, motion-graphic-quality Flutter transitions where elements glide, morph, and cascade into place without jarring route cuts or frame drops.

## Core Principles

### 1. Prefer Single-Canvas Morphs Over Route Swaps
When two views share a background, logo, or ornaments (such as Splash → Login):
- **Best (True Smart Animate):** Keep both states inside one `Scaffold` / `Stack` driven by a single `AnimationController` (or state transition) so the background and ornaments never crossfade or flicker, and the logo physically interpolates from center to its final slot (`RectTween` / `AlignmentTween` / `SizeTween`).
- **Alternative (Curtain / Wipe Reveal):** Sweep an accent-colored layer or circular clip across the screen to hide the layout swap, then reveal the pre-built destination.
- **When using `Navigator` + `Hero`:** Never `await` an exit animation before pushing the route. Start the exit fade simultaneously with `Navigator.pushReplacement` so motion is continuous.

### 2. Pre-warm Assets & Fonts Before Animating
Frame drops on the first frame of a transition ruin smoothness:
- Call `precacheImage` for all splash and destination images before starting the morph.
- Avoid lazy-building heavy widgets (`GoogleFonts`, complex shadows) for the first time *mid-transition* — if using a single canvas or pre-mounted `Stack`, keep the destination subtree ready at `0` opacity / `Offstage` until the reveal begins.

### 3. Never Use Linear Curves for Spatial Motion
Linear `RectTween` or `Tween` motion looks robotic.
- Use an expressive ease-out curve such as `const Cubic(0.22, 1.0, 0.36, 1.0)` (snappy start, butter-smooth landing) or `Curves.easeInOutCubicEmphasized`.
- For `Hero` transitions, always supply a custom `createRectTween` that applies the curve inside `lerp(double t)`, plus a `flightShuttleBuilder` with `BoxFit.contain` so aspect ratios never snap.
- Keep the `Hero` target widget at full opacity (`1.0`); animate surrounding labels and containers independently.

### 4. Choreograph Staggered Reveals ("Kaya Editan")
Never pop or fade an entire form in as one flat block:
1. **Background / Ornaments** settle first (`0%–40%` of timeline).
2. **Anchor Element (Logo)** glides/scales to its resting position (`0%–70%`).
3. **Title & Context** slide up `12–16 px` + fade in (`20%–65%`).
4. **Card / Container** enters with subtle scale (`0.95 → 1.0`) + slide (`25%–70%`).
5. **Form Fields & Buttons** cascade one-by-one with `40–70 ms` stagger (`12–18 px` slide + fade).

### 5. Responsive Phone & Tablet Parity
- Drive target positions from `LayoutBuilder` / `MediaQuery.sizeOf(context)` rather than hardcoded coordinates.
- Verify both narrow portrait (vertical stack) and wide tablet (split two-column) layouts so the anchor glide direction adapts naturally.

## Workflow

1. **Audit the existing transition:** Check whether the jump comes from a `Navigator` route swap, mismatched background ornaments, linear `Hero` interpolation, or un-staggered form appearance.
2. **Choose the architecture:**
   - If the user wants true Smart Animate continuity between Splash and Login/Onboarding, unify them on a single canvas (or pre-warmed `Stack` morph) instead of two separate `Scaffold` routes.
   - If separate routes are required, use `PageRouteBuilder` with a fast background settle (`Interval(0.0, 0.45)`), curved `Hero` (`CurvedHeroRectTween`), and staggered `_reveal` intervals on the destination screen.
3. **Implement cleanly:** Extract a reusable `_reveal(...)` helper and shared curve constant rather than duplicating `AnimatedBuilder` blocks.
4. **Verify:** Run `flutter analyze` on all modified files and check both phone (`< 700 px`) and tablet (`>= 700 px`) layouts.
