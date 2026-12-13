# Tasks

## 1. Split the HUD code

- [ ] 1.1 Move the panel management (`ktHudPanel`, `ktCut`, `ktHudStripRich` with #173's generic `<name=...>` stripping, `ktHudEnsurePanel`, the shared / tip ensure) out of `config/defaults/tts-script/kt-hud.lua` into a new `kt-hud-panel.lua`. Add the frozen historic version lists (`ktmove_hud_v3`-`v5`, `kttip_hud_v1`-`v4`) and the owner token `kthud_owner_1`. Verify that `kt-hud-panel.lua` is the only file under `config/defaults/tts-script` that contains `Global.UI.setXml` / `getXml` (grep test in `tests/test_shared_tools.py`).
- [ ] 1.2 Make `kt-hud.lua` posting-only:
  - remove `ktHudReady` / `created` and the 5-frame re-send;
  - `ktHudEnsureShared` returns false;
  - row writes stay in `pcall`.

  Verify by rewriting `test_hud_keeps_rich_text_out_of_the_global_ui` as a posting test: rows get the right text and colours, a fake `setXml` / `getXml` is never called, and posting with no panel raises no error.
- [ ] 1.3 Add a test that `KT_HUD_LINES` is equal in both files and that the panel XML has rows `_1`..`_12` for all 10 colours in both panels. Verify it with pytest.

## 2. Board owns the panels

- [ ] 2.1 `compose_extender_board_logic` (`pipeline/utils/ktui_model_script.py`) appends `read_lua(kt-hud-panel.lua)`; no other composer includes it. Verify a test that `board.lua` contains the owner token and that the node logic, model parts, cone code, card tools and Command Node loader don't.
- [ ] 2.2 In `ktui-extender-board.lua` `onLoad`, separate from `updateBoard`:
  - wait until `Global.UI.loading` is false (at most about 4 s);
  - ensure both panels, never `setXml` while loading;
  - 10 frames later, re-check the owner token and retry once.

  Extend KT UI also runs the ensure. Verify with Lua tests using fake `Global.UI` / `Wait`:
  - a fresh table gets both panels;
  - current panels -> no `setXml`;
  - `loading` true -> no `setXml` until false;
  - a lost panel is retried once.
- [ ] 2.3 Test the board rebuild on table XML with `<font=Bold>`, `<Mark=...>`, `<color=...>`, an old `ktmove_hud_v3` panel and an old `kttip_hud_v1` panel: the other panels keep their elements and text, there is one panel of each kind, and the class lists the owner token plus every historic version.
- [ ] 2.4 Old copies don't rebuild. Take `kt-hud.lua` at its released commits as fixtures, at least the first (`b5e3362f6`, shared v3), the private v1 (`c128e1582`) and the current acc version. Run each against the board's panel XML and check that none calls `setXml`. Verify with pytest.

## 3. Docs and build

- [ ] 3.1 Update `docs/ktui-extender.md` ("Feedback goes to the HUD"): the board creates and versions the panels; the others only post; no board = no HUD; the row id contract; and the rule that new versions append to the historic list. Also update the HUD paragraph in `.github/copilot-instructions.md`. Verify by reading both against `specs/tts-hud/spec.md`.
- [ ] 3.2 Run `python -m tools.build_generic_objects` on the feature branch, with no card boxes changed. Verify `git diff --name-only`: only `output/_generic-tts-objects/` files, with `ktHudStripRich` only in `scripts/ktui-extender/board.lua` and the saved board.
- [ ] 3.3 Run the full relevant suite (`$env:PYTHONPATH="."; .venv\Scripts\python.exe -m pytest tests -q`) and `openspec validate hud-owned-by-extender --strict`. Verify both pass.

## 4. TTS check on acc

- [ ] 4.1 With fresh "(acc)" board and nodes on the base table, check that:
  - the HUD appears within 5 s;
  - Move, Charge and Targeting messages show;
  - the datacard overlay keeps working after a reload;
  - a model stamped before this release (old `kt-hud.lua`) posts without replacing the panel (TTS CLI: `Global.UI.getXml()` contains `kthud_owner_1` before and after);
  - a table without our board has no HUD and no errors.

## Workflow follow-up

- Land this before `self-update-schedule`, because that change removes the board's on-load update.
- #173 (merged into acc on 2026-12-13) is the stopgap; this change moves its stripping into `kt-hud-panel.lua`.
- Promote to main only after the owner's check; archive the change afterwards.
