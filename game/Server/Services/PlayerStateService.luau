--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Shared.Constants)
local GameData = require(ReplicatedStorage.Shared.GameData)

export type Tier = GameData.Tier

type PlayerState = {
	Money: number,
	Health: number,
	FutureIndex: number,
	Flags: { [string]: boolean },
}

local FLAG_PREFIX = "Flag_"

local PlayerStateService = {}

-- BindableEvent ว่างไว้เมื่อ Health ถึง 0 (ไม่ทำให้ตัวละครตาย)
local healthDepletedEvent = script:FindFirstChild("HealthDepleted")
if not (healthDepletedEvent and healthDepletedEvent:IsA("BindableEvent")) then
	if healthDepletedEvent then
		healthDepletedEvent:Destroy()
	end
	local created = Instance.new("BindableEvent")
	created.Name = "HealthDepleted"
	created.Parent = script
	healthDepletedEvent = created
end
PlayerStateService.HealthDepleted = healthDepletedEvent :: BindableEvent

local states: { [Player]: PlayerState } = {}
local started = false

local function assertValidDelta(delta: number, fnName: string)
	if type(delta) ~= "number" or delta ~= delta or math.abs(delta) == math.huge then
		error(string.format("PlayerStateService.%s: delta ต้องเป็นตัวเลขที่ถูกต้อง", fnName), 3)
	end
end

local function getStateOrError(player: Player, fnName: string): PlayerState
	local state = states[player]
	if not state then
		error(string.format("PlayerStateService.%s: ผู้เล่นยังไม่ได้ถูก Init", fnName), 3)
	end
	return state
end

local function clearFlagAttributes(player: Player)
	for attrName in pairs(player:GetAttributes()) do
		if string.sub(attrName, 1, #FLAG_PREFIX) == FLAG_PREFIX then
			player:SetAttribute(attrName, nil)
		end
	end
end

function PlayerStateService.Start()
	if started then
		return
	end
	started = true

	Players.PlayerRemoving:Connect(function(player: Player)
		PlayerStateService.Reset(player)
	end)
end

function PlayerStateService.Init(player: Player, jobId: string)
	assert(typeof(player) == "Instance", "PlayerStateService.Init: player ต้องเป็น Instance")
	local job = GameData.Jobs[jobId]
	if not job then
		error(string.format("PlayerStateService.Init: ไม่พบ jobId '%s'", tostring(jobId)))
	end

	clearFlagAttributes(player)

	local state: PlayerState = {
		Money = math.max(0, job.start.Money),
		Health = math.clamp(job.start.Health, 0, 100),
		FutureIndex = math.clamp(Constants.FUTURE_START, 0, 100),
		Flags = {},
	}
	states[player] = state

	player:SetAttribute("Money", state.Money)
	player:SetAttribute("Health", state.Health)
	player:SetAttribute("FutureIndex", state.FutureIndex)
end

function PlayerStateService.AddMoney(player: Player, delta: number): number
	assertValidDelta(delta, "AddMoney")
	local state = getStateOrError(player, "AddMoney")

	state.Money = math.max(0, state.Money + delta)
	player:SetAttribute("Money", state.Money)
	return state.Money
end

function PlayerStateService.AddHealth(player: Player, delta: number): number
	assertValidDelta(delta, "AddHealth")
	local state = getStateOrError(player, "AddHealth")

	local prevHealth = state.Health
	state.Health = math.clamp(state.Health + delta, 0, 100)
	player:SetAttribute("Health", state.Health)

	if prevHealth > 0 and state.Health == 0 then
		PlayerStateService.HealthDepleted:Fire(player)
	end

	return state.Health
end

function PlayerStateService.AddFutureIndex(player: Player, delta: number): number
	assertValidDelta(delta, "AddFutureIndex")
	local state = getStateOrError(player, "AddFutureIndex")

	state.FutureIndex = math.clamp(state.FutureIndex + delta, 0, 100)
	player:SetAttribute("FutureIndex", state.FutureIndex)
	return state.FutureIndex
end

function PlayerStateService.SetFlag(player: Player, flag: string)
	if type(flag) ~= "string" or flag == "" then
		error("PlayerStateService.SetFlag: flag ต้องเป็นข้อความที่ไม่ว่าง")
	end
	local state = getStateOrError(player, "SetFlag")

	state.Flags[flag] = true
	player:SetAttribute(FLAG_PREFIX .. flag, true)
end

function PlayerStateService.HasFlag(player: Player, flag: string): boolean
	if type(flag) ~= "string" or flag == "" then
		return false
	end
	local state = states[player]
	if not state then
		return false
	end
	return state.Flags[flag] == true
end

function PlayerStateService.GetTier(player: Player): Tier
	local state = states[player]
	local futureIndex = if state then state.FutureIndex else Constants.FUTURE_START
	return GameData.GetTierFromValue(futureIndex)
end

function PlayerStateService.Reset(player: Player)
	if typeof(player) == "Instance" then
		clearFlagAttributes(player)
		player:SetAttribute("Money", nil)
		player:SetAttribute("Health", nil)
		player:SetAttribute("FutureIndex", nil)
	end
	states[player] = nil
end

return PlayerStateService
