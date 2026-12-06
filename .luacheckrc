-- Lint addon code; tests intentionally stub the client API.
std = "lua51"
max_line_length = false
ignore = { "212/self", "431" }
globals = { "MapQuestViewerDB", "SLASH_MAPQUESTVIEWER1", "SlashCmdList" }
read_globals = {
    "CreateFrame", "hooksecurefunc", "InCombatLockdown", "C_Timer",
    "IsShiftKeyDown", "IsControlKeyDown", "IsAltKeyDown", "DEFAULT_CHAT_FRAME",
    "WorldMapFrame", "QuestMapFrame",
}
