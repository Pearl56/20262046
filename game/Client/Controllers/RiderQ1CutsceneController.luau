--!strict

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local RiderConstants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RiderConstants") :: ModuleScript)
local RiderQuestData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RiderQuestData") :: ModuleScript)

local FONT_REGULAR = Font.fromEnum(Enum.Font.BuilderSans)
local FONT_BOLD = Font.fromEnum(Enum.Font.BuilderSansBold)

local COLOR_PANEL = Color3.fromRGB(16, 22, 36)
local COLOR_ACCENT = Color3.fromRGB(245, 185, 66)
local COLOR_TEXT = Color3.fromRGB(244, 247, 252)

type MintAnimMode = "Idle" | "Walk" | "Wave" | "Talk" | "Listen" | "Cough"

local RiderQ1CutsceneController = {}

local started = false
local cutsceneToken = 0
local cutsceneActive = false
local cutsceneGuiRef: ScreenGui? = nil
local speakerLabelRef: TextLabel? = nil
local bodyLabelRef: TextLabel? = nil
local dialogueBoxRef: Frame? = nil
local nextBtnRef: TextButton? = nil
local fadeOverlayRef: Frame? = nil
local eyelidTopRef: Frame? = nil
local eyelidBottomRef: Frame? = nil
local choiceGuiRef: ScreenGui? = nil

-- สถานะชั่วคราวสำหรับคืนค่าสะอาดเมื่อจบหรือข้ามคัตซีน
local activeVibeConn: RBXScriptConnection? = nil
local activeMintConn: RBXScriptConnection? = nil
local activeNextInputConn: RBXScriptConnection? = nil
local activeHandModel: Model? = nil
local activeBlurEffect: BlurEffect? = nil
local savedPhoneCFrame: CFrame? = nil
local savedMintCFrame: CFrame? = nil
local waitingForNext = false
local nextConfirmed = false

local mintAnimMode: MintAnimMode = "Idle"
local mintAnimModeStartedAt = 0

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

local function setNpcTagsVisible(visible: boolean)
	local scene = Workspace:FindFirstChild("SceneQ1")
	local chars = if scene then scene:FindFirstChild("Characters") else nil
	if not chars then
		return
	end
	for _, d in ipairs(chars:GetDescendants()) do
		if d:IsA("BillboardGui") and d.Name == "CharacterTag" then
			d.Enabled = visible
		end
	end
end

local function findMintModel(): Model?
	local scene = Workspace:FindFirstChild("SceneQ1")
	local chars = if scene then scene:FindFirstChild("Characters") else nil
	local mint = if chars then chars:FindFirstChild("NPC_Mint_2026") else nil
	if mint and mint:IsA("Model") then
		return mint
	end
	return nil
end

local function resetMintJoints(mint: Model)
	for _, d in ipairs(mint:GetDescendants()) do
		if d:IsA("Motor6D") then
			d.Transform = CFrame.identity
		end
	end
end

local function cleanupCutsceneEffects()
	waitingForNext = false
	nextConfirmed = false
	if nextBtnRef then
		nextBtnRef.Visible = false
	end
	if activeVibeConn then
		activeVibeConn:Disconnect()
		activeVibeConn = nil
	end
	if activeMintConn then
		activeMintConn:Disconnect()
		activeMintConn = nil
	end
	if activeNextInputConn then
		activeNextInputConn:Disconnect()
		activeNextInputConn = nil
	end
	if activeHandModel then
		activeHandModel:Destroy()
		activeHandModel = nil
	end
	if activeBlurEffect then
		activeBlurEffect:Destroy()
		activeBlurEffect = nil
	end

	-- คืนตำแหน่งมือถือและป้ายนาฬิกาปลุก
	local scene = Workspace:FindFirstChild("SceneQ1")
	local room = if scene then scene:FindFirstChild("RentalRoom") else nil
	local phone = if room then room:FindFirstChild("AlarmPhone") else nil
	if phone and phone:IsA("BasePart") then
		if savedPhoneCFrame then
			phone.CFrame = savedPhoneCFrame
		end
		local gui = phone:FindFirstChild("AlarmScreenGui")
		local badge = if gui then gui:FindFirstChild("AlarmBadge", true) else nil
		if badge and badge:IsA("TextLabel") then
			badge.BackgroundColor3 = Color3.fromRGB(224, 72, 72)
			badge.Text = "ปิดนาฬิกาปลุก"
		end
	end

	-- คืนตำแหน่งและข้อต่อของมิ้นท์
	local mint = findMintModel()
	if mint then
		resetMintJoints(mint)
		if savedMintCFrame then
			mint:PivotTo(savedMintCFrame)
		end
	end
end

-- สร้างมือผู้เล่น 3 มิติชั่วคราวสำหรับยื่นเข้ามากดปิดนาฬิกาปลุก
local function createCutsceneHand(startCFrame: CFrame): Model
	local hand = Instance.new("Model")
	hand.Name = "CutscenePlayerHand"
	hand.Parent = Workspace

	local skinColor = Color3.fromRGB(234, 194, 166)
	local sleeveColor = Color3.fromRGB(42, 72, 112)

	local palm = Instance.new("Part")
	palm.Name = "Palm"
	palm.Size = Vector3.new(0.42, 0.16, 0.48)
	palm.Color = skinColor
	palm.Material = Enum.Material.SmoothPlastic
	palm.Anchored = true
	palm.CanCollide = false
	palm.CanQuery = false
	palm.CFrame = startCFrame
	palm.Parent = hand
	hand.PrimaryPart = palm

	local function addSegment(name: string, size: Vector3, offset: CFrame, color: Color3)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CFrame = startCFrame * offset
		p.Parent = hand
	end

	addSegment("IndexFinger", Vector3.new(0.11, 0.11, 0.42), CFrame.new(-0.12, -0.04, -0.38) * CFrame.Angles(math.rad(-14), 0, 0), skinColor)
	addSegment("OtherFingers", Vector3.new(0.28, 0.14, 0.24), CFrame.new(0.08, -0.05, -0.26), skinColor)
	addSegment("Thumb", Vector3.new(0.11, 0.11, 0.26), CFrame.new(-0.26, -0.04, -0.10) * CFrame.Angles(0, math.rad(28), 0), skinColor)
	addSegment("Wrist", Vector3.new(0.38, 0.20, 0.65), CFrame.new(0, 0.04, 0.52), skinColor)
	addSegment("ForearmSleeve", Vector3.new(0.48, 0.30, 1.45), CFrame.new(0, 0.08, 1.50), sleeveColor)

	return hand
