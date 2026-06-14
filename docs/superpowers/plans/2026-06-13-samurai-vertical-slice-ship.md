# Samurai Vertical Slice Ship Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn the current Godot 4.6 project into a short, polished, store-ready three-level samurai action-platformer with full menus, bosses, generated art, and a complete test routine.

**Architecture:** Keep the project as a small Godot game with scene-driven content and focused scripts. `Main` owns global flow, levels own level events, actors own movement/combat, and reusable components own health/hitbox/hurtbox/posture behavior.

**Tech Stack:** Godot 4.6 GDScript, existing scene/resources layout, imagegen-created raster art copied into `assets/generated/`, Python unittest static validation, Godot headless smoke tests.

---

## Product Direction

The game should feel like a fast, side-scrolling samurai action game with original art and mechanics inspired by the speed/readability of modern action platformers. Do not copy protected characters, names, maps, UI, or enemy designs from any existing game.

The three levels should be a visual and mechanical escalation, with each level lasting **3-5 minutes** for a first-time player and the full game lasting about **12-18 minutes** including retries and boss attempts:

1. **Broken Mountain Village:** grounded tutorial zone, ruined homes, muddy road, bamboo, bandits, ashigaru, and a bandit captain mini-boss.
2. **Cursed Mountain Shrine:** darker shrine/temple zone, lanterns, torii, monks, yokai influence, traps, vertical platforming, and a corrupted shrine guardian boss.
3. **Neon Ukiyo-e Castle Night:** climactic stylized castle-town zone, curse-light neon, masked assassins, elite guards, and the final cursed warlord boss.

The core identity is **katana flow combat**:

- Fast ground/air movement.
- Dash for repositioning and evasion.
- Three-hit light attack chain.
- Timed guard/parry.
- Enemy posture/guard break.
- Execution finisher on broken enemies.
- Strong hit pause, camera shake, slash effects, and sound feedback.

## File Structure Targets

Create or evolve these systems:

- `scripts/main/game_manager.gd`: app flow, menu states, pause/settings/result overlays, level loading, run state.
- `scripts/combat/posture.gd`: posture meter, recovery, broken state, execution eligibility.
- `scripts/combat/combat_events.gd`: optional autoload-style signal hub only if direct signals become tangled.
- `scripts/player/player_controller.gd`: movement, attack chain, dash, guard/parry, execution, checkpoint respawn.
- `scripts/enemies/`: split enemy behaviors into reusable base plus enemy-specific scripts.
- `scripts/ui/`: start menu, pause menu, settings menu, HUD, result panels, remap/help copy.
- `scripts/levels/`: level event script, checkpoint, hazards, pickups, exit, camera zones.
- `scenes/levels/`: final three playable scenes with distinct mechanics and generated art.
- `assets/generated/`: committed imagegen outputs used by scenes and UI.
- `assets/generated/manifest.md`: tracked list of every generated asset, prompt purpose, status, and in-game usage.
- `tests/test_ship_static.py`: static contract checks for scenes, inputs, scripts, and asset references.
- `tests/godot_smoke/`: temporary runner templates or generated smoke runners for runtime validation.

Avoid broad rewrites. Preserve existing working MVP behavior while replacing placeholder content with polished systems.

## Milestone 1: Game Shell and UX

- [ ] Add input actions: `pause`, `guard`, `interact`, `ui_cancel`, `ui_accept`, plus gamepad-friendly equivalents where practical.
- [ ] Convert `Main` into a state machine: `MENU`, `PLAYING`, `PAUSED`, `SETTINGS`, `LEVEL_CLEAR`, `DEFEAT`, `VICTORY`.
- [ ] Build full start menu with title art, Start, Settings, Controls, Quit.
- [ ] Build pause menu with Resume, Restart Checkpoint, Restart Level, Settings, Main Menu.
- [ ] Build settings page with master/music/sfx volume sliders, fullscreen toggle, camera shake toggle, screen flash toggle.
- [ ] Build controls page with keyboard controls text and gamepad hints.
- [ ] Persist settings with `user://settings.cfg`; load defaults when missing or corrupt.
- [ ] HUD must show health, posture/guard status, level name, defeated enemies, and contextual prompt text.
- [ ] Add scene transitions: fade in/out between menu and levels, level clear, death, victory.

Acceptance:

