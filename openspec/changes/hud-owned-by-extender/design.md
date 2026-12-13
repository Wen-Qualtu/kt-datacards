# Design

## Context

- `kt-hud.lua` holds two kinds of code:
  - **Posting** (writes rows): `ktHud`, `ktHudHide`, `ktHudFormat`, `ktHudLines`, `ktHudWrite`, and the old names `ktHudNotice` / `ktHudClear`.
  - **Panel management:** `ktHudPanel`, `ktCut`, `ktHudStripRich`, `ktHudEnsurePanel`, `ktHudEnsureShared` and `ktTipEnsure`. This part does `Global.UI.getXml()` -> strip -> `setXml(...)`.
- The whole file is composed into:
  - the Move node and the Targeting node (`shared_tools.node_logic`, twice for targeting: once for the node, once in `SHARED_TARGET_CONE_CODE`);
  - the per-model cone (`ktui_model_script.py:127`);
  - the `KT_ACTION_BUTTONS` model block (`ktui_model_script.py:171`), which the extender, card tools and Command Node stamp.
- `ktHud` calls the ensure function the first time each script posts, then re-sends the text 5 frames later, because a new panel's XML loads late.
- Every copy that has ever been released decides whether to rebuild with `getXml():find(<own version>)`:
  - shared panel: `ktmove_hud_v3`-`v5`;
  - private panel: `kttip_hud_v1`-`v4`.

  The current panel class lists only `ktmove_hud_v5 ktmove_hud_v4 ktmove_hud_v3` and `kttip_hud_v4 kttip_hud_v3`.
- The extender board logic is published as `scripts/ktui-extender/board.lua` (`compose_extender_board_logic`). Today the board swaps in a newer version on load (`LOAD_DELAY` 5 s); `self-update-schedule` proposes moving that to the Extend click.
- `move-tool.lua`, `sprint-movement-tool.lua` and `shared-move-node.lua` call `ktHudEnsureShared()` in their `ensureHud`. In `move-tool.lua`, a false result skips its re-apply wait.

## Goals / Non-Goals

**Goals:** one HUD manager (the board) that uses only its installed logic; posters that can't touch the Global UI XML; old stamped copies that never rebuild a panel the board made.

**Non-Goals:**
- the HUD layout or content;
- a fallback HUD on tables without our board;
- changing scripts already stamped on models (they keep their code until re-stamped);
- putting the panels in the base table's own Global XML (a later option; it would remove the rebuild entirely).

## Decisions

1. **Split the file into `kt-hud.lua` (posting) and `kt-hud-panel.lua` (panel management).**
   - The panel file holds the panel XML, `ktCut`, the rich-text strip (#173's generic `<name=...>` version) and the ensure function.
   - Only `compose_extender_board_logic` adds `kt-hud-panel.lua`, through `read_lua`.
   - Everything else keeps composing `kt-hud.lua` unchanged.
   - *Alternative:* one file with a flag. Rejected: the panel code would still ship to every model, and a forgotten flag would bring back many managers.
2. **The posting part never reads or writes the Global XML.**
   - `ktHudEnsureShared` stays as `function() return false end`, because older tool code and the nodes call it. With false, `move-tool.lua` skips its re-apply.
   - `ktHud` drops `ktHudReady`, the `created` path and its 5-frame re-send.
   - Row writes stay inside `pcall`. A missing row is then silently ignored, which is the spec's "no extender" case.
3. **Owner token + full version list.**
   - The board's panels carry the class `kthud_owner_<n> <current> <all earlier versions>`:
     - shared: `kthud_owner_1 ktmove_hud_v5 ktmove_hud_v4 ktmove_hud_v3`;
     - private: `kthud_owner_1 kttip_hud_v4 kttip_hud_v3 kttip_hud_v2 kttip_hud_v1`.
   - The board looks only for its owner token. An old copy looks for its own version, which is always listed, so it never rebuilds.
   - When the board's panels change, the owner token is bumped (`kthud_owner_2`) and the previous tokens stay listed.
   - The historic versions are one Lua table in `kt-hud-panel.lua`, frozen by a test.
   - *Alternative:* bump `ktmove_hud_v6`. Not needed, since the layout and row ids don't change.
4. **When the board runs it.**
   - In `onLoad`, separate from the update check: wait until `Global.UI.loading` is false (polling with `Wait.condition`, at most about 4 s), then ensure both panels.
   - After `setXml`, check 10 frames later that the owner token is present, and retry once if not. That covers the base table's own Global script setting its XML at the same moment.
   - The Extend KT UI click also runs the ensure, which costs one plain `find` when the panels are current. That repairs a panel some other script removed.
   - Never `setXml` while `Global.UI.loading` is true: an empty `getXml` would wipe the base table's UI.
5. **Rebuild safety stays in one place.** It keeps the current approach: a plain `string.find` scan (no patterns over the whole XML), remove any `<name=...>` / `</name>` rich-text tag and the `<color>` / `<b>` / `<i>` / `<size>` / `<material>` tags, cut every earlier HUD panel and its `ktHudLine` Defaults, then append the new ones.
6. **Line count contract.** `KT_HUD_LINES` (12) lives in both files. A test asserts that they're equal and that the panel has rows `_1`..`_12` for all 10 colours.

## Risks / Trade-offs

- **[Nodes update before the board]** New posting-only nodes on a table whose board is still old: the old board creates no panels, but every node and model already on the table carries an older full `kt-hud.lua` copy that still creates them. Only a table where *everything* is new and the board is old has no HUD. -> Release this before `self-update-schedule`, so the board still updates itself on load. If the order flips, the board's first Extend click installs it.
- **[Our board isn't on the table]** No HUD, by decision. -> Documented: the tools need the base table with our board.
- **[Old copies on a table without our board create their own panel]** Unchanged from today and out of scope.
- **[The base table rewrites the Global XML after us]** Our panel would be gone until the next Extend click or reload. -> The retry in decision 4; Extend also repairs.
- **[Very old copies use single-row ids (`ktmove_txt_<Colour>`)]** Their messages don't show. -> Accepted: re-stamping (Load stats / Extend) fixes it. It also stops their rich text from entering the Global UI.

## Migration Plan

1. Implement on a feature branch from acc.
2. Run `python -m tools.build_generic_objects` (board, nodes, card tools, model parts; no card boxes).
3. Test on acc with fresh "(acc)" saved objects:
   - fresh table;
   - table with the base overlay's rich text;
   - an old stamped model;
   - the board missing.
4. Promote.

Rollback = revert before promotion. After promotion, reverting brings back the old full `kt-hud.lua` in the nodes and models, which simply resume managing the panel. The panels are compatible both ways, because the class lists every version.

## Open Questions

- Should the board also re-check the panels periodically (e.g. every 60 s) against other scripts removing them? It isn't needed for the specs; decide after testing on the base table.
