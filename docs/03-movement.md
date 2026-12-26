# Movement
Code: `src/shared/MovementLogic.luau` (rules, tested) and `src/client/init.client.luau` (input,
raycasts, applying velocity). Numbers: `src/shared/MovementConfig.luau`.

## Behaviour
- Sprint is automatic. Walking is not a separate mode.
- Slide (C, Left Ctrl, gamepad B, touch button): needs speed 20. Lifts speed to about 38, at most once
  every 1.5 s, then bleeds off. Jumping out of a slide keeps the speed (slide hop).
- Double jump once per airtime; it can change direction. A short grace after leaving a ledge.
- Wall run: airborne, at speed, next to a part with attribute `WallRunnable`. Lasts 1.75 s with a slow
  sink. The same wall cannot be caught again until you land or use another wall.
- Wall jump: pushes away from the wall and gives the double jump back.
- Only speed along the wall carries into a wall run, and slide boost has a ceiling. Both rules stop
  infinite speed. Tests guard them.

## Tuning rules
Change one number, run the checks, playtest. Faster is not automatically better: players must be able
to hit each other.

## Not yet proven in Studio
The prototype has only been type checked and unit tested. Watch for: the Humanoid fighting the
written velocity (jitter or lost momentum, try `collisionRatio`), ground detection on slopes and steps,
wall detection at wall ends, and touch input for slide and jump.

## Later
Camera tilt and field of view kick, slide pose, sounds for wall run, grapple as a pilot ability.
