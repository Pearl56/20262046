--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData") :: ModuleScript)

export type NotebookCallbacks = {
	onStartSlotClicked: (() -> ())?,
	onClosed: (() -> ())?,
}

local FONT_REGULAR = Font.fromEnum(Enum.Font.BuilderSans)
local FONT_MEDIUM = Font.fromEnum(Enum.Font.BuilderSansMedium)
local FONT_BOLD = Font.fromEnum(Enum.Font.BuilderSansBold)

local COLOR_BACKDROP = Color3.fromRGB(10, 14, 24)
local COLOR_COVER = Color3.fromRGB(28, 42, 72)
local COLOR_COVER_GOLD = Color3.fromRGB(245, 185, 66)
local COLOR_SPINE = Color3.fromRGB(20, 30, 52)
local COLOR_PAPER = Color3.fromRGB(246, 239, 222)
local COLOR_PAPER_CARD = Color3.fromRGB(236, 227, 204)
local COLOR_PAPER_STROKE = Color3.fromRGB(196, 180, 148)
local COLOR_INK_DARK = Color3.fromRGB(30, 36, 52)
local COLOR_INK_MUTED = Color3.fromRGB(112, 104, 88)
local COLOR_STAMP_SLOT_ACTIVE = Color3.fromRGB(252, 246, 228)
local COLOR_STAMP_SLOT_EMPTY = Color3.fromRGB(232, 222, 198)
local COLOR_CLOSE_BG = Color3.fromRGB(44, 56, 84)
local COLOR_CLOSE_HOVER = Color3.fromRGB(186, 66, 66)

local GRID_COLS = 3
local GRID_ROWS = 4
local TOTAL_SLOTS = GRID_COLS * GRID_ROWS
local MEDAL_SLOTS = 6

local OPEN_DURATION = 0.65
local CLOSE_DURATION = 0.34

local NotebookController = {}
NotebookController.GRID_COLS = GRID_COLS
NotebookController.GRID_ROWS = GRID_ROWS
NotebookController.TOTAL_SLOTS = TOTAL_SLOTS
NotebookController.MEDAL_SLOTS = MEDAL_SLOTS

local started = false
local isOpen = false
local isAnimating = false
local animToken = 0

local screenGuiRef: ScreenGui? = nil
local backdropRef: TextButton? = nil
local bookShellRef: Frame? = nil
local pagesHostRef: Frame? = nil
local coverFlapRef: Frame? = nil
local startSlotHintRef: TextLabel? = nil
local callbacksRef: NotebookCallbacks = {}

