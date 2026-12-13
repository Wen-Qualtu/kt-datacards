# Design

## Context

- Nodes: `shared-node-updater.lua` is appended after the Move / Targeting node logic. Today: one quiet check 15 s after load or on first use (`sharedCheckOnFirstUse`, called from `sharedStartMove` and the targeting start), install deferred while `sharedToolsBusy()`, Check for update item.
- Command Node (`command-node.lua`) and Spawner (`team-spawner-clean-script.lua`): `updateNode` / the spawner's equivalent run only when `started == false`; on a new version they write `script_state = onSave()` with `resume = color` and reload; `onLoad` resumes for that player (60 s window).
- Extender board (`ktui-extender-board.lua`): `updateBoard()` on load (LOAD_DELAY) and Refresh; Extend (`ExtendUI`) only refreshes the model-script manifest (`MANIFEST_MAX_AGE` 300 s), never the board logic, and has no resume.
- TTS: `Wait.time` timers stop on reload/destroy; `reload()` doesn't call `onSave` (write `script_state` first); WebRequest has no timeout of its own.

## Goals / Non-Goals

**Goals:** recurring, failure-tolerant checks for the nodes with zero per-use cost; check-on-every-use with wait + automatic continue for the three click tools.

**Non-Goals:** changing the manifest format or URLs; updating models / cards (they follow the Extender / card tools); background checks for the click tools.

## Decisions

1. **Node schedule in the updater only.** Replace the first-use logic with one timer chain: `schedule(delay)` -> check -> on success `schedule(15 min)`, on failure `schedule(backoff)` with backoff 30 s doubling to a 15 min cap; a successful check resets it. Remove the `sharedCheckOnFirstUse` calls from the node logic (and keep a no-op function for one release so an old node calling it doesn't error). Constants at the top (`FIRST_CHECK = 5`, `RECHECK = 900`, `RETRY_MIN = 30`, `RETRY_MAX = 900`).
2. **"Failure" = anything that isn't a valid manifest** (request error, non-2xx, bad JSON, missing role entry, invalid script download). "Up to date" and "installed" are successes.
3. **Shared click-tool pattern** (`checkThen(playerColor, action, continue)`): request the manifest with a 5 s guard timer (`Wait.time`); the first of {response, timeout} wins (a flag ignores the other). Same version / failure / timeout -> `continue()`. New version -> download, validate marker, write the resume state `{resume = color, action = <name>, at = os.time()}` to `script_state`, `setLuaScript`, `reload()`. `onLoad` reads the resume state (within 60 s) and calls the action again for that player, with the check skipped for that one call (avoids a loop if the manifest still lists another version).
4. **Extender:** remove the on-load `updateBoard()`; keep the model-script prefetch on load (no board swap, a small delayed request). `ExtendUI` goes through `checkThen`; Extend after reload re-detects the models on the board (they don't need to be remembered).
5. **Command Node / Spawner:** drop the `started` gate so every Start / Spawn Team checks; keep their existing resume, extended with the action name.
6. **HUD feedback:** click tools use the HUD (the same `kt-hud.lua` helper, or the existing panel text for the Command Node "Checking for updates..."). Scheduled node checks are silent.

## Risks / Trade-offs

- [A release with a broken manifest makes every click wait] -> 5 s cap, then the installed version runs.
- [Reload loops] -> resume skips the check once; a validated marker is required before install.
- [Old saved objects (e.g. the ACC copies) still run the old update code] -> they update once the old way (first click / on load) and then follow the new rules; replace the ACC saved objects after this ships.
- [15 min recheck on many tables] -> one 82-byte request per node per 15 min; negligible.

## Migration Plan

- `python -m tools.build_generic_objects`; test on acc with fresh "(acc)" saved objects; promote. Rollback = revert before promotion.

## Open Questions

- Exact wording of the HUD lines; doesn't change the behaviour.
