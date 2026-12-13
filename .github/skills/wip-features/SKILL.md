---
name: wip-features
description: 'Where kt-datacards work stands and how to resume it in a fresh session or on another PC: open PRs, what is on acc vs main, what still needs a TTS test, OpenSpec changes waiting to be applied, open bugs and backlog. USE WHEN: starting a new session; "where did we leave off"; "what is next"; picking up a feature (KTUI extender, targeting, Move / Sprint tools, Command Node, team features like Burn / Pyromortis / Skill at Arms); deciding the next step.'
---

# WIP / Open Features

Resume-state for features that are mid-flight across sessions/PCs. Update this file
as features progress. Detailed verified notes also live in local repo memory
(`/memories/repo/ktui-extender-extraction.md`) but that is machine-local — **this
file is the git-tracked source of truth** for cross-PC continuity.

Conventions honored: never commit generated artifacts (`layers/**`, `output/**`);
only `main` with explicit per-time approval; experimental work on feature branches.

---

## RESUME HERE (2026-12-12): start of every new session

**How work is organised now**
- Features / design: **OpenSpec** changes in `openspec/changes/<name>/` (proposal, specs, design,
  tasks). Implement with the `openspec-apply-change` skill, one change per branch from `acc`, PR
  into `acc`. Archive the change after it is promoted to main. CLI:
  `& (Join-Path (npm.cmd prefix -g) "openspec.cmd") <cmd>` (PowerShell blocks `openspec.ps1`).
- Bugs: GitHub issues. Branch flow, rebuild rules and conventions: `.github/copilot-instructions.md`
  (acc first; only the user merges; promotions are draft PRs; rebuild only affected teams).

**Branches / PRs (check `gh pr list` - the user merges, often between sessions)**
- main is still at the #146 promotion. acc is ahead with #147-#156 (Burn token, Command Node
  faction choices, node self-update on load, Refresh / per-operative Marks, Burn on the model,
  draft promotions, MOUNTED rings), #158 (LoD Pyromortis stats), #160 / #161 (Kasrkin Skill at
  Arms tokens, option cards, For Cadia!) and #164 (OpenSpec + docs).
- #159 draft promotion of acc `960f29383` (does NOT contain #158 and later). When the user
  is happy with acc, run `python -m tools.promote --push` again in a clean worktree from
  `origin/acc` (it opens a new draft) and close #159.
- `fix/kasrkin-card-owner` (PR into acc): option cards' "All my Kasrkin" fell back to "No
  Kasrkin of yours" when the models' `state.owner` was another Steam ID (models loaded from
  another seat / a saved team) or the models had the #160 block (no `ktSkillAtArmsSet`). Now:
  your Kasrkin, else all Kasrkin when they share one owner, plus a "Load stats again" message
  for outdated models.

