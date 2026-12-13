--!strict

local clientFolder = script.Parent
assert(clientFolder ~= nil, "ClientMain must be inside Client folder")

local controllersFolder = clientFolder:WaitForChild("Controllers")
local RoleController = require(controllersFolder:WaitForChild("RoleController") :: ModuleScript)

RoleController.Start()
