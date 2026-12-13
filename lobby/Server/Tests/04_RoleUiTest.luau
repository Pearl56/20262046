--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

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

		local nbText = GameData.UiText.Notebook
		assert(nbText ~= nil, "GameData.UiText.Notebook missing")
		assert(type(nbText.ProfileTitle) == "string" and nbText.ProfileTitle ~= "", "Notebook.ProfileTitle missing")
		assert(type(nbText.ProfileSubtitle) == "string" and nbText.ProfileSubtitle ~= "", "Notebook.ProfileSubtitle missing")
		assert(type(nbText.MedalsHeader) == "string" and nbText.MedalsHeader ~= "", "Notebook.MedalsHeader missing")
		assert(type(nbText.StampsHeader) == "string" and nbText.StampsHeader ~= "", "Notebook.StampsHeader missing")
		assert(type(nbText.StartSlotHint) == "string" and nbText.StartSlotHint ~= "", "Notebook.StartSlotHint missing")
		assert(type(nbText.ResumeSlotHint) == "string" and nbText.ResumeSlotHint ~= "", "Notebook.ResumeSlotHint missing")
		assert(type(nbText.EmptySlotText) == "string" and nbText.EmptySlotText ~= "", "Notebook.EmptySlotText missing")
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
		assert(roleController.CARD_COUNT == 3 and roleController.STAMP_COUNT == 3, "RoleController must be configured for 3 stamps")
		assert(type(roleController.Start) == "function", "RoleController.Start must be a function")
		assert(type(roleController.ReopenPendingOffer) == "function", "RoleController.ReopenPendingOffer must be a function")

		local notebookControllerScript = controllers:FindFirstChild("NotebookController")
		assert(notebookControllerScript and notebookControllerScript:IsA("ModuleScript"), "NotebookController ModuleScript missing")
		local notebookController = require(notebookControllerScript)
		assert(notebookController.GRID_COLS == 3 and notebookController.GRID_ROWS == 4, "NotebookController must use 3x4 stamp grid")
		assert(notebookController.TOTAL_SLOTS == 12, "NotebookController.TOTAL_SLOTS must be 12")
		assert(notebookController.MEDAL_SLOTS >= 1, "NotebookController must define medal slots")
		assert(type(notebookController.Start) == "function", "NotebookController.Start must be a function")
		assert(type(notebookController.Open) == "function", "NotebookController.Open must be a function")
		assert(type(notebookController.Close) == "function", "NotebookController.Close must be a function")

		local lobbyControllerScript = controllers:FindFirstChild("LobbyController")
		assert(lobbyControllerScript and lobbyControllerScript:IsA("ModuleScript"), "LobbyController ModuleScript missing")
		local lobbyController = require(lobbyControllerScript)
		assert(type(lobbyController.Start) == "function", "LobbyController.Start must be a function")
		assert(type(lobbyController.GetNextView) == "function", "LobbyController.GetNextView must be a function")
		assert(#lobbyController.VIEWS == 4, "LobbyController.VIEWS must define 4 camera views")

		-- ตรวจการเปลี่ยนมุมกล้องล็อบบี้ (Center <-> Desk / Left / Right)
		assert(lobbyController.GetNextView("Center", "Down") == "Desk", "Center + Down must go to Desk")
		assert(lobbyController.GetNextView("Desk", "Up") == "Center", "Desk + Up must return to Center")
		assert(lobbyController.GetNextView("Center", "Left") == "Left", "Center + Left must go to Left")
		assert(lobbyController.GetNextView("Left", "Right") == "Center", "Left + Right must return to Center")
		assert(lobbyController.GetNextView("Center", "Right") == "Right", "Center + Right must go to Right")
		assert(lobbyController.GetNextView("Right", "Left") == "Center", "Right + Left must return to Center")
		assert(lobbyController.GetNextView("Desk", "Left") == nil, "Desk + Left must be nil")
		assert(lobbyController.GetNextView("Center", "Up") == nil, "Center + Up must be nil")
	end)

	test("Workspace.Lobby has seated office layout and Notebook ProximityPrompt", function()
		local lobby = Workspace:FindFirstChild("Lobby")
		assert(lobby and lobby:IsA("Folder"), "Workspace.Lobby folder missing")

		local spawnLobby = lobby:FindFirstChild("Spawn_Lobby")
		assert(spawnLobby and spawnLobby:IsA("SpawnLocation"), "Spawn_Lobby missing")

		local lobbySeat = lobby:FindFirstChild("LobbySeat")
		assert(lobbySeat and lobbySeat:IsA("Seat"), "LobbySeat missing")

		local desk = lobby:FindFirstChild("Desk")
		assert(desk ~= nil, "Desk missing")

		local notebook = lobby:FindFirstChild("Notebook")
		assert(notebook and notebook:IsA("BasePart"), "Notebook BasePart missing")
		local prompt = notebook:FindFirstChildWhichIsA("ProximityPrompt")
		assert(prompt ~= nil, "Notebook ProximityPrompt missing")

		assert(lobby:FindFirstChild("CityWindow") ~= nil, "CityWindow missing")
		assert(lobby:FindFirstChild("MissionBoard") ~= nil, "MissionBoard missing")
		assert(lobby:FindFirstChild("CollectionShelf") ~= nil, "CollectionShelf missing")
	end)
end
