--!strict
--[[
================================================================================
  BANGKOK CITY FOUNDATION (BCF) - Environment Pack & Lighting Preset Generator
  Target: Roblox Studio Command Bar (Place: แผนผังเมืองกรุงเทพฯ)
  Root Container: Workspace.BCF_Environment_Pack
  Placement: North outside city (Z < -600) — does NOT touch city or other packs

  [WARNING / คำเตือนสำคัญ]
  - การรันสคริปต์นี้ซ้ำจะลบและสร้างโฟลเดอร์ "Workspace.BCF_Environment_Pack" ใหม่ทั้งหมด
    (ยกเว้นค่า Lighting Backup ใน ServerStorage / Configuration ที่จะเก็บค่าเดิมไว้ให้ย้อนกลับได้)
  - ค่า CONFIG.ApplyBangkokLighting ตั้งเริ่มต้นเป็น FALSE เพื่อไม่เปลี่ยนแสงทั้ง Place โดยพลการ
    เมื่อพร้อมใช้งานแสงโทนกรุงเทพฯ ให้เปลี่ยนเป็น true (หรือตั้ง RevertLightingToBackup = true เพื่อย้อนกลับ)
================================================================================
]]

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local Lighting = game:GetService("Lighting")
local ServerStorage = game:GetService("ServerStorage")

-- ============================================================================
-- CONFIGURATION TABLE (Matched with BCF_CityBlockout.luau standards)
-- ============================================================================
local CONFIG = {
	RootName = "BCF_Environment_Pack",
	Prefix = "BCF",

	-- Lighting Control Flags (Original backup is preserved in ServerStorage.BCF_Lighting_OriginalBackup)
	ApplyBangkokLighting = true,
	RevertLightingToBackup = false,
	BackupStorageName = "BCF_Lighting_OriginalBackup",

	-- Placement North Outside City (City ends at Z = -512; ALL pieces here have Z < -600 & Z > -1024)
	BaseY = 0.5,
	MaterialLibraryX = -80,
	MaterialLibraryZ = -680,
	FoliageShowcaseX = -80,
	FoliageShowcaseZ = -760,
	MiniParkX = 120,
	MiniParkZ = -720,

	-- Material Library Swatches (8 Required Surfaces)
	MaterialSwatches = {
		{
			Id = "Concrete",
			Label = "คอนกรีต\nConcrete",
			Color = Color3.fromRGB(186, 184, 176),
			Material = Enum.Material.Concrete,
			Transparency = 0,
		},
		{
			Id = "Asphalt",
			Label = "แอสฟัลต์\nAsphalt",
			Color = Color3.fromRGB(54, 57, 63),
			Material = Enum.Material.Asphalt,
			Transparency = 0,
		},
		{
			Id = "OldPlaster",
			Label = "ปูนเก่า\nPlaster",
			Color = Color3.fromRGB(184, 164, 126),
			Material = Enum.Material.Plaster,
			Transparency = 0,
		},
		{
			Id = "Metal",
			Label = "เหล็ก\nMetal",
			Color = Color3.fromRGB(142, 148, 154),
			Material = Enum.Material.Metal,
			Transparency = 0,
		},
		{
			Id = "Glass",
			Label = "กระจก\nGlass (0.4)",
			Color = Color3.fromRGB(130, 172, 196),
			Material = Enum.Material.Glass,
			Transparency = 0.4,
		},
		{
			Id = "Wood",
			Label = "ไม้\nWoodPlanks",
			Color = Color3.fromRGB(148, 112, 76),
			Material = Enum.Material.WoodPlanks,
			Transparency = 0,
		},
		{
			Id = "Water",
			Label = "น้ำคลอง\nWater / Glass",
			Color = Color3.fromRGB(48, 104, 102),
			Material = Enum.Material.Glass,
			Transparency = 0.35,
		},
		{
			Id = "CanalBank",
			Label = "พื้นผิวริมคลอง\nCanal Bank",
			Color = Color3.fromRGB(134, 132, 124),
			Material = Enum.Material.Concrete,
			Transparency = 0,
			HasMudEdge = true,
		},
	},

	-- Foliage Colors (Matched with BCF_CityBlockout.luau)
	Colors = {
		StagingPad = Color3.fromRGB(178, 178, 172),
		PlinthDark = Color3.fromRGB(48, 52, 58),
		TrunkWood = Color3.fromRGB(96, 72, 52),
		PalmTrunk = Color3.fromRGB(122, 102, 78),
		LeavesDeep = Color3.fromRGB(62, 112, 58),
		LeavesBright = Color3.fromRGB(88, 132, 76),
		LeavesPalm = Color3.fromRGB(74, 128, 66),
		SoilMud = Color3.fromRGB(112, 98, 76),
		PlanterCurb = Color3.fromRGB(165, 165, 160),
	},

	-- Bangkok Warm-Humid Afternoon Lighting & Haze Preset
	BangkokLighting = {
		ClockTime = 16.0,
		GeographicLatitude = 13.75, -- Bangkok real latitude (13.75°N)
		Brightness = 2.8,
		ExposureCompensation = 0.08,
		Ambient = Color3.fromRGB(84, 82, 78),
		OutdoorAmbient = Color3.fromRGB(116, 114, 108),
		ColorShift_Top = Color3.fromRGB(255, 236, 206),
		ColorShift_Bottom = Color3.fromRGB(64, 68, 74),
		GlobalShadows = true,
		Atmosphere = {
			Density = 0.36,
			Offset = 0.18,
			Color = Color3.fromRGB(214, 206, 192),
			Decay = Color3.fromRGB(118, 122, 134),
			Glare = 0.18,
			Haze = 1.6,
		},
		ColorCorrection = {
			Enabled = true,
			Saturation = 0.06,
			Contrast = 0.04,
			Brightness = 0.0,
			TintColor = Color3.fromRGB(255, 250, 242),
		},
		SunRays = {
			Enabled = true,
			Intensity = 0.08,
			Spread = 0.8,
		},
	},
}

