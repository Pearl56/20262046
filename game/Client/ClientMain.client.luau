--!strict

-- ฝั่งไคลเอนต์ของ Place Game: ปิด Health bar เริ่มต้นของ Roblox (Attribute Health ของเกมไม่ผูกกับ Humanoid.Health)
local StarterGui = game:GetService("StarterGui")

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
end)