- Starting the project lands on the start menu.
- Player can start the game, pause/resume, adjust settings, restart from death, and return to menu.
- Settings persist after relaunch.
- No UI text overlaps at 1280x720, 1920x1080, and a narrow 960x540 window.

## Milestone 2: Samurai Combat Core

- [ ] Add player guard/parry:
  - Holding guard reduces or blocks frontal damage.
  - Pressing guard in a short timing window before an enemy strike triggers parry.
  - Parry deals posture damage and briefly freezes time.
- [ ] Add posture:
  - Player and enemies can have posture.
  - Enemy posture fills from attacks/parries.
  - Broken enemies enter a vulnerable state.
  - Broken enemies can be executed with `attack` or `interact` at close range.
- [ ] Improve attack chain:
  - Three-hit combo with distinct timing and hitbox windows.
  - Allow buffered next attack near the end of recovery.
  - Prevent unlimited button-mash overlap.
- [ ] Improve enemy attacks:
  - Enemies telegraph before attacking.
  - Attack has startup, active, recovery.
  - Attack hitbox is enabled only during active frames.
- [ ] Add combat feedback:
  - Slash visual effect.
  - Hit spark.
  - Parry spark.
  - Hit pause.
  - Camera shake.
  - Enemy flash/knockback.
  - Distinct sounds for swing, hit, parry, break, execute, hurt.

Acceptance:

- Basic enemy can be killed by attacks or broken by parry/posture.
- Player can beat a guard without taking damage by timing parries.
- Mistimed guard is weaker than parry and still has risk.
- Combat remains readable with 2-3 enemies on screen.

## Milestone 3: Enemies, Bosses, and Encounters

- [ ] Create enemy base behavior with patrol, aggro, attack state, stun, posture break, death.
- [ ] Enemy 1: **Bandit Swordsman** for Level 1.
  - Simple patrol and one katana slash.
  - Teaches dodge and basic attack.
- [ ] Enemy 2: **Ashigaru Spearman** for Level 1/2.
  - Longer reach, clear thrust telegraph.
  - Teaches parry timing.
- [ ] Enemy 3: **Shrine Monk** for Level 2.
  - Slow heavy strike or short projectile charm.
  - Higher posture.
- [ ] Enemy 4: **Masked Assassin** for Level 3.
  - Faster dash-in attack and retreat.
  - Lower health, high pressure.
- [ ] Level 1 boss: **Bandit Captain**.
  - Larger swordsman with two telegraphed attacks and a posture break vulnerability.
  - Functions as the first real parry/execution check.
- [ ] Level 2 boss: **Shrine Guardian**.
  - Heavy corrupted guardian with slam, sweep, and punishable recovery.
  - Arena teaches spacing and hazard awareness.
- [ ] Level 3 final boss: **Cursed Warlord**.
  - Two phases by health threshold.
  - Uses slash, thrust, and punishable heavy attack.
  - Ends the game with a short victory panel and generated ending art.

Acceptance:

- Every enemy has readable telegraph, active attack window, hurt response, death response.
- Every level has a designed encounter ramp: easy introduction, mixed pressure, boss arena.
- Each boss is beatable without taking damage if the player understands dash, guard, parry, posture, and execution.
- No enemy jitters when player is on another platform band.

## Milestone 4: Levels and Progression

- [ ] Replace placeholder geometry with authored platform layouts using reusable scene pieces and generated backgrounds.
- [ ] Level 1: Broken Mountain Village, 3-5 minutes.
  - Teaches move, jump, attack, dash, pickup, checkpoint.
  - 5-8 normal enemies, one hazard section, one optional pickup, one checkpoint.
  - Ends with the Bandit Captain at the village gate.
- [ ] Level 2: Cursed Mountain Shrine, 3-5 minutes.
  - Teaches guard/parry/posture against spear/monk enemies.
  - 6-9 enemies, vertical route, falling hazard, second checkpoint.
  - Ends with the Shrine Guardian and shrine seal opening.
- [ ] Level 3: Neon Ukiyo-e Castle Night, 3-5 minutes.
  - Combines movement, hazards, enemy mix, and mini-boss.
  - 7-10 enemies, one elite gauntlet, one checkpoint before final arena.
  - Includes final victory trigger and short ending panel.
