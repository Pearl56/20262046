--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local GameData = require(ReplicatedStorage.Shared.GameData)

type TestFn = (name: string, fn: () -> ()) -> ()

return function(test: TestFn)
	test("GameData.UiText.Role has all required Thai UI labels", function()
		local roleText = GameData.UiText and GameData.UiText.Role
		assert(roleText ~= nil, "GameData.UiText.Role missing")
		assert(type(roleText.TitlePickCard) == "string" and roleText.TitlePickCard ~= "", "TitlePickCard missing")
		assert(type(roleText.SubtitlePickCard) == "string" and roleText.SubtitlePickCard ~= "", "SubtitlePickCard missing")
		assert(type(roleText.TitleResult) == "string" and roleText.TitleResult ~= "", "TitleResult missing")
		assert(type(roleText.CardNumberFormat) == "string" and roleText.CardNumberFormat ~= "", "CardNumberFormat missing")
		assert(type(roleText.CardBackHint) == "string" and roleText.CardBackHint ~= "", "CardBackHint missing")
		assert(type(roleText.CardChosenBadge) == "string" and roleText.CardChosenBadge ~= "", "CardChosenBadge missing")
		assert(type(roleText.ProvinceLabel) == "string" and roleText.ProvinceLabel ~= "", "ProvinceLabel missing")
		assert(type(roleText.JobLabel) == "string" and roleText.JobLabel ~= "", "JobLabel missing")
		assert(type(roleText.ProblemsHeader) == "string" and roleText.ProblemsHeader ~= "", "ProblemsHeader missing")
		assert(type(roleText.StartButton) == "string" and roleText.StartButton ~= "", "StartButton missing")
		assert(type(roleText.RerollButtonFormat) == "string" and roleText.RerollButtonFormat ~= "", "RerollButtonFormat missing")

		local formattedCard = string.format(roleText.CardNumberFormat, 2)
		assert(string.find(formattedCard, "2", 1, true) ~= nil, "CardNumberFormat must format card index")

		local formattedReroll = string.format(roleText.RerollButtonFormat, 1)
		assert(string.find(formattedReroll, "1", 1, true) ~= nil, "RerollButtonFormat must format reroll count")
	end)

	test("Client has ClientMain and Controllers.RoleController configured for 3 cards", function()
		local sps = StarterPlayer:FindFirstChild("StarterPlayerScripts")
		assert(sps ~= nil, "StarterPlayerScripts missing")
		local client = sps:FindFirstChild("Client")
		assert(client and client:IsA("Folder"), "Client folder missing")
		local clientMain = client:FindFirstChild("ClientMain")
		assert(clientMain and clientMain:IsA("LocalScript"), "ClientMain LocalScript missing")
		local controllers = client:FindFirstChild("Controllers")
		assert(controllers and controllers:IsA("Folder"), "Controllers folder missing")
		local roleControllerScript = controllers:FindFirstChild("RoleController")
		assert(roleControllerScript and roleControllerScript:IsA("ModuleScript"), "RoleController ModuleScript missing")

		local roleController = require(roleControllerScript)
		assert(roleController.CARD_COUNT == 3, "RoleController.CARD_COUNT must be 3")
		assert(type(roleController.Start) == "function", "RoleController.Start must be a function")
	end)
end
