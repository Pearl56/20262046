--!strict

--[[
	ลำดับการ Start ของระบบฝั่งเซิร์ฟเวอร์ (Place Lobby):
	1. GameData.validate()          — ตรวจสอบความถูกต้องของข้อมูลเกมก่อนเริ่มระบบใดๆ
	2. RoleService.Start()          — เตรียมระบบ Stage ล็อบบี้ สุ่มจังหวัด/อาชีพ และล็อกบทบาท
	3. CardService.Start()          — เตรียมระบบสุ่ม/เลือกสแตมป์ตัวละคร (ทำงานต่อจาก RoleService)
	4. TeleportService_Start.Start() — เชื่อม StartWorld สำหรับย้ายผู้เล่นเข้าสู่ Place Game ส่วนตัว
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameData = require(ReplicatedStorage.Shared.GameData)
local RoleService = require(ServerScriptService.Services.RoleService)
local CardService = require(ServerScriptService.Services.CardService)
local TeleportService_Start = require(ServerScriptService.Services.TeleportService_Start)

GameData.validate()

RoleService.Start()
CardService.Start()
TeleportService_Start.Start()
