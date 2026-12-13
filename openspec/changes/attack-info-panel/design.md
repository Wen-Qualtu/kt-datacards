# Design

## Context

- Attack today: the operative UI's Attack button (right-click) asks the table manager `efa3fe` `onOperativeRandomize` to show the datacard; picking a weapon calls the model's `callback_Attack(i)` (`kt-model-base.lua`), which prints "Attacking with ..." to the chat and calls `askSpawn` on the object tagged `KTUIDiceRoller`.
- Targeting: select-first cone per player on the KT Targeting node; the cone holds `coverState`, `obscuredState`, `tooCloseState` and the Bheta-Decima "not a valid target" result.
- Card data (`ploy-equipment-card-data`): ploy / equipment GMNotes `{kt_card, kind, name, weapon_rules, affects_attacks}`; empty GMNotes = old card.
- Spaghetty owns the table manager, the dice roller and where ploys are put in play.

## Goals / Non-Goals

**Goals:** one place for the attack information; no rule automation; models stay thin (logic on the self-updating node).

**Non-Goals:** resolving weapon rules or ploy conditions; strategic ploy condition tracking; automating Accurate vs Retained or Piercing (possible follow-up change once the panel exists); changing the dice roller.

## Decisions

1. **Panel lives on the KT Targeting node.** `callback_Attack` keeps spawning the dice, then calls the node (`ktAttackInfo({shooter, weapon = i, color})`) instead of printing. The node already knows the shooter's last targeting result and self-updates, so panel changes ship without touching models again. *Alternative:* panel code in the model base part — rejected: grows every model and needs a re-stamp per change.
2. **Placement:** world-space XML UI on a small hidden helper object (like the move catcher helpers) placed beside the dice roller, facing up, visible to all. One panel per roller; a new attack replaces it.
3. **Last targeting result:** the node stores per shooter GUID `{target, cover, obscured, vantage, invalid, at}` when a cone finishes measuring; used if it is from the current activation (shooter unchanged and < 2 min old), else "no target measured".
4. **Active cards:** the node asks the table manager for the attacking player's ploys / equipment in play. If the manager offers no such call, fall back to cards with card data lying face-up in that player's ploy area (zone agreed with Spaghetty). Only cards with `affects_attacks = true` are listed; card GMNotes are tiny so `JSON.decode` is fine.
5. **Use button:** asks the table manager to discard the ploy (its own discard rule), fallback: move it back to its deck position. Firefight ploys only.
6. **Old-card notice:** remembered per card GUID per session; private `ktHud` notice to the placing player.
7. **Layout:** three sections with headers; weapon rules in white, detected modifiers in the HUD warning orange, ploys in the player colour; long lists wrap and shrink like the HUD rows. No rich text in Global UI (object UI only).

## Risks / Trade-offs

- [Table manager API unknown / changes] -> one adapter function with the fallback zone; agree the call with Spaghetty before 3.1.
- [Stale targeting result used] -> age + shooter checks; shown with "(measured)".
- [Old Targeting node on a table] -> `callback_Attack` checks the node has `ktAttackInfo`; otherwise does nothing extra (no chat print either).

## Migration Plan

- After `ploy-equipment-card-data` is on acc: `python -m tools.build_generic_objects`; test on acc with "(acc)" node + a rebuilt box; promote.

## Open Questions

- The exact table-manager call that lists / discards ploys in play (Decision 4 / 5 has a fallback either way).
