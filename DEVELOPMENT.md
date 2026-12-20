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

## 2026-12-20: 0.4.0 release preparation

- User said "works great" and asked to deploy a new release. Recorded as
  acceptance of the build and release and publication authorization. Individual
  checks, including any with a controller, were not separately reported.
- Minor release 0.4.0 (new features): TOC version and notes,
  `MapQuestViewer/CHANGELOG.md`, both READMEs, `release/changelog-0.4.0.md`,
  `release/curseforge-description.md`, and `release/UPLOAD-GUIDE.md` updated.
- Runtime Lua files are those of `bde39c1`.
- Local: `scripts/check.ps1` passed on the prepared files.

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
