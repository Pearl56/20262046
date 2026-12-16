--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local RiderConstants = require(ReplicatedStorage.Shared.RiderConstants)
local RiderQuestData = require(ReplicatedStorage.Shared.RiderQuestData)
local PlayerStateService = require(script.Parent:WaitForChild("PlayerStateService") :: ModuleScript)

export type Q1Phase = "Cutscene" | "Pickup" | "Drop" | "JokeChoice" | "Completed"

export type Q1StatePayload = {
	phase: Q1Phase,
	orderIndex: number,
	totalOrders: number,
	orderTitle: string,
	targetName: string,
	targetMarker: string,
	itemKind: RiderQuestData.ItemKind,
	itemKindLabel: string,
	tutorialHint: string,
	durability: number,
	timeLeft: number,
	timeLimit: number,
	easyMode: boolean,
	nengRaceActive: boolean,
	nengProgress: number,
	summary: {
		stars: number,
		baseMoney: number,
		starBonus: number,
		tipMoney: number,
		nengBonus: number,
		totalMoney: number,
		jokeFriend: boolean,
		onTime: boolean,
		minDurability: number,
	}?,
}

type Q1Session = {
	phase: Q1Phase,
	orderIndex: number,
	durability: number,
	minDurability: number,
	orderElapsed: number,
	timeLeft: number,
	timeLimit: number,
	easyMode: boolean,
	failCount: number,
	nengRaceActive: boolean,
	nengRaceElapsed: number,
	nengBonusEarned: number,
	tipMoneyEarned: number,
	jokeAccepted: boolean,
	completedOnTime: boolean,
	loopToken: number,
	lastRemoteAt: { [string]: number },
}

local DEBOUNCE_SECONDS = 0.25

local DeliveryService = {}

local sessions: { [Player]: Q1Session } = {}
local started = false

local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")
local startQ1Remote = remotesFolder:WaitForChild("RiderStartQ1") :: RemoteEvent
local skipCutsceneRemote = remotesFolder:WaitForChild("RiderSkipCutscene") :: RemoteEvent
local obstacleHitRemote = remotesFolder:WaitForChild("RiderObstacleHit") :: RemoteEvent
local jokeChoiceRemote = remotesFolder:WaitForChild("RiderJokeChoice") :: RemoteEvent
local easyModeRemote = remotesFolder:WaitForChild("RiderEasyModeToggle") :: RemoteEvent
local stateRemote = remotesFolder:WaitForChild("RiderQ1State") :: RemoteEvent
local toastRemote = remotesFolder:WaitForChild("RiderToast") :: RemoteEvent

-- =========================================================================
-- ฟังก์ชันล้วนสำหรับคำนวณเกมเพลย์ (ทดสอบได้โดยไม่ใช้ Player จริง)
-- =========================================================================

function DeliveryService.ComputeCrashDurabilityLoss(itemKind: RiderQuestData.ItemKind, currentDurability: number): number
	local loss = 0
	if itemKind == "Dry" then
		loss = RiderConstants.DRY_CRASH_LOSS
	elseif itemKind == "Fragile" then
		loss = RiderConstants.FRAGILE_CRASH_LOSS
	end
	return math.clamp(currentDurability - loss, 0, RiderConstants.ITEM_DURABILITY_MAX)
end

function DeliveryService.ComputeTimeDurabilityLoss(
	itemKind: RiderQuestData.ItemKind,
	elapsedSec: number,
	waterLevel: number,
	currentDurability: number,
	dt: number
): number
	local loss = 0
	if itemKind == "HotFood" and elapsedSec > RiderConstants.HOT_FOOD_GRACE_SECONDS then
		loss += RiderConstants.HOT_FOOD_DECAY_PER_SEC * dt
	end
	if itemKind == "Medicine" and waterLevel >= 2 then
		loss += RiderConstants.MEDICINE_WATER_DECAY_PER_SEC * dt
	end
	return math.clamp(currentDurability - loss, 0, RiderConstants.ITEM_DURABILITY_MAX)
end

function DeliveryService.ComputeTipAmount(baseTip: number, durability: number): number
	if baseTip <= 0 then
		return 0
	end
	if durability >= RiderConstants.TIP_FULL_MIN then
		return math.floor(baseTip)
	elseif durability >= RiderConstants.TIP_HALF_MIN then
		return math.floor(baseTip * 0.5)
	else
		return 0
	end
end

