local Logic = require("../../src/shared/MovementLogic")
local Config = require("../../src/shared/MovementConfig")

local DT = 1 / 60

local function input(over)
	local i = { wishX = 0, wishZ = 0, jumpPressed = false, crouchHeld = false }
	for k, v in over or {} do
		i[k] = v
	end
	return i
end

local function ground(vx, vz)
	return { grounded = true, velX = vx, velZ = vz }
end

local function air(vx, vz, wall)
	local s = { grounded = false, velX = vx, velZ = vz }
	if wall then
		s.wallNx, s.wallNz, s.wallId = wall.nx, wall.nz, wall.id
	end
	return s
end

local function speed(state)
	return math.sqrt(state.vx ^ 2 + state.vz ^ 2)
end

-- Put a fresh state on the ground, running along -Z.
local function running()
	local s = Logic.new(Config)
	s = Logic.step(s, input(), ground(0, -Config.sprintSpeed), DT, Config)
	s = Logic.step(s, input(), ground(0, -Config.sprintSpeed), DT, Config)
	return s
end

local function airborne()
	local s = running()
	s = Logic.step(s, input({ jumpPressed = true }), ground(0, -Config.sprintSpeed), DT, Config)
	for _ = 1, 20 do -- leave the jump lock
		s = Logic.step(s, input(), air(s.vx, s.vz), DT, Config)
	end
	return s
end

local LEFT = { nx = 1, nz = 0, id = "left" }
local RIGHT = { nx = -1, nz = 0, id = "right" }