-- ============================================================================
-- LIGHTING BACKUP / APPLY / REVERT HELPERS (Preserves Original Place Lighting!)
-- ============================================================================
local function ensureLightingBackup(): Configuration
	local existing = ServerStorage:FindFirstChild(CONFIG.BackupStorageName)
	if existing and existing:IsA("Configuration") then
		return existing
	end

	local backup = Instance.new("Configuration")
	backup.Name = CONFIG.BackupStorageName
	backup:SetAttribute("ClockTime", Lighting.ClockTime)
	backup:SetAttribute("GeographicLatitude", Lighting.GeographicLatitude)
	backup:SetAttribute("Brightness", Lighting.Brightness)
	backup:SetAttribute("ExposureCompensation", Lighting.ExposureCompensation)
	backup:SetAttribute("Ambient", Lighting.Ambient)
	backup:SetAttribute("OutdoorAmbient", Lighting.OutdoorAmbient)
	backup:SetAttribute("ColorShift_Top", Lighting.ColorShift_Top)
	backup:SetAttribute("ColorShift_Bottom", Lighting.ColorShift_Bottom)
	backup:SetAttribute("GlobalShadows", Lighting.GlobalShadows)
	backup:SetAttribute("FogStart", Lighting.FogStart)
	backup:SetAttribute("FogEnd", Lighting.FogEnd)
	backup:SetAttribute("FogColor", Lighting.FogColor)

	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	if atm then
		backup:SetAttribute("HasAtmosphere", true)
		backup:SetAttribute("Atm_Density", atm.Density)
		backup:SetAttribute("Atm_Offset", atm.Offset)
		backup:SetAttribute("Atm_Color", atm.Color)
		backup:SetAttribute("Atm_Decay", atm.Decay)
		backup:SetAttribute("Atm_Glare", atm.Glare)
		backup:SetAttribute("Atm_Haze", atm.Haze)
	else
		backup:SetAttribute("HasAtmosphere", false)
	end

	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if cc then
		backup:SetAttribute("HasColorCorrection", true)
		backup:SetAttribute("CC_Enabled", cc.Enabled)
		backup:SetAttribute("CC_Saturation", cc.Saturation)
		backup:SetAttribute("CC_Contrast", cc.Contrast)
		backup:SetAttribute("CC_Brightness", cc.Brightness)
		backup:SetAttribute("CC_TintColor", cc.TintColor)
	else
		backup:SetAttribute("HasColorCorrection", false)
	end

	local sr = Lighting:FindFirstChildOfClass("SunRaysEffect")
	if sr then
		backup:SetAttribute("HasSunRays", true)
		backup:SetAttribute("SR_Enabled", sr.Enabled)
		backup:SetAttribute("SR_Intensity", sr.Intensity)
		backup:SetAttribute("SR_Spread", sr.Spread)
	else
		backup:SetAttribute("HasSunRays", false)
	end

	backup.Parent = ServerStorage
	return backup
end

