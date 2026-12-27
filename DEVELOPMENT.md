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

## 2026-12-27: 0.5.0 release preparation

- User said "all tests pass" and asked to deploy. Recorded as acceptance of the
  build and release and publication authorization. What was and was not
  separately reported is in the entries below.
- Minor release 0.5.0 (new features): TOC version and notes,
  `MapQuestViewer/CHANGELOG.md`, both READMEs, `release/changelog-0.5.0.md`,
  `release/curseforge-description.md`, and `release/UPLOAD-GUIDE.md` updated.
- Runtime Lua files are those of `4eeefbf`.
- Local: `scripts/check.ps1` passed on the prepared files.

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
- Carried forward after 0.3.0: the user accepted the build ("everything looks
  good") without listing checks. Not separately reported: blocked actions in
  combat after using `openInLog`, details and highlighting on OpenMap's map,
  and a completed quest turned in on another map.
- The CurseForge project description is updated by hand: paste
  `release/curseforge-description.md` (it now covers the settings). Pending.
- Carried forward after 0.3.1: the user confirmed the load error is gone. Not
  separately reported: the card clearing when the map closes, and the other
  quest icons staying with `openInLog` on.
- Carried forward after 0.4.0: the user said it "works great". Not separately
  reported: the glow on OpenMap's icons and in combat, each card corner, and,
  with a controller, using the **Card position** dropdown and the card against
  the prompt on Blizzard's map and in OpenMap's controller view.
- The CurseForge description changed again in 0.4.0 (hover glow, following the
  quest log, card position); pasting it by hand is still pending.
