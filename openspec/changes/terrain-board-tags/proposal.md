# Proposal

## Why

Movement and targeting guess what is terrain and what is the game board from object type, size and name lists (`PATH_BOARD_MIN_SIDE` / `BOARD_MIN_SIDE` = 12", `IGNORE_TAGS`, `TERRAIN_NAMES`, `NO_COVER_NAMES`). The KT24 base table now has Spaghetty's `KT_Terrain_autotagger.lua` (a scripted object + script zone) that detects a loaded map and tags the mat `KT_GameBoard` and each terrain piece `KT_Terrain` (it skips KT_Objective, Barrier, KTUIMini, Toxic Puddle, Entryway). Those tags are a more reliable signal than our size / name guesses, and they are maintained on the table side. (Was GitHub issue #105.)

## What Changes

- Movement (own Move / Sprint tools and the shared KT Move node) and targeting (cone and the shared KT Targeting node) treat a `KT_GameBoard`-tagged object as the board: never terrain, always a floor.
- An object tagged `KT_Terrain` is terrain even when the size / type heuristics would have dropped it (e.g. a large Board-type ruin).
- Objects without either tag keep today's rules, so untagged tables and pieces placed after the tagger ran behave exactly as now.
- When a `KT_GameBoard` is on the table, the movement edge trace (`Levels`) uses the board's area instead of the fixed 32" radius around the model.
- Light / Heavy typing is unchanged (names / descriptions). Per-piece type tags are a later step for map makers, not part of this change.

## Capabilities

### New Capabilities
- `terrain-detection`: how movement and targeting decide what is the game board, what is terrain, and what is ignored, including the base table's `KT_GameBoard` / `KT_Terrain` tags.

### Modified Capabilities

## Impact

- `config/defaults/tts-script/move-tool.lua`, `shared-move-node.lua` (`isPathTerrain`, the `PATH_BOARD_MIN_SIDE` board checks, `Levels` area), `ktui-target-cone.lua` (`ignoreReason`, the `BOARD_MIN_SIDE` floor check; the KT Targeting node runs the same cone code).
- Tests: `tests/test_shared_tools.py` (+ Lua cases where the terrain checks are exercised).
- Rebuild: `python -m tools.build_generic_objects` for the nodes; the card tools (`scripts/card-tools/*.lua`) follow from the same build. No team boxes change.
- Base table dependency: Spaghetty's autotagger. Nothing breaks without it.
