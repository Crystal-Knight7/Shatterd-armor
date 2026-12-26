-- Battery steal and install. Module: src/shared/BatteryRules.luau
local Rules = require("../../src/shared/BatteryRules")

return {
	{
		"an enemy steals the battery once and damages the machine by 15%",
		function()
			local m = Rules.newMachine(4000)
			assert(Rules.steal(m, false) == true)
			assert(m.health == 3400, `{m.health}`)
			assert(Rules.steal(m, false) == false)
			assert(m.health == 3400)
		end,
	},
	{
		"team mates cannot steal",
		function()
			local m = Rules.newMachine(4000)
			assert(Rules.steal(m, true) == false and m.health == 4000)
		end,
	},
	{
		"only a team mate can install, shield +20% and capped at 25%",
		function()
			local m = Rules.newMachine(4000)
			assert(Rules.install(m, false) == false and m.shield == 0)
			assert(Rules.install(m, true) == true and m.shield == 800)
			assert(Rules.install(m, true) == true and m.shield == 1000)
		end,
	},
}
