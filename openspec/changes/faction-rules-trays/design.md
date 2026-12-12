# Design

## Context

- `KT_SKILL_AT_ARMS` (model block, `kasrkin-skill-at-arms.lua`) already implements the effects with exact per-weapon undo and exposes `ktSkillAtArmsSet({key, on})`; option cards 2-5 carry "All my Kasrkin: on / off" through team-config `card_scripts` (`kasrkin-skill-at-arms-card.lua`), which finds the clicking player's Kasrkin by `state.owner` == steam id.
- Box placement: `tts-update-rules-in-box-script.lua` has `WORKSHOP_POSITIONS[color][type]` and `determineCardType(obj)` by tag (e.g. `KTCardsTokenBag`). Token bag: Blue (-26.41, 1, -28.47), Red (-27.76, 1, 26.15).
- Nodes self-update from `output/_generic-tts-objects/scripts/<node>/manifest.json` (see `shared-node-updater.lua`, Move / Targeting nodes).
- GitHub #148 proposed a generic modifier layer (`state.kt_base` + `state.kt_mods`). The per-feature blocks with per-field undo (Skill at Arms, Pyromortis) made that unnecessary for now.

## Goals / Non-Goals

**Goals:**
- Card-in-tray UX for Kasrkin Skill at Arms, reusing the existing model block.
- A node that a later team can reuse by adding its rule IDs and a model function name to a table.

**Non-Goals:**
- The generic modifier layer from #148 (kept as an idea; revisit if a third team needs stacking modifiers).
- Clearing the options automatically at the Ready step (players take the cards out).

## Decisions

1. **Trays are the node's own scripting zones** (or snap points on a spawned tile) watched with `onObjectEnterZone` / `onObjectLeaveZone`, filtered by the card's GMNotes `kt_rule`. Alternative: poll with `Physics.cast` every second. Rejected: polling costs and lags.
2. **Apply by calling the model block** (`ktSkillAtArmsSet`) on the owner's operatives, the same path as the card context items, so trays, cards and tokens never disagree. Option still in the other tray → keep on.
3. **Rule table in the node**: `{["kasrkin-skill-at-arms"] = {fn = "ktSkillAtArmsSet", keyword = "KASRKIN", options = {...}}}`; adding a team means adding an entry.
4. **Rule IDs from team-config** (`card_gmnotes` next to `card_scripts`, keyed by card nickname), written at build time.
5. **Box object + placement**: a new tag `KTFactionRulesNode`, a `faction_rules_node` entry in WORKSHOP_POSITIONS (Blue / Red, above the token bag) and in the box's stored layout for regular Place.
6. **Self-update** like the Move node (manifest under `scripts/faction-rules-node/`), check on first Start.

## Risks / Trade-offs

- [Zones on a moved node] → trays are attached / repositioned with the node; recreate on Start if missing.
- [Card in a tray when the table is saved / loaded] → on load the node re-reads its zones and re-applies (idempotent through `ktSkillAtArmsSet`).
- [Exact coordinates above the token bag] → measure in TTS during implementation (task 3.2).

## Migration Plan

- Kasrkin box rebuild + `tools.build_generic_objects`; test on acc; promote. Old Kasrkin boxes keep working with tokens / card items.

## Open Questions

- Tray look (plain tile vs. card-shaped outline): decided in TTS; doesn't change specs or tasks.
