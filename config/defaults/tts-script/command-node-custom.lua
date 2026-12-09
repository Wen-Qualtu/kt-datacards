-- Custom-team builder for the Command Node. Published inside node.lua as the
-- KT_CUSTOM_TEAM_BUILDER function (TTS has no load()); returns a factory that
-- takes the node's context (panel helpers, saved teams, save/roster callbacks).
local ctx, customDraft, savedCustomTeams, KNOWN_WEAPON_RULES, RULE_TYPES
local panelRender
local GREEN = "#237A60"
local ROW_HEIGHT = 40
-- Rules whose x is a distance, written with an inch mark (Range 8").
local DISTANCE_RULES = {Blast = true, Torrent = true, Range = true}

local function panel(title, rows, footer, rowGroups, controls, controlsHeight, extend)
    ctx.setRender(panelRender)
    return ctx.panel(title, rows, footer, ROW_HEIGHT, rowGroups, controls, controlsHeight, extend)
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
-- A section heading on the loadout page, with its add button.
local function sectionRow(title, buttons)
    return '<HorizontalLayout preferredHeight="40" flexibleHeight="0" spacing="6" padding="6 0 0 0" childForceExpandWidth="false" '
        .. 'childForceExpandHeight="false" childAlignment="MiddleLeft" color="#237A6055">'
        .. '<Text flexibleWidth="1" preferredHeight="38" fontSize="17" fontStyle="Bold" alignment="MiddleLeft" color="#FFFFFF">'
        .. xmlEscape(title) .. '</Text>' .. buttons .. '</HorizontalLayout>'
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

-- ── Weapons from their parts (editor + team codes) ───────────────────────

-- "Accurate x" + 1 -> "Accurate 1"; "Lethal x+" + 5 -> "Lethal 5+"; "Torrent x" + 2 -> Torrent 2"
local function formatRule(name, value)
    local base = name:gsub(" x%+?$", "")
    if base == name then return name end
    if name:match(" x%+$") then return base .. " " .. value .. "+" end
    if DISTANCE_RULES[base] then return base .. " " .. value .. '"' end
    return base .. " " .. value
end

-- "[1E87FF]R[-] Gun" / "(M) Gun" / "[R] Gun" -> "Gun", "ranged" / "melee" (nil when unmarked).
-- Names never keep the prefix: it is added from the weapon type when applied.
-- Repeated prefixes (from older edits) are all removed; the innermost one is the original type.
local function splitWeaponName(raw)
    local name, kind = customTrim(raw), nil
    while true do
        local letter, rest = name:match("^%[%x%x%x%x%x%x%]([RrMm])%[%-%]%s*(.*)$")
        if not letter then letter, rest = name:match("^%(%s*([RrMm])%s*%)%s*(.*)$") end
        if not letter then letter, rest = name:match("^%[([RrMm])%]%s*(.*)$") end
        if not letter then break end
        kind = letter:upper() == "M" and "melee" or "ranged"
        name = rest
    end
    return name, kind
end

-- spec: name, type, attacks, hit, normal, critical, range (or nil),
-- rules = {{name, value (number for "x" rules), text (custom rules)}}.
-- Returns the weapon, or nil and the reason.
local function buildWeapon(spec)
    local parts, rules, builder = {}, {}, {rules = {}, range = spec.range}
    if spec.range then
        parts[1] = 'Range ' .. spec.range .. '"'
        rules["Range x"] = KNOWN_WEAPON_RULES["Range x"]
    end
    local sorted = {}
    for _, rule in ipairs(spec.rules) do sorted[#sorted + 1] = rule end
    table.sort(sorted, function(left, right) return left.name:lower() < right.name:lower() end)
    for _, rule in ipairs(sorted) do
        local value = true
        if rule.name:match(" x%+?$") then
            local low, high = 1, 12
            if rule.name:match(" x%+$") then low, high = 2, 6 end
            value = wholeNumber(rule.value, low, high)
            if not value then return nil, rule.name .. " needs a value from " .. low .. " to " .. high .. "." end
        end
        local text = KNOWN_WEAPON_RULES[rule.name] or rule.text
        if type(text) ~= "string" or text == "" then return nil, "Unknown weapon rule: " .. rule.name end
        parts[#parts + 1] = formatRule(rule.name, value)
        rules[rule.name] = text
        builder.rules[rule.name] = value
    end
    return {
        name = (splitWeaponName(spec.name)), type = spec.type, weapon_rules = rules, builder = builder,
        stats = {ATK = tostring(spec.attacks), HIT = spec.hit .. "+", DMG = spec.normal .. "/" .. spec.critical,
            WR = table.concat(parts, ", ")},
    }
end

-- ── Team codes (export / import) ─────────────────────────────────────────
-- A code is "KTCT2:" + LZW-compressed compact JSON, packed 6 bits per
-- character. Compact JSON = arrays, not named fields; rule texts, WR text and
-- the editor state are rebuilt on import, so only custom rule texts travel.
--   team   {2, name, {operative...}}
--   op     {name, APL, Move, Save, Wounds, Base, {keyword...}, {weapon...}, {{name, text}...}, {{name, text}...}}
--   weapon {name, melee 0/1, ATK, HIT, normal, critical, range (0 = none), {{rule, value, text?}...}}

local CODE_PREFIX = "KTCT2:"
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local B64_INDEX = {}
for index = 1, 64 do B64_INDEX[B64:byte(index)] = index - 1 end
local LZW_LIMIT = 65536

local function lzwWidth(size)
    local width = 9
    while size > 2 ^ width and width < 16 do width = width + 1 end
    return width
end

-- Dictionary keys are numbers (code * 256 + next byte), not strings: faster,
-- and no string-key hashing to depend on. Input must be bytes < 256 (toAscii).
local function compress(text)
    local children, nextCode = {}, 256
    local out, bits, count = {}, 0, 0
    local function emit(code, width)
        bits, count = bits * 2 ^ width + code, count + width
        while count >= 6 do
            count = count - 6
            local digit = math.floor(bits / 2 ^ count)
            bits = bits - digit * 2 ^ count
            out[#out + 1] = B64:sub(digit + 1, digit + 1)
        end
    end
    local word = nil
    for index = 1, #text do
        local byte = text:byte(index)
        if word == nil then
            word = byte
        else
            local key = word * 256 + byte
            local child = children[key]
            if child then
                word = child
            else
                emit(word, lzwWidth(nextCode))
                if nextCode < LZW_LIMIT then
                    children[key] = nextCode
                    nextCode = nextCode + 1
                end
                word = byte
            end
        end
    end
    if word then emit(word, lzwWidth(nextCode)) end
    if count > 0 then
        local digit = bits * 2 ^ (6 - count)
        out[#out + 1] = B64:sub(digit + 1, digit + 1)
    end
    return table.concat(out)
end

-- Byte loop, no whole-text patterns (MoonSharp: "pattern too complex").
local function decompress(code)
    local dictionary, nextCode = {}, 256
    for value = 0, 255 do dictionary[value] = string.char(value) end
    local bits, count, index = 0, 0, 1
    local function read(width)
        while count < width do
            local byte = code:byte(index)
            if not byte then return nil end
            index = index + 1
            local digit = B64_INDEX[byte]
            if digit then
                bits, count = bits * 64 + digit, count + 6
            elseif byte ~= 32 and byte ~= 9 and byte ~= 10 and byte ~= 13 then
                return false
            end
        end
        count = count - width
        local value = math.floor(bits / 2 ^ count)
        bits = bits - value * 2 ^ count
        return value
    end
    local first = read(9)
    if not first or not dictionary[first] then return nil end
    local out, word = {dictionary[first]}, dictionary[first]
    while true do
        local value = read(lzwWidth(nextCode + 1))
        if value == false then return nil end
        if value == nil then break end
        local entry = dictionary[value]
        if not entry then
            if value ~= nextCode then return nil end
            entry = word .. word:sub(1, 1)
        end
        out[#out + 1] = entry
        -- Two statements: in a multiple assignment the key may be read after nextCode changed.
        if nextCode < LZW_LIMIT then
            dictionary[nextCode] = word .. entry:sub(1, 1)
            nextCode = nextCode + 1
        end
        word = entry
    end
    return table.concat(out)
end

-- Non-ASCII characters (and ~) become ~XXXX before compressing: TTS strings are
-- UTF-16 characters, not bytes, and the LZW dictionary starts with 256 codes.
local function toAscii(text)
    local out = {}
    for index = 1, #text do
        local byte = text:byte(index)
        if byte >= 128 or byte == 126 then
            out[#out + 1] = string.format("~%04x", byte)
        else
            out[#out + 1] = text:sub(index, index)
        end
    end
    return table.concat(out)
end

local function fromAscii(text)
    local out, index = {}, 1
    while index <= #text do
        local char = text:sub(index, index)
        if char == "~" then
            local code = tonumber(text:sub(index + 1, index + 4), 16)
            if not code then return nil end
            out[#out + 1] = string.char(code)
            index = index + 5
        else
            out[#out + 1] = char
            index = index + 1
        end
    end
    return table.concat(out)
end

local function exportCode(team)
    local operatives = {}
    for _, operative in ipairs(team.operatives) do
        local weapons, abilities, actions = {}, {}, {}
        for _, weapon in ipairs(operative.weapons) do
            local builder, rules = weapon.builder or {}, {}
            for name, value in pairs(builder.rules or {}) do
                local rule = {name, value == true and 0 or value}
                if not KNOWN_WEAPON_RULES[name] then rule[3] = weapon.weapon_rules[name] end
                rules[#rules + 1] = rule
            end
            local normal, critical = weapon.stats.DMG:match("^(%d+)/(%d+)$")
            weapons[#weapons + 1] = {weapon.name, weapon.type == "melee" and 1 or 0, tonumber(weapon.stats.ATK),
                tonumber((weapon.stats.HIT:gsub("%+", ""))), tonumber(normal), tonumber(critical),
                builder.range or 0, rules}
        end
        for _, entry in ipairs(operative.abilities) do abilities[#abilities + 1] = {entry.name, entry.text} end
        for _, entry in ipairs(operative.actions) do actions[#actions + 1] = {entry.name, entry.text} end
        local stats = operative.stats
        operatives[#operatives + 1] = {operative.name, stats.APL, stats.Move, stats.Save, stats.Wounds, stats.Base,
            operative.keywords, weapons, abilities, actions}
    end
    return CODE_PREFIX .. compress(toAscii(JSON.encode({2, team.name, operatives})))
end

local function shortString(value, limit)
    return type(value) == "string" and value ~= "" and #value <= limit
end

local function importEntries(list)
    if type(list) ~= "table" or #list > 20 then return nil end
    local entries = {}
    for _, entry in ipairs(list) do
        if type(entry) ~= "table" or not shortString(entry[1], 60) or not shortString(entry[2], 500) then return nil end
        entries[#entries + 1] = {name = entry[1], text = entry[2]}
    end
    return entries
end

local function importWeapon(data)
    if type(data) ~= "table" or not shortString(data[1], 60) or (data[2] ~= 0 and data[2] ~= 1)
        or type(data[8]) ~= "table" or #data[8] > 20 then return nil end
    local ranged = data[2] == 0
    local spec = {name = data[1], type = ranged and "ranged" or "melee", attacks = wholeNumber(data[3], 1, 20),
        hit = wholeNumber(data[4], 2, 6), normal = wholeNumber(data[5], 0, 20), critical = wholeNumber(data[6], 0, 20),
        rules = {}}
    local range = data[7] == 0 and 0 or wholeNumber(data[7], 1, 36)
    if not spec.attacks or not spec.hit or not spec.normal or not spec.critical or not range
        or (range > 0 and not ranged) then return nil end
    spec.range = range > 0 and range or nil
    for _, rule in ipairs(data[8]) do
        if type(rule) ~= "table" or not shortString(rule[1], 60) or type(rule[2]) ~= "number"
            or (rule[3] ~= nil and not shortString(rule[3], 500)) or rule[1] == "Range x" then return nil end
        spec.rules[#spec.rules + 1] = {name = rule[1], value = rule[2], text = rule[3]}
    end
    return buildWeapon(spec)
end

-- Returns the team from a code, or nil and the reason.
local function importCode(code)
    code = customTrim(code)
    if code:sub(1, #CODE_PREFIX) ~= CODE_PREFIX then return nil, "That is not a custom-team code (it starts with KTCT2:)." end
    if #code > 60000 then return nil, "That code is too long." end
    local data = decompress(code:sub(#CODE_PREFIX + 1))
    data = data and fromAscii(data)
    local ok, payload = pcall(function() return JSON.decode(data) end)
    if not data or not ok or type(payload) ~= "table" or payload[1] ~= 2 or not shortString(payload[2], 40)
        or type(payload[3]) ~= "table" then
        return nil, "The code is damaged; copy it again."
    end
    local team = {name = payload[2], operatives = {}}
    for _, op in ipairs(payload[3]) do
        if type(op) ~= "table" or not shortString(op[1], 50) or type(op[7]) ~= "table" or #op[7] > 12
            or type(op[8]) ~= "table" or #op[8] > 20 then
            return nil, "The code has invalid operative data."
        end
        local move = tonumber(op[3])
        local operative = {name = op[1], keywords = {}, weapons = {},
            stats = {APL = wholeNumber(op[2], 1, 6), Move = move, Save = wholeNumber(op[4], 2, 6),
                Wounds = wholeNumber(op[5], 1, 50), Base = op[6]},
            abilities = importEntries(op[9]), actions = importEntries(op[10])}
        if not operative.stats.APL or not move or move <= 0 or move > 12 or not operative.stats.Save
            or not operative.stats.Wounds or not shortString(op[6], 20)
            or not operative.abilities or not operative.actions then
            return nil, "The code has invalid operative data."
        end
        for _, keyword in ipairs(op[7]) do
            if not shortString(keyword, 30) then return nil, "The code has invalid keywords." end
            operative.keywords[#operative.keywords + 1] = keyword
        end
        for _, weaponData in ipairs(op[8]) do
            local weapon = importWeapon(weaponData)
            if not weapon then return nil, "The code has invalid weapon data." end
            operative.weapons[#operative.weapons + 1] = weapon
        end
        team.operatives[#team.operatives + 1] = operative
    end
    if not validSavedCustomTeam(team) then return nil, "The code is damaged; copy it again." end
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
        .. '" placeholder="Paste a KTCT2: code here" lineType="MultiLineNewline" characterLimit="0" '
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
        -- Which weapon types each rule appears on; without it every rule is shown.
        ctx.requestJson(ctx.ruleTypesUrl, function(types)
            if type(types) == "table" then
                RULE_TYPES = {}
                for name, list in pairs(types) do
                    if type(name) == "string" and type(list) == "table" then
                        RULE_TYPES[name] = {}
                        for _, kind in ipairs(list) do RULE_TYPES[name][kind] = true end
                    end
                end
            end
            done()
        end)
    end)
end

-- Downloads the model loader and the weapon rules once, then calls done().
local function ensureTools(done)
    ctx.resetPage()
    panel("Loading custom-team tools...", {}, button("cancel", "commandNodeCancel", "Cancel"))
    local function finish(errorMessage)
        if errorMessage then
            notify(errorMessage, {1, 0.3, 0.3})
            ctx.showTeams()
            return
        end
        done()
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

showCustomTeams = function()
    panelRender = showCustomTeams
    ensureTools(renderCustomTeams)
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

local showCustomProfile, showLoadout, showWeaponEditor, showWeaponRules
local showEntryForm, entrySectionRows, showEditTile
local ruleFits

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
    local first, editing = customDraft.current == 1, customDraft.editModel ~= nil
    panel(editing and "Edit model: profile"
        or "Operative " .. customDraft.current .. " of " .. customDraft.count .. ": profile", {
        customInput("custom_op_name", "Operative name", "Name shown on the model"),
        customInput("custom_apl", "APL", "For example: 2"),
        customInput("custom_move", "Move (inches)", "For example: 6"),
        customInput("custom_save", "Save", "For example: 3 (for 3+)"),
        customInput("custom_wounds", "Wounds", "For example: 8"),
        customInput("custom_base", "Base (mm)", "32 or 60x35"),
        customInput("custom_keywords", "Keywords", "Comma-separated; e.g. MOUNTED"),
    }, button("custom_profile_back", "commandNodeCustomProfileBack",
            editing and "Back" or (first and "Team" or "Previous operative"))
        .. button("custom_profile_next", "commandNodeCustomProfileNext", "Next: loadout", GREEN)
        .. button("custom_cancel", "commandNodeCancel", "Cancel"))
end

function commandNodeCustomProfileBack(player)
    if not isSessionPlayer(player) or panelRender ~= showCustomProfile then return end
    if customDraft.editModel then go(showEditTile); return end
    if customDraft.current == 1 then go(showCustomTeamSetup); return end
    customDraft.current = customDraft.current - 1
    loadProfile(currentOperative())
    go(showLoadout)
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
    go(showLoadout)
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

showLoadout = function()
    panelRender = showLoadout
    local operative = currentOperative()
    local last = customDraft.current == customDraft.count
    local rows = {sectionRow("Weapons", smallButton("custom_weapon_new", "commandNodeCustomNewWeapon", "+ Add weapon", 160))}
    for index, weapon in ipairs(operative.weapons) do
        rows[#rows + 1] = itemRow(weaponLine(weapon),
            smallButton("custom_wedit_" .. index, "commandNodeCustomEditWeapon", "Edit", 70)
            .. smallButton("custom_wdel_" .. index, "commandNodeCustomRemoveWeapon", "Remove", 90), true)
    end
    if #operative.weapons == 0 then rows[#rows + 1] = textRow("No weapons yet. Add each ranged and melee weapon.") end
    entrySectionRows("ability", rows)
    entrySectionRows("action", rows)
    panel(operative.name, rows,
        button("custom_weapons_back", "commandNodeCustomWeaponsBack", "Profile")
        .. button("custom_details_next", "commandNodeCustomFinishOperative",
            customDraft.editModel and "Apply to model" or (last and "Save custom team" or "Next operative"), GREEN)
        .. ((last and not customDraft.editModel)
            and button("custom_draft_export", "commandNodeCustomDraftExport", "Export") or "")
        .. button("custom_cancel", "commandNodeCancel", "Cancel"), nil, nil, nil, true)
end

-- Export the team being built (last operative, before saving); Back returns here.
local function showDraftExport()
    panelRender = showDraftExport
    panel("Export: " .. customDraft.name, {
        textRow("Click the code, press Ctrl+A then Ctrl+C, and keep it somewhere safe."),
        textRow("The team is not saved yet: go back and press Save custom team.", "#FFFFFF"),
    }, button("custom_draft_export_back", "commandNodeCustomDraftExportBack", "Back"), nil,
        codeBox("custom_code_out", customDraft.exportCode), 170)
end

function commandNodeCustomDraftExport(player)
    if not isSessionPlayer(player) or panelRender ~= showLoadout or customDraft.editModel then return end
    customDraft.exportCode = exportCode({name = customDraft.name, operatives = customDraft.operatives})
    customDraft.exportPage = ctx.getPage()
    go(showDraftExport)
end

function commandNodeCustomDraftExportBack(player)
    if not isSessionPlayer(player) or panelRender ~= showDraftExport then return end
    customDraft.exportCode = nil
    ctx.setPage(customDraft.exportPage or 1)
    showLoadout()
end

function commandNodeCustomWeaponsBack(player)
    if isSessionPlayer(player) and panelRender == showLoadout then go(showCustomProfile) end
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
    if not isSessionPlayer(player) or panelRender ~= showLoadout then return end
    if #currentOperative().weapons >= 20 then notify("An operative can have at most 20 weapons."); return end
    openEditor(nil)
end

function commandNodeCustomEditWeapon(player, _, id)
    if not isSessionPlayer(player) or panelRender ~= showLoadout then return end
    local index = tonumber(tostring(id):match("^custom_wedit_(%d+)$"))
    if index and currentOperative().weapons[index] then openEditor(index) end
end

function commandNodeCustomRemoveWeapon(player, _, id)
    if not isSessionPlayer(player) or panelRender ~= showLoadout then return end
    local index = tonumber(tostring(id):match("^custom_wdel_(%d+)$"))
    local weapons = currentOperative().weapons
    if index and weapons[index] then table.remove(weapons, index) end
    showLoadout()
end

local function customRuleText(name)
    for _, rule in ipairs(customDraft.customRules) do
        if rule.name == name then return rule.text end
    end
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
    local editor = customDraft.editor
    editor.type = id == "custom_wtype_melee" and "melee" or "ranged"
    for name in pairs(editor.rules) do
        if KNOWN_WEAPON_RULES[name] and not ruleFits(name, editor.type) then editor.rules[name] = nil end
    end
    showWeaponEditor()
end

function commandNodeCustomWeaponBack(player)
    if not isSessionPlayer(player) or panelRender ~= showWeaponEditor then return end
    customDraft.editor = nil
    go(showLoadout)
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
    local spec = {name = name, type = editor.type, attacks = attacks, hit = hit, normal = normal,
        critical = critical, range = range or nil, rules = {}}
    for _, ruleName in ipairs(sortedSelectedRules(editor)) do
        spec.rules[#spec.rules + 1] = {name = ruleName, value = editor.values[ruleName],
            text = customRuleText(ruleName)}
    end
    local weapon, reason = buildWeapon(spec)
    if not weapon then notify(reason .. " (Choose rules)"); return end
    local weapons = currentOperative().weapons
    weapons[editor.index or #weapons + 1] = weapon
    customDraft.editor = nil
    clearValues(WEAPON_FIELDS)
    go(showLoadout)
end

local MAX_CUSTOM_RULES = 9

-- The rule fits this weapon type (weapon_rule_types.json; unknown = both).
ruleFits = function(name, kind)
    local types = RULE_TYPES and RULE_TYPES[name]
    return not types or types[kind] == true
end

-- Known rules for the weapon's type (Range is the range-limit field) + this
-- team's custom rules.
local function ruleNames(kind)
    local names = {}
    for name in pairs(KNOWN_WEAPON_RULES) do
        if name ~= "Range x" and ruleFits(name, kind) then names[#names + 1] = name end
    end
    table.sort(names, function(left, right) return left:lower() < right:lower() end)
    for _, rule in ipairs(customDraft.customRules) do names[#names + 1] = rule.name end
    return names
end

function commandNodeCustomShowRules(player)
    if isSessionPlayer(player) and panelRender == showWeaponEditor then go(showWeaponRules) end
end

-- One page: the rules are a 3-column grid in the panel's fixed controls area.
showWeaponRules = function()
    panelRender = showWeaponRules
    local editor = customDraft.editor
    customDraft.ruleNames = ruleNames(editor.type)
    local cells = {}
    for index, name in ipairs(customDraft.ruleNames) do
        local selected = editor.rules[name] == true
        local cell = string.format('<Button id="custom_rule_%d" onClick="commandNodeCustomToggleRule" flexibleWidth="1" '
            .. 'preferredHeight="34" fontSize="14" colors="%s|#56686D|#293336|#333333" textColor="#FFFFFF">%s</Button>',
            index, selected and GREEN or "#34454A", xmlEscape((name:gsub(" x%+?$", ""))))
        if name:match(" x%+?$") then
            cell = cell .. '<InputField id="custom_rx_' .. index .. '" onValueChanged="commandNodeCustomInput" text="'
                .. xmlEscape(editor.values[name] or "") .. '" placeholder="' .. (name:match(" x%+$") and "x+" or "x")
                .. '" preferredWidth="46" flexibleWidth="0" preferredHeight="34" fontSize="15"></InputField>'
        end
        cells[#cells + 1] = '<HorizontalLayout spacing="3" childForceExpandWidth="false" childForceExpandHeight="false" '
            .. 'childAlignment="MiddleLeft">' .. cell .. '</HorizontalLayout>'
    end
    local gridRows = math.max(1, math.ceil(#cells / 3))
    local height = gridRows * 36 + (gridRows - 1) * 6
    local grid = '<GridLayout cellSize="200 36" spacing="6 6" constraint="FixedColumnCount" constraintCount="3" '
        .. 'preferredHeight="' .. height .. '" flexibleHeight="0">' .. table.concat(cells) .. '</GridLayout>'
    panel("Weapon rules (" .. editor.type .. ")", {
        textRow(short("Selected: " .. rulesSummary(editor), 78), "#FFFFFF"),
    }, button("custom_rule_done", "commandNodeCustomRulesDone", "Done", GREEN)
        .. button("custom_rule_new", "commandNodeCustomNewRule", "+ Custom rule"), nil, grid, height)
end

function commandNodeCustomToggleRule(player, _, id)
    if not isSessionPlayer(player) or panelRender ~= showWeaponRules then return end
    local index = tonumber(tostring(id):match("^custom_rule_(%d+)$"))
    local name = index and customDraft.ruleNames[index]
    if not name then return end
    customDraft.editor.rules[name] = not customDraft.editor.rules[name]
    showWeaponRules()
end

function commandNodeCustomRulesDone(player)
    if isSessionPlayer(player) and panelRender == showWeaponRules then go(showWeaponEditor) end
end

local function showCustomRuleForm()
    panelRender = showCustomRuleForm
    panel("Custom weapon rule", {
        textRow("For a rule that isn't in the list; it can be used on all this team's weapons."),
        customInput("custom_rule_name", "Rule name", "For example: Shred 2"),
        customInput("custom_rule_text", "Rule text", "What the rule does"),
    }, button("custom_rule_add", "commandNodeCustomAddRule", "Add rule", GREEN)
        .. button("custom_rule_back", "commandNodeCustomRuleBack", "Back"))
end

function commandNodeCustomNewRule(player)
    if not isSessionPlayer(player) or panelRender ~= showWeaponRules then return end
    if #customDraft.customRules >= MAX_CUSTOM_RULES then
        notify("A team can have at most " .. MAX_CUSTOM_RULES .. " custom weapon rules.")
        return
    end
    clearValues({"custom_rule_name", "custom_rule_text"})
    go(showCustomRuleForm)
end

function commandNodeCustomRuleBack(player)
    if isSessionPlayer(player) and panelRender == showCustomRuleForm then go(showWeaponRules) end
end

function commandNodeCustomAddRule(player)
    if not isSessionPlayer(player) or panelRender ~= showCustomRuleForm then return end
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
    go(showWeaponRules)
end

-- ── Abilities and actions ────────────────────────────────────────────────
-- Listed in their own sections on the loadout page; Add / Edit open a small
-- form (customDraft.entryForm = {kind, index}) that returns to the loadout.

local ENTRY_KINDS = {
    ability = {list = "abilities", title = "Abilities", singular = "ability"},
    action = {list = "actions", title = "Unique actions", singular = "action"},
}

-- The fields an entry is typed into (actions also have an AP cost).
local function entryFields(kind)
    local fields = {"custom_" .. kind .. "_name", "custom_" .. kind .. "_text"}
    if kind == "action" then fields[3] = "custom_action_ap" end
    return fields
end

-- "Breach (2AP)" -> "Breach", 2; the HUD reads an action's AP from that suffix.
local function splitActionAP(name)
    local base, ap = name:match("^(.-)%s*%(%s*(%d+)%s*AP%s*%)$")
    if base then return base, tonumber(ap) end
    return name, nil
end

entrySectionRows = function(kind, rows)
    local info = ENTRY_KINDS[kind]
    rows[#rows + 1] = sectionRow(info.title,
        smallButton("custom_" .. kind .. "_new", "commandNodeCustomNewEntry", "+ Add " .. info.singular, 160))
    local list = currentOperative()[info.list]
    for index, entry in ipairs(list) do
        rows[#rows + 1] = itemRow(entry.name .. "\n" .. short(entry.text, 90),
            smallButton("custom_" .. kind .. "_edit_" .. index, "commandNodeCustomEditEntry", "Edit", 70)
            .. smallButton("custom_" .. kind .. "_del_" .. index, "commandNodeCustomRemoveEntry", "Remove", 90), true)
    end
    if #list == 0 then rows[#rows + 1] = textRow("No " .. info.list .. " yet (optional).") end
end

-- Saves the form into the list (replacing the edited entry); true when saved.
local function saveEntry(kind, index)
    local info = ENTRY_KINDS[kind]
    local name = customTrim(customValue("custom_" .. kind .. "_name"))
    local text = customTrim(customValue("custom_" .. kind .. "_text"))
    local ap
    if kind == "action" then
        name, ap = splitActionAP(name)
        local apValue = customTrim(customValue("custom_action_ap"))
        if apValue ~= "" then
            ap = wholeNumber(apValue, 0, 9)
            if not ap then notify("The AP cost must be a whole number (0-9), or empty for 1."); return false end
        end
    end
    local suffix = kind == "action" and " (" .. (ap or 1) .. "AP)" or ""
    local limit = 60 - #suffix
    if name == "" or #name > limit or text == "" or #text > 500 then
        notify("Enter the " .. info.singular .. " name (1-" .. limit .. " characters) and text (1-500 characters).")
        return false
    end
    local list = currentOperative()[info.list]
    local entry = {name = name .. suffix, text = text}
    if index and list[index] then
        list[index] = entry
    else
        if #list >= 20 then notify("An operative can have at most 20 " .. info.list .. "."); return false end
        list[#list + 1] = entry
    end
    clearValues(entryFields(kind))
    return true
end

showEntryForm = function()
    panelRender = showEntryForm
    local form = customDraft.entryForm
    local info = ENTRY_KINDS[form.kind]
    local rows = {customInput("custom_" .. form.kind .. "_name", info.title:gsub("s$", "") .. " name", "Name")}
    if form.kind == "action" then
        rows[#rows + 1] = customInput("custom_action_ap", "AP cost", "1 (leave empty for 1)")
    end
    rows[#rows + 1] = customInput("custom_" .. form.kind .. "_text", "Text", "What it does")
    panel((form.index and "Edit " or "Add ") .. info.singular .. ": " .. currentOperative().name, rows,
        button("custom_entry_save", "commandNodeCustomSaveEntry", form.index and "Save" or "Add " .. info.singular, GREEN)
        .. button("custom_entry_back", "commandNodeCustomEntryBack", "Back"))
end

-- "custom_action_edit_2" -> "action", 2
local function entryId(id, action)
    local kind, index = tostring(id):match("^custom_(%a+)_" .. action .. "_?(%d*)$")
    if not ENTRY_KINDS[kind] then return end
    return kind, tonumber(index)
end

local function openEntryForm(kind, index)
    clearValues(entryFields(kind))
    local entry = index and currentOperative()[ENTRY_KINDS[kind].list][index]
    if entry then
        local name, ap = entry.name, nil
        if kind == "action" then
            name, ap = splitActionAP(name)
            customDraft.values.custom_action_ap = ap and tostring(ap) or ""
        end
        customDraft.values["custom_" .. kind .. "_name"] = name
        customDraft.values["custom_" .. kind .. "_text"] = entry.text
    end
    customDraft.entryForm = {kind = kind, index = entry and index or nil, page = ctx.getPage()}
    go(showEntryForm)
end

function commandNodeCustomNewEntry(player, _, id)
    if not isSessionPlayer(player) or panelRender ~= showLoadout then return end
    local kind = entryId(id, "new")
    if not kind then return end
    local info = ENTRY_KINDS[kind]
    if #currentOperative()[info.list] >= 20 then notify("An operative can have at most 20 " .. info.list .. "."); return end
    openEntryForm(kind, nil)
end

function commandNodeCustomEditEntry(player, _, id)
    if not isSessionPlayer(player) or panelRender ~= showLoadout then return end
    local kind, index = entryId(id, "edit")
    if kind and index and currentOperative()[ENTRY_KINDS[kind].list][index] then openEntryForm(kind, index) end
end

function commandNodeCustomRemoveEntry(player, _, id)
    if not isSessionPlayer(player) or panelRender ~= showLoadout then return end
    local kind, index = entryId(id, "del")
    local list = kind and currentOperative()[ENTRY_KINDS[kind].list]
    if index and list[index] then table.remove(list, index) end
    showLoadout()
end

function commandNodeCustomSaveEntry(player)
    if not isSessionPlayer(player) or panelRender ~= showEntryForm then return end
    local form = customDraft.entryForm
    if saveEntry(form.kind, form.index) then
        customDraft.entryForm = nil
        ctx.setPage(form.page)
        showLoadout()
    end
end

function commandNodeCustomEntryBack(player)
    if not isSessionPlayer(player) or panelRender ~= showEntryForm then return end
    local form = customDraft.entryForm
    clearValues(entryFields(form.kind))
    customDraft.entryForm = nil
    ctx.setPage(form.page)
    showLoadout()
end

function commandNodeCustomFinishOperative(player)
    if not isSessionPlayer(player) or panelRender ~= showLoadout then return end
    if customDraft.editModel then
        local applied, reason = ctx.applyEdit(currentOperative(), customDraft.editModel)
        if not applied then notify(reason or "Could not apply the changes.", {1, 0.3, 0.3}); return end
        customDraft, panelRender = nil, nil
        return
    end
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

-- ── Edit a model ─────────────────────────────────────────────────────────
-- Reads an operative's KTUI state (from a datacard, a team or a custom team)
-- into the builder screens; Apply re-stamps the model through the node.
-- Weapons that aren't edited keep their stats and rule texts as read.

local function stripColors(text)
    return (tostring(text or ""):gsub("%[%x%x%x%x%x%x%]", ""):gsub("%[%-%]", ""))
end

-- WR text can end in the inch mark U+2033, which breaks TTS's Lua patterns
-- (see leadingNumber in command-node.lua): split, trim and read numbers by bytes.
local function splitParts(text)
    local parts, start = {}, 1
    while start <= #text + 1 do
        local comma = text:find(",", start, true) or (#text + 1)
        local first, last = start, comma - 1
        while first <= last and text:byte(first) <= 32 do first = first + 1 end
        while last >= first and text:byte(last) <= 32 do last = last - 1 end
        if last >= first then parts[#parts + 1] = text:sub(first, last) end
        start = comma + 1
    end
    return parts
end

-- Leading digits of text from index (and the index after them).
local function digitsAt(text, index)
    local stop = index
    while stop <= #text and text:byte(stop) >= 48 and text:byte(stop) <= 57 do stop = stop + 1 end
    return tonumber(text:sub(index, stop - 1)), stop
end

-- "Accurate 1" -> "Accurate x", 1; "Lethal 5+" -> "Lethal x+", 5; "Range 8"" -> "Range x", 8;
-- "Silent" -> "Silent", true. A value may be followed by at most an inch mark or "+".
local function knownRule(part)
    local lower = part:lower()
    for name in pairs(KNOWN_WEAPON_RULES) do
        local base = name:lower()
        if base:sub(-2) == " x" or base:sub(-3) == " x+" then
            base = base:sub(-2) == " x" and base:sub(1, -3) or base:sub(1, -4)
            if lower:sub(1, #base + 1) == base .. " " then
                local value, stop = digitsAt(lower, #base + 2)
                if value and #lower - stop < 3 then return name, value end
            end
        elseif lower == base then
            return name, true
        end
    end
end

-- The rule text the model has for a WR part that isn't a known rule.
local function modelRuleText(rules, part)
    if type(rules) ~= "table" then return nil end
    if type(rules[part]) == "string" then return rules[part] end
    local lower = part:lower()
    for name, text in pairs(rules) do
        local base = tostring(name):gsub(" x%+?$", ""):lower()
        if type(text) == "string" and lower:find(base, 1, true) then return text end
    end
end

local function readOperative(state)
    local info, stats = state.info, state.stats
    local customRules, seenCustom = {}, {}
    local keywords = {}
    for _, keyword in ipairs(info.categories or {}) do
        if tostring(keyword):upper() ~= "OPERATIVE" then keywords[#keywords + 1] = tostring(keyword) end
    end
    local base = stats.Base ~= nil and tostring(stats.Base) or ""
    if not validCustomBase(base) and type(state.base) == "table" then
        local x, z = tonumber(state.base.x), tonumber(state.base.z)
        if x and z then base = x == z and tostring(x) or (math.max(x, z) .. "x" .. math.min(x, z)) end
    end
    local weapons = {}
    for _, source in ipairs(info.weapons or {}) do
        local s = source.stats or {}
        local name, kind = splitWeaponName(source.name)
        local plainName, plainKind = splitWeaponName(source.plain_name)
        if plainName ~= "" then name, kind = plainName, plainKind or kind end
        if name == "" then name = stripColors(source.name) end
        local weapon = {
            name = name, type = kind or "ranged",
            stats = {ATK = tostring(s.ATK or ""), HIT = tostring(s.HIT or ""), DMG = tostring(s.DMG or ""),
                WR = tostring(s.WR or "")},
            weapon_rules = {}, builder = {rules = {}},
        }
        for _, part in ipairs(splitParts(weapon.stats.WR)) do
            local rule, value = knownRule(part)
            if rule then
                weapon.weapon_rules[rule] = (type(info.rules) == "table" and info.rules[rule]) or KNOWN_WEAPON_RULES[rule]
                if rule == "Range x" then weapon.builder.range = value else weapon.builder.rules[rule] = value end
            elseif part ~= "-" then
                local text = modelRuleText(info.rules, part) or part
                weapon.weapon_rules[part] = text
                weapon.builder.rules[part] = true
                if not seenCustom[part:lower()] then
                    seenCustom[part:lower()] = true
                    customRules[#customRules + 1] = {name = part, text = text}
                end
            end
        end
        weapons[#weapons + 1] = weapon
    end
    local function entries(list)
        local out = {}
        for _, entry in ipairs(list or {}) do
            if type(entry) == "table" and entry.name then
                out[#out + 1] = {name = tostring(entry.name), text = tostring(entry.text or "")}
            end
        end
        return out
    end
    local function number(value)
        if type(value) == "number" then return value end
        return (digitsAt(tostring(value or ""), 1))
    end
    local operative = {
        name = tostring(info.name or "Operative"),
        stats = {APL = number(stats.APL), Move = number(stats.Move), Save = number(stats.Save),
            Wounds = number(stats.Wounds) or number(stats.W), Base = base},
        keywords = keywords, weapons = weapons, abilities = entries(info.abilities), actions = entries(info.actions),
    }
    return operative, customRules
end

showEditTile = function()
    panelRender = showEditTile
    panel("Edit a model", {
        textRow("Place one operative on the tile in front of the node, then press Read."),
        textRow("You can change its stats, weapons, abilities and actions, then apply."),
        textRow("Applying resets its wounds to full and keeps its facing.", "#FFFFFF"),
    }, button("custom_edit_read", "commandNodeCustomEditRead", "Read model", GREEN)
        .. button("custom_cancel", "commandNodeCancel", "Cancel"))
end

local function editModel()
    customDraft = nil
    panelRender = showEditTile
    ensureTools(function()
        ctx.spawnEditTile()
        go(showEditTile)
    end)
end

function commandNodeCustomEditRead(player)
    if not isSessionPlayer(player) or panelRender ~= showEditTile then return end
    local model, state = ctx.readEditModel()
    if not model then notify(state or "Could not read the model.", {1, 0.3, 0.3}); return end
    local operative, customRules = readOperative(state)
    customDraft = {values = {}, operatives = {operative}, customRules = customRules,
        name = operative.name, count = 1, current = 1, editModel = model.getGUID()}
    loadProfile(operative)
    go(showCustomProfile)
end
return function(context)
    ctx = context
    savedCustomTeams = context.savedCustomTeams
    return {
        cancel = function() customDraft, panelRender = nil, nil end,
        showTeams = showCustomTeams,
        editModel = editModel,
    }
end
