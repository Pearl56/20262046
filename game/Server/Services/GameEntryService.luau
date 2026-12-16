--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")

local Constants = require(ReplicatedStorage.Shared.Constants)
local GameData = require(ReplicatedStorage.Shared.GameData)
local TeleportData = require(ReplicatedStorage.Shared.TeleportData)
local PlayerStateService = require(script.Parent:WaitForChild("PlayerStateService") :: ModuleScript)
local DebugEntryConfig = require(ServerScriptService:WaitForChild("DebugEntryConfig") :: ModuleScript)

export type GameStage = "Playing"

export type MockPlayer = {
	UserId: number,
	RespawnLocation: SpawnLocation?,
	attributes: { [string]: any }?,
	SetAttribute: ((self: any, name: string, value: any) -> ())?,
	GetAttribute: ((self: any, name: string) -> any)?,
}

export type PlayerRef = Player | MockPlayer

export type EntrySession = {
	stage: GameStage,
	province: string,
	job: string,
	cardId: string,
}

-- ช่องทางฉีดฟังก์ชันจำลองสำหรับชุดทดสอบใน Studio
export type EntryDeps = {
	isStudio: (() -> boolean)?,
	getDebugData: (() -> any)?,
	initPlayerState: ((player: PlayerRef, jobId: string) -> ())?,
	findSpawn: ((provinceId: string) -> BasePart?)?,
	teleportToLobby: ((placeId: number, players: { any }) -> any)?,
	logWarn: ((message: string) -> ())?,
	logPrint: ((message: string) -> ())?,
}

local SPAWN_HEIGHT_OFFSET = Vector3.new(0, 3.5, 0)

local GameEntryService = {}

local sessions: { [PlayerRef]: EntrySession } = {}
local charConnections: { [PlayerRef]: RBXScriptConnection } = {}
local started = false

local function isRealPlayer(player: any): boolean
	return typeof(player) == "Instance" and player:IsA("Player")
end

local function isValidPlayerRef(player: any): boolean
	if isRealPlayer(player) then
		return true
	end
	return type(player) == "table" and type(player.UserId) == "number"
end

-- เขียน Attribute เป็นสำเนาให้ไคลเอนต์อ่านเท่านั้น (ไม่อ่านกลับเพื่อตัดสินใจ)
local function syncAttribute(player: PlayerRef, name: string, value: any)
	if isRealPlayer(player) then
		(player :: Player):SetAttribute(name, value)
	elseif type(player) == "table" then
		local mock = player :: any
		if type(mock.SetAttribute) == "function" then
			mock:SetAttribute(name, value)
		elseif type(mock.attributes) == "table" then
			mock.attributes[name] = value
		end
	end
end

-- ค้นหาจุดเกิด Workspace.Zones[provinceId][spawn] ตามข้อมูลจังหวัดใน GameData
function GameEntryService.FindProvinceSpawn(provinceId: string, zonesRoot: Instance?): BasePart?
	if type(provinceId) ~= "string" then
		return nil
	end
	local province = GameData.Provinces[provinceId]
	if not province then
		return nil
	end
	local zones = zonesRoot or Workspace:FindFirstChild("Zones")
	if not zones then
		return nil
	end
	local provinceFolder = zones:FindFirstChild(provinceId)
	if not provinceFolder then
		return nil
	end
	local spawnObj = provinceFolder:FindFirstChild(province.spawn)
	if spawnObj and spawnObj:IsA("BasePart") then
		return spawnObj
	end
	return nil
end

local function warpCharacter(character: Model, spawnPart: BasePart)
	local rootPart = character:WaitForChild("HumanoidRootPart", 5)
	if rootPart and rootPart:IsA("BasePart") and character.Parent ~= nil then
		character:PivotTo(spawnPart.CFrame + SPAWN_HEIGHT_OFFSET)
	end
end

