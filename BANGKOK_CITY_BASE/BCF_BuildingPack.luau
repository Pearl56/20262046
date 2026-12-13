--!strict
--[[
================================================================================
  BANGKOK CITY FOUNDATION (BCF) - Modular Building Pack Generator
  Target: Roblox Studio Command Bar (Place: แผนผังเมืองกรุงเทพฯ)
  Root Container: Workspace.BCF_Modular_Building_Pack
  Placement: West outside city (X < -600) — does NOT touch BANGKOK_CITY_BASE or Road Pack

  [WARNING / คำเตือนสำคัญ]
  - การรันสคริปต์นี้ซ้ำจะลบและสร้างโฟลเดอร์ "Workspace.BCF_Modular_Building_Pack" ใหม่ทั้งหมด
  - งานที่แก้ด้วยมือภายใน "Workspace.BCF_Modular_Building_Pack" จะหายถาวรเมื่อรันซ้ำ
  - สคริปต์นี้จะไม่แตะต้อง Workspace.BANGKOK_CITY_BASE, BCF_Modular_Road_Pack, Baseplate หรือ SpawnLocation
================================================================================
]]

local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- ============================================================================
-- CONFIGURATION TABLE (Matched 1:1 with BCF_CityBlockout.luau standards)
-- ============================================================================
local CONFIG = {
	RootName = "BCF_Modular_Building_Pack",
	Prefix = "BCF",

	-- Core Modular Building Standards
	ModuleWidth = 16,      -- โมดูลกว้าง 16 studs
	FloorHeight = 12,      -- สูงชั้นละ 12 studs
	DoorWidth = 5,         -- ประตูกว้าง 5 studs
	DoorHeight = 8,        -- ประตูสูง 8 studs
	WallThickness = 1,     -- ความหนาผนัง 1 stud (วางเป็น Cladding รอบแผ่นพื้น 16x16 ไม่ซ้อนทับกัน)
	FloorThickness = 1,    -- ความหนาแผ่นพื้นชั้น 1 stud (Y = 0..1)
	RoofThickness = 1,     -- ความหนาแผ่นหลังคา 1 stud (Y = 0..1)
	ParapetHeight = 2.5,   -- ขอบกันตกบนดาดฟ้า

	-- Window Opening Standard (inside 16 x 12 panel)
	WindowWidth = 8,       -- กว้าง 8 studs (X in [-4, +4])
	WindowHeight = 5,      -- สูง 5 studs (Y in [4, 9])
	WindowSillY = 4,

	-- Base Elevation & Placement West Outside City (X < -600 and inside Baseplate X > -1024)
	BaseY = 0.5,           -- ระดับผิวทางเท้า/แปลงอาคารมาตรฐานเดียวกับ BCF_CityBlockout.luau
	ModuleShowcaseX = -672,
	SampleBuildingsX = -848,

	-- Colors (Exact match with BCF_CityBlockout.luau)
	Colors = {
		StagingPad = Color3.fromRGB(178, 178, 172),
		DefaultWall = Color3.fromRGB(205, 202, 194),
		DefaultTrim = Color3.fromRGB(162, 168, 176),
		FloorConcrete = Color3.fromRGB(168, 166, 160),
		RoofConcrete = Color3.fromRGB(128, 132, 138),
		RoofMembrane = Color3.fromRGB(102, 106, 112),
		WindowGlass = Color3.fromRGB(130, 172, 196),
		WindowFrame = Color3.fromRGB(54, 60, 68),
		DoorFrame = Color3.fromRGB(46, 54, 64),
		DoorLeaf = Color3.fromRGB(82, 68, 56),

		-- Zone Palettes from BCF_CityBlockout.luau
		ShophouseWall = Color3.fromRGB(194, 144, 102),   -- OldComm terracotta
		ShophouseAccent = Color3.fromRGB(184, 164, 126), -- OldComm warm ochre
		HouseLower = Color3.fromRGB(218, 198, 166),      -- Suburban warm cream
		HouseUpperWood = Color3.fromRGB(148, 112, 76),   -- Coastal/Timber wood
		OfficeWall = Color3.fromRGB(108, 136, 168),      -- Downtown steel blue
		OfficePodium = Color3.fromRGB(162, 168, 176),    -- Downtown concrete podium
		FactoryWall = Color3.fromRGB(142, 148, 154),     -- Industrial metal gray
		FactoryAccent = Color3.fromRGB(172, 118, 84),    -- Industrial rust accent
	},

	Materials = {
		Wall = Enum.Material.SmoothPlastic,
		Concrete = Enum.Material.Concrete,
		Glass = Enum.Material.Glass,
		Metal = Enum.Material.Metal,
		Wood = Enum.Material.WoodPlanks,
	},
}

