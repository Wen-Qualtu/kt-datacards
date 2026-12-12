---
name: integrated-pipeline
description: 'Understand and work with the integrated kt-datacards pipeline at the repo root (`pipeline/`, the merged kt-app + warcom tracks). USE WHEN: running or debugging the pipeline; asking where artwork/icons/classified PDFs/content/metadata live; editing pipeline steps or paths.py; adding a team; understanding the layers/integration per-team layout; wiring the --source kt-app|warcom track selector.'
---

# Integrated Pipeline (`pipeline/`)

The `pipeline/` package at the repo root is the pipeline: two extraction front-ends
(`kt-app` and `warcom`) that converge on a single **source-agnostic integration layer**.

> ## ⛔ GOLDEN RULE — never hand-edit generated files
> This is a **pipeline**. Everything under `layers/**` and `output/**` (classified PDFs,
> `*-content.json`, `manifest.json`, `*-team-data.json`, extracted images, `tts_objects/*`,
> `*-pipeline-state.json`, metadata, …) is a **generated artifact**. Editing one by hand is
> pointless — the next run **overwrites/reverts it**. ALL fixes must be made in the
> **step source code** under `pipeline/` (or in `config/`), then applied by **re-running the
> affected step** with `--force`. If you catch yourself opening an `output/` or `layers/` file
> to change a value, stop and fix the generating step instead.


## When to Use
- Running or debugging the new pipeline (`python -m pipeline.main ...`).
- Locating outputs: artwork, icons, classified PDFs, content maps, metadata.
- Editing a step in `pipeline/steps/` or a path helper in `pipeline/utils/paths.py`.
- Onboarding on another machine / continuing work in a fresh clone.

## Layer Layout (source of truth: `pipeline/utils/paths.py`)

```
<repo root>/
  input/                          raw PDFs for the kt-app track (UUID-named)
  layers/
    {track}/                      track = kt-app | warcom  (GITIGNORED — reproducible)
      staging/                    warcom scrape INBOX (holds only not-yet-processed PDFs)
      staging_archive/            warcom processed PDFs (moved here after split; read by extract_artwork)
      extracted/                  per-card split PDFs
      structure/{team}-structure.json
    integration/                  SHARED, source-agnostic merge point (COMMITTED)
      pipeline-state.json         global index: teams -> state path + last_updated, last_run
      {team}/                     one folder per team
        {team}-{type}-{name}.pdf  classified single-card PDFs (no -front/-back postfix)
        manifest.json             entity grouping (copy of structure manifest)
        content/{team}-content.json
        {team}-pipeline-state.json step completion + output hashes (change detection)
        artwork/                  lore art jpegs + {team}-artwork-metadata.json
          icons/                  token, token-transparent, portrait, landscape
  output/{team}/...               final assets (cards, tokens, dice, cardbox, data)
```


Key facts:
- **Per-team** integration folders. Each team's run state (step completion + output
  hashes) lives in `{team}/{team}-pipeline-state.json` — rewritten wholly per run, so
  there are no stale cross-team keys. A global `pipeline-state.json` at the integration
  root is a *derived* index (teams -> state path + `last_updated`, plus `last_run`),
  rebuilt by scanning the per-team files so it too is stale-key free.
- `layers/kt-app/` and `layers/warcom/` are **gitignored** (reproducible staging/extract).
  `layers/integration/**` and `output/**` **are committed**.
- Icons are **byte-identical** across both tracks by design. warcom additionally emits
  page-0 portrait/landscape backside icons; kt-app does not.
- warcom emits some lore art slots as `.png` (alpha) rather than `.jpeg` — expected.

### paths.py helpers (use these, never hardcode)
| Helper | Returns |
|--------|---------|
| `INTEGRATION` | `layers/integration` |
| `PIPELINE_STATE_INDEX` | `layers/integration/pipeline-state.json` (global index) |
| `integration_team_dir(team)` | `layers/integration/{team}` |
| `classified_file(team, type, name)` | `.../{team}-{type}-{name}.pdf` |
| `integration_manifest_file(team)` | `.../{team}/manifest.json` |
| `content_dir(team)` / `content_file(team)` | `.../{team}/content[/{team}-content.json]` |
| `artwork_team_dir(team)` | `.../{team}/artwork` (icons in `artwork/icons/`) |
| `pipeline_state_file(team)` | `.../{team}/{team}-pipeline-state.json` |
| `track_dir` / `staging_dir` / `extracted_dir` / `structure_dir` / `structure_file` | per-track layers |
| `team_output(team)` | `output/{team}` |

