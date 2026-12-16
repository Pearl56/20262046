--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local GameData = require(ReplicatedStorage.Shared.GameData)
local TeleportData = require(ReplicatedStorage.Shared.TeleportData)
local RoleService = require(ServerScriptService.Services.RoleService)
local CardService = require(ServerScriptService.Services.CardService)
local TeleportService_Start = require(ServerScriptService.Services.TeleportService_Start)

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

-- พา mockPlayer ผ่านขั้นตอน Lobby -> Rolling -> PickingCard -> Teleporting (โดยไม่ยิง StartWorld จริง)
local function advanceToTeleporting(player: RoleService.MockPlayer, seed: number): (RoleService.RolePair, string)
	CardService.SetStartWorldHandler(function()
		-- สกัดไว้เพื่อเรียก StartWorld พร้อม depsOverride เองในเทสต์
	end)

	assert(RoleService.InitPlayer(player, Random.new(seed)) == true, "InitPlayer must succeed")
	assert(RoleService.HandleClientReady(player, 1) == true, "ClientReady must succeed")
	assert(RoleService.HandleStartRequest(player, 2) == true, "StartRequest must succeed")
	assert(RoleService.HandleConfirm(player, 3) == true, "RoleConfirm must succeed")

	local locked = RoleService.GetLockedRole(player)
	assert(locked ~= nil, "LockedRole must exist")

	local okOffer, offered = CardService.OfferCardsForPlayer(player, (locked :: RoleService.RolePair).job, Random.new(seed + 1))
	assert(okOffer == true and offered ~= nil, "OfferCardsForPlayer must succeed")
	local chosenCardId = (offered :: { string })[1]
	assert(CardService.HandleCardPick(player, chosenCardId, 10) == true, "CardPick must succeed")
	assert(RoleService.GetStage(player) == "Teleporting", "Stage must be Teleporting")

	CardService.SetStartWorldHandler(nil)
	return locked :: RoleService.RolePair, chosenCardId
end

