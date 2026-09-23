# Floating Pill Navigation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Execute this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Render bottom navigation as a true overlay so only the dark pill and center microphone paint pixels above each screen.

**Architecture:** Keep route selection, swipe behavior, and navigation widgets in `AppShell`. Replace `Scaffold.bottomNavigationBar` with a body-level `Stack` overlay, preserving safe-area layout inside `_FloatingPillNav`.

**Tech Stack:** Flutter, Material 3, GoRouter, existing Aqua design tokens.

---

### Task 1: Overlay Floating Navigation

**Files:**
- Modify: `lib/app/app_shell.dart`
- Test: `test/app/app_flow_test.dart`

- [ ] Wrap `_SwipeTabBody` and `_FloatingPillNav` in a full-screen `Stack`.
- [ ] Remove `Scaffold.bottomNavigationBar` and its reserved `SizedBox`.
- [ ] Keep navigation overlay aligned to bottom with transparent surroundings.
- [ ] Preserve center microphone overflow, safe-area inset, semantics, and routes.
- [ ] Format `lib/app/app_shell.dart`.
- [ ] Run `rtk flutter analyze`.
- [ ] Run `rtk flutter test test/app/app_flow_test.dart`.
- [ ] Run `rtk git diff --check` and inspect final scope.
