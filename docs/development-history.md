# Development history

Log entries from published releases, moved here unchanged from
`DEVELOPMENT.md` when each release is published. Newest first.

## 2026-12-29: 0.6.1 release preparation

- User said "that fixed it" on `2afea72`, then asked to merge to `main` and deploy.
  Recorded as acceptance of the build and release and publication authorization. What
  was not separately reported is in the entries below.
- Patch release 0.6.1 (fixes): TOC version, `MapQuestViewer/CHANGELOG.md`, both
  READMEs, `release/changelog-0.6.1.md` and `release/UPLOAD-GUIDE.md` updated.
- Branch fix/untracked-quest-icon-click fast-forwarded into `main`. The /mqv demo
  branch is not part of it.
- Runtime Lua files are those of `2afea72`.
- Local: `scripts/check.ps1` passed on the prepared files.
- Published 2026-12-29: `main` and tag `v0.6.1` pushed on request. Workflow
  run 52689671715 passed (check, release) and uploaded
  `MapQuestViewer-v0.6.1-forever.zip` to CurseForge project 1856733 as
  1.60.1, type Release. The GitHub Release ZIP holds only `MapQuestViewer/`,
  and its 7 files match the tag.

## 2026-12-29: The card comes back with the map

- User tested the entry below: not fixed. After closing and reopening the map, the
  quest's icon was still highlighted with no card, and clicking it removed the
  highlight and opened the card. The untracked-quest cause below is a separate one.
