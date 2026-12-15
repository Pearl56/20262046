--!strict

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local AudioController = require(script.Parent:WaitForChild("AudioController") :: ModuleScript)

export type PhoneCallbacks = {
	onOpened: (() -> ())?,
	onClosed: (() -> ())?,
}

export type PhoneAppId = "Home" | "Phone" | "Chat" | "SMS" | "Settings"

local FONT_REGULAR = Font.fromEnum(Enum.Font.BuilderSans)
local FONT_MEDIUM = Font.fromEnum(Enum.Font.BuilderSansMedium)
local FONT_BOLD = Font.fromEnum(Enum.Font.BuilderSansBold)

local COLOR_BACKDROP = Color3.fromRGB(8, 12, 20)
local COLOR_SHELL = Color3.fromRGB(22, 26, 34)
local COLOR_SCREEN = Color3.fromRGB(16, 22, 36)
local COLOR_CARD = Color3.fromRGB(28, 36, 56)
local COLOR_CARD_SOFT = Color3.fromRGB(36, 46, 70)
local COLOR_ACCENT = Color3.fromRGB(245, 185, 66)
local COLOR_TEXT_MAIN = Color3.fromRGB(244, 247, 252)
local COLOR_TEXT_MUTED = Color3.fromRGB(168, 182, 206)
local COLOR_GREEN = Color3.fromRGB(42, 178, 122)
local COLOR_BLUE = Color3.fromRGB(52, 146, 224)
local COLOR_ORANGE = Color3.fromRGB(232, 148, 48)
local COLOR_SLATE = Color3.fromRGB(108, 118, 144)
local COLOR_RED = Color3.fromRGB(204, 66, 72)

local CONTACTS = {
	{ name = "แม่", relation = "ครอบครัว", lastCall = "เมื่อวาน 19:42", number = "081-xxx-2046" },
	{ name = "ป้าณี (เจ้าของหอสุขใจ)", relation = "หอพักชั้น 2", lastCall = "3 วันที่แล้ว", number = "089-xxx-1140" },
	{ name = "พี่ต้น", relation = "คนรู้จักในซอย", lastCall = "สัปดาห์ก่อน", number = "092-xxx-8831" },
}

local CHATS = {
	{
		sender = "แม่",
		time = "16:50",
		preview = "กินข้าวหรือยังลูก ช่วงนี้ฝุ่นเยอะนะ",
		messages = {
			"แม่: กินข้าวหรือยังลูก ช่วงนี้ค่าฝุ่นที่กรุงเทพฯ สูงมากเลยนะ",
			"แม่: ออกจากห้องอย่าลืมใส่หน้ากากด้วยล่ะ",
		},
	},
	{
		sender = "กลุ่มหอพักสุขใจ",
		time = "14:15",
		preview = "แจ้งปิดน้ำชั่วคราววันอาทิตย์ 10:00-12:00",
		messages = {
			"นิติหอพัก: แจ้งลูกบ้านทุกห้อง วันอาทิตย์นี้จะล้างถังน้ำดาดฟ้าเวลา 10:00–12:00 น.",
			"ห้อง 204: รับทราบครับ ขอบคุณครับ",
		},
	},
	{
		sender = "เพื่อนร่วมงาน",
		time = "เมื่อวาน",
		preview = "พรุ่งนี้เจอกันในเมืองนะ สู้ๆ!",
		messages = {
			"เพื่อน: พรุ่งนี้เจอกันในเมืองนะ รถน่าจะติดเหมือนเดิม",
			"เพื่อน: ถ้าพร้อมเริ่มวันใหม่ก็เปิดสมุดบันทึกเลย!",
		},
	},
}

local SMS_LIST = {
	{
		sender = "BKK-AIR",
		time = "15:00",
		title = "แจ้งเตือนคุณภาพอากาศ กทม.",
		body = "ค่าฝุ่น PM2.5 ในพื้นที่กรุงเทพมหานครอยู่ในระดับเริ่มมีผลกระทบต่อสุขภาพ แนะนำหลีกเลี่ยงกิจกรรมกลางแจ้งเป็นเวลานาน",
	},
	{
		sender = "หอพักสุขใจ",
		time = "เมื่อวาน",
		title = "แจ้งยอดค่าห้องเช่าประจำเดือน",
		body = "ห้อง 202 ค่าเช่า 3,800 บาท + ค่าน้ำ/ไฟ กรุณาชำระภายในวันที่ 5 ของเดือน ขอบคุณค่ะ",
	},
	{
		sender = "TH-BANK",
		time = "2 วันที่แล้ว",
		title = "สรุปยอดเงินคงเหลือ",
		body = "บัญชีออมทรัพย์ของคุณพร้อมใช้งาน สามารถตรวจสอบยอดเงินจริงได้เมื่อเริ่มงานในเมือง",
	},
}

local PhoneController = {}

local started = false
local isOpen = false
local isAnimating = false
local animToken = 0
local currentApp: PhoneAppId = "Home"

local callbacksRef: PhoneCallbacks = {}
local screenGuiRef: ScreenGui? = nil
local backdropRef: TextButton? = nil
local phoneFrameRef: Frame? = nil
local statusTimeRef: TextLabel? = nil
local statusEarphoneRef: TextLabel? = nil
local appTitleRef: TextLabel? = nil
local backBtnRef: TextButton? = nil
local appPages: { [PhoneAppId]: Frame } = {}

