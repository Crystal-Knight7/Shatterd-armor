-- War machine stats. Module: src/shared/WarMachineData.luau
-- Returns { [name]: { chassis = "Walker" | "Tank" | "Hover", health, speed, role } }
local Data = require("../../src/shared/WarMachineData")

local BORROWED = { "ion", "scorch", "northstar", "ronin", "tone", "legion", "monarch" }

return {
	{
		"at least three machines, including a walker and a tank",
		function()
			local count, chassis = 0, {}
			for _, m in Data do
				count += 1
				chassis[m.chassis] = true
			end
			assert(count >= 3 and chassis.Walker and chassis.Tank)
		end,
	},
	{
		"stats stay inside the design limits",
		function()
			for name, m in Data do
				assert(m.health >= 1500 and m.health <= 6000, `{name} health`)
				assert(m.speed >= 14 and m.speed < 24, `{name} speed must be below pilot sprint`)
				assert(type(m.role) == "string" and #m.role > 0, `{name} role`)
			end
		end,
	},
	{
		"no machine is at least as tough and as fast as another one",
		function()
			for a, ma in Data do
				for b, mb in Data do
					if a ~= b then
						assert(not (ma.health >= mb.health and ma.speed >= mb.speed), `{a} dominates {b}`)
					end
				end
			end
		end,
	},
	{
		"names are original",
		function()
			for name in Data do
				assert(not table.find(BORROWED, string.lower(name)), `{name} is a Titanfall name`)
			end
		end,
	},
}
