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
- Carried forward after 0.5.0: the user reported no errors using the tracking
  buttons and then fighting, and that all tests pass for the snapped card. Not
  separately reported: Blizzard's tracker still updating after those buttons,
  Questie's tracker following them, Track Zone Quests in a city and a cave,
  Collapse All in combat and while searching the log, the buttons with a
  controller, choosing **Beside the map** in the settings, and a scaled map.
- The CurseForge description changed again in 0.5.0 (quest log buttons, snapping
  beside the map); pasting it by hand is still pending.
