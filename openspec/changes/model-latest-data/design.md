# Design

## Context

- A model's state (`script_state` / live `state`): `stats`, `info.name`, `info.categories` (keywords; the team keyword follows "Operative"), `info.weapons` (chosen loadout), `info.abilities` (incl. faction-rule choices), `info.actions`, `wounds`, `owner`, `kt_front`, counters (`operative_counter_*`), feature state (`kt_skill_at_arms`, `kt_pyromortis`). The description holds the lines the base table datasheet (`efa3fe`) reads.
- The card loader's `diffAndApply` + `rebuildDescription` (`datacard-load-stats.lua`) already turn a datacard entry into model state; the Command Node uses the same loader (`command-node-loader.lua`).
- Team data: `output/<team>/data/<team>-team-data.json` (47-78 KB), `datacards[]` entries with `name`, `stats`, `weapons`, `keywords`, `abilities`, `actions`, `selection`. Decoding that in MoonSharp on a click risks a freeze (project rule: never JSON.decode large data).
- The model's shared base part (`kt-model-base.lua`) is published (Extender / card tools / Command Node loader), so adding the item there needs `tools.build_generic_objects`, not a box rebuild; writing `kt_source` from the card loader rebuilds every box once.

## Goals / Non-Goals

**Goals:** one-click update per model with exact preservation of player choices; small downloads; works for old models where possible.

**Non-Goals:** updating all models of a team at once (could come later as an Extender button); changing the loadout; updating card images.

## Decisions

1. **One structure, written once** by `extract_stats`:
   - `output/<team>/data/<team>-team.json` (index): `team`, `model_data_version`, team-level data (`faction_rules`, `equipment`, ploys, `operatives_selection`, `node_weapon_rules`) and `operatives: [{name, slug, file, hash}]`.
   - `output/<team>/data/operatives/<slug>.json`: one datacard entry (same fields as today) + `team`.
   - `<team>-team-data.json` (legacy, derived): index + operative entries merged into the old shape, written by the same code from the same objects, so there is no second bookkeeping. Removed once old Command Nodes are gone (the self-updating node moves to the index in this change; the `feat/custom-team-builder` legacy node keeps reading the legacy file).
   Alternative considered: keep the team file as the source and copy operatives out. Rejected by the owner: two files to keep in step.
2. **Source record** `state.kt_source = {team = "<slug>", operative = "<slug>"}` written by the card loader and the Command Node; old models: team = the team whose keyword matches the first keyword after "Operative" (from `output/team-urls.json` names / a small keyword index file published with the per-operative files), operative = `roster_slug(info.name)`.
2b. **Readers move to the structure:** `tts_impl` (box GMNotes, `node_weapon_rules`), `tools/check_gmnotes_parity.py`, `tools/build_weapon_rule_types.py` read index + operative files through one loader function (`load_team_data(team) -> same dict as today`), so callers barely change. The Command Node fetches the index, then the operative files of that team in parallel (each a few KB; ~10-20 requests), and assembles the same `payload` table it uses today.
3. **Apply on the model, not via the card.** The model downloads the file and calls the same apply rules the card uses. To avoid shipping the whole card loader on every model, the apply rules for stats / weapons / description move into a shared Lua module used by both the card loader and the model base (`kt-apply-data.lua`), composed into both.
4. **Loadout merge**: new weapons list = for each current weapon name, the published weapon with that name (profile updated); missing ones dropped (reported). Abilities: published abilities + the model's faction-rule abilities (tagged by the faction-rule popups) kept.
5. **Team features re-apply** by calling their existing hooks after the update (`ktSkillAtArmsApply` re-applies on stale records; Pyromortis runs on `refreshUI`).
6. **Feedback** through `ktHud` (private to the player), a short list of changes.

## Risks / Trade-offs

- [Renamed operatives / weapons in a balance update] -> reported as "not found" / "removed"; the player uses Load stats.
- [Shared apply module refactor touches the card loader] -> covered by the existing card loader tests; one full box rebuild.
- [Old models without a team keyword] -> clear HUD message to use Load stats once.
- [Command Node makes ~10-20 small requests instead of one] -> parallel, each tiny; measured ~50 ms each from raw GitHub; shown as "Loading <team>..." as today.
- [Old Command Nodes read `<team>-team-data.json`] -> keep generating it (derived) until removal is safe.

## Migration Plan

- Pipeline writes the per-operative files; full `generate_tts` once (card loader); `tools.build_generic_objects` (model base). Test on acc; promote.

## Open Questions

- Label: "Update model" (matches Update card / token / box) vs. the owner's first wording "Retrieve latest data": confirm at review; it doesn't change behaviour.
