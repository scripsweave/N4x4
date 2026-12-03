# N4x4 5.17 (57) — optional Christmas appearance

Local implementation on `feature/christmas-appearance`, based on `a3cc6f6`.
Owner authorized implementation on 3 December 2026. No push, tag, upload or
submission is authorized in this worktree. Parent handles independent review
and release. 5.16 remains the live release per task context.

Christmas extends the existing AppAppearance enum, persisted preference,
environment, Watch payload/cache and Live Activity content state. No new theme
system, dependency, asset, permission or workout behavior. Default remains the
original Standard appearance; unknown stored values still resolve to Standard.

On iPhone, idle Home has 38 drifting snowflakes and a slow warm-gold ring glint.
Completion has snow and a single festive burst using the existing confetti view.
Active/paused interval screens have no snow. Reduce Motion removes the festive
animation views and displays static frost instead. Watch and Live Activity use
only the shared palette. Heart-rate status colors are untouched.

Read [local verification](CHRISTMAS-LOCAL-VERIFICATION.md) for exact commands,
results, screenshots and remaining hardware limitations. The requested
`SESSION-HANDOFF-2026-11-10-FALL-COLORS.md` was absent from the base checkout;
`FALL-COLORS-LOCAL-VERIFICATION.md` supplied the implementation/release history.

All six shipping Debug/Release configurations and the built app, Watch app and
Live Activity bundles report 5.17 (57). Store/review notes are prepared locally.

Validation: 304 unit + 2 UI tests passed (306 total, zero failed/skipped).
Unsigned Release builds passed with zero build errors/warnings. Five simulator
screenshots and machine-readable result summaries are committed under
`docs/christmas-verification/`. Hardware delivery/performance checks remain
explicit limitations, not release claims.
