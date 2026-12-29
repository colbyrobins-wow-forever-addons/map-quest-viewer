-- Map Quest Viewer's page under Options > AddOns, built from Blizzard's own
-- controls. Both checkboxes are off by default: a click only opens the card.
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

local POSITIONS = {
    { "TOPLEFT", "Top left" },
    { "TOPRIGHT", "Top right" },
    { "BOTTOMLEFT", "Bottom left" },
    { "BOTTOMRIGHT", "Bottom right" },
    { "SIDE", "Beside the map (right side)" },
    { "CUSTOM", "Custom (where you dragged it)" },
}

local function PositionChoices()
    local container = _G.Settings.CreateControlTextContainer()
    for _, position in ipairs(POSITIONS) do container:Add(position[1], position[2]) end
    return container:GetData()
end

local positionSetting
-- Changes the card's position from outside the settings page, which then shows it.
function addon.SetCardPosition(db, position)
    if positionSetting then positionSetting:SetValue(position) else db.cardPosition = position end
end

-- Call once saved variables are loaded. onChange runs after a checkbox changes,
-- onMove after the card's position does.
function addon.RegisterSettings(db, onChange, onMove)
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
    if S.CreateDropdown and S.CreateControlTextContainer then
        positionSetting = S.RegisterAddOnSetting(category, "MAPQUESTVIEWER_CARD_POSITION", "cardPosition", db,
            S.VarType.String, "Card position", "TOPLEFT")
        positionSetting:SetValueChangedCallback(function() onMove() end)
        S.CreateDropdown(category, positionSetting, PositionChoices,
            "Where the quest card opens: in a corner of the map, or beside it, to the right of the quest log."
            .. " Dragging the card to the map's right edge sticks it there, at any height; anywhere else sets this to Custom.")
    end
    S.RegisterAddOnCategory(category)
    return true
end
