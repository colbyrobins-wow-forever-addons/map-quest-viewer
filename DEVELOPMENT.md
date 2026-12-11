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
3. For in-game testing (only when requested), link
   `C:/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/MapQuestViewer`
   to this repository's `MapQuestViewer/` folder, following
   `../WOW-ADDON-PRACTICES.md`. Restart the client after TOC or file changes.
4. Record the base commit, `git status --short`, and results in a dated entry.

## Release gate

Follow the release gate in `../WOW-ADDON-PRACTICES.md`. Assign a version, tag,
or publish only after in-game acceptance and an explicit request.

Earlier entries are in `docs/development-history.md`.

## 2026-12-10: 0.2.0 release preparation

- User confirmed both changes in game (reward tooltips, OpenMap clicks) and
  asked to push a new release. Minor release 0.2.0 (new features): TOC
  version and notes, `MapQuestViewer/CHANGELOG.md`, both READMEs,
  `release/changelog-0.2.0.md`, `release/curseforge-description.md`, and
  `release/UPLOAD-GUIDE.md` updated.
- Runtime Lua files are those of `900b6c7`, the build the user tested.
- Publication: pending.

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

## 2026-12-06: Carried forward (0.1.0, 0.1.1)

- In-game: the card, ready state, item rewards, and the close-map fix are
  confirmed by the user; choice rewards, tooltips, dragging, and `/mqv` were
  not separately reported. The
  test link from the 0.1.0 work is still in place.
- CurseForge moderation of the first file: pending.
- The GitHub repository is private; its source and issue links on CurseForge
  work only once it is made public (the user's decision).
- Carried forward again after 0.1.1; no version change since 0.1.1.
