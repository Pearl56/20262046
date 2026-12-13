--!strict

-- ข้อมูลดีบั๊กสำหรับทดสอบ Place Game ใน Studio เท่านั้น (ไม่ทำงานบนเซิร์ฟเวอร์จริง)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local GameData = require(ReplicatedStorage.Shared.GameData)

local DebugEntryConfig = {}

function DebugEntryConfig.GetStudioDebugTeleportData(): GameData.TeleportPayload?
	if not RunService:IsStudio() then
		return nil
	end
	return {
		v = Constants.TELEPORT_DATA_VERSION,
		province = "Bangkok",
		job = "Rider",
		cardId = "RIDER_TON",
	}
end

return DebugEntryConfig
