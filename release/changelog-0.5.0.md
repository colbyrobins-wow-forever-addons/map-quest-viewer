# 0.5.0

Three new buttons under the quest log's search bar:

- **Untrack All** unchecks every tracked quest at once.
- **Track Zone Quests** tracks the quests for the zone you are in. Quests you
  already track stay tracked, up to the game's limit of 25.
- **Collapse All** collapses every zone in the quest log. When they are all
  collapsed, it becomes **Expand All**.

The quest card can also snap to the side of the map:

- Drag the card to the map's right edge, or choose **Beside the map (right
  side)** under **Card position** in the settings.
- It stays to the right of the quest log as you open and close the log. Without
  room there, such as in full screen, the card opens over the map instead.

The two tracking buttons are grey in combat. The quest list starts a little
lower to make room for the buttons; `/mqv off` removes them.

Targets Forever beta 1.60.1, interface 16001. 2 Lua test suites pass locally.
