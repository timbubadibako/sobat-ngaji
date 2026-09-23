# Spectrum Splash Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Execute this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a 2.4-second Aqua AI spectrum splash that expands into the auth Surface and supports independent splash/auth bypass flags.

**Architecture:** `SplashScreen` owns one local animation controller and renders bars through `CustomPainter`. Router keeps `/splash` stable while animation runs; session restoration continues through `AuthController`, then Splash selects Home or Login.

**Tech Stack:** Flutter, Riverpod, GoRouter, CustomPainter, existing Aqua design tokens.

---

### Task 1: Add Splash Configuration

**Files:**
- Modify: `lib/core/config/app_config.dart`
- Test: `test/app/app_flow_test.dart`

- [ ] Add `splashBypassEnabled` using `bool.fromEnvironment('SOBAT_NGAJI_SPLASH_BYPASS', defaultValue: false)`.
- [ ] Keep `authBypassEnabled` independent.
- [ ] Verify default startup still enters Splash before Home.

### Task 2: Stabilize Splash Routing

**Files:**
- Modify: `lib/app/router.dart`
- Test: `test/app/app_flow_test.dart`

- [ ] Allow `/splash` to remain visible while splash bypass is disabled.
- [ ] Preserve current redirect behavior when splash bypass is enabled.
- [ ] Let Splash navigate to Home for auth bypass/session and Login for missing/error session.

### Task 3: Build Spectrum Timeline

**Files:**
- Modify: `lib/features/auth/presentation/screens/splash_screen.dart`

- [ ] Convert Splash to `ConsumerStatefulWidget` with one 2.4-second `AnimationController`.
- [ ] Draw 24 rounded Surface bars in `_SpectrumPainter`.
- [ ] Animate enter, staggered waveform, zoom, brand fade, and Surface fill from deterministic controller phases.
- [ ] Respect `MediaQuery.disableAnimations` with a short non-looping Surface transition.
- [ ] Navigate only after animation and auth state are both ready.
- [ ] Cancel callbacks through controller disposal and mounted checks.

### Task 4: Regression Coverage

**Files:**
- Modify: `test/app/app_flow_test.dart`
- Create: `test/features/auth/presentation/screens/splash_screen_test.dart`

- [ ] Assert Splash initially renders spectrum semantics/paint surface.
- [ ] Pump 2.4 seconds and assert auth bypass reaches Home.
- [ ] Verify existing clickable Practice and top-level navigation flows still pass.
- [ ] Run `rtk dart format lib test`.
- [ ] Run `rtk flutter analyze`.
- [ ] Run `rtk flutter test`.
- [ ] Run `rtk git diff --check`.
