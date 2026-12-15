--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local RiderQuestData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RiderQuestData") :: ModuleScript)

local FONT_REGULAR = Font.fromEnum(Enum.Font.BuilderSans)
local FONT_BOLD = Font.fromEnum(Enum.Font.BuilderSansBold)

local COLOR_PANEL = Color3.fromRGB(16, 22, 36)
local COLOR_ACCENT = Color3.fromRGB(245, 185, 66)
local COLOR_TEXT = Color3.fromRGB(244, 247, 252)
local COLOR_MUTED = Color3.fromRGB(178, 192, 214)

local RiderQ1CutsceneController = {}

local started = false
local cutsceneToken = 0
local cutsceneActive = false
local cutsceneGuiRef: ScreenGui? = nil
local speakerLabelRef: TextLabel? = nil
local bodyLabelRef: TextLabel? = nil
local choiceGuiRef: ScreenGui? = nil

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

-- มุมกล้อง 4 ช็อตสั้นๆ ของคัตซีนเปิดเควส 1 (ห้องเช่า -> ตลาดเช้า -> จุดเริ่ม)
local function getShotCFrame(shotIndex: number): CFrame
	local rrOrigin = Vector3.new(-90, 0.5, 140)
	if shotIndex == 1 then
		return CFrame.lookAt(rrOrigin + Vector3.new(4.5, 4.2, 4.2), rrOrigin + Vector3.new(-1.5, 2.5, -3.5))
	elseif shotIndex == 2 then
		return CFrame.lookAt(rrOrigin + Vector3.new(0.5, 4.6, 2.5), rrOrigin + Vector3.new(-3.2, 4.8, -6.5))
	elseif shotIndex == 3 then
		return CFrame.lookAt(Vector3.new(-4, 5.2, 66), Vector3.new(-18, 4.2, 58))
	else
		return CFrame.lookAt(Vector3.new(26, 26, 98), Vector3.new(0, 2, 45))
	end
end

function RiderQ1CutsceneController.StopCutscene()
	cutsceneToken += 1
	cutsceneActive = false
	if cutsceneGuiRef then
		cutsceneGuiRef.Enabled = false
	end
	local cam = Workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Custom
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

	local localPlayer = Players.LocalPlayer
	local playerName = localPlayer.DisplayName

	task.spawn(function()
		local cam = Workspace.CurrentCamera
		local lastShot = -1
		for _, line in ipairs(RiderQuestData.Q1OpeningLines) do
			if myToken ~= cutsceneToken then
				return
			end
			if cam then
				cam.CameraType = Enum.CameraType.Scriptable
				if line.shotIndex ~= lastShot then
					lastShot = line.shotIndex
					TweenService:Create(
						cam,
						TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
						{ CFrame = getShotCFrame(line.shotIndex) }
					):Play()
				end
			end

			if speakerLabelRef then
				speakerLabelRef.Text = RiderQuestData.FormatLine(line.speaker, playerName)
			end
			if bodyLabelRef then
				bodyLabelRef.Text = RiderQuestData.FormatLine(line.text, playerName)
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

	-- 1. UI คัตซีนเปิดเควส (มีปุ่มข้ามตลอดเวลา)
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

	local topTag = Instance.new("TextLabel")
	topTag.Position = UDim2.fromOffset(24, 24)
	topTag.Size = UDim2.fromOffset(290, 36)
	topTag.BackgroundColor3 = COLOR_PANEL
	topTag.BackgroundTransparency = 0.25
	topTag.FontFace = FONT_BOLD
	topTag.Text = RiderQuestData.UiText.CutsceneHint
	topTag.TextColor3 = COLOR_ACCENT
	topTag.TextSize = 15
	topTag.Parent = gui
	makeCorner(topTag, 10)

	local skipBtn = Instance.new("TextButton")
	skipBtn.Name = "SkipCutsceneButton"
	skipBtn.AnchorPoint = Vector2.new(1, 0)
	skipBtn.Position = UDim2.new(1, -24, 0, 24)
	skipBtn.Size = UDim2.fromOffset(146, 46)
	skipBtn.BackgroundColor3 = COLOR_PANEL
	skipBtn.BorderSizePixel = 0
	skipBtn.FontFace = FONT_BOLD
	skipBtn.Text = RiderQuestData.UiText.SkipCutscene
	skipBtn.TextColor3 = COLOR_TEXT
	skipBtn.TextSize = 16
	skipBtn.Parent = gui
	makeCorner(skipBtn, 12)
	makeStroke(skipBtn, COLOR_ACCENT, 1.5)

	skipBtn.Activated:Connect(function()
		RiderQ1CutsceneController.StopCutscene()
		onSkipRequested()
	end)

	local dialogueBox = Instance.new("Frame")
	dialogueBox.AnchorPoint = Vector2.new(0.5, 1)
	dialogueBox.Position = UDim2.new(0.5, 0, 1, -28)
	dialogueBox.Size = UDim2.new(0.86, 0, 0, 126)
	dialogueBox.BackgroundColor3 = COLOR_PANEL
	dialogueBox.BackgroundTransparency = 0.1
	dialogueBox.BorderSizePixel = 0
	dialogueBox.Parent = gui
	makeCorner(dialogueBox, 16)
	makeStroke(dialogueBox, COLOR_ACCENT, 1.5)

	local maxSize = Instance.new("UISizeConstraint")
	maxSize.MaxSize = Vector2.new(760, 150)
	maxSize.Parent = dialogueBox

	local speaker = Instance.new("TextLabel")
	speaker.Position = UDim2.fromOffset(20, 14)
	speaker.Size = UDim2.new(1, -40, 0, 28)
	speaker.BackgroundTransparency = 1
	speaker.FontFace = FONT_BOLD
	speaker.Text = ""
	speaker.TextColor3 = COLOR_ACCENT
	speaker.TextSize = 18
	speaker.TextXAlignment = Enum.TextXAlignment.Left
	speaker.Parent = dialogueBox
	speakerLabelRef = speaker

	local body = Instance.new("TextLabel")
	body.Position = UDim2.fromOffset(20, 46)
	body.Size = UDim2.new(1, -40, 1, -58)
	body.BackgroundTransparency = 1
	body.FontFace = FONT_REGULAR
	body.Text = ""
	body.TextColor3 = COLOR_TEXT
	body.TextSize = 18
	body.TextWrapped = true
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Top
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
