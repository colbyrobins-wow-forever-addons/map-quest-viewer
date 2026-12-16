# Changelog

## Unreleased

- Clicking a quest icon on the map now also opens that quest's details in the
  quest log beside the map, and goes back to the list when the card closes.
  In combat, with the controller interface, for a quest shown on another map
  (such as a turn-in elsewhere), or when the details can't open, the quest
  list scrolls to the quest instead and
  outlines it while its card is open. Quests under a collapsed zone header,
  and a quest log that isn't showing, are left as they are.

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
