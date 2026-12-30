-- Map Quest Viewer: clicking a quest's icon on the world map shows a card with
-- that quest's objectives and rewards. Click other icons to switch quests.
-- Options (off by default) also highlight or open the quest in the quest log.
local addonName, addon = ...

local PIN_TEMPLATE = "QuestPinTemplate"
local hookedPins = setmetatable({}, { __mode = "k" })
local card

local function Enabled()
    return not (MapQuestViewerDB and MapQuestViewerDB.enabled == false)
end

-- An option from Settings.lua; off unless turned on.
local function Option(key)
    return MapQuestViewerDB ~= nil and MapQuestViewerDB[key] == true
end

local function Print(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cffe6b85cMap Quest Viewer|r: " .. text)
end

local function GamepadUI()
    local input = _G.InputUtil
    if type(input) ~= "table" or type(input.IsGamepadUIEnabled) ~= "function" then return false end
    local ok, on = pcall(input.IsGamepadUIEnabled)
    return ok and on == true
end

-- A frame's edges on the screen, whatever its scale.
local function Edges(frame)
    local scale = frame:GetEffectiveScale() or 1
    local function At(value) return value and value * scale end
    return { left = At(frame:GetLeft()), right = At(frame:GetRight()),
        top = At(frame:GetTop()), bottom = At(frame:GetBottom()) }
end

-- Snapped beside the map ("SIDE"), the card sticks to the map window's right
-- edge, at the height it was dropped (sideY). The quest log is part of that
-- window, so the card stays to its right as it opens and closes. Without room
-- there (full screen, or a window near the screen's edge) it goes over the map
-- instead, left of the quest log.
local SIDE_GAP = 2
local sidePlace -- which of these it was last put in: "beside", "log" or "map"
local function FitsBeside()
    local width = ((card:GetWidth() or 0) + SIDE_GAP) * (card:GetEffectiveScale() or 1)
    return addon.FitsBeside(Edges(WorldMapFrame).right, Edges(UIParent).right, width)
end

local function SidePlace()
    if FitsBeside() then return "beside" end
    local log = _G.QuestMapFrame
    return type(log) == "table" and log:IsVisible() and "log" or "map"
end

local function PlaceCardAtSide()
    sidePlace = SidePlace()
    card:ClearAllPoints()
    if sidePlace == "beside" then
        local map = Edges(WorldMapFrame)
        local height = map.top and map.bottom and (map.top - map.bottom) / (card:GetEffectiveScale() or 1)
        card:SetPoint("TOPLEFT", WorldMapFrame, "TOPRIGHT", SIDE_GAP, addon.SideOffset(MapQuestViewerDB.sideY, height))
    elseif sidePlace == "log" then
        card:SetPoint("TOPRIGHT", _G.QuestMapFrame, "TOPLEFT", -42, -52)
    else
        local corner, x, y = addon.CardCorner("TOPRIGHT", nil, GamepadUI())
        card:SetPoint(corner, WorldMapFrame.ScrollContainer or WorldMapFrame, corner, x, y)
    end
end

local function PlaceCard()
    if not card then return end
    if MapQuestViewerDB.cardPosition == "SIDE" then return PlaceCardAtSide() end
    local saved = MapQuestViewerDB.position
    local corner, x, y = addon.CardCorner(MapQuestViewerDB.cardPosition, saved, GamepadUI())
    card:ClearAllPoints()
    if corner then
        card:SetPoint(corner, WorldMapFrame.ScrollContainer or WorldMapFrame, corner, x, y)
    else
        card:SetPoint(saved.point, UIParent, saved.relativePoint or saved.point, saved.x or 0, saved.y or 0)
    end
end

-- The map was moved or resized, or the quest log opened or closed: there may
-- be room beside it now, or no longer.
local function KeepAtSide()
    if MapQuestViewerDB.cardPosition ~= "SIDE" or card.dragging then return end
    if SidePlace() ~= sidePlace then PlaceCardAtSide() end
end

function addon.SaveCardPosition(frame)
    local dropped, map = Edges(frame), Edges(WorldMapFrame)
    if FitsBeside() and addon.SnapsBeside(dropped, map) then
        MapQuestViewerDB.sideY = (dropped.top - map.top) / (frame:GetEffectiveScale() or 1)
        addon.SetCardPosition(MapQuestViewerDB, "SIDE")
        PlaceCard() -- (the setting may have been that already)
        return
    end
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    MapQuestViewerDB.position = { point = point, relativePoint = relativePoint, x = x, y = y }
    addon.SetCardPosition(MapQuestViewerDB, "CUSTOM")
end

-- The card's quest in Blizzard's quest list beside the map. With openInLog, its
-- details page opens there (QuestMapFrame_ShowQuestDetails). Called from addon
-- code that taints the map: Polestar and Questie report quest pins blocked in
-- combat while such a page stays open, so it is never opened in combat, nor
-- with the gamepad UI (Questie: a crash), and the addon goes back to the list
-- when the card or the map closes (after combat, if it closes in combat).
-- Nor when Blizzard would move the map to the quest's own map (a completed
-- quest's turn-in zone, say). Otherwise, with highlightInLog, its row is
-- scrolled into view and outlined while the card shows it. A quest under a
-- collapsed zone header, or a list not showing (the panel closed, or another
-- quest's details open), is left alone.
local markedQuest, logMark
local openedDetails -- the quest whose details page the addon opened, still to go back from

local function QuestLogRow(questID)
    local scroll = _G.QuestScrollFrame
    local pool = type(scroll) == "table" and scroll.titleFramePool
    if type(pool) ~= "table" or type(pool.EnumerateActive) ~= "function" then return nil end
    for row in pool:EnumerateActive() do
        if addon.QuestIDFromLogRow(_G, row) == questID and row:IsVisible() then return row, scroll end
    end
    return nil
end

-- Rows are reused as the list redraws: put the outline on whichever row has the quest now.
local function MarkLogRow()
    if logMark then logMark:Hide() end
    local row = markedQuest and Option("highlightInLog") and QuestLogRow(markedQuest)
    if not row then return end
    if not logMark then
        logMark = CreateFrame("Frame")
        local glow = logMark:CreateTexture(nil, "OVERLAY")
        glow:SetAllPoints()
        glow:SetTexture("Interface\\QuestFrame\\UI-QuestLogTitleHighlight")
        glow:SetBlendMode("ADD")
        glow:SetVertexColor(1, 0.82, 0, 0.6)
    end
    logMark:SetParent(row)
    logMark:ClearAllPoints()
    logMark:SetAllPoints(row)
    logMark:SetFrameLevel(row:GetFrameLevel() + 1)
    logMark:Show()
end

local function ScrollLogTo(row, scroll)
    local contents = scroll.Contents or (scroll.GetScrollChild and scroll:GetScrollChild())
    if not (contents and scroll.SetVerticalScroll) then return end
    local listTop, rowTop = contents:GetTop(), row:GetTop()
    if not (listTop and rowTop) then return end
    local offset = addon.ScrollToShowRow(scroll:GetVerticalScroll(), scroll:GetHeight(),
        scroll:GetVerticalScrollRange(), listTop - rowTop, row:GetHeight())
    if offset then scroll:SetVerticalScroll(offset) end
end

local function OpenQuestDetails(questID)
    local frame, open = _G.QuestMapFrame, _G.QuestMapFrame_ShowQuestDetails
    if type(frame) ~= "table" or type(open) ~= "function" then return false end
    local details = frame.DetailsFrame
    local questMap = _G.GetQuestUiMapID
    local state = {
        questID = questID,
        inLog = addon.InQuestLog(_G, questID),
        logShown = frame:IsVisible(),
        detailsQuestID = type(details) == "table" and details:IsVisible() and details.questID or nil,
        inCombat = InCombatLockdown(),
        gamepadUI = GamepadUI(),
        questMapID = type(questMap) == "function" and questMap(questID) or nil,
        viewedMapID = WorldMapFrame:GetMapID(),
    }
    if not addon.ShouldOpenDetails(_G, state) then return false end
    openedDetails = questID
    open(questID)
    return true
end

local regen -- waits for combat to end, to go back from the details page then
local function CloseDetails()
    local opened = openedDetails
    if not opened then return end
    if InCombatLockdown() then
        if not regen then
            regen = CreateFrame("Frame")
            regen:SetScript("OnEvent", function(self)
                self:UnregisterEvent("PLAYER_REGEN_ENABLED")
                -- (a card reopened meanwhile goes back when it closes)
                if not (card and card:IsShown()) then CloseDetails() end
            end)
        end
        regen:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    openedDetails = nil
    local frame, back = _G.QuestMapFrame, _G.QuestMapFrame_ReturnFromQuestDetails
    local details = type(frame) == "table" and frame.DetailsFrame
    if type(details) ~= "table" or type(back) ~= "function" then return end
    if addon.ShouldCloseDetails(_G, opened, details:IsShown(), details.questID) then pcall(back) end
end

-- While a details page is open, Blizzard's map draws only that quest's icon
-- (QuestDataProviderMixin:ShouldShowQuest, by DetailsFrame.questID). For a page
-- the addon opened, draw them again right after Blizzard does, with the field
-- empty just for that: the page itself still needs it. Not in combat, where
-- addon code can't set up map pins.
local redrawing = false
local function ShowAllQuestIcons(provider)
    if redrawing or not openedDetails or InCombatLockdown() then return end
    local details = _G.QuestMapFrame and _G.QuestMapFrame.DetailsFrame
    if not details or details.questID ~= openedDetails then return end
    redrawing = true
    details.questID = nil
    pcall(provider.RefreshAllData, provider)
    details.questID = openedDetails
    redrawing = false
end

local iconsHooked = false
local function HookQuestIcons()
    if iconsHooked or type(WorldMapFrame.dataProviders) ~= "table" then return end
    for provider in pairs(WorldMapFrame.dataProviders) do
        if type(provider) == "table" and type(provider.RefreshAllData) == "function"
            and type(provider.GetPinTemplate) == "function" then
            -- Other providers' may need an argument and fail without it (vignettes).
            local ok, template = pcall(provider.GetPinTemplate, provider)
            if ok and template == PIN_TEMPLATE then
                iconsHooked = true
                hooksecurefunc(provider, "RefreshAllData", ShowAllQuestIcons)
                return
            end
        end
    end
end

local function ShowInQuestLog(questID)
    markedQuest = questID
    local ok, opened
    if Option("openInLog") then ok, opened = pcall(OpenQuestDetails, questID) end
    if not (ok and opened) and openedDetails ~= questID then CloseDetails() end -- another quest's, from the last click
    if not (ok and opened) and Option("highlightInLog") then
        local row, scroll = QuestLogRow(questID)
        if row then pcall(ScrollLogTo, row, scroll) end
    end
    MarkLogRow()
end

-- The card closed: nothing is marked or left open in the quest log for it.
local function LeaveQuestLog()
    markedQuest = nil
    MarkLogRow()
    CloseDetails()
end

-- While the mouse is over the card, the card lights up and its quest's icons on
-- the map glow. The glows are the addon's own frames: Blizzard's highlight
-- (POIButtonHighlightManager) is read as it sets up its quest pins, so setting
-- it from addon code risks those pins being blocked in combat.
local GLOW_REFRESH = 0.1 -- seconds: the maps redraw their icons, reusing the buttons
local glows = {}
local openMapIcons -- OpenMap's frame holding its quest icons, known once one was pressed
local sinceGlow = 0

local function GlowOn(icon, n)
    local glow = glows[n]
    if not glow then
        glow = CreateFrame("Frame")
        glow:SetSize(75, 75) -- as Blizzard's own glow on a quest pin
        local texture = glow:CreateTexture(nil, "BACKGROUND")
        texture:SetAllPoints()
        texture:SetAtlas("ui-questpoi-outerglow")
        texture:SetBlendMode("ADD")
        glows[n] = glow
    end
    glow:SetParent(icon)
    glow:ClearAllPoints()
    glow:SetPoint("CENTER", icon, "CENTER", 0, 0)
    glow:SetFrameLevel(icon:GetFrameLevel())
    glow:Show()
end

-- Glows on every icon showing for the quest, or on none without one.
local function GlowIcons(questID)
    local n = 0
    if questID then
        for pin in WorldMapFrame:EnumeratePinsByTemplate(PIN_TEMPLATE) do
            if pin:IsVisible() and addon.QuestIDFromPin(pin) == questID then
                n = n + 1
                GlowOn(pin, n)
            end
        end
        if openMapIcons then
            -- OpenMap keeps its icons in cells, each covering a part of the world.
            for _, cell in ipairs({ openMapIcons:GetChildren() }) do
                for _, icon in ipairs({ cell:GetChildren() }) do
                    if icon:IsVisible() and addon.QuestIDFromOpenMapPin(_G, icon) == questID then
                        n = n + 1
                        GlowOn(icon, n)
                    end
                end
            end
        end
    end
    for i = n + 1, #glows do glows[i]:Hide() end
end

local function Unlight()
    if not (card and card.lit) then return end
    card:SetLit(false)
    GlowIcons(nil)
end

local function OnCardUpdate(self, elapsed)
    KeepAtSide()
    if not self:IsMouseOver() then return Unlight() end
    sinceGlow = sinceGlow + elapsed
    if self.lit and sinceGlow < GLOW_REFRESH then return end
    sinceGlow = 0
    if not self.lit then self:SetLit(true) end
    GlowIcons(self.questID)
end

local function Card()
    if not card then
        card = addon.CreateCard(WorldMapFrame)
        card:HookScript("OnHide", LeaveQuestLog)
        card:HookScript("OnHide", Unlight)
        card:SetScript("OnUpdate", OnCardUpdate)
    end
    return card
end

-- followed: the click was on a highlighted icon, so the game stopped following
-- its quest. If that opens the card, follow it again: an open card's icon stays
-- highlighted, and only the click that closes the card takes that away.
local function ShowQuest(questID, button, modified, followed)
    local state = { enabled = Enabled(), button = button, modified = modified, questID = questID }
    if not addon.ShouldShowCard(state) then return end
    if not WorldMapFrame:IsShown() then return end
    local c = Card()
    -- Clicking the quest already shown closes the card.
    if c:IsShown() and c.questID == questID then
        c:Hide()
    else
        if not c:IsShown() then PlaceCard() end -- (the gamepad UI may have been turned on or off)
        c:ShowQuest(questID)
        if followed and not addon.FollowedQuest(_G) then C_SuperTrack.SetSuperTrackedQuestID(questID) end
        ShowInQuestLog(questID)
    end
end

-- The card open when the map closed comes back with the map, a frame later: the
-- map is still being laid out as it opens.
local reopenQuest
local function ReopenCard()
    if not reopenQuest then return end
    C_Timer.After(0, function()
        if not (reopenQuest and WorldMapFrame:IsShown()) then return end
        local questID = reopenQuest
        reopenQuest = nil
        if not (card and card:IsShown()) and addon.ShouldReopenCard(_G, questID) then ShowQuest(questID) end
    end)
end

local clicked = {} -- quests clicked this frame: one press can reach more than one hook
local function ClickQuest(questID, button, followed)
    if clicked[questID] then return end
    clicked[questID] = true
    local modified = IsShiftKeyDown() or IsControlKeyDown() or IsAltKeyDown()
    -- Let the map finish handling its own click (focusing the quest) first. Two
    -- frames: the event for it may come after the first one's timers, and
    -- Blizzard then closes the details of a quest that isn't the focused one.
    C_Timer.After(0, function()
        C_Timer.After(0, function()
            clicked[questID] = nil
            ShowQuest(questID, button, modified, followed)
        end)
    end)
end

-- Blizzard's map handles a click on its pin in the pin's OnMouseUp. For a quest
-- that isn't tracked, that tracks it, which redraws every icon at once: the pin
-- is hidden, so its OnClick never comes, and may be another quest's by now. So
-- go by the mouse here too, with the quest the pin had when it was pressed.
local pressedPin, pressedQuest, pressedFollowed
local function OnPinMouseDown(pin)
    pressedPin, pressedQuest, pressedFollowed = pin, addon.QuestIDFromPin(pin), pin.selected == true
end

local function OnPinMouseUp(pin, button, upInside)
    local questID = pressedPin == pin and pressedQuest
    pressedPin, pressedQuest = nil, nil
    if questID and upInside then ClickQuest(questID, button, pressedFollowed) end
end

-- OpenMap's stitched map draws its own quest icons, whose clicks never reach
-- Blizzard's pins. They have no public click hook, so watch left clicks while
-- the map is open and act on a press and release on the same OpenMap icon.
local function FrameUnderMouse()
    if _G.GetMouseFoci then
        local foci = _G.GetMouseFoci()
        return type(foci) == "table" and foci[1] or nil
    end
    return _G.GetMouseFocus and _G.GetMouseFocus() or nil
end

local function OpenMapQuestID(frame)
    if not _G.OpenMapAPI or not frame then return nil end
    local ok, questID = pcall(addon.QuestIDFromOpenMapPin, _G, frame)
    if not (ok and questID) then return nil end
    local cell = frame:GetParent()
    openMapIcons = cell and cell:GetParent() or openMapIcons
    return questID
end

local pressed -- { frame, x, y }: a left press on one of OpenMap's quest icons
local function OnGlobalMouse(_, event, button)
    if button ~= "LeftButton" or not WorldMapFrame:IsShown() then
        pressed = nil
        return
    end
    local frame = FrameUnderMouse()
    local questID = OpenMapQuestID(frame)
    local x, y = GetCursorPosition()
    if event == "GLOBAL_MOUSE_DOWN" then
        pressed = questID and { frame = frame, x = x, y = y } or nil
        return
    end
    local down = pressed
    pressed = nil
    if questID and down and down.frame == frame and addon.IsClick(down.x, down.y, x, y) then
        ClickQuest(questID, button)
    end
end

-- With a controller, A on the map (NavigateToGamepadCursor) is no mouse click:
-- Blizzard clicks its hovered pin through the pin's own method, and OpenMap
-- presses its icon under the controller cursor itself. Find the quest icon A
-- pressed: OpenMap's shows its tooltip while under the cursor, and Blizzard's
-- map reports its hovered pin.
local function OpenMapPadView()
    local api = _G.OpenMapAPI
    if type(api) ~= "table" or type(api.Showing) ~= "function" then return false end
    local ok, showing = pcall(api.Showing)
    return ok and showing == "pad"
end

local function GamepadQuestID(map)
    if _G.OpenMapAPI and GameTooltip:IsShown() then
        local owner = GameTooltip:GetOwner()
        local questID = owner and owner:IsVisible() and OpenMapQuestID(owner)
        if questID then return questID end
    end
    -- OpenMap's controller view covers Blizzard's map, whose pins are still
    -- there, unseen, and still hovered by the cursor: leave those alone.
    if not map.GetHoveredPin or OpenMapPadView() then return nil end
    local ok, pin = pcall(map.GetHoveredPin, map)
    -- (its highlight only changes later, with the event for it)
    if ok and pin and hookedPins[pin] then return addon.QuestIDFromPin(pin), pin.selected == true end
    return nil
end

local function OnGamepadPress(map)
    if not map:IsShown() then return end
    local questID, followed = GamepadQuestID(map)
    if questID then ClickQuest(questID, "LeftButton", followed) end
end

local gamepadHooked = false
local function HookGamepad()
    -- On first open, after OpenMap has put in its own A (its controller modes).
    if gamepadHooked or type(WorldMapFrame.NavigateToGamepadCursor) ~= "function" then return end
    gamepadHooked = true
    hooksecurefunc(WorldMapFrame, "NavigateToGamepadCursor", OnGamepadPress)
end

local function HookPins(map)
    for pin in map:EnumeratePinsByTemplate(PIN_TEMPLATE) do
        if not hookedPins[pin] then
            hookedPins[pin] = true
            pin:HookScript("OnMouseDown", OnPinMouseDown)
            pin:HookScript("OnMouseUp", OnPinMouseUp)
        end
    end
end

-- Clicking a quest's name or icon in the quest log beside the map: an open card
-- switches to that quest. It never opens or closes a card, and leaves the log
-- as the player's click put it (a name opens the quest's details page). The
-- quest is noted before the game's own handling, which can redraw the list and
-- give the button another quest (clicking the icon of one that isn't tracked).
local clickedLogQuest
local function BeforeLogClick(frame) clickedLogQuest = addon.QuestIDFromPin(frame) end

local function OnLogClick(_, button)
    if not (card and card:IsShown() and WorldMapFrame:IsShown()) then return end
    local modified = IsShiftKeyDown() or IsControlKeyDown() or IsAltKeyDown()
    local questID = clickedLogQuest
    local state = { enabled = Enabled(), button = button, modified = modified, questID = questID }
    if not addon.ShouldShowCard(state) or card.questID == questID then return end
    card:ShowQuest(questID)
    markedQuest = questID
    CloseDetails() -- (only a page the addon opened for the last quest)
    MarkLogRow()
end

local hookedLogButtons = setmetatable({}, { __mode = "k" })
local function HookLogButtons()
    local scroll = _G.QuestScrollFrame
    if type(scroll) ~= "table" then return end
    local contents = scroll.Contents
    for _, pool in pairs({ names = scroll.titleFramePool, icons = contents and contents.buttonPool }) do
        for button in pool:EnumerateActive() do
            if not hookedLogButtons[button] then
                hookedLogButtons[button] = true
                button:HookScript("PreClick", BeforeLogClick)
                button:HookScript("OnClick", OnLogClick)
            end
        end
    end
end

-- Hovering a quest in the map's quest log list: add its rewards to the
-- tooltip Blizzard just showed for that row.
local function OnLogRowEnter(row)
    if not Enabled() or GameTooltip:GetOwner() ~= row then return end
    local questID = addon.QuestIDFromLogRow(_G, row)
    if questID and addon.AddRewardsToTooltip(GameTooltip, questID) then GameTooltip:Show() end
end

-- Blizzard's objective tracker, the "All Objectives" list on the right of the
-- screen, kept hidden with hideTracker. Blizzard shows it again on every quest
-- update, so it is hidden again each time: faded at once, then hidden a frame
-- later, outside Blizzard's own call. Its quest item buttons can make it
-- protected; it is then only faded in combat, and hidden or shown after it.
local trackerHeld = false -- the addon has faded or hidden it, still to be undone
local trackerWanted -- whether Blizzard would be showing it: not with nothing tracked
local trackerHiding = false -- in the addon's own Hide
local trackerEvents -- waits for the login, and for combat to end

local function TrackerHidden() return Enabled() and Option("hideTracker") end

local ApplyTracker
local function HookTracker(tracker)
    if trackerWanted ~= nil then return end
    trackerWanted = tracker:IsShown()
    tracker:HookScript("OnShow", function()
        trackerWanted = true
        if not TrackerHidden() then return end
        tracker:SetAlpha(0)
        C_Timer.After(0, ApplyTracker)
    end)
    hooksecurefunc(tracker, "Hide", function()
        if not trackerHiding then trackerWanted = false end
    end)
    hooksecurefunc(tracker, "SetAlpha", function(_, alpha)
        if alpha ~= 0 and TrackerHidden() then tracker:SetAlpha(0) end
    end)
end

function ApplyTracker()
    local tracker, hide = _G.ObjectiveTrackerFrame, TrackerHidden()
    if type(tracker) ~= "table" or not (hide or trackerHeld) then return end
    HookTracker(tracker)
    local blocked = InCombatLockdown() and tracker:IsProtected()
    if blocked then trackerEvents:RegisterEvent("PLAYER_REGEN_ENABLED") end
    if hide then
        trackerHeld = true
        tracker:SetAlpha(0)
        if tracker:IsShown() and not blocked then
            trackerHiding = true
            tracker:Hide()
            trackerHiding = false
        end
    elseif not blocked then
        trackerHeld = false
        tracker:SetAlpha(1)
        if trackerWanted then tracker:Show() end
    end
end

local function WatchTracker()
    trackerEvents = CreateFrame("Frame")
    trackerEvents:RegisterEvent("PLAYER_LOGIN")
    trackerEvents:SetScript("OnEvent", function(self, event)
        self:UnregisterEvent(event)
        C_Timer.After(0, ApplyTracker)
    end)
end

-- The Untrack, Track Zone, Collapse and Hide List buttons, in a row of their own
-- between the quest log's search bar and its list. Their labels are short to fit
-- one row; tooltips say the rest. The list starts lower to make room;
-- the search bar and the settings button hang from the list's top, so they are
-- put back up by as much.
local TRACK_ROW = 24
local trackRow -- the frame holding the buttons
local trackRowShown = false

local function ShowTrackTip(button)
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetText(button.tipTitle)
    GameTooltip:AddLine(button.tipText, 1, 1, 1, true)
    GameTooltip:Show()
end

local function SetTrackTip(button, title, text)
    if button.tipTitle == title then return end
    button.tipTitle, button.tipText = title, text
    -- (clicked or changed with the mouse still on it)
    if GameTooltip:IsShown() and GameTooltip:GetOwner() == button then ShowTrackTip(button) end
end

local function UpdateTrackButtons(enteringCombat)
    if not trackRow then return end
    local inCombat = enteringCombat or InCombatLockdown()
    trackRow.untrack:SetEnabled(addon.CanUntrackAll(_G, inCombat))
    trackRow.zone:SetEnabled(addon.CanTrackZone(_G, inCombat))
    local open, collapsed = addon.LogHeaders(_G)
    if #open == 0 and #collapsed > 0 then
        trackRow.zones:SetText("Expand")
        SetTrackTip(trackRow.zones, "Expand All Zones", "Opens every zone in the quest log.")
    else
        trackRow.zones:SetText("Collapse")
        SetTrackTip(trackRow.zones, "Collapse All Zones", "Closes every zone in the quest log.")
    end
    trackRow.zones:SetEnabled(#open + #collapsed > 0)
    if Option("hideTracker") then
        trackRow.tracker:SetText("Show List")
        SetTrackTip(trackRow.tracker, "Show On-Screen Quest List",
            "Brings back the All Objectives list on the right side of your screen. Not in combat.")
    else
        trackRow.tracker:SetText("Hide List")
        SetTrackTip(trackRow.tracker, "Hide On-Screen Quest List",
            "Hides the All Objectives list on the right side of your screen. Your quests stay tracked. Not in combat.")
    end
    trackRow.tracker:SetEnabled(not inCombat and type(_G.ObjectiveTrackerFrame) == "table")
end

-- Moves a frame's anchor to relativeTo up (or down), leaving one another addon has put elsewhere.
local function ShiftAnchor(frame, relativeTo, up)
    if type(frame) ~= "table" then return end
    for i = 1, frame:GetNumPoints() do
        local point, relative, relativePoint, x, y = frame:GetPoint(i)
        if relative == relativeTo and relativePoint:find("^TOP") then
            frame:SetPoint(point, relative, relativePoint, x, y + up)
            return
        end
    end
end

local function TrackButton(text, width, onClick)
    local button = CreateFrame("Button", nil, trackRow, "UIPanelButtonTemplate")
    button:SetSize(width, 20)
    button:SetText(text)
    button:SetScript("OnClick", function()
        onClick()
        UpdateTrackButtons()
    end)
    button:SetMotionScriptsWhileDisabled(true) -- tooltips while grey too
    button:SetScript("OnEnter", ShowTrackTip)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return button
end

local function CreateTrackRow(scroll)
    trackRow = CreateFrame("Frame", nil, scroll)
    trackRow:SetSize(302, 20)
    trackRow:SetPoint("TOPLEFT", scroll.SearchBox, "BOTTOMLEFT", -5, -4)
    trackRow.untrack = TrackButton("Untrack", 66, function()
        if addon.CanUntrackAll(_G, InCombatLockdown()) then addon.UntrackAll(_G) end
    end)
    trackRow.untrack:SetPoint("LEFT", trackRow, "LEFT", 0, 0)
    SetTrackTip(trackRow.untrack, "Untrack All Quests",
        "Unchecks every tracked quest, including those in collapsed zones. Not in combat.")
    trackRow.zone = TrackButton("Track Zone", 82, function()
        if InCombatLockdown() then return end
        local left = addon.TrackZone(_G)
        if left > 0 then
            Print("the game can't track any more quests: " .. left .. " in this zone left untracked.")
        end
    end)
    trackRow.zone:SetPoint("LEFT", trackRow.untrack, "RIGHT", 2, 0)
    SetTrackTip(trackRow.zone, "Track Zone Quests",
        "Tracks every quest for the zone you are in. Quests you already track stay tracked. Not in combat.")
    -- Fine in combat: the event for it (QUEST_LOG_UPDATE) comes later, so the
    -- game redraws the list and the map in its own code.
    trackRow.zones = TrackButton("Collapse", 74, function() addon.ToggleLogHeaders(_G) end)
    trackRow.zones:SetPoint("LEFT", trackRow.zone, "RIGHT", 2, 0)
    trackRow.tracker = TrackButton("Hide List", 74, function()
        if InCombatLockdown() then return end
        MapQuestViewerDB.hideTracker = not Option("hideTracker")
        ApplyTracker()
    end)
    trackRow.tracker:SetPoint("LEFT", trackRow.zones, "RIGHT", 2, 0)
    trackRow:RegisterEvent("PLAYER_REGEN_DISABLED")
    trackRow:RegisterEvent("PLAYER_REGEN_ENABLED")
    trackRow:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    trackRow:RegisterEvent("ZONE_CHANGED") -- (these two: in and out of caves and buildings)
    trackRow:RegisterEvent("ZONE_CHANGED_INDOORS")
    trackRow:SetScript("OnEvent", function(_, event)
        -- (the lockdown itself only starts after PLAYER_REGEN_DISABLED)
        UpdateTrackButtons(event == "PLAYER_REGEN_DISABLED")
    end)
end

local function ShowTrackRow()
    local scroll, show = _G.QuestScrollFrame, Enabled() and not Option("hideButtons")
    if type(scroll) ~= "table" or type(scroll.SearchBox) ~= "table" then return end
    if show ~= trackRowShown then
        trackRowShown = show
        if not trackRow then CreateTrackRow(scroll) end
        local up = show and TRACK_ROW or -TRACK_ROW
        ShiftAnchor(scroll, scroll:GetParent(), -up)
        ShiftAnchor(scroll.SearchBox, scroll, up)
        ShiftAnchor(scroll.SettingsDropdown, scroll, up)
        if show then trackRow:Show() else trackRow:Hide() end
    end
    UpdateTrackButtons()
end

local logRowHooked, logUpdateHooked = false, false
local function HookLogRows()
    if not logUpdateHooked and type(_G.QuestLogQuests_Update) == "function" then
        logUpdateHooked = true
        hooksecurefunc("QuestLogQuests_Update", function()
            HookLogButtons() -- the list makes more buttons as it grows
            MarkLogRow()
            UpdateTrackButtons() -- (it also redraws when a quest is tracked or untracked)
        end)
        HookLogButtons()
    end
    if logRowHooked or type(_G.QuestMapLogTitleButton_OnEnter) ~= "function" then return end
    logRowHooked = true
    hooksecurefunc("QuestMapLogTitleButton_OnEnter", OnLogRowEnter)
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, name)
    if name ~= addonName then return end
    self:UnregisterEvent("ADDON_LOADED")
    MapQuestViewerDB = MapQuestViewerDB or {}
    -- Dragged before there was a setting for it: keep that spot.
    if MapQuestViewerDB.cardPosition == nil and MapQuestViewerDB.position then
        MapQuestViewerDB.cardPosition = "CUSTOM"
    end
    addon.RegisterSettings(MapQuestViewerDB, MarkLogRow, PlaceCard)
    WatchTracker()
    if not WorldMapFrame then return end
    -- Pins come from a pool as the map changes; hook each new one once.
    hooksecurefunc(WorldMapFrame, "AcquirePin", function(map, template)
        if template == PIN_TEMPLATE then HookPins(map) end
    end)
    HookPins(WorldMapFrame)
    -- Clicks on OpenMap's quest icons, listened for only while the map is open.
    local mouse = CreateFrame("Frame")
    mouse:SetScript("OnEvent", OnGlobalMouse)
    local function WatchMouse(on)
        pressed = nil
        if on then
            mouse:RegisterEvent("GLOBAL_MOUSE_DOWN")
            mouse:RegisterEvent("GLOBAL_MOUSE_UP")
        else
            mouse:UnregisterEvent("GLOBAL_MOUSE_DOWN")
            mouse:UnregisterEvent("GLOBAL_MOUSE_UP")
        end
    end
    WorldMapFrame:HookScript("OnShow", function() WatchMouse(true) end)
    WorldMapFrame:HookScript("OnHide", function() WatchMouse(false) end)
    if WorldMapFrame:IsShown() then WatchMouse(true) end
    -- The controller's A on the map.
    WorldMapFrame:HookScript("OnShow", HookGamepad)
    if WorldMapFrame:IsShown() then HookGamepad() end
    -- The quest log's code may load with the map; try again when it first opens.
    HookLogRows()
    WorldMapFrame:HookScript("OnShow", HookLogRows)
    ShowTrackRow()
    WorldMapFrame:HookScript("OnShow", ShowTrackRow)
    HookQuestIcons()
    WorldMapFrame:HookScript("OnShow", HookQuestIcons)
    WorldMapFrame:HookScript("OnShow", ReopenCard)
    -- Closing the map clears the card, noting its quest for when it opens again.
    WorldMapFrame:HookScript("OnHide", function()
        if card then
            if card:IsShown() then reopenQuest = card.questID end
            card:Hide()
            card.questID = nil
            Unlight()
            LeaveQuestLog() -- (hidden with the map already, the card may run no OnHide of its own)
        end
    end)
end)

SLASH_MAPQUESTVIEWER1 = "/mqv"
SlashCmdList.MAPQUESTVIEWER = function(msg)
    MapQuestViewerDB = MapQuestViewerDB or {}
    if type(msg) == "string" and msg:lower():match("^%s*reset%s*$") then
        MapQuestViewerDB.position, MapQuestViewerDB.sideY = nil, nil
        addon.SetCardPosition(MapQuestViewerDB, "TOPLEFT")
        PlaceCard()
        Print("card position reset.")
        return
    end
    if type(msg) == "string" and msg:lower():match("^%s*buttons%s*$") then
        local hide = not Option("hideButtons")
        MapQuestViewerDB.hideButtons = hide
        ShowTrackRow()
        Print(hide and "quest log buttons hidden. /mqv buttons brings them back."
            or Enabled() and "quest log buttons showing."
            or "quest log buttons will show once the addon is on: /mqv on")
        -- (unlike /mqv off, this leaves that list as it is)
        if hide and TrackerHidden() then Print("the on-screen quest list stays hidden too.") end
        return
    end
    local value = addon.ParseToggle(msg, Enabled())
    if value == nil then
        Print((Enabled() and "on" or "off") .. ". Commands: /mqv on | off | toggle | buttons | reset")
        return
    end
    MapQuestViewerDB.enabled = value
    if not value and card then card:Hide() end
    ShowTrackRow()
    ApplyTracker() -- (its button goes with the others, so the list comes back)
    Print(value and "on: click a quest icon on the map to see its objectives and rewards." or "off.")
end