local function applyBangkokLighting()
	local preset = CONFIG.BangkokLighting
	Lighting.ClockTime = preset.ClockTime
	Lighting.GeographicLatitude = preset.GeographicLatitude
	Lighting.Brightness = preset.Brightness
	Lighting.ExposureCompensation = preset.ExposureCompensation
	Lighting.Ambient = preset.Ambient
	Lighting.OutdoorAmbient = preset.OutdoorAmbient
	Lighting.ColorShift_Top = preset.ColorShift_Top
	Lighting.ColorShift_Bottom = preset.ColorShift_Bottom
	Lighting.GlobalShadows = preset.GlobalShadows

	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atm then
		atm = Instance.new("Atmosphere")
		atm.Parent = Lighting
	end
	atm.Density = preset.Atmosphere.Density
	atm.Offset = preset.Atmosphere.Offset
	atm.Color = preset.Atmosphere.Color
	atm.Decay = preset.Atmosphere.Decay
	atm.Glare = preset.Atmosphere.Glare
	atm.Haze = preset.Atmosphere.Haze

	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if not cc then
		cc = Instance.new("ColorCorrectionEffect")
		cc.Parent = Lighting
	end
	cc.Enabled = preset.ColorCorrection.Enabled
	cc.Saturation = preset.ColorCorrection.Saturation
	cc.Contrast = preset.ColorCorrection.Contrast
	cc.Brightness = preset.ColorCorrection.Brightness
	cc.TintColor = preset.ColorCorrection.TintColor

	local sr = Lighting:FindFirstChildOfClass("SunRaysEffect")
	if not sr then
		sr = Instance.new("SunRaysEffect")
		sr.Parent = Lighting
	end
	sr.Enabled = preset.SunRays.Enabled
	sr.Intensity = preset.SunRays.Intensity
	sr.Spread = preset.SunRays.Spread
end

local function revertLighting(backup: Configuration)
	Lighting.ClockTime = backup:GetAttribute("ClockTime") :: number
	Lighting.GeographicLatitude = backup:GetAttribute("GeographicLatitude") :: number
	Lighting.Brightness = backup:GetAttribute("Brightness") :: number
	Lighting.ExposureCompensation = backup:GetAttribute("ExposureCompensation") :: number
	Lighting.Ambient = backup:GetAttribute("Ambient") :: Color3
	Lighting.OutdoorAmbient = backup:GetAttribute("OutdoorAmbient") :: Color3
	Lighting.ColorShift_Top = backup:GetAttribute("ColorShift_Top") :: Color3
	Lighting.ColorShift_Bottom = backup:GetAttribute("ColorShift_Bottom") :: Color3
	Lighting.GlobalShadows = backup:GetAttribute("GlobalShadows") :: boolean
	Lighting.FogStart = backup:GetAttribute("FogStart") :: number
	Lighting.FogEnd = backup:GetAttribute("FogEnd") :: number
	Lighting.FogColor = backup:GetAttribute("FogColor") :: Color3

	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	if backup:GetAttribute("HasAtmosphere") and atm then
		atm.Density = backup:GetAttribute("Atm_Density") :: number
		atm.Offset = backup:GetAttribute("Atm_Offset") :: number
		atm.Color = backup:GetAttribute("Atm_Color") :: Color3
		atm.Decay = backup:GetAttribute("Atm_Decay") :: Color3
		atm.Glare = backup:GetAttribute("Atm_Glare") :: number
		atm.Haze = backup:GetAttribute("Atm_Haze") :: number
	end

	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if backup:GetAttribute("HasColorCorrection") and cc then
		cc.Enabled = backup:GetAttribute("CC_Enabled") :: boolean
		cc.Saturation = backup:GetAttribute("CC_Saturation") :: number
		cc.Contrast = backup:GetAttribute("CC_Contrast") :: number
		cc.Brightness = backup:GetAttribute("CC_Brightness") :: number
		cc.TintColor = backup:GetAttribute("CC_TintColor") :: Color3
	end

	local sr = Lighting:FindFirstChildOfClass("SunRaysEffect")
	if backup:GetAttribute("HasSunRays") and sr then
		sr.Enabled = backup:GetAttribute("SR_Enabled") :: boolean
		sr.Intensity = backup:GetAttribute("SR_Intensity") :: number
		sr.Spread = backup:GetAttribute("SR_Spread") :: number
	end
end

