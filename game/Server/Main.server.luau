--!strict

--[[
	ลำดับการ Start ของระบบฝั่งเซิร์ฟเวอร์:
	1. GameData.validate()        — ตรวจสอบความถูกต้องของข้อมูลเกมก่อนเริ่มระบบใดๆ
	2. PlayerStateService.Start() — เตรียมระบบสถานะผู้เล่นและล้างข้อมูลเมื่อผู้เล่นออก
	3. RoleService.Start()        — เตรียมระบบสุ่มจังหวัด/อาชีพ (ต้องใช้ PlayerStateService)
	4. CardService.Start()        — เตรียมระบบเลือกการ์ดและวาร์ปจุดเกิด (ทำงานต่อจาก RoleService)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameData = require(ReplicatedStorage.Shared.GameData)
local PlayerStateService = require(ServerScriptService.Services.PlayerStateService)
local RoleService = require(ServerScriptService.Services.RoleService)
local CardService = require(ServerScriptService.Services.CardService)

GameData.validate()

PlayerStateService.Start()
RoleService.Start()
CardService.Start()
