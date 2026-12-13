# Proposal

## Why

When attacking, players check several cards: the weapon's rules on the datacard, the cover / obscured result of targeting, the injured penalty, and which ploys and equipment are in play. Agreed with Spaghetty: no full weapon-rule scripting (discussing rules is part of the game), but the relevant information should be in one place, next to the dice. (Was GitHub issue #107; the Attack button flow it builds on was #104, done.)

## What Changes

- Attack flow: right-click **Attack** opens the datacard ("select a weapon", table manager `efa3fe` `onOperativeRandomize`, as today) -> picking a weapon spawns the dice at the table's dice roller (as today) -> an **attack info panel** appears next to the dice roller, for both players.
- The panel lists, in separate sections:
  - **Weapon**: name, ATK, the hit stat (with the injured +1 shown), DMG and its weapon rules.
  - **Detected modifiers** from our scripts: cover (light / heavy), obscured, Vantage, injured, "not a valid target" — visually separate from weapon rules.
  - **Active ploys / equipment** that affect attacks (card-data flag from `ploy-equipment-card-data`), with the weapon rules each grants under its name; cards that grant none are shown by name only.
- Firefight ploys in the panel get a **Use** button that removes the ploy from play; nothing is removed automatically after a roll. Strategic ploy conditions are not tracked.
- Old cards without card data are left out of the panel (no errors); when such a card is placed in play the placing player gets a one-time HUD notice: "Old card: respawn the team box to use it in the attack panel".
- The chat line "Attacking with ..." goes away (feedback goes to the panel / HUD, never the chat).

## Capabilities

### New Capabilities
- `attack-info-panel`: the per-attack summary shown next to the dice roller (weapon, detected modifiers, active attack ploys / equipment) and its Use / old-card behaviour.

### Modified Capabilities

## Impact

- Depends on `ploy-equipment-card-data` (card data) and Spaghetty's table manager + dice roller (`KTUIDiceRoller` tag, `askSpawn`).
- Model base part `kt-model-base.lua` `callback_Attack` (published through the Extender / card tools / Command Node loader): hand the attack to the KT Targeting node instead of printing to chat.
- KT Targeting node (`shared-targeting-node.lua` + cone): owns the panel, reads the last targeting result for that shooter.
- Rebuild: `python -m tools.build_generic_objects` (nodes, card tools, extender parts); no team boxes change.
