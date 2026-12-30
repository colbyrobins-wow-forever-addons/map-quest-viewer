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
- Carried forward after 0.6.0: the user reported "everything works" for the hide
  list, one-line buttons and `/mqv buttons`, and "looks good" for the snapped
  card's height. Not separately reported: with the list hidden, quest item buttons
  in combat, a zone change, Edit Mode, and the controller interface; and the
  snapped card's height on a scaled map.
- The CurseForge description changed again in 0.6.0 (shorter button names, Hide
  List, `/mqv buttons`, the card at any height); pasting it by hand is still pending.
