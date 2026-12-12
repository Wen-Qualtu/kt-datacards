# Tasks

## 1. Rule IDs on option cards

- [ ] 1.1 Add team-config `card_gmnotes` (card nickname -> {kt_rule, option}) for Kasrkin Skill at Arms cards 2-5 and write it in `tts_impl` next to `_add_card_scripts`; verify a pytest in `tests/test_shared_tools.py` that card5's GMNotes holds rule "kasrkin-skill-at-arms" / option "cadia"

## 2. Faction Rules node

- [ ] 2.1 Write `faction-rules-node.lua`: Start spawns 2 trays (once), records the owner, rule table for Kasrkin; verify a fengari Lua test that a second Start makes no new trays
- [ ] 2.2 Tray enter / leave: known rule ID -> `ktSkillAtArmsSet` on the owner's Kasrkin, unknown cards ignored, one card per tray, option kept while still in the other tray, HUD message; verify Lua tests for drop, lift, wrong card, same option in both trays, opponent's Kasrkin untouched
- [ ] 2.3 Re-apply on load from cards found in the trays; verify a Lua test
- [ ] 2.4 Self-update manifest under `scripts/faction-rules-node/` and the saved object in `tools.build_generic_objects`; verify the build writes manifest + saved object and tests cover the manifest fields

## 3. Box integration

- [ ] 3.1 Put the node in the Kasrkin box (tag `KTFactionRulesNode`) and add `faction_rules_node` to `determineCardType`, WORKSHOP_POSITIONS (Blue / Red) and the stored layout; verify a test on the generated box
- [ ] 3.2 Measure the free spot above the token bag in TTS (Blue and Red) and set the positions; verify KT table places it there

## 4. Docs, build and TTS check

- [ ] 4.1 Document the node in `.github/copilot-instructions.md` (Team features section) and `docs/`; verify the text matches the specs
- [ ] 4.2 Rebuild: `python -m pipeline.main --source warcom --step generate_tts --force --teams kasrkin` + `python -m tools.build_generic_objects`, revert other teams' churn; verify `git diff --stat` shows only Kasrkin + generic objects
- [ ] 4.3 TTS on acc: spawn the Kasrkin box, KT table (node above the token bag), Start, drop Strike Fast and Light 'Em Up in the trays (tokens light up, +1" Reposition with the (acc) Move node, Severe on the datasheet), lift one out (undone), opponent's Kasrkin unchanged

## Workflow follow-up

- PR into acc; owner tests in TTS; promote. Close GitHub #148 with a link to this change.
