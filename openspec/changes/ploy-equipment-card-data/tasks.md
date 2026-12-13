# Tasks

## 1. Parse card data

- [ ] 1.1 Add a pure function (pipeline utils) that takes a ploy / equipment `{name, text}` and returns `{kt_card, kind, name, weapon_rules, affects_attacks}` from the rules part of the text and the `config/weapon_rules.json` names; verify `$env:PYTHONPATH="."; .venv\Scripts\python.exe -m pytest tests/test_card_attack_data.py -q` with Foregrip -> `["Accurate 1"]`, a Balanced ploy, a lore-only mention ignored, a "does not have the ... rule" case, and no-rule -> `[]`
- [ ] 1.2 Load `config/card_attack_flags.yaml` overrides (true for keyword-only cards, false to clear); verify tests for both directions and an unknown slug warning

## 2. Box build and report

- [ ] 2.1 `tts_impl`: write the JSON into the GMNotes of every firefight ploy, strategy ploy and equipment card, keeping other GMNotes keys (trays' rule ID); verify a test that builds one team's box and reads the GMNotes back, and that face / back URLs are unchanged
- [ ] 2.2 `tools/report_attack_cards.py`: keyword candidates without rules or override, per team; verify a test on a fixture team and run it for all teams
- [ ] 2.3 First review: run the report for all teams, fill `config/card_attack_flags.yaml` with the owner; verify the report then lists nothing unreviewed

## 3. Rebuild and TTS check

- [ ] 3.1 Rebuild all boxes: `python -m pipeline.main --source warcom --step generate_tts --force`; verify `git diff --numstat` shows only box JSON changes (no images, no `?v=` churn in `*-object-urls.json`) and the GMNotes parity baseline is re-recorded for the intended change
- [ ] 3.2 TTS on acc: spawn the Kasrkin box, right-click Foregrip -> GMNotes shows the JSON; a ploy without rules shows `affects_attacks: false`
- [ ] 3.3 Document the GMNotes fields next to the datacard GMNotes notes in `.github/copilot-instructions.md`

## Workflow follow-up

- PR into acc; owner tests; promote acc to main. Unblocks `attack-info-panel`.