- Cause: closing the map cleared the card (2026-12-06, at the user's request) but
  left the game following the quest, so the two were out of step from then on.
- The user chose that the card comes back on reopening, replacing the 2026-12-06
  behavior. It does while the quest is still followed and in the log, whichever map
  is showing. A card closed with its X stays closed.
- A click on a highlighted icon that opens the card now follows the quest again
  (`C_SuperTrack.SetSuperTrackedQuestID`): Blizzard's own click had just stopped it.
- Local: `scripts/check.ps1` passed, with two new stories; two older stories that
  expected no card on reopening were changed.
- In-game: the user reported "that fixed it" for the card and highlight on reopening
  the map (build 2afea72). Not separately reported: clicking a highlighted icon after
  closing its card with the X, and blocked-action errors when opening the map in
  combat afterwards.
- Branch fix/untracked-quest-icon-click; no version change.

## 2026-12-29: Quest icons that needed two clicks

- User reported that after clicking a quest icon, closing the map and reopening it,
  an icon has to be clicked twice to show the card.
- Cause, read from the `forever` branch of Gethe/wow-ui-source (1.60.1.71619):
  Blizzard's map handles a pin's click in `OnMouseUp`. For a quest that isn't
  tracked it calls `AddQuestWatch`, whose `QUEST_WATCH_LIST_CHANGED` is
  synchronous, so every pin is released and set up again before `OnMouseUp` ends.
  The pressed pin was hidden, so the `OnClick` the addon hooked never came. By then
  the quest was tracked, so the second click worked. That the user's second icon
  was an untracked quest is inferred, not confirmed: closing the map is not itself
  part of the cause found.
- The addon now goes by the pin's `OnMouseDown` and `OnMouseUp`, with the quest it
  had when pressed. Quest log buttons had the same cause with another effect, the
  card switching to the wrong quest; their quest is now noted in `PreClick`.
- Not changed: a controller's A on an untracked quest's icon on Blizzard's map
  looks likely to have the same problem (the hovered pin is gone once
  `NavigateToGamepadCursor` returns).
- Local: `scripts/check.ps1` passed (luacheck, both Lua suites, TOC check). The fake
  client now tracks a quest as its icon is clicked, and hides pins mid-click. With
  that, two of the three new stories and three older ones failed before the fix.
- In-game: pending. `/reload`, untrack a quest, click its icon once: the card opens.
  Repeat after closing and reopening the map, on a tracked quest, and on an
  untracked quest's icon in the quest log with the card open.
- Base commit e16e150, on branch fix/untracked-quest-icon-click; no version change.

## 2026-12-29: 0.6.0 release preparation

- User said "deploy it" after reporting "everything works" on `90c57a0` and
  "looks good" on `627ef59`. Recorded as acceptance of the build and release and
  publication authorization. What was not separately reported is in the entries
  below.
- Minor release 0.6.0 (new features): TOC version and notes,
  `MapQuestViewer/CHANGELOG.md`, both READMEs, `release/changelog-0.6.0.md`,
  `release/curseforge-description.md`, and `release/UPLOAD-GUIDE.md` updated.
- Runtime Lua files are those of `627ef59`.
- Local: `scripts/check.ps1` passed on the prepared files.
- Published 2026-12-29: `main` and tag `v0.6.0` pushed on request. Workflow
  run 52581125387 passed (check, release) and uploaded
  `MapQuestViewer-v0.6.0-forever.zip` to CurseForge project 1856733 as
  1.60.1, type Release. The GitHub Release ZIP holds only `MapQuestViewer/`,
  and its 7 files match the tag apart from line endings.

## 2026-12-29: The snapped card stays at the height it is dropped

- User asked for the card to stick anywhere along the side of the map, not only at
  the top. Dropped by the map's right edge, it now keeps its height there (`sideY`),
  no higher than the map's top and always beside at least 40 of it. `/mqv reset`
  clears it. Without room beside the map it still opens at the top, over the map.
- Local checks passed (luacheck, both Lua suites, TOC, on Ubuntu 24.04).
- In game: the user reports it "looks good", on `627ef59`. They were asked to check
  dropping it at several heights, the quest log opening and closing, reopening the
  map, and a moved or resized map; none was separately reported. Not in that list:
  a scaled map.
- No version change (TOC stays 0.5.0); based on `0c07ebd`.

## 2026-12-29: In-game check of the hide list and quest log button changes

- In game: the user reports "everything works", on `90c57a0`. This covers the four
  entries below. They were asked to check the labels, the tooltips, hiding and
  showing the on-screen list through quest progress, a fight and a `/reload`, and
  `/mqv buttons`.
- Not separately reported: quest item buttons in combat, a zone change with the
  list hidden, Edit Mode, and the controller interface.
- No version change (TOC stays 0.5.0). Release preparation not requested yet.

## 2026-12-29: /mqv buttons

- User asked for a command to hide the quest log buttons. `/mqv buttons` hides
  them, or brings them back, for all characters (`hideButtons`), and gives the quest
  list its space back. The card stays on. Unlike `/mqv off`, an on-screen list
  hidden with **Hide List** stays hidden, and the chat message says so.
- For the next release: add it to `release/curseforge-description.md`.
- Local checks passed (luacheck, both Lua suites, TOC, on Ubuntu 24.04).
- In game: the user likes the one-line buttons on `6d954ca`; no checks were
  separately reported. Pending: this command, and the checks in the entries below.
- No version change (TOC stays 0.5.0); based on `6d954ca`.

## 2026-12-29: Quest log buttons on one line

- User asked to reduce the space the buttons take, and chose short labels on one
  line: **Untrack**, **Track Zone**, **Collapse** / **Expand** and **Hide List** /
  **Show List** (66, 82, 74 and 74 wide). The quest list is back to starting 24
  lower, as in 0.5.0. Tooltips, also on grey buttons, give the full names.
- For the next release: `release/curseforge-description.md` still has the old names.
- Local checks passed (luacheck, both Lua suites, TOC, on Ubuntu 24.04).
- In-game acceptance pending: the labels fitting their buttons, the tooltips, and
  the checks in the two entries below.
- No version change (TOC stays 0.5.0); based on `5557ef5`.

## 2026-12-29: Clearer text on the hide button

- User asked for the button to say more clearly what it hides. It now reads
  **Hide On-Screen Quest List** / **Show On-Screen Quest List** (was Hide / Show
  All Objectives). Only the text changed; the entry below still applies.
- Local checks passed (luacheck, both Lua suites, TOC, on Ubuntu 24.04).
- In-game acceptance pending. No version change; based on `316efd4`.

## 2026-12-29: Hide All Objectives button

- User asked for a button to hide the All Objectives list on the right of the
  screen. It is a toggle on a line of its own under the other quest log buttons,
  whose row is full, so the quest list starts another 24 lower. The choice is
  saved for all characters (`hideTracker`); `/mqv off` brings the list back.
- Blizzard shows the list again on every quest update, so it is hidden again each
  time: faded at once, hidden a frame later. In combat, with a quest item button
  in it, it can only be faded: one shown again mid-fight is unseen but may take
  clicks until the fight ends.
- Open risk: hiding and showing it from addon code runs Blizzard's layout for the
  right side of the screen, which could cause "blocked action" errors later.
  Questie, OpenXP and the user's HideQuestUI hide it the same way. The fake
  client can't show it.
- Local checks passed (luacheck, both Lua suites, TOC, on Ubuntu 24.04).
- In-game acceptance pending: the button's look, hiding and showing, staying
  hidden through quest progress, a fight, a zone change and a `/reload`, quest
  items in combat, script errors, Edit Mode, and the controller interface.
- No version change (TOC stays 0.5.0); based on `5de1491`.

## 2026-12-27: 0.5.0 release preparation

- User said "all tests pass" and asked to deploy. Recorded as acceptance of the
  build and release and publication authorization. What was and was not
  separately reported is in the entries below.
- Minor release 0.5.0 (new features): TOC version and notes,
  `MapQuestViewer/CHANGELOG.md`, both READMEs, `release/changelog-0.5.0.md`,
  `release/curseforge-description.md`, and `release/UPLOAD-GUIDE.md` updated.
- Runtime Lua files are those of `4eeefbf`.
- Local: `scripts/check.ps1` passed on the prepared files.
- Published 2026-12-27: `main` and tag `v0.5.0` pushed on request. Workflow
  run 52150664977 passed (check, release) and uploaded
  `MapQuestViewer-v0.5.0-forever.zip` to CurseForge project 1856733 as
  1.60.1, type Release. The GitHub Release ZIP holds only `MapQuestViewer/`,
  and its 7 files match the tag apart from line endings.

## 2026-12-27: Snap the quest card beside the map

- User asked to snap the card to the side of the map, staying to the right of
  the quest log when it opens. Dropping it within 40 of the map window's right
  edge, or a new **Card position** choice, hangs it from that edge; the quest log
  is inside the window, in Blizzard's map and OpenMap's.
- Without room for the card there it goes over the map, left of the quest log.
- Local checks passed (`scripts/check.ps1`: luacheck, both Lua suites, TOC).
- In game: the user reports all tests pass, on `4eeefbf`. They were asked to check
  snapping by dragging, opening and closing the quest log, moving and resizing
  the map with OpenMap, and full screen. Not in that list: choosing it in the
  settings, and a scaled map window.
- No version change (TOC stays 0.4.0); based on `1868679`.

## 2026-12-26: Review fixes for Track Zone Quests

- It now leaves out hidden quests, tasks and bounties, which could have left
  the button clickable with nothing it could track, and it updates on entering
  or leaving a cave or building with the map open.
- Open risk from the review, for this button and Untrack All: the tracking event
  is synchronous, so Blizzard's objective tracker updates in the addon's call.
  OpenMap's source reports tainted "secret" aura errors and a tracker that stops
  updating from that, in or out of combat. The fake client can't show it.
- Local checks passed (`scripts/check.ps1`: luacheck, both Lua suites, TOC).
- In game, 2026-12-27: asked to click both buttons with script errors on, then
  fight and make quest progress, the user reports no errors. Not separately
  reported: Blizzard's tracker still updating, and the button on entering a cave
  with the map open.
- No version change (TOC stays 0.4.0); based on `aa6919a`.

## 2026-12-26: Collapse All button

- User asked for a button to collapse or expand every zone in the quest log. One
  button: it collapses while any zone is open, and otherwise expands them all.
- It works in combat: `QUEST_LOG_UPDATE`, unlike the tracking event, is not
  synchronous, so the game redraws in its own code.
- The other two buttons are narrower to fit three in the row (302 of 304 wide).
- Local checks passed (`scripts/check.ps1`: luacheck, both Lua suites, TOC).
- In-game acceptance pending: the three labels fitting their buttons, collapsing
  and expanding in and out of combat, and while searching the quest log.
- No version change (TOC stays 0.4.0); based on `1e4309f`.

## 2026-12-26: Track Zone Quests missed a quest

- Reported in game: the first quest under the current zone in the quest log was
  not tracked. Likely cause, not confirmed in game: `GetQuestsOnMap` leaves out
  quests without a map icon. Quests under the zone's header in the log are now
  tracked as well as those with an icon there.
- Local checks passed (`scripts/check.ps1`: luacheck, both Lua suites, TOC).
- In game: the user confirms the fix worked on `2c8da58`. The other checks in the
  two entries below were not separately reported.
- No version change (TOC stays 0.4.0); based on `5fb03f8`.

## 2026-12-26: Track Zone Quests button

- User asked for a button to track the quests in the current location. Taken as
  the zone the player is in (`C_Map.GetBestMapForUnit`), not the map viewed;
  in a cave with its own map, the zone around it too. It only adds quests.
- The quests come from `C_QuestLog.GetQuestsOnMap`, so one the game gives no
  map icon there is not picked up. Grey in combat, as Untrack All is.
- Local checks passed (`scripts/check.ps1`: luacheck, both Lua suites, TOC).
- In-game acceptance pending: both buttons fitting the row, which quests it
  picks in a zone, a city and a cave, and Questie's tracker following it.
- No version change (TOC stays 0.4.0); based on `46b5ea4`.

## 2026-12-26: Untrack All button

- User asked for a button under the quest log's search bar that unchecks all
  tracked quests. It has no confirmation and no setting; `/mqv off` removes it.
- The gap there is only 7 high, so the quest list starts 24 lower. Offsets come
  from Blizzard's source (`forever` branch, 1.60.1.71619), not from the game.
- Grey in combat: `QUEST_WATCH_LIST_CHANGED` is a synchronous event, so the map
  redraws its icons inside the addon's call, which could be blocked then.
- Local checks passed (`scripts/check.ps1`: luacheck, both Lua suites, TOC).
- In-game acceptance pending: the button's look and spacing (also with OpenMap
  and full screen), untracking with Questie's tracker on, blocked actions in a
  later fight, and reaching the button with a controller.
