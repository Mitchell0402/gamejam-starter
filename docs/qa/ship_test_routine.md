# Samurai Vertical Slice Ship Test Routine

This routine is the release gate for the three-level samurai action platformer vertical slice. Run it before calling a build shippable, and record any fail condition as a bug to fix before export.

Fill out `docs/qa/manual_playthrough_report.md` during the final package playthrough. The report is the required timing and human-feel evidence for the 3-5 minute level target, boss readability, restart flow, and release decision.

## Automated Smoke

Run from the project root:

Script path: `tools/run_ship_checks.ps1`.

```powershell
.\tools\run_ship_checks.ps1
```

Expanded form:

```powershell
# Standard form: python -m unittest discover tests -v
$env:PYTHONDONTWRITEBYTECODE='1'
& 'C:\Users\Mitchell\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe' -m unittest discover tests -v
```

Run Godot import and scene load checks with the local console executable:

```powershell
$root = (Resolve-Path .).Path
& 'C:\Users\Mitchell\Documents\Godot\Godot_v4.6.3-stable_win64_console.exe' --headless --path $root --import
& 'C:\Users\Mitchell\Documents\Godot\Godot_v4.6.3-stable_win64_console.exe' --headless --path $root 'res://scenes/main.tscn' --quit-after 1
& 'C:\Users\Mitchell\Documents\Godot\Godot_v4.6.3-stable_win64_console.exe' --headless --path $root --script tests/godot/runtime_smoke.gd
& 'C:\Users\Mitchell\Documents\Godot\Godot_v4.6.3-stable_win64_console.exe' --headless --path $root --script tests/godot/flow_smoke.gd
& 'C:\Users\Mitchell\Documents\Godot\Godot_v4.6.3-stable_win64_console.exe' --headless --path $root --script tests/godot/combat_smoke.gd
& 'C:\Users\Mitchell\Documents\Godot\Godot_v4.6.3-stable_win64_console.exe' --headless --path $root --script tests/godot/settings_smoke.gd
& 'C:\Users\Mitchell\Documents\Godot\Godot_v4.6.3-stable_win64_console.exe' --headless --path $root --script tests/godot/progression_smoke.gd
& 'C:\Users\Mitchell\Documents\Godot\Godot_v4.6.3-stable_win64_console.exe' --headless --path $root --script tests/godot/route_playtest_audit.gd
```

Pass when the Python suite reports zero failures, Godot logs no `SCRIPT ERROR` or `ERROR:` lines, and `tests/godot/runtime_smoke.gd`, `tests/godot/flow_smoke.gd`, `tests/godot/combat_smoke.gd`, `tests/godot/settings_smoke.gd`, `tests/godot/progression_smoke.gd`, and `tests/godot/route_playtest_audit.gd` print passed messages.

`tests/godot/progression_smoke.gd` directly instantiates all three levels, triggers each boss arena, verifies the boss gate locks, applies lethal boss damage, verifies the gate unlocks, and triggers the exit to confirm `level_completed` emits for Level 1, Level 2, and Level 3.

`tests/godot/route_playtest_audit.gd` directly instantiates all three levels and audits the authored route structure: player start, checkpoints, encounter density, pickups, spikes, boss gate, boss trigger, boss placement, and exit ordering. It is a structural playtest gate, not a replacement for the manual full playthrough below.

To include a Windows export attempt after the automated smoke checks, run:

```powershell
.\tools\run_ship_checks.ps1 -IncludeExport
```

To also capture rendered PNG sequences for visual smoke review, run:

```powershell
.\tools\run_ship_checks.ps1 -IncludeVisualSmoke
```

Review `.cache/visual_smoke/main_menu00000000.png`, `.cache/visual_smoke/level_0100000000.png`, `.cache/visual_smoke/level_0200000000.png`, and `.cache/visual_smoke/level_0300000000.png`. Confirm the menu background, title, buttons, controls hint, and all three level opening frames are visible, readable, and non-placeholder. Visual smoke fails on script errors and error logs; renderer teardown warnings from Godot's windowed capture path should be reviewed manually alongside the non-empty frames.

## Main Menu

