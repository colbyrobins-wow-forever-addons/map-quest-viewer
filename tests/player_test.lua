-- Plays the addon the way a person does, against tests/support/fake_client.lua:
-- opening the map, clicking icons and checkboxes, fighting, and so on. Each
-- story runs in every order the client might do things in: game events before
-- or after the addon's next-frame work, and a closing window's parts hidden
-- before or after the window itself.
local FakeClient = assert(loadfile("tests/support/fake_client.lua"))()

local HIGHLIGHT = "Highlight the quest in the quest log"
local OPEN = "Open the quest in the quest log"
local UNTRACK, TRACK_ZONE = "Untrack", "Track Zone"
local COLLAPSE, EXPAND = "Collapse", "Expand"
local HIDE_LIST, SHOW_LIST = "Hide List", "Show List"
local ZONE, CITY, CAVE = 1429, 1453, 1500

-- Ten quests in the log: 1 to 8 in the zone, 9 in the city, and 10 done here
-- but turned in over in the city, and not tracked. The quest list shows five
-- rows at a time.
local function Quests()
    local quests = {}
    for id = 1, 10 do
        quests[id] = { id = id, title = "Quest " .. string.char(64 + id), level = 10 + id,
            map = id == 9 and CITY or ZONE, objective = "Wolves slain", have = 1, need = 8, xp = 100 * id }
    end
    quests[2].item = "Wolfskin Cloak"
    quests[10].turnInMap, quests[10].complete, quests[10].have, quests[10].untracked = CITY, true, 8, true
    return quests
end
local ALL_ICONS = "1,2,3,4,5,6,7,8,10"

local order
local function NewClient(options)
    options = options or {}
    options.quests, options.map = Quests(), ZONE
    options.eventsFirst, options.childrenHideFirst = order.eventsFirst, order.childrenHideFirst
    return FakeClient.New(options)
end

local function Shows(game, text)
    local card = game:CardText()
    assert(card, "The quest window should be showing")
    assert(card:find(text, 1, true), "The quest window should say '" .. text .. "':\n" .. card)
end
local function NoCard(game) assert(game:CardText() == nil, "The quest window should be closed") end
local function Icons(game, want)
    local got = game:VisibleIcons()
    assert(got == want, "Icons on the map: expected " .. want .. ", got " .. got)
end
local function Details(game, want)
    local got = game:DetailsQuest()
    assert(got == want, "Details page: expected " .. tostring(want) .. ", got " .. tostring(got))
end
local function Highlighted(game, want)
    local got, inView = game:HighlightedQuest()
    assert(got == want, "Highlighted quest: expected " .. tostring(want) .. ", got " .. tostring(got))
    assert(not want or inView, "The highlighted quest should be scrolled into view")
end

local function Lit(game, icons)
    assert(game:CardLit() == (icons ~= nil), "The quest window should " .. (icons and "" or "not ") .. "be lit")
    local got = game:GlowingIcons()
    assert(got == (icons or ""), "Glowing icons: expected " .. (icons or "none") .. ", got " .. got)
end

