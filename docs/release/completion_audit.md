# Ship Readiness Audit

Current status: Not yet final-shippable.

This project is now structured as a shippable vertical slice candidate, not a full commercial-length campaign. The intended release scope is three 3-5 minute handcrafted stages with a boss encounter in each stage, a complete menu shell, persistent settings, checkpoint restarts, and source-controlled generated raster assets.

## Verified By Automation

- `tools/run_ship_checks.ps1` is the default automated release gate.
- Python static tests validate scene references, UI contracts, combat contracts, expanded pacing scale, generated asset references, export configuration, and documentation coverage.
- The static suite currently includes 44 tests, including gates that require HealthPickup, Spike, and BossGate nodes to use transparent generated/derived PNG art instead of primary Polygon2D placeholders, and require scannable ProgressBar HUD state for player health, boss health, and boss posture.
- Godot import and scene load checks verify `res://scenes/main.tscn` and all three level scenes instantiate without forbidden diagnostics.
- Godot smoke tests cover runtime shell wiring, menu and overlay flow, level progression, combat interactions, boss defeat signals, settings persistence, and `tests/godot/progression_smoke.gd` boss-gate-to-exit progression for all three levels (`--script tests/godot/progression_smoke.gd`).
- Flow smoke now verifies that Level 1, Level 2, and Level 3 each open a chapter briefing before gameplay resumes, including the confirmation path from briefing to player control.
- Godot route playtest audit covers authored route structure for all three levels: start/checkpoint/BossGate/BossArenaTrigger/boss/Exit ordering, encounter density, HealthPickup count, Spike count, platform count, and route length (`--script tests/godot/route_playtest_audit.gd`).
- Optional visual smoke: `.\tools\run_ship_checks.ps1 -IncludeVisualSmoke` records the main menu plus all three level start frames with Godot `--write-movie`, writing `.cache/visual_smoke/main_menu00000000.png`, `.cache/visual_smoke/level_0100000000.png`, `.cache/visual_smoke/level_0200000000.png`, and `.cache/visual_smoke/level_0300000000.png` for quick rendered-art inspection. This capture blocks script errors and error logs; renderer teardown warnings from the windowed capture path remain manual review items when the frames are present and non-empty.
- Export-inclusive gate: Godot 4.6.3 export templates are installed locally, and `.\tools\run_ship_checks.ps1 -IncludeExport` has produced `builds/windows/samurai_vertical_slice.exe`.
- Package smoke: the export-inclusive gate launches `builds/windows/samurai_vertical_slice.exe --headless --quit-after 1` and verifies the exported package can start and exit cleanly.

## Playable Scope

- Level 1: Broken Mountain Village, 12-platform route, 10 basic guards, 3 checkpoints, 3 pickups, Bandit Captain boss encounter near the final third.
- Level 2: Cursed Mountain Shrine, 13-platform route, 12 mixed guard/spearman enemies, 3 checkpoints, 3 pickups, Shrine Guardian boss encounter near the final third.
- Level 3: Neon Ukiyo-e Castle Night, 14-platform route, 14 mixed guard/spearman enemies, 3 checkpoints, 4 pickups, Cursed Warlord boss encounter near the final third.
- Core combat includes movement, jump, dash, attack, guard/parry, posture break, execution, hit sparks, screen feedback, and styled HUD bars for player health, boss health, and boss posture.
- Each stage now opens with a short chapter card naming the chapter, location, objective, and boss threat: Broken Mountain Village / Bandit Captain, Cursed Mountain Shrine / Shrine Guardian, and Neon Ukiyo-e Castle Night / Cursed Warlord.

## Asset Scope

- Player, enemy, boss, combat VFX, UI key art, result art, and level backdrops are referenced from `assets/generated/`.
- Playable interactables now include generated/derived transparent PNG art for health pickups, spike hazards, and theme-colored boss gate seals under `assets/generated/interactables/`.
- The in-game Credits/About panel states that the project is an original samurai action platform vertical slice and that art assets are generated raster assets committed in the repo.
- Store screenshots and any public capsule art still need human review before upload.

## Remaining Ship Blockers

- Manual full playthrough: a tester must complete Level 1, Level 2, and Level 3 from a fresh launch and confirm each stage lands in the 3-5 minute target for a cautious first-time player.
- Manual evidence: complete `docs/qa/manual_playthrough_report.md` against the exported package, including level timings, boss results, deaths, settings persistence, soft-lock checks, missing-art checks, and final PASS/FAIL release decision.
- Interactive package smoke: launch the built executable normally and repeat the start menu, Credits/About, pause/settings, checkpoint restart, boss fight, and victory checks.

## Release Decision

Call this build ready for external demo review only after:

- The default automated gate passes.
- The export-inclusive gate passes.
- The exported package headless smoke passes.
- `docs/qa/manual_playthrough_report.md` is completed with a PASS decision.
- Manual full playthrough passes without soft-locks, missing art, unreadable attacks, or broken restart/menu flow.
- The QA routine in `docs/qa/ship_test_routine.md` has no open fail conditions.
