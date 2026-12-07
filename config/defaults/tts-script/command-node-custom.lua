-- Custom-team builder for the Command Node. Published inside node.lua as the
-- KT_CUSTOM_TEAM_BUILDER function (TTS has no load()); returns a factory that
-- takes the node's context (panel helpers, saved teams, save/roster callbacks).
local ctx, customDraft, savedCustomTeams, KNOWN_WEAPON_RULES
local panelRender
local GREEN = "#237A60"
local ROW_HEIGHT = 40
-- Rules whose x is a distance, written with an inch mark (Range 8").
local DISTANCE_RULES = {Blast = true, Torrent = true, Range = true}

local function panel(title, rows, footer, rowGroups, controls, controlsHeight)
    ctx.setRender(panelRender)
    return ctx.panel(title, rows, footer, ROW_HEIGHT, rowGroups, controls, controlsHeight)
end
local function button(...) return ctx.button(...) end
local function xmlEscape(...) return ctx.xmlEscape(...) end
local function notify(message, tint) return ctx.notify(message, tint) end
local function isSessionPlayer(player) return ctx.isSessionPlayer(player) end
local function validSavedCustomTeam(team) return ctx.validSavedCustomTeam(team) end
local function customTrim(value)
    return (tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end
local function short(text, limit)
    text = tostring(text or "")
    return #text > limit and text:sub(1, limit - 3) .. "..." or text
end
local function customValue(id)
    return customDraft and customDraft.values and customDraft.values[id] or ""
end
local function customInput(id, label, placeholder, value)
    return '<HorizontalLayout preferredHeight="40" flexibleHeight="0" spacing="8" childForceExpandWidth="false" childForceExpandHeight="false">'
        .. '<Text preferredWidth="160" flexibleWidth="0" fontSize="16" alignment="MiddleLeft" color="#FFFFFF">' .. xmlEscape(label) .. '</Text>'
        .. '<InputField id="' .. id .. '" onValueChanged="commandNodeCustomInput" text="' .. xmlEscape(value or customValue(id))
        .. '" placeholder="' .. xmlEscape(placeholder) .. '" flexibleWidth="1" preferredHeight="38" fontSize="16"></InputField>'
        .. '</HorizontalLayout>'
end
local function smallButton(id, action, label, width, tint)
    return string.format('<Button id="%s" onClick="%s" preferredWidth="%d" flexibleWidth="0" minHeight="34" preferredHeight="34" '
        .. 'fontSize="15" colors="%s|#56686D|#293336|#333333" textColor="#FFFFFF">%s</Button>',
        id, action, width, tint or "#34454A", xmlEscape(label))
end
local function textRow(text, color)
    return '<Text preferredHeight="40" flexibleHeight="0" fontSize="16" alignment="MiddleLeft" color="'
        .. (color or "#A8BEB7") .. '">' .. xmlEscape(text) .. '</Text>'
end
local function itemRow(label, buttons, fit)
    return '<HorizontalLayout preferredHeight="40" flexibleHeight="0" spacing="6" padding="6 0 0 0" childForceExpandWidth="false" '
        .. 'childForceExpandHeight="false" childAlignment="MiddleLeft" color="#FFFFFF10">'
        .. '<Text flexibleWidth="1" preferredHeight="38" fontSize="15" alignment="MiddleLeft" color="#FFFFFF"'
        .. (fit and ' resizeTextForBestFit="true" resizeTextMinSize="10" resizeTextMaxSize="14"' or '') .. '>'
        .. xmlEscape(label) .. '</Text>' .. buttons .. '</HorizontalLayout>'
end
-- Opening another screen starts on its first page; re-rendering keeps the page.
local function go(screen)
    ctx.resetPage()
    screen()
end
local function clearValues(fields)
    for _, field in ipairs(fields) do customDraft.values[field] = "" end
end
local function currentOperative()
    return customDraft.operatives[customDraft.current]
end
local function wholeNumber(value, low, high)
    local number = tonumber(customTrim(value))
    if number and number % 1 == 0 and number >= low and number <= high then return number end
end
-- "3" or "3+" -> 3 (2-6)
local function diceTarget(value)
    local digit = customTrim(value):match("^(%d)%+?$")
    return wholeNumber(digit, 2, 6)
end

local showCustomTeams

-- ── Team codes (export / import) ─────────────────────────────────────────
-- A code is "KTCT1:" + base64(JSON). Published weapon rules are stored by name
-- only (true) and get their text back from weapon_rules.json on import.

local CODE_PREFIX = "KTCT1:"
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64_INDEX = {}
for index = 1, 64 do B64_INDEX[B64:byte(index)] = index - 1 end

local function base64Encode(data)
    local out = {}
    for index = 1, #data, 3 do
        local a, b, c = data:byte(index, index + 2)
        local n = a * 65536 + (b or 0) * 256 + (c or 0)
        local d1, d2 = math.floor(n / 262144) % 64, math.floor(n / 4096) % 64
        local d3, d4 = math.floor(n / 64) % 64, n % 64
        out[#out + 1] = B64:sub(d1 + 1, d1 + 1) .. B64:sub(d2 + 1, d2 + 1)
            .. (b and B64:sub(d3 + 1, d3 + 1) or "=") .. (c and B64:sub(d4 + 1, d4 + 1) or "=")
    end
    return table.concat(out)
end

-- Byte loop, no whole-text patterns (MoonSharp: "pattern too complex").
local function base64Decode(text)
    local digits, padding = {}, 0
    for index = 1, #text do
        local byte = text:byte(index)
        if byte == 61 then
            padding = padding + 1
            digits[#digits + 1] = 0
        elseif B64_INDEX[byte] then
            if padding > 0 then return nil end
            digits[#digits + 1] = B64_INDEX[byte]
        elseif byte ~= 32 and byte ~= 9 and byte ~= 10 and byte ~= 13 then
            return nil
        end
    end
    if #digits == 0 or #digits % 4 ~= 0 or padding > 2 then return nil end
    local out = {}
    for index = 1, #digits, 4 do
        local n = ((digits[index] * 64 + digits[index + 1]) * 64 + digits[index + 2]) * 64 + digits[index + 3]
        out[#out + 1] = string.char(math.floor(n / 65536) % 256, math.floor(n / 256) % 256, n % 256)
    end
    local data = table.concat(out)
    return data:sub(1, #data - padding)
end

local function copyTable(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, item in pairs(value) do copy[key] = copyTable(item) end
    return copy
end

local function exportCode(team)
    local compact = copyTable(team)
    for _, operative in ipairs(compact.operatives) do
        for _, weapon in ipairs(operative.weapons) do
            for rule, description in pairs(weapon.weapon_rules or {}) do
                if KNOWN_WEAPON_RULES[rule] == description then weapon.weapon_rules[rule] = true end
            end
        end
    end
    return CODE_PREFIX .. base64Encode(JSON.encode({v = 1, team = compact}))
end

local function shortString(value, limit, allowEmpty)
    return type(value) == "string" and #value <= limit and (allowEmpty or value ~= "")
end

local function validEntries(list)
    if type(list) ~= "table" or #list > 20 then return false end
    for _, entry in ipairs(list) do
        if type(entry) ~= "table" or not shortString(entry.name, 60) or not shortString(entry.text, 500) then
            return false
        end
    end
    return true
end

-- Returns the team from a code, or nil and the reason.
local function importCode(code)
    code = customTrim(code)
    if code:sub(1, #CODE_PREFIX) ~= CODE_PREFIX then return nil, "That is not a custom-team code (it starts with KTCT1:)." end
    if #code > 60000 then return nil, "That code is too long." end
    local data = base64Decode(code:sub(#CODE_PREFIX + 1))
    if not data then return nil, "The code is damaged; copy it again." end
    local ok, payload = pcall(function() return JSON.decode(data) end)
    local team = ok and type(payload) == "table" and payload.v == 1 and payload.team
    if type(team) ~= "table" or not validSavedCustomTeam(team) then return nil, "The code is damaged; copy it again." end
    for _, operative in ipairs(team.operatives) do
        if not shortString(operative.name, 50) or #operative.keywords > 12
            or not validEntries(operative.abilities) or not validEntries(operative.actions)
            or #operative.weapons > 20 then
            return nil, "The code has invalid operative data."
        end
        for _, keyword in ipairs(operative.keywords) do
            if not shortString(keyword, 30) then return nil, "The code has invalid keywords." end
        end
        for _, weapon in ipairs(operative.weapons) do
            local stats = type(weapon) == "table" and weapon.stats
            if not stats or not shortString(weapon.name, 60)
                or (weapon.type ~= "ranged" and weapon.type ~= "melee") or type(stats) ~= "table"
                or not shortString(stats.ATK, 20) or not shortString(stats.HIT, 20)
                or not shortString(stats.DMG, 30) or not shortString(stats.WR, 300, true)
                or type(weapon.weapon_rules) ~= "table" then
                return nil, "The code has invalid weapon data."
            end
            for rule, description in pairs(weapon.weapon_rules) do
                if description == true then description = KNOWN_WEAPON_RULES[rule] end
                if not shortString(rule, 60) or not shortString(description, 1000) then
                    return nil, "The code uses an unknown weapon rule: " .. tostring(rule)
                end
                weapon.weapon_rules[rule] = description
            end
            if type(weapon.builder) ~= "table" then weapon.builder = nil end
        end
    end
    return team
end

local function renderCustomTeams()
    panelRender = renderCustomTeams
    local rows = {}
    for index, team in ipairs(savedCustomTeams) do
        rows[#rows + 1] = itemRow(short(team.name, 40) .. "  (" .. #team.operatives .. " operatives)",
            smallButton("saved_custom_" .. index, "commandNodeChooseSavedCustom", "Load", 80, GREEN)
            .. smallButton("custom_export_" .. index, "commandNodeCustomExport", "Export", 90)
            .. smallButton("custom_delete_" .. index, "commandNodeCustomDelete", "Delete", 90))
    end
    if #rows == 0 then rows[1] = textRow("No custom teams saved on this node yet.") end
    panel("Custom teams", rows,
        button("custom_new", "commandNodeCustomNew", "Create team", GREEN)
        .. button("custom_import", "commandNodeCustomImport", "Import code")
        .. button("custom_back", "commandNodeCustomBack", "Teams")
        .. button("custom_cancel", "commandNodeCancel", "Cancel"))
end

local function teamIndex(id, prefix)
    local index = tonumber(tostring(id):match("^" .. prefix .. "(%d+)$"))
    return index and savedCustomTeams[index] and index
end

local function codeBox(id, text)
    return '<InputField id="' .. id .. '" onValueChanged="commandNodeCustomInput" text="' .. xmlEscape(text or "")
        .. '" placeholder="Paste a KTCT1: code here" lineType="MultiLineNewline" characterLimit="0" '
        .. 'preferredHeight="170" flexibleHeight="0" fontSize="13"></InputField>'
end

local showExport, showImport, showDelete

function commandNodeCustomExport(player, _, id)
    if not isSessionPlayer(player) or panelRender ~= renderCustomTeams then return end
    local index = teamIndex(id, "custom_export_")
    if not index then return end
    customDraft = {values = {}, operatives = {}, customRules = {}, code = exportCode(savedCustomTeams[index]),
        teamName = savedCustomTeams[index].name}
    go(showExport)
end

showExport = function()
    panelRender = showExport
    panel("Export: " .. customDraft.teamName, {
        textRow("Click the code, press Ctrl+A then Ctrl+C, and keep it somewhere safe."),
        textRow("Import it on any Command Node to get this team back.", "#FFFFFF"),
    }, button("custom_code_back", "commandNodeCustomCodeBack", "Back"), nil,
        codeBox("custom_code_out", customDraft.code), 170)
end

function commandNodeCustomImport(player)
    if not isSessionPlayer(player) or panelRender ~= renderCustomTeams then return end
    customDraft = {values = {}, operatives = {}, customRules = {}}
    go(showImport)
end

showImport = function()
    panelRender = showImport
    panel("Import custom team", {
        textRow("Paste a team code (Ctrl+V) and press Import."),
    }, button("custom_code_import", "commandNodeCustomImportCode", "Import", GREEN)
        .. button("custom_code_back", "commandNodeCustomCodeBack", "Back"), nil,
        codeBox("custom_code_in", customValue("custom_code_in")), 170)
end

function commandNodeCustomImportCode(player)
    if not isSessionPlayer(player) or panelRender ~= showImport then return end
    if #savedCustomTeams >= 20 then notify("This node can store up to 20 custom teams."); return end
    local team, reason = importCode(customValue("custom_code_in"))
    if not team then notify(reason, {1, 0.3, 0.3}); return end
    local base, suffix = team.name, 1
    local function taken(name)
        for _, existing in ipairs(savedCustomTeams) do
            if existing.name:lower() == name:lower() then return true end
        end
    end
    while taken(team.name) do
        suffix = suffix + 1
        team.name = base:sub(1, 34) .. " (" .. suffix .. ")"
    end
    local saved, errorMessage = ctx.saveTeam(team)
    if not saved then notify(errorMessage or "Could not import this team.", {1, 0.3, 0.3}); return end
    customDraft = nil
    notify("Imported " .. team.name .. ".", {0.3, 1, 0.5})
    go(renderCustomTeams)
end

function commandNodeCustomDelete(player, _, id)
    if not isSessionPlayer(player) or panelRender ~= renderCustomTeams then return end
    local index = teamIndex(id, "custom_delete_")
    if not index then return end
    customDraft = {values = {}, operatives = {}, customRules = {}, deleteIndex = index}
    go(showDelete)
end

showDelete = function()
    panelRender = showDelete
    panel("Delete " .. savedCustomTeams[customDraft.deleteIndex].name .. "?", {
        textRow("This removes the team from this node. Export it first to keep a copy."),
    }, button("custom_delete_yes", "commandNodeCustomDeleteConfirm", "Delete", "#8A2E2E")
        .. button("custom_code_back", "commandNodeCustomCodeBack", "Back"))
end

function commandNodeCustomDeleteConfirm(player)
    if not isSessionPlayer(player) or panelRender ~= showDelete then return end
    table.remove(savedCustomTeams, customDraft.deleteIndex)
    customDraft = nil
    go(renderCustomTeams)
end

function commandNodeCustomCodeBack(player)
    if not isSessionPlayer(player) then return end
    if panelRender ~= showExport and panelRender ~= showImport and panelRender ~= showDelete then return end
    customDraft = nil
    go(renderCustomTeams)
end

local rulesLoaded = false
local function loadWeaponRules(done)
    if rulesLoaded then done(); return end
    ctx.requestJson(ctx.rulesUrl, function(rules, errorMessage)
        if type(rules) ~= "table" then done(errorMessage or "Published weapon rules are invalid."); return end
        for name, description in pairs(rules) do
            if type(name) ~= "string" or type(description) ~= "string" then
                done("The published weapon rules have an invalid format.")
                return
            end
        end
        KNOWN_WEAPON_RULES = rules
        rulesLoaded = true
        done()
    end)
end

showCustomTeams = function()
    panelRender = showCustomTeams
    ctx.resetPage()
    panel("Loading custom-team tools...", {}, button("cancel", "commandNodeCancel", "Cancel"))
    local function finish(errorMessage)
        if errorMessage then
            notify(errorMessage, {1, 0.3, 0.3})
            ctx.showTeams()
            return
        end
        renderCustomTeams()
    end
    if ctx.getLoaderScript() then
        loadWeaponRules(finish)
        return
    end
    ctx.requestText(ctx.loaderUrl, function(loader, errorMessage)
        if not ctx.compatibleLoader(loader) then
            finish(errorMessage or "The published model loader is incompatible.")
            return
        end
        ctx.setLoaderScript(loader)
        loadWeaponRules(finish)
    end)
end

function commandNodeChooseSavedCustom(player, _, id)
    if not isSessionPlayer(player) or panelRender ~= renderCustomTeams then return end
    local index = tonumber(id:match("^saved_custom_(%d+)$"))
    local team = index and savedCustomTeams[index]
    if team and validSavedCustomTeam(team) then ctx.enterRoster(team) end
end

function commandNodeCustomBack(player)
    if not isSessionPlayer(player) then return end
    customDraft, panelRender = nil, nil
    ctx.showTeams()
end

local function showCustomTeamSetup()
    panelRender = showCustomTeamSetup
    panel("Create custom team", {
        customInput("custom_team_name", "Team name", "For example: My Kill Team"),
        customInput("custom_team_count", "Operatives", "1-24"),
    }, button("custom_begin", "commandNodeCustomBegin", "Continue", GREEN)
        .. button("custom_back", "commandNodeCustomBack", "Back")
        .. button("custom_cancel", "commandNodeCancel", "Cancel"))
end

local showCustomProfile, showCustomWeapons, showWeaponEditor, showWeaponRules
local showAbilities, showActions

function commandNodeCustomNew(player)
    if not isSessionPlayer(player) or panelRender ~= renderCustomTeams then return end
    customDraft = {values = {}, operatives = {}, customRules = {}}
    go(showCustomTeamSetup)
end

function commandNodeCustomInput(player, value, id)
    if not isSessionPlayer(player) or not customDraft or type(id) ~= "string"
        or not id:match("^custom_[%w_]+$") then return end
    local ruleIndex = tonumber(id:match("^custom_rx_(%d+)$"))
    if ruleIndex then
        local name = customDraft.ruleNames and customDraft.ruleNames[ruleIndex]
        if name and customDraft.editor then customDraft.editor.values[name] = value or "" end
        return
    end
    customDraft.values[id] = value or ""
end

function commandNodeCustomBegin(player)
    if not isSessionPlayer(player) or panelRender ~= showCustomTeamSetup then return end
    local name = customTrim(customValue("custom_team_name"))
    local count = wholeNumber(customValue("custom_team_count"), 1, 24)
    if name == "" or #name > 40 then notify("Enter a team name of 1-40 characters."); return end
    if not count then notify("Enter a whole number of operatives from 1 to 24."); return end
    for _, team in ipairs(savedCustomTeams) do
        if team.name:lower() == name:lower() then notify("A saved custom team already uses that name."); return end
    end
    if #savedCustomTeams >= 20 then notify("This node can store up to 20 custom teams."); return end
    customDraft.name, customDraft.count, customDraft.current = name, count, 1
    if #customDraft.operatives > count then
        for index = #customDraft.operatives, count + 1, -1 do customDraft.operatives[index] = nil end
    end
    go(showCustomProfile)
end

-- ── Profile ──────────────────────────────────────────────────────────────

local PROFILE_FIELDS = {"custom_op_name", "custom_apl", "custom_move", "custom_save", "custom_wounds",
    "custom_base", "custom_keywords"}
local ENTRY_FIELDS = {"custom_ability_name", "custom_ability_text", "custom_action_name", "custom_action_text"}

-- Fill the profile fields from an operative already built (or clear them).
local function loadProfile(operative)
    clearValues(PROFILE_FIELDS)
    clearValues(ENTRY_FIELDS)
    if not operative then return end
    local values, stats = customDraft.values, operative.stats
    values.custom_op_name = operative.name
    values.custom_apl, values.custom_move = tostring(stats.APL), tostring(stats.Move)
    values.custom_save, values.custom_wounds = tostring(stats.Save), tostring(stats.Wounds)
    values.custom_base, values.custom_keywords = stats.Base, table.concat(operative.keywords, ", ")
end

showCustomProfile = function()
    panelRender = showCustomProfile
    local first = customDraft.current == 1
    panel("Operative " .. customDraft.current .. " of " .. customDraft.count .. ": profile", {
        customInput("custom_op_name", "Operative name", "Name shown on the model"),
        customInput("custom_apl", "APL", "For example: 2"),
        customInput("custom_move", "Move (inches)", "For example: 6"),
        customInput("custom_save", "Save", "For example: 3 (for 3+)"),
        customInput("custom_wounds", "Wounds", "For example: 8"),
        customInput("custom_base", "Base (mm)", "32 or 60x35"),
        customInput("custom_keywords", "Keywords", "Comma-separated; e.g. MOUNTED"),
    }, button("custom_profile_back", "commandNodeCustomProfileBack", first and "Team" or "Previous operative")
        .. button("custom_profile_next", "commandNodeCustomProfileNext", "Next: weapons", GREEN)
        .. button("custom_cancel", "commandNodeCancel", "Cancel"))
end

function commandNodeCustomProfileBack(player)
    if not isSessionPlayer(player) or panelRender ~= showCustomProfile then return end
    if customDraft.current == 1 then go(showCustomTeamSetup); return end
    customDraft.current = customDraft.current - 1
    loadProfile(currentOperative())
    go(showActions)
end

local function validCustomBase(raw)
    local width, depth = tostring(raw or ""):match("^%s*(%d+%.?%d*)%s*[xX]%s*(%d+%.?%d*)%s*$")
    if not width then width = tostring(raw or ""):match("^%s*(%d+%.?%d*)%s*$"); depth = width end
    width, depth = tonumber(width), tonumber(depth)
    return width and depth and width >= 10 and width <= 120 and depth >= 10 and depth <= 120
end

function commandNodeCustomProfileNext(player)
    if not isSessionPlayer(player) or panelRender ~= showCustomProfile then return end
    local values = customDraft.values
    local name = customTrim(values.custom_op_name)
    local apl, move = wholeNumber(values.custom_apl, 1, 6), tonumber(customTrim(values.custom_move))
    local save, wounds = diceTarget(values.custom_save), wholeNumber(values.custom_wounds, 1, 50)
    local base = customTrim(values.custom_base)
    if name == "" or #name > 50 then notify("Enter an operative name of 1-50 characters."); return end
    if not apl then notify("APL must be a whole number from 1 to 6."); return end
    if not move or move <= 0 or move > 12 then notify("Move must be greater than 0 and no more than 12 inches."); return end
    if not save then notify("Save must be 2 to 6 (for example 3 for 3+)."); return end
    if not wounds then notify("Wounds must be a whole number from 1 to 50."); return end
    if not validCustomBase(base) then notify("Base must be 10-120 mm (for example 32 or 60x35)."); return end
    local keywords, seen = {}, {}
    for keyword in tostring(values.custom_keywords or ""):gmatch("[^,]+") do
        keyword = customTrim(keyword)
        if keyword ~= "" and keyword:lower() ~= "operative" and not seen[keyword:lower()] then
            if #keyword > 30 or #keywords >= 12 then
                notify("Use at most 12 keywords, each no longer than 30 characters.")
                return
            end
            keywords[#keywords + 1] = keyword
            seen[keyword:lower()] = true
        end
    end
    local previous = currentOperative()
    customDraft.operatives[customDraft.current] = {
        name = name, stats = {APL = apl, Move = move, Save = save, Wounds = wounds, Base = base},
        keywords = keywords, weapons = previous and previous.weapons or {},
        abilities = previous and previous.abilities or {}, actions = previous and previous.actions or {},
    }
    go(showCustomWeapons)
end

-- ── Weapons ──────────────────────────────────────────────────────────────

local WEAPON_FIELDS = {"custom_weapon_name", "custom_weapon_range", "custom_weapon_atk",
    "custom_weapon_hit", "custom_weapon_normal", "custom_weapon_crit", "custom_rule_name", "custom_rule_text"}

local function weaponLine(weapon)
    local stats = weapon.stats
    return (weapon.type == "melee" and "[M] " or "[R] ") .. short(weapon.name, 30) .. "   ATK " .. stats.ATK
        .. " | HIT " .. stats.HIT .. " | DMG " .. stats.DMG
        .. "\n" .. (stats.WR ~= "" and short(stats.WR, 70) or "No weapon rules")
end

showCustomWeapons = function()
    panelRender = showCustomWeapons
    local operative = currentOperative()
    local rows = {}
    for index, weapon in ipairs(operative.weapons) do
        rows[#rows + 1] = itemRow(weaponLine(weapon),
            smallButton("custom_wedit_" .. index, "commandNodeCustomEditWeapon", "Edit", 70)
            .. smallButton("custom_wdel_" .. index, "commandNodeCustomRemoveWeapon", "Remove", 90), true)
    end
    if #rows == 0 then rows[1] = textRow("No weapons yet. Add each ranged and melee weapon.") end
    rows[#rows + 1] = button("custom_weapon_new", "commandNodeCustomNewWeapon", "+ Add weapon")
    panel("Weapons: " .. operative.name, rows,
        button("custom_weapons_back", "commandNodeCustomWeaponsBack", "Profile")
        .. button("custom_weapons_next", "commandNodeCustomWeaponsDone", "Next: abilities", GREEN)
        .. button("custom_cancel", "commandNodeCancel", "Cancel"))
end

function commandNodeCustomWeaponsBack(player)
    if isSessionPlayer(player) and panelRender == showCustomWeapons then go(showCustomProfile) end
end

function commandNodeCustomWeaponsDone(player)
    if isSessionPlayer(player) and panelRender == showCustomWeapons then go(showAbilities) end
end

local function openEditor(index)
    local weapon = index and currentOperative().weapons[index]
    local builder = weapon and weapon.builder or {}
    customDraft.editor = {index = index, type = weapon and weapon.type or "ranged", rules = {}, values = {}}
    clearValues(WEAPON_FIELDS)
    if weapon then
        local values = customDraft.values
        values.custom_weapon_name, values.custom_weapon_atk = weapon.name, weapon.stats.ATK
        values.custom_weapon_hit = (weapon.stats.HIT:gsub("%+", ""))
        values.custom_weapon_normal, values.custom_weapon_crit = weapon.stats.DMG:match("^(%d+)/(%d+)$")
        values.custom_weapon_range = builder.range and tostring(builder.range) or ""
        for name, value in pairs(builder.rules or {}) do
            customDraft.editor.rules[name] = true
            if value ~= true then customDraft.editor.values[name] = tostring(value) end
        end
    end
    go(showWeaponEditor)
end

function commandNodeCustomNewWeapon(player)
    if not isSessionPlayer(player) or panelRender ~= showCustomWeapons then return end
    if #currentOperative().weapons >= 20 then notify("An operative can have at most 20 weapons."); return end
    openEditor(nil)
end

function commandNodeCustomEditWeapon(player, _, id)
    if not isSessionPlayer(player) or panelRender ~= showCustomWeapons then return end
    local index = tonumber(tostring(id):match("^custom_wedit_(%d+)$"))
    if index and currentOperative().weapons[index] then openEditor(index) end
end

function commandNodeCustomRemoveWeapon(player, _, id)
    if not isSessionPlayer(player) or panelRender ~= showCustomWeapons then return end
    local index = tonumber(tostring(id):match("^custom_wdel_(%d+)$"))
    local weapons = currentOperative().weapons
    if index and weapons[index] then table.remove(weapons, index) end
    showCustomWeapons()
end

local function customRuleText(name)
    for _, rule in ipairs(customDraft.customRules) do
        if rule.name == name then return rule.text end
    end
end

-- "Accurate x" + 1 -> "Accurate 1"; "Lethal x+" + 5 -> "Lethal 5+"; "Torrent x" + 2 -> Torrent 2"
local function formatRule(name, value)
    local base = name:gsub(" x%+?$", "")
    if base == name then return name end
    if name:match(" x%+$") then return base .. " " .. value .. "+" end
    if DISTANCE_RULES[base] then return base .. " " .. value .. '"' end
    return base .. " " .. value
end

local function sortedSelectedRules(editor)
    local names = {}
    for name, selected in pairs(editor.rules) do
        if selected then names[#names + 1] = name end
    end
    table.sort(names, function(left, right) return left:lower() < right:lower() end)
    return names
end

local function rulesSummary(editor)
    local parts = {}
    for _, name in ipairs(sortedSelectedRules(editor)) do
        local value = customTrim(editor.values[name])
        parts[#parts + 1] = formatRule(name, value ~= "" and value or "x")
    end
    return #parts > 0 and table.concat(parts, ", ") or "none"
end

showWeaponEditor = function()
    panelRender = showWeaponEditor
    local editor = customDraft.editor
    local ranged = editor.type == "ranged"
    local rows = {
        customInput("custom_weapon_name", "Weapon name", "For example: Bolt pistol"),
        '<HorizontalLayout preferredHeight="40" flexibleHeight="0" spacing="8" childForceExpandWidth="false" childForceExpandHeight="false" childAlignment="MiddleLeft">'
            .. '<Text preferredWidth="160" flexibleWidth="0" fontSize="16" alignment="MiddleLeft" color="#FFFFFF">Type</Text>'
            .. smallButton("custom_wtype_ranged", "commandNodeCustomWeaponType", "Ranged", 140, ranged and GREEN or nil)
            .. smallButton("custom_wtype_melee", "commandNodeCustomWeaponType", "Melee", 140, not ranged and GREEN or nil)
            .. '</HorizontalLayout>',
    }
    if ranged then
        rows[#rows + 1] = customInput("custom_weapon_range", "Range limit (in)", 'Optional; 8 adds Range 8"')
    end
    rows[#rows + 1] = customInput("custom_weapon_atk", "Attacks", "For example: 4")
    rows[#rows + 1] = customInput("custom_weapon_hit", "Hit", "For example: 3 (for 3+)")
    rows[#rows + 1] = customInput("custom_weapon_normal", "Normal damage", "For example: 3")
    rows[#rows + 1] = customInput("custom_weapon_crit", "Critical damage", "For example: 4")
    rows[#rows + 1] = itemRow(short("Weapon rules: " .. rulesSummary(editor), 58),
        smallButton("custom_wrules", "commandNodeCustomShowRules", "Choose rules", 140))
    panel(editor.index and "Edit weapon" or "Add weapon", rows,
        button("custom_weapon_save", "commandNodeCustomSaveWeapon", "Save weapon", GREEN)
        .. button("custom_weapon_back", "commandNodeCustomWeaponBack", "Back (discard)"))
end

function commandNodeCustomWeaponType(player, _, id)
    if not isSessionPlayer(player) or panelRender ~= showWeaponEditor then return end
    customDraft.editor.type = id == "custom_wtype_melee" and "melee" or "ranged"
    showWeaponEditor()
end

function commandNodeCustomWeaponBack(player)
    if not isSessionPlayer(player) or panelRender ~= showWeaponEditor then return end
    customDraft.editor = nil
    go(showCustomWeapons)
end

function commandNodeCustomSaveWeapon(player)
    if not isSessionPlayer(player) or panelRender ~= showWeaponEditor then return end
    local values, editor = customDraft.values, customDraft.editor
    local name = customTrim(values.custom_weapon_name)
    local attacks = wholeNumber(values.custom_weapon_atk, 1, 20)
    local hit = diceTarget(values.custom_weapon_hit)
    local normal, critical = wholeNumber(values.custom_weapon_normal, 0, 20), wholeNumber(values.custom_weapon_crit, 0, 20)
    local rangeText = customTrim(values.custom_weapon_range)
    local range = editor.type == "ranged" and rangeText ~= "" and wholeNumber(rangeText, 1, 36)
    if name == "" or #name > 60 then notify("Enter a weapon name of 1-60 characters."); return end
    if not attacks then notify("Attacks must be a whole number from 1 to 20."); return end
    if not hit then notify("Hit must be 2 to 6 (for example 3 for 3+)."); return end
    if not normal or not critical then notify("Enter normal and critical damage as whole numbers (0-20)."); return end
    if editor.type == "ranged" and rangeText ~= "" and not range then
        notify("Range limit must be a whole number of inches from 1 to 36, or empty."); return
    end
    local parts, rules, builder = {}, {}, {rules = {}, range = range or nil}
    if range then
        parts[1] = 'Range ' .. range .. '"'
        rules["Range x"] = KNOWN_WEAPON_RULES["Range x"]
    end
    for _, ruleName in ipairs(sortedSelectedRules(editor)) do
        local value = true
        if ruleName:match(" x%+?$") then
            local low, high = 1, 12
            if ruleName:match(" x%+$") then low, high = 2, 6 end
            value = wholeNumber(editor.values[ruleName], low, high)
            if not value then
                notify(ruleName .. " needs a value from " .. low .. " to " .. high .. " (Choose rules).")
                return
            end
        end
        parts[#parts + 1] = formatRule(ruleName, value)
        rules[ruleName] = KNOWN_WEAPON_RULES[ruleName] or customRuleText(ruleName)
        builder.rules[ruleName] = value
    end
    local weapon = {
        name = name, type = editor.type, weapon_rules = rules, builder = builder,
        stats = {ATK = tostring(attacks), HIT = hit .. "+", DMG = normal .. "/" .. critical,
            WR = table.concat(parts, ", ")},
    }
    local weapons = currentOperative().weapons
    weapons[editor.index or #weapons + 1] = weapon
    customDraft.editor = nil
    clearValues(WEAPON_FIELDS)
    go(showCustomWeapons)
end

-- Known rules (Range is the range-limit field) + this team's custom rules.
local function ruleNames()
    local names = {}
    for name in pairs(KNOWN_WEAPON_RULES) do
        if name ~= "Range x" then names[#names + 1] = name end
    end
    for _, rule in ipairs(customDraft.customRules) do names[#names + 1] = rule.name end
    table.sort(names, function(left, right) return left:lower() < right:lower() end)
    return names
end

function commandNodeCustomShowRules(player)
    if isSessionPlayer(player) and panelRender == showWeaponEditor then go(showWeaponRules) end
end

showWeaponRules = function()
    panelRender = showWeaponRules
    local editor = customDraft.editor
    customDraft.ruleNames = ruleNames()
    local rows, groups, cells = {}, {}, {}
    for index, name in ipairs(customDraft.ruleNames) do
        local selected = editor.rules[name] == true
        local label = (selected and "[x] " or "[  ] ") .. name
        local cell = string.format('<Button id="custom_rule_%d" onClick="commandNodeCustomToggleRule" flexibleWidth="1" '
            .. 'minHeight="34" preferredHeight="34" fontSize="15" colors="%s|#56686D|#293336|#333333" textColor="#FFFFFF">%s</Button>',
            index, selected and GREEN or "#34454A", xmlEscape(label))
        if name:match(" x%+?$") then
            cell = cell .. '<InputField id="custom_rx_' .. index .. '" onValueChanged="commandNodeCustomInput" text="'
                .. xmlEscape(editor.values[name] or "") .. '" placeholder="x" preferredWidth="60" flexibleWidth="0" '
                .. 'preferredHeight="34" fontSize="16"></InputField>'
        end
        cells[#cells + 1] = '<HorizontalLayout preferredWidth="300" flexibleWidth="1" spacing="4" childForceExpandWidth="false" '
            .. 'childForceExpandHeight="false" childAlignment="MiddleLeft">' .. cell .. '</HorizontalLayout>'
    end
    -- Two rules per row keeps the list to a couple of pages.
    for index = 1, #cells, 2 do
        rows[#rows + 1] = '<HorizontalLayout preferredHeight="40" flexibleHeight="0" spacing="8" childForceExpandWidth="true" '
            .. 'childForceExpandHeight="false" childAlignment="MiddleLeft">' .. cells[index]
            .. (cells[index + 1] or '<Text preferredWidth="300" flexibleWidth="1"></Text>') .. '</HorizontalLayout>'
    end
    groups[#rows + 1] = 4
    rows[#rows + 1] = textRow("Not in the list? Add a custom rule for this team:", "#FFFFFF")
    rows[#rows + 1] = customInput("custom_rule_name", "Rule name", "Name")
    rows[#rows + 1] = customInput("custom_rule_text", "Rule text", "What the rule does")
    rows[#rows + 1] = button("custom_rule_add", "commandNodeCustomAddRule", "+ Add custom rule")
    panel("Weapon rules: " .. rulesSummary(editor), rows,
        button("custom_rule_done", "commandNodeCustomRulesDone", "Done", GREEN), groups)
end

function commandNodeCustomToggleRule(player, _, id)
    if not isSessionPlayer(player) or panelRender ~= showWeaponRules then return end
    local index = tonumber(tostring(id):match("^custom_rule_(%d+)$"))
    local name = index and customDraft.ruleNames[index]
    if not name then return end
    customDraft.editor.rules[name] = not customDraft.editor.rules[name]
    showWeaponRules()
end

function commandNodeCustomAddRule(player)
    if not isSessionPlayer(player) or panelRender ~= showWeaponRules then return end
    local name, text = customTrim(customValue("custom_rule_name")), customTrim(customValue("custom_rule_text"))
    if name == "" or #name > 60 or text == "" or #text > 500 then
        notify("Enter a custom rule name (1-60 characters) and text (1-500 characters).")
        return
    end
    if name:match(" x%+?$") or name:lower() == "range x" then
        notify("Custom rules can't end in x; write the value into the name (e.g. Shred 2).")
        return
    end
    for existing in pairs(KNOWN_WEAPON_RULES) do
        if existing:lower() == name:lower() then notify("That weapon rule already exists."); return end
    end
    for _, rule in ipairs(customDraft.customRules) do
        if rule.name:lower() == name:lower() then notify("That weapon rule already exists."); return end
    end
    customDraft.customRules[#customDraft.customRules + 1] = {name = name, text = text}
    customDraft.editor.rules[name] = true
    clearValues({"custom_rule_name", "custom_rule_text"})
    showWeaponRules()
end

function commandNodeCustomRulesDone(player)
    if isSessionPlayer(player) and panelRender == showWeaponRules then go(showWeaponEditor) end
end

-- ── Abilities and actions ────────────────────────────────────────────────

local ENTRY_KINDS = {
    ability = {list = "abilities", title = "Abilities", singular = "ability"},
    action = {list = "actions", title = "Unique actions", singular = "action"},
}

local function entryRows(kind)
    local info = ENTRY_KINDS[kind]
    local rows = {}
    for index, entry in ipairs(currentOperative()[info.list]) do
        rows[#rows + 1] = itemRow(entry.name .. "\n" .. short(entry.text, 90),
            smallButton("custom_" .. kind .. "_del_" .. index, "commandNodeCustomRemoveEntry", "Remove", 90), true)
    end
    if #rows == 0 then rows[1] = textRow("No " .. info.list .. " yet (optional).") end
    rows[#rows + 1] = customInput("custom_" .. kind .. "_name", info.title:gsub("s$", "") .. " name", "Name")
    rows[#rows + 1] = customInput("custom_" .. kind .. "_text", "Text", "What it does")
    rows[#rows + 1] = button("custom_" .. kind .. "_add", "commandNodeCustomAddEntry", "+ Add " .. info.singular)
    return rows
end

-- Adds the typed entry; true when added or nothing was typed.
local function addEntry(kind)
    local info = ENTRY_KINDS[kind]
    local nameId, textId = "custom_" .. kind .. "_name", "custom_" .. kind .. "_text"
    local name, text = customTrim(customValue(nameId)), customTrim(customValue(textId))
    if name == "" and text == "" then return true end
    if name == "" or #name > 60 or text == "" or #text > 500 then
        notify("Enter the " .. info.singular .. " name (1-60 characters) and text (1-500 characters).")
        return false
    end
    local list = currentOperative()[info.list]
    if #list >= 20 then notify("An operative can have at most 20 " .. info.list .. "."); return false end
    list[#list + 1] = {name = name, text = text}
    clearValues({nameId, textId})
    return true
end

showAbilities = function()
    panelRender = showAbilities
    panel("Abilities: " .. currentOperative().name, entryRows("ability"),
        button("custom_abilities_back", "commandNodeCustomAbilitiesBack", "Weapons")
        .. button("custom_abilities_next", "commandNodeCustomAbilitiesNext", "Next: actions", GREEN)
        .. button("custom_cancel", "commandNodeCancel", "Cancel"))
end

showActions = function()
    panelRender = showActions
    local last = customDraft.current == customDraft.count
    panel("Unique actions: " .. currentOperative().name, entryRows("action"),
        button("custom_actions_back", "commandNodeCustomActionsBack", "Abilities")
        .. button("custom_details_next", "commandNodeCustomFinishOperative",
            last and "Save custom team" or "Next operative", GREEN)
        .. button("custom_cancel", "commandNodeCancel", "Cancel"))
end

local function entryKindForScreen()
    if panelRender == showAbilities then return "ability" end
    if panelRender == showActions then return "action" end
end

function commandNodeCustomAddEntry(player)
    local kind = entryKindForScreen()
    if not isSessionPlayer(player) or not kind then return end
    if customTrim(customValue("custom_" .. kind .. "_name")) == ""
        and customTrim(customValue("custom_" .. kind .. "_text")) == "" then
        notify("Enter the " .. ENTRY_KINDS[kind].singular .. " name and text first.")
        return
    end
    if addEntry(kind) then panelRender() end
end

function commandNodeCustomRemoveEntry(player, _, id)
    local kind = entryKindForScreen()
    if not isSessionPlayer(player) or not kind then return end
    local index = tonumber(tostring(id):match("^custom_" .. kind .. "_del_(%d+)$"))
    local list = currentOperative()[ENTRY_KINDS[kind].list]
    if index and list[index] then table.remove(list, index) end
    panelRender()
end

function commandNodeCustomAbilitiesBack(player)
    if isSessionPlayer(player) and panelRender == showAbilities then go(showCustomWeapons) end
end

function commandNodeCustomAbilitiesNext(player)
    if not isSessionPlayer(player) or panelRender ~= showAbilities then return end
    if addEntry("ability") then go(showActions) end
end

function commandNodeCustomActionsBack(player)
    if isSessionPlayer(player) and panelRender == showActions then go(showAbilities) end
end

function commandNodeCustomFinishOperative(player)
    if not isSessionPlayer(player) or panelRender ~= showActions then return end
    if not addEntry("action") then return end
    if customDraft.current < customDraft.count then
        customDraft.current = customDraft.current + 1
        loadProfile(currentOperative())
        go(showCustomProfile)
        return
    end
    if #savedCustomTeams >= 20 then notify("This node can store up to 20 custom teams."); return end
    local team = {name = customDraft.name, operatives = customDraft.operatives}
    if not validSavedCustomTeam(team) then
        notify("The custom team data is incomplete; check each operative.", {1, 0.3, 0.3})
        return
    end
    local saved, errorMessage = ctx.saveTeam(team)
    if not saved then notify(errorMessage or "Could not save this custom team.", {1, 0.3, 0.3}); return end
    customDraft, panelRender = nil, nil
    notify("Custom team saved on this node.", {0.3, 1, 0.5})
    ctx.enterRoster(team)
end

return function(context)
    ctx = context
    savedCustomTeams = context.savedCustomTeams
    return {
        cancel = function() customDraft, panelRender = nil, nil end,
        showTeams = showCustomTeams,
    }
end
