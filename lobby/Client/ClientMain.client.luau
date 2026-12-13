--!strict

local clientFolder = script.Parent
assert(clientFolder ~= nil, "ClientMain must be inside Client folder")

local controllersFolder = clientFolder:WaitForChild("Controllers")
local RoleController = require(controllersFolder:WaitForChild("RoleController") :: ModuleScript)
local CardController = require(controllersFolder:WaitForChild("CardController") :: ModuleScript)
local NotebookController = require(controllersFolder:WaitForChild("NotebookController") :: ModuleScript)
local LobbyController = require(controllersFolder:WaitForChild("LobbyController") :: ModuleScript)

-- เชื่อมต่อ RoleController, NotebookController และ LobbyController ให้ทำงานสอดประสานกัน
RoleController.Start({
	onOpened = function()
		NotebookController.HideTemporarily()
		NotebookController.SetStartSlotResumeMode(true)
		LobbyController.RefreshNavigation()
	end,
	onDismissed = function()
		NotebookController.SetStartSlotResumeMode(RoleController.HasPendingOffer())
		NotebookController.ShowImmediate()
		LobbyController.RefreshNavigation()
	end,
})

CardController.Start({
	onOpened = function()
		NotebookController.HideTemporarily()
		LobbyController.RefreshNavigation()
	end,
	onClosed = function()
		LobbyController.RefreshNavigation()
	end,
})

NotebookController.Start({
	onStartSlotClicked = function()
		if RoleController.HasPendingOffer() then
			RoleController.ReopenPendingOffer()
		else
			LobbyController.RequestStartGame()
		end
	end,
	onClosed = function()
		LobbyController.ReturnToDesk()
		LobbyController.RefreshNavigation()
	end,
})

-- ส่ง ClientReady หลังลงทะเบียนคอนโทรลเลอร์ทั้งหมดเรียบร้อย
LobbyController.Start({
	onNotebookOpenRequested = function()
		NotebookController.SetStartSlotResumeMode(RoleController.HasPendingOffer())
		NotebookController.Open()
		LobbyController.RefreshNavigation()
	end,
	isModalUiOpen = function(): boolean
		return NotebookController.IsOpen() or RoleController.IsOpen() or CardController.IsOpen()
	end,
})
