-- Refresh HUD / Delete HUD on the KT Move and KT Targeting nodes, like the
-- table's Datasheet HUD module. The top-centre readout (the ktmove_hud panel
-- in the Global UI) is shared by movement and targeting: both remove it, and the
-- next move or targeting adds it again. Refresh also ends a move the player has
-- stuck on the Move node (sharedResetPlayer).
local function ktNodeRemoveHud()
    local ok, cur = pcall(function() return Global.UI.getXml() end)
    if not ok or type(cur) ~= "string" then return false end
    local s = cur:find('<Panel id="ktmove_hud"', 1, true)
    if not s then return false end
    local closing = "</VerticalLayout></Panel>"
    local e = cur:find(closing, s, true)
    Global.UI.setXml(cur:sub(1, s - 1) .. (e and cur:sub(e + #closing) or ""))
    return true
end

function ktNodeDeleteHud(color)
    local removed = ktNodeRemoveHud()
    printToColor(removed and "KT HUD removed; it comes back with the next move or targeting."
        or "No KT HUD on the table.", color, {0.6, 1, 0.6})
end

function ktNodeRefreshHud(color)
    if type(sharedResetPlayer) == "function" then sharedResetPlayer(color) end
    ktNodeRemoveHud()
    printToColor("KT HUD refreshed.", color, {0.6, 1, 0.6})
end

function ktNodeHudMenu()
    self.addContextMenuItem("Refresh HUD", function(color) ktNodeRefreshHud(color) end)
    self.addContextMenuItem("Delete HUD", function(color) ktNodeDeleteHud(color) end)
end
