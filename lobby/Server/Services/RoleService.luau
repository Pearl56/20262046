--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Shared.Constants)
local GameData = require(ReplicatedStorage.Shared.GameData)

export type LobbyStage = "Lobby" | "Rolling" | "PickingCard" | "Teleporting"

export type RolePair = {
	province: string,
	job: string,
}

export type RoleOfferPayload = {
	province: string,
	job: string,
	rerollsLeft: number,
}

export type MockPlayer = {
	UserId: number,
	attributes: { [string]: any }?,
	SetAttribute: ((self: any, name: string, value: any) -> ())?,
	GetAttribute: ((self: any, name: string) -> any)?,
}

export type PlayerRef = Player | MockPlayer

type RoleSession = {
	stage: LobbyStage,
	clientReady: boolean,
	province: string?,
	job: string?,
	lockedRole: RolePair?,
	rerollsLeft: number,
	history: { RolePair },
	rng: Random,
	lastRemoteAt: { [string]: number },
}

local DEBOUNCE_SECONDS = 0.25

local VALID_STAGES: { [string]: boolean } = table.freeze({
	Lobby = true,
	Rolling = true,
	PickingCard = true,
	Teleporting = true,
})

local RoleService = {}
RoleService.DEBOUNCE_SECONDS = DEBOUNCE_SECONDS

-- BindableEvent แจ้งเตือนเมื่อผู้เล่นยืนยันบทบาทแล้ว (สำหรับ CardService ในข้อ 1.6)
local roleConfirmedEvent = script:FindFirstChild("RoleConfirmed")
if not (roleConfirmedEvent and roleConfirmedEvent:IsA("BindableEvent")) then
	if roleConfirmedEvent then
		roleConfirmedEvent:Destroy()
	end
	local created = Instance.new("BindableEvent")
	created.Name = "RoleConfirmed"
	created.Parent = script
	roleConfirmedEvent = created
end
RoleService.RoleConfirmed = roleConfirmedEvent :: BindableEvent

local sessions: { [PlayerRef]: RoleSession } = {}
local started = false

local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")
local clientReadyRemote = remotesFolder:WaitForChild("ClientReady") :: RemoteEvent
local startRequestRemote = remotesFolder:WaitForChild("StartRequest") :: RemoteEvent
local roleOfferRemote = remotesFolder:WaitForChild("RoleOffer") :: RemoteEvent
local roleRerollRemote = remotesFolder:WaitForChild("RoleReroll") :: RemoteEvent
local roleConfirmRemote = remotesFolder:WaitForChild("RoleConfirm") :: RemoteEvent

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

local function sendOfferIfRealPlayer(player: PlayerRef, payload: RoleOfferPayload)
	if isRealPlayer(player) then
		roleOfferRemote:FireClient(player :: Player, payload)
	end
end

local function makePairKey(provinceId: string, jobId: string): string
	return provinceId .. "\0" .. jobId
end

local function isDebounced(session: RoleSession, remoteName: string, now: number): boolean
	local prev = session.lastRemoteAt[remoteName]
	if prev ~= nil and (now - prev) < DEBOUNCE_SECONDS then
		return true
	end
	session.lastRemoteAt[remoteName] = now
	return false
end

local function makePayload(session: RoleSession): RoleOfferPayload?
	if session.province == nil or session.job == nil then
		return nil
	end
	return {
		province = session.province,
		job = session.job,
		rerollsLeft = session.rerollsLeft,
	}
end

