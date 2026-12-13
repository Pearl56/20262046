--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")

local Constants = require(ReplicatedStorage.Shared.Constants)
local GameData = require(ReplicatedStorage.Shared.GameData)
local RoleService = require(ServerScriptService.Services.RoleService)
local CardService = require(ServerScriptService.Services.CardService)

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

-- พา mockPlayer ผ่านขั้นตอน Lobby -> Rolling -> PickingCard
local function advanceToPickingCard(player: RoleService.MockPlayer, seed: number): RoleService.RolePair
	assert(RoleService.InitPlayer(player, Random.new(seed)) == true, "InitPlayer must succeed")
	assert(RoleService.HandleClientReady(player, 1) == true, "ClientReady must succeed")
	local okStart = RoleService.HandleStartRequest(player, 2)
	assert(okStart == true, "StartRequest must succeed")
	assert(RoleService.HandleConfirm(player, 3) == true, "RoleConfirm must succeed")
	local locked = RoleService.GetLockedRole(player)
	assert(locked ~= nil, "LockedRole must exist after confirm")
	return locked :: RoleService.RolePair
end

local function findCardOfAnotherJob(jobId: string): string
	for cardId, card in pairs(GameData.Cards) do
		if card.jobId ~= jobId then
			return cardId
		end
	end
	error("No card found for another job")
end

