local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("RunnerConfig"))
local ShopConfig = require(ReplicatedStorage:WaitForChild("ShopConfig"))

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild(Config.RemoteFolderName)
local autoRunControl = remotes:WaitForChild(Config.ControlRemoteName)
local shopRequest = remotes:WaitForChild(ShopConfig.RemoteName)
local shopFeedback = remotes:WaitForChild(ShopConfig.FeedbackRemoteName)
local camera = Workspace.CurrentCamera

local generatedStages = Config.getGeneratedCourse()
local pathSamples = {}
for _, generatedStage in ipairs(generatedStages) do
	for _, sample in ipairs(generatedStage.Samples) do
		table.insert(pathSamples, sample)
	end
end

local controls
task.spawn(function()
	local playerScripts = player:WaitForChild("PlayerScripts")
	local playerModule = playerScripts:WaitForChild("PlayerModule")
	local ok, playerModuleApi = pcall(require, playerModule)
	if ok and playerModuleApi and playerModuleApi.GetControls then
		controls = playerModuleApi:GetControls()
	end
end)

local autoRunEnabled = true
local targetLane = 2
local pauseUntil = 0
local laneInputCooldownUntil = 0
local currencyLabel
local shopStatusLabel
local spinningCollectibles = {}
local spinElapsed = 0

local CAMERA_OFFSET = Vector3.new(0, 11, 23)
local CAMERA_LOOK_AHEAD = 19
local LANE_CORRECTION_STRENGTH = 0.22
local INPUT_COOLDOWN = 0.22

local function createCurrencyHud()
	local playerGui = player:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("RunnerCurrencyHud")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "RunnerCurrencyHud"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = false
	screenGui.Parent = playerGui

	local label = Instance.new("TextLabel")
	label.Name = "CurrencyLabel"
	label.AnchorPoint = Vector2.new(1, 0)
	label.Position = UDim2.new(1, -14, 0, 10)
	label.Size = UDim2.fromOffset(150, 28)
	label.BackgroundTransparency = 0.35
	label.BackgroundColor3 = Color3.fromRGB(20, 28, 45)
	label.BorderSizePixel = 0
	label.Font = Enum.Font.GothamBold
	label.TextSize = 14
	label.TextColor3 = Color3.fromRGB(255, 239, 124)
	label.TextStrokeTransparency = 0.8
	label.TextXAlignment = Enum.TextXAlignment.Right
	label.Text = "$ 0"
	label.Parent = screenGui

	currencyLabel = label

	local shopButton = Instance.new("TextButton")
	shopButton.Name = "ShopButton"
	shopButton.AnchorPoint = Vector2.new(1, 0)
	shopButton.Position = UDim2.new(1, -14, 0, 44)
	shopButton.Size = UDim2.fromOffset(72, 26)
	shopButton.BackgroundColor3 = Color3.fromRGB(255, 205, 74)
	shopButton.BorderSizePixel = 0
	shopButton.Font = Enum.Font.GothamBold
	shopButton.TextSize = 13
	shopButton.TextColor3 = Color3.fromRGB(38, 32, 18)
	shopButton.Text = "Shop"
	shopButton.Parent = screenGui

	local panel = Instance.new("Frame")
	panel.Name = "ShopPanel"
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Position = UDim2.new(1, -14, 0, 76)
	panel.Size = UDim2.fromOffset(300, 292)
	panel.BackgroundColor3 = Color3.fromRGB(25, 32, 50)
	panel.BackgroundTransparency = 0.08
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Parent = screenGui

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.new(1, -18, 0, 28)
	title.Position = UDim2.fromOffset(9, 6)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextSize = 15
	title.TextColor3 = Color3.fromRGB(255, 244, 185)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "Runner Shop"
	title.Parent = panel

	local y = 38
	for _, itemId in ipairs(ShopConfig.Order) do
		local item = ShopConfig.getItem(itemId)
		if item then
			local button = Instance.new("TextButton")
			button.Name = item.Id
			button.Position = UDim2.fromOffset(9, y)
			button.Size = UDim2.new(1, -18, 0, 52)
			button.BackgroundColor3 = Color3.fromRGB(45, 58, 89)
			button.BorderSizePixel = 0
			button.Font = Enum.Font.GothamBold
			button.Text = ""
			button.Parent = panel

			local nameLabel = Instance.new("TextLabel")
			nameLabel.Name = "Name"
			nameLabel.Position = UDim2.fromOffset(8, 5)
			nameLabel.Size = UDim2.new(1, -16, 0, 18)
			nameLabel.BackgroundTransparency = 1
			nameLabel.Font = Enum.Font.GothamBold
			nameLabel.TextSize = 13
			nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
			nameLabel.TextXAlignment = Enum.TextXAlignment.Left
			nameLabel.Text = item.Name .. "  $" .. item.Price
			nameLabel.Parent = button

			local descLabel = Instance.new("TextLabel")
			descLabel.Name = "Description"
			descLabel.Position = UDim2.fromOffset(8, 23)
			descLabel.Size = UDim2.new(1, -16, 0, 24)
			descLabel.BackgroundTransparency = 1
			descLabel.Font = Enum.Font.Gotham
			descLabel.TextSize = 11
			descLabel.TextColor3 = Color3.fromRGB(224, 234, 255)
			descLabel.TextXAlignment = Enum.TextXAlignment.Left
			descLabel.TextYAlignment = Enum.TextYAlignment.Top
			descLabel.TextWrapped = true
			descLabel.Text = item.Description
			descLabel.Parent = button

			button.Activated:Connect(function()
				shopRequest:FireServer(item.Id)
			end)

			y += 58
		end
	end

	local status = Instance.new("TextLabel")
	status.Name = "Status"
	status.Position = UDim2.fromOffset(9, y + 2)
	status.Size = UDim2.new(1, -18, 0, 28)
	status.BackgroundTransparency = 1
	status.Font = Enum.Font.Gotham
	status.TextSize = 12
	status.TextColor3 = Color3.fromRGB(210, 230, 255)
	status.TextXAlignment = Enum.TextXAlignment.Left
	status.TextWrapped = true
	status.Text = "Collect bottles and bananas to spend here."
	status.Parent = panel
	shopStatusLabel = status

	shopButton.Activated:Connect(function()
		panel.Visible = not panel.Visible
	end)
