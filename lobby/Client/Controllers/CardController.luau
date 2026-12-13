--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData") :: ModuleScript)

export type CardCallbacks = {
	onOpened: (() -> ())?,
	onClosed: (() -> ())?,
}

type CharacterStampView = {
	index: number,
	cardId: string?,
	slot: Frame,
	button: TextButton,
	stroke: UIStroke,
	innerMat: Frame,
	innerStroke: UIStroke,
	topBadge: TextLabel,
	avatarCircle: Frame,
	avatarStroke: UIStroke,
	avatarLetter: TextLabel,
	nameLabel: TextLabel,
	traitValue: TextLabel,
	voiceValue: TextLabel,
	footerHint: TextLabel,
	dimOverlay: Frame,
}

local FONT_REGULAR = Font.fromEnum(Enum.Font.BuilderSans)
local FONT_MEDIUM = Font.fromEnum(Enum.Font.BuilderSansMedium)
local FONT_BOLD = Font.fromEnum(Enum.Font.BuilderSansBold)

local COLOR_BACKDROP = Color3.fromRGB(10, 14, 24)
local COLOR_PANEL = Color3.fromRGB(22, 28, 42)
local COLOR_STAMP_PAPER = Color3.fromRGB(244, 236, 216)
local COLOR_STAMP_BG = Color3.fromRGB(30, 42, 68)
local COLOR_STAMP_SELECTED = Color3.fromRGB(38, 56, 90)
local COLOR_INFO_BOX = Color3.fromRGB(22, 32, 54)
local COLOR_STROKE = Color3.fromRGB(72, 92, 130)
local COLOR_ACCENT = Color3.fromRGB(245, 185, 66)
local COLOR_TEXT_MAIN = Color3.fromRGB(244, 247, 252)
local COLOR_TEXT_MUTED = Color3.fromRGB(176, 190, 214)
local COLOR_TEXT_DARK = Color3.fromRGB(18, 22, 32)
local COLOR_BTN_START = Color3.fromRGB(38, 178, 134)
local COLOR_BTN_DISABLED = Color3.fromRGB(52, 62, 84)
local COLOR_BADGE_IDLE = Color3.fromRGB(48, 62, 94)

local SLOT_ACCENTS: { Color3 } = table.freeze({
	Color3.fromRGB(56, 189, 152),
	Color3.fromRGB(245, 185, 66),
	Color3.fromRGB(232, 126, 96),
})

local CARD_COUNT = 3
local MIN_BUTTON_HEIGHT = 50 -- >= 44px สำหรับปุ่มกดบนมือถือ
local STAMP_ROW_HEIGHT = 286

local CardController = {}
CardController.CARD_COUNT = CARD_COUNT

local started = false
local callbacksRef: CardCallbacks = {}
local screenGuiRef: ScreenGui? = nil

-- แปลง voiceTag เป็นข้อความภาษาไทยที่อ่านง่ายจาก GameData
function CardController.GetVoiceLabel(voiceTag: string): string
	if type(voiceTag) ~= "string" then
		return ""
	end
	local label = GameData.VoiceLabels[voiceTag]
	if type(label) == "string" and label ~= "" then
		return label
	end
	return voiceTag
end

-- ดึงพยัญชนะต้นภาษาไทยสำหรับแสดงในวงกลมประจำสแตมป์ (ข้ามสระหน้า เ แ โ ใ ไ)
local function getThaiInitial(name: string): string
	local firstChar = ""
	for _, codepoint in utf8.codes(name) do
		local ch = utf8.char(codepoint)
		if firstChar == "" then
			firstChar = ch
		end
		if codepoint < 0x0E40 or codepoint > 0x0E44 then
			return ch
		end
	end
	return firstChar
end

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

