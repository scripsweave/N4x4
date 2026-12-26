# N4x4 5.19 (59) — interface clarity and accessibility

Branch `release/5.19`, based on `3bb33b5` (v5.18). The owner asked for every
finding of a simulator design review to be fixed and shipped.

## Changed

- Home: heart-rate source and work target before START; plan in an opaque card.
- Minimized workout: ring shows the countdown and returns to the workout.
- Paused: dimmed ring, PAUSED label, prominent RESUME.
- Zone bar: neutral scale; target turns green in zone; cue words debounced 3 s.
- Onboarding: starting-experience step (2/3/4 rounds); no second notification
  request; VO₂ goal only with Apple Health; one "Skip" label; aligned rows.
- Copy: cool-down corrected to the real 3-minute default; the warm-up tip now
  matches the 5-minute default; the unsourced "health experts" claim is gone.
- Summary: results, comparison and charts first; Apple Health last; interval
  cards measured instead of a fixed 400 pt frame.
- Accessibility: text styles across History, summary, Guide and Home; calendar
  labels; 44 pt month arrows; Watch heart respects Reduce Motion.
- Large phones in landscape use the compact two-column layout. They are regular
  width but too short for the panes, which clipped the workout's BPM card.
- History calendar uses `Grid`; `LazyVGrid` let the last week leave the card.
- Guide header is a safe-area inset, so larger text no longer covers content.
- Tests: `-disableSeasonalShows` keeps UI tests independent of the calendar.
- `AppStore/submit.sh` sets a UTF-8 locale (it failed under a C locale).

Timing, zone thresholds, recording and Health export are unchanged.

## Verification

316 unit tests, 31 UI tests (iPhone 18 Pro, iOS 27.0), six release-tool tests and
the generic-device Release build (5.19 / 59) pass on the final code.

Checked by screenshot in simulators: iPhone SE (3rd generation, iOS 26.5) at
normal and Accessibility L text; iPhone 18 Pro; iPhone 18 Pro Max landscape;
iPhone Duo closed (Home only); Watch SE 40 mm (home, workout). The two-pane
layout was checked on an iPad mini canvas, not on an unfolded Duo.

**Not verified:** physical iPhone, Watch or heart-rate hardware, VoiceOver by
ear, and an unfolded iPhone Duo.

