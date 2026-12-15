# kt-datacards — Project Knowledge

## Overview
Kill Team datacards pipeline for Tabletop Simulator (TTS). Extracts operative data from PDF datacards, generates card images, tokens, and TTS mod objects for all 46+ Kill Team teams.

## Project Structure

### One Pipeline, Two Tracks
There is a single pipeline: the `pipeline/` Python package at the repo root. Run it from
the repo root with `PYTHONPATH` = repo root:

```
python -m pipeline.main --source kt-app|warcom [--step X | --from X --to Y] [--teams a,b] [--jobs N] [--force]
python -m pipeline.main --list
```

Run **without `--force`** by default: inputs are hash-tracked, so a plain run processes
exactly what changed. `--force` re-renders unchanged outputs (tokens, artwork, cards), which
can churn their TTS `?v=` URLs — only use it when you deliberately want them regenerated.

Two interchangeable extraction front-ends (**tracks**) converge on a shared,
source-agnostic integration layer, then share the rest of asset/TTS generation:
- `--source kt-app` — PDFs exported from the Kill Team mobile app (`input/`).
- `--source warcom` — official PDFs scraped from Warhammer Community.

Steps 1–4 are track-specific (need `--source`); steps 5–12 operate only on the shared
integration layer and are source-agnostic.

### Key Directories
| Directory | Purpose |
|-----------|---------|
| `pipeline/` | The pipeline code (Python package: `main.py`, `steps/`, `utils/`) |
| `config/` | Team configs (`team-config.yaml`, `defaults/`, `teams/`, `pipelines/warcom/card_templates.json`) |
| `input/` + `input_archive/` | Raw kt-app PDF sources (import / archive) |
| `layers/{track}/` | Per-track intermediate: `staging/`, `extracted/`, `structure/` (gitignored, reproducible) |
| `layers/integration/` | **Shared** classified single-card PDFs + `{team}/` manifests, content, artwork + per-team `{team}-pipeline-state.json` |
| `output/{team}/` | Final assets: `cards/`, `tokens/`, `dice/`, `cardbox/`, `data/`, `tts_objects/` |
| `output/_generic-tts-objects/` | Shared/generic TTS objects |

Output assets are referenced by TTS via `main`-branch raw URLs:
`https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main/output/{team}/...`

