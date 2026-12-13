# Spec Delta

## Purpose

Lets a player update a single operative model on the table to the latest published datacard data (balance changes), without placing it on its card again, while keeping the choices made for that model.

## ADDED Requirements

### Requirement: Every operative can update itself
Every operative model with our model script SHALL have an "Update model" context item that fetches the latest published data for that operative.

#### Scenario: Balance change published
- **WHEN** a player uses Update model on a Kasrkin Sergeant after its APL was changed in the published data
- **THEN** the model's APL becomes the new value and the HUD lists "APL 3 -> 2"

#### Scenario: Nothing changed
- **WHEN** the published data matches the model
- **THEN** nothing changes and the HUD says "Already up to date"

### Requirement: The loadout is kept
Update model SHALL keep the model's current weapons (matched by name) and update their profiles; it SHALL NOT add weapons the player didn't choose. A weapon that no longer exists in the published data SHALL be removed and named in the HUD.

#### Scenario: Weapon profile changed
- **WHEN** the model carries a Bolt pistol whose published DMG changed from 3/4 to 4/5
- **THEN** the model's Bolt pistol shows DMG 4/5 and the other loadout options are not added

#### Scenario: Weapon removed from the datacard
- **WHEN** a weapon the model carries is no longer on the published datacard
- **THEN** it is removed and the HUD says so

### Requirement: Player choices and game state are kept
Update model SHALL keep the model's wounds taken, order, owner, facing, faction-rule choices, counters and team-feature state, and SHALL re-apply active team features (e.g. Light 'Em Up Severe, Pyromortis APL) on top of the new data.

#### Scenario: Injured model with a Mark of Chaos
- **WHEN** a Legionary with 5 wounds lost and Mark of Khorne uses Update model
- **THEN** it still has 5 wounds lost and Mark of Khorne after the update

#### Scenario: Skill at Arms active
- **WHEN** a Kasrkin with Light 'Em Up on uses Update model
- **THEN** its ranged weapons show the new profiles with Severe added

### Requirement: The model knows its source
Load stats and the Command Node SHALL record the team and operative a model was loaded from. Models without that record SHALL be matched by their team keyword and operative name; if no match is found, Update model SHALL tell the player to use Load stats once.

#### Scenario: Old model
- **WHEN** a model loaded before this change uses Update model and its team keyword and name match a published operative
- **THEN** it updates like a new model and records its source for next time

#### Scenario: Unknown model
- **WHEN** no published operative matches
- **THEN** the HUD says "Use Load stats on its card once" and nothing changes

### Requirement: One published structure per team
The pipeline SHALL publish each team as a team index (team-level data and the list of operatives with file names and versions) plus one data file per operative. Operative data SHALL exist only in the operative files.

#### Scenario: Published files
- **WHEN** the Kasrkin box is generated
- **THEN** there is a Kasrkin team index listing every operative, and one file per operative holding its datacard data

### Requirement: Update model downloads only its operative
Update model SHALL download only that operative's file (and the team index only when it must resolve an old model's source).

#### Scenario: Model with a source record
- **WHEN** a model with a recorded source uses Update model
- **THEN** exactly one operative file is requested

### Requirement: The Command Node reads the same structure
The Command Node SHALL load a team from its index and the operative files, and SHALL produce the same models as before for the same data.

#### Scenario: Team setup
- **WHEN** a player picks Kasrkin in the Command Node
- **THEN** it reads the Kasrkin index and operative files, and the placed models match those loaded by the card boxes

### Requirement: The old team file keeps working during the move
The combined team data file SHALL stay published, generated from the index and operative files, until no published reader uses it.

#### Scenario: Old Command Node on a table
- **WHEN** a Command Node from before this change loads a team
- **THEN** it still finds the combined team data file with the current data
