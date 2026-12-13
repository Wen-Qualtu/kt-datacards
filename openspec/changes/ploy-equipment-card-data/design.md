# Design

## Context

- Ploy / equipment cards are created by `create_deck` / the card-object builders in `pipeline/steps/tts_impl.py` with `GMNotes: ""` and the single-object updater as `LuaScript`. `_find_datacards` deliberately skips decks named Equipment / Strategy Ploys / Firefight Ploys.
- Card text: `layers/integration/<team>/content/<team>-content.json` -> `equipment`, `firefight_ploys`, `strategy_ploys` (`{name, text}`; `name` is the card slug, e.g. `foregrip`; the text starts with team / kind / title lines and the lore line, then the rules).
- Weapon-rule names: `config/weapon_rules.json` (`Accurate x`, `Balanced`, `Lethal x+`, `Piercing x`, ...); `_match_weapon_rules` already matches them in weapon-profile text.
- `faction-rules-trays` will put a rule ID in some option cards' GMNotes; `model-latest-data` will publish a team index that also lists ploys / equipment.

## Goals / Non-Goals

**Goals:** small, stable per-card JSON; deterministic flag rules; a review loop that catches new cards.

**Non-Goals:** encoding ploy conditions or effects; operative datacard changes; any table-side behaviour (that is `attack-info-panel`).

## Decisions

1. **GMNotes shape** (compact JSON, same encoding as datacards):
   `{"kt_card": 1, "kind": "equipment", "name": "Foregrip", "weapon_rules": ["Accurate 1"], "affects_attacks": true}`.
   `kt_card` is the schema version. Other keys (e.g. the trays' rule ID) may sit beside these; readers ignore unknown keys. *Alternative:* a Lua script var — rejected, GMNotes is what the table manager and our tools already read.
2. **Rule matching on the rules part only**: skip the header lines and the lore sentence (first sentence after the title) so flavour text can't add rules; match weapon-rule names as whole words, case-insensitive, with the `x` / `x+` value captured (`Accurate 1`, `Lethal 5+`). Reuse the `config/weapon_rules.json` names, not a second list.
3. **Overrides**: `config/card_attack_flags.yaml`, `{team: {card-slug: true|false}}` with an optional comment per entry. `true` sets the flag for keyword-only cards; `false` clears it for a card that names a weapon rule but doesn't affect the attack roll (e.g. one that only removes a rule from enemies, if review says so).
4. **Keyword check for the report only**: phrases such as "attack dice", "re-roll", "hit stat", "Normal Dmg", "Critical Dmg", "retain", "shooting", "fighting", "retaliating". Keywords never set the flag by themselves (false positives are common); they only list candidates.
5. **Report**: `python -m tools.report_attack_cards [--teams a,b]` prints candidates (team, kind, slug, matched keywords, first rules line). Run after each balance drop; part of the review checklist.
6. **Build**: data comes from the content JSON at `generate_tts`; the card's `Nickname` / slug is the join key. If `model-latest-data` lands first, the index's ploy / equipment entries get the same fields from the same function.

## Risks / Trade-offs

- [Text says "does not have the Piercing weapon rule"] -> listed as a rule; review sets `false` or a negation check skips "not have the"; tests cover it.
- [All 50 boxes rebuild] -> one deliberate `--force` generate_tts; check that only GMNotes and `lastUpdate` changed (no image / `?v=` churn).
- [Manifest bag size] -> ~100 bytes per card, negligible.

## Migration Plan

- Build all boxes on acc; verify diffs are GMNotes-only; owner reviews the first report and the override file; promote. Old boxes keep working (no data = old card).
