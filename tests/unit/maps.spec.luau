local Maps = require("../../src/shared/MapData")
local Logic = require("../../src/shared/MovementLogic")
local Config = require("../../src/shared/MovementConfig")

local GRAVITY = 196.2 -- Roblox default workspace gravity

local function top(block)
	return block.pos[2] + block.size[2] / 2
end

local function find(map, name)
	for _, b in map.blocks do
		if b.name == name then
			return b
		end
	end
	error("missing block " .. name)
end

return {
	{
		"block names are unique and sizes are positive",
		function()
			for mapName, map in Maps do
				local seen = {}
				for _, b in map.blocks do
					assert(not seen[b.name], `{mapName}: duplicate {b.name}`)
					seen[b.name] = true
					assert(b.size[1] > 0 and b.size[2] > 0 and b.size[3] > 0, `{mapName}: {b.name}`)
				end
				assert(#map.spawns >= 2, `{mapName}: needs spawns`)
			end
		end,
	},
	{
		"runnable walls are tall and long enough to run on",
		function()
			for mapName, map in Maps do
				for _, b in map.blocks do
					if b.wallrun then
						assert(b.size[2] >= 12, `{mapName}: {b.name} too low`)
						assert(math.max(b.size[1], b.size[3]) >= 30, `{mapName}: {b.name} too short`)
					end
				end
			end
		end,
	},
	{
		"gym ledges can be reached with a double jump",
		function()
			local reach = 2 * Config.jumpVelocity ^ 2 / (2 * GRAVITY)
			assert(top(find(Maps.gym, "LedgeLow")) <= reach)
			assert(top(find(Maps.gym, "LedgeHigh")) <= reach)
		end,
	},
	{
		"a wall jump crosses the gym corridor before dropping 6 studs",
		function()
			local left, right = find(Maps.gym, "WallLeft"), find(Maps.gym, "WallRight")
			local gap = (right.pos[1] - right.size[1] / 2) - (left.pos[1] + left.size[1] / 2)
			local dt = 1 / 60
			local s = Logic.new(Config)
			s.mode, s.vz, s.overriding, s.wallId = "WallRun", -Config.wallRunSpeed, true, "left"
			local x, y, vy = 1, 0, 0
			local out
			s, out = Logic.step(
				s,
				{ wishX = 0, wishZ = 0, jumpPressed = true, crouchHeld = false },
				{ grounded = false, velX = 0, velZ = s.vz, wallNx = 1, wallNz = 0, wallId = "left" },
				dt,
				Config
			)
			assert(out.jumped, "no wall jump")
			vy = out.setY
			local frames = 0
			while x < gap - 1 and frames < 120 do
				x += s.vx * dt
				vy -= GRAVITY * dt
				y += vy * dt
				s = Logic.step(
					s,
					{ wishX = 0, wishZ = 0, jumpPressed = false, crouchHeld = false },
					{ grounded = false, velX = s.vx, velZ = s.vz },
					dt,
					Config
				)
				frames += 1
			end
			assert(x >= gap - 1, "never crossed")
			assert(y > -6, `dropped {-y} studs`)
		end,
	},
}
