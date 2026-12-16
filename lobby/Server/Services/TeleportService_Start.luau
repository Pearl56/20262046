--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local GameData = require(ReplicatedStorage.Shared.GameData)
local TeleportData = require(ReplicatedStorage.Shared.TeleportData)
local RoleService = require(script.Parent:WaitForChild("RoleService") :: ModuleScript)
local CardService = require(script.Parent:WaitForChild("CardService") :: ModuleScript)

export type PlayerRef = RoleService.PlayerRef

-- ช่องทางฉีดฟังก์ชันจำลองสำหรับชุดทดสอบใน Studio (ไม่ย้ายจริง)
export type TeleportDeps = {
	isStudio: (() -> boolean)?,
	reserveServer: ((placeId: number) -> string)?,
	teleportAsync: ((placeId: number, players: { any }, options: TeleportOptions) -> any)?,
	notifyFailed: ((player: PlayerRef, message: string) -> ())?,
	logPrint: ((message: string) -> ())?,
	logWarn: ((message: string) -> ())?,
	waitFn: ((seconds: number) -> ())?,
}

local RETRY_DELAY_SECONDS = 0.75

local TeleportService_Start = {}

local started = false

local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")
local teleportFailedRemote = remotesFolder:WaitForChild("TeleportFailed") :: RemoteEvent

local function isRealPlayer(player: any): boolean
	return typeof(player) == "Instance" and player:IsA("Player")
end

local function isValidPlayerRef(player: any): boolean
	if isRealPlayer(player) then
		return true
	end
	return type(player) == "table" and type(player.UserId) == "number"
end

-- ย้ายผู้เล่นจาก Place Lobby เข้าสู่เซิร์ฟเวอร์ส่วนตัวของ Place Game
function TeleportService_Start.StartWorld(player: PlayerRef, depsOverride: TeleportDeps?): (boolean, string?)
	if not isValidPlayerRef(player) then
		return false, "ข้อมูลผู้เล่นไม่ถูกต้อง"
	end

	-- 1. ตรวจ Stage จริงฝั่งเซิร์ฟเวอร์ (ห้ามอ่านจาก Attribute) และตรวจบทบาท/การ์ดที่ล็อกไว้
	if RoleService.GetStage(player) ~= "Teleporting" then
		return false, "ผู้เล่นไม่ได้อยู่ในสถานะ Teleporting"
	end

	local lockedRole = RoleService.GetLockedRole(player)
	local lockedCardId = CardService.GetLockedCard(player)
	if not lockedRole or type(lockedCardId) ~= "string" then
		return false, "ยังไม่มีข้อมูลบทบาทหรือตัวละครที่ล็อกไว้"
	end

	local deps: TeleportDeps = depsOverride or {}
	local isStudioFn = deps.isStudio or function(): boolean
		return RunService:IsStudio()
	end
	local logPrint = deps.logPrint or function(msg: string)
		print(msg)
	end
	local logWarn = deps.logWarn or function(msg: string)
		warn(msg)
	end
	local waitFn = deps.waitFn or function(seconds: number)
		task.wait(seconds)
	end
	local notifyFailed = deps.notifyFailed or function(targetPlayer: PlayerRef, message: string)
		if isRealPlayer(targetPlayer) then
			teleportFailedRemote:FireClient(targetPlayer :: Player, message)
		end
	end

	local failedMessage = GameData.UiText.Card.TeleportFailedMessage

	local function rollbackToLobby(reason: string): (boolean, string)
		logWarn(string.format("[StartWorld] ย้ายข้ามแมพล้มเหลว (%s)", reason))
		CardService.ResetPlayer(player)
		RoleService.ResetToLobby(player)
		notifyFailed(player, failedMessage)
		return false, failedMessage
	end

	-- 2. สร้าง TeleportData ด้วย BuildTeleportData
	local okBuild, payloadOrErr = pcall(
		TeleportData.BuildTeleportData,
		lockedRole.province,
		lockedRole.job,
		lockedCardId
	)
	if not okBuild or type(payloadOrErr) ~= "table" then
		return rollbackToLobby("BuildTeleportData ผิดพลาด: " .. tostring(payloadOrErr))
	end
	local payload = payloadOrErr :: GameData.TeleportPayload

	-- 3. ใน Studio ไม่ย้ายจริง ให้พิมพ์ payload และผลการตรวจ ValidateTeleportData แล้วจบ
	if isStudioFn() then
		local valid, validErr = TeleportData.ValidateTeleportData(payload)
		logPrint(string.format(
			"[StartWorld][Studio] payload={ v=%d, province=%s, job=%s, cardId=%s } | ValidateTeleportData=%s%s | targetPlaceId=%d",
			payload.v,
			payload.province,
			payload.job,
			payload.cardId,
			tostring(valid),
			if validErr then (" (" .. validErr .. ")") else "",
			Constants.GAME_PLACE_ID
		))
		return valid, if valid then "StudioDryRun" else validErr
	end

	-- 4. ตรวจ GAME_PLACE_ID ก่อนเรียก TeleportService
	if type(Constants.GAME_PLACE_ID) ~= "number" or Constants.GAME_PLACE_ID <= 0 then
		return rollbackToLobby("GAME_PLACE_ID ยังไม่ได้ตั้งค่า")
	end

	local reserveServerFn = deps.reserveServer or function(placeId: number): string
		return TeleportService:ReserveServer(placeId)
	end
	local teleportAsyncFn = deps.teleportAsync or function(placeId: number, targetPlayers: { any }, options: TeleportOptions): any
		return TeleportService:TeleportAsync(placeId, targetPlayers, options)
	end

	-- 5. จองเซิร์ฟเวอร์ส่วนตัวและย้ายผู้เล่นพร้อมลองซ้ำตาม TELEPORT_RETRIES
	local maxAttempts = 1 + math.max(0, Constants.TELEPORT_RETRIES)
	local lastError = "ไม่ทราบสาเหตุ"

	for attempt = 1, maxAttempts do
		local okReserve, accessCodeOrErr = pcall(reserveServerFn, Constants.GAME_PLACE_ID)
		if okReserve and type(accessCodeOrErr) == "string" and accessCodeOrErr ~= "" then
			local options = Instance.new("TeleportOptions")
			options.ReservedServerAccessCode = accessCodeOrErr
			options:SetTeleportData(payload)

			local okTeleport, teleportErr = pcall(teleportAsyncFn, Constants.GAME_PLACE_ID, { player }, options)
			if okTeleport then
				return true, nil
			end
			lastError = "TeleportAsync: " .. tostring(teleportErr)
		else
			lastError = "ReserveServer: " .. tostring(accessCodeOrErr)
		end

		if attempt < maxAttempts then
			logWarn(string.format("[StartWorld] รอบที่ %d/%d ล้มเหลว (%s) — กำลังลองใหม่...", attempt, maxAttempts, lastError))
			waitFn(RETRY_DELAY_SECONDS)
		end
	end

	-- 6. ล้มเหลวครบทุกครั้ง: แจ้งเตือน ล้างสถานะ และกลับ Stage Lobby ไม่ให้ผู้เล่นค้าง
	return rollbackToLobby(lastError)
end

function TeleportService_Start.Start()
	if started then
		return
	end
	started = true

	CardService.SetStartWorldHandler(function(player: PlayerRef)
		TeleportService_Start.StartWorld(player)
	end)
end

return TeleportService_Start
