# Proposal

## Why

The Kasrkin Skill at Arms option cards (cards 2-5) switch an option for all of a player's Kasrkin only through the right-click menu ("All my Kasrkin: on / off"). That is hidden and slow, and the card doesn't show whether the option is on. The operatives already have a clickable token per option on their health bar. The cards should have one too.

Rule text (Skill at Arms):
> STRATEGIC GAMBIT. Select a SKILL AT ARMS for friendly KASRKIN operatives to have until the Ready step of the next Strategy phase.

## What Changes

- Each Skill at Arms option card (Light 'Em Up, Strike Fast, Ice In Your Veins, For Cadia!) shows **one toggle token above the card**. It uses the same icon as that option's operative token, slightly bigger.
- The token shows the state of the player's Kasrkin: full colour = all on, greyed = all off, half-dimmed = mixed (some on, some off). The tooltip names the state.
- Clicking it: if **any** of the player's Kasrkin have the option on, it switches it **off for all** of them. If **none** have it on, it switches it **on for all** of them. The HUD shows the result, as the context items do now.
- The token follows changes made elsewhere (operative tokens, context items, later the trays from `faction-rules-trays`) within a few seconds.
- The right-click items "All my Kasrkin: on / off" stay as an explicit fallback.
- Team-config `card_scripts` gets a way to pass repo pictures as branch-following URLs to a card script (needed for the icons).

## Capabilities

### New Capabilities
- `skill-at-arms-option-cards`: the Kasrkin Skill at Arms option cards as team-wide switches: the toggle token, its state display, and the context items.

### Modified Capabilities

## Impact

- `config/defaults/tts-script/kasrkin-skill-at-arms-card.lua`: the card's XML UI token, its state, and the refresh.
- `pipeline/steps/tts_impl.py` (`_card_scripts`) + `config/team-config.yaml` (kasrkin `card_scripts`): icon URLs for the cards.
- Uses the existing model block `KT_SKILL_AT_ARMS` (`ktSkillAtArmsState` / `ktSkillAtArmsSet`); no model change.
- Rebuild: the Kasrkin box only (`generate_tts --force --teams kasrkin`). No generic objects or other teams.
- Independent of `faction-rules-trays`. Both call the same model functions, so the token reflects tray changes too.
