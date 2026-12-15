--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData") :: ModuleScript)
local RiderQuestData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RiderQuestData") :: ModuleScript)

local FONT_REGULAR = Font.fromEnum(Enum.Font.BuilderSans)
local FONT_MEDIUM = Font.fromEnum(Enum.Font.BuilderSansMedium)
local FONT_BOLD = Font.fromEnum(Enum.Font.BuilderSansBold)

local COLOR_PANEL = Color3.fromRGB(16, 22, 36)
local COLOR_ACCENT = Color3.fromRGB(245, 185, 66)
local COLOR_TEXT = Color3.fromRGB(244, 247, 252)
local COLOR_MUTED = Color3.fromRGB(172, 186, 210)
local COLOR_GREEN = Color3.fromRGB(42, 186, 126)
local COLOR_RED = Color3.fromRGB(214, 72, 72)

local TIER_LABELS: { [string]: string } = {
	Good = "ดี",
	Mid = "กลาง",
	Bad = "แย่",
}

local RiderHudController = {}

local started = false
local navArrowEnabled = true
local currentTargetMarker: string? = nil
local currentEasyMode = false
local toastToken = 0

local hudGuiRef: ScreenGui? = nil
local moneyLabelRef: TextLabel? = nil
local healthFillRef: Frame? = nil
local healthTextRef: TextLabel? = nil
local futureFillRef: Frame? = nil
local futureTextRef: TextLabel? = nil

local objTitleRef: TextLabel? = nil
local objTargetRef: TextLabel? = nil
local objHintRef: TextLabel? = nil
local timerLabelRef: TextLabel? = nil
local durFillRef: Frame? = nil
local durTextRef: TextLabel? = nil
local easyBtnRef: TextButton? = nil
local arrowBtnRef: TextButton? = nil
local toastFrameRef: Frame? = nil
local toastLabelRef: TextLabel? = nil

local summaryGuiRef: ScreenGui? = nil
local summaryBodyRef: TextLabel? = nil
local navArrowModelRef: Model? = nil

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

function RiderHudController.ShowToast(message: string)
	if not (toastFrameRef and toastLabelRef) then
		return
	end
	toastToken += 1
	local myToken = toastToken
	toastLabelRef.Text = message
	toastFrameRef.Visible = true
	task.spawn(function()
		task.wait(3.2)
		if myToken == toastToken and toastFrameRef then
			toastFrameRef.Visible = false
		end
	end)
end