local function createCharacterStamp(parent: Instance, index: number, uiText: GameData.CardUiText): CharacterStampView
	local accentColor = SLOT_ACCENTS[((index - 1) % #SLOT_ACCENTS) + 1]

	local slot = Instance.new("Frame")
	slot.Name = "CharacterSlot_" .. tostring(index)
	slot.BackgroundTransparency = 1
	slot.Size = UDim2.new(1 / CARD_COUNT, -10, 1, 0)
	slot.LayoutOrder = index
	slot.Parent = parent

	-- กรอบนอกกระดาษสแตมป์สีครีม
	local button = Instance.new("TextButton")
	button.Name = "StampButton"
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = UDim2.fromScale(0.5, 0.5)
	button.Size = UDim2.fromScale(1, 1)
	button.BackgroundColor3 = COLOR_STAMP_PAPER
	button.BorderSizePixel = 0
	button.Text = ""
	button.AutoButtonColor = false
	button.ClipsDescendants = true
	button.Parent = slot
	makeCorner(button, 12)
	local stroke = makeStroke(button, COLOR_STROKE, 2, 0.15)

	-- พื้นที่ด้านในของสแตมป์
	local innerMat = Instance.new("Frame")
	innerMat.Name = "StampInner"
	innerMat.AnchorPoint = Vector2.new(0.5, 0.5)
	innerMat.Position = UDim2.fromScale(0.5, 0.5)
	innerMat.Size = UDim2.new(1, -14, 1, -14)
	innerMat.BackgroundColor3 = COLOR_STAMP_BG
	innerMat.BorderSizePixel = 0
	innerMat.Parent = button
	makeCorner(innerMat, 8)
	local innerStroke = makeStroke(innerMat, accentColor, 1, 0.45)

	local innerPad = Instance.new("UIPadding")
	innerPad.PaddingTop = UDim.new(0, 10)
	innerPad.PaddingBottom = UDim.new(0, 10)
	innerPad.PaddingLeft = UDim.new(0, 10)
	innerPad.PaddingRight = UDim.new(0, 10)
	innerPad.Parent = innerMat

	local innerLayout = Instance.new("UIListLayout")
	innerLayout.SortOrder = Enum.SortOrder.LayoutOrder
	innerLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	innerLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	innerLayout.Padding = UDim.new(0, 5)
	innerLayout.Parent = innerMat

	-- ป้ายด้านบน (แสดงอาชีพ หรือ "เลือกแล้ว")
	local topBadge = Instance.new("TextLabel")
	topBadge.Name = "TopBadge"
	topBadge.BackgroundColor3 = COLOR_BADGE_IDLE
	topBadge.Size = UDim2.new(0.92, 0, 0, 22)
	topBadge.LayoutOrder = 1
	topBadge.FontFace = FONT_BOLD
	topBadge.Text = ""
	topBadge.TextColor3 = COLOR_TEXT_MAIN
	topBadge.TextScaled = true
	topBadge.Parent = innerMat
	makeCorner(topBadge, 6)
	makeTextSizeConstraint(topBadge, 10, 13)

	-- วงกลมประจำตัวละคร
	local avatarCircle = Instance.new("Frame")
	avatarCircle.Name = "AvatarEmblem"
	avatarCircle.Size = UDim2.fromOffset(48, 48)
	avatarCircle.LayoutOrder = 2
	avatarCircle.BackgroundColor3 = COLOR_INFO_BOX
	avatarCircle.BorderSizePixel = 0
	avatarCircle.Parent = innerMat
	makeCorner(avatarCircle, 24)
	local avatarStroke = makeStroke(avatarCircle, accentColor, 2, 0.1)

	local avatarLetter = Instance.new("TextLabel")
	avatarLetter.Name = "Initial"
	avatarLetter.BackgroundTransparency = 1
	avatarLetter.Size = UDim2.fromScale(1, 1)
	avatarLetter.FontFace = FONT_BOLD
	avatarLetter.Text = ""
	avatarLetter.TextColor3 = accentColor
	avatarLetter.TextSize = 26
	avatarLetter.Parent = avatarCircle

	-- ชื่อตัวละคร
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "CharacterName"
	nameLabel.BackgroundTransparency = 1
	nameLabel.Size = UDim2.new(1, 0, 0, 28)
	nameLabel.LayoutOrder = 3
	nameLabel.FontFace = FONT_BOLD
	nameLabel.Text = ""
	nameLabel.TextColor3 = COLOR_TEXT_MAIN
	nameLabel.TextScaled = true
	nameLabel.Parent = innerMat
	makeTextSizeConstraint(nameLabel, 14, 22)

	-- กล่องนิสัย
	local traitBox = Instance.new("Frame")
	traitBox.Name = "TraitBox"
	traitBox.Size = UDim2.new(1, 0, 0, 44)
	traitBox.LayoutOrder = 4
	traitBox.BackgroundColor3 = COLOR_INFO_BOX
	traitBox.BorderSizePixel = 0
	traitBox.Parent = innerMat
	makeCorner(traitBox, 7)

	local traitPad = Instance.new("UIPadding")
	traitPad.PaddingTop = UDim.new(0, 4)
	traitPad.PaddingBottom = UDim.new(0, 4)
	traitPad.PaddingLeft = UDim.new(0, 7)
	traitPad.PaddingRight = UDim.new(0, 7)
	traitPad.Parent = traitBox

	local traitHeader = Instance.new("TextLabel")
	traitHeader.Name = "TraitLabel"
	traitHeader.BackgroundTransparency = 1
	traitHeader.Size = UDim2.new(1, 0, 0, 14)
	traitHeader.FontFace = FONT_MEDIUM
	traitHeader.Text = uiText.TraitLabel
	traitHeader.TextColor3 = COLOR_TEXT_MUTED
	traitHeader.TextSize = 11
	traitHeader.TextXAlignment = Enum.TextXAlignment.Left
	traitHeader.Parent = traitBox

	local traitValue = Instance.new("TextLabel")
	traitValue.Name = "TraitValue"
	traitValue.BackgroundTransparency = 1
	traitValue.Position = UDim2.fromOffset(0, 15)
	traitValue.Size = UDim2.new(1, 0, 1, -15)
	traitValue.FontFace = FONT_BOLD
	traitValue.Text = ""
	traitValue.TextColor3 = COLOR_TEXT_MAIN
	traitValue.TextScaled = true
	traitValue.TextWrapped = true
	traitValue.TextXAlignment = Enum.TextXAlignment.Left
	traitValue.Parent = traitBox
	makeTextSizeConstraint(traitValue, 10, 14)

	-- กล่องป้ายน้ำเสียง
	local voiceBox = Instance.new("Frame")
	voiceBox.Name = "VoiceBox"
	voiceBox.Size = UDim2.new(1, 0, 0, 48)
	voiceBox.LayoutOrder = 5
	voiceBox.BackgroundColor3 = COLOR_INFO_BOX
	voiceBox.BorderSizePixel = 0
	voiceBox.Parent = innerMat
	makeCorner(voiceBox, 7)

	local voicePad = Instance.new("UIPadding")
	voicePad.PaddingTop = UDim.new(0, 4)
	voicePad.PaddingBottom = UDim.new(0, 4)
	voicePad.PaddingLeft = UDim.new(0, 7)
	voicePad.PaddingRight = UDim.new(0, 7)
	voicePad.Parent = voiceBox

	local voiceHeader = Instance.new("TextLabel")
	voiceHeader.Name = "VoiceLabel"
	voiceHeader.BackgroundTransparency = 1
	voiceHeader.Size = UDim2.new(1, 0, 0, 14)
	voiceHeader.FontFace = FONT_MEDIUM
	voiceHeader.Text = uiText.VoiceLabel
	voiceHeader.TextColor3 = COLOR_TEXT_MUTED
	voiceHeader.TextSize = 11
	voiceHeader.TextXAlignment = Enum.TextXAlignment.Left
	voiceHeader.Parent = voiceBox

	local voiceValue = Instance.new("TextLabel")
	voiceValue.Name = "VoiceValue"
	voiceValue.BackgroundTransparency = 1
	voiceValue.Position = UDim2.fromOffset(0, 15)
	voiceValue.Size = UDim2.new(1, 0, 1, -15)
	voiceValue.FontFace = FONT_MEDIUM
	voiceValue.Text = ""
	voiceValue.TextColor3 = COLOR_ACCENT
	voiceValue.TextScaled = true
	voiceValue.TextWrapped = true
	voiceValue.TextXAlignment = Enum.TextXAlignment.Left
	voiceValue.Parent = voiceBox
	makeTextSizeConstraint(voiceValue, 10, 13)

	-- คำแนะนำด้านล่างสแตมป์
	local footerHint = Instance.new("TextLabel")
	footerHint.Name = "FooterHint"
	footerHint.BackgroundTransparency = 1
	footerHint.Size = UDim2.new(1, 0, 0, 18)
	footerHint.LayoutOrder = 6
	footerHint.FontFace = FONT_MEDIUM
	footerHint.Text = uiText.SelectHint
	footerHint.TextColor3 = COLOR_TEXT_MUTED
	footerHint.TextScaled = true
	footerHint.Parent = innerMat
	makeTextSizeConstraint(footerHint, 10, 13)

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
	makeCorner(dimOverlay, 12)

	return {
		index = index,
		cardId = nil,
		slot = slot,
		button = button,
		stroke = stroke,
		innerMat = innerMat,
		innerStroke = innerStroke,
		topBadge = topBadge,
		avatarCircle = avatarCircle,
		avatarStroke = avatarStroke,
		avatarLetter = avatarLetter,
		nameLabel = nameLabel,
		traitValue = traitValue,
		voiceValue = voiceValue,
		footerHint = footerHint,
		dimOverlay = dimOverlay,
	}
end

function CardController.IsOpen(): boolean
	return screenGuiRef ~= nil and screenGuiRef.Enabled
end

function CardController.Start(callbacks: CardCallbacks?)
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
	local cardOfferRemote = remotesFolder:WaitForChild("CardOffer") :: RemoteEvent
	local cardPickRemote = remotesFolder:WaitForChild("CardPick") :: RemoteEvent
	local teleportFailedRemote = remotesFolder:WaitForChild("TeleportFailed") :: RemoteEvent

	local uiText = GameData.UiText.Card

	local existingGui = playerGui:FindFirstChild("CardPickerGui")
	if existingGui then
		existingGui:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "CardPickerGui"
	screenGui.IgnoreGuiInset = true
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 22
	screenGui.Enabled = false
	screenGui.Parent = playerGui
	screenGuiRef = screenGui

	local backdrop = Instance.new("TextButton")
	backdrop.Name = "Backdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = COLOR_BACKDROP
	backdrop.BackgroundTransparency = 0.24
	backdrop.BorderSizePixel = 0
	backdrop.Text = ""
	backdrop.AutoButtonColor = false
	backdrop.Modal = true
	backdrop.Parent = screenGui

	-- แผงเลือกสแตมป์ตัวละคร 3 ดวง
	local pickerPanel = Instance.new("Frame")
	pickerPanel.Name = "CardPickerPanel"
	pickerPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	pickerPanel.Position = UDim2.fromScale(0.5, 0.5)
	pickerPanel.Size = UDim2.new(0.94, 0, 0, 0)
	pickerPanel.AutomaticSize = Enum.AutomaticSize.Y
	pickerPanel.BackgroundColor3 = COLOR_PANEL
	pickerPanel.BorderSizePixel = 0
	pickerPanel.Parent = backdrop
	makeCorner(pickerPanel, 18)
	makeStroke(pickerPanel, COLOR_STROKE, 1.5, 0.15)

	local pickerConstraint = Instance.new("UISizeConstraint")
	pickerConstraint.MinSize = Vector2.new(320, 380)
	pickerConstraint.MaxSize = Vector2.new(760, 680)
	pickerConstraint.Parent = pickerPanel

	local pickerPad = Instance.new("UIPadding")
	pickerPad.PaddingTop = UDim.new(0, 20)
	pickerPad.PaddingBottom = UDim.new(0, 22)
	pickerPad.PaddingLeft = UDim.new(0, 20)
	pickerPad.PaddingRight = UDim.new(0, 20)
	pickerPad.Parent = pickerPanel

	local pickerLayout = Instance.new("UIListLayout")
	pickerLayout.SortOrder = Enum.SortOrder.LayoutOrder
	pickerLayout.Padding = UDim.new(0, 14)
	pickerLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	pickerLayout.Parent = pickerPanel

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.BackgroundTransparency = 1
	titleLabel.Size = UDim2.new(1, 0, 0, 34)
	titleLabel.LayoutOrder = 1
	titleLabel.FontFace = FONT_BOLD
	titleLabel.Text = uiText.Title
	titleLabel.TextColor3 = COLOR_ACCENT
	titleLabel.TextScaled = true
	titleLabel.Parent = pickerPanel
	makeTextSizeConstraint(titleLabel, 18, 26)

	local subtitleLabel = Instance.new("TextLabel")
	subtitleLabel.Name = "Subtitle"
	subtitleLabel.BackgroundTransparency = 1
	subtitleLabel.Size = UDim2.new(1, 0, 0, 24)
	subtitleLabel.LayoutOrder = 2
	subtitleLabel.FontFace = FONT_REGULAR
	subtitleLabel.Text = ""
	subtitleLabel.TextColor3 = COLOR_TEXT_MUTED
	subtitleLabel.TextSize = 15
	subtitleLabel.TextWrapped = true
	subtitleLabel.Parent = pickerPanel

	local stampsRow = Instance.new("Frame")
	stampsRow.Name = "CharacterStampsRow"
	stampsRow.BackgroundTransparency = 1
	stampsRow.Size = UDim2.new(1, 0, 0, STAMP_ROW_HEIGHT)
	stampsRow.LayoutOrder = 3
	stampsRow.Parent = pickerPanel

	local stampsLayout = Instance.new("UIListLayout")
	stampsLayout.FillDirection = Enum.FillDirection.Horizontal
	stampsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	stampsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	stampsLayout.Padding = UDim.new(0, 14)
	stampsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	stampsLayout.Parent = stampsRow

	local stampViews: { CharacterStampView } = {}
	for i = 1, CARD_COUNT do
		table.insert(stampViews, createCharacterStamp(stampsRow, i, uiText))
	end

	-- ปุ่มยืนยันเริ่มเกม (สูง >= 44px)
	local startGameButton = Instance.new("TextButton")
	startGameButton.Name = "StartGameButton"
	startGameButton.Size = UDim2.new(1, 0, 0, MIN_BUTTON_HEIGHT)
	startGameButton.LayoutOrder = 4
	startGameButton.BackgroundColor3 = COLOR_BTN_DISABLED
	startGameButton.FontFace = FONT_BOLD
	startGameButton.Text = uiText.StartDisabledButton
	startGameButton.TextColor3 = COLOR_TEXT_MUTED
	startGameButton.TextSize = 20
	startGameButton.AutoButtonColor = false
	startGameButton.Active = false
	startGameButton.Parent = pickerPanel
	makeCorner(startGameButton, 12)

	-- แผงรอระหว่างสร้างโลก (แสดงเมื่อ Stage = Teleporting)
	local teleportPanel = Instance.new("Frame")
	teleportPanel.Name = "TeleportingPanel"
	teleportPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	teleportPanel.Position = UDim2.fromScale(0.5, 0.5)
	teleportPanel.Size = UDim2.new(0.86, 0, 0, 170)
	teleportPanel.BackgroundColor3 = COLOR_PANEL
	teleportPanel.BorderSizePixel = 0
	teleportPanel.Visible = false
	teleportPanel.Parent = backdrop
	makeCorner(teleportPanel, 18)
	makeStroke(teleportPanel, COLOR_ACCENT, 1.5, 0.25)

	local tpConstraint = Instance.new("UISizeConstraint")
	tpConstraint.MinSize = Vector2.new(280, 150)
	tpConstraint.MaxSize = Vector2.new(520, 200)
	tpConstraint.Parent = teleportPanel

	local tpPad = Instance.new("UIPadding")
	tpPad.PaddingTop = UDim.new(0, 24)
	tpPad.PaddingBottom = UDim.new(0, 24)
	tpPad.PaddingLeft = UDim.new(0, 24)
	tpPad.PaddingRight = UDim.new(0, 24)
	tpPad.Parent = teleportPanel

	local tpLayout = Instance.new("UIListLayout")
	tpLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tpLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tpLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	tpLayout.Padding = UDim.new(0, 10)
	tpLayout.Parent = teleportPanel

	local tpTitle = Instance.new("TextLabel")
	tpTitle.Name = "TeleportTitle"
	tpTitle.BackgroundTransparency = 1
	tpTitle.Size = UDim2.new(1, 0, 0, 38)
	tpTitle.LayoutOrder = 1
	tpTitle.FontFace = FONT_BOLD
	tpTitle.Text = uiText.TeleportingTitle
	tpTitle.TextColor3 = COLOR_ACCENT
	tpTitle.TextScaled = true
	tpTitle.Parent = teleportPanel
	makeTextSizeConstraint(tpTitle, 18, 28)

	local tpSubtitle = Instance.new("TextLabel")
	tpSubtitle.Name = "TeleportSubtitle"
	tpSubtitle.BackgroundTransparency = 1
	tpSubtitle.Size = UDim2.new(1, 0, 0, 40)
	tpSubtitle.LayoutOrder = 2
	tpSubtitle.FontFace = FONT_REGULAR
	tpSubtitle.Text = uiText.TeleportingSubtitle
	tpSubtitle.TextColor3 = COLOR_TEXT_MUTED
	tpSubtitle.TextSize = 15
	tpSubtitle.TextWrapped = true
	tpSubtitle.Parent = teleportPanel

	-- แถบแจ้งเตือนด้านบนเมื่อการย้ายแมพล้มเหลว (TeleportFailed)
	local existingToast = playerGui:FindFirstChild("TeleportToastGui")
	if existingToast then
		existingToast:Destroy()
	end

	local toastGui = Instance.new("ScreenGui")
	toastGui.Name = "TeleportToastGui"
	toastGui.IgnoreGuiInset = true
	toastGui.ResetOnSpawn = false
	toastGui.DisplayOrder = 30
	toastGui.Enabled = false
	toastGui.Parent = playerGui

	local toastFrame = Instance.new("Frame")
	toastFrame.Name = "ToastFrame"
	toastFrame.AnchorPoint = Vector2.new(0.5, 0)
	toastFrame.Position = UDim2.new(0.5, 0, 0, 28)
	toastFrame.Size = UDim2.new(0.86, 0, 0, 56)
	toastFrame.BackgroundColor3 = Color3.fromRGB(142, 42, 48)
	toastFrame.BorderSizePixel = 0
	toastFrame.Parent = toastGui
	makeCorner(toastFrame, 12)
	makeStroke(toastFrame, COLOR_ACCENT, 1.5, 0.25)

	local toastConstraint = Instance.new("UISizeConstraint")
	toastConstraint.MaxSize = Vector2.new(540, 80)
	toastConstraint.Parent = toastFrame

	local toastLabel = Instance.new("TextLabel")
	toastLabel.Name = "Message"
	toastLabel.BackgroundTransparency = 1
	toastLabel.Position = UDim2.fromOffset(16, 6)
	toastLabel.Size = UDim2.new(1, -32, 1, -12)
	toastLabel.FontFace = FONT_BOLD
	toastLabel.Text = uiText.TeleportFailedMessage
	toastLabel.TextColor3 = COLOR_TEXT_MAIN
	toastLabel.TextSize = 16
	toastLabel.TextWrapped = true
	toastLabel.Parent = toastFrame

	local toastToken = 0
	teleportFailedRemote.OnClientEvent:Connect(function(message: any)
		toastToken += 1
		local myToastToken = toastToken
		toastLabel.Text = if type(message) == "string" and message ~= "" then message else uiText.TeleportFailedMessage
		toastGui.Enabled = true
		task.spawn(function()
			task.wait(4.5)
			if myToastToken == toastToken then
				toastGui.Enabled = false
			end
		end)
	end)

	-- สถานะภายในของหน้าเลือกตัวละคร
	local offerToken = 0
	local selectedCardId: string? = nil
	local currentJobName = ""
	local requestInFlight = false
	local isChoosingReady = false

	local function refreshSelectionVisuals()
		local hasSelection = selectedCardId ~= nil
		for _, view in ipairs(stampViews) do
			local isSelected = hasSelection and view.cardId == selectedCardId
			if isSelected then
				view.innerMat.BackgroundColor3 = COLOR_STAMP_SELECTED
				view.stroke.Color = COLOR_ACCENT
				view.stroke.Thickness = 2.8
				view.stroke.Transparency = 0
				view.innerStroke.Color = COLOR_ACCENT
				view.innerStroke.Transparency = 0.05
				view.topBadge.BackgroundColor3 = COLOR_ACCENT
				view.topBadge.TextColor3 = COLOR_TEXT_DARK
				view.topBadge.Text = uiText.SelectedBadge
				view.footerHint.Text = uiText.SelectedBadge
				view.footerHint.TextColor3 = COLOR_ACCENT
				view.dimOverlay.Visible = false
				view.dimOverlay.BackgroundTransparency = 1
				TweenService:Create(
					view.button,
					TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{ Position = UDim2.new(0.5, 0, 0.5, -8), Size = UDim2.fromScale(1.02, 1.02) }
				):Play()
			else
				local slotAccent = SLOT_ACCENTS[((view.index - 1) % #SLOT_ACCENTS) + 1]
				view.innerMat.BackgroundColor3 = COLOR_STAMP_BG
				view.stroke.Color = COLOR_STROKE
				view.stroke.Thickness = 2
				view.stroke.Transparency = if hasSelection then 0.45 else 0.15
				view.innerStroke.Color = slotAccent
				view.innerStroke.Transparency = 0.45
				view.topBadge.BackgroundColor3 = COLOR_BADGE_IDLE
				view.topBadge.TextColor3 = COLOR_TEXT_MAIN
				view.topBadge.Text = currentJobName
				view.footerHint.Text = uiText.SelectHint
				view.footerHint.TextColor3 = COLOR_TEXT_MUTED
				view.dimOverlay.Visible = hasSelection
				TweenService:Create(
					view.dimOverlay,
					TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ BackgroundTransparency = if hasSelection then 0.4 else 1 }
				):Play()
				TweenService:Create(
					view.button,
					TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{
						Position = UDim2.fromScale(0.5, 0.5),
						Size = if hasSelection then UDim2.fromScale(0.95, 0.95) else UDim2.fromScale(1, 1),
					}
				):Play()
			end
		end

		if selectedCardId ~= nil and not requestInFlight then
			local cardData = GameData.Cards[selectedCardId]
			local displayName = if cardData then cardData.nameTh else selectedCardId
			startGameButton.Active = true
			startGameButton.AutoButtonColor = true
			startGameButton.BackgroundColor3 = COLOR_BTN_START
			startGameButton.TextColor3 = Color3.fromRGB(10, 22, 18)
			startGameButton.Text = string.format(uiText.StartAsButtonFormat, displayName)
		else
			startGameButton.Active = false
			startGameButton.AutoButtonColor = false
			startGameButton.BackgroundColor3 = COLOR_BTN_DISABLED
			startGameButton.TextColor3 = COLOR_TEXT_MUTED
			startGameButton.Text = uiText.StartDisabledButton
		end
	end

	for _, view in ipairs(stampViews) do
		view.button.MouseEnter:Connect(function()
			if not isChoosingReady or requestInFlight or view.cardId == nil then
				return
			end
			if selectedCardId == view.cardId then
				return
			end
			view.stroke.Color = COLOR_ACCENT
			view.stroke.Transparency = 0.05
			TweenService:Create(
				view.button,
				TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Position = UDim2.new(0.5, 0, 0.5, -5), Size = UDim2.fromScale(1.01, 1.01) }
			):Play()
		end)

		view.button.MouseLeave:Connect(function()
			if not isChoosingReady or requestInFlight or view.cardId == nil then
				return
			end
			if selectedCardId == view.cardId then
				return
			end
			refreshSelectionVisuals()
		end)

		view.button.Activated:Connect(function()
			if not isChoosingReady or requestInFlight or view.cardId == nil then
				return
			end
			if localPlayer:GetAttribute("Stage") ~= "PickingCard" then
				return
			end
			selectedCardId = view.cardId
			refreshSelectionVisuals()
		end)
	end

	startGameButton.Activated:Connect(function()
		if not isChoosingReady or requestInFlight or selectedCardId == nil then
			return
		end
		if localPlayer:GetAttribute("Stage") ~= "PickingCard" then
			return
		end
		requestInFlight = true
		startGameButton.Active = false
		startGameButton.AutoButtonColor = false
		for _, view in ipairs(stampViews) do
			view.button.Active = false
		end
		cardPickRemote:FireServer(selectedCardId)
	end)

	local function presentCardOffer(cardIds: { string })
		local validCards: { GameData.CardData } = {}
		for _, cardId in ipairs(cardIds) do
			if type(cardId) == "string" then
				local cardData = GameData.Cards[cardId]
				if cardData then
					table.insert(validCards, cardData)
				end
			end
		end

		if #validCards == 0 then
			return
		end

		offerToken += 1
		local myToken = offerToken
		selectedCardId = nil
		requestInFlight = false
		isChoosingReady = false

		local firstJobData = GameData.Jobs[validCards[1].jobId]
		currentJobName = if firstJobData then firstJobData.nameTh else validCards[1].jobId
		local provinceAttr = localPlayer:GetAttribute("Province")
		local provinceData = if type(provinceAttr) == "string" then GameData.Provinces[provinceAttr] else nil
		local provinceName = if provinceData then provinceData.nameTh else ""

		subtitleLabel.Text = string.format(uiText.SubtitleFormat, currentJobName, provinceName)

		for i, view in ipairs(stampViews) do
			local cardData = validCards[i]
			if cardData then
				view.slot.Visible = true
				view.cardId = cardData.id
				view.topBadge.Text = currentJobName
				view.avatarLetter.Text = getThaiInitial(cardData.nameTh)
				view.nameLabel.Text = cardData.nameTh
				view.traitValue.Text = cardData.traitTh
				view.voiceValue.Text = CardController.GetVoiceLabel(cardData.voiceTag)
				view.button.Active = false
				view.button.Position = UDim2.new(0.5, 0, 0.5, 22)
				view.button.Size = UDim2.fromScale(0.92, 0.92)
			else
				view.slot.Visible = false
				view.cardId = nil
				view.button.Active = false
			end
		end

		refreshSelectionVisuals()
		pickerPanel.Visible = true
		teleportPanel.Visible = false
		screenGui.Enabled = true
		if callbacksRef.onOpened then
			callbacksRef.onOpened()
		end

		-- แอนิเมชันแจกสแตมป์ตัวละครเข้าทีละดวง
		task.spawn(function()
			for i, view in ipairs(stampViews) do
				if myToken ~= offerToken then
					return
				end
				if view.cardId ~= nil then
					TweenService:Create(
						view.button,
						TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
						{ Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }
					):Play()
					if i < #stampViews then
						task.wait(0.08)
					end
				end
			end

			task.wait(0.2)
			if myToken ~= offerToken then
				return
			end

			for _, view in ipairs(stampViews) do
				if view.cardId ~= nil then
					view.button.Active = true
				end
			end
			isChoosingReady = true
		end)
	end

	cardOfferRemote.OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" then
			return
		end
		presentCardOffer(payload :: { string })
	end)

	local function syncStageVisibility()
		local stage = localPlayer:GetAttribute("Stage")
		if stage == "Teleporting" then
			offerToken += 1
			isChoosingReady = false
			requestInFlight = false
			pickerPanel.Visible = false
			teleportPanel.Visible = true
			screenGui.Enabled = true
			if callbacksRef.onOpened then
				callbacksRef.onOpened()
			end
		elseif stage ~= "PickingCard" then
			offerToken += 1
			isChoosingReady = false
			requestInFlight = false
			selectedCardId = nil
			pickerPanel.Visible = false
			teleportPanel.Visible = false
			if screenGui.Enabled then
				screenGui.Enabled = false
				if callbacksRef.onClosed then
					callbacksRef.onClosed()
				end
			end
		end
	end

	localPlayer:GetAttributeChangedSignal("Stage"):Connect(syncStageVisibility)
	syncStageVisibility()
end

return CardController
