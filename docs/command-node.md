# Command Node prototype

The saved object is built with `python -m tools.build_command_node` (a local test copy,
default `dev/command-node.json`; `--overwrite` replaces an earlier build, `--branch X`
targets that branch). `python -m tools.build_generic_objects` writes the published one to
`output/_generic-tts-objects/` on acc (named "(acc)"); main gets it by promoting acc.
The node reads its loader from next to its own manifest. The editable source is `config/defaults/tts-script/command-node.lua`.

The node checks for a newer version like the KT UI Extender board (`docs/ktui-extender.md`),
but only when it is used: on load it only shows a **Start** button. The saved
object keeps three lines in front of its logic (`NODE_REPO_BASE_URL`,
`KT_NODE_MANIFEST_URL`, `KT_NODE_VERSION`). The first click on Start reads
`output/_generic-tts-objects/scripts/command-node/manifest.json`
(`{schema, node: {file, version}}`, written by `generate_tts` next to `node.lua`).
When that lists another version it tells the player to replace the node, then
opens the team list: TTS 2.0 stops an object that replaces its own script with
logic that writes scripts. Team data and the loader still come from the repo on
every setup. Keep that path and the manifest fields: saved nodes depend on them.
The Kill Team Spawner works the same way on the first Spawn Team click, then
downloads its team list. Both have a **Check for update** context item: it tells that
player "Already up to date" or that a newer version is published (without opening the menu).

The node also writes the model scripts (`ktWriteModelScript`, `model-script-writer.lua`,
tag `KTScriptWriter`): its apply helper runs the card loader, which may not contain
script-writing code under TTS 2.0, so the helper asks the node to install each model's
script. The loader stamps the clean model base (`KT_NODE_MODEL`), never the vendored
extender script.

In Tabletop Simulator, start the node and choose a team from the searchable
three-column list. Search by name or slug; submit a unique match to select it.
Choose quantities, then create the placement slots. Select each slot in the panel to adjust its loadout. Place
one model on each named outline and confirm. The node validates placements before
applying stats, and reports a slot if it needs attention. Already-applied slots
are skipped on retry after an error.

Each tile shows the operative's base (circle or oval, long side along the front)
with a chevron at its front: Confirm sets every model's front (`state.kt_front`)
to the node's heading, the way the node's own arrow points. Line the model's
sculpt up with the chevron. **Change stats** (on the tile and in the slot list)
opens fields for Base (`32` or `60x35`, mm), Wounds, Move, APL and Save, filled
with the card's values, for stand-in models on another base. Apply stores only
the changed values on that slot (`slot.overrides`); the outline turns orange and
redraws at the new size, and Confirm writes them over the team data, so the
card loader resizes the base ring (`state.base`) and resets wounds to the new
value. **Card values** puts the card's values back. Models, cards and the
Extender are unchanged.

**Faction rule choices.** Teams whose faction rule needs a choice (Chapter Tactics, Marks of
Chaos, Chaos Cult mutations / torments; team-config) are asked for it when the player clicks
**Next**, before the slots are made (`continueAfterRules`). An option with `rule:` in
team-config links to that rule's text so the player can read it. With `per_operative: true`
(Legionaries Marks of Chaos) the choice is made per slot in the slot's loadout screen
(`slotRule`, `commandNodeSelectRuleChoice`), and Confirm refuses while a slot has no choice.
Choices are stored as abilities in the model's `script_state` and survive re-stamps. The
Command Node loader also carries every team feature block (`KT_MODEL_FEATURES`: Burn, Skill
at Arms, Pyromortis), so models placed through the node get the same as card Load stats.

## Custom teams

Choose **Custom teams** below the official team list to create a team not yet in
the published data. Enter the team name and operative count, then build each
operative on two pages, each with Back:

1. **Profile**: name, APL, Move, Save (the number: `3` for 3+; `3+` also works), Wounds,
   base in mm, keywords.
