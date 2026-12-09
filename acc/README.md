# ACC test objects

TTS saved objects that point at a branch instead of `main`, for testing a release
before it ships. Prod objects live in `output/_generic-tts-objects/` and always
point at `main`; never copy these there.

Build them from the branch they test (push the branch first: the objects download
their logic from it):

```powershell
$env:PYTHONPATH="."; python -m tools.build_generic_objects --branch <branch>
```

That writes `acc/<branch with / as ->/` and also the scripts the objects download
into `output/` on that branch. Copy the folder to
`Documents\My Games\Tabletop Simulator\Saves\Saved Objects\ACC\` to use them.
Delete the folder once the branch is merged.

## `release-big-upgrade/` (branch `release/big-upgrade`)

The full new version, all thin self-updating objects:

| Object | Tests |
|---|---|
| KT UI Extender | Extend stamps the clean model base + Move/Attack buttons + the `KT_TOOLS` connector |
| Kill Team Command Node | Placed operatives get the same shared parts (`COMMAND_NODE_SHARED_TOOLS`) |
| Kill Team Spawner | Spawns the team boxes; their cards download the branch's card tools (shared parts, `CARD_SHARED_TOOLS`) |
| KT Move Node / KT Targeting Node | Move / Dash / Charge, Sprint / Turn / Leap and targeting lines for all of the above |

Put exactly one Move node and one Targeting node on the table. Use the spawner
for card boxes (the card box manager's Update Manager reads `main`). Cards keep
downloaded scripts for the session: reload the table after pushing an update.
