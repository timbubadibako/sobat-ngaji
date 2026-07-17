# Backend Home and Practice Design

## Scope

Replace remaining static Home and Practice presentation data with backend data.
Keep test doubles available only through provider overrides in tests.

## Home Data

Home composes three independent backend resources:

- `GET /v1/home`: greeting, Daily Qira, streak, weekly summary, continue practice, recommendation.
- `GET /v1/insights/weekly?timezone=Asia/Jakarta`: seven-day trend and weekly insight.
- `GET /v1/practice-sessions?status=completed&limit=1`: latest completed practice.

The Home domain model exposes the weekly trend and latest completed practice as
nullable data. Empty backend values remain empty; Flutter must not substitute
Daily Qira, a score of 96, or other fabricated values.

## Home States

- Streak displays `weeklySnapshot.streakDays`, including zero.
- Continue Learning shows its normal action only when `practiceId` is present.
- Missing Continue Learning shows a first-practice prompt linked to Practice.
- Weekly Progress displays the seven backend trend values.
- An empty trend displays a calm no-activity state, not decorative bars.
- Latest Practice displays the newest completed session.
- Missing history displays `Belum ada latihan selesai` and a Practice action.
- Failure of insight or history does not replace the complete Home screen.
  The affected section shows a compact retry state while `/home` data remains
  usable.

## Practice List

- Remove the static four-step progress indicator from the material list.
- Show Listen, Record, Evaluate, and Review progress only inside practice flow.
- Surah cards display `surahNumber`.
- Letter-drill cards display their Arabic letter or a practice icon instead of
  treating `surahNumber` as meaningful.
- Recommendation content uses `/v1/home.recommendation`; no static Ad-Dhuha
  recommendation remains in the Practice screen.
- Practice items continue to come from `GET /v1/practice-items`.

## Architecture

- Repository layer performs API calls and maps technical errors.
- A Home aggregate controller coordinates independent requests.
- Widgets receive immutable domain data and never call Dio directly.
- Partial failures are represented explicitly instead of converted to mock data.
- Existing Riverpod, Dio, GoRouter, and Aqua design tokens remain unchanged.

## Backend Coverage

Current OpenAPI already provides all required endpoints. No new endpoint is
required for this scope. Backend must ensure:

- `continuePractice` uses nullable fields consistently when no session exists;
- `trend` always represents Monday through Sunday with seven integers;
- completed session history is sorted newest first;
- letter drills expose enough type metadata through `tags` or an equivalent
  field so Flutter can distinguish them from surah items.

If letter drills cannot be identified reliably, add a `type` field to each
practice item with values `ayah`, `phrase`, or `letter`.

## Verification

- Mapper tests cover populated, empty, and partial-failure responses.
- Widget tests cover empty Continue Learning, empty weekly trend, and empty
  latest practice.
- Practice tests verify the static step indicator is absent from the list.
- Full Flutter tests and static analysis pass without building an APK.
