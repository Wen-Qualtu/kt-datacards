# Spec Delta

## Purpose

Defines when the published Tabletop Simulator tools (KT Move and KT Targeting nodes, UI Extender board, Command Node, Kill Team Spawner) check for a new version, how failures are retried, and how an update found during use continues the player's action.

## ADDED Requirements

### Requirement: Nodes check soon after load
A KT Move or KT Targeting node SHALL check its manifest 5 seconds after it loads, without any player action.

#### Scenario: Table opened
- **WHEN** a table with a KT Move node loads
- **THEN** the node requests its manifest about 5 seconds later

### Requirement: Failed node checks retry with back-off
When a node's check fails (request error, bad response, invalid manifest or script), the node SHALL retry after 30 seconds, then double the wait after each further failure, up to 15 minutes between attempts.

#### Scenario: GitHub briefly unreachable
- **WHEN** the first check fails and the second succeeds
- **THEN** the second check happens about 30 seconds after the first

#### Scenario: Long outage
- **WHEN** checks keep failing
- **THEN** the waits are 30 s, 1 min, 2 min, 4 min, 8 min, then 15 min each time

### Requirement: Nodes re-check on a schedule
After a successful check (up to date or updated), a node SHALL check again every 15 minutes while the table is open.

#### Scenario: Release during a game
- **WHEN** a new node version is published while a table is open
- **THEN** the node finds it within 15 minutes and installs it

### Requirement: Nodes never check on use
Starting a move or targeting SHALL NOT trigger an update check or wait for one.

#### Scenario: Move button
- **WHEN** a player starts a Reposition
- **THEN** no manifest request is made and the move starts without delay

### Requirement: Nodes install only when idle
A node SHALL install a newer version only when no move or targeting session is running; otherwise it SHALL wait and install once they have finished.

#### Scenario: Update found mid-move
- **WHEN** a scheduled check finds a new version while a player is moving
- **THEN** the node installs it after that move ends

### Requirement: Use-triggered tools check on every use
The UI Extender board (Extend KT UI), the Command Node (Start) and the Kill Team Spawner (Spawn Team) SHALL check their manifest on every click of that action, before doing the action, and SHALL NOT check on load.

#### Scenario: Second setup in the same session
- **WHEN** a player clicks Start on the Command Node a second time in the same session
- **THEN** the node checks its manifest again before opening the team list

### Requirement: The action waits for the check
The clicked action SHALL wait for the check to finish. If the check takes longer than 5 seconds or fails, the action SHALL continue with the installed version.

#### Scenario: Slow GitHub
- **WHEN** the manifest request takes more than 5 seconds
- **THEN** the action runs with the installed version and the player is not blocked

### Requirement: An update continues the clicked action
When the check finds a newer version, the tool SHALL install it, reload, and then run the same action for the same player without a second click.

#### Scenario: Extend after a release
- **WHEN** a player clicks Extend KT UI and the board has a newer version
- **THEN** the board updates, reloads and extends the models on it for that player

#### Scenario: Spawn after a release
- **WHEN** a player clicks Spawn Team and the Spawner has a newer version
- **THEN** the Spawner updates, reloads and opens the team list for that player

### Requirement: Update feedback goes to the HUD
Messages about checking and updating SHALL be shown to the clicking player in the HUD, not in the chat. Scheduled node checks SHALL stay silent unless a player used Check for update.

#### Scenario: Updated on use
- **WHEN** the Command Node updates on Start
- **THEN** the player sees "Updated to <version>" in the HUD and the team list opens

### Requirement: Check for update stays a manual check
Every tool SHALL keep its Check for update context item, which checks immediately and reports the result to the player who used it.

#### Scenario: Manual refresh
- **WHEN** a player uses Check for update on the KT Targeting node
- **THEN** the node checks now and tells that player "Already up to date" or "Updated to <version>"