function DeliveryService.ComputeStarsAndBonus(
	completedAll: boolean,
	finishedOnTime: boolean,
	minDurability: number,
	baseMoney: number
): (number, number)
	if not completedAll then
		return 0, 0
	end
	local stars = 1
	local mult = RiderConstants.STAR_BONUS_1
	if finishedOnTime then
		stars = 2
		mult = RiderConstants.STAR_BONUS_2
		if minDurability >= RiderConstants.TIP_FULL_MIN then
			stars = 3
			mult = RiderConstants.STAR_BONUS_3
		end
	end
	return stars, math.floor(baseMoney * mult + 0.5)
end

function DeliveryService.GetEffectiveTimeLimit(baseTime: number, easyMode: boolean, failCount: number): number
	local mult = 1 + math.max(0, failCount) * RiderConstants.Q1_RETRY_TIME_BONUS_STEP
	if easyMode then
		mult *= RiderConstants.EASY_MODE_TIME_MULT
	end
	return math.floor(baseTime * mult + 0.5)
end

-- =========================================================================
-- ลอจิกเซิร์ฟเวอร์ของเควส 1: รอบเช้า
-- =========================================================================

local function isDebounced(session: Q1Session, key: string): boolean
	local now = os.clock()
	local prev = session.lastRemoteAt[key]
	if prev ~= nil and (now - prev) < DEBOUNCE_SECONDS then
		return true
	end
	session.lastRemoteAt[key] = now
	return false
end

local function findMarkerPart(markerName: string): BasePart?
	local markers = Workspace:FindFirstChild("Markers")
	if not markers then
		return nil
	end
	local obj = markers:FindFirstChild(markerName)
	if obj and obj:IsA("BasePart") then
		return obj
	end
	return nil
end

local function pushState(player: Player, session: Q1Session, summary: any?)
	local order = RiderQuestData.Q1Orders[session.orderIndex] or RiderQuestData.Q1Orders[1]
	local isPickup = (session.phase == "Pickup")
	local targetMarker = if isPickup then order.pickupMarker else order.dropMarker
	local targetName = if isPickup then order.pickupNameTh else order.dropNameTh

	local payload: Q1StatePayload = {
		phase = session.phase,
		orderIndex = session.orderIndex,
		totalOrders = if session.jokeAccepted then 3 else 2,
		orderTitle = order.titleTh,
		targetName = targetName,
		targetMarker = targetMarker,
		itemKind = order.itemKind,
		itemKindLabel = order.itemKindLabelTh,
		tutorialHint = order.tutorialHintTh,
		durability = math.floor(session.durability + 0.5),
		timeLeft = math.max(0, math.ceil(session.timeLeft)),
		timeLimit = session.timeLimit,
		easyMode = session.easyMode,
		nengRaceActive = session.nengRaceActive,
		nengProgress = math.clamp(session.nengRaceElapsed / RiderConstants.Q1_NENG_RACE_DURATION, 0, 1),
		summary = summary,
	}
	stateRemote:FireClient(player, payload)
end

local function completeQuest1(player: Player, session: Q1Session)
	session.phase = "Completed"
	session.nengRaceActive = false
	session.loopToken += 1

	local stars, starBonus = DeliveryService.ComputeStarsAndBonus(
		true,
		session.completedOnTime,
		session.minDurability,
		RiderConstants.Q1_BASE_MONEY
	)
	local totalMoney = RiderConstants.Q1_BASE_MONEY + starBonus + session.tipMoneyEarned + session.nengBonusEarned
	local healthLoss = RiderConstants.Q1_HEALTH_DELTA
	if session.easyMode then
		healthLoss = math.floor(healthLoss * RiderConstants.EASY_MODE_HEALTH_LOSS_MULT)
	end

	PlayerStateService.AddMoney(player, totalMoney)
	PlayerStateService.AddHealth(player, healthLoss)

	pushState(player, session, {
		stars = stars,
		baseMoney = RiderConstants.Q1_BASE_MONEY,
		starBonus = starBonus,
		tipMoney = session.tipMoneyEarned,
		nengBonus = session.nengBonusEarned,
		totalMoney = totalMoney,
		jokeFriend = session.jokeAccepted,
		onTime = session.completedOnTime,
		minDurability = math.floor(session.minDurability + 0.5),
	})
end

