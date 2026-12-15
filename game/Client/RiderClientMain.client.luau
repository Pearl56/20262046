--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

-- ปิด Health bar เริ่มต้นของ Roblox (Attribute Health ของเกมไม่ผูกกับ Humanoid.Health)
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
end)

local clientFolder = script.Parent
assert(clientFolder ~= nil, "ClientMain must be inside Client folder")
local controllers = clientFolder:WaitForChild("Controllers")

local RiderController = require(controllers:WaitForChild("RiderController") :: ModuleScript)
local RiderHudController = require(controllers:WaitForChild("RiderHudController") :: ModuleScript)
local RiderQ1CutsceneController = require(controllers:WaitForChild("RiderQ1CutsceneController") :: ModuleScript)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local startQ1Remote = remotes:WaitForChild("RiderStartQ1") :: RemoteEvent
local skipCutsceneRemote = remotes:WaitForChild("RiderSkipCutscene") :: RemoteEvent
local jokeChoiceRemote = remotes:WaitForChild("RiderJokeChoice") :: RemoteEvent
local easyModeRemote = remotes:WaitForChild("RiderEasyModeToggle") :: RemoteEvent
local stateRemote = remotes:WaitForChild("RiderQ1State") :: RemoteEvent
local toastRemote = remotes:WaitForChild("RiderToast") :: RemoteEvent

RiderHudController.Start(
	function(enabled: boolean)
		easyModeRemote:FireServer(enabled)
	end,
	function()
		startQ1Remote:FireServer()
	end
)

RiderController.Start(function(msg: string)
	RiderHudController.ShowToast(msg)
end)

RiderQ1CutsceneController.Start(
	function()
		skipCutsceneRemote:FireServer()
	end,
	function(accept: boolean)
		jokeChoiceRemote:FireServer(accept)
	end
)

toastRemote.OnClientEvent:Connect(function(msg: any)
	if type(msg) == "string" and msg ~= "" then
		RiderHudController.ShowToast(msg)
	end
end)

local lastPhase = ""
stateRemote.OnClientEvent:Connect(function(state: any)
	if type(state) ~= "table" then
		return
	end

	RiderController.SetEasyMode(state.easyMode == true)
	RiderHudController.ApplyState(state)

	if state.phase == "Cutscene" then
		RiderController.SetDrivingEnabled(false)
		RiderHudController.SetVisible(false)
		RiderQ1CutsceneController.SetJokeChoiceVisible(false)
		if lastPhase ~= "Cutscene" then
			RiderQ1CutsceneController.PlayOpeningCutscene(function()
				skipCutsceneRemote:FireServer()
			end)
		end
	elseif state.phase == "Pickup" or state.phase == "Drop" then
		RiderQ1CutsceneController.StopCutscene()
		RiderQ1CutsceneController.SetJokeChoiceVisible(false)
		RiderHudController.SetVisible(true)
		RiderController.SetDrivingEnabled(true)
	elseif state.phase == "JokeChoice" then
		RiderController.SetDrivingEnabled(false)
		RiderHudController.SetVisible(true)
		RiderQ1CutsceneController.SetJokeChoiceVisible(true)
	elseif state.phase == "Completed" then
		RiderController.SetDrivingEnabled(false)
		RiderHudController.SetVisible(true)
		RiderQ1CutsceneController.SetJokeChoiceVisible(false)
	end

	lastPhase = state.phase
end)
