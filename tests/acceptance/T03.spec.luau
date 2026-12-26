-- Server check on a client's shot. Module: src/shared/ShotRules.luau
-- validate(serverPosition, claimedOrigin, direction) with vectors as {x, y, z}.
local ShotRules = require("../../src/shared/ShotRules")

local pos = { 0, 5, 0 }

return {
	{
		"an honest shot passes",
		function()
			assert(ShotRules.validate(pos, { 0, 6.5, 0 }, { 0, 0, -1 }) == true)
		end,
	},
	{
		"an origin more than 8 studs from the character is rejected",
		function()
			assert(ShotRules.validate(pos, { 9, 5, 0 }, { 0, 0, -1 }) == false)
		end,
	},
	{
		"a direction that is not a unit vector is rejected",
		function()
			assert(ShotRules.validate(pos, pos, { 0, 0, -50 }) == false)
			assert(ShotRules.validate(pos, pos, { 0, 0, 0 }) == false)
		end,
	},
	{
		"NaN, infinity and wrong types are rejected without errors",
		function()
			assert(ShotRules.validate(pos, { 0 / 0, 5, 0 }, { 0, 0, -1 }) == false)
			assert(ShotRules.validate(pos, pos, { math.huge, 0, 0 }) == false)
			assert(ShotRules.validate(pos, "hi", { 0, 0, -1 }) == false)
			assert(ShotRules.validate(pos, pos, nil) == false)
			assert(ShotRules.validate(pos, { 1, 2 }, { 0, 0, -1 }) == false)
		end,
	},
}