end

local function tweenModelCFrame(model: Model, targetCFrame: CFrame, duration: number, style: Enum.EasingStyle, dir: Enum.EasingDirection)
	local cfVal = Instance.new("CFrameValue")
	cfVal.Value = model:GetPivot()
	local conn = cfVal.Changed:Connect(function(newCf: CFrame)
		if model.Parent ~= nil then
			model:PivotTo(newCf)
		end
	end)
	local tw = TweenService:Create(cfVal, TweenInfo.new(duration, style, dir), { Value = targetCFrame })
	tw.Completed:Connect(function()
		conn:Disconnect()
		cfVal:Destroy()
	end)
	tw:Play()
	return tw
end

-- ขยับเปลือกตาบน-ล่างสำหรับเอฟเฟกต์ลืมตากะพริบตาปริบๆ (openness: 0 = หลับตาสนิท, 1 = ลืมตาเต็มที่แบบมีแถบหนังบางๆ)
local function tweenEyelids(openness: number, duration: number, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	if not (eyelidTopRef and eyelidBottomRef) then
		return
	end
	local s = style or Enum.EasingStyle.Sine
	local d = dir or Enum.EasingDirection.InOut
	-- เมื่อ openness = 1 จะเหลือแถบดำภาพยนตร์บางๆ 0.09 บน-ล่าง
	local topHeight = 0.52 - openness * 0.43
	local botHeight = 0.52 - openness * 0.43
	TweenService:Create(eyelidTopRef, TweenInfo.new(duration, s, d), {
		Size = UDim2.fromScale(1, topHeight),
	}):Play()
	TweenService:Create(eyelidBottomRef, TweenInfo.new(duration, s, d), {
		Size = UDim2.fromScale(1, botHeight),
		Position = UDim2.fromScale(0, 1 - botHeight),
	}):Play()
end

-- วางมิ้นท์ให้เท้าแตะพื้นห้องเช่าพอดี
local function computeMintGroundPivot(mint: Model, groundPos: Vector3, lookAtPos: Vector3): CFrame
	local curPivot = mint:GetPivot()
	local lf = mint:FindFirstChild("LeftFoot")
	local hipToFoot = 2.15
	if lf and lf:IsA("BasePart") then
		hipToFoot = curPivot.Position.Y - (lf.Position.Y - lf.Size.Y * 0.5)
	end
	local pos = Vector3.new(groundPos.X, groundPos.Y + hipToFoot, groundPos.Z)
	local flatLook = Vector3.new(lookAtPos.X, pos.Y, lookAtPos.Z)
	return CFrame.lookAt(pos, flatLook)
end

-- ระบบแอนิเมชัน R15 ของมิ้นท์ (เดินเข้ามา -> เงยหน้ามองผู้เล่น -> โบกมือ/คุย/พยักหน้า/ไอเบาๆ)
local function startMintProceduralAnimator(mint: Model, myToken: number)
	local joints: { [string]: Motor6D } = {}
	for _, d in ipairs(mint:GetDescendants()) do
		if d:IsA("Motor6D") then
			joints[d.Name] = d
		end
	end

	local function setJoint(name: string, cf: CFrame, alpha: number)
		local j = joints[name]
		if j then
			j.Transform = j.Transform:Lerp(cf, alpha)
		end
	end

	if activeMintConn then
		activeMintConn:Disconnect()
	end
	local t0 = os.clock()
	activeMintConn = RunService.RenderStepped:Connect(function(dt: number)
		if myToken ~= cutsceneToken or mint.Parent == nil then
			return
		end
		local now = os.clock()
		local t = now - t0
		local modeT = now - mintAnimModeStartedAt
		local alpha = math.clamp(dt * 11, 0, 1)

		local mode = mintAnimMode
		if mode == "Walk" then
			local stride = math.sin(t * 7.8)
			local kneeL = math.max(0, -math.cos(t * 7.8)) * math.rad(-32)
			local kneeR = math.max(0, math.cos(t * 7.8)) * math.rad(-32)
			setJoint("Waist", CFrame.new(0, math.abs(stride) * 0.06, 0) * CFrame.Angles(math.rad(4), stride * math.rad(6), 0), alpha)
			setJoint("Neck", CFrame.Angles(math.rad(14), math.sin(t * 3.5) * math.rad(4), 0), alpha)
			setJoint("LeftHip", CFrame.Angles(stride * math.rad(28), 0, 0), alpha)
			setJoint("RightHip", CFrame.Angles(-stride * math.rad(28), 0, 0), alpha)
			setJoint("LeftKnee", CFrame.Angles(kneeL, 0, 0), alpha)
			setJoint("RightKnee", CFrame.Angles(kneeR, 0, 0), alpha)
			setJoint("LeftShoulder", CFrame.Angles(-stride * math.rad(24), 0, math.rad(-6)), alpha)
			setJoint("RightShoulder", CFrame.Angles(stride * math.rad(24), 0, math.rad(6)), alpha)
			setJoint("LeftElbow", CFrame.Angles(math.rad(16), 0, 0), alpha)
			setJoint("RightElbow", CFrame.Angles(math.rad(16), 0, 0), alpha)
		elseif mode == "Wave" then
			-- เงยหน้ามองผู้เล่น + ยกมือขวาโบกทักอย่างร่าเริง
			local breath = math.sin(t * 2.6) * 0.03
			local wave = math.sin(modeT * 9.5) * math.rad(20)
			setJoint("Waist", CFrame.new(0, breath, 0) * CFrame.Angles(math.rad(4), math.rad(-5), math.sin(t * 2.2) * math.rad(3)), alpha)
			setJoint("Neck", CFrame.Angles(math.rad(22), math.sin(t * 3.0) * math.rad(6), math.rad(6)), alpha)
			setJoint("LeftHip", CFrame.identity, alpha)
			setJoint("RightHip", CFrame.identity, alpha)
			setJoint("LeftKnee", CFrame.identity, alpha)
			setJoint("RightKnee", CFrame.identity, alpha)
			setJoint("LeftShoulder", CFrame.Angles(math.rad(10), 0, math.rad(-10)), alpha)
			setJoint("LeftElbow", CFrame.Angles(math.rad(22), 0, 0), alpha)
			setJoint("RightShoulder", CFrame.Angles(math.rad(128), 0, math.rad(22) + wave * 0.6), alpha)
			setJoint("RightElbow", CFrame.Angles(math.rad(36), 0, wave), alpha)
		elseif mode == "Talk" then
			-- เงยหน้าคุยอย่างมีชีวิตชีวา ขยับมือประกอบการพูด + เอียงหัวตามจังหวะ
			local breath = math.sin(t * 2.8) * 0.03
			local gestL = math.sin(t * 4.2) * math.rad(14)
			local gestR = math.cos(t * 3.8) * math.rad(16)
			setJoint("Waist", CFrame.new(0, breath, 0) * CFrame.Angles(math.rad(5), math.sin(t * 1.9) * math.rad(5), 0), alpha)
			setJoint("Neck", CFrame.Angles(math.rad(22) + math.sin(t * 4.5) * math.rad(4), math.sin(t * 2.4) * math.rad(7), math.cos(t * 2.1) * math.rad(5)), alpha)
			setJoint("LeftHip", CFrame.identity, alpha)
			setJoint("RightHip", CFrame.identity, alpha)
			setJoint("LeftKnee", CFrame.identity, alpha)
			setJoint("RightKnee", CFrame.identity, alpha)
			setJoint("LeftShoulder", CFrame.Angles(math.rad(26) + gestL, 0, math.rad(-12)), alpha)
			setJoint("LeftElbow", CFrame.Angles(math.rad(46) + gestL * 0.5, 0, 0), alpha)
			setJoint("RightShoulder", CFrame.Angles(math.rad(32) + gestR, 0, math.rad(12)), alpha)
			setJoint("RightElbow", CFrame.Angles(math.rad(52) + gestR * 0.5, 0, 0), alpha)
		elseif mode == "Listen" then
			-- ตั้งใจฟังและพยักหน้ายิ้มๆ
			local nod = math.sin(modeT * 5.2) * math.rad(9)
			setJoint("Waist", CFrame.new(0, math.sin(t * 2.4) * 0.02, 0) * CFrame.Angles(math.rad(4), 0, 0), alpha)
			setJoint("Neck", CFrame.Angles(math.rad(20) + nod, 0, math.rad(4)), alpha)
			setJoint("LeftShoulder", CFrame.Angles(math.rad(14), 0, math.rad(-8)), alpha)
			setJoint("RightShoulder", CFrame.Angles(math.rad(14), 0, math.rad(8)), alpha)
			setJoint("LeftElbow", CFrame.Angles(math.rad(28), 0, 0), alpha)
			setJoint("RightElbow", CFrame.Angles(math.rad(28), 0, 0), alpha)
		elseif mode == "Cough" then
			-- ไอเบาๆ ยกมือป้องปากช่วงต้น แล้วเงยหน้าเตือนพี่เรื่องหน้ากาก
			local coughing = modeT < 1.05
			local coughBob = if coughing then math.sin(modeT * 16) * math.rad(-7) else 0
			setJoint("Waist", CFrame.Angles(math.rad(if coughing then 10 else 4), 0, 0), alpha)
			setJoint("Neck", CFrame.Angles(math.rad(if coughing then 6 else 22) + coughBob, 0, 0), alpha)
			setJoint("LeftShoulder", CFrame.Angles(math.rad(16), 0, math.rad(-10)), alpha)
			setJoint("LeftElbow", CFrame.Angles(math.rad(32), 0, 0), alpha)
			if coughing then
				setJoint("RightShoulder", CFrame.Angles(math.rad(78), math.rad(-26), math.rad(-18)), alpha)
				setJoint("RightElbow", CFrame.Angles(math.rad(88), 0, 0), alpha)
			else
				setJoint("RightShoulder", CFrame.Angles(math.rad(34), 0, math.rad(14)), alpha)
				setJoint("RightElbow", CFrame.Angles(math.rad(48), 0, 0), alpha)
			end
		else
			-- Idle ยืนรอเงยหน้ามองผู้เล่นอย่างน่ารัก
			local breath = math.sin(t * 2.4) * 0.025
			setJoint("Waist", CFrame.new(0, breath, 0) * CFrame.Angles(math.rad(3), math.sin(t * 1.2) * math.rad(3), 0), alpha)
			setJoint("Neck", CFrame.Angles(math.rad(22), math.sin(t * 1.5) * math.rad(5), math.sin(t * 1.1) * math.rad(3)), alpha)
			setJoint("LeftHip", CFrame.identity, alpha)
			setJoint("RightHip", CFrame.identity, alpha)
			setJoint("LeftKnee", CFrame.identity, alpha)
			setJoint("RightKnee", CFrame.identity, alpha)
			setJoint("LeftShoulder", CFrame.Angles(math.rad(8), 0, math.rad(-6)), alpha)
			setJoint("RightShoulder", CFrame.Angles(math.rad(8), 0, math.rad(6)), alpha)
			setJoint("LeftElbow", CFrame.Angles(math.rad(18), 0, 0), alpha)
			setJoint("RightElbow", CFrame.Angles(math.rad(18), 0, 0), alpha)
		end
	end)
end

local function setMintMode(mode: MintAnimMode)
	mintAnimMode = mode
	mintAnimModeStartedAt = os.clock()
end

local function typewriterText(label: TextLabel, fullText: string, myToken: number, totalDuration: number)
	label.Text = fullText
	label.MaxVisibleGraphemes = 0
	local totalChars = utf8.len(fullText) or #fullText
	if totalChars <= 0 then
		label.MaxVisibleGraphemes = -1
		return
	end
	local charDelay = math.clamp((totalDuration * 0.55) / totalChars, 0.015, 0.04)
	task.spawn(function()
		for i = 1, totalChars do
			if myToken ~= cutsceneToken then
				return
			end
			label.MaxVisibleGraphemes = i
			task.wait(charDelay)
		end
		if myToken == cutsceneToken then
			label.MaxVisibleGraphemes = -1
		end
	end)
end

-- มุมกล้องสำหรับช็อตตลาดเช้า (ช็อต 3 และ 4)
local function getMarketShotCFrame(shotIndex: number): (CFrame, number)
	if shotIndex == 3 then
		return CFrame.lookAt(Vector3.new(-6, 4.6, 65), Vector3.new(-15.5, 3.6, 58)), 56
	else
		return CFrame.lookAt(Vector3.new(22, 22, 92), Vector3.new(0, 2, 42)), 66
	end
end

-- รอผู้เล่นกดปุ่ม "ต่อไป ›" (หรือกด Enter/Space) หลังจบบทมิ้นท์
local function waitForNextButton(myToken: number): boolean
	waitingForNext = true
	nextConfirmed = false
	if nextBtnRef then
		nextBtnRef.Visible = true
	end

	activeNextInputConn = UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if not waitingForNext then
			return
		end
		if not gameProcessed and (input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.Space) then
			nextConfirmed = true
		end
	end)

	while waitingForNext and not nextConfirmed and myToken == cutsceneToken do
		task.wait(0.05)
	end

	waitingForNext = false
	if activeNextInputConn then
		activeNextInputConn:Disconnect()
		activeNextInputConn = nil
	end
	if nextBtnRef then
		nextBtnRef.Visible = false
	end
	return myToken == cutsceneToken
