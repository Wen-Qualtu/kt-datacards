# Spec Delta

## Purpose

Lets players apply faction-rule options the way they would at a physical table: by placing the chosen option cards in trays on a Faction Rules node, which then applies or removes those options on their operatives.

## ADDED Requirements

### Requirement: The node comes with the team's box
The Kasrkin box SHALL contain a Faction Rules node. Place and KT table SHALL put it in the space above the token bag on the player's side (Blue and Red), and Recall SHALL return it to the box.

#### Scenario: KT table placement
- **WHEN** the Blue player uses KT table on the Kasrkin box
- **THEN** the Faction Rules node lands above the Blue token bag

### Requirement: Start creates the trays for one owner
Clicking Start on the node SHALL spawn 2 card trays next to it and make the clicking player its owner. Clicking Start again SHALL NOT create more trays.

#### Scenario: First start
- **WHEN** the Red player clicks Start
- **THEN** 2 trays appear and the HUD says the node belongs to Red

### Requirement: A card in a tray turns its option on
Placing a Skill at Arms option card in a tray SHALL turn that option on for all of the owner's Kasrkin operatives, and the HUD SHALL show the option and how many operatives changed.

#### Scenario: Strike Fast in a tray
- **WHEN** the owner drops the Strike Fast card in a tray
- **THEN** every Kasrkin of the owner gets Strike Fast (token lit, +1" on Reposition) and the opponent's Kasrkin don't

### Requirement: Taking a card out turns its option off
Removing an option card from a tray SHALL turn that option off for all of the owner's Kasrkin, unless the same option is still in the other tray.

#### Scenario: Card lifted off
- **WHEN** the owner lifts the Light 'Em Up card out of its tray
- **THEN** Severe is removed from the owner's Kasrkin ranged weapons

### Requirement: Only option cards are accepted
A tray SHALL ignore objects that are not faction-rule option cards with a known rule ID, and SHALL hold at most one card.

#### Scenario: Wrong card
- **WHEN** a player drops a strategy ploy card in a tray
- **THEN** nothing changes and the HUD says the card isn't a Skill at Arms option

### Requirement: Option cards carry a rule ID
The build SHALL give each Skill at Arms option card a rule ID in its GMNotes (rule and option), so the trays can recognise it.

#### Scenario: Built card
- **WHEN** the Kasrkin box is generated
- **THEN** the For Cadia! card's GMNotes holds rule "kasrkin-skill-at-arms" and option "cadia"
