--!strict

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

export type AudioStateListener = (earphonesOn: boolean, masterVolume: number) -> ()

local FONT_MEDIUM = Font.fromEnum(Enum.Font.BuilderSansMedium)
local FONT_BOLD = Font.fromEnum(Enum.Font.BuilderSansBold)

local COLOR_EARBUD = Color3.fromRGB(242, 244, 248)
local COLOR_EARBUD_TIP = Color3.fromRGB(54, 60, 72)
local COLOR_CABLE = Color3.fromRGB(228, 232, 238)
local COLOR_PANEL = Color3.fromRGB(18, 24, 38)
local COLOR_ACCENT = Color3.fromRGB(245, 185, 66)
local COLOR_TEXT = Color3.fromRGB(244, 247, 252)

local GUITAR_VOLUME_ON = 0.65
local CITY_VOLUME_MUFFLED = 0.04
local CITY_VOLUME_OPEN = 0.80
local CROSSFADE_TIME = 0.85
local EARPHONE_ANIM_TIME = 0.56

local AudioController = {}

local started = false
local earphonesOn = true
local masterVolume = 1.0
local animToken = 0
local listeners: { AudioStateListener } = {}

local guitarPlayerRef: AudioPlayer? = nil
local cityPlayerRef: AudioPlayer? = nil
local quickPillGuiRef: ScreenGui? = nil
local quickPillBtnRef: TextButton? = nil
local quickPillStrokeRef: UIStroke? = nil

local animGuiRef: ScreenGui? = nil
local leftBudRef: Frame? = nil
local rightBudRef: Frame? = nil
local statusBannerRef: Frame? = nil
local statusTextRef: TextLabel? = nil

-- ฟังก์ชันล้วนคำนวณระดับเสียงเพลงกีตาร์และเสียงเมืองตามสถานะหูฟัง (ทดสอบได้โดยไม่ใช้ Player จริง)
function AudioController.GetTargetVolumes(isWearingEarphones: boolean, volumeScale: number): (number, number)
	local clamped = math.clamp(volumeScale, 0, 1)
	if isWearingEarphones then
		return GUITAR_VOLUME_ON * clamped, CITY_VOLUME_MUFFLED * clamped
	else
		return 0, CITY_VOLUME_OPEN * clamped
	end
end

function AudioController.IsEarphonesOn(): boolean
	return earphonesOn
end

function AudioController.GetMasterVolume(): number
	return masterVolume
end

function AudioController.HasLoadedAssets(): (boolean, boolean)
	local hasGuitar = guitarPlayerRef ~= nil and guitarPlayerRef.Asset ~= ""
	local hasCity = cityPlayerRef ~= nil and cityPlayerRef.Asset ~= ""
	return hasGuitar, hasCity
end

function AudioController.OnStateChanged(listener: AudioStateListener)
	table.insert(listeners, listener)
end

local function notifyListeners()
	for _, fn in ipairs(listeners) do
		fn(earphonesOn, masterVolume)
	end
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

