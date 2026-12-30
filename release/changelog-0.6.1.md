# 0.6.1

- The quest card now comes back when you close the map and open it again, together
  with its highlighted icon. Before, the icon stayed highlighted with no card. A card
  you closed yourself stays closed.
- Clicking a highlighted quest icon that has no card open now opens the card and
  keeps the icon highlighted. Before, it opened the card but stopped following the
  quest.
- Fixed quest icons sometimes needing two clicks: the first click on a quest you
  weren't tracking only tracked it, without opening the card.
- Fixed the card switching to the wrong quest when you clicked an untracked quest's
  icon in the quest log.

Targets Forever beta 1.60.1, interface 16001. 2 Lua test suites pass locally.
