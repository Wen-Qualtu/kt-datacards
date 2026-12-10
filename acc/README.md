# ACC: test copies of the shared tools

Every live table downloads the shared tools (UI Extender board, Command Node + its
loader, Team Spawner, KT Move / Targeting nodes, the scripts the cards stamp) from
**prod**: `output/_generic-tts-objects/` on `main`. Prod holds the last release and
is written by one command only, at the big release (see below). No pipeline step,
merge or tool PR changes it.

New tool work is tested from **ACC**, on the active branch (`release/big-upgrade`):

| Path | What |
|---|---|
| `acc/_generic-tts-objects/` | The new scripts, loader, icons and meshes (same layout as prod) |
| `acc/objects/` | `(acc)` saved objects that read `acc/_generic-tts-objects/` on that branch |

The objects carry the branch in their URLs; their own logic, the Command Node's
loader, the nodes' icons/meshes and the card tools all come from
`acc/_generic-tts-objects/`. Team data (team list, card boxes) is read from the
branch's `output/`, which `main` is merged into regularly.

## Build

```powershell
$env:PYTHONPATH="."; python -m tools.build_generic_objects --branch release/big-upgrade
```

Commit `acc/` and push the branch, then copy `acc/objects/` to
`Documents\My Games\Tabletop Simulator\Saves\Saved Objects\ACC\`. Without
`--branch` it uses the active git branch (refuses `main`). Rebuild after changing
a tool script; the objects update themselves from the branch on load / first use.

Single test objects (`build_command_node --branch X`, `build_ktui_extender --branch X`,
`build_test_node`) also write to `acc/objects/`.

## Use

- **UI Extender (acc)**: Extend KT UI stamps the new model parts.
- **Kill Team Command Node (acc)**: places operatives with the new tools; its loader is the ACC one.
- **Kill Team Spawner (acc)**: spawns team boxes from the branch; their cards download the ACC card tools
  (the spawner rewrites the boxes' prod card-tools URL).
- **KT Move Node (acc) / KT Targeting Node (acc)**: exactly one of each on the table.

Cards keep downloaded scripts for the session: reload the table after pushing an update.

## Releasing (the big release)

On `main`, after merging the release branch:

```powershell
$env:PYTHONPATH="."; python -m tools.build_generic_objects --promote
```

This builds prod (`output/_generic-tts-objects/` + its saved objects, pointing at
`main`) from the same sources, so every table updates itself to the new version.
Then `acc/` can be emptied for the next round.
