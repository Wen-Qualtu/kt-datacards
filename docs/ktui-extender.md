# KT UI Extender board

Our copy of the base table's "UI Extender + Tools" board. **Extend KT UI** stamps our
operative script (floating UI, targeting lines) plus Move/Dash, or Sprint/Turn/Leap for
MOUNTED operatives, onto the models on the board, and turns on their Measure Movement
(the Command Node does too; datacards leave it as it is). The other buttons work like the
original's. Non-player operatives that leave an `_NPO bag` are extended too.

## For table owners

Replace the original board with the saved object
`output/_generic-tts-objects/KT UI Extender.json` (written by
`python -m tools.build_generic_objects` on acc, promoted to `main`; on `main` it points at `main`). Its script is a link to our scripts folder plus the board logic.

## TTS 2.0 script permissions

TTS 2.0 stops any script that spawns or installs code containing `setLuaScript` (it treats
that as a worm that copies itself). So:

- **No object replaces its own logic.** The board, the Command Node, the Kill Team Spawner and
  the Move / Targeting nodes read their manifest and only announce a newer published
  version; players replace the object (Saved Objects / the mod) to get it. What they download
  and stamp on models (the model parts below, the card tools, the Command Node loader, team
  data) still comes from the repo every time.
- **Only placed objects write scripts.** This board and the Command Node carry
  `ktWriteModelScript` (`model-script-writer.lua`, tag `KTScriptWriter`): it writes a model's
  script for the datacards, their counter installers and the Command Node's apply helper
  (`writeModelScript` in `datacard-load-stats.lua`). It only writes models, never another
  writer and never code containing `setLuaScript`. Card **Load stats** therefore needs this
  board (or a Command Node) on the table; without one the card says so.
- Nothing that gets spawned or installed (card boxes, the Command Node loader, the model
  parts, the card tools) contains `setLuaScript`; `tests/test_shared_tools.py`
  (`test_spawned_and_installed_scripts_never_write_scripts`) checks it.

- When the table loads, the board reads the manifest (announcing a newer board, if any) and
  downloads the model scripts for the session. **Extend KT UI** then
  uses those; it re-reads the manifest at most every 5 minutes and downloads the
  scripts again only when their version changed. One extend handles every model on
  the board.
