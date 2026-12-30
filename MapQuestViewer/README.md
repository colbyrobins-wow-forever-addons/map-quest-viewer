# Map Quest Viewer

Open the world map and left-click a quest's icon: a small card shows that
quest's objectives and progress, whether it is ready to turn in, and its
rewards (XP, money, items, and item choices). Click another icon to switch
quests. By default the quest log on the right stays as it is; see Settings.

- Objectives update live while the card is open, and turn green when done.
- Hover the card to light it up and make that quest's icon glow on the map.
- Hover a reward to see its item tooltip.
- With the card open, click another quest's name or icon in the quest log to
  switch the card to it.
- Click the same map icon again, or the card's X, to close it.
- Close the map with the card open, and the card comes back when you open the map
  again, as long as you still follow that quest (its icon is highlighted).
- Drag the card to move it; it remembers the spot. Drop it by the map's right
  edge to stick it beside the map, at any height. It stays to the right of the quest log
  as the log opens and closes. Without room there, such as in full screen, it
  opens over the map instead.
- Hover a quest in the quest list on the right to see its rewards (XP, money,
  items, and choices) in its tooltip.
- **Untrack**, under the quest log's search bar, unchecks every tracked
  quest at once, including those under collapsed zones. It is grey when nothing
  is tracked and in combat.
- **Track Zone**, beside it, tracks every quest listed under the zone you
  are in, and any other with an icon on that zone's map, up to the game's limit
  of 25. Quests you already track stay tracked. It is grey when there are none to add and in combat.
- **Collapse**, next to those, collapses every zone in the quest log. With
  all of them collapsed it becomes **Expand**. It works in combat.
- **Hide List**, last in the row, hides the game's All Objectives list on the
  right of the screen and keeps it hidden; it then becomes **Show List**. Quests
  stay tracked. It is grey in combat. Turning the addon off with `/mqv off`
  brings the list back.
- Hover any of these buttons to see what it does.

## Settings

In the game's Options, under AddOns > Map Quest Viewer. Both checkboxes are
off by default:

- **Highlight the quest in the quest log**: clicking a quest icon also scrolls
  the quest log beside the map to that quest and highlights it while the card
  is open. Quests under a collapsed zone header are left alone.
- **Open the quest in the quest log**: clicking a quest icon also opens the
  quest's details there, and goes back to the list when the card closes. The
  other quest icons stay on the map. It
  doesn't open in combat, with the controller interface, or when it would move
  the map to another zone; with both options on, the quest is highlighted
  instead.

- **Card position**: the corner of the map the card opens in (top left by
  default), beside the map on its right side, or Custom, the spot you last dragged it to.

## Commands

- `/mqv`: show whether it is on, and the commands
- `/mqv toggle`: turn it on or off
- `/mqv on`, `/mqv off` (on by default)
- `/mqv buttons`: hide the quest log buttons, or bring them back. The rest of the
  addon stays on, and an on-screen quest list you hid stays hidden
- `/mqv reset`: put the card back in the map's top-left corner

## Notes

- Shift-, Ctrl- and Alt-clicks and right-clicks keep their normal behavior.
- Works on Blizzard's quest icons and on OpenMap's quest icons, with the mouse
  or a controller (the A button on the icon under the map cursor). Questie's
  icons are not handled.

## Install

Copy the `MapQuestViewer` folder into
`World of Warcraft/_forever_/Interface/AddOns`, restart the game, and enable
**Map Quest Viewer** on the character screen's AddOns list.

## Compatibility

WoW Forever beta 1.60.1, interface 16001. Version 0.6.1.