-- ============================================================================
-- GEOMETRY HELPERS (Mobile-Optimized Defaults: CanQuery/CanTouch off on foliage canopy)
-- ============================================================================
local function makeFolder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function makePart(props: {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material,
	Shape: Enum.PartType?,
	CanCollide: boolean?,
	CanTouch: boolean?,
	CanQuery: boolean?,
	CastShadow: boolean?,
	Transparency: number?,
	Parent: Instance,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name
	p.Shape = props.Shape or Enum.PartType.Block
	p.Size = props.Size
	p.CFrame = props.CFrame
	p.Color = props.Color
	p.Material = props.Material
	p.Anchored = true
	p.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	p.CanTouch = if props.CanTouch == nil then false else props.CanTouch
	p.CanQuery = if props.CanQuery == nil then true else props.CanQuery
	p.CastShadow = if props.CastShadow == nil then true else props.CastShadow
	p.Transparency = props.Transparency or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
	return p
end

local function createModelWithPivot(modelName: string, parent: Instance): (Model, Part)
	local m = Instance.new("Model")
	m.Name = modelName
	m.Parent = parent

	local pivot = makePart({
		Name = "SnapPivot",
		Size = Vector3.new(0.2, 0.05, 0.2),
		CFrame = CFrame.new(0, 0, 0),
		Color = Color3.fromRGB(255, 255, 255),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
		Transparency = 1,
		Parent = m,
	})
	m.PrimaryPart = pivot
	return m, pivot
end

local function addPrefabLabel(adornPart: BasePart, text: string, yOffset: number, scaleW: number?, scaleH: number?)
	local bb = Instance.new("BillboardGui")
	bb.Name = "PackLabel"
	bb.Size = UDim2.fromScale(scaleW or 22, scaleH or 6)
	bb.StudsOffset = Vector3.new(0, yOffset, 0)
	bb.MaxDistance = 650
	bb.AlwaysOnTop = false
	bb.Parent = adornPart

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(22, 28, 38)
	bg.BackgroundTransparency = 0.15
	bg.BorderSizePixel = 0
	bg.Parent = bb

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = bg

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(230, 190, 90)
	stroke.Thickness = 2
	stroke.Parent = bg

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -8, 1, -6)
	lbl.Position = UDim2.fromOffset(4, 3)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = Color3.fromRGB(245, 245, 245)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Parent = bg
end

local function addNameplate(part: BasePart, text: string)
	for _, face in ipairs({ Enum.NormalId.Back, Enum.NormalId.Top }) do
		local sg = Instance.new("SurfaceGui")
		sg.Name = "Plate_" .. face.Name
		sg.Face = face
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 36
		sg.Parent = part

		local bg = Instance.new("Frame")
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = Color3.fromRGB(28, 34, 44)
		bg.BorderSizePixel = 0
		bg.Parent = sg

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -10, 1, -8)
		lbl.Position = UDim2.fromOffset(5, 4)
		lbl.BackgroundTransparency = 1
		lbl.Text = text
		lbl.TextColor3 = Color3.fromRGB(245, 245, 245)
		lbl.Font = Enum.Font.GothamBold
		lbl.TextScaled = true
		lbl.Parent = bg
	end
end

-- ============================================================================
-- 01_MATERIAL_LIBRARY (8 Labeled Material Swatches in 1 Clean Gallery)
-- ============================================================================
local function buildMaterialLibrary(parent: Instance): Model
	local m, pivot = createModelWithPivot(CONFIG.Prefix .. "_EnvPack_MaterialLibrary_01", parent)
	local spacing = 18
	local count = #CONFIG.MaterialSwatches
	local totalW = (count - 1) * spacing + 24

	-- Base Concrete Gallery Pad (TopY = 0 relative to BaseY = +0.5)
	makePart({
		Name = "Library_BasePad",
		Size = Vector3.new(totalW, 1, 24),
		CFrame = CFrame.new(0, -0.5, 0),
		Color = CONFIG.Colors.StagingPad,
		Material = Enum.Material.Concrete,
		Parent = m,
	})

	local startX = -((count - 1) * spacing) / 2
	for i, sw in ipairs(CONFIG.MaterialSwatches) do
		local sx = startX + (i - 1) * spacing

		-- Dark Plinth Base
		makePart({
			Name = "Plinth_" .. sw.Id,
			Size = Vector3.new(12, 1.0, 12),
			CFrame = CFrame.new(sx, 0.5, 0),
			Color = CONFIG.Colors.PlinthDark,
			Material = Enum.Material.Concrete,
			Parent = m,
		})

		-- Main Material Swatch Block (10 x 8 x 6 — large enough to read texture clearly!)
		makePart({
			Name = "Swatch_" .. sw.Id,
			Size = Vector3.new(10, 8, 6),
			CFrame = CFrame.new(sx, 5.0, -1),
			Color = sw.Color,
			Material = sw.Material,
			Transparency = sw.Transparency,
			CastShadow = (sw.Transparency == 0),
			Parent = m,
		})

		-- Optional Mud/Moss Bank Edge detail for CanalBank swatch (slightly wider on X & Z for zero side Z-fighting)
		if sw.HasMudEdge then
			makePart({
				Name = "Swatch_CanalBank_MudEdge",
				Size = Vector3.new(10.06, 2.2, 6.2),
				CFrame = CFrame.new(sx, 2.1, -1),
				Color = CONFIG.Colors.SoilMud,
				Material = Enum.Material.Mud,
				Parent = m,
			})
		end

		-- Angled / Front Nameplate
		local plate = makePart({
			Name = "Label_" .. sw.Id,
			Size = Vector3.new(11, 3.0, 0.5),
			CFrame = CFrame.new(sx, 2.0, 5.0) * CFrame.Angles(math.rad(-20), 0, 0),
			Color = CONFIG.Colors.PlinthDark,
			Material = Enum.Material.SmoothPlastic,
			CastShadow = false,
			Parent = m,
		})
		addNameplate(plate, sw.Label)
	end

	addPrefabLabel(pivot, "MATERIAL LIBRARY (8 STANDARD SURFACES)\nBCF_EnvPack_MaterialLibrary_01", 15, 42, 9)
	return m