There are **no** `SHARED`, `ARTWORK`, `CONTENT`, or `INTEGRATION_MANIFESTS` constants
(removed in the shared→integration rename). Config still reads from the repo root:
`REPO_ROOT/config/team-config.yaml` via `paths.TEAM_CONFIG`.

## Running the Pipeline

Run from the repo root with `PYTHONPATH` set to the repo root (the PowerShell cwd resets
to the repo root between commands — set `$env:PYTHONPATH='C:\git\kt-datacards'` first).

```powershell
# full run for one track
python -m pipeline.main --source kt-app --teams kasrkin


# single step (comma-separated teams; NO spaces)
python -m pipeline.main --step extract_artwork --source warcom --teams kasrkin,mandrakes

# range of steps
python -m pipeline.main --source kt-app --from build_structure --to content_analysis --teams kasrkin

# list steps
python -m pipeline.main --list
```

Flags: `--source kt-app|warcom` (required for front-end/source steps), `--teams a,b`
(comma-separated, default all), `--step`, `--from`/`--to`, `--force` (ignore caches).

> **Don't add `--force` by default.** Steps hash-track their inputs, so a plain run already
> re-processes exactly what changed (e.g. a new PDF in `input/` flows through to cards, data
> and TTS). `--force` re-renders *unchanged* outputs too: tokens/artwork can come out
> pixel-different after code drift, which churns their `?v=` URLs and makes every TTS client
> re-download identical assets. Only use it when you intentionally want those outputs
> regenerated (e.g. after changing the step's own code), and scope it with `--step`/`--teams`.

## Step Order & Scope (`pipeline/main.py` → `STEP_ORDER`)

| # | Step | Scope | Reads → Writes |
|---|------|-------|----------------|
| 1 | `front_end` | track | raw source → `layers/{track}/extracted` (via `track_kt_app` / `track_warcom`) |
| 2 | `extract_artwork` | source | raw source → `integration/{team}/artwork/{,icons}` |
| 3 | `build_structure` | source | extracted → `layers/{track}/structure/{team}-structure.json` |
| 4 | `integrate_classified` | source | extracted + structure → `integration/{team}/*.pdf` + `manifest.json` |
| 5 | `content_analysis` | shared | integration PDFs + manifest → `integration/{team}/content/*.json` + per-team `{team}-pipeline-state.json` + global `pipeline-state.json` index |
| 6 | `extract_backsides` | shared | artwork → `output/{team}/card-backside/*` |
| 7 | `extract_tokens` | shared | content + artwork → `output/{team}/tokens/*.png` |
| 8 | `generate_dice` | shared | artwork + config → `output/{team}/dice/*` |
| 9 | `generate_box_texture` | shared | artwork + config → `output/{team}/cardbox/*` |
| 10 | `generate_card_images` | shared | integration PDFs + backsides + content → `output/{team}/cards/*` |
| 11 | `extract_stats` | shared | content → `output/{team}/data/{team}-team-data.json` |
| 12 | `generate_tts` | shared | cards + stats + dice + cardbox → `output/{team}/tts_objects/{Team}.json` (+ `{Team} Box.json` wrapper, per-card/dice JSONs) |

Scope meaning: **track** = front-end resolved by `--source`; **source** = shared code that
still needs the raw/track input (takes `--source`); **shared** = operates only on the
integration layer, source-agnostic (no `--source` needed).

## Key Behaviors & Gotchas

- **Icon splash detection** (`pipeline/utils/artwork.py` → `find_kill_team_page`): picks the
  page with the LARGEST "KILL TEAM" title `> min_title_size` (default `30.0`). The ~40pt
  splash beats the ~18pt operatives heading. Returns `-1` (no icon) for old-format PDFs with
  no splash (e.g. sanctifiers `eng_25-02`) — a data gap, not a bug.
- **Icon override** (`extract_artwork._apply_icon_overrides`): for a team with no icon source at
  all, put a finished orange-on-dark icon at `config/teams/{team}/icon/{team}-icon-token.png`.
  It runs after both tracks, ALWAYS wins (hash-tracked), and feeds backsides / dice / box /
  token bag. Delete it once a real KILL TEAM page source arrives (then rerun with `--force`,
  as `artwork_ready` is set). Legion of the Damned uses one (from an app screenshot).
- **Heavy pixel work is centralized** in `pipeline/utils/artwork.py` so both tracks can't
  drift. Step modules only resolve *where the PDF is* and *which team it is*.
- **Per-team state is rewritten wholly each run** (no cross-team merge), so it never holds
  stale keys. The global `pipeline-state.json` index is rebuilt by scanning the per-team
  state files, so it stays authoritative automatically — no delete-and-regenerate dance.
- **ETL rule:** never hand-edit intermediate/output artifacts (`*-content.json`, `manifest.json`,
  extracted images, `output/*`, metadata). Fix the step source and re-run with `--force`.
- **`generate_tts` internals** live in `pipeline/steps/tts_impl.py` (adapted copy of legacy
  `7_generate_tts_objects.py`) + `pipeline/steps/templates/tts_templates.py`; `generate_tts.py`
  is a thin `run()` wrapper. Image URLs default to
  `…/kt-datacards/{branch}/output` (override via `KT_DATACARDS_URL_BASE` /
  `KT_DATACARDS_URL_BRANCH`). `base_size` is embedded as GMNotes `stats['Base']`; token
  `type: both` → tags `[KTUIToken, KTUIMarker, KTUITokenSimple]`.
- **`generate_tts` known gaps** (by design, not bugs): (a) **no token bag** — `load_token_bag`
  needs per-token `.obj` meshes that legacy step 6 copied from `output_v2`; the integrated
  pipeline only produces token `.png`, so the bag is omitted and the box ships with card decks
  + dice. (b) **no weapon-selection groups** — `embed_datacard_stats` reads them from
  `output_v2/{faction}/{team}/statlines/roster.json`, which the integrated pipeline lacks, so the
  `selection` key is skipped (stats/weapons/abilities still embed). (c) KTUI enhanced
  stat-loading (composed by `pipeline/utils/ktui_model_script.py` from
  `config/defaults/tts-script/ktui-extender-modelscript.lua` + `ktui-target-cone.lua` +
  `model-facing.lua`).
- **Generated counter tokens** (`pipeline/utils/counter_tokens.py`, driven by a team's
  `operative_counters: … generate:` block in `team-config.yaml`): `extract_tokens` renders
  numbered per-value PNGs into `output/{team}/tokens/counters/`. That subfolder is skipped by
  the **non-recursive** box-dispenser scan (`tokens_dir.glob('*.obj')`), so counters never
  become token bags. Exodite uses it for a Movement Remaining 0-12 counter (PR #69).
- **Targeted rebuild**: cards no longer embed the model script or the movement tools; they
  download `scripts/card-tools/*.lua` (built by `tools.build_generic_objects`), and movement /
  targeting run on the shared KT Move / KT Targeting nodes. So tool changes need
  `python -m tools.build_generic_objects` only, no team boxes. A team feature (a
  `KT_MODEL_FEATURES` block, `card_scripts`, counters) needs `generate_tts --force --teams <team>`
  for that team only, then the churn revert in `.github/copilot-instructions.md` ("Rebuilding
  one team"). Changing the generic card loader (`datacard-load-stats.lua`) rebuilds every box:
  avoid it for team-specific work.

## Onboarding on a New Machine

1. Clone repo; `layers/kt-app/` + `layers/warcom/` are gitignored, so re-fetch/re-scrape
   raw inputs: kt-app PDFs go in `input/`; warcom PDFs go in
   `layers/warcom/staging/{team}-datacards.pdf`.
2. `layers/integration/**` and `output/**` come with the repo (committed artifacts).
3. From the repo root (`PYTHONPATH` = repo root): `python -m pipeline.main --list` to confirm steps load.
4. Regenerate a team end-to-end to validate: `python -m pipeline.main --source warcom --teams kasrkin`.
