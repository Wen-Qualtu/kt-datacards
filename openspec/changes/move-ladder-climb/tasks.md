# Tasks

## 1. Ladder detection

- [x] 1.1 Add `isLadder(obj)` (name / first description line starts with "ladder") and drop ladders from the path pieces in `lineTerrain` (no climb, drop or cost) in `shared-move-node.lua`; verify a Lua test in `tests/test_shared_tools.py` where a leg through a "Ladder" costs only its distance
- [x] 1.2 At action start, find each nearby ladder's feature(s): ladder bounds within 1" of the feature's bounds, keeping path terrain that is not a ladder / equipment and is >= 2" above the ladder's foot; verify Lua tests for a ladder touching a ruin, one standing 0.5" off it (both found) and a barricade within 1" (never a feature)

## 2. Ladder climb cost

- [x] 2.1 In `legTerrain`, keep the pieces and climb-from height per chained obstacle; for a climb onto a ladder feature where the base outline at the climb point is within 1" of the ladder (the straight leg passes through its 1" zone), charge 1" for that part + normal climbs for other features in the chain, only when cheaper; readout `+1" climb (ladder)`; verify Lua tests: 4" ruin by its ladder = 1", 1.5" climb = 1", one long drag past the ladder onto the top = 1", climb more than 1" beside the ladder = normal, two legs (to the foot, then up) = 1" on the second, barricade beside a ladder = normal, barricade -> ruin chain = normal barricade part + 1", climb + 3" drop = 1" + normal drop
- [x] 2.2 Once per action: `terrain.ladderUsed` on committed legs blocks later ladder climbs in the same action (preview and commit), undo frees it, a new action resets it; verify Lua tests for two ladders in one Move and a ladder on a later leg
- [x] 2.3 Dash still refuses the climb; FREE mode ignores ladders; verify Lua tests for both

## 3. Ending on a ladder

- [x] 3.1 Warn "can't finish on a ladder" (orange) when the end footprint overlaps a ladder's bounds; verify a Lua test

## 4. Own Move tool parity and docs

- [x] 4.1 Mirror 1.1-3.1 in `move-tool.lua`; verify the same cases in the move harness in `tests/test_command_node.py`, and run `$env:PYTHONPATH="."; .venv\Scripts\python.exe -m pytest tests\test_shared_tools.py tests\test_command_node.py tests\test_lua_minify.py -q`
- [x] 4.2 Update the terrain header comments of both scripts and the "Movement tools" notes in `.github/copilot-instructions.md` (ladder rule, once per action, equipment exclusion, end warning); verify the text matches the spec

## 5. Build and TTS check

- [x] 5.1 Rebuild the shared objects only: `python -m tools.build_generic_objects`; verify `git diff --name-only` shows no team box / `output/<team>/` changes
- [ ] 5.2 TTS on the acc table with the "(acc)" KT Move Node and a table with a ladder against a ruin: climb the ruin by the ladder in two legs (readout `+1" climb (ladder)`) and in one drag passing within 1" of the ladder (same readout), a drag climbing 2" beside the ladder (normal climb), climb a barricade next to the ladder (normal climb), two ladder climbs in one Move (second normal), move through the ladder (no cost), end on it (orange warning), Dash up it (refused), key 3 FREE (distance only); verify each matches the spec

## Workflow follow-up

- PR into acc; the owner tests in TTS, then promotes acc to main (draft PR). Archive the change after the promotion.
