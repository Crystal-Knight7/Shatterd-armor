--!strict
-- Pure movement state machine. No Roblox APIs, so it runs in tests (lune) and in game.
-- The client gathers input and sensors, calls step(), and applies the output.

export type Mode = "Ground" | "Air" | "Slide" | "WallRun"

export type Config = {
	sprintSpeed: number,
	jumpVelocity: number,
	airJumps: number,
	coyoteTime: number,
	jumpLockTime: number,
	airAccel: number,
	airWishSpeed: number,
	maxSpeed: number,
	groundFriction: number,
	slideMinSpeed: number,
	slideExitSpeed: number,
	slideBoost: number,
	slideBoostCooldown: number,
	slideFriction: number,
	wallMinSpeed: number,
	wallRunSpeed: number,
	wallMaxTime: number,
	wallSink: number,
	wallJumpPush: number,
	collisionRatio: number,
}

export type State = {
	mode: Mode,
	vx: number,
	vz: number,
	airJumps: number,
	sinceGround: number,
	jumpLock: number,
	wallTime: number,
	wallId: any,
	lastWallId: any,
	slideCooldown: number,
	crouchWasHeld: boolean,
	overriding: boolean,
}

export type Input = {
	wishX: number, -- unit world-space move direction, or 0,0
	wishZ: number,
	jumpPressed: boolean, -- true only on the frame the button goes down
	crouchHeld: boolean,
}

export type Sensors = {
	grounded: boolean,
	velX: number, -- measured horizontal velocity
	velZ: number,
	wallNx: number?, -- horizontal normal of a runnable wall beside us, pointing away from it
	wallNz: number?,
	wallId: any,
}

export type Output = {
	override: boolean, -- if true, write vx/vz to the character
	vx: number,
	vz: number,
	setY: number?, -- if set, write this vertical velocity
	jumped: boolean,
}

local MovementLogic = {}

local function length(x: number, z: number): number
	return math.sqrt(x * x + z * z)
end

local function withSpeed(x: number, z: number, speed: number): (number, number)
	local current = length(x, z)
	if current < 1e-6 then
		return 0, 0
	end
	return x / current * speed, z / current * speed
end

function MovementLogic.new(cfg: Config): State
	return {
		mode = "Air",
		vx = 0,
		vz = 0,
		airJumps = cfg.airJumps,
		sinceGround = math.huge,
		jumpLock = 0,
		wallTime = 0,
		wallId = nil,
		lastWallId = nil,
		slideCooldown = 0,
		crouchWasHeld = false,
		overriding = false,
	}
end

-- Velocity along a wall: drop the part pointing into or out of it, keep at least minSpeed.
-- Only the along-wall speed carries over, so wall jumps cannot stack speed forever.
local function alongWall(vx: number, vz: number, nx: number, nz: number, minSpeed: number): (number, number)
	local dot = vx * nx + vz * nz
	local ax, az = vx - nx * dot, vz - nz * dot
	local tangent = length(ax, az)
	if tangent < 1e-3 then
		ax, az = -nz, nx
	end
	return withSpeed(ax, az, math.max(tangent, minSpeed))
end

