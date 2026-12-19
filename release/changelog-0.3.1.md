# 0.3.1

- Fixed a Lua error at login that some players saw in 0.3.0
  (`VignetteDataProvider.lua`, "attempt to index local 'vignetteInfo'"). When it
  happened, the quest card could also stay open after the map was closed.

Targets Forever beta 1.60.1, interface 16001. 2 Lua test suites pass locally.