local function startGameplayLoop(player: Player, session: Q1Session)
	session.loopToken += 1
	local myToken = session.loopToken

	task.spawn(function()
		local tickDt = 0.2
		while session.loopToken == myToken and player.Parent ~= nil do
			task.wait(tickDt)
			if session.loopToken ~= myToken or player.Parent == nil then
				break
			end
			if session.phase ~= "Pickup" and session.phase ~= "Drop" then
				continue
			end

			-- นับเวลาถอยหลัง (ไม่มีเกมโอเวอร์: หมดเวลาเพิ่มเวลาช่วยให้อัตโนมัติ)
			session.timeLeft -= tickDt
			if session.timeLeft <= 0 then
				session.completedOnTime = false
				session.failCount += 1
				local extra = math.floor(RiderConstants.Q1_TIME_LIMIT * RiderConstants.Q1_RETRY_TIME_BONUS_STEP)
				session.timeLeft = extra
				toastRemote:FireClient(player, string.format("หมดเวลา! เพิ่มเวลาให้อีก +%d วินาที ขับต่อได้เลย", extra))
			end

			local order = RiderQuestData.Q1Orders[session.orderIndex]
			if not order then
				break
			end

			-- คำนวณการเสื่อมสภาพสินค้าตามเวลา (อาหารร้อน)
			if session.phase == "Drop" then
				session.orderElapsed += tickDt
				session.durability = DeliveryService.ComputeTimeDurabilityLoss(
					order.itemKind,
					session.orderElapsed,
					0,
					session.durability,
					tickDt
				)
			end

			-- อัปเดตการแข่งกับพี่เหน่งในออเดอร์ 2
			if session.nengRaceActive then
				session.nengRaceElapsed += tickDt
				if session.nengRaceElapsed >= RiderConstants.Q1_NENG_RACE_DURATION then
					session.nengRaceActive = false
					toastRemote:FireClient(player, RiderQuestData.Q1MidLines.NENG_LOSE.text)
				end
			end

			-- ตรวจระยะถึง Marker รับ/ส่งของ
			local character = player.Character
			local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
			if root and root:IsA("BasePart") then
				local targetName = if session.phase == "Pickup" then order.pickupMarker else order.dropMarker
				local radius = if session.phase == "Pickup" then RiderConstants.Q1_PICKUP_RADIUS else RiderConstants.Q1_DROP_RADIUS
				local marker = findMarkerPart(targetName)
				if marker then
					local flatDist = Vector2.new(root.Position.X - marker.Position.X, root.Position.Z - marker.Position.Z).Magnitude
					if flatDist <= radius then
						if session.phase == "Pickup" then
							session.phase = "Drop"
							session.durability = RiderConstants.ITEM_DURABILITY_MAX
							session.orderElapsed = 0
							toastRemote:FireClient(player, "รับของแล้ว! " .. order.titleTh)

							if order.startsNengRace then
								session.nengRaceActive = true
								session.nengRaceElapsed = 0
								toastRemote:FireClient(player, "พี่เหน่ง: " .. RiderQuestData.Q1MidLines.NENG_DARE.text)
							end
						elseif session.phase == "Drop" then
							session.minDurability = math.min(session.minDurability, session.durability)
							local tip = DeliveryService.ComputeTipAmount(order.tipBase, session.durability)
							session.tipMoneyEarned += tip

							if order.startsNengRace and session.nengRaceActive then
								session.nengRaceActive = false
								session.nengBonusEarned = RiderConstants.Q1_NENG_RACE_BONUS
								toastRemote:FireClient(player, "พี่เหน่ง: " .. RiderQuestData.Q1MidLines.NENG_WIN.text)
							else
								toastRemote:FireClient(player, string.format("ส่งสำเร็จ! (สภาพ %d%% · ทิป +%d฿)", math.floor(session.durability + 0.5), tip))
							end

							-- จบออเดอร์ 2 -> ขึ้นตัวเลือกย่อยลุงโจ๊ก
							if session.orderIndex == 2 then
								session.phase = "JokeChoice"
								pushState(player, session)
								continue
							elseif session.orderIndex >= 3 then
								completeQuest1(player, session)
								break
							else
								session.orderIndex += 1
								session.phase = "Pickup"
								session.durability = RiderConstants.ITEM_DURABILITY_MAX
							end
						end
					end
				end
			end

			pushState(player, session)
		end
	end)
end

