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

## 2026-12-06: 0.1.1 release preparation

- User reported the close-map fix tested and asked to publish a new version.
  Patch release 0.1.1: TOC, `MapQuestViewer/CHANGELOG.md`, both READMEs,
  `release/changelog-0.1.1.md`, and `release/UPLOAD-GUIDE.md` updated.
- Runtime Lua files are those of `5f1414f`, the build the user tested.
- Publication: recorded below once the tag workflow runs.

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

## 2026-12-06: Carried forward from 0.1.0

- In-game acceptance of the quest card and the `/mqv` change: partly
  confirmed (see the screenshot entry above); the rest pending. The
  test link from the 0.1.0 work is still in place.
- CurseForge moderation of the first file: pending.
- The GitHub repository is private; its source and issue links on CurseForge
  work only once it is made public (the user's decision).
- No version change since 0.1.0.