- No version change (TOC stays 0.4.0); based on `653c491`.

## 2026-12-20: 0.4.0 release preparation

- User said "works great" and asked to deploy a new release. Recorded as
  acceptance of the build and release and publication authorization. Individual
  checks, including any with a controller, were not separately reported.
- Minor release 0.4.0 (new features): TOC version and notes,
  `MapQuestViewer/CHANGELOG.md`, both READMEs, `release/changelog-0.4.0.md`,
  `release/curseforge-description.md`, and `release/UPLOAD-GUIDE.md` updated.
- Runtime Lua files are those of `bde39c1`.
- Local: `scripts/check.ps1` passed on the prepared files.
- Published 2026-12-20: `main` and tag `v0.4.0` pushed on request. Workflow
  run 50594536145 passed (check, release) and uploaded
  `MapQuestViewer-v0.4.0-forever.zip` to CurseForge project 1856733 as
  1.60.1, type Release. The GitHub Release ZIP holds only `MapQuestViewer/`,
  and its 7 files match the tag apart from line endings.

## 2026-12-20: Card position setting

- Controller players had no way to move the card. A **Card position** dropdown
  picks a corner of the map; dragging sets it to Custom, and spots saved by
  earlier versions become Custom. `/mqv reset` goes back to the top left.
- Offsets come from Blizzard's source, not from seeing them in game: 42 in from
  the right for its map buttons, and 40 down with the gamepad UI for its prompt.
