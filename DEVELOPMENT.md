# Development and release workflow

Map Quest Viewer shows a quest card (objectives, rewards) when a quest icon on
the world map is clicked. Features and fixes are tested in game before a
release version is assigned. The TOC stays at the last released version
during development.

## Development cycle

1. Make focused changes and add regression coverage in `tests/`.
2. Run `scripts/check.ps1` from the repository root with Docker Desktop running.
   It runs `scripts/check.sh` on Ubuntu 24.04 like CI: luacheck, the Lua 5.1
   tests, and the TOC file check. Also run `git diff --check`.
   `tests/player_test.lua` plays the addon like a person would, against the
   fake client in `tests/support/`; add a story there for new behavior.
3. For in-game testing (only when requested), link
   `C:/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/MapQuestViewer`
   to this repository's `MapQuestViewer/` folder, following
   `../WOW-ADDON-PRACTICES.md`. Restart the client after TOC or file changes.
4. Record the base commit, `git status --short`, and results in a dated entry.

## Release gate

Follow the release gate in `../WOW-ADDON-PRACTICES.md`. Assign a version, tag,
or publish only after in-game acceptance and an explicit request.

Earlier entries are in `docs/development-history.md`.

## 2026-12-17: 0.3.0 release preparation

- User said "everything looks good" and asked to deploy a new release.
  Recorded as acceptance of the build and release and publication
  authorization. Individual in-game checks, including blocked actions in
  combat with `openInLog` on, were not separately reported.
- Minor release 0.3.0 (new features): TOC version and notes,
  `MapQuestViewer/CHANGELOG.md`, both READMEs, `release/changelog-0.3.0.md`,
  `release/curseforge-description.md`, and `release/UPLOAD-GUIDE.md` updated.
- Runtime Lua files are those of `8bc745f`.
- Local: `scripts/check.ps1` passed on the prepared files.
- Publication: pending.

## 2026-12-17: Player tests, and two fixes they found

- User asked for tests that mimic a real player. `tests/player_test.lua` runs
  16 stories (clicking icons, the settings checkboxes, fights, OpenMap, a
  controller, `/reload`, and 25 runs of 400 random actions) against a fake
  client modeled on the `forever` branch of Gethe/wow-ui-source. It loads the
  addon from its TOC, and runs in four orders of game events.
- Fixed, in orders the client may or may not use: closing the map could leave
  the details page and highlight behind, and clicking the quest already being
  followed could have Blizzard close the details just opened. A click now
  waits two frames instead of one.
- Checked by breaking the addon 17 ways in throwaway copies: every one fails
  the player tests.
- Limits: the fake client doesn't model taint carried by values the addon
  wrote, so blocked actions in combat still need the game.
- Local: `scripts/check.sh` passed in an Ubuntu 24.04 container (luacheck, Lua
  tests, TOC check); `git diff --check` clean.
- In-game: pending, with the checks in the entries below. No version change
  (TOC stays 0.2.1).

## 2026-12-17: Other quest icons stay on the map

- User reported that clicking a quest icon hides the others. Cause, read from
  the `forever` branch of Gethe/wow-ui-source: while a details page is open,
  `QuestDataProviderMixin:ShouldShowQuest` draws only `DetailsFrame.questID`.
  It comes from `openInLog`, which was on in the user's saved variables.
- A post-hook on the quest data provider's `RefreshAllData` draws the icons
  again with that field empty, then restores it. Only for a page the addon
  opened, and not in combat. Details the player opens keep Blizzard's look.
- If the next clicked quest's details can't open, the last quest's page now
  closes instead of staying up.
- Known risk: the icons are now drawn from addon code on each refresh while
  the page is open, so more of the map's pin state is tainted than before.
  Watch for blocked actions in combat afterwards, even with the page closed.
- Local: `scripts/check.ps1` passed (luacheck, Lua tests, TOC check), with
  new regression tests; `git diff --check` clean.
- In-game: pending. With `openInLog` on, check on Blizzard's map and OpenMap
  that the other icons stay, that clicking one switches the details, and that
  opening the map in a later fight gives no blocked-action errors.
- No version change (TOC stays 0.2.1).

## 2026-12-17: Settings page for the quest log options

- User asked for a click to only open the card by default, with settings to
  highlight the quest in the quest log and to open it there. New
  `Settings.lua` adds a page under Options > AddOns with Blizzard's own
  checkboxes: `highlightInLog` and `openInLog`, independent, both off by
  default. With both on, a quest whose details can't open is highlighted.
- Local: `scripts/check.ps1` passed (luacheck, Lua tests, TOC check), with
  new regression tests; `git diff --check` clean.