-- สร้างรูปทรงหูฟังสาย 1 ข้าง (ซ้าย/ขวา) สำหรับแอนิเมชันถอด/ใส่มุมมองบุคคลที่ 1
local function createEarbudWidget(parent: Instance, isLeft: boolean): Frame
	local holder = Instance.new("Frame")
	holder.Name = if isLeft then "LeftEarbud" else "RightEarbud"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Size = UDim2.fromOffset(110, 320)
	holder.BackgroundTransparency = 1
	holder.Visible = false
	holder.Parent = parent

	-- สายหูฟังยาวห้อยลงด้านล่าง
	local cable = Instance.new("Frame")
	cable.Name = "WireCable"
	cable.AnchorPoint = Vector2.new(0.5, 0)
	cable.Position = UDim2.new(0.5, if isLeft then -6 else 6, 0, 74)
	cable.Size = UDim2.fromOffset(7, 250)
	cable.BackgroundColor3 = COLOR_CABLE
	cable.BorderSizePixel = 0
	cable.Rotation = if isLeft then 6 else -6
	cable.Parent = holder
	makeCorner(cable, 4)
	makeStroke(cable, Color3.fromRGB(145, 152, 166), 1, 0.35)

	-- ก้านหูฟัง
	local stem = Instance.new("Frame")
	stem.Name = "Stem"
	stem.AnchorPoint = Vector2.new(0.5, 0)
	stem.Position = UDim2.new(0.5, if isLeft then -2 else 2, 0, 42)
	stem.Size = UDim2.fromOffset(18, 42)
	stem.BackgroundColor3 = COLOR_EARBUD
	stem.BorderSizePixel = 0
	stem.Parent = holder
	makeCorner(stem, 9)
	makeStroke(stem, Color3.fromRGB(165, 172, 188), 1.5, 0.25)

	-- ตัวบอดี้เอียร์บัด
	local body = Instance.new("Frame")
	body.Name = "BudBody"
	body.AnchorPoint = Vector2.new(0.5, 0)
	body.Position = UDim2.new(0.5, if isLeft then 4 else -4, 0, 12)
	body.Size = UDim2.fromOffset(48, 38)
	body.BackgroundColor3 = COLOR_EARBUD
	body.BorderSizePixel = 0
	body.Parent = holder
	makeCorner(body, 18)
	makeStroke(body, Color3.fromRGB(165, 172, 188), 1.5, 0.2)

	-- จุกยางซิลิโคนหันเข้าหาหู
	local tip = Instance.new("Frame")
	tip.Name = "SiliconeTip"
	tip.AnchorPoint = Vector2.new(0.5, 0.5)
	tip.Position = UDim2.new(if isLeft then 0.08 else 0.92, 0, 0.45, 0)
	tip.Size = UDim2.fromOffset(22, 26)
	tip.BackgroundColor3 = COLOR_EARBUD_TIP
	tip.BorderSizePixel = 0
	tip.Parent = body
	makeCorner(tip, 11)

	-- ป้าย L / R เล็กๆ บนตัวหูฟัง
	local lr = Instance.new("TextLabel")
	lr.Size = UDim2.fromScale(1, 1)
	lr.BackgroundTransparency = 1
	lr.FontFace = FONT_BOLD
	lr.Text = if isLeft then "L" else "R"
	lr.TextColor3 = Color3.fromRGB(88, 96, 112)
	lr.TextSize = 14
	lr.Parent = body

	return holder
end

-- สลับแสดงหูฟัง 3 มิติที่วางพักบนโต๊ะ (แสดงเมื่อถอดออก ซ่อนเมื่อใส่อยู่)
local function syncDeskEarphonesModel(wearing: boolean)
	local lobby = Workspace:FindFirstChild("Lobby")
	local desk = if lobby then lobby:FindFirstChild("Desk") else nil
	local epModel = if desk then desk:FindFirstChild("EarphonesOnDesk") else nil
	if not epModel then
		return
	end
	local targetTrans = if wearing then 1 else 0
	for _, d in ipairs(epModel:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CastShadow = not wearing
			TweenService:Create(
				d,
				TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Transparency = targetTrans }
			):Play()
		end
	end
end

local function ensurePlayingIfAssetSet(player: AudioPlayer?)
	if player and player.Asset ~= "" and not player.IsPlaying then
		pcall(function()
			player:Play()
		end)
	end
end

-- เฟดระดับเสียงเพลงกีตาร์และเสียงเมืองด้านนอกอย่างนุ่มนวล
local function applyAudioCrossfade(duration: number)
	local targetGuitar, targetCity = AudioController.GetTargetVolumes(earphonesOn, masterVolume)

	if guitarPlayerRef then
		ensurePlayingIfAssetSet(guitarPlayerRef)
		TweenService:Create(
			guitarPlayerRef,
			TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
			{ Volume = targetGuitar }
		):Play()
	end

	if cityPlayerRef then
		ensurePlayingIfAssetSet(cityPlayerRef)
		TweenService:Create(
			cityPlayerRef,
			TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
			{ Volume = targetCity }
		):Play()
	end
end

local function refreshQuickPillVisual()
	if not quickPillBtnRef then
		return
	end
	if earphonesOn then
		quickPillBtnRef.Text = "ถอดหูฟังสาย (ปิดเพลง)"
		if quickPillStrokeRef then
			quickPillStrokeRef.Color = COLOR_ACCENT
		end
	else
		quickPillBtnRef.Text = "ใส่หูฟังสาย (เปิดเพลง)"
		if quickPillStrokeRef then
			quickPillStrokeRef.Color = Color3.fromRGB(110, 168, 224)
		end
	end
