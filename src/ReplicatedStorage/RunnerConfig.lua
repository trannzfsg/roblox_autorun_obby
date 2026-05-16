local RunnerConfig = {}

RunnerConfig.ModelName = "GeneratedObbyRunner"
RunnerConfig.RemoteFolderName = "Remotes"
RunnerConfig.ControlRemoteName = "AutoRunControl"

RunnerConfig.LaneWidth = 10
RunnerConfig.LaneSpacing = 10.75
RunnerConfig.LaneOffsets = { -10.75, 0, 10.75 }
RunnerConfig.LaneColors = {
	Color3.fromRGB(0, 145, 255),
	Color3.fromRGB(178, 247, 224),
	Color3.fromRGB(181, 157, 255),
}

RunnerConfig.RunSpeed = 42
RunnerConfig.KillY = -24
RunnerConfig.CourseMaxLaneDistance = 22
RunnerConfig.CourseMaxHeightAbovePath = 70
RunnerConfig.CourseMinRootHeightAbovePath = 1

RunnerConfig.InitialSpawn = CFrame.lookAt(Vector3.new(0, 8, 48), Vector3.new(0, 8, 35))
RunnerConfig.InitialSpawnPad = CFrame.lookAt(Vector3.new(0, 1.75, 48), Vector3.new(0, 1.75, 35))

RunnerConfig.PathSampleSpacing = 7.5
RunnerConfig.TrackTileOverlap = 0.25
RunnerConfig.RailHeight = 5
RunnerConfig.RailWidth = 1.25
RunnerConfig.StageLengthMultiplier = 5
RunnerConfig.CheckpointToStageOverlap = 4

RunnerConfig.InterStage = {
	StepCount = 5,
	StepDepth = 15,
	StepHeight = 1,
	PlatformDepth = 34,
	PlatformWidth = 42,
}

RunnerConfig.FinalStairs = {
	StepCount = 50,
	StepDepth = 5,
	StepHeight = 1,
}

RunnerConfig.Rainbow = {
	BaseSize = Vector3.new(32, 2, 24),
	Scale = 5,
}

RunnerConfig.CollectibleSpinDegreesPerSecond = 28

RunnerConfig.CollectibleTypes = {
	{
		Id = "WaterBottle",
		DisplayName = "Water Bottle",
	},
	{
		Id = "Banana",
		DisplayName = "Banana",
	},
}

local function horizontalUnit(vector)
	local flat = Vector3.new(vector.X, 0, vector.Z)
	if flat.Magnitude <= 0.001 then
		return Vector3.new(0, 0, -1)
	end
	return flat.Unit
end

local function rotateY(vector, radians)
	local cos = math.cos(radians)
	local sin = math.sin(radians)
	return Vector3.new(
		vector.X * cos - vector.Z * sin,
		0,
		vector.X * sin + vector.Z * cos
	)
end

local function signedAngle(turn, degrees)
	if turn == "left" then
		return math.rad(degrees)
	end
	return -math.rad(degrees)
end

local function appendSample(samples, position, direction, stageName, stageIndex, rewardValue, distance)
	table.insert(samples, {
		Position = position,
		Direction = horizontalUnit(direction),
		StageName = stageName,
		StageIndex = stageIndex,
		RewardValue = rewardValue,
		Distance = distance,
	})
end

