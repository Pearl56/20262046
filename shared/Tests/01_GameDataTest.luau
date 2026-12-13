--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Shared.Constants)
local GameData = require(ReplicatedStorage.Shared.GameData)
local TeleportData = require(ReplicatedStorage.Shared.TeleportData)

type TestFn = (name: string, fn: () -> ()) -> ()

return function(test: TestFn)
	test("GameData.validate passes without error", function()
		GameData.validate()
	end)

	test("GameData.Provinces contains all 4 provinces with expected fields", function()
		local expected = {
			Bangkok = { nameTh = "กรุงเทพฯ", spawn = "Spawn_Bangkok", problemCount = 4 },
			Korat = { nameTh = "นครราชสีมา", spawn = "Spawn_Korat", problemCount = 2 },
			ChiangRai = { nameTh = "เชียงราย", spawn = "Spawn_ChiangRai", problemCount = 2 },
			Phangnga = { nameTh = "พังงา", spawn = "Spawn_Phangnga", problemCount = 2 },
		}

		local total = 0
		for _ in pairs(GameData.Provinces) do
			total += 1
		end
		assert(total == 4, "Expected 4 provinces, got " .. tostring(total))

		for id, spec in pairs(expected) do
			local p = GameData.Provinces[id]
			assert(p ~= nil, "Missing province: " .. id)
			assert(p.id == id, "Province id mismatch: " .. id)
			assert(p.nameTh == spec.nameTh, "Province nameTh mismatch: " .. id)
			assert(p.spawn == spec.spawn, "Province spawn mismatch: " .. id)
			assert(#p.problemsTh == spec.problemCount, "Province problemsTh count mismatch: " .. id)
			assert(type(p.flavorTh) == "string" and p.flavorTh ~= "", "Province flavorTh empty: " .. id)
		end
	end)

	test("GameData.Jobs contains all 6 jobs with exact start stats and weight", function()
		local expected = {
			Rider = { nameTh = "ไรเดอร์", money = 350, health = 70 },
			Journalist = { nameTh = "นักข่าว", money = 350, health = 85 },
			Conservationist = { nameTh = "นักอนุรักษ์", money = 200, health = 90 },
			Farmer = { nameTh = "เกษตรกร", money = 300, health = 90 },
			Doctor = { nameTh = "หมอ/พยาบาล", money = 600, health = 75 },
			BusinessOwner = { nameTh = "เจ้าของธุรกิจ", money = 1500, health = 85 },
		}

		local total = 0
		for _ in pairs(GameData.Jobs) do
			total += 1
		end
		assert(total == 6, "Expected 6 jobs, got " .. tostring(total))

		for id, spec in pairs(expected) do
			local j = GameData.Jobs[id]
			assert(j ~= nil, "Missing job: " .. id)
			assert(j.id == id, "Job id mismatch: " .. id)
			assert(j.nameTh == spec.nameTh, "Job nameTh mismatch: " .. id)
			assert(j.weight == 1, "Job weight must be 1: " .. id)
			assert(j.start.Money == spec.money, "Job start Money mismatch: " .. id)
			assert(j.start.Health == spec.health, "Job start Health mismatch: " .. id)
			assert(type(j.descTh) == "string" and j.descTh ~= "", "Job descTh empty: " .. id)
		end
	end)

	test("Every card in GameData.Cards references a valid jobId", function()
		local total = 0
		for cardId, card in pairs(GameData.Cards) do
			total += 1
			assert(card.id == cardId, "Card id mismatch: " .. cardId)
			assert(GameData.Jobs[card.jobId] ~= nil, "Card references unknown jobId: " .. cardId .. " -> " .. tostring(card.jobId))
			assert(card.nameTh ~= "", "Card nameTh empty: " .. cardId)
			assert(card.traitTh ~= "", "Card traitTh empty: " .. cardId)
			assert(card.voiceTag ~= "", "Card voiceTag empty: " .. cardId)
		end
		assert(total == 9, "Expected 9 cards, got " .. tostring(total))
	end)

	test("Every job in ENABLED_JOBS has exactly 3 cards", function()
		local counts: { [string]: number } = {}
		for _, card in pairs(GameData.Cards) do
			counts[card.jobId] = (counts[card.jobId] or 0) + 1
		end

		for _, jobId in ipairs(Constants.ENABLED_JOBS) do
			assert(GameData.Jobs[jobId] ~= nil, "ENABLED_JOBS contains unknown jobId: " .. jobId)
			local count = counts[jobId] or 0
			assert(count == 3, string.format("Job '%s' must have 3 cards, got %d", jobId, count))
		end
	end)

	test("Every province in ENABLED_PROVINCES exists in GameData.Provinces", function()
		for _, provinceId in ipairs(Constants.ENABLED_PROVINCES) do
			assert(GameData.Provinces[provinceId] ~= nil, "ENABLED_PROVINCES contains unknown provinceId: " .. provinceId)
		end
	end)

	test("GameData.GetTierFromValue respects boundaries at 65, 64, 40, 39", function()
		assert(GameData.GetTierFromValue(100) == "Good", "100 must be Good")
		assert(GameData.GetTierFromValue(65) == "Good", "65 must be Good")
		assert(GameData.GetTierFromValue(64) == "Mid", "64 must be Mid")
		assert(GameData.GetTierFromValue(40) == "Mid", "40 must be Mid")
		assert(GameData.GetTierFromValue(39) == "Bad", "39 must be Bad")
		assert(GameData.GetTierFromValue(0) == "Bad", "0 must be Bad")
	end)

	test("TeleportData Build and Validate accept valid payload and reject invalid payloads", function()
		assert(GameData.TELEPORT_DATA_VERSION == Constants.TELEPORT_DATA_VERSION, "GameData.TELEPORT_DATA_VERSION must mirror Constants")
		assert(TeleportData.VERSION == Constants.TELEPORT_DATA_VERSION, "TeleportData.VERSION must mirror Constants")

		local payload = TeleportData.BuildTeleportData("Bangkok", "Rider", "RIDER_TON")
		assert(payload.v == Constants.TELEPORT_DATA_VERSION, "TeleportData version must match Constants.TELEPORT_DATA_VERSION")
		assert(payload.province == "Bangkok", "province mismatch")
		assert(payload.job == "Rider", "job mismatch")
		assert(payload.cardId == "RIDER_TON", "cardId mismatch")

		local ok, err, sanitized = TeleportData.ValidateTeleportData(payload)
		assert(ok == true and err == nil and sanitized ~= nil, "Valid payload must pass validation")
		assert((sanitized :: any).cardId == "RIDER_TON", "Sanitized cardId mismatch")

		local function assertRejected(raw: any, label: string)
			local isValid, reason, result = TeleportData.ValidateTeleportData(raw)
			assert(isValid == false, label .. " must fail")
			assert(type(reason) == "string" and reason ~= "", label .. " must return Thai error string")
			assert(result == nil, label .. " must return nil payload")
		end

		-- ทดสอบกรณีไม่ถูกต้องทั้งหมด
		assertRejected(nil, "nil")
		assertRejected("abc", "string value")
		assertRejected(5, "number value")
		assertRejected({ v = 2, province = "Bangkok", job = "Rider", cardId = "RIDER_TON" }, "wrong version")
		assertRejected({ v = 1, province = "Mars", job = "Rider", cardId = "RIDER_TON" }, "unknown province")
		assertRejected({ v = 1, province = "Korat", job = "Rider", cardId = "RIDER_TON" }, "disabled province (Korat)")
		assertRejected({ v = 1, province = "Bangkok", job = "Astronaut", cardId = "RIDER_TON" }, "unknown job")
		assertRejected({ v = 1, province = "Bangkok", job = "Farmer", cardId = "RIDER_TON" }, "disabled job (Farmer)")
		assertRejected({ v = 1, province = "Bangkok", job = "Rider", cardId = "UNKNOWN_CARD" }, "unknown card")
		assertRejected({ v = 1, province = "Bangkok", job = "Rider", cardId = "JOURNALIST_PHUPHA" }, "mismatched card/job")
		assertRejected({ v = 1, province = "Bangkok", job = "Rider" }, "missing cardId field")
		assertRejected({ v = 1, province = 123, job = "Rider", cardId = "RIDER_TON" }, "numeric province type")
		assertRejected({ v = 1, province = "Bangkok", job = 456, cardId = "RIDER_TON" }, "numeric job type")
		assertRejected({ v = 1, province = "Bangkok", job = "Rider", cardId = true }, "boolean cardId type")

		-- ทดสอบ BuildTeleportData ปฏิเสธกรณีผิดและกรณีที่ยังไม่เปิดใช้งาน
		local builtMismatch = pcall(function()
			TeleportData.BuildTeleportData("Bangkok", "Rider", "JOURNALIST_PHUPHA")
		end)
		assert(builtMismatch == false, "BuildTeleportData must error on mismatched card/job")

		local builtDisabledProv = pcall(function()
			TeleportData.BuildTeleportData("Korat", "Rider", "RIDER_TON")
		end)
		assert(builtDisabledProv == false, "BuildTeleportData must error on disabled province (Korat)")

		local builtDisabledJob = pcall(function()
			TeleportData.BuildTeleportData("Bangkok", "Farmer", "RIDER_TON")
		end)
		assert(builtDisabledJob == false, "BuildTeleportData must error on disabled job (Farmer)")
	end)
end
