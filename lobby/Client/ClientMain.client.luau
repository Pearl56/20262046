--!strict

local clientFolder = script.Parent
assert(clientFolder ~= nil, "ClientMain must be inside Client folder")

local controllersFolder = clientFolder:WaitForChild("Controllers")
local RoleController = require(controllersFolder:WaitForChild("RoleController") :: ModuleScript)
local LobbyController = require(controllersFolder:WaitForChild("LobbyController") :: ModuleScript)

-- เชื่อมต่อ RoleController ก่อนเพื่อรอรับ RoleOffer แล้วจึงเริ่ม LobbyController และส่ง ClientReady
RoleController.Start()
LobbyController.Start()
