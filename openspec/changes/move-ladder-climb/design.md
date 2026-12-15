# Design

## Context

The live Move session runs on the KT Move Node (`shared-move-node.lua`); older boards still stamp the own `move-tool.lua`. Both compute a leg's terrain cost in `legTerrain(a, b)`: foot-level corridor rays collect the pieces a leg runs into (`lineTerrain` -> `{tIn, tOut, top, insig, razor}`), pieces within 1" (or a higher one within a base length + 1") are chained into one obstacle, and each obstacle is one `climb(rise)` (`ceil`, min 2") plus a `drop`. The free drop budget is already shared by all legs of an action (`dropFreeUsed`), which is the pattern the "once per action" ladder needs.

Ladders on TTS tables are separate objects named "Ladder(s)" (the targeting cone already treats names starting with "ladder" as no-cover). Terrain naming is the map makers' job: we only recognise ladders by name / first description line, no mesh lookups.

## Goals / Non-Goals

**Goals:**
- The rules in the `move-ladders` spec, in AUTO mode, on both the node and the own tool.
- Find the feature a ladder is placed against even when the ladder stands just off the wall (not touching).
- Never discount climbs of equipment (the barricade-next-to-a-ladder case).

**Non-Goals:**
- Checking that ladders were set up legally (territory, 2" from equipment, 1" from doors).
- Sprint / Turn / Leap (MOUNTED operatives can't climb).
- Rules of teams that change climbing.

## Decisions

### Recognising a ladder
`isLadder(obj)`: the lower-cased name or first description line STARTS with "ladder" (same start-match as the cone's `NO_COVER_NAMES`, so "Heavy, Vantage ... / Ladder: Heavy" isn't one). Ladders are dropped from the path terrain of the Move session (its `ignore` / `isPathTerrain`), so they are no obstacle, roof or landing surface; the Sprint session still sees them as equipment.

### The feature a ladder is placed against
At the start of each action (ladders don't move during it), for every ladder on the table: every other object that is path terrain, not equipment, whose bounds are within 1" (CONTROL_RANGE) of the ladder's bounds horizontally and whose top is at least 2" (1.9", models measure a hair under) above the ladder's foot is that ladder's feature (`Ladders.byFeature[featureKey] = {ladders}`). Bounds instead of a box cast: one pass over the objects, no extra rays, and the same in the test harness; an L-shaped ruin's bounds are a little generous, which only matters if a second feature's bounds reach within 1" of the ladder. More than one candidate (two ruins touching at the ladder) is allowed: both count.

Alternatives considered:
- *Touching only* (bounds overlap): fails for ladders that stand upright next to the wall.
- *Any non-equipment climb with a ladder in range* (the simplest version): equal in almost all cases since equipment is never 2" tall, but would also discount a second ruin that happens to be within 1" of the ladder. The 1" proximity search costs one cast per ladder per action, so we take the stricter version; the equipment exclusion stays as the guard for the barricade case.

Equipment = name or first description line containing `barricade`, `razor wire` / `razorwire`, `ladder` or `mines`.

### "Within control range during the entire climb"
The climb is vertical, at the one place where the leg meets the feature, so it is checked there: the base outline (oval, `halfWide` / length along the leg) at the climb point (the leg position where the base reaches the piece's `tIn`). The ladder qualifies when the horizontal distance from its bounds to that outline is <= 1", i.e. the straight leg passes through the ladder's 1" zone where it climbs. This works the same for one long drag (start -> past the ladder -> on top) and for two legs (to the ladder, then up).

"During that entire climb" is also vertical: the climb must END within 1" above the ladder's top. A climb ending higher (the 6" top Vantage of a stronghold next to a 4" ladder) leaves the ladder's control range on the way up, so the ladder is ignored entirely and the climb is charged normally. (Read strictly, the rule could charge 1" for the part up the ladder and a normal climb for the rest; in practice the top Vantage is the only feature taller than a ladder + 1", and the intent is that it can't be reached by a ladder, so it is all-or-nothing.)

The tool never reroutes a leg via the ladder. A drag that climbs the wall more than 1" from the ladder is a normal climb; the player drags closer to the ladder (or adds a leg to it). Alternative considered: measuring a bent route start -> ladder foot -> top -> end when the straight line misses the zone; rejected as too complex for what players do (they drag past the ladder anyway).

### Costing
`legTerrain` keeps the chain but remembers, per obstacle, the pieces in it and the height each part climbs from (`from`). For an obstacle whose climb goes onto a ladder feature with a qualifying ladder, and the ladder not yet used in this action:
- ladder cost = 1 (the part onto the ladder feature) + `climbCost` of the part onto any other feature in the chain (before or after it), charged normally;
- used only if cheaper than the normal chain cost; then `result.ladderUsed = true` and the readout adds `(ladder)` to the climb text.
Drops are untouched (the 2" free budget still applies).

Once per action: like `dropFreeUsed`, `legTerrain` reads `Rules.ladderUsed()` = any COMMITTED leg of this action has `terrain.ladderUsed`. The active preview leg uses it only if no committed leg did. Undoing a leg frees it again.

### Ending on a ladder
Finish check: the end footprint (same samples as the enemy overlap check) overlapping a ladder's bounds -> orange warning "can't finish on a ladder". A warning, not a refusal: ladder bounds include their feet / tilt and are rougher than a real overlap, and the Move tool already warns rather than refuses for rules it can't measure exactly.

### The 2" minimum
The rule says "treat the vertical distance as 1"", so a ladder climb is exactly 1" and overrules the 2" minimum climb (confirmed by the owner). `LADDER_CLIMB_IN = 1`.

## Risks / Trade-offs

- [Unnamed ladders] -> normal climb, as for all unnamed terrain; FREE mode / keys 1-2 remain the manual fallback.
- [Ladder bounds bigger than the ladder (tilted object)] -> the 1" checks are a little generous; acceptable, the player sees `(ladder)` in the readout.
- [Two code copies] -> the node and own tool must stay in parity; tests cover both.
- [Climb out of a gap] (dropping between two platforms and climbing out onto one with a ladder) has no piece to match a ladder to, so it stays a normal climb; a separate leg from the gap floor up does get the ladder.

## Open Questions

- Should ending on a ladder be refused instead of warned once we've seen ladder bounds on real tables?
