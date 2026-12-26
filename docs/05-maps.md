# Maps
Maps are tables in `src/shared/MapData.luau`, built at runtime by `MapBuilder`. A wall is runnable when
`wallrun = true`. `tests/unit/maps.spec.luau` checks every map.

## Rules for a real map
- About 400 by 400 studs, three lanes, two heights.
- Streets at least 30 studs wide for war machines. Narrow interiors and rooftops for pilots.
- Wall run routes link the lanes. Parallel walls 14 to 18 studs apart can be chained.
- No straight sightline from one spawn to the other. Spawn protection for 3 s.
- Landmarks and team colours so players know where they are.
- Under 1500 parts. Original layout and name.

## Process
Write blocks in small groups, run the checks, then playtest and take `screen_capture` shots from
several angles. Look at the pictures before calling it done.
