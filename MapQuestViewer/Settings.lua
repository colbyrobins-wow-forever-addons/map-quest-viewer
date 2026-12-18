-- Map Quest Viewer's page under Options > AddOns, built from Blizzard's own
-- checkboxes. Both options are off by default: a click only opens the card.
local _, addon = ...

local OPTIONS = {
    {
        key = "highlightInLog",
        variable = "MAPQUESTVIEWER_HIGHLIGHT_IN_LOG",
        name = "Highlight the quest in the quest log",
        tooltip = "Clicking a quest icon on the map also scrolls the quest log beside the map to that quest"
            .. " and highlights it while the quest card is open.",
    },
    {
        key = "openInLog",
        variable = "MAPQUESTVIEWER_OPEN_IN_LOG",
        name = "Open the quest in the quest log",
        tooltip = "Clicking a quest icon on the map also opens that quest's details in the quest log beside the map."
            .. " Not in combat, with the controller interface, or when it would move the map to another zone.",
    },
}

-- Call once saved variables are loaded. onChange runs after a checkbox changes.
function addon.RegisterSettings(db, onChange)
    local S = _G.Settings
    if type(S) ~= "table" or not (S.RegisterVerticalLayoutCategory and S.RegisterAddOnSetting
        and S.CreateCheckbox and S.RegisterAddOnCategory) then return false end
    local category = S.RegisterVerticalLayoutCategory("Map Quest Viewer")
    for _, option in ipairs(OPTIONS) do
        local setting = S.RegisterAddOnSetting(category, option.variable, option.key, db,
            S.VarType.Boolean, option.name, false)
        setting:SetValueChangedCallback(function() onChange() end)
        S.CreateCheckbox(category, setting, option.tooltip)
    end
    S.RegisterAddOnCategory(category)
    return true
end
