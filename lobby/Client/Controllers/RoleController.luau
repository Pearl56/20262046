--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData") :: ModuleScript)

export type RoleOfferPayload = {
	province: string,
	job: string,
	rerollsLeft: number,
}

export type RoleCallbacks = {
	onOpened: (() -> ())?,
	onDismissed: (() -> ())?,
}

type StampPhase = "Hidden" | "Dealing" | "Choosing" | "Flipping" | "Revealed"

type FateStampView = {
	index: number,
	slot: Frame,
	button: TextButton,
	stroke: UIStroke,
	innerMat: Frame,
	backFace: Frame,
	backHint: TextLabel,
	frontFace: Frame,
	provinceValue: TextLabel,
	jobValue: TextLabel,
	dimOverlay: Frame,
}

local FONT_REGULAR = Font.fromEnum(Enum.Font.BuilderSans)
local FONT_MEDIUM = Font.fromEnum(Enum.Font.BuilderSansMedium)
local FONT_BOLD = Font.fromEnum(Enum.Font.BuilderSansBold)

local COLOR_BACKDROP = Color3.fromRGB(10, 14, 24)
local COLOR_PANEL = Color3.fromRGB(22, 28, 42)
local COLOR_STAMP_PAPER = Color3.fromRGB(244, 236, 216)
local COLOR_STAMP_BACK = Color3.fromRGB(30, 42, 68)
local COLOR_STAMP_FRONT = Color3.fromRGB(36, 52, 82)
local COLOR_STROKE = Color3.fromRGB(72, 92, 130)
local COLOR_ACCENT = Color3.fromRGB(245, 185, 66)
local COLOR_TEXT_MAIN = Color3.fromRGB(244, 247, 252)
local COLOR_TEXT_MUTED = Color3.fromRGB(176, 190, 214)
local COLOR_TEXT_DARK = Color3.fromRGB(18, 22, 32)
local COLOR_BTN_START = Color3.fromRGB(38, 178, 134)
local COLOR_BTN_REROLL = Color3.fromRGB(58, 72, 102)
local COLOR_CLOSE_BG = Color3.fromRGB(48, 58, 82)
local COLOR_CLOSE_HOVER = Color3.fromRGB(186, 66, 66)
local COLOR_TAG_BG = Color3.fromRGB(45, 55, 78)
local COLOR_DIVIDER = Color3.fromRGB(78, 98, 138)

local STAMP_COUNT = 3
local MIN_BUTTON_HEIGHT = 50 -- >= 44px สำหรับปุ่มกดบนมือถือ
local STAMP_DECK_HEIGHT = 212

local RoleController = {}
RoleController.CARD_COUNT = STAMP_COUNT
RoleController.STAMP_COUNT = STAMP_COUNT

local started = false
local callbacksRef: RoleCallbacks = {}
local screenGuiRef: ScreenGui? = nil
local currentOfferRef: RoleOfferPayload? = nil
local reopenFn: (() -> boolean)? = nil

