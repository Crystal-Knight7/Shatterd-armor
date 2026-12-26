# When something fails
1. Copy the exact first error. Later errors are often caused by it.
2. Reproduce it with the smallest step you can: one test, or one playtest action.
3. Open the file and line. Read the real code; do not rely on memory.
4. Write two possible causes. Choose the cheapest test that gives a different result for each.
5. Run it. Add temporary prints if you must, then remove them.
6. Fix the cause, not the symptom. Never silence an error with a blanket `pcall` or `:: any`.
7. Rerun the failing case, then all checks. Add a test that would have caught it.
8. Write a line in docs/notes/LESSONS.md.

## Usual Roblox causes
- Code running on the wrong side (client versus server).
- Something not loaded yet: use `WaitForChild`, handle characters that already exist.
- StreamingEnabled: far parts may not exist on the client.
- Old connections still firing after respawn.
- A handler that yields while the player leaves.
- Studio shows old code: `rojo serve` not running or plugin not connected.

## If you are stuck
Say so plainly: what you tried, what you saw, what you think is missing. That is a good result.
Things you cannot do: judge feel, make finished art or sound, publish, change account settings, create
products, test on a real device. List these for the owner; do not fake them.