**Waiting for the user's TTS test on acc**
- LoD Pyromortis stats (#158): TESTED OK by the user (2026-12-12).
- Kasrkin Skill at Arms (#160, #161, #165): TESTED OK by the user (2026-12-12): tokens per
  operative, option cards "All my Kasrkin" (after the owner fix), Strike Fast 7" on Reposition
  with the "(acc)" Move node (datasheet Move stays 6, by design).

**Exodite (`feat/exodite-mounted`, 2026-12-13): implemented, waiting for the TTS check on acc**
- `mounted-sprint-terrain` (GitHub #163): Sprint / Turn / Leap on the Move node follow the terrain
  (the node's shared helpers `newTerrain` -> `bridge.terrain`; the node only measures). The rules live
  on the model: `KT_EXODITE_MOUNTED` (`exodite-mounted-rules.lua`, `ktSprintRules` / `ktTargetCover`) on the
  MOUNTED cards -> models need Load stats again. Tasks 1-5.1 done; 5.2 = TTS check.
- `mounted-targeting-cover`: MOUNTED Exodite targets only get cover from wholly intervening
  Heavy terrain 2"+. Tasks 1-3 done; 4.2 = TTS check.
- #162 (Sprint Global XML error) is handled separately on `fix/hud-strip-any-rich-tag` (kt-hud strips any rich-text tag).

**OpenSpec changes ready to apply** (planning reviewed in #164)
- `faction-rules-trays` (GitHub #148): Faction Rules node in the Kasrkin box with 2 card trays.
- `model-latest-data`: right-click "Update model" on every operative fetches its latest published
  data (per-operative files) and applies it, keeping loadout, wounds and choices.
- `self-update-schedule`: nodes check 5 s after load, back-off retry on failure, recheck every
  15 min, never per use; Extender / Command Node / Spawner check on every click, wait (max 5 s)
  and continue the clicked action after an update.

**Open bugs**
- #162 Sprint: "Error Building Xml UI on Global: '=' ... cannot be included in a name" on the
  first Sprint of a session (player colour in the text call-out; fixed for Move, not Sprint).
- #108 Some older saved minis don't take the extended script (needs a save from Spaghetty).

**Backlog (GitHub issues, enhancements; turn into OpenSpec changes when started)**
- #105 use the base table's `KT_Terrain` / `KT_GameBoard` tags in movement / targeting.
- #106 card data: weapon-rule list + "affects attacks" flag on ploys / equipment.
- #107 attack info panel near the dice roller.
- Pyromortis level 2 / 3 / 4 rule TEXT as abilities on the model (stats are done; the
  counteract / two Shoot-Fight / dematerialise texts are not added) - from #148.
- Exodite Fight action control range 1" horizontal / 4" vertical (not modelled).
- DONE (2026-12-13): card context menu "Update" -> "Update card" / "Update token", box "Update box",
  "Refresh" -> "Check for update" on the nodes, Extender, Command Node and Spawner.
- Card **Load stats** should make the clicking player the model's owner (`state.owner`), like
  the Extender and (since `fix/kasrkin-card-owner`) the Command Node; today it keeps an
  existing owner (`datacard-load-stats.lua` ~line 721), so models loaded from another seat /
  saved team stay "someone else's" for team-wide rules and table Save / Ready. Same full-rebuild
  caveat as "Update card": do both together.
- Parked branches: `wip/dynamic-reach-levels` (dynamic reach), `feat/attack-callout-poc`.

**Housekeeping**: merged feature branches on origin can be deleted (`feat/burn-on-model`,
`feat/extender-refresh-per-operative-marks`, `feat/kasrkin-skill-at-arms`, `feat/lod-pyromortis`,
`feat/nobz-burn-action`, `feat/sprint-control-range-rings`, `feat/weapon-type-from-icon`,
`fix/lotd-pyromortis-stats`, `fix/nobz-burn-marker-40mm`, `fix/promote-via-pr`) - ask first.

The sections below are the history / reference of earlier features (decisions and verified
facts). Features A-F are deployed or superseded unless a section says otherwise.

---

## Feature A — KTUI Extender integration (make our "Load stats" give the full real KTUI mini)

**Branch:** `feat/ktui-extender-extract`

**Goal.** One click of the card's **Load stats** turns a plain model into the *real*
KTUI mini (dynamic colour health bar, order tokens, table Save/Load Positions +
Ready Operatives, per-model Save/Load place) **plus** our own actions — so players
never need the physical **KT Command Node UI Extender** (the round-trip that wipes
our injected blocks).

**Why the old mimic isn't enough.** Our bundled `config/defaults/tts-script/ktui-mini-modelscript.lua`
(14.8 KB, 45 fns) only draws a static grey wound box and no live order token. The real
extender model script (35.8 KB, 61 fns) has `buildHPBar`/`getWoundPanelWidth`,
order system, and the table-control RPC hooks.

### The recipe (locked)
```
composed_model_script = patch( extracted real extender ) + our extension Lua
```
That composed script REPLACES the mimic as the `KTUI_MODELSCRIPT` our cards stamp.

**patch() layer** (deterministic, anchor-based, each verified — fails loud on drift):
1. heal `getWoundPanelWidth` (2 bare `if` → `elseif`) — **append-safety only**; the bar
   already renders fine on the real extender, but the missing `end`s would otherwise
   swallow anything appended below. Bar-neutral.
2. remove the `Movement` context item (+ dead `agregaRuta`) — we load our own movement.
3. guard the one unguarded game-log call (`gameLogAppendOperativeChangedState`, bare-table safety).
4. targeting cone: `agregaCono` installs our embedded `ktui-target-cone.lua` (KT_TARGETING block)
   instead of downloading the upstream circle-only cone.
- `owner` (`state.owner`) is set **card-side** on load (only the card knows who clicked).
- Keep `agregaCono` (targeting lines), Change UI position, Update stats.
- Output is tagged blocks: `KTUI_EXTENDER_BASE` / `KT_TARGETING_LINES` / `KT_MODEL_FACING`
  (+ the loader's `KT_MOVE_TOOL` or `KT_SPRINT_TOOL`; optional `-- VERSION x --` line, old `_V1`
  tags still read); cards, extender and command node
  stamp the identical script. Vendored base verified identical (bar blank lines) to the
  live `KT UI extender 24 Spaghetty Mod.lua` the original board downloads (2026-11-17).

### Our extender board (2026-11-17, `feature/sprint-direction-lock`)
The base table's "UI Extender + Tools" board (and the "NPO KTUI autoextender" token) re-stamp
models with the UPSTREAM script downloaded from xSpaghettyx's GitHub, wiping our blocks. Our
replacement: `config/defaults/ktui-extender-board.json` (cloned board: image, XmlUI buttons) +
`config/defaults/tts-script/ktui-extender-board.lua`, built by `python -m tools.build_ktui_extender`
(-> `dev/ktui-extender.json`). Same 8 buttons (Extend KT UI, Fix Display Issues, Save/Load
Positions, Ready Operatives, All Engage/Conceal, Remove All Tokens); Extend stamps
`output/_generic-tts-objects/ktui-model-scripts.json` {version, model, move, sprint} from main +
movement by MOUNTED (`state.info.categories`), tags KTUIMini + KTUIMiniDatacard, owner via
`setOwningPlayer` like the original. NPO autoextend runs 2.5 s after leaving an `_NPO bag` (after
the original token). Card Load stats now also replaces original-extender scripts.

**Self-updating (2026-11-30, `feat/ktui-extender-self-update`).** For the base table owner: the
board now reads `output/_generic-tts-objects/scripts/ktui-extender/manifest.json` from main (stable paths; contract in
`docs/ktui-extender.md`). On load it swaps in a newer `board.lua` (logic + button XML) and reloads
itself; otherwise it prefetches `model-scripts.json` for the session. Extend re-reads the
manifest at most every 5 min and downloads the scripts again only when their version
changes. Failed downloads keep what it has. The legacy `ktui-model-scripts.json` is still written.

### STATUS: DEPLOYED to all 48 boxes (2026-08-19)
Composed by the pipeline as the DEFAULT `KTUI_MODELSCRIPT`; the mimic
(`ktui-mini-modelscript.lua`) and the env-var override are removed. Still on
`feat/ktui-extender-extract` — needs a main merge to reach players.

### Files
| File | Role |
|---|---|
| `config/defaults/tts-script/ktui-extender-modelscript.lua` | vendored real extender model script (tracked, provenance header). |
| `config/defaults/tts-script/model-facing.lua` | `KT_MODEL_FACING`: the model's front (`state.kt_front`) turns the base ring + floating UI; swaps back bases the old Rotate base 90 swapped. Read by targeting + movement too. |
| `pipeline/utils/ktui_model_script.py` | `compose_ktui_model_script()` = patch(vendored) + targeting + facing; called by `tts_impl` at build. Fails loud on anchor drift. |
| `tools/extract_ktui_extender.py` | manual re-vendor: mod JSON → `config/.../ktui-extender-modelscript.lua`. Re-run when the owner updates the extender. Needs the local (gitignored) `dev/3573927734.json`. |
| `config/defaults/tts-script/datacard-load-stats.lua` | card loader: stamps composed script, bakes `owner` into script_state, guards `uiPositionIndex`. |

### Rebuild (composed automatically — no env var)
```powershell
python tools/extract_ktui_extender.py    # ONLY when re-vendoring a new extender version
$env:PYTHONPATH="."; python -m pipeline.main --source kt-app --step generate_tts --force
```
Load a box → model on a card → **Load stats** (one click) → dynamic bar + order token +
owner set; table Save/Load + Ready work; Movement item gone.

### Verified facts (so we don't re-derive)
- Table controls discover models by **tag** (`getAllObjects()` + `hasTag('KTUIMini')`), not a
  private registry → our stamped models are found by the *existing* table buttons.
- Table Save/Load/Ready SKIP any model whose `getOwningPlayer()` is nil, so `owner` MUST be a
  seated player's steam_id. We **bake `owner` into script_state** before stamping (race-free,
  survives reloads) — a post-reload `setOwningPlayer` call raced the multi-step chain and broke it.
- The in-place refresh (`refreshUI`) needs `state.uiPositionIndex` (getUIPosition returns nil
  without it) — `ensureKtuiState` guards it alongside uiHeight/uiAngle.
- Cards + extender are **enough**; the Command Node adds nothing our card stat-load misses.
- TTS/MoonSharp accepts `!=`; strict `luaparser` doesn't — sanitize `!=`→`~=` for parse checks only.

### Action gating & modularity (how it works TODAY — keep this model)
- Gating is done at CREATION, not runtime. Two gates:
  1. Build-time embed (`tts_impl.py` ~L1697): MOUNTED card embeds `SPRINT_TOOL_CODE` only,
     non-MOUNTED embeds `MOVE_TOOL_CODE` only. Unused tool never ships on the card.
  2. Card onLoad menu gate (`datacard-load-stats.lua` L45-49): item added only if the code
     var exists AND `hasKeyword("MOUNTED")` matches — one GMNotes read, no per-action logic.
     "Load everything" (afterStatsLoaded L1045) auto-adds the right one by keyword.
- Today the model gets a tool via runtime `injectBlock` (START/END markers) on "Add … action".

### Lua block inventory (modularity audit — verified)
MODULAR `.lua` files (STATIC / logic-only — same code every team, read `state` at runtime):
`move-tool.lua`, `sprint-movement-tool.lua`, `ktui-mini-modelscript.lua` (default model),
`datacard-load-stats.lua` (card loader), `single-object-updater.lua`, `intermediate-updater.lua`,
`team-spawner-*.lua`, `display-table-manager-script.lua`, `bag-of-bags-reload-script.lua`,
`tts-update-rules-in-box-script.lua`.
DATA-PARAMETERIZED (Lua generated in `tts_impl.py` from team-config — ONE builder serves all 48
teams; this is CORRECT, not a wart):
- Faction-rule popups: `_build_select1_lua` (L2201) / `_build_select2_lua` (L2379).
- Counters/tokens: `_build_operative_counters_lua` (L2945) / `_build_operative_counter_lua` (L2755).

PRINCIPLE (decided): static/logic-only block -> `.lua` file; data-parameterized block -> keep the
Python generator (preserves cross-team reuse; static files would force per-team hardcoding).
Do NOT force the generators into files. Only if an inline builder becomes unwieldy, the middle
option is a `.lua` TEMPLATE with `{{tokens}}` that Python still fills with the data (keeps reuse) —
optional polish, not a goal.
CLEANUP: `faction-rule-chapter-tactics.lua` is ORPHANED (not referenced in code; only in
pipeline-state fingerprints) — verify + remove.

### NEXT STEPS (remaining)
- DONE: composer is the default `KTUI_MODELSCRIPT` (build-time), env-var gate removed, mimic
  removed, all 48 boxes rebuilt + verified, owner/uiPositionIndex fixes in.
- TODO: merge to `main` (explicit approval each time) to reach players.
- OPTIONAL refinement: **compose per-keyword variants at build time** so movement is baked into
  the stamp instead of the runtime `injectBlock` — `composed_mounted = patch(extender)+extension+
  sprint-movement-tool.lua`, `composed_default = …+move-tool.lua`, embed per card by the MOUNTED
  gate. Today movement still injects at runtime (works; append-safe). Keep one source file per tool.
- OPTIONAL: fold the Attack Callout (Feature B) into its own tagged block of the composed model script (`ktui_model_script.py`) so every operative gets it.
- Attribution: keep the extender authors' credit (Nyirsh, Feuerfritas, Ixidior, Mal20k).

---

## Feature B — Attack Callout (chat call-outs for a model's weapons)

**Branch:** `feat/attack-callout-poc` (pushed, parked)

**Goal.** Two context items ("Ranged attacks" / "Close combat attacks") + two rebindable
hotkeys ("KT: Call out ranged/melee attacks") that print a model's weapon group to chat,
one weapon per line: `[R/M] {name}   ATK: {A} @ {HIT}   DMG: {n/crit}   WR: {rules}`.
Injured operatives show the +1 hit in red with a medical cross (✚), matching the KTUI
wound-bar injured state (`state.wounds < max/2`). Chat-only (dice auto-roll deferred —
the old model's `KTUIDiceRoller`/`askSpawn` is stale).

### Files (on `feat/attack-callout-poc`)
- `dev/build_callout_loader.py` → `dev/callout-loader-card.json` / `.lua`: dev loader that
  injects the callout block (`-- START/END KT_ATTACK_CALLOUT_V1 --`) onto a KTUI mini via a
  chained onLoad. Load stats first (populates `state.info.weapons`).

### Status / next steps
- POC validated (Lua parses, labels ATK/DMG/WR, injured red ✚). Awaiting in-TTS validation
  of format + the ✚ glyph rendering (fallback to text if it doesn't render).
- To productionize: fold the callout block into the model-side extension (Feature A's
  its own tagged block in `ktui_model_script.py`) so every operative gets it on load, then rebuild boxes.
- Note: the real extender already has a `callback_Attack` — reconcile/replace as needed.

---

## Feature C — Smart Targeting Lines (BACKLOG / future idea)

**Idea.** Extend the extender's targeting-lines tool (`agregaCono`, kept in the composed
script) so it auto-detects KT cover/obscurity from the drawn shooter→target line and
lights up a "Cover" / "Obscured" indicator.

**Feasibility: CONFIRMED possible.** TTS `Physics.cast` returns the objects a line
crosses/near; we already use ray, sphere, and box casts (`move-tool.lua` L275,
`datacard-load-stats.lua` L80, `tts-update-rules-in-box-script.lua` L798 sphere,
`team-spawner-clean-script.lua` L122 box). Cast shooter-base → target-base and read
`hit.hit_object`.

**Official rules (verbatim intent — keep exact). Ref: https://battlekit.killteam.ru/ (Cover / Obscured / Intervening).**
- INTERVENING (the core primitive): the shooter's player draws imaginary straight lines ~1mm
  diameter from ANY ONE point of its base to EVERY facing part of the target's base. Terrain that
  AT LEAST ONE line crosses is "intervening"; terrain that ALL lines cross is "WHOLLY intervening".
  The shooter chooses the origin point (can lean left/right for a better angle) → so an auto-tool
  is an AID/approximation, not authoritative. Determined in 3D when heights differ (Vantage);
  otherwise top-down is fine. (For non-operative sources like markers, treat all parts as the base.)
- COVER: an operative is in cover if there is INTERVENING terrain within ITS 1" control range
  (i.e. near the TARGET when shooting). Exceptions: NOT in cover if within 2" of the other
  operative; terrain within control range but NOT intervening does not count (must be between them).
  Outcome (we can surface via `state.order`): Conceal + cover → NOT a valid target; Engage + cover
  → valid target but gets a COVER SAVE.
- OBSCURED: an operative is obscured if there is INTERVENING HEAVY terrain that is >1" from BOTH
  operatives. Heavy terrain within 1" of EITHER operative does not obscure — BUT this is PART-based:
  being within 1" of a terrain feature doesn't stop the REST of that feature (the part >1" from both)
  from obscuring. So classify by the intervening POINT, not the whole piece.
  Outcome: attacker discards one success; all crits are retained as normal successes (cannot crit).

**Mechanism.**
- The official targeting-lines model IS a ray fan: from ONE shooter-base point → every facing part
  of the target base (a cone). `Physics.cast` returns `hit.point` (see `move-tool.lua` L283), so per
  hit we can measure distance to the target and to the shooter, and classify the exact part hit.
- Cover: any intervening hit with `distance(hit.point, target) − targetRadius < 1"` AND bases >2" apart.
- Obscured: any intervening HEAVY hit with `hit.point` >1" from BOTH operatives.
- Track BOTH "intervening" (≥1 ray crosses) and "wholly intervening" (ALL rays cross) — some rules need it.
- 3D is AUTOMATIC: `Physics.cast` is 3D, so casting from the shooter point at its real height to
  points on the target base at their height handles Vantage line-of-sight for free. Only the Vantage
  GAME EFFECTS (extra Accuracy / save changes) are a separate later layer — the geometry is not.
- ≤2" apart → no cover/obscured (base-to-base distance check).
- Preferred impl = RAY FAN (shooter-point → sampled points across the target base: edges + between).
  Per-ray `hit.point` classification NATURALLY satisfies (a) "intervening" (only terrain the
  sightlines actually cross), (b) the cone (fan spans the base width), and (c) the PART-based obscured
  rule (each ray classifies the exact part hit). A single center line or a sphere-at-target both need
  extra filtering to approximate "intervening" + the part-based nuance, so the fan is cleaner.

**Dependencies / limits (honest).**
- Terrain must have colliders (most killzone terrain does; flat decor may be missed).
- Light-vs-heavy typing needs a terrain TAG or name→type mapping. MVP: detect ANY terrain
  in the way ("cover"/"obscured" flags) without the light/heavy split.
- Center-to-center is a simplification vs KT's base-edge/all-sightlines — build it as a
  HELPER/indicator, not a perfect rules enforcer. Accuracy ceiling depends on terrain tagging.
- Multiple rule sources/edge cases exist (see the user's cover-matrix image) — start with the
  core cover/obscured/2" cases, iterate.

**Terrain typing — investigated in the base mod (2026-08-17).**
- Terrain IS visible in the mod (~3.5k candidate objects). At runtime read
  `hit.hit_object.getName()` + `.getTags()`.
- TYPE lives in the NICKNAME, not tags. ~554 pieces / 27 distinct names carry Light/Heavy (+ traits
  like Vantage / Traversable / Door / Scramble / Scalable / Insignificant), e.g. "Light Rubble",
  "Heavy Rubble", "Capillary Tower (Heavy)", "G3: Heavy Terrain", "Heavy, Door, Vantage". Some are
  MIXED (Heavy base + "On Top: Light" = Vantage). Runtime can classify these by parsing getName().
- NO terrain-type TAG scheme exists. Tags are killzone-set groupings (`ITD_Piece`, `Tomb_World_1..6`,
  `Barrier`, `_Octarius`, `_Moroch`, `_Bheta_Decima_*`) + `KT_Objective`. => asking the creator to add
  Light/Heavy(+Vantage) TAGS to pieces is the real fix.
- GAP: ~2.9k pieces / 35 names have NO type in the name:
  * BLANK-nickname killzone sets (Tomb World, ITD "Into the Dark", Bheta-Decima) — identified ONLY by
    a set-tag, no per-piece name → CANNOT be classified by name/tag (different pieces share tag+blank
    name). These NEED creator tags (or a fragile mesh-URL map).
  * Named-but-untyped Into-the-Dark pieces (Open/Closed Door, Breachable Wall, Hatchway, Pillar,
    Teleport pad) — a small finite list the user can hand-classify.
- PLAN: temp repo `name→type` mapping (seed the 27 typed names automatically from nicknames; user
  hand-fills the ~20 named-untyped). Real fix = creator-added tags. "is-terrain" runtime heuristic =
  set-tag OR terrain nickname, EXCLUDING `KTUIMini`/`Operative`/`KTUIToken*`/`KT24Token`/`KT_Objective`.
- Survey scripts (temp, not committed): `$TEMP/kt-split/survey_terrain.py`, `seed_terrain_map.py`.

**Earlier resume note (2026-11-24, branch `fix/targeting-initial-draw`; superseded: the targeting
work continues in Feature D's branch, and per-door outline openings replaced `OPENING_FRACTION`).**
- `fix/revert-targeting-to-upstream` (`EMBED_TARGET_CONE` switch) was ABANDONED: #97 fixed the
  first-draw bug instead, so the smart cone ships. Ignore that branch.
- This branch = `fix/targeting-height-check` (Vantage warning, 2" message, doors/boards/G4 marker,
  key 4) + first-draw fix (`GUIDModel` baked in before the cone loads; `nameStarts` no longer uses
  `^%s*(.-)%s*$`, which threw "pattern too complex" on long table names) -- verified in TTS.
- NEXT: door openings -- `OPENING_FRACTION` now 0.5 (0.25 too small, 0.58 too big; untested in
  game) for Tomb World + Gallowdark. Then the Bheta-Decima objective.
- Test: `python -m tools.build_test_node --tool targeting` -> `dev/targeting-test-node.json`.
  Live-debug trick: TTS external editor API (localhost:39999, execute Lua with messageID 3,
  reply via `sendExternalMessage` on a :39998 listener) surfaces real Lua errors.

**Status:** MVP merged to `main` in #94 (2026-11-17), with the collider/Vantage
follow-up in #95 the same day. Both included regenerated production scripts.
The later Vantage warning, explicit 2" message, terrain exceptions and key-4
diagnostics originated on `fix/targeting-height-check`, not `main`; the current
targeting source retains that newer implementation alongside the startup fix.
Source:
`config/defaults/tts-script/ktui-target-cone.lua` (our embedded, oval-aware cone; patch 4 in
`ktui_model_script.py`). A 9-ray fan from the cone tip to the facing arc of the target base,
0.25" above both bases, cast BOTH ways so each terrain piece yields the stretch of the line
inside it (TTS rays only report the entry point). Per stretch: light/heavy within 1" of the
target -> light/heavy cover (orange/red lines, heavy wins; none if bases within 2"); heavy
>1" from BOTH bases -> obscured (purple arc on the target's facing edge). State text goes to the
shared top-centre `ktmove_hud` (same Global UI container as the move tools), not the cone label.
1" zones = base oval grown by 1" (analytic ray/oval quadratic; exact for round bases). Terrain
check + range label run every 6th frame while dragging (~10 Hz), always on drop/target pick.
Type from the name, else the description's first line (keyword list), else the whole description
("heavy" > "light"/"portable" within each); untyped = heavy. Detection is
colliders (one generic path); wrong colliders are fixed on the table by its owner, not in code
(e.g. the base table's Light Rubble collider). Terrain the SHOOTER stands
on never counts; the target's own
terrain counts only when it is >0.5" higher than the shooter (shooting up at Vantage). Ignores operatives
(`KTUIMini`), `KTUIToken*`, `KT24Token`, `KT_Objective`, cones, zones/table/cards/dice/tiles, and
Board-type objects >= 12" on their short side (mats/gameboards; Board-type TERRAIN counts --
many KT24-table pieces are Board type).
Name lists (start of the lower-cased name; bridge until the table tags its terrain -- then swap to
tag filters): `NO_COVER_NAMES` teleport/fire step/razor wire/ladder = ignored; `TERRAIN_NAMES`
"g4: objective marker" = terrain despite `KT_Objective` (type from the description's first line,
"Light, ..."; its rules text mentions "Heavy"), tested as an upright CYLINDER (at least
`MARKER_MIN_HEIGHT` 1" tall -- its bounds can be just the flat base disc; radius capped at a 40mm
marker, `MARKER_MAX_RADIUS`, since the bounds include the 3.68" control-range decal; models standing
in that decal are NOT "standing on" the marker -- `supportsOf` never returns terrain markers) from its
bounds (found via `getAllObjects`, cached per target pick) because sight rays don't hit it in-game
(its collider is only the antenna; the round base is an attached child); `OPENING_NAMES` open door/breached
wall/open hatchway = the span of the outline the piece's `base-board/hatchway` script draws under the
opening (first vector line, drawn on demand via `refreshVectors`, read with `positionToWorld`) is open,
the wall either side counts; an open piece without that outline is a wall (closed states draw the same
outline, hence the names).
Mechelen doors/windows are unnamed -> not handled. All of this lives in the cone Lua, so models get
it via the published `ktui-model-scripts.json` bundle / cards / command node.
Vantage (`fix/targeting-vantage`): a base > `VANTAGE_HEIGHT` (1") above the killzone floor
(`heightAboveFloor`) is on Vantage; the piece under it (`supportsOf`) is its Vantage. Wall a line
crosses above a Vantage floor (`throughRampart`: a downward probe 0.3" either side of the stretch
finds a floor > 1" up and <= 2.5" below) is a rampart: Light unless the description says "other
parts of it are Heavy" without "rampart is Light" (Volkus stronghold Heavy, large ruin / Octarius
"On Top" Light). The target's Vantage never obscures; from below it is Light cover ("the Vantage")
where the lines cross it within 1", walls under the target's floor are hidden, and a second pass
of lines at the target's floor level (from its 1" zone) finds ramparts above the targeting line
(errata "Fourthly"). Same level: the target's Vantage only counts via its rampart.
Light/portable barricades only count where the top-down line crosses their long centre line
(`crossesPanel`; the feet are Insignificant + Exposed).
Not yet: name→type map for untyped pieces; Conceal/Engage orders (incl. the Vantage rule that a
Conceal target 2"+ lower can't use Light cover); Accurate from Vantage; "connected"
means only the piece under the base (modular buildings made of several pieces aren't joined).
Bases within 2": HUD "Target within 2" - all cover is ignored".
Cone keys (hover): 1 = select target, 2 = lock/unlock to base, 3 = finish, 4 = explain (player-
facing chat report built from `analyseTerrain`'s `lastReport`: the result, then one line per terrain
piece crossed -- light/heavy cover, obscures, open doorway, no effect, exposed; operatives, tokens,
objective tokens and mats aren't listed) (R left free for the
datacard popup). Test node: `python -m tools.build_test_node --tool targeting`.
The composed loader embeds `GUIDModel` before the cone script runs, so `onLoad`
can position the cone on the shooter's base immediately. Selecting a target
resolves the origin again and forces a terrain/range refresh even between
throttled drag frames. It must draw without requiring the cone to be moved.
Terrain prefix matching skips leading whitespace with `%S`, not the whole-name
trim pattern `^%s*(.-)%s*$`: long object names on the real table cause MoonSharp's
"pattern too complex" error and abort the first terrain scan before lines draw.

---

## Feature D — Terrain-aware Move / Dash / Charge (move-tool.lua)

**Branch:** `feat/terrain-aware-movement-targeting` (pushed; 10 commits ahead of `main`, no PR yet).
Includes the Vantage targeting work (`3bd39c2fa`). Full rule-by-rule behaviour is documented in
`.github/copilot-instructions.md` (the "Movement tools" bullet). Keep that bullet and this section in sync.

**RESUME HERE (2026-11-30, release prep on `feat/terrain-aware-movement-targeting`).**
- The 2026-11-29 WIP (jumps, Accessible floors, chained climbs, drop budget, mesh doors) was checked
  in TTS; jumps confirmed. Fixes on top of it, all with tests in `tests/test_command_node.py`:
  1. Landing: the model is placed on the highest surface under its whole base + 0.1" (rough
     stronghold Vantage plates flipped models). Code lives inside `applyToModel` (200-local limit).
  2. A gantry's own legs no longer make a climb from under it a "full wall" (`underRoof` ignores
     Accessible floors). Gantries must be NAMED "gantry": the Bheta-Decima table's are unnamed
     (map makers' job, not worked around).
  3. Targeting: a rampart is only a wall of the same object as the Vantage floor (`throughRampart`
     takes obj); Heavy crates on a platform stay Heavy.
  4. Targeting: Bheta-Decima restricted targeting (`Gantry` table in the cone): Vantage <-> killzone
     floor, a line crossing a named gantry's footprint (not one either operative is on/in) ->
     orange "(Not a valid target)" in the HUD + key-4 chat line. The 4" hazardous-area rule is NOT
     modelled (printed sea; would need marker objects on the map).
  5. Move: a HIGHER obstacle within a base length + 1" of the one the model is on is one climb
     (carry on from the barricade top into the ruin; no drop + second climb). Same rule in
     `Rules.gaps`. Chosen by me (user unavailable): revisit the distance if it feels too generous.
  6. Move: the piece the move ends on counts as at least the end height (a Large Ruin's measured
     top was its ground plate: barricade -> ruin read +2"); a chained climb's column is checked at
     its LAST piece from the earlier pieces' top (centre beside the barricade was "can't climb
     through terrain"). Drops: 2" free per action, the rest rounded UP (old round-down and the
     0.2" Volkus exception removed; current rules have no round-down).
- Cleanup: dead Lua removed (`READOUT_FONT`, sprint `isTargeted`, `loadStatsToModelAll`,
  `oldMaxWounds`) and the orphaned `faction-rule-chapter-tactics.lua`. The move tool's "button"
  catcher mode stays (test-node debug toggle + a test use it).
- `generate_tts` run for all 48 teams. Embedded Lua is now comment-stripped (`lua_minify.py`):
  the manager bag hit 100.16 MB (GitHub rejects >100 MB) and is now ~76 MB.
  NEXT: PR to `main`; merge only after the user's explicit OK.
- Still parked: dynamic reach on `wip/dynamic-reach-levels`; hazardous areas.
---

## Feature E — Spaghetty (base table owner) collab requests (2026-12-04)

**Tracked as GitHub issues (label `base-table`):** #102 Start button (A), #103 Move button (B1-2),
#104 Attack button (B3), #105 terrain tags (C), #106 card data WR list + attack flag, #107 attack
info panel (D), #108 older minis (E), #109 TacOps icons (F). The issues are the source of truth;
this section is only the summary.

His files (not in repo, kept by the user): `KTUI_with_new_buttons.lua` (his extender model
script with Move + Attack UI buttons) and `KT_Terrain_autotagger.lua`. Work one branch at a
time on top of the shared-tools work (`origin/feat/self-updating-shared-tools`).

- **A. DONE, in the shared-nodes release (`feat/self-updating-shared-tools`, #102/#110)**: Command
  Node + Kill Team Spawner do nothing on load. Node: first **Start** click checks the manifest
  (self-update + reload resumes the setup for that player via a 60 s `onSave` resume state), then
  the button reads New team. Spawner: now self-updating too (`scripts/team-spawner/`, same
  pattern); the first Spawn Team click checks the manifest, then downloads the team list.
- **B. Move/Attack UI buttons** (his `MoveActionClick` / `AttackActionClick` in `refreshUI`):
  1. Mode text (Reposition/Dash/Charge, right-click cycles) -> our shared top-centre HUD
     (`hudSet`, player colour), never chat. His `beginMove(pc, 3)` hardcodes Dash because
     `DASH_INCHES` is local inside the tool closure: expose ONE global entry point from the
     move tool/node (`ktMoveAction(color, mode)`) instead.
  2. MOUNTED/Exodite: each movement tool publishes its own mode list (normal: Reposition/
     Dash/Charge; MOUNTED: Sprint/Turn/Leap/Charge); the button cycles that list, so new tools
     need no UI change.
  3. Attack: click -> HUD "Select a target" (no cone yet); the shooter itself can't be picked;
     the cone spawns only once a target is picked, lines already drawn. No `broadcastToAll`.
- **C. Terrain tags**: his autotagger tags the mat `KT_GameBoard` and terrain `KT_Terrain`
  (script zone on the base table). Prefer those tags in movement/targeting when present; keep
  the name lists as fallback.
- **D. Weapon selection via datacard** (right-click Attack opens the datacard; his manager
  `efa3fe` `onOperativeRandomize`) + list the selected weapon's WR (and hit stat) near the dice
  roller / active ploys. Only Accurate vs Retained + Piercing are worth automating; no full
  weapon-rule scripting (agreed with him: rules talk is part of the game).
- **E. Older saved minis** sometimes don't take his script (UI + context items missing). Need a
  saved team from him to reproduce.
- **F. TacOps icons**: he offered transparent PNGs; swap them into the TacOps cards when sent.

---

## Feature F — Command Node custom-team builder

**Issue:** #114. **Branch:** `feat/custom-team-builder` (based on `origin/main`).

**Goal.** Let players create and save a custom team from the Command Node without
waiting for its data to be added to the published team index.

**Status:** Initial build-and-save flow implemented. The wizard captures team and
operative profiles, bases/keywords, weapons, known or custom weapon rules,
abilities, and actions; saved definitions persist in the node's TTS save state
and can be selected again after reload. Custom teams enter the existing roster
placement flow but have no cardbox, faction rules, or generated assets.

The wizard source is `config/defaults/tts-script/command-node-custom.lua`. TTS has no
`load()` (first in-game test: "attempt to pcall a non-function"), so the composer
(`compose_command_node_static`) puts it into the published `node.lua` as the
`KT_CUSTOM_TEAM_BUILDER` function. `lua_minify.py` has opt-in literal-safe
indentation compaction for the node; the published node is ~100 KB (test guard 128 KB; it only catches embedded team data).
Builder flow (2026-12-07, after the user's first TTS test): profile -> weapons list
(Edit/Remove, editor: Ranged/Melee, optional range -> `Range X"`, rules picked from
weapon_rules.json with x values, custom rules; WR text generated, choices kept in
`weapon.builder`) -> abilities -> unique actions, Back everywhere. Builder screens
set the node's `panelRender` (`ctx.setRender`) so page buttons work.
Saved teams live only in the node's script_state (table save / Saved Object); no
central storage, by design. Export/Import: `KTCT2:` + LZW(compact array JSON), 6-bit
packed (~1-2k characters for 10 operatives). LZW keys are numbers and input is ASCII
(`~XXXX` escapes): string keys failed on big inputs in fengari, TTS strings are UTF-16.
Weapon rules: one page (3-column grid in the panel's controls area), filtered by weapon type
from `config/weapon_rule_types.json` (`python -m tools.build_weapon_rule_types`; Brutal/Shock
melee only, Accurate/Blast/Hot/Punishing/Silent/Torrent ranged only). Code size floor with the
current format: ~180 chars for 1 operative without ability text, ~1.4k for 10 with short
abilities; ~100 is not reachable without central storage. No copy button: TTS has no text-clipboard API.
Edit a model (2026-12-07): team list -> one tile (`spawnEditTile`), Read parses the model's
KTUI state into the builder (`readOperative`; WR split by bytes: U+2033 breaks patterns),
Apply = `applyEdit` -> `applyAll` with `slot.heading` = model yaw + kt_front. The team name (upper case) is stamped
as the first keyword (movement/targeting team = first keyword after Operative). Save/Hit inputs are
the number (`3`; `3+` accepted), damage is Normal + Critical fields. Next: editing saved teams.
Merged #113 (`feat/node-slot-stats`: Change stats per slot, base outline) into this branch.

**Files:** `config/defaults/tts-script/command-node.lua`,
`config/defaults/tts-script/command-node-custom.lua`,
`pipeline/utils/tts_saved_objects.py`, `pipeline/utils/lua_minify.py`,
`tests/test_command_node.py`, `tests/test_lua_minify.py`, `docs/command-node.md`.

**Verified:** `$env:PYTHONPATH="."; .venv\Scripts\python.exe -m pytest tests/test_command_node.py tests/test_lua_minify.py -q`
(99 passed). The new flow still needs in-game TTS validation. Export/import and
editing saved teams are future work. No commit, push, or PR yet; wait for the user
to validate before any GitHub release steps.

At the start of this work, issue #113 (base/stats) was still open and its branch
was not an ancestor of `origin/main`; this builder was implemented on `main`
without merging that branch.

---

## Cross-cutting reminders
- **RESUME (2026-12-10): acc first, then main.** Two permanent branches: everything lands on
  `acc` (links point at acc, shared objects named "(acc)") and is tested there; `main` only
  changes by promoting acc (workflow "Promote acc to main" / `python -m tools.promote --push`),
  which rewrites acc's links to main. The `acc/` folder, `--promote` and the release pins are gone.
  The first promotion is the big release (shared Move / Targeting nodes everywhere).
- **RESUME (2026-12-09): cards download what they stamp.**
  #125-#127: card boxes no longer embed `KTUI_MODELSCRIPT` / `MOVE_TOOL_CODE` / `SPRINT_TOOL_CODE`
  (~150 KB per card; a full table went over the Workshop upload limit, manager bag 85 -> 30 MB).
  Cards carry `KT_CARD_TOOLS_URL` (prod) and download `scripts/card-tools/{model,move,sprint}.lua`;
  an ACC spawner points the boxes it spawns at the ACC card tools. Cards cache downloads for the
  session: reload the table after an update.
- **RESUME (2026-12-05): two-step release (#110).**
  Step 2 now also carries xSpaghettyx's Move/Attack buttons (`KT_ACTION_BUTTONS`), select-first
  targeting and HUD-only feedback, and keeps the Command Node on the own tools
  (`COMMAND_NODE_SHARED_TOOLS = False`). Model scripts to share with Spaghetty are built into
  `dev/share-spaghetty/` (not committed).
  1. `release/self-updating-objects` -> `main`: self-updating extender / Command Node (Start,
     searchable picker) / spawner (first click), the KT Move / KT Targeting nodes published
     (self-updating on first use) and the move perf fixes, with `SHARED_TOOLS_PUBLISHED = False`:
     models keep their own Move/targeting code exactly as before.
  2. `feat/self-updating-shared-tools` (rebased on main): flips the flag. Deploy only after
     Spaghetty has added both nodes to the base table. Then card boxes (Load stats) switch too.
  Saved objects for the base table (all pointing at `main`): `output/_generic-tts-objects/{KT UI
  Extender, Kill Team Command Node, Kill Team Spawner, KT Move Node, KT Targeting Node}.json`.
  Next work: Spaghetty's model UI buttons (#103 Move button, #104 Attack: pick the target first,
  no self-target, no chat spam -> shared top-centre HUD), terrain tags (#105). Not yet shared:
  Sprint (MOUNTED keep their block).
- **RESUME (2026-11-30): `feat/ktui-extender-self-update` verified in TTS by the user** (self-updating
  extender + command node, no load freeze, models don't stick, Measure Movement on, counters as
  `KT_COUNTER_*` blocks survive re-stamps, KT_MODEL_FACING, tags without `_V1`). Next: more testing,
  then release prep. Before the PR/merge (explicit OK needed): rebuild the saved objects for main
  (`python -m tools.build_generic_objects`, `tools.build_ktui_extender`, `tools.build_command_node
  --overwrite`), run `generate_tts`, run tests. Release note: counters added by boxes from before
  this release are dropped on the next re-stamp; spawn a fresh box and add them again once.
  Mind the `feat/terrain-aware-movement-targeting` merge (move-tool.lua kt_front changes).
- **Never `JSON.decode` large data in TTS Lua.** MoonSharp's decoder is very slow on big
  strings: decoding the 200 KB `model-scripts.json` in the extender board froze/crashed TTS
  while opening the base table (2026-11-30). Publish large scripts as plain `.lua` text files
  (read `req.text` directly) and keep JSON to small manifests/metadata. Also don't do heavy
  work in `onLoad`; delay it (`Wait.time`) until the table has loaded.
- `reload()` reloads a custom model's mesh; until it has loaded the model has no proper
  collider and sinks into what it stands on. Lock it through the reload and place it again
  once `not obj.spawning and not obj.loading_custom` (extender board `extendModel`).
- Card counters (Goremongers' Goretank, Exodite counters) are their own tagged blocks,
  `KT_COUNTER_<SLUG>` (`tts_impl._counter_block`). They add their panel XML and image assets
  through the `KT_UI_PARTS` hook our composer patches into the extender base (`ktUiXml` /
  `ktUiAssets` around `setXml` / `setCustomAssets`), never by editing the base text. Every
  re-stamp (extender board, card Load stats, command node) uses `keepOtherBlocks`: code
  outside tagged blocks is dropped, tagged blocks the loader doesn't write itself are kept
  (`REPLACED_BLOCKS` = movement + older own names). Counters an older build wrote INTO the
  script are lost on a re-stamp; adding the counter again from the card cleans them up.
  Faction-rule choices (Chapter Tactics, Marks of Chaos, Chaos Cult mutations/torments) live
  in `script_state` abilities and survive any re-stamp.
- Force composed URLs for a test build by deleting `output/{team}/{team}-object-urls.json` first.
- `git`/`gh` write to stderr (PowerShell shows "NativeCommandError" but the command succeeds);
  push exit code 1 is usually just the >50 MB large-file warning.
- Never write absolute paths into any artifact; store workspace-relative POSIX paths or URLs.
