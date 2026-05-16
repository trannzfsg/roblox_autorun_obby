local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("RunnerConfig"))
local ShopConfig = require(ReplicatedStorage:WaitForChild("ShopConfig"))

local random = Random.new(os.time())

local function getRemote()
	local remotes = ReplicatedStorage:FindFirstChild(Config.RemoteFolderName)
	if not remotes then
		remotes = Instance.new("Folder")
		remotes.Name = Config.RemoteFolderName
		remotes.Parent = ReplicatedStorage
	end

	local remote = remotes:FindFirstChild(Config.ControlRemoteName)
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = Config.ControlRemoteName
		remote.Parent = remotes
	end

	return remote
end

local AutoRunControl = getRemote()

local function getShopRemote(name)
	local remotes = ReplicatedStorage:FindFirstChild(Config.RemoteFolderName)
	if not remotes then
		remotes = Instance.new("Folder")
		remotes.Name = Config.RemoteFolderName
		remotes.Parent = ReplicatedStorage
	end

	local remote = remotes:FindFirstChild(name)
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = remotes
	end

	return remote
end

local ShopRequest = getShopRemote(ShopConfig.RemoteName)
local ShopFeedback = getShopRemote(ShopConfig.FeedbackRemoteName)

local function clearOldStage()
	for _, name in ipairs({
		Config.ModelName,
		"ThreeLaneStairs",
		"StairStage",
		"RunnerStage",
	}) do
		local old = Workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
end

local function createFolder(parent, name)
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