function RunnerConfig.buildStageSamples(stage, startPosition, startDirection, startingDistance)
	local samples = {}
	local position = startPosition
	local direction = horizontalUnit(startDirection)
	local totalDistance = startingDistance or 0

	appendSample(samples, position, direction, stage.Name, stage.Index, stage.RewardValue, totalDistance)

	for _, piece in ipairs(stage.Path) do
		if piece.Type == "line" then
			local steps = math.max(1, math.ceil(piece.Distance / RunnerConfig.PathSampleSpacing))
			for stepIndex = 1, steps do
				local t = stepIndex / steps
				local nextPosition = position + direction * (piece.Distance * t)
				appendSample(samples, nextPosition, direction, stage.Name, stage.Index, stage.RewardValue, totalDistance + piece.Distance * t)
			end
			position += direction * piece.Distance
			totalDistance += piece.Distance
		elseif piece.Type == "arc" then
			local angle = signedAngle(piece.Turn, piece.Angle)
			local steps = math.max(5, math.ceil((math.abs(angle) * piece.Radius) / RunnerConfig.PathSampleSpacing))
			local sign = angle >= 0 and 1 or -1
			local right = direction:Cross(Vector3.yAxis).Unit
			local center = position + right * piece.Radius * sign
			local radiusVector = position - center
			local arcLength = math.abs(angle) * piece.Radius

			for stepIndex = 1, steps do
				local t = stepIndex / steps
				local theta = angle * t
				local nextRadiusVector = rotateY(radiusVector, theta)
				local nextPosition = center + nextRadiusVector
				local nextDirection = rotateY(direction, theta)
				appendSample(samples, nextPosition, nextDirection, stage.Name, stage.Index, stage.RewardValue, totalDistance + arcLength * t)
			end

			position = samples[#samples].Position
			direction = samples[#samples].Direction
			totalDistance += arcLength
		end
	end

	return samples, position, direction, totalDistance
end

local function buildStagePath(index)
	local lengthMultiplier = RunnerConfig.StageLengthMultiplier
	local path = {
		{ Type = "line", Distance = (250 + index * 26) * lengthMultiplier },
	}

	if index >= 2 then
		local radius = math.max(58, 80 - index * 2)
		table.insert(path, { Type = "arc", Turn = index % 2 == 0 and "left" or "right", Radius = radius, Angle = 90 })
		table.insert(path, { Type = "line", Distance = (120 + index * 12) * lengthMultiplier })
	end

	if index >= 3 then
		table.insert(path, { Type = "arc", Turn = index % 2 == 0 and "right" or "left", Radius = 66, Angle = 90 })
		table.insert(path, { Type = "line", Distance = (120 + index * 10) * lengthMultiplier })
	end

	if index >= 6 then
		table.insert(path, { Type = "arc", Turn = index % 2 == 0 and "left" or "right", Radius = 62, Angle = 90 })
		table.insert(path, { Type = "line", Distance = (120 + index * 8) * lengthMultiplier })
	end

	return path
end

function RunnerConfig.getStages()
	local stages = {}

	for index = 1, 10 do
		stages[index] = {
			Index = index,
			Name = "Stage" .. index,
			RewardValue = 1 + (index - 1) * 0.1,
			ObstacleSpacing = math.max(19, 40 - index * 2),
			ObstacleStartDistance = 65,
			ObstacleEndDistancePadding = 68,
			MinObstacleCount = 1,
			MaxObstacleCount = index >= 7 and 3 or (index >= 2 and 2 or 1),
			CollectibleChance = math.min(0.96, 0.78 + index * 0.018),
			Path = buildStagePath(index),
		}
	end

	return stages
end

function RunnerConfig.getGeneratedCourse()
	local stages = RunnerConfig.getStages()
	local generatedStages = {}
	local checkpoints = {}

	local position = Vector3.new(0, 1, 36)
	local direction = Vector3.new(0, 0, -1)
	local totalDistance = 0

	for index, stage in ipairs(stages) do
		local stageSamples, stageEnd, stageDirection, stageDistance = RunnerConfig.buildStageSamples(stage, position, direction, totalDistance)
		generatedStages[index] = {
			Config = stage,
			Samples = stageSamples,
			StartPosition = position,
			StartDirection = direction,
			EndPosition = stageEnd,
			EndDirection = stageDirection,
		}

		position = stageEnd
		direction = stageDirection
		totalDistance = stageDistance

		if index < #stages then
			local checkpointPosition = position
				+ direction * (RunnerConfig.InterStage.StepCount * RunnerConfig.InterStage.StepDepth + RunnerConfig.InterStage.PlatformDepth / 2)
				+ Vector3.new(0, RunnerConfig.InterStage.StepCount * RunnerConfig.InterStage.StepHeight + 1, 0)

			checkpoints[index + 1] = {
				Name = "Stage" .. (index + 1),
				Position = checkpointPosition,
				Direction = direction,
				SpawnCFrame = CFrame.lookAt(checkpointPosition + Vector3.new(0, 3, 0), checkpointPosition + direction + Vector3.new(0, 3, 0)),
				PadCFrame = CFrame.lookAt(checkpointPosition, checkpointPosition + direction),
			}

			position = checkpointPosition + direction * (RunnerConfig.InterStage.PlatformDepth / 2 - RunnerConfig.CheckpointToStageOverlap)
			direction = direction
			totalDistance += RunnerConfig.InterStage.StepCount * RunnerConfig.InterStage.StepDepth + RunnerConfig.InterStage.PlatformDepth - RunnerConfig.CheckpointToStageOverlap
		end
	end

	return generatedStages, checkpoints, position, direction, totalDistance
end

return RunnerConfig
