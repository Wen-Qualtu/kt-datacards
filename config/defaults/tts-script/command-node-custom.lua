local ctx, customDraft, savedCustomTeams, KNOWN_WEAPON_RULES
local panelRender

local function panel(...) return ctx.panel(...) end
local function button(...) return ctx.button(...) end
local function xmlEscape(...) return ctx.xmlEscape(...) end
local function notify(_, message, tint) return ctx.notify(message, tint) end
local function isSessionPlayer(player) return ctx.isSessionPlayer(player) end
local function validSavedCustomTeam(team) return ctx.validSavedCustomTeam(team) end
local function customTrim(value)
    return tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", "")
end
local function customInput(id, label, placeholder, value)
    return '<HorizontalLayout preferredHeight="40" flexibleHeight="0" spacing="8" childForceExpandHeight="false">'
        .. '<Text preferredWidth="145" flexibleWidth="0" fontSize="16" color="#FFFFFF">' .. xmlEscape(label) .. '</Text>'
        .. '<InputField id="' .. id .. '" onValueChanged="commandNodeCustomInput" text="' .. xmlEscape(value or "")
        .. '" placeholder="' .. xmlEscape(placeholder) .. '" flexibleWidth="1" preferredHeight="38" fontSize="16"></InputField>'
        .. '</HorizontalLayout>'
end
local function customValue(id)
    return customDraft and customDraft.values and customDraft.values[id] or ""
end

local showCustomTeams

