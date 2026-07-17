# Spectrum Splash Design

## Goal

Replace the static loading splash with a 2.4-second recording-spectrum animation
whose center bar expands into the existing authentication surface.

## Scope

- Animate splash only; preserve current Login and Register layouts.
- Route after animation using existing auth/session behavior.
- Add development flags for auth bypass and splash bypass.
- Do not change backend authentication contracts.

## Visual Direction

- Initial background uses Aqua AI tokens: Navy, Navy 2, and restrained Teal.
- Twenty-four Surface-colored vertical bars form a centered audio spectrum.
- Bars use rounded ends and staggered movement resembling active recording.
- Brand lockup remains legible while spectrum is at normal scale.
- Camera then pushes into the center bar until Surface fills the viewport.
- Final frame matches `AppColors.surface`, allowing Login or Register to appear
  without a color flash.

## Timeline

- `0-300ms`: background and brand enter.
- `300-1050ms`: spectrum bars animate independently.
- `1050-2050ms`: center bar scales; surrounding bars leave the viewport.
- `2050-2400ms`: center bar becomes a full-screen Surface layer.
- At `2400ms`: navigation resolves to Home or Login.

## Startup Routing

- `SPLASH_BYPASS=true`: skip the visual timeline.
- `AUTH_BYPASS=true`: startup target is Home.
- `AUTH_BYPASS=false`: restore session; valid session opens Home, otherwise Login.
- Splash animation and session restoration may run concurrently, but navigation
  waits for both unless splash is bypassed.

## Architecture

- `SplashScreen` owns one `AnimationController` because animation lifecycle is
  local to the screen.
- A dedicated `CustomPainter` draws all spectrum bars in one canvas.
- Animation phase values remain deterministic and derived from one controller.
- Router remains responsible for auth redirects; splash does not duplicate
  repository or session logic.
- Flags live in `AppConfig` and use `bool.fromEnvironment`.

## Reduced Motion

- Respect `MediaQuery.disableAnimations`.
- Render a static spectrum briefly, then use a short Surface crossfade.
- Preserve startup routing and session restoration behavior.

## Failure Behavior

- Session restore failure follows existing unauthenticated behavior and opens
  Login when auth bypass is disabled.
- Animation completion must not trap the user on Splash.
- Widget disposal cancels animation callbacks before navigation.

## Accessibility

- Spectrum is decorative and excluded from semantics.
- Brand name remains available as one semantic label.
- No flashing, abrupt high-frequency motion, or color-only status message.

## Files Expected To Change

- `lib/core/config/app_config.dart`
- `lib/features/auth/presentation/screens/splash_screen.dart`
- `test/app/app_flow_test.dart`
- Optional focused splash painter/widget test under `test/features/auth/`.

## Acceptance Criteria

- Splash completes in 2.4 seconds when enabled.
- Surface bars visibly behave as a recording spectrum.
- Center bar fills the viewport before route content appears.
- No white or dark flash occurs between Splash and auth surface.
- Splash bypass and auth bypass can be controlled independently.
- Existing Home and auth routing behavior remains valid.
- Reduced-motion users receive a short non-looping transition.
