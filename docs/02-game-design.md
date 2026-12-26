# Game design
**Pitch:** 5 v 5 pilots who run on walls, and war machines that drop from the sky.

## Core loop (8 minute match)
Spawn, move fast, get kills, fill the meter, call a war machine, dominate until someone takes your
battery or destroys it, repeat. Win at 300 points or highest score at time.
Points: pilot 5, bot 1, war machine 10.

## Players and bots
Teams are filled with bots to 5 a side. A bot leaves when a person joins. Bots react no faster than
0.4 s, miss sometimes, and are worth less, so they help new players without feeding farmers.

## Weapons (see src/shared/WeaponData.luau)
Vector (all round rifle), Wasp (close range, fast), Breaker (shotgun), Longshot (sniper).
Later: Spike, a slow anti-machine launcher that is easy to hit with on phones.

## Progression (build after the core is fun)
Credits from matches unlock sidegrades and cosmetics. Daily and weekly contracts. War machine mastery.
No item expires. A player back after six months is not behind in power.

## Retention
Rematch button, party play, a 1 v 1 duel pad in the lobby later, new map or machine as updates.

## Not in version 1
Campaign, open world, trading, clans, ranked, more than one mode.

## Order of work
Movement, guns, bots, match loop, one war machine, battery, one real map, phone controls,
saving and shop, onboarding. See tasks/backlog.json. Test with real people after the match loop.
