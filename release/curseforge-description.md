# Map Quest Viewer

See a quest's progress and rewards straight from the world map in **WoW
Forever**. Click a quest's icon on the map and a small card shows what is
left to do and what you will get. Click the next icon to switch quests. No
more opening a quest's details, losing the quest list, and clicking Back.

## Features

- **One click per quest:** left-click a quest icon on the world map to open
  its card. Click another icon to switch; click the same icon again, or the
  card's X, to close it.
- **Objectives and progress,** such as "4/8 Boar killed", updating live while
  the card is open. Finished objectives turn green.
- **Turn-in state:** "Ready to turn in" or "Failed" at a glance.
- **Rewards:** XP, money, reward items, and the items you choose between, with
  item tooltips on hover.
- **Rewards in the quest list:** hover a quest in the quest list on the right
  of the map and its tooltip shows the same rewards.
- **The quest log stays put:** by default, clicking a quest icon doesn't change
  the quest log beside the map. Two options can link it to your clicks; see
  Settings.
- **Quest log buttons,** under its search bar: **Untrack** unchecks every
  tracked quest, **Track Zone** tracks the quests for the zone you are in, and
  **Collapse** collapses or expands every zone. Hover one to see what it does.
- **Hide the on-screen quest list:** **Hide List**, beside those, hides the
  game's All Objectives list on the right of the screen until you click **Show
  List**. Your quests stay tracked.
- **Easy to find on the map:** hover the card and its quest's icon glows.
- **Follows the quest log:** with the card open, click another quest's name or
  icon in the quest log and the card switches to it.
- **Sticks beside the map:** drag the card to the map's right edge, at any
  height, and it stays there, to the right of the quest log as the log opens and
  closes.
- **Movable:** drag the card anywhere and it remembers the spot, or pick a
  corner of the map in the settings, no mouse needed.

## Settings

In the game's Options, under AddOns > Map Quest Viewer. Both checkboxes are
off by default:

- **Highlight the quest in the quest log:** clicking a quest icon also scrolls
  the quest log to that quest and highlights it while the card is open.
- **Open the quest in the quest log:** clicking a quest icon also opens the
  quest's details there, and goes back to the list when the card closes. The
  other quest icons stay on the map. It doesn't open in combat, with the
  controller interface, or when it would move the map to another zone. If you
  see "Interface action failed because of an AddOn" in combat with this on,
  turn it off and `/reload`.
- **Card position:** the corner of the map the card opens in (top left by
  default), beside the map on its right side, or Custom, the spot you last dragged it to.

## Commands

| Command | What it does |
| --- | --- |
| `/mqv` | Show whether the card is on, and the commands |
| `/mqv toggle` | Turn the card on or off |
| `/mqv on`, `/mqv off` | Turn it on or off (on by default) |
| `/mqv buttons` | Hide the quest log buttons, or bring them back |
| `/mqv reset` | Put the card back in the map's top-left corner |

## Notes

- Shift-, Ctrl- and Alt-clicks and right-clicks on quest icons keep their
  normal behavior.
- Works on Blizzard's own quest icons and on OpenMap's stitched-map quest
  icons, with the mouse or a controller (press A on the icon under the map
  cursor). Icons drawn by other addons, such as Questie, are not handled.
- **Untrack**, **Track Zone** and **Hide List** are grey in combat. A hidden list
  stays hidden through a fight, but if it holds a usable quest item it may still
  take clicks until the fight ends.
- `/mqv off` removes the quest log buttons along with the card, and brings back
  a hidden quest list. `/mqv buttons` hides only the buttons.
- Without room beside the map, such as in full screen, a snapped card opens over
  the map instead.
- Values the client keeps restricted are skipped, never guessed.

## Compatibility

WoW Forever beta 1.60.1, interface 16001. No other addons are required.
Works alongside OpenMap.
Settings are saved in the `MapQuestViewerDB` saved variable.

## Support

This addon is free. If you enjoy it and want to say thanks, you can
[buy me a coffee](https://buymeacoffee.com/colbyrobins).
