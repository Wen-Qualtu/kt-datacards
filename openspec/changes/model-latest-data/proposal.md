# Proposal

## Why

When a balance update changes an operative's stats or weapons, players only get it by putting the model back on its datacard and using Load stats again (or the Command Node). That is easy to forget and awkward mid-campaign. Every model should be able to fetch its own latest data from the repo with one click. Requested by the owner (2026-12-13).

## What Changes

- Every operative gets a right-click **Update model** item (same naming as Update card / Update token / Update box).
- It downloads the latest published data for that operative and applies it to that model directly: stats, weapon profiles, keywords, abilities and actions, and the description the datasheet reads. It reports what changed in the HUD ("APL 2 -> 3", "Bolt pistol DMG 3/4 -> 4/5", or "Already up to date").
- What the player chose stays: the weapon loadout (the model's current weapons, by name), faction-rule choices (Chapter Tactics, Marks, ...), wounds taken, order, owner, facing, counters and team-feature blocks (Burn, Skill at Arms, Pyromortis) keep working and re-apply on the new data.
- The pipeline publishes one small file per operative next to the team data (`output/<team>/data/operatives/<operative>.json`), so a model downloads a few KB instead of the whole team file (47-78 KB), and TTS never decodes large JSON on a click.
- Load stats and the Command Node record which team and operative a model is (`state.kt_source`), so Update model knows what to fetch. Models loaded before this change are matched by their team keyword and operative name.

## Capabilities

### New Capabilities
- `model-data-update`: a model fetching and applying its operative's latest published data, keeping the player's choices.

### Modified Capabilities

## Impact

- Model script base part (`config/defaults/tts-script/kt-model-base.lua`, published through the Extender / card tools / Command Node loader): the context item and the apply logic (reusing the card loader's diff-and-apply rules).
- Card loader (`datacard-load-stats.lua`) and Command Node loader: write `state.kt_source = {team, operative}`. The card loader is in every box: **all boxes rebuild** once.
- Pipeline (`pipeline/steps/extract_stats.py` or `tts_impl`): write the per-operative files.
- Tests: `tests/test_shared_tools.py`, `tests/test_command_node.py`, pipeline tests for the new files.