return function(test: TestFn)
	test("Constants has valid non-zero distinct LOBBY_PLACE_ID and GAME_PLACE_ID", function()
		assert(Constants.LOBBY_PLACE_ID > 0, "LOBBY_PLACE_ID must be > 0")
		assert(Constants.GAME_PLACE_ID > 0, "GAME_PLACE_ID must be > 0")
		assert(Constants.LOBBY_PLACE_ID ~= Constants.GAME_PLACE_ID, "LOBBY_PLACE_ID and GAME_PLACE_ID must differ")
	end)

	test("StartWorld rejects player when Stage is not Teleporting or role/card missing", function()
		local p = makeMockPlayer(7001)
		RoleService.InitPlayer(p, Random.new(701))

		local okLobby = TeleportService_Start.StartWorld(p, {
			isStudio = function() return true end,
			logPrint = function() end,
			logWarn = function() end,
		})
		assert(okLobby == false, "StartWorld must fail when Stage is Lobby")

		-- ตั้ง Stage เป็น Teleporting แต่ยังไม่มีบทบาทและการ์ดล็อกไว้
		RoleService.SetStage(p, "Teleporting")
		local okNoLock = TeleportService_Start.StartWorld(p, {
			isStudio = function() return true end,
			logPrint = function() end,
			logWarn = function() end,
		})
		assert(okNoLock == false, "StartWorld must fail when locked role or card is missing")

		RoleService.Cleanup(p)
		CardService.Cleanup(p)
	end)

	test("StartWorld in Studio mode prints payload and validation without calling TeleportService", function()
		local p = makeMockPlayer(7002)
		local locked, cardId = advanceToTeleporting(p, 702)

		local printedLines: { string } = {}
		local reserveCalls = 0
		local teleportCalls = 0

		local ok, reason = TeleportService_Start.StartWorld(p, {
			isStudio = function() return true end,
			reserveServer = function()
				reserveCalls += 1
				return "SHOULD_NOT_RUN"
			end,
			teleportAsync = function()
				teleportCalls += 1
				return nil
			end,
			logPrint = function(msg: string)
				table.insert(printedLines, msg)
			end,
			logWarn = function() end,
		})

		assert(ok == true and reason == "StudioDryRun", "Studio StartWorld must return (true, StudioDryRun)")
		assert(reserveCalls == 0 and teleportCalls == 0, "Studio mode must not call ReserveServer or TeleportAsync")
		assert(#printedLines == 1, "Studio mode must print payload summary once")
		assert(string.find(printedLines[1], locked.province, 1, true) ~= nil, "Printed summary must contain province")
		assert(string.find(printedLines[1], locked.job, 1, true) ~= nil, "Printed summary must contain job")
		assert(string.find(printedLines[1], cardId, 1, true) ~= nil, "Printed summary must contain cardId")
		assert(string.find(printedLines[1], "ValidateTeleportData=true", 1, true) ~= nil, "Printed summary must show validation=true")

		CardService.Cleanup(p)
		RoleService.Cleanup(p)
	end)

	test("StartWorld in live mode reserves private server and passes valid TeleportData", function()
		local p = makeMockPlayer(7003)
		local locked, cardId = advanceToTeleporting(p, 703)

		local reservedPlaceId: number? = nil
		local teleportPlaceId: number? = nil
		local teleportPlayers: { any }? = nil
		local capturedAccessCode: string? = nil
		local capturedData: any = nil

		local ok, errMsg = TeleportService_Start.StartWorld(p, {
			isStudio = function() return false end,
			reserveServer = function(placeId: number): string
				reservedPlaceId = placeId
				return "ACCESS_CODE_BANGKOK_1"
			end,
			teleportAsync = function(placeId: number, targetPlayers: { any }, options: TeleportOptions)
				teleportPlaceId = placeId
				teleportPlayers = targetPlayers
				capturedAccessCode = options.ReservedServerAccessCode
				capturedData = options:GetTeleportData()
				return nil
			end,
			logPrint = function() end,
			logWarn = function() end,
			waitFn = function() end,
		})

		assert(ok == true and errMsg == nil, "Live StartWorld must succeed")
		assert(reservedPlaceId == Constants.GAME_PLACE_ID, "ReserveServer must target GAME_PLACE_ID")
		assert(teleportPlaceId == Constants.GAME_PLACE_ID, "TeleportAsync must target GAME_PLACE_ID")
		assert(teleportPlayers ~= nil and (#teleportPlayers :: number) == 1 and (teleportPlayers :: { any })[1] == p, "TeleportAsync must pass { player }")
		assert(capturedAccessCode == "ACCESS_CODE_BANGKOK_1", "TeleportOptions must carry ReservedServerAccessCode")

		local valid, validErr, parsed = TeleportData.ValidateTeleportData(capturedData)
		assert(valid == true and validErr == nil and parsed ~= nil, "TeleportData attached to TeleportOptions must be valid")
		assert((parsed :: GameData.TeleportPayload).province == locked.province, "Payload province mismatch")
		assert((parsed :: GameData.TeleportPayload).job == locked.job, "Payload job mismatch")
		assert((parsed :: GameData.TeleportPayload).cardId == cardId, "Payload cardId mismatch")

		CardService.Cleanup(p)
		RoleService.Cleanup(p)
	end)

	test("StartWorld retries according to TELEPORT_RETRIES and succeeds on retry", function()
		local p = makeMockPlayer(7004)
		advanceToTeleporting(p, 704)

		local reserveAttempts = 0
		local failedNotifications = 0
		local warns = 0

		local ok = TeleportService_Start.StartWorld(p, {
			isStudio = function() return false end,
			reserveServer = function(): string
				reserveAttempts += 1
				if reserveAttempts == 1 then
					error("Simulated transient ReserveServer error")
				end
				return "ACCESS_CODE_RETRY_OK"
			end,
			teleportAsync = function()
				return nil
			end,
			notifyFailed = function()
				failedNotifications += 1
			end,
			logWarn = function()
				warns += 1
			end,
			waitFn = function() end,
		})

		assert(ok == true, "StartWorld must succeed on retry")
		assert(reserveAttempts == 2, "Expected 2 attempts (1 initial + 1 retry)")
		assert(failedNotifications == 0, "Must not send TeleportFailed when retry succeeds")
		assert(warns >= 1, "Must warn on failed first attempt")

		CardService.Cleanup(p)
		RoleService.Cleanup(p)
	end)

	test("StartWorld rolls back to Lobby and notifies TeleportFailed after exhausting retries", function()
		local p = makeMockPlayer(7005)
		advanceToTeleporting(p, 705)

		local attempts = 0
		local notifiedMessage: string? = nil
		local warns = 0

		local ok, returnedMsg = TeleportService_Start.StartWorld(p, {
			isStudio = function() return false end,
			reserveServer = function(): string
				attempts += 1
				error("Simulated permanent ReserveServer outage")
			end,
			notifyFailed = function(_target, message: string)
				notifiedMessage = message
			end,
			logWarn = function()
				warns += 1
			end,
			waitFn = function() end,
		})

		assert(ok == false, "StartWorld must return false when all retries fail")
		assert(attempts == 1 + Constants.TELEPORT_RETRIES, "Must try exactly 1 + TELEPORT_RETRIES times")
		assert(warns >= 1, "Must log warn on teleport failure")
		assert(notifiedMessage == GameData.UiText.Card.TeleportFailedMessage, "TeleportFailed message must come from GameData")
		assert(returnedMsg == GameData.UiText.Card.TeleportFailedMessage, "Returned message must come from GameData")
		assert(RoleService.GetStage(p) == "Lobby", "Stage must reset to Lobby so player is not stuck")
		assert((p :: any):GetAttribute("Stage") == "Lobby", "Stage attribute must mirror Lobby")
		assert(RoleService.GetLockedRole(p) == nil, "Locked role must be cleared on rollback")
		assert(CardService.GetLockedCard(p) == nil, "Locked card must be cleared on rollback")
		assert(RoleService.IsClientReady(p) == true, "clientReady must remain true so player can restart immediately")

		-- ยืนยันว่าผู้เล่นกดเริ่มใหม่ได้ทันทีโดยไม่ค้าง
		local okRestart, offer = RoleService.HandleStartRequest(p, 50)
		assert(okRestart == true and offer ~= nil, "Player must be able to StartRequest again after rollback")
		assert(RoleService.GetStage(p) == "Rolling", "Restarting must transition back to Rolling")

		CardService.Cleanup(p)
		RoleService.Cleanup(p)
	end)
end
