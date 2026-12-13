--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local GameData = require(ReplicatedStorage.Shared.GameData)
local PlayerStateService = require(ServerScriptService.Services.PlayerStateService)
local RoleService = require(ServerScriptService.Services.RoleService)

type TestFn = (name: string, fn: () -> ()) -> ()

local function makeMockPlayer(name: string): Player
	local dummy = Instance.new("Folder")
	dummy.Name = name
	return (dummy :: any) :: Player
end

local function destroyMockPlayer(player: Player)
	local inst: Instance = player
	RoleService.Cleanup(player)
	PlayerStateService.Reset(player)
	inst:Destroy()
end

local function makeSet(list: { string }): { [string]: boolean }
	local set: { [string]: boolean } = {}
	for _, item in ipairs(list) do
		set[item] = true
	end
	return set
end

return function(test: TestFn)
	test("RoleService.RollPair stays within ENABLED_* across 300 rolls", function()
		local allowedProvinces = makeSet(Constants.ENABLED_PROVINCES)
		local allowedJobs = makeSet(Constants.ENABLED_JOBS)

		for i = 1, 300 do
			local province, job = RoleService.RollPair(nil)
			assert(allowedProvinces[province] == true, string.format("Roll %d produced non-enabled province: %s", i, tostring(province)))
			assert(allowedJobs[job] == true, string.format("Roll %d produced non-enabled job: %s", i, tostring(job)))
		end
	end)

	test("RoleService reroll succeeds once and rejects second reroll", function()
		local p = makeMockPlayer("MockRerollLimit")
		local offer1 = RoleService.BeginRolling(p)
		assert(p:GetAttribute("Stage") == "Rolling", "Initial Stage must be Rolling")
		assert(offer1.rerollsLeft == Constants.MAX_REROLLS, "Initial rerollsLeft must equal MAX_REROLLS")

		local ok1, offer2 = RoleService.HandleReroll(p)
		assert(ok1 == true and offer2 ~= nil, "First reroll must succeed")
		assert((offer2 :: any).rerollsLeft == Constants.MAX_REROLLS - 1, "rerollsLeft must decrement by 1")

		local ok2, offer3 = RoleService.HandleReroll(p)
		assert(ok2 == false and offer3 == nil, "Second reroll must be rejected when MAX_REROLLS = 1")

		local current = RoleService.GetOffer(p)
		assert(current ~= nil, "Current offer must remain available")
		assert((current :: any).province == (offer2 :: any).province and (current :: any).job == (offer2 :: any).job, "Rejected reroll must not mutate offer")

		destroyMockPlayer(p)
	end)

	test("RoleService reroll never returns the exact same (province, job) pair", function()
		for i = 1, 50 do
			local p = makeMockPlayer("MockNoDup_" .. tostring(i))
			local offer1 = RoleService.BeginRolling(p)
			local ok, offer2 = RoleService.HandleReroll(p)
			assert(ok == true and offer2 ~= nil, "Reroll must succeed")
			local isSame = (offer2 :: any).province == offer1.province and (offer2 :: any).job == offer1.job
			assert(not isSame, string.format("Reroll #%d repeated same pair (%s, %s)", i, offer1.province, offer1.job))
			destroyMockPlayer(p)
		end
	end)

	test("RoleService.HandleConfirm locks Province, Job, calls PlayerStateService.Init, and sets PickingCard", function()
		local p = makeMockPlayer("MockConfirm")
		local offer = RoleService.BeginRolling(p)

		local ok = RoleService.HandleConfirm(p)
		assert(ok == true, "Confirm in Rolling stage must succeed")
		assert(p:GetAttribute("Province") == offer.province, "Province attribute must match confirmed offer")
		assert(p:GetAttribute("Job") == offer.job, "Job attribute must match confirmed offer")
		assert(p:GetAttribute("Stage") == "PickingCard", "Stage must transition to PickingCard")

		local jobData = GameData.Jobs[offer.job]
		assert(p:GetAttribute("Money") == jobData.start.Money, "Money must be initialized from job start stats")
		assert(p:GetAttribute("Health") == jobData.start.Health, "Health must be initialized from job start stats")
		assert(p:GetAttribute("FutureIndex") == Constants.FUTURE_START, "FutureIndex must be initialized to FUTURE_START")

		destroyMockPlayer(p)
	end)

	test("RoleService ignores Reroll and Confirm sent in wrong Stage without error", function()
		-- 1. Uninitialized player (no Stage)
		local uninit = makeMockPlayer("MockWrongStageUninit")
		local okR0 = RoleService.HandleReroll(uninit)
		local okC0 = RoleService.HandleConfirm(uninit)
		assert(okR0 == false and okC0 == false, "Uninitialized player requests must be ignored")
		destroyMockPlayer(uninit)

		-- 2. Player in PickingCard stage
		local p = makeMockPlayer("MockWrongStageActive")
		local offer = RoleService.BeginRolling(p)
		assert(RoleService.HandleConfirm(p) == true, "Initial confirm must succeed")
		assert(p:GetAttribute("Stage") == "PickingCard", "Stage should be PickingCard")

		local okR1 = RoleService.HandleReroll(p)
		local okC1 = RoleService.HandleConfirm(p)
		assert(okR1 == false, "Reroll in PickingCard must be ignored")
		assert(okC1 == false, "Confirm in PickingCard must be ignored")
		assert(p:GetAttribute("Stage") == "PickingCard", "Stage must stay PickingCard")
		assert(p:GetAttribute("Job") == offer.job, "Job must not change")

		-- 3. Player in Playing stage
		p:SetAttribute("Stage", "Playing")
		local okR2 = RoleService.HandleReroll(p)
		local okC2 = RoleService.HandleConfirm(p)
		assert(okR2 == false, "Reroll in Playing must be ignored")
		assert(okC2 == false, "Confirm in Playing must be ignored")
		assert(p:GetAttribute("Stage") == "Playing", "Stage must stay Playing")

		destroyMockPlayer(p)
	end)
end
