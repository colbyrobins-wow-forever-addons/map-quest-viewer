-- A small stand-in for the WoW Forever client, for tests that use the addon the
-- way a player does. The map, quest log and quest icons follow the behavior of
-- the client's own code (QuestMapFrame.lua, QuestDataProvider.lua,
-- Blizzard_MapCanvas.lua and POIButton.lua), rewritten here in short.
--
-- It is strict, so mistakes show: a frame method it doesn't know is an error,
-- errors the addon catches with pcall are kept in client.swallowed, and addon
-- code setting up map pins in combat is kept in client.blocked. It does not
-- model taint carried by values the addon wrote, so only the game can show
-- those "blocked action" errors.
local FakeClient = {}
FakeClient.__index = FakeClient

local ADDON = "MapQuestViewer"
local ROW, VIEW, LIST_TOP = 20, 100, 1000 -- quest list: row height, visible height, top on screen

-- options: quests (in quest log order), saved (saved variables), map,
-- eventsFirst (whether queued game events arrive before C_Timer.After(0)),
-- childrenHideFirst (whether a closing window's parts get OnHide before it
-- does), openMap, gamepad.
function FakeClient.New(options)
    local client = setmetatable({
        quests = {}, map = options.map, eventsFirst = options.eventsFirst,
        childrenHideFirst = options.childrenHideFirst, gamepad = options.gamepad or false,
        combat = false, insecure = false, collapsed = {}, modifiers = {}, cursor = { 500, 500 }, foci = {},
        frames = {}, timers = {}, events = {}, chat = {}, swallowed = {}, blocked = {},
    }, FakeClient)
    for i, quest in ipairs(options.quests) do
        client.quests[i] = {}
        for k, v in pairs(quest) do client.quests[i][k] = v end
    end
    client:BuildWidgets()
    client:BuildQuestApi()
    client:BuildWorldMap()
    client:BuildTracker()
    client:BuildSettings()
    if options.openMap then client:BuildOpenMap() end
    client:LoadAddon(options.saved)
    return client
end

-- Runs fn as the addon (insecure) or as Blizzard's code.
function FakeClient:RunAs(insecure, fn, ...)
    local before = self.insecure
    self.insecure = insecure
    local result = fn(...)
    self.insecure = before
    return result
end

function FakeClient:Quest(id)
    for i, quest in ipairs(self.quests) do if quest.id == id then return quest, i end end
end

---------------------------------------------------------------- frames

function FakeClient:Fire(frame, name, ...)
    for _, script in ipairs(frame.scripts[name] or {}) do
        self:RunAs(script.insecure, script.fn, frame, ...)
    end
end