- Local checks passed (`scripts/check.ps1`: luacheck, both Lua suites, TOC).
- In-game acceptance pending: each corner, dragging, and a saved spot. With a
  controller: using the dropdown, and the card against the prompt on Blizzard's
  map and in OpenMap's controller view.

## 2026-12-19: The open card follows the quest log

- The user found in testing that clicking another quest in the log left the old
  quest's card up. An open card now switches on a left click on a quest's name
  or icon there; a closed card stays closed, and the same quest leaves it open.
- With `openInLog`, a log icon click does not open that quest's details.
- Local checks passed (`scripts/check.ps1`: luacheck, both Lua suites, TOC).
- In game: the user reports it is working, without listing checks.

## 2026-12-19: Highlight on hovering the quest card

- Hovering the card lights it up and puts a glow on its quest's icons, on
  Blizzard's map and OpenMap's. No version change; based on `5cb5216`.
- The glow is the addon's own frame. `POIButtonHighlightManager` and
  `SetHighlightedQuestID` are not called: the first is read while Blizzard sets
  up its quest pins, so calling it from addon code could taint them.
- OpenMap has no API for its icons; they are found from the frame of the one
  that was clicked, so they glow only once one of them has been clicked.
- Local checks passed (`scripts/check.ps1`: luacheck, both Lua suites, TOC).
- In-game acceptance pending: the card's and the icon's look, hovering reward
  items and the X, leaving the card, switching quests, combat, OpenMap.