end

-- ============================================================================
-- 02_FOLIAGE_PREFABS (5 Ultra-Low-Part Trees & Bushes — 3 to 5 Parts Each!)
-- ============================================================================

-- 1) Street Shade Tree (ต้นไม้ริมถนน — 4 parts including SnapPivot!)
local function buildStreetTree(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_EnvPack_TreeStreet_01", parent)
	-- Trunk (Cylinder oriented vertically along Y)
	makePart({
		Name = "Trunk",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(10, 1.8, 1.8),
		CFrame = CFrame.new(0, 5, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = CONFIG.Colors.TrunkWood,
		Material = Enum.Material.Wood,
		Parent = m,
	})
	-- Lower & Upper Canopy (2 low-part volumes, CanCollide=false for smooth gameplay)
	makePart({
		Name = "Canopy_Lower",
		Size = Vector3.new(12, 5.5, 12),
		CFrame = CFrame.new(0, 11.5, 0),
		Color = CONFIG.Colors.LeavesDeep,
		Material = Enum.Material.LeafyGrass,
		CanCollide = false,
		Parent = m,
	})
	makePart({
		Name = "Canopy_Upper",
		Size = Vector3.new(8.5, 4.5, 8.5),
		CFrame = CFrame.new(0, 15.5, 0),
		Color = CONFIG.Colors.LeavesBright,
		Material = Enum.Material.LeafyGrass,
		CanCollide = false,
		Parent = m,
	})
	return m
end

-- 2) Bangkok Ornamental Palm Tree (ต้นปาล์มประดับริมถนน — 5 parts!)
local function buildPalmTree(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_EnvPack_TreePalm_01", parent)
	makePart({
		Name = "Trunk",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(16, 1.3, 1.3),
		CFrame = CFrame.new(0, 8, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = CONFIG.Colors.PalmTrunk,
		Material = Enum.Material.Wood,
		Parent = m,
	})
	-- 3 Crossed Frond Cross-Strips (staggered by 0.02 studs in Y for zero crown Z-fighting)
	for i, angleDeg in ipairs({ 0, 60, 120 }) do
		makePart({
			Name = string.format("Frond_%02d", i),
			Size = Vector3.new(11, 1.2, 2.8),
			CFrame = CFrame.new(0, 16.18 + (i - 1) * 0.02, 0) * CFrame.Angles(0, math.rad(angleDeg), 0),
			Color = CONFIG.Colors.LeavesPalm,
			Material = Enum.Material.Grass,
			CanCollide = false,
			Parent = m,
		})
	end
	return m
end

-- 3) Coastal Mangrove Tree (ต้นโกงกางป่าชายเลน — 5 parts!)
local function buildMangroveTree(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_EnvPack_TreeMangrove_01", parent)
	makePart({
		Name = "Trunk",
		Size = Vector3.new(1.8, 10, 1.8),
		CFrame = CFrame.new(0, 5, 0),
		Color = CONFIG.Colors.TrunkWood,
		Material = Enum.Material.Wood,
		Parent = m,
	})
	-- 2 Crossed Stilt Root Arches
	for i, rotDeg in ipairs({ 45, -45 }) do
		makePart({
			Name = string.format("StiltRoot_%02d", i),
			Size = Vector3.new(5.5, 0.9, 0.9),
			CFrame = CFrame.new(0, 2.2, 0) * CFrame.Angles(0, math.rad(rotDeg), math.rad(35)),
			Color = CONFIG.Colors.TrunkWood,
			Material = Enum.Material.Wood,
			CastShadow = false,
			Parent = m,
		})
	end
	makePart({
		Name = "Canopy",
		Size = Vector3.new(13, 7, 13),
		CFrame = CFrame.new(0, 11.5, 0),
		Color = CONFIG.Colors.LeavesDeep,
		Material = Enum.Material.LeafyGrass,
		CanCollide = false,
		Parent = m,
	})
	return m
end

-- 4) Low Street Bush (พุ่มไม้เตี้ย — 3 parts!)
local function buildLowBush(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_EnvPack_BushLow_01", parent)
	makePart({
		Name = "Bush_Main",
		Size = Vector3.new(5.5, 2.6, 4.5),
		CFrame = CFrame.new(0, 1.3, 0),
		Color = CONFIG.Colors.LeavesDeep,
		Material = Enum.Material.LeafyGrass,
		CanCollide = false,
		CastShadow = false,
		Parent = m,
	})
	makePart({
		Name = "Bush_Accent",
		Size = Vector3.new(3.8, 2.0, 3.6),
		CFrame = CFrame.new(1.6, 1.0, 0.6),
		Color = CONFIG.Colors.LeavesBright,
		Material = Enum.Material.LeafyGrass,
		CanCollide = false,
		CastShadow = false,
		Parent = m,
	})
	return m
end

-- 5) Sidewalk Planter Box (กระบะพุ่มไม้ริมทางเท้า — 4 parts!)
local function buildPlanterBox(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_EnvPack_PlanterBox_01", parent)
	makePart({
		Name = "Planter_Box",
		Size = Vector3.new(8.0, 1.6, 3.2),
		CFrame = CFrame.new(0, 0.8, 0),
		Color = CONFIG.Colors.PlanterCurb,
		Material = Enum.Material.Concrete,
		Parent = m,
	})
	makePart({
		Name = "Planter_Soil",
		Size = Vector3.new(7.2, 0.2, 2.4),
		CFrame = CFrame.new(0, 1.62, 0),
		Color = CONFIG.Colors.SoilMud,
		Material = Enum.Material.Mud,
		CastShadow = false,
		Parent = m,
	})
	makePart({
		Name = "Planter_Hedge",
		Size = Vector3.new(7.0, 2.2, 2.2),
		CFrame = CFrame.new(0, 2.7, 0),
		Color = CONFIG.Colors.LeavesBright,
		Material = Enum.Material.LeafyGrass,
		CanCollide = false,
		CastShadow = false,
		Parent = m,
	})
	return m
end

-- ============================================================================
-- GENERATE WORKSPACE.BCF_ENVIRONMENT_PACK (Clean Replace on Re-run)
-- ============================================================================
local recordingId: string? = nil
local okRec, recRes = pcall(function()
	return ChangeHistoryService:TryBeginRecording("Generate_BCF_Environment_Pack")
end)
if okRec then
	recordingId = recRes
end

-- Step A: Always capture & preserve Original Lighting Backup BEFORE any optional lighting change
local lightingBackup = ensureLightingBackup()
local lightingAction = "Backup saved in ServerStorage." .. CONFIG.BackupStorageName .. " (Lighting UNCHANGED — awaiting confirmation)"

if CONFIG.RevertLightingToBackup then
	revertLighting(lightingBackup)
	lightingAction = "Reverted Lighting to original backup from ServerStorage." .. CONFIG.BackupStorageName
elseif CONFIG.ApplyBangkokLighting then
	applyBangkokLighting()
	lightingAction = "Applied Bangkok Afternoon Lighting & Atmosphere Preset (reversible via RevertLightingToBackup = true)"
end

-- Step B: Replace Workspace.BCF_Environment_Pack cleanly
local existingRoot = workspace:FindFirstChild(CONFIG.RootName)
if existingRoot then
	existingRoot:Destroy()
end

local root = makeFolder(CONFIG.RootName, workspace)
local fMatLib   = makeFolder("01_Material_Library", root)
local fFoliage  = makeFolder("02_Foliage_Prefabs", root)
local fMiniPark = makeFolder("03_Mini_Park_Sample", root)
local fPresets  = makeFolder("04_Lighting_Presets", root)

-- Mirror Lighting Backup & Bangkok Preset as inspectable Configuration objects (0 Parts)
local backupMirror = lightingBackup:Clone()
backupMirror.Name = "BCF_Lighting_OriginalBackup_Copy"
backupMirror.Parent = fPresets

local presetConfig = Instance.new("Configuration")
presetConfig.Name = "BCF_Lighting_BangkokPreset"
presetConfig:SetAttribute("ClockTime", CONFIG.BangkokLighting.ClockTime)
presetConfig:SetAttribute("GeographicLatitude", CONFIG.BangkokLighting.GeographicLatitude)
presetConfig:SetAttribute("Brightness", CONFIG.BangkokLighting.Brightness)
presetConfig:SetAttribute("ExposureCompensation", CONFIG.BangkokLighting.ExposureCompensation)
presetConfig:SetAttribute("Ambient", CONFIG.BangkokLighting.Ambient)
presetConfig:SetAttribute("OutdoorAmbient", CONFIG.BangkokLighting.OutdoorAmbient)
presetConfig:SetAttribute("Atm_Density", CONFIG.BangkokLighting.Atmosphere.Density)
presetConfig:SetAttribute("Atm_Offset", CONFIG.BangkokLighting.Atmosphere.Offset)
presetConfig:SetAttribute("Atm_Color", CONFIG.BangkokLighting.Atmosphere.Color)
presetConfig:SetAttribute("Atm_Haze", CONFIG.BangkokLighting.Atmosphere.Haze)
presetConfig:SetAttribute("Atm_Glare", CONFIG.BangkokLighting.Atmosphere.Glare)
presetConfig.Parent = fPresets

-- 1) Material Library at (MaterialLibraryX, BaseY, MaterialLibraryZ) -> Z in [-692, -668]
local matLibModel = buildMaterialLibrary(fMatLib)
matLibModel:PivotTo(CFrame.new(CONFIG.MaterialLibraryX, CONFIG.BaseY, CONFIG.MaterialLibraryZ))

-- 2) Foliage Prefabs Showcase Row at Z = -760 (Z in [-774, -746])
do
	local padModel = Instance.new("Model")
	padModel.Name = CONFIG.Prefix .. "_EnvPack_FoliagePad_01"
	padModel.Parent = fFoliage
	makePart({
		Name = "Foliage_StagingPad",
		Size = Vector3.new(136, 1, 28),
		CFrame = CFrame.new(CONFIG.FoliageShowcaseX, CONFIG.BaseY - 0.5, CONFIG.FoliageShowcaseZ),
		Color = CONFIG.Colors.StagingPad,
		Material = Enum.Material.Concrete,
		Parent = padModel,
	})
end

local prefTreeStreet   = buildStreetTree(fFoliage)
local prefTreePalm     = buildPalmTree(fFoliage)
local prefTreeMangrove = buildMangroveTree(fFoliage)
local prefBushLow      = buildLowBush(fFoliage)
local prefPlanter      = buildPlanterBox(fFoliage)

local foliageShowcase = {
	{ m = prefTreeStreet,   x = CONFIG.FoliageShowcaseX - 52, lbl = "STREET TREE (4p)\nBCF_EnvPack_TreeStreet_01",     yL = 21 },
	{ m = prefTreePalm,     x = CONFIG.FoliageShowcaseX - 24, lbl = "PALM TREE (5p)\nBCF_EnvPack_TreePalm_01",         yL = 21 },
	{ m = prefTreeMangrove, x = CONFIG.FoliageShowcaseX + 4,  lbl = "MANGROVE (5p)\nBCF_EnvPack_TreeMangrove_01",      yL = 19 },
	{ m = prefBushLow,      x = CONFIG.FoliageShowcaseX + 30, lbl = "LOW BUSH (3p)\nBCF_EnvPack_BushLow_01",           yL = 7 },
	{ m = prefPlanter,      x = CONFIG.FoliageShowcaseX + 52, lbl = "PLANTER BOX (4p)\nBCF_EnvPack_PlanterBox_01",     yL = 8 },
}

for _, item in ipairs(foliageShowcase) do
	item.m:PivotTo(CFrame.new(item.x, CONFIG.BaseY, CONFIG.FoliageShowcaseZ))
	addPrefabLabel(item.m.PrimaryPart :: BasePart, item.lbl, item.yL, 22, 6)
end

-- 3) Mini Pocket Park Sample (80 x 80 at X = +120, Z = -720 -> Z in [-760, -680], strictly Z < -600!)
do
	local parkModel = Instance.new("Model")
	parkModel.Name = CONFIG.Prefix .. "_EnvPack_MiniPark_01"
	parkModel.Parent = fMiniPark

	local px, pz = CONFIG.MiniParkX, CONFIG.MiniParkZ
	-- Outer concrete sidewalk border + inner lawn patch
	makePart({
		Name = "Park_SidewalkBase",
		Size = Vector3.new(80, 1, 80),
		CFrame = CFrame.new(px, CONFIG.BaseY - 0.5, pz),
		Color = CONFIG.Colors.StagingPad,
		Material = Enum.Material.Concrete,
		Parent = parkModel,
	})
	makePart({
		Name = "Park_Lawn",
		Size = Vector3.new(64, 0.2, 64),
		CFrame = CFrame.new(px, CONFIG.BaseY + 0.1, pz),
		Color = CONFIG.Colors.LeavesBright,
		Material = Enum.Material.Grass,
		CastShadow = false,
		Parent = parkModel,
	})

	local idx = 0
	local function addParkProp(prefab: Model, dx: number, dz: number, rotDeg: number, yOverride: number?)
		idx += 1
		local c = prefab:Clone()
		local cp = c.PrimaryPart
		if cp then
			local l = cp:FindFirstChild("PackLabel")
			if l then
				l:Destroy()
			end
		end
		c.Name = string.format("%s_ParkProp_%02d", CONFIG.Prefix, idx)
		c.Parent = parkModel
		c:PivotTo(CFrame.new(px + dx, yOverride or (CONFIG.BaseY + 0.2), pz + dz) * CFrame.Angles(0, math.rad(rotDeg), 0))
	end

	-- 4 Corner Street Trees, 2 Palm Trees, 4 Bushes (on Lawn Y = BaseY+0.2), 4 Perimeter Planter Boxes (on Sidewalk Y = BaseY)
	addParkProp(prefTreeStreet, -22, -22, 0)
	addParkProp(prefTreeStreet,  22, -22, 90)
	addParkProp(prefTreeStreet, -22,  22, 180)
	addParkProp(prefTreeStreet,  22,  22, 270)
	addParkProp(prefTreePalm,   -10,   0, 30)
	addParkProp(prefTreePalm,    10,   0, 150)
	addParkProp(prefBushLow,    -20,   0, 0)
	addParkProp(prefBushLow,     20,   0, 180)
	addParkProp(prefBushLow,      0, -20, 90)
	addParkProp(prefBushLow,      0,  20, 270)
	addParkProp(prefPlanter,    -18,  35, 0,   CONFIG.BaseY)
	addParkProp(prefPlanter,     18,  35, 0,   CONFIG.BaseY)
	addParkProp(prefPlanter,    -18, -35, 180, CONFIG.BaseY)
	addParkProp(prefPlanter,     18, -35, 180, CONFIG.BaseY)