### acc first, then main (two permanent branches)
Everything lands on **`acc`** and is tested there; **`main`** is what players' tables download.
Generated links follow the branch they're generated on (`pipeline/utils/url_branch.py`:
`url_branch()` = main on main, acc on any other branch; `KT_DATACARDS_URL_BRANCH` overrides):
card boxes, `team-urls.json`, object URLs and the shared tools in `output/_generic-tts-objects/`.
On acc the shared saved objects are named `(acc)`; `generate_tts` / `build_generic_objects`
finish with `localize_links`, so acc's output only links to acc. **Never commit to main
directly**: main changes only by promoting acc -- the "Promote acc to main" workflow
(`.github/workflows/promote-acc-to-main.yml`, run manually) or `python -m tools.promote --push`.
Both branches are locked (GitHub rulesets "lock acc" / "lock main": pull requests only, no
force-push or deletion), so `--push` pushes `promote/<acc sha>` and opens a **draft** PR into main
(`gh`); it is never merged automatically: the user reviews, marks it ready and merges it. Feature work reaches acc only through a PR.
That makes main a merge of acc whose files are exactly acc's with our repo's raw links rewritten
acc -> main (other repos' links untouched; no merge conflicts; acc stays an ancestor of main).
Feature branches start from and merge into acc; their builds link to acc.
**Legacy branches** (`.github/workflows/mirror-legacy-branches.yml`): branches that old saved
objects on players' tables still read (e.g. `feat/custom-team-builder`: an early Command Node
test copy on the base table that can't self-update) are force-pushed to main on every push to
main. Never work on them; add a branch to that list when an object turns up pointing at a
deleted branch.

### Config Structure
- `config/team-config.yaml` — Master team registry (canonical names, factions, aliases, token definitions)
- `config/team-guids.json` — TTS GUID mappings per team
- `config/weapon_rules.json` — Weapon rule definitions with descriptions
- `config/teams/{team}.yaml` — Individual team overrides
- `config/defaults/` — Default templates (box, card-backside, tts-image, tts-script, tts-token)
- `config/pipelines/warcom/card_templates.json` — Warcom card template definitions

### Pipeline Modules (`pipeline/`)
- `main.py` — Entry point + `STEP_ORDER` orchestrator
- `steps/` — One module per pipeline step
- `utils/` — Shared helpers (`paths.py` for all path resolution, `artwork.py` for pixel work, etc.)

### Planning: OpenSpec for features, GitHub issues for bugs
Features and design work are planned as OpenSpec changes in `openspec/changes/<name>/`
(proposal, specs, design, tasks; skills in `.agents/skills/openspec-*`: propose -> apply ->
archive). Specs quote the game rule text they implement. GitHub issues are for bug reports;
a feature request that arrives as an issue gets an OpenSpec change, then the issue is closed
with a link to it. CLI: `npm.cmd install -g @fission-ai/openspec`, `openspec validate <change> --strict`.

## Pipeline Steps (`pipeline/main.py` → `STEP_ORDER`)
1. `front_end` — raw source → per-card split PDFs (`layers/{track}/extracted`)
2. `extract_artwork` — raw source → lore art + icons (`layers/integration/{team}/artwork`)
3. `build_structure` — split PDFs → `layers/{track}/structure/{team}-structure.json`
4. `integrate_classified` — extracted + structure → `layers/integration/{team}/*.pdf` + `manifest.json`
5. `content_analysis` — classified PDFs + manifest → content maps + `{team}-pipeline-state.json`
6. `extract_backsides` — artwork → `output/{team}/card-backside/*`
7. `extract_tokens` — content + artwork → `output/{team}/tokens/*.png`
8. `generate_dice` — artwork + config → `output/{team}/dice/*`
9. `generate_box_texture` — artwork + config → `output/{team}/cardbox/*`
10. `generate_card_images` — classified PDFs + backsides + content → `output/{team}/cards/*`
11. `extract_stats` — content → `output/{team}/data/{team}-team-data.json`
12. `generate_tts` — cards + stats + dice + cardbox → `output/{team}/tts_objects/*.json`

## Data Flow
```
input/*.pdf (kt-app)  OR  layers/warcom/staging/*.pdf (warcom)
  → front_end → layers/{track}/extracted/{team}/…
    → build_structure → layers/{track}/structure/{team}-structure.json
      → integrate_classified → layers/integration/{team}/*.pdf + manifest.json
        → content_analysis → layers/integration/{team}/content/*.json
          → generate_card_images → output/{team}/cards/…
          → extract_stats → output/{team}/data/{team}-team-data.json
            → generate_tts → output/{team}/tts_objects/*.json (GMNotes + LuaScript embedded)
```

## TTS Integration

### TTS Save JSON Structure
- Top-level `ObjectStates[]` array
- Card containers: `Bag` (CardBox) → `Deck` or `Card` objects
- Each card has `Nickname`, `GMNotes` (JSON stats), `LuaScript`
- Model state stored in `script_state` JSON: `state.stats`, `state.info` (weapons, abilities, actions, categories, rules), `state.wounds`

### Card Nickname Format
```
[FF5500]E[-] {8/8} Stalker Alpha
```
Order prefix (`[FF5500]E[-]`) + wounds (`{8/8}`) + operative name

### Lua Scripts
- `config/defaults/tts-script/datacard-load-stats.lua` — card right-click menu, in order:
  **Load everything** (one button: stats → loadout → faction rules → movement),
  **Load stats** (loads stats + weapons; forces the loadout popup when present),
  **Add Move Action** / **Add sprint action** (keyword-gated), **Choose upgrades**,
  **Special: Rotate base 90**
- Uses `diffAndApply()` for per-field comparison with change reporting
- `findModelOnCard()` uses `Physics.cast` to find models on card
- `injectBlock()` installs/updates a tagged block on the model (`-- START/END KT_<NAME> --`,
  replace-in-place or append for old models); movement embeds via `MOVE_TOOL_CODE`/`SPRINT_TOOL_CODE`
- Movement tools: `move-tool.lua` (Move + Dash) keeps the model put until the move finishes
  (ghost-only preview of committed legs, like Sprint); its click-catcher is
  per-player object XML UI (`visibility` = driver) on a tiny hidden, non-interactable helper
  object (tag `KTMoveCatcher`), so opponents click through it (`CATCHER_MODE = "button"` is the
  legacy shared-button fallback); `sprint-movement-tool.lua` (Sprint/Turn/Leap, MOUNTED only) keeps the model
  put until the action finishes (ghost-only preview, so it can pivot "through" models) and catches
  clicks like Move: a round per-player catch area on a hidden helper (tag `KTSprintCatcher`;
  `KTSharedMoveCatcher` in the Move node's session) centred on the committed sprint point, plus a
  cursor-following button on the model. Sprint enforces the errata
  direction lock: the first moving leg fixes forward-only or backward-only for the rest.
  On the KT Move node Sprint also follows the terrain. The node only MEASURES (`Ter` in the Sprint
  tool, on the node's shared helpers `newTerrain` handed over as `bridge.terrain` -- the same
  `lineTerrain` / `isWall` / `surface` the Move session uses: parts a leg / Leap crosses with their
  height above the killzone floor, walls, the surface under the base at the end, overlap with
  operatives, what a pivot sweeps over) and asks the MODEL `ktSprintRules` (only on models with
  `KT_SPRINT_RULES`). The Exodite rules live on the model (`KT_EXODITE_MOUNTED`,
  `exodite-mounted-rules.lua`, Drakesteed Agility): +1" per part under 2" (readout
  `(+1" Accessible)`), a part 2"+ or Wall terrain refuses the leg (red), no ending on Vantage >2",
  on an operative or with the base not level, pivots only over parts up to 2" (no walls), Leap not
  through features >2", equipment terrain gets a "remove ... from the battle" reminder. Access points
  are the Move tool's (`crossOpenings` open doors / breaches, `Doors` mesh doors -- both in
  `newTerrain` now): each one gone through is Accessible (+1") and a building entered through its
  door is no obstacle. A surface more than `Ter.REACH_IN` (2.5") above the base with open space
  under it (upward ray meets an underside) is overhead: ignored for the end and the pivot sweep. Key 5 =
  AUTO / FREE (every action starts AUTO). Without the rules on the model (older stamp) or without
  the node, Sprint is distance-only.
  Move/Dash colours corridor lines orange where they run into terrain at foot level and
  auto-charges each crossed obstacle's climb (ceil, min 2"; pieces within 1" are ONE climb, and so
  is a HIGHER piece within a base length + 1" of the one it is on: it carries on from that top
  instead of dropping only to climb again, e.g. barricade -> ruin) /
  drop (2" free per ACTION, shared by all legs via `terrain.dropFreeUsed`, rest rounded UP like a
  climb -- the old round-down / 0.2" Volkus exception is gone; 0.05" mesh noise is ignored)
  (`AUTO_PENALTY`, `legTerrain`), plus +1" per razor wire piece crossed (`isRazorWire`:
  name / first description line); a Dash may not climb (red lines, step refused). Ladders
  (`Ladders`, name / first desc line starts "ladder"; errata 02-12) are no path terrain (moved
  through, finishing on one warned); once per action (`terrain.ladderUsed` on committed legs) a
  climb onto the feature a ladder is against (terrain >=2" tall within 1" of the ladder's bounds,
  never equipment, found at move start) is 1" -- not the 2" minimum -- when the ladder is within
  1" of the base where the leg climbs (one straight drag past it counts; no rerouting) and the
  climb ends at most 1" above the ladder's top (else the ladder is ignored: a 6" top Vantage
  can't be reached by a 4" ladder); the part
  onto another feature in the same climb, gap climb-outs and later climbs stay normal. The `Rules`
  module: steps under 0.5" are no climb/drop; gaps the base fits in (surface sampled along the
  leg) are dropped into + climbed out of, unless JUMPED (lip >2" above the floor, gap <=4":
  landing height diff <=1" incl. its rampart ignored, readout "(jump)"); Accessible floors
  (name / first desc line "gantry", "condenser", "accessible") are climbed / dropped THROUGH
  for +1" (a building's full-wall check ignores them, so a gantry's own legs don't block a climb
  from under it). Bheta-Decima hazardous areas (printed sea) are not modelled. At the end of a
  Move/Dash/Charge the model is placed on the HIGHEST surface under its whole base (centre + 8
  rim points, max 0.5" above the landing) + 0.1", so rough floors don't flip it. A building's full wall can't be climbed over where a floor / roof is
  right behind or in front of it (upward ray from the floor beside the wall hits terrain below
  the wall top): blocked as a wall. Injured
  (KTUI `state.wounds < stats.Wounds / 2`) = -2" on Move/Charge, never below a 4" Move
  (`injuredMoveCut`; Dash unaffected). Key **3** toggles AUTO (all terrain/enemy/injured rules)
  / FREE (distance only, costs by hand with 1/2; `autoMode`, readout shows `[FREE]`, every move
  starts in AUTO). HUD readout: warnings and block reasons in orange (Unity rich text `<color>`); a blocked step shows only the distance and why; rows wrap to 2 lines and shrink to fit. Raised areas' edges (`Levels`): ALL terrain on the killzone board (within 32"
  of the model) is traced ONCE, at a move start, spread over ticks, and shared between models as
  a Global STRING (`KT_MOVE_EDGES` + `KT_MOVE_EDGES_SIG`, a signature of the terrain; tables
  can't be shared between object scripts); traced again only when terrain moved / was added /
  removed. Lines are only drawn where an edge overhangs (a wall face flush with the edge, found
  by a short foot-level ray, gets none):
  downward rays on a 0.5" grid find levels; each raised level's edge is traced straight down
  onto the surface below it (thin white line) so players see where the base clears an overhang
  to climb. The surface below is found with a ray starting just under the level (a ray returns
  one hit per object, so a stronghold's lower floor is hidden from above) and only counts the
  ground / standable floors; line heights lock to those (median, split where the floor below
  changes); each edge point is pushed outward past overhangs (trims, lips) with the same upward
  test the climb check uses, so a base placed against the line can climb. Edges against
  something higher (an upper floor, a wall) and areas too narrow to stand on are skipped. The
  reach itself stays the plain circle (dynamic reach parked on `wip/dynamic-reach-levels`).
  The whole tool runs inside `;(function() ... end)()` because Lua allows only
  200 locals per function and it is appended to the model script. Close
  Quarters walls block; open doors/breaches/hatchways are passable through their outline span
  at +1" (Accessible, `crossOpenings`, centre line must pass the open span). Doors that are only
  part of a building's mesh (Volkus strongholds / large ruins, Octarius door buildings) are
  listed per mesh id (`Doors`, MESH_DOORS: door line in mesh coordinates, x mirrored as TTS does;
  test-node "Debug: mirror doors" flips it): centre crossing it at the door's level (5th value,
  mesh y of its floor; level legs and drops only, never climbs) = +1", no climb over that
  building -- Stronghold 2 also lists the rampart opening above its door (drop through it:
  +1" + drop, no rampart climb); drawn as a blue line during a move. Paths draw
  horizontal + vertical (`profilePoints`); a drop's vertical column must be clear (no dropping
  through a roof). Move/Dash within 1" of an enemy is WARNED (orange "blocked by control range", not refused: visibility can't be automated). Enemy = another TEAM (first
  `state.info.categories` keyword after "Operative", unique per team), or the same team with
  another KTUI `script_state.owner` (mirror match); NPOs (tag `NPO`, set by the UI Extender's NPO
  handling) are one team (shared Move node); a Move that starts in control range is a **Fall Back** (`fallbackMode`: may pass
  through, readout/finish say "Fall Back", warns if it ends in range); **Charge** (Move + 2") may
  enter enemy control range and should end in it (warned "not in control range of an enemy", not
  enforced); context item + rebindable hotkey "KT: Charge (hovered model)".
- **Base facing (`kt_front`, `KT_MODEL_FACING` block, `model-facing.lua`)** — one per-model
  `state.kt_front` (degrees from the transform forward) is the front for everything: the
  facing block turns the oval base ring and the floating UI (offset by `uiAngle`) with it, the
  targeting lines and Move/Sprint tools add it to the transform heading. `state.base` always
  holds `x` = width, `z` = length along the front. Set by the command node (placement heading)
  and **Special: Rotate base 90** (+90; both also set `uiAngle = -kt_front`); KTUI has no native
  facing field. Models from before (Rotate base 90 swapped base x/z) are swapped back on load
  when `kt_front` is set and x > z. Rotating the model *transform* can't fix a sculpt's front
  (the heading turns with the mesh). Sprint's `KTUI_FACING_OFFSET` is 0, Move's 180.
- **KTUI model script** — composed by `pipeline/utils/ktui_model_script.py` from the vendored
  extender script as tagged blocks `KTUI_EXTENDER_BASE` (patched base), `KT_TARGETING_LINES`
  (`ktui-target-cone.lua`: oval-aware lines, light/heavy cover + obscured, keys 1/2/3/4; a
  rampart is only a wall of the SAME object as the Vantage floor under it -- separate terrain on
  a platform keeps its own type; Bheta-Decima restricted targeting: Vantage <-> killzone floor
  with a line crossing a "gantry"-named piece's top-down footprint, not one either operative is
  on/in, appends orange "(Not a valid target)" to the HUD; a target with its own cover rule
  (`KT_TARGET_COVER_RULE` on the target model) is asked `ktTargetCover` with, per crossed piece and
  per sight line, whether its part is Heavy and how tall, and returns the pieces it ignores + a HUD
  note; key 4 lists them as "ignored (why)". The Exodite block on MOUNTED operatives uses it for
  Draconic Cavalry Tactics -- only wholly intervening Heavy terrain 2"+ tall counts),
  `KT_MODEL_FACING` and `KT_ACTION_BUTTONS` (`kt-hud.lua` + `ktui-action-buttons.lua`: xSpaghettyx's
  Move / Attack buttons on the operative UI, added through `KT_UI_PARTS` in place of the injured
  marker. Move: left = start, right = cycle the actions the movement block publishes as
  `KT_MOVE_MODES` / `KT_MOVE_START` (move tool or connector: Reposition/Dash/Charge; Sprint tool:
  Sprint/Turn/Leap). Attack: left = `KT_ATTACK_START` (connector: Targeting node) else the cone,
  right = datacard via table manager `efa3fe` `onOperativeRandomize`). Feedback never goes to the
  chat: one function, `ktHud(color, {type, text, notes, shared, seconds})` (`kt-hud.lua`), does layout
  AND visibility: type (action name) in the player colour / text in white / notes (white or a given
  colour, warnings orange); private to that player by default (own panel `kttip_hud_v2`, same place/look as the readout, row
  `visibility` = that player), everyone with `shared = true` (`ktmove_hud_v3`); `seconds` = timed,
  none = stays until `ktHudHide(color, shared)` (readouts, only changes sent);
  the Move node / Sprint tool show their messages as a timed line under the readout. Loaders
  append one `KT_MOVE_TOOL`/`KT_SPRINT_TOOL` block. Tags are
  `-- START <NAME> --` / `-- END <NAME> --` with an optional `-- VERSION x --` line right after
  START (`tagged_block()`; card `injectBlock` skips an identical version), `KTUI_` = the
  extender's script, `KT_` = ours. Readers match `-- START <NAME>` to end of line, so older
  `<NAME>_V1` tags still get replaced; card Load stats finds the movement blocks by name, so
  don't rename those. Our own scripts
  (move/sprint tools, cone, card loader) are embedded COMMENT-STRIPPED
  (`pipeline/utils/lua_minify.py` `read_lua`): ~640 cards each carry them, and the manager bag
  (`Kill Team Card Boxes*.json`) must stay under GitHub's 100 MB push limit. Pipeline code is
  not a hash-tracked input, so a change there needs `--step generate_tts --force`. Cards, the command
  node and our extender board all stamp it; card **Load stats** also replaces scripts from the
  original extender (KTUIMini without our `KTUIMiniDatacard` tag).
- **Our KTUI extender board** — `ktui-extender-board.lua` on a copy of the base table's
  "UI Extender + Tools" board (`config/defaults/ktui-extender-board.json`), built by
  `python -m tools.build_ktui_extender [--branch X]`. Same buttons; **Extend KT UI** stamps
  the model scripts + movement by MOUNTED keyword, and NPOs leaving an `_NPO bag` are extended
  too. The saved board keeps only `KT_EXTENDER_MANIFEST_URL` + `KT_EXTENDER_BOARD_VERSION` before
  its logic and downloads the model parts listed by
  `output/_generic-tts-objects/scripts/ktui-extender/manifest.json` (written by `generate_tts`; also `board.lua`,
  `model-scripts.json`). That folder's paths and manifest fields are a contract with every table
  (`docs/ktui-extender.md`); `_generic-tts-objects/ktui-model-scripts.json` stays for old boards.
  **TTS 2.0 script permissions:** TTS stops any script that spawns or installs code containing
  `setLuaScript` (seen as a worm), so no object replaces its own logic any more: the board, the
  Command Node (`scripts/command-node/`, `docs/command-node.md`), the Kill Team Spawner
  (`scripts/team-spawner/`) and the Move / Targeting nodes only announce a newer published
  version (replace the object to get it). Only objects players place write scripts: the board
  and the Command Node carry `ktWriteModelScript` (`model-script-writer.lua`, tag
  `KTScriptWriter`; models only, never code containing `setLuaScript`), and the datacards, their
  counter installers and the Command Node's helper ask them (`writeModelScript` in
  `datacard-load-stats.lua`), so cards, boxes, the node loader and the model parts never contain
  `setLuaScript` (`test_spawned_and_installed_scripts_never_write_scripts`). Load stats needs our
  board (or a Command Node) on the table. Saved objects + their downloaded scripts/icons:
  `python -m tools.build_generic_objects` (on acc; refuses main, see "acc first, then main").
- **Shared Move / Targeting nodes (switched on everywhere on `release/big-upgrade`)** — `KT Move Node` / `KT Targeting
  Node` (orange tiles, tags `KTMoveNode` / `KTTargetingNode`, logic from
  `scripts/move-node/` / `scripts/targeting-node/`; `pipeline/utils/shared_tools.py`). In shared
  mode operatives carry only the `KT_TOOLS` connector (`kt-tools-connector.lua`) instead of the
  move tool + targeting lines; the connector asks the Move node `sharedMoveModes` for the model's
  actions (MOUNTED: Sprint / Turn / Leap, run on the node as `ktNewSprintSession`, composed from
  `sprint-movement-tool.lua` by `compose_sprint_session`; anchored edits fail loudly on drift; icons
  `KT_MODE_ICONS`, files in `config/defaults/action-icons/`). `SHARED_TOOLS_PUBLISHED = True`:
  the extender's published parts stamp the same connector on every model, replacing own
  `KT_MOVE_TOOL` / `KT_SPRINT_TOOL` (the board warns on Extend when a node
  is missing). `COMMAND_NODE_SHARED_TOOLS = True`: the Command Node's loader carries
  `KT_NODE_MODEL/MOVE/SPRINT` (every Command Node downloads it from main, so this ships with the
  release). `CARD_SHARED_TOOLS = True`: cards don't embed what they stamp; they carry only
  `KT_CARD_TOOLS_URL` and download `scripts/card-tools/model.lua` + `move.lua` / `sprint.lua`
  (`compose_card_tools`: the shared parts; with the switch off the own tools) on first use, shared
  between cards through `Global.getVar("KT_CARD_TOOLS_<key>")` (embedded they were ~150 KB per card
  and a full table went over the Workshop upload limit). Boxes point at their branch's
  card tools; a spawner published elsewhere rewrites them to the card tools next to its manifest. The card finds the movement block by the
  tag of that code. Boards from
  before the part split (`model-scripts.json`) still stamp the own tools. Targeting is select-first: Attack / "Targeting
  lines" puts the player in "select a target" (HUD); the player clicks the target (`onObjectPickUp`; the pick is put
  straight back; TTS errors on `onPlayerAction` in object scripts), refuses the shooter ("Can't target yourself"),
  then spawns ONE cone per player with `KT_TARGET_GUID` / `KT_TARGET_COLOR` so it draws at once.
  The cone mesh is ours (`config/defaults/meshes/`, `tools.generate_target_cone`, published under
  `_generic-tts-objects/meshes/`). The shared model part's base block is our clean
  `kt-model-base.lua` (no Ixidior spawners, no last-edition range shapes / roles; no `KT_MODEL_FACING`:
  the Command Node / cards add it and the board keeps it; "Change UI
  position" adds auto height `state.uiAutoHeight` = first `uiHeight`×20 step 0.25" above the
  model top (visual bounds or highest child transform: skinned bones / attachments); all UI
  heights are divided by the model scale (world inches), index left at 1 so old scripts don't crash); the
  Command Node keeps the vendored, patched `ktui-extender-modelscript.lua` until it uses the nodes.
- **Team features on the model (`KT_MODEL_FEATURES`)** — team rules that act on an operative are
  their own tagged block on the MODEL, never in the generic card loader (`datacard-load-stats.lua`
  is on every card of every team: touching it rebuilds all 50 boxes). `_MODEL_FEATURES` in
  `pipeline/utils/ktui_model_script.py` = `(tag, "weaponRule"|"keyword", match, script, ((URL var,
  picture), ...))`; `compose_model_features` appends `KT_MODEL_FEATURES` + an installer (wraps
  `diffAndApply`, re-stamps when a block is missing) after the loader ONLY on cards that match
  (`tts_impl.embed_datacard_stats` via `card_feature_matches`); the Command Node loader carries all.
  Health-bar buttons go through `KT_UI_PARTS` (panel inserted before the bottom
  `<HorizontalLayout spacing="3" ... height="30"`). Current features:
  `KT_BURN` (`burn-action.lua`, Nobz Mob Skorcha: marker + zone follow the cursor, obscured =
  any line from the shooter's base points to a facing part through Heavy >1" from both, purple
  highlight; token button on the health bar), `KT_SKILL_AT_ARMS` (`kasrkin-skill-at-arms.lua`:
  4 tokens on the health bar, greyed = off, per operative; Strike Fast `state.kt_reposition_bonus`
  read by the Move node on Reposition only, Light 'Em Up Severe on ranged, For Cadia! +1 Atk melee
  (max 4), Ice In Your Veins tracker; weapon changes undone per weapon, re-applied after Load
  stats), `KT_PYROMORTIS` (`pyromortis-effects.lua`, LoD: level 2+ APL 3, level 4 +1 both Dmg,
  on every `refreshUI`), `KT_EXODITE_MOUNTED` (`exodite-mounted-rules.lua`, keyword MOUNTED:
  `ktSprintRules` for the Move node's Sprint / Turn / Leap, `ktTargetCover` for the targeting cone;
  the nodes only measure and ask -- team rules stay off the shared nodes). Cards can carry team-specific scripts too: team-config `card_scripts`
  {card nickname: {script, vars}} (`tts_impl._card_scripts`), e.g. the Skill at Arms option cards'
  "All my Kasrkin: on / off". Counters (`operative_counters`) with `turning_point:
  {bonus_keywords}` follow the base table scoreboard (`339b7f getCurrentRound`, checked every 3 s).
  Burn token size: `_TOKEN_MM_PER_SCALE = 36.4/0.42` (scale per mm, measured in TTS).

## Key Conventions

### Rebuilding one team (don't churn the others)
`python -m pipeline.main --source warcom --step generate_tts --force --teams <team>` (+
`python -m tools.build_generic_objects` when the Command Node loader / nodes change) still
touches other teams' files. Before committing, revert: other teams' `*-object-urls.json`, the
team's token bag / dice files when only `lastUpdate` / `?v=` moved, line-ending-only diffs
(`git diff --ignore-cr-at-eol --name-only` vs `git diff --name-only`), and in
`output/team-urls.json` keep only the rebuilt team's entry (restore the rest from `HEAD`).
Use one `git diff --numstat`, not per-file diffs (slow). The GMNotes baseline
(`tools.check_gmnotes_parity --record-baseline`) refuses to overwrite: delete it, re-record,
check only the intended teams changed.

### TTS Lua performance
- **Never `JSON.decode` large data** (e.g. a 200 KB script bundle): MoonSharp's decoder is very
  slow and froze table loading. Publish big scripts as plain `.lua` files and use the response
  text directly; keep JSON to small manifests. Delay heavy work in `onLoad` with `Wait.time`.

### Team Identification
- Team slug: lowercase hyphenated (`angels-of-death`, `corsair-voidscarred`)
- Canonical names in `team-config.yaml` (e.g., "Angels of Death", "Corsair Voidscarred")
- Faction grouping: `imperium`, `chaos`, `xenos`

### Name Normalization
- `roster_slug()` strips non-ASCII characters for matching: `re.sub(r"[^\x00-\x7f]", "", s)`
- Handles Unicode chars in operative names: ô, â, ', ‑ (non-breaking hyphen)
- Card nickname matching strips order prefix and wounds from TTS nickname

### PDF Extraction
- Uses PyMuPDF (`fitz`) for text extraction
- Front page detection: looks for "NAME" + "HIT" + "WR" header keywords
- Two header formats: `NAME ATK HIT DMG WR` (full) and `NAME A HIT D WR` (abbreviated)
- Coordinate-based region extraction for statline values
- Back pages contain abilities, actions, weapon rules

### Multi-Card Faction Rules (Elite Fieldcraft Fix)
**Pattern**: Cards with "(CARD X/Y)" notation (e.g., "ELITE FIELDCRAFT (CARD 2/3)")

**Problem**: Cards were incorrectly paired as front/back when they should be separate cards.

**Solution** (applied in the integrated pipeline):
1. Enhanced name extraction with regex: `r'FACTION\s+RULE\s+([A-Z\s]+?)\s*\(CARD\s+(\d+)/(\d+)\)'`
2. Append card number to name: "ELITE FIELDCRAFT (CARD 2/3)" → `elite-fieldcraft-card-2`
3. Prevent pairing when both pages have "(CARD X/Y)" pattern
4. Result: Card 1 (front+back), Card 2 (front+default back), Card 3 (front+default back)

**Implementation**: `pipeline/steps/` build_structure logic (card-name extraction + pairing), backed by helpers in `pipeline/utils/`.

### Token Cleanup (Stray Pixel Fix)
**Problem**: Small pixel islands outside token boundaries (e.g., 2-5 pixels in bottom-right corner)

**Root Cause**: Conservative white detection threshold (245) allowed off-white pixels (235-244) to survive background removal.

**Solution**:
1. Lowered white detection: `v > 245` → `v > 235` (HSV value channel)
2. Increased saturation threshold: `s < 15` → `s < 25` (catches light-gray variations)
3. Added hard template boundary: Force pixels outside template to white/transparent

**Implementation**: `pipeline/steps/` (extract_tokens) + `pipeline/utils/artwork.py`
- `remove_background()` threshold adjustments
- Hard template boundary cleanup during token processing

### Generated Counter Tokens (numbered per-value tokens)
**Feature**: A team's `team-config.yaml` `operative_counters` entry can carry a `generate`
block (min/max + a background image); the pipeline renders one numbered token per value.

**Key facts**:
- Code: `pipeline/utils/counter_tokens.py` (`generated_counter_states`, `generate_counter_tokens`,
  `counter_slug`), invoked by `pipeline/steps/extract_tokens.py` (`_generate_counter_tokens_for_team`).
- Background lives at `config/teams/{team}/custom-tokens/counters/{bg}.png` (derive it from a
  cut output token so it inherits the exact operative cutter alpha); output goes to
  `output/{team}/tokens/counters/{slug}-{value}.png`.
- The **dispenser scan is non-recursive** (`tokens_dir.glob('*.obj')`), so the `counters/`
  subfolder is auto-excluded — generated counters are art-only, no box token bags.
- TTS: `tts_impl._build_operative_counters_lua` positions the panels; Exodite MOUNTED riders
  get a Movement Remaining 0-12 counter (starts at 12) beside Speed + Remaining Actions (0-4). (PR #69)

### Metadata JSON
- `extraction_metadata.json` per team — some teams have malformed JSON (battleclade, deathwatch, exaction-squad), always wrap in try/except
- `card_index.json` — maps card numbers to operative names
- `token_index.json` — token inventory

## Dependencies
- Python 3.9+
- Core: pymupdf, pillow, pypdf2, pytesseract, pyyaml, pandas, requests, beautifulsoup4, opencv-python
