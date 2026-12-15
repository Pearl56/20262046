--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

export type CameraView = "Center" | "Desk" | "Left" | "Right"
export type NavDirection = "Left" | "Right" | "Down" | "Up"

export type LobbyCallbacks = {
	onNotebookOpenRequested: (() -> ())?,
	onPhoneOpenRequested: (() -> ())?,
	isModalUiOpen: (() -> boolean)?,
}

type ViewPose = {
	cframe: CFrame,
	fov: number,
}

type ArrowWidget = {
	direction: NavDirection,
	button: TextButton,
	stroke: UIStroke,
	basePos: UDim2,
	hoverPos: UDim2,
}

local START_REQUEST_DEBOUNCE = 0.35
local CAMERA_TWEEN_TIME = 0.42
local RENDER_BIND_NAME = "LobbySeatedCamera"

local COLOR_ARROW_BG = Color3.fromRGB(16, 22, 34)
local COLOR_ARROW_STROKE = Color3.fromRGB(150, 170, 204)
local COLOR_ACCENT = Color3.fromRGB(245, 185, 66)
local COLOR_TEXT_MAIN = Color3.fromRGB(244, 247, 252)
local FONT_BOLD = Font.fromEnum(Enum.Font.BuilderSansBold)

local LOBBY_STAGES: { [string]: boolean } = table.freeze({
	Lobby = true,
	Rolling = true,
	PickingCard = true,
	Teleporting = true,
})

local VIEWS: { CameraView } = table.freeze({
	"Center",
	"Desk",
	"Left",
	"Right",
})

local TRANSITIONS: { [CameraView]: { [NavDirection]: CameraView } } = table.freeze({
	Center = table.freeze({
		Left = "Left" :: CameraView,
		Right = "Right" :: CameraView,
		Down = "Desk" :: CameraView,
	}),
	Desk = table.freeze({
		Up = "Center" :: CameraView,
	}),
	Left = table.freeze({
		Right = "Center" :: CameraView,
	}),
	Right = table.freeze({
		Left = "Center" :: CameraView,
	}),
})

local LobbyController = {}
LobbyController.VIEWS = VIEWS

local started = false
local clientReadySent = false
local callbacksRef: LobbyCallbacks = {}
local returnToDeskFn: (() -> ())? = nil
local refreshNavFn: (() -> ())? = nil
local fireStartRequestFn: (() -> ())? = nil

-- ฟังก์ชันล้วนคำนวณมุมมองถัดไปเมื่อกดลูกศร (ใช้ทดสอบได้โดยไม่ใช้ Player จริง)
function LobbyController.GetNextView(currentView: CameraView, direction: NavDirection): CameraView?
	local map = TRANSITIONS[currentView]
	if not map then
		return nil
	end
	return map[direction]
end

local function isLobbyStage(stage: any): boolean
	return stage == nil or LOBBY_STAGES[tostring(stage)] == true
end

local function setUnrelatedCoreGuiVisible(visible: boolean)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, visible)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, visible)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, visible)
	end)
end

local function setCharacterHiddenLocally(character: Model, hidden: boolean)
	local modifier = if hidden then 1 else 0
	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("BasePart") or descendant:IsA("Decal") then
			(descendant :: any).LocalTransparencyModifier = modifier
		end
	end
end

