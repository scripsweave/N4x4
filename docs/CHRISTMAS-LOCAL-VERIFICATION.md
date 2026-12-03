# Christmas — local verification, 3 December 2026

## Dazzle iteration (after independent screenshot review)

The home ring now has cranberry/evergreen sections with narrow warm-gold
highlights, 16 alternating cranberry/gold/evergreen/warm-white bulbs with
phase-offset twinkling, and cranberry/evergreen reflections. Bulbs remain
static with Reduce Motion; Watch gets the shared gradient only. The Settings
swatch now has three distinct cranberry/evergreen/gold stripes.

Snow is 52 bounded particles in three depth layers (26 far, 18 middle, 8 near),
with frost-white radial glow and gentle horizontal sway. The completion
Apple Health card used a translucent quaternary fill: background flakes were
visible through it, including behind its links. An opaque rounded backing now
blocks those flakes without placing snow above any content.

This iteration runs the **entire unit and UI suites**, not just the two
appearance scenarios. All screenshots are refreshed, including Home and
completion pairs approximately one second apart.


Branch `feature/christmas-appearance`, base `a3cc6f6`. Local only: no push, tag,
App Store submission or upload. Xcode 27.1 (27A9275), macOS 26.7.3.
All commands explicitly used `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`
because the system default selects Command Line Tools.

## Dazzle iteration results

- Full suite: `/tmp/christmas-dazzle-tests.xcresult` — **330 passed, 0 failed,
  0 skipped: 304 unit tests + all 26 UI tests**.
- `/tmp/christmas-dazzle-release.xcresult` — unsigned Release succeeded,
  zero build errors/warnings, phone + Watch + Live Activity, all 5.17 (57).
- Full-run screenshot review found the native Picker flattened its gradient
  SF Symbol swatch to platform blue. The final swatch is a cached 21-point
  in-memory bitmap with original rendering (no bundled asset/dependency).
  Its focused persistence/capture rerun is
  `/tmp/christmas-dazzle-swatch-tests.xcresult`; its rebuilt unsigned Release
  is `/tmp/christmas-dazzle-final-release.xcresult`. The focused run passed
  **1 test, 0 failed, 0 skipped**; the final Release rebuild succeeded with
  **0 errors and 0 warnings**. This is the only app-code
  change after the full suite. Settings capture is refreshed from that rerun.

### Frame comparison: snow remains behind the Health card

Full-run Home captures are **1.160 seconds** apart; completion captures are
**1.133 seconds** apart. `frame-comparison.json` records pixel-coordinate ROIs:

- Health card interior, including both links: `(100,950)–(1100,1380)` —
  **0 changed pixels, maximum channel difference 0** across 430,000 pixels.
- Completion background gutter: **753 changed pixels** (animation continues).
- Home hero/ring region: **64,677 changed pixels** (snow/twinkle continue).

An AppKit bitmap comparison asserted that the card remained identical while
both animation regions changed. The exported PNGs are untouched simulator
captures. Visual inspection confirms flakes are cut off by the opaque card,
cranberry/evergreen ring and reflections, 16 bulbs, layered frost, and a clean
active interval screen. Watch has the static three-color palette only.

## Initial implementation results (superseded by iteration results below)

- `/tmp/christmas-final.xcresult`: **306 passed, 0 failed, 0 skipped** —
  all **304 unit tests**, Christmas persistence/natural completion UI flow and
  existing Fall persistence/paused-workout UI flow (**2 UI tests**).
- `/tmp/christmas-final-release.xcresult`: **build succeeded, 0 errors,
  0 warnings**, unsigned iPhone + Watch + Live Activity Release.
- `test-results.json` and `build-results.json` in `christmas-verification/`
  retain xcresult summary evidence. Earlier failed runs remain documented below.

## Implementation

Existing AppAppearance storage/environment/Watch/Live Activity architecture.
Default and Fall raw values are retained; missing/unknown values stay Standard
(displayed as Default). Christmas is opt-in and does not consult the date.
Shared phase roles are gold, cranberry, evergreen and frost; dark evergreen
cards retain the original dark page background. HR zone colors are unchanged.
Accent text contrast against the lightest Christmas surface is respectively
9.95, 4.65, 5.13 and 13.30 to 1. A unit test checks all four roles against all
three surfaces at the AA 4.5:1 threshold. Existing neutral text is unchanged.

Snow uses a bounded 52-flake Canvas at at most 24 fps. Position derives from
absolute time (no accumulating particles or frame delta). Snow/bulb timelines
pause outside active scene phase. Views are decorative and ignore hit testing
and accessibility. Only idle Home and completion instantiate snowfall; the
active and paused interval screen never does. Completion reuses the existing
finite confetti animation with three festive colors. Reduce Motion constructs
static frost and static bulbs instead of any festive timeline or confetti. Watch and Live
Activity compile only the shared palette, with no particle implementation.

## Commands and evidence