return function(test: TestFn)
	test("CardService.GetShuffledCardIds returns 3 valid cards of the requested job and shuffles", function()
		for _, jobId in ipairs(Constants.ENABLED_JOBS) do
			local seenOrders: { [string]: boolean } = {}
			local orderCount = 0

			for seed = 1, 30 do
				local list = CardService.GetShuffledCardIds(jobId, Random.new(seed * 73))
				assert(#list == 3, string.format("Job '%s' must produce 3 cards, got %d", jobId, #list))

				local unique: { [string]: boolean } = {}
				for _, cardId in ipairs(list) do
					local card = GameData.Cards[cardId]
					assert(card ~= nil, "Card must exist in GameData.Cards")
					assert(card.jobId == jobId, string.format("Card '%s' must belong to job '%s'", cardId, jobId))
					assert(not unique[cardId], "Shuffled card list must not contain duplicates")
					unique[cardId] = true
				end

				local key = table.concat(list, ",")
				if not seenOrders[key] then
					seenOrders[key] = true
					orderCount += 1
				end
			end

			assert(orderCount >= 2, string.format("Shuffling for job '%s' must produce multiple permutations", jobId))
		end
	end)

	test("CardService.IsValidCardOfferPick validates offered cardIds strictly", function()
		local offered = { "RIDER_TON", "RIDER_NAMFON", "RIDER_JE" }
		assert(CardService.IsValidCardOfferPick(offered, "RIDER_TON") == true, "Offered card must be accepted")
		assert(CardService.IsValidCardOfferPick(offered, "JOURNALIST_PHUPHA") == false, "Other job card must be rejected")
		assert(CardService.IsValidCardOfferPick(offered, "UNKNOWN_CARD") == false, "Unknown card must be rejected")
		assert(CardService.IsValidCardOfferPick(offered, 123 :: any) == false, "Number cardId must be rejected")
		assert(CardService.IsValidCardOfferPick(offered, nil) == false, "Nil cardId must be rejected")
	end)

	test("CardService rejects cardId from another job without advancing Stage or calling StartWorld", function()
		local p = makeMockPlayer(6001)
		local locked = advanceToPickingCard(p, 601)

		local startWorldCalls = 0
		CardService.SetStartWorldHandler(function()
			startWorldCalls += 1
		end)

		local okOffer, offered = CardService.OfferCardsForPlayer(p, locked.job, Random.new(602))
		assert(okOffer == true and offered ~= nil and #offered == 3, "OfferCardsForPlayer must succeed with 3 cards")

		local wrongJobCardId = findCardOfAnotherJob(locked.job)
		local okWrong = CardService.HandleCardPick(p, wrongJobCardId, 10)
		assert(okWrong == false, "Picking cardId from another job must be rejected")
		assert(RoleService.GetStage(p) == "PickingCard", "Stage must remain PickingCard after rejected pick")
		assert(CardService.GetLockedCard(p) == nil, "LockedCard must remain nil after rejected pick")
		assert(startWorldCalls == 0, "StartWorld must not be called on rejected pick")

		CardService.SetStartWorldHandler(nil)
		CardService.Cleanup(p)
		RoleService.Cleanup(p)
	end)

	test("CardService locks picked card, enters Teleporting, calls StartWorld once, and ignores repeat picks", function()
		local p = makeMockPlayer(6002)
		local locked = advanceToPickingCard(p, 603)

		local startWorldCount = 0
		local lastStartPlayer: any = nil
		CardService.SetStartWorldHandler(function(targetPlayer)
			startWorldCount += 1
			lastStartPlayer = targetPlayer
		end)

		local okOffer, offered = CardService.OfferCardsForPlayer(p, locked.job, Random.new(604))
		assert(okOffer == true and offered ~= nil, "OfferCardsForPlayer must succeed")
		local chosenId = (offered :: { string })[1]
		local secondId = (offered :: { string })[2]

		local okPick = CardService.HandleCardPick(p, chosenId, 10)
		assert(okPick == true, "Valid CardPick must succeed")
		assert(CardService.GetLockedCard(p) == chosenId, "LockedCard must store chosen cardId")
		assert((p :: any):GetAttribute("CardId") == chosenId, "CardId attribute must mirror chosen cardId")
		assert(RoleService.GetStage(p) == "Teleporting", "Stage must transition to Teleporting")
		assert((p :: any):GetAttribute("Stage") == "Teleporting", "Stage attribute must mirror Teleporting")
		assert(startWorldCount == 1 and lastStartPlayer == p, "StartWorld must be called once with the player")

		-- รอพ้น debounce แล้วส่งซ้ำ (ทั้งการ์ดเดิมและการ์ดใบอื่น) ต้องถูกเมิน
		assert(CardService.HandleCardPick(p, chosenId, 20) == false, "Repeat pick with same card must be ignored")
		assert(CardService.HandleCardPick(p, secondId, 30) == false, "Repeat pick with another card must be ignored")
		assert(CardService.GetLockedCard(p) == chosenId, "LockedCard must stay immutable after first pick")
		assert(startWorldCount == 1, "StartWorld must still only be called once")

		CardService.SetStartWorldHandler(nil)
		CardService.Cleanup(p)
		RoleService.Cleanup(p)
	end)

	test("CardService ignores wrong Stage, tampered Stage attribute, invalid types, and rapid spam", function()
		local p = makeMockPlayer(6003)
		RoleService.InitPlayer(p, Random.new(605))

		-- พยายามเสนอการ์ดตอนยังอยู่ Lobby ต้องถูกปฏิเสธ
		local okEarlyOffer = CardService.OfferCardsForPlayer(p, "Rider", Random.new(606))
		assert(okEarlyOffer == false, "OfferCardsForPlayer must fail when Stage is Lobby")

		-- ปลอม Attribute Stage เป็น PickingCard แต่เซิร์ฟเวอร์ยังอยู่ Lobby ต้องไม่ผ่าน
		local pMock: any = p
		pMock:SetAttribute("Stage", "PickingCard")
		assert(CardService.OfferCardsForPlayer(p, "Rider", Random.new(607)) == false, "Server must not trust Stage attribute")

		-- พาเข้าสู่ PickingCard จริงๆ
		local locked = advanceToPickingCard(p, 608)
		local okOffer, offered = CardService.OfferCardsForPlayer(p, locked.job, Random.new(609))
		assert(okOffer == true and offered ~= nil, "OfferCardsForPlayer must succeed in PickingCard")

		-- ส่งชนิดข้อมูลผิด (ตัวเลข / ตาราง) ต้องถูกปฏิเสธโดยไม่ error
		assert(CardService.HandleCardPick(p, 999 :: any, 10) == false, "Numeric cardId must be ignored")
		-- ส่งซ้ำติดกันภายในช่วง debounce แม้ cardId จะถูกต้องต้องถูกเมิน
		assert(CardService.HandleCardPick(p, (offered :: { string })[1], 10.05) == false, "Rapid pick within debounce must be ignored")
		assert(RoleService.GetStage(p) == "PickingCard", "Stage must still be PickingCard after debounced pick")

		-- พ้น debounce แล้วกดเลือกจริงต้องผ่าน
		local startCalled = false
		CardService.SetStartWorldHandler(function()
			startCalled = true
		end)
		assert(CardService.HandleCardPick(p, (offered :: { string })[1], 11) == true, "Pick after debounce must succeed")
		assert(startCalled == true, "StartWorld must run after valid pick")

		CardService.SetStartWorldHandler(nil)
		CardService.Cleanup(p)
		RoleService.Cleanup(p)
	end)

	test("GameData has Card UI text, readable Thai VoiceLabels for all cards, and CardController", function()
		local cardText = GameData.UiText and GameData.UiText.Card
		assert(cardText ~= nil, "GameData.UiText.Card missing")
		assert(type(cardText.Title) == "string" and cardText.Title ~= "", "Card.Title missing")
		assert(type(cardText.SubtitleFormat) == "string" and cardText.SubtitleFormat ~= "", "Card.SubtitleFormat missing")
		assert(type(cardText.TraitLabel) == "string" and cardText.TraitLabel ~= "", "Card.TraitLabel missing")
		assert(type(cardText.VoiceLabel) == "string" and cardText.VoiceLabel ~= "", "Card.VoiceLabel missing")
		assert(type(cardText.StartDisabledButton) == "string" and cardText.StartDisabledButton ~= "", "Card.StartDisabledButton missing")
		assert(type(cardText.StartAsButtonFormat) == "string" and cardText.StartAsButtonFormat ~= "", "Card.StartAsButtonFormat missing")
		assert(type(cardText.TeleportingTitle) == "string" and cardText.TeleportingTitle ~= "", "Card.TeleportingTitle missing")
		assert(type(cardText.TeleportFailedMessage) == "string" and cardText.TeleportFailedMessage ~= "", "Card.TeleportFailedMessage missing")

		assert(type(GameData.VoiceLabels) == "table", "GameData.VoiceLabels missing")
		for cardId, card in pairs(GameData.Cards) do
			local label = GameData.VoiceLabels[card.voiceTag]
			assert(type(label) == "string" and label ~= "", string.format("Missing Thai VoiceLabel for %s (%s)", cardId, card.voiceTag))
		end

		local sps = StarterPlayer:FindFirstChild("StarterPlayerScripts")
		assert(sps ~= nil, "StarterPlayerScripts missing")
		local controllers = sps:FindFirstChild("Client") and sps.Client:FindFirstChild("Controllers")
		assert(controllers ~= nil, "Controllers folder missing")
		local cardControllerScript = controllers:FindFirstChild("CardController")
		assert(cardControllerScript and cardControllerScript:IsA("ModuleScript"), "CardController ModuleScript missing")

		local cardController = require(cardControllerScript)
		assert(cardController.CARD_COUNT == 3, "CardController.CARD_COUNT must be 3")
		assert(type(cardController.Start) == "function", "CardController.Start must be a function")
		assert(type(cardController.GetVoiceLabel) == "function", "CardController.GetVoiceLabel must be a function")
		assert(cardController.GetVoiceLabel("male_20s_playful") == "เสียงชายวัยยี่สิบ ขี้เล่น", "Voice label for male_20s_playful must be readable Thai")
	end)
end
