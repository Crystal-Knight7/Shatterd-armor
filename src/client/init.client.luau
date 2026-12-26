--!strict
-- Gathers input and sensors, runs the pure MovementLogic, applies the result.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("Shared")
local MovementLogic = require(shared:WaitForChild("MovementLogic"))
local Config = require(shared:WaitForChild("MovementConfig"))

local WALL_REACH = 3.5

local player = Players.LocalPlayer
local state = MovementLogic.new(Config)

local crouchHeld = false
local jumpQueued = false
local wallNormal: Vector3? = nil -- normal of the wall from the previous frame
local lastJumpRequest = 0

-- JumpRequest repeats while the button is held; only a fresh press counts.
UserInputService.JumpRequest:Connect(function()
	local now = os.clock()
	if now - lastJumpRequest > 0.1 then
		jumpQueued = true
	end
	lastJumpRequest = now
end)

ContextActionService:BindAction("Slide", function(_, inputState: Enum.UserInputState)
	crouchHeld = inputState == Enum.UserInputState.Begin
	return Enum.ContextActionResult.Pass
end, true, Enum.KeyCode.C, Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonB)
ContextActionService:SetTitle("Slide", "Slide")

local gui = Instance.new("ScreenGui")
gui.Name = "MovementDebug"
gui.ResetOnSpawn = false
local label = Instance.new("TextLabel")
label.Size = UDim2.fromOffset(220, 28)
label.Position = UDim2.new(0.5, -110, 1, -120)
label.BackgroundTransparency = 0.4
label.BackgroundColor3 = Color3.new(0, 0, 0)
label.TextColor3 = Color3.new(1, 1, 1)
label.TextSize = 16
label.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

local function findWall(character: Model, root: BasePart): (Vector3?, Instance?)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local right = root.CFrame.RightVector
	local directions = { right, -right }
	-- Keep hold of the current wall even when the player turns to look around.
	if wallNormal then
		table.insert(directions, 1, -wallNormal)
	end
	for _, direction in directions do
		local hit = workspace:Raycast(root.Position, direction * WALL_REACH, params)
		if hit and hit.Instance:GetAttribute("WallRunnable") and math.abs(hit.Normal.Y) < 0.2 then
			return hit.Normal, hit.Instance
		end
	end
	return nil, nil
end

local function onCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	state = MovementLogic.new(Config)
	wallNormal = nil
	humanoid.UseJumpPower = true
	humanoid.JumpPower = Config.jumpVelocity
	humanoid.WalkSpeed = Config.sprintSpeed
end

player.CharacterAdded:Connect(onCharacter)
if player.Character then
	onCharacter(player.Character)
end

RunService.PreSimulation:Connect(function(dt: number)
	local jumpPressed = jumpQueued
	jumpQueued = false

	local character = player.Character
	if not character then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end

	local velocity = root.AssemblyLinearVelocity
	local wish = humanoid.MoveDirection
	local normal, wall = findWall(character, root)
	wallNormal = normal

	local output
	state, output = MovementLogic.step(state, {
		wishX = wish.X,
		wishZ = wish.Z,
		jumpPressed = jumpPressed,
		crouchHeld = crouchHeld,
	}, {
		grounded = humanoid.FloorMaterial ~= Enum.Material.Air,
		velX = velocity.X,
		velZ = velocity.Z,
		wallNx = if normal then normal.X else nil,
		wallNz = if normal then normal.Z else nil,
		wallId = wall,
	}, dt, Config)

	if output.jumped then
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end
	if output.override or output.setY then
		local y = output.setY or velocity.Y
		local x = if output.override then output.vx else velocity.X
		local z = if output.override then output.vz else velocity.Z
		root.AssemblyLinearVelocity = Vector3.new(x, y, z)
	end

	humanoid.CameraOffset = if state.mode == "Slide" then Vector3.new(0, -1.5, 0) else Vector3.zero
	label.Text =
		string.format("%s   %d studs/s", state.mode, math.floor(math.sqrt(output.vx ^ 2 + output.vz ^ 2)))
end)