function FakeClient:BuildWidgets()
    local client = self
    local Methods = {}

    local function Cascade(frame, name)
        local childrenFirst = name == "OnHide" and client.childrenHideFirst
        if not childrenFirst then client:Fire(frame, name) end
        for _, child in ipairs(frame.children) do
            if child.shown then Cascade(child, name) end
        end
        if childrenFirst then client:Fire(frame, name) end
    end
    local function SetShown(frame, shown)
        local was = frame:IsVisible()
        frame.shown = shown
        if not shown then frame.pressed = nil end -- (a button hidden mid-click gets no OnClick)
        if was ~= frame:IsVisible() then Cascade(frame, shown and "OnShow" or "OnHide") end
    end

    function Methods:IsShown() return self.shown end
    function Methods:IsVisible() return self.shown and (self.parent == nil or self.parent:IsVisible()) end
    function Methods:Show() SetShown(self, true) end
    function Methods:Hide() SetShown(self, false) end
    function Methods:GetParent() return self.parent end
    function Methods:GetChildren()
        local frames = {}
        for _, child in ipairs(self.children) do
            if child.kind ~= "Texture" and child.kind ~= "FontString" then table.insert(frames, child) end
        end
        return unpack(frames)
    end
    function Methods:IsMouseOver() return client.mouseOver == self end
    function Methods:SetBackdropColor(...) self.backdropColor = { ... } end
    function Methods:SetParent(parent)
        for i, child in ipairs(self.parent and self.parent.children or {}) do
            if child == self then table.remove(self.parent.children, i) break end
        end
        self.parent = parent
        table.insert(parent.children, self)
    end
    function Methods:SetScript(name, fn)
        self.scripts[name] = fn and { { fn = fn, insecure = client.insecure } } or nil
    end
    function Methods:HookScript(name, fn)
        self.scripts[name] = self.scripts[name] or {}
        table.insert(self.scripts[name], { fn = fn, insecure = client.insecure })
    end
    function Methods:RegisterEvent(event) self.events[event] = true end
    function Methods:UnregisterEvent(event) self.events[event] = nil end
    function Methods:SetText(text) self.text = text end
    function Methods:GetStringHeight() return 12 end
    function Methods:SetHeight(height) self.height = height end
    function Methods:GetHeight() return self.height end
    function Methods:SetPoint(...)
        local point = { ... }
        for i, old in ipairs(self.points) do
            if old[1] == point[1] then self.points[i] = point return end
        end
        table.insert(self.points, point)
    end
    function Methods:ClearAllPoints() self.points = {} end
    function Methods:GetNumPoints() return #self.points end
    function Methods:GetPoint(i) return unpack(self.points[i or 1]) end
    function Methods:SetEnabled(enabled) self.disabled = not enabled end
    function Methods:SetMotionScriptsWhileDisabled(on) self.motionWhileDisabled = on end
    function Methods:StopMovingOrSizing()
        self.points = { { "TOPLEFT", client.env.UIParent, "TOPLEFT", client.cursor[1], client.cursor[2] } }
    end
    -- Edges on the screen, for the few frames the addon asks about: those with
    -- `edges`, and the quest card dragged somewhere or hung from the map's side.
    function Methods:GetEffectiveScale() return self.scale or 1 end
    function Methods:SetSize(width) self.width = width end
    function Methods:GetWidth() return self.width end
    function Methods:GetRight() return self.edges and self.edges().right end
    function Methods:GetTop()
        if self.edges then return self.edges().top end
        local _, relative, relativePoint, _, y = self:GetPoint(1)
        assert(relativePoint:find("^TOP"), "Unknown edge")
        return relative:GetTop() + y
    end
    function Methods:GetBottom() return self.edges and self.edges().bottom or self:GetTop() - self.height end
    function Methods:GetLeft()
        if self.edges then return self.edges().left end
        local point, relative, relativePoint, x = self:GetPoint(1)
        assert(point == "TOPLEFT", "Unknown edge")
        return (relativePoint == "TOPRIGHT" and relative:GetRight() or relative:GetLeft()) + x
    end
    function Methods:SetAlpha(alpha) self.alpha = alpha end
    function Methods:GetFrameLevel() return 1 end
    function Methods:CreateFontString() return client:CreateFrame("FontString", nil, self) end
    function Methods:CreateTexture() return client:CreateFrame("Texture", nil, self) end
    -- Looks only: accepted and ignored.
    for _, name in ipairs({ "SetWidth", "SetAllPoints", "SetFrameStrata", "SetFrameLevel",
        "SetClampedToScreen", "EnableMouse", "SetMovable", "RegisterForDrag", "StartMoving", "SetJustifyH",
        "SetFontObject", "SetTextColor", "SetTexture", "SetAtlas", "SetBackdrop", "SetBackdropBorderColor", "SetBlendMode", "SetVertexColor" }) do
        Methods[name] = function() end
    end
    self.frameMeta = { __index = Methods }

    -- The addon's globals: plain Lua and what is set here, nothing else.
    local env = setmetatable({}, { __index = _G })
    self.env = env
    env._G = env
    env.pcall = function(...)
        local results = { pcall(...) }
        if not results[1] then table.insert(client.swallowed, tostring(results[2])) end
        return unpack(results, 1, table.maxn(results))
    end
    env.CreateFrame = function(...) return client:CreateFrame(...) end
    env.UIParent = self:CreateFrame("Frame")
    env.UIParent.edges = function() return { left = 0, right = 1365, top = 768, bottom = 0 } end
    env.hooksecurefunc = function(target, name, hook)
        if type(target) == "string" then target, name, hook = env, target, name end
        local original = target[name]
        assert(type(original) == "function", "hooksecurefunc: no function " .. tostring(name))
        target[name] = function(...)
            local results = { original(...) }
            client:RunAs(true, hook, ...)
            return unpack(results, 1, table.maxn(results))
        end
    end
    env.C_Timer = { After = function(_, fn) table.insert(client.timers, { fn = fn, insecure = client.insecure }) end }
    env.InCombatLockdown = function() return client.combat end
    env.IsShiftKeyDown = function() return client.modifiers.shift or false end
    env.IsControlKeyDown = function() return client.modifiers.ctrl or false end
    env.IsAltKeyDown = function() return client.modifiers.alt or false end
    env.GetCursorPosition = function() return client.cursor[1], client.cursor[2] end
    env.GetMouseFoci = function() return client.foci end
    env.InputUtil = { IsGamepadUIEnabled = function() return client.gamepad end }
    env.SlashCmdList = {}
    env.DEFAULT_CHAT_FRAME = { AddMessage = function(_, text) table.insert(client.chat, text) end }

    local tooltip = { lines = {}, shown = false }
    env.GameTooltip = tooltip
    function tooltip:SetOwner(owner) self.owner, self.lines = owner, {} end
    function tooltip:GetOwner() return self.owner end
    function tooltip:IsShown() return self.shown end
    function tooltip:Show() self.shown = true end
    function tooltip:Hide() self.shown, self.owner = false, nil end
    function tooltip:SetText(text) self.lines = { text } end
    function tooltip:AddLine(text) table.insert(self.lines, text) end
    function tooltip:SetItemByID(id) self.lines = { "item " .. id } end
end

function FakeClient:CreateFrame(kind, name, parent, template)
    local frame = setmetatable({
        kind = kind, shown = true, scripts = {}, events = {}, children = {}, points = {}, template = template,
        byAddon = self.insecure,
    }, self.frameMeta)
    if parent then frame:SetParent(parent) end
    if template == "UIPanelCloseButton" then
        frame.scripts.OnClick = { { fn = function(button) button:GetParent():Hide() end, insecure = false } }
    end
    table.insert(self.frames, frame)
    if name then self.env[name] = frame end
    return frame
end

-- A game event, to every frame registered for it.
function FakeClient:SendEvent(event, ...)
    local listeners = {}
    for _, frame in ipairs(self.frames) do if frame.events[event] then table.insert(listeners, frame) end end
    for _, frame in ipairs(listeners) do self:Fire(frame, "OnEvent", event, ...) end
