# Terrain rework (dev)

Goal: rebuild every distinct terrain piece of the KT24 base table
(Steam Workshop 3573927734) as a TTS 2.0 multipart object (separate door,
vantage floor, rampart, wall parts ...), with consistent wording and
machine-readable tags. The table owner can then replace every piece once.

## Extract

```
$env:PYTHONPATH="."; .venv\Scripts\python.exe -m tools.extract_terrain [mod.json] [--no-download]
```

Reads the base table from the TTS Workshop cache (or `dev/3573927734.json`),
walks the killzone, multiplayer and equipment bags, and groups every
`Custom_Model` by mesh CONTENT (sha1), so each piece appears once however many
maps/copies use it. Assets come from the TTS model/image cache; missing ones
are downloaded.

| Output | Tracked | Contents |
|---|---|---|
| `index.md` | yes | One row per piece, grouped by kind (terrain, equipment, board, objective, barrier) |
| `catalog.json` | yes | Everything below for all pieces |
| `pieces/<id>-<killzone>-<name>/` | no (gitignored, ~365 MB, reproducible) | `mesh.obj`, `collider*.obj`, `diffuse*`, `normal*`, `piece.json` |

`piece.json` per piece: copies, killzones/maps, every name / description /
GM-notes / tag variant with counts, scales, script hashes, attached-to
parents (doors are already attached children of their wall), URLs, OBJ stats
(bounds and `o`/`g` part groups), and a `proposed` block to edit.

Ids follow the sort order (killzone, then copy count), so they can shift when
the table changes; use `mesh_sha1` as the stable key.

## Tag convention (proposal)

* TTS tag: only `KTUITerrain` (the table owner prefers not to add more tags).
* Rules tags go in **GM Notes** (not player facing, needn't be pretty), one
  line: `kt: heavy, vantage, accessible`. Scripts read it with plain
  `string.find(..., true)`.
* Description is player facing: rewrite it consistently per piece.
* With multipart objects each PART carries its own name / GM notes, e.g. a
  stronghold: `wall` (heavy), `door` (accessible), `floor` (vantage),
  `rampart` (light).

The `proposed.gm_notes` values are keyword guesses from the current names and
descriptions: review them, they are a starting point only.

## Open question to test first

TTS 2.0 multipart objects are one compound object. Before splitting pieces,
check in the 2.0 beta whether `Physics.cast` can tell which part was hit
(child object / collider name). If not, parts must stay separate objects (or
be joined) for targeting/movement to identify them.

Test save:

```
$env:PYTHONPATH="."; .venv\Scripts\python.exe -m tools.build_terrain_split_test
```

Splits the pieces below into one OBJ per part (`dev/terrain/split/`, local
`file:///` URLs, so this PC only) and installs
`Saved Objects/Deployment/KT Terrain Split Test.json`: each piece as a
compound (parts attached to a root, left) and as separate objects (right),
all tagged `KTUITerrain` with per-part names and `kt:` GM notes, plus a
**Probe** token (`tools/terrain_split_probe.lua`). The probe prints, per
object, the attachments, child GameObjects, colliders, which API members exist
and every field of the ray hits (down grid + side rays) to chat, the log and
Notes. Also try Edit Object on the compound and re-probe.

### Results (2.0 public beta, 2026-12-03)

Run live through the beta's `tts` CLI (`%USERPROFILE%\.tts\tts.exe --json lua run --file ...`),
report in `probe-report.txt`:

* A ray hit on a COMPOUND object only returns the root (`hit_object`); the hit
  table has no part / collider field, and the API docs list nothing new.
* The parts are still there for scripts: `root.getAttachments()` returns each
  part's name, GM notes and tags, and every part keeps its own collider
  (`root.getComponentsInChildren("Collider")`, root first, then the
  attachments in order).
* **Which part was hit CAN be found**: switch one part's collider off
  (`c.set("enabled", false)`), re-cast the same ray; if the hit on the root
  disappears or moves, that part was hit. `tools/terrain_part_toggle_test.lua`
  checks this against the separate copy: 222 / 222 rays resolved to the right
  part (tower + bunker). Costs up to one extra cast per part, only for hits on
  compound terrain.
* Toggling is safe for models standing on the piece: off and back on happens
  inside one script call, before the next physics step. Tested live: a pawn
  resting on the compound tower floor, 1,800 collider off/on toggles with a
  cast each -> moved 0.0000", still resting 3 s later. Rule: never leave a
  collider off across frames (always re-enable in the same call).
* Separate objects work as today (each part is its own `hit_object`).
* The bunker roof mesh got a BoxCollider instead of a MeshCollider (too
  big / complex): pieces need simple collider meshes per part.

Pieces whose OBJ already has named sub-parts (easy first candidates): the
Bheta-Decima walkways and the cylinder tower (`Round_Platform` + 4
`Rampart` groups), and the Moroch bunker (`longwall`, `shortwall`,
`corner`, `bar`).
