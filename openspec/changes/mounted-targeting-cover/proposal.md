# Proposal

## Why

The targeting tool gives every target the normal cover / obscured result, so it reports cover for Exodite Dragon Masters MOUNTED operatives that don't have it. Players then have to measure "wholly intervening" and the 2" height by hand. Requested by the owner after the MOUNTED movement feedback (2026-12-12).

Rule text (Draconic Cavalry Tactics, back of the card):
> Each friendly EXODITE DRAGON MASTER MOUNTED operative cannot be in cover from or obscured by Light terrain, terrain parts less than 2" tall or terrain that's not wholly intervening.

Core rule (Intervening, for reference): the shooter draws lines from one point of its base to every facing part of the target's base; terrain that at least one line crosses is intervening, terrain that ALL lines cross is wholly intervening.

## What Changes

- When the **target** has the keywords EXODITE DRAGON MASTER and MOUNTED, cover and obscured only come from terrain that is **Heavy**, at least **2" tall** where the lines cross it, and **wholly intervening** (crossed by every targeting line). All the usual conditions still apply on top (cover within the target's 1", obscured more than 1" from both, nothing within 2").
- The HUD result says the MOUNTED rule was applied, and key 4 (explain) lists each ignored piece with the reason: "Light", "under 2" tall", "not wholly intervening".
- The targeting lines drawn on the table stay the same; only the result and the colours follow the MOUNTED rule.
- Shooting **with** a MOUNTED operative is unchanged (the rule only protects MOUNTED targets).

## Capabilities

### New Capabilities
- `mounted-target-cover`: how the targeting tool decides cover and obscured for a MOUNTED Exodite target.

### Modified Capabilities

## Impact

- `config/defaults/tts-script/ktui-target-cone.lua` (`analyseTerrain`, the HUD text, `explainTerrain`), shipped through the KT Targeting Node (`shared-targeting-node.lua`, `SHARED_TARGET_CONE_CODE`).
- Tests in `tests/test_shared_tools.py` / `tests/test_command_node.py`.
- `config/defaults/tts-script/exodite-mounted-rules.lua` (`ktTargetCover` in the `KT_EXODITE_MOUNTED` model block): the rule lives on the target model; the cone only measures and asks.
- Rebuild: `python -m tools.build_generic_objects` and the Exodite box only.
