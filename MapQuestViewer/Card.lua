-- The quest card: a small panel over the world map with one quest's progress
-- and rewards. Clicking another quest's icon replaces what it shows.
local _, addon = ...

local WIDTH, PAD, ICON = 300, 12, 18
local GOLD = { 1, 0.82, 0 }
local WHITE = { 1, 1, 1 }
local GREEN = { 0.4, 1, 0.4 }
local GREY = { 0.75, 0.75, 0.75 }
local RED = { 1, 0.3, 0.3 }

local function Number(n)
    return BreakUpLargeNumbers and BreakUpLargeNumbers(n) or tostring(n)
end

local function Money(copper)
    local currency = C_CurrencyInfo
    if currency and currency.GetCoinTextureString then return currency.GetCoinTextureString(copper) end
    local legacy = _G.GetCoinTextureString
    if legacy then return legacy(copper) end
    return addon.FormatMoney(copper)
end

local function QualityColor(quality)
    local c = type(quality) == "number" and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    return c and { c.r, c.g, c.b } or WHITE
end

local function LevelColor(level)
    local c = level and GetQuestDifficultyColor and GetQuestDifficultyColor(level)
    return c and { c.r, c.g, c.b } or GOLD
end

local function ItemOnEnter(self)
    if not self.itemID then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetItemByID(self.itemID)
    GameTooltip:Show()
end

local function ItemOnLeave()
    GameTooltip:Hide()
end

local function Line(card, i)
    local fs = card.lines[i]
    if not fs then
        fs = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        fs:SetJustifyH("LEFT")
        card.lines[i] = fs
    end
    fs:Show()
    return fs
end

local function ItemButton(card, i)
    local b = card.items[i]
    if not b then
        b = CreateFrame("Button", nil, card)
        b:SetHeight(ICON + 2)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(ICON, ICON)
        b.icon:SetPoint("LEFT")
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("LEFT", b.icon, "RIGHT", 6, 0)
        b.text:SetPoint("RIGHT")
        b.text:SetJustifyH("LEFT")
        b:SetScript("OnEnter", ItemOnEnter)
        b:SetScript("OnLeave", ItemOnLeave)
        card.items[i] = b
    end
    b:Show()
    return b
end