end

local function updateCurrencyHud(value)
	if currencyLabel then
		currencyLabel.Text = "$ " .. tostring(math.floor(value or 0))
	end
end

local function bindCurrencyHud()
	createCurrencyHud()

	local leaderstats = player:WaitForChild("leaderstats", 10)
	local coins = leaderstats and leaderstats:WaitForChild("Coins", 10)
	if not coins then
		updateCurrencyHud(0)
		return
	end

	updateCurrencyHud(coins.Value)
	coins:GetPropertyChangedSignal("Value"):Connect(function()
		updateCurrencyHud(coins.Value)
	end)
end

task.spawn(bindCurrencyHud)

local function addSpinningCollectible(instance)
	if not instance:IsA("Model") then
		return
	end

	local collectibleType = instance:GetAttribute("CollectibleType")
	if collectibleType ~= "WaterBottle" and collectibleType ~= "Banana" then
		return
	end

	spinningCollectibles[instance] = instance:GetPivot()
end

local function bindCollectibleSpinner()
	local stage = Workspace:WaitForChild(Config.ModelName, 20)
	if not stage then
		return
	end

	local collectibles = stage:WaitForChild("Collectibles", 10)
	if not collectibles then
		return
	end

	for _, child in ipairs(collectibles:GetChildren()) do
		addSpinningCollectible(child)
	end

	collectibles.ChildAdded:Connect(addSpinningCollectible)
end

task.spawn(bindCollectibleSpinner)

shopFeedback.OnClientEvent:Connect(function(success, message)
	if not shopStatusLabel then
		return
	end

	shopStatusLabel.TextColor3 = success and Color3.fromRGB(150, 255, 165) or Color3.fromRGB(255, 150, 150)
	shopStatusLabel.Text = message
end)

local function horizontalUnit(vector)
	local flat = Vector3.new(vector.X, 0, vector.Z)
	if flat.Magnitude <= 0.001 then
		return Vector3.new(0, 0, -1)
	end
	return flat.Unit
end

local function closestPathInfo(position)
	local bestIndex = 1
	local bestClosest = pathSamples[1].Position
	local bestDirection = pathSamples[1].Direction
	local bestDistance = math.huge

	for index = 1, #pathSamples - 1 do
		local startPoint = pathSamples[index].Position
		local endPoint = pathSamples[index + 1].Position
		local segment = Vector3.new(endPoint.X - startPoint.X, 0, endPoint.Z - startPoint.Z)
		local toPlayer = Vector3.new(position.X - startPoint.X, 0, position.Z - startPoint.Z)
		local segmentLengthSquared = math.max(segment:Dot(segment), 1)
		local t = math.clamp(toPlayer:Dot(segment) / segmentLengthSquared, 0, 1)
		local closest = startPoint + segment * t
		local distance = (Vector3.new(position.X, 0, position.Z) - Vector3.new(closest.X, 0, closest.Z)).Magnitude

		if distance < bestDistance then
			bestDistance = distance
			bestIndex = index
			bestClosest = closest
			bestDirection = horizontalUnit(endPoint - startPoint)
		end
	end

	local right = bestDirection:Cross(Vector3.yAxis).Unit
	return bestIndex, bestClosest, bestDirection, right
