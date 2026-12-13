--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local GameData = require(ReplicatedStorage.Shared.GameData)
local PlayerStateService = require(ServerScriptService.Services.PlayerStateService)

export type Stage = "Rolling" | "PickingCard" | "Playing"

export type RolePair = {
	province: string,
	job: string,
}

export type RoleOfferPayload = {
	province: string,
	job: string,
	rerollsLeft: number,
}

type RoleSession = {
	province: string,
	job: string,
	rerollsLeft: number,
	stage: Stage,
}

local RoleService = {}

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

local rng = Random.new()
local sessions: { [Player]: RoleSession } = {}
local started = false

local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")
local roleOfferRemote = remotesFolder:WaitForChild("RoleOffer") :: RemoteEvent
local roleRerollRemote = remotesFolder:WaitForChild("RoleReroll") :: RemoteEvent
local roleConfirmRemote = remotesFolder:WaitForChild("RoleConfirm") :: RemoteEvent

local function sendOfferIfRealPlayer(player: Player, payload: RoleOfferPayload)
	if typeof(player) == "Instance" and player:IsA("Player") then
		roleOfferRemote:FireClient(player, payload)
	end
end

local function makePayload(session: RoleSession): RoleOfferPayload
	return {
		province = session.province,
		job = session.job,
		rerollsLeft = session.rerollsLeft,
	}
end

local function isInRollingStage(player: Player): (boolean, RoleSession?)
	if typeof(player) ~= "Instance" then
		return false, nil
	end
	local session = sessions[player]
	if not session then
		return false, nil
	end
	local attrStage = player:GetAttribute("Stage")
	if session.stage ~= "Rolling" or attrStage ~= "Rolling" then
		return false, nil
	end
	return true, session
end

function RoleService.RollPair(exclude: RolePair?): (string, string)
	local candidates: { { province: string, job: string, weight: number } } = {}
	local totalWeight = 0

	for _, provinceId in ipairs(Constants.ENABLED_PROVINCES) do
		for _, jobId in ipairs(Constants.ENABLED_JOBS) do
			local isExcluded = exclude ~= nil and exclude.province == provinceId and exclude.job == jobId
			if not isExcluded then
				local jobData = GameData.Jobs[jobId]
				local weight = if jobData then jobData.weight else 1
				if weight > 0 then
					totalWeight += weight
					table.insert(candidates, {
						province = provinceId,
						job = jobId,
						weight = weight,
					})
				end
			end
		end
	end

	-- กรณีเปิดใช้งานเหลือคู่เดียวในระบบ ไม่สามารถเลี่ยงคู่เดิมได้
	if #candidates == 0 then
		if exclude ~= nil then
			return exclude.province, exclude.job
		end
		return Constants.ENABLED_PROVINCES[1], Constants.ENABLED_JOBS[1]
	end

	local pick = rng:NextNumber(0, totalWeight)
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

function RoleService.BeginRolling(player: Player): RoleOfferPayload
	assert(typeof(player) == "Instance", "RoleService.BeginRolling: player ต้องเป็น Instance")

	local province, job = RoleService.RollPair(nil)
	local session: RoleSession = {
		province = province,
		job = job,
		rerollsLeft = Constants.MAX_REROLLS,
		stage = "Rolling",
	}
	sessions[player] = session

	player:SetAttribute("Province", nil)
	player:SetAttribute("Job", nil)
	player:SetAttribute("CardId", nil)
	player:SetAttribute("Stage", "Rolling")

	local payload = makePayload(session)
	sendOfferIfRealPlayer(player, payload)
	return payload
end

function RoleService.HandleReroll(player: Player): (boolean, RoleOfferPayload?)
	local ok, session = isInRollingStage(player)
	if not ok or not session then
		return false, nil
	end

	if session.rerollsLeft <= 0 then
		return false, nil
	end

	local newProvince, newJob = RoleService.RollPair({
		province = session.province,
		job = session.job,
	})
	session.province = newProvince
	session.job = newJob
	session.rerollsLeft -= 1

	local payload = makePayload(session)
	sendOfferIfRealPlayer(player, payload)
	return true, payload
end

function RoleService.HandleConfirm(player: Player): boolean
	local ok, session = isInRollingStage(player)
	if not ok or not session then
		return false
	end

	session.stage = "PickingCard"

	player:SetAttribute("Province", session.province)
	player:SetAttribute("Job", session.job)
	PlayerStateService.Init(player, session.job)
	player:SetAttribute("Stage", "PickingCard")

	RoleService.RoleConfirmed:Fire(player, session.province, session.job)
	return true
end

function RoleService.GetOffer(player: Player): RoleOfferPayload?
	local session = sessions[player]
	if not session then
		return nil
	end
	return makePayload(session)
end

function RoleService.Cleanup(player: Player)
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
		RoleService.BeginRolling(player)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player: Player)
		RoleService.Cleanup(player)
	end)

	-- รองรับกรณีไคลเอนต์โหลดเสร็จทีหลังแล้วขอรับ RoleOffer เดิมซ้ำ (ไม่สุ่มใหม่)
	roleOfferRemote.OnServerEvent:Connect(function(player: Player)
		local ok, session = isInRollingStage(player)
		if not ok or not session then
			return
		end
		sendOfferIfRealPlayer(player, makePayload(session))
	end)

	roleRerollRemote.OnServerEvent:Connect(function(player: Player)
		RoleService.HandleReroll(player)
	end)

	roleConfirmRemote.OnServerEvent:Connect(function(player: Player)
		RoleService.HandleConfirm(player)
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end
end

return RoleService
