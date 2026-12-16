--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local GameData = require(ReplicatedStorage.Shared.GameData)
local RoleService = require(script.Parent:WaitForChild("RoleService") :: ModuleScript)

export type PlayerRef = RoleService.PlayerRef
export type StartWorldHandler = (player: PlayerRef) -> ()

type CardSession = {
	jobId: string,
	offeredCardIds: { string },
	pickedCardId: string?,
	lastPickAt: number?,
}

local DEBOUNCE_SECONDS = 0.25

local CardService = {}
CardService.DEBOUNCE_SECONDS = DEBOUNCE_SECONDS

local sessions: { [PlayerRef]: CardSession } = {}
local started = false
local customStartWorldHandler: StartWorldHandler? = nil

local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")
local cardOfferRemote = remotesFolder:WaitForChild("CardOffer") :: RemoteEvent
local cardPickRemote = remotesFolder:WaitForChild("CardPick") :: RemoteEvent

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

local function copyStringList(list: { string }): { string }
	local out: { string } = {}
	for _, item in ipairs(list) do
		table.insert(out, item)
	end
	return out
end

-- ฟังก์ชันล้วนสำหรับดึงและสลับลำดับ cardId ของอาชีพที่กำหนด (ไม่แตะ Player)
function CardService.GetShuffledCardIds(jobId: string, random: Random): { string }
	assert(type(jobId) == "string", "CardService.GetShuffledCardIds: jobId ต้องเป็นข้อความ")
	assert(typeof(random) == "Random", "CardService.GetShuffledCardIds: random ต้องเป็น Random")

	local ids: { string } = {}
	for cardId, card in pairs(GameData.Cards) do
		if card.jobId == jobId then
			table.insert(ids, cardId)
		end
	end

	-- เรียงลำดับคงที่ก่อนสลับด้วย Fisher-Yates เพื่อให้ผลสม่ำเสมอเมื่อใช้ seed เดียวกัน
	table.sort(ids)
	for i = #ids, 2, -1 do
		local j = random:NextInteger(1, i)
		ids[i], ids[j] = ids[j], ids[i]
	end

	return ids
end

-- ฟังก์ชันล้วนสำหรับตรวจว่า cardId ที่ผู้เล่นส่งมาอยู่ในรายการที่เสนอและมีข้อมูลจริง
function CardService.IsValidCardOfferPick(offeredIds: { string }, cardId: any): boolean
	if type(offeredIds) ~= "table" or type(cardId) ~= "string" then
		return false
	end
	if GameData.Cards[cardId] == nil then
		return false
	end
	for _, offered in ipairs(offeredIds) do
		if offered == cardId then
			return true
		end
	end
	return false
end

-- เรียก StartWorld(player) จากตัวจัดการที่ลงทะเบียนไว้ หรือโมดูล TeleportService_Start (ข้อ 1.7)
local function invokeStartWorld(player: PlayerRef)
	if customStartWorldHandler ~= nil then
		customStartWorldHandler(player)
		return
	end

	local servicesFolder = ServerScriptService:FindFirstChild("Services")
	local teleportModule = if servicesFolder then servicesFolder:FindFirstChild("TeleportService_Start") else nil
	if teleportModule and teleportModule:IsA("ModuleScript") then
		local okReq, mod = pcall(require, teleportModule)
		if okReq and type(mod) == "table" and type(mod.StartWorld) == "function" then
			local okCall, err = pcall(mod.StartWorld, player)
			if not okCall then
				warn("CardService: StartWorld ล้มเหลว:", err)
			end
			return
		end
	end

	-- กรณียังไม่ได้ติดตั้งข้อ 1.7 ให้พิมพ์สถานะใน Studio เพื่อตรวจสอบลอจิกได้โดยไม่ error
	if isRealPlayer(player) and RunService:IsStudio() then
		local lockedRole = RoleService.GetLockedRole(player)
		local session = sessions[player]
		print(string.format(
			"[CardService] Stage=Teleporting รอเชื่อม StartWorld (ข้อ 1.7) | province=%s job=%s cardId=%s",
			if lockedRole then lockedRole.province else "nil",
			if lockedRole then lockedRole.job else "nil",
			if session and session.pickedCardId then session.pickedCardId else "nil"
		))
	end
end

-- ตั้งค่าตัวจัดการ StartWorld (ใช้สำหรับข้อ 1.7 และชุดทดสอบอัตโนมัติ)
function CardService.SetStartWorldHandler(handler: StartWorldHandler?)
	customStartWorldHandler = handler