## 2026-12-18: 0.3.1 release preparation

- User reported the error is gone in game and asked to prepare 0.3.1. The
  other in-game checks (the card clearing with the map, the other quest icons
  staying with `openInLog` on) were not separately reported.
- Patch release 0.3.1 (fix only): TOC version, `MapQuestViewer/CHANGELOG.md`,
  both READMEs, `release/changelog-0.3.1.md`, and `release/UPLOAD-GUIDE.md`
  updated. The CurseForge description is unchanged.
- Runtime Lua files are those of `ca45180`.
- Local: `scripts/check.ps1` passed on the prepared files, including luacheck.
- Published 2026-12-18: `main` and tag `v0.3.1` pushed on request. Workflow
  run 50446964937 passed (check, release) and uploaded
  `MapQuestViewer-v0.3.1-forever.zip` to CurseForge project 1856733 as
  1.60.1, type Release. The GitHub Release ZIP holds only `MapQuestViewer/`,
  and its 7 files match the tag apart from line endings.

## 2026-12-18: Fix the vignette provider error at load

- Reported in game: finding the quest icons' data provider called
  `GetPinTemplate` on every map provider, and the vignette one errors without
  an argument. The error also stopped the rest of the load handler, so closing
  the map no longer cleared the card. Whether it happens depends on the order
  the providers are visited in, so it can differ between logins.
- Regression test added; it fails without the fix. The Lua tests pass locally
  through Lupa; luacheck and `scripts/check.ps1` were not run (Docker was not
  running).
- In-game acceptance pending. No version change.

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
- Published 2026-12-17: `main` and tag `v0.3.0` pushed on request. Workflow
  run 50223618747 passed (check, release) and uploaded
  `MapQuestViewer-v0.3.0-forever.zip` to CurseForge project 1856733 as
  1.60.1, type Release. The ZIP holds only `MapQuestViewer/`, and its seven
  files match the tag apart from line endings.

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

## 2026-12-13: 0.2.1 release preparation

- The user has no controller to test with and asked for a second code review
  followed by a release, so the player who reported the problem can confirm
  it. Recorded as release authorization, not in-game confirmation: the
  controller fix is untested in game.
- Patch release 0.2.1 (fix): TOC version, `MapQuestViewer/CHANGELOG.md`,
  both READMEs, `release/changelog-0.2.1.md`,
  `release/curseforge-description.md`, and `release/UPLOAD-GUIDE.md` updated.
- Runtime Lua files are those of `87b31ee` (after the second review).
- Published 2026-12-13: `main` and tag `v0.2.1` pushed on request. Workflow
  run 49207105657 passed (check, release) and uploaded
  `MapQuestViewer-v0.2.1-forever.zip` to CurseForge project 1856733 as
  1.60.1, type Release. The ZIP holds only `MapQuestViewer/`, and its six
  files match the tag.

