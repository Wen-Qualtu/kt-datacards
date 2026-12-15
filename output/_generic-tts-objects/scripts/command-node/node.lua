local NODE_LOGIC_MARKER = "KT_NODE_LOGIC"
function KT_CUSTOM_TEAM_BUILDER()
local ctx, customDraft, savedCustomTeams, KNOWN_WEAPON_RULES, RULE_TYPES
local panelRender
local GREEN = "#237A60"
local ROW_HEIGHT = 40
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
return #text > limit and text:sub(1, limit - 3) .. "..."or text
end
local function customValue(id)
return customDraft and customDraft.values and customDraft.values[id] or ""
end
local function customInput(id, label, placeholder, value)
return '<HorizontalLayout preferredHeight="40" flexibleHeight="0" spacing="8" childForceExpandWidth="false" childForceExpandHeight="false">'
.. '<Text preferredWidth="160" flexibleWidth="0" fontSize="16" alignment="MiddleLeft" color="#FFFFFF">'.. xmlEscape(label) .. '</Text>'
.. '<InputField id="'.. id .. '" onValueChanged="commandNodeCustomInput" text="'.. xmlEscape(value or customValue(id))
.. '" placeholder="'.. xmlEscape(placeholder) .. '" flexibleWidth="1" preferredHeight="38" fontSize="16"></InputField>'
.. '</HorizontalLayout>'
end
local function smallButton(id, action, label, width, tint)
return string.format('<Button id="%s" onClick="%s" preferredWidth="%d" flexibleWidth="0" minHeight="34" preferredHeight="34" '
.. 'fontSize="15" colors="%s|#56686D|#293336|#333333" textColor="#FFFFFF">%s</Button>',
id, action, width, tint or "#34454A", xmlEscape(label))
end
local function textRow(text, color)
return '<Text preferredHeight="40" flexibleHeight="0" fontSize="16" alignment="MiddleLeft" color="'
.. (color or "#A8BEB7") .. '">'.. xmlEscape(text) .. '</Text>'
end
local function itemRow(label, buttons, fit)
return '<HorizontalLayout preferredHeight="40" flexibleHeight="0" spacing="6" padding="6 0 0 0" childForceExpandWidth="false" '
.. 'childForceExpandHeight="false" childAlignment="MiddleLeft" color="#FFFFFF10">'
.. '<Text flexibleWidth="1" preferredHeight="38" fontSize="15" alignment="MiddleLeft" color="#FFFFFF"'
.. (fit and ' resizeTextForBestFit="true" resizeTextMinSize="10" resizeTextMaxSize="14"'or '') .. '>'
.. xmlEscape(label) .. '</Text>'.. buttons .. '</HorizontalLayout>'
end
local function sectionRow(title, buttons)
return '<HorizontalLayout preferredHeight="40" flexibleHeight="0" spacing="6" padding="6 0 0 0" childForceExpandWidth="false" '
.. 'childForceExpandHeight="false" childAlignment="MiddleLeft" color="#237A6055">'
.. '<Text flexibleWidth="1" preferredHeight="38" fontSize="17" fontStyle="Bold" alignment="MiddleLeft" color="#FFFFFF">'
.. xmlEscape(title) .. '</Text>'.. buttons .. '</HorizontalLayout>'
end
local function go(screen)
ctx.resetPage()
screen()
end
local function clearValues(fields)
for _, field in ipairs(fields) do customDraft.values[field] = ""end
end
local function currentOperative()
return customDraft.operatives[customDraft.current]
end
local function wholeNumber(value, low, high)
local number = tonumber(customTrim(value))
if number and number % 1 == 0 and number >= low and number <= high then return number end
end
local function diceTarget(value)
local digit = customTrim(value):match("^(%d)%+?$")
return wholeNumber(digit, 2, 6)
end
local showCustomTeams
local function formatRule(name, value)
local base = name:gsub(" x%+?$", "")
if base == name then return name end
if name:match(" x%+$") then return base .. " ".. value .. "+"end
if DISTANCE_RULES[base] then return base .. " ".. value .. '"'end
return base .. " ".. value
end
local function splitWeaponName(raw)
local name, kind = customTrim(raw), nil
while true do
local letter, rest = name:match("^%[%x%x%x%x%x%x%]([RrMm])%[%-%]%s*(.*)$")
if not letter then letter, rest = name:match("^%(%s*([RrMm])%s*%)%s*(.*)$") end
if not letter then letter, rest = name:match("^%[([RrMm])%]%s*(.*)$") end
if not letter then break end
kind = letter:upper() == "M"and "melee"or "ranged"
name = rest
end
return name, kind
end
local function buildWeapon(spec)
local parts, rules, builder = {}, {}, {rules = {}, range = spec.range}
if spec.range then
parts[1] = 'Range '.. spec.range .. '"'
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
if not value then return nil, rule.name .. " needs a value from ".. low .. " to ".. high .. "."end
end
local text = KNOWN_WEAPON_RULES[rule.name] or rule.text
if type(text) ~= "string"or text == ""then return nil, "Unknown weapon rule: ".. rule.name end
parts[#parts + 1] = formatRule(rule.name, value)
rules[rule.name] = text
builder.rules[rule.name] = value
end
return {
name = (splitWeaponName(spec.name)), type = spec.type, weapon_rules = rules, builder = builder,
stats = {ATK = tostring(spec.attacks), HIT = spec.hit .. "+", DMG = spec.normal .. "/".. spec.critical,
WR = table.concat(parts, ", ")},
}
end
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
if nextCode < LZW_LIMIT then
dictionary[nextCode] = word .. entry:sub(1, 1)
nextCode = nextCode + 1
end
word = entry
end
return table.concat(out)
end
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
if char == "~"then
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
weapons[#weapons + 1] = {weapon.name, weapon.type == "melee"and 1 or 0, tonumber(weapon.stats.ATK),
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
return type(value) == "string"and value ~= ""and #value <= limit
end
local function importEntries(list)
if type(list) ~= "table"or #list > 20 then return nil end
local entries = {}
for _, entry in ipairs(list) do
if type(entry) ~= "table"or not shortString(entry[1], 60) or not shortString(entry[2], 500) then return nil end
entries[#entries + 1] = {name = entry[1], text = entry[2]}
end
return entries
end
local function importWeapon(data)
if type(data) ~= "table"or not shortString(data[1], 60) or (data[2] ~= 0 and data[2] ~= 1)
or type(data[8]) ~= "table"or #data[8] > 20 then return nil end
local ranged = data[2] == 0
local spec = {name = data[1], type = ranged and "ranged"or "melee", attacks = wholeNumber(data[3], 1, 20),
hit = wholeNumber(data[4], 2, 6), normal = wholeNumber(data[5], 0, 20), critical = wholeNumber(data[6], 0, 20),
rules = {}}
local range = data[7] == 0 and 0 or wholeNumber(data[7], 1, 36)
if not spec.attacks or not spec.hit or not spec.normal or not spec.critical or not range
or (range > 0 and not ranged) then return nil end
spec.range = range > 0 and range or nil
for _, rule in ipairs(data[8]) do
if type(rule) ~= "table"or not shortString(rule[1], 60) or type(rule[2]) ~= "number"
or (rule[3] ~= nil and not shortString(rule[3], 500)) or rule[1] == "Range x"then return nil end
spec.rules[#spec.rules + 1] = {name = rule[1], value = rule[2], text = rule[3]}
end
return buildWeapon(spec)
end
local function importCode(code)
code = customTrim(code)
if code:sub(1, #CODE_PREFIX) ~= CODE_PREFIX then return nil, "That is not a custom-team code (it starts with KTCT2:)."end
if #code > 60000 then return nil, "That code is too long."end
local data = decompress(code:sub(#CODE_PREFIX + 1))
data = data and fromAscii(data)
local ok, payload = pcall(function() return JSON.decode(data) end)
if not data or not ok or type(payload) ~= "table"or payload[1] ~= 2 or not shortString(payload[2], 40)
or type(payload[3]) ~= "table"then
return nil, "The code is damaged; copy it again."
end
local team = {name = payload[2], operatives = {}}
for _, op in ipairs(payload[3]) do
if type(op) ~= "table"or not shortString(op[1], 50) or type(op[7]) ~= "table"or #op[7] > 12
or type(op[8]) ~= "table"or #op[8] > 20 then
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
if not shortString(keyword, 30) then return nil, "The code has invalid keywords."end
operative.keywords[#operative.keywords + 1] = keyword
end
for _, weaponData in ipairs(op[8]) do
local weapon = importWeapon(weaponData)
if not weapon then return nil, "The code has invalid weapon data."end
operative.weapons[#operative.weapons + 1] = weapon
end
team.operatives[#team.operatives + 1] = operative
end
if not validSavedCustomTeam(team) then return nil, "The code is damaged; copy it again."end
return team
end
local function renderCustomTeams()
panelRender = renderCustomTeams
local rows = {}
for index, team in ipairs(savedCustomTeams) do
rows[#rows + 1] = itemRow(short(team.name, 40) .. "  (".. #team.operatives .. " operatives)",
smallButton("saved_custom_".. index, "commandNodeChooseSavedCustom", "Load", 80, GREEN)
.. smallButton("custom_export_".. index, "commandNodeCustomExport", "Export", 90)
.. smallButton("custom_delete_".. index, "commandNodeCustomDelete", "Delete", 90))
end
if #rows == 0 then rows[1] = textRow("No custom teams saved on this node yet.") end
panel("Custom teams", rows,
button("custom_new", "commandNodeCustomNew", "Create team", GREEN)
.. button("custom_import", "commandNodeCustomImport", "Import code")
.. button("custom_back", "commandNodeCustomBack", "Teams")
.. button("custom_cancel", "commandNodeCancel", "Cancel"))
end
local function teamIndex(id, prefix)
local index = tonumber(tostring(id):match("^".. prefix .. "(%d+)$"))
return index and savedCustomTeams[index] and index
end
local function codeBox(id, text)
return '<InputField id="'.. id .. '" onValueChanged="commandNodeCustomInput" text="'.. xmlEscape(text or "")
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
panel("Export: ".. customDraft.teamName, {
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
team.name = base:sub(1, 34) .. " (".. suffix .. ")"
end
local saved, errorMessage = ctx.saveTeam(team)
if not saved then notify(errorMessage or "Could not import this team.", {1, 0.3, 0.3}); return end
customDraft = nil
notify("Imported ".. team.name .. ".", {0.3, 1, 0.5})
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
panel("Delete ".. savedCustomTeams[customDraft.deleteIndex].name .. "?", {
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
if type(rules) ~= "table"then done(errorMessage or "Published weapon rules are invalid."); return end
for name, description in pairs(rules) do
if type(name) ~= "string"or type(description) ~= "string"then
done("The published weapon rules have an invalid format.")
return
end
end
KNOWN_WEAPON_RULES = rules
rulesLoaded = true
ctx.requestJson(ctx.ruleTypesUrl, function(types)
if type(types) == "table"then
RULE_TYPES = {}
for name, list in pairs(types) do
if type(name) == "string"and type(list) == "table"then
RULE_TYPES[name] = {}
for _, kind in ipairs(list) do RULE_TYPES[name][kind] = true end
end
end
end
done()
end)
end)
end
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
if name and customDraft.editor then customDraft.editor.values[name] = value or ""end
return
end
customDraft.values[id] = value or ""
end
function commandNodeCustomBegin(player)
if not isSessionPlayer(player) or panelRender ~= showCustomTeamSetup then return end
local name = customTrim(customValue("custom_team_name"))
local count = wholeNumber(customValue("custom_team_count"), 1, 24)
if name == ""or #name > 40 then notify("Enter a team name of 1-40 characters."); return end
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
local PROFILE_FIELDS = {"custom_op_name", "custom_apl", "custom_move", "custom_save", "custom_wounds",
"custom_base", "custom_keywords"}
local ENTRY_FIELDS = {"custom_ability_name", "custom_ability_text", "custom_action_name", "custom_action_text"}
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
or "Operative ".. customDraft.current .. " of ".. customDraft.count .. ": profile", {
customInput("custom_op_name", "Operative name", "Name shown on the model"),
customInput("custom_apl", "APL", "For example: 2"),
customInput("custom_move", "Move (inches)", "For example: 6"),
customInput("custom_save", "Save", "For example: 3 (for 3+)"),
customInput("custom_wounds", "Wounds", "For example: 8"),
customInput("custom_base", "Base (mm)", "32 or 60x35"),
customInput("custom_keywords", "Keywords", "Comma-separated; e.g. MOUNTED"),
}, button("custom_profile_back", "commandNodeCustomProfileBack",
editing and "Back"or (first and "Team"or "Previous operative"))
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
if name == ""or #name > 50 then notify("Enter an operative name of 1-50 characters."); return end
if not apl then notify("APL must be a whole number from 1 to 6."); return end
if not move or move <= 0 or move > 12 then notify("Move must be greater than 0 and no more than 12 inches."); return end
if not save then notify("Save must be 2 to 6 (for example 3 for 3+)."); return end
if not wounds then notify("Wounds must be a whole number from 1 to 50."); return end
if not validCustomBase(base) then notify("Base must be 10-120 mm (for example 32 or 60x35)."); return end
local keywords, seen = {}, {}
for keyword in tostring(values.custom_keywords or ""):gmatch("[^,]+") do
keyword = customTrim(keyword)
if keyword ~= ""and keyword:lower() ~= "operative"and not seen[keyword:lower()] then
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
local WEAPON_FIELDS = {"custom_weapon_name", "custom_weapon_range", "custom_weapon_atk",
"custom_weapon_hit", "custom_weapon_normal", "custom_weapon_crit", "custom_rule_name", "custom_rule_text"}
local function weaponLine(weapon)
local stats = weapon.stats
return (weapon.type == "melee"and "[M] "or "[R] ") .. short(weapon.name, 30) .. "   ATK ".. stats.ATK
.. " | HIT ".. stats.HIT .. " | DMG ".. stats.DMG
.. "\n".. (stats.WR ~= ""and short(stats.WR, 70) or "No weapon rules")
end
showLoadout = function()
panelRender = showLoadout
local operative = currentOperative()
local last = customDraft.current == customDraft.count
local rows = {sectionRow("Weapons", smallButton("custom_weapon_new", "commandNodeCustomNewWeapon", "+ Add weapon", 160))}
for index, weapon in ipairs(operative.weapons) do
rows[#rows + 1] = itemRow(weaponLine(weapon),
smallButton("custom_wedit_".. index, "commandNodeCustomEditWeapon", "Edit", 70)
.. smallButton("custom_wdel_".. index, "commandNodeCustomRemoveWeapon", "Remove", 90), true)
end
if #operative.weapons == 0 then rows[#rows + 1] = textRow("No weapons yet. Add each ranged and melee weapon.") end
entrySectionRows("ability", rows)
entrySectionRows("action", rows)
panel(operative.name, rows,
button("custom_weapons_back", "commandNodeCustomWeaponsBack", "Profile")
.. button("custom_details_next", "commandNodeCustomFinishOperative",
customDraft.editModel and "Apply to model"or (last and "Save custom team"or "Next operative"), GREEN)
.. ((last and not customDraft.editModel)
and button("custom_draft_export", "commandNodeCustomDraftExport", "Export") or "")
.. button("custom_cancel", "commandNodeCancel", "Cancel"), nil, nil, nil, true)
end
local function showDraftExport()
panelRender = showDraftExport
panel("Export: ".. customDraft.name, {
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
parts[#parts + 1] = formatRule(name, value ~= ""and value or "x")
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
rows[#rows + 1] = itemRow(short("Weapon rules: ".. rulesSummary(editor), 58),
smallButton("custom_wrules", "commandNodeCustomShowRules", "Choose rules", 140))
panel(editor.index and "Edit weapon"or "Add weapon", rows,
button("custom_weapon_save", "commandNodeCustomSaveWeapon", "Save weapon", GREEN)
.. button("custom_weapon_back", "commandNodeCustomWeaponBack", "Back (discard)"))
end
function commandNodeCustomWeaponType(player, _, id)
if not isSessionPlayer(player) or panelRender ~= showWeaponEditor then return end
local editor = customDraft.editor
editor.type = id == "custom_wtype_melee"and "melee"or "ranged"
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
local range = editor.type == "ranged"and rangeText ~= ""and wholeNumber(rangeText, 1, 36)
if name == ""or #name > 60 then notify("Enter a weapon name of 1-60 characters."); return end
if not attacks then notify("Attacks must be a whole number from 1 to 20."); return end
if not hit then notify("Hit must be 2 to 6 (for example 3 for 3+)."); return end
if not normal or not critical then notify("Enter normal and critical damage as whole numbers (0-20)."); return end
if editor.type == "ranged"and rangeText ~= ""and not range then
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
ruleFits = function(name, kind)
local types = RULE_TYPES and RULE_TYPES[name]
return not types or types[kind] == true
end
local function ruleNames(kind)
local names = {}
for name in pairs(KNOWN_WEAPON_RULES) do
if name ~= "Range x"and ruleFits(name, kind) then names[#names + 1] = name end
end
table.sort(names, function(left, right) return left:lower() < right:lower() end)
for _, rule in ipairs(customDraft.customRules) do names[#names + 1] = rule.name end
return names
end
function commandNodeCustomShowRules(player)
if isSessionPlayer(player) and panelRender == showWeaponEditor then go(showWeaponRules) end
end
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
cell = cell .. '<InputField id="custom_rx_'.. index .. '" onValueChanged="commandNodeCustomInput" text="'
.. xmlEscape(editor.values[name] or "") .. '" placeholder="'.. (name:match(" x%+$") and "x+"or "x")
.. '" preferredWidth="46" flexibleWidth="0" preferredHeight="34" fontSize="15"></InputField>'
end
cells[#cells + 1] = '<HorizontalLayout spacing="3" childForceExpandWidth="false" childForceExpandHeight="false" '
.. 'childAlignment="MiddleLeft">'.. cell .. '</HorizontalLayout>'
end
local gridRows = math.max(1, math.ceil(#cells / 3))
local height = gridRows * 36 + (gridRows - 1) * 6
local grid = '<GridLayout cellSize="200 36" spacing="6 6" constraint="FixedColumnCount" constraintCount="3" '
.. 'preferredHeight="'.. height .. '" flexibleHeight="0">'.. table.concat(cells) .. '</GridLayout>'
panel("Weapon rules (".. editor.type .. ")", {
textRow(short("Selected: ".. rulesSummary(editor), 78), "#FFFFFF"),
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
notify("A team can have at most ".. MAX_CUSTOM_RULES .. " custom weapon rules.")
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
if name == ""or #name > 60 or text == ""or #text > 500 then
notify("Enter a custom rule name (1-60 characters) and text (1-500 characters).")
return
end
if name:match(" x%+?$") or name:lower() == "range x"then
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
local ENTRY_KINDS = {
ability = {list = "abilities", title = "Abilities", singular = "ability"},
action = {list = "actions", title = "Unique actions", singular = "action"},
}
local function entryFields(kind)
local fields = {"custom_".. kind .. "_name", "custom_".. kind .. "_text"}
if kind == "action"then fields[3] = "custom_action_ap"end
return fields
end
local function splitActionAP(name)
local base, ap = name:match("^(.-)%s*%(%s*(%d+)%s*AP%s*%)$")
if base then return base, tonumber(ap) end
return name, nil
end
entrySectionRows = function(kind, rows)
local info = ENTRY_KINDS[kind]
rows[#rows + 1] = sectionRow(info.title,
smallButton("custom_".. kind .. "_new", "commandNodeCustomNewEntry", "+ Add ".. info.singular, 160))
local list = currentOperative()[info.list]
for index, entry in ipairs(list) do
rows[#rows + 1] = itemRow(entry.name .. "\n".. short(entry.text, 90),
smallButton("custom_".. kind .. "_edit_".. index, "commandNodeCustomEditEntry", "Edit", 70)
.. smallButton("custom_".. kind .. "_del_".. index, "commandNodeCustomRemoveEntry", "Remove", 90), true)
end
if #list == 0 then rows[#rows + 1] = textRow("No ".. info.list .. " yet (optional).") end
end
local function saveEntry(kind, index)
local info = ENTRY_KINDS[kind]
local name = customTrim(customValue("custom_".. kind .. "_name"))
local text = customTrim(customValue("custom_".. kind .. "_text"))
local ap
if kind == "action"then
name, ap = splitActionAP(name)
local apValue = customTrim(customValue("custom_action_ap"))
if apValue ~= ""then
ap = wholeNumber(apValue, 0, 9)
if not ap then notify("The AP cost must be a whole number (0-9), or empty for 1."); return false end
end
end
local suffix = kind == "action"and " (".. (ap or 1) .. "AP)"or ""
local limit = 60 - #suffix
if name == ""or #name > limit or text == ""or #text > 500 then
notify("Enter the ".. info.singular .. " name (1-".. limit .. " characters) and text (1-500 characters).")
return false
end
local list = currentOperative()[info.list]
local entry = {name = name .. suffix, text = text}
if index and list[index] then
list[index] = entry
else
if #list >= 20 then notify("An operative can have at most 20 ".. info.list .. "."); return false end
list[#list + 1] = entry
end
clearValues(entryFields(kind))
return true
end
showEntryForm = function()
panelRender = showEntryForm
local form = customDraft.entryForm
local info = ENTRY_KINDS[form.kind]
local rows = {customInput("custom_".. form.kind .. "_name", info.title:gsub("s$", "") .. " name", "Name")}
if form.kind == "action"then
rows[#rows + 1] = customInput("custom_action_ap", "AP cost", "1 (leave empty for 1)")
end
rows[#rows + 1] = customInput("custom_".. form.kind .. "_text", "Text", "What it does")
panel((form.index and "Edit "or "Add ") .. info.singular .. ": ".. currentOperative().name, rows,
button("custom_entry_save", "commandNodeCustomSaveEntry", form.index and "Save"or "Add ".. info.singular, GREEN)
.. button("custom_entry_back", "commandNodeCustomEntryBack", "Back"))
end
local function entryId(id, action)
local kind, index = tostring(id):match("^custom_(%a+)_".. action .. "_?(%d*)$")
if not ENTRY_KINDS[kind] then return end
return kind, tonumber(index)
end
local function openEntryForm(kind, index)
clearValues(entryFields(kind))
local entry = index and currentOperative()[ENTRY_KINDS[kind].list][index]
if entry then
local name, ap = entry.name, nil
if kind == "action"then
name, ap = splitActionAP(name)
customDraft.values.custom_action_ap = ap and tostring(ap) or ""
end
customDraft.values["custom_".. kind .. "_name"] = name
customDraft.values["custom_".. kind .. "_text"] = entry.text
end
customDraft.entryForm = {kind = kind, index = entry and index or nil, page = ctx.getPage()}
go(showEntryForm)
end
function commandNodeCustomNewEntry(player, _, id)
if not isSessionPlayer(player) or panelRender ~= showLoadout then return end
local kind = entryId(id, "new")
if not kind then return end
local info = ENTRY_KINDS[kind]
if #currentOperative()[info.list] >= 20 then notify("An operative can have at most 20 ".. info.list .. "."); return end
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
local function stripColors(text)
return (tostring(text or ""):gsub("%[%x%x%x%x%x%x%]", ""):gsub("%[%-%]", ""))
end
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
local function digitsAt(text, index)
local stop = index
while stop <= #text and text:byte(stop) >= 48 and text:byte(stop) <= 57 do stop = stop + 1 end
return tonumber(text:sub(index, stop - 1)), stop
end
local function knownRule(part)
local lower = part:lower()
for name in pairs(KNOWN_WEAPON_RULES) do
local base = name:lower()
if base:sub(-2) == " x"or base:sub(-3) == " x+"then
base = base:sub(-2) == " x"and base:sub(1, -3) or base:sub(1, -4)
if lower:sub(1, #base + 1) == base .. " "then
local value, stop = digitsAt(lower, #base + 2)
if value and #lower - stop < 3 then return name, value end
end
elseif lower == base then
return name, true
end
end
end
local function modelRuleText(rules, part)
if type(rules) ~= "table"then return nil end
if type(rules[part]) == "string"then return rules[part] end
local lower = part:lower()
for name, text in pairs(rules) do
local base = tostring(name):gsub(" x%+?$", ""):lower()
if type(text) == "string"and lower:find(base, 1, true) then return text end
end
end
local function readOperative(state)
local info, stats = state.info, state.stats
local customRules, seenCustom = {}, {}
local keywords = {}
for _, keyword in ipairs(info.categories or {}) do
if tostring(keyword):upper() ~= "OPERATIVE"then keywords[#keywords + 1] = tostring(keyword) end
end
local base = stats.Base ~= nil and tostring(stats.Base) or ""
if not validCustomBase(base) and type(state.base) == "table"then
local x, z = tonumber(state.base.x), tonumber(state.base.z)
if x and z then base = x == z and tostring(x) or (math.max(x, z) .. "x".. math.min(x, z)) end
end
local weapons = {}
for _, source in ipairs(info.weapons or {}) do
local s = source.stats or {}
local name, kind = splitWeaponName(source.name)
local plainName, plainKind = splitWeaponName(source.plain_name)
if plainName ~= ""then name, kind = plainName, plainKind or kind end
if name == ""then name = stripColors(source.name) end
local weapon = {
name = name, type = kind or "ranged",
stats = {ATK = tostring(s.ATK or ""), HIT = tostring(s.HIT or ""), DMG = tostring(s.DMG or ""),
WR = tostring(s.WR or "")},
weapon_rules = {}, builder = {rules = {}},
}
for _, part in ipairs(splitParts(weapon.stats.WR)) do
local rule, value = knownRule(part)
if rule then
weapon.weapon_rules[rule] = (type(info.rules) == "table"and info.rules[rule]) or KNOWN_WEAPON_RULES[rule]
if rule == "Range x"then weapon.builder.range = value else weapon.builder.rules[rule] = value end
elseif part ~= "-"then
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
if type(entry) == "table"and entry.name then
out[#out + 1] = {name = tostring(entry.name), text = tostring(entry.text or "")}
end
end
return out
end
local function number(value)
if type(value) == "number"then return value end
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
end
function selectedLoadoutWeapons(data, choices, selectedSet)
local selection = data.selection
if not selection or not selection.groups or #selection.groups == 0 then
return data.weapons or {}
end
local activeGroups = {}
if selection.exclusive_sets and #selection.exclusive_sets > 0 then
local set = selection.exclusive_sets[selectedSet or 1]
if not set then return nil, "Invalid loadout alternative."end
for _, groupIndex in ipairs(set) do
if type(groupIndex) ~= "number"or not selection.groups[groupIndex + 1] then
return nil, "Invalid loadout group."
end
activeGroups[groupIndex + 1] = true
end
else
for groupIndex in ipairs(selection.groups) do
activeGroups[groupIndex] = true
end
end
local selected = {}
for _, weaponIndex in ipairs(selection.fixed or {}) do
if type(weaponIndex) ~= "number"or not data.weapons or not data.weapons[weaponIndex + 1] then
return nil, "Invalid fixed weapon."
end
selected[weaponIndex + 1] = true
end
for groupIndex, group in ipairs(selection.groups) do
if activeGroups[groupIndex] then
local option = group[choices[groupIndex] or 1]
if not option then return nil, "Invalid loadout choice."end
for _, weaponIndex in ipairs(option.weapons or {}) do
if type(weaponIndex) ~= "number"or not data.weapons or not data.weapons[weaponIndex + 1] then
return nil, "Invalid loadout weapon."
end
selected[weaponIndex + 1] = true
end
end
end
local weapons = {}
for weaponIndex, weapon in ipairs(data.weapons or {}) do
if selected[weaponIndex] then weapons[#weapons + 1] = weapon end
end
return weapons
end
local NORMALIZED_CHARACTERS = {
["\226\128\153"] = "'", ["\226\128\152"] = "'",
["\226\128\156"] = '"', ["\226\128\157"] = '"',
["\226\128\144"] = "-", ["\226\128\145"] = "-", ["\226\128\146"] = "-",
["\226\128\147"] = "-", ["\226\128\148"] = "-",
["\226\128\179"] = '"', ["\226\128\178"] = "'",
["\195\162"] = "a", ["\195\180"] = "o",
}
local function cleanText(value, normalize)
if type(value) ~= "string"then return value end
if normalize then
value = value:gsub("[\007\008]", "")
for character, replacement in pairs(NORMALIZED_CHARACTERS) do
value = value:gsub(character, replacement)
end
value = value:gsub("^%s+", ""):gsub("%s+$", "")
end
local parts = {}
for index = 1, #value do
local character = value:sub(index, index)
if character == "&"and value:sub(index - 1, index - 1) ~= "&"
and value:sub(index + 1, index + 1) ~= "&"then
character = "and"
end
parts[#parts + 1] = character
end
return table.concat(parts)
end
local function leadingNumber(value)
local text, digits = tostring(value or ""), ""
for index = 1, #text do
local byte = text:byte(index)
if byte >= 48 and byte <= 57 then
digits = digits .. string.char(byte)
elseif digits ~= ""then
break
end
end
return tonumber(digits)
end
function commandNodeModelData(operative, teamRules)
local node = operative.node
local prepared = type(operative.stats) == "table"
if not prepared and (type(node) ~= "table"or type(node.weapon_types) ~= "table") then
return nil, "Team data needs prepared model fields. Regenerate the team data."
end
local stats = operative.stats
if not prepared then
stats = {
APL = tonumber(operative.apl),
Move = leadingNumber(operative.movement),
Save = leadingNumber(operative.save),
Wounds = tonumber(operative.wounds),
Base = operative.base_size,
}
local missing = {}
for _, key in ipairs({"APL", "Move", "Save", "Wounds"}) do
if not stats[key] then missing[#missing + 1] = key end
end
if #missing > 0 then
return nil, "Missing ".. table.concat(missing, ", ") .. " for "
.. cleanText(operative.name or "unnamed operative") .. ". Regenerate the team data."
end
end
local data = {
name = cleanText(operative.name or ""),
stats = stats,
keywords = {"Operative"}, weapons = {}, abilities = {}, actions = {},
weapon_rules = {}, selection = operative.selection or (node and node.selection),
upgrades = operative.upgrades,
}
for _, name in ipairs(not prepared and node.weapon_rule_names or {}) do
if type(teamRules) ~= "table"or teamRules[name] == nil then
return nil, "Missing weapon rule ".. tostring(name) .. "."
end
data.weapon_rules[name] = teamRules[name]
end
for _, keyword in ipairs(operative.keywords or {}) do
data.keywords[#data.keywords + 1] = cleanText(keyword, true)
end
for index, weapon in ipairs(operative.weapons or {}) do
local kind = weapon.type or (node and node.weapon_types and node.weapon_types[index])
if kind ~= "melee"and kind ~= "ranged"then
return nil, "Invalid weapon classification for ".. data.name .. "."
end
local name = cleanText(weapon.name or "")
local prefix = kind == "melee"and "[F4641D]M[-] "or "[1E87FF]R[-] "
local stats = weapon.stats or {
ATK = weapon.attacks or "", HIT = weapon.hit or "",
DMG = weapon.damage or "", WR = weapon.special_rules or "",
}
data.weapons[#data.weapons + 1] = {
name = prefix .. name, plain_name = name,
stats = {ATK = cleanText(stats.ATK), HIT = cleanText(stats.HIT),
DMG = cleanText(stats.DMG), WR = cleanText(stats.WR)},
}
for rule, description in pairs(weapon.weapon_rules or {}) do
data.weapon_rules[rule] = cleanText(description)
end
end
for _, ability in ipairs(operative.abilities or operative.passive_abilities or {}) do
local name = cleanText(ability.name or "", true)
if name ~= ""then
data.abilities[#data.abilities + 1] = {name = name, text = cleanText(ability.text or ability.description or "", true)}
end
end
for _, action in ipairs(operative.actions or operative.unique_actions or {}) do
local name = cleanText(action.name or "", true)
if name ~= ""then
data.actions[#data.actions + 1] = {name = name, text = cleanText(action.text or action.description or "", true)}
end
end
return data
end
local REPO_BASE_URL = NODE_REPO_BASE_URL or "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/main"
local TEAM_INDEX_URL = REPO_BASE_URL .. "/output/team-urls.json"
local PUBLISHED_URL = type(KT_NODE_MANIFEST_URL) == "string"
and KT_NODE_MANIFEST_URL:match("^(.*/)scripts/command%-node/manifest%.json")
or (REPO_BASE_URL .. "/output/_generic-tts-objects/")
local NODE_LOADER_URL = PUBLISHED_URL .. "command-node-loader.lua"
local WEAPON_RULES_URL = REPO_BASE_URL .. "/config/weapon_rules.json"
local WEAPON_RULE_TYPES_URL = REPO_BASE_URL .. "/config/weapon_rule_types.json"
local teams = {}
local operatives = {}
local counts = {}
local savedCustomTeams = {}
local customBuilder = nil
local slots = {}
local sessionColor = nil
local sessionVersion = 0
local currentTeam = nil
local applying = false
local building = false
local selectedSlot = 1
local activeHelper = nil
local loaderScript = nil
local panelPage = 1
local panelRender = nil
local PANEL_MAX_HEIGHT = 560
local TITLE_HEIGHT = 48
local validSavedCustomTeam
local MODEL_TYPES = {
Custom_Model = true,
Figurine_Custom = true,
Custom_Assetbundle = true,
Figurine = true,
}
local APPLY_ADAPTER = [[
KT_NODE_HELPER_READY = true

function ktCommandNodeApply(params)
    if not params or not params.model or not params.data then return nil end
    local mounted = false
    for _, keyword in ipairs(params.data.keywords or {}) do
        if tostring(keyword):upper() == "MOUNTED" then mounted = true end
    end
    local modelScript
    if type(KT_NODE_MODEL) == "string" and type(KT_NODE_MOVE) == "string" and type(KT_NODE_SPRINT) == "string" then
        -- Shared tools: the extender base + the KT_TOOLS connector (already tagged).
        modelScript = KT_NODE_MODEL .. "\n\n" .. (mounted and KT_NODE_SPRINT or KT_NODE_MOVE)
    else
        local movement = mounted and SPRINT_TOOL_CODE or MOVE_TOOL_CODE
        if type(movement) ~= "string" or movement == "" then
            error("Movement tool missing from the command-node loader.")
        end
        local tag = mounted and "KT_SPRINT_TOOL" or "KT_MOVE_TOOL"
        modelScript = KTUI_MODELSCRIPT .. "\n\n-- START " .. tag .. " --\n"
            .. movement .. "\n-- END " .. tag .. " --\n"
    end
    params.data.description = rebuildDescription(params.data)
    local state = {}
    local raw = params.model.script_state
    if raw and raw ~= "" then
        local ok, decoded = pcall(function() return JSON.decode(raw) end)
        if ok and type(decoded) == "table" then state = decoded end
    end
    local rotation = params.model.getRotation()
    local front = (params.heading - rotation.y) % 360
    state.kt_front = front
    state.uiAngle = (-front) % 360
    state.uiPositionIndex = 1
    -- The player setting up the team owns these models (team-wide rules, table
    -- Save / Ready find "your" operatives by it), as the Extender does.
    local player = params.playerColor and Player and Player[params.playerColor]
    if player and player.steam_id and player.steam_id ~= "" then state.owner = player.steam_id end
    params.model.script_state = JSON.encode(state)
    params.model.measure_movement = true
    params.model.clearButtons()
    params.model.clearInputs()
    params.model.UI.setXml("")
    local changes = diffAndApply(params.model, params.data, params.playerColor, true, modelScript)
    return {applied = true, changes = #changes}
end
]]
local function xmlEscape(value)
return tostring(value or ""):gsub("[%z\1-\8\11\12\14-\31]", ""):gsub("&", "&amp;"):gsub("<", "&lt;")
:gsub(">", "&gt;"):gsub('"', "&quot;"):gsub("'", "&apos;")
end
local function displayName(slug)
return (slug:gsub("-", " "):gsub("%f[%a]%l", string.upper))
end
local function wrapWords(text, width)
local lines, line, longest = {}, nil, 0
for word in text:gmatch("%S+") do
if line and #line + #word + 1 > width then
lines[#lines + 1] = line
line = word
else
line = line and line .. " ".. word or word
end
longest = math.max(longest, #line)
end
lines[#lines + 1] = line
return lines, longest
end
local function slotLabel(index, name)
local lines, longest = wrapWords(index .. ". ".. name, 16)
return table.concat(lines, "\n"), math.min(80, math.floor(1000 / longest))
end
local function notify(color, message, tint)
broadcastToColor(message, color, tint or {1, 0.8, 0.3})
end
local function requestText(url, callback)
WebRequest.get(url, function(response)
local status = tonumber(response.response_code) or 0
if response.is_error or status >= 400 then
local reason = response.error
if not reason or reason == ""then reason = "HTTP ".. tostring(status) end
callback(nil, "Download failed: ".. tostring(reason))
elseif type(response.text) ~= "string"or response.text == ""then
callback(nil, "The downloaded response is empty.")
else
callback(response.text)
end
end)
end
local function requestJson(url, callback)
requestText(url, function(text, errorMessage)
if not text then callback(nil, errorMessage); return end
local ok, data = pcall(function() return JSON.decode(text) end)
if not ok or type(data) ~= "table"then
callback(nil, "The downloaded response is not valid JSON.")
return
end
callback(data)
end)
end
local function compatibleLoader(script)
if type(script) ~= "string"or not script:find("function rebuildDescription", 1, true)
or not script:find("KTUI_MODELSCRIPT", 1, true) then return false end
local declaration = script:find("function diffAndApply", 1, true)
local opening = declaration and script:find("(", declaration, true)
local closing = opening and script:find(")", opening + 1, true)
local signature = closing and script:sub(opening, closing)
return signature and signature:find("replaceScript", 1, true) ~= nil
and signature:find("modelScript", 1, true) ~= nil
end
local function isBareObjectText(text)
local index = 1
while index <= #text do
local byte = text:byte(index)
if byte ~= 32 and byte ~= 9 and byte ~= 10 and byte ~= 13 then break end
index = index + 1
end
if text:byte(index) ~= 123 then return false end
local opening = text:find('"', index + 1, true)
local closing = opening and text:find('"', opening + 1, true)
if not closing then return false end
local firstKey = text:sub(opening + 1, closing - 1)
return firstKey ~= "SaveName"and firstKey ~= "ObjectStates"
end
local function panel(title, rows, footer, rowHeight, rowGroups, controls, controlsHeight, extend)
rowHeight = rowHeight or 34
local spacing = 6
local fixedHeight = 28 + TITLE_HEIGHT + 42 + spacing + (controls and (controlsHeight or 34) + spacing or 0)
local navigationHeight = 28 + spacing
local rowsPerPage = math.max(1, #rows)
if not extend and fixedHeight + #rows * (rowHeight + spacing) > PANEL_MAX_HEIGHT then
rowsPerPage = math.max(1, math.floor(
(PANEL_MAX_HEIGHT - fixedHeight - navigationHeight) / (rowHeight + spacing)))
end
local pages = {{}}
local rowIndex = 1
while rowIndex <= #rows do
local count = rowGroups and rowGroups[rowIndex] or 1
local page = pages[#pages]
if count <= rowsPerPage and #page > 0 and #page + count > rowsPerPage then
page = {}
pages[#pages + 1] = page
end
for offset = 0, count - 1 do
if #page == rowsPerPage then
page = {}
pages[#pages + 1] = page
end
page[#page + 1] = rows[rowIndex + offset]
end
rowIndex = rowIndex + count
end
local pageCount = #pages
panelPage = math.max(1, math.min(panelPage, pageCount))
local visibleRows = pages[panelPage]
local navigation = ""
if pageCount > 1 then
navigation = string.format([[
        <HorizontalLayout spacing="6" minHeight="28" preferredHeight="28" flexibleHeight="0" childForceExpandHeight="false" childForceExpandWidth="false" childAlignment="MiddleCenter">
            <Button id="page_prev" onClick="commandNodePage" preferredWidth="36" flexibleWidth="0" minHeight="28" preferredHeight="28" flexibleHeight="0" fontSize="16" colors="#34454A|#56686D|#293336|#333333" textColor="#FFFFFF" interactable="%s">&lt;</Button>
            <Text preferredWidth="80" flexibleWidth="0" preferredHeight="28" flexibleHeight="0" fontSize="14" color="#FFFFFF">%d / %d</Text>
            <Button id="page_next" onClick="commandNodePage" preferredWidth="36" flexibleWidth="0" minHeight="28" preferredHeight="28" flexibleHeight="0" fontSize="16" colors="#34454A|#56686D|#293336|#333333" textColor="#FFFFFF" interactable="%s">&gt;</Button>
        </HorizontalLayout>]], tostring(panelPage > 1), panelPage, pageCount, tostring(panelPage < pageCount))
end
local nodeScale = self.getScale()
local halfDepth = self.getBoundsNormalized().size.z * 0.5
local panelHeight = fixedHeight + #visibleRows * (rowHeight + spacing)
+ (pageCount > 1 and navigationHeight or 0)
local panelScale = 0.8
local panelPosition = halfDepth / nodeScale.z * 100 + panelHeight * panelScale * 0.5
local xml = string.format([[
<Panel id="nodePanel" width="650" height="%d" position="0 %.3f -80" rotation="0 0 180" scale="%.2f %.2f 1"
       color="#171D1FF2" padding="14 14 14 14">
  <VerticalLayout spacing="6" childForceExpandWidth="true" childForceExpandHeight="false">
    <Text fontSize="25" fontStyle="Bold" color="#FFFFFF" alignment="UpperCenter" preferredHeight="%d">%s</Text>
    %s
    %s
    %s
        <HorizontalLayout spacing="6" preferredHeight="42" flexibleHeight="0" childForceExpandHeight="false">%s</HorizontalLayout>
  </VerticalLayout>
</Panel>]], panelHeight, panelPosition, panelScale, panelScale,
TITLE_HEIGHT, xmlEscape(title), table.concat(visibleRows), navigation, controls or "", footer)
self.UI.setXml(xml)
end
local function button(id, action, label, tint)
return string.format('<Button id="%s" onClick="%s" minHeight="34" preferredHeight="34" flexibleHeight="0" fontSize="17" '
.. 'colors="%s|#56686D|#293336|#333333" textColor="#FFFFFF">%s</Button>',
id, action, tint or "#34454A", xmlEscape(label))
end
local function listRow(index, content)
return string.format('<HorizontalLayout preferredHeight="42" flexibleHeight="0" spacing="4" padding="10 4 3 3" '
.. 'childForceExpandWidth="false" childForceExpandHeight="false" childAlignment="MiddleLeft" color="%s">%s</HorizontalLayout>',
index % 2 == 0 and "#FFFFFF14"or "#00000000", content)
end
local function showTeams()
panelRender = showTeams
local buttons = {}
for index, team in ipairs(teams) do
buttons[#buttons + 1] = button("team_".. index, "commandNodeChooseTeam", team.name)
end
local columns, cellWidth, cellHeight, spacing = 3, 290, 36, 6
local rowCount = math.ceil(#teams / columns)
local gridHeight = rowCount * cellHeight + math.max(0, rowCount - 1) * spacing
local panelHeight = 28 + 48 + 8 + 40 + 8 + gridHeight + 8 + 40
local panelWidth = columns * cellWidth + (columns - 1) * spacing + 28
local nodeScale = self.getScale()
local scaleX, scaleY = 0.8 / nodeScale.x, 0.8 / nodeScale.z
local halfDepth = self.getBoundsNormalized().size.z * 0.5
local position = halfDepth / nodeScale.z * 100 + panelHeight * scaleY * 0.5
self.UI.setXml(string.format([[
<Panel id="nodePanel" width="%d" height="%d" position="0 %.3f -80" rotation="0 0 180" scale="%.4f %.4f 1"
       color="#171D1FF2" padding="14 14 14 14">
  <VerticalLayout spacing="8" childForceExpandWidth="true" childForceExpandHeight="false">
    <Text fontSize="25" fontStyle="Bold" color="#FFFFFF" alignment="UpperCenter" preferredHeight="48">Choose a team</Text>
    <HorizontalLayout spacing="8" preferredHeight="40" flexibleHeight="0" childForceExpandWidth="false" childForceExpandHeight="false">
      <InputField id="node_team_search" onValueChanged="commandNodeSearch" onSubmit="commandNodeSubmit" placeholder="Search teams..."
                  flexibleWidth="1" preferredHeight="40" fontSize="18"></InputField>
      <Button id="cancel" onClick="commandNodeCancel" preferredWidth="120" flexibleWidth="0" preferredHeight="40" fontSize="17"
              colors="#34454A|#56686D|#293336|#333333" textColor="#FFFFFF">Cancel</Button>
    </HorizontalLayout>
    <GridLayout cellSize="%d %d" spacing="%d %d" constraint="FixedColumnCount" constraintCount="%d"
                preferredHeight="%d" flexibleHeight="0">%s</GridLayout>
    <HorizontalLayout preferredHeight="40" flexibleHeight="0" childForceExpandWidth="false"
                      childForceExpandHeight="false" childAlignment="MiddleCenter" spacing="10">
      <Button id="custom_teams" onClick="commandNodeShowCustomTeams" preferredWidth="240" flexibleWidth="0"
              preferredHeight="40" fontSize="17" colors="#237A60|#56686D|#293336|#333333"
              textColor="#FFFFFF">Custom teams</Button>
      <Button id="edit_model" onClick="commandNodeEditModel" preferredWidth="240" flexibleWidth="0"
              preferredHeight="40" fontSize="17" colors="#237A60|#56686D|#293336|#333333"
              textColor="#FFFFFF">Edit a model</Button>
    </HorizontalLayout>
  </VerticalLayout>
</Panel>]], panelWidth, panelHeight, position, scaleX, scaleY,
cellWidth, cellHeight, spacing, spacing, columns, gridHeight, table.concat(buttons)))
end
local function showRoster()
panelRender = showRoster
local rows = {}
for index, operative in ipairs(operatives) do
rows[#rows + 1] = listRow(index, string.format(
'<Text flexibleWidth="1" fontSize="16" color="#FFFFFF" alignment="MiddleLeft" horizontalOverflow="Truncate">%s</Text>'
.. '<Button id="minus_%d" onClick="commandNodeChangeCount" preferredWidth="58" flexibleWidth="0" preferredHeight="36" fontSize="20">-</Button>'
.. '<Text preferredWidth="48" flexibleWidth="0" fontSize="16" color="#FFFFFF">%d</Text>'
.. '<Button id="plus_%d" onClick="commandNodeChangeCount" preferredWidth="58" flexibleWidth="0" preferredHeight="36" fontSize="20">+</Button>',
xmlEscape(operative.name), index, counts[index] or 0, index))
end
local controls, controlsHeight
if not currentTeam.custom then
controlsHeight = currentTeam.counterRule and 74 or 34
controls = '<VerticalLayout preferredHeight="'.. controlsHeight .. '" flexibleHeight="0" spacing="6" childForceExpandHeight="false">'
.. button("setup_cardbox", "commandNodeToggleCardbox",
currentTeam.useCardbox and "Cardbox added (tokens + dice)"or "Add cardbox (tokens + dice)",
currentTeam.useCardbox and "#237A60"or nil)
if currentTeam.counterRule then
local name = currentTeam.counterRule.name
controls = controls .. '<HorizontalLayout preferredHeight="34" flexibleHeight="0" spacing="6" childForceExpandHeight="false">'
.. button("setup_rules", "commandNodeToggleRules",
currentTeam.useSpecialRules and name .. " added"or "Add ".. name,
currentTeam.useSpecialRules and "#237A60"or nil)
if currentTeam.counterRule.options and currentTeam.useSpecialRules and not currentTeam.counterRule.per_operative then
controls = controls .. button("choose_rules", "commandNodeChooseRules", "Select ".. name)
end
controls = controls .. '</HorizontalLayout>'
end
controls = controls .. '</VerticalLayout>'
end
panel(currentTeam.name, rows,
button("back", "commandNodeBackToTeams", "Teams")
.. button("next", "commandNodeNext", "Next", "#237A60")
.. button("cancel", "commandNodeCancel", "Cancel"), 42, nil, controls, controlsHeight)
end
local function isSessionPlayer(player)
return player and player.color == sessionColor
end
local function ruleChoiceCount(rule)
local count = rule.select or 1
for _, override in pairs(rule.operative_select_count or {}) do count = math.max(count, override) end
return count
end
local function showRuleChoices()
panelRender = showRuleChoices
local rule = currentTeam.counterRule
local rows, groups = {}, {}
for choice = 1, ruleChoiceCount(rule) do
groups[#rows + 1] = #rule.options + 1
local label = ruleChoiceCount(rule) == 1 and "Choose one"or (choice == 1 and "Primary"or "Secondary")
rows[#rows + 1] = '<Text preferredHeight="26" fontSize="16" color="#A8BEB7">'.. label .. '</Text>'
for index, option in ipairs(rule.options) do
rows[#rows + 1] = button("rule_".. choice .. "_".. index, "commandNodeRuleOption",
(currentTeam.ruleChoices[choice] == index and "[x] "or "[ ] ") .. option.name)
end
end
panel(rule.name, rows, button("rules_done", "commandNodeRulesDone", "Done", "#237A60"), nil, groups)
end
function commandNodeChooseRules(player)
if not isSessionPlayer(player) or panelRender ~= showRoster or not currentTeam.useSpecialRules then return end
if not currentTeam.counterRule or not currentTeam.counterRule.options then return end
panelPage = 1
showRuleChoices()
end
function commandNodeRuleOption(player, _, id)
if not isSessionPlayer(player) or panelRender ~= showRuleChoices then return end
local choice, option = id:match("^rule_(%d+)_(%d+)$")
choice, option = tonumber(choice), tonumber(option)
local rule = currentTeam.counterRule
if not choice or not option or choice > ruleChoiceCount(rule) or not rule.options[option] then return end
local previous = currentTeam.ruleChoices[choice]
for index, selected in ipairs(currentTeam.ruleChoices) do
if index ~= choice and selected == option then currentTeam.ruleChoices[index] = previous end
end
currentTeam.ruleChoices[choice] = option
showRuleChoices()
end
function commandNodeRulesDone(player)
if not isSessionPlayer(player) or panelRender ~= showRuleChoices then return end
panelPage = 1
currentTeam.rulesChosen = true
showRoster()
if currentTeam.continueAfterRules then
currentTeam.continueAfterRules = false
commandNodeNext(player)
end
end
function commandNodeToggleRules(player)
if not isSessionPlayer(player) or panelRender ~= showRoster or building then return end
currentTeam.useSpecialRules = not currentTeam.useSpecialRules
showRoster()
end
function commandNodeToggleCardbox(player)
if not isSessionPlayer(player) or panelRender ~= showRoster or building then return end
currentTeam.useCardbox = not currentTeam.useCardbox
showRoster()
end
function commandNodeNext(player)
if not isSessionPlayer(player) or applying or building or panelRender ~= showRoster then return end
local rule = currentTeam.counterRule
if currentTeam.useSpecialRules and rule and rule.options and not rule.per_operative and not currentTeam.rulesChosen then
local total = 0
for _, count in pairs(counts) do total = total + count end
if total > 0 then
currentTeam.continueAfterRules = true
panelPage = 1
showRuleChoices()
return
end
end
if commandNodeCreateSlots(player) then commandNodeSpawnSupplies(player) end
end
function commandNodePage(player, _, id)
if not isSessionPlayer(player) or not panelRender then return end
if id == "page_prev"then panelPage = panelPage - 1 end
if id == "page_next"then panelPage = panelPage + 1 end
panelRender()
end
local function teamMatches(team, needle)
return needle == ""or team.name:lower():find(needle, 1, true) ~= nil
or team.slug:find(needle, 1, true) ~= nil
end
function commandNodeSearch(player, value)
if not isSessionPlayer(player) or panelRender ~= showTeams then return end
local needle = (value or ""):lower()
for index, team in ipairs(teams) do
self.UI.setAttribute("team_".. index, "active", tostring(teamMatches(team, needle)))
end
end
function commandNodeSubmit(player, value)
if not isSessionPlayer(player) or panelRender ~= showTeams then return end
local needle = (value or ""):lower()
local found, count = nil, 0
for index, team in ipairs(teams) do
if teamMatches(team, needle) then found, count = index, count + 1 end
end
if count == 1 then
commandNodeChooseTeam(player, nil, "team_".. found)
else
notify(player.color, count == 0 and "No team matches '".. (value or "") .. "'."
or count .. " teams match; type more or click one.")
end
end
local loadSavedCustomTeam
local spawnEditTile, readEditModel, applyEdit
local function getBuilder()
if customBuilder then return customBuilder end
if type(KT_CUSTOM_TEAM_BUILDER) ~= "function"then
notify(sessionColor, "This node has no custom-team builder. Update the node.", {1, 0.3, 0.3})
return nil
end
do
local executed, factory = pcall(KT_CUSTOM_TEAM_BUILDER)
if not executed or type(factory) ~= "function"then
notify(sessionColor, "Custom-team builder could not be initialized: ".. tostring(factory), {1, 0.3, 0.3})
return nil
end
local configured, builder = pcall(factory, {
panel = panel, button = button, xmlEscape = xmlEscape, showTeams = showTeams,
setRender = function(render) panelRender = render end,
resetPage = function() panelPage = 1 end,
getPage = function() return panelPage end,
setPage = function(page) panelPage = page end,
isSessionPlayer = isSessionPlayer, validSavedCustomTeam = validSavedCustomTeam,
savedCustomTeams = savedCustomTeams, requestText = requestText, requestJson = requestJson,
loaderUrl = NODE_LOADER_URL .. "?v=".. tostring(os.time()),
rulesUrl = WEAPON_RULES_URL .. "?v=".. tostring(os.time()),
ruleTypesUrl = WEAPON_RULE_TYPES_URL .. "?v=".. tostring(os.time()),
compatibleLoader = compatibleLoader,
getLoaderScript = function() return loaderScript end,
setLoaderScript = function(script) loaderScript = script end,
notify = function(message, tint) notify(sessionColor, message, tint) end,
saveTeam = function(team)
if #savedCustomTeams >= 20 then return false, "This node can store up to 20 custom teams."end
for _, existing in ipairs(savedCustomTeams) do
if existing.name:lower() == team.name:lower() then
return false, "A saved custom team already uses that name."
end
end
if not validSavedCustomTeam(team) then return false, "Custom-team data is incomplete."end
savedCustomTeams[#savedCustomTeams + 1] = team
return true
end,
enterRoster = loadSavedCustomTeam,
spawnEditTile = function() return spawnEditTile() end,
readEditModel = function() return readEditModel() end,
applyEdit = function(operative, guid) return applyEdit(operative, guid) end,
})
if not configured or type(builder) ~= "table"or type(builder.cancel) ~= "function"
or type(builder.showTeams) ~= "function"or type(builder.editModel) ~= "function"then
notify(sessionColor, "Custom-team builder did not initialize correctly.", {1, 0.3, 0.3})
return nil
end
customBuilder = builder
return builder
end
end
function commandNodeShowCustomTeams(player)
if not isSessionPlayer(player) or panelRender ~= showTeams then return end
local builder = getBuilder()
if builder then panelRender = nil; builder.showTeams() end
end
function commandNodeEditModel(player)
if not isSessionPlayer(player) or panelRender ~= showTeams then return end
local builder = getBuilder()
if builder then panelRender = nil; builder.editModel() end
end
loadSavedCustomTeam = function(team)
local cards = {}
local teamKeyword = team.name:upper()
for _, saved in ipairs(team.operatives) do
local operative, keywords = {}, {teamKeyword}
for key, value in pairs(saved) do operative[key] = value end
for _, keyword in ipairs(saved.keywords or {}) do
if tostring(keyword):upper() ~= teamKeyword then keywords[#keywords + 1] = keyword end
end
operative.keywords = keywords
local data, errorMessage = commandNodeModelData(operative)
if not data then
notify(sessionColor, "Could not load ".. operative.name .. ": ".. tostring(errorMessage), {1, 0.3, 0.3})
showTeams()
return
end
cards[#cards + 1] = {name = data.name, data = data}
end
operatives = cards
currentTeam = {name = team.name, useCardbox = false, useSpecialRules = false, custom = true}
counts = {}
panelPage = 1
showRoster()
end
local started = false
local checkingUpdate = false
local resumeColor = nil
local refreshedColor, refreshedVersion = nil, nil
local function setStartVisible(visible)
self.editButton({index = 0, label = visible and "Start"or "",
width = visible and 900 or 0, height = visible and 320 or 0})
end
validSavedCustomTeam = function(team)
if type(team) ~= "table"or type(team.name) ~= "string"or team.name == ""
or #team.name > 40 or type(team.operatives) ~= "table"
or #team.operatives < 1 or #team.operatives > 24 then
return false
end
for _, operative in ipairs(team.operatives) do
if type(operative) ~= "table"then return false end
local stats = operative.stats
if type(operative.name) ~= "string"or operative.name == ""
or type(stats) ~= "table"or not tonumber(stats.APL)
or not tonumber(stats.Move) or not tonumber(stats.Save)
or not tonumber(stats.Wounds) or type(stats.Base) ~= "string"
or type(operative.weapons) ~= "table"or type(operative.abilities) ~= "table"
or type(operative.actions) ~= "table"or type(operative.keywords) ~= "table"then
return false
end
end
return true
end
local function updateNode(playerColor, continue, refresh)
local function done(text)
if refresh and playerColor then
broadcastToColor("[Command Node] ".. text, playerColor, {1, 0.75, 0.3})
end
return continue()
end
if type(KT_NODE_MANIFEST_URL) ~= "string"then return done("No update address; keeping this version.") end
WebRequest.get(KT_NODE_MANIFEST_URL .. "?t=".. tostring(os.time()), function(req)
if req.is_error then return done("Could not read the manifest; keeping this version.") end
local ok, data = pcall(function() return JSON.decode(req.text or "") end)
local entry = ok and type(data) == "table"and data.node
if type(entry) ~= "table"or type(entry.version) ~= "string"or not entry.version:match("^[%w%._%-]+$") then
return done("Could not read the manifest; keeping this version.")
end
if entry.version == KT_NODE_VERSION then
return done("Already up to date (version ".. KT_NODE_VERSION .. ").")
end
if playerColor then
broadcastToColor("[Command Node] A newer node (".. entry.version .. ") is published: replace this"
.. " Command Node to get it. This one keeps working.", playerColor, {1, 0.75, 0.3})
end
return continue()
end)
end
function onSave()
if not resumeColor and not refreshedColor and #savedCustomTeams == 0 then return ""end
local state = {customTeams = savedCustomTeams}
if resumeColor then
state.resume = resumeColor
state.at = os.time()
elseif refreshedColor then
state.refreshed, state.version, state.at = refreshedColor, refreshedVersion, os.time()
end
return JSON.encode(state)
end
function onLoad(savedState)
local onMain = REPO_BASE_URL:sub(-5) == "/main"
self.setName("Kill Team Command Node".. (onMain and ""or " (acc)"))
local scale = self.getScale()
local arrowHeight = (self.getBoundsNormalized().size.y * 0.5 + 0.05) / scale.y
self.setVectorLines({{
points = {
{0, arrowHeight, -0.35 / scale.z},
{0, arrowHeight, 0.45 / scale.z},
{-0.18 / scale.x, arrowHeight, 0.15 / scale.z},
{0, arrowHeight, 0.45 / scale.z},
{0.18 / scale.x, arrowHeight, 0.15 / scale.z},
},
color = {0.85, 1, 0.9}, thickness = 0.04,
}})
for _, object in ipairs(getObjectsWithTag("KTCommandNodeSlot-".. self.getGUID())) do
object.destruct()
end
self.createButton({label = "Start", click_function = "commandNodeStart", function_owner = self,
position = {0, arrowHeight, -1.2}, width = 900, height = 320, font_size = 180,
color = {0.15, 0.45, 0.36}, font_color = {1, 1, 1}})
local ok, saved = false, nil
if type(savedState) == "string"and savedState ~= ""then
ok, saved = pcall(function() return JSON.decode(savedState) end)
end
if ok and type(saved) == "table"then
for _, team in ipairs(type(saved.customTeams) == "table"and saved.customTeams or {}) do
if validSavedCustomTeam(team) and #savedCustomTeams < 20 then
savedCustomTeams[#savedCustomTeams + 1] = team
else
print("Command Node: ignored an invalid or excess saved custom team.")
end
end
if type(saved.resume) == "string"and tonumber(saved.at)
and math.abs(os.time() - tonumber(saved.at)) < 60 then
started = true
setStartVisible(false)
Wait.frames(function() commandNodeStart(nil, saved.resume) end, 5)
end
if type(saved.refreshed) == "string"and tonumber(saved.at)
and math.abs(os.time() - tonumber(saved.at)) < 60 then
notify(saved.refreshed, "[Command Node] Updated to ".. tostring(saved.version) .. ".")
end
end
self.addContextMenuItem("Check for update", function(playerColor)
if sessionColor or checkingUpdate then
notify(playerColor, "Finish or cancel the current setup first.")
return
end
checkingUpdate = true
updateNode(playerColor, function() checkingUpdate = false end, true)
end)
end
function commandNodeStart(_, playerColor)
if sessionColor or checkingUpdate then
notify(playerColor, "A setup is already in progress.")
return
end
if not started then
started = true
checkingUpdate = true
setStartVisible(false)
panel("Checking for updates...", {}, "")
updateNode(playerColor, function()
checkingUpdate = false
commandNodeStart(nil, playerColor)
end)
return
end
sessionColor = playerColor
setStartVisible(false)
sessionVersion = sessionVersion + 1
loaderScript = nil
local version = sessionVersion
panel("Loading teams...", {}, button("cancel", "commandNodeCancel", "Cancel"))
requestJson(TEAM_INDEX_URL .. "?v=".. tostring(os.time()), function(index, errorMessage)
if version ~= sessionVersion then return end
if not index then
sessionColor = nil
self.UI.setXml("")
setStartVisible(true)
notify(playerColor, errorMessage, {1, 0.3, 0.3})
return
end
teams = {}
for slug, entry in pairs(index) do
if type(slug) == "string"and slug:match("^[a-z0-9][a-z0-9%-]*$")
and type(entry) == "table"and type(entry.team_url) == "string"then
teams[#teams + 1] = {name = displayName(slug), slug = slug}
end
end
table.sort(teams, function(left, right) return left.name:lower() < right.name:lower() end)
if #teams == 0 then
sessionColor = nil
self.UI.setXml("")
setStartVisible(true)
notify(playerColor, "No teams are available.", {1, 0.3, 0.3})
return
end
panelPage = 1
showTeams()
end)
end
function commandNodeChooseTeam(player, _, id)
if not isSessionPlayer(player) or panelRender ~= showTeams then return end
local index = tonumber(id:match("^team_(%d+)$"))
local team = index and teams[index]
if not team then return end
panelRender = nil
sessionVersion = sessionVersion + 1
local version = sessionVersion
panel("Loading ".. team.name .. "...", {}, button("cancel", "commandNodeCancel", "Cancel"))
local teamBase = REPO_BASE_URL .. "/output/".. team.slug
local metadataUrl = teamBase .. "/".. team.slug .. "-object-urls.json?v=".. tostring(os.time())
requestJson(metadataUrl, function(metadata, errorMessage)
if version ~= sessionVersion then return end
if not metadata then
notify(sessionColor, errorMessage, {1, 0.3, 0.3})
showTeams()
return
end
if metadata.team ~= team.slug or type(metadata.team_data) ~= "table"
or type(metadata.team_data.url) ~= "string"or metadata.team_data.url == ""then
notify(sessionColor, "Team data is not published for ".. team.name .. ".", {1, 0.3, 0.3})
showTeams()
return
end
local hash = metadata.team_data.hash
local dataVersion = type(hash) == "string"and hash:match("^[a-fA-F0-9]+$") and hash or tostring(os.time())
local dataUrl = teamBase .. "/data/".. team.slug .. "-team-data.json?v=".. dataVersion
requestJson(dataUrl, function(payload, dataError)
if version ~= sessionVersion then return end
if not payload then
notify(sessionColor, dataError, {1, 0.3, 0.3})
showTeams()
return
end
if payload.team ~= team.slug or type(payload.datacards) ~= "table"or #payload.datacards == 0 then
notify(sessionColor, "Invalid operative data for ".. team.name .. ".", {1, 0.3, 0.3})
showTeams()
return
end
local cards = {}
for _, operative in ipairs(payload.datacards) do
local data, conversionError = commandNodeModelData(operative, payload.node_weapon_rules)
if not data then
notify(sessionColor, conversionError, {1, 0.3, 0.3})
showTeams()
return
end
cards[#cards + 1] = {name = data.name, data = data}
end
table.sort(cards, function(left, right) return left.name:lower() < right.name:lower() end)
operatives = cards
currentTeam = team
currentTeam.useCardbox = false
currentTeam.useSpecialRules = true
currentTeam.cardboxPath = type(metadata.box) == "table"and type(metadata.box.url) == "string"
and metadata.box.url:match("/output/([^?]+)") or nil
counts = {}
panelPage = 1
local function ready(script, loaderError)
if version ~= sessionVersion then return end
local metadata
if type(script) == "string"then
local marker = "NODE_COUNTER_SETUP = [====["
local opening = script:find(marker, 1, true)
if opening then
local start = opening + #marker
local closing = script:find("]====]", start, true)
if closing then metadata = script:sub(start, closing - 1) end
end
end
local ok, rules = pcall(function() return metadata and JSON.decode(metadata) end)
if not compatibleLoader(script) or not ok or type(rules) ~= "table"then
notify(sessionColor, loaderError or "Published loader needs the special-rule setup update.", {1, 0.3, 0.3})
showTeams()
return
end
loaderScript = script
currentTeam.counterRule = rules[currentTeam.slug]
currentTeam.ruleChoices = {}
local rule = currentTeam.counterRule
if rule and rule.options then
local texts = {}
for _, factionRule in ipairs(payload.faction_rules or {}) do
for _, option in ipairs(factionRule.options or {}) do
texts[cleanText(option.name, true):lower()] = option.text
end
end
for _, option in ipairs(rule.options) do
local linked = option.rule and texts[cleanText(option.rule, true):lower()]
option.text = option.text or texts[cleanText(option.name, true):lower()]
or (linked and (option.rule .. ": ".. linked)) or ""
end
for choice = 1, ruleChoiceCount(rule) do currentTeam.ruleChoices[choice] = choice end
end
showRoster()
end
requestText(NODE_LOADER_URL .. "?v=".. tostring(os.time()), ready)
end)
end)
end
function commandNodeSpawnSupplies(player)
if not isSessionPlayer(player) or not currentTeam or applying then return end
local team = currentTeam
if not team.useCardbox or team.suppliesBusy or team.suppliesSpawned then return end
local path = team.cardboxPath
local prefix = team.slug .. "/tts_objects/"
if not path or path:sub(1, #prefix) ~= prefix or path:sub(-5) ~= ".json"
or path:find("..", 1, true) then
notify(sessionColor, "No published cardbox is available for this team.", {1, 0.3, 0.3})
return
end
local version = sessionVersion
local color = sessionColor
local function refreshRoster()
if panelRender == showRoster and not building then showRoster() end
end
team.suppliesBusy = true
refreshRoster()
local finished = false
local function finish(errorMessage)
if finished then return end
finished = true
team.suppliesBusy = false
if version ~= sessionVersion then return end
if errorMessage then
notify(color, errorMessage, {1, 0.3, 0.3})
else
team.suppliesSpawned = true
notify(color, "Team cardbox spawned.", {0.3, 1, 0.5})
end
refreshRoster()
end
requestText(REPO_BASE_URL .. "/output/".. path .. "?v=".. tostring(os.time()), function(text, errorMessage)
if finished then return end
if version ~= sessionVersion then finish(); return end
if not text then finish(errorMessage); return end
local spawnJson = text
if not isBareObjectText(text) then
local ok, payload = pcall(function() return JSON.decode(text) end)
local root = ok and type(payload) == "table"and (payload.ObjectStates and payload.ObjectStates[1] or payload)
if type(root) ~= "table"or type(root.Name) ~= "string"then
finish("Invalid team cardbox object: ".. path)
return
end
spawnJson = JSON.encode(root)
end
local scale = self.getScale()
local side = math.max(self.getBoundsNormalized().size.x * 0.5, 2.6 * scale.x) + 3
local called, object = pcall(function()
return spawnObjectJSON({json = spawnJson,
position = self.positionToWorld({side / scale.x, 1 / scale.y, 3 / scale.z}),
rotation = self.getRotation()})
end)
finish((not called or not object) and "Could not spawn the team cardbox; try again."or nil)
end)
Wait.time(function() finish("Team cardbox timed out; please try again.") end, 30)
end
function commandNodeChangeCount(player, _, id)
if not isSessionPlayer(player) then return end
local action, index = id:match("^(%a+)_(%d+)$")
index = tonumber(index)
if not index or not operatives[index] then return end
local change = action == "plus"and 1 or -1
counts[index] = math.max(0, math.min(20, (counts[index] or 0) + change))
showRoster()
end
function commandNodeBackToTeams(player)
if isSessionPlayer(player) then panelPage = 1; showTeams() end
end
local function clearSlots()
for _, slot in ipairs(slots) do
local object = slot.guid and getObjectFromGUID(slot.guid)
if object then object.destruct() end
end
slots = {}
end
local slotColumnSpacing, slotRowSpacing = 0, 0
local function baseDimensions(raw)
local width, depth = tostring(raw or ""):match("(%d+%.?%d*)%s*[xX]%s*(%d+%.?%d*)")
if not width then width = tostring(raw or ""):match("(%d+%.?%d*)") end
width = tonumber(width) or 32
depth = tonumber(depth) or width
return math.min(width, depth) / 25.4, math.max(width, depth) / 25.4
end
local function slotStat(slot, key)
local overrides = slot and slot.overrides
if overrides and overrides[key] ~= nil then return overrides[key] end
return operatives[slot.operative].data.stats[key]
end
local function slotDimensions(operative, base)
local mounted = false
for _, keyword in ipairs(operative.data.keywords or {}) do
if tostring(keyword):upper() == "MOUNTED"then mounted = true end
end
local width, depth = baseDimensions(base or operative.data.stats.Base)
return 60 / 25.4, (mounted and 70 or 60) / 25.4, width, depth
end
local function drawSlotBase(marker, slot)
local width, depth = baseDimensions(slotStat(slot, "Base"))
local scale = marker.getScale()
local height = marker.getBoundsNormalized().size.y * 0.5 / scale.y + 0.05 / scale.y
local radiusX, radiusZ = width * 0.5, depth * 0.5
local ring = {}
for step = 0, 48 do
local angle = step / 48 * math.pi * 2
ring[#ring + 1] = {math.sin(angle) * radiusX / scale.x, height, math.cos(angle) * radiusZ / scale.z}
end
local arm = math.min(radiusX, radiusZ) * 0.4
local tip = radiusZ - 0.08
local color = slot.overrides and {1, 0.75, 0.3} or {0.85, 1, 0.9}
marker.setVectorLines({
{points = ring, color = color, thickness = 0.03},
{points = {
{-arm / scale.x, height, (tip - arm) / scale.z},
{0, height, tip / scale.z},
{arm / scale.x, height, (tip - arm) / scale.z},
}, color = color, thickness = 0.05},
})
end
local function ruleAppliesTo(rule, keywords)
if not rule.applies_to then return true end
for _, keyword in ipairs(rule.applies_to) do
for _, operativeKeyword in ipairs(keywords or {}) do
if keyword:upper() == operativeKeyword:upper() then return true end
end
end
return false
end
local function slotRule(slot)
local rule = currentTeam and currentTeam.counterRule
if not (currentTeam.useSpecialRules and rule and rule.options and rule.per_operative) then return nil end
return ruleAppliesTo(rule, operatives[slot.operative].data.keywords) and rule or nil
end
local function hasWeaponLoadout(slot)
local selection = operatives[slot.operative].data.selection
return selection and selection.groups and #selection.groups > 0
end
local function hasLoadout(slot)
return hasWeaponLoadout(slot) or slotRule(slot) ~= nil
end
local function loadoutButtonLabel(slot)
return (slot.loadoutChosen or slot.ruleChoice) and "Change loadout"or "Choose loadout"
end
local function activeGroups(slot, selection)
local active = {}
if selection.exclusive_sets and #selection.exclusive_sets > 0 then
for _, group in ipairs(selection.exclusive_sets[slot.selectedSet] or {}) do active[group + 1] = true end
else
for group in ipairs(selection.groups) do active[group] = true end
end
return active
end
local function loadoutSummary(slot)
local selection = operatives[slot.operative].data.selection
local lines, longest = {}, 1
local function add(text)
local wrapped, width = wrapWords(text, 22)
for _, line in ipairs(wrapped) do lines[#lines + 1] = line end
longest = math.max(longest, width)
end
if hasWeaponLoadout(slot) then
if slot.loadoutChosen then
local active = activeGroups(slot, selection)
for groupIndex, group in ipairs(selection.groups) do
local option = active[groupIndex] and group[slot.choices[groupIndex] or 1]
if option then add(cleanText(option.label or "Option", true)) end
end
else
add("All weapons")
end
end
local rule = slotRule(slot)
if rule then
local option = slot.ruleChoice and rule.options[slot.ruleChoice]
add(option and option.name or ("Choose ".. rule.name))
end
return table.concat(lines, "\n"), math.min(50, math.floor(1000 / longest))
end
local function statsButtonLabel(slot)
return slot.overrides and "Stats changed"or "Change stats"
end
local function updateSlotArea(slot)
local tileWidth, tileDepth, width, depth = slotDimensions(operatives[slot.operative], slotStat(slot, "Base"))
slot.width = math.min(math.max(tileWidth, width), slotColumnSpacing)
slot.depth = math.min(math.max(tileDepth, depth), slotRowSpacing)
end
local function refreshSlotTile(slot)
local marker = getObjectFromGUID(slot.guid)
if not marker then return end
if hasLoadout(slot) then
local summary, fontSize = loadoutSummary(slot)
marker.editButton({index = 1, label = loadoutButtonLabel(slot)})
marker.editButton({index = 2, label = summary, font_size = fontSize})
end
marker.editButton({index = slot.statsButton, label = statsButtonLabel(slot),
color = slot.overrides and {0.6, 0.4, 0.1} or {0.2, 0.27, 0.29}})
drawSlotBase(marker, slot)
updateSlotArea(slot)
end
local function showSlots()
panelRender = showSlots
local rows = {}
for index, slot in ipairs(slots) do
local operative = operatives[slot.operative]
local loadout = ""
if hasLoadout(slot) then
loadout = button("slot_".. index, "commandNodeSelectSlot", loadoutButtonLabel(slot))
:gsub('preferredHeight=', 'preferredWidth="170" flexibleWidth="0" preferredHeight=', 1)
end
local stats = button("stats_".. index, "commandNodeEditStats", statsButtonLabel(slot),
slot.overrides and "#99661A"or nil)
:gsub('preferredHeight=', 'preferredWidth="150" flexibleWidth="0" preferredHeight=', 1)
rows[#rows + 1] = listRow(index, string.format(
'<Text flexibleWidth="1" fontSize="16" color="#FFFFFF" alignment="MiddleLeft" horizontalOverflow="Truncate">%s</Text>%s%s',
xmlEscape(index .. ". ".. operative.name), stats, loadout))
end
panel("Place models on tiles: ".. currentTeam.name, rows,
button("slots_back", "commandNodeSlotsBack", "Back")
.. button("confirm", "commandNodeConfirm", "Confirm", "#237A60")
.. button("cancel", "commandNodeCancel", "Cancel"), 42)
end
local STAT_FIELDS = {
{key = "Base", label = "Base (mm, 32 or 60x35)"},
{key = "Wounds", label = "Wounds", min = 1, max = 99},
{key = "Move", label = "Move (inches)", min = 1, max = 20},
{key = "APL", label = "APL", min = 1, max = 6},
{key = "Save", label = "Save (3 = 3+)", min = 2, max = 6},
}
local statsDraft = {}
local function statText(key, value)
if value == nil then return ""end
if key == "Save"then return tostring(value) .. "+"end
return tostring(value)
end
local function parseBase(text)
text = tostring(text or ""):lower():gsub("mm", ""):gsub("%s", "")
local first, second = text:match("^(%d+%.?%d*)x(%d+%.?%d*)$")
first = tonumber(first or text:match("^(%d+%.?%d*)$"))
second = tonumber(second) or first
if not first or first < 20 or first > 200 or second < 20 or second > 200 then return nil end
if first == second then return first end
return string.format("%gx%g", math.max(first, second), math.min(first, second))
end
function commandNodeParseStats(draft, original)
local overrides = {}
for _, field in ipairs(STAT_FIELDS) do
local text = tostring(draft[field.key] or "")
local value
if field.key == "Base"then
value = parseBase(text)
if not value then return nil, "Base must be a size in mm between 20 and 200, like 32 or 60x35."end
else
value = tonumber((text:gsub('[%s"+]', ""):gsub("\226\128\179", "")))
if not value or value % 1 ~= 0 or value < field.min or value > field.max then
return nil, field.label .. " must be a whole number from ".. field.min .. " to ".. field.max .. "."
end
end
if tostring(value) ~= tostring(original[field.key]) then overrides[field.key] = value end
end
return next(overrides) and overrides or nil
end
local function showSlotStats()
panelRender = showSlotStats
local slot = slots[selectedSlot]
local rows = {}
for _, field in ipairs(STAT_FIELDS) do
rows[#rows + 1] = string.format('<HorizontalLayout preferredHeight="34" flexibleHeight="0" spacing="8" '
.. 'childForceExpandWidth="false" childForceExpandHeight="false" childAlignment="MiddleLeft">'
.. '<Text preferredWidth="260" flexibleWidth="0" fontSize="16" color="#FFFFFF" alignment="MiddleLeft">%s</Text>'
.. '<InputField id="stat_%s" onValueChanged="commandNodeStatInput" flexibleWidth="1" preferredHeight="34" '
.. 'fontSize="18" characterLimit="12">%s</InputField></HorizontalLayout>',
xmlEscape(field.label), field.key, xmlEscape(statsDraft[field.key]))
end
panel(selectedSlot .. ". ".. operatives[slot.operative].name .. ": stats", rows,
button("stats_reset", "commandNodeStatsReset", "Card values")
.. button("stats_back", "commandNodeStatsBack", "Back")
.. button("stats_done", "commandNodeStatsDone", "Apply", "#237A60"))
end
local function openSlotStats(index)
local slot = slots[index]
if not slot then return end
selectedSlot = index
statsDraft = {}
for _, field in ipairs(STAT_FIELDS) do statsDraft[field.key] = statText(field.key, slotStat(slot, field.key)) end
panelPage = 1
showSlotStats()
end
function commandNodeEditStats(player, _, id)
if not isSessionPlayer(player) or applying or building then return end
openSlotStats(tonumber(tostring(id):match("^stats_(%d+)$")))
end
function commandNodeSlotStats(marker, color)
for index, slot in ipairs(slots) do
if slot.guid == marker.getGUID() then
commandNodeEditStats({color = color}, nil, "stats_".. index)
return
end
end
end
function commandNodeStatInput(player, value, id)
if not isSessionPlayer(player) or panelRender ~= showSlotStats then return end
local key = tostring(id):match("^stat_(%a+)$")
if key and statsDraft[key] ~= nil then statsDraft[key] = value or ""end
end
function commandNodeStatsReset(player)
if not isSessionPlayer(player) or panelRender ~= showSlotStats then return end
local slot = slots[selectedSlot]
for _, field in ipairs(STAT_FIELDS) do
statsDraft[field.key] = statText(field.key, operatives[slot.operative].data.stats[field.key])
end
showSlotStats()
end
function commandNodeStatsBack(player)
if not isSessionPlayer(player) or panelRender ~= showSlotStats then return end
panelPage = 1
showSlots()
end
function commandNodeStatsDone(player)
if not isSessionPlayer(player) or panelRender ~= showSlotStats then return end
local slot = slots[selectedSlot]
local overrides, errorMessage = commandNodeParseStats(statsDraft, operatives[slot.operative].data.stats)
if errorMessage then notify(sessionColor, errorMessage, {1, 0.3, 0.3}); return end
slot.overrides = overrides
refreshSlotTile(slot)
panelPage = 1
showSlots()
end
local function showSlotLoadout()
panelRender = showSlotLoadout
local slot = slots[selectedSlot]
local marker = getObjectFromGUID(slot.guid)
if not marker then return end
local rows = {}
local rowGroups = {}
local selection = operatives[slot.operative].data.selection
if selection and selection.groups and #selection.groups > 0 then
rows[#rows + 1] = '<Text preferredHeight="32" fontSize="20" color="#FFFFFF">'
.. (slot.loadoutChosen and "Loadout"or "Loadout: all weapons until you choose") .. '</Text>'
if selection.exclusive_sets and #selection.exclusive_sets > 0 then
for index in ipairs(selection.exclusive_sets) do
rows[#rows + 1] = button("set_".. index, "commandNodeSelectSet",
(slot.loadoutChosen and index == slot.selectedSet and "[x] "or "[ ] ") .. "Alternative ".. index)
end
end
local active = activeGroups(slot, selection)
for groupIndex, group in ipairs(selection.groups) do
if active[groupIndex] then
rowGroups[#rows + 1] = #group + 1
rows[#rows + 1] = '<Text preferredHeight="26" fontSize="16" color="#A8BEB7">Choose one</Text>'
for optionIndex, option in ipairs(group) do
local selected = slot.loadoutChosen and (slot.choices[groupIndex] or 1) == optionIndex
rows[#rows + 1] = button("option_".. groupIndex .. "_".. optionIndex,
"commandNodeSelectOption", (selected and "[x] "or "[ ] ") .. (option.label or "Option"))
end
end
end
end
local rule = slotRule(slot)
if rule then
rowGroups[#rows + 1] = #rule.options + 1
rows[#rows + 1] = '<Text preferredHeight="26" fontSize="16" color="#A8BEB7">'.. xmlEscape(rule.name) .. ': choose one</Text>'
for optionIndex, option in ipairs(rule.options) do
rows[#rows + 1] = button("rulechoice_".. optionIndex, "commandNodeSelectRuleChoice",
(slot.ruleChoice == optionIndex and "[x] "or "[ ] ") .. option.name
.. (option.rule and (" (".. option.rule .. ")") or ""))
end
end
local footer = button("loadout_done", "commandNodeLoadoutDone", "Done", "#237A60")
if hasWeaponLoadout(slot) then
footer = button("loadout_all", "commandNodeLoadoutAll", "All weapons", not slot.loadoutChosen and "#237A60"or nil)
.. footer
end
panel(selectedSlot .. ". ".. operatives[slot.operative].name, rows, footer, nil, rowGroups)
end
function commandNodeSelectRuleChoice(player, _, id)
if not isSessionPlayer(player) or panelRender ~= showSlotLoadout then return end
local index = tonumber(id:match("^rulechoice_(%d+)$"))
local slot = slots[selectedSlot]
local rule = slotRule(slot)
if index and rule and rule.options[index] then
slot.ruleChoice = index
refreshSlotTile(slot)
showSlotLoadout()
end
end
function commandNodeCreateSlots(player)
if not isSessionPlayer(player) or building then return end
local total = 0
for _, count in pairs(counts) do total = total + count end
if total == 0 then
notify(sessionColor, "Select at least one operative.")
return
end
if total > 24 then
notify(sessionColor, "A setup can contain at most 24 models.")
return
end
local columnSpacing, rowSpacing = 0, 0
for index, operative in ipairs(operatives) do
if (counts[index] or 0) > 0 then
local tileWidth, tileDepth, width, depth = slotDimensions(operative)
columnSpacing = math.max(columnSpacing, tileWidth, width)
rowSpacing = math.max(rowSpacing, tileDepth, depth)
end
end
columnSpacing, rowSpacing = columnSpacing + 10 / 25.4, rowSpacing + 10 / 25.4
slotColumnSpacing, slotRowSpacing = columnSpacing, rowSpacing
clearSlots()
building = true
self.UI.setXml("")
local remaining = total
local version = sessionVersion
for operativeIndex, operative in ipairs(operatives) do
for _ = 1, counts[operativeIndex] or 0 do
local index = #slots + 1
local column = (index - 1) % 6
local row = math.floor((index - 1) / 6)
local rowCount = math.min(6, total - row * 6)
local tileWidth, tileDepth, baseWidth, baseDepth = slotDimensions(operative)
local nodeScale = self.getScale()
local halfDepth = self.getBoundsNormalized().size.z * 0.5
local position = self.positionToWorld({
((rowCount - 1) / 2 - column) * columnSpacing / nodeScale.x,
0.4 / nodeScale.y,
-(halfDepth + (row + 0.5) * rowSpacing) / nodeScale.z,
})
local choices = {}
local selection = operative.data.selection
for groupIndex in ipairs((selection and selection.groups) or {}) do
choices[groupIndex] = 1
end
local slot = {
operative = operativeIndex,
choices = choices,
selectedSet = 1,
width = math.max(tileWidth, baseWidth),
depth = math.max(tileDepth, baseDepth),
}
slots[index] = slot
local object = spawnObject({type = "BlockSquare", position = position, scale = {1, 0.08, 1},
rotation = self.getRotation(), sound = false, callback_function = function(marker)
if version ~= sessionVersion then marker.destruct(); return end
local bounds = marker.getBoundsNormalized().size
local markerScale = marker.getScale()
marker.setScale({markerScale.x * tileWidth / bounds.x, markerScale.y,
markerScale.z * tileDepth / bounds.z})
markerScale = marker.getScale()
marker.setLock(true)
marker.tooltip = false
marker.setName(index .. ". ".. operative.name)
marker.setColorTint({0, 0, 0})
marker.addTag("KTCommandNodeSlot-".. self.getGUID())
local label, fontSize = slotLabel(index, operative.name)
local loadout = hasLoadout(slot)
local buttonScale = {1 / markerScale.x, 12.5, 1 / markerScale.z}
marker.createButton({label = label,
click_function = "commandNodeSlotLabel", function_owner = self,
position = {0, 0.7, (loadout and -0.4 or 0) / markerScale.z}, width = 0, height = 0,
font_size = fontSize, font_color = {1, 1, 1}, scale = buttonScale})
if loadout then
marker.createButton({label = loadoutButtonLabel(slot),
click_function = "commandNodeSlotLoadout", function_owner = self,
position = {0, 0.8, 0.8 / markerScale.z}, width = 1000, height = 280, font_size = 110,
font_color = {1, 1, 1}, color = {0.14, 0.48, 0.38}, scale = buttonScale})
local summary, summarySize = loadoutSummary(slot)
marker.createButton({label = summary,
click_function = "commandNodeSlotLabel", function_owner = self,
position = {0, 0.7, 0.25 / markerScale.z}, width = 0, height = 0, font_size = summarySize,
font_color = {0.66, 0.75, 0.72}, scale = buttonScale})
end
slot.statsButton = loadout and 3 or 1
marker.createButton({label = statsButtonLabel(slot),
click_function = "commandNodeSlotStats", function_owner = self,
position = {0, 0.8, -0.92 / markerScale.z}, width = 800, height = 200, font_size = 90,
font_color = {1, 1, 1}, color = {0.2, 0.27, 0.29}, scale = buttonScale})
drawSlotBase(marker, slot)
slot.guid = marker.getGUID()
remaining = remaining - 1
if remaining == 0 then
building = false
selectedSlot = 1
panelPage = 1
showSlots()
end
end})
if not object then
sessionVersion = sessionVersion + 1
building = false
clearSlots()
notify(sessionColor, "Could not create placement slots.", {1, 0.3, 0.3})
showRoster()
return
end
end
end
return true
end
function commandNodeSlotLabel() end
function commandNodeSelectSlot(player, _, id)
if not isSessionPlayer(player) or applying or building then return end
local index = tonumber(id:match("^slot_(%d+)$"))
local slot = index and slots[index]
if slot and hasLoadout(slot) then
selectedSlot = index
panelPage = 1
showSlotLoadout()
end
end
function commandNodeSlotLoadout(marker, color)
for index, slot in ipairs(slots) do
if slot.guid == marker.getGUID() then
commandNodeSelectSlot({color = color}, nil, "slot_".. index)
return
end
end
end
function commandNodeLoadoutDone(player)
if not isSessionPlayer(player) then return end
panelPage = 1
showSlots()
end
function commandNodeLoadoutAll(player)
if not isSessionPlayer(player) or panelRender ~= showSlotLoadout then return end
local slot = slots[selectedSlot]
slot.loadoutChosen = false
slot.selectedSet = 1
for group in pairs(slot.choices) do slot.choices[group] = 1 end
refreshSlotTile(slot)
panelPage = 1
showSlots()
end
function commandNodeSlotsBack(player)
if not isSessionPlayer(player) or applying or building or panelRender ~= showSlots then return end
clearSlots()
panelPage = 1
showRoster()
end
function commandNodeSelectSet(player, _, id)
if not isSessionPlayer(player) then return end
local index = tonumber(id:match("^set_(%d+)$"))
local slot = slots[selectedSlot]
local selection = operatives[slot.operative].data.selection
if index and selection.exclusive_sets[index] then
slot.selectedSet = index
slot.loadoutChosen = true
refreshSlotTile(slot)
showSlotLoadout()
end
end
function commandNodeSelectOption(player, _, id)
if not isSessionPlayer(player) then return end
local group, option = id:match("^option_(%d+)_(%d+)$")
group, option = tonumber(group), tonumber(option)
local slot = slots[selectedSlot]
local selection = operatives[slot.operative].data.selection
if group and option and selection.groups[group] and selection.groups[group][option] then
slot.choices[group] = option
slot.loadoutChosen = true
refreshSlotTile(slot)
showSlotLoadout()
end
end
function commandNodeCancel(player)
if applying or building then
if player and player.color then notify(player.color, "Please wait for setup to finish.") end
return
end
if player and not isSessionPlayer(player) then return end
sessionVersion = sessionVersion + 1
clearSlots()
if customBuilder then customBuilder.cancel() end
sessionColor = nil
self.UI.setXml("")
setStartVisible(true)
end
function onDestroy()
clearSlots()
if activeHelper then
local helper = getObjectFromGUID(activeHelper)
if helper then helper.destruct() end
end
end
local function findSlotModels(slot)
local marker = getObjectFromGUID(slot.guid)
if not marker then return nil, "Placement slot is missing."end
local center = marker.getPosition()
local hits = Physics.cast({origin = center + Vector(0, 1, 0), direction = {0, 1, 0}, type = 3,
size = {slot.width, 3, slot.depth},
orientation = marker.getRotation(), max_distance = 0})
local models, seen = {}, {}
for _, hit in ipairs(hits) do
local object = hit.hit_object
if object and MODEL_TYPES[object.type] then
local guid = object.getGUID()
if not seen[guid] then
seen[guid] = true
models[#models + 1] = object
end
end
end
return models
end
local function finishApply(errorMessage)
applying = false
if activeHelper then
local helper = getObjectFromGUID(activeHelper)
if helper then helper.destruct() end
activeHelper = nil
end
if errorMessage then
notify(sessionColor, errorMessage, {1, 0.3, 0.3})
showSlots()
return
end
local color = sessionColor
clearSlots()
sessionColor = nil
self.UI.setXml("")
setStartVisible(true)
notify(color, "Operative stats and loadouts applied.", {0.3, 1, 0.5})
end
local function prepareSlotData(index, slot)
local ok, data = pcall(function() return JSON.decode(JSON.encode(operatives[slot.operative].data)) end)
if not ok or not data then return nil, "Slot ".. index .. ": could not prepare operative data."end
if slot.loadoutChosen then
local weapons, selectionError = selectedLoadoutWeapons(data, slot.choices, slot.selectedSet)
if not weapons then return nil, "Slot ".. index .. ": ".. selectionError end
data.weapons = weapons
end
for key, value in pairs(slot.overrides or {}) do data.stats[key] = value end
local rule = currentTeam.counterRule
local perOperative = slotRule(slot)
if perOperative then
local option = slot.ruleChoice and perOperative.options[slot.ruleChoice]
if not option then
return nil, "Slot ".. index .. ": choose its ".. perOperative.name .. " (Choose loadout)."
end
data.abilities[#data.abilities + 1] = {name = option.name, text = option.text}
elseif currentTeam.useSpecialRules and rule and rule.options and not rule.per_operative then
if ruleAppliesTo(rule, data.keywords) then
local selectCount = rule.select or 1
local overrideCount = 0
for _, keyword in ipairs(data.keywords or {}) do
local override = (rule.operative_select_count or {})[keyword:upper()]
if override then overrideCount = math.max(overrideCount, override) end
end
if overrideCount > 0 then selectCount = overrideCount end
for choice, selected in ipairs(currentTeam.ruleChoices) do
if choice > selectCount then break end
local option = rule.options[selected]
if not option then return nil, "Invalid special-rule choice."end
local suffix = selectCount == 1 and ""or (choice == 1 and " (Primary)"or " (Secondary)")
data.abilities[#data.abilities + 1] = {name = option.name .. suffix, text = option.text}
end
end
end
return data
end
local function applyAll(models)
local pending = {}
for index, slot in ipairs(slots) do
if not slot.done then
local data, errorMessage = prepareSlotData(index, slot)
if not data then finishApply(errorMessage); return end
pending[#pending + 1] = {index = index, slot = slot, guid = models[index].getGUID(), data = data}
end
end
if #pending == 0 then finishApply(); return end
local firstError
local function fail(item, message)
item.failed = true
firstError = firstError or ("Slot ".. item.index .. ": ".. message)
end
local function refreshAll()
for _, item in ipairs(pending) do
if not item.failed then
local refreshed = getObjectFromGUID(item.guid)
local refreshedOk = refreshed ~= nil and pcall(function()
refreshed.call("loadState")
refreshed.call("refreshUI")
refreshed.call("refreshVectors", true)
end)
if refreshedOk then
item.slot.done = true
item.slot.modelGuid = item.guid
else
fail(item, "could not refresh model UI; check the TTS log.")
end
end
end
finishApply(firstError)
end
local function run()
local helper = getObjectFromGUID(activeHelper)
local heading = self.getRotation().y
for _, item in ipairs(pending) do
local target = getObjectFromGUID(item.guid)
if not target then
fail(item, "model is no longer available.")
else
local called, result = pcall(function()
return helper.call("ktCommandNodeApply", {
model = target, data = item.data, playerColor = sessionColor,
heading = item.slot.heading or heading,
})
end)
if not called or type(result) ~= "table"or not result.applied then
fail(item, "failed to apply stats; check the TTS log.")
end
end
end
if currentTeam.useSpecialRules ~= false and currentTeam.counterRule and not currentTeam.counterRule.options then
Wait.frames(function()
for _, item in ipairs(pending) do
if not item.failed then
local refreshed = getObjectFromGUID(item.guid)
local counterOk, added = pcall(function()
if not refreshed then return false end
return helper.call("ktCommandNodeAddCounters", {
model = refreshed, team = currentTeam.slug, playerColor = sessionColor,
})
end)
if not counterOk or not added then fail(item, "could not add special-rule counters.") end
end
end
Wait.frames(refreshAll, 30)
end, 10)
else
Wait.frames(refreshAll, 10)
end
end
local position = self.getPosition() + Vector(0, 20, 0)
local helper = spawnObject({type = "BlockSquare", position = position, scale = {0.1, 0.1, 0.1},
sound = false, callback_function = function(ready)
ready.setLock(true)
ready.setInvisibleTo({"White", "Brown", "Red", "Orange", "Yellow", "Green", "Teal", "Blue", "Purple", "Pink", "Grey", "Black"})
ready.setGMNotes(JSON.encode(pending[1].data))
ready.setLuaScript(loaderScript .. "\n".. APPLY_ADAPTER)
activeHelper = ready.getGUID()
ready.reload()
Wait.condition(run, function()
local loaded = getObjectFromGUID(activeHelper)
return loaded ~= nil and loaded.getVar("KT_NODE_HELPER_READY") == true
end, 15, function() finishApply("The stats helper did not load; please try again.") end)
end})
if not helper then finishApply("Could not create the stats helper.") end
end
local EDIT_TILE_SIZE = 3
spawnEditTile = function()
clearSlots()
local nodeScale = self.getScale()
local halfDepth = self.getBoundsNormalized().size.z * 0.5
local position = self.positionToWorld({0, 0.4 / nodeScale.y,
-(halfDepth + EDIT_TILE_SIZE * 0.5 + 0.4) / nodeScale.z})
local version = sessionVersion
local slot = {operative = 1, choices = {}, selectedSet = 1, width = EDIT_TILE_SIZE, depth = EDIT_TILE_SIZE}
slots = {slot}
spawnObject({type = "BlockSquare", position = position, scale = {1, 0.08, 1},
rotation = self.getRotation(), sound = false, callback_function = function(marker)
if version ~= sessionVersion or slots[1] ~= slot then marker.destruct(); return end
local bounds = marker.getBoundsNormalized().size
local markerScale = marker.getScale()
marker.setScale({markerScale.x * EDIT_TILE_SIZE / bounds.x, markerScale.y,
markerScale.z * EDIT_TILE_SIZE / bounds.z})
markerScale = marker.getScale()
marker.setLock(true)
marker.tooltip = false
marker.setName("Edit a model")
marker.setColorTint({0, 0, 0})
marker.addTag("KTCommandNodeSlot-".. self.getGUID())
marker.createButton({label = "Place one model here", click_function = "commandNodeSlotLabel",
function_owner = self, position = {0, 0.7, -0.35 / markerScale.z}, width = 0, height = 0,
font_size = 70, font_color = {1, 1, 1}, scale = {1 / markerScale.x, 12.5, 1 / markerScale.z}})
slot.guid = marker.getGUID()
end})
end
readEditModel = function()
local slot = slots[1]
if not slot or not slot.guid then return nil, "The edit tile is not ready yet."end
local models, errorMessage = findSlotModels(slot)
if not models then return nil, errorMessage end
if #models ~= 1 then return nil, "Place exactly one model on the tile; found ".. #models .. "."end
local ok, state = pcall(function() return JSON.decode(models[1].script_state or "") end)
if not ok or type(state) ~= "table"or type(state.stats) ~= "table"or type(state.info) ~= "table"then
return nil, "That model has no operative stats yet; load it from a datacard or a team first."
end
return models[1], state
end
applyEdit = function(operative, guid)
local model = getObjectFromGUID(guid)
local slot = slots[1]
if not model or not slot then return false, "The model or the edit tile is gone; start again."end
if not compatibleLoader(loaderScript) then return false, "The node loader is missing; start again."end
local data, errorMessage = commandNodeModelData(operative)
if not data then return false, errorMessage end
local ok, state = pcall(function() return JSON.decode(model.script_state or "") end)
local front = ok and type(state) == "table"and tonumber(state.kt_front) or 0
operatives = {{name = data.name, data = data}}
currentTeam = {name = data.name, useCardbox = false, useSpecialRules = false}
slot.done = false
slot.heading = model.getRotation().y + front
applying = true
self.UI.setXml("")
notify(sessionColor, "Applying the changes...", {0.5, 0.8, 1})
applyAll({model})
return true
end
function commandNodeConfirm(player)
if not isSessionPlayer(player) or applying then return end
local models, used = {}, {}
for index, slot in ipairs(slots) do
if slot.done then
used[slot.modelGuid] = true
else
local weapons, selectionError = true, nil
if slot.loadoutChosen then
weapons, selectionError = selectedLoadoutWeapons(
operatives[slot.operative].data, slot.choices, slot.selectedSet)
end
if not weapons then notify(sessionColor, "Slot ".. index .. ": ".. selectionError); return end
local matches, errorMessage = findSlotModels(slot)
if not matches then notify(sessionColor, "Slot ".. index .. ": ".. errorMessage); return end
if #matches ~= 1 then
notify(sessionColor, "Slot ".. index .. " needs exactly one model; found ".. #matches .. ".")
return
end
local guid = matches[1].getGUID()
if used[guid] then notify(sessionColor, "A model is assigned to more than one slot."); return end
used[guid] = true
models[index] = matches[1]
end
end
applying = true
self.UI.setXml("")
notify(sessionColor, "Applying stats and loadouts...", {0.5, 0.8, 1})
if not compatibleLoader(loaderScript) then
finishApply("The node loader is missing; choose the team again.")
return
end
applyAll(models)
end

local KT_WRITER_MODEL_TYPES = {
    Custom_Model = true, Figurine_Custom = true, Custom_Assetbundle = true, Figurine = true,
}
function ktWriteModelScript(params)
    if type(params) ~= "table" or type(params.script) ~= "string"
        or params.script == "" or params.script:find("setLuaScript", 1, true) then
        return false
    end
    local model = params.model
    if model == nil or model == self or model.hasTag("KTScriptWriter")
        or not (KT_WRITER_MODEL_TYPES[model.type] or model.tag == "Figurine") then
        return false
    end
    return pcall(function() model.setLuaScript(params.script) end) == true
end
local ktWriterPreviousLoad = onLoad
function onLoad(...)
    self.addTag("KTScriptWriter")
    if ktWriterPreviousLoad then return ktWriterPreviousLoad(...) end
end
