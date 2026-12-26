# Current handoff — 26 December 2026

**5.19 (59), submitted, WAITING_FOR_REVIEW as of 11:39 CET:** Interface clarity and accessibility. Read
[the 5.19 handoff](SESSION-HANDOFF-2026-12-26-RELEASE-5.19.md).
5.18 (58) was verified READY_FOR_DISTRIBUTION before the bump.

---

## Earlier — 4 December 2026

**5.17 (57), local only:** Optional Christmas appearance. Read
[the Christmas handoff](SESSION-HANDOFF-2026-12-03-CHRISTMAS.md) and
[verification](CHRISTMAS-LOCAL-VERIFICATION.md). No push or submission.

**History UI test follow-up:** Reused fixture IDs collided with a persisted
deletion tombstone on isolated reruns. The fixture now supplies its deletion
state and a fixed UTC date; application code is unchanged. Read the
[root-cause evidence and serial regression results](HISTORY-FIXTURE-ISOLATION-2026-12-04.md).

# N4x4 — Session Handoff

> **5.15 submitted (2026-11-02): Watch HR reliability + diagnostics.**
> Version **5.15 (55)** is WAITING_FOR_REVIEW / AFTER_APPROVAL. Cloud 55 passed
> all four actions and 318/318 tests for `62e885a` / `v5.15`. 5.14 stays live
> until approval. Shipped without physical Watch checks. The iPhone now requests Heart Rate
> read. Watch startup can no longer stall silently, a silent sensor shows NO HR
> with Retry, and Copy Diagnostics includes the Watch's own sensor status.
> 294/294 unit tests pass. Device checks are still owed. See
> [the handoff](SESSION-HANDOFF-2026-11-01-WATCH-HR-DIAGNOSTICS.md) and the
> unsent [user reply](USER-REPLY-WATCH-HR.md).

> **5.14 submitted (2026-10-29):** Version **5.14 (54)** is WAITING_FOR_REVIEW
> with AFTER_APPROVAL, independently verified at 15:27 CET. Cloud **54** passed
> all four required actions and **309/309 test records** for source/tag
> `54682f4` / `v5.14`. Includes calories, FIT, names, optional bonus round and
> voice picker, plus deferred startup audio activation and isolated UI fixtures.
> All 17 media placements and COMPLETE review video are retained. **5.11 stays
> live until Apple approves.** [Release handoff](SESSION-HANDOFF-2026-10-29-RELEASE-5.14.md).
> Post-submission docs: `chore/5.14-submission-handoff`; avoid another main push.

> **Earlier candidates (superseded):** 5.12/52 and 5.13/53 were never submitted.
> Their UI checks were corrected and passed in Cloud 54. Their records below
> describe preparation history; the submitted release above is authoritative.

> **5.13 Cloud 53 running (2026-10-29):** Source/tag `bd6b128` / `v5.13` is on
> main. Cloud run `77e97d16-2c17-41c5-a6df-8fcb5736a1b9` started automatically.
> All four actions must pass before submitting 5.13 (53). Release authorized.
> Agreement accepted; 5.12 candidate
> Cloud 52 uploaded but failed two UI checks. The compact-Duo scrolling check
> and isolated launch capture setup are corrected; five focused Duo checks pass.
> All six shipping configurations are 5.13. Same authorized feature set.
> Read [the 5.13 handoff](SESSION-HANDOFF-2026-10-29-RELEASE-5.13.md) for current
> release state. No review submission yet; 5.11 remains live.

> **5.12 Cloud build 52 started (2026-10-29):** Apple accepted the agreement
> and build-start request at 13:33 CET. Run `1e782ef8-3f97-4b0e-b1d3-a10901958f82`
> targets release source/tag `0655ac6` / `v5.12`. Verify all four actions/tests
> before submitting. Local full regression: 285 unit + 26 UI tests pass.
> [Release handoff](SESSION-HANDOFF-2026-10-29-RELEASE-5.12.md).

> **Earlier 5.12 agreement blocker (resolved):** Release source/tag
> `0655ac6` / `v5.12` is pushed to main. Release build passes and App Store draft,
> notes, 17 media placements and COMPLETE review video are verified. Xcode says
> the Account Holder must accept the updated Developer Program License Agreement
> before Cloud can run. User has been asked; no 5.12 build/submission exists yet.
> 5.11 is live. Release authorization persists once the agreement is accepted.
> Follow-up: 285 unit + 26 UI tests pass. After the first “done”, Apple still
> showed the exact agreement `LC644S5URF` pending; Safari is open to its Agree
> page. All original Cloud workflow conditions/actions are restored and verified.
> Read [`SESSION-HANDOFF-2026-10-29-RELEASE-5.12.md`](SESSION-HANDOFF-2026-10-29-RELEASE-5.12.md)
> for release verification and current submission status.