function DeliveryService.StartQuest1ForPlayer(player: Player, skipCutscene: boolean?)
	local existing = sessions[player]
	local easyMode = if existing then existing.easyMode else false
	local failCount = if existing then existing.failCount else 0
	if existing then
		existing.loopToken += 1
	end

	local limit = DeliveryService.GetEffectiveTimeLimit(RiderConstants.Q1_TIME_LIMIT, easyMode, failCount)
	local session: Q1Session = {
		phase = if skipCutscene then "Pickup" else "Cutscene",
		orderIndex = 1,
		durability = RiderConstants.ITEM_DURABILITY_MAX,
		minDurability = RiderConstants.ITEM_DURABILITY_MAX,
		orderElapsed = 0,
		timeLeft = limit,
		timeLimit = limit,
		easyMode = easyMode,
		failCount = failCount,
		nengRaceActive = false,
		nengRaceElapsed = 0,
		nengBonusEarned = 0,
		tipMoneyEarned = 0,
		jokeAccepted = false,
		completedOnTime = true,
		loopToken = 0,
		lastRemoteAt = {},
	}
	sessions[player] = session

	-- วาร์ปตัวละครไปจุดเริ่มเควส 1 (ซอยตลาดเช้า)
	local startMarker = findMarkerPart("Marker_Q1_Start")
	if startMarker and player.Character then
		player.Character:PivotTo(startMarker.CFrame + Vector3.new(0, 3.5, 0))
	end

	pushState(player, session)
	if session.phase == "Pickup" then
		startGameplayLoop(player, session)
	end
end

function DeliveryService.Start()
	if started then
		return
	end
	started = true

	local function onPlayerAdded(player: Player)
		PlayerStateService.Init(player, "Rider")
		player:SetAttribute("Province", "Bangkok")
		player:SetAttribute("Job", "Rider")
		player:SetAttribute("CardId", "RIDER_TON")
		player:SetAttribute("Stage", "Playing")

		task.delay(0.4, function()
			if player.Parent ~= nil and sessions[player] == nil then
				DeliveryService.StartQuest1ForPlayer(player, false)
			end
		end)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player: Player)
		local s = sessions[player]
		if s then
			s.loopToken += 1
			sessions[player] = nil
		end
	end)

	skipCutsceneRemote.OnServerEvent:Connect(function(player: Player, ...: any)
		if select("#", ...) > 0 then return end
		local session = sessions[player]
		if not session or isDebounced(session, "Skip") or session.phase ~= "Cutscene" then
			return
		end
		session.phase = "Pickup"
		pushState(player, session)
		startGameplayLoop(player, session)
	end)

	obstacleHitRemote.OnServerEvent:Connect(function(player: Player, ...: any)
		if select("#", ...) > 0 then return end
		local session = sessions[player]
		if not session or isDebounced(session, "Hit") then
			return
		end
		if session.phase ~= "Drop" or session.easyMode then
			return
		end
		local order = RiderQuestData.Q1Orders[session.orderIndex]
		if not order then return end
		session.durability = DeliveryService.ComputeCrashDurabilityLoss(order.itemKind, session.durability)
		pushState(player, session)
	end)

	jokeChoiceRemote.OnServerEvent:Connect(function(player: Player, ...: any)
		if select("#", ...) ~= 1 then return end
		local accept = ...
		if type(accept) ~= "boolean" then return end
		local session = sessions[player]
		if not session or isDebounced(session, "Joke") or session.phase ~= "JokeChoice" then
			return
		end
		if accept then
			session.jokeAccepted = true
			PlayerStateService.SetFlag(player, "JOKE_FRIEND")
			session.orderIndex = 3
			session.phase = "Pickup"
			session.durability = RiderConstants.ITEM_DURABILITY_MAX
			toastRemote:FireClient(player, "ได้รับธง JOKE_FRIEND! ไปรับโจ๊กร้อนจากลุงโจ๊กเลย")
			pushState(player, session)
		else
			session.jokeAccepted = false
			completeQuest1(player, session)
		end
	end)

	easyModeRemote.OnServerEvent:Connect(function(player: Player, ...: any)
		if select("#", ...) ~= 1 then return end
		local enabled = ...
		if type(enabled) ~= "boolean" then return end
		local session = sessions[player]
		if not session or isDebounced(session, "Easy") then
			return
		end
		session.easyMode = enabled
		if enabled then
			session.timeLeft = math.floor(session.timeLeft * RiderConstants.EASY_MODE_TIME_MULT)
		end
		pushState(player, session)
	end)

	startQ1Remote.OnServerEvent:Connect(function(player: Player, ...: any)
		if select("#", ...) > 0 then return end
		local session = sessions[player]
		if session and isDebounced(session, "Restart") then
			return
		end
		DeliveryService.StartQuest1ForPlayer(player, true)
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end
end

return DeliveryService
