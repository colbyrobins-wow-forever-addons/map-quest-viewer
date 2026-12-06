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

## 2026-12-06: 0.1.0 release preparation

- User asked to "push it and release". Recorded as release and publication
  authorization, not in-game confirmation: no in-game results were reported
  for the quest card or the `/mqv` change.
- Version 0.1.0 (first release): TOC, `MapQuestViewer/CHANGELOG.md`, both
  READMEs, `release/changelog-0.1.0.md`, and `release/UPLOAD-GUIDE.md` updated.
  Runtime files are unchanged from `c6c7296` apart from the TOC version.
- Publication: see the following commit's log entry once the tag workflow runs.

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
