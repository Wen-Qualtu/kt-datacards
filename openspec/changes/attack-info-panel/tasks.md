# Tasks

## 1. Hand-off from the model

- [ ] 1.1 `kt-model-base.lua` `callback_Attack`: remove the chat print, keep `askSpawn`, then call the KT Targeting node `ktAttackInfo({shooter, weapon, color})` when it exists; verify Lua tests (fake roller / node): no `print`, node called once with the weapon index, no error without a node

## 2. Panel on the KT Targeting node

- [ ] 2.1 Store the last targeting result per shooter when a cone measures (cover, obscured, Vantage, invalid, time); verify Lua tests for store, replacement and the age / shooter checks
- [ ] 2.2 Panel helper object beside the dice roller with the three sections (weapon with injured hit, detected modifiers, active attack cards); a new attack replaces it; verify Lua tests on the generated XML for an injured shooter in light cover and for "no target measured"
- [ ] 2.3 Active cards: table-manager adapter + fallback ploy zone, filter on `affects_attacks`, weapon rules under each card name; verify Lua tests with Foregrip (listed with Accurate 1), a non-flagged ploy (not listed) and an old card (skipped, no error)
- [ ] 2.4 Use button on firefight ploys (discard through the manager, fallback return to deck) and the one-time old-card HUD notice; verify Lua tests: Use removes it, a roll alone removes nothing, notice once per card per session

## 3. Build and TTS check

- [ ] 3.1 Agree the table-manager call for "ploys in play" / discard with Spaghetty and wire it into the adapter; verify against his current table manager script
- [ ] 3.2 `$env:PYTHONPATH="."; .venv\Scripts\python.exe -m pytest tests/test_shared_tools.py -q` passes
- [ ] 3.3 Rebuild: `python -m tools.build_generic_objects`; verify `git diff --stat` touches no team boxes
- [ ] 3.4 TTS on acc (base table, "(acc)" Targeting node, Kasrkin box rebuilt with card data): target an enemy in cover, Attack -> pick a weapon -> dice spawn and the panel shows weapon, "Light cover" and Foregrip/Accurate 1; Use a firefight ploy; place an old-box ploy and see the notice once; no chat lines
- [ ] 3.5 Update `.github/copilot-instructions.md` (Attack button / Targeting node notes) and `docs/` with the panel; verify the text matches the spec

## Workflow follow-up

- Requires `ploy-equipment-card-data` on acc first. PR into acc; owner tests; promote acc to main. Possible follow-up change: Accurate vs Retained / Piercing helpers.