-- ============================================================================
-- HELPERS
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
	CanCollide: boolean?,
	Transparency: number?,
	Tag: string?,
	Parent: Instance,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name
	p.Size = props.Size
	p.CFrame = props.CFrame
	p.Color = props.Color
	p.Material = props.Material
	p.Anchored = true
	p.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	p.Transparency = props.Transparency or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props.Tag then
		p:SetAttribute("BCF_Role", props.Tag)
	end
	p.Parent = props.Parent
	return p
end

local function createModelWithPivot(modelName: string, parent: Instance): (Model, Part)
	local m = Instance.new("Model")
	m.Name = modelName
	m.Parent = parent

	-- SnapPivot sits at exact local (0, 0, 0) bottom-center so horizontal 16-stud and vertical 12-stud snapping align to 0.000
	local pivot = makePart({
		Name = "SnapPivot",
		Size = Vector3.new(0.2, 0.05, 0.2),
		CFrame = CFrame.new(0, 0, 0),
		Color = Color3.fromRGB(255, 255, 255),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Transparency = 1,
		Parent = m,
	})
	m.PrimaryPart = pivot
	return m, pivot
end

local function addLabel(adornPart: BasePart, text: string, yOffset: number, scaleW: number?, scaleH: number?)
	local bb = Instance.new("BillboardGui")
	bb.Name = "PackLabel"
	bb.Size = UDim2.fromScale(scaleW or 26, scaleH or 7)
	bb.StudsOffset = Vector3.new(0, yOffset, 0)
	bb.MaxDistance = 700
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

-- Helper to re-skin a cloned module for a specific building zone style
local function styleClone(model: Model, wallColor: Color3, wallMat: Enum.Material, trimColor: Color3?)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			local role = d:GetAttribute("BCF_Role")
			if role == "WallBody" then
				d.Color = wallColor
				d.Material = wallMat
			elseif role == "WallTrim" and trimColor then
				d.Color = trimColor
			end
		end
	end
end

-- ============================================================================
-- 01_MODULES: 5 Standalone Modular Prefabs (16 wide x 12 floor height, Door 5x8)
-- Local convention: +Z = Exterior face, -Z = Interior face, Y = 0..12, X = -8..+8
-- ============================================================================

