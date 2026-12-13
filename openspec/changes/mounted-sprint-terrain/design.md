# Design

## Context

- MOUNTED operatives use the Sprint / Turn / Leap session that the KT Move Node runs: `sprint-movement-tool.lua` is composed into the node as `ktNewSprintSession(model, bridge)` by `compose_sprint_session` (`pipeline/utils/shared_tools.py`). Today it only measures distance (9" forwards / 3" backwards, one 45° pivot, forward/backward lock), shows a ghost, and places the model once at the end. Since #155 it also draws enemy control-range rings.
- The Move / Dash / Charge session on the same node (`shared-move-node.lua`) already knows terrain: `legTerrain(a, b)` (climb / drop / blocked per leg), `Rules` (gaps, jumps, Accessible floors), `isWall` / `WALL_NAMES` (Close Quarters), `Levels` (raised areas), mesh doors, landing on the highest surface under the base. Those helpers are locals inside the Move session's code, so the Sprint session can't call them.
- Terrain identification is by name / first description line (map makers' job, not worked around); untyped terrain counts like the Move tool treats it.

## Goals / Non-Goals

**Goals:**
- One terrain model for both sessions: what the Move tool measures along a leg is what Sprint charges.
- Keep Sprint's feel: ghost preview, legs, pivots, keys and clicks stay as they are; only costs, refusals and messages are added.

**Non-Goals:**
- Removing equipment terrain automatically (only a reminder).
- Hazardous areas, the Fight action's 1" / 4" control range, SPEED tracking (the counters already do that).
- Base sweep collision with arbitrary terrain shapes beyond what rays / box casts can detect.

## Decisions

1. **Share the terrain helpers through the node, not by copying.** Move the pieces Sprint needs (`legTerrain`, `isWall`, the terrain-part height probe, the Vantage height above the floor) into a node-level `Terrain` table that both `newSession` and `ktNewSprintSession` receive (via `bridge.terrain`). Alternative: re-compose the Move code into the Sprint session. Rejected: two copies drift, and the composed code would push the 200-locals limit.
2. **Part height = the measured top above the floor at the crossing.** For each terrain stretch a Sprint leg crosses, take the highest surface the downward probes find over that stretch, minus the floor the operative stands on. < 2" = Accessible (+1"), ≥ 2" = refused. Same probe the climb check uses, so the numbers match the Move readout. Alternative: the object's bounds height. Rejected: bounds include attachments / decals and are wrong for compound terrain.
3. **One +1" per terrain part crossed**, keyed by object (and by attached part when `getComponentsInChildren` toggling identifies it, as the Move tool does), not per ray. A part crossed by several corridor lines counts once.
4. **Pivot sweep check = sampled arc.** Sample the base outline along the pivot arc (every 5°) with box casts at foot level; any Wall hit refuses, parts ≥ 2" refuse, others pass. The end pose is checked like a Sprint end (not inside terrain, not overlapping a base, not on Vantage > 2").
5. **Leap check = the straight line from the start to the new location**, cast at foot level: a part > 2" tall on that line refuses; end on Vantage > 2" refuses.
6. **FREE on key 5.** Keys 1-4 already pick the step mode, 9 / 0 finish / cancel. Readout gains "[FREE]" like the Move tool.
7. **Messages go to the HUD readout** (`ktHud`, private to the driver), refusal reasons in orange, as the Move tool does.

## Risks / Trade-offs

- [Unnamed / untyped terrain gives wrong heights or misses Walls] → FREE mode; the readout always shows what was charged so players can overrule.
- [Probe cost on long Sprint legs] → reuse the Move tool's throttling (check every few ticks while dragging, always on commit).
- [Refactor of the Move session's helpers breaks Move] → move code without changing it; the existing Move tests in `tests/test_command_node.py` must pass unchanged before Sprint uses the helpers.
- [Compound terrain parts] → per-part toggling is slower; only used for pieces the leg actually crosses.

## Migration Plan

- Build with `python -m tools.build_generic_objects` (Move node scripts only; no team boxes). Test on acc with the "(acc)" KT Move Node; nodes on tables self-update after promotion to main. Rollback = revert the PR on acc before promotion.

## Open Questions

- Exact list of "equipment terrain" names on the common tables (barricades from equipment, mines). Can be filled in during implementation; it only changes the note text.