## 2026-12-13: Controller A press opens the quest card

- Reported by the user: with a controller and OpenMap, pressing on a quest
  icon did not open the card. OpenMap's controller view presses its icons
  from its own hook on `WorldMapFrame:NavigateToGamepadCursor` (the A
  button), so no mouse event reaches the click watcher. The addon now hooks
  that method too (on the map's first open, after OpenMap replaces it in its
  `padMap` mode) and opens the card for OpenMap's quest icon whose tooltip is
  up, or for Blizzard's hovered quest pin, whose A press may skip the
  `OnClick` script. One press reaching both hooks opens the card once.
- Second review: in OpenMap's controller view, Blizzard's map is still under
  it (see-through) and its hidden pins are still hovered by the controller
  cursor. A on an empty spot could have opened the card for an unseen quest,
  so Blizzard's hovered pin is ignored while `OpenMapAPI.Showing()` is
  "pad". Tests added; `scripts/check.ps1` passed again.
- Local: `scripts/check.ps1` passed (luacheck, Lua tests, TOC check), with new
  regression tests for the A press; `git diff --check` clean.
- In-game: pending. Check A on a quest icon in OpenMap's controller view, on
  Blizzard's map with the Gamepad UI (OpenMap's controller view off), and
  that mouse clicks still open the card once.
- No version change.

## 2026-12-10: 0.2.0 release preparation

- User confirmed both changes in game (reward tooltips, OpenMap clicks) and
  asked to push a new release. Minor release 0.2.0 (new features): TOC
  version and notes, `MapQuestViewer/CHANGELOG.md`, both READMEs,
  `release/changelog-0.2.0.md`, `release/curseforge-description.md`, and
  `release/UPLOAD-GUIDE.md` updated.
- Runtime Lua files are those of `900b6c7`, the build the user tested.
- Published 2026-12-10: `main` and tag `v0.2.0` pushed on request. Workflow
  run 48685999857 passed (check, release) and uploaded
  `MapQuestViewer-v0.2.0-forever.zip` to CurseForge project 1856733 as
  1.60.1, type Release. The ZIP holds only `MapQuestViewer/`, and its six
  files match the tag apart from packager CRLF line endings.

## 2026-12-10: OpenMap compatibility

- Players reported the addon doesn't work with OpenMap (v0.8.17 read from the
  local client). Cause: on OpenMap's stitched map most quest icons are
  OpenMap's own buttons (`Map/Quests.lua`, `pin.data = { id, complete, map }`),
  not Blizzard's `QuestPinTemplate` pins, so clicks never reached our hook.
  OpenMapAPI has no click callback for them.
- Fix: while the world map is open, watch `GLOBAL_MOUSE_DOWN`/`UP`; a left
  press and release on the same OpenMap quest icon (found with
  `GetMouseFoci`, or `GetMouseFocus`), without a drag, opens the card. Only
  when `OpenMapAPI` exists. OpenMap's "!" icons (quests not taken) are
  ignored, like Blizzard's. OpenMap still zooms to the quest as before.
- Local: Lua tests passed through Lupa (`.test-deps/`); luacheck not run
  (Docker Desktop was not running). `git diff --check` passed.
- In-game with OpenMap: user reported on 2026-12-10 that it works (tested
  from `900b6c7`). Not separately reported: dragging from an icon, OpenMap's
  controller view (PadView). No version change (TOC stays 0.1.1).

## 2026-12-08: Rewards in the quest list tooltip

- User asked for XP and rewards on the tooltip when hovering a quest in the
  map's quest list. Post-hooks `QuestMapLogTitleButton_OnEnter` (the hook
  Polestar uses on this client) and adds a "Rewards" section: XP, money, item
  rewards and choices with icons and quality colors. Off with `/mqv off`.
  Hooked at load, or on the map's first open if the quest log code is late.