end

-- สร้างและส่งรายการสแตมป์ตัวละคร (CardOffer) ให้ผู้เล่นเมื่อเข้าสู่ Stage PickingCard
function CardService.OfferCardsForPlayer(player: PlayerRef, jobId: string?, randomOverride: Random?): (boolean, { string }?)
	if not isValidPlayerRef(player) then
		return false, nil
	end

	-- ตรวจ Stage จริงจากตารางฝั่งเซิร์ฟเวอร์ (ห้ามอ่านจาก Attribute)
	if RoleService.GetStage(player) ~= "PickingCard" then
		return false, nil
	end

	local lockedRole = RoleService.GetLockedRole(player)
	if not lockedRole then
		return false, nil
	end

	local targetJob = jobId or lockedRole.job
	if type(targetJob) ~= "string" or targetJob ~= lockedRole.job then
		return false, nil
	end

	local offeredIds = CardService.GetShuffledCardIds(targetJob, randomOverride or Random.new())
	if #offeredIds == 0 then
		return false, nil
	end

	sessions[player] = {
		jobId = targetJob,
		offeredCardIds = offeredIds,
		pickedCardId = nil,
		lastPickAt = nil,
	}
	syncAttribute(player, "CardId", nil)

	local payload = copyStringList(offeredIds)
	if isRealPlayer(player) then
		cardOfferRemote:FireClient(player :: Player, payload)
	end
	return true, payload
end

-- รับคำขอเลือกตัวละคร (CardPick) พร้อมตรวจชนิดข้อมูล Stage เดิม รายการที่เสนอ และ debounce
function CardService.HandleCardPick(player: PlayerRef, cardId: any, now: number?): boolean
	if not isValidPlayerRef(player) then
		return false
	end

	local session = sessions[player]
	if not session then
		return false
	end

	local timestamp = now or os.clock()
	if session.lastPickAt ~= nil and (timestamp - session.lastPickAt) < DEBOUNCE_SECONDS then
		return false
	end
	session.lastPickAt = timestamp

	-- ตรวจชนิดข้อมูลของ cardId ก่อนเสมอ
	if type(cardId) ~= "string" then
		return false
	end

	-- ตรวจ Stage จริงฝั่งเซิร์ฟเวอร์และกันการเลือกซ้ำ
	if RoleService.GetStage(player) ~= "PickingCard" then
		return false
	end
	if session.pickedCardId ~= nil then
		return false
	end

	local lockedRole = RoleService.GetLockedRole(player)
	if not lockedRole or lockedRole.job ~= session.jobId then
		return false
	end

	if not CardService.IsValidCardOfferPick(session.offeredCardIds, cardId) then
		return false
	end

	local cardData = GameData.Cards[cardId]
	if not cardData or cardData.jobId ~= lockedRole.job then
		return false
	end

	-- ล็อกการ์ดที่เลือก เปลี่ยน Stage เป็น Teleporting แล้วส่งต่อไป StartWorld
	session.pickedCardId = cardId
	syncAttribute(player, "CardId", cardId)
	RoleService.SetStage(player, "Teleporting")

	invokeStartWorld(player)
	return true
end

function CardService.GetOfferedCards(player: PlayerRef): { string }?
	local session = sessions[player]
	if not session then
		return nil
	end
	return copyStringList(session.offeredCardIds)
end

function CardService.GetLockedCard(player: PlayerRef): string?
	local session = sessions[player]
	if not session then
		return nil
	end
	return session.pickedCardId
end

function CardService.ResetPlayer(player: PlayerRef)
	sessions[player] = nil
	if isValidPlayerRef(player) then
		syncAttribute(player, "CardId", nil)
	end
end

function CardService.Cleanup(player: PlayerRef)
	sessions[player] = nil
end

function CardService.Start()
	if started then
		return
	end
	started = true

	RoleService.RoleConfirmed.Event:Connect(function(player: Player, _provinceId: string, jobId: string)
		CardService.OfferCardsForPlayer(player, jobId)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		CardService.Cleanup(player)
	end)

	cardPickRemote.OnServerEvent:Connect(function(player: Player, ...: any)
		if select("#", ...) ~= 1 then
			return
		end
		local cardId = ...
		CardService.HandleCardPick(player, cardId)
	end)
end

return CardService
