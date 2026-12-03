# Same-day History UI fixture isolation — 4 December 2026

The missing Cycle row was caused by persisted state left by a previous successful
UI test. It is a test-fixture defect; no application code was changed.

## Root cause and evidence

`testHistoryListsBothSameDayWorkoutsAndDeletesOnlySelectedSession` seeds fixed
IDs `11111111-1111-1111-1111-111111111111` and
`22222222-2222-2222-2222-222222222222`, then deletes the second workout. Deletion
calls `TimerViewModel.rememberDiscardedPhoneWorkout`, which persists that ID in
`discardedPhoneWorkoutIDs`. On the next launch, `loadWorkoutLogEntries` filters
decoded records against those tombstones. The test supplied a fresh log but
did not supply fresh deletion state. Thus another isolated run reintroduced an
ID that the app correctly considered deleted.

Before reproduction, the simulator's persisted preferences contained the second
fixture ID in `discardedPhoneWorkoutIDs`, but not the first. There were ten
tombstones. Only these fixture facts were recorded; unrelated preferences and
IDs were not copied. See [observed state](history-fixture-verification/observed-fixture-state.json).

On the same simulator, with serial testing:

1. The unchanged test failed with `Could not fully reveal
   "workout-22222222-2222-2222-2222-222222222222" Button`. Its screenshot shows
   TOTAL 1 and only Run. [Original screenshot](history-fixture-verification/original-one-row.png).
2. Changing **only** the launch arguments to include
   `-discardedPhoneWorkoutIDs '()'` passed. The original `Date()` timestamp and
   `"Cycle"` fixture were unchanged. TOTAL 2 and both Run and Cycle are visible.
   [Control screenshot](history-fixture-verification/control-two-rows.png).
3. The final fixture, additionally using a fixed UTC timestamp, passed in
   isolation immediately after the control had deleted that same ID again.

Both the failing run and the passing control ran after local midnight CET
(approximately 00:16–00:18 on 4 December) while UTC was still 3 December.
The controlled change rules out the suspected UTC/local date boundary and
`"Cycle"` decoding as the cause. `WorkoutType.cycle` has raw value `"Cycle"`.
History's workout list iterates all loaded `workoutLogEntries`; it is not
filtered to the calendar's current day or month.

The earlier full-suite pass is consistent with the unit tests' setup clearing
`discardedPhoneWorkoutIDs` before the UI suite. The UI test had accidentally
depended on that cleanup and on test order.

## User impact and fix scope

This mechanism suppresses records whose exact UUID has already been explicitly
deleted. It prevents deleted workouts from being resurrected during recovery.
New phone sessions allocate a fresh `UUID()` in `startTimer`; they do not reuse
the fixture's IDs. The reproduced failure does not demonstrate loss or hiding
of a new real workout, nor a date/timezone-related application defect.

The test now seeds **both** its workout log and its empty deletion input using
`NSArgumentDomain`. Foundation parses `()` as an empty property-list array
(confirmed with `UserDefaults.standard.stringArray(forKey:)`). This launch-scoped
override makes the fixture independent of previously persisted tombstones.
It does not change application deletion/recovery logic. The test still checks
both rows, the selected notes, resizing, cancellation, and deleting only the
selected row. Existing unit tests retain coverage of durable deletion behavior,
including `testDeletedWorkoutDoesNotReturnFromAnOlderLogOrCheckpoint`.

The shared completion timestamp is now `2026-11-15T12:00:00Z`, eliminating wall
clock dependence from the fixture. The assertion concerns two workouts on the
same day, not the current month or today's streak.

## Verification

Xcode 27.1; iPhone 17 / iOS 26.5 simulator
`8220E986-20F3-4E21-85BA-74E3DAF5DE48`. All runs used
`-parallel-testing-enabled NO` and `CODE_SIGNING_ALLOWED=NO`.

| Run | Passed | Failed | Skipped | Result bundle |
|---|---:|---:|---:|---|
| Original isolated reproduction | 0 | 1 | 0 | `/tmp/history-investigation-red.xcresult` |
| Control: deletion input only | 1 | 0 | 0 | `/tmp/history-investigation-control.xcresult` |
| Final deterministic fixture, isolated | 1 | 0 | 0 | `/tmp/history-fixture-fixed-isolated.xcresult` |
| Full serial unit + UI suite | 330 | 0 | 0 | `/tmp/history-fixture-full.xcresult` |

The corresponding `xcresulttool get test-results summary` JSON files are in
[history-fixture-verification](history-fixture-verification/). Screenshots are
unaltered XCTest attachments from the original/control result bundles.

Full serial regression command:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test \
  -project N4x4.xcodeproj -scheme N4x4 \
  -destination 'platform=iOS Simulator,id=8220E986-20F3-4E21-85BA-74E3DAF5DE48' \
  -parallel-testing-enabled NO \
  -derivedDataPath /tmp/n4x4-christmas-build \
  -resultBundlePath /tmp/history-fixture-full.xcresult \
  CODE_SIGNING_ALLOWED=NO
```

The full run completed at 00:34:44 CET on 4 December. The xcresult test tree
contains **304 unit tests and 26 UI tests, all passed**; the summary reports
**330 passed, 0 failed, 0 skipped**. Its device execution counter is 333 because
one test runs with four dynamic parameter configurations; these are not three
additional distinct tests. Both the raw summary and test tree are retained as
`full-summary.json` and `full-tests.json` in the evidence directory.

Xcode recorded 46 internal thread-QoS runtime warnings, with no test failures.
The xcodebuild log also reported a simulator diagnostic-collection failure
(`simctl` lookup in its subprocess); the command exited 0 with `TEST SUCCEEDED`,
and the xcresult summary and individual test records were readable. These
diagnostics were not addressed by this fixture-only change.

Both the regular and XCTest testing device sets reported no booted simulators
after the run. `git diff --check` passed.
No push, tag, upload, App Store submission, or other checkout modification is
part of this fix. The 5.17 application and release builds remain unchanged from
`8366c06c562a9b3dbb61e5faa0f81cdc9de5591b`.