local function makeCorner(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function makeStroke(parent: Instance, color: Color3, thickness: number, transparency: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = transparency or 0
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function makeTextSizeConstraint(parent: Instance, minSize: number, maxSize: number)
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MinTextSize = minSize
	constraint.MaxTextSize = maxSize
	constraint.Parent = parent
end

-- สร้างดวงสแตมป์ 1 ดวง (ขอบกระดาษแสตมป์สีครีม + กรอบในสีกรมท่า + ตราประทับ 2026)
local function createFateStamp(parent: Instance, index: number, uiText: GameData.RoleUiText): FateStampView
	local slot = Instance.new("Frame")
	slot.Name = "CardSlot_" .. tostring(index)
	slot.BackgroundTransparency = 1
	slot.Size = UDim2.new(1 / STAMP_COUNT, -8, 1, 0)
	slot.LayoutOrder = index
	slot.Parent = parent

	-- กรอบนอกกระดาษสแตมป์
	local button = Instance.new("TextButton")
	button.Name = "CardButton"
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = UDim2.fromScale(0.5, 0.5)
	button.Size = UDim2.fromScale(1, 1)
	button.BackgroundColor3 = COLOR_STAMP_PAPER
	button.BorderSizePixel = 0
	button.Text = ""
	button.AutoButtonColor = false
	button.ClipsDescendants = true
	button.Parent = slot
	makeCorner(button, 10)
	local stroke = makeStroke(button, COLOR_STROKE, 2, 0.15)

	-- พื้นที่ภาพด้านในของสแตมป์ (เว้นขอบกระดาษสแตมป์รอบด้าน 7px)
	local innerMat = Instance.new("Frame")
	innerMat.Name = "StampInner"
	innerMat.AnchorPoint = Vector2.new(0.5, 0.5)
	innerMat.Position = UDim2.fromScale(0.5, 0.5)
	innerMat.Size = UDim2.new(1, -14, 1, -14)
	innerMat.BackgroundColor3 = COLOR_STAMP_BACK
	innerMat.BorderSizePixel = 0
	innerMat.Parent = button
	makeCorner(innerMat, 7)
	makeStroke(innerMat, COLOR_ACCENT, 1, 0.45)

	-- ด้านหลังสแตมป์ (คว่ำหน้า)
	local backFace = Instance.new("Frame")
	backFace.Name = "BackFace"
	backFace.Size = UDim2.fromScale(1, 1)
	backFace.BackgroundTransparency = 1
	backFace.BorderSizePixel = 0
	backFace.Parent = innerMat

	local numberLabel = Instance.new("TextLabel")
	numberLabel.Name = "StampNumber"
	numberLabel.BackgroundTransparency = 1
	numberLabel.Position = UDim2.new(0, 6, 0, 8)
	numberLabel.Size = UDim2.new(1, -12, 0, 20)
	numberLabel.FontFace = FONT_MEDIUM
	numberLabel.Text = string.format(uiText.CardNumberFormat, index)
	numberLabel.TextColor3 = COLOR_TEXT_MUTED
	numberLabel.TextSize = 13
	numberLabel.TextXAlignment = Enum.TextXAlignment.Center
	numberLabel.Parent = backFace

	local emblem = Instance.new("Frame")
	emblem.Name = "Postmark"
	emblem.AnchorPoint = Vector2.new(0.5, 0.5)
	emblem.Position = UDim2.fromScale(0.5, 0.48)
	emblem.Size = UDim2.fromOffset(56, 56)
	emblem.BackgroundColor3 = COLOR_PANEL
	emblem.BorderSizePixel = 0
	emblem.Parent = backFace
	makeCorner(emblem, 28)
	makeStroke(emblem, COLOR_ACCENT, 2, 0.15)

	local emblemText = Instance.new("TextLabel")
	emblemText.Name = "Mark"
	emblemText.BackgroundTransparency = 1
	emblemText.Size = UDim2.fromScale(1, 1)
	emblemText.FontFace = FONT_BOLD
	emblemText.Text = "?"
	emblemText.TextColor3 = COLOR_ACCENT
	emblemText.TextSize = 30
	emblemText.Parent = emblem

	local yearTag = Instance.new("TextLabel")
	yearTag.Name = "YearStamp"
	yearTag.BackgroundTransparency = 1
	yearTag.AnchorPoint = Vector2.new(0.5, 1)
	yearTag.Position = UDim2.new(0.5, 0, 1, -26)
	yearTag.Size = UDim2.new(1, -12, 0, 14)
	yearTag.FontFace = FONT_BOLD
	yearTag.Text = "2026"
	yearTag.TextColor3 = COLOR_TEXT_MUTED
	yearTag.TextTransparency = 0.35
	yearTag.TextSize = 11
	yearTag.Parent = backFace

	local backHint = Instance.new("TextLabel")
	backHint.Name = "BackHint"
	backHint.BackgroundTransparency = 1
	backHint.AnchorPoint = Vector2.new(0.5, 1)
	backHint.Position = UDim2.new(0.5, 0, 1, -6)
	backHint.Size = UDim2.new(1, -10, 0, 18)
	backHint.FontFace = FONT_MEDIUM
	backHint.Text = uiText.CardBackHint
	backHint.TextColor3 = COLOR_ACCENT
	backHint.TextScaled = true
	backHint.Parent = backFace
	makeTextSizeConstraint(backHint, 10, 13)

	-- ด้านหน้าสแตมป์ (เปิดแสดงจังหวัดและอาชีพ)
	local frontFace = Instance.new("Frame")
	frontFace.Name = "FrontFace"
	frontFace.Size = UDim2.fromScale(1, 1)
	frontFace.BackgroundTransparency = 1
	frontFace.BorderSizePixel = 0
	frontFace.Visible = false
	frontFace.Parent = innerMat

	local frontPad = Instance.new("UIPadding")
	frontPad.PaddingTop = UDim.new(0, 10)
	frontPad.PaddingBottom = UDim.new(0, 10)
	frontPad.PaddingLeft = UDim.new(0, 8)
	frontPad.PaddingRight = UDim.new(0, 8)
	frontPad.Parent = frontFace

	local frontLayout = Instance.new("UIListLayout")
	frontLayout.SortOrder = Enum.SortOrder.LayoutOrder
	frontLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	frontLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	frontLayout.Padding = UDim.new(0, 4)
	frontLayout.Parent = frontFace

	local badge = Instance.new("TextLabel")
	badge.Name = "ChosenBadge"
	badge.BackgroundColor3 = COLOR_ACCENT
	badge.Size = UDim2.new(0.94, 0, 0, 20)
	badge.LayoutOrder = 1
	badge.FontFace = FONT_BOLD
	badge.Text = uiText.CardChosenBadge
	badge.TextColor3 = COLOR_TEXT_DARK
	badge.TextScaled = true
	badge.Parent = frontFace
	makeCorner(badge, 5)
	makeTextSizeConstraint(badge, 9, 12)

	local provinceTitle = Instance.new("TextLabel")
	provinceTitle.Name = "ProvinceLabel"
	provinceTitle.BackgroundTransparency = 1
	provinceTitle.Size = UDim2.new(1, 0, 0, 15)
	provinceTitle.LayoutOrder = 2
	provinceTitle.FontFace = FONT_MEDIUM
	provinceTitle.Text = uiText.ProvinceLabel
	provinceTitle.TextColor3 = COLOR_TEXT_MUTED
	provinceTitle.TextSize = 11
	provinceTitle.Parent = frontFace

	local provinceValue = Instance.new("TextLabel")
	provinceValue.Name = "ProvinceValue"
	provinceValue.BackgroundTransparency = 1
	provinceValue.Size = UDim2.new(1, 0, 0, 30)
	provinceValue.LayoutOrder = 3
	provinceValue.FontFace = FONT_BOLD
	provinceValue.Text = ""
	provinceValue.TextColor3 = COLOR_TEXT_MAIN
	provinceValue.TextScaled = true
	provinceValue.TextWrapped = true
	provinceValue.Parent = frontFace
	makeTextSizeConstraint(provinceValue, 12, 19)

	local divider = Instance.new("Frame")
	divider.Name = "Divider"
	divider.Size = UDim2.new(0.75, 0, 0, 1)
	divider.LayoutOrder = 4
	divider.BackgroundColor3 = COLOR_DIVIDER
	divider.BorderSizePixel = 0
	divider.Parent = frontFace

	local jobTitle = Instance.new("TextLabel")
	jobTitle.Name = "JobLabel"
	jobTitle.BackgroundTransparency = 1
	jobTitle.Size = UDim2.new(1, 0, 0, 15)
	jobTitle.LayoutOrder = 5
	jobTitle.FontFace = FONT_MEDIUM
	jobTitle.Text = uiText.JobLabel
	jobTitle.TextColor3 = COLOR_TEXT_MUTED
	jobTitle.TextSize = 11
	jobTitle.Parent = frontFace

	local jobValue = Instance.new("TextLabel")
	jobValue.Name = "JobValue"
	jobValue.BackgroundTransparency = 1
	jobValue.Size = UDim2.new(1, 0, 0, 30)
	jobValue.LayoutOrder = 6
	jobValue.FontFace = FONT_BOLD
	jobValue.Text = ""
	jobValue.TextColor3 = COLOR_ACCENT
	jobValue.TextScaled = true
	jobValue.TextWrapped = true
	jobValue.Parent = frontFace
	makeTextSizeConstraint(jobValue, 12, 19)

	-- ชั้นมืดทับสแตมป์ที่ไม่ได้เลือก
	local dimOverlay = Instance.new("Frame")
	dimOverlay.Name = "DimOverlay"
	dimOverlay.Size = UDim2.fromScale(1, 1)
	dimOverlay.BackgroundColor3 = COLOR_BACKDROP
	dimOverlay.BackgroundTransparency = 1
	dimOverlay.BorderSizePixel = 0
	dimOverlay.Visible = false
	dimOverlay.ZIndex = 5
	dimOverlay.Parent = button
	makeCorner(dimOverlay, 10)

	return {
		index = index,
		slot = slot,
		button = button,
		stroke = stroke,
		innerMat = innerMat,
		backFace = backFace,
		backHint = backHint,
		frontFace = frontFace,
		provinceValue = provinceValue,
		jobValue = jobValue,
		dimOverlay = dimOverlay,
	}
end

function RoleController.IsOpen(): boolean
	return screenGuiRef ~= nil and screenGuiRef.Enabled
end

function RoleController.HasPendingOffer(): boolean
	return currentOfferRef ~= nil
end

function RoleController.ReopenPendingOffer(): boolean
	if reopenFn then
		return reopenFn()
	end
	return false
end

function RoleController.Start(callbacks: RoleCallbacks?)
	if started then
		if callbacks then
			callbacksRef = callbacks
		end
		return
	end
	started = true
	callbacksRef = callbacks or {}

	local localPlayer = Players.LocalPlayer
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")
	local roleOfferRemote = remotesFolder:WaitForChild("RoleOffer") :: RemoteEvent
	local roleRerollRemote = remotesFolder:WaitForChild("RoleReroll") :: RemoteEvent
	local roleConfirmRemote = remotesFolder:WaitForChild("RoleConfirm") :: RemoteEvent

	local uiText = GameData.UiText.Role

	local existingGui = playerGui:FindFirstChild("RoleRollGui")
	if existingGui then
		existingGui:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "RoleRollGui"
	screenGui.IgnoreGuiInset = true
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 20
	screenGui.Enabled = false
	screenGui.Parent = playerGui
	screenGuiRef = screenGui

	local backdrop = Instance.new("TextButton")
	backdrop.Name = "Backdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = COLOR_BACKDROP
	backdrop.BackgroundTransparency = 0.28
	backdrop.BorderSizePixel = 0
	backdrop.Text = ""
	backdrop.AutoButtonColor = false
	backdrop.Modal = true
	backdrop.Parent = screenGui

	local panel = Instance.new("Frame")
	panel.Name = "RoleCard"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.new(0.94, 0, 0, 0)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.BackgroundColor3 = COLOR_PANEL
	panel.BorderSizePixel = 0
	panel.Parent = backdrop
	makeCorner(panel, 18)
	makeStroke(panel, COLOR_STROKE, 1.5, 0.15)

	local sizeConstraint = Instance.new("UISizeConstraint")
	sizeConstraint.MinSize = Vector2.new(310, 310)
	sizeConstraint.MaxSize = Vector2.new(680, 680)
	sizeConstraint.Parent = panel

	local panelPadding = Instance.new("UIPadding")
	panelPadding.PaddingTop = UDim.new(0, 20)
	panelPadding.PaddingBottom = UDim.new(0, 22)
	panelPadding.PaddingLeft = UDim.new(0, 20)
	panelPadding.PaddingRight = UDim.new(0, 20)
	panelPadding.Parent = panel

	local panelLayout = Instance.new("UIListLayout")
	panelLayout.SortOrder = Enum.SortOrder.LayoutOrder
	panelLayout.Padding = UDim.new(0, 14)
	panelLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	panelLayout.Parent = panel

	-- แถบหัวข้อพร้อมปุ่มกากบาท (X) ออกด้านขวาบน
	local headerRow = Instance.new("Frame")
	headerRow.Name = "HeaderRow"
	headerRow.BackgroundTransparency = 1
	headerRow.Size = UDim2.new(1, 0, 0, 44)
	headerRow.LayoutOrder = 1
	headerRow.Parent = panel

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.BackgroundTransparency = 1
	titleLabel.Position = UDim2.fromOffset(48, 0)
	titleLabel.Size = UDim2.new(1, -96, 1, 0)
	titleLabel.FontFace = FONT_BOLD
	titleLabel.Text = uiText.TitlePickCard
	titleLabel.TextColor3 = COLOR_ACCENT
	titleLabel.TextScaled = true
	titleLabel.TextXAlignment = Enum.TextXAlignment.Center
	titleLabel.Parent = headerRow
	makeTextSizeConstraint(titleLabel, 16, 26)

	local closeButton = Instance.new("TextButton")
	closeButton.Name = "CloseButton"
	closeButton.AnchorPoint = Vector2.new(1, 0.5)
	closeButton.Position = UDim2.new(1, 0, 0.5, 0)
	closeButton.Size = UDim2.fromOffset(44, 44)
	closeButton.BackgroundColor3 = COLOR_CLOSE_BG
	closeButton.BorderSizePixel = 0
	closeButton.FontFace = FONT_BOLD
	closeButton.Text = "X"
	closeButton.TextColor3 = COLOR_TEXT_MAIN
	closeButton.TextSize = 20
	closeButton.AutoButtonColor = false
	closeButton.Parent = headerRow
	makeCorner(closeButton, 12)
	makeStroke(closeButton, COLOR_STROKE, 1, 0.25)

	closeButton.MouseEnter:Connect(function()
		TweenService:Create(
			closeButton,
			TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ BackgroundColor3 = COLOR_CLOSE_HOVER }
		):Play()
	end)
	closeButton.MouseLeave:Connect(function()
		TweenService:Create(
			closeButton,
			TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ BackgroundColor3 = COLOR_CLOSE_BG }
		):Play()
	end)

	local subtitleLabel = Instance.new("TextLabel")
	subtitleLabel.Name = "Subtitle"
	subtitleLabel.BackgroundTransparency = 1
	subtitleLabel.Size = UDim2.new(1, 0, 0, 22)
	subtitleLabel.LayoutOrder = 2
	subtitleLabel.FontFace = FONT_REGULAR
	subtitleLabel.Text = uiText.SubtitlePickCard
	subtitleLabel.TextColor3 = COLOR_TEXT_MUTED
	subtitleLabel.TextSize = 15
	subtitleLabel.TextWrapped = true
	subtitleLabel.TextXAlignment = Enum.TextXAlignment.Center
	subtitleLabel.Parent = panel

	-- แถวสแตมป์ 3 ดวงให้เลือกเปิด 1 ใน 3
	local stampDeckRow = Instance.new("Frame")
	stampDeckRow.Name = "CardDeckRow"
	stampDeckRow.BackgroundTransparency = 1
	stampDeckRow.Size = UDim2.new(1, 0, 0, STAMP_DECK_HEIGHT)
	stampDeckRow.LayoutOrder = 3
	stampDeckRow.Parent = panel

	local deckLayout = Instance.new("UIListLayout")
	deckLayout.FillDirection = Enum.FillDirection.Horizontal
	deckLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	deckLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	deckLayout.Padding = UDim.new(0, 12)
	deckLayout.SortOrder = Enum.SortOrder.LayoutOrder
	deckLayout.Parent = stampDeckRow

	local fateStamps: { FateStampView } = {}
	for i = 1, STAMP_COUNT do
		table.insert(fateStamps, createFateStamp(stampDeckRow, i, uiText))
	end

	-- แผงรายละเอียดผลลัพธ์ (แสดงหลังผู้เล่นเปิดสแตมป์)
	local detailsFrame = Instance.new("Frame")
	detailsFrame.Name = "Details"
	detailsFrame.BackgroundTransparency = 1
	detailsFrame.Size = UDim2.new(1, 0, 0, 0)
	detailsFrame.AutomaticSize = Enum.AutomaticSize.Y
	detailsFrame.LayoutOrder = 4
	detailsFrame.Visible = false
	detailsFrame.Parent = panel

	local detailsLayout = Instance.new("UIListLayout")
	detailsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	detailsLayout.Padding = UDim.new(0, 10)
	detailsLayout.Parent = detailsFrame

	local jobDescLabel = Instance.new("TextLabel")
	jobDescLabel.Name = "JobDesc"
	jobDescLabel.BackgroundTransparency = 1
	jobDescLabel.Size = UDim2.new(1, 0, 0, 0)
	jobDescLabel.AutomaticSize = Enum.AutomaticSize.Y
	jobDescLabel.LayoutOrder = 1
	jobDescLabel.FontFace = FONT_REGULAR
	jobDescLabel.Text = ""
	jobDescLabel.TextColor3 = COLOR_TEXT_MAIN
	jobDescLabel.TextSize = 17
	jobDescLabel.TextWrapped = true
	jobDescLabel.TextXAlignment = Enum.TextXAlignment.Left
	jobDescLabel.Parent = detailsFrame

	local problemsHeader = Instance.new("TextLabel")
	problemsHeader.Name = "ProblemsHeader"
	problemsHeader.BackgroundTransparency = 1
	problemsHeader.Size = UDim2.new(1, 0, 0, 22)
	problemsHeader.LayoutOrder = 2
	problemsHeader.FontFace = FONT_MEDIUM
	problemsHeader.Text = uiText.ProblemsHeader
	problemsHeader.TextColor3 = COLOR_TEXT_MUTED
	problemsHeader.TextSize = 15
	problemsHeader.TextXAlignment = Enum.TextXAlignment.Left
	problemsHeader.Parent = detailsFrame

	local problemsContainer = Instance.new("Frame")
	problemsContainer.Name = "ProblemsList"
	problemsContainer.BackgroundTransparency = 1
	problemsContainer.Size = UDim2.new(1, 0, 0, 0)
	problemsContainer.AutomaticSize = Enum.AutomaticSize.Y
	problemsContainer.LayoutOrder = 3
	problemsContainer.Parent = detailsFrame

	local problemsLayout = Instance.new("UIListLayout")
	problemsLayout.FillDirection = Enum.FillDirection.Horizontal
	problemsLayout.Wraps = true
	problemsLayout.Padding = UDim.new(0, 8)
	problemsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	problemsLayout.Parent = problemsContainer

	-- แถวปุ่มดำเนินการ (สูง >= 44px)
	local buttonsRow = Instance.new("Frame")
	buttonsRow.Name = "ButtonsRow"
	buttonsRow.BackgroundTransparency = 1
	buttonsRow.Size = UDim2.new(1, 0, 0, MIN_BUTTON_HEIGHT)
	buttonsRow.LayoutOrder = 5
	buttonsRow.Visible = false
	buttonsRow.Parent = panel

	local buttonsLayout = Instance.new("UIListLayout")
	buttonsLayout.FillDirection = Enum.FillDirection.Horizontal
	buttonsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	buttonsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	buttonsLayout.Padding = UDim.new(0, 12)
	buttonsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	buttonsLayout.Parent = buttonsRow

	local rerollButton = Instance.new("TextButton")
	rerollButton.Name = "RerollButton"
	rerollButton.Size = UDim2.new(0.48, -6, 0, MIN_BUTTON_HEIGHT)
	rerollButton.LayoutOrder = 1
	rerollButton.BackgroundColor3 = COLOR_BTN_REROLL
	rerollButton.FontFace = FONT_BOLD
	rerollButton.Text = ""
	rerollButton.TextColor3 = COLOR_TEXT_MAIN
	rerollButton.TextSize = 18
	rerollButton.AutoButtonColor = true
	rerollButton.Parent = buttonsRow
	makeCorner(rerollButton, 12)
	makeStroke(rerollButton, COLOR_STROKE, 1, 0.2)

	local startButton = Instance.new("TextButton")
	startButton.Name = "StartButton"
	startButton.Size = UDim2.new(0.52, -6, 0, MIN_BUTTON_HEIGHT)
	startButton.LayoutOrder = 2
	startButton.BackgroundColor3 = COLOR_BTN_START
	startButton.FontFace = FONT_BOLD
	startButton.Text = uiText.StartButton
	startButton.TextColor3 = Color3.fromRGB(10, 22, 18)
	startButton.TextSize = 20
	startButton.AutoButtonColor = true
	startButton.Parent = buttonsRow
	makeCorner(startButton, 12)

	-- สถานะภายในของ UI
	local offerToken = 0
	local phase: StampPhase = "Hidden"
	local requestInFlight = false
	local lastOfferKey: string? = nil

	local function setActionButtonsInteractable(canInteract: boolean)
		startButton.Active = canInteract
		startButton.AutoButtonColor = canInteract
		rerollButton.Active = canInteract
		rerollButton.AutoButtonColor = canInteract
	end

	local function rebuildProblemChips(problemsTh: { string })
		for _, child in ipairs(problemsContainer:GetChildren()) do
			if child:IsA("TextLabel") then
				child:Destroy()
			end
		end

		for index, problemText in ipairs(problemsTh) do
			local chip = Instance.new("TextLabel")
			chip.Name = "Problem_" .. tostring(index)
			chip.BackgroundColor3 = COLOR_TAG_BG
			chip.AutomaticSize = Enum.AutomaticSize.XY
			chip.Size = UDim2.fromOffset(0, 30)
			chip.LayoutOrder = index
			chip.FontFace = FONT_MEDIUM
			chip.Text = problemText
			chip.TextColor3 = COLOR_TEXT_MAIN
			chip.TextSize = 15
			chip.Parent = problemsContainer
			makeCorner(chip, 8)

			local pad = Instance.new("UIPadding")
			pad.PaddingLeft = UDim.new(0, 12)
			pad.PaddingRight = UDim.new(0, 12)
			pad.PaddingTop = UDim.new(0, 6)
			pad.PaddingBottom = UDim.new(0, 6)
			pad.Parent = chip
		end
	end

	local function resetStampsFaceDown()
		for _, stampView in ipairs(fateStamps) do
			stampView.button.Position = UDim2.new(0.5, 0, 0.5, 18)
			stampView.button.Size = UDim2.fromScale(0.92, 0.92)
			stampView.button.Active = false
			stampView.innerMat.BackgroundColor3 = COLOR_STAMP_BACK
			stampView.stroke.Color = COLOR_STROKE
			stampView.stroke.Thickness = 2
			stampView.stroke.Transparency = 0.15
			stampView.backFace.Visible = true
			stampView.backHint.Visible = true
			stampView.frontFace.Visible = false
			stampView.dimOverlay.Visible = false
			stampView.dimOverlay.BackgroundTransparency = 1
		end
	end

	local function revealStamp(chosenStamp: FateStampView)
		if phase ~= "Choosing" or requestInFlight then
			return
		end
		if localPlayer:GetAttribute("Stage") ~= "Rolling" then
			return
		end

		local offer = currentOfferRef
		if not offer then
			return
		end
		local provinceData = GameData.Provinces[offer.province]
		local jobData = GameData.Jobs[offer.job]
		if not provinceData or not jobData then
			return
		end

		phase = "Flipping"
		local myToken = offerToken

		for _, stampView in ipairs(fateStamps) do
			stampView.button.Active = false
		end

		for _, stampView in ipairs(fateStamps) do
			if stampView ~= chosenStamp then
				stampView.backHint.Visible = false
				stampView.dimOverlay.Visible = true
				TweenService:Create(
					stampView.button,
					TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromScale(0.9, 0.9),
					}
				):Play()
				TweenService:Create(
					stampView.dimOverlay,
					TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ BackgroundTransparency = 0.45 }
				):Play()
				stampView.stroke.Transparency = 0.65
			end
		end

		chosenStamp.provinceValue.Text = provinceData.nameTh
		chosenStamp.jobValue.Text = jobData.nameTh

		task.spawn(function()
			-- ขั้น 1: พลิกระนาบแนวนอนหุบเข้าแกนกลาง
			TweenService:Create(
				chosenStamp.button,
				TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{
					Position = UDim2.new(0.5, 0, 0.5, -4),
					Size = UDim2.fromScale(0.02, 1.02),
				}
			):Play()
			task.wait(0.18)
			if myToken ~= offerToken then
				return
			end

			-- สลับเป็นด้านหน้าสแตมป์พร้อมกรอบสีทอง
			chosenStamp.innerMat.BackgroundColor3 = COLOR_STAMP_FRONT
			chosenStamp.backFace.Visible = false
			chosenStamp.frontFace.Visible = true
			chosenStamp.stroke.Color = COLOR_ACCENT
			chosenStamp.stroke.Thickness = 2.5
			chosenStamp.stroke.Transparency = 0

			-- ขั้น 2: กางด้านหน้าสแตมป์ออก
			TweenService:Create(
				chosenStamp.button,
				TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(1, 1),
				}
			):Play()
			task.wait(0.24)
			if myToken ~= offerToken then
				return
			end

			titleLabel.Text = uiText.TitleResult
			subtitleLabel.Visible = false
			jobDescLabel.Text = jobData.descTh
			rebuildProblemChips(provinceData.problemsTh)

			if offer.rerollsLeft > 0 then
				rerollButton.Visible = true
				rerollButton.Text = string.format(uiText.RerollButtonFormat, offer.rerollsLeft)
				rerollButton.Size = UDim2.new(0.48, -6, 0, MIN_BUTTON_HEIGHT)
				startButton.Size = UDim2.new(0.52, -6, 0, MIN_BUTTON_HEIGHT)
			else
				rerollButton.Visible = false
				startButton.Size = UDim2.new(1, 0, 0, MIN_BUTTON_HEIGHT)
			end

			detailsFrame.Visible = true
			buttonsRow.Visible = true
			phase = "Revealed"
			setActionButtonsInteractable(true)
		end)
	end

	for _, stampView in ipairs(fateStamps) do
		stampView.button.MouseEnter:Connect(function()
			if phase ~= "Choosing" then
				return
			end
			stampView.stroke.Color = COLOR_ACCENT
			stampView.stroke.Transparency = 0
			TweenService:Create(
				stampView.button,
				TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Position = UDim2.new(0.5, 0, 0.5, -6), Size = UDim2.fromScale(1.03, 1.03) }
			):Play()
		end)

		stampView.button.MouseLeave:Connect(function()
			if phase ~= "Choosing" then
				return
			end
			stampView.stroke.Color = COLOR_STROKE
			stampView.stroke.Transparency = 0.15
			TweenService:Create(
				stampView.button,
				TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }
			):Play()
		end)

		stampView.button.Activated:Connect(function()
			revealStamp(stampView)
		end)
	end

	local function presentOffer(offer: RoleOfferPayload)
		local provinceData = GameData.Provinces[offer.province]
		local jobData = GameData.Jobs[offer.job]
		if not provinceData or not jobData then
			warn("RoleController: ข้อมูลจังหวัดหรืออาชีพไม่พบใน GameData", offer.province, offer.job)
			return
		end

		local offerKey = string.format("%s|%s|%d", offer.province, offer.job, offer.rerollsLeft)
		if offerKey == lastOfferKey and screenGui.Enabled then
			return
		end
		lastOfferKey = offerKey
		currentOfferRef = offer

		offerToken += 1
		local myToken = offerToken
		phase = "Dealing"
		requestInFlight = false

		screenGui.Enabled = true
		if callbacksRef.onOpened then
			callbacksRef.onOpened()
		end

		titleLabel.Text = uiText.TitlePickCard
		subtitleLabel.Text = uiText.SubtitlePickCard
		subtitleLabel.Visible = true
		detailsFrame.Visible = false
		buttonsRow.Visible = false
		setActionButtonsInteractable(false)
		resetStampsFaceDown()

		task.spawn(function()
			for i, stampView in ipairs(fateStamps) do
				if myToken ~= offerToken then
					return
				end
				TweenService:Create(
					stampView.button,
					TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromScale(1, 1),
					}
				):Play()
				if i < #fateStamps then
					task.wait(0.08)
				end
			end

			task.wait(0.22)
			if myToken ~= offerToken then
				return
			end

			for _, stampView in ipairs(fateStamps) do
				stampView.button.Active = true
			end
			phase = "Choosing"
		end)
	end

	-- เปิดหน้าสุ่มกลับมาแสดงผลเดิม (เมื่อผู้เล่นกดกากบาทออกแล้วกลับมากดปุ่ม + ใหม่)
	reopenFn = function(): boolean
		if currentOfferRef == nil or localPlayer:GetAttribute("Stage") ~= "Rolling" then
			return false
		end
		screenGui.Enabled = true
		if callbacksRef.onOpened then
			callbacksRef.onOpened()
		end
		if phase == "Hidden" or phase == "Dealing" then
			lastOfferKey = nil
			presentOffer(currentOfferRef)
		end
		return true
	end

	-- ปุ่มกากบาท (X) ออกจากหน้าสุ่มกลับไปดูสมุดบันทึก (ยังคงผลสุ่มฝั่งเซิร์ฟเวอร์ไว้เพื่อกันการรีสุ่มฟรี)
	closeButton.Activated:Connect(function()
		if requestInFlight then
			return
		end
		if phase == "Flipping" then
			return
		end
		screenGui.Enabled = false
		if callbacksRef.onDismissed then
			callbacksRef.onDismissed()
		end
	end)

	rerollButton.Activated:Connect(function()
		if phase ~= "Revealed" or requestInFlight then
			return
		end
		if localPlayer:GetAttribute("Stage") ~= "Rolling" then
			return
		end
		requestInFlight = true
		setActionButtonsInteractable(false)
		roleRerollRemote:FireServer()
	end)

	startButton.Activated:Connect(function()
		if phase ~= "Revealed" or requestInFlight then
			return
		end
		if localPlayer:GetAttribute("Stage") ~= "Rolling" then
			return
		end
		requestInFlight = true
		setActionButtonsInteractable(false)
		roleConfirmRemote:FireServer()
	end)

	roleOfferRemote.OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" then
			return
		end
		if type(payload.province) ~= "string" or type(payload.job) ~= "string" or type(payload.rerollsLeft) ~= "number" then
			return
		end
		presentOffer(payload :: RoleOfferPayload)
	end)

	local function syncStageVisibility()
		local stage = localPlayer:GetAttribute("Stage")
		if stage ~= nil and stage ~= "Rolling" then
			offerToken += 1
			phase = "Hidden"
			requestInFlight = false
			currentOfferRef = nil
			lastOfferKey = nil
			screenGui.Enabled = false
		end
	end

	localPlayer:GetAttributeChangedSignal("Stage"):Connect(syncStageVisibility)
	syncStageVisibility()
end

return RoleController