1. Launch `res://scenes/main.tscn`.
2. Confirm the start menu appears over the generated mountain village key art.
3. Confirm Start enters gameplay, Settings opens the settings panel, Controls opens the controls panel, Credits opens the credits/about panel, and Quit does not appear during a web/export smoke run unless the target supports closing.
4. Return from Settings, Controls, and Credits without losing focus or locking input.
5. Start a new run and confirm Chapter I appears with the Broken Mountain Village location, objective text, and Bandit Captain threat before player control begins.

## Pause And Settings

1. During gameplay, press `Esc`.
2. Confirm Pause appears and gameplay stops responding to movement.
3. Resume and confirm gameplay continues.
4. Open Settings from Pause and adjust master volume, music, SFX, fullscreen, camera shake, and screen flash toggles.
5. Return to gameplay, pause again, then test Restart Checkpoint, Restart Level, and Main Menu.

## Level 1

1. Start a new run and play through Broken Mountain Village.
2. Confirm movement, jump, dash, attack, guard, parry, and execute all respond.
3. Fight basic guards and verify slash, hit spark, parry spark, and posture break VFX are visible.
4. Trigger the checkpoint and take enough damage to die; restart from checkpoint and confirm health resets.
5. Enter the Bandit Captain arena, verify the boss gate closes, defeat the boss, and confirm the exit can be reached.

## Level 2

1. Confirm the Cursed Mountain Shrine backdrop loads and the level begins after Level 1.
2. Confirm Chapter II appears with the Cursed Mountain Shrine location, objective text, and Shrine Guardian threat before player control begins.
3. Fight at least one basic guard and the Ashigaru Spearman.
4. Verify the spearman's longer reach is readable, its hitbox faces the correct direction, and it does not attack from the wrong side.
5. Confirm platform enemies do not jitter left/right when the player stands on a higher or lower platform.
6. Defeat Shrine Guardian and confirm the HUD boss panel clears after the fight.

## Level 3

1. Confirm the Neon Ukiyo-e Castle Night backdrop loads after Level 2.
2. Confirm Chapter III appears with the Neon Ukiyo-e Castle Night location, objective text, and Cursed Warlord threat before player control begins.
3. Clear the mixed guard and spearman encounters without unavoidable damage.
4. Check that the checkpoint before the final arena is reachable.
5. Trigger Cursed Warlord, survive phase two, and defeat the boss.
6. Reach the final exit and confirm the victory state appears with restart/menu options.

## Boss Checklist

For each boss, verify:

- Boss name, health, and posture appear in the HUD.
- Boss health and posture bars update during damage, parry, and posture break states, and remain readable over each arena backdrop.
- Arena gate enables when the fight starts and disables after victory.
- Telegraph, active, and recovery windows are visually readable.
- Parry applies posture damage.
- Posture break creates the gold VFX and allows execution.
- Death clears combat state and does not leave an invisible hitbox.

## Combat Feel Checklist

- Basic attack animation shows a visible slash and does not cancel into unlimited hits.
- Dash is fast, short, and has a readable cooldown.
- Guard reduces or blocks damage.
- Parry timing feels strict but understandable.
- Player health bar updates immediately after taking damage or collecting health pickups.
- Enemy hit reactions show red flash plus hit spark.
- Camera shake is noticeable but not nauseating when enabled.
- Camera shake and screen flash settings can reduce visual intensity.

## Fail Conditions

Do not ship a build if any of these occur:

- Any scene load logs a `SCRIPT ERROR` or `ERROR:`.
- Any required generated asset is missing or displays as a placeholder.
- Player can soft-lock outside the camera bounds or behind a boss gate.
- Pause, defeat, victory, restart, or main menu buttons stop responding.
- A chapter briefing is missing, shows the wrong stage/Boss, or fails to release control after confirmation.
- A boss can damage the player after death or after the arena is cleared.
- An enemy jitters in place because it is chasing across an unreachable platform band.
- The three levels cannot be completed in order from a fresh launch.

## Release Pass Criteria

The vertical slice passes this routine when:

- Automated Smoke passes.
- `docs/qa/manual_playthrough_report.md` is completed for the exported package build.
- A fresh playthrough reaches victory through Level 1, Level 2, and Level 3.
- Each level takes roughly 3-5 minutes for a first-time tester who explores cautiously.
- Every boss is defeatable without debug tools.
- Menus, pause, settings, controls, credits/about, death restart, level restart, checkpoint restart, and victory return flow all work.
- All final player, enemy, boss, combat VFX, and backdrop assets referenced by playable scenes are imagegen-generated or derived from imagegen outputs.