end

-- =========================================================================
-- ลำดับฉากห้องเช่า: ลืมตากะพริบปริบๆ -> หันปิดปลุก -> ลุกนั่งบนเตียง -> มิ้นท์เดินมาเงยหน้าคุย
-- =========================================================================
local function playBedroomWakeupAndMintScene(cam: Camera, myToken: number, playerName: string): boolean
	local scene = Workspace:FindFirstChild("SceneQ1")
	local room = if scene then scene:FindFirstChild("RentalRoom") else nil
	local phone = if room then room:FindFirstChild("AlarmPhone") else nil
	local mint = findMintModel()
	local rrOrigin = Vector3.new(-90, 0.5, 140)
	local floorY = rrOrigin.Y + 0.25

	if not (phone and phone:IsA("BasePart")) then
		return false
	end

	savedPhoneCFrame = phone.CFrame
	local basePhoneCf = phone.CFrame
	local phonePos = basePhoneCf.Position
	local alarmGui = phone:FindFirstChild("AlarmScreenGui")
	local badge = if alarmGui then alarmGui:FindFirstChild("AlarmBadge", true) else nil

	-- เตรียมมิ้นท์ไว้ฝั่งโต๊ะญี่ปุ่นกลางห้อง เพื่อเดินเข้ามาหาผู้เล่นตอนลุกขึ้นนั่ง
	local mintStartGround = rrOrigin + Vector3.new(2.4, 0.25, 1.4)
	local mintBedsideGround = rrOrigin + Vector3.new(-1.15, 0.25, -1.65)
	local seatedEyePos = rrOrigin + Vector3.new(-5.15, 4.35, -4.55)

	if mint then
		savedMintCFrame = mint:GetPivot()
		mint:PivotTo(computeMintGroundPivot(mint, Vector3.new(mintStartGround.X, floorY, mintStartGround.Z), seatedEyePos))
		setMintMode("Idle")
		startMintProceduralAnimator(mint, myToken)
	end

	-- 1. เริ่มต้น: นอนบนหมอน หลับตาสนิท + เบลอตอนเพิ่งตื่น + มือถือกำลังสั่นปลุกอยู่ข้างเตียง
	local blur = Instance.new("BlurEffect")
	blur.Name = "WakeupBlur"
	blur.Size = 22
	blur.Parent = Lighting
	activeBlurEffect = blur

	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 64
	local lyingEyePos = rrOrigin + Vector3.new(-5.45, 2.55, -5.55)
	local lyingLookUp = rrOrigin + Vector3.new(-1.8, 6.2, -5.2)
	cam.CFrame = CFrame.lookAt(lyingEyePos, lyingLookUp)

	if eyelidTopRef and eyelidBottomRef then
		eyelidTopRef.Size = UDim2.fromScale(1, 0.52)
		eyelidBottomRef.Size = UDim2.fromScale(1, 0.52)
		eyelidBottomRef.Position = UDim2.fromScale(0, 0.48)
	end

	-- มือถือเริ่มสั่นปลุกทันทีตั้งแต่วินาทีแรก
	local vibeStart = os.clock()
	activeVibeConn = RunService.RenderStepped:Connect(function()
		if myToken ~= cutsceneToken then
			return
		end
		local t = os.clock() - vibeStart
		local cycle = t % 0.8
		if cycle < 0.55 then
			local shakeX = math.sin(t * 78) * 0.028
			local shakeZ = math.cos(t * 64) * 0.022
			local shakeYaw = math.sin(t * 55) * math.rad(2.8)
			phone.CFrame = basePhoneCf * CFrame.new(shakeX, 0, shakeZ) * CFrame.Angles(0, shakeYaw, 0)
			if badge and badge:IsA("TextLabel") then
				badge.BackgroundColor3 = if math.floor(t * 8) % 2 == 0
					then Color3.fromRGB(238, 68, 68)
					else Color3.fromRGB(255, 134, 96)
			end
		else
			phone.CFrame = basePhoneCf
		end
	end)

	-- ค่อยๆ ลืมตากะพริบตาปริบๆ เหมือนคนเพิ่งตื่น (2 จังหวะ)
	task.wait(0.35)
	if myToken ~= cutsceneToken then return false end

	-- กะพริบครั้งที่ 1: ปรือตาขึ้นครึ่งหนึ่งแล้วหลับลงเบาๆ
	tweenEyelids(0.42, 0.55)
	TweenService:Create(blur, TweenInfo.new(0.55), { Size = 14 }):Play()
	task.wait(0.60)
	if myToken ~= cutsceneToken then return false end

	tweenEyelids(0.05, 0.24)
	task.wait(0.28)
	if myToken ~= cutsceneToken then return false end

	-- กะพริบครั้งที่ 2: ลืมตาเกือบเต็ม -> กะพริบเร็ว 1 ที -> ลืมตาชัดเต็มที่!
	tweenEyelids(0.78, 0.42)
	TweenService:Create(blur, TweenInfo.new(0.45), { Size = 6 }):Play()
	task.wait(0.46)
	if myToken ~= cutsceneToken then return false end

	tweenEyelids(0.12, 0.14)
	task.wait(0.16)
	if myToken ~= cutsceneToken then return false end

	tweenEyelids(1.0, 0.38)
	TweenService:Create(blur, TweenInfo.new(0.55), { Size = 0 }):Play()
	task.wait(0.45)
	if myToken ~= cutsceneToken then return false end

	-- 2. หันหน้าไปมองนาฬิกาปลุกข้างเตียง แล้วเอื้อมมือไปกดปิดเสียงปลุก
	local lookPhoneCf = CFrame.lookAt(phonePos + Vector3.new(-0.95, 1.15, 1.35), phonePos + Vector3.new(0.05, 0.02, -0.05))
	TweenService:Create(cam, TweenInfo.new(0.95, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
		CFrame = lookPhoneCf,
		FieldOfView = 44,
	}):Play()
	task.wait(1.05)
	if myToken ~= cutsceneToken then return false end

	local btnWorldPos = (basePhoneCf * CFrame.new(0, 0.08, 0.30)).Position
	local handApproach = CFrame.lookAt(btnWorldPos + Vector3.new(-0.65, 0.85, 1.20), btnWorldPos)
	local handHover = CFrame.lookAt(btnWorldPos + Vector3.new(-0.18, 0.38, 0.42), btnWorldPos)
	local handPress = CFrame.lookAt(btnWorldPos + Vector3.new(-0.14, 0.14, 0.38), btnWorldPos)

	local hand = createCutsceneHand(handApproach)
	activeHandModel = hand

	tweenModelCFrame(hand, handHover, 0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	task.wait(0.42)
	if myToken ~= cutsceneToken then return false end

	tweenModelCFrame(hand, handPress, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(0.16)
	if myToken ~= cutsceneToken then return false end

	-- ปิดปลุกสำเร็จ!
	if activeVibeConn then
		activeVibeConn:Disconnect()
		activeVibeConn = nil
	end
	phone.CFrame = basePhoneCf
	if badge and badge:IsA("TextLabel") then
		badge.BackgroundColor3 = Color3.fromRGB(42, 178, 128)
		badge.Text = "ปิดแล้ว ✓"
	end

	task.wait(0.20)
	if myToken ~= cutsceneToken then return false end

	tweenModelCFrame(hand, handApproach, 0.34, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(0.35)
	if activeHandModel then
		activeHandModel:Destroy()
		activeHandModel = nil
	end
	if myToken ~= cutsceneToken then return false end

	-- 3. ลุกขึ้นนั่งบนเตียงอย่างเป็นธรรมชาติ (ยกตัวขึ้น + หันมามองกลางห้อง)
	local midSitCf = CFrame.lookAt(rrOrigin + Vector3.new(-4.95, 3.65, -4.85), rrOrigin + Vector3.new(-0.6, 3.2, -1.6))
	local seatedCf = CFrame.lookAt(seatedEyePos, rrOrigin + Vector3.new(-1.3, 3.0, -2.0))

	TweenService:Create(cam, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = midSitCf,
		FieldOfView = 58,
	}):Play()
	task.wait(0.62)
	if myToken ~= cutsceneToken then return false end

	TweenService:Create(cam, TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
		CFrame = seatedCf,
		FieldOfView = 56,
	}):Play()

	-- 4. มิ้นท์เดินเข้ามาหาข้างเตียง พร้อมแอนิเมชันเดินขยับแขนขา R15!
	if mint then
		setMintMode("Walk")
		local targetPivot = computeMintGroundPivot(mint, Vector3.new(mintBedsideGround.X, floorY, mintBedsideGround.Z), seatedEyePos)
		tweenModelCFrame(mint, targetPivot, 1.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

		-- กล้องค่อยๆ โฟกัสลงมามองมิ้นท์ที่เดินเข้ามาและเงยหน้าคุยด้วย (เห็นทั้งหน้า หมวก และท่าโบกมือชัดๆ)
		local mintChestPos = targetPivot.Position + Vector3.new(0, 0.85, 0)
		task.delay(0.45, function()
			if myToken == cutsceneToken then
				TweenService:Create(cam, TweenInfo.new(1.15, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
					CFrame = CFrame.lookAt(seatedEyePos, mintChestPos),
					FieldOfView = 62,
				}):Play()
			end
		end)

		task.wait(1.60)
		if myToken ~= cutsceneToken then return false end
	else
		task.wait(0.8)
	end

	-- 5. มิ้นท์เงยหน้าคุยกับผู้เล่น (บทพูดทั้ง 4 บรรทัดในห้องเช่า)
	if dialogueBoxRef then
		dialogueBoxRef.Visible = true
	end

	local modeByLineId: { [string]: MintAnimMode } = {
		RIDER_Q1_MINT_AWAKE = "Wave",
		RIDER_Q1_MINT_WAKE = "Talk",
		RIDER_Q1_PLAYER_REPLY = "Listen",
		RIDER_Q1_MINT_MASK = "Cough",
	}

	for _, line in ipairs(RiderQuestData.Q1OpeningLines) do
		if line.shotIndex ~= 2 then
			continue
		end
		if myToken ~= cutsceneToken then return false end

		local m = modeByLineId[line.id] or "Talk"
		setMintMode(m)

		if speakerLabelRef then
			speakerLabelRef.Text = RiderQuestData.FormatLine(line.speaker, playerName)
		end
		if bodyLabelRef then
			local formatted = RiderQuestData.FormatLine(line.text, playerName)
			typewriterText(bodyLabelRef, formatted, myToken, line.duration)
		end

		task.wait(line.duration)
		if myToken ~= cutsceneToken then return false end
	end

	-- 6. จบบทมิ้นท์ -> มิ้นท์ยืนเงยหน้ายิ้มรอ + โชว์ปุ่ม "ต่อไป ›" ให้ผู้เล่นกดไปคัตซีนอื่น!
	setMintMode("Idle")
	local okNext = waitForNextButton(myToken)
	if not okNext then
		return false
	end

	-- Fade ดำนุ่มนวลเพื่อตัดไปฉากตลาดเช้า (ลุงโจ๊ก)
	if fadeOverlayRef then
		TweenService:Create(fadeOverlayRef, TweenInfo.new(0.42, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
			BackgroundTransparency = 0,
		}):Play()
		task.wait(0.45)
	end
	if myToken ~= cutsceneToken then return false end

	if activeMintConn then
		activeMintConn:Disconnect()
		activeMintConn = nil
	end
	return true
end

function RiderQ1CutsceneController.StopCutscene()
	cutsceneToken += 1
	cutsceneActive = false
	cleanupCutsceneEffects()
	setNpcTagsVisible(true)
	if cutsceneGuiRef then
		cutsceneGuiRef.Enabled = false
	end
	local cam = Workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Custom
		cam.FieldOfView = RiderConstants.FOV_NORMAL
	end
end

function RiderQ1CutsceneController.PlayOpeningCutscene(onFinished: () -> ())
	if not (cutsceneGuiRef and speakerLabelRef and bodyLabelRef) then
		onFinished()
		return
	end
	if cutsceneActive then
		return
	end

	cutsceneToken += 1
	local myToken = cutsceneToken
	cutsceneActive = true
	cutsceneGuiRef.Enabled = true
	setNpcTagsVisible(false)

	if dialogueBoxRef then
		dialogueBoxRef.Visible = false
	end
	if nextBtnRef then
		nextBtnRef.Visible = false
	end
	if fadeOverlayRef then
		fadeOverlayRef.BackgroundTransparency = 1
	end

	local localPlayer = Players.LocalPlayer
	local playerName = localPlayer.DisplayName

	task.spawn(function()
		local cam = Workspace.CurrentCamera
		if not cam then
			RiderQ1CutsceneController.StopCutscene()
			onFinished()
			return
		end

		-- ส่วนที่ 1: ฉากห้องเช่า (ลืมตากะพริบ -> ปิดนาฬิกาปลุก -> ลุกนั่ง -> มิ้นท์เดินมาคุย -> ปุ่มต่อไป)
		local okBedroom = playBedroomWakeupAndMintScene(cam, myToken, playerName)
		if not okBedroom or myToken ~= cutsceneToken then
			return
		end

		-- ส่วนที่ 2: ฉากตลาดเช้า (แผงโจ๊กลุงโจ๊ก -> มุมกว้างตลาดเช้า)
		local lastShot = -1
		for _, line in ipairs(RiderQuestData.Q1OpeningLines) do
			if line.shotIndex < 3 then
				continue
			end
			if myToken ~= cutsceneToken then
				return
			end

			if line.shotIndex ~= lastShot then
				lastShot = line.shotIndex
				local targetCf, targetFov = getMarketShotCFrame(line.shotIndex)
				cam.CameraType = Enum.CameraType.Scriptable
				if line.shotIndex == 3 then
					cam.CFrame = targetCf
					cam.FieldOfView = targetFov
					if fadeOverlayRef then
						TweenService:Create(fadeOverlayRef, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
							BackgroundTransparency = 1,
						}):Play()
					end
				else
					TweenService:Create(
						cam,
						TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
						{ CFrame = targetCf, FieldOfView = targetFov }
					):Play()
				end
			end

			if speakerLabelRef then
				speakerLabelRef.Text = RiderQuestData.FormatLine(line.speaker, playerName)
			end
			if bodyLabelRef then
				local formatted = RiderQuestData.FormatLine(line.text, playerName)
				typewriterText(bodyLabelRef, formatted, myToken, line.duration)
			end

			task.wait(line.duration)
		end

		if myToken ~= cutsceneToken then
			return
		end
		RiderQ1CutsceneController.StopCutscene()
		onFinished()
	end)
end

function RiderQ1CutsceneController.SetJokeChoiceVisible(visible: boolean)
	if choiceGuiRef then
		choiceGuiRef.Enabled = visible
	end
end

function RiderQ1CutsceneController.Start(onSkipRequested: () -> (), onJokeChoiceSelected: (accept: boolean) -> ())
	if started then
		return
	end
	started = true

	local localPlayer = Players.LocalPlayer
	local playerGui = localPlayer:WaitForChild("PlayerGui")

	-- 1. UI คัตซีนเปิดเควส (เปลือกตาลืมตา/แถบดำภาพยนตร์ + Fade + กล่องบทพูด + ปุ่มต่อไป + ปุ่มข้าม)
	local existing = playerGui:FindFirstChild("RiderCutsceneGui")
	if existing then existing:Destroy() end

	local gui = Instance.new("ScreenGui")
	gui.Name = "RiderCutsceneGui"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 25
	gui.Enabled = false
	gui.Parent = playerGui
	cutsceneGuiRef = gui

	-- เปลือกตาบน-ล่าง (ตอนเปิดเต็มที่จะกลายเป็นแถบดำภาพยนตร์ 0.09)
	local eyelidTop = Instance.new("Frame")
	eyelidTop.Name = "EyelidTop"
	eyelidTop.Position = UDim2.fromScale(0, 0)
	eyelidTop.Size = UDim2.fromScale(1, 0.52)
	eyelidTop.BackgroundColor3 = Color3.fromRGB(6, 8, 14)
	eyelidTop.BorderSizePixel = 0
	eyelidTop.ZIndex = 2
	eyelidTop.Parent = gui
	eyelidTopRef = eyelidTop

	local eyelidBottom = Instance.new("Frame")
	eyelidBottom.Name = "EyelidBottom"
	eyelidBottom.Position = UDim2.fromScale(0, 0.48)
	eyelidBottom.Size = UDim2.fromScale(1, 0.52)
	eyelidBottom.BackgroundColor3 = Color3.fromRGB(6, 8, 14)
	eyelidBottom.BorderSizePixel = 0
	eyelidBottom.ZIndex = 2
	eyelidBottom.Parent = gui
	eyelidBottomRef = eyelidBottom

	local fade = Instance.new("Frame")
	fade.Name = "FadeOverlay"
	fade.Size = UDim2.fromScale(1, 1)
	fade.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	fade.BackgroundTransparency = 1
	fade.BorderSizePixel = 0
	fade.ZIndex = 3
	fade.Parent = gui
	fadeOverlayRef = fade

	local topTag = Instance.new("TextLabel")
	topTag.Position = UDim2.fromOffset(24, 16)
	topTag.Size = UDim2.fromOffset(290, 34)
	topTag.BackgroundColor3 = COLOR_PANEL
	topTag.BackgroundTransparency = 0.2
	topTag.FontFace = FONT_BOLD
	topTag.Text = RiderQuestData.UiText.CutsceneHint
	topTag.TextColor3 = COLOR_ACCENT
	topTag.TextSize = 15
	topTag.ZIndex = 5
	topTag.Parent = gui
	makeCorner(topTag, 10)

	local skipBtn = Instance.new("TextButton")
	skipBtn.Name = "SkipCutsceneButton"
	skipBtn.AnchorPoint = Vector2.new(1, 0)
	skipBtn.Position = UDim2.new(1, -24, 0, 14)
	skipBtn.Size = UDim2.fromOffset(146, 42)
	skipBtn.BackgroundColor3 = COLOR_PANEL
	skipBtn.BorderSizePixel = 0
	skipBtn.FontFace = FONT_BOLD
	skipBtn.Text = RiderQuestData.UiText.SkipCutscene
	skipBtn.TextColor3 = COLOR_TEXT
	skipBtn.TextSize = 16
	skipBtn.ZIndex = 5
	skipBtn.Parent = gui
	makeCorner(skipBtn, 12)
	makeStroke(skipBtn, COLOR_ACCENT, 1.5)

	skipBtn.Activated:Connect(function()
		RiderQ1CutsceneController.StopCutscene()
		onSkipRequested()
	end)

	local dialogueBox = Instance.new("Frame")
	dialogueBox.AnchorPoint = Vector2.new(0.5, 1)
	dialogueBox.Position = UDim2.new(0.5, 0, 1, -22)
	dialogueBox.Size = UDim2.new(0.86, 0, 0, 122)
	dialogueBox.BackgroundColor3 = COLOR_PANEL
	dialogueBox.BackgroundTransparency = 0.1
	dialogueBox.BorderSizePixel = 0
	dialogueBox.ZIndex = 5
	dialogueBox.Parent = gui
	makeCorner(dialogueBox, 16)
	makeStroke(dialogueBox, COLOR_ACCENT, 1.5)
	dialogueBoxRef = dialogueBox

	local maxSize = Instance.new("UISizeConstraint")
	maxSize.MaxSize = Vector2.new(760, 140)
	maxSize.Parent = dialogueBox

	local speaker = Instance.new("TextLabel")
	speaker.Position = UDim2.fromOffset(20, 12)
	speaker.Size = UDim2.new(1, -180, 0, 26)
	speaker.BackgroundTransparency = 1
	speaker.FontFace = FONT_BOLD
	speaker.Text = ""
	speaker.TextColor3 = COLOR_ACCENT
	speaker.TextSize = 18
	speaker.TextXAlignment = Enum.TextXAlignment.Left
	speaker.ZIndex = 6
	speaker.Parent = dialogueBox
	speakerLabelRef = speaker

	local body = Instance.new("TextLabel")
	body.Position = UDim2.fromOffset(20, 42)
	body.Size = UDim2.new(1, -180, 1, -52)
	body.BackgroundTransparency = 1
	body.FontFace = FONT_REGULAR
	body.Text = ""
	body.TextColor3 = COLOR_TEXT
	body.TextSize = 18
	body.TextWrapped = true
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.ZIndex = 6
	body.Parent = dialogueBox
	bodyLabelRef = body

	-- ปุ่ม "ต่อไป ›" มุมขวาล่างของกล่องบทพูด (โผล่หลังจบบทมิ้นท์)
	local nextBtn = Instance.new("TextButton")
	nextBtn.Name = "NextCutsceneButton"
	nextBtn.AnchorPoint = Vector2.new(1, 1)
	nextBtn.Position = UDim2.new(1, -16, 1, -14)
	nextBtn.Size = UDim2.fromOffset(142, 44)
	nextBtn.BackgroundColor3 = COLOR_ACCENT
	nextBtn.BorderSizePixel = 0
	nextBtn.FontFace = FONT_BOLD
	nextBtn.Text = RiderQuestData.UiText.NextCutscene
	nextBtn.TextColor3 = Color3.fromRGB(16, 20, 30)
	nextBtn.TextSize = 17
	nextBtn.Visible = false
	nextBtn.ZIndex = 7
	nextBtn.Parent = dialogueBox
	makeCorner(nextBtn, 12)
	nextBtnRef = nextBtn

	nextBtn.Activated:Connect(function()
		if waitingForNext then
			nextConfirmed = true
		end
	end)

	-- 2. หน้าต่างตัวเลือกย่อยลุงโจ๊ก (ก่อนออเดอร์ 3)
	local existingChoice = playerGui:FindFirstChild("RiderJokeChoiceGui")
	if existingChoice then existingChoice:Destroy() end

	local cGui = Instance.new("ScreenGui")
	cGui.Name = "RiderJokeChoiceGui"
	cGui.IgnoreGuiInset = true
	cGui.ResetOnSpawn = false
	cGui.DisplayOrder = 26
	cGui.Enabled = false
	cGui.Parent = playerGui
	choiceGuiRef = cGui

	local backdrop = Instance.new("TextButton")
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.fromRGB(8, 12, 20)
	backdrop.BackgroundTransparency = 0.35
	backdrop.BorderSizePixel = 0
	backdrop.Text = ""
	backdrop.AutoButtonColor = false
	backdrop.Modal = true
	backdrop.Parent = cGui

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.new(0.9, 0, 0, 270)
	panel.BackgroundColor3 = COLOR_PANEL
	panel.BorderSizePixel = 0
	panel.Parent = backdrop
	makeCorner(panel, 18)
	makeStroke(panel, COLOR_ACCENT, 2)

	local pMax = Instance.new("UISizeConstraint")
	pMax.MaxSize = Vector2.new(560, 300)
	pMax.Parent = panel

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 18)
	pad.PaddingBottom = UDim.new(0, 18)
	pad.PaddingLeft = UDim.new(0, 20)
	pad.PaddingRight = UDim.new(0, 20)
	pad.Parent = panel

	local lay = Instance.new("UIListLayout")
	lay.Padding = UDim.new(0, 12)
	lay.SortOrder = Enum.SortOrder.LayoutOrder
	lay.Parent = panel

	local cTitle = Instance.new("TextLabel")
	cTitle.Size = UDim2.new(1, 0, 0, 26)
	cTitle.LayoutOrder = 1
	cTitle.BackgroundTransparency = 1
	cTitle.FontFace = FONT_BOLD
	cTitle.Text = "ลุงโจ๊กขอความช่วยเหลือ"
	cTitle.TextColor3 = COLOR_ACCENT
	cTitle.TextSize = 20
	cTitle.TextXAlignment = Enum.TextXAlignment.Left
	cTitle.Parent = panel

	local cBody = Instance.new("TextLabel")
	cBody.Size = UDim2.new(1, 0, 0, 62)
	cBody.LayoutOrder = 2
	cBody.BackgroundTransparency = 1
	cBody.FontFace = FONT_REGULAR
	cBody.Text = RiderQuestData.Q1MidLines.JOKE_ASK.text
	cBody.TextColor3 = COLOR_TEXT
	cBody.TextSize = 16
	cBody.TextWrapped = true
	cBody.TextXAlignment = Enum.TextXAlignment.Left
	cBody.Parent = panel

	local acceptBtn = Instance.new("TextButton")
	acceptBtn.Size = UDim2.new(1, 0, 0, 50)
	acceptBtn.LayoutOrder = 3
	acceptBtn.BackgroundColor3 = Color3.fromRGB(38, 174, 124)
	acceptBtn.BorderSizePixel = 0
	acceptBtn.FontFace = FONT_BOLD
	acceptBtn.Text = RiderQuestData.Q1JokeChoices.Accept
	acceptBtn.TextColor3 = Color3.fromRGB(10, 22, 18)
	acceptBtn.TextSize = 15
	acceptBtn.Parent = panel
	makeCorner(acceptBtn, 12)

	local declineBtn = Instance.new("TextButton")
	declineBtn.Size = UDim2.new(1, 0, 0, 50)
	declineBtn.LayoutOrder = 4
	declineBtn.BackgroundColor3 = Color3.fromRGB(54, 66, 92)
	declineBtn.BorderSizePixel = 0
	declineBtn.FontFace = FONT_BOLD
	declineBtn.Text = RiderQuestData.Q1JokeChoices.Decline
	declineBtn.TextColor3 = COLOR_TEXT
	declineBtn.TextSize = 15
	declineBtn.Parent = panel
	makeCorner(declineBtn, 12)

	acceptBtn.Activated:Connect(function()
		cGui.Enabled = false
		onJokeChoiceSelected(true)
	end)
	declineBtn.Activated:Connect(function()
		cGui.Enabled = false
		onJokeChoiceSelected(false)
	end)
end

return RiderQ1CutsceneController
