--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local RiderConstants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RiderConstants") :: ModuleScript)
local RiderQuestData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RiderQuestData") :: ModuleScript)

local FONT_REGULAR = Font.fromEnum(Enum.Font.BuilderSans)
local FONT_BOLD = Font.fromEnum(Enum.Font.BuilderSansBold)

local COLOR_PANEL = Color3.fromRGB(16, 22, 36)
local COLOR_ACCENT = Color3.fromRGB(245, 185, 66)
local COLOR_TEXT = Color3.fromRGB(244, 247, 252)

local RiderQ1CutsceneController = {}

local started = false
local cutsceneToken = 0
local cutsceneActive = false
local cutsceneGuiRef: ScreenGui? = nil
local speakerLabelRef: TextLabel? = nil
local bodyLabelRef: TextLabel? = nil
local dialogueBoxRef: Frame? = nil
local fadeOverlayRef: Frame? = nil
local topBarRef: Frame? = nil
local bottomBarRef: Frame? = nil
local choiceGuiRef: ScreenGui? = nil

-- อ้างอิงชั่วคราวสำหรับคืนค่าหลังจบ/ข้ามช็อต 1
local activeVibeConn: RBXScriptConnection? = nil
local activeHandModel: Model? = nil
local savedPhoneCFrame: CFrame? = nil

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

local function cleanupShot1Props()
	if activeVibeConn then
		activeVibeConn:Disconnect()
		activeVibeConn = nil
	end
	if activeHandModel then
		activeHandModel:Destroy()
		activeHandModel = nil
	end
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
end

-- สร้างมือผู้เล่น 3 มิติชั่วคราวสำหรับยื่นเข้ามากดปิดนาฬิกาปลุกในช็อต 1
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

	-- นิ้วชี้ชี้ลงไปกดปุ่ม + นิ้วอื่นๆ + แขนเสื้อไรเดอร์
	addSegment("IndexFinger", Vector3.new(0.11, 0.11, 0.42), CFrame.new(-0.12, -0.04, -0.38) * CFrame.Angles(math.rad(-14), 0, 0), skinColor)
	addSegment("OtherFingers", Vector3.new(0.28, 0.14, 0.24), CFrame.new(0.08, -0.05, -0.26), skinColor)
	addSegment("Thumb", Vector3.new(0.11, 0.11, 0.26), CFrame.new(-0.26, -0.04, -0.10) * CFrame.Angles(0, math.rad(28), 0), skinColor)
	addSegment("Wrist", Vector3.new(0.38, 0.20, 0.65), CFrame.new(0, 0.04, 0.52), skinColor)
	addSegment("ForearmSleeve", Vector3.new(0.48, 0.30, 1.45), CFrame.new(0, 0.08, 1.50), sleeveColor)

	return hand
end

-- เลื่อน Model ที่มีหลายชิ้นที่ Anchored อย่างนุ่มนวลด้วย CFrameValue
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

-- พิมพ์ข้อความทีละตัวอักษร (Typewriter) ที่รองรับ UTF-8 ภาษาไทยอย่างปลอดภัย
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

-- มุมกล้องสำหรับช็อต 2–4 (ห้องเช่ามิ้นท์ -> แผงโจ๊กลุงโจ๊ก -> มุมกว้างตลาดเช้า)
local function getShotCFrame(shotIndex: number): (CFrame, number)
	local rrOrigin = Vector3.new(-90, 0.5, 140)
	if shotIndex == 2 then
		-- เห็นน้องมิ้นท์ชัดๆ พร้อมเตียง ภาพวาดสีเทียน และหน้าต่างแดดเช้า
		return CFrame.lookAt(rrOrigin + Vector3.new(2.8, 3.8, 2.2), rrOrigin + Vector3.new(-2.8, 3.0, -3.2)), 58
	elseif shotIndex == 3 then
		-- แผงโจ๊กลุงโจ๊กพร้อมไอน้ำและลุงโจ๊ก
		return CFrame.lookAt(Vector3.new(-6, 4.6, 65), Vector3.new(-15.5, 3.6, 58)), 56
	else
		-- มุมกว้างตลาดเช้าก่อนลงสู่สกู๊ตเตอร์
		return CFrame.lookAt(Vector3.new(22, 22, 92), Vector3.new(0, 2, 42)), 66
	end
