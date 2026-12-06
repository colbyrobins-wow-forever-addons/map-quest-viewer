# 0.1.0

First release of **Map Quest Viewer**.

- Left-click a quest icon on the world map and a small card shows that quest:
  its objectives with progress (green when done), whether it is **Ready to
  turn in**, and its rewards: XP, money, reward items, and the items you
  choose between, with item tooltips on hover.
- Click another quest icon to switch the card to that quest. Blizzard's quest
  list on the right of the map stays as it is, with no Back button to press.
- Click the same icon again, or the card's X, to close it. Drag the card to
  move it; `/mqv reset` puts it back in the map's corner.
- On by default. `/mqv on` and `/mqv off` turn it on or off; `/mqv` shows
  whether it is on.

Works on Blizzard's own quest icons; icons drawn by other addons, such as
Questie, are not handled.

Targets Forever beta 1.60.1, interface 16001. 1 Lua test suite passes locally.
