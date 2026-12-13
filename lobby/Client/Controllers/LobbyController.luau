--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local START_REQUEST_DEBOUNCE = 0.3

local LOBBY_STAGES: { [string]: boolean } = table.freeze({
	Lobby = true,
	Rolling = true,
	PickingCard = true,
	Teleporting = true,
})

local LobbyController = {}

local started = false
local clientReadySent = false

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

local function seatCharacterInLobby(character: Model, seat: Seat)
	local humanoid = character:WaitForChild("Humanoid", 5)
	local rootPart = character:WaitForChild("HumanoidRootPart", 5)
	if not (humanoid and humanoid:IsA("Humanoid") and rootPart and rootPart:IsA("BasePart")) then
		return
	end

	-- ผู้เล่นนั่งอยู่กับที่ที่โต๊ะทำงานในมุมมองบุคคลที่ 1 หันมองรอบห้องได้
	-- ลด CameraOffset แทนการใช้ Seat weld เพื่อไม่ให้ Roblox ซ่อน ProximityPrompt ตอน Sit=true
	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0
	humanoid.CameraOffset = Vector3.new(0, -1.1, 0)

	rootPart.CFrame = seat.CFrame + Vector3.new(0, 1.5, 0)
end

function LobbyController.Start()
	if started then
		return
	end
	started = true

	local localPlayer = Players.LocalPlayer
	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")
	local clientReadyRemote = remotesFolder:WaitForChild("ClientReady") :: RemoteEvent
	local startRequestRemote = remotesFolder:WaitForChild("StartRequest") :: RemoteEvent

	local lobbyFolder = Workspace:WaitForChild("Lobby", 10)
	local lobbySeat = if lobbyFolder then lobbyFolder:WaitForChild("LobbySeat", 10) else nil
	local notebook = if lobbyFolder then lobbyFolder:WaitForChild("Notebook", 10) else nil
	local startPrompt = if notebook then notebook:WaitForChild("StartPrompt", 10) else nil

	local lastStartRequestAt = -math.huge

	local function applyLobbyState()
		local stage = localPlayer:GetAttribute("Stage")
		local inLobby = isLobbyStage(stage)

		if inLobby then
			localPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
			setUnrelatedCoreGuiVisible(false)
		else
			localPlayer.CameraMode = Enum.CameraMode.Classic
		end

		if startPrompt and startPrompt:IsA("ProximityPrompt") then
			startPrompt.Enabled = (stage == nil or stage == "Lobby")
		end
	end

	local function onCharacterAdded(character: Model)
		if isLobbyStage(localPlayer:GetAttribute("Stage")) and lobbySeat and lobbySeat:IsA("Seat") then
			task.spawn(function()
				seatCharacterInLobby(character, lobbySeat)
			end)
		end
	end

	if startPrompt and startPrompt:IsA("ProximityPrompt") then
		startPrompt.Triggered:Connect(function()
			local now = os.clock()
			if (now - lastStartRequestAt) < START_REQUEST_DEBOUNCE then
				return
			end
			if localPlayer:GetAttribute("Stage") ~= "Lobby" then
				return
			end
			lastStartRequestAt = now
			startRequestRemote:FireServer()
		end)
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