-- 1) WALL MODULE (16 x 12 x 1)
local function buildWallModule(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_BldgMod_Wall_01", parent)
	local W, H, T = CONFIG.ModuleWidth, CONFIG.FloorHeight, CONFIG.WallThickness

	makePart({
		Name = "Wall_Main",
		Size = Vector3.new(W, H, T),
		CFrame = CFrame.new(0, H / 2, 0),
		Color = CONFIG.Colors.DefaultWall,
		Material = CONFIG.Materials.Wall,
		Tag = "WallBody",
		Parent = m,
	})
	-- Subtle exterior base plinth & top cornice band (strictly within W=16, H=12)
	makePart({
		Name = "Wall_BaseTrim",
		Size = Vector3.new(W, 1, 0.15),
		CFrame = CFrame.new(0, 0.5, T / 2 + 0.075),
		Color = CONFIG.Colors.DefaultTrim,
		Material = CONFIG.Materials.Concrete,
		Tag = "WallTrim",
		Parent = m,
	})
	makePart({
		Name = "Wall_TopTrim",
		Size = Vector3.new(W, 0.6, 0.15),
		CFrame = CFrame.new(0, H - 0.3, T / 2 + 0.075),
		Color = CONFIG.Colors.DefaultTrim,
		Material = CONFIG.Materials.Concrete,
		Tag = "WallTrim",
		Parent = m,
	})

	return m
end

-- 2) WINDOW MODULE (16 x 12 x 1, Framed Opening 8 x 5 at Y = 4..9)
local function buildWindowModule(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_BldgMod_Window_01", parent)
	local W, H, T = CONFIG.ModuleWidth, CONFIG.FloorHeight, CONFIG.WallThickness
	local winW, winH, sillY = CONFIG.WindowWidth, CONFIG.WindowHeight, CONFIG.WindowSillY
	local topH = H - (sillY + winH) -- 12 - 9 = 3
	local pierW = (W - winW) / 2 -- (16 - 8)/2 = 4

	-- 4-piece masonry surround (ZERO overlap!)
	makePart({
		Name = "Wall_Sill",
		Size = Vector3.new(W, sillY, T),
		CFrame = CFrame.new(0, sillY / 2, 0),
		Color = CONFIG.Colors.DefaultWall,
		Material = CONFIG.Materials.Wall,
		Tag = "WallBody",
		Parent = m,
	})
	makePart({
		Name = "Wall_Lintel",
		Size = Vector3.new(W, topH, T),
		CFrame = CFrame.new(0, sillY + winH + topH / 2, 0),
		Color = CONFIG.Colors.DefaultWall,
		Material = CONFIG.Materials.Wall,
		Tag = "WallBody",
		Parent = m,
	})
	for _, side in ipairs({ -1, 1 }) do
		makePart({
			Name = if side == -1 then "Wall_PierL" else "Wall_PierR",
			Size = Vector3.new(pierW, winH, T),
			CFrame = CFrame.new(side * (winW / 2 + pierW / 2), sillY + winH / 2, 0),
			Color = CONFIG.Colors.DefaultWall,
			Material = CONFIG.Materials.Wall,
			Tag = "WallBody",
			Parent = m,
		})
	end

	-- Recessed Window Glass & Exterior Sill Ledge + Center Mullion
	makePart({
		Name = "Window_Glass",
		Size = Vector3.new(winW - 0.6, winH - 0.6, 0.2),
		CFrame = CFrame.new(0, sillY + winH / 2, 0),
		Color = CONFIG.Colors.WindowGlass,
		Material = CONFIG.Materials.Glass,
		Transparency = 0.4,
		Parent = m,
	})
	makePart({
		Name = "Window_MullionCenter",
		Size = Vector3.new(0.3, winH - 0.4, 0.35),
		CFrame = CFrame.new(0, sillY + winH / 2, 0.05),
		Color = CONFIG.Colors.WindowFrame,
		Material = CONFIG.Materials.Metal,
		Parent = m,
	})
	makePart({
		Name = "Window_SillLedge",
		Size = Vector3.new(winW + 0.8, 0.35, 0.35),
		CFrame = CFrame.new(0, sillY + 0.175, T / 2 + 0.175),
		Color = CONFIG.Colors.DefaultTrim,
		Material = CONFIG.Materials.Concrete,
		Tag = "WallTrim",
		Parent = m,
	})
	makePart({
		Name = "Window_TopHeader",
		Size = Vector3.new(winW + 0.8, 0.35, 0.3),
		CFrame = CFrame.new(0, sillY + winH - 0.175, T / 2 + 0.15),
		Color = CONFIG.Colors.WindowFrame,
		Material = CONFIG.Materials.Metal,
		Parent = m,
	})

	return m
end

-- 3) DOOR MODULE (16 x 12 x 1, EXACT 5 x 8 Doorway at Y = 1..9 matching Floor TopY = +1)
local function buildDoorModule(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_BldgMod_Door_01", parent)
	local W, H, T = CONFIG.ModuleWidth, CONFIG.FloorHeight, CONFIG.WallThickness
	local dW, dH = CONFIG.DoorWidth, CONFIG.DoorHeight -- 5 x 8
	local threshH = CONFIG.FloorThickness -- 1 (flush with interior floor top!)
	local topH = H - (threshH + dH) -- 12 - 9 = 3
	local pierW = (W - dW) / 2 -- (16 - 5)/2 = 5.5

	-- Threshold step (Y = 0..1)
	makePart({
		Name = "Wall_Threshold",
		Size = Vector3.new(W, threshH, T),
		CFrame = CFrame.new(0, threshH / 2, 0),
		Color = CONFIG.Colors.DefaultTrim,
		Material = CONFIG.Materials.Concrete,
		Tag = "WallTrim",
		Parent = m,
	})
	-- Top header above door (Y = 9..12)
	makePart({
		Name = "Wall_Header",
		Size = Vector3.new(W, topH, T),
		CFrame = CFrame.new(0, threshH + dH + topH / 2, 0),
		Color = CONFIG.Colors.DefaultWall,
		Material = CONFIG.Materials.Wall,
		Tag = "WallBody",
		Parent = m,
	})
	-- Left & Right piers framing exact 5-stud opening (X in [-2.5, +2.5], Y in [1, 9])
	for _, side in ipairs({ -1, 1 }) do
		makePart({
			Name = if side == -1 then "Wall_PierL" else "Wall_PierR",
			Size = Vector3.new(pierW, dH, T),
			CFrame = CFrame.new(side * (dW / 2 + pierW / 2), threshH + dH / 2, 0),
			Color = CONFIG.Colors.DefaultWall,
			Material = CONFIG.Materials.Wall,
			Tag = "WallBody",
			Parent = m,
		})
	end

	-- Door Frame Trim (Jambs + Header, 0.25 thick inside outer face) + Recessed 5x8 Door Panel (CanCollide=false for easy walk-through testing)
	local frameThick = 0.25
	for _, side in ipairs({ -1, 1 }) do
		makePart({
			Name = if side == -1 then "Door_JambL" else "Door_JambR",
			Size = Vector3.new(frameThick, dH, T + 0.1),
			CFrame = CFrame.new(side * (dW / 2 - frameThick / 2), threshH + dH / 2, 0),
			Color = CONFIG.Colors.DoorFrame,
			Material = CONFIG.Materials.Metal,
			Parent = m,
		})
	end
	makePart({
		Name = "Door_FrameTop",
		Size = Vector3.new(dW - frameThick * 2, frameThick, T + 0.1),
		CFrame = CFrame.new(0, threshH + dH - frameThick / 2, 0),
		Color = CONFIG.Colors.DoorFrame,
		Material = CONFIG.Materials.Metal,
		Parent = m,
	})
	-- Door Leaf (walk-through friendly during blockout testing: CanCollide = false)
	makePart({
		Name = "Door_Leaf_5x8",
		Size = Vector3.new(dW - frameThick * 2, dH - frameThick, 0.25),
		CFrame = CFrame.new(0, threshH + (dH - frameThick) / 2, -0.1),
		Color = CONFIG.Colors.DoorLeaf,
		Material = CONFIG.Materials.Wood,
		CanCollide = false,
		Parent = m,
	})
	-- Exterior canopy / lintel trim above door
	makePart({
		Name = "Door_CanopyTrim",
		Size = Vector3.new(dW + 2, 0.4, 0.8),
		CFrame = CFrame.new(0, threshH + dH + 0.2, T / 2 + 0.4),
		Color = CONFIG.Colors.DefaultTrim,
		Material = CONFIG.Materials.Concrete,
		Tag = "WallTrim",
		Parent = m,
	})

	return m
end

-- 4) FLOOR MODULE (16 x 1 x 16)
local function buildFloorModule(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_BldgMod_Floor_01", parent)
	local W, F = CONFIG.ModuleWidth, CONFIG.FloorThickness

	makePart({
		Name = "Floor_Slab",
		Size = Vector3.new(W, F, W),
		CFrame = CFrame.new(0, F / 2, 0),
		Color = CONFIG.Colors.FloorConcrete,
		Material = CONFIG.Materials.Concrete,
		Parent = m,
	})

	return m
end

-- 5) ROOF MODULE (16 x 1 x 16 + waterproof membrane inset)
local function buildRoofModule(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_BldgMod_Roof_01", parent)
	local W, R = CONFIG.ModuleWidth, CONFIG.RoofThickness

	makePart({
		Name = "Roof_Slab",
		Size = Vector3.new(W, R, W),
		CFrame = CFrame.new(0, R / 2, 0),
		Color = CONFIG.Colors.RoofConcrete,
		Material = CONFIG.Materials.Concrete,
		Parent = m,
	})
	makePart({
		Name = "Roof_Membrane",
		Size = Vector3.new(W - 2, 0.15, W - 2),
		CFrame = CFrame.new(0, R + 0.075, 0),
		Color = CONFIG.Colors.RoofMembrane,
		Material = CONFIG.Materials.Concrete,
		Parent = m,
	})

	return m
end

-- ============================================================================
-- GENERATE WORKSPACE.BCF_MODULAR_BUILDING_PACK (Clean Replace on Re-run)
-- ============================================================================
local recordingId: string? = nil
local okRec, recRes = pcall(function()
	return ChangeHistoryService:TryBeginRecording("Generate_BCF_Modular_Building_Pack")
end)
if okRec then
	recordingId = recRes
end

local existingRoot = workspace:FindFirstChild(CONFIG.RootName)
if existingRoot then
	existingRoot:Destroy()
end

local root = makeFolder(CONFIG.RootName, workspace)
local fStaging = makeFolder("00_Staging_Pad", root)
local fModules = makeFolder("01_Modules", root)
local fSamples = makeFolder("02_Sample_Buildings", root)

-- 00_Staging_Pad: Clean concrete platforms at TopY = +0.5 (strictly X in [-960, -640], West outside city!)
do
	local padModel = Instance.new("Model")
	padModel.Name = CONFIG.Prefix .. "_BldgPack_StagingPad_01"
	padModel.Parent = fStaging

	-- Pad for 01_Modules (X in [-704, -640], Z in [-112, +112])
	makePart({
		Name = "StagingPad_Modules",
		Size = Vector3.new(64, 1, 224),
		CFrame = CFrame.new(CONFIG.ModuleShowcaseX, CONFIG.BaseY - 0.5, 0),
		Color = CONFIG.Colors.StagingPad,
		Material = CONFIG.Materials.Concrete,
		Parent = padModel,
	})
	-- Pad for 02_Sample_Buildings (X in [-960, -736], Z in [-232, +232])
	makePart({
		Name = "StagingPad_Samples",
		Size = Vector3.new(224, 1, 464),
		CFrame = CFrame.new(CONFIG.SampleBuildingsX, CONFIG.BaseY - 0.5, 0),
		Color = CONFIG.Colors.StagingPad,
		Material = CONFIG.Materials.Concrete,
		Parent = padModel,
	})
end

-- Build 5 Master Module Prefabs (facing East +X toward the city for easy visual inspection)
local modWall   = buildWallModule(fModules)
local modWindow = buildWindowModule(fModules)
local modDoor   = buildDoorModule(fModules)
local modFloor  = buildFloorModule(fModules)
local modRoof   = buildRoofModule(fModules)

local modShowcase = {
	{ model = modWall,   z = -80, rot = 90, label = "WALL (16x12)\nBCF_BldgMod_Wall_01",     yLbl = 16 },
	{ model = modWindow, z = -40, rot = 90, label = "WINDOW (16x12)\nBCF_BldgMod_Window_01", yLbl = 16 },
	{ model = modDoor,   z = 0,   rot = 90, label = "DOOR (16x12 | 5x8)\nBCF_BldgMod_Door_01", yLbl = 16 },
	{ model = modFloor,  z = 40,  rot = 0,  label = "FLOOR (16x1x16)\nBCF_BldgMod_Floor_01", yLbl = 8 },
	{ model = modRoof,   z = 80,  rot = 0,  label = "ROOF (16x1x16)\nBCF_BldgMod_Roof_01",   yLbl = 8 },
}

for _, item in ipairs(modShowcase) do
	item.model:PivotTo(CFrame.new(CONFIG.ModuleShowcaseX, CONFIG.BaseY, item.z) * CFrame.Angles(0, math.rad(item.rot), 0))
	addLabel(item.model.PrimaryPart :: BasePart, item.label, item.yLbl, 24, 6.5)
end

-- ============================================================================
-- MODULAR BUILDING ASSEMBLER (Clones ONLY the 5 Master Modules + Clean Corner Trim & Parapet)
-- ============================================================================
type FacadeSelector = (face: "N" | "S" | "E" | "W", floorIdx: number, bayIdx: number, bayCount: number) -> "Wall" | "Window" | "Door"
type FloorStyleFn = (floorIdx: number) -> (Color3, Enum.Material, Color3)

local function assembleBuilding(spec: {
	Name: string,
	Label: string,
	CenterX: number,
	CenterZ: number,
	CellsX: number, -- width in 16-stud modules (along X)
	CellsZ: number, -- depth in 16-stud modules (along Z)
	Floors: number,
	RoofMechanical: boolean?,
	SelectModule: FacadeSelector,
	FloorStyle: FloorStyleFn,
}): Model
	local bldg, pivot = createModelWithPivot(spec.Name, fSamples)
	pivot.CFrame = CFrame.new(spec.CenterX, CONFIG.BaseY, spec.CenterZ)

	local W = CONFIG.ModuleWidth -- 16
	local H = CONFIG.FloorHeight -- 12
	local T = CONFIG.WallThickness -- 1
	local totalW = spec.CellsX * W
	local totalD = spec.CellsZ * W
	local halfW = totalW / 2
	local halfD = totalD / 2

	local moduleMap = {
		Wall = modWall,
		Window = modWindow,
		Door = modDoor,
	}

	local function spawnModule(prefab: Model, cf: CFrame, wallColor: Color3?, wallMat: Enum.Material?, trimColor: Color3?)
		local c = prefab:Clone()
		local cp = c.PrimaryPart
		if cp then
			local lbl = cp:FindFirstChild("PackLabel")
			if lbl then
				lbl:Destroy()
			end
		end
		if wallColor and wallMat then
			styleClone(c, wallColor, wallMat, trimColor)
		end
		c.Parent = bldg
		c:PivotTo(cf)
	end

	-- 1) Stack Floors (1..spec.Floors): Floor Slabs + Perimeter Wall/Window/Door Modules + Corner Trim Columns
	for f = 1, spec.Floors do
		local floorY = CONFIG.BaseY + (f - 1) * H
		local wallColor, wallMat, trimColor = spec.FloorStyle(f)

		-- Floor Slabs (CellsX x CellsZ grid of 16x16 Floor modules)
		for ix = 1, spec.CellsX do
			for iz = 1, spec.CellsZ do
				local cx = spec.CenterX - halfW + (ix - 0.5) * W
				local cz = spec.CenterZ - halfD + (iz - 0.5) * W
				spawnModule(modFloor, CFrame.new(cx, floorY, cz))
			end
		end

		-- North (-Z, rot 180) & South (+Z, rot 0) Facades
		for ix = 1, spec.CellsX do
			local cx = spec.CenterX - halfW + (ix - 0.5) * W
			local nKind = spec.SelectModule("N", f, ix, spec.CellsX)
			spawnModule(moduleMap[nKind], CFrame.new(cx, floorY, spec.CenterZ - halfD - T / 2) * CFrame.Angles(0, math.rad(180), 0), wallColor, wallMat, trimColor)

			local sKind = spec.SelectModule("S", f, ix, spec.CellsX)
			spawnModule(moduleMap[sKind], CFrame.new(cx, floorY, spec.CenterZ + halfD + T / 2), wallColor, wallMat, trimColor)
		end

		-- East (+X, rot 90) & West (-X, rot 270) Facades
		for iz = 1, spec.CellsZ do
			local cz = spec.CenterZ - halfD + (iz - 0.5) * W
			local eKind = spec.SelectModule("E", f, iz, spec.CellsZ)
			spawnModule(moduleMap[eKind], CFrame.new(spec.CenterX + halfW + T / 2, floorY, cz) * CFrame.Angles(0, math.rad(90), 0), wallColor, wallMat, trimColor)

			local wKind = spec.SelectModule("W", f, iz, spec.CellsZ)
			spawnModule(moduleMap[wKind], CFrame.new(spec.CenterX - halfW - T / 2, floorY, cz) * CFrame.Angles(0, math.rad(270), 0), wallColor, wallMat, trimColor)
		end

		-- 4 Exterior Corner Trim Columns (1 x 12 x 1, sealing the exact exterior corner with ZERO wall overlap!)
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				makePart({
					Name = string.format("CornerCol_F%d_%s%s", f, if sz == -1 then "N" else "S", if sx == -1 then "W" else "E"),
					Size = Vector3.new(T, H, T),
					CFrame = CFrame.new(spec.CenterX + sx * (halfW + T / 2), floorY + H / 2, spec.CenterZ + sz * (halfD + T / 2)),
					Color = trimColor,
					Material = CONFIG.Materials.Concrete,
					Parent = bldg,
				})
			end
		end
	end

	-- 2) Roof Layer at Y = BaseY + Floors * 12 (CellsX x CellsZ Roof modules + Perimeter Parapet)
	local roofY = CONFIG.BaseY + spec.Floors * H
	local _, _, topTrimColor = spec.FloorStyle(spec.Floors)

	for ix = 1, spec.CellsX do
		for iz = 1, spec.CellsZ do
			local cx = spec.CenterX - halfW + (ix - 0.5) * W
			local cz = spec.CenterZ - halfD + (iz - 0.5) * W
			spawnModule(modRoof, CFrame.new(cx, roofY, cz))
		end
	end

	-- Clean Perimeter Parapet (Zero corner overlap!)
	local pH = CONFIG.ParapetHeight
	for _, sz in ipairs({ -1, 1 }) do
		makePart({
			Name = if sz == -1 then "Parapet_N" else "Parapet_S",
			Size = Vector3.new(totalW + T * 2, pH, T),
			CFrame = CFrame.new(spec.CenterX, roofY + pH / 2, spec.CenterZ + sz * (halfD + T / 2)),
			Color = topTrimColor,
			Material = CONFIG.Materials.Concrete,
			Parent = bldg,
		})
	end
	for _, sx in ipairs({ -1, 1 }) do
		makePart({
			Name = if sx == -1 then "Parapet_W" else "Parapet_E",
			Size = Vector3.new(T, pH, totalD),
			CFrame = CFrame.new(spec.CenterX + sx * (halfW + T / 2), roofY + pH / 2, spec.CenterZ),
			Color = topTrimColor,
			Material = CONFIG.Materials.Concrete,
			Parent = bldg,
		})
	end

	-- Optional Rooftop Mechanical Penthouse for Tall Office Building
	if spec.RoofMechanical then
		makePart({
			Name = "Roof_Mechanical",
			Size = Vector3.new(math.min(18, totalW * 0.45), 6, math.min(14, totalD * 0.45)),
			CFrame = CFrame.new(spec.CenterX, roofY + CONFIG.RoofThickness + 3, spec.CenterZ),
			Color = CONFIG.Colors.RoofConcrete,
			Material = CONFIG.Materials.Concrete,
			Parent = bldg,
		})
	end

	addLabel(pivot, spec.Label, spec.Floors * H + 12, 34, 9)
	return bldg