2. **Loadout**: one overview page with a section each for **Weapons**,
   **Abilities** and **Unique actions**: the added entries with Edit and Remove,
   and an add button per section. Add / Edit opens the full form; saving it (or
   Back) returns to the overview on the same page. A weapon is Ranged or Melee; ranged
   weapons take an optional range limit that adds `Range X"`. Rules are picked
   on one page (a 3-column grid) from `config/weapon_rules.json`, with a value box
   for `x` rules (`Accurate 1`, `Lethal 5+`, `Torrent 2"`). Only the rules used
   on that weapon type in the official data are shown (`config/weapon_rule_types.json`,
   written by `python -m tools.build_weapon_rule_types`; re-run it after adding teams).
   **+ Custom rule** adds a rule with its text (up to 9 per team). The WR text is
   generated from the picks. Hit is the number (`3`, or `3+`); damage has Normal and
   Critical fields, stored as `3/4`.
   Abilities and actions have a name and text; unique actions also have an
   **AP cost** field (empty = 1), written as the `(xAP)` suffix on the action name,
   which the HUD shows. The loadout's green button finishes the operative; on the
   last operative an **Export** button shows the team's code before it is saved.
When the team is saved, it is added to the roster flow immediately and stored in
the Command Node's saved state (`onSave`): it is kept when the table is saved or
the node is saved as a Saved Object, and lost on a reload without saving. There
is no central storage. The custom-teams list has **Load**, **Export** and
**Delete** per team and **Import code**: Export shows a code to copy (Ctrl+A,
Ctrl+C; TTS scripts can't write to the clipboard) and paste into **Import code**
on any node. The code is `KTCT2:` + LZW-compressed compact JSON (arrays, not
named fields), 6 bits per character; rule texts, WR text and the editor state are
rebuilt on import, so only custom rule texts travel (~1-2k characters for a
10-operative team). Imports are validated; a taken name gets ` (2)`.

When a custom team is loaded, its name (upper case) is stamped as the first
keyword after `Operative`: movement and targeting read the team from it. The node stores up to 20 custom teams, each with up to 24
operatives. Custom teams have no cardbox, card images, faction rules, or
generated output assets. The builder's source is
`config/defaults/tts-script/command-node-custom.lua`; TTS has no `load()`, so
`generate_tts` / the node builder put it into `node.lua` as the
`KT_CUSTOM_TEAM_BUILDER` function instead of the node downloading it.

## Edit a model

**Edit a model** (below the team list, next to Custom teams) changes one operative
that already has stats: from a datacard, a team or a custom team. The node puts a
tile in front of it; place the model on it and press **Read model**. The model's
stats, base, keywords, weapons, abilities and actions (its KTUI `script_state`)
open in the same profile and loadout pages as the custom-team
builder, and **Apply to model** re-stamps it through the same apply path as a
placement slot, keeping the model's facing (`state.kt_front`). Wounds reset to the
(new) maximum. Weapons that aren't edited keep their stats and rule texts exactly;
an edited weapon's WR text is generated from its rules. WR parts that aren't in
the published rule list (e.g. `Heavy (Dash only)`) are kept as custom rules with
the model's rule text. This is also how players change a saved custom team's
operatives once they are on the table.

Editing saved custom teams in the list is future work. Custom-team creation and
reload persistence are covered by automated Lua integration tests; the new flow
still needs in-game TTS validation.

This is a prototype, not yet fully validated in Tabletop Simulator. The node
fetches the team index, selected team's object URL metadata and team data live,
then fetches the shared model loader when confirming. Team data is not embedded
in the node. Applying stats can reset a model's wounds and install
the existing KTUI script on an unprepared model. Test on copies of models first.

The stats pipeline adds a `node` field to each datacard with weapon classifications,
loadout indexes, and weapon-rule names. Rule descriptions are stored once per team
in `node_weapon_rules`. The TTS pipeline references the existing
`output/{team}/data/{team}-team-data.json` in team metadata and generates
`output/_generic-tts-objects/command-node-loader.lua`. These outputs and metadata
must be generated and published on the chosen branch before the node can load a
team. Existing metadata without a team-data URL produces a clear error; the node
does not download the full box. Card boxes keep their existing data path and do not
use the new fields yet. Old `*-node-data.json` files from earlier prototype runs
are no longer generated or used.

Roster legality, faction choices, counters, movement actions, and saving an
official roster are not included. Selection choices default to the first option
in each active group. Slot and helper visuals, timing, and model detection need
in-game testing.

Run the isolated tests from the repository root:

```powershell
python -m pytest tests/test_command_node.py -q
npx --yes --package=fengari-node-cli fengari tests/command-node-test.lua
```