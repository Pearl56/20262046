--!strict

--[[
	ลำดับการ Start ของระบบฝั่งเซิร์ฟเวอร์ (Place Game):
	1. GameData.validate()        — ตรวจสอบความถูกต้องของข้อมูลเกมก่อนเริ่มระบบใดๆ
	2. PlayerStateService.Start() — เตรียมระบบสถานะผู้เล่น (Money, Health, FutureIndex, Flags) และล้างข้อมูลเมื่อออก
	3. GameEntryService.Start()   — ตรวจ TeleportData, เรียก PlayerStateService.Init, ตั้ง Stage = Playing และวาร์ปไปจุดเกิด
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameData = require(ReplicatedStorage.Shared.GameData)
local PlayerStateService = require(ServerScriptService.Services.PlayerStateService)
local GameEntryService = require(ServerScriptService.Services.GameEntryService)

GameData.validate()

PlayerStateService.Start()
GameEntryService.Start()