end

-- ============================================================================
-- 02_SAMPLE_BUILDINGS: 4 Assembled Bangkok Sample Buildings (Front Facing East +X)
-- ============================================================================

-- 1) ตึกแถว (Bangkok Shophouse): 2x2 modules (32x32), 3 floors (36 studs tall)
local sampleShophouse = assembleBuilding({
	Name = CONFIG.Prefix .. "_BldgSample_Shophouse_01",
	Label = "SHOPHOUSE / ตึกแถว\n2x2 Modules (32x32) | 3F (36s)",
	CenterX = CONFIG.SampleBuildingsX,
	CenterZ = -180,
	CellsX = 2,
	CellsZ = 2,
	Floors = 3,
	SelectModule = function(face, floor, bay, _)
		if face == "E" then
			return if floor == 1 then "Door" else "Window"
		elseif face == "W" then
			return if floor == 1 then "Wall" else "Window"
		else
			return if (floor >= 2 and bay == 2) then "Window" else "Wall"
		end
	end,
	FloorStyle = function(floor)
		if floor == 1 then
			return CONFIG.Colors.ShophouseAccent, CONFIG.Materials.Wall, CONFIG.Colors.DefaultTrim
		end
		return CONFIG.Colors.ShophouseWall, CONFIG.Materials.Wall, CONFIG.Colors.HouseLower
	end,
})