local stories = {}
local function Story(name, play) stories[#stories + 1] = { name = name, play = play } end

Story("a new player clicks around the map", function()
    local game = NewClient()
    game:OpenMap()
    NoCard(game)
    game:ClickIcon(2)
    for _, text in ipairs({ "[12] Quest B", "1/8 Wolves slain", "About Quest B", "200 XP", "Wolfskin Cloak" }) do
        Shows(game, text)
    end
    Details(game, nil) Highlighted(game, nil) Icons(game, ALL_ICONS)
    game:ClickIcon(10)
    Shows(game, "Quest J") Shows(game, "Ready to turn in")
    assert(game.env.QuestScrollFrame.offset == 0, "The quest log stays as it is by default")
    assert(not game:CardText():find("Wolfskin Cloak", 1, true), "The last quest's reward is gone")
    game:ClickIcon(10)
    NoCard(game)
    game:ClickIcon(3)
    game:CloseCard()
    NoCard(game)
    game:ClickIcon(3)
    Shows(game, "Quest C")
    game:CloseMap()
    NoCard(game)
    game:OpenMap()
    Shows(game, "Quest C")
    game:AssertHealthy()
end)

-- Blizzard tracks a quest as its icon is clicked, redrawing the icons mid-click.
Story("one click opens a quest that isn't tracked", function()
    local game = NewClient()
    for _, id in ipairs({ 3, 7 }) do game:Quest(id).untracked = true end
    game:OpenMap()
    game:ClickIcon(2)
    Shows(game, "Quest B")
    game:CloseMap()
    game:OpenMap()
    game:ClickIcon(3)
    Shows(game, "Quest C")
    game:ClickIcon(7)
    Shows(game, "Quest G")
    assert(game:TrackedQuests() == "1,2,3,4,5,6,7,8,9", "Blizzard's part of the clicks still happens")
    game:ClickIcon(7)
    NoCard(game)
    game:AssertHealthy()
end)

local function Followed(game, want)
    assert(game.superTracked == want, "Followed: expected " .. tostring(want) .. ", got " .. tostring(game.superTracked))
end

Story("the window and the highlighted icon stay together", function()
    local game = NewClient()
    game:OpenMap()
    game:ClickIcon(3)
    for _ = 1, 2 do
        game:CloseMap()
        game:OpenMap()
        Shows(game, "Quest C") Followed(game, 3)
    end
    game:ClickIcon(3)
    NoCard(game) Followed(game, nil)
    game:CloseMap()
    game:OpenMap()
    NoCard(game)
    -- Closed with its X: it stays closed, and one click brings it back.
    game:ClickIcon(3)
    game:CloseCard()
    game:CloseMap()
    game:OpenMap()
    NoCard(game) Followed(game, 3)
    game:ClickIcon(3)
    Shows(game, "Quest C") Followed(game, 3)
    game:ClickIcon(3)
    NoCard(game) Followed(game, nil)
    game:AssertHealthy()
end)

Story("a window that has no reason to come back", function()
    local game = NewClient()
    game:OpenMap()
    game:ClickIcon(3)
    game:CloseMap()
    game.superTracked = 5 -- (accepting a quest can do that)
    game:OpenMap()
    NoCard(game)
    game:ClickIcon(4)
    game:CloseMap()
    game:Abandon(4)
    game:OpenMap()
    NoCard(game)
    game:ClickIcon(6)
    game:CloseMap()
    game:Type("/mqv off")
    game:OpenMap()
    NoCard(game)
    game:AssertHealthy()
end)

Story("letting go of the mouse off the icon is no click", function()
    local game = NewClient()
    game:OpenMap()
    game:ClickIcon(3, "LeftButton", true)
    NoCard(game)
    game:ClickIcon(3)
    Shows(game, "Quest C")
    game:AssertHealthy()
end)

Story("an untracked quest's icon in the quest log", function()
    local game = NewClient()
    game:Quest(4).untracked = true
    game:OpenMap()
    game:ClickIcon(2)
    game:ClickLogIcon(4)
    Shows(game, "Quest D")
    game:AssertHealthy()
end)

Story("right-clicks and Shift-clicks stay the game's", function()
    local game = NewClient()
    game:OpenMap()
    game:ClickIcon(1, "RightButton")
    NoCard(game)
    game.modifiers.shift = true
    game:ClickIcon(1)
    NoCard(game)
    game:AssertHealthy()
end)

Story("the window follows quest progress", function()
    local game = NewClient()
    game:OpenMap()
    game:ClickIcon(4)
    game:Progress(4)
    Shows(game, "2/8 Wolves slain")
    game:AssertHealthy()
end)

Story("turning on highlighting", function()
    local game = NewClient()
    assert(not game.settingsPage.boxes[HIGHLIGHT]:Get() and not game.settingsPage.boxes[OPEN]:Get(), "Both start off")
    game:ToggleSetting(HIGHLIGHT)
    game:OpenMap()
    game:ClickIcon(8)
    Shows(game, "Quest H") Highlighted(game, 8) Details(game, nil)
    game:Progress(8) -- the list redraws with its rows swapped around
    Highlighted(game, 8)
    game:ClickIcon(1)
    Highlighted(game, 1)
    game:CloseCard()
    Highlighted(game, nil)
    game:AssertHealthy()
    -- Kept after a /reload.
    game = NewClient({ saved = game.env.MapQuestViewerDB })
    game:OpenMap()
    game:ClickIcon(7)
    Highlighted(game, 7)
    game:ToggleSetting(HIGHLIGHT)
    Highlighted(game, nil)
    game:AssertHealthy()
end)

Story("a quest under a collapsed header", function()
    local game = NewClient()
    game:ToggleSetting(HIGHLIGHT)
    game.collapsed["Elwynn Forest"] = true
    game:OpenMap()
    game:ClickIcon(5)
    Shows(game, "Quest E") Highlighted(game, nil)
    game:AssertHealthy()
end)

Story("opening quests in the quest log, one after another", function()
    local game = NewClient()
    game:ToggleSetting(OPEN)
    game:OpenMap()
    for _, id in ipairs({ 1, 5, 8, 2 }) do
        game:ClickIcon(id)
        Shows(game, "Quest " .. string.char(64 + id))
        Details(game, id) Icons(game, ALL_ICONS)
    end
    game:Progress(2)
    Details(game, 2) Icons(game, ALL_ICONS)
    game:CloseCard()
    Details(game, nil) Icons(game, ALL_ICONS)
    game:ClickIcon(3)
    Details(game, 3)
    game:ClickIcon(3)
    NoCard(game) Details(game, nil)
    game:ClickIcon(4)
    game:CloseMap()
    game:OpenMap()
    Shows(game, "Quest D") Details(game, 4) Icons(game, ALL_ICONS)
    game:AssertHealthy()
end)

Story("opening the quest the player already follows", function()
    local game = NewClient()
    game:ToggleSetting(OPEN)
    game.superTracked = 6
    game:OpenMap()
    game:ClickIcon(6)
    Shows(game, "Quest F") Details(game, 6) Icons(game, ALL_ICONS)
    game:AssertHealthy()
end)

Story("a quest turned in on another map", function()
    local game = NewClient()
    game:ToggleSetting(OPEN)
    game:ToggleSetting(HIGHLIGHT)
    game:OpenMap()
    game:ClickIcon(1)
    Details(game, 1)
    game:ClickIcon(10)
    Shows(game, "Quest J")
    assert(game.map == ZONE, "The map doesn't jump to the turn-in")
    Details(game, nil) Highlighted(game, 10) Icons(game, ALL_ICONS)
    game:AssertHealthy()
end)

Story("the player uses the quest log themselves", function()
    local game = NewClient()
    game:ToggleSetting(OPEN)
    game:OpenMap()
    game:ClickLogRow(2)
    Details(game, 2) Icons(game, "2") -- the game's own behavior
    game:ClickBack()
    Icons(game, ALL_ICONS)
    game:ClickIcon(3)
    game:ClickBack()
    Details(game, nil) Shows(game, "Quest C")
    game:ClickLogRow(5)
    game:CloseCard()
    Details(game, 5) -- the player's own page stays
    game:AssertHealthy()
end)

Story("abandoning the open quest, and changing maps", function()
    local game = NewClient()
    game:ToggleSetting(OPEN)
    game:OpenMap()
    game:ClickIcon(3)
    game:Abandon(3)
    Details(game, nil) Icons(game, "1,2,4,5,6,7,8,10")
    game:ClickIcon(4)
    game:ViewMap(CITY)
    Details(game, nil) Icons(game, "9")
    game:ClickIcon(9)
    Details(game, 9)
    game:AssertHealthy()
end)

Story("getting into a fight", function()
    local game = NewClient()
    game:ToggleSetting(OPEN)
    game:ToggleSetting(HIGHLIGHT)
    game:OpenMap()
    game:EnterCombat()
    game:ClickIcon(7)
    Shows(game, "Quest G") Details(game, nil) Highlighted(game, 7)
    game:LeaveCombat()
    game:ClickIcon(1)
    Details(game, 1)
    game:EnterCombat()
    game:Progress(1)
    game:CloseCard()
    Details(game, 1) -- closed once the fight is over
    game:LeaveCombat()
    Details(game, nil) Icons(game, ALL_ICONS)
    game:AssertHealthy()
end)

Story("playing with OpenMap", function()
    local game = NewClient({ openMap = true })
    game:OpenMap()
    game:ClickOpenMapIcon(9)
    Shows(game, "Quest I")
    game:ClickOpenMapIcon(2, 60)
    Shows(game, "Quest I") -- dragging the map is not a click
    game:ToggleSetting(OPEN)
    game:ClickOpenMapIcon(2)
    Shows(game, "Quest B") Details(game, 2) Icons(game, ALL_ICONS)
    game:ClickOpenMapIcon(10) -- can't open here: the last quest's page goes
    Shows(game, "Quest J") Details(game, nil)
    game:AssertHealthy()
end)

Story("playing with a controller", function()
    local game = NewClient({ gamepad = true })
    game:ToggleSetting(OPEN)
    game:ToggleSetting(HIGHLIGHT)
    game:OpenMap()
    game:PressA(6)
    Shows(game, "Quest F") Details(game, nil) Highlighted(game, 6)
    game:PressA(6)
    NoCard(game)
    game:AssertHealthy()
end)

Story("hovering the quest list", function()
    local game = NewClient()
    game:OpenMap()
    local tip = game:HoverLogRow(2)
    assert(tip:find("200 XP", 1, true) and tip:find("Wolfskin Cloak", 1, true), "Rewards in the tooltip:\n" .. tip)
    game:AssertHealthy()
end)

Story("picking quests in the quest log", function()
    local game = NewClient()
    game:ToggleSetting(HIGHLIGHT)
    game:OpenMap()
    game:ClickLogIcon(2)
    NoCard(game) -- the log never opens the window
    game:ClickIcon(1)
    game:ClickLogIcon(3)
    Shows(game, "Quest C") Details(game, nil) Highlighted(game, 3)
    game:HoverCard()
    Lit(game, "3")
    game:LeaveCard()
    game:ClickLogIcon(3)
    Shows(game, "Quest C") -- the same quest again leaves it open
    game:ClickLogIcon(4, "RightButton")
    game:ClickLogRow(4, "RightButton")
    game.modifiers.shift = true
    game:ClickLogIcon(4)
    game:ClickLogRow(4)
    game.modifiers.shift = false
    Shows(game, "Quest C")
    game:Progress(3) -- the list redraws, reusing its buttons
    game:EnterCombat()
    game:ClickLogIcon(9)
    Shows(game, "Quest I")
    game:LeaveCombat()
    game:ClickLogRow(5)
    Shows(game, "Quest E") Details(game, 5)
    game:CloseCard()
    Details(game, 5) -- the player's page, so it stays
    game:ClickBack()
    game:ClickLogRow(6)
    NoCard(game) Details(game, 6)
    game:AssertHealthy()
end)

Story("picking quests in the log after the addon opened one there", function()
    local game = NewClient()
    game:ToggleSetting(OPEN)
    game:OpenMap()
    game:ClickIcon(1)
    Details(game, 1)
    game:ClickBack()
    game:ClickLogRow(2)
    Shows(game, "Quest B") Details(game, 2)
    game:CloseCard()
    Details(game, 2)
    game:ClickBack()
    game:ClickIcon(3)
    game:ClickBack()
    game:ClickLogIcon(4)
    Shows(game, "Quest D") Details(game, nil) Icons(game, ALL_ICONS)
    game:Type("/mqv off")
    game:ClickLogIcon(5)
    NoCard(game)
    game:AssertHealthy()
end)

Story("hovering the quest window", function()
    local game = NewClient()
    game:OpenMap()
    game:ClickIcon(4)
    Lit(game, nil)
    game:HoverCard()
    Lit(game, "4")
    game:Progress(4) -- the map redraws its icons, reusing the buttons
    Lit(game, "4")
    game:ClickIcon(2)
    Lit(game, "2")
    game:LeaveCard()
    Lit(game, nil)
    game:EnterCombat()
    game:HoverCard()
    Lit(game, "2")
    game:CloseCard()
    Lit(game, nil)
    game:ClickIcon(3)
    Lit(game, "3")
    game:ViewMap(CITY)
    Lit(game, "") -- its icon isn't on this map
    game:ViewMap(ZONE)
    game:CloseMap()
    game.mouseOver = nil
    game:OpenMap()
    Lit(game, nil)
    game:AssertHealthy()
end)

Story("hovering the quest window on OpenMap's map", function()
    local game = NewClient({ openMap = true })
    game:OpenMap()
    game:ViewMap(CITY) -- Blizzard's icons here are the city's; OpenMap's are every zone's
    game:ClickOpenMapIcon(6)
    game:HoverCard()
    Lit(game, "6")
    local pins = game.openMapPins
    pins[6].data, pins[7].data = pins[7].data, pins[6].data -- redrawn, with the buttons reused
    game:NextFrames()
    Lit(game, "6")
    game:LeaveCard()
    Lit(game, nil)
    game:AssertHealthy()
end)

Story("choosing where the window opens", function()
    local POSITION, CUSTOM = "Card position", "Custom (where you dragged it)"
    local game = NewClient()
    local function At(corner, x, y)
        local point, _, _, gotX, gotY = game.env.MapQuestViewerCard:GetPoint()
        assert(point == corner and gotX == x and gotY == y, "Expected " .. corner .. " " .. x .. " " .. y
            .. ", got " .. point .. " " .. gotX .. " " .. gotY)
    end
    assert(game:ChosenSetting(POSITION) == "Top left")
    game:ChooseSetting(POSITION, "Bottom right") -- before any window was opened
    game:OpenMap()
    game:ClickIcon(1)
    At("BOTTOMRIGHT", -42, 30)
    game:ChooseSetting(POSITION, "Top right") -- moves the open window
    At("TOPRIGHT", -42, -10)
    game:DragCardTo(200, -80)
    assert(game:ChosenSetting(POSITION) == CUSTOM, "Dragging chooses Custom")
    At("TOPLEFT", 200, -80)
    game:ChooseSetting(POSITION, "Bottom left")
    At("BOTTOMLEFT", 10, 30)
    game:ChooseSetting(POSITION, CUSTOM)
    At("TOPLEFT", 200, -80)
    game:Type("/mqv reset")
    assert(game:ChosenSetting(POSITION) == "Top left")
    At("TOPLEFT", 10, -10)
    game:CloseCard()
    game.gamepad = true
    game:PressA(1)
    At("TOPLEFT", 10, -40)
    game:AssertHealthy()
    -- A window dragged in an earlier version stays where it was.
    game = NewClient({ saved = { position = { point = "CENTER", relativePoint = "CENTER", x = 7, y = 8 } } })
    assert(game:ChosenSetting(POSITION) == CUSTOM)
    game:OpenMap()
    game:ClickIcon(1)
    At("CENTER", 7, 8)
    game:AssertHealthy()
end)

Story("snapping the window beside the map", function()
    local POSITION, SIDE = "Card position", "Beside the map (right side)"
    local game = NewClient()
    local env = game.env
    -- "beside": against the map's right edge, at x, y below its top. "log": over the map, left of the quest log.
    local function At(want, x, y)
        local point, relative, relativePoint, _, gotY = env.MapQuestViewerCard:GetPoint()
        if want == "beside" then
            assert(point == "TOPLEFT" and relative == env.WorldMapFrame and relativePoint == "TOPRIGHT", "Not beside the map")
            assert(env.MapQuestViewerCard:GetLeft() == x, "It is at " .. env.MapQuestViewerCard:GetLeft())
            assert(gotY == y, "It is " .. gotY .. " from the map's top")
        elseif want == "log" then
            assert(point == "TOPRIGHT" and relative == env.QuestMapFrame and relativePoint == "TOPLEFT", "Not by the log")
        else
            assert(point == "TOPRIGHT" and relative == env.WorldMapFrame.ScrollContainer, "Not in the map's corner")
        end
    end
    game:OpenMap()
    game:ShowQuestLog(false)
    game:ClickIcon(1)
    game:DragCardTo(740, -300) -- the map ends at 718
    assert(game:ChosenSetting(POSITION) == SIDE, "Snaps when dropped by the map's right edge")
    At("beside", 720, -182)
    game:ShowQuestLog(true)
    At("beside", 1053, -182) -- right of the quest log
    game:DragCardTo(1040, -200)
    At("beside", 1053, -82) -- snaps back
    game:ShowQuestLog(false)
    At("beside", 720, -82)
    game:CloseCard()
    game:ShowQuestLog(true)
    game:ClickIcon(2)
    At("beside", 1053, -82)
    -- No room beside the map.
    game.mapLeft = 200
    game:NextFrames()
    At("log")
    game:ShowQuestLog(false)
    At("beside", 904, -82)
    game.maximized = true
    game:NextFrames()
    At("map")
    game.maximized = false
    game:NextFrames()
    At("beside", 904, -82)
    game.mapLeft = 16
    game:AssertHealthy()
    -- Kept after a /reload.
    game = NewClient({ saved = env.MapQuestViewerDB })
    env = game.env
    game:OpenMap()
    game:ClickIcon(1)
    At("beside", 1053, -82)
    -- Dropped elsewhere, or by the edge but below the map, it stays there.
    game:DragCardTo(1060, -700)
    assert(game:ChosenSetting(POSITION) == "Custom (where you dragged it)")
    game:ChooseSetting(POSITION, SIDE)
    At("beside", 1053, -82)
    game:DragCardTo(300, -200)
    game:ShowQuestLog(false)
    local _, _, _, x = env.MapQuestViewerCard:GetPoint()
    assert(x == 300 and game:ChosenSetting(POSITION) == "Custom (where you dragged it)")
    -- Up and down the side; never above the map, nor all the way below it.
    game:DragCardTo(740, -500)
    At("beside", 720, -382)
    game:DragCardTo(740, -90)
    At("beside", 720, 0)
    game:DragCardTo(740, -640)
    At("beside", 720, -494)
    game:Type("/mqv reset")
    game:ChooseSetting(POSITION, SIDE)
    At("beside", 720, 0)
    game:AssertHealthy()
end)

Story("moving the window, and /mqv", function()
    local game = NewClient()
    game:OpenMap()
    game:ClickIcon(1)
    game:DragCardTo(321, -45)
    game:AssertHealthy()
    game = NewClient({ saved = game.env.MapQuestViewerDB })
    game:OpenMap()
    game:ClickIcon(1)
    local _, _, _, x, y = game.env.MapQuestViewerCard:GetPoint()
    assert(x == 321 and y == -45, "The window remembers its spot after a /reload")
    game:Type("/mqv reset")
    _, _, _, x = game.env.MapQuestViewerCard:GetPoint()
    assert(x == 10, "/mqv reset puts it back")
    game:Type("/mqv off")
    NoCard(game)
    game:ClickIcon(2)
    NoCard(game)
    game:Type("/mqv on")
    game:ClickIcon(2)
    Shows(game, "Quest B")
    game:AssertHealthy()
end)

Story("untracking every quest", function()
    local game = NewClient()
    local scroll = game.env.QuestScrollFrame
    local function Tracked(want, enabled)
        assert(game:TrackedQuests() == want, "Tracked: expected " .. want .. ", got " .. game:TrackedQuests())
        assert(not game:LogButton(UNTRACK).disabled == enabled, "Untrack All should be " .. (enabled and "on" or "grey"))
    end
    -- How far below the top of the quest log the list, search bar and settings button are.
    local function Layout(list, search, settings)
        local top = select(5, scroll:GetPoint(1))
        assert(top == list, "The list starts at " .. top)
        assert(top + select(5, scroll.SearchBox:GetPoint(1)) == search, "The search bar moved")
        assert(top + select(5, scroll.SettingsDropdown:GetPoint(1)) == settings, "The settings button moved")
    end
    game:OpenMap()
    Layout(-53, -22, -4)
    Tracked("1,2,3,4,5,6,7,8,9", true)
    game:ClickIcon(2)
    game:ClickLogButton(UNTRACK)
    Tracked("", false)
    Shows(game, "Quest B") Icons(game, ALL_ICONS)
    game:Track(4)
    Tracked("4", true)
    game:EnterCombat()
    game:ClickLogButton(UNTRACK)
    Tracked("4", false)
    game:LeaveCombat()
    Tracked("4", true)
    game.collapsed["Elwynn Forest"] = true
    game:CloseMap()
    game:OpenMap()
    Layout(-53, -22, -4) -- moved once, not on every opening
    game:ClickLogButton(UNTRACK)
    Tracked("", false)
    game:Type("/mqv off")
    assert(not game:LogButton(UNTRACK), "Off: no button")
    Layout(-29, -22, -4)
    game:Type("/mqv on")
    Layout(-53, -22, -4)
    Tracked("", false)
    -- The game keeps some new players from untracking quests.
    game.newPlayer = true
    game:Track(1)
    game:ClickLogButton(UNTRACK)
    Tracked("1", false)
    game:AssertHealthy()
    -- Turned off before a /reload: the quest log is left alone.
    game = NewClient({ saved = { enabled = false } })
    scroll = game.env.QuestScrollFrame
    game:OpenMap()
    assert(not game:LogButton(UNTRACK))
    Layout(-29, -22, -4)
    game:AssertHealthy()
end)

Story("tracking the quests of the zone the player is in", function()
    local game = NewClient()
    local function Tracked(want, enabled)
        assert(game:TrackedQuests() == want, "Tracked: expected " .. want .. ", got " .. game:TrackedQuests())
        assert(not game:LogButton(TRACK_ZONE).disabled == enabled,
            "Track Zone Quests should be " .. (enabled and "on" or "grey"))
    end
    game:OpenMap()
    game:ClickLogButton(UNTRACK)
    Tracked("", true)
    game:ViewMap(CITY) -- only looking at it: the player is still in the zone
    game:ClickLogButton(TRACK_ZONE)
    Tracked(ALL_ICONS, false)
    game:TravelTo(CITY)
    Tracked(ALL_ICONS, true)
    game:EnterCombat()
    Tracked(ALL_ICONS, false)
    game:ClickLogButton(TRACK_ZONE)
    game:TravelTo(CITY)
    Tracked(ALL_ICONS, false)
    game:LeaveCombat()
    game:ClickLogButton(TRACK_ZONE) -- adds to those already tracked
    Tracked("1,2,3,4,5,6,7,8,9,10", false)
    -- In a cave: its own quests and those of the zone around it.
    game:ClickLogButton(UNTRACK)
    game.caves[CAVE] = ZONE
    game:Quest(9).map = CAVE
    game:TravelTo(CAVE)
    game:ClickLogButton(TRACK_ZONE)
    Tracked("1,2,3,4,5,6,7,8,9,10", false)
    -- Quests the game gives no icon, the first in the log included, are found
    -- under the zone's header. One filed under another zone is found by its icon.
    game:ClickLogButton(UNTRACK)
    game:TravelTo(ZONE)
    game:Quest(9).map = CITY
    game:Quest(1).noIcon, game:Quest(5).noIcon = true, true
    game:Quest(3).header = "Westfall"
    game:ClickLogButton(TRACK_ZONE)
    Tracked(ALL_ICONS, false)
    game:Quest(1).noIcon, game:Quest(5).noIcon, game:Quest(3).header = nil, nil, nil
    -- Into a cave and out again with the map open.
    game:Quest(9).map = CAVE
    game:TravelTo(CAVE, "ZONE_CHANGED_INDOORS")
    Tracked(ALL_ICONS, true)
    game:TravelTo(ZONE, "ZONE_CHANGED")
    Tracked(ALL_ICONS, false)
    -- Tasks, hidden quests and bounties aren't tracked, icon or not.
    game:ClickLogButton(UNTRACK)
    game:Quest(4).isTask, game:Quest(6).isHidden, game:Quest(8).isBounty = true, true, true
    game:ClickLogButton(TRACK_ZONE)
    Tracked("1,2,3,5,7,10", false)
    game:Quest(4).isTask, game:Quest(6).isHidden, game:Quest(8).isBounty = nil, nil, nil
    -- Somewhere without a map.
    game:ClickLogButton(UNTRACK)
    game:TravelTo(nil)
    Tracked("", false)
    game:AssertHealthy()
    -- More quests than the game can track.
    game:TravelTo(ZONE)
    game.env.Constants.QuestWatchConsts.MAX_QUEST_WATCHES = 6
    game:Track(9)
    game:ClickLogButton(TRACK_ZONE)
    local _, count = game:TrackedQuests():gsub("%d+", "")
    assert(count == 6, "Tracks as many as fit")
    assert(game.chat[#game.chat]:find("4 in this zone left untracked", 1, true), game.chat[#game.chat])
    game:AssertHealthy()
end)

Story("collapsing and expanding the quest log", function()
    local ALL = "1,2,3,4,5,6,7,8,9,10"
    local game = NewClient()
    local function Listed(want, label)
        assert(game:ListedQuests() == want, "Listed: expected " .. want .. ", got " .. game:ListedQuests())
        assert(game:LogButton(label) and not game:LogButton(label == COLLAPSE and EXPAND or COLLAPSE),
            "The button should say " .. label)
    end
    game:ToggleSetting(HIGHLIGHT)
    game:OpenMap()
    Listed(ALL, COLLAPSE)
    game:ClickIcon(2)
    Highlighted(game, 2)
    game:ClickLogButton(COLLAPSE)
    Listed("", EXPAND)
    Shows(game, "Quest B") Highlighted(game, nil) Icons(game, ALL_ICONS)
    game:ClickLogButton(EXPAND)
    Listed(ALL, COLLAPSE)
    Highlighted(game, 2)
    -- With one zone collapsed by hand, the others collapse too.
    game.collapsed["Stormwind City"] = true
    game:Progress(1)
    Listed(ALL_ICONS, COLLAPSE)
    game:ClickLogButton(COLLAPSE)
    Listed("", EXPAND)
    -- In combat too. Tracking still sees quests in collapsed zones.
    game:EnterCombat()
    game:ClickLogButton(EXPAND)
    Listed(ALL, COLLAPSE)
    game:ClickLogButton(COLLAPSE)
    Listed("", EXPAND)
    game:LeaveCombat()
    game:ClickLogButton(UNTRACK)
    game:ClickLogButton(TRACK_ZONE)
    assert(game:TrackedQuests() == ALL_ICONS, game:TrackedQuests())
    Listed("", EXPAND)
    -- An empty quest log.
    for id = 1, 10 do game:Abandon(id) end
    assert(game:LogButton(COLLAPSE).disabled, "Nothing to collapse")
    game:AssertHealthy()
end)

Story("reading what the quest log buttons do", function()
    local game = NewClient()
    local function Tip(want)
        local got = game:Tooltip()
        assert(got and got:find(want, 1, true), "The tooltip should say '" .. want .. "', got " .. tostring(got))
    end
    game:OpenMap()
    for label, title in pairs({ [UNTRACK] = "Untrack All Quests", [TRACK_ZONE] = "Track Zone Quests",
        [COLLAPSE] = "Collapse All Zones", [HIDE_LIST] = "Hide On-Screen Quest List" }) do
        game:HoverLogButton(label)
        Tip(title .. "\n")
        game:LeaveLogButton(label)
        assert(not game:Tooltip(), "The tooltip goes with the mouse")
    end
    -- A button that changes changes its tooltip under the mouse, and only its own.
    game:HoverLogButton(HIDE_LIST)
    game:ClickLogButton(HIDE_LIST)
    Tip("Show On-Screen Quest List")
    game:ClickLogButton(COLLAPSE)
    Tip("Show On-Screen Quest List")
    game:HoverLogButton(EXPAND)
    game:ClickLogButton(EXPAND)
    Tip("Collapse All Zones")
    game:LeaveLogButton(COLLAPSE)
    game:ClickLogButton(COLLAPSE)
    assert(not game:Tooltip(), "No tooltip without the mouse")
    -- Grey ones say why.
    game:EnterCombat()
    game:HoverLogButton(UNTRACK)
    Tip("Not in combat")
    game:AssertHealthy()
end)

Story("hiding the All Objectives list", function()
    local game = NewClient()
    local tracker = game.env.ObjectiveTrackerFrame
    local function Sees(want, label, enabled)
        assert(game:SeesTracker() == want, "The list should be " .. (want and "showing" or "hidden"))
        local button = assert(game:LogButton(label), "The button should say " .. label)
        assert(not button.disabled == enabled, label .. " should be " .. (enabled and "on" or "grey"))
    end
    game:OpenMap()
    Sees(true, HIDE_LIST, true)
    game:ClickLogButton(HIDE_LIST)
    Sees(false, SHOW_LIST, true)
    assert(not tracker:IsShown(), "Hidden, not only faded: it takes no clicks")
    assert(game:TrackedQuests() == "1,2,3,4,5,6,7,8,9", "The quests stay tracked")
    game:Progress(1) -- the game shows the list again
    Sees(false, SHOW_LIST, true)
    assert(not tracker:IsShown())
    -- In combat a list with quest items is only faded, until the fight is over.
    game:EnterCombat()
    Sees(false, SHOW_LIST, false)
    game:Progress(1)
    tracker:SetAlpha(1) -- the game does, as cutscenes end
    Sees(false, SHOW_LIST, false)
    game:ClickLogButton(SHOW_LIST)
    Sees(false, SHOW_LIST, false)
    game:LeaveCombat()
    Sees(false, SHOW_LIST, true)
    assert(not tracker:IsShown(), "Hidden once the fight is over")
    -- Without quest items it can be hidden there and then.
    game.trackerItems = false
    game:EnterCombat()
    game:Progress(1)
    assert(not tracker:IsShown())
    game:LeaveCombat()
    game.trackerItems = true
    game:AssertHealthy()
    -- Kept after a /reload.
    game = NewClient({ saved = game.env.MapQuestViewerDB })
    assert(not game:SeesTracker(), "Hidden from the start")
    game:OpenMap()
    game:ClickLogButton(SHOW_LIST)
    Sees(true, HIDE_LIST, true)
    game:Progress(1)
    Sees(true, HIDE_LIST, true)
    -- With nothing tracked the game hides the list itself: it doesn't come back empty.
    game:ClickLogButton(HIDE_LIST)
    game:ClickLogButton(UNTRACK)
    game:ClickLogButton(SHOW_LIST)
    Sees(false, HIDE_LIST, true)
    game:Track(3)
    Sees(true, HIDE_LIST, true)
    -- Off takes the button away, so the list comes back; after the fight, if in one.
    game:ClickLogButton(HIDE_LIST)
    game:Type("/mqv off")
    assert(game:SeesTracker(), "Off: the list is back")
    game:Type("/mqv on")
    Sees(false, SHOW_LIST, true)
    game:EnterCombat()
    game:Type("/mqv off")
    assert(not game:SeesTracker())
    game:LeaveCombat()
    assert(game:SeesTracker(), "Back after the fight")
    game:AssertHealthy()
end)

Story("hiding the quest log buttons with /mqv buttons", function()
    local game = NewClient()
    local function Buttons(want)
        local top = select(5, game.env.QuestScrollFrame:GetPoint(1))
        for _, label in ipairs({ UNTRACK, TRACK_ZONE, COLLAPSE }) do
            assert((game:LogButton(label) ~= nil) == want, label .. " should be " .. (want and "showing" or "hidden"))
        end
        assert(top == (want and -53 or -29), "The quest list starts at " .. top)
    end
    local function Says(text, back)
        local line = game.chat[#game.chat - (back or 0)]
        assert(line:find(text, 1, true), line)
    end
    game:Type("/mqv buttons") -- before the map was ever opened
    Says("/mqv buttons brings them back")
    game:OpenMap()
    Buttons(false)
    game:ClickIcon(2)
    Shows(game, "Quest B") -- the rest of the addon stays on
    game:Type("/mqv BUTTONS")
    Buttons(true)
    -- The on-screen list stays hidden, and the player is told so.
    game:ClickLogButton(HIDE_LIST)
    game:Type("/mqv buttons")
    Buttons(false)
    Says("quest log buttons hidden", 1) Says("quest list stays hidden")
    game:Progress(1)
    assert(not game:SeesTracker())
    game:AssertHealthy()
    -- Kept after a /reload, and through /mqv off and on.
    game = NewClient({ saved = game.env.MapQuestViewerDB })
    game:OpenMap()
    Buttons(false)
    assert(not game:SeesTracker())
    game:Type("/mqv off")
    game:Type("/mqv on")
    Buttons(false)
    game:Type("/mqv off")
    game:Type("/mqv buttons")
    Buttons(false)
    Says("once the addon is on")
    game:Type("/mqv on")
    Buttons(true)
    game:ClickLogButton(SHOW_LIST)
    assert(game:SeesTracker())
    game:AssertHealthy()
end)

-- A restless player: random actions, with what must always hold checked after
-- each. A failure names the seed and the last steps, to replay it.
local function Restless(seed)
    local state = seed -- (its own generator, so a seed plays the same on every system)
    local function Random(n)
        state = (state * 16807) % 2147483647
        return state % n + 1
    end
    local game = NewClient()
    local map, steps = game.env.WorldMapFrame, {}
    local function Do(name, argument)
        steps[#steps + 1] = name .. (argument and " " .. tostring(argument) or "")
        game[name](game, argument)
    end
    local function ClickSomeIcon()
        local ids = {}
        for id in game:VisibleIcons():gmatch("%d+") do ids[#ids + 1] = tonumber(id) end
        if #ids == 0 then return end
        local before = game.map
        Do("ClickIcon", ids[Random(#ids)])
        assert(game.map == before, "A click moved the map")
    end
    local others = {
        function()
            if not map:IsShown() or game:DetailsQuest() then return end
            local open, id = game:CardText(), Random(10)
            Do("ClickLogIcon", id)
            if open then Shows(game, "Quest " .. string.char(64 + id)) else NoCard(game) end
        end,
        function() if game:CardText() then Do("CloseCard") end end,
        function() Do(map:IsShown() and "CloseMap" or "OpenMap") end,
        function() Do(game.combat and "LeaveCombat" or "EnterCombat") end,
        function() Do("ToggleSetting", Random(2) == 1 and OPEN or HIGHLIGHT) end,
        function() Do("Progress", Random(10)) end,
        function() Do("ViewMap", Random(3) == 1 and CITY or ZONE) end,
        function() if game:DetailsQuest() then Do("ClickBack") end end,
        function()
            if not game:LogButton(UNTRACK) then return end
            Do("Track", Random(10))
            Do("ClickLogButton", UNTRACK)
            assert((game:TrackedQuests() == "") == not game.combat, "Untracks all, but not in combat")
            Do("ClickLogButton", COLLAPSE)
            assert(game:ListedQuests() == "", "Collapses every zone")
            Do("ClickLogButton", EXPAND)
            assert(game:ListedQuests() == "1,2,3,4,5,6,7,8,9,10", "Expands every zone")
            Do("TravelTo", Random(2) == 1 and CITY or ZONE)
            Do("ClickLogButton", TRACK_ZONE)
            if not game.combat then
                assert(game:TrackedQuests() == (game.at == CITY and "9" or ALL_ICONS), "Tracks the zone's quests")
            end
        end,
        function()
            local label = game:LogButton(HIDE_LIST) and HIDE_LIST or SHOW_LIST
            if game:LogButton(label) then Do("ClickLogButton", label) end
        end,
        function() if game:CardText() then Do(game.mouseOver and "LeaveCard" or "HoverCard") end end,
    }
    local function Step()
        local pick = Random(2 * #others)
        if others[pick] then others[pick]() else ClickSomeIcon() end
        game:AssertHealthy()
        assert(game:SeesTracker() == (not game.env.MapQuestViewerDB.hideTracker and game:TrackedQuests() ~= ""),
            "The All Objectives list is wrongly showing or hidden")
        if not map:IsShown() then return end
        if not game:CardText() then Highlighted(game, nil) end
        if game:CardText() and game.mouseOver then
            local questID = game.env.MapQuestViewerCard.questID
            local onMap = ("," .. game:VisibleIcons() .. ","):find("," .. questID .. ",", 1, true)
            Lit(game, onMap and tostring(questID) or "")
        else
            Lit(game, nil)
        end
        if game.combat then return end
        if not game:CardText() then Details(game, nil) end
        -- After a fight, icons come back with the map's next redraw.
        if steps[#steps] == "LeaveCombat" then game:Progress(1) end
        Icons(game, game.map == CITY and "9" or ALL_ICONS)
    end
    for _ = 1, 400 do
        local ok, problem = pcall(Step)
        if not ok then
            error("seed " .. seed .. ": " .. tostring(problem) .. "\nLast steps: "
                .. table.concat(steps, ", ", math.max(1, #steps - 12)), 0)
        end
    end
end
Story("a restless player", function()
    for seed = 1, 25 do Restless(seed) end
end)

local failed = 0
local orders = {}
for _, eventsFirst in ipairs({ true, false }) do
    for _, childrenHideFirst in ipairs({ true, false }) do
        orders[#orders + 1] = { eventsFirst = eventsFirst, childrenHideFirst = childrenHideFirst }
    end
end
for _, each in ipairs(orders) do
    order = each
    for _, story in ipairs(stories) do
        local ok, problem = pcall(story.play)
        if not ok then
            failed = failed + 1
            print("FAILED: " .. story.name .. " (events " .. (order.eventsFirst and "first" or "last")
                .. ", window parts hidden " .. (order.childrenHideFirst and "first" or "last") .. "): " .. tostring(problem))
        end
    end
end
assert(failed == 0, failed .. " player stories failed")
print("player tests passed: " .. #stories .. " stories, in " .. #orders .. " event orders")
