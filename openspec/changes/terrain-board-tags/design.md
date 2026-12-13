# Design

## Context

- Board / terrain classification is duplicated in three places: `move-tool.lua` and `shared-move-node.lua` (`isPathTerrain`, `PATH_IGNORE_TYPES` / `PATH_IGNORE_TAGS`, the `PATH_BOARD_MIN_SIDE` = 12" Board check, also used at the floor check ~L904 / ~L838 and the `Levels` trace ~L1914 / ~L1848) and `ktui-target-cone.lua` (`ignoreReason`, `IGNORE_TYPES` / `IGNORE_TAGS`, `BOARD_MIN_SIDE`, floor check ~L378). The KT Targeting node runs the cone code.
- `Levels` traces all terrain within `AREA_IN = 32` of the model once per move start, shared as `KT_MOVE_EDGES` + `KT_MOVE_EDGES_SIG` (a terrain signature).
- Spaghetty's autotagger tags the mat `KT_GameBoard` and terrain `KT_Terrain`; it skips KT_Objective, Barrier, KTUIMini, Toxic Puddle and Entryway, and only knows the map it detected (pieces added later are untagged).

## Goals / Non-Goals

**Goals:** use the tags as the strongest signal per object; zero behaviour change for untagged objects.

**Non-Goals:** per-piece Light / Heavy tags; reading the autotagger's script or its map detection; making untagged objects on a tagged map non-terrain.

## Decisions

1. **Per-object precedence, not a table-wide mode.** Order: always-ignored operative / token / tool tags -> `KT_GameBoard` (board) -> `KT_Terrain` (terrain) -> current rules. *Alternative:* "strict" mode where, once any `KT_GameBoard` exists, only `KT_Terrain` objects are terrain. Rejected: barricades / portable terrain placed after tagging, objective-marker terrain (`g4: objective marker`, skipped by the tagger as KT_Objective) and Barrier pieces would silently stop counting.
2. **`KT_Terrain` overrides the board-size and Board-type heuristics only.** It does not override no-cover names (ladders, razor wire, ...): those stay "terrain without cover" through the name lists, as today.
3. **Board area for `Levels`.** At a move start, if a `KT_GameBoard` object exists, trace terrain whose position is inside its bounds (XZ, small margin); else the 32" radius. The board's GUID + bounds go into the terrain signature so moving the board re-traces.
4. **One small helper per script**, `boardOf(obj)` / `taggedTerrain(obj)`, used by the existing checks; the scripts stay self-contained (no shared include), matching how they are composed today.

## Risks / Trade-offs

- [A map maker tags a decorative mat piece `KT_Terrain`] -> it becomes terrain; that's the map's data to fix (we don't work around map naming / tagging).
- [Several `KT_GameBoard` objects (two maps loaded)] -> use the one under the moving model; none under it -> radius fallback.
- [Signature churn] -> board GUID + bounds are stable during a game.

## Migration Plan

- `python -m tools.build_generic_objects`; test on acc with the "(acc)" nodes on the KT24 base table with and without the autotagger; promote. Rollback = revert before promotion.
