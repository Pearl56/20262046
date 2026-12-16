--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local RiderConstants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RiderConstants") :: ModuleScript)
local RiderQuestData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RiderQuestData") :: ModuleScript)

local FONT_BOLD = Font.fromEnum(Enum.Font.BuilderSansBold)
local FONT_MEDIUM = Font.fromEnum(Enum.Font.BuilderSansMedium)

local RiderController = {}

local started = false
local drivingEnabled = false
local easyMode = false
local isBoosting = false
local boostEndsAt = 0
local boostReadyAt = 0
local lastHopAt = 0
local stumbleEndsAt = 0
local lastObstacleHitAt = 0
local currentLean = 0
local currentPitch = 0
local lastYaw = 0

local scooterWeldRef: Weld? = nil
local scooterBaseC0 = CFrame.new(0, -1.65, -0.25)
local controlsGuiRef: ScreenGui? = nil
local boostFillRef: Frame? = nil
local boostBtnRef: TextButton? = nil
local onLocalToastRef: ((msg: string) -> ())? = nil

local function makeCorner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function makeStroke(parent: Instance, color: Color3, thickness: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end

-- สร้างและผูกโมเดลสกู๊ตเตอร์ส่งของเข้ากับตัวละคร (Arcade Scooter)
local function attachScooterToCharacter(character: Model)
	local existing = character:FindFirstChild("RiderScooter")
	if existing then
		existing:Destroy()
	end
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if not (root and root:IsA("BasePart")) then
		return
	end

	local scooter = Instance.new("Model")
	scooter.Name = "RiderScooter"
	scooter.Parent = character

	local function makePart(name: string, size: Vector3, offset: CFrame, color: Color3, mat: Enum.Material): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = mat
		p.CanCollide = false
		p.CanQuery = false
		p.Massless = true
		p.CastShadow = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = root.CFrame * scooterBaseC0 * offset
		p.Parent = scooter
		return p
	end

	local chassis = makePart("Chassis", Vector3.new(1.5, 0.75, 4.2), CFrame.new(0, 0.5, 0), Color3.fromRGB(34, 58, 96), Enum.Material.SmoothPlastic)
	scooter.PrimaryPart = chassis

	local parts: { { p: Part, off: CFrame } } = {
		{ p = makePart("FrontShield", Vector3.new(1.4, 1.8, 0.45), CFrame.new(0, 1.45, -1.55) * CFrame.Angles(math.rad(-14), 0, 0), Color3.fromRGB(40, 72, 118), Enum.Material.SmoothPlastic), off = CFrame.new(0, 1.45, -1.55) * CFrame.Angles(math.rad(-14), 0, 0) },
		{ p = makePart("Handlebar", Vector3.new(2.2, 0.18, 0.22), CFrame.new(0, 2.35, -1.25), Color3.fromRGB(48, 52, 60), Enum.Material.Metal), off = CFrame.new(0, 2.35, -1.25) },
		{ p = makePart("Headlight", Vector3.new(0.65, 0.38, 0.18), CFrame.new(0, 1.9, -1.82), Color3.fromRGB(255, 244, 198), Enum.Material.Neon), off = CFrame.new(0, 1.9, -1.82) },
		{ p = makePart("DeliveryBox", Vector3.new(1.7, 1.55, 1.7), CFrame.new(0, 1.65, 1.55), Color3.fromRGB(38, 168, 112), Enum.Material.SmoothPlastic), off = CFrame.new(0, 1.65, 1.55) },
		{ p = makePart("Taillight", Vector3.new(0.9, 0.25, 0.15), CFrame.new(0, 0.75, 2.15), Color3.fromRGB(255, 52, 52), Enum.Material.Neon), off = CFrame.new(0, 0.75, 2.15) },
		{ p = makePart("FrontWheel", Vector3.new(0.45, 1.15, 1.15), CFrame.new(0, 0.25, -1.65), Color3.fromRGB(28, 30, 34), Enum.Material.Rubber), off = CFrame.new(0, 0.25, -1.65) },
		{ p = makePart("RearWheel", Vector3.new(0.5, 1.15, 1.15), CFrame.new(0, 0.25, 1.55), Color3.fromRGB(28, 30, 34), Enum.Material.Rubber), off = CFrame.new(0, 0.25, 1.55) },
	}

	for _, item in ipairs(parts) do
		local w = Instance.new("Weld")
		w.Part0 = chassis
		w.Part1 = item.p
		w.C0 = CFrame.new(0, -0.5, 0) * item.off
		w.Parent = chassis
	end

	local rootWeld = Instance.new("Weld")
	rootWeld.Name = "ScooterRootWeld"
	rootWeld.Part0 = root
	rootWeld.Part1 = chassis
	rootWeld.C0 = scooterBaseC0
	rootWeld.Parent = chassis
	scooterWeldRef = rootWeld
end

function RiderController.SetDrivingEnabled(enabled: boolean)
	drivingEnabled = enabled
	if controlsGuiRef then
		controlsGuiRef.Enabled = enabled
	end
end

function RiderController.SetEasyMode(enabled: boolean)
	easyMode = enabled
end

function RiderController.Start(onLocalToast: ((msg: string) -> ())?)
	if started then
		onLocalToastRef = onLocalToast
		return
	end
	started = true
	onLocalToastRef = onLocalToast

	local localPlayer = Players.LocalPlayer
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local obstacleHitRemote = remotes:WaitForChild("RiderObstacleHit") :: RemoteEvent

	-- ปุ่มควบคุมบนหน้าจอ (รองรับทั้งมือถือและคอมพิวเตอร์ ขนาดใหญ่กดง่าย)
	local existing = playerGui:FindFirstChild("RiderControlsGui")
	if existing then existing:Destroy() end

	local gui = Instance.new("ScreenGui")
	gui.Name = "RiderControlsGui"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 14
	gui.Enabled = false
	gui.Parent = playerGui
	controlsGuiRef = gui

	-- ปุ่ม Boost ขวาล่างใหญ่
	local boostBtn = Instance.new("TextButton")
	boostBtn.Name = "BoostButton"
	boostBtn.AnchorPoint = Vector2.new(1, 1)
	boostBtn.Position = UDim2.new(1, -24, 1, -24)
	boostBtn.Size = UDim2.fromOffset(118, 74)
	boostBtn.BackgroundColor3 = Color3.fromRGB(28, 38, 60)
	boostBtn.BorderSizePixel = 0
	boostBtn.Text = ""
	boostBtn.AutoButtonColor = false
	boostBtn.ClipsDescendants = true
	boostBtn.Parent = gui
	makeCorner(boostBtn, 18)
	makeStroke(boostBtn, Color3.fromRGB(245, 185, 66), 2)
	boostBtnRef = boostBtn

	local boostFill = Instance.new("Frame")
	boostFill.Name = "CooldownFill"
	boostFill.Size = UDim2.fromScale(1, 1)
	boostFill.BackgroundColor3 = Color3.fromRGB(245, 162, 42)
	boostFill.BackgroundTransparency = 0.25
	boostFill.BorderSizePixel = 0
	boostFill.Parent = boostBtn
	boostFillRef = boostFill

	local boostLabel = Instance.new("TextLabel")
	boostLabel.Size = UDim2.fromScale(1, 1)
	boostLabel.BackgroundTransparency = 1
	boostLabel.FontFace = FONT_BOLD
	boostLabel.Text = "BOOST\n(Shift)"
	boostLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	boostLabel.TextSize = 18
	boostLabel.ZIndex = 2
	boostLabel.Parent = boostBtn

	-- ปุ่ม Hop (ยกล้อ) เหนือปุ่ม Boost
	local hopBtn = Instance.new("TextButton")
	hopBtn.Name = "HopButton"
	hopBtn.AnchorPoint = Vector2.new(1, 1)
	hopBtn.Position = UDim2.new(1, -24, 1, -110)
	hopBtn.Size = UDim2.fromOffset(118, 56)
	hopBtn.BackgroundColor3 = Color3.fromRGB(36, 148, 114)
	hopBtn.BorderSizePixel = 0
	hopBtn.FontFace = FONT_BOLD
	hopBtn.Text = "ยกล้อ (Space)"
	hopBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	hopBtn.TextSize = 15
	hopBtn.Parent = gui
	makeCorner(hopBtn, 14)
	makeStroke(hopBtn, Color3.fromRGB(168, 240, 212), 1.5)

	local function triggerBoost()
		if not drivingEnabled then return end
		local now = os.clock()
		if now < boostReadyAt or now < stumbleEndsAt then
			return
		end
		isBoosting = true
		boostEndsAt = now + RiderConstants.BOOST_DURATION
		boostReadyAt = boostEndsAt + RiderConstants.BOOST_COOLDOWN

		local cam = Workspace.CurrentCamera
		if cam then
			TweenService:Create(
				cam,
				TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ FieldOfView = RiderConstants.FOV_BOOST }
			):Play()
		end
	end

	local function triggerHop()
		if not drivingEnabled then return end
		local now = os.clock()
		if (now - lastHopAt) < RiderConstants.HOP_COOLDOWN then
			return
		end
		local character = localPlayer.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if not humanoid then return end
		if humanoid:GetState() == Enum.HumanoidStateType.Freefall then
			return
		end
		lastHopAt = now
		humanoid.UseJumpPower = false
		humanoid.JumpHeight = RiderConstants.HOP_HEIGHT
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end

	boostBtn.Activated:Connect(triggerBoost)
	hopBtn.Activated:Connect(triggerHop)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed or not drivingEnabled then
			return
		end
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
			triggerBoost()
		elseif input.KeyCode == Enum.KeyCode.Space then
			triggerHop()
		end
	end)

	local function onCharacterAdded(character: Model)
		attachScooterToCharacter(character)
		local humanoid = character:WaitForChild("Humanoid", 5)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.UseJumpPower = false
			humanoid.JumpHeight = RiderConstants.HOP_HEIGHT
			humanoid.WalkSpeed = RiderConstants.SPEED_NORMAL
		end
	end

	localPlayer.CharacterAdded:Connect(onCharacterAdded)
	if localPlayer.Character then
		onCharacterAdded(localPlayer.Character)
	end

	-- ลูปอัปเดตความเร็ว เอียงรถ ยกล้อ FOV และตรวจชนสิ่งกีดขวางเตี้ย
	local clearedCrates: { [BasePart]: number } = {}
	RunService.RenderStepped:Connect(function(dt: number)
		local now = os.clock()
		local character = localPlayer.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if not (humanoid and root and root:IsA("BasePart")) then
			return
		end

		if not drivingEnabled then
			humanoid.WalkSpeed = 0
			return
		end

		-- จบช่วง Boost และคืน FOV นุ่มนวล
		if isBoosting and now >= boostEndsAt then
			isBoosting = false
			local cam = Workspace.CurrentCamera
			if cam then
				TweenService:Create(
					cam,
					TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ FieldOfView = RiderConstants.FOV_NORMAL }
				):Play()
			end
		end

		-- คำนวณความเร็วเป้าหมายตามสถานะ (ปกติ / Boost / สะดุด / สุขภาพ 0)
		local speed = if isBoosting then RiderConstants.SPEED_BOOST else RiderConstants.SPEED_NORMAL
		if now < stumbleEndsAt then
			speed = RiderConstants.SPEED_NORMAL * RiderConstants.STUMBLE_SPEED_MULT
		end
		local healthAttr = localPlayer:GetAttribute("Health")
		if type(healthAttr) == "number" and healthAttr <= 0 then
			speed *= RiderConstants.LOW_HEALTH_SPEED_MULT
		end
		humanoid.WalkSpeed = speed

		-- อัปเดตแถบแรงเร่ง Boost
		if boostFillRef then
			if isBoosting then
				local rem = math.clamp((boostEndsAt - now) / RiderConstants.BOOST_DURATION, 0, 1)
				boostFillRef.Size = UDim2.fromScale(rem, 1)
				boostFillRef.BackgroundColor3 = Color3.fromRGB(255, 198, 64)
			elseif now < boostReadyAt then
				local prog = 1 - math.clamp((boostReadyAt - now) / RiderConstants.BOOST_COOLDOWN, 0, 1)
				boostFillRef.Size = UDim2.fromScale(prog, 1)
				boostFillRef.BackgroundColor3 = Color3.fromRGB(110, 124, 152)
			else
				boostFillRef.Size = UDim2.fromScale(1, 1)
				boostFillRef.BackgroundColor3 = Color3.fromRGB(245, 162, 42)
			end
		end

		-- เอียงสกู๊ตเตอร์ตอนเลี้ยว + ยกล้อหน้าตอน Boost/Hop
		local _, yaw, _ = root.CFrame:ToOrientation()
		local yawDelta = math.atan2(math.sin(yaw - lastYaw), math.cos(yaw - lastYaw))
		lastYaw = yaw
		local angularRate = if dt > 0.001 then (yawDelta / dt) else 0
		local targetLean = math.clamp(angularRate * 6, -RiderConstants.MAX_LEAN_DEGREES, RiderConstants.MAX_LEAN_DEGREES)
		local inAir = humanoid:GetState() == Enum.HumanoidStateType.Freefall or humanoid:GetState() == Enum.HumanoidStateType.Jumping
		local targetPitch = if inAir then RiderConstants.WHEELIE_PITCH_DEGREES elseif isBoosting then 6 else 0

		local alpha = math.clamp(dt * 10, 0, 1)
		currentLean += (targetLean - currentLean) * alpha
		currentPitch += (targetPitch - currentPitch) * alpha

		if scooterWeldRef and scooterWeldRef.Parent ~= nil then
			scooterWeldRef.C0 = scooterBaseC0 * CFrame.Angles(math.rad(currentPitch), 0, math.rad(currentLean))
		end

		-- ตรวจสิ่งกีดขวางเตี้ย (LowObstacles): ถ้ายกล้อสูงพอ -> ผ่านได้พร้อมข้อความ, ถ้าไม่ยกล้อ -> สะดุด!
		local hazards = Workspace:FindFirstChild("Hazards")
		local lowObsFolder = if hazards then hazards:FindFirstChild("LowObstacles") else nil
		if lowObsFolder then
			local rootPos = root.Position
			for _, obs in ipairs(lowObsFolder:GetChildren()) do
				if obs:IsA("BasePart") then
					local dx = math.abs(rootPos.X - obs.Position.X)
					local dz = math.abs(rootPos.Z - obs.Position.Z)
					if dx < (obs.Size.X * 0.5 + 1.0) and dz < (obs.Size.Z * 0.5 + 1.2) then
						local obsH = obs:GetAttribute("ObstacleHeight")
						local heightLimit = if type(obsH) == "number" then obsH else 2.1
						-- ขอบล่างของตัวละครเทียบกับความสูงสิ่งกีดขวาง (HumanoidRootPart สูงจากพื้นปกติ ~3.0)
						local feetY = rootPos.Y - 2.9
						if feetY >= (heightLimit - 0.5) then
							if not clearedCrates[obs] or (now - clearedCrates[obs]) > 2.5 then
								clearedCrates[obs] = now
								if onLocalToastRef then
									onLocalToastRef(RiderQuestData.UiText.HopSuccessToast)
								end
							end
						elseif (now - lastObstacleHitAt) > 1.2 then
							lastObstacleHitAt = now
							if not easyMode then
								stumbleEndsAt = now + RiderConstants.STUMBLE_DURATION
								isBoosting = false
								obstacleHitRemote:FireServer()
								if onLocalToastRef then
									onLocalToastRef(RiderQuestData.UiText.StumbleToast)
								end
							end
						end
					end
				end
			end
		end
	end)
end

return RiderController