local function createArrowButton(
	parent: Instance,
	direction: NavDirection,
	symbol: string,
	symbolRotation: number,
	anchor: Vector2,
	basePos: UDim2,
	hoverPos: UDim2,
	size: UDim2
): ArrowWidget
	local button = Instance.new("TextButton")
	button.Name = direction .. "Arrow"
	button.AnchorPoint = anchor
	button.Position = basePos
	button.Size = size
	button.BackgroundColor3 = COLOR_ARROW_BG
	button.BackgroundTransparency = 0.72
	button.BorderSizePixel = 0
	button.Text = ""
	button.AutoButtonColor = false
	button.Parent = parent

	local icon = Instance.new("TextLabel")
	icon.Name = "Chevron"
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromOffset(48, 48)
	icon.BackgroundTransparency = 1
	icon.FontFace = FONT_BOLD
	icon.Text = symbol
	icon.TextColor3 = COLOR_TEXT_MAIN
	icon.TextTransparency = 0.36
	icon.TextSize = 38
	icon.Rotation = symbolRotation
	icon.Parent = button

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = button

	local stroke = Instance.new("UIStroke")
	stroke.Color = COLOR_ARROW_STROKE
	stroke.Thickness = 1.5
	stroke.Transparency = 0.72
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button

	local widget: ArrowWidget = {
		direction = direction,
		button = button,
		stroke = stroke,
		basePos = basePos,
		hoverPos = hoverPos,
	}

	button.MouseEnter:Connect(function()
		TweenService:Create(
			button,
			TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				BackgroundTransparency = 0.35,
				Position = hoverPos,
			}
		):Play()
		TweenService:Create(
			icon,
			TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				TextTransparency = 0,
				TextColor3 = COLOR_ACCENT,
			}
		):Play()
		TweenService:Create(
			stroke,
			TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				Color = COLOR_ACCENT,
				Transparency = 0.12,
			}
		):Play()
	end)

	button.MouseLeave:Connect(function()
		TweenService:Create(
			button,
			TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				BackgroundTransparency = 0.72,
				Position = basePos,
			}
		):Play()
		TweenService:Create(
			icon,
			TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				TextTransparency = 0.36,
				TextColor3 = COLOR_TEXT_MAIN,
			}
		):Play()
		TweenService:Create(
			stroke,
			TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				Color = COLOR_ARROW_STROKE,
				Transparency = 0.72,
			}
		):Play()
	end)

	return widget
end

local function buildCameraPoses(origin: Vector3, roomCenterZ: number): { [CameraView]: ViewPose }
	return {
		Center = {
			-- มุมมองเริ่มต้น: นั่งโต๊ะทำงานชิดหน้าต่างห้องเช่าชั้น 2 เห็นสมุดบันทึก นาฬิกา โคมไฟ และวิวเมืองกรุงเทพฯ ด้านนอก
			cframe = CFrame.lookAt(origin + Vector3.new(0, 5.45, 4.1), origin + Vector3.new(0, 4.25, -18)),
			fov = 64,
		},
		Desk = {
			-- ก้มมองของบนโต๊ะทำงานครบทั้งโต๊ะ (นาฬิกา แก้วกาแฟ สมุดบันทึก ปากกา โคมไฟ) ก่อนเลือกกดเปิด
			cframe = CFrame.lookAt(origin + Vector3.new(0, 6.75, 2.75), origin + Vector3.new(0, 3.35, -0.35)),
			fov = 60,
		},
		Left = {
			-- หันซ้ายมองแผนผังภารกิจ (ปักหมุด 4 จังหวัด)
			cframe = CFrame.lookAt(Vector3.new(-3.0, origin.Y + 5.45, roomCenterZ + 0.2), Vector3.new(-11.3, origin.Y + 5.35, roomCenterZ)),
			fov = 56,
		},
		Right = {
			-- หันขวามองชั้นสะสม (ตราประทับ การ์ด)
			cframe = CFrame.lookAt(Vector3.new(3.0, origin.Y + 5.05, roomCenterZ + 0.2), Vector3.new(11.3, origin.Y + 4.85, roomCenterZ)),
			fov = 56,
		},
	}
end

function LobbyController.ReturnToDesk()
	if returnToDeskFn then
		returnToDeskFn()
	end
end

function LobbyController.RefreshNavigation()
	if refreshNavFn then
		refreshNavFn()
	end
end

function LobbyController.RequestStartGame()
	if fireStartRequestFn then
		fireStartRequestFn()
	end
end

