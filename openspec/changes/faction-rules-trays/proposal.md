# Proposal

## Why

Kasrkin Skill at Arms is a strategic gambit: the player picks option cards each turning point. On acc the options already work on the models (PR #160 / #161: four tokens per operative on the health bar, and right-click "All my Kasrkin: on / off" on each option card). The owner wants the table to work like the physical game: put the chosen cards in a tray and everything follows. Originally designed in GitHub #148 (2026-12-11/12).

Rule text (Skill at Arms):
> STRATEGIC GAMBIT. Select a SKILL AT ARMS for friendly KASRKIN operatives to have until the Ready step of the next Strategy phase.

Kasrkin Sergeant, Veteran Leadership:
> Whenever this operative is in the killzone and you use the SKILL AT ARMS STRATEGIC GAMBIT, you can select one additional SKILL AT ARMS but they cannot be the same.

## What Changes

- A **Faction Rules node** object ships as a 12th object in the Kasrkin box (self-updating like the other nodes). **Place** and **KT table** put it in the empty space above the token bag (Blue and Red sides).
- **Start** on the node spawns **2 card trays** and records the clicking player as the owner.
- Dropping a Skill at Arms option card on a tray turns that option on for all of the owner's Kasrkin; lifting it off turns it off. Two trays because Veteran Leadership allows a second option. The HUD shows what changed.
- The option cards carry a rule ID (GMNotes) from the build, so the trays recognise them.
- Per-operative tokens and the card context items stay; the trays set the team-wide state, tokens adjust single operatives afterwards (Tactical Command).

## Capabilities

### New Capabilities
- `faction-rule-trays`: a table object that applies faction-rule option cards placed in its trays to the owner's operatives (first user: Kasrkin Skill at Arms).

### Modified Capabilities

## Impact

- New `config/defaults/tts-script/faction-rules-node.lua` (+ self-update manifest under `output/_generic-tts-objects/scripts/faction-rules-node/`), saved object built by `tools.build_generic_objects`.
- `config/defaults/tts-script/tts-update-rules-in-box-script.lua`: new layout type (WORKSHOP_POSITIONS Blue / Red, `determineCardType` tag) and the box's stored layout for regular Place.
- `pipeline/steps/tts_impl.py`: rule-ID GMNotes on option cards (team-config, next to `card_scripts`), the node inside the Kasrkin box.
- Uses the existing `KT_SKILL_AT_ARMS` model block (`ktSkillAtArmsSet`).
- Rebuild: the Kasrkin box (`--teams kasrkin`) + `tools.build_generic_objects`.