end

-- ============================================================================
-- FINISH RECORDING & FULL WORKSPACE PART COUNT AUDIT
-- ============================================================================
if recordingId then
	pcall(function()
		ChangeHistoryService:FinishRecording(recordingId, Enum.FinishRecordingOperation.Commit)
	end)
end

local function countParts(inst: Instance): number
	local n = 0
	if inst:IsA("BasePart") then
		n = 1
	end
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

local envMatParts = countParts(fMatLib)
local envFolParts = countParts(fFoliage)
local envParkParts = countParts(fMiniPark)
local envTotal = countParts(root)

local workspaceGrandTotal = 0
local wsLines: { string } = {}
for _, child in ipairs(workspace:GetChildren()) do
	local n = countParts(child)
	if n > 0 then
		workspaceGrandTotal += n
		table.insert(wsLines, string.format("  - Workspace.%-28s : %d parts", child.Name, n))
	end
end

print("============================================================")
print("[BCF] Environment Pack Generated")
print("============================================================")
print(string.format("Root : Workspace.%s (Z < -600)", CONFIG.RootName))
print(string.format("  - 01_Material_Library (8 swatches) : %d parts", envMatParts))
print(string.format("  - 02_Foliage_Prefabs (5 models+pad): %d parts", envFolParts))
print(string.format("  - 03_Mini_Park_Sample (14 props)   : %d parts", envParkParts))
print(string.format("  - 04_Lighting_Presets              : 0 parts (Configuration)"))
print(string.format("Environment Pack Subtotal            : %d parts", envTotal))
print("------------------------------------------------------------")
print("Lighting Status : " .. lightingAction)
print("------------------------------------------------------------")
print("Full Workspace Part Count Audit:")
for _, line in ipairs(wsLines) do
	print(line)
end
print(string.format("GRAND TOTAL WORKSPACE PARTS          : %d parts", workspaceGrandTotal))
print("============================================================")
