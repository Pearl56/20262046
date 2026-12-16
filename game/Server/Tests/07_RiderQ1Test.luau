--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local RiderConstants = require(ReplicatedStorage.Shared.RiderConstants)
local RiderQuestData = require(ReplicatedStorage.Shared.RiderQuestData)
local DeliveryService = require(ServerScriptService.Services.DeliveryService)

type TestFn = (name: string, fn: () -> ()) -> ()

return function(test: TestFn)
	test("RiderConstants is frozen and matches Rider Gameplay Spec defaults", function()
		assert(table.isfrozen(RiderConstants), "RiderConstants must be frozen")
		assert(RiderConstants.SPEED_NORMAL == 28, "SPEED_NORMAL must be 28")
		assert(RiderConstants.SPEED_BOOST == 44, "SPEED_BOOST must be 44")
		assert(RiderConstants.BOOST_DURATION == 2.0, "BOOST_DURATION must be 2")
		assert(RiderConstants.BOOST_COOLDOWN == 6.0, "BOOST_COOLDOWN must be 6")
		assert(RiderConstants.HOP_HEIGHT == 4.0, "HOP_HEIGHT must be 4")
		assert(RiderConstants.STUMBLE_DURATION == 0.8, "STUMBLE_DURATION must be 0.8")
		assert(RiderConstants.FOV_NORMAL == 70 and RiderConstants.FOV_BOOST == 80, "FOV must be 70/80")
		assert(RiderConstants.Q1_TIME_LIMIT == 150, "Q1_TIME_LIMIT must be 150")
		assert(RiderConstants.Q1_BASE_MONEY == 120, "Q1_BASE_MONEY must be 120")
		assert(RiderConstants.Q1_NENG_RACE_BONUS == 50, "Q1_NENG_RACE_BONUS must be 50")
	end)

	test("DeliveryService item durability calculations follow spec for all 4 item kinds", function()
		-- Dry: -5 on crash; Fragile: -15 on crash; HotFood & Medicine: 0 on crash
		assert(DeliveryService.ComputeCrashDurabilityLoss("Dry", 100) == 95, "Dry crash must lose 5")
		assert(DeliveryService.ComputeCrashDurabilityLoss("Fragile", 100) == 85, "Fragile crash must lose 15")
		assert(DeliveryService.ComputeCrashDurabilityLoss("Fragile", 5) == 0, "Durability must clamp at 0")
		assert(DeliveryService.ComputeCrashDurabilityLoss("HotFood", 100) == 100, "HotFood crash must not lose directly")

		-- HotFood: grace 30s, then -1/s; Medicine: -5/s in water >= 2
		assert(DeliveryService.ComputeTimeDurabilityLoss("HotFood", 25, 0, 100, 1) == 100, "HotFood must not decay before 30s")
		assert(DeliveryService.ComputeTimeDurabilityLoss("HotFood", 35, 0, 100, 2) == 98, "HotFood must decay 1/s after 30s")
		assert(DeliveryService.ComputeTimeDurabilityLoss("Medicine", 10, 1, 100, 1) == 100, "Medicine safe in water level 1")
		assert(DeliveryService.ComputeTimeDurabilityLoss("Medicine", 10, 2, 100, 1) == 95, "Medicine must decay 5/s in water level 2")
	end)

	test("DeliveryService tip tiers and 1-3 star bonuses match spec", function()
		assert(DeliveryService.ComputeTipAmount(30, 70) == 30, "Durability >= 70 must give full tip")
		assert(DeliveryService.ComputeTipAmount(30, 69) == 15, "Durability 40..69 must give half tip")
		assert(DeliveryService.ComputeTipAmount(30, 40) == 15, "Durability 40 must give half tip")
		assert(DeliveryService.ComputeTipAmount(30, 39) == 0, "Durability < 40 must give 0 tip")

		local s1, b1 = DeliveryService.ComputeStarsAndBonus(true, false, 90, 120)
		assert(s1 == 1 and b1 == 0, "Completed late must give 1 star (0%)")

		local s2, b2 = DeliveryService.ComputeStarsAndBonus(true, true, 60, 120)
		assert(s2 == 2 and b2 == 24, "On time with durability < 70 must give 2 stars (+20%)")

		local s3, b3 = DeliveryService.ComputeStarsAndBonus(true, true, 70, 120)
		assert(s3 == 3 and b3 == 48, "On time with durability >= 70 must give 3 stars (+40%)")
	end)

	test("DeliveryService assist time limit scales with Easy Mode and retry count", function()
		assert(DeliveryService.GetEffectiveTimeLimit(150, false, 0) == 150, "Normal first try must be 150s")
		assert(DeliveryService.GetEffectiveTimeLimit(150, true, 0) == 195, "Easy mode must add +30% time")
		assert(DeliveryService.GetEffectiveTimeLimit(150, false, 1) == 180, "1st retry must add +20% time")
	end)

	test("RiderQuestData has Q1 opening lines, 3 orders, and formats {playerName}", function()
		assert(#RiderQuestData.Q1OpeningLines == 6, "Expected 6 opening dialogue lines")
		assert(RiderQuestData.Q1OpeningLines[1].id == "RIDER_Q1_MINT_AWAKE", "First line must be RIDER_Q1_MINT_AWAKE")
		assert(RiderQuestData.Q1OpeningLines[2].id == "RIDER_Q1_MINT_WAKE", "Second line must be RIDER_Q1_MINT_WAKE")
		assert(#RiderQuestData.Q1Orders == 3, "Q1 must define 3 orders")
		assert(RiderQuestData.Q1Orders[2].itemKind == "Fragile", "Order 2 must be Fragile")
		assert(RiderQuestData.Q1Orders[3].isOptionalJoke == true, "Order 3 must be optional Joke delivery")

		local formatted = RiderQuestData.FormatLine(RiderQuestData.Q1OpeningLines[1].text, "ต้น", "ครับ")
		assert(string.find(formatted, "ต้น", 1, true) ~= nil, "FormatLine must substitute {playerName}")
		assert(string.find(formatted, "{playerName}", 1, true) == nil, "FormatLine must remove placeholder")
	end)

	test("Workspace has Q1 Markers, RentalRoom, LowObstacles, and NengRider", function()
		local markers = Workspace:FindFirstChild("Markers")
		assert(markers ~= nil, "Workspace.Markers missing")
		for _, mName in ipairs({
			"Marker_Q1_Start",
			"Marker_Q1_Pickup1",
			"Marker_Q1_Drop1",
			"Marker_Q1_Pickup2",
			"Marker_Q1_Drop2",
			"Marker_Q1_Pickup3",
			"Marker_Q1_Drop3",
		}) do
			assert(markers:FindFirstChild(mName) ~= nil, "Missing marker: " .. mName)
		end

		local scene = Workspace:FindFirstChild("SceneQ1")
		assert(scene ~= nil, "Workspace.SceneQ1 missing")
		assert(scene:FindFirstChild("RentalRoom") ~= nil, "RentalRoom missing")
		assert(scene:FindFirstChild("NengRider") ~= nil, "NengRider missing")

		local hazards = Workspace:FindFirstChild("Hazards")
		assert(hazards and hazards:FindFirstChild("LowObstacles") ~= nil, "LowObstacles missing")
	end)

	test("StoryCharacterCatalog and all 7 R15 story characters exist in ReplicatedStorage.StoryCharacters", function()
		local catalog = require(ReplicatedStorage.Shared.StoryCharacterCatalog)
		assert(#catalog.Order == 7, "Expected 7 story characters in StoryCharacterCatalog.Order")

		local folder = ReplicatedStorage:FindFirstChild("StoryCharacters")
		assert(folder ~= nil, "ReplicatedStorage.StoryCharacters folder missing")

		for _, charId in ipairs(catalog.Order) do
			local profile = catalog.Profiles[charId]
			assert(profile ~= nil and profile.nameTh ~= "", "Missing profile for " .. charId)
			local npc = folder:FindFirstChild(charId)
			assert(npc and npc:IsA("Model"), "Missing R15 model: " .. charId)
			local hum = npc:FindFirstChildOfClass("Humanoid")
			assert(hum and hum.RigType == Enum.HumanoidRigType.R15, charId .. " must be an R15 Humanoid")
		end
	end)
end
