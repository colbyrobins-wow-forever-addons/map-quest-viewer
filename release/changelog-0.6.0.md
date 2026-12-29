# 0.6.0

- New **Hide List** button in the quest log: hides the game's All Objectives
  list on the right of the screen, and **Show List** brings it back. Your quests
  stay tracked, and the choice is remembered.
- The quest log buttons have shorter names, so all four fit on one line:
  **Untrack**, **Track Zone**, **Collapse** and **Hide List**. Hover one to see
  what it does.
- New command, `/mqv buttons`: hides the quest log buttons and gives the quest
  list its space back. Use it again to bring them back.
- The quest card now sticks anywhere along the map's right edge. Drag it there
  and it stays at the height you drop it, instead of jumping to the top.

**Hide List** is grey in combat, but a hidden list stays hidden through a fight.
If a tracked quest has a usable item in the list, the hidden list may still take
clicks until the fight ends.

Targets Forever beta 1.60.1, interface 16001. 2 Lua test suites pass locally.
