--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Constants = require(ReplicatedStorage.Shared.Constants)

type TestFn = (name: string, fn: () -> ()) -> ()

return function(test: TestFn)
	test("Constants has required numeric values", function()
		assert(Constants.FUTURE_START == 50, "FUTURE_START must be 50")
		assert(Constants.TIER_GOOD == 65, "TIER_GOOD must be 65")
		assert(Constants.TIER_MID == 40, "TIER_MID must be 40")
		assert(Constants.MAX_REROLLS == 1, "MAX_REROLLS must be 1")
		assert(type(Constants.LOBBY_PLACE_ID) == "number", "LOBBY_PLACE_ID must be a number")
		assert(type(Constants.GAME_PLACE_ID) == "number", "GAME_PLACE_ID must be a number")
		assert(Constants.TELEPORT_DATA_VERSION == 1, "TELEPORT_DATA_VERSION must be 1")
		assert(Constants.TELEPORT_RETRIES == 1, "TELEPORT_RETRIES must be 1")
	end)

	test("Constants has required enabled lists", function()
		assert(#Constants.ENABLED_PROVINCES == 1, "ENABLED_PROVINCES length must be 1")
		assert(Constants.ENABLED_PROVINCES[1] == "Bangkok", "ENABLED_PROVINCES[1] must be Bangkok")

		assert(#Constants.ENABLED_JOBS == 3, "ENABLED_JOBS length must be 3")
		assert(Constants.ENABLED_JOBS[1] == "Rider", "ENABLED_JOBS[1] must be Rider")
		assert(Constants.ENABLED_JOBS[2] == "Journalist", "ENABLED_JOBS[2] must be Journalist")
		assert(Constants.ENABLED_JOBS[3] == "Conservationist", "ENABLED_JOBS[3] must be Conservationist")
	end)

	test("Constants tables are frozen", function()
		assert(table.isfrozen(Constants), "Constants must be frozen")
		assert(table.isfrozen(Constants.ENABLED_PROVINCES), "ENABLED_PROVINCES must be frozen")
		assert(table.isfrozen(Constants.ENABLED_JOBS), "ENABLED_JOBS must be frozen")
	end)

	test("Remotes folder contains all phase 1 RemoteEvents", function()
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		assert(remotes and remotes:IsA("Folder"), "ReplicatedStorage.Remotes missing")
		local requiredRemotes = {
			"ClientReady",
			"StartRequest",
			"RoleOffer",
			"RoleReroll",
			"RoleConfirm",
			"CardOffer",
			"CardPick",
			"TeleportFailed",
		}
		for _, remoteName in ipairs(requiredRemotes) do
			local remote = remotes:FindFirstChild(remoteName)
			assert(remote and remote:IsA("RemoteEvent"), "Missing RemoteEvent: " .. remoteName)
		end
	end)

	test("Shared folder contains Constants, GameData, and TeleportData", function()
		local shared = ReplicatedStorage:FindFirstChild("Shared")
		assert(shared and shared:IsA("Folder"), "ReplicatedStorage.Shared missing")
		for _, modName in ipairs({ "Constants", "GameData", "TeleportData" }) do
			local mod = shared:FindFirstChild(modName)
			assert(mod and mod:IsA("ModuleScript"), "Missing Shared ModuleScript: " .. modName)
		end
	end)

	test("Workspace has Zones.Bangkok.Spawn_Bangkok", function()
		local zones = Workspace:FindFirstChild("Zones")
		assert(zones and zones:IsA("Folder"), "Workspace.Zones missing")
		local bangkok = zones:FindFirstChild("Bangkok")
		assert(bangkok and bangkok:IsA("Folder"), "Workspace.Zones.Bangkok missing")
		local spawnPart = bangkok:FindFirstChild("Spawn_Bangkok")
		assert(spawnPart and spawnPart:IsA("BasePart"), "Spawn_Bangkok BasePart missing")
	end)
end
