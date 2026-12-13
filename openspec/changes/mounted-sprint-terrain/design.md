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

1. **Generic measuring on the node, the team's rules on the model.** The terrain primitives (`isPathTerrain`, `isWall`, `isInsignificant`, `isRazorWire`, the top probe, `lineTerrain`, the open-access-point scan and the floor / surface probe) live in a node-level `newTerrain(ignore)` factory in `shared-move-node.lua`; every session gets it as `bridge.terrain` (`ignore` = its model, the node, its catcher helper). The Move session keeps the same local names as aliases, so its rules (`legTerrain`, `Rules`, `Doors`) are unchanged. The Sprint session only MEASURES with it (parts crossed with their height above the killzone floor, walls, the surface under the base, overlap with operatives, what a pivot sweeps over) and asks the model `ktSprintRules(kind, measurements)`. Drakesteed Agility, the Leap limits and the pivot FAQ are a tagged block on the operative (`KT_EXODITE_MOUNTED`, `exodite-mounted-rules.lua`, a `KT_MODEL_FEATURES` entry for keyword MOUNTED, installed by card Load stats / the Command Node), so the shared node carries no team rules. Alternatives: the rules in the node's Sprint session (rejected: team rules on a shared node; first build), or only rule settings on the model with the logic on the node (rejected: the logic would still live on the node).
2. **Part height = the measured top above the floor at the crossing.** For each terrain stretch a Sprint leg crosses, take the highest surface the downward probes find over that stretch, minus the floor the operative stands on. < 2" = Accessible (+1"), ≥ 2" = refused. Same probe the climb check uses, so the numbers match the Move readout. Alternative: the object's bounds height. Rejected: bounds include attachments / decals and are wrong for compound terrain.
3. **One +1" per terrain part crossed**, keyed by object (and by attached part when `getComponentsInChildren` toggling identifies it, as the Move tool does), not per ray. A part crossed by several corridor lines counts once.
4. **Pivot sweep check = sampled arc.** Sample the base outline (centre + 12 rim points) along the pivot arc every 5° with downward rays; Wall terrain refuses, parts > 2" refuse, operatives and lower parts pass. The end pose is checked like a Sprint end (base level, not on an operative, not on Vantage > 2").
5. **Leap check = the corridor from the start to the new location** (centre line and both sides, at foot level, as a Sprint leg): a part > 2" tall or a wall on it refuses; the end is checked like a Sprint end.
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

- Exact list of "equipment terrain" names on the common tables. Implemented as names starting with "portable barricade", "razor wire" / "razorwire", "ladder", "mines"; it only changes the reminder text.