- Regression tests added; `scripts/check.ps1` (luacheck, Lua tests, TOC
  check) and `git diff --check` passed locally.
- In-game: user reported on 2026-12-10 that it works (tested from `822a081`).
  Choice rewards and other tooltip addons were not separately reported. No
  version change (TOC stays 0.1.1).

## 2026-12-06: 0.1.1 release preparation

- User reported the close-map fix tested and asked to publish a new version.
  Patch release 0.1.1: TOC, `MapQuestViewer/CHANGELOG.md`, both READMEs,
  `release/changelog-0.1.1.md`, and `release/UPLOAD-GUIDE.md` updated.
- Runtime Lua files are those of `5f1414f`, the build the user tested.
- Published 2026-12-06: tag `v0.1.1` pushed on request. Workflow run
  47728932442 passed (check, release) and uploaded
  `MapQuestViewer-v0.1.1-forever.zip` to CurseForge project 1856733 as
  1.60.1, type Release. The ZIP holds only `MapQuestViewer/`, and its six
  files match the tag apart from packager CRLF line endings.

## 2026-12-06: Closing the map clears the card

- User asked that closing the map "clicks off" the current quest. Before, the
  card stayed marked as shown while the map was closed (its parent hid it), so
  reopening the map brought back the last quest's card. Now the map's OnHide
  hides the card and clears its quest; the next click opens fresh.
- Blizzard's own focus on the quest (super-tracking, the route line) is left
  as is.
- Regression test added; local checks passed. In-game: tested and accepted by
  the user, who then asked to publish a new version.

## 2026-12-06: First in-game screenshots

- User sent an in-game screenshot (0.1.0 through the test link): clicking the
  "Fetch 'n' Fletch" icon in Riverglades showed the card with "[38]" title,
  the 0/20 objective, objective text, 2,850 XP and 20 silver, with the map's
  quest list unchanged. This confirms the card opens and renders for a quest
  in progress with XP and money rewards.
- A second screenshot, same map: "[40] A Hunter's Quiver" showed "Ready to
  turn in", the finished 6/6 objective in green, 3,150 XP, and the item reward
  "Matriarch Quiver" with its icon and green quality color. Confirms the
  ready state and item rewards. Still unconfirmed in game: choice rewards,
  item tooltips, dragging, and `/mqv`.
- Saved as `release/screenshots/quest-card-ready-item-reward.png`.
- Possible issue seen: a round map control on the map's left edge (likely
  another map addon's) draws over the card's left edge, beside the objective
  line. Not yet investigated.
- Saved as `release/screenshots/quest-card-in-progress.png` for CurseForge.

## 2026-12-06: 0.1.0 release preparation

- User asked to "push it and release". Recorded as release and publication
  authorization, not in-game confirmation: no in-game results were reported
  for the quest card or the `/mqv` change.
- Version 0.1.0 (first release): TOC, `MapQuestViewer/CHANGELOG.md`, both
  READMEs, `release/changelog-0.1.0.md`, and `release/UPLOAD-GUIDE.md` updated.
  Runtime files are unchanged from `c6c7296` apart from the TOC version.
- Published 2026-12-06: tag `v0.1.0` pushed on request. Workflow run
  47692433849 passed (check, release). It created the GitHub Release and
  uploaded `MapQuestViewer-v0.1.0-forever.zip` to CurseForge project 1856733
  as 1.60.1, type Release. The ZIP holds only `MapQuestViewer/`, and its six
  files match the tag apart from CRLF line endings added by the packager.
  CurseForge moderation and in-game acceptance: pending.

## 2026-12-06: Bare /mqv no longer turns the card off

- User asked for the card to be on by default. It already was (fresh saved
  variables count as on; the user's file had `enabled = true`), but a bare
  `/mqv` toggled it, so typing it to switch the card on could switch it off.
  Bare `/mqv` now only reports on/off and the commands; `/mqv on|off|toggle`
  change it. Tests updated; local checks passed. In-game: pending.

## 2026-12-06: GitHub and CurseForge project setup

- Pushed `main` to
  https://github.com/colbyrobins-wow-forever-addons/map-quest-viewer (private
  at the time); CI switched from `master` to `main`, first CI run passed.