end

local function setAutoRunEnabled(enabled)
	autoRunEnabled = enabled
	player:SetAttribute("AutoRunEnabled", enabled)

	if enabled then
		camera.CameraType = Enum.CameraType.Scriptable
	else
		task.delay(0.25, function()
			if not autoRunEnabled then
				camera.CameraType = Enum.CameraType.Custom
			end
		end)
	end
end

local function setLane(lane)
	targetLane = math.clamp(lane, 1, #Config.LaneOffsets)
	player:SetAttribute("RunnerLane", targetLane)
end

local function moveLane(delta)
	if not autoRunEnabled or os.clock() < laneInputCooldownUntil then
		return
	end

	setLane(targetLane + delta)
	laneInputCooldownUntil = os.clock() + INPUT_COOLDOWN
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end

	if input.KeyCode == Enum.KeyCode.A or input.KeyCode == Enum.KeyCode.Left or input.KeyCode == Enum.KeyCode.Q then
		moveLane(-1)
	elseif input.KeyCode == Enum.KeyCode.D or input.KeyCode == Enum.KeyCode.Right or input.KeyCode == Enum.KeyCode.E then
		moveLane(1)
	elseif input.KeyCode == Enum.KeyCode.DPadLeft then
		moveLane(-1)
	elseif input.KeyCode == Enum.KeyCode.DPadRight then
		moveLane(1)
	end
end)

local function startRunner()
	setAutoRunEnabled(true)
	setLane(2)
	pauseUntil = 0
	laneInputCooldownUntil = 0
end

player.CharacterAdded:Connect(function()
	startRunner()
end)

autoRunControl.OnClientEvent:Connect(function(action, duration)
	if action == "Start" then
		startRunner()
	elseif action == "Stop" then
		setAutoRunEnabled(false)
		pauseUntil = 0
	elseif action == "Slip" then
		pauseUntil = math.max(pauseUntil, os.clock() + (duration or 1))
	end
end)

local function updateDefaultStickLane(humanoid)
	if os.clock() < laneInputCooldownUntil then
		return
	end

	local x = humanoid.MoveDirection.X
	if controls and controls.GetMoveVector then
		local moveVector = controls:GetMoveVector()
		x = moveVector.X
	end

	if x < -0.45 then
		moveLane(-1)
	elseif x > 0.45 then
		moveLane(1)
	end
end

local function updateCamera(root, direction)
	camera.CameraType = Enum.CameraType.Scriptable

	local desiredPosition = root.Position - direction * CAMERA_OFFSET.Z + Vector3.new(0, CAMERA_OFFSET.Y, 0)
	local lookAt = root.Position + direction * CAMERA_LOOK_AHEAD + Vector3.new(0, 4, 0)
	local desired = CFrame.lookAt(desiredPosition, lookAt)
	camera.CFrame = camera.CFrame:Lerp(desired, 0.32)
end

RunService.RenderStepped:Connect(function(dt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")

	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end

	spinElapsed += dt
	local totalSpinAngle = math.rad(Config.CollectibleSpinDegreesPerSecond) * spinElapsed
	for collectible, basePivot in pairs(spinningCollectibles) do
		if collectible.Parent then
			collectible:PivotTo(basePivot * CFrame.Angles(0, totalSpinAngle, 0))
		else
			spinningCollectibles[collectible] = nil
		end
	end

	if not autoRunEnabled then
		return
	end

	local speedMultiplier = 1
	if Workspace:GetServerTimeNow() < (player:GetAttribute("SpeedBoostUntil") or 0) then
		speedMultiplier = player:GetAttribute("SpeedMultiplier") or 1
	end
	humanoid.WalkSpeed = Config.RunSpeed * speedMultiplier

	local _, closestPoint, direction, right = closestPathInfo(root.Position)
	updateCamera(root, direction)

	if os.clock() < pauseUntil then
		return
	end

	updateDefaultStickLane(humanoid)

	local laneOffset = Config.LaneOffsets[targetLane]
	local lateralPosition = Vector3.new(root.Position.X, 0, root.Position.Z):Dot(right)
	local pathCenterLateral = Vector3.new(closestPoint.X, 0, closestPoint.Z):Dot(right)
	local targetLateral = pathCenterLateral + laneOffset
	local xError = math.clamp((targetLateral - lateralPosition) * LANE_CORRECTION_STRENGTH, -1, 1)
	local moveDirection = direction + right * xError

	humanoid:Move(moveDirection.Unit, false)
end)
