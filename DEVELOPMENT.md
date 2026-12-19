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

## 2026-12-18: 0.3.1 release preparation

- User reported the error is gone in game and asked to prepare 0.3.1. The
  other in-game checks (the card clearing with the map, the other quest icons
  staying with `openInLog` on) were not separately reported.
- Patch release 0.3.1 (fix only): TOC version, `MapQuestViewer/CHANGELOG.md`,
  both READMEs, `release/changelog-0.3.1.md`, and `release/UPLOAD-GUIDE.md`
  updated. The CurseForge description is unchanged.
- Runtime Lua files are those of `ca45180`.
- Local: `scripts/check.ps1` passed on the prepared files, including luacheck.
- Not pushed or published.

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