function MovementLogic.step(
	state: State,
	input: Input,
	sensors: Sensors,
	dt: number,
	cfg: Config
): (State, Output)
	local s: State = table.clone(state)
	local out: Output = { override = false, vx = 0, vz = 0, setY = nil, jumped = false }

	s.slideCooldown = math.max(0, s.slideCooldown - dt)
	s.jumpLock = math.max(0, s.jumpLock - dt)
	local grounded = sensors.grounded and s.jumpLock <= 0
	local crouchPressed = input.crouchHeld and not s.crouchWasHeld
	s.crouchWasHeld = input.crouchHeld

	-- Stored momentum must give way to reality when we run into something.
	local measured = length(sensors.velX, sensors.velZ)
	if not s.overriding or measured < length(s.vx, s.vz) * cfg.collisionRatio then
		s.vx, s.vz = sensors.velX, sensors.velZ
	end

	local function jump()
		out.setY = cfg.jumpVelocity
		out.jumped = true
		s.jumpLock = cfg.jumpLockTime
		s.sinceGround = math.huge
		s.mode = "Air"
	end

	local function leaveWall()
		s.lastWallId = s.wallId
		s.wallId = nil
		s.mode = "Air"
	end

	local override = true

	if grounded then
		local landing = s.mode == "Air" or s.mode == "WallRun"
		s.airJumps = cfg.airJumps
		s.sinceGround = 0
		s.lastWallId = nil
		s.wallId = nil
		s.wallTime = 0

		local speed = length(s.vx, s.vz)
		if s.mode == "Slide" then
			if not input.crouchHeld or speed < cfg.slideExitSpeed then
				s.mode = "Ground"
			end
		elseif (crouchPressed or (landing and input.crouchHeld)) and speed >= cfg.slideMinSpeed then
			s.mode = "Slide"
			if s.slideCooldown <= 0 then
				-- The boost lifts you up to a ceiling; it never adds to speed above it.
				local ceiling = math.max(speed, cfg.sprintSpeed + cfg.slideBoost)
				s.vx, s.vz = withSpeed(s.vx, s.vz, math.min(speed + cfg.slideBoost, ceiling))
				s.slideCooldown = cfg.slideBoostCooldown
			end
		else
			s.mode = "Ground"
		end

		speed = length(s.vx, s.vz)
		if s.mode == "Slide" then
			s.vx, s.vz = withSpeed(s.vx, s.vz, math.max(0, speed - cfg.slideFriction * dt))
		elseif speed > cfg.sprintSpeed + 0.5 then
			-- Extra momentum: no friction on the landing frame, which is the bunny-hop window.
			if not landing then
				local slowed = math.max(cfg.sprintSpeed, speed - cfg.groundFriction * dt)
				s.vx, s.vz = withSpeed(s.vx, s.vz, slowed)
			end
		else
			override = false
		end

		if input.jumpPressed then
			jump()
			override = true
		end
	else
		s.sinceGround += dt
		if s.mode == "Ground" or s.mode == "Slide" then
			s.mode = "Air"
		end

		local nx, nz = sensors.wallNx, sensors.wallNz

		if s.mode == "WallRun" then
			if nx == nil or nz == nil or sensors.wallId ~= s.wallId or s.wallTime >= cfg.wallMaxTime then
				leaveWall()
			elseif input.jumpPressed then
				local ax, az = alongWall(s.vx, s.vz, nx, nz, cfg.wallRunSpeed)
				s.vx, s.vz = ax + nx * cfg.wallJumpPush, az + nz * cfg.wallJumpPush
				s.airJumps = cfg.airJumps
				leaveWall()
				jump()
			else
				s.wallTime += dt
				s.vx, s.vz = alongWall(s.vx, s.vz, nx, nz, cfg.wallRunSpeed)
				out.setY = -cfg.wallSink * math.min(1, s.wallTime / cfg.wallMaxTime)
			end
		end

		-- Not an elseif: a wall run that just ended still gets air control this frame.
		if s.mode == "Air" and not out.jumped then
			local speed = length(s.vx, s.vz)
			if
				nx ~= nil
				and nz ~= nil
				and sensors.wallId ~= s.lastWallId
				and s.jumpLock <= 0
				and speed >= cfg.wallMinSpeed
			then
				s.mode = "WallRun"
				s.wallId = sensors.wallId
				s.wallTime = 0
				s.airJumps = cfg.airJumps
				s.vx, s.vz = alongWall(s.vx, s.vz, nx, nz, cfg.wallRunSpeed)
				out.setY = 0
			elseif input.jumpPressed and s.sinceGround <= cfg.coyoteTime then
				jump()
			elseif input.jumpPressed and s.airJumps > 0 then
				s.airJumps -= 1
				if length(input.wishX, input.wishZ) > 0 then
					local keep = math.max(speed, cfg.sprintSpeed)
					s.vx, s.vz = withSpeed(input.wishX, input.wishZ, keep)
				end
				jump()
			else
				local current = s.vx * input.wishX + s.vz * input.wishZ
				local room = cfg.airWishSpeed - current
				if room > 0 then
					local add = math.min(cfg.airAccel * dt, room)
					s.vx += input.wishX * add
					s.vz += input.wishZ * add
				end
			end
		end
	end

	if length(s.vx, s.vz) > cfg.maxSpeed then
		s.vx, s.vz = withSpeed(s.vx, s.vz, cfg.maxSpeed)
	end

	s.overriding = override
	out.override = override
	out.vx, out.vz = s.vx, s.vz
	return s, out
end

return MovementLogic