local function renderCustomTeams()
    panelRender = showCustomTeams
    local rows = {}
    for index, team in ipairs(savedCustomTeams) do
        rows[#rows + 1] = button("saved_custom_" .. index, "commandNodeChooseSavedCustom", team.name)
    end
    if #rows == 0 then rows[1] = '<Text preferredHeight="40" fontSize="16" color="#A8BEB7">No custom teams saved on this node yet.</Text>' end
    panel("Custom teams", rows,
        button("custom_new", "commandNodeCustomNew", "Create custom team", "#237A60")
        .. button("custom_back", "commandNodeCustomBack", "Teams")
        .. button("custom_cancel", "commandNodeCancel", "Cancel"))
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
    panel("Loading custom-team tools...", {}, button("cancel", "commandNodeCancel", "Cancel"))
    local function finish(errorMessage)
        if errorMessage then
            notify(nil, errorMessage, {1, 0.3, 0.3})
            ctx.showTeams()
            return
        end
        renderCustomTeams()
    end
    local script = ctx.getLoaderScript()
    if script then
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
    if not isSessionPlayer(player) or panelRender ~= showCustomTeams then return end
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
    local rows = {
        customInput("custom_team_name", "Team name", "For example: My Kill Team", customValue("custom_team_name")),
        customInput("custom_team_count", "Operatives", "1-24", customValue("custom_team_count")),
    }
    panel("Create custom team", rows,
        button("custom_begin", "commandNodeCustomBegin", "Continue", "#237A60")
        .. button("custom_back", "commandNodeCustomBack", "Back")
        .. button("custom_cancel", "commandNodeCancel", "Cancel"))
end

local showCustomProfile
local showCustomWeapons
local showCustomWeaponRules

function commandNodeCustomNew(player)
    if not isSessionPlayer(player) or panelRender ~= showCustomTeams then return end
    customDraft = {values = {}, operatives = {}, customRules = {}}
    showCustomTeamSetup()
end

function commandNodeCustomInput(player, value, id)
    if not isSessionPlayer(player) or not customDraft or type(id) ~= "string"
        or not id:match("^custom_[%w_]+$") then return end
    customDraft.values[id] = value or ""
end

function commandNodeCustomBegin(player)
    if not isSessionPlayer(player) or panelRender ~= showCustomTeamSetup then return end
    local name = customTrim(customValue("custom_team_name"))
    local count = tonumber(customValue("custom_team_count"))
    if name == "" or #name > 40 then
        notify(sessionColor, "Enter a team name of 1-40 characters.")
        return
    end
    if not count or count % 1 ~= 0 or count < 1 or count > 24 then
        notify(sessionColor, "Enter a whole number of operatives from 1 to 24.")
        return
    end
    for _, team in ipairs(savedCustomTeams) do
        if team.name:lower() == name:lower() then
            notify(sessionColor, "A saved custom team already uses that name.")
            return
        end
    end
    if #savedCustomTeams >= 20 then
        notify(sessionColor, "This node can store up to 20 custom teams.")
        return
    end
    customDraft.name = name
    customDraft.count = count
    customDraft.current = 1
    showCustomProfile()
end

showCustomProfile = function()
    panelRender = showCustomProfile
    local index = customDraft.current
    local values = customDraft.values
    local rows = {
        customInput("custom_op_name", "Operative name", "Name shown on the model", customValue("custom_op_name")),
        customInput("custom_apl", "APL", "For example: 2", customValue("custom_apl")),
        customInput("custom_move", "Move (inches)", "For example: 6", customValue("custom_move")),
        customInput("custom_save", "Save", "For example: 4", customValue("custom_save")),
        customInput("custom_wounds", "Wounds", "For example: 8", customValue("custom_wounds")),
        customInput("custom_base", "Base (mm)", "32 or 60x35", customValue("custom_base")),
        customInput("custom_keywords", "Keywords", "Comma-separated; e.g. MOUNTED", customValue("custom_keywords")),
    }
    panel("Operative " .. index .. " of " .. customDraft.count, rows,
        button("custom_profile_next", "commandNodeCustomProfileNext", "Weapons", "#237A60")
        .. button("custom_cancel", "commandNodeCancel", "Cancel"))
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
    local apl, move = tonumber(values.custom_apl), tonumber(values.custom_move)
    local save, wounds = tonumber(values.custom_save), tonumber(values.custom_wounds)
    local base = customTrim(values.custom_base)
    if name == "" or #name > 50 then
        notify(sessionColor, "Enter an operative name of 1-50 characters.")
        return
    end
    if not apl or apl % 1 ~= 0 or apl < 1 or apl > 6 then
        notify(sessionColor, "APL must be a whole number from 1 to 6.")
        return
    end
    if not move or move <= 0 or move > 12 then
        notify(sessionColor, "Move must be greater than 0 and no more than 12 inches.")
        return
    end
    if not save or save % 1 ~= 0 or save < 2 or save > 6 then
        notify(sessionColor, "Save must be a whole number from 2 to 6.")
        return
    end
    if not wounds or wounds % 1 ~= 0 or wounds < 1 or wounds > 50 then
        notify(sessionColor, "Wounds must be a whole number from 1 to 50.")
        return
    end
    if not validCustomBase(base) then
        notify(sessionColor, "Base must be 10-120 mm (for example 32 or 60x35).")
        return
    end
    local keywords, seen = {}, {}
    for keyword in tostring(values.custom_keywords or ""):gmatch("[^,]+") do
        keyword = customTrim(keyword)
        if keyword ~= "" and keyword:lower() ~= "operative" and not seen[keyword:lower()] then
            if #keyword > 30 or #keywords >= 12 then
                notify(sessionColor, "Use at most 12 keywords, each no longer than 30 characters.")
                return
            end
            keywords[#keywords + 1] = keyword
            seen[keyword:lower()] = true
        end
    end
    local previous = customDraft.operatives[customDraft.current]
    customDraft.operatives[customDraft.current] = {
        name = name, stats = {APL = apl, Move = move, Save = save, Wounds = wounds, Base = base},
        keywords = keywords, weapons = previous and previous.weapons or {},
        abilities = previous and previous.abilities or {}, actions = previous and previous.actions or {},
    }
    customDraft.weaponType = "ranged"
    customDraft.selectedRules = {}
    showCustomWeapons()
end

local function selectedRuleNames()
    local names = {}
    for name in pairs(KNOWN_WEAPON_RULES) do names[#names + 1] = name end
    for _, rule in ipairs(customDraft.customRules) do names[#names + 1] = rule.name end
    table.sort(names, function(left, right) return left:lower() < right:lower() end)
    return names
end

showCustomWeapons = function()
    panelRender = showCustomWeapons
    local operative = customDraft.operatives[customDraft.current]
    local values = customDraft.values
    local selected = {}
    for name in pairs(customDraft.selectedRules or {}) do selected[#selected + 1] = name end
    table.sort(selected)
    local rows = {
        '<Text preferredHeight="34" fontSize="16" color="#A8BEB7">Added weapons: '
            .. #operative.weapons .. ' (weapon rules: ' .. xmlEscape(#selected > 0 and table.concat(selected, ", ") or "none")
            .. ')</Text>',
        customInput("custom_weapon_name", "Weapon name", "Name", customValue("custom_weapon_name")),
        '<HorizontalLayout preferredHeight="40" flexibleHeight="0" childForceExpandWidth="false">'
            .. button("weapon_type", "commandNodeCustomToggleWeaponType",
                (customDraft.weaponType == "melee" and "Type: Melee" or "Type: Ranged"))
            .. button("weapon_rules", "commandNodeCustomShowRules", "Select weapon rules") .. '</HorizontalLayout>',
        customInput("custom_weapon_atk", "Attacks", "For example: 4", customValue("custom_weapon_atk")),
        customInput("custom_weapon_hit", "Hit", "For example: 3+", customValue("custom_weapon_hit")),
        customInput("custom_weapon_dmg", "Damage", "For example: 3/4", customValue("custom_weapon_dmg")),
        customInput("custom_weapon_wr", "Weapon rules text", "Optional display text", customValue("custom_weapon_wr")),
    }
    panel("Weapons: " .. operative.name, rows,
        button("weapon_add", "commandNodeCustomAddWeapon", "Add weapon")
        .. button("weapon_done", "commandNodeCustomWeaponsDone", "Abilities and actions", "#237A60")
        .. button("weapon_cancel", "commandNodeCancel", "Cancel"))
end

function commandNodeCustomToggleWeaponType(player)
    if not isSessionPlayer(player) or panelRender ~= showCustomWeapons then return end
    customDraft.weaponType = customDraft.weaponType == "melee" and "ranged" or "melee"
    showCustomWeapons()
end

function commandNodeCustomShowRules(player)
    if not isSessionPlayer(player) or panelRender ~= showCustomWeapons then return end
    showCustomWeaponRules()
end

showCustomWeaponRules = function()
    panelRender = showCustomWeaponRules
    local rows = {}
    customDraft.ruleNames = selectedRuleNames()
    for index, name in ipairs(customDraft.ruleNames) do
        local selected = customDraft.selectedRules[name] == true
        rows[#rows + 1] = button("custom_rule_" .. index, "commandNodeCustomToggleRule",
            (selected and "[x] " or "[ ] ") .. name)
    end
    rows[#rows + 1] = '<Text preferredHeight="30" fontSize="17" color="#FFFFFF">Add a custom rule</Text>'
    rows[#rows + 1] = customInput("custom_rule_name", "Rule name", "Name", customValue("custom_rule_name"))
    rows[#rows + 1] = customInput("custom_rule_text", "Rule text", "Description", customValue("custom_rule_text"))
    panel("Weapon rules", rows,
        button("custom_rule_add", "commandNodeCustomAddRule", "Add custom rule")
        .. button("custom_rule_done", "commandNodeCustomRulesDone", "Done", "#237A60"))
end

function commandNodeCustomToggleRule(player, _, id)
    if not isSessionPlayer(player) or panelRender ~= showCustomWeaponRules then return end
    local index = tonumber(id:match("^custom_rule_(%d+)$"))
    local name = index and customDraft.ruleNames[index]
    if not name then return end
    customDraft.selectedRules[name] = not customDraft.selectedRules[name]
    showCustomWeaponRules()
end

function commandNodeCustomAddRule(player)
    if not isSessionPlayer(player) or panelRender ~= showCustomWeaponRules then return end
    local name, text = customTrim(customValue("custom_rule_name")), customTrim(customValue("custom_rule_text"))
    if name == "" or #name > 60 or text == "" or #text > 500 then
        notify(sessionColor, "Enter a custom rule name (1-60 characters) and text (1-500 characters).")
        return
    end
    for _, existing in ipairs(selectedRuleNames()) do
        if existing:lower() == name:lower() then
            notify(sessionColor, "That weapon rule already exists.")
            return
        end
    end
    customDraft.customRules[#customDraft.customRules + 1] = {name = name, text = text}
    customDraft.selectedRules[name] = true
    customDraft.values.custom_rule_name, customDraft.values.custom_rule_text = "", ""
    showCustomWeaponRules()
end

function commandNodeCustomRulesDone(player)
    if not isSessionPlayer(player) or panelRender ~= showCustomWeaponRules then return end
    showCustomWeapons()
end

function commandNodeCustomAddWeapon(player)
    if not isSessionPlayer(player) or panelRender ~= showCustomWeapons then return end
    local values = customDraft.values
    local name = customTrim(values.custom_weapon_name)
    local attacks, hit, damage = customTrim(values.custom_weapon_atk),
        customTrim(values.custom_weapon_hit), customTrim(values.custom_weapon_dmg)
    local wr = customTrim(values.custom_weapon_wr)
    if name == "" or #name > 60 or attacks == "" or #attacks > 20
        or hit == "" or #hit > 20 or damage == "" or #damage > 30 or #wr > 300 then
        notify(sessionColor, "Enter a weapon name, attacks, hit, and damage; weapon rules text is optional.")
        return
    end
    if #customDraft.operatives[customDraft.current].weapons >= 20 then
        notify(sessionColor, "An operative can have at most 20 weapons.")
        return
    end
    local rules = {}
    for ruleName, selected in pairs(customDraft.selectedRules) do
        if selected then
            local description = KNOWN_WEAPON_RULES[ruleName]
            if not description then
                for _, customRule in ipairs(customDraft.customRules) do
                    if customRule.name == ruleName then description = customRule.text; break end
                end
            end
            if description then rules[ruleName] = description end
        end
    end
    local operative = customDraft.operatives[customDraft.current]
    operative.weapons[#operative.weapons + 1] = {
        name = name, type = customDraft.weaponType,
        stats = {ATK = attacks, HIT = hit, DMG = damage, WR = wr},
        weapon_rules = rules,
    }
    for _, field in ipairs({"custom_weapon_name", "custom_weapon_atk", "custom_weapon_hit",
        "custom_weapon_dmg", "custom_weapon_wr"}) do customDraft.values[field] = "" end
    customDraft.selectedRules = {}
    showCustomWeapons()
end

local function showCustomDetails()
    panelRender = showCustomDetails
    local operative = customDraft.operatives[customDraft.current]
    local last = customDraft.current == customDraft.count
    local rows = {
        '<Text preferredHeight="30" fontSize="16" color="#A8BEB7">Abilities: ' .. #operative.abilities
            .. ' | Actions: ' .. #operative.actions .. '</Text>',
        customInput("custom_ability_name", "Ability name", "Optional", customValue("custom_ability_name")),
        customInput("custom_ability_text", "Ability text", "Description", customValue("custom_ability_text")),
        button("custom_ability_add", "commandNodeCustomAddAbility", "Add ability"),
        customInput("custom_action_name", "Action name", "Optional", customValue("custom_action_name")),
        customInput("custom_action_text", "Action text", "Description", customValue("custom_action_text")),
        button("custom_action_add", "commandNodeCustomAddAction", "Add action"),
    }
    panel("Abilities and actions: " .. operative.name, rows,
        button("custom_details_back", "commandNodeCustomDetailsBack", "Weapons")
        .. button("custom_details_next", "commandNodeCustomFinishOperative",
            last and "Save custom team" or "Next operative", "#237A60")
        .. button("custom_cancel", "commandNodeCancel", "Cancel"))
end

function commandNodeCustomAddAbility(player)
    if not isSessionPlayer(player) or panelRender ~= showCustomDetails then return end
    local name, text = customTrim(customValue("custom_ability_name")), customTrim(customValue("custom_ability_text"))
    if name == "" or #name > 60 or text == "" or #text > 500 then
        notify(sessionColor, "Enter an ability name (1-60 characters) and text (1-500 characters).")
        return
    end
    local abilities = customDraft.operatives[customDraft.current].abilities
    if #abilities >= 20 then notify(sessionColor, "An operative can have at most 20 abilities."); return end
    abilities[#abilities + 1] = {name = name, text = text}
    customDraft.values.custom_ability_name, customDraft.values.custom_ability_text = "", ""
    showCustomDetails()
end

function commandNodeCustomAddAction(player)
    if not isSessionPlayer(player) or panelRender ~= showCustomDetails then return end
    local name, text = customTrim(customValue("custom_action_name")), customTrim(customValue("custom_action_text"))
    if name == "" or #name > 60 or text == "" or #text > 500 then
        notify(sessionColor, "Enter an action name (1-60 characters) and text (1-500 characters).")
        return
    end
    local actions = customDraft.operatives[customDraft.current].actions
    if #actions >= 20 then notify(sessionColor, "An operative can have at most 20 actions."); return end
    actions[#actions + 1] = {name = name, text = text}
    customDraft.values.custom_action_name, customDraft.values.custom_action_text = "", ""
    showCustomDetails()
end

function commandNodeCustomDetailsBack(player)
    if isSessionPlayer(player) and panelRender == showCustomDetails then showCustomWeapons() end
end

function commandNodeCustomWeaponsDone(player)
    if not isSessionPlayer(player) or panelRender ~= showCustomWeapons then return end
    showCustomDetails()
end

function commandNodeCustomFinishOperative(player)
    if not isSessionPlayer(player) or panelRender ~= showCustomDetails then return end
    if customDraft.current < customDraft.count then
        customDraft.current = customDraft.current + 1
        for _, field in ipairs({
            "custom_op_name", "custom_apl", "custom_move", "custom_save", "custom_wounds",
            "custom_base", "custom_keywords", "custom_weapon_name", "custom_weapon_atk",
            "custom_weapon_hit", "custom_weapon_dmg", "custom_weapon_wr", "custom_ability_name",
            "custom_ability_text", "custom_action_name", "custom_action_text",
        }) do customDraft.values[field] = "" end
        customDraft.weaponType = "ranged"
        customDraft.selectedRules = {}
        showCustomProfile()
        return
    end
    if #savedCustomTeams >= 20 then
        notify(sessionColor, "This node can store up to 20 custom teams.")
        return
    end
    local team = {name = customDraft.name, operatives = customDraft.operatives}
    if not validSavedCustomTeam(team) then
        notify(sessionColor, "The custom team data is incomplete; check each operative.", {1, 0.3, 0.3})
        return
    end
    local saved, errorMessage = ctx.saveTeam(team)
    if not saved then notify(sessionColor, errorMessage or "Could not save this custom team.", {1, 0.3, 0.3}); return end
    customDraft, panelRender = nil, nil
    notify(sessionColor, "Custom team saved on this node.", {0.3, 1, 0.5})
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
