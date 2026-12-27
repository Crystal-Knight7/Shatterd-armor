--!strict
-- War machine call meter: 0 to 100, full from time alone in 150 s.
-- The server owns the meter; the client only displays it.
local Config: {
	maxCharge: number,
	fillSeconds: number,
	killCharge: { [string]: number },
	damageCharge: { [string]: number },
} =
	{
		maxCharge = 100,
		fillSeconds = 150,
		killCharge = {
			Pilot = 10,
			Bot = 4,
			WarMachine = 20,
		},
		damageCharge = {
			Pilot = 0.05, -- per point of damage against a player
			Bot = 0.02, -- per point of damage against a bot
		},
	}

export type Meter = {
	charge: number,
}

export type KillKind = "Pilot" | "Bot" | "WarMachine"

export type DamageTarget = "Pilot" | "Bot"

local Meter = {}

function Meter.new(): Meter
	return { charge = 0 }
end

-- Rejects negative and NaN input: not (x > 0) is false for both.
local function add(m: Meter, delta: number)
	if not (delta > 0) then
		return
	end
	m.charge = math.min(Config.maxCharge, m.charge + delta)
end

function Meter.addTime(m: Meter, seconds: number)
	add(m, seconds * Config.maxCharge / Config.fillSeconds)
end

function Meter.addKill(m: Meter, kind: KillKind)
	add(m, Config.killCharge[kind])
end

function Meter.addDamage(m: Meter, amount: number, target: DamageTarget)
	add(m, amount * Config.damageCharge[target])
end

function Meter.isReady(m: Meter): boolean
	return m.charge >= Config.maxCharge
end

function Meter.consume(m: Meter): boolean
	if not Meter.isReady(m) then
		return false
	end
	m.charge = 0
	return true
end

return Meter
