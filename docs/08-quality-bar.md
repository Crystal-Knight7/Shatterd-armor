# Quality bar
A change is done only when all of these are true.
- `scripts/check.py` passes.
- New rules are pure functions with tests, including a bad-input case.
- No errors or warnings from our scripts in a playtest.
- Works with keyboard, touch and gamepad, or the task says which it covers.
- Nothing left half built: no TODO, dead code or debug print you added.

## Game targets
- A new player moves and shoots within 20 seconds.
- Every hit gives sound and a marker within a tenth of a second.
- Kill to respawn under 5 seconds.
- Server heartbeat at least 55 with a full match.
- A player can tell what killed them.
- No weapon or machine is the right choice everywhere.

## Judging fun
You cannot feel the game. Do not claim it is fun. Make it correct, then list what a person should try in
your answer. People decide feel; their notes become new tasks.
