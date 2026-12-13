# Spec Delta

## Purpose

The Kasrkin Skill at Arms option cards act as team-wide switches: one click on a card switches that option for all of the player's Kasrkin, and the card shows the current state.

## ADDED Requirements

### Requirement: Toggle token on each option card
Each Skill at Arms option card (Light 'Em Up, Strike Fast, Ice In Your Veins, For Cadia!) SHALL show one clickable token above the card's top edge, on the face side. The token SHALL use that option's operative token icon and be larger than the operative token. Skill at Arms card 1 (the rule card) SHALL have no token.

#### Scenario: Option card on the table
- **WHEN** the For Cadia! card is taken out of the box and lies face up
- **THEN** a For Cadia! icon token is shown above the card

#### Scenario: Rule card
- **WHEN** Skill at Arms card 1 lies on the table
- **THEN** it shows no token

### Requirement: Token shows the team state
The token SHALL show the option's state on the player's Kasrkin: full colour when all of them have it on, greyed out when none do, and half-dimmed when some do. Its tooltip SHALL name the option and the state ("on", "off", "on for 2 of 5"). "The player's Kasrkin" SHALL be chosen as the context items do: the last clicking player's own Kasrkin (by owner), or all Kasrkin when the table has only one Kasrkin owner; greyed out when neither applies.

#### Scenario: Mixed state
- **WHEN** 2 of a player's 5 Kasrkin have For Cadia! on
- **THEN** the For Cadia! card's token is half-dimmed with the tooltip "For Cadia!: on for 2 of 5"

#### Scenario: Changed on an operative
- **WHEN** the last Kasrkin without Light 'Em Up gets it through its own health-bar token
- **THEN** the Light 'Em Up card's token turns full colour within 5 seconds

### Requirement: Click toggles the option for all
Clicking the token SHALL switch the option off for all of the clicking player's Kasrkin when any of them has it on, and on for all of them when none has it on. It SHALL only change that option and only on that player's Kasrkin. The result SHALL show on the HUD ("<option> on/off for N Kasrkin"), and the token SHALL update at once.

#### Scenario: All off
- **WHEN** none of the player's Kasrkin have Strike Fast and the player clicks the Strike Fast card's token
- **THEN** all of their Kasrkin have Strike Fast on and the token is full colour

#### Scenario: Mixed goes off
- **WHEN** some of the player's Kasrkin have For Cadia! on and the player clicks the token
- **THEN** none of their Kasrkin have For Cadia! and the token is greyed out

#### Scenario: Mirror match
- **WHEN** both players field Kasrkin and Red clicks the Light 'Em Up token
- **THEN** only Red's Kasrkin change

### Requirement: Clear feedback when nothing can change
When the player has no Kasrkin to switch, or some have an older model script, the click SHALL tell the player the same way the context items do ("None of the Kasrkin are yours: ...", "No Kasrkin with Skill at Arms found ...", "N Kasrkin have an older script: use Load stats on them again.") and SHALL NOT change any operative it cannot switch.

#### Scenario: No own Kasrkin in a mirror match
- **WHEN** a player who owns no Kasrkin clicks a token while two other players own Kasrkin
- **THEN** nothing changes and the player is told none of the Kasrkin are theirs

### Requirement: Context items stay
The option cards SHALL keep the right-click items "All my Kasrkin: on" and "All my Kasrkin: off", which set the option explicitly (no toggle) and update the token.

#### Scenario: Explicit on from the menu
- **WHEN** some of the player's Kasrkin have Ice In Your Veins and the player picks "All my Kasrkin: on"
- **THEN** all of their Kasrkin have it on and the token is full colour
