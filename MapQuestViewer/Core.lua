-- Decisions for Map Quest Viewer, kept apart from frame wiring so they can be
-- tested without the client.
local _, addon = ...

local function ValidQuestID(id)
    return type(id) == "number" and id > 0 and id == math.floor(id) and id or nil
end

-- A Blizzard quest pin's quest ID: through its getter, or the field on a client
-- whose pins lack one.
function addon.QuestIDFromPin(pin)
    if type(pin) ~= "table" then return nil end
    local id
    if type(pin.GetQuestID) == "function" then
        local ok, value = pcall(pin.GetQuestID, pin)
        if ok then id = value end
    end
    return ValidQuestID(id) or ValidQuestID(pin.questID)
end

-- Whether a click on a map quest pin should open that quest's details.
-- state: enabled, button, questID, modified (Shift, Ctrl or Alt held),
-- inCombat, logShown (the map's quest panel is visible), shownQuestID (the
-- quest whose details are already open, if any).
function addon.ShouldOpenDetails(state)
    if not state.enabled then return false end
    if state.button ~= nil and state.button ~= "LeftButton" then return false end
    -- Modified clicks are Blizzard's: Shift untracks, Ctrl/Alt and chat links.
    if state.modified then return false end
    if not ValidQuestID(state.questID) then return false end
    -- Opening the panel from addon code in combat can block Blizzard's map pins.
    if state.inCombat then return false end
    if not state.logShown then return false end
    return state.shownQuestID ~= state.questID
end

-- The client function that shows a quest's details in the map's quest panel.
-- ShowQuestDetails keeps the open map; OpenToQuestDetails reopens it, so it is
-- only the fallback.
function addon.DetailsOpener(env)
    if type(env.QuestMapFrame_ShowQuestDetails) == "function" then
        return env.QuestMapFrame_ShowQuestDetails
    end
    if type(env.QuestMapFrame_OpenToQuestDetails) == "function" then
        return env.QuestMapFrame_OpenToQuestDetails
    end
    return nil
end

-- The quest whose details the map's quest panel shows now, or nil.
function addon.ShownDetailsQuestID(env)
    if type(env.QuestMapFrame_GetDetailQuestID) == "function" then
        local ok, id = pcall(env.QuestMapFrame_GetDetailQuestID)
        if ok then return ValidQuestID(id) end
    end
    local log = env.QuestMapFrame
    local details = type(log) == "table" and log.DetailsFrame
    if type(details) == "table" and details.IsShown and details:IsShown() then
        return ValidQuestID(details.questID)
    end
    return nil
end

-- Slash command argument -> new enabled value, or nil to just report.
function addon.ParseToggle(arg, current)
    arg = type(arg) == "string" and arg:lower():match("^%s*(.-)%s*$") or ""
    if arg == "on" then return true end
    if arg == "off" then return false end
    if arg == "" or arg == "toggle" then return not current end
    return nil
end