-- 2) บ้านชุมชน (Bangkok Community House): 2x1 modules (32x16), 2 floors (24 studs tall)
local sampleHouse = assembleBuilding({
	Name = CONFIG.Prefix .. "_BldgSample_CommunityHouse_01",
	Label = "COMMUNITY HOUSE / บ้านชุมชน\n2x1 Modules (32x16) | 2F (24s)",
	CenterX = CONFIG.SampleBuildingsX,
	CenterZ = -92,
	CellsX = 1,
	CellsZ = 2,
	Floors = 2,
	SelectModule = function(face, floor, bay, _)
		if face == "E" then
			if floor == 1 then
				return if bay == 1 then "Door" else "Window"
			end
			return "Window"
		elseif face == "N" or face == "S" then
			return "Window"
		else
			return if floor == 2 then "Window" else "Wall"
		end
	end,
	FloorStyle = function(floor)
		if floor == 1 then
			return CONFIG.Colors.HouseLower, CONFIG.Materials.Wall, CONFIG.Colors.DefaultTrim
		end
		return CONFIG.Colors.HouseUpperWood, CONFIG.Materials.Wood, CONFIG.Colors.DoorLeaf
	end,
})

-- 3) อาคารสำนักงาน (Bangkok Office Building): 2x3 modules (32x48), 6 floors (72 studs tall)
local sampleOffice = assembleBuilding({
	Name = CONFIG.Prefix .. "_BldgSample_Office_01",
	Label = "OFFICE BUILDING / อาคารสำนักงาน\n2x3 Modules (32x48) | 6F (72s)",
	CenterX = CONFIG.SampleBuildingsX,
	CenterZ = 16,
	CellsX = 2,
	CellsZ = 3,
	Floors = 6,
	RoofMechanical = true,
	SelectModule = function(face, floor, bay, _)
		if face == "E" then
			if floor == 1 then
				return if bay == 2 then "Door" else "Window"
			end
			return "Window"
		elseif face == "W" then
			return if floor == 1 then "Wall" else "Window"
		else
			return if floor == 1 then "Wall" else "Window"
		end
	end,
	FloorStyle = function(floor)
		if floor == 1 then
			return CONFIG.Colors.OfficePodium, CONFIG.Materials.Concrete, CONFIG.Colors.WindowFrame
		end
		return CONFIG.Colors.OfficeWall, CONFIG.Materials.Wall, CONFIG.Colors.OfficePodium
	end,
})