local musicStatusLabelRef: TextLabel? = nil
local musicToggleBtnRef: TextButton? = nil
local settingsEarphoneBtnRef: TextButton? = nil
local settingsEarphoneDescRef: TextLabel? = nil
local settingsVolFillRef: Frame? = nil
local settingsVolTextRef: TextLabel? = nil
local settingsAssetStatusRef: TextLabel? = nil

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

local function refreshAudioWidgets()
	local wearing = AudioController.IsEarphonesOn()
	local vol = AudioController.GetMasterVolume()
	local hasGuitar, hasCity = AudioController.HasLoadedAssets()

	if statusEarphoneRef then
		statusEarphoneRef.Text = if wearing then "หูฟัง: เสียบ" else "หูฟัง: ถอด"
		statusEarphoneRef.TextColor3 = if wearing then COLOR_ACCENT else COLOR_TEXT_MUTED
	end

	if musicStatusLabelRef then
		musicStatusLabelRef.Text = if wearing
			then "กำลังเล่นเพลงกีตาร์ผ่านหูฟังสาย"
			else "ถอดหูฟังแล้ว · ได้ยินเสียงรถและเมืองด้านนอก"
	end

	if musicToggleBtnRef then
		musicToggleBtnRef.Text = if wearing then "ถอดหูฟัง" else "ใส่หูฟัง"
		musicToggleBtnRef.BackgroundColor3 = if wearing then COLOR_RED else COLOR_GREEN
	end

	if settingsEarphoneBtnRef then
		settingsEarphoneBtnRef.Text = if wearing
			then "ถอดหูฟังสาย (ปิดเพลง · ฟังเสียงเมือง)"
			else "ใส่หูฟังสาย (เปิดเพลงกีตาร์)"
		settingsEarphoneBtnRef.BackgroundColor3 = if wearing then COLOR_RED else COLOR_GREEN
	end

	if settingsEarphoneDescRef then
		settingsEarphoneDescRef.Text = if wearing
			then "สถานะปัจจุบัน: ใส่หูฟังสาย — เล่นเพลง Acoustic Guitar"
			else "สถานะปัจจุบัน: ถอดหูฟังออกแล้ว — เสียงจราจรและผู้คนด้านนอก"
	end

	if settingsVolFillRef then
		settingsVolFillRef.Size = UDim2.fromScale(math.clamp(vol, 0, 1), 1)
	end
	if settingsVolTextRef then
		settingsVolTextRef.Text = string.format("%d%%", math.floor(vol * 100 + 0.5))
	end

	if settingsAssetStatusRef then
		local gTxt = if hasGuitar then "พร้อม" else "รอ Import ไฟล์ MP3"
		local cTxt = if hasCity then "พร้อม" else "รอ Import ไฟล์ MP3"
		settingsAssetStatusRef.Text = string.format("เพลงกีตาร์: %s\nเสียงเมือง: %s", gTxt, cTxt)
	end
end

local APP_TITLES: { [PhoneAppId]: string } = {
	Home = "หน้าหลัก",
	Phone = "โทร",
	Chat = "แชท",
	SMS = "SMS",
	Settings = "ตั้งค่า",
}

local function showApp(appId: PhoneAppId)
	currentApp = appId
	for id, page in pairs(appPages) do
		page.Visible = (id == appId)
	end
	if appTitleRef then
		appTitleRef.Text = APP_TITLES[appId] or "หน้าหลัก"
	end
	if backBtnRef then
		backBtnRef.Visible = (appId ~= "Home")
	end
	refreshAudioWidgets()
end

function PhoneController.IsOpen(): boolean
	return isOpen
end

function PhoneController.Open()
	if not (screenGuiRef and backdropRef and phoneFrameRef) then
		return
	end
	if isOpen and screenGuiRef.Enabled and not isAnimating then
		return
	end

	animToken += 1
	local myToken = animToken
	isOpen = true
	isAnimating = true

	showApp("Home")
	screenGuiRef.Enabled = true
	backdropRef.BackgroundTransparency = 1
	phoneFrameRef.Position = UDim2.new(0.5, 0, 1.35, 0)

	if callbacksRef.onOpened then
		callbacksRef.onOpened()
	end

	TweenService:Create(
		backdropRef,
		TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ BackgroundTransparency = 0.42 }
	):Play()
	TweenService:Create(
		phoneFrameRef,
		TweenInfo.new(0.38, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Position = UDim2.fromScale(0.5, 0.5) }
	):Play()

	task.spawn(function()
		task.wait(0.38)
		if myToken == animToken then
			isAnimating = false
		end
	end)
end