function LobbyController.Start(callbacks: LobbyCallbacks?)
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
	local clientReadyRemote = remotesFolder:WaitForChild("ClientReady") :: RemoteEvent
	local startRequestRemote = remotesFolder:WaitForChild("StartRequest") :: RemoteEvent

	local lobbyFolder = Workspace:WaitForChild("Lobby", 10)
	local lobbySeat = if lobbyFolder then lobbyFolder:WaitForChild("LobbySeat", 10) else nil
	local deskModel = if lobbyFolder then lobbyFolder:WaitForChild("Desk", 10) else nil
	local notebook = if lobbyFolder then lobbyFolder:WaitForChild("Notebook", 10) else nil
	local missionBoard = if lobbyFolder then lobbyFolder:FindFirstChild("MissionBoard") else nil
	local collectionShelf = if lobbyFolder then lobbyFolder:FindFirstChild("CollectionShelf") else nil
	local startPrompt = if notebook then notebook:WaitForChild("StartPrompt", 10) else nil

	-- คำนวณจุดศูนย์กลางโต๊ะทำงานและจุดศูนย์กลางห้อง (สำหรับหันซ้าย/ขวาไปบอร์ดและชั้นสะสม)
	local origin = Vector3.new(0, 0, -47)
	local roomCenterZ = -40
	if deskModel then
		local deskTop = deskModel:FindFirstChild("DeskTop")
		if deskTop and deskTop:IsA("BasePart") then
			origin = Vector3.new(deskTop.Position.X, deskTop.Position.Y - 3.1, deskTop.Position.Z + 0.5)
		end
	end
	if missionBoard then
		local boardFrame = missionBoard:FindFirstChild("BoardFrame")
		if boardFrame and boardFrame:IsA("BasePart") then
			roomCenterZ = boardFrame.Position.Z
		end
	end

	local poses = buildCameraPoses(origin, roomCenterZ)

	-- เตรียมนาฬิกาตั้งโต๊ะ โทรศัพท์บนโต๊ะ และรายการรถวิ่งผ่านนอกหน้าต่างเมือง
	local clockTimeLabel: TextLabel? = nil
	local phoneMiniTimeLabel: TextLabel? = nil
	local deskPhone = if deskModel then deskModel:FindFirstChild("DeskPhone") else nil
	if deskModel then
		local deskClock = deskModel:FindFirstChild("DeskClock")
		local clockFace = if deskClock then deskClock:FindFirstChild("ClockFace") else nil
		local clockGui = if clockFace then clockFace:FindFirstChild("ClockDisplayGui") else nil
		if clockGui then
			local found = clockGui:FindFirstChild("TimeLabel", true)
			if found and found:IsA("TextLabel") then
				clockTimeLabel = found
			end
		end
	end
	if deskPhone then
		local foundMini = deskPhone:FindFirstChild("MiniTime", true)
		if foundMini and foundMini:IsA("TextLabel") then
			phoneMiniTimeLabel = foundMini
		end
	end

	type TrafficEntry = {
		model: Model,
		x: number,
		y: number,
		z: number,
		dir: number,
		speed: number,
		minX: number,
		maxX: number,
		rotY: number,
	}
	local trafficList: { TrafficEntry } = {}
	local cityWindow = if lobbyFolder then lobbyFolder:FindFirstChild("CityWindow") else nil
	local trafficFolder = if cityWindow then cityWindow:FindFirstChild("CityTraffic") else nil
	if trafficFolder then
		for _, child in ipairs(trafficFolder:GetChildren()) do
			if child:IsA("Model") then
				local piv = child:GetPivot()
				local dirAttr = child:GetAttribute("Direction")
				local speedAttr = child:GetAttribute("Speed")
				local minAttr = child:GetAttribute("MinX")
				local maxAttr = child:GetAttribute("MaxX")
				local dir = if type(dirAttr) == "number" then dirAttr else 1
				table.insert(trafficList, {
					model = child,
					x = piv.Position.X,
					y = piv.Position.Y,
					z = piv.Position.Z,
					dir = dir,
					speed = if type(speedAttr) == "number" then speedAttr else 14,
					minX = if type(minAttr) == "number" then minAttr else -82,
					maxX = if type(maxAttr) == "number" then maxAttr else 82,
					rotY = if dir >= 0 then 0 else math.pi,
				})
			end
		end
	end
	local lastClockSecond = -1
	local currentView: CameraView = "Center"
	local isTransitioning = false
	local transitionToken = 0
	local lastStartRequestAt = -math.huge

	-- ค่า CFrame/FOV สำหรับขับแอนิเมชันกล้องด้วย TweenService
	local camCFrameValue = Instance.new("CFrameValue")
	camCFrameValue.Value = poses.Center.cframe
	local camFovValue = Instance.new("NumberValue")
	camFovValue.Value = poses.Center.fov

	local activeCFrameTween: Tween? = nil
	local activeFovTween: Tween? = nil
	local currentParallaxX = 0
	local currentParallaxY = 0

	-- เอฟเฟกต์ไฮไลต์เวลาชี้เมาส์บนวัตถุที่โต้ตอบได้
	local hoverHighlight = Instance.new("Highlight")
	hoverHighlight.Name = "LobbyHoverHighlight"
	hoverHighlight.FillColor = COLOR_ACCENT
	hoverHighlight.FillTransparency = 0.84
	hoverHighlight.OutlineColor = COLOR_ACCENT
	hoverHighlight.OutlineTransparency = 0.08
	hoverHighlight.DepthMode = Enum.HighlightDepthMode.Occluded
	hoverHighlight.Enabled = false
	hoverHighlight.Parent = Workspace

	local notebookBaseCFrame: CFrame? = if notebook and notebook:IsA("BasePart") then notebook.CFrame else nil
	local frontCoverModel = if notebook then notebook:FindFirstChild("FrontCoverModel") else nil
	local coverClosedPivot: CFrame? = if frontCoverModel and frontCoverModel:IsA("Model") then frontCoverModel:GetPivot() else nil
	local coverAngleValue = Instance.new("NumberValue")
	coverAngleValue.Value = 0
	local activeCoverTween: Tween? = nil
	local isNotebookCoverOpen = false
	local hoveredObject: Instance? = nil

	local function tweenCoverAngle(targetDeg: number, duration: number, style: Enum.EasingStyle?, direction: Enum.EasingDirection?)
		if not (frontCoverModel and frontCoverModel:IsA("Model") and coverClosedPivot) then
			return
		end
		if activeCoverTween then
			activeCoverTween:Cancel()
		end
		local info = TweenInfo.new(
			duration,
			style or Enum.EasingStyle.Sine,
			direction or Enum.EasingDirection.InOut
		)
		activeCoverTween = TweenService:Create(coverAngleValue, info, { Value = targetDeg })
		;(activeCoverTween :: Tween):Play()
	end

	-- สถานะโคมไฟตั้งโต๊ะ (คลิกเปิด/ปิดไฟได้ตอนก้มมองโต๊ะ)
	local lampHead = if deskModel then deskModel:FindFirstChild("DeskLampHead") else nil
	local lampStand = if deskModel then deskModel:FindFirstChild("DeskLampStand") else nil
	local lampLight = if lampHead then lampHead:FindFirstChildWhichIsA("PointLight") else nil
	local lampOn = true

	-- สร้าง UI ลูกศรนำทางจางๆ (ซ้าย ขวา ล่าง บน)
	local existingNav = playerGui:FindFirstChild("LobbyNavGui")
	if existingNav then
		existingNav:Destroy()
	end

	local navGui = Instance.new("ScreenGui")
	navGui.Name = "LobbyNavGui"
	navGui.IgnoreGuiInset = true
	navGui.ResetOnSpawn = false
	navGui.DisplayOrder = 10
	navGui.Enabled = false
	navGui.Parent = playerGui

	local arrows: { [NavDirection]: ArrowWidget } = {
		Left = createArrowButton(
			navGui,
			"Left",
			"‹",
			0,
			Vector2.new(0, 0.5),
			UDim2.new(0, 18, 0.5, 0),
			UDim2.new(0, 12, 0.5, 0),
			UDim2.fromOffset(58, 96)
		),
		Right = createArrowButton(
			navGui,
			"Right",
			"›",
			0,
			Vector2.new(1, 0.5),
			UDim2.new(1, -18, 0.5, 0),
			UDim2.new(1, -12, 0.5, 0),
			UDim2.fromOffset(58, 96)
		),
		Down = createArrowButton(
			navGui,
			"Down",
			"›",
			90,
			Vector2.new(0.5, 1),
			UDim2.new(0.5, 0, 1, -18),
			UDim2.new(0.5, 0, 1, -12),
			UDim2.fromOffset(112, 54)
		),
		Up = createArrowButton(
			navGui,
			"Up",
			"‹",
			90,
			Vector2.new(0.5, 0),
			UDim2.new(0.5, 0, 0, 18),
			UDim2.new(0.5, 0, 0, 12),
			UDim2.fromOffset(112, 54)
		),
	}

	local function clearHover()
		hoveredObject = nil
		hoverHighlight.Adornee = nil
		hoverHighlight.Enabled = false
		if not isNotebookCoverOpen then
			tweenCoverAngle(0, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end
	end

	local function canExploreRoom(): boolean
		local stage = localPlayer:GetAttribute("Stage")
		local stageAllows = (stage == nil or stage == "Lobby" or stage == "Rolling")
		if not stageAllows then
			return false
		end
		if callbacksRef.isModalUiOpen and callbacksRef.isModalUiOpen() then
			return false
		end
		return true
	end

	local function refreshArrowVisibility()
		local canNavigate = canExploreRoom()
		navGui.Enabled = canNavigate
		if not canNavigate then
			clearHover()
			return
		end

		for direction, widget in pairs(arrows) do
			local hasTarget = LobbyController.GetNextView(currentView, direction) ~= nil
			widget.button.Visible = hasTarget
		end
	end
	refreshNavFn = refreshArrowVisibility

	local function transitionToView(targetView: CameraView, durationOverride: number?)
		local pose = poses[targetView]
		if not pose then
			return
		end

		transitionToken += 1
		local myToken = transitionToken
		currentView = targetView
		isTransitioning = true
		clearHover()
		refreshArrowVisibility()

		if activeCFrameTween then
			activeCFrameTween:Cancel()
		end
		if activeFovTween then
			activeFovTween:Cancel()
		end

		local duration = durationOverride or CAMERA_TWEEN_TIME
		local info = TweenInfo.new(duration, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

		activeCFrameTween = TweenService:Create(camCFrameValue, info, { Value = pose.cframe })
		activeFovTween = TweenService:Create(camFovValue, info, { Value = pose.fov })
		;(activeCFrameTween :: Tween):Play()
		;(activeFovTween :: Tween):Play()

		task.spawn(function()
			task.wait(duration)
			if myToken == transitionToken then
				isTransitioning = false
			end
		end)
	end

	local function navigate(direction: NavDirection)
		if not canExploreRoom() then
			return
		end
		local nextView = LobbyController.GetNextView(currentView, direction)
		if nextView then
			transitionToView(nextView)
		end
	end

	returnToDeskFn = function()
		isNotebookCoverOpen = false
		tweenCoverAngle(0, 0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		transitionToView("Desk", 0.42)
	end

	fireStartRequestFn = function()
		local now = os.clock()
		if (now - lastStartRequestAt) < START_REQUEST_DEBOUNCE then
			return
		end
		if localPlayer:GetAttribute("Stage") ~= "Lobby" then
			return
		end
		lastStartRequestAt = now
		startRequestRemote:FireServer()
	end

	for direction, widget in pairs(arrows) do
		widget.button.Activated:Connect(function()
			navigate(direction)
		end)
	end

	local function triggerNotebookOpen()
		if not canExploreRoom() then
			return
		end
		isNotebookCoverOpen = true
		clearHover()
		navGui.Enabled = false

		-- ซูมกล้องเข้าหาสมุดบันทึกพร้อมเปิดปกหน้า 3 มิติช้าๆ อย่างสมจริง ก่อนกางหน้าสมุด UI
		if notebook and notebook:IsA("BasePart") then
			local focusCFrame = CFrame.lookAt(
				notebook.Position + Vector3.new(-0.32, 2.55, 1.18),
				notebook.Position + Vector3.new(-0.22, 0.08, 0)
			)
			if activeCFrameTween then
				activeCFrameTween:Cancel()
			end
			if activeFovTween then
				activeFovTween:Cancel()
			end
			local info = TweenInfo.new(0.52, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			activeCFrameTween = TweenService:Create(camCFrameValue, info, { Value = focusCFrame })
			activeFovTween = TweenService:Create(camFovValue, info, { Value = 44 })
			;(activeCFrameTween :: Tween):Play()
			;(activeFovTween :: Tween):Play()
		end

		tweenCoverAngle(158, 0.56, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

		task.spawn(function()
			task.wait(0.42)
			if callbacksRef.onNotebookOpenRequested then
				callbacksRef.onNotebookOpenRequested()
			else
				LobbyController.RequestStartGame()
			end
		end)
	end

	local function toggleDeskLamp()
		if not (lampHead and lampHead:IsA("BasePart")) then
			return
		end
		lampOn = not lampOn
		local targetColor = if lampOn then Color3.fromRGB(255, 224, 165) else Color3.fromRGB(92, 96, 108)
		local targetBrightness = if lampOn then 1.2 else 0
		TweenService:Create(
			lampHead,
			TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Color = targetColor }
		):Play()
		if lampLight and lampLight:IsA("PointLight") then
			TweenService:Create(
				lampLight,
				TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Brightness = targetBrightness }
			):Play()
		end
	end

	-- ระบุวัตถุที่โต้ตอบได้ตามมุมกล้องปัจจุบัน
	local function resolveInteractiveTarget(hitPart: BasePart?): (Instance?, string?)
		if not hitPart then
			return nil, nil
		end
		local activePhone = deskPhone or (if deskModel then deskModel:FindFirstChild("DeskPhone") else nil)
		if activePhone then
			deskPhone = activePhone
		end
		if currentView == "Desk" then
			if notebook and (hitPart == notebook or hitPart:IsDescendantOf(notebook)) then
				return notebook, "Notebook"
			end
			if activePhone and (hitPart == activePhone or hitPart:IsDescendantOf(activePhone)) then
				return activePhone, "DeskPhone"
			end
			if (lampHead and hitPart == lampHead) or (lampStand and hitPart == lampStand) then
				return lampHead, "DeskLamp"
			end
		elseif currentView == "Center" then
			if notebook and (hitPart == notebook or hitPart:IsDescendantOf(notebook)) then
				return notebook, "NotebookFromCenter"
			end
			if activePhone and (hitPart == activePhone or hitPart:IsDescendantOf(activePhone)) then
				return activePhone, "DeskPhone"
			end
		elseif currentView == "Left" then
			if missionBoard and hitPart:IsDescendantOf(missionBoard) and string.sub(hitPart.Name, 1, 13) == "ProvinceNote_" then
				return hitPart, "ProvinceNote"
			end
		elseif currentView == "Right" then
			if collectionShelf and hitPart:IsDescendantOf(collectionShelf) and string.sub(hitPart.Name, 1, 5) == "Slot_" then
				return hitPart, "CollectionSlot"
			end
		end
		return nil, nil
	end

	local function raycastFromRay(ray: Ray): BasePart?
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		local filterList: { Instance } = {}
		if lobbyFolder then
			table.insert(filterList, lobbyFolder)
		end
		params.FilterDescendantsInstances = filterList

		local result = Workspace:Raycast(ray.Origin, ray.Direction * 32, params)
		if result and result.Instance and result.Instance:IsA("BasePart") then
			return result.Instance
		end
		return nil
	end

	local function raycastFromViewportPoint(viewportPos: Vector2): BasePart?
		local camera = Workspace.CurrentCamera
		if not camera then
			return nil
		end
		return raycastFromRay(camera:ViewportPointToRay(viewportPos.X, viewportPos.Y))
	end

	local function raycastFromScreenPoint(screenPos: Vector2): BasePart?
		local camera = Workspace.CurrentCamera
		if not camera then
			return nil
		end
		return raycastFromRay(camera:ScreenPointToRay(screenPos.X, screenPos.Y))
	end

	-- อัปเดตกล้องทุกเฟรม (Smooth Tween + Parallax เบาๆ + ไฮไลต์วัตถุเมื่อชี้เมาส์)
	RunService:BindToRenderStep(RENDER_BIND_NAME, Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end

		local stage = localPlayer:GetAttribute("Stage")
		if not isLobbyStage(stage) then
			if camera.CameraType == Enum.CameraType.Scriptable then
				camera.CameraType = Enum.CameraType.Custom
			end
			return
		end

		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = camFovValue.Value

		-- ซ่อนตัวละครและเครื่องประดับที่โหลดตามมาไม่ให้บังกล้องมุมมองบุคคลที่ 1
		if localPlayer.Character then
			setCharacterHiddenLocally(localPlayer.Character, true)
		end

		-- อัปเดตมุมเปิดปกหน้า 3 มิติของสมุดบันทึกตามค่า coverAngleValue อย่างนุ่มนวล
		if frontCoverModel and frontCoverModel:IsA("Model") and coverClosedPivot then
			frontCoverModel:PivotTo(coverClosedPivot * CFrame.Angles(0, 0, math.rad(coverAngleValue.Value)))
		end

		-- อัปเดตเวลานาฬิกาดิจิทัลและจอโทรศัพท์บนโต๊ะทุกวินาที (เวลาจริงของเครื่องผู้เล่น)
		if clockTimeLabel or phoneMiniTimeLabel then
			local nowTable = os.date("*t")
			if nowTable and nowTable.sec ~= lastClockSecond then
				lastClockSecond = nowTable.sec
				local colon = if (nowTable.sec % 2 == 0) then ":" else " "
				if clockTimeLabel then
					clockTimeLabel.Text = string.format("%02d%s%02d", nowTable.hour, colon, nowTable.min)
				end
				if phoneMiniTimeLabel then
					phoneMiniTimeLabel.Text = string.format("%02d:%02d", nowTable.hour, nowTable.min)
				end
			end
		end

		-- ขับเคลื่อนรถบนถนนนอกหน้าต่างเมืองอย่างนุ่มนวล
		if #trafficList > 0 then
			local stepDt = math.min(dt, 0.1)
			for _, v in ipairs(trafficList) do
				if v.model.Parent ~= nil then
					v.x += v.dir * v.speed * stepDt
					if v.dir > 0 and v.x > v.maxX then
						v.x = v.minX
					elseif v.dir < 0 and v.x < v.minX then
						v.x = v.maxX
					end
					v.model:PivotTo(CFrame.new(v.x, v.y, v.z) * CFrame.Angles(0, v.rotY, 0))
				end
			end
		end

		-- Parallax นุ่มนวลตามตำแหน่งเมาส์เฉพาะตอนกำลังสำรวจห้องและไม่ได้เลื่อนกล้อง
		local targetX = 0
		local targetY = 0
		if canExploreRoom() and not isTransitioning then
			local viewport = camera.ViewportSize
			if viewport.X > 0 and viewport.Y > 0 then
				local mousePos = UserInputService:GetMouseLocation()
				local nx = math.clamp((mousePos.X / viewport.X - 0.5) * 2, -1, 1)
				local ny = math.clamp((mousePos.Y / viewport.Y - 0.5) * 2, -1, 1)
				targetX = -nx * math.rad(1.4)
				targetY = -ny * math.rad(0.9)

				-- ตรวจ hover บนวัตถุที่โต้ตอบได้
				local hit = raycastFromViewportPoint(mousePos)
				local targetObj, targetKind = resolveInteractiveTarget(hit)
				if targetObj ~= hoveredObject then
					if hoveredObject == notebook and not isNotebookCoverOpen then
						tweenCoverAngle(0, 0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
					end
					hoveredObject = targetObj
					if targetObj then
						hoverHighlight.Adornee = targetObj
						hoverHighlight.Enabled = true
						if targetKind == "Notebook" and not isNotebookCoverOpen then
							-- แง้มปกสมุดขึ้นเบาๆ 10 องศาเมื่อชี้เมาส์บนโต๊ะทำงาน
							tweenCoverAngle(10, 0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
						end
					else
						hoverHighlight.Adornee = nil
						hoverHighlight.Enabled = false
					end
				end
			end
		end

		local alpha = math.clamp(dt * 8, 0, 1)
		currentParallaxX += (targetX - currentParallaxX) * alpha
		currentParallaxY += (targetY - currentParallaxY) * alpha

		camera.CFrame = camCFrameValue.Value * CFrame.Angles(currentParallaxY, currentParallaxX, 0)
	end)

	-- รองรับคลิก/แตะวัตถุบนโต๊ะทำงาน แผนผังภารกิจ และชั้นสะสม + ปุ่มลูกศรคีย์บอร์ด
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if not canExploreRoom() then
			return
		end

		if input.UserInputType == Enum.UserInputType.Keyboard then
			local code = input.KeyCode
			if code == Enum.KeyCode.A or code == Enum.KeyCode.Left then
				navigate("Left")
			elseif code == Enum.KeyCode.D or code == Enum.KeyCode.Right then
				navigate("Right")
			elseif code == Enum.KeyCode.S or code == Enum.KeyCode.Down then
				navigate("Down")
			elseif code == Enum.KeyCode.W or code == Enum.KeyCode.Up or code == Enum.KeyCode.Escape then
				if currentView == "Desk" then
					navigate("Up")
				elseif currentView == "Left" then
					navigate("Right")
				elseif currentView == "Right" then
					navigate("Left")
				end
			end
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local hit: BasePart? = if input.UserInputType == Enum.UserInputType.MouseButton1
				then raycastFromViewportPoint(UserInputService:GetMouseLocation())
				else raycastFromScreenPoint(Vector2.new(input.Position.X, input.Position.Y))
			local targetObj, targetKind = resolveInteractiveTarget(hit)
			if not targetObj or not targetKind then
				return
			end

			if targetKind == "NotebookFromCenter" then
				-- ก้มมองโต๊ะทำงานก่อน แล้วค่อยกดเลือกเปิดสมุดบันทึก
				transitionToView("Desk")
			elseif targetKind == "Notebook" then
				triggerNotebookOpen()
			elseif targetKind == "DeskPhone" then
				clearHover()
				if callbacksRef.onPhoneOpenRequested then
					callbacksRef.onPhoneOpenRequested()
				end
			elseif targetKind == "DeskLamp" then
				toggleDeskLamp()
			elseif targetKind == "ProvinceNote" or targetKind == "CollectionSlot" then
				-- แอนิเมชันตอบสนองเบาๆ เมื่อแตะตรวจดูการ์ด/แท่นสะสม (ระบบเต็มอยู่ในเฟสถัดไป)
				if targetObj:IsA("BasePart") then
					local orig = targetObj.CFrame
					TweenService:Create(
						targetObj,
						TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
						{ CFrame = orig * CFrame.new(0, 0.08, 0) }
					):Play()
					task.spawn(function()
						task.wait(0.14)
						if targetObj.Parent ~= nil then
							TweenService:Create(
								targetObj,
								TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
								{ CFrame = orig }
							):Play()
						end
					end)
				end
			end
		end
	end)

	-- เชื่อม ProximityPrompt เป็นช่องสำรอง (ปิดแสดงผลตอนใช้กล้อง Scriptable เพื่อไม่ให้บังหน้าจอ)
	if startPrompt and startPrompt:IsA("ProximityPrompt") then
		startPrompt.Enabled = false
		startPrompt.Triggered:Connect(function()
			triggerNotebookOpen()
		end)
	end

	local function applyLobbyState()
		local stage = localPlayer:GetAttribute("Stage")
		local inLobby = isLobbyStage(stage)

		if inLobby then
			setUnrelatedCoreGuiVisible(false)
			if stage == nil or stage == "Lobby" then
				if currentView ~= "Center" and currentView ~= "Desk" and currentView ~= "Left" and currentView ~= "Right" then
					currentView = "Center"
				end
				-- หากกลับเข้า Lobby ใหม่ ให้เลื่อนกล้องกลับมามุมเริ่มต้นอย่างนุ่มนวล
				if stage == "Lobby" then
					transitionToView("Center", 0.35)
				end
			end
		else
			local camera = Workspace.CurrentCamera
			if camera then
				camera.CameraType = Enum.CameraType.Custom
			end
			if localPlayer.Character then
				setCharacterHiddenLocally(localPlayer.Character, false)
			end
		end

		refreshArrowVisibility()
	end

	local function onCharacterAdded(character: Model)
		if isLobbyStage(localPlayer:GetAttribute("Stage")) and lobbySeat and lobbySeat:IsA("Seat") then
			task.spawn(function()
				local humanoid = character:WaitForChild("Humanoid", 5)
				local rootPart = character:WaitForChild("HumanoidRootPart", 5)
				if humanoid and humanoid:IsA("Humanoid") and rootPart and rootPart:IsA("BasePart") then
					humanoid.WalkSpeed = 0
					humanoid.JumpPower = 0
					humanoid.JumpHeight = 0
					rootPart.CFrame = lobbySeat.CFrame + Vector3.new(0, 1.5, 0)
					setCharacterHiddenLocally(character, true)
				end
			end)
			character.DescendantAdded:Connect(function(desc: Instance)
				if isLobbyStage(localPlayer:GetAttribute("Stage")) and (desc:IsA("BasePart") or desc:IsA("Decal")) then
					(desc :: any).LocalTransparencyModifier = 1
				end
			end)
		end
	end

	localPlayer.CharacterAdded:Connect(onCharacterAdded)
	if localPlayer.Character then
		onCharacterAdded(localPlayer.Character)
	end

	localPlayer:GetAttributeChangedSignal("Stage"):Connect(applyLobbyState)
	applyLobbyState()

	-- ส่งสัญญาณ ClientReady ครั้งเดียวหลังเชื่อมต่อคอนโทรลเลอร์ฝั่งไคลเอนต์ทั้งหมดแล้ว
	if not clientReadySent then
		clientReadySent = true
		clientReadyRemote:FireServer()
	end
end

return LobbyController
