-- Decisions and quest data for Map Quest Viewer, kept apart from frames so they
-- can be tested without the client. Client functions come in through `env`
-- (the global table in game, a stub in tests).
local _, addon = ...

local function ValidQuestID(id)
    return type(id) == "number" and id > 0 and id == math.floor(id) and id or nil
end

-- Calls fn if it exists; returns its results, or nothing if it errors.
local function Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    return (function(ok, ...)
        if ok then return ... end
        return nil
    end)(pcall(fn, ...))
end

-- Forever can hand addons "secret" values that must not be read; treat them as missing.
local function Clean(env, value)
    if value ~= nil and type(env.issecretvalue) == "function" and env.issecretvalue(value) then return nil end
    return value
end

local function Text(env, value)
    value = Clean(env, value)
    return type(value) == "string" and value ~= "" and value or nil
end

local function Count(env, value)
    value = Clean(env, value)
    return type(value) == "number" and value > 0 and value or 0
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

-- The quest ID of one of OpenMap's own quest icons, which its stitched map
-- draws in place of Blizzard's pins: a button with an OnClick field and data
-- { id, complete, map }. Its "!" icons for quests you could pick up carry no
-- `complete` and are left alone, as Blizzard's are.
function addon.QuestIDFromOpenMapPin(env, pin)
    if type(pin) ~= "table" or type(pin.OnClick) ~= "function" then return nil end
    local data = pin.data
    if type(data) ~= "table" or type(data.complete) ~= "boolean" or type(data.map) ~= "number" then return nil end
    return ValidQuestID(Clean(env, data.id))
end

-- Whether a press and release this close together (cursor pixels) is a click,
-- not a drag of the map that happened to start and end on an icon.
local CLICK_SLOP = 8
function addon.IsClick(x1, y1, x2, y2)
    if type(x1) ~= "number" or type(y1) ~= "number" or type(x2) ~= "number" or type(y2) ~= "number" then
        return false
    end
    return math.abs(x2 - x1) <= CLICK_SLOP and math.abs(y2 - y1) <= CLICK_SLOP
end

-- A quest log row's quest ID, or nil if it is missing, invalid or secret.
function addon.QuestIDFromLogRow(env, row)
    return type(row) == "table" and ValidQuestID(Clean(env, row.questID)) or nil
end

-- Where the card goes on the map: the corner to anchor to, and how far in.
-- Nil for the spot it was dragged to. Clear of Blizzard's buttons down the
-- map's right side and, with the gamepad UI, of its prompt along the top.
function addon.CardCorner(position, saved, gamepadUI)
    if position == "CUSTOM" and type(saved) == "table" and saved.point then return nil end
    local top = gamepadUI and -40 or -10
    if position == "TOPRIGHT" then return position, -42, top end
    if position == "BOTTOMLEFT" then return position, 10, 30 end
    if position == "BOTTOMRIGHT" then return position, -42, 30 end
    return "TOPLEFT", 10, top
end

-- Whether the card fits between the map window's right edge and the screen's.
function addon.FitsBeside(mapRight, screenRight, cardWidth)
    if not (mapRight and screenRight and cardWidth) then return false end
    return mapRight + cardWidth <= screenRight
end

-- Whether a card dropped here snaps to the map window's right side: its left
-- edge near the window's right one, somewhere along its height. card and map
-- are { left, right, top, bottom }.
local SNAP = 40
function addon.SnapsBeside(card, map)
    if not (card.left and card.top and card.bottom and map.right and map.top and map.bottom) then return false end
    return math.abs(card.left - map.right) <= SNAP and card.top >= map.bottom and card.bottom <= map.top
end

-- How far above (+) or below (-) the map's top a card snapped beside it goes:
-- where it was dropped (saved; the top until then), but no higher than the map
-- and always next to some of it, should the map be smaller now.
function addon.SideOffset(saved, mapHeight)
    if type(saved) ~= "number" or type(mapHeight) ~= "number" then return 0 end
    return math.min(0, math.max(saved, SNAP - mapHeight))
end

-- The scroll offset that brings a list row into view, or nil when it is
-- already fully shown (or nothing can be worked out). offset: the current
-- scroll; view: the visible height; range: the most the list scrolls;
-- rowTop: the row's distance below the list's top; rowHeight: its height.
-- A row out of view lands a third of the way down, so its neighbors show too.
function addon.ScrollToShowRow(offset, view, range, rowTop, rowHeight)
    local values = { offset, view, range, rowTop, rowHeight }
    for i = 1, 5 do
        if type(values[i]) ~= "number" or values[i] ~= values[i] then return nil end
    end
    if rowTop >= offset and rowTop + rowHeight <= offset + view then return nil end
    local target = math.max(0, math.min(rowTop - view / 3, math.max(range, 0)))
    return target ~= offset and target or nil