-- ตรวจสอบข้อมูลย้ายแมพและรับผู้เล่นเข้าสู่ Place Game
function GameEntryService.HandlePlayerEntry(
	player: PlayerRef,
	rawTeleportData: any,
	depsOverride: EntryDeps?
): (boolean, string?)
	if not isValidPlayerRef(player) then
		return false, "ข้อมูลผู้เล่นไม่ถูกต้อง"
	end

	local deps: EntryDeps = depsOverride or {}
	local isStudioFn = deps.isStudio or function(): boolean
		return RunService:IsStudio()
	end
	local getDebugDataFn = deps.getDebugData or DebugEntryConfig.GetStudioDebugTeleportData
	local initPlayerStateFn = deps.initPlayerState or function(targetPlayer: PlayerRef, jobId: string)
		if isRealPlayer(targetPlayer) then
			PlayerStateService.Init(targetPlayer :: Player, jobId)
		end
	end
	local findSpawnFn = deps.findSpawn or function(provinceId: string): BasePart?
		return GameEntryService.FindProvinceSpawn(provinceId)
	end
	local teleportToLobbyFn = deps.teleportToLobby or function(placeId: number, targetPlayers: { any }): any
		return TeleportService:TeleportAsync(placeId, targetPlayers)
	end
	local logWarn = deps.logWarn or function(msg: string)
		warn(msg)
	end
	local logPrint = deps.logPrint or function(msg: string)
		print(msg)
	end

	-- 1. ตรวจ TeleportData ด้วย ValidateTeleportData
	local valid, errMsg, payload = TeleportData.ValidateTeleportData(rawTeleportData)

	-- 2. กรณีอยู่ใน Studio และไม่มี/ข้อมูลไม่ผ่าน ให้ใช้ข้อมูลดีบั๊กจาก DebugEntryConfig (ทำงานเฉพาะ Studio)
	if (not valid or payload == nil) and isStudioFn() then
		local debugPayload = getDebugDataFn()
		local okDebug, debugErr, validatedDebug = TeleportData.ValidateTeleportData(debugPayload)
		if okDebug and validatedDebug ~= nil then
			logPrint(string.format(
				"[GameEntryService][Studio] ใช้ข้อมูลดีบั๊ก: province=%s job=%s cardId=%s",
				validatedDebug.province,
				validatedDebug.job,
				validatedDebug.cardId
			))
			valid = true
			errMsg = nil
			payload = validatedDebug
		else
			errMsg = debugErr or errMsg
		end
	end

	-- 3. หากยังไม่ผ่าน (เช่นผู้เล่นเข้า Place Game ตรงๆ บนเซิร์ฟเวอร์จริง) -> warn แล้วส่งกลับ Lobby
	if not valid or payload == nil then
		local reason = errMsg or "ไม่มี TeleportData"
		logWarn(string.format("[GameEntryService] ปฏิเสธการเข้าเล่น (%s) — กำลังส่งกลับ Lobby", reason))
		if type(Constants.LOBBY_PLACE_ID) == "number" and Constants.LOBBY_PLACE_ID > 0 then
			local okBack, backErr = pcall(teleportToLobbyFn, Constants.LOBBY_PLACE_ID, { player })
			if not okBack then
				logWarn("[GameEntryService] ส่งผู้เล่นกลับ Lobby ล้มเหลว: " .. tostring(backErr))
			end
		else
			logWarn("[GameEntryService] LOBBY_PLACE_ID ยังไม่ได้ตั้งค่า ไม่สามารถส่งกลับ Lobby ได้")
		end
		return false, reason
	end

	-- 4. ผ่านการตรวจสอบ: บันทึกสถานะฝั่งเซิร์ฟเวอร์ ตั้ง Attribute เรียก PlayerStateService.Init และตั้ง Stage = Playing
	sessions[player] = {
		stage = "Playing",
		province = payload.province,
		job = payload.job,
		cardId = payload.cardId,
	}

	syncAttribute(player, "Province", payload.province)
	syncAttribute(player, "Job", payload.job)
	syncAttribute(player, "CardId", payload.cardId)

	initPlayerStateFn(player, payload.job)

	syncAttribute(player, "Stage", "Playing")

	-- 5. ค้นหาจุดเกิดของจังหวัด ตั้ง RespawnLocation และวาร์ปตัวละครอย่างปลอดภัย
	local spawnPart = findSpawnFn(payload.province)
	if not spawnPart then
		local provinceData = GameData.Provinces[payload.province]
		local expectedName = if provinceData then provinceData.spawn else "?"
		logWarn(string.format(
			"[GameEntryService] ไม่พบจุดเกิด Workspace.Zones.%s.%s — คงตำแหน่งเดิมของผู้เล่นไว้",
			payload.province,
			expectedName
		))
		return true, "MissingSpawn"
	end

	if isRealPlayer(player) then
		local realPlayer = player :: Player
		if spawnPart:IsA("SpawnLocation") then
			realPlayer.RespawnLocation = spawnPart
		end

		if charConnections[player] then
			charConnections[player]:Disconnect()
			charConnections[player] = nil
		end

		local hasWarpedInitial = false
		charConnections[player] = realPlayer.CharacterAdded:Connect(function(character: Model)
			if not hasWarpedInitial then
				hasWarpedInitial = true
				task.spawn(warpCharacter, character, spawnPart)
			end
		end)

		if realPlayer.Character then
			hasWarpedInitial = true
			task.spawn(warpCharacter, realPlayer.Character, spawnPart)
		end
	elseif type(player) == "table" and spawnPart:IsA("SpawnLocation") then
		(player :: any).RespawnLocation = spawnPart
	end

	return true, nil
end

function GameEntryService.GetSession(player: PlayerRef): EntrySession?
	local session = sessions[player]
	if not session then
		return nil
	end
	return {
		stage = session.stage,
		province = session.province,
		job = session.job,
		cardId = session.cardId,
	}
end

function GameEntryService.GetStage(player: PlayerRef): GameStage?
	local session = sessions[player]
	return if session then session.stage else nil
end

function GameEntryService.Cleanup(player: PlayerRef)
	if charConnections[player] then
		charConnections[player]:Disconnect()
		charConnections[player] = nil
	end
	sessions[player] = nil
end

function GameEntryService.Start()
	if started then
		return
	end
	started = true

	local function onPlayerAdded(player: Player)
		if sessions[player] ~= nil then
			return
		end
		local okJoin, joinData = pcall(function()
			return player:GetJoinData()
		end)
		local rawTeleportData = if okJoin and type(joinData) == "table" then joinData.TeleportData else nil
		GameEntryService.HandlePlayerEntry(player, rawTeleportData)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player: Player)
		GameEntryService.Cleanup(player)
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end
end

return GameEntryService
