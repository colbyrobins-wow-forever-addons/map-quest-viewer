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

## 2026-12-13: 0.2.1 release preparation

- The user has no controller to test with and asked for a second code review
  followed by a release, so the player who reported the problem can confirm
  it. Recorded as release authorization, not in-game confirmation: the
  controller fix is untested in game.
- Patch release 0.2.1 (fix): TOC version, `MapQuestViewer/CHANGELOG.md`,
  both READMEs, `release/changelog-0.2.1.md`,
  `release/curseforge-description.md`, and `release/UPLOAD-GUIDE.md` updated.
- Runtime Lua files are those of `87b31ee` (after the second review).
- Publication: pending.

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