-- 4) โรงงาน (Bangkok Industrial Factory): 3x4 modules (48x64), 2 floors (24 studs tall)
local sampleFactory = assembleBuilding({
	Name = CONFIG.Prefix .. "_BldgSample_Factory_01",
	Label = "FACTORY / โรงงานอุตสาหกรรม\n3x4 Modules (48x64) | 2F (24s)",
	CenterX = CONFIG.SampleBuildingsX,
	CenterZ = 148,
	CellsX = 3,
	CellsZ = 4,
	Floors = 2,
	SelectModule = function(face, floor, bay, _)
		if face == "E" then
			if floor == 1 then
				return if (bay == 2 or bay == 3) then "Door" else "Wall"
			end
			return "Window"
		elseif face == "N" or face == "S" then
			return if floor == 2 then "Window" else "Wall"
		else
			return "Wall"
		end
	end,
	FloorStyle = function(floor)
		if floor == 1 then
			return CONFIG.Colors.FactoryWall, CONFIG.Materials.Metal, CONFIG.Colors.FactoryAccent
		end
		return CONFIG.Colors.FactoryWall, CONFIG.Materials.Metal, CONFIG.Colors.RoofConcrete
	end,
})

-- ============================================================================
-- FINISH RECORDING & PART COUNT REPORT
-- ============================================================================
if recordingId then
	pcall(function()
		ChangeHistoryService:FinishRecording(recordingId, Enum.FinishRecordingOperation.Commit)
	end)
