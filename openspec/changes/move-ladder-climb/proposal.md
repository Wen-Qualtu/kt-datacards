# Proposal

## Why

The Move tool charges every climb by its height (rounded up, minimum 2"), so an operative that climbs a ruin next to a ladder pays the full climb and the player has to correct it by hand (FREE mode / keys 1-2). Ladders are universal equipment that most teams can take, so this comes up in many games. The ladder rule has been changed by errata over time; the tool should follow the current text.

Rule text (Universal Equipment, Ladders, Key Downloads 02-12):
> Ladders are Insignificant and Exposed terrain. Before the battle, you can set up any of them as follows:
> • Wholly within your territory.
> • Upright against terrain that's at least 2" tall.
> • More than 2" from other equipment terrain features.
> • More than 1" from doors and access points.

Errata in the same download (second paragraph):
> In addition, an operative can either move through ladders as if they aren't there (but cannot finish on them), or climb them. Once per action, whenever an operative is climbing the terrain feature a ladder is placed against, treat the vertical distance as 1" if the ladder is within that operative's control range during that entire climb. Note that if an operative then continues climbing another terrain feature during that action (including another ladder), that distance is determined as normal.

## What Changes

- A climb onto the **terrain feature a ladder is placed against** costs **1"** instead of its height (and instead of the 2" minimum) when the ladder is within the operative's control range (1") during the **whole** climb.
- **One drag is enough**: a single straight leg whose base passes within 1" of the ladder where it climbs counts as climbing by the ladder; no stop at the ladder needed, no rerouting.
- **Once per action**: the first such climb of a Move / Fall Back / Charge uses the ladder; later climbs in the same action (also via another ladder) are charged normally.
- Climbing **other terrain** near a ladder (e.g. a barricade within 1" of a ladder placed against a ruin) is charged normally, as is any **continuation** onto another feature after the ladder climb, and every **drop**.
- A ladder is **no obstacle**: moving through it costs nothing; **ending on a ladder** is warned.
- The readout shows the ladder climb (`+1" climb (ladder)`); Dash still cannot climb; FREE mode ignores ladders like all terrain rules.

## Capabilities

### New Capabilities
- `move-ladders`: how the Move tool (Reposition, Fall Back, Charge, Dash) treats ladder equipment terrain.

### Modified Capabilities

## Impact

- `config/defaults/tts-script/shared-move-node.lua` (the live Move session on the KT Move Node: `legTerrain`, path pieces, readout).
- `config/defaults/tts-script/move-tool.lua` (the own Move tool older boards still stamp): same rules, kept in parity.
- Tests: `tests/test_shared_tools.py`, `tests/test_command_node.py` (Lua move harness).
- Docs: "Movement tools" notes in `.github/copilot-instructions.md`, header comments of both scripts.
- Rebuild: `python -m tools.build_generic_objects` only; no team box changes.
- Out of scope: Sprint / Turn / Leap (MOUNTED operatives cannot climb), automatic ladder placement checks, teams' own rules that change climbing.
