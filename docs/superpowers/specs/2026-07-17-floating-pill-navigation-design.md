# Floating Pill Navigation Design

## Goal

Make bottom navigation appear as one self-contained floating pill without a
surface-colored outer wrapper.

## Scope

- Keep five destinations: Home, Mushaf, Practice, Insight, Profile.
- Keep Practice as protruding center microphone action.
- Preserve existing route selection and horizontal swipe behavior.
- Change only app shell navigation presentation.

## Visual Design

- Screen content extends behind bottom navigation through `extendBody`.
- Space outside navigation pill remains transparent and reveals current screen.
- Dark navy pill owns its radius, border, and shadow.
- Center microphone keeps its dark circular base and purple action button.
- No blur, backdrop filter, white surface, or full-width colored container.
- Safe-area spacing positions navigation without painting a background.

## Interaction

- Entire icon and label area remains tappable for each destination.
- Center microphone remains tappable across its protruding area.
- Tooltips, semantics, selected state, and routes remain unchanged.

## Responsive Rules

- Horizontal margin uses existing spacing tokens.
- Pill width is constrained on wide screens.
- Bottom inset respects device safe area.
- Navigation reserves enough layout height for protruding center action without
  clipping or overflow.

## Files Expected To Change

- `lib/app/app_shell.dart`
- `test/app/app_flow_test.dart` only if a focused navigation layout assertion is
  needed.

## Verification

- `rtk dart format lib/app/app_shell.dart`
- `rtk flutter analyze`
- `rtk flutter test test/app/app_flow_test.dart`
- Visual check on one mobile viewport when an emulator or device is available.

## Acceptance Criteria

- No surface-colored rectangle appears behind navigation.
- Only dark floating pill and center microphone base paint navigation background.
- Screen background remains visible around pill.
- Five destinations and center Practice action still navigate correctly.
- No bottom overflow or clipped microphone action.
