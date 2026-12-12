# Spec Delta

## Purpose

Defines how the targeting tool decides cover and obscured when the target is an Exodite Dragon Masters MOUNTED operative, following Draconic Cavalry Tactics: only wholly intervening Heavy terrain parts at least 2" tall count.

## ADDED Requirements

### Requirement: MOUNTED targets are identified by keyword
The MOUNTED cover rule SHALL apply only when the target operative has both the EXODITE DRAGON MASTER and MOUNTED keywords. Other targets, and MOUNTED operatives that are shooting, SHALL keep the normal cover and obscured results.

#### Scenario: Exodite rider as target
- **WHEN** a player targets an operative with keywords EXODITE DRAGON MASTER and MOUNTED
- **THEN** the MOUNTED cover rule is applied

#### Scenario: Drakolithe as target
- **WHEN** a player targets an Exodite Dragon Masters operative without the MOUNTED keyword
- **THEN** the normal cover rules are applied

#### Scenario: MOUNTED shooter
- **WHEN** a MOUNTED operative shoots a non-MOUNTED target behind Light cover
- **THEN** the target gets Light cover as normal

### Requirement: Light terrain gives a MOUNTED target no cover
A MOUNTED target SHALL NOT be in cover from or obscured by Light terrain.

#### Scenario: Behind a barricade
- **WHEN** the only terrain within the MOUNTED target's 1" that the lines cross is a Light barricade
- **THEN** the result is "No cover" and key 4 lists the barricade as ignored: Light

### Requirement: Terrain parts under 2" give a MOUNTED target no cover
A MOUNTED target SHALL NOT be in cover from or obscured by terrain parts less than 2" tall, measured where the targeting lines cross them.

#### Scenario: Low Heavy rubble
- **WHEN** every targeting line crosses Heavy rubble 1.5" tall within the target's 1"
- **THEN** the result is "No cover" and key 4 lists the rubble as ignored: under 2" tall

### Requirement: Only wholly intervening terrain counts for a MOUNTED target
A MOUNTED target SHALL only be in cover from, or obscured by, terrain that every targeting line from the shooter's chosen point crosses with a qualifying part (Heavy, at least 2" tall).

#### Scenario: Partly covered by a wall
- **WHEN** some targeting lines pass beside a 3" Heavy wall within the target's 1"
- **THEN** the result is "No cover" and key 4 lists the wall as ignored: not wholly intervening

#### Scenario: Fully behind a wall
- **WHEN** every targeting line crosses a 3" Heavy wall within the target's 1"
- **THEN** the result is "Heavy cover"

#### Scenario: Obscured by a tall ruin
- **WHEN** every targeting line crosses a 3" Heavy ruin more than 1" from both operatives
- **THEN** the result includes "Obscured"

### Requirement: Normal cover conditions still apply
Terrain that passes the MOUNTED filter SHALL still need the normal conditions: cover only from terrain within the target's 1" control range, obscured only from Heavy terrain more than 1" from both operatives, and no cover when the operatives are within 2" of each other.

#### Scenario: Within 2"
- **WHEN** a MOUNTED target is 1.5" from the shooter behind a wholly intervening 3" Heavy wall
- **THEN** the result says all cover is ignored (within 2")

### Requirement: The HUD says the MOUNTED rule was used
When the MOUNTED rule changes or decides the result, the HUD SHALL add a note "MOUNTED: only wholly intervening Heavy 2"+ terrain", and key 4 SHALL give the reason for every crossed piece the rule ignored.

#### Scenario: Explaining a result
- **WHEN** the player presses 4 while targeting a MOUNTED operative behind a Light barricade and a partly crossed wall
- **THEN** the report lists "barricade: ignored (Light)" and "wall: ignored (not wholly intervening)"
