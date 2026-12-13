--!strict

local GameData = require(script.Parent.GameData)

export type TeleportPayload = GameData.TeleportPayload

local TeleportData = {}

TeleportData.VERSION = GameData.TELEPORT_DATA_VERSION
TeleportData.BuildTeleportData = GameData.BuildTeleportData
TeleportData.ValidateTeleportData = GameData.ValidateTeleportData

return TeleportData
