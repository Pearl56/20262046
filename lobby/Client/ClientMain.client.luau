--!strict

local clientFolder = script.Parent
assert(clientFolder ~= nil, "ClientMain must be inside Client folder")

local controllersFolder = clientFolder:WaitForChild("Controllers")
local AudioController = require(controllersFolder:WaitForChild("AudioController") :: ModuleScript)
local PhoneController = require(controllersFolder:WaitForChild("PhoneController") :: ModuleScript)
local RoleController = require(controllersFolder:WaitForChild("RoleController") :: ModuleScript)
local CardController = require(controllersFolder:WaitForChild("CardController") :: ModuleScript)
local NotebookController = require(controllersFolder:WaitForChild("NotebookController") :: ModuleScript)
local LobbyController = require(controllersFolder:WaitForChild("LobbyController") :: ModuleScript)

-- เริ่มระบบเสียงเพลงกีตาร์ / หูฟังสาย / เสียงเมืองด้านนอก
AudioController.Start()

-- เชื่อมต่อระบบโทรศัพท์บนโต๊ะทำงาน
PhoneController.Start({
	onOpened = function()
		AudioController.SetQuickButtonVisible(false)
		LobbyController.RefreshNavigation()
	end,
	onClosed = function()
		AudioController.SetQuickButtonVisible(true)
		LobbyController.RefreshNavigation()
	end,
})

-- เชื่อมต่อ RoleController, CardController, NotebookController และ LobbyController ให้ทำงานสอดประสานกัน
RoleController.Start({
	onOpened = function()
		NotebookController.HideTemporarily()
		NotebookController.SetStartSlotResumeMode(true)
		AudioController.SetQuickButtonVisible(false)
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
		AudioController.SetQuickButtonVisible(false)
		LobbyController.RefreshNavigation()
	end,
	onClosed = function()
		AudioController.SetQuickButtonVisible(true)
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
		AudioController.SetQuickButtonVisible(true)
		LobbyController.ReturnToDesk()
		LobbyController.RefreshNavigation()
	end,
})

-- ส่ง ClientReady หลังลงทะเบียนคอนโทรลเลอร์ทั้งหมดเรียบร้อย
LobbyController.Start({
	onNotebookOpenRequested = function()
		AudioController.SetQuickButtonVisible(false)
		NotebookController.SetStartSlotResumeMode(RoleController.HasPendingOffer())
		NotebookController.Open()
		LobbyController.RefreshNavigation()
	end,
	onPhoneOpenRequested = function()
		PhoneController.Open()
	end,
	isModalUiOpen = function(): boolean
		return NotebookController.IsOpen() or PhoneController.IsOpen() or RoleController.IsOpen() or CardController.IsOpen()
	end,
})
