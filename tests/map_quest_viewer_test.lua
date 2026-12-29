-- Core decisions and quest data.
local addon = {}
assert(loadfile("MapQuestViewer/Core.lua"))("MapQuestViewer", addon)

assert(addon.QuestIDFromPin({ GetQuestID = function() return 123 end }) == 123)
assert(addon.QuestIDFromPin({ questID = 77 }) == 77, "Pins without a getter use the field")
assert(addon.QuestIDFromPin({ GetQuestID = function() error("x") end, questID = 5 }) == 5)
assert(addon.QuestIDFromPin({ questID = 0 }) == nil)
assert(addon.QuestIDFromPin({ questID = 1.5 }) == nil)
assert(addon.QuestIDFromPin(nil) == nil)

local function State(overrides)
    local s = { enabled = true, button = "LeftButton", questID = 10, modified = false }
    for k, v in pairs(overrides or {}) do s[k] = v end
    return s
end
assert(addon.ShouldShowCard(State()) == true)
local noButton = State(); noButton.button = nil
assert(addon.ShouldShowCard(noButton) == true, "OnMouseUp hooks may lack a button")
assert(addon.ShouldShowCard(State({ enabled = false })) == false)
assert(addon.ShouldShowCard(State({ button = "RightButton" })) == false)
assert(addon.ShouldShowCard(State({ modified = true })) == false, "Shift-click stays Blizzard's")
assert(addon.ShouldShowCard(State({ questID = 0 })) == false)

assert(addon.FormatMoney(12345) == "1g 23s 45c")
assert(addon.FormatMoney(500) == "5s")
assert(addon.FormatMoney(0) == nil)

assert(addon.ParseToggle("on", false) == true)
assert(addon.ParseToggle(" OFF ", true) == false)
assert(addon.ParseToggle("", true) == nil, "Bare /mqv reports, never turns it off")
assert(addon.ParseToggle(nil, false) == nil)
assert(addon.ParseToggle("toggle", false) == true)
assert(addon.ParseToggle("what", true) == nil)

-- A quest log with one quest (ID 100, log index 3).
local secret = {}
local function QuestEnv()
    return {
        issecretvalue = function(v) return v == secret end,
        C_QuestLog = {
            GetLogIndexForQuestID = function(id) return id == 100 and 3 or nil end,
            GetInfo = function(i) return i == 3 and { title = "Info Title", level = 12, isComplete = nil } or nil end,
            GetTitleForQuestID = function(id) return id == 100 and "The Boar Hunt" or nil end,
            IsComplete = function() return false end,
            GetQuestObjectives = function(id)
                if id ~= 100 then return nil end
                return {
                    { text = "4/8 Boar killed", finished = false },
                    { text = "Boar Tusk: 1/1", finished = true },
                    { text = secret, finished = true },
                }
            end,
        },
        GetQuestLogQuestText = function(i) return "Long story.", i == 3 and "Kill 8 boars." or nil end,
        GetQuestLogRewardXP = function(id) return id == 100 and 1250 or 0 end,
        GetQuestLogRewardMoney = function(id) return id == 100 and 350 or 0 end,
        GetNumQuestLogRewards = function(id) return id == 100 and 1 or 0 end,
        GetQuestLogRewardInfo = function(i, id)
            assert(i == 1 and id == 100, "Rewards are looked up by quest ID")
            return "Hide Belt", "tex-belt", 1, 2, true, 501
        end,
        GetNumQuestLogChoices = function(id) return id == 100 and 2 or 0 end,
        GetQuestLogChoiceInfo = function(i)
            if i == 1 then return "Sword", "tex-sword", 1, 3, true, 601 end
            return "Potion", "tex-potion", 5, 1, true, 602
        end,
    }
end