-- Lays out a model from addon.BuildQuestCard.
local function Render(card, model)
    local nLines, nItems, y = 0, 0, -PAD

    local function Add(text, font, color, indent, gap, rightInset)
        nLines = nLines + 1
        local fs = Line(card, nLines)
        indent, y = indent or 0, y - (gap or 0)
        fs:SetFontObject(font)
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", PAD + indent, y)
        fs:SetWidth(WIDTH - 2 * PAD - indent - (rightInset or 0))
        fs:SetText(text)
        fs:SetTextColor(color[1], color[2], color[3])
        y = y - fs:GetStringHeight() - 3
    end

    local function AddItem(item)
        nItems = nItems + 1
        local b = ItemButton(card, nItems)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", PAD + 8, y)
        b:SetWidth(WIDTH - 2 * PAD - 8)
        b.itemID = item.itemID
        b.icon:SetTexture(item.texture)
        b.text:SetText(item.count > 1 and (item.name .. " x" .. item.count) or item.name)
        local c = QualityColor(item.quality)
        b.text:SetTextColor(c[1], c[2], c[3])
        y = y - ICON - 4
    end

    local title = model.level and ("[" .. model.level .. "] " .. model.title) or model.title
    Add(title, "GameFontNormalLarge", LevelColor(model.level), 0, 0, 20)

    if model.failed then
        Add("Failed", "GameFontNormal", RED)
    elseif model.complete then
        Add("Ready to turn in", "GameFontNormal", GREEN)
    end

    for i, o in ipairs(model.objectives) do
        Add("- " .. o.text, "GameFontHighlight", o.finished and GREEN or WHITE, 4, i == 1 and 4 or 0)
    end
    if not model.inLog then
        Add("Not in your quest log.", "GameFontHighlightSmall", GREY, 0, 4)
    end
    if model.summary then
        Add(model.summary, "GameFontHighlightSmall", GREY, 0, 6)
    end

    local money = model.money > 0 and Money(model.money)
    local hasRewards = model.xp > 0 or money or #model.rewards > 0 or #model.choices > 0
    if hasRewards then
        Add("Rewards", "GameFontNormal", GOLD, 0, 8)
        local parts = {}
        if model.xp > 0 then parts[#parts + 1] = Number(model.xp) .. " XP" end
        if money then parts[#parts + 1] = money end
        if #parts > 0 then Add(table.concat(parts, "    "), "GameFontHighlight", WHITE, 8) end
        for _, item in ipairs(model.rewards) do AddItem(item) end
        if #model.choices > 0 then
            Add("Choose one:", "GameFontHighlightSmall", GOLD, 8, 2)
            for _, item in ipairs(model.choices) do AddItem(item) end
        end
    end

    for i = nLines + 1, #card.lines do card.lines[i]:Hide() end
    for i = nItems + 1, #card.items do card.items[i]:Hide() end
    card:SetHeight(-y + PAD)
end

local TOOLTIP_FORMAT = {
    number = Number,
    money = Money,
    icon = function(texture) return "|T" .. texture .. ":14:14|t" end,
}

-- Adds a quest's XP, money and item rewards to a tooltip already shown for it.
-- Returns true if anything was added.
function addon.AddRewardsToTooltip(tooltip, questID)
    local lines = addon.RewardTooltipLines(addon.BuildQuestCard(_G, questID), TOOLTIP_FORMAT)
    if #lines == 0 then return false end
    tooltip:AddLine(" ")
    for _, line in ipairs(lines) do
        local c = (line.kind == "header" or line.kind == "choose") and GOLD
            or line.kind == "item" and QualityColor(line.quality) or WHITE
        local text = (line.kind == "header" or line.kind == "choose") and line.text or ("  " .. line.text)
        tooltip:AddLine(text, c[1], c[2], c[3])
    end
    return true
end

function addon.CreateCard(parent)
    local card = CreateFrame("Frame", "MapQuestViewerCard", parent,
        BackdropTemplateMixin and "BackdropTemplate" or nil)
    card:SetSize(WIDTH, 80)
    card:SetFrameStrata("DIALOG")
    card:SetClampedToScreen(true)
    card:EnableMouse(true)
    card:SetMovable(true)
    card:RegisterForDrag("LeftButton")
    card:SetScript("OnDragStart", function(self)
        self.dragging = true
        self:StartMoving()
    end)
    card:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        self.dragging = false
        if addon.SaveCardPosition then addon.SaveCardPosition(self) end
    end)
    if card.SetBackdrop then
        card:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 16,
            insets = { left = 4, right = 4, top = 4, bottom = 4 },
        })
    end
    local close = CreateFrame("Button", nil, card, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)
    card.lines, card.items = {}, {}

    function card:ShowQuest(questID)
        self.questID = questID
        Render(self, addon.BuildQuestCard(_G, questID))
        self:Show()
    end

    -- Lit while the mouse is over it, its reward items and X included.
    function card:SetLit(lit)
        self.lit = lit
        if not self.SetBackdropColor then return end
        if lit then
            self:SetBackdropColor(0.2, 0.16, 0.06, 0.96)
            self:SetBackdropBorderColor(1, 0.95, 0.6, 1)
        else
            self:SetBackdropColor(0.05, 0.05, 0.08, 0.94)
            self:SetBackdropBorderColor(0.9, 0.75, 0.4, 1)
        end
    end
    card:SetLit(false)

    -- Objectives update live while the card is open.
    card:SetScript("OnEvent", function(self)
        if self.questID then Render(self, addon.BuildQuestCard(_G, self.questID)) end
    end)
    card:SetScript("OnShow", function(self) self:RegisterEvent("QUEST_LOG_UPDATE") end)
    card:SetScript("OnHide", function(self) self:UnregisterEvent("QUEST_LOG_UPDATE") end)
    card:Hide()
    return card
end