end

-- เล่นแอนิเมชันถอด/ใส่หูฟังสายมุมมองบุคคลที่ 1
local function playEarphoneAnimation(puttingOn: boolean)
	local animGui = animGuiRef
	local leftBud = leftBudRef
	local rightBud = rightBudRef
	local banner = statusBannerRef
	local label = statusTextRef
	if not (animGui and leftBud and rightBud and banner and label) then
		return
	end

	animToken += 1
	local myToken = animToken

	animGui.Enabled = true
	leftBud.Visible = true
	rightBud.Visible = true
	banner.Visible = true
	banner.BackgroundTransparency = 0.14
	label.TextTransparency = 0

	if puttingOn then
		label.Text = "ใส่หูฟังสายแล้ว — กำลังฟังเพลงกีตาร์"
		-- เริ่มจากด้านล่างแล้วค่อยๆ ยกใส่เข้าข้างหูซ้าย–ขวา
		leftBud.Position = UDim2.new(0.18, 0, 1.18, 0)
		leftBud.Rotation = 26
		rightBud.Position = UDim2.new(0.82, 0, 1.18, 0)
		rightBud.Rotation = -26

		local infoIn = TweenInfo.new(EARPHONE_ANIM_TIME, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		TweenService:Create(leftBud, infoIn, { Position = UDim2.new(0.03, 0, 0.56, 0), Rotation = 4 }):Play()
		TweenService:Create(rightBud, infoIn, { Position = UDim2.new(0.97, 0, 0.56, 0), Rotation = -4 }):Play()
	else
		label.Text = "ถอดหูฟังสายแล้ว — ได้ยินเสียงรถและผู้คนด้านนอก"
		-- เริ่มจากขอบข้างหูซ้าย–ขวาแล้วดึงออกพร้อมหย่อนสายลงวางบนโต๊ะ
		leftBud.Position = UDim2.new(0.03, 0, 0.54, 0)
		leftBud.Rotation = 4
		rightBud.Position = UDim2.new(0.97, 0, 0.54, 0)
		rightBud.Rotation = -4

		local infoOut = TweenInfo.new(EARPHONE_ANIM_TIME, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
		TweenService:Create(leftBud, infoOut, { Position = UDim2.new(0.24, 0, 1.24, 0), Rotation = 32 }):Play()
		TweenService:Create(rightBud, infoOut, { Position = UDim2.new(0.76, 0, 1.24, 0), Rotation = -32 }):Play()
	end

	task.spawn(function()
		task.wait(EARPHONE_ANIM_TIME + 0.18)
		if myToken ~= animToken then
			return
		end
		if puttingOn then
			-- ดึงเข้าขอบจอให้พ้นสายตาเหมือนใส่เข้าหูแล้ว
			TweenService:Create(leftBud, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(-0.08, 0, 0.54, 0) }):Play()
			TweenService:Create(rightBud, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(1.08, 0, 0.54, 0) }):Play()
			task.wait(0.26)
			if myToken ~= animToken then
				return
			end
		end
		leftBud.Visible = false
		rightBud.Visible = false

		task.wait(1.6)
		if myToken ~= animToken then
			return
		end
		TweenService:Create(banner, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(label, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextTransparency = 1 }):Play()
		task.wait(0.36)
		if myToken ~= animToken then
			return
		end
		banner.Visible = false
		animGui.Enabled = false
	end)
end

function AudioController.SetEarphonesOn(enabled: boolean)
	if earphonesOn == enabled then
		return
	end
	earphonesOn = enabled
	refreshQuickPillVisual()
	syncDeskEarphonesModel(earphonesOn)
	playEarphoneAnimation(earphonesOn)
	applyAudioCrossfade(CROSSFADE_TIME)
	notifyListeners()
end

function AudioController.ToggleEarphones()
	AudioController.SetEarphonesOn(not earphonesOn)
end

function AudioController.SetMasterVolume(volume: number)
	masterVolume = math.clamp(volume, 0, 1)
	applyAudioCrossfade(0.25)
	notifyListeners()
end

function AudioController.SetQuickButtonVisible(visible: boolean)
	if quickPillGuiRef then
		quickPillGuiRef.Enabled = visible
	end
end