local function makeCorner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function makeStroke(parent: Instance, color: Color3, thickness: number, transparency: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function makeTextSizeConstraint(parent: Instance, minSize: number, maxSize: number)
	local c = Instance.new("UITextSizeConstraint")
	c.MinTextSize = minSize
	c.MaxTextSize = maxSize
	c.Parent = parent
end

function NotebookController.IsOpen(): boolean
	return isOpen
end

function NotebookController.SetStartSlotResumeMode(isPendingRoll: boolean)
	if not startSlotHintRef then
		return
	end
	local uiText = GameData.UiText.Notebook
	startSlotHintRef.Text = if isPendingRoll then uiText.ResumeSlotHint else uiText.StartSlotHint
end

-- ซ่อนสมุดชั่วคราวโดยไม่เรียก onClosed (ใช้ตอนสลับไปหน้าเปิดสแตมป์ 1 ใน 3)
function NotebookController.HideTemporarily()
	animToken += 1
	isAnimating = false
	if screenGuiRef then
		screenGuiRef.Enabled = false
	end
end

-- แสดงสมุดกลับมาทันทีโดยไม่ต้องกางใหม่ (ใช้ตอนกดกากบาทออกจากหน้าสุ่ม)
function NotebookController.ShowImmediate()
	if not (screenGuiRef and bookShellRef and backdropRef and pagesHostRef and coverFlapRef) then
		return
	end
	animToken += 1
	isOpen = true
	isAnimating = false
	screenGuiRef.Enabled = true
	backdropRef.BackgroundTransparency = 0.36
	bookShellRef.Size = UDim2.new(0.92, 0, 0.84, 0)
	pagesHostRef.Visible = true
	coverFlapRef.Visible = false
end

-- แอนิเมชันเปิดสมุดบันทึกค่อยๆ กางออกช้าๆ
function NotebookController.Open()
	if not (screenGuiRef and bookShellRef and backdropRef and pagesHostRef and coverFlapRef) then
		return
	end
	if isOpen and screenGuiRef.Enabled and not isAnimating then
		return
	end

	animToken += 1
	local myToken = animToken
	isOpen = true
	isAnimating = true

	screenGuiRef.Enabled = true
	backdropRef.BackgroundTransparency = 1
	bookShellRef.Size = UDim2.new(0.42, 0, 0.78, 0)
	pagesHostRef.Visible = true
	coverFlapRef.Visible = true
	coverFlapRef.Position = UDim2.fromScale(0, 0)
	coverFlapRef.Size = UDim2.fromScale(1, 1)
	coverFlapRef.BackgroundTransparency = 0

	TweenService:Create(
		backdropRef,
		TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ BackgroundTransparency = 0.36 }
	):Play()

	-- ค่อยๆ กางตัวเล่มออกช้าๆ พร้อมเปิดปกจากขวาไปซ้าย
	TweenService:Create(
		bookShellRef,
		TweenInfo.new(OPEN_DURATION, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
		{ Size = UDim2.new(0.92, 0, 0.84, 0) }
	):Play()

	TweenService:Create(
		coverFlapRef,
		TweenInfo.new(OPEN_DURATION * 0.92, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut),
		{
			Size = UDim2.fromScale(0.01, 1),
			BackgroundTransparency = 0.25,
		}
	):Play()

	task.spawn(function()
		task.wait(OPEN_DURATION)
		if myToken ~= animToken then
			return
		end
		if coverFlapRef then
			coverFlapRef.Visible = false
		end
		isAnimating = false
	end)
end

-- แอนิเมชันพับปิดสมุดบันทึกกลับลงโต๊ะทำงาน
function NotebookController.Close()
	if not isOpen then
		return
	end
	if not (screenGuiRef and bookShellRef and backdropRef and coverFlapRef) then
		isOpen = false
		return
	end

	animToken += 1
	local myToken = animToken
	isOpen = false
	isAnimating = true

	coverFlapRef.Visible = true
	coverFlapRef.Size = UDim2.fromScale(0.01, 1)
	coverFlapRef.BackgroundTransparency = 0.25

	TweenService:Create(
		coverFlapRef,
		TweenInfo.new(CLOSE_DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 0,
		}
	):Play()

	TweenService:Create(
		bookShellRef,
		TweenInfo.new(CLOSE_DURATION, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
		{ Size = UDim2.new(0.42, 0, 0.78, 0) }
	):Play()

	TweenService:Create(
		backdropRef,
		TweenInfo.new(CLOSE_DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ BackgroundTransparency = 1 }
	):Play()

	task.spawn(function()
		task.wait(CLOSE_DURATION)
		if myToken ~= animToken then
			return
		end
		if screenGuiRef then
			screenGuiRef.Enabled = false
		end
		isAnimating = false
		if callbacksRef.onClosed then
			callbacksRef.onClosed()
		end
	end)
end

function NotebookController.Start(callbacks: NotebookCallbacks?)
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
	local uiText = GameData.UiText.Notebook

	local existing = playerGui:FindFirstChild("NotebookGui")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "NotebookGui"
	screenGui.IgnoreGuiInset = true
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 15
	screenGui.Enabled = false
	screenGui.Parent = playerGui
	screenGuiRef = screenGui

	local backdrop = Instance.new("TextButton")
	backdrop.Name = "Backdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = COLOR_BACKDROP
	backdrop.BackgroundTransparency = 1
	backdrop.BorderSizePixel = 0
	backdrop.Text = ""
	backdrop.AutoButtonColor = false
	backdrop.Modal = true
	backdrop.Parent = screenGui
	backdropRef = backdrop

	-- ตัวเล่มสมุดหนังสีกรมท่าพร้อมขอบสีทอง
	local bookShell = Instance.new("Frame")
	bookShell.Name = "BookShell"
	bookShell.AnchorPoint = Vector2.new(0.5, 0.5)
	bookShell.Position = UDim2.fromScale(0.5, 0.5)
	bookShell.Size = UDim2.new(0.92, 0, 0.84, 0)
	bookShell.BackgroundColor3 = COLOR_COVER
	bookShell.BorderSizePixel = 0
	bookShell.ClipsDescendants = true
	bookShell.Parent = backdrop
	makeCorner(bookShell, 18)
	makeStroke(bookShell, COLOR_COVER_GOLD, 2, 0.25)
	bookShellRef = bookShell

	local bookSizeLimit = Instance.new("UISizeConstraint")
	bookSizeLimit.MinSize = Vector2.new(320, 300)
	bookSizeLimit.MaxSize = Vector2.new(920, 620)
	bookSizeLimit.Parent = bookShell

	local shellPad = Instance.new("UIPadding")
	shellPad.PaddingTop = UDim.new(0, 14)
	shellPad.PaddingBottom = UDim.new(0, 14)
	shellPad.PaddingLeft = UDim.new(0, 14)
	shellPad.PaddingRight = UDim.new(0, 14)
	shellPad.Parent = bookShell

	-- พื้นที่หน้าคู่ (หน้าซ้าย + สันสมุด + หน้าขวา)
	local pagesHost = Instance.new("Frame")
	pagesHost.Name = "PagesHost"
	pagesHost.Size = UDim2.fromScale(1, 1)
	pagesHost.BackgroundTransparency = 1
	pagesHost.Parent = bookShell
	pagesHostRef = pagesHost

	-- หน้าซ้าย: โปรไฟล์ผู้เล่น + ช่องสะสมเหรียญตรา
	local leftPage = Instance.new("Frame")
	leftPage.Name = "LeftPage"
	leftPage.Position = UDim2.fromScale(0, 0)
	leftPage.Size = UDim2.new(0.5, -5, 1, 0)
	leftPage.BackgroundColor3 = COLOR_PAPER
	leftPage.BorderSizePixel = 0
	leftPage.Parent = pagesHost
	makeCorner(leftPage, 12)
	makeStroke(leftPage, COLOR_PAPER_STROKE, 1, 0.2)

	local leftPad = Instance.new("UIPadding")
	leftPad.PaddingTop = UDim.new(0, 18)
	leftPad.PaddingBottom = UDim.new(0, 18)
	leftPad.PaddingLeft = UDim.new(0, 18)
	leftPad.PaddingRight = UDim.new(0, 18)
	leftPad.Parent = leftPage

	local leftLayout = Instance.new("UIListLayout")
	leftLayout.SortOrder = Enum.SortOrder.LayoutOrder
	leftLayout.Padding = UDim.new(0, 12)
	leftLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	leftLayout.Parent = leftPage

	local profileTitle = Instance.new("TextLabel")
	profileTitle.Name = "ProfileTitle"
	profileTitle.Size = UDim2.new(1, 0, 0, 28)
	profileTitle.LayoutOrder = 1
	profileTitle.BackgroundTransparency = 1
	profileTitle.FontFace = FONT_BOLD
	profileTitle.Text = uiText.ProfileTitle
	profileTitle.TextColor3 = COLOR_INK_DARK
	profileTitle.TextSize = 22
	profileTitle.TextXAlignment = Enum.TextXAlignment.Left
	profileTitle.Parent = leftPage

	-- กล่องโปรไฟล์ผู้เล่น
	local profileBox = Instance.new("Frame")
	profileBox.Name = "ProfileBox"
	profileBox.Size = UDim2.new(1, 0, 0, 108)
	profileBox.LayoutOrder = 2
	profileBox.BackgroundColor3 = COLOR_PAPER_CARD
	profileBox.BorderSizePixel = 0
	profileBox.Parent = leftPage
	makeCorner(profileBox, 12)
	makeStroke(profileBox, COLOR_PAPER_STROKE, 1, 0.2)

	local avatarFrame = Instance.new("Frame")
	avatarFrame.Name = "AvatarFrame"
	avatarFrame.AnchorPoint = Vector2.new(0, 0.5)
	avatarFrame.Position = UDim2.new(0, 14, 0.5, 0)
	avatarFrame.Size = UDim2.fromOffset(78, 78)
	avatarFrame.BackgroundColor3 = COLOR_COVER
	avatarFrame.BorderSizePixel = 0
	avatarFrame.Parent = profileBox
	makeCorner(avatarFrame, 39)
	makeStroke(avatarFrame, COLOR_COVER_GOLD, 2, 0.1)

	local avatarImg = Instance.new("ImageLabel")
	avatarImg.Name = "AvatarImage"
	avatarImg.Size = UDim2.fromScale(1, 1)
	avatarImg.BackgroundTransparency = 1
	avatarImg.Image = ""
	avatarImg.Parent = avatarFrame
	makeCorner(avatarImg, 39)

	-- โหลดรูปโปรไฟล์ผู้เล่นแบบ async
	task.spawn(function()
		local ok, content = pcall(function()
			return Players:GetUserThumbnailAsync(
				localPlayer.UserId,
				Enum.ThumbnailType.HeadShot,
				Enum.ThumbnailSize.Size150x150
			)
		end)
		if ok and type(content) == "string" and avatarImg.Parent ~= nil then
			avatarImg.Image = content
		end
	end)

	local nameHolder = Instance.new("Frame")
	nameHolder.Name = "NameHolder"
	nameHolder.BackgroundTransparency = 1
	nameHolder.Position = UDim2.new(0, 104, 0, 14)
	nameHolder.Size = UDim2.new(1, -116, 1, -28)
	nameHolder.Parent = profileBox

	local nameLayout = Instance.new("UIListLayout")
	nameLayout.SortOrder = Enum.SortOrder.LayoutOrder
	nameLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	nameLayout.Padding = UDim.new(0, 3)
	nameLayout.Parent = nameHolder

	local displayNameLabel = Instance.new("TextLabel")
	displayNameLabel.Name = "DisplayName"
	displayNameLabel.Size = UDim2.new(1, 0, 0, 26)
	displayNameLabel.LayoutOrder = 1
	displayNameLabel.BackgroundTransparency = 1
	displayNameLabel.FontFace = FONT_BOLD
	displayNameLabel.Text = localPlayer.DisplayName
	displayNameLabel.TextColor3 = COLOR_INK_DARK
	displayNameLabel.TextScaled = true
	displayNameLabel.TextXAlignment = Enum.TextXAlignment.Left
	displayNameLabel.Parent = nameHolder
	makeTextSizeConstraint(displayNameLabel, 14, 22)

	local userNameLabel = Instance.new("TextLabel")
	userNameLabel.Name = "UserName"
	userNameLabel.Size = UDim2.new(1, 0, 0, 18)
	userNameLabel.LayoutOrder = 2
	userNameLabel.BackgroundTransparency = 1
	userNameLabel.FontFace = FONT_REGULAR
	userNameLabel.Text = "@" .. localPlayer.Name
	userNameLabel.TextColor3 = COLOR_INK_MUTED
	userNameLabel.TextSize = 14
	userNameLabel.TextTruncate = Enum.TextTruncate.AtEnd
	userNameLabel.TextXAlignment = Enum.TextXAlignment.Left
	userNameLabel.Parent = nameHolder

	local profileSubLabel = Instance.new("TextLabel")
	profileSubLabel.Name = "ProfileSubtitle"
	profileSubLabel.Size = UDim2.new(1, 0, 0, 20)
	profileSubLabel.LayoutOrder = 3
	profileSubLabel.BackgroundTransparency = 1
	profileSubLabel.FontFace = FONT_MEDIUM
	profileSubLabel.Text = uiText.ProfileSubtitle
	profileSubLabel.TextColor3 = COLOR_COVER
	profileSubLabel.TextScaled = true
	profileSubLabel.TextXAlignment = Enum.TextXAlignment.Left
	profileSubLabel.Parent = nameHolder
	makeTextSizeConstraint(profileSubLabel, 11, 14)

	-- เส้นคั่น
	local leftDivider = Instance.new("Frame")
	leftDivider.Name = "Divider"
	leftDivider.Size = UDim2.new(1, 0, 0, 1)
	leftDivider.LayoutOrder = 3
	leftDivider.BackgroundColor3 = COLOR_PAPER_STROKE
	leftDivider.BorderSizePixel = 0
	leftDivider.Parent = leftPage

	-- หัวข้อช่องสะสมเหรียญตรา
	local medalsHeader = Instance.new("TextLabel")
	medalsHeader.Name = "MedalsHeader"
	medalsHeader.Size = UDim2.new(1, 0, 0, 24)
	medalsHeader.LayoutOrder = 4
	medalsHeader.BackgroundTransparency = 1
	medalsHeader.FontFace = FONT_BOLD
	medalsHeader.Text = uiText.MedalsHeader
	medalsHeader.TextColor3 = COLOR_INK_DARK
	medalsHeader.TextSize = 18
	medalsHeader.TextXAlignment = Enum.TextXAlignment.Left
	medalsHeader.Parent = leftPage

	-- ตารางช่องสะสมเหรียญตรา 3x2 (6 ช่อง)
	local medalsGrid = Instance.new("Frame")
	medalsGrid.Name = "MedalsGrid"
	medalsGrid.Size = UDim2.new(1, 0, 1, -210)
	medalsGrid.LayoutOrder = 5
	medalsGrid.BackgroundTransparency = 1
	medalsGrid.Parent = leftPage

	local medalsLayout = Instance.new("UIGridLayout")
	medalsLayout.CellSize = UDim2.new(1 / 3, -10, 0.5, -10)
	medalsLayout.CellPadding = UDim2.fromOffset(10, 10)
	medalsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	medalsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	medalsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	medalsLayout.Parent = medalsGrid

	for i = 1, MEDAL_SLOTS do
		local slot = Instance.new("Frame")
		slot.Name = "MedalSlot_" .. tostring(i)
		slot.LayoutOrder = i
		slot.BackgroundColor3 = COLOR_PAPER_CARD
		slot.BorderSizePixel = 0
		slot.Parent = medalsGrid
		makeCorner(slot, 12)
		makeStroke(slot, COLOR_PAPER_STROKE, 1.2, 0.25)

		local ring = Instance.new("Frame")
		ring.Name = "MedalRing"
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromScale(0.5, 0.5)
		ring.Size = UDim2.fromOffset(54, 54)
		ring.BackgroundColor3 = COLOR_PAPER
		ring.BorderSizePixel = 0
		ring.Parent = slot
		makeCorner(ring, 27)
		makeStroke(ring, COLOR_PAPER_STROKE, 2, 0.35)

		local star = Instance.new("TextLabel")
		star.Name = "Emblem"
		star.Size = UDim2.fromScale(1, 1)
		star.BackgroundTransparency = 1
		star.FontFace = FONT_BOLD
		star.Text = "★"
		star.TextColor3 = COLOR_PAPER_STROKE
		star.TextSize = 24
		star.Parent = ring
	end

	-- สันสมุดตรงกลาง
	local spine = Instance.new("Frame")
	spine.Name = "Spine"
	spine.AnchorPoint = Vector2.new(0.5, 0)
	spine.Position = UDim2.fromScale(0.5, 0)
	spine.Size = UDim2.new(0, 10, 1, 0)
	spine.BackgroundColor3 = COLOR_SPINE
	spine.BorderSizePixel = 0
	spine.Parent = pagesHost

	-- หน้าขวา: ตารางสะสมสแตมป์ 3x4 (ช่องแรกมีปุ่ม + เพื่อเริ่มเกม)
	local rightPage = Instance.new("Frame")
	rightPage.Name = "RightPage"
	rightPage.Position = UDim2.new(0.5, 5, 0, 0)
	rightPage.Size = UDim2.new(0.5, -5, 1, 0)
	rightPage.BackgroundColor3 = COLOR_PAPER
	rightPage.BorderSizePixel = 0
	rightPage.Parent = pagesHost
	makeCorner(rightPage, 12)
	makeStroke(rightPage, COLOR_PAPER_STROKE, 1, 0.2)

	local rightPad = Instance.new("UIPadding")
	rightPad.PaddingTop = UDim.new(0, 18)
	rightPad.PaddingBottom = UDim.new(0, 18)
	rightPad.PaddingLeft = UDim.new(0, 18)
	rightPad.PaddingRight = UDim.new(0, 18)
	rightPad.Parent = rightPage

	local rightHeader = Instance.new("TextLabel")
	rightHeader.Name = "StampsHeader"
	rightHeader.Position = UDim2.fromOffset(0, 0)
	rightHeader.Size = UDim2.new(1, -48, 0, 28)
	rightHeader.BackgroundTransparency = 1
	rightHeader.FontFace = FONT_BOLD
	rightHeader.Text = uiText.StampsHeader
	rightHeader.TextColor3 = COLOR_INK_DARK
	rightHeader.TextScaled = true
	rightHeader.TextXAlignment = Enum.TextXAlignment.Left
	rightHeader.Parent = rightPage
	makeTextSizeConstraint(rightHeader, 14, 21)

	-- ตาราง 3 คอลัมน์ x 4 แถว (12 ช่องสแตมป์)
	local stampsGrid = Instance.new("Frame")
	stampsGrid.Name = "StampsGrid"
	stampsGrid.Position = UDim2.fromOffset(0, 38)
	stampsGrid.Size = UDim2.new(1, 0, 1, -38)
	stampsGrid.BackgroundTransparency = 1
	stampsGrid.Parent = rightPage

	local stampsLayout = Instance.new("UIGridLayout")
	stampsLayout.CellSize = UDim2.new(1 / GRID_COLS, -8, 1 / GRID_ROWS, -8)
	stampsLayout.CellPadding = UDim2.fromOffset(8, 8)
	stampsLayout.FillDirection = Enum.FillDirection.Horizontal
	stampsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	stampsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	stampsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	stampsLayout.Parent = stampsGrid

	for slotIndex = 1, TOTAL_SLOTS do
		if slotIndex == 1 then
			-- ช่องแรก: ปุ่ม + สำหรับเริ่มเกม (เปิดหน้าสุ่มสแตมป์ 1 ใน 3)
			local startSlot = Instance.new("TextButton")
			startSlot.Name = "StampSlot_1"
			startSlot.LayoutOrder = 1
			startSlot.BackgroundColor3 = COLOR_STAMP_SLOT_ACTIVE
			startSlot.BorderSizePixel = 0
			startSlot.Text = ""
			startSlot.AutoButtonColor = false
			startSlot.Parent = stampsGrid
			makeCorner(startSlot, 10)
			local startStroke = makeStroke(startSlot, COLOR_COVER_GOLD, 2.2, 0.05)

			local plusLabel = Instance.new("TextLabel")
			plusLabel.Name = "PlusIcon"
			plusLabel.AnchorPoint = Vector2.new(0.5, 0.5)
			plusLabel.Position = UDim2.fromScale(0.5, 0.38)
			plusLabel.Size = UDim2.fromScale(0.8, 0.52)
			plusLabel.BackgroundTransparency = 1
			plusLabel.FontFace = FONT_BOLD
			plusLabel.Text = "+"
			plusLabel.TextColor3 = COLOR_COVER
			plusLabel.TextScaled = true
			plusLabel.Parent = startSlot
			makeTextSizeConstraint(plusLabel, 24, 42)

			local hintLabel = Instance.new("TextLabel")
			hintLabel.Name = "StartHint"
			hintLabel.AnchorPoint = Vector2.new(0.5, 1)
			hintLabel.Position = UDim2.new(0.5, 0, 1, -6)
			hintLabel.Size = UDim2.new(0.92, 0, 0, 20)
			hintLabel.BackgroundTransparency = 1
			hintLabel.FontFace = FONT_BOLD
			hintLabel.Text = uiText.StartSlotHint
			hintLabel.TextColor3 = COLOR_COVER
			hintLabel.TextScaled = true
			hintLabel.Parent = startSlot
			makeTextSizeConstraint(hintLabel, 10, 14)
			startSlotHintRef = hintLabel

			startSlot.MouseEnter:Connect(function()
				TweenService:Create(
					startSlot,
					TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ BackgroundColor3 = Color3.fromRGB(255, 242, 202) }
				):Play()
				startStroke.Thickness = 3
			end)
			startSlot.MouseLeave:Connect(function()
				TweenService:Create(
					startSlot,
					TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ BackgroundColor3 = COLOR_STAMP_SLOT_ACTIVE }
				):Play()
				startStroke.Thickness = 2.2
			end)
			startSlot.Activated:Connect(function()
				if isAnimating or not isOpen then
					return
				end
				if callbacksRef.onStartSlotClicked then
					callbacksRef.onStartSlotClicked()
				end
			end)
		else
			-- ช่องสแตมป์ว่าง (2 ถึง 12)
			local emptySlot = Instance.new("Frame")
			emptySlot.Name = "StampSlot_" .. tostring(slotIndex)
			emptySlot.LayoutOrder = slotIndex
			emptySlot.BackgroundColor3 = COLOR_STAMP_SLOT_EMPTY
			emptySlot.BorderSizePixel = 0
			emptySlot.Parent = stampsGrid
			makeCorner(emptySlot, 10)
			makeStroke(emptySlot, COLOR_PAPER_STROKE, 1.2, 0.35)

			local numLabel = Instance.new("TextLabel")
			numLabel.Name = "SlotNumber"
			numLabel.Position = UDim2.fromOffset(6, 4)
			numLabel.Size = UDim2.fromOffset(22, 16)
			numLabel.BackgroundTransparency = 1
			numLabel.FontFace = FONT_MEDIUM
			numLabel.Text = tostring(slotIndex)
			numLabel.TextColor3 = COLOR_INK_MUTED
			numLabel.TextTransparency = 0.35
			numLabel.TextSize = 11
			numLabel.TextXAlignment = Enum.TextXAlignment.Left
			numLabel.Parent = emptySlot

			local emptyText = Instance.new("TextLabel")
			emptyText.Name = "EmptyText"
			emptyText.AnchorPoint = Vector2.new(0.5, 0.5)
			emptyText.Position = UDim2.fromScale(0.5, 0.54)
			emptyText.Size = UDim2.new(0.85, 0, 0, 18)
			emptyText.BackgroundTransparency = 1
			emptyText.FontFace = FONT_REGULAR
			emptyText.Text = uiText.EmptySlotText
			emptyText.TextColor3 = COLOR_INK_MUTED
			emptyText.TextTransparency = 0.45
			emptyText.TextScaled = true
			emptyText.Parent = emptySlot
			makeTextSizeConstraint(emptyText, 9, 13)
		end
	end

	-- ปุ่มกากบาทปิดสมุดบันทึกมุมขวาบน (ขนาด 44x44 รองรับมือถือ)
	local closeButton = Instance.new("TextButton")
	closeButton.Name = "CloseButton"
	closeButton.AnchorPoint = Vector2.new(1, 0)
	closeButton.Position = UDim2.new(1, -6, 0, 6)
	closeButton.Size = UDim2.fromOffset(44, 44)
	closeButton.BackgroundColor3 = COLOR_CLOSE_BG
	closeButton.BorderSizePixel = 0
	closeButton.FontFace = FONT_BOLD
	closeButton.Text = "X"
	closeButton.TextColor3 = Color3.fromRGB(244, 247, 252)
	closeButton.TextSize = 20
	closeButton.AutoButtonColor = false
	closeButton.ZIndex = 6
	closeButton.Parent = pagesHost
	makeCorner(closeButton, 12)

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
	closeButton.Activated:Connect(function()
		if isAnimating then
			return
		end
		NotebookController.Close()
	end)

	-- แผ่นปกสมุดสำหรับแอนิเมชันกางเปิด/พับปิดช้าๆ
	local coverFlap = Instance.new("Frame")
	coverFlap.Name = "CoverFlap"
	coverFlap.Position = UDim2.fromScale(0, 0)
	coverFlap.Size = UDim2.fromScale(1, 1)
	coverFlap.BackgroundColor3 = COLOR_COVER
	coverFlap.BorderSizePixel = 0
	coverFlap.ZIndex = 10
	coverFlap.Visible = false
	coverFlap.Parent = bookShell
	makeCorner(coverFlap, 12)
	makeStroke(coverFlap, COLOR_COVER_GOLD, 2, 0.2)
	coverFlapRef = coverFlap
end

return NotebookController
