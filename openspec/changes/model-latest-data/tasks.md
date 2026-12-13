# Tasks

## 1. Published per-operative data

- [ ] 1.1 `extract_stats` writes the team index + per-operative files as the one source, and derives the legacy `<team>-team-data.json` from the same objects; verify a pipeline test for Kasrkin (index lists every operative, operative files hold the entries, legacy file identical to today's)
- [ ] 1.2 One loader `load_team_data(team)` (index + operative files -> today's dict) used by `tts_impl`, `tools/check_gmnotes_parity.py`, `tools/build_weapon_rule_types.py`; verify the GMNotes parity check shows no change for all teams
- [ ] 1.3 Command Node loads a team from the index + operative files (parallel requests) into the same payload; verify `tests/command-node-test.lua` / `tests/test_command_node.py` with the new URLs and an unchanged result

## 2. Shared apply rules

- [ ] 2.1 Move the stats / weapons / description apply rules into `kt-apply-data.lua`, composed into the card loader and the model base; verify the existing card loader tests in `tests/test_shared_tools.py` / `tests/test_command_node.py` pass unchanged
- [ ] 2.2 Card loader and Command Node write `state.kt_source = {team, operative}`; verify Lua tests for both

## 3. Update model on the model

- [ ] 3.1 "Update model" context item in `kt-model-base.lua`: resolve the source (kt_source, else keyword + name), download the operative file, apply with loadout merge and kept choices, HUD summary; verify fengari tests: APL change, weapon profile change, removed weapon, no change, unknown model, old model matched by keyword
- [ ] 3.2 Keep wounds / order / owner / facing / counters / faction-rule abilities and re-apply team features (Skill at Arms, Pyromortis); verify Lua tests with an injured model with a Mark and a Kasrkin with Light 'Em Up

## 4. Docs, build and TTS check

- [ ] 4.1 Document Update model in `.github/copilot-instructions.md` (model script section) and `docs/ktui-extender.md`; verify the text matches the specs
- [ ] 4.2 Rebuild: `python -m pipeline.main --source warcom --step generate_tts --force` (card loader in every box) + `python -m tools.build_generic_objects`; revert dice-only `?v=` churn; verify the manager bag stays under 100 MB and the full test suite passes
- [ ] 4.3 TTS on acc: load a Kasrkin with an old build, edit a value in the published acc data (test branch), use Update model: the HUD lists the change, loadout / wounds / Skill at Arms kept; an old model without kt_source still updates

## Workflow follow-up

- PR into acc; owner tests; promote acc to main.
