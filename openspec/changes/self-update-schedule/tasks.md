# Tasks

## 1. Node schedule (KT Move / KT Targeting)

- [ ] 1.1 Replace the first-use check in `shared-node-updater.lua` with the timer chain (5 s first check, 30 s doubling back-off to 15 min on failure, 15 min recheck after success, install only when idle); keep `sharedCheckOnFirstUse` as a no-op; verify Lua tests (fengari) with a fake `Wait.time` / `WebRequest`: success -> next at 900 s, failures -> 30/60/120/240/480/900/900, success resets
- [ ] 1.2 Remove the per-use calls from the Move / Targeting node logic; verify a test that starting a move makes no manifest request

## 2. Click tools: check on every use, wait, continue

- [ ] 2.1 Command Node: every Start checks (drop the `started` gate), 5 s guard, resume runs Start for the same player and skips the check once; verify `tests/command-node-test.lua` cases for second Start, timeout and update-then-resume
- [ ] 2.2 Spawner: same for Spawn Team; verify Lua tests for update-then-resume and timeout
- [ ] 2.3 Extender board: no board update on load (keep model-script prefetch), Extend KT UI checks first, update -> reload -> Extend for the same player; verify Lua tests for the resume and that load makes no board swap
- [ ] 2.4 HUD feedback for "Checking / Updated to X" on the clicking player; scheduled node checks silent; verify tests assert no `printToAll` / `broadcastToAll` on these paths

## 3. Docs, build and TTS check

- [ ] 3.1 Update `docs/ktui-extender.md`, `docs/command-node.md` and the "Shared Move / Targeting nodes" / extender notes in `.github/copilot-instructions.md` with the new schedule; verify the text matches the specs
- [ ] 3.2 Rebuild: `python -m tools.build_generic_objects`; verify `git diff --stat` touches no team boxes
- [ ] 3.3 TTS on acc with fresh "(acc)" saved objects: open a table (node checks after ~5 s), bump a test version on acc and see the node pick it up within 15 min; click Start / Spawn Team / Extend after publishing a new version: each updates and continues without a second click

## Workflow follow-up

- PR into acc; owner tests; replace the ACC saved objects; promote acc to main.
