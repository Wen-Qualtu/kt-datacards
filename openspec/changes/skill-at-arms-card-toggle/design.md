# Design

## Context

- Option cards 2-5 get `kasrkin-skill-at-arms-card.lua` through team-config `card_scripts` (`tts_impl._card_scripts`). The script is appended after the single-object updater, with `KT_SAA_KEY` / `KT_SAA_LABEL` set in front of it. Today it has only the context items. `targets(steam)` picks the player's Kasrkin (own by `state.owner`, else the single owner on the table), and `setAll` calls `ktSkillAtArmsSet` on each one.
- The model block `KT_SKILL_AT_ARMS` exposes `ktSkillAtArmsState()` (all four keys) and `ktSkillAtArmsSet({key, on})`. Its health-bar tokens use the icons `config/teams/kasrkin/ui-icons/kasrkin-*.png`, passed as `KT_SAA_*_URL` main links. `generate_tts` ends with `localize_links`, so main links in the box point at acc on acc.
- The single-object updater does not use `self.UI`, so the card's XML UI is free.
- A card's script only runs when the card is its own object (not inside a deck or the box).

## Goals / Non-Goals

**Goals:**
- One-click team-wide toggle with a visible state on each option card (see specs).

**Non-Goals:**
- Showing a different state to each player at the same time (one token per card, shared look).
- Changes to the model block, the operative tokens, or the Command Node.
- The trays (`faction-rules-trays`).

## Decisions

1. **Object XML UI on the card** (`self.UI.setCustomAssets` + `self.UI.setXml`): one `Image` with `onClick`, placed past the card's top edge on the face side. This is the same mechanism as the operative tokens. Alternative: `createButton`, rejected because buttons can't show the icon. The exact position, rotation and size (about 1.5x the operative token) are tuned in TTS. As on the models, attributes are set again a few frames after `setXml` (the "lost setAttribute" quirk).
2. **Icon URL through `card_scripts`**: add an optional `pictures: {VAR: repo path}` to a `card_scripts` entry. `_card_scripts` writes it as `VAR = "<raw main URL>"` next to `vars`, the same way `_MODEL_FEATURES` builds `KT_SAA_*_URL`. Each Kasrkin card sets `KT_SAA_ICON_URL` to its option's icon. Alternative: hardcode the URLs in the Lua, rejected because they wouldn't follow the branch through config.
3. **State = count over the targets**: `on` = number of targets whose `ktSkillAtArmsState()[KT_SAA_KEY]` is true, `n` = targets with that function. Look: `on == n > 0` gives white, `on == 0` gives grey `#5A5A5A99` (same as the model tokens), and anything else gives half-dimmed `#FFFFFF80`.
4. **Whose state**: the card remembers the steam id of the last player who clicked the token or a context item, and saves it in `script_state`. Without one, `targets(nil)` applies the single-owner rule. This keeps the look correct in normal games (one Kasrkin player) without per-player UI.
5. **Click**: compute the state for the clicker, `setAll(color, on == 0)`, then refresh at once. `setAll` keeps its messages and HUD output, so the token and the context items share one code path.
6. **Refresh by polling** every 3 s (`Wait.time`, repeating) while the card is out. The refresh only sets attributes when the look or tooltip changed. Alternative: models notify the cards, rejected because the model would have to find the cards and the model block would change. The cost is about 4 cards × a `getObjectsWithTag("KTUIMini")` scan with `getTable` every 3 s, which is small. The poll stops in `onDestroy`.

## Risks / Trade-offs

- [Shared look in a mirror match shows the last clicker's state] → accepted; the tooltip says "on for N of M", and clicking always acts on the clicker's own Kasrkin.
- [Old Kasrkin cards on saved tables have no token] → right-click update on the card (single-object updater) or a fresh box brings the new script. The context items keep working meanwhile.
- [Card scaled or turned face down] → UI is on the face side only; position is in card-local units, so it scales with the card.
- [Box size] → one small Lua file on 4 cards, so this is negligible.

## Migration Plan

- Rebuild only the Kasrkin box, test on acc with the "(acc)" Kasrkin box, then promote. Rollback is reverting the commit and rebuilding the Kasrkin box.
