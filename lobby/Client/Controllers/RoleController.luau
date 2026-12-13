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

type CardPhase = "Hidden" | "Dealing" | "Choosing" | "Flipping" | "Revealed"

type FateCardView = {
	index: number,
	slot: Frame,
	button: TextButton,
	stroke: UIStroke,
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
local COLOR_CARD_BACK = Color3.fromRGB(30, 41, 66)
local COLOR_CARD_BACK_INNER = Color3.fromRGB(24, 33, 54)
local COLOR_CARD_FRONT = Color3.fromRGB(38, 53, 82)
local COLOR_STROKE = Color3.fromRGB(72, 92, 130)
local COLOR_ACCENT = Color3.fromRGB(245, 185, 66)
local COLOR_TEXT_MAIN = Color3.fromRGB(244, 247, 252)
local COLOR_TEXT_MUTED = Color3.fromRGB(176, 190, 214)
local COLOR_TEXT_DARK = Color3.fromRGB(18, 22, 32)
local COLOR_BTN_START = Color3.fromRGB(38, 178, 134)
local COLOR_BTN_REROLL = Color3.fromRGB(58, 72, 102)
local COLOR_TAG_BG = Color3.fromRGB(45, 55, 78)
local COLOR_DIVIDER = Color3.fromRGB(78, 98, 138)

local CARD_COUNT = 3
local MIN_BUTTON_HEIGHT = 50 -- >= 44px สำหรับปุ่มกดบนมือถือ
local CARD_DECK_HEIGHT = 205

local RoleController = {}
RoleController.CARD_COUNT = CARD_COUNT

local started = false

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

local function createFateCard(parent: Instance, index: number, uiText: GameData.RoleUiText): FateCardView
	local slot = Instance.new("Frame")
	slot.Name = "CardSlot_" .. tostring(index)
	slot.BackgroundTransparency = 1
	slot.Size = UDim2.new(1 / CARD_COUNT, -8, 1, 0)
	slot.LayoutOrder = index
	slot.Parent = parent

	local button = Instance.new("TextButton")
	button.Name = "CardButton"
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = UDim2.fromScale(0.5, 0.5)
	button.Size = UDim2.fromScale(1, 1)
	button.BackgroundColor3 = COLOR_CARD_BACK
	button.BorderSizePixel = 0
	button.Text = ""
	button.AutoButtonColor = false
	button.ClipsDescendants = true
	button.Parent = slot
	makeCorner(button, 14)
	local stroke = makeStroke(button, COLOR_STROKE, 2, 0.15)

	-- ด้านหลังไพ่ (คว่ำหน้า)
	local backFace = Instance.new("Frame")
	backFace.Name = "BackFace"
	backFace.Size = UDim2.fromScale(1, 1)
	backFace.BackgroundTransparency = 1
	backFace.BorderSizePixel = 0
	backFace.Parent = button

	local innerFrame = Instance.new("Frame")
	innerFrame.Name = "InnerPattern"
	innerFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	innerFrame.Position = UDim2.fromScale(0.5, 0.5)
	innerFrame.Size = UDim2.new(1, -16, 1, -16)
	innerFrame.BackgroundColor3 = COLOR_CARD_BACK_INNER
	innerFrame.BorderSizePixel = 0
	innerFrame.Parent = backFace
	makeCorner(innerFrame, 10)
	makeStroke(innerFrame, COLOR_ACCENT, 1, 0.55)

	local numberLabel = Instance.new("TextLabel")
	numberLabel.Name = "CardNumber"
	numberLabel.BackgroundTransparency = 1
	numberLabel.Position = UDim2.new(0, 6, 0, 10)
	numberLabel.Size = UDim2.new(1, -12, 0, 22)
	numberLabel.FontFace = FONT_MEDIUM
	numberLabel.Text = string.format(uiText.CardNumberFormat, index)
	numberLabel.TextColor3 = COLOR_TEXT_MUTED
	numberLabel.TextSize = 14
	numberLabel.TextXAlignment = Enum.TextXAlignment.Center
	numberLabel.Parent = innerFrame

	local emblem = Instance.new("Frame")
	emblem.Name = "Emblem"
	emblem.AnchorPoint = Vector2.new(0.5, 0.5)
	emblem.Position = UDim2.fromScale(0.5, 0.5)
	emblem.Size = UDim2.fromOffset(56, 56)
	emblem.BackgroundColor3 = COLOR_CARD_BACK
	emblem.BorderSizePixel = 0
	emblem.Parent = innerFrame
	makeCorner(emblem, 28)
	makeStroke(emblem, COLOR_ACCENT, 2, 0.2)

	local emblemText = Instance.new("TextLabel")
	emblemText.Name = "Mark"
	emblemText.BackgroundTransparency = 1
	emblemText.Size = UDim2.fromScale(1, 1)
	emblemText.FontFace = FONT_BOLD
	emblemText.Text = "?"
	emblemText.TextColor3 = COLOR_ACCENT
	emblemText.TextSize = 30
	emblemText.TextXAlignment = Enum.TextXAlignment.Center
	emblemText.TextYAlignment = Enum.TextYAlignment.Center
	emblemText.Parent = emblem

	local backHint = Instance.new("TextLabel")
	backHint.Name = "BackHint"
	backHint.BackgroundTransparency = 1
	backHint.AnchorPoint = Vector2.new(0.5, 1)
	backHint.Position = UDim2.new(0.5, 0, 1, -10)
	backHint.Size = UDim2.new(1, -12, 0, 20)
	backHint.FontFace = FONT_MEDIUM
	backHint.Text = uiText.CardBackHint
	backHint.TextColor3 = COLOR_ACCENT
	backHint.TextSize = 13
	backHint.TextScaled = true
	backHint.TextXAlignment = Enum.TextXAlignment.Center
	backHint.Parent = innerFrame
	makeTextSizeConstraint(backHint, 10, 14)

	-- ด้านหน้าไพ่ (เปิดแสดงจังหวัดและอาชีพ)
	local frontFace = Instance.new("Frame")
	frontFace.Name = "FrontFace"
	frontFace.Size = UDim2.fromScale(1, 1)
	frontFace.BackgroundTransparency = 1
	frontFace.BorderSizePixel = 0
	frontFace.Visible = false
	frontFace.Parent = button

	local frontPad = Instance.new("UIPadding")
	frontPad.PaddingTop = UDim.new(0, 12)
	frontPad.PaddingBottom = UDim.new(0, 12)
	frontPad.PaddingLeft = UDim.new(0, 10)
	frontPad.PaddingRight = UDim.new(0, 10)
	frontPad.Parent = frontFace

	local frontLayout = Instance.new("UIListLayout")
	frontLayout.SortOrder = Enum.SortOrder.LayoutOrder
	frontLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	frontLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	frontLayout.Padding = UDim.new(0, 5)
	frontLayout.Parent = frontFace

	local badge = Instance.new("TextLabel")
	badge.Name = "ChosenBadge"
	badge.BackgroundColor3 = COLOR_ACCENT
	badge.Size = UDim2.new(0.9, 0, 0, 22)
	badge.LayoutOrder = 1
	badge.FontFace = FONT_BOLD
	badge.Text = uiText.CardChosenBadge
	badge.TextColor3 = COLOR_TEXT_DARK
	badge.TextSize = 12
	badge.TextXAlignment = Enum.TextXAlignment.Center
	badge.Parent = frontFace
	makeCorner(badge, 6)

	local provinceTitle = Instance.new("TextLabel")
	provinceTitle.Name = "ProvinceLabel"
	provinceTitle.BackgroundTransparency = 1
	provinceTitle.Size = UDim2.new(1, 0, 0, 16)
	provinceTitle.LayoutOrder = 2
	provinceTitle.FontFace = FONT_MEDIUM
	provinceTitle.Text = uiText.ProvinceLabel
	provinceTitle.TextColor3 = COLOR_TEXT_MUTED
	provinceTitle.TextSize = 12
	provinceTitle.TextXAlignment = Enum.TextXAlignment.Center
	provinceTitle.Parent = frontFace

	local provinceValue = Instance.new("TextLabel")
	provinceValue.Name = "ProvinceValue"
	provinceValue.BackgroundTransparency = 1
	provinceValue.Size = UDim2.new(1, 0, 0, 32)
	provinceValue.LayoutOrder = 3
	provinceValue.FontFace = FONT_BOLD
	provinceValue.Text = ""
	provinceValue.TextColor3 = COLOR_TEXT_MAIN
	provinceValue.TextScaled = true
	provinceValue.TextWrapped = true
	provinceValue.TextXAlignment = Enum.TextXAlignment.Center
	provinceValue.Parent = frontFace
	makeTextSizeConstraint(provinceValue, 12, 20)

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
	jobTitle.Size = UDim2.new(1, 0, 0, 16)
	jobTitle.LayoutOrder = 5
	jobTitle.FontFace = FONT_MEDIUM
	jobTitle.Text = uiText.JobLabel
	jobTitle.TextColor3 = COLOR_TEXT_MUTED
	jobTitle.TextSize = 12
	jobTitle.TextXAlignment = Enum.TextXAlignment.Center
	jobTitle.Parent = frontFace

	local jobValue = Instance.new("TextLabel")
	jobValue.Name = "JobValue"
	jobValue.BackgroundTransparency = 1
	jobValue.Size = UDim2.new(1, 0, 0, 32)
	jobValue.LayoutOrder = 6
	jobValue.FontFace = FONT_BOLD
	jobValue.Text = ""
	jobValue.TextColor3 = COLOR_ACCENT
	jobValue.TextScaled = true
	jobValue.TextWrapped = true
	jobValue.TextXAlignment = Enum.TextXAlignment.Center
	jobValue.Parent = frontFace
	makeTextSizeConstraint(jobValue, 12, 20)

	-- ชั้นมืดทับไพ่ที่ไม่ได้เลือก
	local dimOverlay = Instance.new("Frame")
	dimOverlay.Name = "DimOverlay"
	dimOverlay.Size = UDim2.fromScale(1, 1)
	dimOverlay.BackgroundColor3 = COLOR_BACKDROP
	dimOverlay.BackgroundTransparency = 1
	dimOverlay.BorderSizePixel = 0
	dimOverlay.Visible = false
	dimOverlay.ZIndex = 5
	dimOverlay.Parent = button
	makeCorner(dimOverlay, 14)

	return {
		index = index,
		slot = slot,
		button = button,
		stroke = stroke,
		backFace = backFace,
		backHint = backHint,
		frontFace = frontFace,
		provinceValue = provinceValue,
		jobValue = jobValue,
		dimOverlay = dimOverlay,
	}
end

function RoleController.Start()
	if started then
		return
	end
	started = true

	local localPlayer = Players.LocalPlayer
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")
	local roleOfferRemote = remotesFolder:WaitForChild("RoleOffer") :: RemoteEvent
	local roleRerollRemote = remotesFolder:WaitForChild("RoleReroll") :: RemoteEvent
	local roleConfirmRemote = remotesFolder:WaitForChild("RoleConfirm") :: RemoteEvent

	local uiText = GameData.UiText.Role

	-- สร้าง ScreenGui หลัก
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

	local backdrop = Instance.new("Frame")
	backdrop.Name = "Backdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = COLOR_BACKDROP
	backdrop.BackgroundTransparency = 0.25
	backdrop.BorderSizePixel = 0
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
	sizeConstraint.MinSize = Vector2.new(310, 300)
	sizeConstraint.MaxSize = Vector2.new(660, 680)
	sizeConstraint.Parent = panel

	local panelPadding = Instance.new("UIPadding")
	panelPadding.PaddingTop = UDim.new(0, 22)
	panelPadding.PaddingBottom = UDim.new(0, 22)
	panelPadding.PaddingLeft = UDim.new(0, 20)
	panelPadding.PaddingRight = UDim.new(0, 20)
	panelPadding.Parent = panel

	local panelLayout = Instance.new("UIListLayout")
	panelLayout.SortOrder = Enum.SortOrder.LayoutOrder
	panelLayout.Padding = UDim.new(0, 14)
	panelLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	panelLayout.Parent = panel

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.BackgroundTransparency = 1
	titleLabel.Size = UDim2.new(1, 0, 0, 34)
	titleLabel.LayoutOrder = 1
	titleLabel.FontFace = FONT_BOLD
	titleLabel.Text = uiText.TitlePickCard
	titleLabel.TextColor3 = COLOR_ACCENT
	titleLabel.TextScaled = true
	titleLabel.TextXAlignment = Enum.TextXAlignment.Center
	titleLabel.Parent = panel
	makeTextSizeConstraint(titleLabel, 18, 28)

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

	-- แถวไพ่ 3 ใบให้เลือกเปิด 1 ใน 3
	local cardDeckRow = Instance.new("Frame")
	cardDeckRow.Name = "CardDeckRow"
	cardDeckRow.BackgroundTransparency = 1
	cardDeckRow.Size = UDim2.new(1, 0, 0, CARD_DECK_HEIGHT)
	cardDeckRow.LayoutOrder = 3
	cardDeckRow.Parent = panel

	local deckLayout = Instance.new("UIListLayout")
	deckLayout.FillDirection = Enum.FillDirection.Horizontal
	deckLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	deckLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	deckLayout.Padding = UDim.new(0, 12)
	deckLayout.SortOrder = Enum.SortOrder.LayoutOrder
	deckLayout.Parent = cardDeckRow

	local fateCards: { FateCardView } = {}
	for i = 1, CARD_COUNT do
		table.insert(fateCards, createFateCard(cardDeckRow, i, uiText))
	end

	-- แผงรายละเอียดผลลัพธ์ (แสดงหลังผู้เล่นเปิดไพ่)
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
	local phase: CardPhase = "Hidden"
	local requestInFlight = false
	local currentOffer: RoleOfferPayload? = nil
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

	local function resetCardsFaceDown()
		for _, cardView in ipairs(fateCards) do
			cardView.button.Position = UDim2.new(0.5, 0, 0.5, 18)
			cardView.button.Size = UDim2.fromScale(0.92, 0.92)
			cardView.button.BackgroundColor3 = COLOR_CARD_BACK
			cardView.button.Active = false
			cardView.stroke.Color = COLOR_STROKE
			cardView.stroke.Thickness = 2
			cardView.stroke.Transparency = 0.15
			cardView.backFace.Visible = true
			cardView.backHint.Visible = true
			cardView.frontFace.Visible = false
			cardView.dimOverlay.Visible = false
			cardView.dimOverlay.BackgroundTransparency = 1
		end
	end

	local function revealCard(chosenCard: FateCardView)
		if phase ~= "Choosing" or requestInFlight then
			return
		end
		if localPlayer:GetAttribute("Stage") ~= "Rolling" then
			return
		end

		local offer = currentOffer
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

		-- ล็อกการกดไพ่ทุกใบ
		for _, cardView in ipairs(fateCards) do
			cardView.button.Active = false
		end

		-- ลดความเด่นของไพ่ 2 ใบที่ไม่ได้เลือก
		for _, cardView in ipairs(fateCards) do
			if cardView ~= chosenCard then
				cardView.backHint.Visible = false
				cardView.dimOverlay.Visible = true
				TweenService:Create(
					cardView.button,
					TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromScale(0.9, 0.9),
					}
				):Play()
				TweenService:Create(
					cardView.dimOverlay,
					TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ BackgroundTransparency = 0.45 }
				):Play()
				cardView.stroke.Transparency = 0.65
			end
		end

		-- เตรียมข้อความด้านหน้าของไพ่ที่เลือก
		chosenCard.provinceValue.Text = provinceData.nameTh
		chosenCard.jobValue.Text = jobData.nameTh

		task.spawn(function()
			-- ขั้น 1: พลิกระนาบแนวนอนหุบเข้าแกนกลาง
			local flipClose = TweenService:Create(
				chosenCard.button,
				TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{
					Position = UDim2.new(0.5, 0, 0.5, -4),
					Size = UDim2.fromScale(0.02, 1.02),
				}
			)
			flipClose:Play()
			task.wait(0.18)
			if myToken ~= offerToken then
				return
			end

			-- สลับเป็นด้านหน้าไพ่พร้อมขอบสีทอง
			chosenCard.button.BackgroundColor3 = COLOR_CARD_FRONT
			chosenCard.backFace.Visible = false
			chosenCard.frontFace.Visible = true
			chosenCard.stroke.Color = COLOR_ACCENT
			chosenCard.stroke.Thickness = 2.5
			chosenCard.stroke.Transparency = 0

			-- ขั้น 2: กางไพ่ด้านหน้าออก
			local flipOpen = TweenService:Create(
				chosenCard.button,
				TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(1, 1),
				}
			)
			flipOpen:Play()
			task.wait(0.24)
			if myToken ~= offerToken then
				return
			end

			-- แสดงรายละเอียดอาชีพ ปัญหาจังหวัด และปุ่มยืนยัน/สุ่มใหม่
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

	-- เชื่อมต่อ hover และการแตะเปิดไพ่ทั้ง 3 ใบ
	for _, cardView in ipairs(fateCards) do
		cardView.button.MouseEnter:Connect(function()
			if phase ~= "Choosing" then
				return
			end
			cardView.stroke.Color = COLOR_ACCENT
			cardView.stroke.Transparency = 0
			TweenService:Create(
				cardView.button,
				TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Position = UDim2.new(0.5, 0, 0.5, -6), Size = UDim2.fromScale(1.03, 1.03) }
			):Play()
		end)

		cardView.button.MouseLeave:Connect(function()
			if phase ~= "Choosing" then
				return
			end
			cardView.stroke.Color = COLOR_STROKE
			cardView.stroke.Transparency = 0.15
			TweenService:Create(
				cardView.button,
				TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }
			):Play()
		end)

		cardView.button.Activated:Connect(function()
			revealCard(cardView)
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
		currentOffer = offer

		offerToken += 1
		local myToken = offerToken
		phase = "Dealing"
		requestInFlight = false

		-- รีเซ็ตหน้าจอเป็นโหมดเลือกไพ่ 1 ใน 3
		screenGui.Enabled = true
		titleLabel.Text = uiText.TitlePickCard
		subtitleLabel.Text = uiText.SubtitlePickCard
		subtitleLabel.Visible = true
		detailsFrame.Visible = false
		buttonsRow.Visible = false
		setActionButtonsInteractable(false)
		resetCardsFaceDown()

		-- แจกไพ่ทีละใบอย่างนุ่มนวล
		task.spawn(function()
			for i, cardView in ipairs(fateCards) do
				if myToken ~= offerToken then
					return
				end
				TweenService:Create(
					cardView.button,
					TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromScale(1, 1),
					}
				):Play()
				if i < #fateCards then
					task.wait(0.08)
				end
			end

			task.wait(0.22)
			if myToken ~= offerToken then
				return
			end

			for _, cardView in ipairs(fateCards) do
				cardView.button.Active = true
			end
			phase = "Choosing"
		end)
	end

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
			screenGui.Enabled = false
		end
	end

	localPlayer:GetAttributeChangedSignal("Stage"):Connect(syncStageVisibility)
	syncStageVisibility()

	-- ขอรับ RoleOffer ปัจจุบันหากเซิร์ฟเวอร์ส่งมาก่อนที่ไคลเอนต์จะเชื่อมต่อ OnClientEvent เสร็จ
	local initialStage = localPlayer:GetAttribute("Stage")
	if initialStage == nil or initialStage == "Rolling" then
		roleOfferRemote:FireServer()
	end
end

return RoleController
