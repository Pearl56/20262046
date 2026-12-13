--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local RoleService = require(ServerScriptService.Services.RoleService)

type TestFn = (name: string, fn: () -> ()) -> ()

-- ตารางจำลองแทน Player (ไม่ใช้ Instance.new)
local function makeMockPlayer(userId: number): RoleService.MockPlayer
	local attrs: { [string]: any } = {}
	local mock: any = {
		UserId = userId,
		attributes = attrs,
	}
	function mock:SetAttribute(name: string, value: any)
		attrs[name] = value
	end
	function mock:GetAttribute(name: string): any
		return attrs[name]
	end
	return mock :: RoleService.MockPlayer
end

local function makeSet(list: { string }): { [string]: boolean }
	local set: { [string]: boolean } = {}
	for _, item in ipairs(list) do
		set[item] = true
	end
	return set
end

return function(test: TestFn)
	test("RoleService.RollPair stays within ENABLED_* across 300 pure rolls", function()
		local allowedProvinces = makeSet(Constants.ENABLED_PROVINCES)
		local allowedJobs = makeSet(Constants.ENABLED_JOBS)
		local rng = Random.new(20262046)

		for i = 1, 300 do
			local province, job = RoleService.RollPair(rng, nil)
			assert(allowedProvinces[province] == true, string.format("Roll %d produced non-enabled province: %s", i, tostring(province)))
			assert(allowedJobs[job] == true, string.format("Roll %d produced non-enabled job: %s", i, tostring(job)))
		end
	end)

	test("RoleService.RollPair avoids all previously excluded pairs", function()
		local rng = Random.new(999)
		local excluded: { RoleService.RolePair } = {
			{ province = "Bangkok", job = "Rider" },
			{ province = "Bangkok", job = "Journalist" },
		}

		for i = 1, 30 do
			local province, job = RoleService.RollPair(rng, excluded)
			assert(province == "Bangkok" and job == "Conservationist", string.format("Roll %d returned excluded pair (%s, %s)", i, province, job))
		end
	end)

	test("RoleService ignores StartRequest before ClientReady and accepts ClientReady once", function()
		local p = makeMockPlayer(1001)
		assert(RoleService.InitPlayer(p, Random.new(101)) == true, "InitPlayer must succeed")
		assert(RoleService.GetStage(p) == "Lobby", "Initial Stage must be Lobby")
		assert((p :: any):GetAttribute("Stage") == "Lobby", "Stage attribute must mirror Lobby")
		assert(RoleService.GetOffer(p) == nil, "Must not create offer before StartRequest")

		-- ส่ง StartRequest ก่อน ClientReady ต้องถูกเมิน
		local okEarly, offerEarly = RoleService.HandleStartRequest(p, 10)
		assert(okEarly == false and offerEarly == nil, "StartRequest before ClientReady must be ignored")
		assert(RoleService.GetStage(p) == "Lobby", "Stage must remain Lobby")

		-- ส่ง ClientReady ครั้งแรกผ่าน ครั้งที่สองถูกเมิน
		assert(RoleService.HandleClientReady(p, 11) == true, "First ClientReady must succeed")
		assert(RoleService.IsClientReady(p) == true, "IsClientReady must be true")
		assert(RoleService.HandleClientReady(p, 12) == false, "Second ClientReady must be ignored")

		-- ส่ง StartRequest หลัง ClientReady ต้องเข้าสู่ Rolling และคืน offer
		local okStart, offer = RoleService.HandleStartRequest(p, 13)
		assert(okStart == true and offer ~= nil, "StartRequest after ClientReady must succeed")
		assert(RoleService.GetStage(p) == "Rolling", "Stage must transition to Rolling")
		assert((p :: any):GetAttribute("Stage") == "Rolling", "Stage attribute must mirror Rolling")
		assert((offer :: any).rerollsLeft == Constants.MAX_REROLLS, "Initial rerollsLeft must equal MAX_REROLLS")

		RoleService.Cleanup(p)
	end)

	test("RoleService reroll succeeds once, avoids history, and rejects second reroll", function()
		for i = 1, 50 do
			local p = makeMockPlayer(2000 + i)
			RoleService.InitPlayer(p, Random.new(3000 + i))
			assert(RoleService.HandleClientReady(p, 1) == true, "ClientReady must succeed")

			local okStart, offer1 = RoleService.HandleStartRequest(p, 2)
			assert(okStart == true and offer1 ~= nil, "StartRequest must succeed")

			local okR1, offer2 = RoleService.HandleReroll(p, 3)
			assert(okR1 == true and offer2 ~= nil, "First reroll must succeed")
			assert((offer2 :: any).rerollsLeft == Constants.MAX_REROLLS - 1, "rerollsLeft must decrement by 1")

			local isSame = (offer2 :: any).province == (offer1 :: any).province and (offer2 :: any).job == (offer1 :: any).job
			assert(not isSame, string.format("Reroll #%d repeated previous pair (%s, %s)", i, (offer1 :: any).province, (offer1 :: any).job))

			local history = RoleService.GetHistory(p)
			assert(#history == 2, "History must record both rolled pairs")

			-- รอเลย debounce แล้วลอง reroll ครั้งที่ 2 ต้องถูกปฏิเสธเพราะสิทธิ์หมด
			local okR2, offer3 = RoleService.HandleReroll(p, 10)
			assert(okR2 == false and offer3 == nil, "Second reroll must be rejected when MAX_REROLLS = 1")

			local current = RoleService.GetOffer(p)
			assert(current ~= nil, "Current offer must remain available")
			assert((current :: any).province == (offer2 :: any).province and (current :: any).job == (offer2 :: any).job, "Rejected reroll must not mutate offer")

			RoleService.Cleanup(p)
		end
	end)

	test("RoleService.HandleConfirm locks role, sets PickingCard, and does not call PlayerStateService", function()
		local p = makeMockPlayer(4001)
		RoleService.InitPlayer(p, Random.new(4001))
		assert(RoleService.HandleClientReady(p, 1) == true, "ClientReady must succeed")

		local okStart, offer = RoleService.HandleStartRequest(p, 2)
		assert(okStart == true and offer ~= nil, "StartRequest must succeed")

		local okConfirm = RoleService.HandleConfirm(p, 3)
		assert(okConfirm == true, "Confirm in Rolling must succeed")
		assert(RoleService.GetStage(p) == "PickingCard", "Stage must transition to PickingCard")
		assert((p :: any):GetAttribute("Stage") == "PickingCard", "Stage attribute must mirror PickingCard")

		local locked = RoleService.GetLockedRole(p)
		assert(locked ~= nil, "Locked role must be stored server-side")
		assert((locked :: any).province == (offer :: any).province, "Locked province mismatch")
		assert((locked :: any).job == (offer :: any).job, "Locked job mismatch")

		-- ยืนยันว่าไม่ได้เรียก PlayerStateService.Init ใน Lobby
		assert((p :: any):GetAttribute("Money") == nil, "Lobby RoleConfirm must not set Money")
		assert((p :: any):GetAttribute("Health") == nil, "Lobby RoleConfirm must not set Health")
		assert((p :: any):GetAttribute("FutureIndex") == nil, "Lobby RoleConfirm must not set FutureIndex")

		RoleService.Cleanup(p)
	end)

	test("RoleService ignores Remotes sent in wrong Stage and trusts server table over Stage Attribute", function()
		-- 1. ผู้เล่นที่ยังไม่ได้ Init
		local uninit = makeMockPlayer(5001)
		assert(RoleService.HandleClientReady(uninit, 1) == false, "Uninit ClientReady must be ignored")
		assert(RoleService.HandleStartRequest(uninit, 2) == false, "Uninit StartRequest must be ignored")
		assert(RoleService.HandleReroll(uninit, 3) == false, "Uninit Reroll must be ignored")
		assert(RoleService.HandleConfirm(uninit, 4) == false, "Uninit Confirm must be ignored")

		-- 2. Stage = Lobby ส่ง Reroll / Confirm ต้องถูกเมิน แม้แก้ Attribute Stage เป็น Rolling
		local p = makeMockPlayer(5002)
		local pMock: any = p
		RoleService.InitPlayer(p, Random.new(5002))
		assert(RoleService.HandleClientReady(p, 1) == true, "ClientReady must succeed")
		pMock:SetAttribute("Stage", "Rolling") -- ปลอม Attribute
		assert(RoleService.HandleReroll(p, 2) == false, "Reroll in Lobby must be ignored even if Attribute tampered")
		assert(RoleService.HandleConfirm(p, 3) == false, "Confirm in Lobby must be ignored even if Attribute tampered")
		assert(RoleService.GetStage(p) == "Lobby", "Server stage must still be Lobby")

		-- 3. Stage = Rolling ส่ง StartRequest ซ้ำต้องถูกเมิน
		local okStart = RoleService.HandleStartRequest(p, 4)
		assert(okStart == true, "StartRequest in Lobby must succeed")
		assert(RoleService.HandleStartRequest(p, 5) == false, "StartRequest in Rolling must be ignored")

		-- 4. Stage = PickingCard ส่ง StartRequest / Reroll / Confirm ต้องถูกเมิน
		assert(RoleService.HandleConfirm(p, 6) == true, "Confirm in Rolling must succeed")
		assert(RoleService.HandleStartRequest(p, 7) == false, "StartRequest in PickingCard must be ignored")
		assert(RoleService.HandleReroll(p, 8) == false, "Reroll in PickingCard must be ignored")
		assert(RoleService.HandleConfirm(p, 9) == false, "Confirm in PickingCard must be ignored")

		-- 5. Stage = Teleporting ส่งทุก Remote ต้องถูกเมิน
		assert(RoleService.SetStage(p, "Teleporting") == true, "SetStage Teleporting must succeed")
		assert(RoleService.HandleClientReady(p, 10) == false, "ClientReady in Teleporting must be ignored")
		assert(RoleService.HandleStartRequest(p, 11) == false, "StartRequest in Teleporting must be ignored")
		assert(RoleService.HandleReroll(p, 12) == false, "Reroll in Teleporting must be ignored")
		assert(RoleService.HandleConfirm(p, 13) == false, "Confirm in Teleporting must be ignored")

		RoleService.Cleanup(p)
	end)

	test("RoleService debounces rapid duplicate Remote requests per player without error", function()
		local p = makeMockPlayer(6001)
		RoleService.InitPlayer(p, Random.new(6001))

		-- ส่ง StartRequest ตอนยังไม่ ready (ถูกเมินและเริ่มนับ debounce ของ StartRequest ที่ 10.0)
		assert(RoleService.HandleStartRequest(p, 10.0) == false, "Early StartRequest must fail")

		-- กด ClientReady ซ้ำทันทีในเวลาเดียวกัน
		assert(RoleService.HandleClientReady(p, 10.05) == true, "First ClientReady must succeed")
		assert(RoleService.HandleClientReady(p, 10.10) == false, "Rapid ClientReady must be ignored")

		-- แม้ Stage=Lobby และ clientReady=true แล้ว แต่ยังอยู่ในช่วง debounce ของ StartRequest (10.15 - 10.0 < 0.25) ต้องถูกบล็อก
		local okDebouncedStart = RoleService.HandleStartRequest(p, 10.15)
		assert(okDebouncedStart == false, "StartRequest within debounce window must be blocked even when ready")
		assert(RoleService.GetStage(p) == "Lobby", "Debounced StartRequest must not change Stage")

		-- พ้นช่วง debounce แล้ว StartRequest ต้องผ่าน และกดซ้ำทันทีต้องถูกเมิน
		local okS1 = RoleService.HandleStartRequest(p, 10.30)
		local okS2 = RoleService.HandleStartRequest(p, 10.35)
		assert(okS1 == true, "StartRequest after debounce window must succeed")
		assert(okS2 == false, "Rapid duplicate StartRequest must be debounced")

		-- กด Reroll รัวๆ ภายในช่วง debounce
		local okR1 = RoleService.HandleReroll(p, 10.40)
		local okR2 = RoleService.HandleReroll(p, 10.45)
		assert(okR1 == true, "First Reroll must succeed")
		assert(okR2 == false, "Rapid Reroll must be debounced")

		-- กด Confirm รัวๆ ภายในช่วง debounce
		local okC1 = RoleService.HandleConfirm(p, 10.50)
		local okC2 = RoleService.HandleConfirm(p, 10.55)
		assert(okC1 == true, "First Confirm must succeed")
		assert(okC2 == false, "Rapid Confirm must be debounced")

		-- ทดสอบว่า debounce แยกตามผู้เล่น (ผู้เล่นอีกคนกดเวลาเดียวกันต้องผ่าน)
		local p2 = makeMockPlayer(6002)
		RoleService.InitPlayer(p2, Random.new(6002))
		assert(RoleService.HandleClientReady(p2, 10.05) == true, "Debounce must be isolated per player")
		local okP2Start = RoleService.HandleStartRequest(p2, 10.15)
		assert(okP2Start == true, "Other player StartRequest must not be blocked by first player")

		RoleService.Cleanup(p)
		RoleService.Cleanup(p2)
	end)
end