end

local function countParts(inst: Instance): number
	local n = 0
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

local pWall   = countParts(modWall)
local pWindow = countParts(modWindow)
local pDoor   = countParts(modDoor)
local pFloor  = countParts(modFloor)
local pRoof   = countParts(modRoof)
local pModTot = countParts(fModules)

local pShop   = countParts(sampleShophouse)
local pHouse  = countParts(sampleHouse)
local pOffice = countParts(sampleOffice)
local pFact   = countParts(sampleFactory)
local pSampTot = countParts(fSamples)
local pStagTot = countParts(fStaging)
local pGrand   = countParts(root)

print("============================================================")
print("[BCF] Modular Building Pack Generated")
print("============================================================")
print(string.format("Root : Workspace.%s", CONFIG.RootName))
print("01_Modules (Master Prefabs, X = -672):")
print(string.format("  - %-34s : %d parts (16x12x1)", modWall.Name, pWall))
print(string.format("  - %-34s : %d parts (16x12x1)", modWindow.Name, pWindow))
print(string.format("  - %-34s : %d parts (16x12x1, Door 5x8)", modDoor.Name, pDoor))
print(string.format("  - %-34s : %d parts (16x1x16)", modFloor.Name, pFloor))
print(string.format("  - %-34s : %d parts (16x1x16)", modRoof.Name, pRoof))
print(string.format("  Subtotal 01_Modules                : %d parts", pModTot))
print("02_Sample_Buildings (Assembled Samples, X = -848):")
print(string.format("  - %-34s : %d parts (32x32, 3F)", sampleShophouse.Name, pShop))
print(string.format("  - %-34s : %d parts (16x32, 2F)", sampleHouse.Name, pHouse))
print(string.format("  - %-34s : %d parts (32x48, 6F)", sampleOffice.Name, pOffice))
print(string.format("  - %-34s : %d parts (48x64, 2F)", sampleFactory.Name, pFact))
print(string.format("  Subtotal 02_Sample_Buildings       : %d parts", pSampTot))
print(string.format("00_Staging_Pad                       : %d parts", pStagTot))
print(string.format("Grand Total Parts                    : %d parts", pGrand))
print("============================================================")
