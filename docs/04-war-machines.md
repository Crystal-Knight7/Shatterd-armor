# War machines
"War machine" means any vehicle a pilot calls down: walkers, tanks, later hover craft.

## Meter (tested by T02)
0 to 100. Full from time alone in 150 s. Pilot kill +10, bot kill +4, war machine kill +20.
Damage adds 0.05 per point against players and 0.02 against bots.

## Starting three (tested by T08)
| Name | Chassis | Health | Speed | Role | Kit |
|---|---|---|---|---|---|
| Bulwark | Walker | 4500 | 16 | anchor | autocannon, raised front shield |
| Lancer | Walker | 2500 | 22 | flanker | charged rail shot, two dashes |
| Ram | Tank | 5500 | 14 | siege | splash cannon, turns slowly, weak rear |

## Counterplay (required, or pilots quit)
- Every pilot can damage machines. Rear hits do 1.5 times damage.
- Riding and battery theft (tested by T10): an enemy pulls the battery once, taking 15% of maximum
  health. A team mate of another machine installs it for a shield of +20%, capped at 25%.
- One machine per player, at most two per team at once.
- Machines cannot enter interiors.

## Building them
Parts and constraints made by code. Movement for the driver runs on the client with server checks on
speed, position and fire rate. Names and shapes are our own: nothing resembling a Titanfall titan.
