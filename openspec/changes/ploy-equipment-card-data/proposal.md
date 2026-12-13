# Proposal

## Why

The planned attack-info panel (change `attack-info-panel`) must show the active ploys and equipment that affect an attack, and the weapon rules they grant. Today ploy and equipment cards in the boxes carry no data at all: their GMNotes are empty and only the single-object updater script is on them (checked in `output/kasrkin/tts_objects/Kasrkin.json`, e.g. `kasrkin-foregrip`). The rule text exists only in the pipeline content (`layers/integration/<team>/content/<team>-content.json`, `equipment` / `firefight_ploys` / `strategy_ploys`). (Was GitHub issue #106.)

Example (Kasrkin, Foregrip):
> Whenever a friendly KASRKIN operative is shooting an operative within 3" of it, ranged weapons on its datacard (excluding weapons that include 'pistol' in their name ...) have the Accurate 1 weapon rule.

## What Changes

- Every firefight ploy, strategy ploy and faction equipment card gets GMNotes JSON with: a card-data **schema version**, its **kind** and **name**, the **weapon rules** it names (e.g. Foregrip -> `["Accurate 1"]`, a ploy granting Balanced -> `["Balanced"]`), and an **affects attacks** flag.
- The flag is set automatically when the card names a weapon rule; cards that affect rolling without naming one are found by a keyword check and confirmed by hand in a reviewed override file, which also allows forcing the flag off.
- A review report lists the keyword-only candidates per team, so new balance drops get reviewed.
- Operative datacards are unchanged in this change.

## Capabilities

### New Capabilities
- `ploy-equipment-card-data`: the machine-readable data carried by ploy and equipment cards (weapon rules, affects-attacks flag, schema version).

### Modified Capabilities

## Impact

- `pipeline/steps/tts_impl.py`: GMNotes for ploy / equipment cards (next to `create_deck` / the card objects), reusing `_match_weapon_rules` and `config/weapon_rules.json` for rule names.
- New reviewed override file `config/card_attack_flags.yaml`; a report tool (`python -m tools.report_attack_cards`).
- Tests: a new focused test file for the parsing and flag rules.
- Rebuild: every team's box changes once (new GMNotes): `python -m pipeline.main --source warcom --step generate_tts --force`; card images and their `?v=` must not change.
- Interacts with `faction-rules-trays` (adds a rule ID to option-card GMNotes; both keys live in the same JSON) and `model-latest-data` (if it lands first, this data is part of its team index too).
