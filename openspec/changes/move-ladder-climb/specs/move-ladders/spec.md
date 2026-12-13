# Spec Delta

## Purpose

Defines how the Move tool (Reposition, Fall Back, Charge, Dash) treats ladder equipment terrain, following the Universal Equipment ladder rule and its errata (Key Downloads 02-12).

## ADDED Requirements

### Requirement: A ladder makes the climb of its terrain feature 1"
A climb onto the terrain feature a ladder is placed against SHALL cost 1" (not its height, not the 2" minimum) when the ladder is within 1" of the base during the entire climb. The readout SHALL mark it as a ladder climb.

> Once per action, whenever an operative is climbing the terrain feature a ladder is placed against, treat the vertical distance as 1" if the ladder is within that operative's control range during that entire climb.

#### Scenario: Climbing a ruin by its ladder
- **WHEN** an operative moves 2" to a ruin, climbs its 4" wall within 1" of a ladder placed against that ruin, and moves 1" on top
- **THEN** the climb costs 1" (not 4") and the readout shows `+1" climb (ladder)`

#### Scenario: Low climb with a ladder
- **WHEN** an operative climbs 1.5" onto the feature its ladder is placed against, with the ladder in range during the whole climb
- **THEN** the climb costs 1" (not the 2" minimum)

#### Scenario: Climb ending more than 1" above the ladder
- **WHEN** an operative climbs a 6" top Vantage next to a 4" ladder (the climb ends 2" above the ladder's top, out of its control range)
- **THEN** the ladder is ignored and the climb is charged normally (6")

#### Scenario: Climb ending within 1" above the ladder
- **WHEN** an operative climbs a 5" wall by a 4" ladder
- **THEN** the ladder stays in control range for the whole climb and the climb costs 1"

### Requirement: One straight leg through the ladder's 1" zone counts
A single leg SHALL count as climbing by the ladder when its base passes within 1" of the ladder where the leg climbs onto the ladder's feature. The player does not have to stop at the ladder first. The tool SHALL NOT reroute a leg via a ladder: a leg whose climb is more than 1" from the ladder is charged normally.

#### Scenario: One drag past the ladder onto the top
- **WHEN** an operative drags one leg from 3" away onto a 3" ruin and its base passes within 1" of the ladder where it climbs the wall
- **THEN** the climb costs 1" and the readout shows `+1" climb (ladder)`

#### Scenario: Climbing beside the ladder's zone
- **WHEN** a leg climbs the same ruin where its base is more than 1" from the ladder
- **THEN** the climb is charged normally

#### Scenario: Two legs
- **WHEN** the player drags one leg to the ladder's foot and a second leg up onto the ruin
- **THEN** the second leg's climb costs 1"

### Requirement: Only the feature the ladder is placed against
The ladder SHALL NOT reduce a climb of any other terrain feature, even when the ladder is within the operative's control range during that climb. Equipment terrain (barricades, razor wire, mines, other ladders) SHALL never count as the feature a ladder is placed against.

> Upright against terrain that's at least 2" tall.

#### Scenario: Barricade next to a ladder
- **WHEN** an operative climbs over a barricade that is within 1" of a ladder placed against a ruin
- **THEN** the barricade climb is charged normally and the ladder is not used

#### Scenario: Ladder standing next to a wall without touching it
- **WHEN** a ladder stands upright up to 1" from a ruin wall without touching it and an operative climbs that ruin with the ladder in range
- **THEN** the climb costs 1"

### Requirement: Once per action
Within one action (all legs of one Move, Fall Back or Charge), the tool SHALL apply the ladder to the first qualifying climb only. Later climbs in that action, including climbs by another ladder, SHALL be charged normally. A ladder whose 1" would not be cheaper than the normal cost SHALL NOT be used up.

> Note that if an operative then continues climbing another terrain feature during that action (including another ladder), that distance is determined as normal.

#### Scenario: Two ladders in one move
- **WHEN** an operative climbs a ruin by its ladder, drops off it, and climbs a second ruin by another ladder in the same Move
- **THEN** the first climb costs 1" and the second is charged normally

#### Scenario: Ladder used on an earlier leg
- **WHEN** a ladder climb was committed on the first leg of a Move and a later leg climbs by a ladder again
- **THEN** the later climb is charged normally

#### Scenario: Next action
- **WHEN** the same operative climbs by a ladder in its next Move action
- **THEN** the ladder applies again (1")

### Requirement: Continuing to another feature is charged normally
When one climb carries on from the ladder's terrain feature onto another feature, or comes from another feature onto the ladder's feature, only the part onto the ladder's feature SHALL be 1"; the part onto the other feature SHALL be charged as a normal climb. Drops before or after a ladder climb SHALL be charged as normal drops.

#### Scenario: From a barricade onto the ruin
- **WHEN** an operative climbs a 1" barricade and carries on up a ruin wall to 4" in one climb, the ladder being against the ruin and in range during the ruin part
- **THEN** the barricade part is a normal climb and the ruin part costs 1"

#### Scenario: Over the wall and down the other side
- **WHEN** an operative climbs a 3" wall by its ladder and drops 3" on the other side
- **THEN** the climb costs 1" and the drop is charged as a normal drop (2" free per action)

### Requirement: Moving through and ending on a ladder
A ladder SHALL be no obstacle for the Move tool: a path through it SHALL cost no climb, drop or extra distance. An ending position whose base overlaps a ladder SHALL be warned in orange ("can't finish on a ladder").

> an operative can either move through ladders as if they aren't there (but cannot finish on them), or climb them.

#### Scenario: Walking through a ladder
- **WHEN** a Move leg crosses the foot of a ladder on the killzone floor
- **THEN** the leg costs only its distance

#### Scenario: Ending on a ladder
- **WHEN** a Move would finish with the base overlapping a ladder
- **THEN** the readout warns "can't finish on a ladder"

### Requirement: Dash and FREE mode
A Dash SHALL still refuse every climb, ladder or not. In FREE mode the ladder rules SHALL NOT apply.

#### Scenario: Dash up a ladder
- **WHEN** a Dash leg would climb a ruin by its ladder
- **THEN** the step is refused as a climb, as before

#### Scenario: FREE mode
- **WHEN** the player is in FREE mode (key 3) and moves past a ladder
- **THEN** only the distance is counted
