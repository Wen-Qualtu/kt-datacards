# Tasks

## 1. Classification

- [ ] 1.1 `shared-move-node.lua` + `move-tool.lua`: add the tag precedence to `isPathTerrain` and the board / floor checks (`KT_GameBoard` = board + floor, `KT_Terrain` overrides the Board-size heuristic, always-ignored tags first); verify Lua tests with fake objects: small tagged mat ignored, 13" Board-type `KT_Terrain` ruin is terrain, untagged objects unchanged
- [ ] 1.2 `ktui-target-cone.lua`: same precedence in `ignoreReason` and the floor check; no-cover names, openings and `terrainKind` untouched; verify Lua tests: tagged mat gives no cover, tagged "Light barricade" gives light cover, untagged results unchanged

## 2. Edge trace area

- [ ] 2.1 `Levels` (both move scripts): trace inside the `KT_GameBoard` under the model when there is one, else `AREA_IN`; add board GUID + bounds to the signature; verify a Lua test that terrain off the board is not traced and moving the board changes the signature

## 3. Docs, build and TTS check

- [ ] 3.1 Update the movement / targeting notes in `.github/copilot-instructions.md` with the tag rules; verify the text matches the spec
- [ ] 3.2 `$env:PYTHONPATH="."; .venv\Scripts\python.exe -m pytest tests/test_shared_tools.py -q` passes
- [ ] 3.3 Rebuild: `python -m tools.build_generic_objects`; verify `git diff --stat` touches no team boxes
- [ ] 3.4 TTS on acc, base table with the autotagger: load a map, Reposition / Dash across the board and into terrain, check targeting cover; then remove the tags (or use a table without the tagger) and check the same moves give the same results as on main

## Workflow follow-up

- PR into acc; owner tests; promote acc to main.