- When GitHub can't be reached, the board keeps the logic and scripts it already has.
- Operatives that were already extended keep their script until they are extended
  again (or their card's **Load stats** is used). A model already on the current version
  is left alone. A re-stamp drops all code outside tagged blocks and keeps every tagged
  block the board doesn't write itself, such as a card's counter (`KT_COUNTER_*`, e.g.
  the Goremongers' Goretank) or a block the table owner adds.
- NPOs are extended by this board 0.3 s after they leave an `_NPO bag` and tagged `NPO`:
  the Move node treats all NPOs as one team (an enemy of every other operative for control
  range, not of each other), so the original
  "NPO KTUI autoextender" should be removed from the table. If it stays, both stamp NPOs
  at about the same time and the last one wins.

## Scripts folder (`output/_generic-tts-objects/scripts/ktui-extender/`)

Written by `generate_tts` (`tts_impl.write_ktui_extender_static`) and read from `main`:

| File | Contents |
|---|---|
| `manifest.json` | `{schema, board, model, move, sprint, scripts}`, each `{file, version}` |
| `board.lua` | The board logic: `KT_EXTENDER_XML` (its buttons) + `ktui-extender-board.lua` |
| `model.lua`, `move.lua`, `sprint.lua` | The model script and the two movement blocks, as plain Lua (TTS decodes large JSON slowly, which froze table loading) |
| `model-scripts.json` | The same three as one JSON file, kept for boards from before the split |

The board waits a few seconds after the table loads before it checks the manifest
and downloads anything; it downloads the parts one after another, only those whose
version changed. Extend applies all models on the board at once.

Versions are content hashes. The board appends them to the file URLs (`?v=`), so a new
version is never served from GitHub's raw cache.

### Contract (never break; boards on tables depend on it)

- The path `output/_generic-tts-objects/scripts/ktui-extender/manifest.json` stays.
- `manifest.json` keeps `board`, `model`, `move`, `sprint` (and `scripts`, for older boards)
  as `{file, version}`. New fields may be added; `schema` only goes up. Files sit next to the
  manifest.
- `board.lua` contains the marker `KT_EXTENDER_BOARD_LOGIC` (boards from before TTS 2.0
  check it before installing).
- A saved board's script starts with two lines, written by `tools/build_ktui_extender.py`:

  ```lua
  KT_EXTENDER_MANIFEST_URL = "https://raw.githubusercontent.com/.../output/_generic-tts-objects/scripts/ktui-extender/manifest.json"
  KT_EXTENDER_BOARD_VERSION = "<board version>"
  ```

- `board.lua` keeps the manifest check (`onLoad` -> `updateBoard`): it downloads the model
  parts and announces a newer board.
- `model-scripts.json` keeps `model`, `move` and `sprint` (read by boards from before the split).

Model parts merged to `main` reach every table on its next load (board logic only reaches
tables that replace the board), so test board changes first with a branch build:
`python -m tools.build_ktui_extender --branch <branch>` (writes `dev/ktui-extender.json`;
needs the scripts folder published on that branch).

The older `output/_generic-tts-objects/ktui-model-scripts.json` is still written for
boards saved before this one. Those boards do not update themselves.

## Shared saved objects (`output/_generic-tts-objects/`)

Each object carries its own logic (TTS 2.0: no self-update) and downloads what it stamps or
spawns. `python -m tools.build_generic_objects` (on acc) rewrites
them and the scripts / icons they download (cards download what they stamp from
`scripts/card-tools/`); test them on acc with the "(acc)" objects, then promote acc to main:

| File | Object |
|---|---|
| `KT UI Extender.json` | This board |
| `Kill Team Command Node.json` | The Command Node: checks `scripts/command-node/` (`docs/command-node.md`) when Start is first clicked (nothing on load) and announces a newer node; downloads team data + its loader when used; writes the model scripts (`ktWriteModelScript`) |
| `KT Move Node.json` | Shared Move / Dash / Charge (tag `KTMoveNode`), from `scripts/move-node/`. Context menu: Check for update |
| `KT Targeting Node.json` | Shared targeting lines (tag `KTTargetingNode`), from `scripts/targeting-node/`. Context menu: Check for update |
| `Kill Team Spawner.json` | The team spawner: nothing on load; the first Spawn Team click checks `scripts/team-spawner/` (manifest `{schema, spawner: {file, version}}` + `spawner.lua`, header lines `SPAWNER_REPO_BASE_URL` / `KT_SPAWNER_MANIFEST_URL` / `KT_SPAWNER_VERSION`) and announces a newer spawner, then it downloads the team list |

Scripts that objects download at runtime go in `scripts/`. The node icons are drawn by
`python -m tools.generate_node_icons`: the base table's Datasheet HUD module frame with xSpaghettyx's
operative UI icons (Reposition, Attack), and the nodes use the same tile shape as that module.

## Shared Move and Targeting nodes

Instead of every operative carrying the movement and targeting tools (~150 KB each), the
tools can live once on the table: operatives then carry only the `KT_TOOLS` connector
(`kt-tools-connector.lua`), the same on every model, whose items and buttons call the one
object tagged `KTMoveNode` / `KTTargetingNode`. Which movement actions a model has comes from
the Move node: on load the connector asks `sharedMoveModes` (retrying while the node loads;
the defaults stand in until then) and gets Sprint / Turn / Leap for MOUNTED operatives and
Reposition / Dash / Charge for the rest, which become its context items and the actions the
Move button cycles. Sprint / Turn / Leap run on the Move node as a session built from
`sprint-movement-tool.lua` at build time (`compose_sprint_session`, one set of rules for both).
Their icons are ours, linked by the node (`KT_MODE_ICONS`:
`output/_generic-tts-objects/icons/{sprint,turn,leap}.png?v=<hash>`, sources in
`config/defaults/action-icons/`, drawn by `python -m tools.generate_action_icons`); the
connector adds them through `KT_UI_PARTS` and rebuilds the UI. A new action or icon is
therefore a node update, never a model update. The UI Extender replaces the operatives' own
movement blocks (`KT_MOVE_TOOL`, `KT_SPRINT_TOOL`, and the older `KT_TOOLS_MOUNTED`) with the
connector.
Counters and other tagged blocks stay on
the model. Sources: `shared-move-node.lua` (the Move tool's rules, one session per
player), `shared-targeting-node.lua` (spawns the cone with `ktui-target-cone.lua`; the cone's
mesh, collider and texture are ours, `config/defaults/meshes/` drawn by
`python -m tools.generate_target_cone`, linked by the node as `KT_TARGET_CONE_ASSETS`),
`shared-node-updater.lua`; composed by `pipeline/utils/shared_tools.py`.

**Model base.** The shared parts' `KTUI_EXTENDER_BASE` block is our own clean script,
`kt-model-base.lua` (based on the KT Command Node UI Extender script by Nyirsh, Feuerfritas,
Ixidior and Mal20k, as updated by xSpaghettyx): the operative UI, orders, wounds, tokens, range
measuring and the functions other scripts call (listed in its header). Dropped from the
original: the movement / targeting spawners and Ixidior's meshes (the nodes do that), the
previous edition's range shapes (triangle / circle / square / pentagon), roles and the "Update
stats" description parser. "Change UI position" goes from low to high, shown as 1 = below the
model ... 5 = highest (stored `uiPositionIndex` keeps the original numbering, 1 = the default
middle height, shown as 3), then 6 = auto, the default (`state.uiAutoHeight`; `false` once the
player picks a fixed height,
index kept at 1 for older scripts): the first step of the fixed heights' ladder (`uiHeight` ×
80, 100, 120, … UI units, 100 per inch) at least 0.25" above the model's top (visual mesh,
or higher child transforms: bones of animated meshes, attachments), so
a team of similar models shares one height. All heights are divided by the model's scale (UI
units are local units), so a height is the same in inches on every model, as in the original
extender. The cards and the Command Node still stamp the vendored
`ktui-extender-modelscript.lua` with its build-time patches (`ktui_model_script.py`) until they
switch to the nodes; then that copy and its patches can go.

