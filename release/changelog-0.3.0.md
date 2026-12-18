# 0.3.0

New settings page in the game's Options, under AddOns > Map Quest Viewer, with
two options. Both are off by default, so a click still only opens the card:

- **Highlight the quest in the quest log:** clicking a quest icon on the map
  also scrolls the quest log to that quest and highlights it while its card is
  open.
- **Open the quest in the quest log:** clicking a quest icon also opens the
  quest's details in the quest log, and goes back to the list when the card
  closes. The other quest icons stay on the map.

Quests don't open in the quest log in combat, with the controller interface, or
when it would move the map to another zone. With both options on, the quest is
highlighted instead. If you see "Interface action failed because of an AddOn" in
combat with **Open the quest in the quest log** on, turn it off, `/reload`, and
please report it.

Targets Forever beta 1.60.1, interface 16001. 2 Lua test suites pass locally.
