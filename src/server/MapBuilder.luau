--!strict
local MapBuilder = {}

local function vec(t: { number }): Vector3
	return Vector3.new(t[1], t[2], t[3])
end

function MapBuilder.build(map: {
	blocks: { { name: string, size: { number }, pos: { number }, color: { number }, wallrun: boolean? } },
	spawns: { { number } },
}): Folder
	local old = workspace:FindFirstChild("Map")
	if old then
		old:Destroy()
	end
	-- The default template baseplate would overlap our floor.
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = "Map"

	for _, block in map.blocks do
		local part = Instance.new("Part")
		part.Name = block.name
		part.Size = vec(block.size)
		part.Position = vec(block.pos)
		part.Color = Color3.fromRGB(block.color[1], block.color[2], block.color[3])
		part.Anchored = true
		part:SetAttribute("WallRunnable", block.wallrun == true)
		part.Parent = folder
	end

	for index, position in map.spawns do
		local spawnPoint = Instance.new("SpawnLocation")
		spawnPoint.Name = "Spawn" .. index
		spawnPoint.Size = Vector3.new(8, 1, 8)
		spawnPoint.Position = vec(position)
		spawnPoint.Anchored = true
		spawnPoint.Transparency = 0.6
		spawnPoint.Parent = folder
	end

	folder.Parent = workspace
	return folder
end

return MapBuilder