end

-- แอนิเมชันช็อต 1: โคลสอัพมือถือ 2026 สั่นปลุก -> มือผู้เล่นกดปิด -> แพนกล้องเปิดห้องเช่าและน้องมิ้นท์
local function playShot1AlarmSequence(cam: Camera?, myToken: number): boolean
	local scene = Workspace:FindFirstChild("SceneQ1")
	local room = if scene then scene:FindFirstChild("RentalRoom") else nil
	local phone = if room then room:FindFirstChild("AlarmPhone") else nil
	local rrOrigin = Vector3.new(-90, 0.5, 140)

	if not (cam and phone and phone:IsA("BasePart")) then
		return false
	end

	savedPhoneCFrame = phone.CFrame
	local baseCf = phone.CFrame
	local phonePos = baseCf.Position

	local alarmGui = phone:FindFirstChild("AlarmScreenGui")
	local badge = if alarmGui then alarmGui:FindFirstChild("AlarmBadge", true) else nil

	-- 1A. โคลสอัพมือถือ 2026 ที่กำลังสั่นปลุก + ซูมเข้าช้าๆ
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 42
	cam.CFrame = CFrame.lookAt(phonePos + Vector3.new(0.85, 1.95, 1.45), phonePos + Vector3.new(0, 0.02, -0.05))

	-- Fade-in จากดำ + เลื่อนแถบดำแบบภาพยนตร์เข้า
	if fadeOverlayRef then
		fadeOverlayRef.BackgroundTransparency = 0
		TweenService:Create(fadeOverlayRef, TweenInfo.new(0.65, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
			BackgroundTransparency = 1,
		}):Play()
	end
	if topBarRef and bottomBarRef then
		TweenService:Create(topBarRef, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(0, 0),
		}):Play()
		TweenService:Create(bottomBarRef, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(0, 0.89),
		}):Play()
	end

	-- ซูมเข้ามือถือช้าๆ ระหว่างปลุก
	TweenService:Create(cam, TweenInfo.new(1.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
		FieldOfView = 36,
		CFrame = CFrame.lookAt(phonePos + Vector3.new(0.55, 1.65, 1.15), phonePos + Vector3.new(0, 0.02, 0.05)),
	}):Play()

	-- สั่นมือถือ + ปุ่มปลุกกะพริบ
	local vibeStart = os.clock()
	activeVibeConn = RunService.RenderStepped:Connect(function()
		if myToken ~= cutsceneToken then
			return
		end
		local t = os.clock() - vibeStart
		-- สั่นเป็นจังหวะ 0.55 วินาที เว้น 0.25 วินาทีเหมือนมือถือจริง
		local cycle = t % 0.8
		if cycle < 0.55 then
			local shakeX = math.sin(t * 78) * 0.028
			local shakeZ = math.cos(t * 64) * 0.022
			local shakeYaw = math.sin(t * 55) * math.rad(2.8)
			phone.CFrame = baseCf * CFrame.new(shakeX, 0, shakeZ) * CFrame.Angles(0, shakeYaw, 0)
			if badge and badge:IsA("TextLabel") then
				badge.BackgroundColor3 = if math.floor(t * 8) % 2 == 0
					then Color3.fromRGB(238, 68, 68)
					else Color3.fromRGB(255, 134, 96)
			end
		else
			phone.CFrame = baseCf
		end
	end)

	task.wait(1.65)
	if myToken ~= cutsceneToken then
		return false
	end

	-- 1B. มือผู้เล่นยื่นเข้ามากดปุ่ม "ปิดนาฬิกาปลุก"
	local btnWorldPos = (baseCf * CFrame.new(0, 0.08, 0.30)).Position
	local handApproach = CFrame.lookAt(btnWorldPos + Vector3.new(0.85, 0.85, 1.25), btnWorldPos)
	local handHover = CFrame.lookAt(btnWorldPos + Vector3.new(0.22, 0.42, 0.46), btnWorldPos)
	local handPress = CFrame.lookAt(btnWorldPos + Vector3.new(0.16, 0.16, 0.42), btnWorldPos)

	local hand = createCutsceneHand(handApproach)
	activeHandModel = hand

	tweenModelCFrame(hand, handHover, 0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	task.wait(0.45)
	if myToken ~= cutsceneToken then
		return false
	end

	-- แตะปุ่มลงไป!
	tweenModelCFrame(hand, handPress, 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(0.17)
	if myToken ~= cutsceneToken then
		return false
	end

	-- หยุดสั่นทันที + เปลี่ยนปุ่มบนจอเป็น "ปิดแล้ว ✓"
	if activeVibeConn then
		activeVibeConn:Disconnect()
		activeVibeConn = nil
	end
	phone.CFrame = baseCf
	if badge and badge:IsA("TextLabel") then
		badge.BackgroundColor3 = Color3.fromRGB(42, 178, 128)
		badge.Text = "ปิดแล้ว ✓"
	end

	task.wait(0.22)
	if myToken ~= cutsceneToken then
		return false
	end

	-- ถอนมือออก
	tweenModelCFrame(hand, handApproach, 0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(0.38)
	if activeHandModel then
		activeHandModel:Destroy()
		activeHandModel = nil
	end
	if myToken ~= cutsceneToken then
		return false
	end

	-- 1C. แพนกล้องนุ่มนวลออกจากโต๊ะข้างเตียง เปิดให้เห็นห้องเช่า แสงเช้า และน้องมิ้นท์!
	local revealCf = CFrame.lookAt(rrOrigin + Vector3.new(3.6, 4.1, 3.0), rrOrigin + Vector3.new(-2.8, 3.1, -3.2))
	TweenService:Create(cam, TweenInfo.new(1.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
		FieldOfView = 60,
		CFrame = revealCf,
	}):Play()

	return true
end

function RiderQ1CutsceneController.StopCutscene()
	cutsceneToken += 1
	cutsceneActive = false
	cleanupShot1Props()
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
	if topBarRef then
		topBarRef.Position = UDim2.fromScale(0, -0.12)
	end
	if bottomBarRef then
		bottomBarRef.Position = UDim2.fromScale(0, 1.0)
	end

	local localPlayer = Players.LocalPlayer
	local playerName = localPlayer.DisplayName

	task.spawn(function()
		local cam = Workspace.CurrentCamera

		-- ช็อต 1: แอนิเมชันปลุกปี 2026 + มือปิดปลุก + แพนกล้องเปิดห้องเช่า
		local okShot1 = playShot1AlarmSequence(cam, myToken)
		if myToken ~= cutsceneToken then
			return
		end

		if dialogueBoxRef then
			dialogueBoxRef.Visible = true
		end

		local lastShot = if okShot1 then 1 else -1
		for _, line in ipairs(RiderQuestData.Q1OpeningLines) do
			if myToken ~= cutsceneToken then
				return
			end
			if cam and line.shotIndex ~= lastShot then
				lastShot = line.shotIndex
				local targetCf, targetFov = getShotCFrame(line.shotIndex)
				cam.CameraType = Enum.CameraType.Scriptable
				TweenService:Create(
					cam,
					TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
					{ CFrame = targetCf, FieldOfView = targetFov }
				):Play()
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

	-- 1. UI คัตซีนเปิดเควส (แถบดำแบบภาพยนตร์ + Fade + กล่องบทพูด + ปุ่มข้าม)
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

	-- แถบดำภาพยนตร์บน-ล่าง (Letterbox)
	local topBar = Instance.new("Frame")
	topBar.Name = "LetterboxTop"
	topBar.Position = UDim2.fromScale(0, -0.12)
	topBar.Size = UDim2.fromScale(1, 0.11)
	topBar.BackgroundColor3 = Color3.fromRGB(6, 8, 14)
	topBar.BorderSizePixel = 0
	topBar.ZIndex = 2
	topBar.Parent = gui
	topBarRef = topBar

	local bottomBar = Instance.new("Frame")
	bottomBar.Name = "LetterboxBottom"
	bottomBar.Position = UDim2.fromScale(0, 1.0)
	bottomBar.Size = UDim2.fromScale(1, 0.11)
	bottomBar.BackgroundColor3 = Color3.fromRGB(6, 8, 14)
	bottomBar.BorderSizePixel = 0
	bottomBar.ZIndex = 2
	bottomBar.Parent = gui
	bottomBarRef = bottomBar

	-- แผ่น Fade ดำสำหรับตัดฉากนุ่มนวล
	local fade = Instance.new("Frame")
	fade.Name = "FadeOverlay"
	fade.Size = UDim2.fromScale(1, 1)
	fade.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	fade.BackgroundTransparency = 1
	fade.BorderSizePixel = 0
	fade.ZIndex = 1
	fade.Parent = gui
	fadeOverlayRef = fade

	local topTag = Instance.new("TextLabel")
	topTag.Position = UDim2.fromOffset(24, 18)
	topTag.Size = UDim2.fromOffset(290, 36)
	topTag.BackgroundColor3 = COLOR_PANEL
	topTag.BackgroundTransparency = 0.2
	topTag.FontFace = FONT_BOLD
	topTag.Text = RiderQuestData.UiText.CutsceneHint
	topTag.TextColor3 = COLOR_ACCENT
	topTag.TextSize = 15
	topTag.ZIndex = 4
	topTag.Parent = gui
	makeCorner(topTag, 10)

	local skipBtn = Instance.new("TextButton")
	skipBtn.Name = "SkipCutsceneButton"
	skipBtn.AnchorPoint = Vector2.new(1, 0)
	skipBtn.Position = UDim2.new(1, -24, 0, 18)
	skipBtn.Size = UDim2.fromOffset(146, 44)
	skipBtn.BackgroundColor3 = COLOR_PANEL
	skipBtn.BorderSizePixel = 0
	skipBtn.FontFace = FONT_BOLD
	skipBtn.Text = RiderQuestData.UiText.SkipCutscene
	skipBtn.TextColor3 = COLOR_TEXT
	skipBtn.TextSize = 16
	skipBtn.ZIndex = 4
	skipBtn.Parent = gui
	makeCorner(skipBtn, 12)
	makeStroke(skipBtn, COLOR_ACCENT, 1.5)

	skipBtn.Activated:Connect(function()
		RiderQ1CutsceneController.StopCutscene()
		onSkipRequested()
	end)

	local dialogueBox = Instance.new("Frame")
	dialogueBox.AnchorPoint = Vector2.new(0.5, 1)
	dialogueBox.Position = UDim2.new(0.5, 0, 1, -24)
	dialogueBox.Size = UDim2.new(0.86, 0, 0, 118)
	dialogueBox.BackgroundColor3 = COLOR_PANEL
	dialogueBox.BackgroundTransparency = 0.1
	dialogueBox.BorderSizePixel = 0
	dialogueBox.ZIndex = 4
	dialogueBox.Parent = gui
	makeCorner(dialogueBox, 16)
	makeStroke(dialogueBox, COLOR_ACCENT, 1.5)
	dialogueBoxRef = dialogueBox

	local maxSize = Instance.new("UISizeConstraint")
	maxSize.MaxSize = Vector2.new(760, 140)
	maxSize.Parent = dialogueBox

	local speaker = Instance.new("TextLabel")
	speaker.Position = UDim2.fromOffset(20, 12)
	speaker.Size = UDim2.new(1, -40, 0, 26)
	speaker.BackgroundTransparency = 1
	speaker.FontFace = FONT_BOLD
	speaker.Text = ""
	speaker.TextColor3 = COLOR_ACCENT
	speaker.TextSize = 18
	speaker.TextXAlignment = Enum.TextXAlignment.Left
	speaker.ZIndex = 5
	speaker.Parent = dialogueBox
	speakerLabelRef = speaker

	local body = Instance.new("TextLabel")
	body.Position = UDim2.fromOffset(20, 42)
	body.Size = UDim2.new(1, -40, 1, -52)
	body.BackgroundTransparency = 1
	body.FontFace = FONT_REGULAR
	body.Text = ""
	body.TextColor3 = COLOR_TEXT
	body.TextSize = 18
	body.TextWrapped = true
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.ZIndex = 5
	body.Parent = dialogueBox
	bodyLabelRef = body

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