-- ฟังก์ชันล้วนสำหรับสุ่มคู่ (จังหวัด, อาชีพ) โดยไม่แตะสถานะผู้เล่นและไม่ใช้ rng ระดับโมดูล
function RoleService.RollPair(random: Random, excludedPairs: { RolePair }?): (string, string)
	assert(typeof(random) == "Random", "RoleService.RollPair: random ต้องเป็น Random")

	local excludedSet: { [string]: boolean } = {}
	if excludedPairs ~= nil then
		for _, pair in ipairs(excludedPairs) do
			if type(pair) == "table" and type(pair.province) == "string" and type(pair.job) == "string" then
				excludedSet[makePairKey(pair.province, pair.job)] = true
			end
		end
	end

	local function collectCandidates(applyExclude: boolean): ({ { province: string, job: string, weight: number } }, number)
		local list: { { province: string, job: string, weight: number } } = {}
		local total = 0
		for _, provinceId in ipairs(Constants.ENABLED_PROVINCES) do
			for _, jobId in ipairs(Constants.ENABLED_JOBS) do
				local skip = applyExclude and excludedSet[makePairKey(provinceId, jobId)] == true
				if not skip then
					local jobData = GameData.Jobs[jobId]
					local weight = if jobData then jobData.weight else 1
					if weight > 0 then
						total += weight
						table.insert(list, {
							province = provinceId,
							job = jobId,
							weight = weight,
						})
					end
				end
			end
		end
		return list, total
	end

	local candidates, totalWeight = collectCandidates(true)

	-- กรณีคู่ในระบบถูกสุ่มออกครบทุกคู่แล้ว ให้วนกลับไปสุ่มจากชุดที่เปิดใช้งานทั้งหมด
	if #candidates == 0 then
		candidates, totalWeight = collectCandidates(false)
	end

	if #candidates == 0 then
		return Constants.ENABLED_PROVINCES[1], Constants.ENABLED_JOBS[1]
	end

	local pick = random:NextNumber(0, totalWeight)
	local acc = 0
	for _, entry in ipairs(candidates) do
		acc += entry.weight
		if pick <= acc then
			return entry.province, entry.job
		end
	end

	local last = candidates[#candidates]
	return last.province, last.job
end

-- ตั้งค่าสถานะเริ่มต้นของผู้เล่นเมื่อเข้า Lobby (ยังไม่สุ่มและไม่ส่งข้อมูลก่อน ClientReady)
function RoleService.InitPlayer(player: PlayerRef, randomOverride: Random?): boolean
	if not isValidPlayerRef(player) then
		return false
	end

	local session: RoleSession = {
		stage = "Lobby",
		clientReady = false,
		province = nil,
		job = nil,
		lockedRole = nil,
		rerollsLeft = Constants.MAX_REROLLS,
		history = {},
		rng = randomOverride or Random.new(),
		lastRemoteAt = {},
	}
	sessions[player] = session

	syncAttribute(player, "Province", nil)
	syncAttribute(player, "Job", nil)
	syncAttribute(player, "CardId", nil)
	syncAttribute(player, "Stage", "Lobby")
	return true
end

-- รับสัญญาณ ClientReady จากไคลเอนต์ (รับได้ครั้งเดียวต่อผู้เล่น)
function RoleService.HandleClientReady(player: PlayerRef, now: number?): boolean
	if not isValidPlayerRef(player) then
		return false
	end
	local session = sessions[player]
	if not session then
		return false
	end

	local timestamp = now or os.clock()
	if isDebounced(session, "ClientReady", timestamp) then
		return false
	end

	if session.stage ~= "Lobby" or session.clientReady then
		return false
	end

	session.clientReady = true
	return true
end

-- รับคำขอเริ่มสุ่มบทบาท (ต้องอยู่ Stage Lobby และได้รับ ClientReady แล้วเท่านั้น)
function RoleService.HandleStartRequest(player: PlayerRef, now: number?): (boolean, RoleOfferPayload?)
	if not isValidPlayerRef(player) then
		return false, nil
	end
	local session = sessions[player]
	if not session then
		return false, nil
	end

	local timestamp = now or os.clock()
	if isDebounced(session, "StartRequest", timestamp) then
		return false, nil
	end

	if session.stage ~= "Lobby" or not session.clientReady then
		return false, nil
	end

	local province, job = RoleService.RollPair(session.rng, session.history)
	session.stage = "Rolling"
	session.province = province
	session.job = job
	session.lockedRole = nil
	session.rerollsLeft = Constants.MAX_REROLLS
	table.insert(session.history, { province = province, job = job })

	syncAttribute(player, "Stage", "Rolling")

	local payload = makePayload(session)
	if payload then
		sendOfferIfRealPlayer(player, payload)
	end
	return true, payload
end

-- รับคำขอสุ่มใหม่ (ไม่เกิน MAX_REROLLS และต้องไม่ซ้ำคู่ที่เคยออกทั้งหมด)
function RoleService.HandleReroll(player: PlayerRef, now: number?): (boolean, RoleOfferPayload?)
	if not isValidPlayerRef(player) then
		return false, nil
	end
	local session = sessions[player]
	if not session then
		return false, nil
	end

	local timestamp = now or os.clock()
	if isDebounced(session, "RoleReroll", timestamp) then
		return false, nil
	end

	if session.stage ~= "Rolling" or not session.clientReady then
		return false, nil
	end

	if session.rerollsLeft <= 0 then
		return false, nil
	end

	local newProvince, newJob = RoleService.RollPair(session.rng, session.history)
	session.province = newProvince
	session.job = newJob
	session.rerollsLeft -= 1
	table.insert(session.history, { province = newProvince, job = newJob })

	local payload = makePayload(session)
	if payload then
		sendOfferIfRealPlayer(player, payload)
	end
	return true, payload
end

-- ยืนยันบทบาทและล็อกไว้ฝั่งเซิร์ฟเวอร์ เปลี่ยน Stage เป็น PickingCard (ไม่เรียก PlayerStateService)
function RoleService.HandleConfirm(player: PlayerRef, now: number?): boolean
	if not isValidPlayerRef(player) then
		return false
	end
	local session = sessions[player]
	if not session then
		return false
	end

	local timestamp = now or os.clock()
	if isDebounced(session, "RoleConfirm", timestamp) then
		return false
	end

	if session.stage ~= "Rolling" or not session.clientReady then
		return false
	end

	if session.province == nil or session.job == nil then
		return false
	end

	local lockedProvince = session.province
	local lockedJob = session.job

	session.lockedRole = {
		province = lockedProvince,
		job = lockedJob,
	}
	session.stage = "PickingCard"

	syncAttribute(player, "Province", lockedProvince)
	syncAttribute(player, "Job", lockedJob)
	syncAttribute(player, "Stage", "PickingCard")

	if isRealPlayer(player) then
		RoleService.RoleConfirmed:Fire(player, lockedProvince, lockedJob)
	end
	return true
end

function RoleService.GetStage(player: PlayerRef): LobbyStage?
	local session = sessions[player]
	if not session then
		return nil
	end
	return session.stage
end

function RoleService.SetStage(player: PlayerRef, stage: LobbyStage): boolean
	local session = sessions[player]
	if not session or not VALID_STAGES[stage] then
		return false
	end
	session.stage = stage
	syncAttribute(player, "Stage", stage)
	return true
end

function RoleService.IsClientReady(player: PlayerRef): boolean
	local session = sessions[player]
	return if session then session.clientReady else false
end

function RoleService.GetOffer(player: PlayerRef): RoleOfferPayload?
	local session = sessions[player]
	if not session then
		return nil
	end
	return makePayload(session)
end

function RoleService.GetLockedRole(player: PlayerRef): RolePair?
	local session = sessions[player]
	if not session or not session.lockedRole then
		return nil
	end
	return {
		province = session.lockedRole.province,
		job = session.lockedRole.job,
	}
end

function RoleService.GetHistory(player: PlayerRef): { RolePair }
	local session = sessions[player]
	local copy: { RolePair } = {}
	if not session then
		return copy
	end
	for _, pair in ipairs(session.history) do
		table.insert(copy, {
			province = pair.province,
			job = pair.job,
		})
	end
	return copy
end

-- ล้างสถานะบทบาทและกลับ Stage Lobby เมื่อการย้ายข้ามแมพล้มเหลว (คงสิทธิ์ clientReady ไว้ให้เริ่มใหม่ได้ทันที)
function RoleService.ResetToLobby(player: PlayerRef): boolean
	if not isValidPlayerRef(player) then
		return false
	end
	local session = sessions[player]
	if not session then
		return false
	end

	session.stage = "Lobby"
	session.province = nil
	session.job = nil
	session.lockedRole = nil
	session.rerollsLeft = Constants.MAX_REROLLS
	session.history = {}

	syncAttribute(player, "Province", nil)
	syncAttribute(player, "Job", nil)
	syncAttribute(player, "CardId", nil)
	syncAttribute(player, "Stage", "Lobby")
	return true
end

function RoleService.Cleanup(player: PlayerRef)
	sessions[player] = nil
end

function RoleService.Start()
	if started then
		return
	end
	started = true

	local function onPlayerAdded(player: Player)
		if sessions[player] ~= nil then
			return
		end
		RoleService.InitPlayer(player)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player: Player)
		RoleService.Cleanup(player)
	end)

	clientReadyRemote.OnServerEvent:Connect(function(player: Player, ...: any)
		if select("#", ...) > 0 then
			return
		end
		RoleService.HandleClientReady(player)
	end)

	startRequestRemote.OnServerEvent:Connect(function(player: Player, ...: any)
		if select("#", ...) > 0 then
			return
		end
		RoleService.HandleStartRequest(player)
	end)

	roleRerollRemote.OnServerEvent:Connect(function(player: Player, ...: any)
		if select("#", ...) > 0 then
			return
		end
		RoleService.HandleReroll(player)
	end)

	roleConfirmRemote.OnServerEvent:Connect(function(player: Player, ...: any)
		if select("#", ...) > 0 then
			return
		end
		RoleService.HandleConfirm(player)
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end
end

return RoleService
