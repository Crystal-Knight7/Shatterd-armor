--!strict
-- Server-side combat rules. The client is never trusted with damage or fire rate.
local CombatMath = {}

export type FalloffStats = {
	damage: number,
	headMultiplier: number,
	falloffStart: number,
	falloffEnd: number,
	minDamageScale: number,
	range: number,
}

export type Bucket = { tokens: number, last: number }

function CombatMath.damageAt(weapon: FalloffStats, distance: number, headshot: boolean): number
	-- "not (distance >= 0)" also rejects NaN sent by an exploiter.
	if not (distance >= 0) or distance > weapon.range then
		return 0
	end
	local alpha =
		math.clamp((distance - weapon.falloffStart) / (weapon.falloffEnd - weapon.falloffStart), 0, 1)
	local damage = weapon.damage * (1 - alpha * (1 - weapon.minDamageScale))
	if headshot then
		damage *= weapon.headMultiplier
	end
	return damage
end

-- Token bucket. It allows a few shots that arrive bunched together by network lag,
-- but never a higher average fire rate than the weapon has.
function CombatMath.newBucket(now: number, capacity: number): Bucket
	return { tokens = capacity, last = now }
end

function CombatMath.tryFire(bucket: Bucket, now: number, rpm: number, capacity: number): boolean
	local elapsed = math.max(0, now - bucket.last)
	bucket.last = math.max(bucket.last, now)
	bucket.tokens = math.min(capacity, bucket.tokens + elapsed * rpm / 60)
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

-- Seconds to kill when every shot (and every pellet) hits.
function CombatMath.timeToKill(damagePerShot: number, rpm: number, health: number): number
	local shots = math.ceil(health / damagePerShot - 1e-9)
	return (shots - 1) * 60 / rpm
end

return CombatMath
