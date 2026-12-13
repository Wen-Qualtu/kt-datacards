# Tasks

## 1. Shared terrain helpers on the Move node

- [x] 1.1 Move the terrain primitives (`lineTerrain`, `isWall`, the terrain-top probe, the floor / surface probe, ...) out of the Move session into a node-level `newTerrain` factory passed to both sessions (`bridge.terrain`), without changing behaviour; verify `$env:PYTHONPATH="."; .venv\Scripts\python.exe -m pytest tests\test_command_node.py tests\test_shared_tools.py -q` passes unchanged
- [x] 1.2 Expose `bridge.terrain` to `ktNewSprintSession` in `compose_sprint_session` (`pipeline/utils/shared_tools.py`); verify a composition test asserts the Sprint session receives it and the anchors still fail loudly on drift

## 2. Sprint legs over terrain

- [x] 2.1 Charge +1" per terrain part < 2" tall crossed by a Sprint leg, counted once per part, shown in the readout ("+1" Accessible"); verify a Lua test with a stubbed 1" barricade gives 5" for a 4" leg and two parts give +2"
- [x] 2.2 Refuse legs that cross a part ≥ 2" tall or Wall terrain (red corridor, reason in orange, no commit); verify Lua tests for a 3" wall and a Close Quarters wall
- [x] 2.3 Refuse climbing and ending on Vantage > 2" above the killzone floor; verify Lua tests for a 3" platform (refused) and a 1.5" one (allowed)
- [x] 2.4 Let legs pass through operatives; refuse an end position overlapping a base; verify Lua tests for both
- [x] 2.5 Note "remove <name> from the battle (Sprint)" when crossing equipment terrain; verify a Lua test with a "Portable barricade"

## 3. Pivots, Turn and Leap

- [x] 3.1 Sample the base outline along each pivot (Sprint pivot and Turn): Walls and parts ≥ 2" refuse, operatives and lower parts pass, the end pose must be placeable; verify Lua tests for a barricade sweep (allowed), a wall sweep (refused) and an end inside terrain (refused)
- [x] 3.2 Leap: refuse a location measured through a feature > 2" tall or on Vantage > 2"; verify Lua tests for both and for a legal 1" Leap onto low terrain

## 4. FREE mode and documentation

- [x] 4.1 Key 5 toggles AUTO / FREE for the current action, readout shows [FREE], every action starts in AUTO; verify a Lua test that FREE ignores a 3" wall
- [x] 4.2 Update the "Movement tools" notes in `.github/copilot-instructions.md` and the Sprint header comment in `sprint-movement-tool.lua` (keys, costs, refusals); verify the text matches the specs

## 5. Build and TTS check

- [x] 5.1 Rebuild the Move node (`python -m tools.build_generic_objects`) and the Exodite box (the rules block on its MOUNTED cards); verify no other team's box changes
- [ ] 5.2 TTS on the acc table with the "(acc)" KT Move Node and an Exodite box: Sprint over a barricade (+1"), into a ruin wall (refused), onto a 3" platform (refused), pivot over a barricade (allowed), Leap behind a tall wall (refused), key 5 FREE; verify each readout matches the specs

## Workflow follow-up

- PR into acc; the owner tests in TTS, then promotes acc to main (draft PR).
- Close GitHub #163 with a link to this change; archive the change after the promotion.
