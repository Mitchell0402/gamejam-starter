# Release Checklist

This checklist turns the vertical slice into a candidate build. Complete it before sharing a public download or store page.

## Build Inputs

- Open the project root in Godot 4.6: `C:\Users\Mitchell\.codex\worktrees\dc55\gamejam-starter`.
- Confirm `project.godot` uses `res://scenes/main.tscn` as the main scene.
- Confirm `export_presets.cfg` contains the Windows preset and targets `builds/windows/samurai_vertical_slice.exe`.
- Confirm final result key art, player art, enemy art, boss art, VFX, and backdrops are present under `assets/generated/`.

## Automated Gate

Run:

Script path: `tools/run_ship_checks.ps1`.

```powershell
.\tools\run_ship_checks.ps1
```

Expanded form:

```powershell
$env:PYTHONDONTWRITEBYTECODE='1'
& 'C:\Users\Mitchell\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe' -m unittest discover tests -v
```

Run Godot smoke:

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

Pass only with zero Python failures, no Godot `SCRIPT ERROR` or `ERROR:` lines, and passed messages from `tests/godot/runtime_smoke.gd`, `tests/godot/flow_smoke.gd`, `tests/godot/combat_smoke.gd`, `tests/godot/settings_smoke.gd`, `tests/godot/progression_smoke.gd`, and `tests/godot/route_playtest_audit.gd`.

`tests/godot/progression_smoke.gd` verifies the three playable levels at the level-script boundary: boss arena trigger, boss gate lock, boss defeat signal, gate unlock, exit trigger, and `level_completed` emission.

`tests/godot/route_playtest_audit.gd` verifies the authored playtest route for all three levels: start-to-checkpoint spacing, encounter density, pickups, spikes, boss gate ordering, boss trigger placement, and exit placement.

## Manual QA

- Run the full routine in `docs/qa/ship_test_routine.md`.
- Fill out `docs/qa/manual_playthrough_report.md` against the exported package, including per-level timing, deaths, boss result, restart checks, and the final PASS/FAIL release decision.
- Complete Level 1, Level 2, and Level 3 from a fresh launch.
- Verify victory and defeat result screens show generated key art and usable restart/menu flow.
- Verify Credits/About opens from the main menu and states the generated-asset, original vertical slice scope.
- Verify settings persist after relaunch.
- Verify pause cannot soft-lock gameplay during boss fights.

## Export

Use the local Godot console executable:

```powershell
New-Item -ItemType Directory -Force -Path builds\windows | Out-Null
& 'C:\Users\Mitchell\Documents\Godot\Godot_v4.6.3-stable_win64_console.exe' --headless --path . --export-release 'Windows Desktop' 'builds/windows/samurai_vertical_slice.exe'
```

If export templates are missing, install Godot 4.6 export templates from the Godot editor before retrying.

The same export attempt can be included after the automated gate with:

```powershell
.\tools\run_ship_checks.ps1 -IncludeExport
```

This also launches the exported executable with `--headless --quit-after 1` as an automated package smoke check.

Optional local visual smoke:

```powershell
.\tools\run_ship_checks.ps1 -IncludeVisualSmoke
```

This records the main menu and the three level start frames with Godot `--write-movie`; inspect `.cache/visual_smoke/main_menu00000000.png`, `.cache/visual_smoke/level_0100000000.png`, `.cache/visual_smoke/level_0200000000.png`, and `.cache/visual_smoke/level_0300000000.png` before capturing final store screenshots. Visual smoke blocks script errors and error logs; renderer teardown warnings in this windowed capture path should be reviewed manually rather than treated as screenshot failure when the frames are present and valid.

## Package Smoke

- Launch `builds/windows/samurai_vertical_slice.exe`.
- Confirm the start menu appears.
- Open Credits, return to menu, start a run, pause, open settings, return to menu, and start again.
- Play until at least the first checkpoint and verify restart works.
- Confirm no missing textures, placeholder icons, or debug overlays appear.

## Store Page Assets

- Capture at least five screenshots: menu, Level 1, Level 2, Level 3, and a boss fight.
- Capture one short gameplay clip showing movement, dash, attack, parry, and one boss.
- Use the generated victory key art as temporary capsule/key art only after checking that it contains no text, logos, or third-party IP.

## Known Non-Goals

- This vertical slice is not a full commercial-length campaign.
- It does not include roguelite procedural generation, equipment progression, localization, or platform achievements.
- It is intended as an initial shippable chapter/demo with three polished handcrafted levels.
