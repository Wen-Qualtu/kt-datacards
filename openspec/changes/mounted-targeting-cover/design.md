# Design

## Context

- Targeting lives in `ktui-target-cone.lua` (spawned by the KT Targeting Node). `analyseTerrain(target, sp)` fans `FAN_RAYS` (9) sight lines from the cone tip (the shooter's chosen point) to the facing arc of the target's base, cast both ways so each terrain piece yields the stretch inside it. `judge()` gives cover per stretch (within the target's 1"), obscured (Heavy > 1" from both), rampart / Vantage handling, openings, barricade panels; results go into `coverState` / `obscuredState` and the per-piece `lastReport` used by key 4.
- Pieces are keyed by object (`guidOf`), so per-piece, per-ray bookkeeping is cheap to add.
- Today a piece counts as soon as ONE line gives it cover ("intervening"); there is no "wholly intervening" and no height check.

## Goals / Non-Goals

**Goals:**
- Apply Draconic Cavalry Tactics automatically for MOUNTED targets, with the reason visible (HUD note, key 4).
- Leave every other target's result exactly as today.

**Non-Goals:**
- Conceal / Engage order consequences, cover saves, Vantage game effects.
- Choosing the best shooter point automatically (the player still positions the cone tip; "wholly intervening" is judged from that point).

## Decisions

1. **The rule lives on the TARGET model; the cone stays generic.** A target whose script has `KT_TARGET_COVER_RULE` (read once per target pick) is asked `ktTargetCover({rays, pieces})` after the normal analysis: per piece that gave cover or obscured, its result and, per sight line, whether its part there is Heavy and how tall. It returns `{apply, note, ignore = {{key, why}}}`; the cone drops those pieces and recomputes the result. Draconic Cavalry Tactics is in the Exodite block on MOUNTED operatives (`KT_EXODITE_MOUNTED`, `exodite-mounted-rules.lua`), which checks the keywords EXODITE DRAGON MASTER + MOUNTED in the model's own `state.info.categories`. Heights are only measured for targets with a rule. Alternative: the MOUNTED filter in the cone (rejected: team rules on the shared Targeting node; first build).
2. **Per-ray qualification (in the rule).** A piece's part on a line qualifies when it is Heavy and its measured top ≥ 2" above the killzone floor. Light pieces, and parts whose measured top is < 2", never qualify.
3. **Wholly intervening = qualified on every ray.** Cover is given only if the piece qualified on all `FAN_RAYS` rays AND at least one of those stretches meets the normal cover distance (within the target's 1"). Obscured likewise: qualified on all rays AND a qualifying stretch more than 1" from both. Alternative: require every ray's stretch to be within 1" of the target. Rejected: the rule only says the terrain must be wholly intervening; the cover distance is the normal rule for the piece.
4. **Part height = top of the stretch.** Use the same downward probe the rampart logic uses (`rampartTop`-style) at the stretch, minus the killzone floor under it (`floorY`). Bounds height rejected (attachments, decals, compound pieces).
5. **Ramparts / Vantage** follow the same filter: a Light rampart never counts; a Heavy rampart counts only if ≥ 2" and wholly intervening. (MOUNTED operatives can't end on Vantage > 2", so the "target on Vantage" branches rarely apply.)
6. **Reporting.** Ignored entries get `ignoredWhy` from the rule ("Light" | "under 2\" tall: 1.5\"" | "not wholly intervening"); key 4 shows "ignored (why)", the HUD adds the rule's note; colours follow the filtered result.

## Risks / Trade-offs

- [9 rays approximate "every facing part"] → wholly intervening is judged on the same fan the tool already uses; a gap narrower than the ray spacing can be missed. Mitigation: if it matters, raise `FAN_RAYS` for MOUNTED targets only (performance is per pick, not per frame, outside dragging).
- [Height probe on unnamed / odd meshes] → key 4 shows the measured height per piece so players can overrule.
- [Rule interpretation of decision 3] → stated in the spec scenarios; revisit if an FAQ says otherwise.

## Migration Plan

- Build with `python -m tools.build_generic_objects` (Targeting node / cone code only). Test on acc with the "(acc)" KT Targeting Node; tables pick it up after promotion to main.

## Open Questions

- Does any FAQ define "terrain parts less than 2" tall" differently (part height vs. height above the floor)? Implementation uses the measured top above the floor under the part; changing it later only changes the probe, not the specs' structure.
