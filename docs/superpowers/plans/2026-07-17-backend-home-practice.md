# Backend Home and Practice Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Render Home progress/history and Practice catalog semantics exclusively from backend data.

**Architecture:** Extend Home repository into an aggregate loader for `/home`, `/insights/weekly`, and completed session history. Preserve `/home` as required data while representing optional section failures explicitly. Keep widgets presentation-only and remove static Practice progress/recommendation content.

**Tech Stack:** Flutter, Dart, Riverpod, Dio, GoRouter, Freezed, flutter_test.

---

### Task 1: Home aggregate contract

**Files:**
- Modify: `lib/features/home/domain/entities/home_summary.dart`
- Modify: `lib/features/home/data/datasources/home_remote_data_source.dart`
- Test: `test/features/home/data/datasources/home_remote_data_source_test.dart`

- [x] Add nullable `WeeklyTrend`, `LatestPractice`, and section failure fields to `HomeSummary`.
- [x] Map `/home`, `/insights/weekly`, and `/practice-sessions?status=completed&limit=1`.
- [x] Normalize all-null `continuePractice` to `null`.
- [x] Run mapper tests and regenerate Freezed files.

### Task 2: Backend-driven Home widgets

**Files:**
- Modify: `lib/features/home/presentation/screens/home_screen.dart`
- Modify: `lib/features/home/presentation/widgets/daily_qira_hero.dart`
- Modify: `lib/features/home/presentation/widgets/weekly_snapshot_card.dart`
- Modify: `lib/features/home/presentation/widgets/continue_practice_card.dart`
- Test: `test/features/home/presentation/screens/home_screen_test.dart`

- [x] Render streak from `weeklySnapshot.streakDays`.
- [x] Render hero progress only from valid backend values; otherwise show first-practice prompt.
- [x] Render seven backend trend bars without synthesized values.
- [x] Render latest completed session or `Belum ada latihan selesai`.
- [x] Add compact retry/empty states for optional Home sections.

### Task 3: Practice list semantics

**Files:**
- Modify: `lib/features/practice/presentation/screens/practice_screen.dart`
- Modify: `lib/features/practice/presentation/widgets/practice_card.dart`
- Test: `test/features/practice/presentation/screens/practice_screen_test.dart`

- [x] Remove static `StepProgress` from Practice list.
- [x] Remove static Ad-Dhuha recommendation card.
- [x] Use Arabic letter/icon for items tagged `letters`; retain surah number for Quran items.
- [x] Verify list data still comes from `practiceControllerProvider`.

### Task 4: Verification

**Files:**
- Modify: affected tests only when required by final contracts.

- [x] Run focused Home and Practice tests.
- [x] Run `rtk flutter test`.
- [x] Run `rtk flutter analyze`.
- [x] Run `rtk git diff --check`.
