# Spec Delta

## Purpose

Defines the attack info panel: a summary shown next to the dice roller for each attack, listing the weapon, the modifiers our scripts detected and the active ploys and equipment that affect attacks.

## ADDED Requirements

### Requirement: The panel opens when attack dice are rolled
When a player picks a weapon for an operative's attack and the dice spawn at the dice roller, the attack info panel SHALL appear next to that dice roller, visible to all players, replacing the previous attack's panel.

#### Scenario: Shooting with a hot-shot lasgun
- **WHEN** a player right-clicks Attack, picks the hot-shot lasgun on the datacard and the dice spawn
- **THEN** the panel shows that attack next to the dice roller for both players

### Requirement: The panel shows the weapon
The panel SHALL show the weapon's name, ATK, hit stat, DMG and weapon rules; for an injured operative the hit stat SHALL be shown worsened by 1 and marked injured.

#### Scenario: Injured shooter
- **WHEN** an injured operative attacks with a 3+ weapon with Piercing 1
- **THEN** the panel shows hit 4+ (injured) and the weapon rule Piercing 1

### Requirement: Detected modifiers are shown apart from weapon rules
The panel SHALL list the modifiers our scripts detected for that attack (light or heavy cover, obscured, Vantage, injured, not a valid target) in their own section, visually separate from the weapon rules. Without a targeting result for that shooter the section SHALL say that no target was measured.

#### Scenario: Target in light cover
- **WHEN** the shooter's last targeting result is light cover and the player then attacks
- **THEN** the modifiers section shows "Light cover"

#### Scenario: No targeting
- **WHEN** the player attacks without using targeting first
- **THEN** the modifiers section shows that no target was measured

### Requirement: Active attack ploys and equipment are listed
The panel SHALL list the attacking player's ploy and equipment cards in play whose card data flags them as affecting attacks, each with the weapon rules it grants under its name, or its name alone when it grants none.

#### Scenario: Foregrip in play
- **WHEN** the attacking player has Foregrip in play
- **THEN** the panel lists "Foregrip" with "Accurate 1" under it

#### Scenario: Ploy not affecting attacks
- **WHEN** a ploy in play has the affects-attacks flag false
- **THEN** it is not listed

### Requirement: Firefight ploys are removed by Use only
Each firefight ploy listed in the panel SHALL have a Use button that removes that ploy from play; no ploy SHALL be removed automatically after a roll.

#### Scenario: Ploy used
- **WHEN** a player clicks Use next to a firefight ploy in the panel
- **THEN** the ploy is no longer in play and disappears from the panel

#### Scenario: Roll without Use
- **WHEN** an attack is rolled and nobody clicks Use
- **THEN** every listed ploy stays in play

### Requirement: Old cards are skipped without errors
Ploy and equipment cards without card data SHALL be left out of the panel without errors. The first time such a card is put in play in a session, the player who placed it SHALL get a HUD notice to respawn the team box.

#### Scenario: Old box ploy
- **WHEN** a player puts a ploy from a box built before card data in play
- **THEN** that player sees the respawn notice once and the panel ignores the card

### Requirement: Attack feedback stays out of the chat
The attack flow SHALL NOT print to the chat; the information that was printed ("Attacking with ...") SHALL be in the panel.

#### Scenario: Attack rolled
- **WHEN** a player attacks
- **THEN** no chat message is printed