local function setNavArrowVisible(show: boolean)
	if not navArrowModelRef then
		return
	end
	local t = if show then 0.08 else 1
	for _, d in ipairs(navArrowModelRef:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Transparency = t
		end
	end
end

function RiderHudController.SetVisible(visible: boolean)
	if hudGuiRef then
		hudGuiRef.Enabled = visible
	end
	setNavArrowVisible(visible and navArrowEnabled)
end

function RiderHudController.ApplyState(state: any)
	currentTargetMarker = state.targetMarker
	currentEasyMode = state.easyMode == true

	if easyBtnRef then
		easyBtnRef.Text = if currentEasyMode then RiderQuestData.UiText.EasyModeOn else RiderQuestData.UiText.EasyModeOff
		easyBtnRef.BackgroundColor3 = if currentEasyMode then COLOR_GREEN else COLOR_PANEL
	end

	if objTitleRef then
		objTitleRef.Text = string.format("%s (%d/%d)", state.orderTitle, state.orderIndex, state.totalOrders)
	end
	if objTargetRef then
		local fmt = if state.phase == "Pickup" then RiderQuestData.UiText.PhasePickupFormat else RiderQuestData.UiText.PhaseDropFormat
		objTargetRef.Text = string.format(fmt, state.targetName)
	end
	if objHintRef then
		objHintRef.Text = state.tutorialHint
	end
	if timerLabelRef then
		local mins = math.floor(state.timeLeft / 60)
		local secs = state.timeLeft % 60
		timerLabelRef.Text = string.format("%02d:%02d", mins, secs)
		timerLabelRef.TextColor3 = if state.timeLeft <= 25 then COLOR_RED else COLOR_ACCENT
	end

	local dur = math.clamp(state.durability or 100, 0, 100)
	if durFillRef then
		TweenService:Create(durFillRef, TweenInfo.new(0.2), { Size = UDim2.fromScale(dur / 100, 1) }):Play()
		durFillRef.BackgroundColor3 = if dur >= 70 then COLOR_GREEN elseif dur >= 40 then COLOR_ACCENT else COLOR_RED
	end
	if durTextRef then
		durTextRef.Text = string.format("%s (%s): %d%%", RiderQuestData.UiText.DurabilityLabel, state.itemKindLabel, dur)
	end

	-- ขยับ NPC พี่เหน่งตามความคืบหน้าการแข่งในออเดอร์ 2
	local scene = Workspace:FindFirstChild("SceneQ1")
	local neng = if scene then scene:FindFirstChild("NengRider") else nil
	if neng and neng:IsA("Model") and state.nengRaceActive then
		local prog = math.clamp(state.nengProgress or 0, 0, 1)
		local p0 = Vector3.new(-120, 1.3, -210)
		local p1 = Vector3.new(-150, 1.3, -210)
		local p2 = Vector3.new(-150, 1.3, 18)
		local pos: Vector3
		local look: Vector3
		if prog < 0.15 then
			local t = prog / 0.15
			pos = p0:Lerp(p1, t)
			look = p1
		else
			local t = (prog - 0.15) / 0.85
			pos = p1:Lerp(p2, t)
			look = p2
		end
		neng:PivotTo(CFrame.lookAt(pos, look))
	end

	-- แสดงหน้าสรุปผลเมื่อจบเควส 1
	if summaryGuiRef and summaryBodyRef then
		if state.phase == "Completed" and type(state.summary) == "table" then
			local s = state.summary
			local starsStr = string.rep("★", s.stars) .. string.rep("☆", 3 - s.stars)
			summaryBodyRef.Text = string.format(
				"คะแนนดาว: %s (%d ดาว)\nเงินฐานเควส: +%d ฿\nโบนัสดาว: +%d ฿\nทิปจากสภาพสินค้า: +%d ฿\nโบนัสแข่งพี่เหน่ง: +%d ฿\nรวมรับทั้งหมด: +%d ฿\nธงเพื่อนลุงโจ๊ก (JOKE_FRIEND): %s",
				starsStr,
				s.stars,
				s.baseMoney,
				s.starBonus,
				s.tipMoney,
				s.nengBonus,
				s.totalMoney,
				if s.jokeFriend then "ได้รับแล้ว!" else "ไม่ได้เลือก"
			)
			summaryGuiRef.Enabled = true
		else
			summaryGuiRef.Enabled = false
		end
	end
end

function RiderHudController.Start(onToggleEasyMode: (enabled: boolean) -> (), onReplay: () -> ())
	if started then
		return
	end
	started = true

	local localPlayer = Players.LocalPlayer
	local playerGui = localPlayer:WaitForChild("PlayerGui")

	local existing = playerGui:FindFirstChild("RiderHudGui")
	if existing then existing:Destroy() end

	local gui = Instance.new("ScreenGui")
	gui.Name = "RiderHudGui"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 12
	gui.Enabled = false
	gui.Parent = playerGui
	hudGuiRef = gui

	-- 1. แผงสถานะผู้เล่นมุมซ้ายล่าง (เงิน, สุขภาพ, ดัชนีอนาคต — ไม่ซ้อนกับแถบภารกิจด้านบน)
	local statsPanel = Instance.new("Frame")
	statsPanel.AnchorPoint = Vector2.new(0, 1)
	statsPanel.Position = UDim2.new(0, 18, 1, -20)
	statsPanel.Size = UDim2.fromOffset(216, 114)
	statsPanel.BackgroundColor3 = COLOR_PANEL
	statsPanel.BackgroundTransparency = 0.14
	statsPanel.BorderSizePixel = 0
	statsPanel.Parent = gui
	makeCorner(statsPanel, 14)
	makeStroke(statsPanel, COLOR_ACCENT, 1.2)

	local moneyLbl = Instance.new("TextLabel")
	moneyLbl.Position = UDim2.fromOffset(12, 8)
	moneyLbl.Size = UDim2.new(1, -24, 0, 26)
	moneyLbl.BackgroundTransparency = 1
	moneyLbl.FontFace = FONT_BOLD
	moneyLbl.Text = "เงิน: 350 ฿"
	moneyLbl.TextColor3 = COLOR_ACCENT
	moneyLbl.TextSize = 18
	moneyLbl.TextXAlignment = Enum.TextXAlignment.Left
	moneyLbl.Parent = statsPanel
	moneyLabelRef = moneyLbl

	local function makeStatBar(y: number, barColor: Color3): (TextLabel, Frame)
		local lbl = Instance.new("TextLabel")
		lbl.Position = UDim2.fromOffset(12, y)
		lbl.Size = UDim2.new(1, -24, 0, 16)
		lbl.BackgroundTransparency = 1
		lbl.FontFace = FONT_MEDIUM
		lbl.TextColor3 = COLOR_TEXT
		lbl.TextSize = 12
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = statsPanel

		local bg = Instance.new("Frame")
		bg.Position = UDim2.fromOffset(12, y + 18)
		bg.Size = UDim2.new(1, -24, 0, 10)
		bg.BackgroundColor3 = Color3.fromRGB(36, 44, 64)
		bg.BorderSizePixel = 0
		bg.Parent = statsPanel
		makeCorner(bg, 5)

		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(0.7, 1)
		fill.BackgroundColor3 = barColor
		fill.BorderSizePixel = 0
		fill.Parent = bg
		makeCorner(fill, 5)
		return lbl, fill
	end

	healthTextRef, healthFillRef = makeStatBar(38, COLOR_GREEN)
	futureTextRef, futureFillRef = makeStatBar(74, Color3.fromRGB(68, 168, 240))

	-- 2. แผงภารกิจ + นาฬิกา + สภาพสินค้า มุมซ้ายบน (ปรับความกว้างอัตโนมัติไม่ชนปุ่มขวาบน)
	local objPanel = Instance.new("Frame")
	objPanel.AnchorPoint = Vector2.new(0, 0)
	objPanel.Position = UDim2.fromOffset(18, 16)
	objPanel.Size = UDim2.new(0.64, 0, 0, 114)
	objPanel.BackgroundColor3 = COLOR_PANEL
	objPanel.BackgroundTransparency = 0.14
	objPanel.BorderSizePixel = 0
	objPanel.Parent = gui
	makeCorner(objPanel, 14)
	makeStroke(objPanel, COLOR_ACCENT, 1.4)

	local objMax = Instance.new("UISizeConstraint")
	objMax.MaxSize = Vector2.new(410, 120)
	objMax.MinSize = Vector2.new(250, 110)
	objMax.Parent = objPanel

	local objTitle = Instance.new("TextLabel")
	objTitle.Position = UDim2.fromOffset(14, 8)
	objTitle.Size = UDim2.new(1, -96, 0, 22)
	objTitle.BackgroundTransparency = 1
	objTitle.FontFace = FONT_BOLD
	objTitle.Text = RiderQuestData.UiText.Quest1Title
	objTitle.TextColor3 = COLOR_ACCENT
	objTitle.TextSize = 15
	objTitle.TextXAlignment = Enum.TextXAlignment.Left
	objTitle.Parent = objPanel
	objTitleRef = objTitle

	local timerLbl = Instance.new("TextLabel")
	timerLbl.AnchorPoint = Vector2.new(1, 0)
	timerLbl.Position = UDim2.new(1, -12, 0, 6)
	timerLbl.Size = UDim2.fromOffset(78, 26)
	timerLbl.BackgroundTransparency = 1
	timerLbl.FontFace = FONT_BOLD
	timerLbl.Text = "02:30"
	timerLbl.TextColor3 = COLOR_ACCENT
	timerLbl.TextSize = 20
	timerLbl.TextXAlignment = Enum.TextXAlignment.Right
	timerLbl.Parent = objPanel
	timerLabelRef = timerLbl

	local objTarget = Instance.new("TextLabel")
	objTarget.Position = UDim2.fromOffset(14, 32)
	objTarget.Size = UDim2.new(1, -28, 0, 20)
	objTarget.BackgroundTransparency = 1
	objTarget.FontFace = FONT_BOLD
	objTarget.Text = ""
	objTarget.TextColor3 = COLOR_TEXT
	objTarget.TextSize = 14
	objTarget.TextXAlignment = Enum.TextXAlignment.Left
	objTarget.Parent = objPanel
	objTargetRef = objTarget

	local durText = Instance.new("TextLabel")
	durText.Position = UDim2.fromOffset(14, 54)
	durText.Size = UDim2.new(1, -28, 0, 16)
	durText.BackgroundTransparency = 1
	durText.FontFace = FONT_MEDIUM
	durText.Text = "สภาพสินค้า: 100%"
	durText.TextColor3 = COLOR_MUTED
	durText.TextSize = 12
	durText.TextXAlignment = Enum.TextXAlignment.Left
	durText.Parent = objPanel
	durTextRef = durText

	local durBg = Instance.new("Frame")
	durBg.Position = UDim2.fromOffset(14, 72)
	durBg.Size = UDim2.new(1, -28, 0, 10)
	durBg.BackgroundColor3 = Color3.fromRGB(36, 44, 64)
	durBg.BorderSizePixel = 0
	durBg.Parent = objPanel
	makeCorner(durBg, 5)

	local durFill = Instance.new("Frame")
	durFill.Size = UDim2.fromScale(1, 1)
	durFill.BackgroundColor3 = COLOR_GREEN
	durFill.BorderSizePixel = 0
	durFill.Parent = durBg
	makeCorner(durFill, 5)
	durFillRef = durFill

	local objHint = Instance.new("TextLabel")
	objHint.Position = UDim2.fromOffset(14, 86)
	objHint.Size = UDim2.new(1, -28, 0, 22)
	objHint.BackgroundTransparency = 1
	objHint.FontFace = FONT_REGULAR
	objHint.Text = ""
	objHint.TextColor3 = COLOR_MUTED
	objHint.TextSize = 11
	objHint.TextTruncate = Enum.TextTruncate.AtEnd
	objHint.TextXAlignment = Enum.TextXAlignment.Left
	objHint.Parent = objPanel
	objHintRef = objHint

	-- 3. ปุ่มโหมดสบาย & ปุ่มลูกศรนำทาง มุมขวาบน
	local easyBtn = Instance.new("TextButton")
	easyBtn.AnchorPoint = Vector2.new(1, 0)
	easyBtn.Position = UDim2.new(1, -18, 0, 18)
	easyBtn.Size = UDim2.fromOffset(156, 38)
	easyBtn.BackgroundColor3 = COLOR_PANEL
	easyBtn.BorderSizePixel = 0
	easyBtn.FontFace = FONT_BOLD
	easyBtn.Text = RiderQuestData.UiText.EasyModeOff
	easyBtn.TextColor3 = COLOR_TEXT
	easyBtn.TextSize = 13
	easyBtn.Parent = gui
	makeCorner(easyBtn, 10)
	makeStroke(easyBtn, COLOR_ACCENT, 1.2)
	easyBtnRef = easyBtn
	easyBtn.Activated:Connect(function()
		onToggleEasyMode(not currentEasyMode)
	end)

	local arrowBtn = Instance.new("TextButton")
	arrowBtn.AnchorPoint = Vector2.new(1, 0)
	arrowBtn.Position = UDim2.new(1, -18, 0, 64)
	arrowBtn.Size = UDim2.fromOffset(156, 38)
	arrowBtn.BackgroundColor3 = COLOR_PANEL
	arrowBtn.BorderSizePixel = 0
	arrowBtn.FontFace = FONT_BOLD
	arrowBtn.Text = RiderQuestData.UiText.ArrowOn
	arrowBtn.TextColor3 = COLOR_TEXT
	arrowBtn.TextSize = 13
	arrowBtn.Parent = gui
	makeCorner(arrowBtn, 10)
	makeStroke(arrowBtn, COLOR_MUTED, 1)
	arrowBtnRef = arrowBtn
	arrowBtn.Activated:Connect(function()
		navArrowEnabled = not navArrowEnabled
		arrowBtn.Text = if navArrowEnabled then RiderQuestData.UiText.ArrowOn else RiderQuestData.UiText.ArrowOff
		setNavArrowVisible(hudGuiRef ~= nil and hudGuiRef.Enabled and navArrowEnabled)
	end)

	-- 4. แถบ Toast แจ้งเตือนเหตุการณ์ระหว่างขับ
	local toast = Instance.new("Frame")
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 138)
	toast.Size = UDim2.fromOffset(420, 40)
	toast.BackgroundColor3 = COLOR_PANEL
	toast.BackgroundTransparency = 0.12
	toast.BorderSizePixel = 0
	toast.Visible = false
	toast.Parent = gui
	makeCorner(toast, 12)
	makeStroke(toast, COLOR_ACCENT, 1.4)
	toastFrameRef = toast

	local toastLbl = Instance.new("TextLabel")
	toastLbl.Size = UDim2.new(1, -20, 1, 0)
	toastLbl.Position = UDim2.fromOffset(10, 0)
	toastLbl.BackgroundTransparency = 1
	toastLbl.FontFace = FONT_BOLD
	toastLbl.Text = ""
	toastLbl.TextColor3 = COLOR_TEXT
	toastLbl.TextSize = 14
	toastLbl.Parent = toast
	toastLabelRef = toastLbl

	-- 5. หน้าสรุปผลจบเควส 1
	local existingSum = playerGui:FindFirstChild("RiderQ1SummaryGui")
	if existingSum then existingSum:Destroy() end

	local sumGui = Instance.new("ScreenGui")
	sumGui.Name = "RiderQ1SummaryGui"
	sumGui.IgnoreGuiInset = true
	sumGui.ResetOnSpawn = false
	sumGui.DisplayOrder = 26
	sumGui.Enabled = false
	sumGui.Parent = playerGui
	summaryGuiRef = sumGui

	local sumPanel = Instance.new("Frame")
	sumPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	sumPanel.Position = UDim2.fromScale(0.5, 0.5)
	sumPanel.Size = UDim2.fromOffset(480, 340)
	sumPanel.BackgroundColor3 = COLOR_PANEL
	sumPanel.BorderSizePixel = 0
	sumPanel.Parent = sumGui
	makeCorner(sumPanel, 18)
	makeStroke(sumPanel, COLOR_ACCENT, 2)

	local sumTitle = Instance.new("TextLabel")
	sumTitle.Position = UDim2.fromOffset(20, 18)
	sumTitle.Size = UDim2.new(1, -40, 0, 32)
	sumTitle.BackgroundTransparency = 1
	sumTitle.FontFace = FONT_BOLD
	sumTitle.Text = RiderQuestData.UiText.SummaryTitle
	sumTitle.TextColor3 = COLOR_ACCENT
	sumTitle.TextSize = 24
	sumTitle.Parent = sumPanel

	local sumSub = Instance.new("TextLabel")
	sumSub.Position = UDim2.fromOffset(20, 52)
	sumSub.Size = UDim2.new(1, -40, 0, 32)
	sumSub.BackgroundTransparency = 1
	sumSub.FontFace = FONT_REGULAR
	sumSub.Text = RiderQuestData.UiText.SummarySubtitle
	sumSub.TextColor3 = COLOR_MUTED
	sumSub.TextSize = 13
	sumSub.TextWrapped = true
	sumSub.Parent = sumPanel

	local sumBody = Instance.new("TextLabel")
	sumBody.Position = UDim2.fromOffset(24, 92)
	sumBody.Size = UDim2.new(1, -48, 0, 174)
	sumBody.BackgroundTransparency = 1
	sumBody.FontFace = FONT_MEDIUM
	sumBody.Text = ""
	sumBody.TextColor3 = COLOR_TEXT
	sumBody.TextSize = 15
	sumBody.TextXAlignment = Enum.TextXAlignment.Left
	sumBody.TextYAlignment = Enum.TextYAlignment.Top
	sumBody.Parent = sumPanel
	summaryBodyRef = sumBody

	local replayBtn = Instance.new("TextButton")
	replayBtn.AnchorPoint = Vector2.new(0.5, 1)
	replayBtn.Position = UDim2.new(0.5, 0, 1, -18)
	replayBtn.Size = UDim2.new(1, -40, 0, 48)
	replayBtn.BackgroundColor3 = COLOR_GREEN
	replayBtn.BorderSizePixel = 0
	replayBtn.FontFace = FONT_BOLD
	replayBtn.Text = RiderQuestData.UiText.ReplayButton
	replayBtn.TextColor3 = Color3.fromRGB(10, 22, 18)
	replayBtn.TextSize = 17
	replayBtn.Parent = sumPanel
	makeCorner(replayBtn, 12)
	replayBtn.Activated:Connect(function()
		sumGui.Enabled = false
		onReplay()
	end)

	-- 6. ลูกศรนำทาง 3 มิติเหนือหัวผู้เล่น (ก้าน + หัวลูกศรสองฝั่งชี้ตรงไปเป้าหมาย)
	local arrowModel = Instance.new("Model")
	arrowModel.Name = "RiderNavArrow"
	arrowModel.Parent = Workspace

	local function makeArrowPiece(name: string, size: Vector3, offset: CFrame): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = COLOR_ACCENT
		p.Material = Enum.Material.Neon
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CastShadow = false
		p.Transparency = 1
		p.CFrame = offset
		p.Parent = arrowModel
		return p
	end

	local shaft = makeArrowPiece("Shaft", Vector3.new(0.55, 0.25, 2.0), CFrame.new(0, 0, 0.4))
	makeArrowPiece("HeadLeft", Vector3.new(0.45, 0.25, 1.35), CFrame.new(-0.42, 0, -0.85) * CFrame.Angles(0, math.rad(-38), 0))
	makeArrowPiece("HeadRight", Vector3.new(0.45, 0.25, 1.35), CFrame.new(0.42, 0, -0.85) * CFrame.Angles(0, math.rad(38), 0))
	arrowModel.PrimaryPart = shaft
	navArrowModelRef = arrowModel

	-- อัปเดต HUD สถานะผู้เล่นจาก Attribute
	local function syncPlayerStats()
		local m = localPlayer:GetAttribute("Money") or 0
		local h = localPlayer:GetAttribute("Health") or 70
		local f = localPlayer:GetAttribute("FutureIndex") or 50
		if moneyLabelRef then
			moneyLabelRef.Text = string.format("เงิน: %d ฿", tonumber(m) or 0)
		end
		if healthTextRef and healthFillRef then
			local hv = math.clamp(tonumber(h) or 0, 0, 100)
			healthTextRef.Text = string.format("สุขภาพ: %d / 100", hv)
			TweenService:Create(healthFillRef, TweenInfo.new(0.25), { Size = UDim2.fromScale(hv / 100, 1) }):Play()
		end
		if futureTextRef and futureFillRef then
			local fv = math.clamp(tonumber(f) or 50, 0, 100)
			local tier = GameData.GetTierFromValue(fv)
			futureTextRef.Text = string.format("ดัชนีอนาคต: %d (%s)", fv, TIER_LABELS[tier] or tier)
			TweenService:Create(futureFillRef, TweenInfo.new(0.25), { Size = UDim2.fromScale(fv / 100, 1) }):Play()
		end
	end

	for _, attr in ipairs({ "Money", "Health", "FutureIndex" }) do
		localPlayer:GetAttributeChangedSignal(attr):Connect(syncPlayerStats)
	end
	syncPlayerStats()

	-- หมุนลูกศรนำทางเหนือหัวทุกเฟรม
	RunService.RenderStepped:Connect(function()
		if not (navArrowModelRef and navArrowEnabled and hudGuiRef and hudGuiRef.Enabled and currentTargetMarker) then
			return
		end
		local character = localPlayer.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		local markers = Workspace:FindFirstChild("Markers")
		local target = if markers then markers:FindFirstChild(currentTargetMarker) else nil
		if root and root:IsA("BasePart") and target and target:IsA("BasePart") then
			local origin = root.Position + Vector3.new(0, 5.8, 0)
			local flatTarget = Vector3.new(target.Position.X, origin.Y, target.Position.Z)
			if (flatTarget - origin).Magnitude > 1 then
				navArrowModelRef:PivotTo(CFrame.lookAt(origin, flatTarget))
			end
		end
	end)
end

return RiderHudController
