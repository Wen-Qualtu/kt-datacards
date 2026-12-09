-- Test helper: HUD rows are plain Text lines (<row>_1 .. <row>_n, kt-hud.lua
-- ktHudWrite). Wraps a Global.UI stub so its setValue / setAttribute also see the
-- whole row: value = the active lines joined by "\n", "active" = any line shown,
-- and KT_HUD_TEST_COLORS[row] = the colour of each shown line.
KT_HUD_TEST_COLORS = {}

function ktHudTestShim(ui)
    local setValue, setAttribute = ui.setValue, ui.setAttribute
    local rows = {}
    local function update(row)
        local r, shown, colors = rows[row], {}, {}
        for i = 1, 12 do
            local line = r[i]
            if line and line.active and line.value and line.value ~= " " then
                shown[#shown + 1] = line.value
                colors[#colors + 1] = line.color
            end
        end
        KT_HUD_TEST_COLORS[row] = colors
        if setAttribute then setAttribute(row, "active", #shown > 0 and "true" or "false") end
        if setValue then setValue(row, #shown > 0 and table.concat(shown, "\n") or " ") end
    end
    local function line(id)
        local row, n = id:match("^(.-_txt_%a+)_(%d+)$")
        if not row then return nil end
        rows[row] = rows[row] or {}
        rows[row][tonumber(n)] = rows[row][tonumber(n)] or {}
        return row, rows[row][tonumber(n)]
    end
    ui.setValue = function(id, value)
        local row, l = line(id)
        if not row then return setValue and setValue(id, value) end
        l.value = value
        update(row)
    end
    ui.setAttribute = function(id, key, value)
        local row, l = line(id)
        if not row then return setAttribute and setAttribute(id, key, value) end
        if key == "active" then l.active = value == "true" elseif key == "color" then l.color = value end
        update(row)
    end
end