> **Voice picker (2026-10-29, unreleased):** Settings → Audio now offers
> installed Apple English voices and Preview Voice. The current default stays
> unchanged. Read [`SESSION-HANDOFF-2026-10-29-VOICES.md`](SESSION-HANDOFF-2026-10-29-VOICES.md)
> for behavior, validation and the unsent voice/bonus requester reply.
> All preceding calorie/FIT/naming/bonus changes remain included. No push or release.

> **FIT, names and bonus round (2026-10-29, unreleased):** Added FIT activity
> export, editable workout names, activity-specific Health export metadata,
> and a final-work-interval bonus round behind an off-by-default setting.
> Read [`SESSION-HANDOFF-2026-10-29-FIT-BONUS.md`](SESSION-HANDOFF-2026-10-29-FIT-BONUS.md)
> for current validation, the unsent reply draft and Apple voice findings.
> The preceding calorie changes remain included. No release or push performed.

> **Calories implementation (2026-10-29, unreleased):**
> `feature/workout-calories` adds Watch Active Energy to new Health workouts,
> using original Health sample UUIDs to avoid duplicate energy entries. Read
> [`SESSION-HANDOFF-2026-10-29-CALORIES.md`](SESSION-HANDOFF-2026-10-29-CALORIES.md)
> for validation and the required physical-device check. Version remains 5.11;
> no push or submission has been performed.

> **5.11 submitted (2026-10-27):** Complete workout export from the saved
> summary and History: all recorded stages/targets, retained HR samples,
> interval statistics, performance/notes and pause timing in self-describing
> JSON. Cloud **51** passed all four required actions and **270/270 tests**
> for `ea361a306fda3080fa74acad4dba8170d16cf6aa`. App Store Connect verified
> **WAITING_FOR_REVIEW**, **AFTER_APPROVAL**, at 19:10 CET. Existing screenshots,
> animated header and private physical-device review evidence are retained.
> Tag/release `v5.11`; **5.10 is live until Apple approves 5.11**. See
> [`SESSION-HANDOFF-2026-10-27-WORKOUT-EXPORT.md`](SESSION-HANDOFF-2026-10-27-WORKOUT-EXPORT.md)
> for the reply draft and submission record. Post-submission docs are on
> `chore/5.11-submission-handoff`, avoiding another main-triggered upload.

> **Animated header live (verified 2026-10-27):** The approved chrome-ring
> video is ACTIVE on live version 5.10 and has been retained on 5.11.
> See the [header publication record](../AppStore/creative-assets/chrome-ring/README.md).

> **5.10 submitted (2026-10-24):** iPhone Duo adaptive layouts, six authentic
> Duo screenshots, Elliptical workout type/guidance/resistance logging, and
> accessibility search/scroll fixes. Cloud **50** passed all four required
> actions and **262/262 tests** for `fb9d1c87b4410055e87a4ad369f256afb2405645`.
> App Store Connect verified **WAITING_FOR_REVIEW**, **AFTER_APPROVAL**, at
> 21:45 CEST. Physical Bluetooth and Home Screen audio recordings are combined
> into one processed private App Review attachment. Tag/release `v5.10`;
> **5.7 remains live pending approval**. See
> [`SESSION-HANDOFF-2026-10-24-DUO.md`](SESSION-HANDOFF-2026-10-24-DUO.md).
> Post-submission docs are on `chore/5.10-final-submission-handoff`.

