# Map Quest Viewer

Open the world map and left-click a quest's icon: a small card shows that
quest's objectives and progress, whether it is ready to turn in, and its
rewards (XP, money, items, and item choices). Click another icon to switch
quests. The quest log on the right opens the clicked quest's details (in
combat it scrolls the list to the quest and outlines it instead).

- Objectives update live while the card is open, and turn green when done.
- Hover a reward to see its item tooltip.
- Click the same icon again, or the card's X, to close it.
- Drag the card to move it; it remembers the spot.
- Hover a quest in the quest list on the right to see its rewards (XP, money,
  items, and choices) in its tooltip.

## Commands

- `/mqv`: show whether it is on, and the commands
- `/mqv toggle`: turn it on or off
- `/mqv on`, `/mqv off` (on by default)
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

WoW Forever beta 1.60.1, interface 16001. Version 0.2.1.
