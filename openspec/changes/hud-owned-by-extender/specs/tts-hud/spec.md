# Spec Delta

## Purpose

Defines the top-centre player HUD in Tabletop Simulator: which object creates and versions its panels in the table's Global UI, how the other tools post messages to it, and how copies of older tool versions already stamped on models must behave.

## ADDED Requirements

### Requirement: The UI Extender board is the only HUD manager
Only the KT Datacards UI Extender board SHALL create or update the HUD panels: the shared panel everyone sees and the private panel with one row per player. No other object released with or after this change (KT Move node, KT Targeting node, targeting cone, operative model, datacard) SHALL replace the table's Global UI to add or change a HUD panel.

#### Scenario: A node posts before any panel exists
- **WHEN** the KT Move node shows a readout on a table where no HUD panel exists
- **THEN** the table's Global UI is not rewritten and no panel is created by the node

#### Scenario: Extender present
- **WHEN** a table with our UI Extender board loads
- **THEN** the HUD panels are created or updated by the board and by no other object

### Requirement: HUD is ready within 5 seconds of load
The UI Extender board SHALL make sure both HUD panels are present in their current version within 5 seconds after the table loads. It SHALL use only the board logic already installed, without waiting for a download or an update check.

#### Scenario: Fresh table
- **WHEN** a table with our UI Extender board and no HUD panels loads
- **THEN** both panels exist within 5 seconds

#### Scenario: Offline
- **WHEN** the table loads and GitHub cannot be reached
- **THEN** the panels are still created within 5 seconds

#### Scenario: Panels already current
- **WHEN** the table loads and both panels are already in the current version
- **THEN** the board leaves the Global UI unchanged

### Requirement: HUD update keeps the rest of the table's UI
When the board creates or updates a HUD panel, the table's other Global UI SHALL stay intact and valid. That includes the base table's panels and any rich text other scripts put in it.

#### Scenario: Base table overlay with rich text
- **WHEN** the board updates the HUD on a table whose Global UI contains `<font=Bold>`, `<Mark=#FF000080>` or `<color=...>` text from another script
- **THEN** the Global UI is rebuilt without errors, the other panels keep their elements and text, and exactly one panel of each HUD kind exists

### Requirement: Panels accept every older HUD version
Each HUD panel SHALL identify itself with its current version and with every earlier version of that panel (shared `ktmove_hud_v3` and later; private `kttip_hud_v1` and later). An operative stamped with an older tool version then finds its own version and does not replace the panel.

#### Scenario: Old stamped model posts
- **WHEN** a model stamped with HUD version `kttip_hud_v1` shows a private message on a table whose board created the current panels
- **THEN** the Global UI is not rewritten and the current panels stay in place

#### Scenario: Version bump
- **WHEN** a new HUD panel version is released
- **THEN** the new panel lists all previous versions, including the one it replaces

### Requirement: Other objects only post messages
Nodes, cones, operative models and datacards SHALL show HUD messages only by changing the text, colour and visibility of existing HUD rows. A post to a row that does not exist SHALL be ignored without an error.

#### Scenario: Table without our extender
- **WHEN** an operative's Move button shows a hint on a table without our UI Extender board
- **THEN** no message appears, no error is raised and the Global UI is unchanged

#### Scenario: Normal post
- **WHEN** the KT Targeting node tells the Blue player "Select a target" on a table with our board
- **THEN** only Blue's private row shows the text, and only the row's text, colour and visibility change

### Requirement: Row ids are a stable contract
HUD rows SHALL keep the ids `ktmove_txt_<Colour>_<n>` (shared) and `kttip_txt_<Colour>_<n>` (private) for the 10 player colours. A panel version SHALL NOT rename or remove rows that a released poster writes to.

#### Scenario: New panel, released poster
- **WHEN** the board installs a newer panel version and a model stamped before that release shows a readout
- **THEN** the readout appears in that player's row
