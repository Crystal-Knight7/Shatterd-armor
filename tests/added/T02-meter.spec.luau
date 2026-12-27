-- War machine meter: extra cases beyond the acceptance spec.
local Meter = require("../../src/shared/WarMachineMeter")

return {
	{
		"config numbers match the design doc",
		function()
			local m = Meter.new()
			-- 150 s alone fills the meter: 150 s of addTime must reach the cap
			for _ = 1, 150 do
				Meter.addTime(m, 1)
			end
			assert(Meter.isReady(m), "150 s should be enough")
			assert(m.charge == 100, "charge must be capped at 100")
		end,
	},
	{
		"each kill kind adds the designed amount",
		function()
			local m = Meter.new()
			Meter.addKill(m, "Pilot")
			assert(math.abs(m.charge - 10) < 1e-6)
			Meter.addKill(m, "Bot")
			assert(math.abs(m.charge - 14) < 1e-6)
			Meter.addKill(m, "WarMachine")
			assert(math.abs(m.charge - 34) < 1e-6)
		end,
	},
	{
		"consume does not touch a partial meter",
		function()
			local m = Meter.new()
			Meter.addTime(m, 60)
			assert(Meter.consume(m) == false)
			assert(math.abs(m.charge - 40) < 1e-6, "partial meter must be preserved")
		end,
	},
}
