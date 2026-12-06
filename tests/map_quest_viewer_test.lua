-- Core decisions.
local addon = {}
assert(loadfile("MapQuestViewer/Core.lua"))("MapQuestViewer", addon)

assert(addon.QuestIDFromPin({ GetQuestID = function() return 123 end }) == 123)
assert(addon.QuestIDFromPin({ questID = 77 }) == 77, "Pins without a getter use the field")
assert(addon.QuestIDFromPin({ GetQuestID = function() error("x") end, questID = 5 }) == 5)
assert(addon.QuestIDFromPin({ questID = 0 }) == nil)
assert(addon.QuestIDFromPin({ questID = 1.5 }) == nil)
assert(addon.QuestIDFromPin(nil) == nil)

local function State(overrides)
    local s = { enabled = true, button = "LeftButton", questID = 10, modified = false,
        inCombat = false, logShown = true, shownQuestID = nil }
    for k, v in pairs(overrides or {}) do s[k] = v end
    return s
end
assert(addon.ShouldOpenDetails(State()) == true)
local noButton = State(); noButton.button = nil
assert(addon.ShouldOpenDetails(noButton) == true, "OnMouseUp hooks may lack a button")
assert(addon.ShouldOpenDetails(State({ enabled = false })) == false)
assert(addon.ShouldOpenDetails(State({ button = "RightButton" })) == false)
assert(addon.ShouldOpenDetails(State({ modified = true })) == false, "Shift-click stays Blizzard's")
assert(addon.ShouldOpenDetails(State({ inCombat = true })) == false)
assert(addon.ShouldOpenDetails(State({ logShown = false })) == false)
assert(addon.ShouldOpenDetails(State({ shownQuestID = 10 })) == false, "Already open")
assert(addon.ShouldOpenDetails(State({ shownQuestID = 11 })) == true, "Switches quests")
assert(addon.ShouldOpenDetails(State({ questID = 0 })) == false)

local show, openTo = function() end, function() end
assert(addon.DetailsOpener({ QuestMapFrame_ShowQuestDetails = show, QuestMapFrame_OpenToQuestDetails = openTo }) == show)
assert(addon.DetailsOpener({ QuestMapFrame_OpenToQuestDetails = openTo }) == openTo)
assert(addon.DetailsOpener({}) == nil)

assert(addon.ShownDetailsQuestID({ QuestMapFrame_GetDetailQuestID = function() return 42 end }) == 42)
assert(addon.ShownDetailsQuestID({ QuestMapFrame_GetDetailQuestID = function() return 0 end }) == nil)
local details = { questID = 9, IsShown = function(self) return self.shown end, shown = true }
assert(addon.ShownDetailsQuestID({ QuestMapFrame = { DetailsFrame = details } }) == 9)
details.shown = false
assert(addon.ShownDetailsQuestID({ QuestMapFrame = { DetailsFrame = details } }) == nil)
assert(addon.ShownDetailsQuestID({}) == nil)

assert(addon.ParseToggle("on", false) == true)
assert(addon.ParseToggle(" OFF ", true) == false)
assert(addon.ParseToggle("", true) == false)
assert(addon.ParseToggle("toggle", false) == true)
assert(addon.ParseToggle("what", true) == nil)

-- Wiring, with a stubbed client.
local function Frame()
    local f = { scripts = {}, hooks = {}, events = {}, shown = true }
    function f:RegisterEvent(e) self.events[e] = true end
    function f:UnregisterEvent(e) self.events[e] = nil end
    function f:SetScript(name, fn) self.scripts[name] = fn end
    function f:HasScript(name) return name == "OnClick" or name == "OnMouseUp" end
    function f:HookScript(name, fn) self.hooks[name] = fn end
    function f:IsShown() return self.shown end
    function f:IsVisible() return self.shown end
    return f
end

local loader
CreateFrame = function() loader = Frame() return loader end
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
local function RunTimers() local t = timers; timers = {}; for _, fn in ipairs(t) do fn() end end
local shift, combat = false, false
IsShiftKeyDown = function() return shift end
IsControlKeyDown = function() return false end
IsAltKeyDown = function() return false end
InCombatLockdown = function() return combat end
SlashCmdList = {}
local printed
DEFAULT_CHAT_FRAME = { AddMessage = function(_, text) printed = text end }

local pins = {}
WorldMapFrame = Frame()
function WorldMapFrame:EnumeratePinsByTemplate(template)
    local i = 0
    return function()
        repeat i = i + 1 until not pins[i] or pins[i].template == template
        return pins[i]
    end
end
function WorldMapFrame:AcquirePin(template, questID)
    local pin = Frame()
    pin.template, pin.questID = template, questID
    pins[#pins + 1] = pin
    return pin
end
hooksecurefunc = function(t, name, post)
    local orig = t[name]
    t[name] = function(...) local r = orig(...) post(...) return r end
end
QuestMapFrame = Frame()
QuestMapFrame.DetailsFrame = Frame()
QuestMapFrame.DetailsFrame.shown = false
local opened = {}
QuestMapFrame_ShowQuestDetails = function(id)
    opened[#opened + 1] = id
    QuestMapFrame.DetailsFrame.questID, QuestMapFrame.DetailsFrame.shown = id, true
end

local wired = {}
assert(loadfile("MapQuestViewer/Core.lua"))("MapQuestViewer", wired)
assert(loadfile("MapQuestViewer/MapQuestViewer.lua"))("MapQuestViewer", wired)
loader.scripts.OnEvent(loader, "ADDON_LOADED", "SomethingElse")
assert(loader.events.ADDON_LOADED and MapQuestViewerDB == nil, "Ignores other addons")
loader.scripts.OnEvent(loader, "ADDON_LOADED", "MapQuestViewer")
assert(type(MapQuestViewerDB) == "table")

local pin = WorldMapFrame:AcquirePin("QuestPinTemplate", 100)
local other = WorldMapFrame:AcquirePin("SomeOtherPinTemplate", 5)
assert(pin.hooks.OnClick, "New quest pins get hooked")
assert(not other.hooks.OnClick, "Other pins are left alone")

pin.hooks.OnClick(pin, "LeftButton")
assert(#opened == 0, "Waits for Blizzard's own click handling")
RunTimers()
assert(opened[1] == 100, "Click opens the quest's details")

pin.hooks.OnClick(pin, "LeftButton"); RunTimers()
assert(#opened == 1, "Already showing that quest")

local pin2 = WorldMapFrame:AcquirePin("QuestPinTemplate", 200)
shift = true; pin2.hooks.OnClick(pin2, "LeftButton"); RunTimers(); shift = false
assert(#opened == 1, "Shift-click is left to Blizzard")
combat = true; pin2.hooks.OnClick(pin2, "LeftButton"); RunTimers(); combat = false
assert(#opened == 1, "Nothing in combat")
QuestMapFrame.shown = false; pin2.hooks.OnClick(pin2, "LeftButton"); RunTimers(); QuestMapFrame.shown = true
assert(#opened == 1, "Nothing with the quest panel hidden")

SlashCmdList.MAPQUESTVIEWER("off")
assert(MapQuestViewerDB.enabled == false and printed:find("off"))
pin2.hooks.OnClick(pin2, "LeftButton"); RunTimers()
assert(#opened == 1, "Disabled by /mqv off")
SlashCmdList.MAPQUESTVIEWER("")
assert(MapQuestViewerDB.enabled == true)
pin2.hooks.OnClick(pin2, "LeftButton"); RunTimers()
assert(opened[2] == 200, "Switches to the clicked quest")

print("map_quest_viewer tests passed")
