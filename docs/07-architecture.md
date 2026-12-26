# Architecture
```
src/shared   pure rules and data. No Roblox APIs. Tested with lune.
src/server   authority: matches, damage, bots, war machines, data, purchases.
src/client   input, camera, effects, HUD, own-character movement.
```
- One module, one job. Split a file before it passes 300 lines.
- `tests/added/<name>.spec.luau` returns `{ { "what it checks", function() ... end }, ... }`.
- In shared modules do not require other modules; pass data in. That keeps them testable.

## Trust
The client sends requests, never results. For every remote: check types, check the sender is alive and
allowed, rate limit, then act. A shot is: client sends origin and direction, server runs
`ShotRules.validate`, `CombatMath.tryFire`, its own raycast, then `CombatMath.damageAt`.
The client simulates its own movement, so the server must also watch for impossible speed (well above
`maxSpeed` for more than a second) and move the player back.

## Later: Server Authority
Roblox released an engine option with server-run physics and client prediction in July 2026
(https://devforum.roblox.com/t/full-release-ship-fair-and-competitive-games-with-server-authority/4727993).
It stops movement cheats but changes how code runs. Do not switch without a plan from Claude.

## Performance (phones first)
No per-frame allocations in loops you control, reuse effects, disconnect events when a character goes,
keep part counts low, use `UnreliableRemoteEvent` for tracers and other throwaway visuals.
