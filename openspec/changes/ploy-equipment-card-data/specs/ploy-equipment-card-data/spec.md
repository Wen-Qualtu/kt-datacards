# Spec Delta

## Purpose

Defines the machine-readable data that firefight ploy, strategy ploy and faction equipment cards carry in Tabletop Simulator, so table tools can find the cards that affect attacks and the weapon rules they grant.

## ADDED Requirements

### Requirement: Ploy and equipment cards carry card data
Every firefight ploy, strategy ploy and faction equipment card in a team box SHALL carry GMNotes JSON with a schema version, its kind (`firefight-ploy`, `strategy-ploy` or `equipment`), its card name, a list of weapon rules and an affects-attacks flag.

#### Scenario: Equipment card in a new box
- **WHEN** a player spawns a Kasrkin box built after this change and reads the Foregrip card's GMNotes
- **THEN** it has the schema version, kind `equipment`, name `Foregrip`, weapon rules and the flag

### Requirement: Weapon rules named on the card are listed
The weapon-rule list SHALL contain every weapon rule from the game's weapon-rule list that the card text grants, with its value where it has one (e.g. `Accurate 1`, `Piercing 1`), each once, in the order they appear.

#### Scenario: Foregrip
- **WHEN** the card text says weapons "have the Accurate 1 weapon rule"
- **THEN** the list is `["Accurate 1"]`

#### Scenario: Ploy granting Balanced
- **WHEN** a ploy's text gives a weapon the Balanced weapon rule
- **THEN** the list is `["Balanced"]`

#### Scenario: No weapon rule
- **WHEN** a ploy names no weapon rule
- **THEN** the list is empty

### Requirement: Cards naming a weapon rule affect attacks
A card whose weapon-rule list is not empty SHALL have the affects-attacks flag set, unless the reviewed override file turns it off for that card.

#### Scenario: Foregrip flag
- **WHEN** Foregrip's list is `["Accurate 1"]`
- **THEN** its affects-attacks flag is true

### Requirement: Reviewed cards without weapon rules can affect attacks
A card without weapon rules SHALL have the affects-attacks flag set only when the reviewed override file marks it; otherwise the flag SHALL be false.

#### Scenario: Re-roll ploy marked in review
- **WHEN** a ploy lets the player re-roll attack dice and the override file marks it
- **THEN** its affects-attacks flag is true and its weapon-rule list is empty

#### Scenario: Unreviewed keyword hit
- **WHEN** a ploy mentions "attack dice" but is not in the override file
- **THEN** its flag is false and it appears in the review report

### Requirement: Candidates are reported for review
The pipeline SHALL provide a report listing, per team, the ploy and equipment cards whose text matches attack or dice keywords but that have no weapon rules and no override entry.

#### Scenario: New balance drop
- **WHEN** a team gets a new ploy that changes hit rolls and the report is run
- **THEN** that ploy is listed for that team

### Requirement: The schema version tells old cards from new ones
The schema version SHALL be a positive integer that increases whenever the card-data fields change incompatibly. A card without card data (empty or non-JSON GMNotes) SHALL be treated by table tools as an old card.

#### Scenario: Card from an old box
- **WHEN** a table tool reads a ploy card spawned from a box built before this change
- **THEN** it finds no card data and treats the card as old

### Requirement: Card images do not change
Adding card data SHALL NOT change any card image file or its URL version.

#### Scenario: Box rebuild
- **WHEN** the boxes are rebuilt with card data
- **THEN** every card's face and back URL is identical to before