- [ ] Add camera limits/zones per level.
- [ ] Add foreground/background parallax layers.
- [ ] Add level intro cards with name and short one-sentence story.

Acceptance:

- A skilled player can finish all three levels in 9-12 minutes.
- A first-time player can finish all three levels in 12-18 minutes.
- A first-time player can understand controls without reading external docs.
- Each level has a different visual identity and a clear mechanical escalation.

## Milestone 5: Imagegen Final Asset Pipeline

Use built-in imagegen by default. Copy final selected outputs into the workspace; never reference `C:\Users\Mitchell\.codex\generated_images\...` from game scenes.

- [ ] Create `assets/generated/concepts/` and copy the three approved concept art images there as reference-only project assets.
- [ ] Create `assets/generated/manifest.md` and track each required asset as `planned`, `generated`, `imported`, or `used`.
- [ ] Generate final menu/key art:
  - Main menu background based on Broken Mountain Village.
  - Victory illustration based on castle-night completion.
  - Defeat illustration or dark overlay.
- [ ] Generate level backgrounds:
  - Level 1: village/mountain road parallax, 3 layers.
  - Level 2: cursed shrine parallax, 3 layers.
  - Level 3: neon ukiyo-e castle night parallax, 3 layers.
- [ ] Generate gameplay sprites/sheets or cutouts:
  - Player samurai idle/run/jump/dash/attack/guard/parry/hurt/death.
  - Bandit, Spearman, Monk, Assassin.
  - Bandit Captain, Shrine Guardian, Cursed Warlord bosses.
  - Slash, hit spark, parry spark, posture break, execution flash.
  - Health pickup, checkpoint banner, shrine seal, exit gate.
- [ ] Generate boss arena dressing:
  - Level 1 gate arena props and banners.
  - Level 2 shrine seal and corrupted lanterns.
  - Level 3 final castle backdrop and curse-light overlays.
- [ ] For transparent sprites, use chroma-key generation and local alpha removal.
- [ ] Import assets through Godot, keep texture filter pixel/nearest only if the final art is pixel-style; otherwise use consistent smooth filtering.

Prompt defaults:

- Original samurai action platformer.
- Side-view readable silhouettes.
- No text, no logos, no watermarks.
- Do not copy existing game characters or maps.
- For sprites: flat chroma-key background, generous padding, no cast shadow.

Acceptance:

- All in-game referenced image assets live under `assets/generated/` or existing `assets/art/`.
- No scene references imagegen default output directories.
- Visual style is consistent enough across the three-level progression.
- All player, enemy, boss, scene, UI key art, animation, and effect assets needed for the store-ready build are generated or derived from imagegen outputs and copied into the project.

## Milestone 6: Audio, Juice, and Polish

- [ ] Add lightweight sound manager or direct AudioStreamPlayers for UI, combat, pickups, checkpoint, death, victory.
- [ ] Generate or source project-safe placeholder audio if no audio assets exist.
- [ ] Add music states:
  - Menu ambience.
  - Level 1 calm tension.
  - Level 2 shrine unease.
  - Level 3 combat intensity.
  - Boss loop.
- [ ] Add accessibility toggles for shake/flash intensity.
- [ ] Add coyote time and jump buffering if absent.
- [ ] Add input buffering for attack and jump.
- [ ] Add player fall recovery to checkpoint.
- [ ] Add subtle idle animation/environment motion where cheap.

Acceptance:

- Game feels responsive and readable with keyboard controls.
- Hit/parry/execute feedback is immediately understandable.
- Turning off shake/flash removes the strongest screen effects.

## Milestone 7: Test Routine

Static tests:

- [ ] Extend `tests/test_mvp_static.py` or create `tests/test_ship_static.py`.
- [ ] Validate required input actions exist: movement, jump, dash, attack, guard, pause, restart, interact.
- [ ] Validate main scene, start menu, pause menu, settings menu, HUD, and all three level scenes exist.
- [ ] Validate every `res://` reference points to an existing file.
- [ ] Validate level scenes include player, exit, checkpoint, hazards, enemies, camera bounds, and generated background references.
- [ ] Validate combat scripts expose required methods/signals: `parry`, `guard`, `posture_broken`, `execute`, `apply_posture_damage`.

Godot compile/headless tests:

- [ ] Run main scene headless for 180 frames and fail on `SCRIPT ERROR` or `ERROR:`.
- [ ] Run a menu smoke scene:
  - Instantiate main.
  - Assert start menu visible.
  - Start game.
  - Pause/resume.
  - Open/close settings.
  - Return to menu.
- [ ] Run combat smoke scene:
  - Spawn player and one enemy.
  - Attack enemy and confirm health/posture changes.
  - Trigger parry and confirm posture damage/break.
  - Execute broken enemy and confirm defeated signal.
- [ ] Run level flow smoke scene:
  - Start Level 1.
  - Trigger exit to Level 2.
  - Trigger exit to Level 3.
  - Defeat mini-boss or trigger final exit.
  - Confirm victory panel.
- [ ] Run settings persistence smoke:
  - Save modified volume/shake/fullscreen values.
  - Reload settings manager.
  - Confirm values persist.

Manual QA routine:

- [ ] Fresh launch: menu art, buttons, focus, no overlap.
- [ ] Controls: move, jump, dash, attack, guard, parry, pause, restart.
- [ ] Level 1: complete without using parry; tutorial clarity.
- [ ] Level 2: parry required or strongly rewarded; checkpoint works.
- [ ] Level 1: Bandit Captain boss is readable and beatable.
- [ ] Level 2: Shrine Guardian boss is readable and beatable.
- [ ] Level 3: Cursed Warlord final boss is readable and beatable; victory works.
- [ ] Death: player can retry checkpoint and restart level.
- [ ] Settings: volume/shake/fullscreen toggles work during menu and pause.
- [ ] Window sizes: 960x540, 1280x720, 1920x1080.
- [ ] No missing textures, no stuck enemies, no softlocks, no debug text.

Commands:

```powershell
$env:PYTHONDONTWRITEBYTECODE='1'
& 'C:\Users\Mitchell\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe' -m unittest discover tests -v
```

```powershell
$log = Join-Path $env:TEMP 'samurai-ship-main.log'
$out = & 'C:\Users\Mitchell\Documents\Godot\Godot_v4.6.3-stable_win64_console.exe' --headless --fixed-fps 60 --path 'C:\Users\Mitchell\.codex\worktrees\dc55\gamejam-starter' --log-file $log --scene 'res://scenes/main.tscn' --quit-after 180 2>&1
$text = $out -join "`n"
$text
if ($text -match 'SCRIPT ERROR|ERROR:') { exit 1 }
```

## Milestone 8: Ship Checklist

- [ ] Game has a title, icon, and consistent project name.
- [ ] Start menu, pause, settings, controls, defeat, victory screens are complete.
- [ ] Three levels can be completed in order from a fresh launch, each taking 3-5 minutes for a first-time pass.
- [ ] Player can recover from death without restarting the whole application.
- [ ] Combat has guard/parry/posture/execute loop.
- [ ] All three boss encounters are beatable and readable.
- [ ] All final imagegen assets are copied into the project and referenced locally.
- [ ] No placeholder art remains in player, enemies, bosses, major backgrounds, UI key art, or combat effects.
- [ ] All tests and smoke runs pass.
- [ ] Export preset exists for Windows desktop.
- [ ] Build/export produces a playable folder or executable.
- [ ] README includes controls, known limitations, and credits/asset-generation note.

## Implementation Order

1. Stabilize shell/UI/settings.
2. Add combat core and enemy attack state machine.
3. Build one polished Level 1 with final interaction loop.
4. Generate/import final visual assets for Level 1.
5. Expand patterns to Level 2 and Level 3.
6. Add mini-boss and final victory.
7. Add audio/feedback/accessibility polish.
8. Complete automated and manual test routine.
9. Export and do final QA.

Do not attempt to generate every final art asset before gameplay is stable. Use concept art to guide placeholders, then generate final sprites/backgrounds once sizes and scene needs are known.

## Assumptions

- The target is a polished short game suitable for initial release, not a full commercial-length campaign.
- Three levels are enough only if each lasts 3-5 minutes and has a complete boss encounter.
- The main combat differentiator is guard/parry/posture/execution.
- The visual progression is: broken mountain village, cursed shrine, neon ukiyo-e castle night.
- All art generated with imagegen must remain original and project-local before being referenced.
- Existing MVP tests remain useful and should be extended rather than discarded.