function PhoneController.Close()
	if not isOpen then
		return
	end
	if not (screenGuiRef and backdropRef and phoneFrameRef) then
		isOpen = false
		return
	end

	animToken += 1
	local myToken = animToken
	isOpen = false
	isAnimating = true

	TweenService:Create(
		backdropRef,
		TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ BackgroundTransparency = 1 }
	):Play()
	TweenService:Create(
		phoneFrameRef,
		TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Position = UDim2.new(0.5, 0, 1.35, 0) }
	):Play()

	task.spawn(function()
		task.wait(0.28)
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

function PhoneController.Start(callbacks: PhoneCallbacks?)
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

	local existing = playerGui:FindFirstChild("PhoneGui")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "PhoneGui"
	screenGui.IgnoreGuiInset = true
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 18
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

	backdrop.Activated:Connect(function()
		if not isAnimating then
			PhoneController.Close()
		end
	end)

	-- ตัวเครื่องสมาร์ทโฟนแนวตั้ง
	local phoneFrame = Instance.new("Frame")
	phoneFrame.Name = "PhoneShell"
	phoneFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	phoneFrame.Position = UDim2.fromScale(0.5, 0.5)
	phoneFrame.Size = UDim2.fromOffset(356, 610)
	phoneFrame.BackgroundColor3 = COLOR_SHELL
	phoneFrame.BorderSizePixel = 0
	phoneFrame.Parent = backdrop
	makeCorner(phoneFrame, 34)
	makeStroke(phoneFrame, Color3.fromRGB(92, 102, 124), 2.5, 0.15)
	phoneFrameRef = phoneFrame

	local phonePad = Instance.new("UIPadding")
	phonePad.PaddingTop = UDim.new(0, 12)
	phonePad.PaddingBottom = UDim.new(0, 12)
	phonePad.PaddingLeft = UDim.new(0, 12)
	phonePad.PaddingRight = UDim.new(0, 12)
	phonePad.Parent = phoneFrame

	local innerScreen = Instance.new("Frame")
	innerScreen.Name = "Screen"
	innerScreen.Size = UDim2.fromScale(1, 1)
	innerScreen.BackgroundColor3 = COLOR_SCREEN
	innerScreen.BorderSizePixel = 0
	innerScreen.ClipsDescendants = true
	innerScreen.Parent = phoneFrame
	makeCorner(innerScreen, 24)

	-- แถบสถานะด้านบนของโทรศัพท์
	local statusBar = Instance.new("Frame")
	statusBar.Name = "StatusBar"
	statusBar.Size = UDim2.new(1, 0, 0, 32)
	statusBar.BackgroundColor3 = Color3.fromRGB(12, 16, 26)
	statusBar.BorderSizePixel = 0
	statusBar.Parent = innerScreen

	local statusTime = Instance.new("TextLabel")
	statusTime.Position = UDim2.fromOffset(14, 0)
	statusTime.Size = UDim2.fromOffset(70, 32)
	statusTime.BackgroundTransparency = 1
	statusTime.FontFace = FONT_BOLD
	statusTime.Text = "17:30"
	statusTime.TextColor3 = COLOR_TEXT_MAIN
	statusTime.TextSize = 13
	statusTime.TextXAlignment = Enum.TextXAlignment.Left
	statusTime.Parent = statusBar
	statusTimeRef = statusTime

	local statusEar = Instance.new("TextLabel")
	statusEar.AnchorPoint = Vector2.new(1, 0)
	statusEar.Position = UDim2.new(1, -14, 0, 0)
	statusEar.Size = UDim2.fromOffset(140, 32)
	statusEar.BackgroundTransparency = 1
	statusEar.FontFace = FONT_MEDIUM
	statusEar.Text = "หูฟัง: เสียบ"
	statusEar.TextColor3 = COLOR_ACCENT
	statusEar.TextSize = 12
	statusEar.TextXAlignment = Enum.TextXAlignment.Right
	statusEar.Parent = statusBar
	statusEarphoneRef = statusEar

	-- แถบหัวข้อแอพ + ปุ่มย้อนกลับ + ปุ่มปิดโทรศัพท์
	local navBar = Instance.new("Frame")
	navBar.Name = "NavBar"
	navBar.Position = UDim2.fromOffset(0, 32)
	navBar.Size = UDim2.new(1, 0, 0, 48)
	navBar.BackgroundColor3 = Color3.fromRGB(20, 28, 44)
	navBar.BorderSizePixel = 0
	navBar.Parent = innerScreen

	local backBtn = Instance.new("TextButton")
	backBtn.Name = "BackButton"
	backBtn.Position = UDim2.fromOffset(8, 2)
	backBtn.Size = UDim2.fromOffset(64, 44)
	backBtn.BackgroundTransparency = 1
	backBtn.FontFace = FONT_BOLD
	backBtn.Text = "‹ กลับ"
	backBtn.TextColor3 = COLOR_ACCENT
	backBtn.TextSize = 14
	backBtn.Visible = false
	backBtn.Parent = navBar
	backBtnRef = backBtn
	backBtn.Activated:Connect(function()
		showApp("Home")
	end)

	local appTitle = Instance.new("TextLabel")
	appTitle.Name = "AppTitle"
	appTitle.Size = UDim2.fromScale(1, 1)
	appTitle.BackgroundTransparency = 1
	appTitle.FontFace = FONT_BOLD
	appTitle.Text = "หน้าหลัก"
	appTitle.TextColor3 = COLOR_TEXT_MAIN
	appTitle.TextSize = 17
	appTitle.Parent = navBar
	appTitleRef = appTitle

	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "ClosePhoneButton"
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.new(1, -6, 0.5, 0)
	closeBtn.Size = UDim2.fromOffset(44, 44)
	closeBtn.BackgroundTransparency = 1
	closeBtn.FontFace = FONT_BOLD
	closeBtn.Text = "X"
	closeBtn.TextColor3 = COLOR_TEXT_MUTED
	closeBtn.TextSize = 18
	closeBtn.Parent = navBar
	closeBtn.Activated:Connect(function()
		PhoneController.Close()
	end)

	-- พื้นที่แสดงเนื้อหาของแต่ละแอพ
	local bodyHost = Instance.new("Frame")
	bodyHost.Name = "BodyHost"
	bodyHost.Position = UDim2.fromOffset(0, 80)
	bodyHost.Size = UDim2.new(1, 0, 1, -80)
	bodyHost.BackgroundTransparency = 1
	bodyHost.Parent = innerScreen

	local function createAppPage(id: PhoneAppId): Frame
		local page = Instance.new("Frame")
		page.Name = "Page_" .. id
		page.Size = UDim2.fromScale(1, 1)
		page.BackgroundTransparency = 1
		page.Visible = (id == "Home")
		page.Parent = bodyHost

		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 14)
		pad.PaddingBottom = UDim.new(0, 14)
		pad.PaddingLeft = UDim.new(0, 14)
		pad.PaddingRight = UDim.new(0, 14)
		pad.Parent = page

		appPages[id] = page
		return page
	end

	-- ==========================================
	-- 1. หน้าหลัก (Home): เครื่องเล่นเพลง + 4 แอพ
	-- ==========================================
	local homePage = createAppPage("Home")

	local musicCard = Instance.new("Frame")
	musicCard.Name = "MusicWidget"
	musicCard.Size = UDim2.new(1, 0, 0, 128)
	musicCard.BackgroundColor3 = COLOR_CARD
	musicCard.BorderSizePixel = 0
	musicCard.Parent = homePage
	makeCorner(musicCard, 16)
	makeStroke(musicCard, COLOR_ACCENT, 1.2, 0.45)

	local mcPad = Instance.new("UIPadding")
	mcPad.PaddingTop = UDim.new(0, 12)
	mcPad.PaddingBottom = UDim.new(0, 12)
	mcPad.PaddingLeft = UDim.new(0, 14)
	mcPad.PaddingRight = UDim.new(0, 14)
	mcPad.Parent = musicCard

	local trackTitle = Instance.new("TextLabel")
	trackTitle.Size = UDim2.new(1, 0, 0, 22)
	trackTitle.BackgroundTransparency = 1
	trackTitle.FontFace = FONT_BOLD
	trackTitle.Text = "Acoustic Guitar · 2026"
	trackTitle.TextColor3 = COLOR_ACCENT
	trackTitle.TextSize = 15
	trackTitle.TextXAlignment = Enum.TextXAlignment.Left
	trackTitle.Parent = musicCard

	local musicStatus = Instance.new("TextLabel")
	musicStatus.Position = UDim2.fromOffset(0, 26)
	musicStatus.Size = UDim2.new(1, 0, 0, 20)
	musicStatus.BackgroundTransparency = 1
	musicStatus.FontFace = FONT_REGULAR
	musicStatus.Text = ""
	musicStatus.TextColor3 = COLOR_TEXT_MUTED
	musicStatus.TextSize = 12
	musicStatus.TextXAlignment = Enum.TextXAlignment.Left
	musicStatus.Parent = musicCard
	musicStatusLabelRef = musicStatus

	local musicToggle = Instance.new("TextButton")
	musicToggle.Name = "EarphoneToggleWidget"
	musicToggle.AnchorPoint = Vector2.new(0, 1)
	musicToggle.Position = UDim2.new(0, 0, 1, 0)
	musicToggle.Size = UDim2.new(1, 0, 0, 44)
	musicToggle.BackgroundColor3 = COLOR_RED
	musicToggle.BorderSizePixel = 0
	musicToggle.FontFace = FONT_BOLD
	musicToggle.Text = "ถอดหูฟัง"
	musicToggle.TextColor3 = Color3.fromRGB(255, 255, 255)
	musicToggle.TextSize = 15
	musicToggle.Parent = musicCard
	makeCorner(musicToggle, 12)
	musicToggleBtnRef = musicToggle
	musicToggle.Activated:Connect(function()
		AudioController.ToggleEarphones()
	end)

	-- ตาราง 4 แอพหลัก (โทร, แชท, SMS, ตั้งค่า)
	local appsGrid = Instance.new("Frame")
	appsGrid.Name = "AppsGrid"
	appsGrid.Position = UDim2.fromOffset(0, 148)
	appsGrid.Size = UDim2.new(1, 0, 0, 260)
	appsGrid.BackgroundTransparency = 1
	appsGrid.Parent = homePage

	local agLayout = Instance.new("UIGridLayout")
	agLayout.CellSize = UDim2.new(0.5, -8, 0, 118)
	agLayout.CellPadding = UDim2.fromOffset(14, 14)
	agLayout.SortOrder = Enum.SortOrder.LayoutOrder
	agLayout.Parent = appsGrid

	local appDefs: { { id: PhoneAppId, title: string, sub: string, badge: string, color: Color3 } } = {
		{ id = "Phone", title = "โทร", sub = "รายชื่อและประวัติ", badge = "TEL", color = COLOR_GREEN },
		{ id = "Chat", title = "แชท", sub = "3 ข้อความใหม่", badge = "CHAT", color = COLOR_BLUE },
		{ id = "SMS", title = "SMS", sub = "แจ้งเตือน กทม.", badge = "SMS", color = COLOR_ORANGE },
		{ id = "Settings", title = "ตั้งค่า", sub = "หูฟัง · เสียง", badge = "SET", color = COLOR_SLATE },
	}
	for idx, def in ipairs(appDefs) do
		local btn = Instance.new("TextButton")
		btn.Name = "AppBtn_" .. def.id
		btn.LayoutOrder = idx
		btn.BackgroundColor3 = COLOR_CARD
		btn.BorderSizePixel = 0
		btn.Text = ""
		btn.AutoButtonColor = false
		btn.Parent = appsGrid
		makeCorner(btn, 18)
		makeStroke(btn, def.color, 1.5, 0.35)

		local icon = Instance.new("TextLabel")
		icon.AnchorPoint = Vector2.new(0.5, 0)
		icon.Position = UDim2.new(0.5, 0, 0, 14)
		icon.Size = UDim2.fromOffset(52, 46)
		icon.BackgroundColor3 = def.color
		icon.BorderSizePixel = 0
		icon.FontFace = FONT_BOLD
		icon.Text = def.badge
		icon.TextColor3 = Color3.fromRGB(255, 255, 255)
		icon.TextSize = 15
		icon.Parent = btn
		makeCorner(icon, 14)

		local tLbl = Instance.new("TextLabel")
		tLbl.Position = UDim2.fromOffset(8, 66)
		tLbl.Size = UDim2.new(1, -16, 0, 22)
		tLbl.BackgroundTransparency = 1
		tLbl.FontFace = FONT_BOLD
		tLbl.Text = def.title
		tLbl.TextColor3 = COLOR_TEXT_MAIN
		tLbl.TextSize = 16
		tLbl.Parent = btn

		local sLbl = Instance.new("TextLabel")
		sLbl.Position = UDim2.fromOffset(8, 88)
		sLbl.Size = UDim2.new(1, -16, 0, 18)
		sLbl.BackgroundTransparency = 1
		sLbl.FontFace = FONT_REGULAR
		sLbl.Text = def.sub
		sLbl.TextColor3 = COLOR_TEXT_MUTED
		sLbl.TextSize = 11
		sLbl.Parent = btn

		btn.Activated:Connect(function()
			showApp(def.id)
		end)
	end

	-- ==========================================
	-- 2. แอพ โทร (Phone)
	-- ==========================================
	local phonePage = createAppPage("Phone")
	local callStatusCard = Instance.new("Frame")
	callStatusCard.Size = UDim2.new(1, 0, 0, 74)
	callStatusCard.BackgroundColor3 = COLOR_CARD_SOFT
	callStatusCard.BorderSizePixel = 0
	callStatusCard.Visible = false
	callStatusCard.Parent = phonePage
	makeCorner(callStatusCard, 14)
	makeStroke(callStatusCard, COLOR_GREEN, 1.5, 0.2)

	local callStatusLabel = Instance.new("TextLabel")
	callStatusLabel.Position = UDim2.fromOffset(12, 8)
	callStatusLabel.Size = UDim2.new(1, -100, 0, 58)
	callStatusLabel.BackgroundTransparency = 1
	callStatusLabel.FontFace = FONT_BOLD
	callStatusLabel.Text = ""
	callStatusLabel.TextColor3 = COLOR_TEXT_MAIN
	callStatusLabel.TextSize = 14
	callStatusLabel.TextWrapped = true
	callStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
	callStatusLabel.Parent = callStatusCard

	local hangupBtn = Instance.new("TextButton")
	hangupBtn.AnchorPoint = Vector2.new(1, 0.5)
	hangupBtn.Position = UDim2.new(1, -10, 0.5, 0)
	hangupBtn.Size = UDim2.fromOffset(78, 44)
	hangupBtn.BackgroundColor3 = COLOR_RED
	hangupBtn.BorderSizePixel = 0
	hangupBtn.FontFace = FONT_BOLD
	hangupBtn.Text = "วางสาย"
	hangupBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	hangupBtn.TextSize = 13
	hangupBtn.Parent = callStatusCard
	makeCorner(hangupBtn, 10)
	hangupBtn.Activated:Connect(function()
		callStatusCard.Visible = false
	end)

	local contactsList = Instance.new("ScrollingFrame")
	contactsList.Position = UDim2.fromOffset(0, 84)
	contactsList.Size = UDim2.new(1, 0, 1, -84)
	contactsList.BackgroundTransparency = 1
	contactsList.BorderSizePixel = 0
	contactsList.ScrollBarThickness = 3
	contactsList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	contactsList.CanvasSize = UDim2.fromOffset(0, 0)
	contactsList.Parent = phonePage

	local cLayout = Instance.new("UIListLayout")
	cLayout.Padding = UDim.new(0, 10)
	cLayout.SortOrder = Enum.SortOrder.LayoutOrder
	cLayout.Parent = contactsList

	for idx, contact in ipairs(CONTACTS) do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 72)
		row.LayoutOrder = idx
		row.BackgroundColor3 = COLOR_CARD
		row.BorderSizePixel = 0
		row.Parent = contactsList
		makeCorner(row, 14)

		local nameL = Instance.new("TextLabel")
		nameL.Position = UDim2.fromOffset(12, 10)
		nameL.Size = UDim2.new(1, -96, 0, 22)
		nameL.BackgroundTransparency = 1
		nameL.FontFace = FONT_BOLD
		nameL.Text = contact.name
		nameL.TextColor3 = COLOR_TEXT_MAIN
		nameL.TextSize = 15
		nameL.TextXAlignment = Enum.TextXAlignment.Left
		nameL.Parent = row

		local infoL = Instance.new("TextLabel")
		infoL.Position = UDim2.fromOffset(12, 34)
		infoL.Size = UDim2.new(1, -96, 0, 28)
		infoL.BackgroundTransparency = 1
		infoL.FontFace = FONT_REGULAR
		infoL.Text = string.format("%s · %s", contact.relation, contact.lastCall)
		infoL.TextColor3 = COLOR_TEXT_MUTED
		infoL.TextSize = 12
		infoL.TextXAlignment = Enum.TextXAlignment.Left
		infoL.Parent = row

		local callBtn = Instance.new("TextButton")
		callBtn.AnchorPoint = Vector2.new(1, 0.5)
		callBtn.Position = UDim2.new(1, -10, 0.5, 0)
		callBtn.Size = UDim2.fromOffset(68, 44)
		callBtn.BackgroundColor3 = COLOR_GREEN
		callBtn.BorderSizePixel = 0
		callBtn.FontFace = FONT_BOLD
		callBtn.Text = "โทร"
		callBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		callBtn.TextSize = 14
		callBtn.Parent = row
		makeCorner(callBtn, 10)
		callBtn.Activated:Connect(function()
			callStatusLabel.Text = string.format("กำลังต่อสายถึง %s\n(%s · ไม่มีผู้รับสาย)", contact.name, contact.number)
			callStatusCard.Visible = true
		end)
	end

	-- ==========================================
	-- 3. แอพ แชท (Chat)
	-- ==========================================
	local chatPage = createAppPage("Chat")
	local chatDetailBox = Instance.new("Frame")
	chatDetailBox.Size = UDim2.new(1, 0, 0, 126)
	chatDetailBox.BackgroundColor3 = COLOR_CARD_SOFT
	chatDetailBox.BorderSizePixel = 0
	chatDetailBox.Parent = chatPage
	makeCorner(chatDetailBox, 14)
	makeStroke(chatDetailBox, COLOR_BLUE, 1.2, 0.35)

	local chatDetailLabel = Instance.new("TextLabel")
	chatDetailLabel.Position = UDim2.fromOffset(12, 10)
	chatDetailLabel.Size = UDim2.new(1, -24, 1, -20)
	chatDetailLabel.BackgroundTransparency = 1
	chatDetailLabel.FontFace = FONT_REGULAR
	chatDetailLabel.Text = table.concat(CHATS[1].messages, "\n\n")
	chatDetailLabel.TextColor3 = COLOR_TEXT_MAIN
	chatDetailLabel.TextSize = 13
	chatDetailLabel.TextWrapped = true
	chatDetailLabel.TextXAlignment = Enum.TextXAlignment.Left
	chatDetailLabel.TextYAlignment = Enum.TextYAlignment.Top
	chatDetailLabel.Parent = chatDetailBox

	local chatList = Instance.new("ScrollingFrame")
	chatList.Position = UDim2.fromOffset(0, 138)
	chatList.Size = UDim2.new(1, 0, 1, -138)
	chatList.BackgroundTransparency = 1
	chatList.BorderSizePixel = 0
	chatList.ScrollBarThickness = 3
	chatList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	chatList.CanvasSize = UDim2.fromOffset(0, 0)
	chatList.Parent = chatPage

	local chLayout = Instance.new("UIListLayout")
	chLayout.Padding = UDim.new(0, 10)
	chLayout.SortOrder = Enum.SortOrder.LayoutOrder
	chLayout.Parent = chatList

	for idx, chat in ipairs(CHATS) do
		local item = Instance.new("TextButton")
		item.Size = UDim2.new(1, 0, 0, 68)
		item.LayoutOrder = idx
		item.BackgroundColor3 = COLOR_CARD
		item.BorderSizePixel = 0
		item.Text = ""
		item.AutoButtonColor = false
		item.Parent = chatList
		makeCorner(item, 14)

		local head = Instance.new("TextLabel")
		head.Position = UDim2.fromOffset(12, 10)
		head.Size = UDim2.new(1, -70, 0, 20)
		head.BackgroundTransparency = 1
		head.FontFace = FONT_BOLD
		head.Text = chat.sender
		head.TextColor3 = COLOR_TEXT_MAIN
		head.TextSize = 14
		head.TextXAlignment = Enum.TextXAlignment.Left
		head.Parent = item

		local tm = Instance.new("TextLabel")
		tm.AnchorPoint = Vector2.new(1, 0)
		tm.Position = UDim2.new(1, -12, 0, 10)
		tm.Size = UDim2.fromOffset(54, 20)
		tm.BackgroundTransparency = 1
		tm.FontFace = FONT_REGULAR
		tm.Text = chat.time
		tm.TextColor3 = COLOR_TEXT_MUTED
		tm.TextSize = 11
		tm.TextXAlignment = Enum.TextXAlignment.Right
		tm.Parent = item

		local prev = Instance.new("TextLabel")
		prev.Position = UDim2.fromOffset(12, 34)
		prev.Size = UDim2.new(1, -24, 0, 24)
		prev.BackgroundTransparency = 1
		prev.FontFace = FONT_REGULAR
		prev.Text = chat.preview
		prev.TextColor3 = COLOR_TEXT_MUTED
		prev.TextSize = 12
		prev.TextTruncate = Enum.TextTruncate.AtEnd
		prev.TextXAlignment = Enum.TextXAlignment.Left
		prev.Parent = item

		item.Activated:Connect(function()
			chatDetailLabel.Text = table.concat(chat.messages, "\n\n")
		end)
	end

	-- ==========================================
	-- 4. แอพ SMS
	-- ==========================================
	local smsPage = createAppPage("SMS")
	local smsList = Instance.new("ScrollingFrame")
	smsList.Size = UDim2.fromScale(1, 1)
	smsList.BackgroundTransparency = 1
	smsList.BorderSizePixel = 0
	smsList.ScrollBarThickness = 3
	smsList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	smsList.CanvasSize = UDim2.fromOffset(0, 0)
	smsList.Parent = smsPage

	local smsLayout = Instance.new("UIListLayout")
	smsLayout.Padding = UDim.new(0, 10)
	smsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	smsLayout.Parent = smsList

	for idx, sms in ipairs(SMS_LIST) do
		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, 0, 0, 114)
		card.LayoutOrder = idx
		card.BackgroundColor3 = COLOR_CARD
		card.BorderSizePixel = 0
		card.Parent = smsList
		makeCorner(card, 14)
		makeStroke(card, COLOR_ORANGE, 1, 0.45)

		local sender = Instance.new("TextLabel")
		sender.Position = UDim2.fromOffset(12, 10)
		sender.Size = UDim2.new(1, -76, 0, 18)
		sender.BackgroundTransparency = 1
		sender.FontFace = FONT_BOLD
		sender.Text = sms.sender .. " · " .. sms.title
		sender.TextColor3 = COLOR_ACCENT
		sender.TextSize = 13
		sender.TextXAlignment = Enum.TextXAlignment.Left
		sender.Parent = card

		local tm = Instance.new("TextLabel")
		tm.AnchorPoint = Vector2.new(1, 0)
		tm.Position = UDim2.new(1, -12, 0, 10)
		tm.Size = UDim2.fromOffset(60, 18)
		tm.BackgroundTransparency = 1
		tm.FontFace = FONT_REGULAR
		tm.Text = sms.time
		tm.TextColor3 = COLOR_TEXT_MUTED
		tm.TextSize = 11
		tm.TextXAlignment = Enum.TextXAlignment.Right
		tm.Parent = card

		local body = Instance.new("TextLabel")
		body.Position = UDim2.fromOffset(12, 34)
		body.Size = UDim2.new(1, -24, 1, -44)
		body.BackgroundTransparency = 1
		body.FontFace = FONT_REGULAR
		body.Text = sms.body
		body.TextColor3 = COLOR_TEXT_MAIN
		body.TextSize = 12
		body.TextWrapped = true
		body.TextXAlignment = Enum.TextXAlignment.Left
		body.TextYAlignment = Enum.TextYAlignment.Top
		body.Parent = card
	end

	-- ==========================================
	-- 5. แอพ ตั้งค่า (Settings: หูฟังสาย / เสียง)
	-- ==========================================
	local settingsPage = createAppPage("Settings")
	local setLayout = Instance.new("UIListLayout")
	setLayout.Padding = UDim.new(0, 14)
	setLayout.SortOrder = Enum.SortOrder.LayoutOrder
	setLayout.Parent = settingsPage

	local earCard = Instance.new("Frame")
	earCard.Size = UDim2.new(1, 0, 0, 134)
	earCard.LayoutOrder = 1
	earCard.BackgroundColor3 = COLOR_CARD
	earCard.BorderSizePixel = 0
	earCard.Parent = settingsPage
	makeCorner(earCard, 16)
	makeStroke(earCard, COLOR_ACCENT, 1.2, 0.4)

	local earPad = Instance.new("UIPadding")
	earPad.PaddingTop = UDim.new(0, 12)
	earPad.PaddingBottom = UDim.new(0, 12)
	earPad.PaddingLeft = UDim.new(0, 14)
	earPad.PaddingRight = UDim.new(0, 14)
	earPad.Parent = earCard

	local earTitle = Instance.new("TextLabel")
	earTitle.Size = UDim2.new(1, 0, 0, 22)
	earTitle.BackgroundTransparency = 1
	earTitle.FontFace = FONT_BOLD
	earTitle.Text = "หูฟังสายและเสียงบรรยากาศ"
	earTitle.TextColor3 = COLOR_TEXT_MAIN
	earTitle.TextSize = 15
	earTitle.TextXAlignment = Enum.TextXAlignment.Left
	earTitle.Parent = earCard

	local earDesc = Instance.new("TextLabel")
	earDesc.Position = UDim2.fromOffset(0, 26)
	earDesc.Size = UDim2.new(1, 0, 0, 32)
	earDesc.BackgroundTransparency = 1
	earDesc.FontFace = FONT_REGULAR
	earDesc.Text = ""
	earDesc.TextColor3 = COLOR_TEXT_MUTED
	earDesc.TextSize = 12
	earDesc.TextWrapped = true
	earDesc.TextXAlignment = Enum.TextXAlignment.Left
	earDesc.Parent = earCard
	settingsEarphoneDescRef = earDesc

	local earToggleBtn = Instance.new("TextButton")
	earToggleBtn.AnchorPoint = Vector2.new(0, 1)
	earToggleBtn.Position = UDim2.new(0, 0, 1, 0)
	earToggleBtn.Size = UDim2.new(1, 0, 0, 44)
	earToggleBtn.BackgroundColor3 = COLOR_RED
	earToggleBtn.BorderSizePixel = 0
	earToggleBtn.FontFace = FONT_BOLD
	earToggleBtn.Text = ""
	earToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	earToggleBtn.TextSize = 13
	earToggleBtn.Parent = earCard
	makeCorner(earToggleBtn, 12)
	settingsEarphoneBtnRef = earToggleBtn
	earToggleBtn.Activated:Connect(function()
		AudioController.ToggleEarphones()
	end)

	-- การ์ดปรับระดับเสียงหลัก
	local volCard = Instance.new("Frame")
	volCard.Size = UDim2.new(1, 0, 0, 108)
	volCard.LayoutOrder = 2
	volCard.BackgroundColor3 = COLOR_CARD
	volCard.BorderSizePixel = 0
	volCard.Parent = settingsPage
	makeCorner(volCard, 16)

	local volPad = Instance.new("UIPadding")
	volPad.PaddingTop = UDim.new(0, 12)
	volPad.PaddingBottom = UDim.new(0, 12)
	volPad.PaddingLeft = UDim.new(0, 14)
	volPad.PaddingRight = UDim.new(0, 14)
	volPad.Parent = volCard

	local volHeader = Instance.new("TextLabel")
	volHeader.Size = UDim2.new(0.7, 0, 0, 22)
	volHeader.BackgroundTransparency = 1
	volHeader.FontFace = FONT_BOLD
	volHeader.Text = "ระดับเสียงหลัก"
	volHeader.TextColor3 = COLOR_TEXT_MAIN
	volHeader.TextSize = 15
	volHeader.TextXAlignment = Enum.TextXAlignment.Left
	volHeader.Parent = volCard

	local volPct = Instance.new("TextLabel")
	volPct.AnchorPoint = Vector2.new(1, 0)
	volPct.Position = UDim2.new(1, 0, 0, 0)
	volPct.Size = UDim2.fromOffset(64, 22)
	volPct.BackgroundTransparency = 1
	volPct.FontFace = FONT_BOLD
	volPct.Text = "100%"
	volPct.TextColor3 = COLOR_ACCENT
	volPct.TextSize = 14
	volPct.TextXAlignment = Enum.TextXAlignment.Right
	volPct.Parent = volCard
	settingsVolTextRef = volPct

	local volBarBg = Instance.new("Frame")
	volBarBg.Position = UDim2.fromOffset(0, 30)
	volBarBg.Size = UDim2.new(1, 0, 0, 10)
	volBarBg.BackgroundColor3 = COLOR_SHELL
	volBarBg.BorderSizePixel = 0
	volBarBg.Parent = volCard
	makeCorner(volBarBg, 5)

	local volFill = Instance.new("Frame")
	volFill.Size = UDim2.fromScale(1, 1)
	volFill.BackgroundColor3 = COLOR_ACCENT
	volFill.BorderSizePixel = 0
	volFill.Parent = volBarBg
	makeCorner(volFill, 5)
	settingsVolFillRef = volFill

	local volDown = Instance.new("TextButton")
	volDown.AnchorPoint = Vector2.new(0, 1)
	volDown.Position = UDim2.new(0, 0, 1, 0)
	volDown.Size = UDim2.new(0.48, 0, 0, 40)
	volDown.BackgroundColor3 = COLOR_CARD_SOFT
	volDown.BorderSizePixel = 0
	volDown.FontFace = FONT_BOLD
	volDown.Text = "− ลดเสียง"
	volDown.TextColor3 = COLOR_TEXT_MAIN
	volDown.TextSize = 14
	volDown.Parent = volCard
	makeCorner(volDown, 10)
	volDown.Activated:Connect(function()
		AudioController.SetMasterVolume(AudioController.GetMasterVolume() - 0.2)
	end)

	local volUp = Instance.new("TextButton")
	volUp.AnchorPoint = Vector2.new(1, 1)
	volUp.Position = UDim2.new(1, 0, 1, 0)
	volUp.Size = UDim2.new(0.48, 0, 0, 40)
	volUp.BackgroundColor3 = COLOR_CARD_SOFT
	volUp.BorderSizePixel = 0
	volUp.FontFace = FONT_BOLD
	volUp.Text = "+ เพิ่มเสียง"
	volUp.TextColor3 = COLOR_TEXT_MAIN
	volUp.TextSize = 14
	volUp.Parent = volCard
	makeCorner(volUp, 10)
	volUp.Activated:Connect(function()
		AudioController.SetMasterVolume(AudioController.GetMasterVolume() + 0.2)
	end)

	-- สถานะไฟล์เสียง
	local assetBox = Instance.new("Frame")
	assetBox.Size = UDim2.new(1, 0, 0, 74)
	assetBox.LayoutOrder = 3
	assetBox.BackgroundColor3 = COLOR_CARD
	assetBox.BorderSizePixel = 0
	assetBox.Parent = settingsPage
	makeCorner(assetBox, 14)

	local assetLbl = Instance.new("TextLabel")
	assetLbl.Position = UDim2.fromOffset(12, 10)
	assetLbl.Size = UDim2.new(1, -24, 1, -20)
	assetLbl.BackgroundTransparency = 1
	assetLbl.FontFace = FONT_REGULAR
	assetLbl.Text = ""
	assetLbl.TextColor3 = COLOR_TEXT_MUTED
	assetLbl.TextSize = 12
	assetLbl.TextWrapped = true
	assetLbl.TextXAlignment = Enum.TextXAlignment.Left
	assetLbl.Parent = assetBox
	settingsAssetStatusRef = assetLbl

	-- อัปเดตเวลาบนแถบสถานะโทรศัพท์ทุกวินาที
	task.spawn(function()
		while screenGui.Parent ~= nil do
			if statusTimeRef then
				local t = os.date("*t")
				if t then
					statusTimeRef.Text = string.format("%02d:%02d", t.hour, t.min)
				end
			end
			task.wait(1)
		end
	end)

	AudioController.OnStateChanged(function()
		refreshAudioWidgets()
	end)
	refreshAudioWidgets()
end

return PhoneController
