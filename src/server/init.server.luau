--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MapData"))
local MapBuilder = require(script:WaitForChild("MapBuilder"))

MapBuilder.build(MapData.gym)

-- Anyone who spawned before the map existed (common in Studio play tests) gets a fresh character.
for _, player in Players:GetPlayers() do
	if player.Character then
		task.spawn(function()
			player:LoadCharacterAsync()
		end)
	end
end
