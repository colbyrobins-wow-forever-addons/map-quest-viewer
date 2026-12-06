# Development and release workflow

Map Quest Viewer opens a quest's details in the world map's quest panel when its
icon on the map is clicked. Features and fixes are tested in game before a
release version is assigned. The TOC stays at `0.0.0` until the first release.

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