function AudioController.Start()
	if started then
		return
	end
	started = true

	local localPlayer = Players.LocalPlayer
	local playerGui = localPlayer:WaitForChild("PlayerGui")

	-- เชื่อมต่อ AudioPlayer จาก SoundService.LobbyAudio
	local audioFolder = SoundService:FindFirstChild("LobbyAudio")
	if audioFolder then
		local g = audioFolder:FindFirstChild("GuitarMusic")
		if g and g:IsA("AudioPlayer") then
			guitarPlayerRef = g
		end
		local c = audioFolder:FindFirstChild("CityAmbience")
		if c and c:IsA("AudioPlayer") then
			cityPlayerRef = c
		end
	end

	-- สร้าง UI แอนิเมชันถอด/ใส่หูฟังสาย
	local existingAnim = playerGui:FindFirstChild("EarphoneAnimGui")
	if existingAnim then
		existingAnim:Destroy()
	end

	local animGui = Instance.new("ScreenGui")
	animGui.Name = "EarphoneAnimGui"
	animGui.IgnoreGuiInset = true
	animGui.ResetOnSpawn = false
	animGui.DisplayOrder = 28
	animGui.Enabled = false
	animGui.Parent = playerGui
	animGuiRef = animGui

	leftBudRef = createEarbudWidget(animGui, true)
	rightBudRef = createEarbudWidget(animGui, false)

	local banner = Instance.new("Frame")
	banner.Name = "EarphoneStatusBanner"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, 24)
	banner.Size = UDim2.fromOffset(380, 44)
	banner.BackgroundColor3 = COLOR_PANEL
	banner.BackgroundTransparency = 0.14
	banner.BorderSizePixel = 0
	banner.Visible = false
	banner.Parent = animGui
	makeCorner(banner, 22)
	makeStroke(banner, COLOR_ACCENT, 1.5, 0.25)
	statusBannerRef = banner

	local statusLabel = Instance.new("TextLabel")
	statusLabel.Name = "StatusText"
	statusLabel.Size = UDim2.new(1, -24, 1, 0)
	statusLabel.Position = UDim2.fromOffset(12, 0)
	statusLabel.BackgroundTransparency = 1
	statusLabel.FontFace = FONT_BOLD
	statusLabel.Text = ""
	statusLabel.TextColor3 = COLOR_TEXT
	statusLabel.TextSize = 14
	statusLabel.Parent = banner
	statusTextRef = statusLabel

	-- ปุ่มลัดมุมขวาล่างสำหรับถอด/ใส่หูฟังสายได้ทันทีจากห้องล็อบบี้
	local existingPill = playerGui:FindFirstChild("EarphoneQuickGui")
	if existingPill then
		existingPill:Destroy()
	end

	local pillGui = Instance.new("ScreenGui")
	pillGui.Name = "EarphoneQuickGui"
	pillGui.IgnoreGuiInset = true
	pillGui.ResetOnSpawn = false
	pillGui.DisplayOrder = 11
	pillGui.Enabled = true
	pillGui.Parent = playerGui
	quickPillGuiRef = pillGui

	local pillBtn = Instance.new("TextButton")
	pillBtn.Name = "EarphoneToggleButton"
	pillBtn.AnchorPoint = Vector2.new(1, 1)
	pillBtn.Position = UDim2.new(1, -18, 1, -18)
	pillBtn.Size = UDim2.fromOffset(184, 44)
	pillBtn.BackgroundColor3 = COLOR_PANEL
	pillBtn.BackgroundTransparency = 0.25
	pillBtn.BorderSizePixel = 0
	pillBtn.FontFace = FONT_MEDIUM
	pillBtn.Text = ""
	pillBtn.TextColor3 = COLOR_TEXT
	pillBtn.TextSize = 14
	pillBtn.AutoButtonColor = false
	pillBtn.Parent = pillGui
	makeCorner(pillBtn, 22)
	quickPillStrokeRef = makeStroke(pillBtn, COLOR_ACCENT, 1.4, 0.25)
	quickPillBtnRef = pillBtn

	pillBtn.Activated:Connect(function()
		AudioController.ToggleEarphones()
	end)

	refreshQuickPillVisual()
	syncDeskEarphonesModel(earphonesOn)
	applyAudioCrossfade(0.4)
end

return AudioController
