--!strict

--[[
	ลำดับการ Start ของระบบฝั่งเซิร์ฟเวอร์ (Place ไรเดอร์ เควส 1 — 12132026_2):
	1. GameData.validate()        — ตรวจสอบความถูกต้องของข้อมูลเกมก่อนเริ่มระบบใดๆ
	2. PlayerStateService.Start() — เตรียมระบบสถานะผู้เล่น (Money, Health, FutureIndex, Flags)
	3. DeliveryService.Start()    — เตรียมระบบเควส 1 รอบเช้า ออเดอร์ สภาพสินค้า ดาว และรางวัล
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameData = require(ReplicatedStorage.Shared.GameData)
local PlayerStateService = require(ServerScriptService.Services.PlayerStateService)
local DeliveryService = require(ServerScriptService.Services.DeliveryService)

GameData.validate()

PlayerStateService.Start()
DeliveryService.Start()
