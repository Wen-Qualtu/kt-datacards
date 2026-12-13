# Spec Delta

## Purpose

Defines how the movement and targeting tools decide which table objects are the game board, which are terrain and which are ignored, using the KT24 base table's terrain tags when present.

## ADDED Requirements

### Requirement: A tagged game board is never terrain
An object tagged `KT_GameBoard` SHALL never block or cost movement and SHALL never give cover or obscure, whatever its size, type or name.

#### Scenario: Small tagged mat
- **WHEN** a map's mat tagged `KT_GameBoard` is narrower than 12" on its short side
- **THEN** a Reposition across it has no climb, drop or wall from the mat

### Requirement: A tagged game board is a floor
An object tagged `KT_GameBoard` SHALL count as the killzone floor for surface height, drops and targeting floor checks.

#### Scenario: Drop onto the board
- **WHEN** a model drops from a platform onto the tagged board
- **THEN** the drop is measured to the board's surface

### Requirement: Tagged terrain is terrain
An object tagged `KT_Terrain` SHALL count as terrain for movement and targeting even when its type or size would otherwise make it ignored as a board or mat, unless it also carries an operative, token or tool tag that is always ignored (`KTUIMini`, `KTUIToken*`, `KT24Token`, our catcher / active-tool tags).

#### Scenario: Large Board-type ruin
- **WHEN** a ruin of type Board, 13" on its short side, is tagged `KT_Terrain`
- **THEN** moving into it is blocked or charged as terrain and a line through it gives cover

### Requirement: Untagged objects keep the current rules
An object with neither `KT_GameBoard` nor `KT_Terrain` SHALL be classified exactly as before this change (type, size, ignore tags and name lists).

#### Scenario: Table without the autotagger
- **WHEN** no object on the table has either tag
- **THEN** movement and targeting results are the same as before this change

#### Scenario: Barricade placed after tagging
- **WHEN** a player places an untagged barricade on a tagged map
- **THEN** it still counts as terrain through the current rules

### Requirement: Terrain type still comes from names and descriptions
Light / Heavy typing, no-cover pieces, openings and objective-marker terrain SHALL keep using the object's name and description, with or without the tags.

#### Scenario: Tagged light barricade
- **WHEN** a piece tagged `KT_Terrain` is named "Light barricade"
- **THEN** a line through it gives light cover

### Requirement: Edge tracing uses the tagged board's area
When a `KT_GameBoard` object is on the table, the raised-area edge trace at a move start SHALL cover the terrain within that board's bounds instead of a fixed radius around the moving model; without one it SHALL keep the current radius.

#### Scenario: Model in a board corner
- **WHEN** a model in a corner of a tagged 30" x 22" board starts a move
- **THEN** edges of raised terrain anywhere on that board are traced, and none of the terrain off the board
