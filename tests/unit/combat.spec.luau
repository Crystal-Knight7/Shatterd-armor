local CombatMath = require("../../src/shared/CombatMath")
local Weapons = require("../../src/shared/WeaponData")

return {
	{
		"every weapon kills a 100 health pilot in 0.4 to 1.2 seconds up close",
		function()
			for name, w in Weapons do
				local ttk = CombatMath.timeToKill(w.damage * w.pellets, w.rpm, 100)
				assert(ttk >= 0.4 and ttk <= 1.2001, `{name}: {ttk}`)
			end
		end,
	},
	{
		"damage falls off with distance and stops at range",
		function()
			local w = Weapons.Vector
			assert(CombatMath.damageAt(w, 10, false) == w.damage)
			assert(CombatMath.damageAt(w, w.falloffEnd, false) < w.damage)
			assert(CombatMath.damageAt(w, w.range + 1, false) == 0)
			assert(CombatMath.damageAt(w, 10, true) > w.damage)
		end,
	},
	{
		"bad distances from an exploiter deal nothing",
		function()
			local w = Weapons.Vector
			assert(CombatMath.damageAt(w, 0 / 0, false) == 0)
			assert(CombatMath.damageAt(w, -5, false) == 0)
			assert(CombatMath.damageAt(w, math.huge, false) == 0)
		end,
	},
	{
		"firing faster than the weapon allows is rejected over time",
		function()
			local bucket = CombatMath.newBucket(0, 3)
			local accepted = 0
			for i = 1, 1000 do -- 100 requests a second for 10 seconds
				if CombatMath.tryFire(bucket, i * 0.01, 600, 3) then
					accepted += 1
				end
			end
			assert(accepted >= 99 and accepted <= 103, `accepted {accepted}`)
		end,
	},
	{
		"a small lag burst is accepted",
		function()
			local bucket = CombatMath.newBucket(0, 3)
			assert(CombatMath.tryFire(bucket, 1, 600, 3))
			assert(CombatMath.tryFire(bucket, 1, 600, 3))
			assert(CombatMath.tryFire(bucket, 1, 600, 3))
			assert(not CombatMath.tryFire(bucket, 1, 600, 3))
		end,
	},
}