> **5.9 submitted (2026-10-02):** Health exports now exclude pauses and
> interrupted-session recovery gaps; Watch resume rebuilds the paused interval
> deadline. See
> [`SESSION-HANDOFF-2026-10-02-WORKOUT-TIMING.md`](SESSION-HANDOFF-2026-10-02-WORKOUT-TIMING.md).
> Release commit `358a46fff22866836ddd250c01de6ae3ebe6f958`, tag `v5.9`;
> [GitHub release](https://github.com/scripsweave/N4x4/releases/tag/v5.9).
> Xcode Cloud build **45** (`48df1e4d-71b3-43a1-80d6-ec1f1bb80d0e`) passed all
> three actions for that exact commit. `AppStore/submit.sh 5.9 45 --submit`
> verified **WAITING_FOR_REVIEW**, automatic release **AFTER_APPROVAL**, at
> 22:38 CEST. The pending 5.8 (44) review was canceled only after 5.9's build
> passed and became VALID; its editable version was changed to 5.9, retaining
> the listing/screenshots. Version 5.7 remains live pending Apple approval.
> Validation: **243 unit tests + 5 UI tests passed**;
> `/tmp/N4x4-5.9-final-tests.xcresult`. Generic-device Release build passed for
> phone, Watch and Live Activity, all reporting 5.9. Release tooling checks
> passed (4 tests / 18 assertions). No physical devices were connected.
> Previously saved Health records are unchanged. Submission details are on
> `chore/5.9-submission-handoff`, avoiding another main-branch Cloud upload.

> **5.8 submitted (2026-10-02; superseded by 5.9):** Quieter Watch connection recovery with a
> 30-second warning grace period and bounded synchronization retries. Release
> commit `5452a98813ab42bef2c9bd7c85d68775bc0eb2e8`, tag `v5.8`;
> [GitHub release](https://github.com/scripsweave/N4x4/releases/tag/v5.8).
> Xcode Cloud build **44** (`844f8271-5de8-44f4-add5-ba3914a0767c`) passed all
> three actions for that exact commit. `AppStore/submit.sh 5.8 44 --submit`
> verified **WAITING_FOR_REVIEW** and **AFTER_APPROVAL** at 15:04 CEST. Apple
> approval is pending; 5.7 remains live. Existing screenshots/listing retained.
> Release tooling checks passed (4 tests, 18 assertions); the existing missing
> copyright-year precheck warning was non-blocking. Physical-device timing
> validation remains open. Post-submission docs are on
> `chore/5.8-submission-handoff`, avoiding another main-branch Cloud upload.

> **Watch disconnect grace period (2026-10-01):** Gowen reports
> 5.7 delivered HR reliably apart from a few seconds and saved Health data,
> but the Watch's disconnected icon flashed during brief reachability changes.
> On `fix/watch-disconnection-grace`, passive workout disconnect warnings now
> wait for 30 continuous seconds of unreachability. Latest-only synchronization
> retries immediately and every five seconds, continuing after the warning.
> Raw reachability still gates controls; HR expiry remains ten seconds. Local,
> idle and completed workouts do not run this recovery loop. Recovery or a new
> workout resets the grace period; a monotonic clock avoids wall-clock changes.
> WatchOS owns radio reconnection; retries cannot force a connection when the
> counterpart is unreachable. The existing one-second workout tick and WC
> callbacks drive the policy, without an extra timer or queued controls.
> Calories were requested in the feedback but are not implemented here. The
> Watch currently requests energy permission but only forwards HR. A future
> change must persist/transfer its energy estimate and associate it with the
> single phone-saved workout without duplicating Health energy samples.
> See `WatchConnectionRecovery` in `Shared/WatchHeartRateStream.swift` and its
> regression tests in `N4x4Tests/HeartRateBluetoothTests.swift`.
> Validation: **16 targeted tests passed** (four new grace/retry tests plus
> existing HR delivery/lifecycle tests), `/tmp/N4x4-watch-grace-tests.xcresult`.
> iPhone/Watch Simulator build passed, `/tmp/N4x4-watch-grace-build.log`.
> `git diff --check` passed. Real-device timing/radio behavior remains untested.
> Included in 5.8; calories remain a separate future change.

> **5.7 submitted (2026-09-30):** Heart-rate samples in Apple Health exports
> and Watch startup, delivery/recovery and stale-display fixes. Release commit
> `d1acb0a`, tag `v5.7`. Xcode Cloud build **43** passed all three actions for
> that exact commit. API automation verified **WAITING_FOR_REVIEW** with
> **AFTER_APPROVAL** at 12:04 CEST; the update releases automatically after
> approval. Existing screenshots were retained. Version 5.6 is currently live.
> Post-submission docs are on `chore/5.7-submission-handoff` to avoid another
> main-branch Cloud delivery. Physical Series 11/OS 27 validation remains open.

> **Watch reliability investigation (2026-09-30):**
> `fix/watch-session-reliability` preserves the pending Health HR export work
> below and fixes confirmed Watch startup, message-ordering, delivery recovery,
> and stale-display defects. Read
> [`SESSION-HANDOFF-2026-09-30-WATCH-RELIABILITY.md`](SESSION-HANDOFF-2026-09-30-WATCH-RELIABILITY.md).
> Gowen's exact Series 11/watchOS 27
> radio behaviour still needs physical-device validation.

> **Heart rate in Health exports (2026-09-29):** On
> `feature/health-workout-heart-rate`, completed exports now attach recorded HR
> samples and expose separate Heart Rate write permission. See
> [`SESSION-HANDOFF-2026-09-29-HEALTH-HR.md`](SESSION-HANDOFF-2026-09-29-HEALTH-HR.md).
> Included in 5.7; 5.6 does not include this change.

> **5.6 submitted (2026-09-29):** Consolidated
> integration settings, persistent Health export retries, and explicit recovery
> of older History sessions. See
> [`SESSION-HANDOFF-2026-09-29-HEALTH-DEVICES.md`](SESSION-HANDOFF-2026-09-29-HEALTH-DEVICES.md).
> Xcode Cloud build **42** passed all three actions. App Store Connect is
> **Waiting for Review**, with automatic release after approval (verified
> 13:11 CEST). Release commit `0e0e60d`, tag `v5.6`. Version 5.5 is live.
> Post-submission docs live on `chore/5.6-submission-handoff` to avoid another
> main-branch Cloud delivery.


> **5.5 submitted (2026-09-27):** Adaptive Watch layouts and more resilient
> live HR delivery, with refreshed App Store screenshots. Xcode Cloud build
> **41** passed all three actions. App Store Connect is **Waiting for Review**
> with automatic release after approval. Release commit `9b154d4`, tag `v5.5`.
> Read [`SESSION-HANDOFF-2026-09-27-WATCH-HR.md`](SESSION-HANDOFF-2026-09-27-WATCH-HR.md)
> for implementation, validation and the physical-Watch test limitation.
> Submission used the API automation successfully. Post-submission docs live
> on `chore/5.5-submission-handoff` to avoid another main-branch Cloud delivery.

> **Submission automation (2026-09-25):** API authentication is configured
> on this Mac. See [`../AppStore/SUBMISSIONS.md`](../AppStore/SUBMISSIONS.md)
> for the on-demand submission command, checks and credential location.
>
> **5.4 submitted (2026-09-25):** Larger, higher-contrast workout
> target heart-rate ranges in portrait and landscape, plus an always-visible
> current-heart-rate heading and heart icon. See
> [`SESSION-HANDOFF-2026-09-25-TARGET-HR.md`](SESSION-HANDOFF-2026-09-25-TARGET-HR.md).
> Version is 5.4 in all six shipping configurations. Build 40 is Waiting for
> Review, with automatic release after approval. GitHub release/tag: `v5.4`.
> The current public release is 5.3 until Apple approves 5.4.

> **Current state (5.3, 2026-09-17):** Finish & Save, interrupted-session
> recovery, continuous review saving, complete interval timelines and safer
> Watch commands/imports. Read
> [`SESSION-HANDOFF-2026-09-17-RECOVERY.md`](SESSION-HANDOFF-2026-09-17-RECOVERY.md)
> first. The preceding investigation is in
> [`WORKOUT-COMPLETION-AUDIT-2026-09-17.md`](WORKOUT-COMPLETION-AUDIT-2026-09-17.md);
> it describes 5.2 behavior before these fixes.

> **Previous release (5.2, 2026-09-17):** landscape layouts, a larger live
> heart-rate display, and cleanup of Live Activities / interval notifications
> when workouts end. See
> [`SESSION-HANDOFF-2026-09-17-LANDSCAPE.md`](SESSION-HANDOFF-2026-09-17-LANDSCAPE.md)
> for that release. The preceding autosave release is documented in
> [`SESSION-HANDOFF-2026-09-17.md`](SESSION-HANDOFF-2026-09-17.md).
> The older handoffs below describe earlier releases.

> **Current state (4.13, pushed 2026-07-25 as `25ee1bb`):** the birthday
> easter egg's polish round — haptics, pendulum sway, room light spill, and
> the egg now firing on the user's own birthday too — is in
> [`SESSION-HANDOFF-2026-07-25.md`](SESSION-HANDOFF-2026-07-25.md). **Read
> that first**, plus the feature doc [`Birthday-Easter-Egg.md`](Birthday-Easter-Egg.md).
> It supersedes [`SESSION-HANDOFF-2026-07-23.md`](SESSION-HANDOFF-2026-07-23.md)
> (the egg's original design → Swift → 4.11), which supersedes
> [`SESSION-HANDOFF-2026-07-22b.md`](SESSION-HANDOFF-2026-07-22b.md)
> (first Mac build of 4.6/4.7, duplicate-Health-workout fix, 4.8), which
> supersedes the 2026-07-20 handoff (real-time HR release, marketing,
> release/versioning setup). The notes below are older context.
>
> **Live deadline:** the egg must be on her phone before **2 August**.

Authoritative status for resuming work. Last updated 2026-06-19.

> **Hard constraint:** none of the work below has been compiled or run. There
> was no Swift toolchain in the working environment and Xcode was unavailable.
> Everything is written and reviewed (brace-balanced, symbols cross-checked)
> but must be built in Xcode before it can be trusted. **Build the iOS app
> scheme first**, then the Watch scheme.

---

## Feature 1 — Apple Watch app + real-time HR zone feedback

**Status:** all Swift written and committed. Blocked on one-time Xcode target
setup that an agent cannot perform.

What it does: a paired Apple Watch streams live heart rate during a workout.
When the wearer drifts out of the target zone for the current interval, N4x4
nudges them back through three independent, user-togglable channels — haptic
(Watch, fired locally), voice (iPhone), visual (colour-coded HR on both
devices). HR is shown prominently whenever a Watch is streaming it.

Anti-nag design (shared pure engine, `Shared/ZoneFeedback.swift`): 60 s settling
window after each interval starts, ~10 s sustained deviation before alerting,
and at most one alert per minute.

**Before it compiles, do the Xcode setup in:**
- `docs/Watch App - Manual Xcode Steps.md` (create targets, capabilities, file
  memberships) — **with the two corrections** in
- `docs/Watch App - HR Zone Feedback Handoff.md` (watchOS **10.0** target, not
  9.0; Info.plist handling; full new-file → target-membership table).

Key commits: `Add Apple Watch app...` and `Harden Watch HR feedback...`
(the latter adds `Shared/ZoneFeedbackStyle.swift`, makes the state broadcast
reactive via Combine, and fixes a paused-countdown bug). HEAD-side ref `a0291eb`.

---

## Feature 2 — Per-modality performance logging (e.g. treadmill speed)

**Status:** Phases 1-4 complete and committed (`1a7a2fe` → `08204e9`). No Xcode
target work needed — all in existing files. Still needs a compile + UX run.

Origin: a user asked to log treadmill speeds to track progress. Generalised to
per-modality performance (speed / cadence / stroke rate / level), driven by the
modality the workout's Type picker maps to (`WorkoutType.trainingModality`).

- **Phase 1 — model/persistence/units.** `IntervalPerformance` (primary value +
  reserved `secondary`), `ModalityMetric` descriptor per modality, `WorkoutLogEntry`
  gains optional `modality` + `intervalPerformances` (old logs decode untouched).
  Speed stored canonically in km/h, converted for display. `UnitPreference`
  (System/Metric/Imperial). 6 tests.
- **Phase 2 — capture UI.** Post-workout summary "Performance" section: a
  "Set all" field stamps every work interval; a disclosure fine-tunes each;
  blank = skipped; pre-fills from the last session of the same modality. 4 tests.
- **Phase 3 — trend chart.** Per-modality "Performance Trend" card in the
  weekly-streaks sheet (session-average line). `chartXSelection` lets a tap pick
  a session; the detail card lists that session's per-interval values.
- **Phase 4 — Units control.** Measurement picker in Settings.

### One UX judgment to review on device
Phase 2 **pre-fills** the form from the last same-modality session, so a repeat
session can be saved in one tap. The risk: if the user ran different speeds and
doesn't notice, stale values get logged. If that feels wrong on device, switch
pre-fill to placeholder-only (show last values greyed, log only what's typed).

---

## Pending / fast-follows (discussed, not built)

- **Outdoor-run pace** as mm:ss min/km input (v1 treats all distance metrics as
  speed in km/h-equivalent).
- **HR-at-same-speed** overlay on the trend chart (needs accumulated Watch HR).
- **`ISSUES.md`**: #5 (timestamp drift) is already fixed; #1-4 remain open and
  cluster in the notification code — worth a dedicated pass.

## How to verify once Xcode is available
1. Build the **N4x4** (iOS) scheme. It must compile without the Watch.
2. Run the unit tests (`N4x4Tests`) — 10 new tests cover the performance model.
3. Do the Watch Xcode setup, then build the **N4x4Watch** scheme.
4. HR + zone feedback require a physical Apple Watch (Series 4+), not the Simulator.