local function createPart(parent, name, size, cframe, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Anchored = true
	part.CanCollide = true
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function getCharacterFromHit(hit)
	local character = hit:FindFirstAncestorOfClass("Model")
	if not character then
		return nil
	end

	local player = Players:GetPlayerFromCharacter(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")

	if not player or not humanoid or not root then
		return nil
	end

	return player, humanoid, root
end

local function horizontalUnit(vector)
	local flat = Vector3.new(vector.X, 0, vector.Z)
	if flat.Magnitude <= 0.001 then
		return Vector3.new(0, 0, -1)
	end
	return flat.Unit
end

local function rightFromDirection(direction)
	return horizontalUnit(direction):Cross(Vector3.yAxis).Unit
end

local function closestPathInfo(samples, position)
	local bestClosest = samples[1].Position
	local bestDirection = samples[1].Direction
	local bestDistance = math.huge

	for index = 1, #samples - 1 do
		local startPoint = samples[index].Position
		local endPoint = samples[index + 1].Position
		local segment = Vector3.new(endPoint.X - startPoint.X, 0, endPoint.Z - startPoint.Z)
		local toPlayer = Vector3.new(position.X - startPoint.X, 0, position.Z - startPoint.Z)
		local segmentLengthSquared = math.max(segment:Dot(segment), 1)
		local t = math.clamp(toPlayer:Dot(segment) / segmentLengthSquared, 0, 1)
		local closest = startPoint + segment * t
		local distance = (Vector3.new(position.X, 0, position.Z) - Vector3.new(closest.X, 0, closest.Z)).Magnitude

		if distance < bestDistance then
			bestDistance = distance
			bestClosest = closest
			bestDirection = horizontalUnit(endPoint - startPoint)
		end
	end

	return bestClosest, bestDirection, bestDistance
end

local function lanePosition(sample, laneIndex, heightOffset)
	local right = rightFromDirection(sample.Direction)
	return sample.Position + right * Config.LaneOffsets[laneIndex] + Vector3.new(0, heightOffset or 0, 0)
end

local consumeShield

local function createObstacle(parent, stageName, laneIndex, sample, styleIndex)
	local obstacle = Instance.new("Model")
	obstacle.Name = stageName .. "_Obstacle_Lane" .. laneIndex
	obstacle.Parent = parent

	local colors = {
		Color3.fromRGB(255, 137, 188),
		Color3.fromRGB(156, 119, 255),
		Color3.fromRGB(122, 232, 168),
		Color3.fromRGB(255, 211, 74),
	}
	local color = colors[styleIndex]
	local center = lanePosition(sample, laneIndex, 0)
	local cframe = CFrame.lookAt(center, center + sample.Direction)

	local body = createPart(
		obstacle,
		"SoftBlock",
		Vector3.new(7.5, 4.5, 4),
		cframe * CFrame.new(0, 2.8, 0),
		color,
		Enum.Material.SmoothPlastic
	)

	createPart(
		obstacle,
		"LeftBumper",
		Vector3.new(1.2, 3.5, 4.2),
		cframe * CFrame.new(-4.2, 2.35, 0),
		Color3.fromRGB(255, 246, 250),
		Enum.Material.SmoothPlastic
	)

	createPart(
		obstacle,
		"RightBumper",
		Vector3.new(1.2, 3.5, 4.2),
		cframe * CFrame.new(4.2, 2.35, 0),
		Color3.fromRGB(255, 246, 250),
		Enum.Material.SmoothPlastic
	)

	local badge = createPart(
		obstacle,
		"StarBadge",
		Vector3.new(2, 2, 0.25),
		cframe * CFrame.new(0, 3.35, -2.15),
		Color3.fromRGB(255, 234, 62),
		Enum.Material.Neon
	)
	badge.CanCollide = false

	body.Touched:Connect(function(hit)
		local player, humanoid = getCharacterFromHit(hit)
		if not player or humanoid.Health <= 0 then
			return
		end
		if consumeShield and consumeShield(player, "obstacle") then
			return
		end
		print("[RunnerStage] Obstacle hit:", player.Name)
		humanoid.Health = 0
	end)
end

local function addCollectibleTouch(rootPart, visualParts, value)
	for _, part in ipairs(visualParts) do
		part.CanCollide = false
	end

	local collected = false
	rootPart.Touched:Connect(function(hit)
		if collected then
			return
		end

		local player = getCharacterFromHit(hit)
		if not player then
			return
		end

		collected = true
		for _, part in ipairs(visualParts) do
			part.Transparency = 1
			part.CanTouch = false
			local light = part:FindFirstChildOfClass("PointLight")
			if light then
				light.Enabled = false
			end
		end

		local total = (player:GetAttribute("CoinScore") or 0) + value
		player:SetAttribute("CoinScore", total)

		local leaderstats = player:FindFirstChild("leaderstats")
		local coins = leaderstats and leaderstats:FindFirstChild("Coins")
		if coins then
			coins.Value = math.floor(total)
		end
	end)
end

local function createWaterBottle(model, baseCFrame, value)
	local parts = {}
	local displayCFrame = baseCFrame * CFrame.Angles(0, 0, math.rad(45))
	local bottle = createPart(
		model,
		"WaterBottleBody",
		Vector3.new(1.8, 3.2, 1.8),
		displayCFrame,
		Color3.fromRGB(112, 219, 255),
		Enum.Material.SmoothPlastic
	)
	table.insert(parts, bottle)

	local cap = createPart(
		model,
		"WaterBottleCap",
		Vector3.new(1.2, 0.6, 1.2),
		displayCFrame * CFrame.new(0, 1.9, 0),
		Color3.fromRGB(255, 236, 96),
		Enum.Material.SmoothPlastic
	)
	table.insert(parts, cap)

	local label = createPart(
		model,
		"WaterBottleLabel",
		Vector3.new(1.9, 0.8, 0.18),
		displayCFrame * CFrame.new(0, 0.1, -0.92),
		Color3.fromRGB(255, 255, 255),
		Enum.Material.SmoothPlastic
	)
	label.CanCollide = false
	table.insert(parts, label)

	local glow = Instance.new("PointLight")
	glow.Brightness = 0.9
	glow.Range = 8
	glow.Color = Color3.fromRGB(116, 223, 255)
	glow.Parent = bottle

	addCollectibleTouch(bottle, parts, value)
end

local function createBanana(model, baseCFrame, value)
	local parts = {}
	local displayCFrame = baseCFrame * CFrame.Angles(math.rad(35), math.rad(18), math.rad(-20))
	local banana = createPart(
		model,
		"BananaBody",
		Vector3.new(3.6, 0.55, 1.25),
		displayCFrame,
		Color3.fromRGB(255, 226, 74),
		Enum.Material.SmoothPlastic
	)
	table.insert(parts, banana)

	for endIndex, offset in ipairs({
		Vector3.new(-1.95, 0, 0),
		Vector3.new(1.95, 0, 0),
	}) do
		local tip = createPart(
			model,
			"BananaTip_" .. endIndex,
			Vector3.new(0.35, 0.65, 1.28),
			displayCFrame * CFrame.new(offset),
			Color3.fromRGB(112, 84, 45),
			Enum.Material.SmoothPlastic
		)
		tip.CanCollide = false
		table.insert(parts, tip)
	end

	local shine = createPart(
		model,
		"BananaShine",
		Vector3.new(2.3, 0.16, 0.16),
		displayCFrame * CFrame.new(0, 0.34, -0.48),
		Color3.fromRGB(255, 251, 171),
		Enum.Material.Neon
	)
	shine.CanCollide = false
	table.insert(parts, shine)

	local glow = Instance.new("PointLight")
	glow.Brightness = 0.8
	glow.Range = 8
	glow.Color = Color3.fromRGB(255, 229, 80)
	glow.Parent = banana

	addCollectibleTouch(banana, parts, value)
end

local function createCollectible(parent, stageName, laneIndex, sample, value)
	local itemType = Config.CollectibleTypes[random:NextInteger(1, #Config.CollectibleTypes)]
	local collectible = Instance.new("Model")
	collectible.Name = stageName .. "_" .. itemType.Id
	collectible:SetAttribute("CollectibleType", itemType.Id)
	collectible:SetAttribute("Value", value)
	collectible:SetAttribute("LaneIndex", laneIndex)
	collectible.Parent = parent

	local position = lanePosition(sample, laneIndex, 5.1)
	local baseCFrame = CFrame.lookAt(position, position + sample.Direction)

	if itemType.Id == "WaterBottle" then
		createWaterBottle(collectible, baseCFrame, value)
	elseif itemType.Id == "Banana" then
		createBanana(collectible, baseCFrame, value)
	else
		createBanana(collectible, baseCFrame, value)
	end
end

local function buildSampledTrack(parent, railParent, samples, stageName)
	for index = 1, #samples - 1 do
		local current = samples[index]
		local nextSample = samples[index + 1]
		local segment = nextSample.Position - current.Position
		local length = Vector3.new(segment.X, 0, segment.Z).Magnitude + Config.TrackTileOverlap
		local direction = horizontalUnit(segment)
		local right = rightFromDirection(direction)

		for laneIndex, laneOffset in ipairs(Config.LaneOffsets) do
			local center = (current.Position + nextSample.Position) / 2 + right * laneOffset
			createPart(
				parent,
				stageName .. "_Lane" .. laneIndex .. "_Tile" .. index,
				Vector3.new(Config.LaneWidth, 1, length),
				CFrame.lookAt(center, center + direction),
				Config.LaneColors[laneIndex],
				Enum.Material.SmoothPlastic
			)
		end

		local outerOffset = Config.LaneOffsets[3] + Config.LaneWidth / 2 + Config.RailWidth / 2
		for _, side in ipairs({ -1, 1 }) do
			local center = (current.Position + nextSample.Position) / 2
				+ right * outerOffset * side
				+ Vector3.new(0, Config.RailHeight / 2, 0)
			createPart(
				railParent,
				stageName .. "_Rail_" .. side .. "_" .. index,
				Vector3.new(Config.RailWidth, Config.RailHeight, length),
				CFrame.lookAt(center, center + direction),
				Color3.fromRGB(238, 248, 255),
				Enum.Material.SmoothPlastic
			)
		end
	end
end

local function sampleAtDistance(samples, distance)
	local best = samples[1]
	local bestDelta = math.huge
	for _, sample in ipairs(samples) do
		local delta = math.abs(sample.Distance - distance)
		if delta < bestDelta then
			best = sample
			bestDelta = delta
		end
	end
	return best
end

local function buildStageContent(stage, samples, obstacleFolder, collectibleFolder)
	local firstDistance = samples[1].Distance
	local lastDistance = samples[#samples].Distance
	local row = 0
	local distance = firstDistance + stage.ObstacleStartDistance
	local firstObstacleDistance = distance

	while distance < lastDistance - stage.ObstacleEndDistancePadding do
		row += 1
		local obstacleCount = random:NextInteger(stage.MinObstacleCount, stage.MaxObstacleCount)
		local blocked = {}

		while #blocked < obstacleCount do
			local lane = random:NextInteger(1, 3)
			if not table.find(blocked, lane) then
				table.insert(blocked, lane)
			end
		end

		local sample = sampleAtDistance(samples, distance)
		for _, laneIndex in ipairs(blocked) do
			createObstacle(obstacleFolder, stage.Name, laneIndex, sample, ((row + laneIndex) % 4) + 1)
		end

		for laneIndex = 1, 3 do
			if distance > firstObstacleDistance
				and not table.find(blocked, laneIndex)
				and random:NextNumber() < stage.CollectibleChance then
				local collectibleSample = sampleAtDistance(samples, distance + random:NextInteger(-8, 8))
				createCollectible(collectibleFolder, stage.Name, laneIndex, collectibleSample, stage.RewardValue)
			end
		end

		distance += stage.ObstacleSpacing
	end
end

local function createSpawn(parent, name, cframe, color)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = name
	spawn.Size = Vector3.new(16, 1, 12)
	spawn.CFrame = cframe
	spawn.Anchored = true
	spawn.CanCollide = true
	spawn.Neutral = true
	spawn.Material = Enum.Material.Neon
	spawn.Color = color
	spawn.Parent = parent
	return spawn
end

local function buildInterStage(parent, railParent, start, direction, checkpoint)
	direction = direction.Unit
	local right = rightFromDirection(direction)

	for laneIndex, laneOffset in ipairs(Config.LaneOffsets) do
		for stepIndex = 1, Config.InterStage.StepCount do
			local center = start
				+ direction * ((stepIndex - 0.5) * Config.InterStage.StepDepth)
				+ right * laneOffset
				+ Vector3.new(0, stepIndex * Config.InterStage.StepHeight, 0)

			createPart(
				parent,
				"PlainStep_Lane" .. laneIndex .. "_" .. stepIndex,
				Vector3.new(Config.LaneWidth, 1, Config.InterStage.StepDepth + 0.2),
				CFrame.lookAt(center, center + direction),
				Config.LaneColors[laneIndex],
				Enum.Material.SmoothPlastic
			)
		end
	end

	local railLength = Config.InterStage.StepCount * Config.InterStage.StepDepth
	local railCenter = start + direction * (railLength / 2) + Vector3.new(0, 4, 0)
	local outerOffset = Config.LaneOffsets[3] + Config.LaneWidth / 2 + Config.RailWidth / 2
	for _, side in ipairs({ -1, 1 }) do
		createPart(
			railParent,
			"InterStageRail_" .. side,
			Vector3.new(Config.RailWidth, Config.RailHeight, railLength),
			CFrame.lookAt(railCenter + right * outerOffset * side, railCenter + right * outerOffset * side + direction),
			Color3.fromRGB(238, 248, 255),
			Enum.Material.SmoothPlastic
		)
	end

	local platform = createPart(
		parent,
		checkpoint.Name .. "CheckpointPlatform",
		Vector3.new(Config.InterStage.PlatformWidth, 2, Config.InterStage.PlatformDepth),
		checkpoint.PadCFrame,
		Color3.fromRGB(255, 246, 156),
		Enum.Material.SmoothPlastic
	)

	local checkpointDebounce = {}
	platform.Touched:Connect(function(hit)
		local player = getCharacterFromHit(hit)
		if not player or checkpointDebounce[player] then
			return
		end

		checkpointDebounce[player] = true
		player:SetAttribute("Checkpoint", checkpoint.Name)
		print("[RunnerStage] " .. checkpoint.Name .. " checkpoint reached:", player.Name)
		task.delay(1, function()
			checkpointDebounce[player] = nil
		end)
	end)
end

local function buildFinalStairs(parent, railParent, start, direction)
	direction = horizontalUnit(direction)
	local right = rightFromDirection(direction)
	local stairStepSize = Vector3.new(Config.LaneWidth, 1, Config.FinalStairs.StepDepth + 0.2)

	local stairTypes = {
		{ Name = "BlueSlipperyStairs", Type = "slippery", LaneIndex = 1, Color = Config.LaneColors[1], Material = Enum.Material.Ice },
		{ Name = "PoisonButSafeStairs", Type = "safe", LaneIndex = 2, Color = Config.LaneColors[2], Material = Enum.Material.Neon },
		{ Name = "StickyDeathStairs", Type = "death", LaneIndex = 3, Color = Config.LaneColors[3], Material = Enum.Material.SmoothPlastic },
	}

	for _, lane in ipairs(stairTypes) do
		local folder = createFolder(parent, lane.Name)
		local laneOffset = Config.LaneOffsets[lane.LaneIndex]

		for stepIndex = 1, Config.FinalStairs.StepCount do
			local center = start
				+ direction * (stepIndex * Config.FinalStairs.StepDepth)
				+ right * laneOffset
				+ Vector3.new(0, stepIndex * Config.FinalStairs.StepHeight, 0)

			local step = createPart(
				folder,
				"Step_" .. stepIndex,
				stairStepSize,
				CFrame.lookAt(center, center + direction),
				lane.Color,
				lane.Material
			)
			step:SetAttribute("StairType", lane.Type)
		end
	end

	local totalStairDepth = Config.FinalStairs.StepCount * Config.FinalStairs.StepDepth
	local railCenter = start + direction * (totalStairDepth / 2) + Vector3.new(0, Config.FinalStairs.StepCount * Config.FinalStairs.StepHeight / 2, 0)
	local outerOffset = Config.LaneOffsets[3] + Config.LaneWidth / 2 + Config.RailWidth / 2
	for _, side in ipairs({ -1, 1 }) do
		createPart(
			railParent,
			"FinalStairRail_" .. side,
			Vector3.new(Config.RailWidth, Config.RailHeight + Config.FinalStairs.StepCount * Config.FinalStairs.StepHeight, totalStairDepth),
			CFrame.lookAt(railCenter + right * outerOffset * side, railCenter + right * outerOffset * side + direction),
			Color3.fromRGB(238, 248, 255),
			Enum.Material.SmoothPlastic
		)
	end

	local function createTrigger(name, laneIndex, heightExtra)
		local laneOffset = Config.LaneOffsets[laneIndex]
		local triggerDepth = Config.FinalStairs.StepCount * Config.FinalStairs.StepDepth
		local triggerHeight = Config.FinalStairs.StepCount * Config.FinalStairs.StepHeight + heightExtra
		local center = start
			+ direction * (triggerDepth / 2)
			+ right * laneOffset
			+ Vector3.new(0, triggerHeight / 2, 0)

		local trigger = Instance.new("Part")
		trigger.Name = name
		trigger.Size = Vector3.new(Config.LaneWidth, triggerHeight, triggerDepth)
		trigger.CFrame = CFrame.lookAt(center, center + direction)
		trigger.Anchored = true
		trigger.CanCollide = false
		trigger.Transparency = 1
		trigger.Parent = parent
		return trigger
	end

	local slipDebounce = {}
	createTrigger("BlueSlipperyTrigger", 1, 14).Touched:Connect(function(hit)
		local player, humanoid, root = getCharacterFromHit(hit)
		if not player or slipDebounce[player] or humanoid.Health <= 0 then
			return
		end

		slipDebounce[player] = true
		print("[RunnerStage] Final blue stairs slipped player:", player.Name)
		AutoRunControl:FireClient(player, "Slip", 1.1)
		task.wait(0.08)
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.lookAt(start + right * Config.LaneOffsets[1] + Vector3.new(0, 7, 8), start + direction)

		task.delay(1.1, function()
			slipDebounce[player] = nil
		end)
	end)

	local deathDebounce = {}
	createTrigger("StickyDeathTrigger", 3, 14).Touched:Connect(function(hit)
		local player, humanoid = getCharacterFromHit(hit)
		if not player or deathDebounce[player] or humanoid.Health <= 0 then
			return
		end

		deathDebounce[player] = true
		print("[RunnerStage] Final sticky stairs defeated player:", player.Name)
		humanoid.Health = 0

		task.delay(1, function()
			deathDebounce[player] = nil
		end)
	end)

	local rainbowSize = Vector3.new(
		Config.Rainbow.BaseSize.X * Config.Rainbow.Scale,
		Config.Rainbow.BaseSize.Y,
		Config.Rainbow.BaseSize.Z * Config.Rainbow.Scale
	)
	local rainbowCenter = start
		+ direction * (Config.FinalStairs.StepCount * Config.FinalStairs.StepDepth + 28)
		+ Vector3.new(0, Config.FinalStairs.StepCount * Config.FinalStairs.StepHeight + 1.5, 0)

	local rainbow = createPart(
		parent,
		"RainbowSuccessPlatform",
		rainbowSize,
		CFrame.lookAt(rainbowCenter, rainbowCenter + direction),
		Color3.fromRGB(255, 255, 255),
		Enum.Material.Neon
	)

	local stripeColors = {
		Color3.fromRGB(255, 60, 60),
		Color3.fromRGB(255, 170, 40),
		Color3.fromRGB(255, 255, 60),
		Color3.fromRGB(60, 255, 100),
		Color3.fromRGB(60, 170, 255),
		Color3.fromRGB(170, 80, 255),
	}

	local stripeWidth = rainbow.Size.X / #stripeColors
	for index, color in ipairs(stripeColors) do
		local xOffset = -rainbow.Size.X / 2 + stripeWidth / 2 + (index - 1) * stripeWidth
		local stripe = createPart(
			parent,
			"RainbowStripe_" .. index,
			Vector3.new(stripeWidth, 0.2, rainbow.Size.Z),
			rainbow.CFrame * CFrame.new(xOffset, rainbow.Size.Y / 2 + 0.12, 0),
			color,
			Enum.Material.Neon
		)
		stripe.CanCollide = false
	end

	local successDebounce = {}
	rainbow.Touched:Connect(function(hit)
		local player, humanoid, root = getCharacterFromHit(hit)
		if not player or successDebounce[player] or humanoid.Health <= 0 then
			return
		end

		successDebounce[player] = true
		player:SetAttribute("Checkpoint", "Initial")
		player:SetAttribute("OnRainbow", true)
		player:SetAttribute("AutoRunEnabled", false)
		AutoRunControl:FireClient(player, "Stop")

		root.AssemblyLinearVelocity = Vector3.zero
		humanoid.WalkSpeed = 16
		humanoid.JumpPower = 50

		print("[RunnerStage] Success! Autorun stopped for:", player.Name)
	end)
end

local function createLeaderstats(player)
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		leaderstats = Instance.new("Folder")
		leaderstats.Name = "leaderstats"
		leaderstats.Parent = player
	end

	local coins = leaderstats:FindFirstChild("Coins")
	if not coins then
		coins = Instance.new("IntValue")
		coins.Name = "Coins"
		coins.Parent = leaderstats
	end

	coins.Value = math.floor(player:GetAttribute("CoinScore") or 0)
end

local function setCurrency(player, amount)
	local total = math.max(0, amount)
	player:SetAttribute("CoinScore", total)

	local leaderstats = player:FindFirstChild("leaderstats")
	local coins = leaderstats and leaderstats:FindFirstChild("Coins")
	if coins then
		coins.Value = math.floor(total)
	end
end

local function spendCurrency(player, amount)
	local total = player:GetAttribute("CoinScore") or 0
	if total < amount then
		return false
	end

	setCurrency(player, total - amount)
	return true
end

local checkpointMap = {}

local function teleportToCheckpoint(player, character)
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if not root then
		return
	end

	local checkpoint = player:GetAttribute("Checkpoint")
	local checkpointData = checkpointMap[checkpoint]
	if checkpointData then
		root.CFrame = checkpointData.SpawnCFrame
	else
		root.CFrame = Config.InitialSpawn
	end
end

local finalSkipCFrame

local function teleportPlayerToCFrame(player, cframe)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end

	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = cframe
	AutoRunControl:FireClient(player, "Start")
	return true
end

consumeShield = function(player, reason)
	local charges = player:GetAttribute("ShieldCharges") or 0
	if charges <= 0 then
		return false
	end

	player:SetAttribute("ShieldCharges", charges - 1)
	local character = player.Character
	if character then
		teleportToCheckpoint(player, character)
	end
	AutoRunControl:FireClient(player, "Start")
	ShopFeedback:FireClient(player, true, "Safety Bubble blocked " .. reason .. ".")
	print("[RunnerStage] Shield blocked", reason, "for:", player.Name)
	return true
end

local function applyTimedBoost(player, untilAttribute, duration)
	local now = Workspace:GetServerTimeNow()
	local existing = player:GetAttribute(untilAttribute) or 0
	local startTime = math.max(existing, now)
	player:SetAttribute(untilAttribute, startTime + duration)
end

local function applyShopItem(player, item)
	if item.Effect == "speed" then
		applyTimedBoost(player, "SpeedBoostUntil", item.Duration)
		player:SetAttribute("SpeedMultiplier", item.Multiplier)
		return true, item.Name .. " active."
	elseif item.Effect == "jump" then
		applyTimedBoost(player, "JumpBoostUntil", item.Duration)
		player:SetAttribute("JumpBoostPower", item.JumpPower)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.JumpPower = item.JumpPower
		end
		return true, item.Name .. " active."
	elseif item.Effect == "shield" then
		player:SetAttribute("ShieldCharges", (player:GetAttribute("ShieldCharges") or 0) + item.Charges)
		return true, item.Name .. " ready."
	elseif item.Effect == "skip" then
		local checkpoint = player:GetAttribute("Checkpoint")
		local currentStage = tonumber(string.match(checkpoint or "", "^Stage(%d+)$")) or 1
		local nextStage = currentStage + 1

		if checkpoint == "Initial" then
			nextStage = 2
		end

		local checkpointData = checkpointMap["Stage" .. nextStage]
		if checkpointData then
			player:SetAttribute("Checkpoint", checkpointData.Name)
			teleportPlayerToCFrame(player, checkpointData.SpawnCFrame)
			return true, "Skipped to " .. checkpointData.Name .. "."
		end

		if finalSkipCFrame then
			teleportPlayerToCFrame(player, finalSkipCFrame)
			return true, "Skipped to the final stairs."
		end

		return false, "No stage to skip yet."
	end

	return false, "Unknown item."
end

ShopRequest.OnServerEvent:Connect(function(player, itemId)
	if typeof(itemId) ~= "string" then
		return
	end

	local item = ShopConfig.getItem(itemId)
	if not item then
		ShopFeedback:FireClient(player, false, "Item not found.")
		return
	end

	if not spendCurrency(player, item.Price) then
		ShopFeedback:FireClient(player, false, "Not enough currency.")
		return
	end

	local ok, message = applyShopItem(player, item)
	if not ok then
		setCurrency(player, (player:GetAttribute("CoinScore") or 0) + item.Price)
		ShopFeedback:FireClient(player, false, message)
		return
	end

	ShopFeedback:FireClient(player, true, message)
	print("[RunnerStage] Shop purchase:", player.Name, item.Id)
end)

local allPathSamples = {}

local function isOutsideCourse(position)
	if #allPathSamples < 2 then
		return false
	end

	local closest, _, distance = closestPathInfo(allPathSamples, position)
	return distance > Config.CourseMaxLaneDistance
		or position.Y < closest.Y + Config.CourseMinRootHeightAbovePath
		or position.Y > closest.Y + Config.CourseMaxHeightAbovePath
end

local function watchCharacter(player, character)
	local humanoid = character:WaitForChild("Humanoid", 5)
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if not humanoid or not root then
		return
	end

	humanoid.WalkSpeed = Config.RunSpeed
	humanoid.JumpPower = 50
	teleportToCheckpoint(player, character)
	AutoRunControl:FireClient(player, "Start")

	task.spawn(function()
		while character.Parent and humanoid.Health > 0 do
			local now = Workspace:GetServerTimeNow()
			if now < (player:GetAttribute("JumpBoostUntil") or 0) then
				humanoid.JumpPower = player:GetAttribute("JumpBoostPower") or 72
			else
				humanoid.JumpPower = 50
			end

			if now < (player:GetAttribute("SpeedBoostUntil") or 0) then
				humanoid.WalkSpeed = Config.RunSpeed * (player:GetAttribute("SpeedMultiplier") or 1)
			else
				humanoid.WalkSpeed = Config.RunSpeed
			end

			if root.Position.Y < Config.KillY or (player:GetAttribute("AutoRunEnabled") and isOutsideCourse(root.Position)) then
				if consumeShield(player, "a mistake") then
					task.wait(0.2)
					continue
				end
				if player:GetAttribute("OnRainbow") then
					player:SetAttribute("Checkpoint", "Initial")
					player:SetAttribute("OnRainbow", false)
				end
				print("[RunnerStage] Player left the runway:", player.Name)
				humanoid.Health = 0
				break
			end
			task.wait(0.15)
		end
	end)
end

local function setupPlayer(player)
	createLeaderstats(player)
	player:SetAttribute("CoinScore", player:GetAttribute("CoinScore") or 0)
	player:SetAttribute("Checkpoint", player:GetAttribute("Checkpoint") or "Initial")
	player:SetAttribute("AutoRunEnabled", true)
	player:SetAttribute("OnRainbow", false)
	player:SetAttribute("ShieldCharges", player:GetAttribute("ShieldCharges") or 0)
	player:SetAttribute("SpeedBoostUntil", player:GetAttribute("SpeedBoostUntil") or 0)
	player:SetAttribute("SpeedMultiplier", player:GetAttribute("SpeedMultiplier") or 1)
	player:SetAttribute("JumpBoostUntil", player:GetAttribute("JumpBoostUntil") or 0)
	player:SetAttribute("JumpBoostPower", player:GetAttribute("JumpBoostPower") or 50)

	player.CharacterAdded:Connect(function(character)
		player:SetAttribute("AutoRunEnabled", true)
		player:SetAttribute("OnRainbow", false)
		watchCharacter(player, character)
	end)
end

Players.PlayerAdded:Connect(setupPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	setupPlayer(player)
end

clearOldStage()

local generatedStages, checkpoints, finalPathEnd, finalPathDirection = Config.getGeneratedCourse()
checkpointMap = checkpoints
local finalStairsStart = finalPathEnd + finalPathDirection * 28
finalSkipCFrame = CFrame.lookAt(finalStairsStart + Vector3.new(0, 8, 0), finalStairsStart + finalPathDirection + Vector3.new(0, 8, 0))

allPathSamples = {}
for _, generatedStage in ipairs(generatedStages) do
	for _, sample in ipairs(generatedStage.Samples) do
		table.insert(allPathSamples, sample)
	end
end

local finalStairSamples = Config.buildStageSamples({
	Name = "FinalStairs",
	RewardValue = 0,
	Path = {
		{ Type = "line", Distance = Config.FinalStairs.StepCount * Config.FinalStairs.StepDepth + 35 },
	},
}, finalStairsStart, finalPathDirection, allPathSamples[#allPathSamples].Distance)
for _, sample in ipairs(finalStairSamples) do
	table.insert(allPathSamples, sample)
end

local model = Instance.new("Model")
model.Name = Config.ModelName
model.Parent = Workspace

local trackFolder = createFolder(model, "Track")
local railFolder = createFolder(model, "LaneRails")
local obstacleFolder = createFolder(model, "CuteObstacles")
local collectibleFolder = createFolder(model, "Collectibles")
local interStageFolder = createFolder(model, "BetweenStages")
local finalStairFolder = createFolder(model, "FinalStairs")
local spawnFolder = createFolder(model, "Spawns")

createSpawn(spawnFolder, "InitialSpawn", Config.InitialSpawnPad, Color3.fromRGB(255, 230, 85))
for _, checkpoint in pairs(checkpoints) do
	createSpawn(spawnFolder, checkpoint.Name .. "Spawn", checkpoint.PadCFrame, Color3.fromRGB(120, 255, 170))
end

createPart(
	trackFolder,
	"StartPad",
	Vector3.new(42, 1.2, 34),
	CFrame.new(0, 1.1, 50),
	Color3.fromRGB(245, 247, 255),
	Enum.Material.SmoothPlastic
)

for laneIndex, laneOffset in ipairs(Config.LaneOffsets) do
	createPart(
		trackFolder,
		"StartConnector_Lane" .. laneIndex,
		Vector3.new(Config.LaneWidth, 1.05, 20),
		CFrame.new(laneOffset, 1.05, 32),
		Config.LaneColors[laneIndex],
		Enum.Material.SmoothPlastic
	)
end

for index, generatedStage in ipairs(generatedStages) do
	buildSampledTrack(trackFolder, railFolder, generatedStage.Samples, generatedStage.Config.Name)
	buildStageContent(generatedStage.Config, generatedStage.Samples, obstacleFolder, collectibleFolder)

	if index < #generatedStages then
		buildInterStage(interStageFolder, railFolder, generatedStage.EndPosition, generatedStage.EndDirection, checkpoints[index + 1])
	end
end

buildFinalStairs(finalStairFolder, railFolder, finalStairsStart, finalPathDirection)

print("[RunnerStage] Generated connected 10-stage obby runner with bottles and bananas.")