- CurseForge project created by the user: ID 1856733, now in the TOC as
  `## X-Curse-Project-ID`. `CF_API_TOKEN` repository secret: set by the user 2026-12-06 (confirmed by
  `gh secret list`). No file uploaded; no version change.

## 2026-12-06: CurseForge release flow

- User approved the quest card design ("i like it") and asked for a CurseForge
  release flow. Recorded as design approval, not in-game acceptance: no
  in-game results were reported, so no version was assigned.
- Added the MIT `LICENSE`, `release/UPLOAD-GUIDE.md` (one-time setup, project
  and file fields, steps, upload prompt, announcement), and
  `release/curseforge-description.md`. Added `release/project-icon.png`, drawn
  by `assets/render-icon.py`, with the description and an optional image
  prompt in `assets/icon-prompt.txt`. `.github/workflows/ci-release.yml` and
  `.pkgmeta` were already in place.
- Still needed before a publish: a GitHub repository and push, a CurseForge
  project, its ID in the TOC, and the `CF_API_TOKEN` secret. Then the release
  gate (version, `release/changelog-<version>.md`, tag).
- No version change.

## 2026-12-06: Quest card replaces opening Blizzard's details

- At the user's request (before any in-game test of the first version), a click
  no longer opens Blizzard's quest details, which hid the quest list and needed
  Back. It shows the addon's own card instead: title and level, ready/failed
  state, objectives (live, green when done), the log's short objective text,
  XP, money, reward items and choices with item tooltips. Clicking another
  icon switches quests; the same icon or X closes it. The card is draggable
  (saved); `/mqv reset` restores the default spot.
- The addon no longer calls any `QuestMapFrame` function, so the earlier taint
  concern about opening Blizzard's panel from addon code no longer applies, and
  the card also works in combat.
- Reward and objective calls (`GetQuestLogRewardInfo(i, questID)`,
  `C_QuestLog.GetQuestObjectives`, and so on) follow how ForeverDungeonJournal
  calls them on this client. Secret values are skipped. Unverified in game.
- Added `Card.lua` to the TOC: restart the client (not just `/reload`).
- Local checks passed via `scripts/check.ps1`: luacheck (0 warnings, 3 files),
  1 Lua test suite, TOC file check; `git diff --check` clean.
- In-game acceptance pending. No version change.

## 2026-12-06: Test session setup

- Created junction
  `C:/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/MapQuestViewer`
  -> this repository's `MapQuestViewer/`. No folder existed there, so no backup
  was needed. All five files read through the link match the source (SHA-256).
- Base commit `1d638f2`; `git status --short` before this entry: clean.
- Checklist: restart client, enable addon; left-click a quest icon on the map
  opens its details; Shift/right-click unchanged; `/mqv off` stops it; no Lua
  errors or blocked-action messages, including in combat after using it.
- In-game acceptance pending. No version change.

## 2026-12-06: Initial feature

- Left-clicking a Blizzard quest icon (`QuestPinTemplate`) on the world map now
  also opens that quest's details in the map's quest panel. Shift/Ctrl/Alt
  clicks, right clicks, combat, and a hidden quest panel are left alone.
  `/mqv on|off|toggle` turns it on or off (saved).
- API basis: no exported Forever FrameXML was available. Pin template, the
  `QuestMapFrame` panel, and `QuestMapFrame_ShowQuestDetails` were inferred from
  installed Forever addons (OpenMap, Questie) that use them. Unverified in game:
  whether quest pins take `OnClick` (falls back to `OnMouseUp`), and whether
  calling the details function from addon code causes taint-related blocked
  actions later in combat (Questie notes this risk for `OpenToQuestDetails`).
- Questie's own map icons are not handled; only Blizzard's quest pins.
- Local checks passed 2026-12-06 via `scripts/check.ps1`: luacheck (0 warnings),
  1 Lua test suite, TOC file check. In-game verification: pending.
- No version change.
