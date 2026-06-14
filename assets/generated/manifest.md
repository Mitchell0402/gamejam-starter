# Generated Asset Manifest

All final gameplay, enemy, boss, scene, animation, effect, and UI key art for the store-ready build should be generated with imagegen or derived from imagegen outputs, then copied into this project before being referenced by Godot scenes.

Status values:

- `planned`: prompt and target use are known.
- `generated`: imagegen output exists in the project.
- `imported`: Godot import sidecars/resources exist.
- `used`: referenced by a playable scene or UI scene.

## Concept Direction

| Asset | Status | Project Path | Use |
| --- | --- | --- | --- |
| Broken Mountain Village concept | generated | `assets/generated/concepts/broken_mountain_village.png` | Level 1 visual target |
| Cursed Mountain Shrine concept | generated | `assets/generated/concepts/cursed_mountain_shrine.png` | Level 2 visual target |
| Neon Ukiyo-e Castle Night concept | generated | `assets/generated/concepts/neon_ukiyoe_castle_night.png` | Level 3 visual target |
| Victory key art | used | `assets/generated/ui/results/victory_key_art.png` | Final victory result screen |
| Defeat key art | used | `assets/generated/ui/results/defeat_key_art.png` | Defeat result screen |

## Final Required Batches

| Batch | Status | Notes |
| --- | --- | --- |
| Main menu, victory, defeat key art | planned | Store-facing presentation polish |
| Level 1 parallax/backgrounds and village props | planned | 3-5 minute Broken Mountain Village |
| Level 2 parallax/backgrounds and shrine props | planned | 3-5 minute Cursed Mountain Shrine |
| Level 3 parallax/backgrounds and castle props | planned | 3-5 minute Neon Ukiyo-e Castle Night |
| Player samurai animation sheets | planned | idle, run, jump, dash, attack, guard, parry, hurt, death |
| Standard enemy animation sheets | planned | bandit, spearman, shrine monk, masked assassin |
| Boss animation sheets | planned | Bandit Captain, Shrine Guardian, Cursed Warlord |
| Combat VFX | planned | slash, hit spark, parry spark, posture break, execution flash |
| Gameplay pickups and interactables | planned | health pickup, checkpoint banner, shrine seal, exit gates |

## Generated Character Assets

| Asset | Status | Project Path | Use |
| --- | --- | --- | --- |
| Bandit Captain boss sprite | used | `assets/generated/characters/bandit_captain.png` | Level 1 boss scene |
| Bandit Captain chroma source | generated | `assets/generated/characters/bandit_captain_chroma.png` | Source for transparent boss sprite |
| Shrine Guardian boss sprite | used | `assets/generated/characters/shrine_guardian.png` | Level 2 boss scene |
| Shrine Guardian chroma source | generated | `assets/generated/characters/shrine_guardian_chroma.png` | Source for transparent boss sprite |
| Cursed Warlord boss sprite | used | `assets/generated/characters/cursed_warlord.png` | Level 3 final boss scene |
| Cursed Warlord chroma source | generated | `assets/generated/characters/cursed_warlord_chroma.png` | Source for transparent boss sprite |
| Player samurai action frames | used | `assets/generated/characters/player_samurai/*.png` | Player SpriteFrames resource |
| Bandit Swordsman action frames | used | `assets/generated/characters/bandit_swordsman/*.png` | Basic guard enemy SpriteFrames resource |
| Ashigaru Spearman action frames | used | `assets/generated/characters/ashigaru_spearman/*.png` | Long-reach enemy SpriteFrames resource for Levels 2-3 |
| Combat VFX action frames | used | `assets/generated/vfx/combat_fx/*.png` | Slash, hit spark, parry spark, and posture break SpriteFrames resource |

## Generated Level 1 Assets

| Asset | Status | Project Path | Use |
| --- | --- | --- | --- |
| Broken Mountain Village playable background | used | `assets/generated/levels/level_01/broken_village_background.png` | Level 1 backdrop and start menu key art |
| Broken Mountain Village prop chroma source | generated | `assets/generated/props/level_01/broken_village_props_chroma.png` | Source for Level 1 prop cutouts |
| Broken Mountain Village transparent prop sheet | generated | `assets/generated/props/level_01/broken_village_props.png` | Source sheet for cropped Level 1 props |
| Broken Mountain Village village gate crop | used | `assets/generated/props/level_01/crops/prop_01.png` | Level 1 boss arena dressing |
| Broken Mountain Village banner crop A | used | `assets/generated/props/level_01/crops/prop_02.png` | Level 1 checkpoint dressing |
| Broken Mountain Village banner crop B | used | `assets/generated/props/level_01/crops/prop_04.png` | Level 1 boss arena dressing |
| Broken Mountain Village fence crop A | used | `assets/generated/props/level_01/crops/prop_05.png` | Level 1 foreground dressing |
| Broken Mountain Village lantern crop | used | `assets/generated/props/level_01/crops/prop_06.png` | Level 1 exit dressing |
| Broken Mountain Village fence crop B | used | `assets/generated/props/level_01/crops/prop_08.png` | Level 1 foreground dressing |
| Broken Mountain Village wood platform crop | used | `assets/generated/props/level_01/crops/prop_09.png` | Level 1 platform dressing |
| Broken Mountain Village stone edge crop | used | `assets/generated/props/level_01/crops/prop_10.png` | Level 1 ground/platform dressing |
| Broken Mountain Village rock platform crop | used | `assets/generated/props/level_01/crops/prop_11.png` | Level 1 platform dressing |

## Generated Level 2 Assets

| Asset | Status | Project Path | Use |
| --- | --- | --- | --- |
| Cursed Mountain Shrine playable background | used | `assets/generated/levels/level_02/cursed_shrine_background.png` | Level 2 backdrop |
| Cursed Mountain Shrine platform edge | used | `assets/generated/props/level_02/platforms/shrine_platform_edge.png` | Level 2 platform dressing derived from transparent imagegen platform art |
| Cursed Mountain Shrine ground edge | used | `assets/generated/props/level_02/platforms/shrine_ground_edge.png` | Level 2 ground dressing derived from transparent imagegen platform art |

## Generated Level 3 Assets

| Asset | Status | Project Path | Use |
| --- | --- | --- | --- |
| Neon Ukiyo-e Castle Night playable background | used | `assets/generated/levels/level_03/neon_castle_background.png` | Level 3 backdrop |
| Neon Ukiyo-e Castle platform edge | used | `assets/generated/props/level_03/platforms/castle_platform_edge.png` | Level 3 platform dressing derived from transparent imagegen platform art |
| Neon Ukiyo-e Castle ground edge | used | `assets/generated/props/level_03/platforms/castle_ground_edge.png` | Level 3 ground dressing derived from transparent imagegen platform art |

## Generated Gameplay Interactables

| Asset | Status | Project Path | Use |
| --- | --- | --- | --- |
| Health pickup charm | used | `assets/generated/interactables/health_pickup.png` | Visible healing pickups in all three levels, based on the imagegen omamori direction |
| Spike hazard stakes | used | `assets/generated/interactables/spike_hazard.png` | Visible spike traps in all three levels, based on the imagegen lacquered bamboo direction |
| Boss gate seal variants | used | `assets/generated/interactables/boss_gate_seal_red.png`, `assets/generated/interactables/boss_gate_seal_cyan.png`, `assets/generated/interactables/boss_gate_seal_magenta.png` | Theme-colored arena locks for the three boss fights |