- In-game: pending. Restart the client first (new file in the TOC). Check the
  page and both checkboxes, that the choices survive a `/reload`, that a click
  only opens the card with both off, and each option alone and together. The
  in-game checks in the two entries below apply with the options on.
- No version change (TOC stays 0.2.1).

## 2026-12-15: Review fixes for opening details

- A code review flagged two problems in the change below, and the user asked
  to fix both:
  - The addon now goes back to the quest list
    (`QuestMapFrame_ReturnFromQuestDetails`) when the card or the map closes,
    if the details page it opened is still up. Closed in combat, it goes back
    once combat ends (`PLAYER_REGEN_ENABLED`). Details the player opened, or
    already left, are not touched. This shortens the time an addon-opened
    page is up; it does not remove the taint of the calls themselves.
  - Details open only when Blizzard won't move the map: `GetQuestUiMapID` is
    0 or the map being viewed (`WorldMapFrame:GetMapID()`). Otherwise, for
    example a completed quest turned in elsewhere, the list is scrolled and
    outlined instead.
- Local: `scripts/check.ps1` passed (luacheck, Lua tests, TOC check), with
  new regression tests; `git diff --check` clean.
- In-game: pending, in addition to the checks below. Check that closing the
  card or the map returns the log to the list, that a completed quest turned
  in elsewhere doesn't move the map, and, with OpenMap, that details still
  open (its stitched view may report a different map than the one shown).
- No version change (TOC stays 0.2.1).

## 2026-12-15: Clicking a map quest opens its details (out of combat)

- User chose to try opening the details page despite the taint risk. Out of
  combat, a click that opens the card also calls
  `QuestMapFrame_ShowQuestDetails` for a quest in the log, when the quest log
  panel is showing and isn't already on that quest. Never in combat, never
  with the gamepad UI (`InputUtil.IsGamepadUIEnabled`; Questie reports a
  crash). Otherwise, and if the call fails, the scroll and outline below
  apply.
- Known risk: the details page stays open after the card closes. Per
  Polestar, quest pins drawn in combat while an addon-opened page is open get
  blocked, and Blizzard may move the map to the quest's map (for a completed
  quest, possibly the turn-in zone).
- Local: `scripts/check.ps1` passed (luacheck, Lua tests, TOC check), with
  new regression tests; `git diff --check` clean.
- In-game: pending. Check that a click opens the quest's details, with
  Blizzard's map and with OpenMap; then enter combat with a details page
  still open and watch for "Interface action failed because of an AddOn" or
  quest pins that stop responding; check that combat clicks scroll and
  outline instead.
- No version change (TOC stays 0.2.1).

## 2026-12-15: Clicking a map quest shows it in the quest list

- User asked that clicking a quest on the map takes the quest log to that
  quest. When a click opens the card, the quest's row in Blizzard's quest
  list beside the map (`QuestScrollFrame.titleFramePool`) is scrolled into
  view (`SetVerticalScroll` on the list's own scroll frame) and outlined
  until the card closes or switches. The outline follows the quest when the
  list redraws (post-hook on `QuestLogQuests_Update`).
- Deliberately not done: opening the quest's details page. Questie and
  Polestar note that `QuestMapFrame_ShowQuestDetails` /
  `QuestMapFrame_OpenToQuestDetails` called from addon code taint the map on
  Forever, and quest pins then get blocked in combat. Collapsed zone headers
  are not expanded, and a closed panel is not opened.
- Local: `scripts/check.ps1` passed (luacheck, Lua tests, TOC check), with
  new regression tests; `git diff --check` clean. The test stub's Show/Hide
  now also run `HookScript` hooks, as the client does.
- In-game: pending. Check the scroll and outline on Blizzard's map and with
  OpenMap's quest log, with a long list (quest far down), that the outline
  clears on closing the card, and that no "blocked action" or taint warnings
  appear afterwards, in or out of combat.
- No version change (TOC stays 0.2.1).

## 2026-12-10: Carried forward (0.1.0 to 0.2.0)

- In-game: the card, ready state, item rewards, and the close-map fix are
  confirmed by the user; choice rewards, tooltips, dragging, and `/mqv` were
  not separately reported. The
  test link from the 0.1.0 work is still in place.
- CurseForge moderation of the first file: pending.
- The GitHub repository is private; its source and issue links on CurseForge
  work only once it is made public (the user's decision).
- Carried forward again after 0.2.0. Also not separately reported for 0.2.0:
  dragging the map from an OpenMap icon, OpenMap's controller view.
- Carried forward again after 0.2.1: the controller A press is untested in
  game; waiting on the reporting player to confirm it on OpenMap's
  controller view (and on Blizzard's map with the Gamepad UI).
