--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Constants = require(ReplicatedStorage.Shared.Constants)
local GameData = require(ReplicatedStorage.Shared.GameData)
local TeleportData = require(ReplicatedStorage.Shared.TeleportData)
local PlayerStateService = require(ServerScriptService.Services.PlayerStateService)
local GameEntryService = require(ServerScriptService.Services.GameEntryService)
local DebugEntryConfig = require(ServerScriptService:WaitForChild("DebugEntryConfig") :: ModuleScript)

type TestFn = (name: string, fn: () -> ()) -> ()

-- ตารางจำลองแทน Player (ไม่ใช้ Instance.new)
local function makeMockPlayer(userId: number): GameEntryService.MockPlayer
	local attrs: { [string]: any } = {}
	local mock: any = {
		UserId = userId,
		RespawnLocation = nil,
		attributes = attrs,
	}
	function mock:SetAttribute(name: string, value: any)
		attrs[name] = value
	end
	function mock:GetAttribute(name: string): any
		return attrs[name]
	end
	return mock :: GameEntryService.MockPlayer
end

return function(test: TestFn)
	test("Game Place has valid Place IDs and Workspace.Zones.Bangkok.Spawn_Bangkok SpawnLocation", function()
		assert(Constants.LOBBY_PLACE_ID > 0, "LOBBY_PLACE_ID must be > 0")
		assert(Constants.GAME_PLACE_ID > 0, "GAME_PLACE_ID must be > 0")
		assert(Constants.LOBBY_PLACE_ID ~= Constants.GAME_PLACE_ID, "Place IDs must be distinct")

		local spawnPart = GameEntryService.FindProvinceSpawn("Bangkok")
		assert(spawnPart ~= nil, "Workspace.Zones.Bangkok.Spawn_Bangkok must exist")
		assert(spawnPart:IsA("SpawnLocation"), "Spawn_Bangkok should be a SpawnLocation for RespawnLocation")
	end)

	test("GameEntryService accepts valid TeleportData, sets attributes/Playing/RespawnLocation, and initializes state", function()
		local p = makeMockPlayer(8001)
		local initJob: string? = nil
		local validData = TeleportData.BuildTeleportData("Bangkok", "Journalist", "JOURNALIST_PRAEW")

		local ok, reason = GameEntryService.HandlePlayerEntry(p, validData, {
			isStudio = function() return false end,
			initPlayerState = function(_target, jobId: string)
				initJob = jobId
			end,
			logWarn = function() end,
			logPrint = function() end,
		})

		assert(ok == true and reason == nil, "Valid entry must succeed")
		assert(initJob == "Journalist", "PlayerStateService.Init must be called with jobId")
		assert(GameEntryService.GetStage(p) == "Playing", "Server stage must be Playing")
		assert((p :: any):GetAttribute("Stage") == "Playing", "Stage attribute must be Playing")
		assert((p :: any):GetAttribute("Province") == "Bangkok", "Province attribute must be Bangkok")
		assert((p :: any):GetAttribute("Job") == "Journalist", "Job attribute must be Journalist")
		assert((p :: any):GetAttribute("CardId") == "JOURNALIST_PRAEW", "CardId attribute must be JOURNALIST_PRAEW")
		assert(p.RespawnLocation ~= nil and p.RespawnLocation.Name == "Spawn_Bangkok", "RespawnLocation must be set to Spawn_Bangkok")

		GameEntryService.Cleanup(p)
	end)

	test("GameEntryService rejects invalid/missing TeleportData on live server and sends player back to Lobby", function()
		local invalidCases: { any } = {
			nil,
			"not-a-table",
			42,
			{ v = 999, province = "Bangkok", job = "Rider", cardId = "RIDER_TON" },
			{ v = 1, province = "Korat", job = "Rider", cardId = "RIDER_TON" },
			{ v = 1, province = "Bangkok", job = "Farmer", cardId = "RIDER_TON" },
			{ v = 1, province = "Bangkok", job = "Rider", cardId = "JOURNALIST_PHUPHA" },
			{ v = 1, province = "Bangkok", job = "Rider" },
			{ v = 1, province = 123, job = "Rider", cardId = "RIDER_TON" },
		}

		for idx, badData in ipairs(invalidCases) do
			local p = makeMockPlayer(8100 + idx)
			local sentPlaceId: number? = nil
			local warned = false
			local initCalled = false

			local ok = GameEntryService.HandlePlayerEntry(p, badData, {
				isStudio = function() return false end,
				initPlayerState = function()
					initCalled = true
				end,
				teleportToLobby = function(placeId: number)
					sentPlaceId = placeId
					return nil
				end,
				logWarn = function()
					warned = true
				end,
				logPrint = function() end,
			})

			assert(ok == false, string.format("Case #%d must be rejected", idx))
			assert(warned == true, string.format("Case #%d must log warn", idx))
			assert(initCalled == false, string.format("Case #%d must not init PlayerStateService", idx))
			assert(sentPlaceId == Constants.LOBBY_PLACE_ID, string.format("Case #%d must teleport back to LOBBY_PLACE_ID", idx))
			assert(GameEntryService.GetStage(p) == nil, string.format("Case #%d must not create Playing session", idx))
		end
	end)

	test("GameEntryService uses DebugEntryConfig fallback in Studio without teleporting back to Lobby", function()
		local p = makeMockPlayer(8201)
		local debugPayload = DebugEntryConfig.GetStudioDebugTeleportData()
		assert(debugPayload ~= nil, "DebugEntryConfig must return debug payload inside Studio")

		local backCalls = 0
		local initJob: string? = nil

		local ok, reason = GameEntryService.HandlePlayerEntry(p, nil, {
			isStudio = function() return true end,
			initPlayerState = function(_target, jobId: string)
				initJob = jobId
			end,
			teleportToLobby = function()
				backCalls += 1
				return nil
			end,
			logWarn = function() end,
			logPrint = function() end,
		})

		assert(ok == true and reason == nil, "Studio debug fallback must succeed")
		assert(backCalls == 0, "Studio debug fallback must not teleport back to Lobby")
		assert(initJob == (debugPayload :: GameData.TeleportPayload).job, "Must init PlayerStateService with debug job")
		assert(GameEntryService.GetStage(p) == "Playing", "Stage must be Playing")

		GameEntryService.Cleanup(p)
	end)

	test("GameEntryService warns cleanly without error when province spawn is missing", function()
		local p = makeMockPlayer(8301)
		local validData = TeleportData.BuildTeleportData("Bangkok", "Conservationist", "CONSERVATIONIST_OAT")
		local warned = false

		local ok, reason = GameEntryService.HandlePlayerEntry(p, validData, {
			isStudio = function() return false end,
			initPlayerState = function() end,
			findSpawn = function()
				return nil
			end,
			logWarn = function()
				warned = true
			end,
			logPrint = function() end,
		})

		assert(ok == true and reason == "MissingSpawn", "Missing spawn must not error and should return (true, MissingSpawn)")
		assert(warned == true, "Missing spawn must log warn")
		assert(GameEntryService.GetStage(p) == "Playing", "Stage must still be Playing even if spawn is missing")

		GameEntryService.Cleanup(p)
	end)

	test("GameEntryService integrates with real PlayerStateService.Init via Instance mock", function()
		local dummy = Instance.new("Folder")
		dummy.Name = "MockGameEntryPlayer"
		local dummyPlayer = (dummy :: any) :: Player

		PlayerStateService.Init(dummyPlayer, "Rider")
		assert(dummyPlayer:GetAttribute("Money") == 350, "Rider Money must be 350")
		assert(dummyPlayer:GetAttribute("Health") == 70, "Rider Health must be 70")
		assert(dummyPlayer:GetAttribute("FutureIndex") == Constants.FUTURE_START, "FutureIndex must equal FUTURE_START")

		PlayerStateService.Reset(dummyPlayer)
		dummy:Destroy()
	end)
end
