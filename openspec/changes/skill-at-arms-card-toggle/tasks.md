# Tasks

## 1. Icon URLs for card scripts

- [ ] 1.1 Add optional `pictures: {VAR: repo path}` to team-config `card_scripts` in `tts_impl._card_scripts` (written as `VAR = "<raw main URL>"`, like `_MODEL_FEATURES`). Set `KT_SAA_ICON_URL` on kasrkin cards 2-5 to their option's `config/teams/kasrkin/ui-icons/kasrkin-*.png`, and update the comment in `config/team-config.yaml`. Verify by extending `test_kasrkin_skill_at_arms_per_operative_and_option_cards` (card5 script has `KT_SAA_ICON_URL = ".../kasrkin-for-cadia.png"`): `$env:PYTHONPATH="."; .venv\Scripts\python.exe -m pytest tests/test_shared_tools.py -q -k skill_at_arms`

## 2. Toggle token on the card

- [ ] 2.1 In `kasrkin-skill-at-arms-card.lua`, add the card XML UI token (custom asset from `KT_SAA_ICON_URL`, Image with onClick, above the top edge, face side, about 1.5x the operative token; attributes re-applied after `Wait.frames(..., 5)`). Skip it when `KT_SAA_ICON_URL` is missing. Verify in the Lua test (fake `self.UI` records the XML and assets) that the XML has one Image with the icon.
- [ ] 2.2 Add the state count and look (white all on / grey `#5A5A5A99` none / `#FFFFFF80` mixed, tooltip "<label>: on", ": off", ": on for N of M"), plus last-clicker steam id saved in `script_state`, falling back to the single-owner rule. Verify with Lua test cases: none, mixed (tooltip "on for 1 of 2"), all.
- [ ] 2.3 Add the click toggle (any on → `setAll(off)`, none on → `setAll(on)`, refresh at once). Context items also remember the clicker and refresh. Verify with Lua test cases: none → all on, mixed → all off, mirror match changes only the clicker's Kasrkin, and a non-owner in a mirror match gets the "None of the Kasrkin are yours" message with no change.
- [ ] 2.4 Add the 3 s polling refresh (`Wait.time` repeating, attributes set only on change, stopped in `onDestroy`). Verify in the Lua test that a change made through an operative token shows on the card after the poll callback runs.
- [ ] 2.5 Update the "Team features on the model" paragraph in `.github/copilot-instructions.md` (Skill at Arms option cards: toggle token) and the header comment of `kasrkin-skill-at-arms-card.lua`. Verify the text matches the behavior in the specs.

## 3. Build and TTS test

- [ ] 3.1 Rebuild only the Kasrkin box on a feature branch from acc: `python -m pipeline.main --source warcom --step generate_tts --force --teams kasrkin`. Revert churn in other teams' files, `team-urls.json` entries other than kasrkin, and `lastUpdate` / `?v=`-only diffs (see "Rebuilding one team"). Verify with `git diff --numstat` that only kasrkin output changed, and that the box's cards 2-5 carry the script with acc icon URLs.
- [ ] 3.2 TTS test on acc with the "(acc)" Kasrkin box. Take out cards 1-5: only 2-5 show a token above the card. Load stats on 3+ Kasrkin. Click For Cadia!: all on, token white, HUD "For Cadia! on for N Kasrkin", melee Atk +1. Switch one operative off with its own health-bar token: the card turns half-dimmed within ~3 s, tooltip "on for N-1 of N". Click: all off, grey. Flip the card: no token on the back. Right-click "All my Kasrkin: on" still works and the token follows. Tune position/size here and re-run 3.1 if changed.
