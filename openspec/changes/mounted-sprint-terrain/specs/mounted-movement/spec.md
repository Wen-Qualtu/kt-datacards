# Spec Delta

## Purpose

Defines how the Sprint, Turn and Leap tool measures, charges and limits the movement of MOUNTED operatives (Exodite Dragon Masters) over terrain, following Drakesteed Agility, the Leap ploy and the official pivot FAQ.

## ADDED Requirements

### Requirement: Low terrain crossed during a Sprint is Accessible
A Sprint leg SHALL add 1" to the distance moved for each terrain part less than 2" tall that the operative's base crosses, and the readout SHALL show that extra cost. The leg's total still rounds up to the nearest inch.

#### Scenario: Crossing a barricade
- **WHEN** a MOUNTED operative sprints 4" forwards over one barricade 1" tall
- **THEN** the leg costs 5" and the readout shows "+1" Accessible"

#### Scenario: Crossing two low parts
- **WHEN** a Sprint leg crosses two separate terrain parts each less than 2" tall
- **THEN** the leg costs its measured length + 2", rounded up to the inch

#### Scenario: Open ground
- **WHEN** a Sprint leg crosses no terrain
- **THEN** the leg costs its measured length rounded up to the inch, as before

### Requirement: Sprint cannot cross tall terrain or Walls
A Sprint leg SHALL be refused when the base would cross a terrain part 2" tall or taller, or Wall terrain. The refused leg SHALL be shown in red with the reason and SHALL NOT be committed.

#### Scenario: Ruin wall in the way
- **WHEN** a Sprint leg would pass through a ruin wall 3" tall
- **THEN** the step is refused with "can't cross terrain 2" or taller"

#### Scenario: Close Quarters wall
- **WHEN** a Sprint leg would pass through a Close Quarters wall
- **THEN** the step is refused with "blocked by a wall"

### Requirement: Sprint cannot climb or end on high Vantage
A Sprint SHALL NOT climb onto terrain, and SHALL NOT end on Vantage more than 2" above the killzone floor. An ending location on such Vantage SHALL be refused with the reason.

#### Scenario: Ending on a high platform
- **WHEN** a Sprint would end on a platform 3" above the killzone floor
- **THEN** the action cannot finish there and the readout says "can't end on Vantage higher than 2""

#### Scenario: Ending on a low platform
- **WHEN** a Sprint ends on terrain 1.5" above the killzone floor that it reached as Accessible
- **THEN** the action finishes normally

### Requirement: Sprint moves through operatives
A Sprint leg SHALL be allowed to pass through friendly and enemy operatives at no extra cost; only the end position must be clear of other operatives.

#### Scenario: Passing an enemy
- **WHEN** a Sprint leg passes through an enemy operative's base and ends clear of it
- **THEN** the leg is committed with no extra cost

#### Scenario: Ending on an operative
- **WHEN** a Sprint would end overlapping another operative's base
- **THEN** the action cannot finish there and the readout says why

### Requirement: Pivots pass through low terrain and operatives
A pivot during Sprint or Turn SHALL be allowed through operatives and terrain parts no more than 2" tall, excluding Wall terrain. The position after the action SHALL be a place the operative can be placed.

#### Scenario: Pivot over a barricade
- **WHEN** a MOUNTED operative pivots 45° and its base sweeps over a 1" barricade, ending clear of it
- **THEN** the pivot is allowed

#### Scenario: Pivot ending inside terrain
- **WHEN** a pivot would leave the base overlapping a terrain part
- **THEN** the action cannot finish in that position and the readout says why

#### Scenario: Pivot through a wall
- **WHEN** the base would sweep through Wall terrain during a pivot
- **THEN** the pivot is refused with "can't pivot through a wall"

### Requirement: Leap respects tall terrain and high Vantage
A Leap SHALL refuse a new location whose 1" horizontal distance is measured through a terrain feature more than 2" tall, or that is on Vantage more than 2" above the killzone floor.

#### Scenario: Leap across a tall wall
- **WHEN** a Leap location is 1" away on the other side of a 3" wall
- **THEN** the location is refused with the reason

#### Scenario: Leap onto low terrain
- **WHEN** a Leap location is 1" away on terrain 1" above the killzone floor with nothing taller in between
- **THEN** the Leap is allowed

### Requirement: Equipment terrain crossed is reported
When a Sprint crosses an equipment terrain feature, the tool SHALL remind the player to remove that feature from the battle; it SHALL NOT remove the object itself.

#### Scenario: Sprinting through equipment
- **WHEN** a Sprint leg crosses a terrain feature named as equipment (e.g. "Portable barricade")
- **THEN** the HUD notes "remove <name> from the battle (Sprint)"

### Requirement: FREE mode ignores terrain
Key 5 SHALL switch the current Sprint / Turn / Leap between AUTO (all terrain rules) and FREE (distance only, as before this change), and the readout SHALL show [FREE] while it is on. Every action SHALL start in AUTO. (Keys 1-4 already choose the Sprint step mode, 9 finishes and 0 cancels.)

#### Scenario: Unnamed terrain
- **WHEN** the player presses 5 during a Sprint
- **THEN** terrain costs and refusals stop applying for that action and the readout shows [FREE]
