-- KT_SCRIPT_WRITER: writes a model's script for objects that may not do it
-- themselves. TTS 2.0 stops a script that spawns or installs code able to
-- rewrite other scripts, so the datacards (spawned by the Kill Team Spawner)
-- and the Command Node's apply helper call this on a placed writer (our KT UI
-- Extender board, the Command Node: tag KTScriptWriter) instead.
-- Only models, never another writer, and never code that rewrites scripts
-- itself (TTS would stop this writer for it).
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