**Operative UI buttons.** Every stamped model carries `KT_ACTION_BUTTONS`: xSpaghettyx's Move
and Attack buttons. Move (left = start, right = cycle) runs the actions the model's movement
block publishes (`KT_MOVE_MODES` / `KT_MOVE_START`: Reposition / Dash / Charge through the
Move node, or Sprint / Turn / Leap for MOUNTED). Attack (left) starts targeting; right-click
opens the datacard to pick a weapon (table manager `efa3fe`).

**Targeting is select-first.** Attack (or the "Targeting lines" item) puts the player in
"select a target" mode, shown in the HUD; Attack again cancels. The player clicks the
operative to shoot (`onObjectPickUp`; the pick is put straight back where it was). TTS
errors on `onPlayerAction` in an object script, so a pick can't be stopped beforehand. It refuses the shooter itself ("Can't target yourself"), and only
then spawns the cone, with the target set (`KT_TARGET_GUID` / `KT_TARGET_COLOR`) so the lines
are drawn at once. Each player has one cone; a new one replaces it.

**Feedback goes to the HUD, not the chat.** Everything goes through one function in
`kt-hud.lua`, `ktHud(color, {type, text, notes, shared, seconds})`, which decides both the layout
and who sees it:

- **Layout:** the **type** (what the action is: Reposition, Dash, Charge, Fall Back, Sprint,
  Turn, Leap, Shoot, Move, Attack, UI position) in the player colour, then the **text** (the
  distance, cover, or the instruction) in white, then **notes** (warnings such as "- Not a
  valid target", "- too far"), white unless a note gives its colour (warnings are orange).
- **Who sees it:** by default only that player (a private tip: own panel `kttip_hud_v2`, one row
  per colour with `visibility` = that colour, in the same place and look as the readout), e.g. button / menu hints,
  "Select a target", "Cancelled". With `shared = true` everyone sees it (the shared row,
  `ktmove_hud_v3`), e.g. the movement and cone readouts, the chosen target, messages during a
  move.
- **How long:** `seconds` clears it after that time (only while the row still shows it);
  without `seconds` it stays until `ktHudHide(color, shared)` (readouts), and an unchanged
  readout isn't sent again.

The Move node, the Sprint / Turn / Leap session, the cone (the Targeting node hands it
`kt-hud.lua` with its script), the Targeting node, the buttons, the connector and the model
base all use it. `ktHudFormat` builds just the text; `ktHudNotice` / `ktHudClear` are the older
names, kept for the cards' per-model tools, which keep their old one-colour readout until the
full switch. Key 4 (explain terrain) still writes its multi-line report to the chat, as it is
asked for.

**Status: switched on for our UI Extender (`SHARED_TOOLS_PUBLISHED = True`).** Our board is
only meant for tables that also have both nodes. The Command Node stays on the operatives' own
tools (`COMMAND_NODE_SHARED_TOOLS = False`): every Command Node, in any mod, downloads its
loader from `main`, so switching it would break tables without the nodes.

**What the switch does.**
The board's published parts become the shared ones (model = `kt-model-base.lua` + action buttons;
no `KT_MODEL_FACING`: the Command Node / cards add it with the front they set, the board keeps it;
move = sprint = `KT_TOOLS`); the board stamps model + move on every model. With `COMMAND_NODE_SHARED_TOOLS`
on, the Command Node's loader carries the same parts as `KT_NODE_MODEL` / `KT_NODE_MOVE` /
`KT_NODE_SPRINT`, which its apply step prefers. Every board and node picks that up from
`main`, with no new objects.
Extend warns when a node is missing. Re-stamping replaces either layout (`KT_TOOLS` and
`KT_TARGETING_LINES` are in the board's and the card loader's replaced blocks), and
Extend skips models in the middle of a move or sprint. Card boxes (Load stats) and
boards from before the part split (`model-scripts.json`) keep stamping the operatives'
own tools.

### Node contract (never break; nodes on tables depend on it)

- `scripts/move-node/manifest.json` and `scripts/targeting-node/manifest.json` stay, as
  `{schema: 1, <role>: {file, version}}` with the file next to the manifest.
- A saved node's script starts with three lines, written by `build_shared_node_save`:

  ```lua
  KT_SHARED_MANIFEST_URL = "https://raw.githubusercontent.com/.../scripts/move-node/manifest.json"
  KT_SHARED_ROLE = "move"
  KT_SHARED_VERSION = "<version>"
  ```

- The published file starts with `-- KT_SHARED_ROLE <role> --` and contains the
  `-- KT_SHARED_UPDATER --` check (nodes from before TTS 2.0 check both before installing).
- A node checks the manifest a while after the table loads or on its first use, or when
  someone clicks Check for update (which reports the result), and announces a newer node; it
  never replaces its own logic (TTS 2.0).
- The connector calls `sharedStartMove`, `sharedModelEvent` (Move node) and
  `sharedStartTargeting` (Targeting node); keep these names and the node tags.
