--!strict
-- Every movement number lives here. Units: studs and seconds.
-- Change one value at a time, then playtest. Tests in tests/unit must still pass.
return {
	sprintSpeed = 24, -- auto-sprint: this is the normal run speed
	jumpVelocity = 50, -- used by ground, double and wall jumps
	airJumps = 1,
	coyoteTime = 0.1,
	jumpLockTime = 0.2, -- ignore the ground sensor just after a jump

	airAccel = 80,
	airWishSpeed = 18, -- air strafing can only push you up to this along the wish direction
	maxSpeed = 70,
	groundFriction = 60, -- how fast extra momentum bleeds off when running

	slideMinSpeed = 20,
	slideExitSpeed = 14,
	slideBoost = 14,
	slideBoostCooldown = 1.5,
	slideFriction = 16,

	wallMinSpeed = 16,
	wallRunSpeed = 34,
	wallMaxTime = 1.75,
	wallSink = 8, -- downward speed reached at the end of a wall run
	wallJumpPush = 28,

	collisionRatio = 0.4, -- real speed below this share of stored speed means we hit something
}
