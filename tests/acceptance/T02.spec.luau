-- War machine meter. Module: src/shared/WarMachineMeter.luau
local Meter = require("../../src/shared/WarMachineMeter")

return {
	{
		"time alone fills the meter in 150 seconds",
		function()
			local m = Meter.new()
			for _ = 1, 149 do
				Meter.addTime(m, 1)
			end
			assert(not Meter.isReady(m), "ready too early")
			Meter.addTime(m, 1.5)
			assert(Meter.isReady(m), "not ready after 150s")
		end,
	},
	{
		"kills and damage add the designed amounts",
		function()
			local m = Meter.new()
			Meter.addKill(m, "Pilot")
			assert(math.abs(m.charge - 10) < 1e-6)
			Meter.addKill(m, "Bot")
			assert(math.abs(m.charge - 14) < 1e-6)
			Meter.addKill(m, "WarMachine")
			assert(math.abs(m.charge - 34) < 1e-6)
			Meter.addDamage(m, 100, "Pilot")
			assert(math.abs(m.charge - 39) < 1e-6)
			Meter.addDamage(m, 100, "Bot")
			assert(math.abs(m.charge - 41) < 1e-6)
		end,
	},
	{
		"charge is capped and consume works once",
		function()
			local m = Meter.new()
			for _ = 1, 30 do
				Meter.addKill(m, "Pilot")
			end
			assert(m.charge == 100)
			assert(Meter.consume(m) == true)
			assert(m.charge == 0)
			assert(Meter.consume(m) == false)
		end,
	},
	{
		"negative and NaN input is ignored",
		function()
			local m = Meter.new()
			Meter.addDamage(m, -500, "Pilot")
			Meter.addDamage(m, 0 / 0, "Pilot")
			Meter.addTime(m, -10)
			assert(m.charge == 0)
		end,
	},
}
