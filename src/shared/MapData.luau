--!strict
-- Maps are data, so a text model can build and review them, and tests can check them.
-- size and pos are {x, y, z} in studs. wallrun = true marks a runnable wall.
export type Block = {
	name: string, -- must be unique
	size: { number },
	pos: { number },
	color: { number },
	wallrun: boolean?,
}

export type Map = { blocks: { Block }, spawns: { { number } } }

local gym: Map = {
	blocks = {
		{ name = "Floor", size = { 300, 4, 300 }, pos = { 0, -2, 0 }, color = { 90, 94, 100 } },
		-- Wall-run corridor: walls are 18 studs apart (inner faces) so you can hop between them.
		{
			name = "WallLeft",
			size = { 2, 30, 90 },
			pos = { -10, 15, -60 },
			color = { 60, 140, 200 },
			wallrun = true,
		},
		{
			name = "WallRight",
			size = { 2, 30, 90 },
			pos = { 10, 15, -60 },
			color = { 220, 140, 60 },
			wallrun = true,
		},
		-- Ledges to chain wall runs onto.
		{ name = "LedgeLow", size = { 20, 2, 20 }, pos = { 40, 6, -40 }, color = { 150, 150, 160 } },
		{ name = "LedgeHigh", size = { 20, 2, 20 }, pos = { 40, 11, -75 }, color = { 150, 150, 160 } },
		{ name = "CoverA", size = { 14, 6, 2 }, pos = { -45, 3, 20 }, color = { 120, 100, 80 } },
		{ name = "CoverB", size = { 2, 6, 14 }, pos = { 45, 3, 30 }, color = { 120, 100, 80 } },
	},
	spawns = { { 0, 1, 40 }, { -12, 1, 40 }, { 12, 1, 40 } },
}

return { gym = gym }
