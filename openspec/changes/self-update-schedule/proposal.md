# Proposal

## Why

The self-updating TTS tools reach every table, but the update checks are too thin:
- The KT Move / KT Targeting nodes check **once** per table load (15 s after load, or on first use). If that single check fails, the table runs old logic until it is reloaded.
- The Command Node and Kill Team Spawner check only on the **first** click after a load, so a session that stays open misses later releases. The UI Extender board updates itself on load, and an **Extend** click doesn't check the board logic at all.
- After an update the player sometimes has to click again (seen with older saved copies of these objects).

Owner's direction (2026-12-12): nodes check on a schedule, never per use; the use-triggered tools check on every use, wait for the check and then carry on with the action the player clicked.

## What Changes

- **KT Move / KT Targeting nodes:** first check **5 s** after load; a failed check retries with an **exponential back-off** (30 s, 1 min, 2 min, 4 min, ... capped at 15 min); after a successful check, check again every **15 min**. The per-use (first-use) check is **removed**. A newer version is still installed only when no move / targeting is running.
- **UI Extender board, Command Node, Kill Team Spawner:** every click of the main action (**Extend KT UI**, **Start**, **Spawn Team**) checks the manifest first and **waits** for it (max 5 s, then carries on with the installed version). When there is a newer version: download, install, reload, then **run the same action for the same player automatically**; the player never clicks twice. No check on load (the Extender's on-load board swap goes; prefetching the model scripts may stay).
- **Check for update** context items stay on all of them as the manual check.
- Feedback ("Updating...", "Updated to X") goes to the HUD for the clicking player, never the chat.

## Capabilities

### New Capabilities
- `tool-self-update`: when and how the published TTS tools (KT Move / Targeting nodes, UI Extender board, Command Node, Kill Team Spawner) check for and install new versions.

### Modified Capabilities

## Impact

- `config/defaults/tts-script/shared-node-updater.lua` (nodes), `ktui-extender-board.lua`, `command-node.lua`, `team-spawner-clean-script.lua`.
- The manifest contract (`docs/ktui-extender.md`, `docs/command-node.md`) is unchanged: same URLs and fields.
- Tests: `tests/test_shared_tools.py`, `tests/test_command_node.py`, `tests/command-node-test.lua`.
- Rebuild: `python -m tools.build_generic_objects` only. Saved objects on tables pick the new logic up by their current update path (one last time the old way).
