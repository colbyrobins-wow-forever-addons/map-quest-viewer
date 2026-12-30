-- Lint addon code; tests intentionally stub the client API.
std = "lua51"
max_line_length = false
ignore = { "212/self", "431" }
globals = { "MapQuestViewerDB", "SLASH_MAPQUESTVIEWER1", "SlashCmdList" }
read_globals = {
    "CreateFrame", "hooksecurefunc", "C_Timer", "C_SuperTrack", "UIParent", "GameTooltip",
    "IsShiftKeyDown", "IsControlKeyDown", "IsAltKeyDown", "InCombatLockdown", "DEFAULT_CHAT_FRAME", "GetCursorPosition",
    "WorldMapFrame", "BackdropTemplateMixin", "BreakUpLargeNumbers",
    "C_CurrencyInfo", "GetQuestDifficultyColor", "ITEM_QUALITY_COLORS",
}