return {
	{
		"normal running leaves the humanoid in control",
		function()
			local _, out = Logic.step(running(), input(), ground(0, -24), DT, Config)
			assert(out.override == false)
		end,
	},
	{
		"sliding boosts speed once per cooldown",
		function()
			local s = running()
			s = Logic.step(s, input({ crouchHeld = true }), ground(0, -24), DT, Config)
			assert(s.mode == "Slide" and speed(s) > 35, "no boost")
			s = Logic.step(s, input(), ground(s.vx, s.vz), DT, Config) -- release
			local before = speed(s)
			s = Logic.step(s, input({ crouchHeld = true }), ground(s.vx, s.vz), DT, Config)
			assert(s.mode == "Slide" and speed(s) <= before, "boosted again during cooldown")
		end,
	},
	{
		"slide hop keeps momentum through the jump and the landing frame",
		function()
			local s = running()
			s = Logic.step(s, input({ crouchHeld = true }), ground(0, -24), DT, Config)
			local slideSpeed = speed(s)
			local out
			s, out = Logic.step(s, input({ jumpPressed = true, crouchHeld = true }), ground(s.vx, s.vz), DT, Config)
			assert(out.jumped and s.mode == "Air")
			for _ = 1, 30 do
				s = Logic.step(s, input(), air(s.vx, s.vz), DT, Config)
			end
			s = Logic.step(s, input(), ground(s.vx, s.vz), DT, Config)
			assert(speed(s) >= slideSpeed - 1, `lost momentum: {speed(s)} < {slideSpeed}`)
		end,
	},
	{
		"chained slide hops cannot build unlimited speed",
		function()
			local s = running()
			local top = 0
			for _ = 1, 20 do
				s = Logic.step(s, input({ crouchHeld = true }), ground(s.vx, s.vz), DT, Config)
				s = Logic.step(s, input({ jumpPressed = true, crouchHeld = true }), ground(s.vx, s.vz), DT, Config)
				for _ = 1, 30 do
					s = Logic.step(s, input(), air(s.vx, s.vz), DT, Config)
				end
				top = math.max(top, speed(s))
			end
			assert(top <= Config.maxSpeed, `top speed {top}`)
			assert(top < Config.sprintSpeed + Config.slideBoost * 2, `hops stack too much: {top}`)
		end,
	},
	{
		"only one double jump until landing",
		function()
			local s = airborne()
			local out
			s, out = Logic.step(s, input({ jumpPressed = true }), air(s.vx, s.vz), DT, Config)
			assert(out.jumped, "double jump missing")
			s, out = Logic.step(s, input({ jumpPressed = true }), air(s.vx, s.vz), DT, Config)
			assert(not out.jumped, "triple jump happened")
			for _ = 1, 20 do
				s = Logic.step(s, input(), air(s.vx, s.vz), DT, Config)
			end
			s = Logic.step(s, input(), ground(s.vx, s.vz), DT, Config)
			assert(s.airJumps == Config.airJumps)
		end,
	},
	{
		"coyote jump does not use up the double jump",
		function()
			local s = running()
			s = Logic.step(s, input(), air(0, -24), DT, Config)
			local out
			s, out = Logic.step(s, input({ jumpPressed = true }), air(0, -24), DT, Config)
			assert(out.jumped and s.airJumps == Config.airJumps)
		end,
	},
	{
		"wall run starts, ends on time, and the same wall cannot be re-caught",
		function()
			local s = airborne()
			s = Logic.step(s, input(), air(s.vx, s.vz, LEFT), DT, Config)
			assert(s.mode == "WallRun", s.mode)
			local frames = 0
			while s.mode == "WallRun" and frames < 600 do
				s = Logic.step(s, input(), air(s.vx, s.vz, LEFT), DT, Config)
				frames += 1
			end
			assert(math.abs(frames * DT - Config.wallMaxTime) < 0.05, `ran {frames * DT}s`)
			s = Logic.step(s, input(), air(s.vx, s.vz, LEFT), DT, Config)
			assert(s.mode == "Air", "re-caught the same wall")
			s = Logic.step(s, input(), air(s.vx, s.vz, RIGHT), DT, Config)
			assert(s.mode == "WallRun", "other wall should work")
		end,
	},
	{
		"wall jump pushes away and restores the double jump",
		function()
			local s = airborne()
			s = Logic.step(s, input({ jumpPressed = true }), air(s.vx, s.vz), DT, Config)
			for _ = 1, 20 do
				s = Logic.step(s, input(), air(s.vx, s.vz), DT, Config)
			end
			s = Logic.step(s, input(), air(s.vx, s.vz, LEFT), DT, Config)
			local out
			s, out = Logic.step(s, input({ jumpPressed = true }), air(s.vx, s.vz, LEFT), DT, Config)
			assert(out.jumped and s.mode == "Air")
			assert(s.vx > 20, `pushed only {s.vx}`)
			assert(s.airJumps == Config.airJumps)
		end,
	},
	{
		"bouncing between two walls cannot build unlimited speed",
		function()
			local s = airborne()
			local top = 0
			for n = 1, 20 do
				local wall = if n % 2 == 0 then LEFT else RIGHT
				for _ = 1, 20 do
					s = Logic.step(s, input(), air(s.vx, s.vz), DT, Config)
				end
				s = Logic.step(s, input(), air(s.vx, s.vz, wall), DT, Config)
				assert(s.mode == "WallRun", `hop {n}: {s.mode}`)
				s = Logic.step(s, input({ jumpPressed = true }), air(s.vx, s.vz, wall), DT, Config)
				top = math.max(top, speed(s))
			end
			assert(top < 50, `top speed {top}`)
		end,
	},
	{
		"hitting a wall head on removes stored momentum",
		function()
			local s = airborne()
			s = Logic.step(s, input(), air(0, 0), DT, Config)
			assert(speed(s) < 1, `kept {speed(s)}`)
		end,
	},
	{
		"holding forward in the air cannot speed you up past the strafe limit",
		function()
			local s = Logic.new(Config)
			for _ = 1, 300 do
				s = Logic.step(s, input({ wishZ = -1 }), air(s.vx, s.vz), DT, Config)
			end
			assert(speed(s) <= Config.airWishSpeed + 0.01, `{speed(s)}`)
		end,
	},
	{
		"random input never breaks the speed cap or produces NaN",
		function()
			local rng = 12345
			local function random()
				rng = (rng * 1103515245 + 12345) % 2147483648
				return rng / 2147483648
			end
			local s = Logic.new(Config)
			for _ = 1, 20000 do
				local angle = random() * math.pi * 2
				local i = input({
					wishX = math.cos(angle),
					wishZ = math.sin(angle),
					jumpPressed = random() < 0.1,
					crouchHeld = random() < 0.3,
				})
				local wall = if random() < 0.3 then (if random() < 0.5 then LEFT else RIGHT) else nil
				local sensors = if random() < 0.4 then ground(s.vx, s.vz) else air(s.vx, s.vz, wall)
				local out
				s, out = Logic.step(s, i, sensors, DT, Config)
				assert(speed(s) <= Config.maxSpeed + 0.01, `speed {speed(s)}`)
				assert(out.vx == out.vx and out.vz == out.vz, "NaN")
			end
		end,
	},
}
