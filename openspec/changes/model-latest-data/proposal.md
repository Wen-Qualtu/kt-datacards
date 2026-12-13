# Proposal

## Why

When a balance update changes an operative's stats or weapons, players only get it by putting the model back on its datacard and using Load stats again (or the Command Node). That is easy to forget and awkward mid-campaign. Every model should be able to fetch its own latest data from the repo with one click. Requested by the owner (2026-12-13).

## What Changes

- Every operative gets a right-click **Update model** item (same naming as Update card / Update token / Update box).
- It downloads the latest published data for that operative and applies it to that model directly: stats, weapon profiles, keywords, abilities and actions, and the description the datasheet reads. It reports what changed in the HUD ("APL 2 -> 3", "Bolt pistol DMG 3/4 -> 4/5", or "Already up to date").
- What the player chose stays: the weapon loadout (the model's current weapons, by name), faction-rule choices (Chapter Tactics, Marks, ...), wounds taken, order, owner, facing, counters and team-feature blocks (Burn, Skill at Arms, Pyromortis) keep working and re-apply on the new data.
- **One data structure for everything (replaces the single team file):** the pipeline publishes the team as a small **team index** (`output/<team>/data/<team>-team.json`: team-level data such as faction rules, equipment, ploys, operative selection, and the list of operatives with their file names and versions) plus **one file per operative** (`output/<team>/data/operatives/<operative>.json`). Operative data exists only in the operative files; nothing is duplicated. A model downloads only its own few-KB file, and TTS never decodes the 47-78 KB team file on a click.
- **Everything reads that structure:** the Command Node reads the index and then the operative files it needs (instead of `<team>-team-data.json`); the card boxes' embedded data (GMNotes) and the pipeline tools that read team data are built from the same files. **BREAKING (internal):** `<team>-team-data.json` stops being the source; it stays published, generated from the index + operative files, until every reader (including old Command Nodes on tables) has moved over, then it is removed.
- Load stats and the Command Node record which team and operative a model is (`state.kt_source`), so Update model knows what to fetch. Models loaded before this change are matched by their team keyword and operative name.

## Capabilities

### New Capabilities
- `model-data-update`: a model fetching and applying its operative's latest published data, keeping the player's choices.

### Modified Capabilities

## Impact

- Model script base part (`config/defaults/tts-script/kt-model-base.lua`, published through the Extender / card tools / Command Node loader): the context item and the apply logic (reusing the card loader's diff-and-apply rules).
- Card loader (`datacard-load-stats.lua`) and Command Node loader: write `state.kt_source = {team, operative}`. The card loader is in every box: **all boxes rebuild** once.
- Pipeline: `pipeline/steps/extract_stats.py` writes the index + operative files (the one source); `tts_impl` (box GMNotes, Command Node data), `tools/check_gmnotes_parity.py`, `tools/build_weapon_rule_types.py` read them; the legacy team file is derived from them.
- Command Node (`command-node.lua`): loads the index, then the chosen team's operative files (small requests in parallel).
- Tests: `tests/test_shared_tools.py`, `tests/test_command_node.py`, pipeline tests for the new files.