end

-- Whether a quest is in the player's quest log.
function addon.InQuestLog(env, questID)
    local log = type(env.C_QuestLog) == "table" and env.C_QuestLog or {}
    return ValidQuestID(Clean(env, Call(log.GetLogIndexForQuestID, questID))) ~= nil
end

-- The quest the game is following (its icon is highlighted), or nil.
function addon.FollowedQuest(env)
    local api = type(env.C_SuperTrack) == "table" and env.C_SuperTrack or {}
    return ValidQuestID(Clean(env, Call(api.GetSuperTrackedQuestID)))
end

-- Whether the card open when the map closed comes back as it opens again: while
-- its quest's icon is still the highlighted one, and it is still in the log.
function addon.ShouldReopenCard(env, questID)
    return ValidQuestID(questID) ~= nil and addon.FollowedQuest(env) == questID and addon.InQuestLog(env, questID)
end

-- The quests being tracked (checked in the quest log), collapsed zones' included.
function addon.TrackedQuests(env)
    local log = type(env.C_QuestLog) == "table" and env.C_QuestLog or {}
    local quests = {}
    for i = 1, Count(env, Call(log.GetNumQuestWatches)) do
        quests[#quests + 1] = ValidQuestID(Clean(env, Call(log.GetQuestIDForQuestWatchIndex, i)))
    end
    return quests
end

-- Whether there is anything to untrack, and the game allows it: not in combat,
-- where the map redrawing its icons for it would be blocked, nor for new
-- players the game doesn't let untrack quests.
function addon.CanUntrackAll(env, inCombat)
    if inCombat or #addon.TrackedQuests(env) == 0 then return false end
    local util = type(env.QuestUtil) == "table" and env.QuestUtil or {}
    return Call(util.CanRemoveQuestWatch) ~= false
end

function addon.UntrackAll(env)
    -- (listed first: the watch list shifts as quests leave it)
    for _, questID in ipairs(addon.TrackedQuests(env)) do Call(env.C_QuestLog.RemoveQuestWatch, questID) end
end

-- The maps of where the player is: the zone, or a cave or building with a map
-- of its own and the zone around it. Also their names, as a set.
local MICRO_MAP = 5 -- Enum.UIMapType.Micro
local function PlayerMaps(env)
    local api = type(env.C_Map) == "table" and env.C_Map or {}
    local maps, names = {}, {}
    local zone = Text(env, Call(env.GetRealZoneText))
    if zone then names[zone] = true end
    local mapID = ValidQuestID(Clean(env, Call(api.GetBestMapForUnit, "player")))
    while mapID and #maps < 5 do
        maps[#maps + 1] = mapID
        local info = Call(api.GetMapInfo, mapID)
        info = type(info) == "table" and info or {}
        local name = Text(env, info.name)
        if name then names[name] = true end
        local micro = Clean(env, info.mapType) == MICRO_MAP
        mapID = micro and ValidQuestID(Clean(env, info.parentMapID)) or nil
    end
    return maps, names
end

-- The quests in the log for where the player is that aren't tracked yet: those
-- under that zone's header, and any other with an icon on its map. The game
-- gives some quests no icon, so the map alone would miss them. Hidden quests,
-- tasks and bounties are left out, as in the game's own automatic tracking.
function addon.UntrackedZoneQuests(env)
    local log = type(env.C_QuestLog) == "table" and env.C_QuestLog or {}
    local seen, quests = {}, {}
    for _, questID in ipairs(addon.TrackedQuests(env)) do seen[questID] = true end
    local function Add(questID)
        questID = ValidQuestID(Clean(env, questID))
        if not questID or seen[questID] then return end
        seen[questID] = true
        local index = ValidQuestID(Clean(env, Call(log.GetLogIndexForQuestID, questID)))
        local info = index and Call(log.GetInfo, index)
        if type(info) ~= "table" or Clean(env, info.isHidden) == true or Clean(env, info.isTask) == true
            or Clean(env, info.isBounty) == true then return end
        quests[#quests + 1] = questID
    end
    local maps, names = PlayerMaps(env)
    local here = false -- under a header for this zone
    for i = 1, Count(env, Call(log.GetNumQuestLogEntries)) do
        local info = Call(log.GetInfo, i)
        if type(info) == "table" then
            if Clean(env, info.isHeader) == true then
                here = names[Text(env, info.title) or ""] == true
            elseif here then
                Add(info.questID)
            end
        end
    end
    for _, mapID in ipairs(maps) do
        local onMap = Call(log.GetQuestsOnMap, mapID)
        for _, info in ipairs(type(onMap) == "table" and onMap or {}) do
            Add(info.questID)
        end
    end
    return quests
end

-- Not in combat, as with untracking.
function addon.CanTrackZone(env, inCombat)
    return not inCombat and #addon.UntrackedZoneQuests(env) > 0
end

-- Tracks them, up to the most the game allows. Returns how many didn't fit.
function addon.TrackZone(env)
    local limits = type(env.Constants) == "table" and env.Constants.QuestWatchConsts
    local room = (type(limits) == "table" and limits.MAX_QUEST_WATCHES or 25) - #addon.TrackedQuests(env)
    local left = 0
    for i, questID in ipairs(addon.UntrackedZoneQuests(env)) do
        if i <= room then Call(env.C_QuestLog.AddQuestWatch, questID) else left = left + 1 end
    end
    return left
end

-- The quest log's zone headers, as log indexes: those open and those
-- collapsed. Headers with no quest to show aren't in the list, so not here.
function addon.LogHeaders(env)
    local log = type(env.C_QuestLog) == "table" and env.C_QuestLog or {}
    local open, collapsed = {}, {}
    local header, headerCollapsed -- the last header, until a quest under it is found
    for i = 1, Count(env, Call(log.GetNumQuestLogEntries)) do
        local info = Call(log.GetInfo, i)
        if type(info) == "table" then
            if Clean(env, info.isHeader) == true then
                header, headerCollapsed = i, Clean(env, info.isCollapsed) == true
            elseif header and Clean(env, info.isHidden) ~= true and Clean(env, info.isTask) ~= true then
                local list = headerCollapsed and collapsed or open
                list[#list + 1] = header
                header = nil
            end
        end
    end
    return open, collapsed
end

-- Collapses every zone in the quest log or, with none open, expands them all.
function addon.ToggleLogHeaders(env)
    local open, collapsed = addon.LogHeaders(env)
    if #open > 0 then
        for _, index in ipairs(open) do Call(env.CollapseQuestHeader, index) end
    else
        for _, index in ipairs(collapsed) do Call(env.ExpandQuestHeader, index) end
    end
end

-- Whether a map click should open the quest's details page in the quest log
-- beside the map. state: questID, inLog, logShown (the quest log panel is
-- showing), detailsQuestID (whose details already show), inCombat, gamepadUI,
-- questMapID (GetQuestUiMapID: the map Blizzard moves to on opening them, 0
-- for none) and viewedMapID (the map showing). Never when opening them would
-- move the map off the one being looked at.
function addon.ShouldOpenDetails(env, state)
    if state.inCombat or state.gamepadUI or not state.inLog or not state.logShown then return false end
    local questMap, viewed = Clean(env, state.questMapID), Clean(env, state.viewedMapID)
    if type(questMap) ~= "number" or (questMap ~= 0 and questMap ~= viewed) then return false end
    local questID = ValidQuestID(state.questID)
    return questID ~= nil and Clean(env, state.detailsQuestID) ~= questID
end

-- Whether to go back from the details page the addon opened (opened: its
-- quest) when the card closes: only while that same page is still up, not
-- one the player opened or went back from themselves.
function addon.ShouldCloseDetails(env, opened, detailsShown, detailsQuestID)
    return ValidQuestID(opened) ~= nil and detailsShown == true and Clean(env, detailsQuestID) == opened
end

-- Whether a click on a map quest pin should show the quest card.
-- state: enabled, button, modified (Shift, Ctrl or Alt held), questID.
function addon.ShouldShowCard(state)
    if not state.enabled then return false end
    if state.button ~= nil and state.button ~= "LeftButton" then return false end
    -- Modified clicks are Blizzard's: Shift untracks, Ctrl/Alt and chat links.
    if state.modified then return false end
    return ValidQuestID(state.questID) ~= nil
end

local function Items(env, questID, countFn, infoFn, kind)
    local list = {}
    local n = Count(env, Call(countFn, questID))
    for i = 1, n do
        local name, texture, count, quality, _, itemID = Call(infoFn, i, questID)
        name = Text(env, name)
        if name then
            list[#list + 1] = {
                kind = kind,
                index = i,
                name = name,
                texture = Clean(env, texture),
                count = Count(env, count),
                quality = Clean(env, quality),
                itemID = ValidQuestID(Clean(env, itemID)),
            }
        end
    end
    return list
end

-- Everything the quest card shows, gathered from the client's quest log.
function addon.BuildQuestCard(env, questID)
    local log = type(env.C_QuestLog) == "table" and env.C_QuestLog or {}
    local card = { questID = questID, objectives = {} }

    local logIndex = ValidQuestID(Clean(env, Call(log.GetLogIndexForQuestID, questID)))
    card.inLog = logIndex ~= nil
    local info = logIndex and Call(log.GetInfo, logIndex)
    info = type(info) == "table" and info or {}

    card.title = Text(env, Call(log.GetTitleForQuestID, questID)) or Text(env, info.title)
        or ("Quest " .. questID)
    local level = Clean(env, info.level)
    card.level = type(level) == "number" and level > 0 and level or nil

    local isComplete = Clean(env, info.isComplete)
    card.complete = Clean(env, Call(log.IsComplete, questID)) == true or isComplete == true or isComplete == 1
    card.failed = isComplete == -1 or Clean(env, Call(log.IsFailed, questID)) == true

    local objectives = Call(log.GetQuestObjectives, questID)
    if type(objectives) == "table" then
        for _, o in ipairs(objectives) do
            local text = type(o) == "table" and Text(env, o.text)
            if text then
                card.objectives[#card.objectives + 1] = { text = text, finished = Clean(env, o.finished) == true }
            end
        end
    elseif logIndex then
        -- Older form: the log's leaderboard lines.
        for i = 1, Count(env, Call(env.GetNumQuestLeaderBoards, logIndex)) do
            local text, _, finished = Call(env.GetQuestLogLeaderBoard, i, logIndex)
            text = Text(env, text)
            if text then
                card.objectives[#card.objectives + 1] = { text = text, finished = Clean(env, finished) and true or false }
            end
        end
    end

    if logIndex then
        local _, summary = Call(env.GetQuestLogQuestText, logIndex)
        card.summary = Text(env, summary)
    end

    card.xp = Count(env, Call(env.GetQuestLogRewardXP, questID))
    card.money = Count(env, Call(env.GetQuestLogRewardMoney, questID))
    card.rewards = Items(env, questID, env.GetNumQuestLogRewards, env.GetQuestLogRewardInfo, "reward")
    card.choices = Items(env, questID, env.GetNumQuestLogChoices, env.GetQuestLogChoiceInfo, "choice")
    return card
end

-- The reward lines added to a quest log row's tooltip, from a BuildQuestCard
-- model: { text, kind } where kind is "header", "plain", "choose" or "item"
-- (items also carry quality). fmt supplies number, money and icon formatting.
-- Empty when the quest has no rewards.
function addon.RewardTooltipLines(model, fmt)
    local lines = {}
    local money = model.money > 0 and fmt.money(model.money)
    if not (model.xp > 0 or money or #model.rewards > 0 or #model.choices > 0) then return lines end
    lines[1] = { kind = "header", text = "Rewards" }
    local parts = {}
    if model.xp > 0 then parts[#parts + 1] = fmt.number(model.xp) .. " XP" end
    if money then parts[#parts + 1] = money end
    if #parts > 0 then lines[#lines + 1] = { kind = "plain", text = table.concat(parts, "    ") } end
    local function AddItem(item)
        local text = item.count > 1 and (item.name .. " x" .. item.count) or item.name
        local icon = item.texture and fmt.icon(item.texture)
        lines[#lines + 1] = { kind = "item", text = icon and (icon .. " " .. text) or text, quality = item.quality }
    end
    for _, item in ipairs(model.rewards) do AddItem(item) end
    if #model.choices > 0 then
        lines[#lines + 1] = { kind = "choose", text = "Choose one:" }
        for _, item in ipairs(model.choices) do AddItem(item) end
    end
    return lines
end

-- Copper as "1g 2s 3c", for a client without GetCoinTextureString.
function addon.FormatMoney(copper)
    copper = math.floor(tonumber(copper) or 0)
    if copper <= 0 then return nil end
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. "g" end
    if s > 0 then parts[#parts + 1] = s .. "s" end
    if c > 0 then parts[#parts + 1] = c .. "c" end
    return table.concat(parts, " ")
end

-- Slash command argument -> new enabled value, or nil (bare /mqv or anything else:
-- report status instead of changing it, so typing /mqv never turns it off).
function addon.ParseToggle(arg, current)
    arg = type(arg) == "string" and arg:lower():match("^%s*(.-)%s*$") or ""
    if arg == "on" then return true end
    if arg == "off" then return false end
    if arg == "toggle" then return not current end
    return nil
end
