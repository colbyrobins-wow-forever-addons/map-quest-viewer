-- Map Quest Viewer: clicking a quest's icon on the world map also opens that
-- quest's details in the map's quest panel.
local addonName, addon = ...

local PIN_TEMPLATE = "QuestPinTemplate"
local hookedPins = setmetatable({}, { __mode = "k" })

local function Enabled()
    return not (MapQuestViewerDB and MapQuestViewerDB.enabled == false)
end

local function Print(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cffe6b85cMap Quest Viewer|r: " .. text)
end

local function LogShown()
    return QuestMapFrame ~= nil and QuestMapFrame:IsVisible() and true or false
end

local function OpenDetails(questID, button, modified)
    local state = {
        enabled = Enabled(),
        button = button,
        questID = questID,
        modified = modified,
        inCombat = InCombatLockdown(),
        logShown = LogShown(),
        shownQuestID = addon.ShownDetailsQuestID(_G),
    }
    if not addon.ShouldOpenDetails(state) then return end
    -- The pin's own click (focusing the quest) may have just changed the map.
    if not WorldMapFrame:IsShown() then return end
    local open = addon.DetailsOpener(_G)
    if open then open(questID) end
end

local function OnPinClick(pin, button)
    local questID = addon.QuestIDFromPin(pin)
    if not questID then return end
    local modified = IsShiftKeyDown() or IsControlKeyDown() or IsAltKeyDown()
    -- Let Blizzard finish handling its own click first.
    C_Timer.After(0, function() OpenDetails(questID, button, modified) end)
end

local function HookPins(map)
    for pin in map:EnumeratePinsByTemplate(PIN_TEMPLATE) do
        if not hookedPins[pin] then
            hookedPins[pin] = true
            -- Quest pins are buttons on this client; a plain frame still has OnMouseUp.
            local script = pin:HasScript("OnClick") and "OnClick" or "OnMouseUp"
            pin:HookScript(script, OnPinClick)
        end
    end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, name)
    if name ~= addonName then return end
    self:UnregisterEvent("ADDON_LOADED")
    MapQuestViewerDB = MapQuestViewerDB or {}
    if not WorldMapFrame then return end
    -- Pins come from a pool as the map changes; hook each new one once.
    hooksecurefunc(WorldMapFrame, "AcquirePin", function(map, template)
        if template == PIN_TEMPLATE then HookPins(map) end
    end)
    HookPins(WorldMapFrame)
end)

SLASH_MAPQUESTVIEWER1 = "/mqv"
SlashCmdList.MAPQUESTVIEWER = function(msg)
    MapQuestViewerDB = MapQuestViewerDB or {}
    local value = addon.ParseToggle(msg, Enabled())
    if value == nil then
        Print("/mqv on | off | toggle")
        return
    end
    MapQuestViewerDB.enabled = value
    Print(value and "on: clicking a map quest icon opens its details." or "off.")
end