local q = addon.BuildQuestCard(QuestEnv(), 100)
assert(q.title == "The Boar Hunt" and q.level == 12 and q.inLog)
assert(not q.complete and not q.failed)
assert(#q.objectives == 2, "Secret objective text is skipped")
assert(q.objectives[1].text == "4/8 Boar killed" and not q.objectives[1].finished)
assert(q.objectives[2].finished)
assert(q.summary == "Kill 8 boars.")
assert(q.xp == 1250 and q.money == 350)
assert(#q.rewards == 1 and q.rewards[1].itemID == 501 and q.rewards[1].quality == 2)
assert(#q.choices == 2 and q.choices[2].count == 5 and q.choices[2].kind == "choice")

local env = QuestEnv()
env.C_QuestLog.IsComplete = function() return true end
env.GetQuestLogRewardXP = function() return secret end
assert(addon.BuildQuestCard(env, 100).complete, "Completed quests say so")
assert(addon.BuildQuestCard(env, 100).xp == 0, "Secret XP is hidden")
env.C_QuestLog.GetInfo = function() return { isComplete = -1 } end
assert(addon.BuildQuestCard(env, 100).failed)

-- The older leaderboard form, where GetQuestObjectives is missing.
env = QuestEnv()
env.C_QuestLog.GetQuestObjectives = nil
env.GetNumQuestLeaderBoards = function(i) assert(i == 3) return 1 end
env.GetQuestLogLeaderBoard = function() return "Wolf Pelt: 2/5", "item", false end
q = addon.BuildQuestCard(env, 100)
assert(#q.objectives == 1 and q.objectives[1].text == "Wolf Pelt: 2/5")

-- A quest not in the log, and a client missing everything.
q = addon.BuildQuestCard(QuestEnv(), 999)
assert(q.title == "Quest 999" and not q.inLog and #q.objectives == 0 and #q.rewards == 0)
q = addon.BuildQuestCard({}, 7)
assert(q.title == "Quest 7" and q.xp == 0 and q.money == 0)
env = QuestEnv()
env.GetQuestLogRewardMoney = function() error("broken") end
assert(addon.BuildQuestCard(env, 100).money == 0, "A failing client call is treated as missing")

-- Reward lines for a quest log row's tooltip.
local fmt = {
    number = function(n) return "#" .. n end,
    money = function(c) return "$" .. c end,
    icon = function(t) return "<" .. t .. ">" end,
}
local tip = addon.RewardTooltipLines(addon.BuildQuestCard(QuestEnv(), 100), fmt)
local tipTexts = {}
for i, line in ipairs(tip) do tipTexts[i] = line.kind .. ":" .. line.text end
assert(table.concat(tipTexts, "|") == "header:Rewards|plain:#1250 XP    $350|item:<tex-belt> Hide Belt"
    .. "|choose:Choose one:|item:<tex-sword> Sword|item:<tex-potion> Potion x5", table.concat(tipTexts, "|"))
assert(tip[3].quality == 2, "Item lines keep their quality color")
assert(#addon.RewardTooltipLines(addon.BuildQuestCard(QuestEnv(), 999), fmt) == 0, "No rewards, no lines")
q = addon.BuildQuestCard({}, 7); q.money = 90
tip = addon.RewardTooltipLines(q, fmt)
assert(#tip == 2 and tip[2].text == "$90", "Money alone still shows")

assert(addon.QuestIDFromLogRow({}, { questID = 100 }) == 100)
assert(addon.QuestIDFromLogRow({ issecretvalue = function(v) return v == secret end }, { questID = secret }) == nil,
    "A secret quest ID is skipped")
assert(addon.QuestIDFromLogRow({}, { questID = 0 }) == nil)
assert(addon.QuestIDFromLogRow({}, nil) == nil)

-- OpenMap's own quest icons.
local function OpenMapPin(data)
    return { OnClick = function() end, GetParent = function() end, data = data }
end
assert(addon.QuestIDFromOpenMapPin({}, OpenMapPin({ id = 100, complete = false, map = 1429 })) == 100)
assert(addon.QuestIDFromOpenMapPin({}, OpenMapPin({ id = 100, complete = true, map = 1429 })) == 100)
assert(addon.QuestIDFromOpenMapPin({}, OpenMapPin({ id = 100, name = "Offer", line = "", map = 1429 })) == nil,
    "OpenMap's '!' icons for quests not taken are left alone")
assert(addon.QuestIDFromOpenMapPin({}, { data = { id = 100, complete = false, map = 1 } }) == nil, "Needs OpenMap's click")
assert(addon.QuestIDFromOpenMapPin({}, OpenMapPin({ id = 0, complete = false, map = 1 })) == nil)
assert(addon.QuestIDFromOpenMapPin({ issecretvalue = function(v) return v == secret end },
    OpenMapPin({ id = secret, complete = false, map = 1 })) == nil, "A secret quest ID is skipped")
assert(addon.QuestIDFromOpenMapPin({}, nil) == nil and addon.QuestIDFromOpenMapPin({}, {}) == nil)
assert(addon.IsClick(100, 100, 104, 97) == true)
assert(addon.IsClick(100, 100, 130, 100) == false, "A drag across the map is not a click")
assert(addon.IsClick(nil, 100, 100, 100) == false)

-- Opening a quest's details in the quest log beside the map.
local function Details(overrides)
    local s = { questID = 100, inLog = true, logShown = true, inCombat = false, gamepadUI = false,
        questMapID = 1429, viewedMapID = 1429 }
    for k, v in pairs(overrides or {}) do s[k] = v end
    return s
end
assert(addon.ShouldOpenDetails({}, Details()) == true)
assert(addon.ShouldOpenDetails({}, Details({ inCombat = true })) == false, "Never in combat (pins blocked)")
assert(addon.ShouldOpenDetails({}, Details({ gamepadUI = true })) == false, "Never with the gamepad UI")
assert(addon.ShouldOpenDetails({}, Details({ inLog = false })) == false, "Only quests in the log")
assert(addon.ShouldOpenDetails({}, Details({ logShown = false })) == false, "Only with the quest log showing")
assert(addon.ShouldOpenDetails({}, Details({ detailsQuestID = 100 })) == false, "Already showing it")
assert(addon.ShouldOpenDetails({}, Details({ detailsQuestID = 42 })) == true, "Another quest's details switch")
assert(addon.ShouldOpenDetails({}, Details({ questID = 0 })) == false)
assert(addon.ShouldOpenDetails({}, Details({ questMapID = 1453 })) == false, "Never moves the map off the one viewed")
assert(addon.ShouldOpenDetails({}, Details({ questMapID = 0 })) == true, "A quest with no map leaves the map be")
assert(addon.ShouldOpenDetails({}, Details({ questMapID = false })) == false, "An unknown quest map is not risked")
assert(addon.ShouldOpenDetails({ issecretvalue = function(v) return v == secret end },
    Details({ questMapID = secret })) == false, "A secret quest map is unknown")
assert(addon.ShouldCloseDetails({}, 100, true, 100) == true)
assert(addon.ShouldCloseDetails({}, 100, false, 100) == false, "The player already went back")
assert(addon.ShouldCloseDetails({}, 100, true, 42) == false, "The player opened another quest's details")
assert(addon.ShouldCloseDetails({}, nil, true, 100) == false, "Details the addon didn't open stay")
assert(addon.InQuestLog(QuestEnv(), 100) == true and addon.InQuestLog(QuestEnv(), 999) == false)
assert(addon.InQuestLog({}, 100) == false)

-- Where the card goes.
local function Corner(...) return table.concat({ tostring((addon.CardCorner(...))), select(2, addon.CardCorner(...)) }, " ") end
local dragged = { point = "CENTER", x = 1, y = 2 }
assert(Corner(nil, nil, false) == "TOPLEFT 10 -10" and Corner("TOPLEFT", dragged, false) == "TOPLEFT 10 -10")
assert(Corner("TOPLEFT", nil, true) == "TOPLEFT 10 -40", "Below the gamepad UI's prompt")
assert(Corner("TOPRIGHT", nil, true) == "TOPRIGHT -42 -40" and Corner("BOTTOMRIGHT", nil, true) == "BOTTOMRIGHT -42 30")
assert(Corner("BOTTOMLEFT", nil, false) == "BOTTOMLEFT 10 30")
assert(addon.CardCorner("CUSTOM", dragged, true) == nil, "A dragged card goes where it was put")
assert(Corner("CUSTOM", nil, false) == "TOPLEFT 10 -10", "Custom without a spot yet")

-- How far down the map's side a snapped card goes.
assert(addon.SideOffset(nil, 500) == 0 and addon.SideOffset(-200, nil) == 0, "At the top until dropped somewhere")
assert(addon.SideOffset(-200, 500) == -200, "Where it was dropped")
assert(addon.SideOffset(30, 500) == 0, "Not above the map")
assert(addon.SideOffset(-490, 500) == -460 and addon.SideOffset(-200, 100) == -60, "Always beside some of the map")

-- Scrolling a list row into view: rows already in view stay put.
assert(addon.ScrollToShowRow(0, 300, 600, 100, 20) == nil, "A row in view stays put")
assert(addon.ScrollToShowRow(0, 300, 600, 400, 20) == 300, "A row below lands a third of the way down")
assert(addon.ScrollToShowRow(400, 300, 600, 100, 20) == 0, "A row above scrolls back, not past the top")
assert(addon.ScrollToShowRow(0, 300, 200, 480, 20) == 200, "Never past the end")
assert(addon.ScrollToShowRow(0, 300, 600, 290, 20) == 190, "A row cut off at the bottom counts as out of view")
assert(addon.ScrollToShowRow(0, 300, 0, 100, 20) == nil, "A list too short to scroll")
assert(addon.ScrollToShowRow(nil, 300, 600, 400, 20) == nil and addon.ScrollToShowRow(0, 300, 600, 0 / 0, 20) == nil)

-- Wiring and the card, with a stubbed client. Unknown frame methods are no-ops.
local frames = {}
local function Frame(kind, name)
    local f = { kind = kind, scripts = {}, hooks = {}, events = {}, shown = true, points = {} }
    function f:RegisterEvent(e) self.events[e] = true end
    function f:UnregisterEvent(e) self.events[e] = nil end
    function f:SetScript(n, fn) self.scripts[n] = fn end
    function f:HasScript(n) return n == "OnClick" or n == "OnMouseUp" end
    function f:HookScript(n, fn)
        local prev = self.hooks[n]
        self.hooks[n] = prev and function(...) prev(...) fn(...) end or fn
    end
    function f:IsShown() return self.shown end
    function f:IsVisible() return self.shown end
    local function Run(self, n)
        if self.scripts[n] then self.scripts[n](self) end
        if self.hooks[n] then self.hooks[n](self) end
    end
    function f:Show() self.shown = true Run(self, "OnShow") end
    function f:Hide() self.shown = false Run(self, "OnHide") end
    function f:SetText(t) self.text = t end
    function f:GetStringHeight() return 12 end
    function f:SetHeight(h) self.height = h end
    function f:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function f:ClearAllPoints() self.points = {} end
    function f:GetPoint() return "CENTER", nil, "CENTER", 15, -20 end
    function f:SetParent(p) self.parent = p end
    function f:CreateFontString() return Frame("FontString") end
    function f:CreateTexture() return Frame("Texture") end
    frames[#frames + 1] = f
    if name then _G[name] = f end
    return setmetatable(f, { __index = function() return function() end end })
end

local loader
CreateFrame = function(kind, name)
    local f = Frame(kind, name)
    if not loader then loader = f end
    return f
end
UIParent = Frame("Frame")
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
local function RunTimers()
    while #timers > 0 do local t = timers; timers = {}; for _, fn in ipairs(t) do fn() end end
end
local shift = false
IsShiftKeyDown = function() return shift end
IsControlKeyDown = function() return false end
IsAltKeyDown = function() return false end
SlashCmdList = {}
local printed
DEFAULT_CHAT_FRAME = { AddMessage = function(_, text) printed = text end }
for k, v in pairs(QuestEnv()) do _G[k] = v end
issecretvalue = nil

local pins = {}
WorldMapFrame = Frame("Frame")
WorldMapFrame.ScrollContainer = Frame("Frame")
function WorldMapFrame:EnumeratePinsByTemplate(template)
    local i = 0
    return function()
        repeat i = i + 1 until not pins[i] or pins[i].template == template
        return pins[i]
    end
end
function WorldMapFrame:AcquirePin(template, questID)
    local pin = Frame("Button")
    pin.template, pin.questID = template, questID
    pins[#pins + 1] = pin
    return pin
end
hooksecurefunc = function(t, name, post)
    if type(t) == "string" then t, name, post = _G, t, name end
    local orig = t[name]
    t[name] = function(...) local r = orig(...) post(...) return r end
end

local wired = {}
assert(loadfile("MapQuestViewer/Core.lua"))("MapQuestViewer", wired)
assert(loadfile("MapQuestViewer/Card.lua"))("MapQuestViewer", wired)
assert(loadfile("MapQuestViewer/Settings.lua"))("MapQuestViewer", wired)
assert(loadfile("MapQuestViewer/MapQuestViewer.lua"))("MapQuestViewer", wired)
assert(wired.RegisterSettings({}, function() end) == false, "A client without the Settings API is left alone")

-- Blizzard's settings: each writes its default when unset, like the client.
local checkboxes, addOnCategory = {}, nil
Settings = {
    VarType = { Boolean = "boolean", String = "string" },
    RegisterVerticalLayoutCategory = function(name) return { name = name } end,
    RegisterAddOnSetting = function(_, variable, key, db, varType, name, default)
        assert(type(variable) == "string" and type(db) == "table" and varType == type(default) and type(name) == "string")
        if db[key] == nil then db[key] = default end
        local setting = { key = key }
        function setting:SetValueChangedCallback(fn) self.changed = fn end
        function setting:SetValue(v) db[key] = v self.changed(self, v) end
        return setting
    end,
    CreateCheckbox = function(_, setting, tooltip)
        assert(type(tooltip) == "string")
        checkboxes[setting.key] = setting
    end,
    RegisterAddOnCategory = function(category) addOnCategory = category end,
}
loader.scripts.OnEvent(loader, "ADDON_LOADED", "SomethingElse")
assert(loader.events.ADDON_LOADED and MapQuestViewerDB == nil, "Ignores other addons")
loader.scripts.OnEvent(loader, "ADDON_LOADED", "MapQuestViewer")
assert(type(MapQuestViewerDB) == "table")
assert(addOnCategory.name == "Map Quest Viewer", "Listed under Options > AddOns")
assert(MapQuestViewerDB.highlightInLog == false and MapQuestViewerDB.openInLog == false, "Both options start off")

-- The quest log's tooltip code arrives after login: hooked when the map opens.
local tooltipLines = {}
local tipOwner, tipShows = nil, 0
GameTooltip = {
    GetOwner = function() return tipOwner end,
    AddLine = function(_, text, r, g, b) tooltipLines[#tooltipLines + 1] = { text = text, r = r, g = g, b = b } end,
    Show = function() tipShows = tipShows + 1 end,
}
QuestMapLogTitleButton_OnEnter = function(row) tipOwner = row; tooltipLines = {}; tipShows = 1 end
WorldMapFrame.hooks.OnShow(WorldMapFrame)
WorldMapFrame.hooks.OnShow(WorldMapFrame)
local row = { questID = 100 }
QuestMapLogTitleButton_OnEnter(row)
local tipText = {}
for i, l in ipairs(tooltipLines) do tipText[i] = l.text end
tipText = table.concat(tipText, "\n")
for _, want in ipairs({ "Rewards", "1250 XP", "3s 50c", "Hide Belt", "Choose one:", "Potion x5" }) do
    assert(tipText:find(want, 1, true), "Quest log tooltip shows " .. want .. "\n" .. tipText)
end
assert(select(2, tipText:gsub("Rewards", "")) == 1, "Hooked once even when the map opens twice")
assert(tipShows == 2, "Tooltip is re-shown to fit the added lines")
QuestMapLogTitleButton_OnEnter({ questID = 999 })
assert(#tooltipLines == 0 and tipShows == 1, "Quests without rewards are left alone")
local otherOwner = Frame("Frame")
local hookedEnter = QuestMapLogTitleButton_OnEnter
GameTooltip.GetOwner = function() return otherOwner end
hookedEnter(row)
assert(#tooltipLines == 0, "A tooltip owned by something else is left alone")
GameTooltip.GetOwner = function() return tipOwner end
MapQuestViewerDB.enabled = false
hookedEnter(row)
assert(#tooltipLines == 0, "Off with /mqv off")
MapQuestViewerDB.enabled = nil

local pin = WorldMapFrame:AcquirePin("QuestPinTemplate", 100)
local other = WorldMapFrame:AcquirePin("SomeOtherPinTemplate", 5)
assert(pin.hooks.OnClick, "New quest pins get hooked")
assert(not other.hooks.OnClick, "Other pins are left alone")

pin.hooks.OnClick(pin, "LeftButton")
assert(MapQuestViewerCard == nil, "Waits for Blizzard's own click handling")
RunTimers()
local card = MapQuestViewerCard
assert(card and card.shown and card.questID == 100, "Click shows the quest card")
assert(card.points[1][2] == WorldMapFrame.ScrollContainer, "Card starts in the map's corner")
assert(card.events.QUEST_LOG_UPDATE, "Card follows quest progress while open")

local function CardTexts()
    local all = {}
    for _, fs in ipairs(card.lines) do if fs.shown then all[#all + 1] = fs.text end end
    for _, b in ipairs(card.items) do if b.shown then all[#all + 1] = b.text.text end end
    return table.concat(all, "\n")
end
local shown = CardTexts()
for _, want in ipairs({ "[12] The Boar Hunt", "- 4/8 Boar killed", "Kill 8 boars.", "Rewards",
    "1250 XP", "3s 50c", "Hide Belt", "Choose one:", "Sword", "Potion x5" }) do
    assert(shown:find(want, 1, true), "Card shows " .. want .. "\n" .. shown)
end
assert(card.items[1].itemID == 501, "Item rows carry the item for their tooltip")

local pin2 = WorldMapFrame:AcquirePin("QuestPinTemplate", 999)
pin2.hooks.OnClick(pin2, "LeftButton"); RunTimers()
assert(card.shown and card.questID == 999, "Clicking another quest switches the card")
shown = CardTexts()
assert(shown:find("Not in your quest log.", 1, true) and not shown:find("Rewards", 1, true),
    "Old lines are cleared when switching\n" .. shown)
for _, b in ipairs(card.items) do assert(not b.shown, "Old reward rows are hidden") end

pin2.hooks.OnClick(pin2, "LeftButton"); RunTimers()
assert(not card.shown and not card.events.QUEST_LOG_UPDATE, "Clicking the shown quest again closes it")

-- Closing the map clears the card; reopening starts with nothing picked.
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(card.shown and card.questID == 100)
WorldMapFrame.hooks.OnHide(WorldMapFrame)
assert(not card.shown and rawget(card, "questID") == nil, "Closing the map clears the card")
assert(not card.events.QUEST_LOG_UPDATE, "A cleared card stops following the quest log")
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(card.shown and card.questID == 100, "The same quest opens again after the map is reopened")
card:Hide()

shift = true; pin.hooks.OnClick(pin, "LeftButton"); RunTimers(); shift = false
assert(not card.shown, "Shift-click is left to Blizzard")
pin.hooks.OnClick(pin, "RightButton"); RunTimers()
assert(not card.shown, "Right-click is left to Blizzard")

card.scripts.OnDragStop(card)
assert(MapQuestViewerDB.position.x == 15 and MapQuestViewerDB.position.point == "CENTER", "Dragging saves the spot")
SlashCmdList.MAPQUESTVIEWER("reset")
assert(MapQuestViewerDB.position == nil and card.points[1][2] == WorldMapFrame.ScrollContainer)

pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(card.shown)
SlashCmdList.MAPQUESTVIEWER("off")
assert(MapQuestViewerDB.enabled == false and printed:find("off") and not card.shown, "Off hides the card")
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(not card.shown, "Disabled by /mqv off")
SlashCmdList.MAPQUESTVIEWER("")
assert(MapQuestViewerDB.enabled == false and printed:find("off. Commands"), "Bare /mqv only reports")
SlashCmdList.MAPQUESTVIEWER("on")
assert(MapQuestViewerDB.enabled == true)

-- Clicking OpenMap's quest icons, watched only while the map is open.
local mouse
for _, f in ipairs(frames) do if f.scripts.OnEvent and f ~= loader and f ~= card then mouse = f end end
assert(mouse, "A frame watches mouse clicks")
WorldMapFrame.hooks.OnHide(WorldMapFrame)
assert(not mouse.events.GLOBAL_MOUSE_UP, "No click watching while the map is closed")
WorldMapFrame.hooks.OnShow(WorldMapFrame)
assert(mouse.events.GLOBAL_MOUSE_DOWN and mouse.events.GLOBAL_MOUSE_UP, "Click watching while the map is open")
local focus, cursorX = nil, 200
GetMouseFoci = function() return { focus } end
GetCursorPosition = function() return cursorX, 300 end
local function Press(frame, button, dx)
    focus, cursorX = frame, 200
    mouse.scripts.OnEvent(mouse, "GLOBAL_MOUSE_DOWN", button or "LeftButton")
    cursorX = 200 + (dx or 0)
    mouse.scripts.OnEvent(mouse, "GLOBAL_MOUSE_UP", button or "LeftButton")
    RunTimers()
end
local omPin = OpenMapPin({ id = 100, complete = false, map = 1429 })
card:Hide()
Press(omPin)
assert(not card.shown, "Without OpenMap loaded, nothing is watched for")
OpenMapAPI = {}
Press(omPin)
assert(card.shown and card.questID == 100, "Clicking an OpenMap quest icon shows the card")
Press(omPin)
assert(not card.shown, "Clicking it again closes the card")
Press(omPin, "LeftButton", 40)
assert(not card.shown, "Dragging the map from an icon is not a click")
Press(omPin, "RightButton")
assert(not card.shown, "Right-clicks are OpenMap's")
Press(OpenMapPin({ id = 100, name = "Offer", map = 1429 }))
assert(not card.shown, "OpenMap's '!' icons are left alone")
focus = omPin
mouse.scripts.OnEvent(mouse, "GLOBAL_MOUSE_DOWN", "LeftButton")
focus = OpenMapPin({ id = 999, complete = false, map = 1429 })
mouse.scripts.OnEvent(mouse, "GLOBAL_MOUSE_UP", "LeftButton"); RunTimers()
assert(not card.shown, "Press and release must be on the same icon")
shift = true; Press(omPin); shift = false
assert(not card.shown, "Shift-click is left to OpenMap")
GetMouseFoci = nil
GetMouseFocus = function() return focus end
Press(omPin)
assert(card.shown and card.questID == 100, "Works on a client with only GetMouseFocus")
WorldMapFrame.hooks.OnHide(WorldMapFrame)
assert(not card.shown and not mouse.events.GLOBAL_MOUSE_UP)

-- The controller's A on the map (no mouse click): OpenMap's quest icon under
-- the controller cursor, which shows its tooltip, or Blizzard's hovered pin.
local tipUp = false
GameTooltip.IsShown = function() return tipUp end
local function PadPin(data)
    local p = Frame("Button")
    p.OnClick, p.data = function() end, data
    return p
end
local hovered
WorldMapFrame.GetHoveredPin = function() return hovered end
WorldMapFrame.hooks.OnShow(WorldMapFrame)
WorldMapFrame.hooks.OnShow(WorldMapFrame)
local function PressA() WorldMapFrame:NavigateToGamepadCursor(); RunTimers() end
local padPin = PadPin({ id = 100, complete = false, map = 1429 })
tipOwner, tipUp = padPin, true
PressA()
assert(card.shown and card.questID == 100, "A on an OpenMap quest icon shows the card")
PressA()
assert(not card.shown, "A on it again closes the card (hooked once when the map opens twice)")
tipUp = false
PressA()
assert(not card.shown, "A with no icon's tooltip up does nothing")
tipOwner, tipUp = PadPin({ id = 100, name = "Offer", map = 1429 }), true
PressA()
assert(not card.shown, "A on OpenMap's '!' icons is left alone")
padPin.shown, tipOwner = false, padPin
PressA()
assert(not card.shown, "A hidden icon's leftover tooltip is ignored")
padPin.shown, tipUp = true, false
hovered = pin
PressA()
assert(card.shown and card.questID == 100, "A on Blizzard's hovered quest pin shows the card")
card:Hide()
OpenMapAPI.Showing = function() return "pad" end
PressA()
assert(not card.shown, "Blizzard's pins under OpenMap's controller view are unseen: left alone")
tipOwner, tipUp = padPin, true
PressA()
assert(card.shown and card.questID == 100, "OpenMap's own icons still work in its controller view")
card:Hide()
tipUp = false
OpenMapAPI.Showing = function() error("old OpenMap") end
PressA()
assert(card.shown and card.questID == 100, "An OpenMap that can't say what's showing doesn't break A")
card:Hide()
OpenMapAPI.Showing = nil
hovered = other
PressA()
assert(not card.shown, "A on Blizzard's other pins does nothing")
hovered = pin
pin.hooks.OnClick(pin, "LeftButton"); PressA()
assert(card.shown and card.questID == 100, "A press that also clicks the pin opens the card once")
card:Hide()
WorldMapFrame.shown = false
PressA()
assert(not card.shown, "Nothing happens with the map closed")
WorldMapFrame.shown = true

-- The clicked quest's row in Blizzard's quest list beside the map: scrolled
-- into view and outlined while the card shows it.
local logRows = {}
local function LogRow(questID, top)
    local r = Frame("Button")
    r.questID, r.top = questID, top
    function r:GetTop() return self.top end
    function r:GetHeight() return 20 end
    function r:GetFrameLevel() return 5 end
    logRows[#logRows + 1] = r
    return r
end
local logUpdates = 0
QuestLogQuests_Update = function() logUpdates = logUpdates + 1 end
QuestScrollFrame = Frame("ScrollFrame")
QuestScrollFrame.offset = 0
QuestScrollFrame.Contents = { GetTop = function() return 1000 end }
QuestScrollFrame.titleFramePool = { EnumerateActive = function()
    local i = 0
    return function() i = i + 1 return logRows[i] end
end }
function QuestScrollFrame:GetVerticalScroll() return self.offset end
function QuestScrollFrame:SetVerticalScroll(v) self.offset = v end
function QuestScrollFrame:GetHeight() return 300 end
function QuestScrollFrame:GetVerticalScrollRange() return 600 end
local function Mark()
    for _, f in ipairs(frames) do
        if rawget(f, "parent") and f.parent.questID and f.shown then return f.parent end
    end
end
LogRow(42, 990)
local row100 = LogRow(100, 1000 - 450)
WorldMapFrame.hooks.OnShow(WorldMapFrame)
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(card.shown and QuestScrollFrame.offset == 0 and Mark() == nil, "By default a click only opens the card")
checkboxes.highlightInLog:SetValue(true)
assert(Mark() == row100, "Turning highlighting on shows it for the open card")
checkboxes.highlightInLog:SetValue(false)
assert(Mark() == nil, "Turning it off clears it")
card:Hide()
checkboxes.highlightInLog:SetValue(true)
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(card.shown and card.questID == 100)
assert(QuestScrollFrame.offset == 350, "The quest's row is scrolled into view: " .. QuestScrollFrame.offset)
assert(Mark() == row100, "The quest's row is outlined")
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(not card.shown and Mark() == nil, "Closing the card clears the outline")

-- The list redraws (rows reused): the outline follows the quest.
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
row100.questID, logRows[1].questID = 42, 100
QuestLogQuests_Update()
assert(logUpdates == 1, "Blizzard's list update still runs")
assert(Mark() == logRows[1], "The outline moves to the quest's new row")
QuestScrollFrame.offset = 0
card:Hide()
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(QuestScrollFrame.offset == 0, "A row already in view is not scrolled to")
card:Hide()

-- A quest not in the list (or under a collapsed header), or a hidden list.
pin2.hooks.OnClick(pin2, "LeftButton"); RunTimers()
assert(card.shown and card.questID == 999 and Mark() == nil, "No row, no outline; the card still shows")
card:Hide()
for _, r in ipairs(logRows) do r.shown = false end
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(card.shown and Mark() == nil and QuestScrollFrame.offset == 0, "A hidden list is left alone")
card:Hide()
for _, r in ipairs(logRows) do r.shown = true end
QuestScrollFrame.GetVerticalScrollRange = function() error("broken") end
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(card.shown and Mark() == logRows[1], "A scroll frame that fails still gets the outline")
card:Hide()
QuestScrollFrame.GetVerticalScrollRange = function() return 600 end

-- Out of combat, a click opens the quest's details page in the quest log.
local combat, detailsOpened, wentBack = false, {}, 0
InCombatLockdown = function() return combat end
local questMaps = { [100] = 1429 }
GetQuestUiMapID = function(id) return questMaps[id] or 0 end
WorldMapFrame.GetMapID = function() return 1429 end
QuestMapFrame = Frame("Frame")
QuestMapFrame.DetailsFrame = Frame("Frame")
QuestMapFrame.DetailsFrame.shown = false
QuestMapFrame_ReturnFromQuestDetails = function()
    wentBack = wentBack + 1
    QuestMapFrame.DetailsFrame.shown = false
    for _, r in ipairs(logRows) do r.shown = true end
end
QuestMapFrame_ShowQuestDetails = function(questID)
    detailsOpened[#detailsOpened + 1] = questID
    QuestMapFrame.DetailsFrame.questID, QuestMapFrame.DetailsFrame.shown = questID, true
    for _, r in ipairs(logRows) do r.shown = false end -- the details page replaces the list
end
QuestScrollFrame.offset = 0
row100.questID, logRows[1].questID = 100, 42
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(#detailsOpened == 0 and Mark() == row100, "Highlighting alone never opens the details")
card:Hide()
QuestScrollFrame.offset = 0
checkboxes.openInLog:SetValue(true)
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(card.shown and card.questID == 100, "The card still shows")
assert(#detailsOpened == 1 and detailsOpened[1] == 100, "The quest's details open")
assert(QuestScrollFrame.offset == 0 and Mark() == nil, "No scroll or outline behind the details page")
card:Hide()
assert(wentBack == 1 and not QuestMapFrame.DetailsFrame.shown, "Closing the card goes back to the list")

-- Details already up for the quest (the player's own) are not reopened, nor closed.
QuestMapFrame.DetailsFrame.questID, QuestMapFrame.DetailsFrame.shown = 100, true
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(#detailsOpened == 1, "Details already showing the quest are not opened again")
card:Hide()
assert(wentBack == 1, "Details the player opened stay open")
QuestMapFrame.DetailsFrame.shown = false
for _, r in ipairs(logRows) do r.shown = true end

-- Closing the map goes back too; a player who went back already is left be.
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(#detailsOpened == 2)
WorldMapFrame.hooks.OnHide(WorldMapFrame)
assert(wentBack == 2, "Closing the map goes back to the list")
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(#detailsOpened == 3)
QuestMapFrame_ReturnFromQuestDetails()
card:Hide()
assert(wentBack == 3, "Not sent back a second time")

-- Closing the card in combat goes back once combat ends.
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(#detailsOpened == 4)
combat = true
card:Hide()
assert(wentBack == 3 and QuestMapFrame.DetailsFrame.shown, "Not touched in combat")
local regenFrame
for _, f in ipairs(frames) do if f.events.PLAYER_REGEN_ENABLED then regenFrame = f end end
assert(regenFrame, "Waits for combat to end")
combat = false
regenFrame.scripts.OnEvent(regenFrame, "PLAYER_REGEN_ENABLED")
assert(wentBack == 4 and not regenFrame.events.PLAYER_REGEN_ENABLED, "Goes back after combat")

-- A quest whose details would move the map (a turn-in elsewhere) is scrolled to instead.
questMaps[100] = 1453
QuestScrollFrame.offset = 0
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(#detailsOpened == 4, "Details that would move the map are not opened")
assert(QuestScrollFrame.offset == 350 and Mark() == row100, "Its row is scrolled to and outlined instead")
card:Hide()
questMaps[100] = 1429
QuestScrollFrame.offset = 0
pin2.hooks.OnClick(pin2, "LeftButton"); RunTimers()
assert(#detailsOpened == 4 and card.questID == 999, "Quests not in the log don't open details")
card:Hide()

-- In combat, with the gamepad UI, or with the quest log closed: the list is scrolled instead.
combat = true
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(#detailsOpened == 4, "Never opened in combat")
assert(QuestScrollFrame.offset == 350 and Mark() == row100, "In combat the row is scrolled to and outlined")
card:Hide()
combat, QuestScrollFrame.offset = false, 0
InputUtil = { IsGamepadUIEnabled = function() return true end }
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(#detailsOpened == 4 and Mark() == row100, "Never opened with the gamepad UI")
card:Hide()
InputUtil = nil
QuestMapFrame.shown = false
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(#detailsOpened == 4, "Not opened into a closed quest log")
card:Hide()
QuestMapFrame.shown = true
QuestMapFrame_ShowQuestDetails = function() error("broken") end
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(card.shown and Mark() == row100, "A failing opener falls back to the outline")
card:Hide()

-- Opening without highlighting: no scroll or outline when it can't open.
checkboxes.highlightInLog:SetValue(false)
QuestScrollFrame.offset, combat = 0, true
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(card.shown and Mark() == nil and QuestScrollFrame.offset == 0, "No highlight unless it is turned on")
card:Hide()
combat = false
QuestMapFrame_ShowQuestDetails = function(questID) detailsOpened[#detailsOpened + 1] = questID end
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(#detailsOpened == 5, "Opening works with highlighting off")
card:Hide()

-- Blizzard's map draws only the quest whose details are open; for details the
-- addon opened, the other quests' icons are drawn too.
local details = setmetatable(QuestMapFrame.DetailsFrame, nil) -- a missing questID reads as nil here
details.questID, details.shown = nil, false
local icons, draws = {}, 0
local provider = { GetPinTemplate = function() return "QuestPinTemplate" end }
function provider:RefreshAllData()
    draws, icons = draws + 1, {}
    for _, id in ipairs({ 42, 100, 200 }) do
        if not details.questID or details.questID == id then icons[#icons + 1] = id end
    end
end
local otherDraws = 0
local otherProvider = { GetPinTemplate = function() return "SomeOtherPinTemplate" end,
    RefreshAllData = function() otherDraws = otherDraws + 1 end }
-- Some of Blizzard's providers need an argument to name their template (the
-- vignette one indexes it). Alone first, so the quest one can't be found before it.
local vignetteProvider = { GetPinTemplate = function(_, vignetteInfo) return vignetteInfo.template end,
    RefreshAllData = function() end }
WorldMapFrame.dataProviders = { [vignetteProvider] = true }
WorldMapFrame.hooks.OnShow(WorldMapFrame)
WorldMapFrame.dataProviders = { [vignetteProvider] = true, [provider] = true, [otherProvider] = true }
WorldMapFrame.hooks.OnShow(WorldMapFrame)
WorldMapFrame.hooks.OnShow(WorldMapFrame)
QuestMapFrame_ShowQuestDetails = function(questID)
    details.questID, details.shown = questID, true
    provider:RefreshAllData()
end
QuestMapFrame_ReturnFromQuestDetails = function()
    details.questID, details.shown = nil, false
    provider:RefreshAllData()
end
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(card.shown and details.shown and #icons == 3, "The other quest icons stay on the map")
assert(details.questID == 100, "The details page keeps its quest")
assert(draws == 2, "Drawn again once, though the map opened twice")
provider:RefreshAllData()
assert(#icons == 3 and details.questID == 100, "They stay when Blizzard redraws the map")
otherProvider:RefreshAllData()
assert(otherDraws == 1, "Other map icons are left alone")
combat = true
provider:RefreshAllData()
assert(#icons == 1 and details.questID == 100, "Not redrawn in combat")
combat = false

-- A quest whose details can't open: the last quest's details close.
pin2.hooks.OnClick(pin2, "LeftButton"); RunTimers()
assert(card.questID == 999 and not details.shown and #icons == 3, "The last quest's details don't stay up")
card:Hide()

-- An error while drawing still gives the page its quest back.
pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
local getIDs = ipairs
ipairs = function(...)
    if details.questID == nil then error("broken") end
    return getIDs(...)
end
provider:RefreshAllData()
ipairs = getIDs
assert(details.questID == 100, "A failed redraw doesn't lose the page's quest")
card:Hide()
assert(not details.shown)

-- Details the player opened keep Blizzard's behavior.
QuestMapFrame_ShowQuestDetails(42)
assert(#icons == 1 and icons[1] == 42, "The player's own details page is left alone")

print("map_quest_viewer tests passed")
