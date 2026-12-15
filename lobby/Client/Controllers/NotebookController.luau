--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Constants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Constants") :: ModuleScript)
local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData") :: ModuleScript)

export type NotebookCallbacks = {
	onStartSlotClicked: (() -> ())?,
	onClosed: (() -> ())?,
}

export type CatalogStampEntry = {
	cardId: string,
	nameTh: string,
	traitTh: string,
}

export type CatalogJobGroup = {
	jobId: string,
	jobNameTh: string,
	stamps: { CatalogStampEntry },
}

export type CatalogProvinceGroup = {
	provinceId: string,
	provinceNameTh: string,
	flavorTh: string,
	jobs: { CatalogJobGroup },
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
local COLOR_LOCKED_STAMP_BG = Color3.fromRGB(58, 66, 86)
local COLOR_LOCKED_STAMP_RIM = Color3.fromRGB(234, 224, 200)
local COLOR_NAV_BTN = Color3.fromRGB(36, 52, 84)
local COLOR_NAV_BTN_HOVER = Color3.fromRGB(50, 72, 114)
local COLOR_CLOSE_BG = Color3.fromRGB(44, 56, 84)
local COLOR_CLOSE_HOVER = Color3.fromRGB(186, 66, 66)

local GRID_COLS = 3
local GRID_ROWS = 4
local TOTAL_SLOTS = GRID_COLS * GRID_ROWS
local MEDAL_SLOTS = 6
local PAGE_COUNT = 2

local OPEN_DURATION = 0.58
local CLOSE_DURATION = 0.36
local PAGE_FLIP_DURATION = 0.44

local NotebookController = {}
NotebookController.GRID_COLS = GRID_COLS
NotebookController.GRID_ROWS = GRID_ROWS
NotebookController.TOTAL_SLOTS = TOTAL_SLOTS
NotebookController.MEDAL_SLOTS = MEDAL_SLOTS
NotebookController.PAGE_COUNT = PAGE_COUNT

local started = false
local isOpen = false
local isAnimating = false
local animToken = 0
local currentPage = 1

local screenGuiRef: ScreenGui? = nil
local backdropRef: TextButton? = nil
local bookShellRef: Frame? = nil
local spread1Ref: Frame? = nil
local spread2Ref: Frame? = nil
local pageFlipSheetRef: Frame? = nil
local pageFlipGradientRef: UIGradient? = nil
local pageFlipShadowRef: Frame? = nil
local coverFlapRef: Frame? = nil
local startSlotHintRef: TextLabel? = nil
local callbacksRef: NotebookCallbacks = {}

-- ฟังก์ชันล้วนสร้างหมวดหมู่สแตมป์ตามลำดับ จังหวัดที่เปิดใช้งาน -> อาชีพที่เปิดใช้งาน -> ชีวิตตัวละคร
function NotebookController.BuildUnownedCatalog(): { CatalogProvinceGroup }
	local catalog: { CatalogProvinceGroup } = {}

	-- รวบรวมการ์ดแยกตาม jobId และเรียงตาม cardId ให้ลำดับคงที่
	local cardsByJob: { [string]: { CatalogStampEntry } } = {}
	for _, card in pairs(GameData.Cards) do
		local list = cardsByJob[card.jobId]
		if not list then
			list = {}
			cardsByJob[card.jobId] = list
		end
		table.insert(list, {
			cardId = card.id,
			nameTh = card.nameTh,
			traitTh = card.traitTh,
		})
	end
	for _, list in pairs(cardsByJob) do
		table.sort(list, function(a: CatalogStampEntry, b: CatalogStampEntry): boolean
			return a.cardId < b.cardId
		end)
	end

	for _, provinceId in ipairs(Constants.ENABLED_PROVINCES) do
		local prov = GameData.Provinces[provinceId]
		if prov then
			local jobGroups: { CatalogJobGroup } = {}
			for _, jobId in ipairs(Constants.ENABLED_JOBS) do
				local job = GameData.Jobs[jobId]
				if job then
					local entries: { CatalogStampEntry } = {}
					local sourceList = cardsByJob[jobId]
					if sourceList then
						for _, entry in ipairs(sourceList) do
							table.insert(entries, {
								cardId = entry.cardId,
								nameTh = entry.nameTh,
								traitTh = entry.traitTh,
							})
						end
					end
					table.insert(jobGroups, {
						jobId = job.id,
						jobNameTh = job.nameTh,
						stamps = entries,
					})
				end
			end

			table.insert(catalog, {
				provinceId = prov.id,
				provinceNameTh = prov.nameTh,
				flavorTh = prov.flavorTh,
				jobs = jobGroups,
			})
		end
	end

	return catalog
end

-- คืนรายชื่อจังหวัดที่ยังไม่เปิดใช้งาน (สำหรับแสดงท้ายหมวดในหน้าสแตมป์ทั้งหมด)
function NotebookController.GetUpcomingProvinces(): { string }
	local enabledSet: { [string]: boolean } = {}
	for _, provinceId in ipairs(Constants.ENABLED_PROVINCES) do
		enabledSet[provinceId] = true
	end

	local upcoming: { string } = {}
	for provinceId, prov in pairs(GameData.Provinces) do
		if not enabledSet[provinceId] then
			table.insert(upcoming, prov.nameTh)
		end
	end
	table.sort(upcoming)
	return upcoming
end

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

local function createJobCatalogSection(parent: Instance, jobGroup: CatalogJobGroup, uiText: GameData.NotebookUiText, layoutOrder: number)
	local section = Instance.new("Frame")
	section.Name = "JobSection_" .. jobGroup.jobId
	section.Size = UDim2.new(1, 0, 0, 168)
	section.LayoutOrder = layoutOrder
	section.BackgroundColor3 = COLOR_PAPER_CARD
	section.BorderSizePixel = 0
	section.Parent = parent
	makeCorner(section, 12)
	makeStroke(section, COLOR_PAPER_STROKE, 1, 0.25)

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = section

	local header = Instance.new("TextLabel")
	header.Name = "JobTitle"
	header.Position = UDim2.fromOffset(0, 0)
	header.Size = UDim2.new(1, 0, 0, 22)
	header.BackgroundTransparency = 1
	header.FontFace = FONT_BOLD
	header.Text = jobGroup.jobNameTh
	header.TextColor3 = COLOR_COVER
	header.TextSize = 16
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Parent = section

	local row = Instance.new("Frame")
	row.Name = "StampsRow"
	row.Position = UDim2.fromOffset(0, 28)
	row.Size = UDim2.new(1, 0, 1, -28)
	row.BackgroundTransparency = 1
	row.Parent = section

	local rowLayout = Instance.new("UIListLayout")
	rowLayout.FillDirection = Enum.FillDirection.Horizontal
	rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	rowLayout.Padding = UDim.new(0, 8)
	rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowLayout.Parent = row

	local stampCount = math.max(1, #jobGroup.stamps)
	for idx, entry in ipairs(jobGroup.stamps) do
		-- ดวงสแตมป์ที่ยังไม่ได้ครอบครอง (กรอบกระดาษสแตมป์ + พื้นเงา + ชื่อชีวิตตัวละคร + นิสัย)
		local stampRim = Instance.new("Frame")
		stampRim.Name = "Unowned_" .. entry.cardId
		stampRim.Size = UDim2.new(1 / stampCount, -6, 1, 0)
		stampRim.LayoutOrder = idx
		stampRim.BackgroundColor3 = COLOR_LOCKED_STAMP_RIM
		stampRim.BorderSizePixel = 0
		stampRim.Parent = row
		makeCorner(stampRim, 8)
		makeStroke(stampRim, COLOR_PAPER_STROKE, 1.2, 0.2)

		local inner = Instance.new("Frame")
		inner.Name = "Inner"
		inner.AnchorPoint = Vector2.new(0.5, 0.5)
		inner.Position = UDim2.fromScale(0.5, 0.5)
		inner.Size = UDim2.new(1, -8, 1, -8)
		inner.BackgroundColor3 = COLOR_LOCKED_STAMP_BG
		inner.BorderSizePixel = 0
		inner.Parent = stampRim
		makeCorner(inner, 6)

		local innerPad = Instance.new("UIPadding")
		innerPad.PaddingTop = UDim.new(0, 6)
		innerPad.PaddingBottom = UDim.new(0, 6)
		innerPad.PaddingLeft = UDim.new(0, 5)
		innerPad.PaddingRight = UDim.new(0, 5)
		innerPad.Parent = inner

		local innerLayout = Instance.new("UIListLayout")
		innerLayout.SortOrder = Enum.SortOrder.LayoutOrder
		innerLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		innerLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		innerLayout.Padding = UDim.new(0, 3)
		innerLayout.Parent = inner

		local lockSeal = Instance.new("Frame")
		lockSeal.Name = "Seal"
		lockSeal.Size = UDim2.fromOffset(30, 30)
		lockSeal.LayoutOrder = 1
		lockSeal.BackgroundColor3 = COLOR_COVER
		lockSeal.BorderSizePixel = 0
		lockSeal.Parent = inner
		makeCorner(lockSeal, 15)
		makeStroke(lockSeal, COLOR_COVER_GOLD, 1.2, 0.45)

		local qMark = Instance.new("TextLabel")
		qMark.Size = UDim2.fromScale(1, 1)
		qMark.BackgroundTransparency = 1
		qMark.FontFace = FONT_BOLD
		qMark.Text = "?"
		qMark.TextColor3 = COLOR_COVER_GOLD
		qMark.TextTransparency = 0.2
		qMark.TextSize = 16
		qMark.Parent = lockSeal

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Name = "LifeName"
		nameLabel.Size = UDim2.new(1, 0, 0, 20)
		nameLabel.LayoutOrder = 2
		nameLabel.BackgroundTransparency = 1
		nameLabel.FontFace = FONT_BOLD
		nameLabel.Text = entry.nameTh
		nameLabel.TextColor3 = Color3.fromRGB(240, 244, 250)
		nameLabel.TextScaled = true
		nameLabel.Parent = inner
		makeTextSizeConstraint(nameLabel, 11, 15)

		local traitLabel = Instance.new("TextLabel")
		traitLabel.Name = "TraitText"
		traitLabel.Size = UDim2.new(1, 0, 0, 24)
		traitLabel.LayoutOrder = 3
		traitLabel.BackgroundTransparency = 1
		traitLabel.FontFace = FONT_REGULAR
		traitLabel.Text = entry.traitTh
		traitLabel.TextColor3 = Color3.fromRGB(190, 200, 218)
		traitLabel.TextScaled = true
		traitLabel.TextWrapped = true
		traitLabel.Parent = inner
		makeTextSizeConstraint(traitLabel, 9, 11)

		local statusPill = Instance.new("TextLabel")
		statusPill.Name = "UnownedBadge"
		statusPill.Size = UDim2.new(0.95, 0, 0, 15)
		statusPill.LayoutOrder = 4
		statusPill.BackgroundColor3 = COLOR_SPINE
		statusPill.FontFace = FONT_MEDIUM
		statusPill.Text = uiText.UnownedBadge
		statusPill.TextColor3 = COLOR_COVER_GOLD
		statusPill.TextTransparency = 0.2
		statusPill.TextScaled = true
		statusPill.Parent = inner
		makeCorner(statusPill, 4)
		makeTextSizeConstraint(statusPill, 8, 10)
	end
end

local function createPageNavButton(parent: Instance, text: string, anchor: Vector2, pos: UDim2): TextButton
	local btn = Instance.new("TextButton")
	btn.AnchorPoint = anchor
	btn.Position = pos
	btn.Size = UDim2.fromOffset(156, 40)
	btn.BackgroundColor3 = COLOR_NAV_BTN
	btn.BorderSizePixel = 0
	btn.FontFace = FONT_BOLD
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(244, 247, 252)
	btn.TextSize = 14
	btn.AutoButtonColor = false
	btn.ZIndex = 5
	btn.Parent = parent
	makeCorner(btn, 10)
	makeStroke(btn, COLOR_COVER_GOLD, 1.2, 0.35)

	btn.MouseEnter:Connect(function()
		TweenService:Create(
			btn,
			TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ BackgroundColor3 = COLOR_NAV_BTN_HOVER }
		):Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(
			btn,
			TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ BackgroundColor3 = COLOR_NAV_BTN }
		):Play()
	end)
	return btn