All logs and xcresults remain locally under `/tmp/christmas-*`. Reproduction:

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
xcodebuild test -project N4x4.xcodeproj -scheme N4x4 \
  -destination 'platform=iOS Simulator,id=8220E986-20F3-4E21-85BA-74E3DAF5DE48' \
  -parallel-testing-enabled NO -derivedDataPath /tmp/n4x4-christmas-build \
  -resultBundlePath /tmp/christmas-dazzle-tests.xcresult \
  CODE_SIGNING_ALLOWED=NO
xcodebuild build -project N4x4.xcodeproj -scheme N4x4 -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath /tmp/n4x4-christmas-release \
  -resultBundlePath /tmp/christmas-dazzle-release.xcresult CODE_SIGNING_ALLOWED=NO
```

The Release scheme builds the iPhone app, embedded Watch app and Live Activity.
Built Info.plist values for all three bundles are **5.17 (57)**, matching all six
shipping project configurations. Watch simulator executable is built by the
phone scheme and installed on the 40 mm SE, watchOS 26.5, for its capture.

TDD history: `/tmp/christmas-red.xcresult` failed compilation before the
Christmas enum case and motion policy existed (no tests executed). The first
implemented run `/tmp/christmas-tests.xcresult` recorded 303 unit passes and
one UI failure. A repeat `/tmp/christmas-ui-retry.xcresult` reproduced that
UI assertion. Swatch Labels hid the native picker selection from its accessible label/value.
Checking both alone still failed in `/tmp/christmas-final-tests.xcresult`
(304 unit passes, two UI failures). The persisted plist correctly contained
Christmas; the picker now explicitly exposes its selected title as its
accessibility value, and both tests read label plus value.
These are retained failures, not reported as passing runs. Final verification
also includes a darker palette refinement and its extra contrast regression.

The accessibility correction passed all 306 tests in
`/tmp/christmas-verified-tests.xcresult`. Screenshot inspection then aligned the
glint with the chrome rim and gave the burst an explicit full-size, clipped
container. The capture test now allows an eight-second workout to complete
naturally rather than skipping work. The final commands above verify these
layout corrections. `/tmp/christmas-layout-tests.xcresult` passed 306 tests;
`/tmp/christmas-capture-tests.xcresult` passed the one focused UI flow after
adding a one-second test-only settling delay. Its settled capture exposed
confetti positions sampled at the sheet’s initial width. The final change
stores normalized horizontal positions, preserving distribution as the sheet
expands. The final run above verifies that change and supplies all phone captures.

## Screenshots and limitations

Screenshots are real simulator captures in `christmas-verification/`:
`home.png`, `home-second-frame.png`, `settings.png`, `active-workout.png`,
`completion.png`, `completion-second-frame.png`, and `watch-home.png`. Phone captures use a deliberately short eight-second,
one-work-interval fixture to exercise natural completion. The Watch uses existing DEBUG `-demoState home` and
`-appAppearanceRaw christmas`; no physical Watch or HR sensor is claimed.

Physical WatchConnectivity delivery, Lock Screen/Dynamic Island presentation,
energy measurements and real-device animation performance remain hardware
checks. Frame rate and particle count are bounded by design; no Instruments
CPU/energy measurement was performed. Reduce Motion gating is unit tested;
no full VoiceOver or Dynamic Type audit is claimed. The final native picker preserves its three-color swatch using an original-rendering
image rather than relying on gradient symbol styles.
The requested November Fall handoff filename is absent from the base checkout.

## Changed files

- `N4x4/N4x4LiveActivityAttributes.swift`: shared Christmas roles and motion policy.
- `N4x4/HomeWorkoutRedesign.swift`: idle snow, static frost and start-ring glint.
- `N4x4/SessionDetailViews.swift`: completion decoration behind content.
- `N4x4/TimerView.swift`: reusable confetti color input and size-independent positions; old colors unchanged.
- `N4x4/SettingsSubpages.swift`: picker swatches, explicit accessible selection, copy.
- `N4x4/SettingsView.swift`: Christmas search terms.
- `N4x4Tests/N4x4Tests.swift`: persistence, palette, contrast, motion and zone tests.
- `N4x4UITests/N4x4UITests.swift`: Christmas flow/captures, native picker value check.
- `N4x4.xcodeproj/project.pbxproj`: 5.17 (57), six shipping configurations.
- `AppStore/release-notes-5.17.txt`, `AppStore/review-notes-5.17.txt`.
- This verification document, `SESSION-HANDOFF-2026-12-03-CHRISTMAS.md`,
  `SESSION-HANDOFF.md`, and `christmas-verification/` evidence.

Initial visual review (before independent review found Health card bleed-through):
Home snow is visible and the glint follows the chrome rim;
the active workout has no snowfall; the settled completion screen shows snow
and a distributed gold/red/green burst behind readable content. Settings shows
Christmas and its swatch, and the 40 mm Watch shows the shared palette without
particles. All simulators booted for this work were shut down at completion.
`git diff --check` passed.
