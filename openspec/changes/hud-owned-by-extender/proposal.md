# Proposal

## Why

The top-centre HUD (`kt-hud.lua`) is a library copied into every object that shows a message: the KT Move node, the KT Targeting node (twice), the cone, and every stamped operative (`KT_ACTION_BUTTONS`). Every copy can **create or update** the HUD panels. It does that by reading the table's whole Global UI and writing it all back (`getXml` -> `setXml`). Whichever object gets there first does the rebuild, with whatever code version it carries. Two things go wrong:

- **Broken rebuilds.** A rebuild breaks the table's Global UI when another script's rich text survives it (#173: `<font=...>` / `<Mark=...>` from the base table's datacard overlay).
- **Old models fight newer panels.** Models stamped long ago keep their old copy. An old copy that doesn't find its own panel version puts its old panel back; the current private panel only lists `kttip_hud_v4 kttip_hud_v3`, so v1 / v2 copies still do this today.

Owner's direction (2026-12-13): one object manages the HUD, which is creating and updating the panels. That object is the UI Extender board, which is always on the base table and is already the central point. Every other object only posts messages. There is no fallback: a table without our extender has no HUD, because the tools only work together with that table.

## What Changes

- **UI Extender board owns the HUD panels.** It creates and updates the shared (`ktmove_hud`) and private (`kttip_hud`) panels from its installed logic within the first seconds after load, with no download needed. It is the only object that calls `Global.UI.setXml` for the HUD. The rich-text stripping from #173 moves with it.
- **Every older version listed on the panel.** The panel class lists every version ever used (`ktmove_hud_v3`-`v5`, `kttip_hud_v1`-`v4`, plus the current one). Old stamped copies then always find "their" version and never rebuild or replace the panel.
- **BREAKING (internal): other objects only post.** `kt-hud.lua` as composed into the nodes, cone, models and card tools keeps only the posting part: `ktHud`, `ktHudHide`, `ktHudFormat`, `ktHudLines`, `ktHudWrite` and the old names `ktHudNotice` / `ktHudClear`. These only write rows with `setValue` / `setAttribute`. The panel code is removed from them: `ktHudEnsurePanel`, `ktHudPanel`, `ktCut`, `ktHudStripRich`, and any `setXml` / `getXml`. `ktHudEnsureShared` stays as a harmless no-op, because the move / sprint tools still call it.
- **Row ids are a fixed contract.** Rows are `ktmove_txt_<Colour>_<n>` and `kttip_txt_<Colour>_<n>`. A post to a row that doesn't exist (no extender, or a very old copy's single-row ids) fails silently.

## Capabilities

### New Capabilities
- `tts-hud`: the top-centre player HUD in TTS. Covers which object creates and versions its panels, how other objects post to it, and how stamped copies of older versions behave.

### Modified Capabilities

## Impact

- **Lua:**
  - `config/defaults/tts-script/kt-hud.lua` is split into a posting part (stays in every consumer) and a panel part (extender only, e.g. `kt-hud-panel.lua`).
  - `ktui-extender-board.lua` creates the panels on load.
  - `move-tool.lua`, `sprint-movement-tool.lua` and `shared-move-node.lua` keep their `ensureHud` calls, which become no-ops.
- **Python:**
  - `pipeline/utils/ktui_model_script.py`: `compose_extender_board_logic` adds the panel part.
  - `pipeline/utils/shared_tools.py` (node logic) and the model / cone composition keep only the posting part.
- **Tests:** `tests/test_shared_tools.py`, where `test_hud_keeps_rich_text_out_of_the_global_ui` moves to the extender.
- **Rebuild:** `python -m tools.build_generic_objects` only; no card boxes. Card tools (`scripts/card-tools/model.lua`) pick up the posting-only HUD from the same build.
- **Interacts with `self-update-schedule`:** that change removes the extender's on-load board update. The panel setup must therefore run from the installed board logic on load and must not depend on the update check.
- **#173** (merged into acc as the stopgap): its stripping fix moves into the extender's panel code.