end

function NotebookController.IsOpen(): boolean
	return isOpen
end

function NotebookController.GetCurrentPage(): number
	return currentPage
end

function NotebookController.SetStartSlotResumeMode(isPendingRoll: boolean)
	if not startSlotHintRef then
		return
	end
	local uiText = GameData.UiText.Notebook
	startSlotHintRef.Text = if isPendingRoll then uiText.ResumeSlotHint else uiText.StartSlotHint
end

local function applyPageVisibility(page: number)
	currentPage = page
	if spread1Ref then
		spread1Ref.Visible = (page == 1)
	end
	if spread2Ref then
		spread2Ref.Visible = (page == 2)
	end
end

-- แอนิเมชันพลิกหน้ากระดาษสลับระหว่าง หน้า 1 (โปรไฟล์+ตาราง 3x4) กับ หน้า 2 (สแตมป์ที่ยังไม่ได้ครอบครอง)
local function flipToPage(targetPage: number)
	if isAnimating or targetPage == currentPage or targetPage < 1 or targetPage > PAGE_COUNT then
		return
	end
	local sheet = pageFlipSheetRef
	if not sheet then
		applyPageVisibility(targetPage)
		return
	end

	animToken += 1
	local myToken = animToken
	isAnimating = true

	local goingForward = targetPage > currentPage
	local halfTime = PAGE_FLIP_DURATION * 0.5
	local flipGrad = pageFlipGradientRef
	local flipShadow = pageFlipShadowRef

	-- ขั้น 1: กระดาษค่อยๆ ยกโค้งเข้าหาสันสมุดตรงกลางพร้อมเงาพาดลงหน้าเดิม
	sheet.Visible = true
	sheet.BackgroundTransparency = 0.02
	if flipGrad then
		flipGrad.Rotation = if goingForward then 0 else 180
	end
	if flipShadow then
		flipShadow.Visible = true
		flipShadow.BackgroundTransparency = 0.88
		if goingForward then
			flipShadow.AnchorPoint = Vector2.new(0, 0)
			flipShadow.Position = UDim2.new(0.5, 5, 0, 0)
			flipShadow.Size = UDim2.new(0.5, -5, 1, 0)
		else
			flipShadow.AnchorPoint = Vector2.new(1, 0)
			flipShadow.Position = UDim2.new(0.5, -5, 0, 0)
			flipShadow.Size = UDim2.new(0.5, -5, 1, 0)
		end
		TweenService:Create(
			flipShadow,
			TweenInfo.new(halfTime, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
			{ BackgroundTransparency = 0.62 }
		):Play()
	end

	if goingForward then
		sheet.AnchorPoint = Vector2.new(0, 0)
		sheet.Position = UDim2.new(0.5, 5, 0, 0)
		sheet.Size = UDim2.new(0.5, -5, 1, 0)
	else
		sheet.AnchorPoint = Vector2.new(1, 0)
		sheet.Position = UDim2.new(0.5, -5, 0, 0)
		sheet.Size = UDim2.new(0.5, -5, 1, 0)
	end

	TweenService:Create(
		sheet,
		TweenInfo.new(halfTime, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
		{ Size = UDim2.new(0.015, 0, 1, 0) }
	):Play()

	task.spawn(function()
		task.wait(halfTime)
		if myToken ~= animToken then
			return
		end

		applyPageVisibility(targetPage)

		-- ขั้น 2: กระดาษคลี่ลงอีกฝั่งของสันสมุดอย่างนุ่มนวลพร้อมจางเงา
		if flipGrad then
			flipGrad.Rotation = if goingForward then 180 else 0
		end
		if goingForward then
			sheet.AnchorPoint = Vector2.new(1, 0)
			sheet.Position = UDim2.new(0.5, -5, 0, 0)
			sheet.Size = UDim2.new(0.015, 0, 1, 0)
		else
			sheet.AnchorPoint = Vector2.new(0, 0)
			sheet.Position = UDim2.new(0.5, 5, 0, 0)
			sheet.Size = UDim2.new(0.015, 0, 1, 0)
		end

		if flipShadow then
			if goingForward then
				flipShadow.AnchorPoint = Vector2.new(1, 0)
				flipShadow.Position = UDim2.new(0.5, -5, 0, 0)
				flipShadow.Size = UDim2.new(0.5, -5, 1, 0)
			else
				flipShadow.AnchorPoint = Vector2.new(0, 0)
				flipShadow.Position = UDim2.new(0.5, 5, 0, 0)
				flipShadow.Size = UDim2.new(0.5, -5, 1, 0)
			end
			TweenService:Create(
				flipShadow,
				TweenInfo.new(halfTime, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
				{ BackgroundTransparency = 1 }
			):Play()
		end

		TweenService:Create(
			sheet,
			TweenInfo.new(halfTime, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
			{
				Size = UDim2.new(0.5, -5, 1, 0),
				BackgroundTransparency = 0.96,
			}
		):Play()

		task.wait(halfTime)
		if myToken ~= animToken then
			return
		end
		sheet.Visible = false
		if flipShadow then
			flipShadow.Visible = false
		end
		isAnimating = false
	end)
end

-- ซ่อนสมุดชั่วคราวโดยไม่เรียก onClosed (ใช้ตอนสลับไปหน้าเปิดสแตมป์ 1 ใน 3)
function NotebookController.HideTemporarily()
	animToken += 1
	isAnimating = false
	if pageFlipSheetRef then
		pageFlipSheetRef.Visible = false
	end
	if pageFlipShadowRef then
		pageFlipShadowRef.Visible = false
	end
	if screenGuiRef then
		screenGuiRef.Enabled = false
	end
end

-- แสดงสมุดกลับมาทันทีโดยไม่ต้องกางใหม่ (ใช้ตอนกดกากบาทออกจากหน้าสุ่ม)
function NotebookController.ShowImmediate()
	if not (screenGuiRef and bookShellRef and backdropRef and coverFlapRef) then
		return
	end
	animToken += 1
	isOpen = true
	isAnimating = false
	screenGuiRef.Enabled = true
	backdropRef.BackgroundTransparency = 0.36
	bookShellRef.Size = UDim2.new(0.92, 0, 0.84, 0)
	coverFlapRef.Visible = false
	if pageFlipSheetRef then
		pageFlipSheetRef.Visible = false
	end
	if pageFlipShadowRef then
		pageFlipShadowRef.Visible = false
	end
	applyPageVisibility(currentPage)
end

-- แอนิเมชันเปิดสมุดบันทึกค่อยๆ กางออกช้าๆ
function NotebookController.Open()
	if not (screenGuiRef and bookShellRef and backdropRef and coverFlapRef) then
		return
	end
	if isOpen and screenGuiRef.Enabled and not isAnimating then
		return
	end

	animToken += 1
	local myToken = animToken
	isOpen = true
	isAnimating = true

	applyPageVisibility(1)
	if pageFlipSheetRef then
		pageFlipSheetRef.Visible = false
	end
	if pageFlipShadowRef then
		pageFlipShadowRef.Visible = false
	end

	screenGuiRef.Enabled = true
	backdropRef.BackgroundTransparency = 1
	bookShellRef.Size = UDim2.new(0.46, 0, 0.74, 0)
	coverFlapRef.Visible = true
	coverFlapRef.AnchorPoint = Vector2.new(0, 0)
	coverFlapRef.Position = UDim2.fromScale(0, 0)
	coverFlapRef.Size = UDim2.fromScale(1, 1)
	coverFlapRef.BackgroundTransparency = 0

	TweenService:Create(
		backdropRef,
		TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ BackgroundTransparency = 0.34 }
	):Play()

	TweenService:Create(
		bookShellRef,
		TweenInfo.new(OPEN_DURATION, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		{ Size = UDim2.new(0.92, 0, 0.84, 0) }
	):Play()

	TweenService:Create(
		coverFlapRef,
		TweenInfo.new(OPEN_DURATION * 0.9, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut),
		{
			Size = UDim2.fromScale(0.008, 1),
			BackgroundTransparency = 0.2,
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

	if pageFlipSheetRef then
		pageFlipSheetRef.Visible = false
	end
	if pageFlipShadowRef then
		pageFlipShadowRef.Visible = false
	end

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
	bookSizeLimit.MinSize = Vector2.new(320, 320)
	bookSizeLimit.MaxSize = Vector2.new(940, 630)
	bookSizeLimit.Parent = bookShell

	local shellPad = Instance.new("UIPadding")
	shellPad.PaddingTop = UDim.new(0, 14)
	shellPad.PaddingBottom = UDim.new(0, 14)
	shellPad.PaddingLeft = UDim.new(0, 18)
	shellPad.PaddingRight = UDim.new(0, 18)
	shellPad.Parent = bookShell

	-- ชั้นความหนาปึกกระดาษด้านซ้ายและขวาของเล่มสมุด
	local leftStack = Instance.new("Frame")
	leftStack.Name = "LeftPageStack"
	leftStack.Position = UDim2.new(0, -6, 0, 5)
	leftStack.Size = UDim2.new(0, 8, 1, -10)
	leftStack.BackgroundColor3 = Color3.fromRGB(218, 206, 178)
	leftStack.BorderSizePixel = 0
	leftStack.Parent = bookShell
	makeCorner(leftStack, 4)

	local rightStack = Instance.new("Frame")
	rightStack.Name = "RightPageStack"
	rightStack.AnchorPoint = Vector2.new(1, 0)
	rightStack.Position = UDim2.new(1, 6, 0, 5)
	rightStack.Size = UDim2.new(0, 8, 1, -10)
	rightStack.BackgroundColor3 = Color3.fromRGB(218, 206, 178)
	rightStack.BorderSizePixel = 0
	rightStack.Parent = bookShell
	makeCorner(rightStack, 4)

	local pagesHost = Instance.new("Frame")
	pagesHost.Name = "PagesHost"
	pagesHost.Size = UDim2.fromScale(1, 1)
	pagesHost.BackgroundTransparency = 1
	pagesHost.ZIndex = 2
	pagesHost.Parent = bookShell

	-- สันสมุดตรงกลางพร้อมแสงเงาแบบร่องหนังสือจริง
	local spine = Instance.new("Frame")
	spine.Name = "Spine"
	spine.AnchorPoint = Vector2.new(0.5, 0)
	spine.Position = UDim2.fromScale(0.5, 0)
	spine.Size = UDim2.new(0, 12, 1, 0)
	spine.BackgroundColor3 = COLOR_SPINE
	spine.BorderSizePixel = 0
	spine.ZIndex = 4
	spine.Parent = pagesHost

	local spineGrad = Instance.new("UIGradient")
	spineGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(14, 22, 38)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(40, 54, 86)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 22, 38)),
	})
	spineGrad.Parent = spine

	-- เงาโค้งร่องสันสมุดบนหน้าซ้ายและหน้าขวา (ให้ความรู้สึกกระดาษโค้งเข้าสันเล่ม)
	local leftGutterShadow = Instance.new("Frame")
	leftGutterShadow.Name = "LeftGutterShadow"
	leftGutterShadow.AnchorPoint = Vector2.new(1, 0)
	leftGutterShadow.Position = UDim2.new(0.5, -5, 0, 0)
	leftGutterShadow.Size = UDim2.new(0, 34, 1, 0)
	leftGutterShadow.BackgroundColor3 = Color3.fromRGB(82, 64, 42)
	leftGutterShadow.BorderSizePixel = 0
	leftGutterShadow.ZIndex = 4
	leftGutterShadow.Parent = pagesHost
	local lgsGrad = Instance.new("UIGradient")
	lgsGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.65, 0.9),
		NumberSequenceKeypoint.new(1, 0.62),
	})
	lgsGrad.Parent = leftGutterShadow

	local rightGutterShadow = Instance.new("Frame")
	rightGutterShadow.Name = "RightGutterShadow"
	rightGutterShadow.AnchorPoint = Vector2.new(0, 0)
	rightGutterShadow.Position = UDim2.new(0.5, 5, 0, 0)
	rightGutterShadow.Size = UDim2.new(0, 34, 1, 0)
	rightGutterShadow.BackgroundColor3 = Color3.fromRGB(82, 64, 42)
	rightGutterShadow.BorderSizePixel = 0
	rightGutterShadow.ZIndex = 4
	rightGutterShadow.Parent = pagesHost
	local rgsGrad = Instance.new("UIGradient")
	rgsGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.62),
		NumberSequenceKeypoint.new(0.35, 0.9),
		NumberSequenceKeypoint.new(1, 1),
	})
	rgsGrad.Parent = rightGutterShadow

	-- ริบบิ้นคั่นหน้าสีแดงเลือดหมูพาดจากด้านบนสันสมุด
	local ribbonBookmark = Instance.new("Frame")
	ribbonBookmark.Name = "RibbonBookmark"
	ribbonBookmark.AnchorPoint = Vector2.new(0.5, 0)
	ribbonBookmark.Position = UDim2.new(0.5, 0, 0, -14)
	ribbonBookmark.Size = UDim2.fromOffset(18, 66)
	ribbonBookmark.BackgroundColor3 = Color3.fromRGB(164, 42, 56)
	ribbonBookmark.BorderSizePixel = 0
	ribbonBookmark.ZIndex = 6
	ribbonBookmark.Parent = pagesHost
	makeCorner(ribbonBookmark, 3)
	makeStroke(ribbonBookmark, COLOR_COVER_GOLD, 1, 0.35)

	-- =====================================================================
	-- หน้าที่ 1 (Spread 1): ซ้าย = โปรไฟล์+เหรียญตรา | ขวา = ตารางสแตมป์ 3x4
	-- =====================================================================
	local spread1 = Instance.new("Frame")
	spread1.Name = "Spread1"
	spread1.Size = UDim2.fromScale(1, 1)
	spread1.BackgroundTransparency = 1
	spread1.Visible = true
	spread1.Parent = pagesHost
	spread1Ref = spread1

	local leftPage = Instance.new("Frame")
	leftPage.Name = "LeftPage"
	leftPage.Position = UDim2.fromScale(0, 0)
	leftPage.Size = UDim2.new(0.5, -5, 1, 0)
	leftPage.BackgroundColor3 = COLOR_PAPER
	leftPage.BorderSizePixel = 0
	leftPage.Parent = spread1
	makeCorner(leftPage, 12)
	makeStroke(leftPage, COLOR_PAPER_STROKE, 1, 0.2)

	local leftPad = Instance.new("UIPadding")
	leftPad.PaddingTop = UDim.new(0, 18)
	leftPad.PaddingBottom = UDim.new(0, 14)
	leftPad.PaddingLeft = UDim.new(0, 18)
	leftPad.PaddingRight = UDim.new(0, 18)
	leftPad.Parent = leftPage

	local leftLayout = Instance.new("UIListLayout")
	leftLayout.SortOrder = Enum.SortOrder.LayoutOrder
	leftLayout.Padding = UDim.new(0, 10)
	leftLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	leftLayout.Parent = leftPage

	local profileTitle = Instance.new("TextLabel")
	profileTitle.Name = "ProfileTitle"
	profileTitle.Size = UDim2.new(1, 0, 0, 26)
	profileTitle.LayoutOrder = 1
	profileTitle.BackgroundTransparency = 1
	profileTitle.FontFace = FONT_BOLD
	profileTitle.Text = uiText.ProfileTitle
	profileTitle.TextColor3 = COLOR_INK_DARK
	profileTitle.TextSize = 21
	profileTitle.TextXAlignment = Enum.TextXAlignment.Left
	profileTitle.Parent = leftPage

	local profileBox = Instance.new("Frame")
	profileBox.Name = "ProfileBox"
	profileBox.Size = UDim2.new(1, 0, 0, 104)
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
	avatarFrame.Size = UDim2.fromOffset(74, 74)
	avatarFrame.BackgroundColor3 = COLOR_COVER
	avatarFrame.BorderSizePixel = 0
	avatarFrame.Parent = profileBox
	makeCorner(avatarFrame, 37)
	makeStroke(avatarFrame, COLOR_COVER_GOLD, 2, 0.1)

	local avatarImg = Instance.new("ImageLabel")
	avatarImg.Name = "AvatarImage"
	avatarImg.Size = UDim2.fromScale(1, 1)
	avatarImg.BackgroundTransparency = 1
	avatarImg.Image = ""
	avatarImg.Parent = avatarFrame
	makeCorner(avatarImg, 37)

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
	nameHolder.Position = UDim2.new(0, 100, 0, 12)
	nameHolder.Size = UDim2.new(1, -112, 1, -24)
	nameHolder.Parent = profileBox

	local nameLayout = Instance.new("UIListLayout")
	nameLayout.SortOrder = Enum.SortOrder.LayoutOrder
	nameLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	nameLayout.Padding = UDim.new(0, 3)
	nameLayout.Parent = nameHolder

	local displayNameLabel = Instance.new("TextLabel")
	displayNameLabel.Name = "DisplayName"
	displayNameLabel.Size = UDim2.new(1, 0, 0, 24)
	displayNameLabel.LayoutOrder = 1
	displayNameLabel.BackgroundTransparency = 1
	displayNameLabel.FontFace = FONT_BOLD
	displayNameLabel.Text = localPlayer.DisplayName
	displayNameLabel.TextColor3 = COLOR_INK_DARK
	displayNameLabel.TextScaled = true
	displayNameLabel.TextXAlignment = Enum.TextXAlignment.Left
	displayNameLabel.Parent = nameHolder
	makeTextSizeConstraint(displayNameLabel, 14, 21)

	local userNameLabel = Instance.new("TextLabel")
	userNameLabel.Name = "UserName"
	userNameLabel.Size = UDim2.new(1, 0, 0, 18)
	userNameLabel.LayoutOrder = 2
	userNameLabel.BackgroundTransparency = 1
	userNameLabel.FontFace = FONT_REGULAR
	userNameLabel.Text = "@" .. localPlayer.Name
	userNameLabel.TextColor3 = COLOR_INK_MUTED
	userNameLabel.TextSize = 13
	userNameLabel.TextTruncate = Enum.TextTruncate.AtEnd
	userNameLabel.TextXAlignment = Enum.TextXAlignment.Left
	userNameLabel.Parent = nameHolder

	local profileSubLabel = Instance.new("TextLabel")
	profileSubLabel.Name = "ProfileSubtitle"
	profileSubLabel.Size = UDim2.new(1, 0, 0, 18)
	profileSubLabel.LayoutOrder = 3
	profileSubLabel.BackgroundTransparency = 1
	profileSubLabel.FontFace = FONT_MEDIUM
	profileSubLabel.Text = uiText.ProfileSubtitle
	profileSubLabel.TextColor3 = COLOR_COVER
	profileSubLabel.TextScaled = true
	profileSubLabel.TextXAlignment = Enum.TextXAlignment.Left
	profileSubLabel.Parent = nameHolder
	makeTextSizeConstraint(profileSubLabel, 11, 14)

	local leftDivider = Instance.new("Frame")
	leftDivider.Name = "Divider"
	leftDivider.Size = UDim2.new(1, 0, 0, 1)
	leftDivider.LayoutOrder = 3
	leftDivider.BackgroundColor3 = COLOR_PAPER_STROKE
	leftDivider.BorderSizePixel = 0
	leftDivider.Parent = leftPage

	local medalsHeader = Instance.new("TextLabel")
	medalsHeader.Name = "MedalsHeader"
	medalsHeader.Size = UDim2.new(1, 0, 0, 22)
	medalsHeader.LayoutOrder = 4
	medalsHeader.BackgroundTransparency = 1
	medalsHeader.FontFace = FONT_BOLD
	medalsHeader.Text = uiText.MedalsHeader
	medalsHeader.TextColor3 = COLOR_INK_DARK
	medalsHeader.TextSize = 17
	medalsHeader.TextXAlignment = Enum.TextXAlignment.Left
	medalsHeader.Parent = leftPage

	local medalsGrid = Instance.new("Frame")
	medalsGrid.Name = "MedalsGrid"
	medalsGrid.Size = UDim2.new(1, 0, 1, -216)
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
		ring.Size = UDim2.fromOffset(50, 50)
		ring.BackgroundColor3 = COLOR_PAPER
		ring.BorderSizePixel = 0
		ring.Parent = slot
		makeCorner(ring, 25)
		makeStroke(ring, COLOR_PAPER_STROKE, 2, 0.35)

		local star = Instance.new("TextLabel")
		star.Name = "Emblem"
		star.Size = UDim2.fromScale(1, 1)
		star.BackgroundTransparency = 1
		star.FontFace = FONT_BOLD
		star.Text = "★"
		star.TextColor3 = COLOR_PAPER_STROKE
		star.TextSize = 22
		star.Parent = ring
	end

	local page1Num = Instance.new("TextLabel")
	page1Num.Name = "PageNumber"
	page1Num.Size = UDim2.new(1, 0, 0, 18)
	page1Num.LayoutOrder = 6
	page1Num.BackgroundTransparency = 1
	page1Num.FontFace = FONT_MEDIUM
	page1Num.Text = string.format(uiText.PageIndicatorFormat, 1, PAGE_COUNT)
	page1Num.TextColor3 = COLOR_INK_MUTED
	page1Num.TextSize = 12
	page1Num.TextXAlignment = Enum.TextXAlignment.Left
	page1Num.Parent = leftPage

	-- หน้าขวา (Spread 1): ตารางสแตมป์ 3x4 + ปุ่มพลิกไปหน้าสแตมป์ที่ยังไม่ได้ครอบครอง
	local rightPage = Instance.new("Frame")
	rightPage.Name = "RightPage"
	rightPage.Position = UDim2.new(0.5, 5, 0, 0)
	rightPage.Size = UDim2.new(0.5, -5, 1, 0)
	rightPage.BackgroundColor3 = COLOR_PAPER
	rightPage.BorderSizePixel = 0
	rightPage.Parent = spread1
	makeCorner(rightPage, 12)
	makeStroke(rightPage, COLOR_PAPER_STROKE, 1, 0.2)

	local rightPad = Instance.new("UIPadding")
	rightPad.PaddingTop = UDim.new(0, 18)
	rightPad.PaddingBottom = UDim.new(0, 14)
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

	local stampsGrid = Instance.new("Frame")
	stampsGrid.Name = "StampsGrid"
	stampsGrid.Position = UDim2.fromOffset(0, 36)
	stampsGrid.Size = UDim2.new(1, 0, 1, -86)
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
			plusLabel.Position = UDim2.fromScale(0.5, 0.36)
			plusLabel.Size = UDim2.fromScale(0.8, 0.5)
			plusLabel.BackgroundTransparency = 1
			plusLabel.FontFace = FONT_BOLD
			plusLabel.Text = "+"
			plusLabel.TextColor3 = COLOR_COVER
			plusLabel.TextScaled = true
			plusLabel.Parent = startSlot
			makeTextSizeConstraint(plusLabel, 22, 38)

			local hintLabel = Instance.new("TextLabel")
			hintLabel.Name = "StartHint"
			hintLabel.AnchorPoint = Vector2.new(0.5, 1)
			hintLabel.Position = UDim2.new(0.5, 0, 1, -5)
			hintLabel.Size = UDim2.new(0.92, 0, 0, 18)
			hintLabel.BackgroundTransparency = 1
			hintLabel.FontFace = FONT_BOLD
			hintLabel.Text = uiText.StartSlotHint
			hintLabel.TextColor3 = COLOR_COVER
			hintLabel.TextScaled = true
			hintLabel.Parent = startSlot
			makeTextSizeConstraint(hintLabel, 9, 13)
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
			numLabel.Size = UDim2.fromOffset(22, 14)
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
			emptyText.Size = UDim2.new(0.85, 0, 0, 16)
			emptyText.BackgroundTransparency = 1
			emptyText.FontFace = FONT_REGULAR
			emptyText.Text = uiText.EmptySlotText
			emptyText.TextColor3 = COLOR_INK_MUTED
			emptyText.TextTransparency = 0.45
			emptyText.TextScaled = true
			emptyText.Parent = emptySlot
			makeTextSizeConstraint(emptyText, 9, 12)
		end
	end

	-- ปุ่มพลิกไปหน้า 2 (ดูสแตมป์ที่ยังไม่ได้ครอบครอง)
	local nextPageBtn = createPageNavButton(
		rightPage,
		uiText.NextPageButton,
		Vector2.new(1, 1),
		UDim2.new(1, 0, 1, 0)
	)
	nextPageBtn.Name = "NextPageButton"
	nextPageBtn.Activated:Connect(function()
		flipToPage(2)
	end)

	-- =====================================================================
	-- หน้าที่ 2 (Spread 2): สมุดสแตมป์ที่ยังไม่ได้ครอบครอง (จังหวัด -> อาชีพ -> ชีวิต)
	-- =====================================================================
	local spread2 = Instance.new("Frame")
	spread2.Name = "Spread2"
	spread2.Size = UDim2.fromScale(1, 1)
	spread2.BackgroundTransparency = 1
	spread2.Visible = false
	spread2.Parent = pagesHost
	spread2Ref = spread2

	local catalog = NotebookController.BuildUnownedCatalog()
	local totalCatalogStamps = 0
	for _, provGroup in ipairs(catalog) do
		for _, jobGroup in ipairs(provGroup.jobs) do
			totalCatalogStamps += #jobGroup.stamps
		end
	end

	local catLeftPage = Instance.new("Frame")
	catLeftPage.Name = "CatalogLeftPage"
	catLeftPage.Position = UDim2.fromScale(0, 0)
	catLeftPage.Size = UDim2.new(0.5, -5, 1, 0)
	catLeftPage.BackgroundColor3 = COLOR_PAPER
	catLeftPage.BorderSizePixel = 0
	catLeftPage.Parent = spread2
	makeCorner(catLeftPage, 12)
	makeStroke(catLeftPage, COLOR_PAPER_STROKE, 1, 0.2)

	local catLeftPad = Instance.new("UIPadding")
	catLeftPad.PaddingTop = UDim.new(0, 16)
	catLeftPad.PaddingBottom = UDim.new(0, 14)
	catLeftPad.PaddingLeft = UDim.new(0, 16)
	catLeftPad.PaddingRight = UDim.new(0, 16)
	catLeftPad.Parent = catLeftPage

	local firstProvince = catalog[1]

	-- ป้ายหมวดจังหวัดที่เปิดใช้งาน (กรุงเทพฯ)
	local provBanner = Instance.new("Frame")
	provBanner.Name = "ProvinceBanner"
	provBanner.Position = UDim2.fromOffset(0, 0)
	provBanner.Size = UDim2.new(1, 0, 0, 68)
	provBanner.BackgroundColor3 = COLOR_COVER
	provBanner.BorderSizePixel = 0
	provBanner.Parent = catLeftPage
	makeCorner(provBanner, 12)
	makeStroke(provBanner, COLOR_COVER_GOLD, 1.5, 0.25)

	local bannerPad = Instance.new("UIPadding")
	bannerPad.PaddingTop = UDim.new(0, 8)
	bannerPad.PaddingBottom = UDim.new(0, 8)
	bannerPad.PaddingLeft = UDim.new(0, 12)
	bannerPad.PaddingRight = UDim.new(0, 12)
	bannerPad.Parent = provBanner

	local provTitle = Instance.new("TextLabel")
	provTitle.Name = "ProvinceTitle"
	provTitle.Position = UDim2.fromOffset(0, 0)
	provTitle.Size = UDim2.new(0.55, 0, 0, 26)
	provTitle.BackgroundTransparency = 1
	provTitle.FontFace = FONT_BOLD
	provTitle.Text = if firstProvince then firstProvince.provinceNameTh else ""
	provTitle.TextColor3 = COLOR_COVER_GOLD
	provTitle.TextScaled = true
	provTitle.TextXAlignment = Enum.TextXAlignment.Left
	provTitle.Parent = provBanner
	makeTextSizeConstraint(provTitle, 14, 22)

	local progressLabel = Instance.new("TextLabel")
	progressLabel.Name = "ProgressText"
	progressLabel.AnchorPoint = Vector2.new(1, 0)
	progressLabel.Position = UDim2.new(1, 0, 0, 4)
	progressLabel.Size = UDim2.new(0.45, 0, 0, 20)
	progressLabel.BackgroundTransparency = 1
	progressLabel.FontFace = FONT_MEDIUM
	progressLabel.Text = string.format(uiText.CatalogProgressFormat, 0, totalCatalogStamps)
	progressLabel.TextColor3 = Color3.fromRGB(224, 232, 246)
	progressLabel.TextScaled = true
	progressLabel.TextXAlignment = Enum.TextXAlignment.Right
	progressLabel.Parent = provBanner
	makeTextSizeConstraint(progressLabel, 10, 13)

	local provFlavor = Instance.new("TextLabel")
	provFlavor.Name = "ProvinceFlavor"
	provFlavor.Position = UDim2.fromOffset(0, 28)
	provFlavor.Size = UDim2.new(1, 0, 0, 24)
	provFlavor.BackgroundTransparency = 1
	provFlavor.FontFace = FONT_REGULAR
	provFlavor.Text = if firstProvince then firstProvince.flavorTh else ""
	provFlavor.TextColor3 = Color3.fromRGB(205, 215, 232)
	provFlavor.TextScaled = true
	provFlavor.TextWrapped = true
	provFlavor.TextXAlignment = Enum.TextXAlignment.Left
	provFlavor.Parent = provBanner
	makeTextSizeConstraint(provFlavor, 9, 12)

	-- พื้นที่แสดงหมวดอาชีพ 1 และ 2 บนหน้าซ้าย
	local catLeftScroll = Instance.new("ScrollingFrame")
	catLeftScroll.Name = "LeftCatalogList"
	catLeftScroll.Position = UDim2.fromOffset(0, 78)
	catLeftScroll.Size = UDim2.new(1, 0, 1, -126)
	catLeftScroll.BackgroundTransparency = 1
	catLeftScroll.BorderSizePixel = 0
	catLeftScroll.ScrollBarThickness = 4
	catLeftScroll.CanvasSize = UDim2.fromOffset(0, 0)
	catLeftScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	catLeftScroll.Parent = catLeftPage

	local catLeftListLayout = Instance.new("UIListLayout")
	catLeftListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	catLeftListLayout.Padding = UDim.new(0, 10)
	catLeftListLayout.Parent = catLeftScroll

	-- ปุ่มพลิกกลับหน้าหลัก (มุมซ้ายล่างของหน้า 2)
	local prevPageBtn = createPageNavButton(
		catLeftPage,
		uiText.PrevPageButton,
		Vector2.new(0, 1),
		UDim2.new(0, 0, 1, 0)
	)
	prevPageBtn.Name = "PrevPageButton"
	prevPageBtn.Activated:Connect(function()
		flipToPage(1)
	end)

	-- หน้าขวา (Spread 2): หัวข้อสแตมป์ที่ยังไม่ได้ครอบครอง + อาชีพที่เหลือ + จังหวัดที่จะเปิดเร็วๆ นี้
	local catRightPage = Instance.new("Frame")
	catRightPage.Name = "CatalogRightPage"
	catRightPage.Position = UDim2.new(0.5, 5, 0, 0)
	catRightPage.Size = UDim2.new(0.5, -5, 1, 0)
	catRightPage.BackgroundColor3 = COLOR_PAPER
	catRightPage.BorderSizePixel = 0
	catRightPage.Parent = spread2
	makeCorner(catRightPage, 12)
	makeStroke(catRightPage, COLOR_PAPER_STROKE, 1, 0.2)

	local catRightPad = Instance.new("UIPadding")
	catRightPad.PaddingTop = UDim.new(0, 16)
	catRightPad.PaddingBottom = UDim.new(0, 14)
	catRightPad.PaddingLeft = UDim.new(0, 16)
	catRightPad.PaddingRight = UDim.new(0, 16)
	catRightPad.Parent = catRightPage

	local catTitle = Instance.new("TextLabel")
	catTitle.Name = "CatalogTitle"
	catTitle.Position = UDim2.fromOffset(0, 0)
	catTitle.Size = UDim2.new(1, -48, 0, 28)
	catTitle.BackgroundTransparency = 1
	catTitle.FontFace = FONT_BOLD
	catTitle.Text = uiText.CatalogTitle
	catTitle.TextColor3 = COLOR_INK_DARK
	catTitle.TextScaled = true
	catTitle.TextXAlignment = Enum.TextXAlignment.Left
	catTitle.Parent = catRightPage
	makeTextSizeConstraint(catTitle, 14, 20)

	local catRightScroll = Instance.new("ScrollingFrame")
	catRightScroll.Name = "RightCatalogList"
	catRightScroll.Position = UDim2.fromOffset(0, 38)
	catRightScroll.Size = UDim2.new(1, 0, 1, -66)
	catRightScroll.BackgroundTransparency = 1
	catRightScroll.BorderSizePixel = 0
	catRightScroll.ScrollBarThickness = 4
	catRightScroll.CanvasSize = UDim2.fromOffset(0, 0)
	catRightScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	catRightScroll.Parent = catRightPage

	local catRightListLayout = Instance.new("UIListLayout")
	catRightListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	catRightListLayout.Padding = UDim.new(0, 10)
	catRightListLayout.Parent = catRightScroll

	-- แบ่งหมวดอาชีพลงหน้าซ้าย (2 อาชีพแรก) และหน้าขวา (อาชีพที่ 3 เป็นต้นไป) ให้สมดุลและอ่านสบายตา
	if firstProvince then
		for idx, jobGroup in ipairs(firstProvince.jobs) do
			if idx <= 2 then
				createJobCatalogSection(catLeftScroll, jobGroup, uiText, idx)
			else
				createJobCatalogSection(catRightScroll, jobGroup, uiText, idx)
			end
		end
	end

	-- แสดงรายชื่อจังหวัดที่จะเปิดเพิ่มในอนาคตด้านล่างของหน้าขวา
	local upcomingProvinces = NotebookController.GetUpcomingProvinces()
	if #upcomingProvinces > 0 then
		local upcomingBox = Instance.new("Frame")
		upcomingBox.Name = "UpcomingProvinces"
		upcomingBox.Size = UDim2.new(1, 0, 0, 82)
		upcomingBox.LayoutOrder = 99
		upcomingBox.BackgroundColor3 = COLOR_PAPER_CARD
		upcomingBox.BorderSizePixel = 0
		upcomingBox.Parent = catRightScroll
		makeCorner(upcomingBox, 12)
		makeStroke(upcomingBox, COLOR_PAPER_STROKE, 1, 0.3)

		local uPad = Instance.new("UIPadding")
		uPad.PaddingTop = UDim.new(0, 10)
		uPad.PaddingBottom = UDim.new(0, 10)
		uPad.PaddingLeft = UDim.new(0, 12)
		uPad.PaddingRight = UDim.new(0, 12)
		uPad.Parent = upcomingBox

		local uHeader = Instance.new("TextLabel")
		uHeader.Size = UDim2.new(1, 0, 0, 20)
		uHeader.BackgroundTransparency = 1
		uHeader.FontFace = FONT_BOLD
		uHeader.Text = uiText.UpcomingProvincesHeader
		uHeader.TextColor3 = COLOR_INK_MUTED
		uHeader.TextSize = 14
		uHeader.TextXAlignment = Enum.TextXAlignment.Left
		uHeader.Parent = upcomingBox

		local chipsRow = Instance.new("Frame")
		chipsRow.Position = UDim2.fromOffset(0, 28)
		chipsRow.Size = UDim2.new(1, 0, 0, 32)
		chipsRow.BackgroundTransparency = 1
		chipsRow.Parent = upcomingBox

		local chipsLayout = Instance.new("UIListLayout")
		chipsLayout.FillDirection = Enum.FillDirection.Horizontal
		chipsLayout.Padding = UDim.new(0, 8)
		chipsLayout.SortOrder = Enum.SortOrder.LayoutOrder
		chipsLayout.Parent = chipsRow

		for idx, provName in ipairs(upcomingProvinces) do
			local chip = Instance.new("TextLabel")
			chip.Name = "Upcoming_" .. tostring(idx)
			chip.AutomaticSize = Enum.AutomaticSize.X
			chip.Size = UDim2.fromOffset(0, 28)
			chip.LayoutOrder = idx
			chip.BackgroundColor3 = COLOR_PAPER
			chip.FontFace = FONT_MEDIUM
			chip.Text = provName
			chip.TextColor3 = COLOR_INK_MUTED
			chip.TextSize = 13
			chip.Parent = chipsRow
			makeCorner(chip, 8)
			makeStroke(chip, COLOR_PAPER_STROKE, 1, 0.25)

			local cPad = Instance.new("UIPadding")
			cPad.PaddingLeft = UDim.new(0, 10)
			cPad.PaddingRight = UDim.new(0, 10)
			cPad.Parent = chip
		end
	end

	local page2Num = Instance.new("TextLabel")
	page2Num.Name = "PageNumber"
	page2Num.AnchorPoint = Vector2.new(1, 1)
	page2Num.Position = UDim2.new(1, 0, 1, 0)
	page2Num.Size = UDim2.fromOffset(100, 18)
	page2Num.BackgroundTransparency = 1
	page2Num.FontFace = FONT_MEDIUM
	page2Num.Text = string.format(uiText.PageIndicatorFormat, 2, PAGE_COUNT)
	page2Num.TextColor3 = COLOR_INK_MUTED
	page2Num.TextSize = 12
	page2Num.TextXAlignment = Enum.TextXAlignment.Right
	page2Num.Parent = catRightPage

	-- ปุ่มกากบาทปิดสมุดบันทึกมุมขวาบน (ใช้ร่วมทุกหน้า ขนาด 44x44 รองรับมือถือ)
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
	closeButton.ZIndex = 7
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

	-- เงาพาดบนหน้ากระดาษระหว่างพลิกหน้า
	local pageFlipShadow = Instance.new("Frame")
	pageFlipShadow.Name = "PageFlipShadow"
	pageFlipShadow.BackgroundColor3 = Color3.fromRGB(36, 28, 18)
	pageFlipShadow.BackgroundTransparency = 1
	pageFlipShadow.BorderSizePixel = 0
	pageFlipShadow.ZIndex = 7
	pageFlipShadow.Visible = false
	pageFlipShadow.Parent = pagesHost
	makeCorner(pageFlipShadow, 10)
	pageFlipShadowRef = pageFlipShadow

	-- แผ่นกระดาษพร้อมไล่เฉดแสงเงาโค้งสำหรับแอนิเมชันพลิกหน้าสมุด
	local pageFlipSheet = Instance.new("Frame")
	pageFlipSheet.Name = "PageFlipSheet"
	pageFlipSheet.BackgroundColor3 = COLOR_PAPER
	pageFlipSheet.BorderSizePixel = 0
	pageFlipSheet.ZIndex = 8
	pageFlipSheet.Visible = false
	pageFlipSheet.Parent = pagesHost
	makeCorner(pageFlipSheet, 10)
	makeStroke(pageFlipSheet, COLOR_PAPER_STROKE, 1.5, 0.2)
	pageFlipSheetRef = pageFlipSheet

	local flipGrad = Instance.new("UIGradient")
	flipGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(214, 200, 172)),
		ColorSequenceKeypoint.new(0.28, Color3.fromRGB(252, 246, 232)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(238, 228, 204)),
	})
	flipGrad.Parent = pageFlipSheet
	pageFlipGradientRef = flipGrad

	-- แผ่นปกหนังสีกรมท่าพร้อมกรอบทองและตรา 2026–2046 สำหรับแอนิเมชันกางเปิด/พับปิดช้าๆ
	local coverFlap = Instance.new("Frame")
	coverFlap.Name = "CoverFlap"
	coverFlap.Position = UDim2.fromScale(0, 0)
	coverFlap.Size = UDim2.fromScale(1, 1)
	coverFlap.BackgroundColor3 = COLOR_COVER
	coverFlap.BorderSizePixel = 0
	coverFlap.ClipsDescendants = true
	coverFlap.ZIndex = 10
	coverFlap.Visible = false
	coverFlap.Parent = bookShell
	makeCorner(coverFlap, 12)
	makeStroke(coverFlap, COLOR_COVER_GOLD, 2, 0.15)
	coverFlapRef = coverFlap

	local flapGrad = Instance.new("UIGradient")
	flapGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(18, 28, 52)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(32, 48, 82)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 24, 44)),
	})
	flapGrad.Parent = coverFlap

	local flapInnerFrame = Instance.new("Frame")
	flapInnerFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	flapInnerFrame.Position = UDim2.fromScale(0.5, 0.5)
	flapInnerFrame.Size = UDim2.new(1, -36, 1, -36)
	flapInnerFrame.BackgroundTransparency = 1
	flapInnerFrame.Parent = coverFlap
	makeCorner(flapInnerFrame, 10)
	makeStroke(flapInnerFrame, COLOR_COVER_GOLD, 1.5, 0.35)

	local flapEmblem = Instance.new("TextLabel")
	flapEmblem.AnchorPoint = Vector2.new(0.5, 0.5)
	flapEmblem.Position = UDim2.fromScale(0.5, 0.5)
	flapEmblem.Size = UDim2.new(0.9, 0, 0, 64)
	flapEmblem.BackgroundTransparency = 1
	flapEmblem.FontFace = FONT_BOLD
	flapEmblem.Text = "2026 — 2046"
	flapEmblem.TextColor3 = COLOR_COVER_GOLD
	flapEmblem.TextSize = 28
	flapEmblem.Parent = flapInnerFrame
end

return NotebookController
