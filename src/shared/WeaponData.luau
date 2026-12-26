--!strict
-- Original names on purpose: never copy weapon names from other games.
-- Each weapon has one clear job, and every input type gets something it is good with.
export type Weapon = {
	damage: number, -- per pellet
	pellets: number,
	headMultiplier: number,
	rpm: number,
	magazine: number,
	falloffStart: number, -- studs
	falloffEnd: number,
	minDamageScale: number,
	range: number,
}

local weapons: { [string]: Weapon } = {
	Vector = {
		damage = 14,
		pellets = 1,
		headMultiplier = 1.4,
		rpm = 600,
		magazine = 30,
		falloffStart = 90,
		falloffEnd = 200,
		minDamageScale = 0.65,
		range = 400,
	},
	Wasp = {
		damage = 11,
		pellets = 1,
		headMultiplier = 1.3,
		rpm = 850,
		magazine = 32,
		falloffStart = 40,
		falloffEnd = 100,
		minDamageScale = 0.5,
		range = 250,
	},
	Breaker = {
		damage = 12,
		pellets = 8,
		headMultiplier = 1.2,
		rpm = 80,
		magazine = 6,
		falloffStart = 20,
		falloffEnd = 60,
		minDamageScale = 0.25,
		range = 100,
	},
	Longshot = {
		damage = 70,
		pellets = 1,
		headMultiplier = 1.6,
		rpm = 50,
		magazine = 5,
		falloffStart = 500,
		falloffEnd = 600,
		minDamageScale = 0.9,
		range = 1000,
	},
}

return weapons