end

function FakeClient:QueueEvent(event) table.insert(self.events, event) end

-- Lets the game draw frames until nothing is waiting.
function FakeClient:NextFrames()
    local function Events()
        local events = self.events
        self.events = {}
        for _, event in ipairs(events) do self:SendEvent(event) end
    end
    local function Timers()
        local timers = self.timers
        self.timers = {}
        for _, timer in ipairs(timers) do self:RunAs(timer.insecure, timer.fn) end
    end
    for _ = 1, 20 do
        if #self.events == 0 and #self.timers == 0 then
            for _, frame in ipairs(self.frames) do
                if frame.scripts.OnUpdate and frame:IsVisible() then self:Fire(frame, "OnUpdate", 1) end
            end
            return
        end
        if self.eventsFirst then Events() Timers() else Timers() Events() end
    end
    error("The client never settles: events or timers keep coming")
end

---------------------------------------------------------------- quests

function FakeClient:BuildQuestApi()
    local client, env = self, self.env
    -- The log's entries: each zone's header, then its quests. A quest is under
    -- quest.header, or else the zone it is on the map of.
    client.zoneNames = { [1429] = "Elwynn Forest", [1453] = "Stormwind City" }
    local function ZoneOf(quest) return quest.header or client.zoneNames[quest.map] or "Elsewhere" end
    client.ZoneOf = ZoneOf
    local function Entries()
        local zones, byZone = {}, {}
        for _, quest in ipairs(client.quests) do
            local zone = ZoneOf(quest)
            if not byZone[zone] then
                byZone[zone] = {}
                table.insert(zones, zone)
            end
            table.insert(byZone[zone], quest)
        end
        local entries = {}
        for _, zone in ipairs(zones) do
            table.insert(entries, { title = zone, isHeader = true })
            for _, quest in ipairs(byZone[zone]) do table.insert(entries, { quest = quest }) end
        end
        return entries
    end
    -- The change is announced by an event that comes later.
    local function SetCollapsed(i, collapsed)
        local entry = Entries()[i]
        assert(entry and entry.isHeader, "Not a header: " .. tostring(i))
        client.collapsed[entry.title] = collapsed
        client:QueueEvent("QUEST_LOG_UPDATE")
    end
    env.CollapseQuestHeader = function(i) SetCollapsed(i, true) end
    env.ExpandQuestHeader = function(i) SetCollapsed(i, nil) end
    env.C_QuestLog = {
        GetNumQuestLogEntries = function() return #Entries(), #client.quests end,
        GetLogIndexForQuestID = function(id)
            for i, entry in ipairs(Entries()) do if entry.quest and entry.quest.id == id then return i end end
        end,
        GetInfo = function(i)
            local entry = Entries()[i]
            if not entry then return nil end
            local q = entry.quest
            if not q then return { title = entry.title, isHeader = true, isCollapsed = client.collapsed[entry.title] == true, questID = 0 } end
            return { title = q.title, level = q.level, questID = q.id, isHeader = false,
                isTask = q.isTask == true, isHidden = q.isHidden == true, isBounty = q.isBounty == true }
        end,
        GetTitleForQuestID = function(id) local q = client:Quest(id) return q and q.title end,
        IsComplete = function(id) local q = client:Quest(id) return q ~= nil and q.complete == true end,
        IsFailed = function() return false end,
        GetQuestObjectives = function(id)
            local q = client:Quest(id)
            return q and { { text = q.have .. "/" .. q.need .. " " .. q.objective, finished = q.have >= q.need } }
        end,
    }
    -- Tracked quests (the watch list). Unlike the one below, the event for a
    -- change comes inside the call, so the map redraws in the caller's code.
    local function Watched()
        local ids = {}
        for _, quest in ipairs(client.quests) do if not quest.untracked then table.insert(ids, quest.id) end end
        return ids
    end
    env.C_QuestLog.GetNumQuestWatches = function() return #Watched() end
    env.C_QuestLog.GetQuestIDForQuestWatchIndex = function(i) return Watched()[i] end
    env.C_QuestLog.RemoveQuestWatch = function(id)
        if client.insecure and client.combat then table.insert(client.blocked, "RemoveQuestWatch") end
        client:Quest(id).untracked = true
        client:SendEvent("QUEST_WATCH_LIST_CHANGED", id, false)
        return true
    end
    env.C_QuestLog.AddQuestWatch = function(id)
        if client.insecure and client.combat then table.insert(client.blocked, "AddQuestWatch") end
        assert(#Watched() < env.Constants.QuestWatchConsts.MAX_QUEST_WATCHES, "Tracked too many quests")
        client:Quest(id).untracked = nil
        client:SendEvent("QUEST_WATCH_LIST_CHANGED", id, true)
        return true
    end
    env.Constants = { QuestWatchConsts = { MAX_QUEST_WATCHES = 25 } }
    env.C_QuestLog.GetQuestsOnMap = function(map)
        local list = {}
        for _, quest in ipairs(client.quests) do
            if quest.map == map and not quest.noIcon then table.insert(list, { questID = quest.id, mapID = map }) end
        end
        table.insert(list, { questID = 999, mapID = map }) -- one that isn't in the log
        return list
    end
    -- Where the player is: client.at, or the map first shown. Caves are maps
    -- of their own, listed in client.caves with the zone around them.
    client.at, client.caves = client.map, {}
    env.C_Map = {
        GetBestMapForUnit = function() return client.at end,
        GetMapInfo = function(id)
            return { mapID = id, name = client.zoneNames[id], mapType = client.caves[id] and 5 or 3, parentMapID = client.caves[id] or 947 }
        end,
    }
    env.GetRealZoneText = function() return client.zoneNames[client.caves[client.at] or client.at] or "" end
    env.QuestUtil = { CanRemoveQuestWatch = function() return not client.newPlayer end }
    -- The change is announced by an event that comes later, not inside the call.
    env.C_SuperTrack = { SetSuperTrackedQuestID = function(id)
        if client.superTracked == id then return end
        client.superTracked = id
        client:QueueEvent("SUPER_TRACKING_CHANGED")
    end, GetSuperTrackedQuestID = function() return client.superTracked end }
    env.GetQuestUiMapID = function(id) local q = client:Quest(id) return q and (q.turnInMap or q.map) or 0 end
    env.GetQuestLogQuestText = function(i) return "", "About " .. Entries()[i].quest.title end
    env.GetQuestLogRewardXP = function(id) local q = client:Quest(id) return q and q.xp or 0 end
    env.GetQuestLogRewardMoney = function() return 0 end
    env.GetNumQuestLogRewards = function(id) local q = client:Quest(id) return q and q.item and 1 or 0 end
    env.GetQuestLogRewardInfo = function(_, id) return client:Quest(id).item, "icon", 1, 2, true, 5000 + id end
    env.GetNumQuestLogChoices = function() return 0 end
end

---------------------------------------------------------------- world map and quest log

function FakeClient:BuildWorldMap()
    local client, env = self, self.env
    local map = self:CreateFrame("Frame")
    env.WorldMapFrame = map
    map.shown = false
    -- The window: wider with the quest log open, or the whole screen.
    client.mapLeft, client.maximized = 16, false
    map.edges = function()
        if client.maximized then return env.UIParent.edges() end
        local width = 702 + (env.QuestMapFrame.shown and 333 or 0)
        return { left = client.mapLeft, right = client.mapLeft + width, top = 650, bottom = 116 }
    end
    map.ScrollContainer = self:CreateFrame("Frame", nil, map)
    local active, free = {}, {}

    function map:GetMapID() return client.map end
    function map:EnumeratePinsByTemplate(template)
        local i = 0
        return function()
            repeat i = i + 1 until not active[i] or active[i].template == template
            return active[i]
        end
    end
    function map:AcquirePin(template)
        if client.insecure and client.combat then table.insert(client.blocked, "AcquirePin") end
        local pin = table.remove(free)
        if not pin then
            pin = client:CreateFrame("Button", nil, map.ScrollContainer)
            pin.template = template
            function pin:GetQuestID() return self.questID end
        end
        pin:Show()
        table.insert(active, pin)
        return pin
    end
    function map:GetHoveredPin() return client.hoveredPin end
    function map:NavigateToGamepadCursor()
        if client.hoveredPin then client:ClickBlizzardPin(client.hoveredPin, "LeftButton") end
    end

    local log = self:CreateFrame("Frame", nil, map)
    env.QuestMapFrame = log
    local details = self:CreateFrame("Frame", nil, log)
    log.DetailsFrame, details.shown = details, false

    -- The quest icons: with a quest's details open, only that quest's.
    local provider = {}
    map.dataProviders = { [provider] = true }
    function provider:GetPinTemplate() return "QuestPinTemplate" end
    function provider:RefreshAllData()
        for _, pin in ipairs(active) do pin:Hide() table.insert(free, pin) end
        active = {}
        local focused = details.questID
        for _, quest in ipairs(client.quests) do
            if quest.map == client.map and not quest.noIcon and (not focused or focused == quest.id) then
                local pin = map:AcquirePin(self:GetPinTemplate())
                pin.questID, pin.selected = quest.id, client.superTracked == quest.id
            end
        end
    end
    local onFocus -- the refresh as it was when the map opened: registered then, as a callback
    local function FocusChanged() if onFocus then onFocus(provider) end end

    -- The quest list. Each redraw may give a quest a different row, as a frame pool does.
    local scroll = self:CreateFrame("ScrollFrame", nil, log)
    env.QuestScrollFrame = scroll
    scroll.offset, scroll.height = 0, VIEW
    scroll:SetPoint("TOPLEFT", log, "TOPLEFT", 0, -29)
    scroll:SetPoint("BOTTOMRIGHT", log, "BOTTOMRIGHT", 0, 0)
    scroll.SearchBox = self:CreateFrame("EditBox", nil, scroll)
    scroll.SearchBox:SetPoint("BOTTOMLEFT", scroll, "TOPLEFT", 6, 7)
    scroll.SettingsDropdown = self:CreateFrame("Button", nil, scroll)
    scroll.SettingsDropdown:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 19, 25)
    scroll.Contents = self:CreateFrame("Frame", nil, scroll)
    function scroll.Contents:GetTop() return LIST_TOP + scroll.offset end
    function scroll:GetVerticalScroll() return self.offset end
    function scroll:GetVerticalScrollRange() return math.max(0, #client.quests * ROW - VIEW) end
    function scroll:SetVerticalScroll(offset)
        assert(offset >= 0 and offset <= self:GetVerticalScrollRange(), "Scrolled past the list's end")
        self.offset = offset
    end
    local rows, flip = {}, false
    scroll.titleFramePool = { EnumerateActive = function()
        local i = 0
        return function()
            repeat i = i + 1 until not rows[i] or rows[i].shown
            return rows[i]
        end
    end }
    local function Row(slot)
        for n = #rows + 1, slot do
            rows[n] = client:CreateFrame("Button", nil, scroll.Contents)
            rows[n].shown, rows[n].height = false, ROW
            rows[n]:SetScript("OnClick", function(self, button)
                if button == "LeftButton" and not client.modifiers.shift then
                    env.QuestMapFrame_ShowQuestDetails(self.questID)
                end
            end)
            rows[n].GetTop = function(self) return scroll.Contents:GetTop() - (self.line - 1) * ROW end
        end
        return rows[slot]
    end
    -- Each quest's icon in the list, from a pool of its own.
    local icons = {}
    scroll.Contents.buttonPool = { EnumerateActive = function()
        local i = 0
        return function()
            repeat i = i + 1 until not icons[i] or icons[i].shown
            return icons[i]
        end
    end }
    local function LogIcon(slot)
        if not icons[slot] then
            local icon = client:CreateFrame("Button", nil, scroll.Contents)
            function icon:GetQuestID() return self.logQuest end
            icon:SetScript("OnClick", function(self, button)
                self.selected, self.questID = client.superTracked == self.logQuest, self.logQuest
                client:ClickBlizzardPin(self, button)
            end)
            icons[slot] = icon
        end
        return icons[slot]
    end
    env.QuestLogQuests_Update = function()
        for _, row in ipairs(rows) do row:Hide() end
        for _, icon in ipairs(icons) do icon:Hide() end
        flip = not flip
        local listed = {}
        for _, quest in ipairs(client.quests) do
            if not client.collapsed[client.ZoneOf(quest)] then table.insert(listed, quest) end
        end
        for i, quest in ipairs(listed) do
            local row = Row(flip and i or #listed + 1 - i)
            row.questID, row.line = quest.id, i
            row:Show()
            local icon = LogIcon(flip and i or #listed + 1 - i)
            icon.logQuest = quest.id
            icon:Show()
        end
    end
    env.QuestMapLogTitleButton_OnEnter = function(row)
        env.GameTooltip:SetOwner(row)
        env.GameTooltip:AddLine(client:Quest(row.questID).title)
        env.GameTooltip:Show()
    end

    -- The details page.
    function client:SetMap(id)
        if self.map == id then return end
        self.map = id
        if details.questMapID and details.questMapID ~= id then env.QuestMapFrame_CloseQuestDetails() end
        provider:RefreshAllData()
    end
    env.QuestMapFrame_ShowQuestDetails = function(questID)
        details.questID = questID
        FocusChanged()
        scroll:Hide()
        details:Show()
        details.returnMapID = details.returnMapID or client.map
        details.questMapID = env.GetQuestUiMapID(questID)
        if details.questMapID ~= 0 then client:SetMap(details.questMapID) end
    end
    local function UpdateAll()
        if not map:IsShown() then return end
        if details.questID then env.QuestMapFrame_ShowQuestDetails(details.questID) else env.QuestLogQuests_Update() end
    end
    env.QuestMapFrame_CloseQuestDetails = function()
        scroll:Show()
        details:Hide()
        details.questID = nil
        FocusChanged()
        details.returnMapID, details.questMapID = nil, nil
        UpdateAll()
    end
    env.QuestMapFrame_ReturnFromQuestDetails = function()
        if details.returnMapID then client:SetMap(details.returnMapID) end
        env.QuestMapFrame_CloseQuestDetails()
    end

    map:SetScript("OnShow", function()
        onFocus = provider.RefreshAllData
        provider:RefreshAllData()
        UpdateAll()
    end)
    map:SetScript("OnHide", function() onFocus = nil end)
    local watcher = self:CreateFrame("Frame")
    watcher:RegisterEvent("QUEST_LOG_UPDATE")
    watcher:RegisterEvent("QUEST_WATCH_LIST_CHANGED")
    watcher:RegisterEvent("SUPER_TRACKING_CHANGED")
    watcher:SetScript("OnEvent", function(_, event)
        if event == "SUPER_TRACKING_CHANGED" then
            if details:IsShown() and client.superTracked ~= details.questID and not client.gamepad then
                env.QuestMapFrame_CloseQuestDetails()
            end
        elseif details.questID and not client:Quest(details.questID) then
            env.QuestMapFrame_ReturnFromQuestDetails()
        else
            UpdateAll()
        end
        if map:IsShown() then provider:RefreshAllData() end
    end)
end

-- Blizzard's own handling of a click on its quest icon (POIButtonMixin:OnClick):
-- follow the quest, or stop following it if it already was. Following one that
-- isn't tracked tracks it first, which redraws the icons before this returns.
function FakeClient:ClickBlizzardPin(pin, button)
    if button ~= "LeftButton" or self.modifiers.shift then return end
    local questID = not pin.selected and pin.questID or nil
    if questID and self:Quest(questID).untracked then self.env.C_QuestLog.AddQuestWatch(questID) end
    self.env.C_SuperTrack.SetSuperTrackedQuestID(questID)
end

-- The "All Objectives" list (Blizzard_ObjectiveTrackerContainer.lua): on every
-- quest update it shows itself again, a frame later, or hides with nothing
-- tracked. With a quest item button in it (client.trackerItems) it is
-- protected: in combat, addon code can't show or hide it.
function FakeClient:BuildTracker()
    local client = self
    local tracker = self:CreateFrame("Frame", "ObjectiveTrackerFrame", self.env.UIParent)
    client.trackerItems = true
    function tracker:IsProtected() return client.trackerItems end
    for _, name in ipairs({ "Show", "Hide" }) do
        local original = tracker[name]
        tracker[name] = function(frame)
            if client.insecure and client.combat and client.trackerItems then
                table.insert(client.blocked, "ObjectiveTrackerFrame:" .. name)
                return
            end
            original(frame)
        end
    end
    local function Update()
        if client:TrackedQuests() ~= "" then tracker:Show() else tracker:Hide() end
    end
    local watcher = self:CreateFrame("Frame")
    watcher:RegisterEvent("QUEST_LOG_UPDATE")
    watcher:RegisterEvent("QUEST_WATCH_LIST_CHANGED")
    watcher:SetScript("OnEvent", function() table.insert(client.timers, { fn = Update, insecure = false }) end)
end

---------------------------------------------------------------- settings, OpenMap, loading

function FakeClient:BuildSettings()
    local client = self
    self.env.Settings = {
        VarType = { Boolean = "boolean", String = "string" },
        RegisterVerticalLayoutCategory = function(name) return { name = name, boxes = {}, dropdowns = {} } end,
        RegisterAddOnSetting = function(_, _, key, db, varType, name, default)
            if db[key] == nil then db[key] = default end
            assert(type(db[key]) == varType and type(default) == varType, "Wrong type for setting " .. name)
            local setting = { name = name }
            function setting:SetValueChangedCallback(fn) self.changed = fn end
            function setting:Get() return db[key] end
            function setting:SetValue(value)
                assert(type(value) == varType, "Wrong type for setting " .. name)
                db[key] = value
                client:RunAs(true, self.changed, self, value)
            end
            function setting:Toggle() self:SetValue(not db[key]) end
            return setting
        end,
        CreateCheckbox = function(category, setting) category.boxes[setting.name] = setting end,
        CreateControlTextContainer = function()
            local container = { data = {} }
            function container:Add(value, label) table.insert(self.data, { value = value, label = label }) end
            function container:GetData() return self.data end
            return container
        end,
        CreateDropdown = function(category, setting, options)
            category.dropdowns[setting.name] = { setting = setting, options = options }
        end,
        RegisterAddOnCategory = function(category) client.settingsPage = category end,
    }
end

-- OpenMap's own icons over the map, for every quest. A click follows the quest
-- only if it is tracked.
function FakeClient:BuildOpenMap()
    self.openMapPins = {}
    local set = self:CreateFrame("Frame", nil, self.env.WorldMapFrame)
    self.env.OpenMapAPI = { Showing = function() return self.gamepad and "pad" or "map" end }
    for _, quest in ipairs(self.quests) do
        local pin = self:CreateFrame("Button", nil, self:CreateFrame("Frame", nil, set))
        pin.data = { id = quest.id, complete = quest.complete == true, map = quest.map }
        pin.OnClick = function()
            if not quest.untracked then self.env.C_SuperTrack.SetSuperTrackedQuestID(quest.id) end
        end
        self.openMapPins[quest.id] = pin
    end
end

-- Loads the files the TOC lists, in order, as the game does.
function FakeClient:LoadAddon(saved)
    self.env.MapQuestViewerDB = saved
    local namespace = {}
    for line in io.lines(ADDON .. "/" .. ADDON .. ".toc") do
        line = line:gsub("%s+$", "")
        if line ~= "" and line:sub(1, 1) ~= "#" then
            local chunk = assert(loadfile(ADDON .. "/" .. line))
            setfenv(chunk, self.env)
            self:RunAs(true, chunk, ADDON, namespace)
        end
    end
    self:SendEvent("ADDON_LOADED", ADDON)
    self:SendEvent("PLAYER_LOGIN")
    self:NextFrames()
end

---------------------------------------------------------------- what the player sees

-- The quest icons showing on Blizzard's map, as "1,2,3".
function FakeClient:VisibleIcons()
    local ids = {}
    for pin in self.env.WorldMapFrame:EnumeratePinsByTemplate("QuestPinTemplate") do
        if pin:IsVisible() then table.insert(ids, pin.questID) end
    end
    table.sort(ids)
    return table.concat(ids, ",")
end

-- The quest window's text, or nil when it isn't showing.
function FakeClient:CardText()
    local card = self.env.MapQuestViewerCard
    if not (card and card:IsVisible()) then return nil end
    local lines = {}
    local function Read(frame)
        for _, child in ipairs(frame.children) do
            if child.shown then
                if child.kind == "FontString" and child.text then table.insert(lines, child.text) end
                Read(child)
            end
        end
    end
    Read(card)
    return table.concat(lines, "\n")
end

-- The quest whose details page is open in the quest log, or nil.
function FakeClient:DetailsQuest()
    local details = self.env.QuestMapFrame.DetailsFrame
    return details:IsVisible() and details.questID or nil
end

-- The quest highlighted in the quest list, or nil; and whether its row is fully in view.
function FakeClient:HighlightedQuest()
    for row in self.env.QuestScrollFrame.titleFramePool:EnumerateActive() do
        for _, child in ipairs(row.children) do
            if child.byAddon and child:IsVisible() then
                local top = LIST_TOP - row:GetTop()
                return row.questID, top >= 0 and top + ROW <= VIEW
            end
        end
    end
    return nil
end

-- The quests whose icons glow, on Blizzard's map and then OpenMap's, as "1,2".
function FakeClient:GlowingIcons()
    local ids = {}
    local function Check(pin, questID)
        for _, child in ipairs(pin.children) do
            if child.byAddon and child:IsVisible() then table.insert(ids, questID) end
        end
    end
    for pin in self.env.WorldMapFrame:EnumeratePinsByTemplate("QuestPinTemplate") do Check(pin, pin.questID) end
    for _, pin in pairs(self.openMapPins or {}) do Check(pin, pin.data.id) end
    return table.concat(ids, ",")
end

function FakeClient:CardLit()
    local card = self.env.MapQuestViewerCard
    return card ~= nil and card:IsVisible() and card.backdropColor[1] > 0.1
end

---------------------------------------------------------------- what the player does

function FakeClient:HoverCard() self.mouseOver = self.env.MapQuestViewerCard self:NextFrames() end
function FakeClient:LeaveCard() self.mouseOver = nil self:NextFrames() end

local function Mouse(client, frame, button, drag)
    client.foci = { frame }
    client:SendEvent("GLOBAL_MOUSE_DOWN", button)
    if drag then client.cursor = { client.cursor[1] + drag, client.cursor[2] } end
    client:SendEvent("GLOBAL_MOUSE_UP", button)
end

-- A quest's icon on Blizzard's map; an error if the player couldn't see it.
function FakeClient:Icon(questID)
    for pin in self.env.WorldMapFrame:EnumeratePinsByTemplate("QuestPinTemplate") do
        if pin.questID == questID and pin:IsVisible() then return pin end
    end
    error("No icon for quest " .. questID .. " on the map; showing: " .. self:VisibleIcons())
end

function FakeClient:OpenMap() self.env.WorldMapFrame:Show() self:NextFrames() end
function FakeClient:CloseMap() self.env.WorldMapFrame:Hide() self:NextFrames() end
function FakeClient:ViewMap(id) self:SetMap(id) self:NextFrames() end

-- The map handles the click itself in the icon's OnMouseUp (OnPinMouseUp in
-- Blizzard_MapCanvas.lua); the button's own OnClick comes after that.
function FakeClient:ClickIcon(questID, button, releasedOutside)
    button = button or "LeftButton"
    local pin = self:Icon(questID)
    Mouse(self, pin, button)
    pin.pressed = true
    self:Fire(pin, "OnMouseDown", button)
    if not releasedOutside then self:ClickBlizzardPin(pin, button) end
    self:Fire(pin, "OnMouseUp", button, not releasedOutside)
    if pin.pressed and not releasedOutside then self:Fire(pin, "OnClick", button) end
    pin.pressed = nil
    self:NextFrames()
end

function FakeClient:ClickOpenMapIcon(questID, drag)
    local pin = self.openMapPins[questID]
    Mouse(self, pin, "LeftButton", drag)
    if not drag then pin.OnClick(pin) end
    self:NextFrames()
end

-- The controller's A with the map cursor on a quest's icon.
function FakeClient:PressA(questID)
    self.hoveredPin = self:Icon(questID)
    self.env.WorldMapFrame:NavigateToGamepadCursor()
    self:NextFrames()
end

function FakeClient:CloseCard()
    for _, child in ipairs(self.env.MapQuestViewerCard.children) do
        if child.template == "UIPanelCloseButton" then
            assert(child:IsVisible(), "The quest window's X isn't showing")
            self:Fire(child, "OnClick", "LeftButton")
            self:NextFrames()
            return
        end
    end
    error("The quest window has no X")
end

function FakeClient:DragCardTo(x, y)
    local card = self.env.MapQuestViewerCard
    self:Fire(card, "OnDragStart")
    self.cursor = { x, y }
    self:Fire(card, "OnDragStop")
end

function FakeClient:ShowQuestLog(shown)
    if shown then self.env.QuestMapFrame:Show() else self.env.QuestMapFrame:Hide() end
    self:NextFrames()
end

function FakeClient:LogRow(questID)
    for row in self.env.QuestScrollFrame.titleFramePool:EnumerateActive() do
        if row.questID == questID and row:IsVisible() then return row end
    end
    error("Quest " .. questID .. " isn't in the quest list")
end

function FakeClient:ClickLogRow(questID, button)
    local row = self:LogRow(questID)
    self:Fire(row, "PreClick", button or "LeftButton")
    self:Fire(row, "OnClick", button or "LeftButton")
    self:NextFrames()
end

function FakeClient:ClickLogIcon(questID, button)
    for icon in self.env.QuestScrollFrame.Contents.buttonPool:EnumerateActive() do
        if icon:GetQuestID() == questID and icon:IsVisible() then
            self:Fire(icon, "PreClick", button or "LeftButton")
            self:Fire(icon, "OnClick", button or "LeftButton")
            self:NextFrames()
            return
        end
    end
    error("Quest " .. questID .. " has no icon in the quest list")
end

function FakeClient:HoverLogRow(questID)
    self.env.QuestMapLogTitleButton_OnEnter(self:LogRow(questID))
    return table.concat(self.env.GameTooltip.lines, "\n")
end

-- The quests checked in the quest log, as "1,2".
function FakeClient:TrackedQuests()
    local ids = {}
    for _, quest in ipairs(self.quests) do if not quest.untracked then table.insert(ids, quest.id) end end
    return table.concat(ids, ",")
end

function FakeClient:Track(questID)
    self:Quest(questID).untracked = nil
    self:SendEvent("QUEST_WATCH_LIST_CHANGED", questID, true)
    self:NextFrames()
end

-- The quests listed in the quest log, as "1,2": none from collapsed zones.
function FakeClient:ListedQuests()
    local ids = {}
    for row in self.env.QuestScrollFrame.titleFramePool:EnumerateActive() do
        if row:IsVisible() then table.insert(ids, row.questID) end
    end
    table.sort(ids)
    return table.concat(ids, ",")
end

-- Whether the player sees the "All Objectives" list.
function FakeClient:SeesTracker()
    local tracker = self.env.ObjectiveTrackerFrame
    return tracker:IsVisible() and tracker.alpha ~= 0
end

-- A button above the quest list by its text, or nil when it isn't showing.
function FakeClient:LogButton(text)
    for _, row in ipairs(self.env.QuestScrollFrame.children) do
        for _, child in ipairs(row.children) do
            if child.kind == "Button" and child.text == text and child:IsVisible() then return child end
        end
    end
end

-- A greyed out button takes no clicks.
function FakeClient:ClickLogButton(text)
    local button = assert(self:LogButton(text), "No button " .. text)
    if not button.disabled then self:Fire(button, "OnClick", "LeftButton") end
    self:NextFrames()
end

-- Puts the mouse on a button above the quest list. Returns its tooltip, or nil.
function FakeClient:HoverLogButton(text)
    local button = assert(self:LogButton(text), "No button " .. text)
    if not button.disabled or button.motionWhileDisabled then self:Fire(button, "OnEnter") end
    return self:Tooltip()
end

function FakeClient:LeaveLogButton(text) self:Fire(assert(self:LogButton(text)), "OnLeave") end

function FakeClient:Tooltip()
    local tooltip = self.env.GameTooltip
    return tooltip:IsShown() and table.concat(tooltip.lines, "\n") or nil
end

-- event: what the game sends for it, if not a change of zone.
function FakeClient:TravelTo(map, event)
    self.at = map
    self:SendEvent(event or "ZONE_CHANGED_NEW_AREA")
    self:NextFrames()
end

-- The details page's Back button.
function FakeClient:ClickBack()
    assert(self:DetailsQuest(), "No details page to go back from")
    self.env.QuestMapFrame_ReturnFromQuestDetails()
    self:NextFrames()
end

function FakeClient:ToggleSetting(name)
    assert(self.settingsPage.boxes[name], "No setting called " .. name):Toggle()
    self:NextFrames()
end

function FakeClient:ChooseSetting(name, label)
    local dropdown = assert(self.settingsPage.dropdowns[name], "No dropdown called " .. name)
    for _, option in ipairs(dropdown.options()) do
        if option.label == label then
            dropdown.setting:SetValue(option.value)
            self:NextFrames()
            return
        end
    end
    error("No choice called " .. label)
end

-- What a dropdown shows as chosen.
function FakeClient:ChosenSetting(name)
    local dropdown = self.settingsPage.dropdowns[name]
    for _, option in ipairs(dropdown.options()) do
        if option.value == dropdown.setting:Get() then return option.label end
    end
end

function FakeClient:Type(text)
    local command, rest = text:match("^(%S+)%s*(.*)$")
    assert(command == self.env.SLASH_MAPQUESTVIEWER1, "Unknown command " .. command)
    self:RunAs(true, self.env.SlashCmdList.MAPQUESTVIEWER, rest)
    self:NextFrames()
end

function FakeClient:EnterCombat()
    self.combat = true
    self:SendEvent("PLAYER_REGEN_DISABLED")
    self:NextFrames()
end

function FakeClient:LeaveCombat()
    self.combat = false
    self:SendEvent("PLAYER_REGEN_ENABLED")
    self:NextFrames()
end

function FakeClient:Progress(questID)
    local quest = self:Quest(questID)
    quest.have = math.min(quest.need, quest.have + 1)
    self:QueueEvent("QUEST_LOG_UPDATE")
    self:NextFrames()
end

function FakeClient:Abandon(questID)
    table.remove(self.quests, (select(2, self:Quest(questID))))
    self:QueueEvent("QUEST_LOG_UPDATE")
    self:NextFrames()
end

-- Fails if anything went wrong out of the player's sight.
function FakeClient:AssertHealthy()
    assert(#self.swallowed == 0, "The addon hid an error: " .. tostring(self.swallowed[1]))
    assert(#self.blocked == 0, "Blocked in combat: " .. tostring(self.blocked[1]))
end

return FakeClient
