--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local PlayerStateService = require(ServerScriptService.Services.PlayerStateService)

type TestFn = (name: string, fn: () -> ()) -> ()

local function makeMockPlayer(name: string): Player
	local dummy = Instance.new("Folder")
	dummy.Name = name
	return (dummy :: any) :: Player
end

local function destroyMockPlayer(player: Player)
	local inst: Instance = player
	PlayerStateService.Reset(player)
	inst:Destroy()
end

return function(test: TestFn)
	test("PlayerStateService.Init sets starting stats from GameData and FUTURE_START", function()
		local p = makeMockPlayer("MockInit")
		PlayerStateService.Init(p, "Rider")

		assert(p:GetAttribute("Money") == 350, "Expected Money 350 for Rider")
		assert(p:GetAttribute("Health") == 70, "Expected Health 70 for Rider")
		assert(p:GetAttribute("FutureIndex") == Constants.FUTURE_START, "Expected FutureIndex FUTURE_START")
		assert((p :: any):FindFirstChild("leaderstats") == nil, "Must not create leaderstats")

		destroyMockPlayer(p)
	end)

	test("PlayerStateService.AddMoney clamps at 0 and syncs Attribute", function()
		local p = makeMockPlayer("MockMoney")
		PlayerStateService.Init(p, "Rider")

		local afterSub = PlayerStateService.AddMoney(p, -9999)
		assert(afterSub == 0, "Money must clamp at 0")
		assert(p:GetAttribute("Money") == 0, "Money attribute must be 0")

		local afterAdd = PlayerStateService.AddMoney(p, 1250)
		assert(afterAdd == 1250, "Money must increase to 1250")
		assert(p:GetAttribute("Money") == 1250, "Money attribute must be 1250")

		destroyMockPlayer(p)
	end)

	test("PlayerStateService.AddHealth clamps 0..100 and fires HealthDepleted at 0", function()
		local p = makeMockPlayer("MockHealth")
		PlayerStateService.Init(p, "Rider")

		local depletedCount = 0
		local depletedTarget: any = nil
		local conn = PlayerStateService.HealthDepleted.Event:Connect(function(target: Player)
			if target == p then
				depletedCount += 1
				depletedTarget = target
			end
		end)

		local high = PlayerStateService.AddHealth(p, 500)
		assert(high == 100, "Health must clamp at 100")
		assert(p:GetAttribute("Health") == 100, "Health attribute must be 100")
		assert(depletedCount == 0, "HealthDepleted must not fire at 100")

		local low = PlayerStateService.AddHealth(p, -250)
		task.wait()
		assert(low == 0, "Health must clamp at 0")
		assert(p:GetAttribute("Health") == 0, "Health attribute must be 0")
		assert(depletedCount == 1 and depletedTarget == p, "HealthDepleted must fire once when reaching 0")

		-- Already 0: subtracting again stays 0 and does not fire again
		local stillLow = PlayerStateService.AddHealth(p, -10)
		task.wait()
		assert(stillLow == 0, "Health must stay at 0")
		assert(depletedCount == 1, "HealthDepleted must not double-fire when already 0")

		conn:Disconnect()
		destroyMockPlayer(p)
	end)

	test("PlayerStateService.AddFutureIndex clamps 0..100", function()
		local p = makeMockPlayer("MockFuture")
		PlayerStateService.Init(p, "Journalist")

		local high = PlayerStateService.AddFutureIndex(p, 500)
		assert(high == 100, "FutureIndex must clamp at 100")
		assert(p:GetAttribute("FutureIndex") == 100, "FutureIndex attribute must be 100")

		local low = PlayerStateService.AddFutureIndex(p, -500)
		assert(low == 0, "FutureIndex must clamp at 0")
		assert(p:GetAttribute("FutureIndex") == 0, "FutureIndex attribute must be 0")

		destroyMockPlayer(p)
	end)

	test("PlayerStateService.GetTier boundaries at 65, 64, 40, 39", function()
		local p = makeMockPlayer("MockTier")
		PlayerStateService.Init(p, "Journalist")

		-- FUTURE_START = 50 -> +15 = 65 -> Good
		PlayerStateService.AddFutureIndex(p, 15)
		assert(p:GetAttribute("FutureIndex") == 65, "Expected FutureIndex 65")
		assert(PlayerStateService.GetTier(p) == "Good", "65 must be Good")

		-- 65 -> -1 = 64 -> Mid
		PlayerStateService.AddFutureIndex(p, -1)
		assert(p:GetAttribute("FutureIndex") == 64, "Expected FutureIndex 64")
		assert(PlayerStateService.GetTier(p) == "Mid", "64 must be Mid")

		-- 64 -> -24 = 40 -> Mid
		PlayerStateService.AddFutureIndex(p, -24)
		assert(p:GetAttribute("FutureIndex") == 40, "Expected FutureIndex 40")
		assert(PlayerStateService.GetTier(p) == "Mid", "40 must be Mid")

		-- 40 -> -1 = 39 -> Bad
		PlayerStateService.AddFutureIndex(p, -1)
		assert(p:GetAttribute("FutureIndex") == 39, "Expected FutureIndex 39")
		assert(PlayerStateService.GetTier(p) == "Bad", "39 must be Bad")

		destroyMockPlayer(p)
	end)

	test("PlayerStateService SetFlag and HasFlag sync Flag_<NAME> Attribute", function()
		local p = makeMockPlayer("MockFlag")
		PlayerStateService.Init(p, "Conservationist")

		assert(PlayerStateService.HasFlag(p, "STORY_VERIFIED") == false, "Flag must be false initially")
		assert(p:GetAttribute("Flag_STORY_VERIFIED") == nil, "Flag attribute must be nil initially")

		PlayerStateService.SetFlag(p, "STORY_VERIFIED")
		assert(PlayerStateService.HasFlag(p, "STORY_VERIFIED") == true, "Flag must be true after SetFlag")
		assert(p:GetAttribute("Flag_STORY_VERIFIED") == true, "Flag_<NAME> attribute must be true")

		destroyMockPlayer(p)
	end)

	test("PlayerStateService isolates players and clears state on Reset", function()
		local p1 = makeMockPlayer("MockP1")
		local p2 = makeMockPlayer("MockP2")

		PlayerStateService.Init(p1, "Rider")
		PlayerStateService.Init(p2, "Conservationist")

		PlayerStateService.AddMoney(p1, 500)
		PlayerStateService.SetFlag(p1, "TEST_FLAG")

		assert(p1:GetAttribute("Money") == 850, "p1 Money should be 850")
		assert(p2:GetAttribute("Money") == 200, "p2 Money must remain 200")
		assert(PlayerStateService.HasFlag(p2, "TEST_FLAG") == false, "p2 must not inherit p1 flags")

		PlayerStateService.Reset(p1)
		assert(p1:GetAttribute("Money") == nil, "Reset must clear Money attribute")
		assert(p1:GetAttribute("Health") == nil, "Reset must clear Health attribute")
		assert(p1:GetAttribute("FutureIndex") == nil, "Reset must clear FutureIndex attribute")
		assert(p1:GetAttribute("Flag_TEST_FLAG") == nil, "Reset must clear Flag_* attributes")
		assert(PlayerStateService.HasFlag(p1, "TEST_FLAG") == false, "HasFlag must be false after Reset")

		destroyMockPlayer(p1)
		destroyMockPlayer(p2)
	end)

	test("PlayerStateService has no background task mutating stats automatically", function()
		local p = makeMockPlayer("MockNoAutoDecay")
		PlayerStateService.Init(p, "Rider")

		local m0 = p:GetAttribute("Money")
		local h0 = p:GetAttribute("Health")
		local f0 = p:GetAttribute("FutureIndex")

		task.wait(0.25)

		assert(p:GetAttribute("Money") == m0, "Money changed without command")
		assert(p:GetAttribute("Health") == h0, "Health changed without command")
		assert(p:GetAttribute("FutureIndex") == f0, "FutureIndex changed without command")

		destroyMockPlayer(p)
	end)
end
