# Changelog

## 0.6.1 - 2026-12-29

- The quest card now comes back when you reopen the map, together with its
  highlighted icon. Before, the icon stayed highlighted with no card.
- Clicking a highlighted icon that has no card open now opens its card and keeps it
  highlighted, instead of opening the card while you stop following the quest.
- Fixed quest icons on the map sometimes needing two clicks to open the quest card:
  the first click on a quest you weren't tracking only tracked it.
- Fixed the quest card switching to the wrong quest when you clicked the icon of an
  untracked quest in the quest log.

## 0.6.0 - 2026-12-29

- New **Hide List** button beside the other quest log buttons: hides the All
  Objectives list on the right of the screen, and shows it again. Your quests
  stay tracked, and the choice is remembered. Not in combat.
- The quest log buttons have shorter names, to fit on one line: **Untrack**,
  **Track Zone** and **Collapse**. Hover one to see what it does.
- A quest card snapped beside the map now stays at the height you drop it, anywhere
  along the map's right edge, instead of jumping to the top.
- New command, `/mqv buttons`: hides the quest log buttons, or brings them back.

## 0.5.0 - 2026-12-27

- New **Untrack All** button under the quest log's search bar: unchecks every
  tracked quest at once. Not in combat.
- New **Track Zone Quests** button beside it: tracks every quest for the
  zone you are in, keeping those already tracked. Not in combat.
- New **Collapse All** button next to those: collapses every zone in the quest
  log, or expands them all when they are collapsed.
- The quest card can snap to the side of the map: drag it to the map's right
  edge, or choose **Beside the map** under **Card position**. It stays to the
  right of the quest log as the log opens and closes.

## 0.4.0 - 2026-12-20

- Moving the mouse over the quest card lights up the card and makes that
  quest's icon glow on the map.
- With the quest card open, clicking another quest's name or icon in the quest
  log beside the map now switches the card to that quest.
- New setting, **Card position**: open the card in any corner of the map, which
  also works without a mouse. Dragging the card still works and sets it to
  Custom; a card you already moved stays where it is.
- With the controller interface, the card opens lower, to clear the prompt at
  the top of the map.

## 0.3.1 - 2026-12-18

- Fixed a Lua error at login (`VignetteDataProvider.lua`, "attempt to index
  local 'vignetteInfo'"), which could also leave the quest card open after the
  map was closed.

## 0.3.0 - 2026-12-17

- New settings page in the game's Options, under AddOns > Map Quest Viewer,
  with two options, both off by default:
  - **Highlight the quest in the quest log**: clicking a quest icon on the map
    also scrolls the quest log to that quest and highlights it while its card
    is open.
  - **Open the quest in the quest log**: clicking a quest icon also opens the
    quest's details in the quest log, and goes back to the list when the card
    closes. The other quest icons stay on the map. Not in combat, with the
    controller interface, or when it would move the map to another zone.

## 0.2.1 - 2026-12-13

- Works with a controller: pressing A on a quest icon opens the quest card,
  on OpenMap's controller map as well as Blizzard's map. Before, only mouse
  clicks did.

## 0.2.0 - 2026-12-10

- Hovering a quest in the map's quest list now adds its rewards (XP, money,
  items, and item choices) to the quest's tooltip. `/mqv off` turns this off
  too.
- Works with OpenMap: clicking a quest icon on OpenMap's stitched map now
  opens the quest card too (before, only Blizzard's own icons did).

## 0.1.1 - 2026-12-06

- Closing the world map now closes the quest card, so the map reopens with no
  quest picked.

## 0.1.0 - 2026-12-06

- Clicking a quest icon on the world map shows a quest card with objectives,
  progress, and rewards. Click other icons to switch quests. On by default;
  `/mqv on|off` changes that, `/mqv` shows the state, and `/mqv reset` moves
  the card back to the map's corner.
