# Manual Playthrough Report

Use this report for the final human release candidate pass. One completed report is required before calling the vertical slice ready for public demo review.

## Build Under Test

- Build path:
- Commit or worktree revision:
- Tester:
- Date:
- Input device:
- Display mode:
- Settings profile tested:

## Required Setup

- Run `tools/run_ship_checks.ps1`.
- Run `tools/run_ship_checks.ps1 -IncludeExport`.
- Launch `builds/windows/samurai_vertical_slice.exe` normally, not only through headless smoke.
- Start from the main menu with no debug tools.

## Full Run Timing

Record time from gaining player control to reaching the next level transition or final victory result.

| Level | Target | Actual Time | Boss Result | Deaths | Checkpoint Restarts | Pass/Fail | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Level 1 | Target: 3-5 minutes |  |  |  |  |  |  |
| Level 2 | Target: 3-5 minutes |  |  |  |  |  |  |
| Level 3 | Target: 3-5 minutes |  |  |  |  |  |  |

## Menu And Settings Evidence

| Check | PASS | FAIL | Notes |
| --- | --- | --- | --- |
| Start menu launches from package build |  |  |  |
| Controls menu opens and returns |  |  |  |
| Credits/About opens and returns |  |  |  |
| Pause resumes gameplay |  |  |  |
| Restart checkpoint works |  |  |  |
| Restart level works |  |  |  |
| Return to main menu works |  |  |  |
| Settings Persistence works after relaunch |  |  |  |

## Combat And Boss Evidence

| Check | PASS | FAIL | Notes |
| --- | --- | --- | --- |
| Player attack has visible slash/readable out-animation |  |  |  |
| Dash cooldown is readable |  |  |  |
| Guard/parry/posture break are understandable |  |  |  |
| Basic guard does not jitter across unreachable platforms |  |  |  |
| Spearman reach and facing are readable |  |  |  |
| Boss telegraph/active/recovery windows are readable |  |  |  |
| Boss gate closes and opens correctly |  |  |  |
| Boss cannot damage player after boss death |  |  |  |

## Visual And Ship-Blocking Defects

Mark any issue in this section as a release blocker until fixed or explicitly accepted.

| Check | PASS | FAIL | Evidence / Location |
| --- | --- | --- | --- |
| No Soft-lock in any level |  |  |  |
| No Missing Art or placeholder texture |  |  |  |
| No Unreadable Attack that causes unavoidable damage |  |  |  |
| No UI text overlap or clipped controls |  |  |  |
| No debug overlay or test-only label visible |  |  |  |
| Final victory and defeat flows are usable |  |  |  |

## Screenshots And Capture

- Menu screenshot:
- Level 1 screenshot:
- Level 2 screenshot:
- Level 3 screenshot:
- Boss screenshot:
- Short gameplay clip:

## Release Decision

Choose one:

- PASS: Ready for external demo review.
- FAIL: Do not ship; blockers are listed below.

Open blockers:

- 

Follow-up tuning notes:

- 
