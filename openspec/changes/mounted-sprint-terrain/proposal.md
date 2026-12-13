# Proposal

## Why

The Sprint / Turn / Leap tool for MOUNTED operatives (Exodite Dragon Masters) only measures distance: it ignores terrain, so players have to work out the terrain costs and the illegal moves by hand. Players asked for it (GitHub #163, Discord 2026-12-12). The Move tool already reads terrain height along a path, so Sprint can use the same knowledge.

Rule text (Drakesteed Agility, Sprint, back of the card):
> The active operative cannot climb or finish the move on Vantage terrain higher than 2" from the killzone floor. It can move through operatives and it treats terrain parts less than 2" tall as Accessible terrain. Whenever it moves through an equipment terrain feature, remove that terrain feature from the battle.

Official FAQ (pivots during Sprint / Turn):
> An operative's base can pivot through other operatives and hazardous areas. Its base can also pivot through terrain parts no more than 2" tall (excluding Wall terrain). [...] An operative must still end the action in a location it can be placed [...].

Leap (firefight ploy):
> set it back up in a location it can be placed within 1" horizontally of its original location. This distance cannot be measured through terrain features more than 2" tall, and that operative cannot be set up on Vantage terrain higher than 2" from the killzone floor.

## What Changes

- Sprint legs charge **+1" per terrain part less than 2" tall** that the base crosses (Accessible), shown in the readout like the Move tool's climb / drop costs; increments still round up to the inch.
- A Sprint leg that would cross a terrain part **2" or taller**, or **Wall** terrain, is refused (red line + reason), as the Move tool does for illegal steps.
- Sprint cannot **climb**, and cannot **finish on Vantage more than 2"** above the killzone floor: refused with a reason.
- Pivots (Sprint's 45° pivot, Turn) may pass through operatives and terrain parts up to 2" tall (not Walls); the **end position** must be a place the operative can be placed, otherwise the action shows why it can't end there.
- Leap: the new location is refused when the 1" is measured through a terrain feature more than 2" tall, or when it is on Vantage more than 2" up.
- Crossing **equipment terrain** (e.g. barricades from equipment) only gets a reminder note "remove it from the battle"; the tool doesn't remove objects.
- FREE mode (key 5; keys 1-4 already pick the Sprint step mode) turns all terrain rules off for that action, for tables whose terrain isn't named / typed.

## Capabilities

### New Capabilities
- `mounted-movement`: how the Sprint, Turn and Leap actions of MOUNTED operatives measure, cost and limit movement over terrain.

### Modified Capabilities

## Impact

- `config/defaults/tts-script/sprint-movement-tool.lua` (Sprint / Turn / Leap session, composed into the KT Move Node by `compose_sprint_session`).
- `config/defaults/tts-script/shared-move-node.lua`: the terrain helpers (height along a leg, Wall / Vantage / Accessible detection) become available to the Sprint session.
- `pipeline/utils/shared_tools.py` (composition), tests in `tests/test_shared_tools.py` / `tests/test_command_node.py`.
- `config/defaults/tts-script/exodite-mounted-rules.lua` (new `KT_EXODITE_MOUNTED` model block, `_MODEL_FEATURES` in `pipeline/utils/ktui_model_script.py`): the rules themselves, on MOUNTED operatives.
- Rebuild: `python -m tools.build_generic_objects` (Move node, Command Node loader) and the Exodite box only (`--step generate_tts --force --teams exodite-dragon-masters`).
