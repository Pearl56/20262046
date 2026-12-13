--!strict
--[[
================================================================================
  BANGKOK CITY FOUNDATION (BCF) - Modular City Blockout Generator
  Target: Roblox Studio Command Bar (Local Test Place ONLY)
  Root Container: Workspace.BANGKOK_CITY_BASE

  [WARNING / คำเตือนสำคัญ]
  - การรันสคริปต์นี้ซ้ำจะลบและสร้างโฟลเดอร์ "Workspace.BANGKOK_CITY_BASE" ขึ้นมาใหม่ทั้งหมด
  - งานหรือการปรับแต่งใด ๆ ที่คุณแก้ด้วยมือภายใน "Workspace.BANGKOK_CITY_BASE" จะหายถาวร
    (กรุณาย้ายงานที่แก้เองออกไปเก็บนอกโฟลเดอร์นี้ หรือสำรองไฟล์ Place ก่อนรันซ้ำเสมอ)
  - ห้ามรันใน Place โปรเจกต์จริง ให้ใช้ใน Place ทดสอบ (PlaceId == 0) เท่านั้น
================================================================================
]]

local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- ============================================================================
-- CONFIGURATION TABLE (All dimensions in studs, aligned to 4-stud grid)
-- ============================================================================
local CONFIG = {
	-- Naming & Root
	RootName = "BANGKOK_CITY_BASE",
	Prefix = "BCF",
	MaxPartBudget = 1500,

	-- Safety / Test Place Helpers
	-- อนุญาตให้เลื่อน Baseplate ลงอัตโนมัติเฉพาะเมื่ออยู่ใน Local Test Place (game.PlaceId == 0)
	LowerTestBaseplateIfBlocking = true,
	TestBaseplateClearanceBelowCanalBed = 4, -- ผิวบน Baseplate จะอยู่ต่ำกว่าใต้ท้องคลองอย่างน้อย 4 studs

	-- Map Scale & Coordinate System
	MapSize = 1024, -- 1024 x 1024 studs, Origin (0, 0, 0) at center
	HalfMap = 512,  -- X in [-512, 512], Z in [-512, 512]
	GridSize = 4,

	-- Vertical Levels (Zero Z-Fighting Stack)
	RoadSurfaceY = 0,         -- ผิวถนน Y = 0
	RoadThickness = 0.5,      -- ถนนกินช่วง Y = -0.5 ถึง 0.0
	GroundTopY = -0.5,        -- พื้นดินรองรับใต้ถนน Y = -0.5 ถึง -4.5 (ไม่ซ้อนผิวถนน)
	GroundThickness = 4,
	CurbHeight = 0.5,         -- ขอบถนนสูง 0.5 -> ผิวทางเท้าอยู่ที่ Y = +0.5
	SidewalkWidth = 8,        -- ทางเท้ากว้าง 8

	-- Road Widths
	MainRoadWidth = 64,       -- 4 เลน (28+28) + เกาะกลาง (8) = 64
	MainMedianWidth = 8,
	SecondaryRoadWidth = 28,  -- 2 เลน (14+14)
	SoiWidth = 16,            -- ซอย (8+8)

	-- Elevated Expressway (East-West)
	ExpresswayZ = -256,
	ExpresswayTopY = 40,      -- ผิวทางยกระดับ Y = 40
	ExpresswayWidth = 40,     -- กว้างรวม 40 (2x16 ผิวจราจร + เกาะกลาง 4 + แบริเออร์ข้างละ 2)
	ExpresswayDeckThickness = 4,
	ExpresswayBarrierHeight = 3.5,
	ExpresswayBarrierWidth = 2,
	ExpresswayMedianWidth = 4,
	ExpresswayPierColumnSize = 4,
	ExpresswayPierX = { -464, -392, -312, -228, -152, -64, 64, 152, 224, 296, 368, 448 },

	-- Canal System (North-South at X = -192)
	CanalX = -192,
	CanalWidth = 32,          -- X in [-208, -176]
	CanalDepth = 8,           -- ผิวบน Y = 0 ถึงก้นคลอง Y = -8
	CanalBedThickness = 2,    -- พื้นคอนกรีตก้นคลอง Y = -8 ถึง -10
	CanalWallThickness = 2,
	CanalWaterSurfaceY = -2,  -- ระดับน้ำต่ำกว่าผิวถนน 2 studs (Y = -2 ถึง -8)
	CanalWalkwayWidth = 8,    -- ทางเดินริมน้ำกว้างข้างละ 8

	-- Coastal / Mangrove Edge (South Border)
	CoastalStartZ = 384,      -- Z in [384, 512] เป็นพื้นที่ชายฝั่งและป่าชายเลน
	CoastalWaterSurfaceY = -2,

	-- Secondary & Soi Road Centerlines
	SecondaryEW = { -256, 208, 368 }, -- 3 เส้น แนวตะวันออก-ตะวันตก (ตัดข้ามคลองทุกเส้น)
	SecondaryNS = { -352, 256 },      -- 2 เส้น แนวเหนือ-ใต้ (สิ้นสุดที่ถนนชายฝั่ง Z = 368)
	SoiEW = { -384, -128, 112 },      -- 3 เส้น แนวตะวันออก-ตะวันตก (ตัดข้ามคลองทุกเส้น)
	SoiNS = { -104, 400 },            -- 2 เส้น แนวเหนือ-ใต้

	-- Building Standards
	FloorHeight = 12,         -- อาคารสูงชั้นละ 12 studs
	DoorWidth = 5,            -- ประตูกว้าง 5 studs
	DoorHeight = 8,           -- ประตูสูง 8 studs
	BuildingSetback = 4,      -- ระยะร่นจากขอบทางเท้าเข้าสู่แปลงอาคาร

	-- Standard Roblox Colors & Materials
	Colors = {
		Ground = Color3.fromRGB(110, 118, 102),
		RoadAsphalt = Color3.fromRGB(54, 57, 63),
		RoadMarking = Color3.fromRGB(235, 225, 195),
		RoadYellowLine = Color3.fromRGB(224, 178, 54),
		Sidewalk = Color3.fromRGB(186, 184, 176),
		Median = Color3.fromRGB(165, 165, 160),
		MedianGrass = Color3.fromRGB(88, 132, 76),
		ExpresswayDeck = Color3.fromRGB(64, 67, 74),
		ExpresswayConcrete = Color3.fromRGB(172, 170, 164),
		CanalWall = Color3.fromRGB(134, 132, 124),
		CanalBed = Color3.fromRGB(76, 82, 72),
		CanalWater = Color3.fromRGB(48, 104, 102),
		CanalWalkway = Color3.fromRGB(176, 170, 156),
		BridgeDeck = Color3.fromRGB(62, 65, 72),
		BridgeGirder = Color3.fromRGB(145, 143, 138),
		BridgeRail = Color3.fromRGB(196, 196, 190),
		Door = Color3.fromRGB(46, 54, 64),
		CoastalMud = Color3.fromRGB(112, 98, 76),
		CoastalWater = Color3.fromRGB(56, 116, 120),
		MangroveTrunk = Color3.fromRGB(96, 72, 52),
		MangroveLeaves = Color3.fromRGB(62, 112, 58),
		BoardwalkWood = Color3.fromRGB(148, 112, 76),
		LampPole = Color3.fromRGB(92, 96, 104),
		LampHead = Color3.fromRGB(245, 228, 176),
		SignPole = Color3.fromRGB(68, 74, 84),
		SignBoard = Color3.fromRGB(34, 42, 56),
	},

	Materials = {
		Ground = Enum.Material.Slate,
		Road = Enum.Material.Asphalt,
		Sidewalk = Enum.Material.Concrete,
		Concrete = Enum.Material.Concrete,
		Building = Enum.Material.SmoothPlastic,
		Industrial = Enum.Material.Metal,
		Wood = Enum.Material.WoodPlanks,
		Water = Enum.Material.Glass,
		Grass = Enum.Material.Grass,
		Leaves = Enum.Material.LeafyGrass,
		Mud = Enum.Material.Mud,
	},

	-- 6 Zone Definitions (Height in floors, base colors, Thai + EN sign labels)
	Zones = {
		Downtown = {
			Label = "DOWNTOWN\nย่านธุรกิจใจกลางเมือง (NE)",
			PadColor = Color3.fromRGB(168, 176, 186),
			Colors = {
				Color3.fromRGB(108, 136, 168),
				Color3.fromRGB(132, 154, 178),
				Color3.fromRGB(92, 116, 146),
			},
			Floors = { 10, 13, 16, 19 },
			Material = Enum.Material.SmoothPlastic,
			SignPos = Vector3.new(36, 0.5, -140),
		},
		Media = {
			Label = "MEDIA DISTRICT\nย่านสื่อและสตูดิโอ (N)",
			PadColor = Color3.fromRGB(174, 170, 184),
			Colors = {
				Color3.fromRGB(128, 118, 164),
				Color3.fromRGB(94, 140, 152),
				Color3.fromRGB(150, 132, 172),
			},
			Floors = { 5, 7, 9 },
			Material = Enum.Material.SmoothPlastic,
			SignPos = Vector3.new(-36, 0.5, -140),
		},
		Suburban = {
			Label = "SUBURBAN\nย่านพักอาศัยชานเมือง (NW)",
			PadColor = Color3.fromRGB(178, 182, 164),
			Colors = {
				Color3.fromRGB(218, 198, 166),
				Color3.fromRGB(204, 170, 138),
				Color3.fromRGB(196, 186, 156),
			},
			Floors = { 2, 3 },
			Material = Enum.Material.SmoothPlastic,
			SignPos = Vector3.new(-220, 0.5, -140),
		},
		OldComm = {
			Label = "OLD COMMUNITY\nชุมชนเก่าและริมคลอง (SW)",
			PadColor = Color3.fromRGB(182, 174, 158),
			Colors = {
				Color3.fromRGB(194, 144, 102),
				Color3.fromRGB(146, 162, 140),
				Color3.fromRGB(184, 164, 126),
			},
			Floors = { 2, 3, 4 },
			Material = Enum.Material.SmoothPlastic,
			SignPos = Vector3.new(-220, 0.5, 124),
		},
		Industrial = {
			Label = "INDUSTRIAL\nย่านอุตสาหกรรมและโกดัง (SE)",
			PadColor = Color3.fromRGB(162, 162, 158),
			Colors = {
				Color3.fromRGB(142, 148, 154),
				Color3.fromRGB(172, 118, 84),
				Color3.fromRGB(118, 128, 134),
			},
			Floors = { 2, 3 },
			Material = Enum.Material.Metal,
			SignPos = Vector3.new(36, 0.5, 124),
		},
		Coastal = {
			Label = "COASTAL / MANGROVE\nชายฝั่งและป่าชายเลน (S)",
			PadColor = Color3.fromRGB(122, 112, 88),
			Colors = {
				Color3.fromRGB(156, 124, 88),
				Color3.fromRGB(138, 112, 82),
			},
			Floors = { 1 },
			Material = Enum.Material.WoodPlanks,
			SignPos = Vector3.new(76, 0.5, 392),
		},
	},
}

-- ============================================================================
-- HELPERS & COUNTERS
-- ============================================================================
local counters: { [string]: number } = {}
local totalPartsCreated = 0

local function nextName(category: string, kind: string): string
	local key = category .. "_" .. kind
	counters[key] = (counters[key] or 0) + 1
	return string.format("%s_%s_%s_%02d", CONFIG.Prefix, category, kind, counters[key])
end

local function makeFolder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function makeModel(category: string, kind: string, parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = nextName(category, kind)
	m.Parent = parent
	return m
end

local function makePart(props: {
	Name: string?,
	Size: Vector3,
	CFrame: CFrame?,
	Position: Vector3?,
	Color: Color3,
	Material: Enum.Material?,
	Transparency: number?,
	CanCollide: boolean?,
	Parent: Instance,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name or "Part"
	p.Size = props.Size
	if props.CFrame then
		p.CFrame = props.CFrame
	elseif props.Position then
		p.Position = props.Position
	end
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Transparency = props.Transparency or 0
	p.Anchored = true
	p.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
	totalPartsCreated += 1
	return p
end

-- Helper: Subtract sorted/unsorted forbidden [min, max] intervals from [a, b]
type Interval = { min: number, max: number }

local function subtractIntervals(rangeMin: number, rangeMax: number, cuts: { Interval }): { Interval }
	local sorted = table.clone(cuts)
	table.sort(sorted, function(a, b)
		return a.min < b.min
	end)

	local result: { Interval } = {}
	local cursor = rangeMin
	for _, cut in ipairs(sorted) do
		local cMin = math.max(cut.min, rangeMin)
		local cMax = math.min(cut.max, rangeMax)
		if cMax <= rangeMin or cMin >= rangeMax then
			continue
		end
		if cMin > cursor + 0.01 then
			table.insert(result, { min = cursor, max = cMin })
		end
		if cMax > cursor then
			cursor = cMax
		end
	end
	if rangeMax > cursor + 0.01 then
		table.insert(result, { min = cursor, max = rangeMax })
	end
	return result
end

-- Helper: Add a BillboardGui label onto a part
local function addBillboardLabel(adornPart: BasePart, text: string, sizeUDim: UDim2, studOffset: Vector3, maxDist: number)
	local bb = Instance.new("BillboardGui")
	bb.Name = "ZoneLabel"
	bb.Size = sizeUDim
	bb.StudsOffset = studOffset
	bb.MaxDistance = maxDist
	bb.AlwaysOnTop = false
	bb.Parent = adornPart

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(22, 28, 38)
	bg.BackgroundTransparency = 0.15
	bg.BorderSizePixel = 0
	bg.Parent = bb

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = bg

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(230, 190, 90)
	stroke.Thickness = 2
	stroke.Parent = bg

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -12, 1, -8)
	lbl.Position = UDim2.fromOffset(6, 4)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = Color3.fromRGB(245, 245, 245)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Parent = bg
end

-- ============================================================================
-- PRE-FLIGHT SAFETY CHECKS (Baseplate & SpawnLocation)
-- ============================================================================
local recordingId: string? = nil
local okRec, recRes = pcall(function()
	return ChangeHistoryService:TryBeginRecording("Generate_BANGKOK_CITY_BASE")
end)
if okRec then
	recordingId = recRes
end

local canalBedBottomY = -CONFIG.CanalDepth - CONFIG.CanalBedThickness -- -10
local baseplateReport = "Not found"
local spawnReport = "Not found"

local existingBaseplate = workspace:FindFirstChild("Baseplate")
if existingBaseplate and existingBaseplate:IsA("BasePart") then
	local topY = existingBaseplate.Position.Y + (existingBaseplate.Size.Y / 2)
	if topY > canalBedBottomY then
		if CONFIG.LowerTestBaseplateIfBlocking and game.PlaceId == 0 then
			local targetTopY = canalBedBottomY - CONFIG.TestBaseplateClearanceBelowCanalBed
			local newCenterY = targetTopY - (existingBaseplate.Size.Y / 2)
			existingBaseplate.Position = Vector3.new(existingBaseplate.Position.X, newCenterY, existingBaseplate.Position.Z)
			baseplateReport = string.format(
				"Lowered in local test place (TopY %.1f -> %.1f, safely below canal bed bottom %.1f)",
				topY, targetTopY, canalBedBottomY
			)
		else
			baseplateReport = string.format(
				"[WARNING] Baseplate TopY=%.1f overlaps road/canal (not moved: PlaceId=%d or option disabled)",
				topY, game.PlaceId
			)
		end
	else
		baseplateReport = string.format("OK (TopY=%.1f is already below canal bed bottom %.1f)", topY, canalBedBottomY)
	end
end

local existingSpawn = workspace:FindFirstChild("SpawnLocation")
if existingSpawn and existingSpawn:IsA("BasePart") then
	local sp = existingSpawn.Position
	local halfMain = CONFIG.MainRoadWidth / 2
	if math.abs(sp.X) <= halfMain and math.abs(sp.Z) <= halfMain then
		spawnReport = string.format(
			"[NOTICE] SpawnLocation at (%.1f, %.1f, %.1f) is inside the Origin Main Intersection! Left untouched as requested.",
			sp.X, sp.Y, sp.Z
		)
	else
		spawnReport = string.format("OK at (%.1f, %.1f, %.1f)", sp.X, sp.Y, sp.Z)
	end
end

-- ============================================================================
-- ROOT & 8 STANDARD FOLDERS (Clean Replace on Re-run)
-- ============================================================================
local oldRoot = workspace:FindFirstChild(CONFIG.RootName)
if oldRoot then
	oldRoot:Destroy()
end

local root = makeFolder(CONFIG.RootName, workspace)
local fLayout     = makeFolder("01_City_Layout", root)
local fRoads      = makeFolder("02_Road_System", root)
local fBuildings  = makeFolder("03_Building_Assets", root)
local fStreet     = makeFolder("04_Street_Assets", root)
local fCanal      = makeFolder("05_Canal_System", root)
local fEnv        = makeFolder("06_Environment", root)
local fMaterials  = makeFolder("07_Materials", root)
local fReference  = makeFolder("08_Reference", root)

-- Useful derived bounds
local halfMap = CONFIG.HalfMap
local canalMinX = CONFIG.CanalX - CONFIG.CanalWidth / 2 -- -208
local canalMaxX = CONFIG.CanalX + CONFIG.CanalWidth / 2 -- -176
local canalWalkMinX = canalMinX - CONFIG.CanalWalkwayWidth -- -216
local canalWalkMaxX = canalMaxX + CONFIG.CanalWalkwayWidth -- -168
local coastalStartZ = CONFIG.CoastalStartZ -- 384

-- ============================================================================
-- 01_CITY_LAYOUT: Split Ground Slabs (Leaving Canal Gap + Coastal Opening)
-- ============================================================================
do
	local groundModel = makeModel("Layout", "Ground", fLayout)
	local urbanLengthZ = coastalStartZ - (-halfMap) -- 896 (Z in [-512, 384])
	local urbanCenterZ = (-halfMap + coastalStartZ) / 2 -- -64
	local groundCenterY = CONFIG.GroundTopY - (CONFIG.GroundThickness / 2)

	-- West Ground Slab: X in [-512, -208] (stops cleanly at Canal West Edge)
	local westWidth = canalMinX - (-halfMap) -- 304
	makePart({
		Name = "Ground_West",
		Size = Vector3.new(westWidth, CONFIG.GroundThickness, urbanLengthZ),
		Position = Vector3.new((-halfMap + canalMinX) / 2, groundCenterY, urbanCenterZ),
		Color = CONFIG.Colors.Ground,
		Material = CONFIG.Materials.Ground,
		Parent = groundModel,
	})

	-- East Ground Slab: X in [-176, +512] (starts cleanly at Canal East Edge)
	local eastWidth = halfMap - canalMaxX -- 688
	makePart({
		Name = "Ground_East",
		Size = Vector3.new(eastWidth, CONFIG.GroundThickness, urbanLengthZ),
		Position = Vector3.new((canalMaxX + halfMap) / 2, groundCenterY, urbanCenterZ),
		Color = CONFIG.Colors.Ground,
		Material = CONFIG.Materials.Ground,
		Parent = groundModel,
	})
end

-- ============================================================================
-- 02_ROAD_SYSTEM: Main Roads, Secondary Roads, Sois, Medians, Markings, Expressway
-- ============================================================================
local roadCenterY = CONFIG.RoadSurfaceY - (CONFIG.RoadThickness / 2) -- -0.25 (TopY = 0.0)
local markingY = CONFIG.RoadSurfaceY + 0.025 -- 0.025 (Zero Z-fighting on Y = 0.0)
local sidewalkY = CONFIG.RoadSurfaceY + (CONFIG.CurbHeight / 2) - (CONFIG.RoadThickness / 2) -- spans [-0.5, +0.5], size.Y = 1.0
local sidewalkThickness = CONFIG.RoadThickness + CONFIG.CurbHeight -- 1.0

-- Collect all N-S road roadway intervals (for splitting E-W roads cleanly with zero overlap)
type RoadSpec = { center: number, width: number, minSpan: number, maxSpan: number, kind: string }

local nsRoads: { RoadSpec } = {
	{ center = 0, width = CONFIG.MainRoadWidth, minSpan = -halfMap, maxSpan = halfMap, kind = "Main" },
	{ center = CONFIG.SecondaryNS[1], width = CONFIG.SecondaryRoadWidth, minSpan = -halfMap, maxSpan = CONFIG.SecondaryEW[3] + CONFIG.SecondaryRoadWidth / 2, kind = "Secondary" },
	{ center = CONFIG.SecondaryNS[2], width = CONFIG.SecondaryRoadWidth, minSpan = -halfMap, maxSpan = CONFIG.SecondaryEW[3] + CONFIG.SecondaryRoadWidth / 2, kind = "Secondary" },
	{ center = CONFIG.SoiNS[1], width = CONFIG.SoiWidth, minSpan = -halfMap, maxSpan = CONFIG.SecondaryEW[3] + CONFIG.SecondaryRoadWidth / 2, kind = "Soi" },
	{ center = CONFIG.SoiNS[2], width = CONFIG.SoiWidth, minSpan = CONFIG.SoiEW[1] - CONFIG.SoiWidth / 2, maxSpan = CONFIG.SecondaryEW[3] + CONFIG.SecondaryRoadWidth / 2, kind = "Soi" },
}

local ewRoads: { RoadSpec } = {
	{ center = 0, width = CONFIG.MainRoadWidth, minSpan = -halfMap, maxSpan = halfMap, kind = "Main" },
	{ center = CONFIG.SecondaryEW[1], width = CONFIG.SecondaryRoadWidth, minSpan = -halfMap, maxSpan = halfMap, kind = "Secondary" },
	{ center = CONFIG.SecondaryEW[2], width = CONFIG.SecondaryRoadWidth, minSpan = -halfMap, maxSpan = halfMap, kind = "Secondary" },
	{ center = CONFIG.SecondaryEW[3], width = CONFIG.SecondaryRoadWidth, minSpan = -halfMap, maxSpan = halfMap, kind = "Secondary" },
	{ center = CONFIG.SoiEW[1], width = CONFIG.SoiWidth, minSpan = CONFIG.SecondaryNS[1] - CONFIG.SecondaryRoadWidth / 2, maxSpan = CONFIG.SoiNS[2] + CONFIG.SoiWidth / 2, kind = "Soi" },
	{ center = CONFIG.SoiEW[2], width = CONFIG.SoiWidth, minSpan = CONFIG.SecondaryNS[1] - CONFIG.SecondaryRoadWidth / 2, maxSpan = CONFIG.SoiNS[2] + CONFIG.SoiWidth / 2, kind = "Soi" },
	{ center = CONFIG.SoiEW[3], width = CONFIG.SoiWidth, minSpan = CONFIG.SecondaryNS[1] - CONFIG.SecondaryRoadWidth / 2, maxSpan = CONFIG.SoiNS[2] + CONFIG.SoiWidth / 2, kind = "Soi" },
}

-- 2A. Build N-S Roads (Continuous asphalt; Main N-S splits cleanly over Coastal water at Z > 384 with causeway piers)
for _, r in ipairs(nsRoads) do
	local roadModel = makeModel("Road", r.kind, fRoads)
	local len = r.maxSpan - r.minSpan
	local midZ = (r.minSpan + r.maxSpan) / 2
	makePart({
		Name = "Asphalt_NS",
		Size = Vector3.new(r.width, CONFIG.RoadThickness, len),
		Position = Vector3.new(r.center, roadCenterY, midZ),
		Color = CONFIG.Colors.RoadAsphalt,
		Material = CONFIG.Materials.Road,
		Parent = roadModel,
	})

	-- If this is Main N-S road, add Coastal Causeway concrete deck underside & guardrails for Z in [384, 512]
	if r.kind == "Main" then
		local causewayLen = halfMap - coastalStartZ -- 128
		local causewayMidZ = (coastalStartZ + halfMap) / 2
		makePart({
			Name = "CoastalCauseway_Structure",
			Size = Vector3.new(r.width + 4, 2, causewayLen),
			Position = Vector3.new(0, -1.5, causewayMidZ),
			Color = CONFIG.Colors.BridgeGirder,
			Material = CONFIG.Materials.Concrete,
			Parent = roadModel,
		})
		for _, side in ipairs({ -1, 1 }) do
			makePart({
				Name = "CoastalCauseway_Rail",
				Size = Vector3.new(1.5, 3, causewayLen),
				Position = Vector3.new(side * (r.width / 2 + 1), 1.5, causewayMidZ),
				Color = CONFIG.Colors.BridgeRail,
				Material = CONFIG.Materials.Concrete,
				Parent = roadModel,
			})
		end
	end
end

-- 2B. Build E-W Roads (Split around ALL intersecting N-S roads AND around the Canal so Bridges own the Canal span!)
for _, r in ipairs(ewRoads) do
	local roadModel = makeModel("Road", r.kind, fRoads)
	local cuts: { Interval } = {
		-- Always leave Canal opening for Bridges (05_Canal_System)
		{ min = canalMinX, max = canalMaxX },
	}
	for _, ns in ipairs(nsRoads) do
		-- Only cut if the N-S road actually crosses this E-W road's Z
		if r.center >= ns.minSpan and r.center <= ns.maxSpan then
			table.insert(cuts, { min = ns.center - ns.width / 2, max = ns.center + ns.width / 2 })
		end
	end

	local segments = subtractIntervals(r.minSpan, r.maxSpan, cuts)
	for i, seg in ipairs(segments) do
		local segLen = seg.max - seg.min
		makePart({
			Name = string.format("Asphalt_EW_%02d", i),
			Size = Vector3.new(segLen, CONFIG.RoadThickness, r.width),
			Position = Vector3.new((seg.min + seg.max) / 2, roadCenterY, r.center),
			Color = CONFIG.Colors.RoadAsphalt,
			Material = CONFIG.Materials.Road,
			Parent = roadModel,
		})
	end
end

-- 2C. Main Road Medians (เกาะกลางถนนใหญ่กว้าง 8 studs, เว้นช่วงทางแยกและสะพาน)
do
	local medianModel = makeModel("Road", "Median", fRoads)
	local medianH = CONFIG.CurbHeight
	local medianY = CONFIG.RoadSurfaceY + medianH / 2
	local margin = 8

	-- N-S Main Road Median (X = 0)
	local nsCuts: { Interval } = {}
	for _, ew in ipairs(ewRoads) do
		table.insert(nsCuts, { min = ew.center - ew.width / 2 - margin, max = ew.center + ew.width / 2 + margin })
	end
	for i, seg in ipairs(subtractIntervals(-halfMap + 8, coastalStartZ - 12, nsCuts)) do
		local segLen = seg.max - seg.min
		if segLen >= 16 then
			makePart({
				Name = string.format("Median_NS_%02d", i),
				Size = Vector3.new(CONFIG.MainMedianWidth, medianH, segLen),
				Position = Vector3.new(0, medianY, (seg.min + seg.max) / 2),
				Color = CONFIG.Colors.Median,
				Material = CONFIG.Materials.Concrete,
				Parent = medianModel,
			})
			makePart({
				Name = string.format("MedianGrass_NS_%02d", i),
				Size = Vector3.new(CONFIG.MainMedianWidth - 2, 0.2, segLen - 4),
				Position = Vector3.new(0, medianY + medianH / 2 + 0.1, (seg.min + seg.max) / 2),
				Color = CONFIG.Colors.MedianGrass,
				Material = CONFIG.Materials.Grass,
				Parent = medianModel,
			})
		end
	end

	-- E-W Main Road Median (Z = 0)
	local ewCuts: { Interval } = {
		{ min = canalMinX - 4, max = canalMaxX + 4 }, -- Bridge owns canal median
	}
	for _, ns in ipairs(nsRoads) do
		table.insert(ewCuts, { min = ns.center - ns.width / 2 - margin, max = ns.center + ns.width / 2 + margin })
	end
	for i, seg in ipairs(subtractIntervals(-halfMap + 8, halfMap - 8, ewCuts)) do
		local segLen = seg.max - seg.min
		if segLen >= 16 then
			makePart({
				Name = string.format("Median_EW_%02d", i),
				Size = Vector3.new(segLen, medianH, CONFIG.MainMedianWidth),
				Position = Vector3.new((seg.min + seg.max) / 2, medianY, 0),
				Color = CONFIG.Colors.Median,
				Material = CONFIG.Materials.Concrete,
				Parent = medianModel,
			})
			makePart({
				Name = string.format("MedianGrass_EW_%02d", i),
				Size = Vector3.new(segLen - 4, 0.2, CONFIG.MainMedianWidth - 2),
				Position = Vector3.new((seg.min + seg.max) / 2, medianY + medianH / 2 + 0.1, 0),
				Color = CONFIG.Colors.MedianGrass,
				Material = CONFIG.Materials.Grass,
				Parent = medianModel,
			})
		end
	end
end

-- 2D. Clean Lane Centerlines on Main & Secondary Roads (Lightweight, Zero Z-Fighting)
do
	local markModel = makeModel("Road", "Marking", fRoads)

	-- Lane divider lines on Main N-S (at X = -18 and +18, dividing 2 lanes each side)
	local ewAllCuts: { Interval } = {}
	for _, ew in ipairs(ewRoads) do
		table.insert(ewAllCuts, { min = ew.center - ew.width / 2 - 4, max = ew.center + ew.width / 2 + 4 })
	end
	for _, seg in ipairs(subtractIntervals(-halfMap + 8, halfMap - 8, ewAllCuts)) do
		local segLen = seg.max - seg.min
		if segLen >= 24 then
			for _, laneX in ipairs({ -18, 18 }) do
				makePart({
					Name = "LaneLine_NS",
					Size = Vector3.new(0.4, 0.05, segLen),
					Position = Vector3.new(laneX, markingY, (seg.min + seg.max) / 2),
					Color = CONFIG.Colors.RoadMarking,
					Material = Enum.Material.SmoothPlastic,
					CanCollide = false,
					Parent = markModel,
				})
			end
		end
	end

	-- Lane divider lines on Main E-W (at Z = -18 and +18)
	local nsAllCuts: { Interval } = {
		{ min = canalMinX - 2, max = canalMaxX + 2 },
	}
	for _, ns in ipairs(nsRoads) do
		table.insert(nsAllCuts, { min = ns.center - ns.width / 2 - 4, max = ns.center + ns.width / 2 + 4 })
	end
	for _, seg in ipairs(subtractIntervals(-halfMap + 8, halfMap - 8, nsAllCuts)) do
		local segLen = seg.max - seg.min
		if segLen >= 24 then
			for _, laneZ in ipairs({ -18, 18 }) do
				makePart({
					Name = "LaneLine_EW",
					Size = Vector3.new(segLen, 0.05, 0.4),
					Position = Vector3.new((seg.min + seg.max) / 2, markingY, laneZ),
					Color = CONFIG.Colors.RoadMarking,
					Material = Enum.Material.SmoothPlastic,
					CanCollide = false,
					Parent = markModel,
				})
			end
		end
	end

	-- Yellow centerlines on Secondary Roads
	for _, secZ in ipairs(CONFIG.SecondaryEW) do
		for _, seg in ipairs(subtractIntervals(-halfMap + 8, halfMap - 8, nsAllCuts)) do
			local segLen = seg.max - seg.min
			if segLen >= 24 then
				makePart({
					Name = "CenterLine_SecEW",
					Size = Vector3.new(segLen, 0.05, 0.4),
					Position = Vector3.new((seg.min + seg.max) / 2, markingY, secZ),
					Color = CONFIG.Colors.RoadYellowLine,
					Material = Enum.Material.SmoothPlastic,
					CanCollide = false,
					Parent = markModel,
				})
			end
		end
	end
end

-- 2E. Elevated Expressway (East-West at Z = -256, Deck Surface Y = 40)
do
	local expModel = makeModel("Road", "Expressway", fRoads)
	local expZ = CONFIG.ExpresswayZ
	local topY = CONFIG.ExpresswayTopY
	local deckThick = CONFIG.ExpresswayDeckThickness
	local deckW = CONFIG.ExpresswayWidth
	local deckCenterY = topY - deckThick / 2 -- 38.0 (Top = 40.0, Underside = 36.0)

	-- Continuous Elevated Deck
	makePart({
		Name = "Expressway_Deck",
		Size = Vector3.new(CONFIG.MapSize, deckThick, deckW),
		Position = Vector3.new(0, deckCenterY, expZ),
		Color = CONFIG.Colors.ExpresswayDeck,
		Material = CONFIG.Materials.Road,
		Parent = expModel,
	})

	-- North & South Concrete Parapet Barriers
	local bH = CONFIG.ExpresswayBarrierHeight
	local bW = CONFIG.ExpresswayBarrierWidth
	for _, side in ipairs({ -1, 1 }) do
		makePart({
			Name = if side == -1 then "Barrier_North" else "Barrier_South",
			Size = Vector3.new(CONFIG.MapSize, bH, bW),
			Position = Vector3.new(0, topY + bH / 2, expZ + side * (deckW / 2 - bW / 2)),
			Color = CONFIG.Colors.ExpresswayConcrete,
			Material = CONFIG.Materials.Concrete,
			Parent = expModel,
		})
	end

	-- Center Concrete Divider
	makePart({
		Name = "Expressway_Median",
		Size = Vector3.new(CONFIG.MapSize, 2.5, CONFIG.ExpresswayMedianWidth),
		Position = Vector3.new(0, topY + 1.25, expZ),
		Color = CONFIG.Colors.ExpresswayConcrete,
		Material = CONFIG.Materials.Concrete,
		Parent = expModel,
	})

	-- Lane Lines on Expressway (Y = 40.025)
	for _, laneOffset in ipairs({ -10, 10 }) do
		makePart({
			Name = "Expressway_LaneLine",
			Size = Vector3.new(CONFIG.MapSize - 8, 0.05, 0.4),
			Position = Vector3.new(0, topY + 0.025, expZ + laneOffset),
			Color = CONFIG.Colors.RoadMarking,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = expModel,
		})
	end

	-- Portal Frame Piers (Straddling Z = -256 Secondary Road AND clear of ALL N-S roads & Canal!)
	local colSize = CONFIG.ExpresswayPierColumnSize
	local capBeamH = 2.5
	local capBeamTopY = topY - deckThick -- 36.0
	local capBeamCenterY = capBeamTopY - capBeamH / 2 -- 34.75
	local colTopY = capBeamTopY - capBeamH -- 33.5
	local colBottomY = CONFIG.GroundTopY -- -0.5 (anchored solidly into ground)
	local colH = colTopY - colBottomY -- 34.0
	local colCenterY = (colTopY + colBottomY) / 2
	-- Secondary road at Z = -256 spans [-270, -242]; place columns at Z = -256 ± 20 = -276 and -236 (4 studs outside road edge!)
	local colOffsetZ = 20

	for i, px in ipairs(CONFIG.ExpresswayPierX) do
		makePart({
			Name = string.format("PierCap_%02d", i),
			Size = Vector3.new(colSize + 1, capBeamH, colOffsetZ * 2 + colSize),
			Position = Vector3.new(px, capBeamCenterY, expZ),
			Color = CONFIG.Colors.ExpresswayConcrete,
			Material = CONFIG.Materials.Concrete,
			Parent = expModel,
		})
		for _, side in ipairs({ -1, 1 }) do
			makePart({
				Name = string.format("PierCol_%02d_%s", i, if side == -1 then "N" else "S"),
				Size = Vector3.new(colSize, colH, colSize),
				Position = Vector3.new(px, colCenterY, expZ + side * colOffsetZ),
				Color = CONFIG.Colors.ExpresswayConcrete,
				Material = CONFIG.Materials.Concrete,
				Parent = expModel,
			})
		end
	end
end

-- ============================================================================
-- 05_CANAL_SYSTEM: Canal Channel (X = -192), Walls, Walkways & All 7 Bridges
-- ============================================================================
do
	-- 5A. Main Canal Channel (Runs North-South from Z = -512 to Z = +384, opening into Coastal Estuary at +384)
	local canalModel = makeModel("Canal", "Main", fCanal)
	local canalLen = coastalStartZ - (-halfMap) -- 896
	local canalMidZ = (-halfMap + coastalStartZ) / 2 -- -64

	-- Canal Bed (TopY = -8.0, BottomY = -10.0)
	makePart({
		Name = "Canal_Bed",
		Size = Vector3.new(CONFIG.CanalWidth + CONFIG.CanalWallThickness * 2, CONFIG.CanalBedThickness, canalLen),
		Position = Vector3.new(CONFIG.CanalX, -CONFIG.CanalDepth - CONFIG.CanalBedThickness / 2, canalMidZ),
		Color = CONFIG.Colors.CanalBed,
		Material = CONFIG.Materials.Concrete,
		Parent = canalModel,
	})

	-- Canal Water Volume (Y = -8.0 to -2.0)
	local waterH = CONFIG.CanalDepth + CONFIG.CanalWaterSurfaceY -- 6.0
	makePart({
		Name = "Canal_Water",
		Size = Vector3.new(CONFIG.CanalWidth, waterH, canalLen),
		Position = Vector3.new(CONFIG.CanalX, -CONFIG.CanalDepth + waterH / 2, canalMidZ),
		Color = CONFIG.Colors.CanalWater,
		Material = CONFIG.Materials.Water,
		Transparency = 0.35,
		CanCollide = false,
		Parent = canalModel,
	})

	-- West & East Concrete Retaining Walls (Y = -8.0 to -0.5; flush beneath bridges & walkways with zero road protrusion)
	local wallH = CONFIG.CanalDepth - CONFIG.RoadThickness -- 7.5
	local wallY = -CONFIG.CanalDepth + wallH / 2 -- -4.25
	makePart({
		Name = "Canal_Wall_West",
		Size = Vector3.new(CONFIG.CanalWallThickness, wallH, canalLen),
		Position = Vector3.new(canalMinX - CONFIG.CanalWallThickness / 2, wallY, canalMidZ),
		Color = CONFIG.Colors.CanalWall,
		Material = CONFIG.Materials.Concrete,
		Parent = canalModel,
	})
	makePart({
		Name = "Canal_Wall_East",
		Size = Vector3.new(CONFIG.CanalWallThickness, wallH, canalLen),
		Position = Vector3.new(canalMaxX + CONFIG.CanalWallThickness / 2, wallY, canalMidZ),
		Color = CONFIG.Colors.CanalWall,
		Material = CONFIG.Materials.Concrete,
		Parent = canalModel,
	})

	-- 5B. Waterfront Walkways (Width 8 on BOTH banks, split cleanly around all 7 Bridges)
	local walkwayModel = makeModel("Canal", "Walkway", fCanal)
	local bridgeCutsZ: { Interval } = {}
	for _, ew in ipairs(ewRoads) do
		table.insert(bridgeCutsZ, { min = ew.center - ew.width / 2, max = ew.center + ew.width / 2 })
	end
	local walkSegs = subtractIntervals(-halfMap, coastalStartZ, bridgeCutsZ)
	local walkCenterY = CONFIG.RoadSurfaceY + CONFIG.CurbHeight - sidewalkThickness / 2 -- 0.0 (TopY = +0.5, BottomY = -0.5)

	for i, seg in ipairs(walkSegs) do
		local segLen = seg.max - seg.min
		local segMidZ = (seg.min + seg.max) / 2
		-- West Walkway: X in [-216, -208]
		makePart({
			Name = string.format("Walkway_West_%02d", i),
			Size = Vector3.new(CONFIG.CanalWalkwayWidth, sidewalkThickness, segLen),
			Position = Vector3.new(canalMinX - CONFIG.CanalWalkwayWidth / 2, walkCenterY, segMidZ),
			Color = CONFIG.Colors.CanalWalkway,
			Material = CONFIG.Materials.Sidewalk,
			Parent = walkwayModel,
		})
		-- East Walkway: X in [-176, -168]
		makePart({
			Name = string.format("Walkway_East_%02d", i),
			Size = Vector3.new(CONFIG.CanalWalkwayWidth, sidewalkThickness, segLen),
			Position = Vector3.new(canalMaxX + CONFIG.CanalWalkwayWidth / 2, walkCenterY, segMidZ),
			Color = CONFIG.Colors.CanalWalkway,
			Material = CONFIG.Materials.Sidewalk,
			Parent = walkwayModel,
		})
		-- Waterfront Safety Railings along canal edge (in 04_Street_Assets)
		if segLen >= 16 then
			local railModel = makeModel("Street", "CanalRail", fStreet)
			makePart({
				Name = "Rail_West",
				Size = Vector3.new(0.6, 3, segLen - 4),
				Position = Vector3.new(canalMinX - 0.8, 2.0, segMidZ),
				Color = CONFIG.Colors.BridgeRail,
				Material = CONFIG.Materials.Concrete,
				Parent = railModel,
			})
			makePart({
				Name = "Rail_East",
				Size = Vector3.new(0.6, 3, segLen - 4),
				Position = Vector3.new(canalMaxX + 0.8, 2.0, segMidZ),
				Color = CONFIG.Colors.BridgeRail,
				Material = CONFIG.Materials.Concrete,
				Parent = railModel,
			})
		end
	end

	-- 5C. Bridges at EVERY E-W Road Crossing over the Canal (7 Bridges Total)
	for _, ew in ipairs(ewRoads) do
		local bridgeModel = makeModel("Bridge", ew.kind, fCanal)
		local spanX = CONFIG.CanalWidth -- exact 32 studs (X in [-208, -176]), flush with E-W asphalt segments!
		local bridgeSidewalkW = 4

		-- Bridge Roadway Deck (TopY = 0.0, flush with approaching road!)
		makePart({
			Name = "Bridge_Deck",
			Size = Vector3.new(spanX, CONFIG.RoadThickness, ew.width),
			Position = Vector3.new(CONFIG.CanalX, roadCenterY, ew.center),
			Color = CONFIG.Colors.BridgeDeck,
			Material = CONFIG.Materials.Road,
			Parent = bridgeModel,
		})

		-- Structural Under-Deck Girder Slab (Y = -1.5 to -0.5, safely above water at Y = -2.0)
		makePart({
			Name = "Bridge_Girder",
			Size = Vector3.new(spanX + 4, 1.0, ew.width + bridgeSidewalkW * 2),
			Position = Vector3.new(CONFIG.CanalX, -1.0, ew.center),
			Color = CONFIG.Colors.BridgeGirder,
			Material = CONFIG.Materials.Concrete,
			Parent = bridgeModel,
		})

		-- Pedestrian Sidewalks & Safety Railings on North & South Sides of Bridge
		for _, side in ipairs({ -1, 1 }) do
			local swZ = ew.center + side * (ew.width / 2 + bridgeSidewalkW / 2)
			makePart({
				Name = if side == -1 then "Bridge_Walk_N" else "Bridge_Walk_S",
				Size = Vector3.new(spanX, sidewalkThickness, bridgeSidewalkW),
				Position = Vector3.new(CONFIG.CanalX, walkCenterY, swZ),
				Color = CONFIG.Colors.Sidewalk,
				Material = CONFIG.Materials.Sidewalk,
				Parent = bridgeModel,
			})
			makePart({
				Name = if side == -1 then "Bridge_Rail_N" else "Bridge_Rail_S",
				Size = Vector3.new(spanX, 3.2, 1.0),
				Position = Vector3.new(CONFIG.CanalX, 2.1, ew.center + side * (ew.width / 2 + bridgeSidewalkW - 0.5)),
				Color = CONFIG.Colors.BridgeRail,
				Material = CONFIG.Materials.Concrete,
				Parent = bridgeModel,
			})
		end

		-- Main Road Bridge Median
		if ew.kind == "Main" then
			makePart({
				Name = "Bridge_Median",
				Size = Vector3.new(spanX, CONFIG.CurbHeight, CONFIG.MainMedianWidth),
				Position = Vector3.new(CONFIG.CanalX, CONFIG.RoadSurfaceY + CONFIG.CurbHeight / 2, ew.center),
				Color = CONFIG.Colors.Median,
				Material = CONFIG.Materials.Concrete,
				Parent = bridgeModel,
			})
		end
	end
end

-- ============================================================================
-- 01_CITY_LAYOUT & 03_BUILDING_ASSETS: Modular City Blocks, Sidewalks & 6 Zones
-- ============================================================================
-- Each urban block spans exact road-edge to road-edge:
--   Outer 8 studs = Sidewalk (Y = +0.5), Inner lot = Zone Pad (flush) + Modular Buildings
local function getZoneKey(cx: number, cz: number): string
	if cz >= coastalStartZ then
		return "Coastal"
	end
	if cz < 0 then
		if cx > 0 then
			return "Downtown"
		elseif cx > canalMaxX then
			return "Media"
		else
			return "Suburban"
		end
	else
		if cx > 0 then
			return "Industrial"
		else
			return "OldComm"
		end
	end
end

-- Compute exact buildable X-intervals and Z-intervals between roads/canal
type SpanDef = { min: number, max: number }

local xBands: { SpanDef } = {
	{ min = -halfMap + 8, max = CONFIG.SecondaryNS[1] - CONFIG.SecondaryRoadWidth / 2 }, -- [-504, -366] (138)
	{ min = CONFIG.SecondaryNS[1] + CONFIG.SecondaryRoadWidth / 2, max = canalWalkMinX }, -- [-338, -216] (122)
	{ min = canalWalkMaxX, max = CONFIG.SoiNS[1] - CONFIG.SoiWidth / 2 },                -- [-168, -112] (56)
	{ min = CONFIG.SoiNS[1] + CONFIG.SoiWidth / 2, max = -CONFIG.MainRoadWidth / 2 },    -- [-96, -32]   (64)
	{ min = CONFIG.MainRoadWidth / 2, max = CONFIG.SecondaryNS[2] - CONFIG.SecondaryRoadWidth / 2 }, -- [32, 242] (210)
	{ min = CONFIG.SecondaryNS[2] + CONFIG.SecondaryRoadWidth / 2, max = CONFIG.SoiNS[2] - CONFIG.SoiWidth / 2 }, -- [270, 392] (122)
	{ min = CONFIG.SoiNS[2] + CONFIG.SoiWidth / 2, max = halfMap - 8 },                  -- [408, 504]   (96)
}

local zBands: { SpanDef } = {
	{ min = -halfMap + 8, max = CONFIG.SoiEW[1] - CONFIG.SoiWidth / 2 },                 -- [-504, -392] (112)
	{ min = CONFIG.SoiEW[1] + CONFIG.SoiWidth / 2, max = CONFIG.SecondaryEW[1] - CONFIG.SecondaryRoadWidth / 2 }, -- [-376, -270] (106)
	{ min = CONFIG.SecondaryEW[1] + CONFIG.SecondaryRoadWidth / 2, max = CONFIG.SoiEW[2] - CONFIG.SoiWidth / 2 }, -- [-242, -136] (106)
	{ min = CONFIG.SoiEW[2] + CONFIG.SoiWidth / 2, max = -CONFIG.MainRoadWidth / 2 },    -- [-120, -32]  (88)
	{ min = CONFIG.MainRoadWidth / 2, max = CONFIG.SoiEW[3] - CONFIG.SoiWidth / 2 },     -- [32, 104]    (72)
	{ min = CONFIG.SoiEW[3] + CONFIG.SoiWidth / 2, max = CONFIG.SecondaryEW[2] - CONFIG.SecondaryRoadWidth / 2 }, -- [120, 194] (74)
	{ min = CONFIG.SecondaryEW[2] + CONFIG.SecondaryRoadWidth / 2, max = CONFIG.SecondaryEW[3] - CONFIG.SecondaryRoadWidth / 2 }, -- [222, 354] (132)
}

-- Deterministic pseudo-random helper so re-runs produce identical, reproducible city layouts
local seedState = 20262046
local function nextRand(): number
	seedState = (seedState * 1103515245 + 12345) % 2147483648
	return seedState / 2147483648
end

local function pickFrom<T>(list: { T }): T
	local idx = math.floor(nextRand() * #list) + 1
	return list[math.clamp(idx, 1, #list)]
end

local function createBuilding(
	zoneKey: string,
	centerX: number,
	centerZ: number,
	sizeX: number,
	sizeZ: number,
	floors: number,
	doorFace: "N" | "S" | "E" | "W"
)
	local zCfg = CONFIG.Zones[zoneKey]
	local bldgModel = makeModel("Bldg", zoneKey, fBuildings)
	local baseY = CONFIG.RoadSurfaceY + CONFIG.CurbHeight -- +0.5 (rests on sidewalk/lot level)
	local height = floors * CONFIG.FloorHeight
	local mainColor = pickFrom(zCfg.Colors)

	-- Main Building Mass
	makePart({
		Name = string.format("Mass_%dF", floors),
		Size = Vector3.new(sizeX, height, sizeZ),
		Position = Vector3.new(centerX, baseY + height / 2, centerZ),
		Color = mainColor,
		Material = zCfg.Material,
		Parent = bldgModel,
	})

	-- Optional Podium or Roof Cap for Tall Downtown / Media Towers (still simple blockout!)
	if floors >= 10 and sizeX >= 28 and sizeZ >= 28 then
		local podiumH = CONFIG.FloorHeight * 2 -- 24 studs
		makePart({
			Name = "Podium_2F",
			Size = Vector3.new(sizeX + 6, podiumH, sizeZ + 6),
			Position = Vector3.new(centerX, baseY + podiumH / 2, centerZ),
			Color = Color3.fromRGB(162, 168, 176),
			Material = Enum.Material.Concrete,
			Parent = bldgModel,
		})
	elseif floors >= 5 and sizeX >= 20 and sizeZ >= 20 then
		makePart({
			Name = "Roof_Mechanical",
			Size = Vector3.new(math.max(8, sizeX * 0.45), 6, math.max(8, sizeZ * 0.45)),
			Position = Vector3.new(centerX, baseY + height + 3, centerZ),
			Color = Color3.fromRGB(130, 134, 140),
			Material = Enum.Material.Concrete,
			Parent = bldgModel,
		})
	end

	-- Standard Door Marker (Width 5, Height 8) on road-facing facade
	local doorThick = 0.6
	local podiumExtra = if (floors >= 10 and sizeX >= 28 and sizeZ >= 28) then 3 else 0
	local doorPos: Vector3
	local doorSize: Vector3
	if doorFace == "S" then
		doorSize = Vector3.new(CONFIG.DoorWidth, CONFIG.DoorHeight, doorThick)
		doorPos = Vector3.new(centerX, baseY + CONFIG.DoorHeight / 2, centerZ + sizeZ / 2 + podiumExtra + doorThick / 2)
	elseif doorFace == "N" then
		doorSize = Vector3.new(CONFIG.DoorWidth, CONFIG.DoorHeight, doorThick)
		doorPos = Vector3.new(centerX, baseY + CONFIG.DoorHeight / 2, centerZ - sizeZ / 2 - podiumExtra - doorThick / 2)
	elseif doorFace == "E" then
		doorSize = Vector3.new(doorThick, CONFIG.DoorHeight, CONFIG.DoorWidth)
		doorPos = Vector3.new(centerX + sizeX / 2 + podiumExtra + doorThick / 2, baseY + CONFIG.DoorHeight / 2, centerZ)
	else
		doorSize = Vector3.new(doorThick, CONFIG.DoorHeight, CONFIG.DoorWidth)
		doorPos = Vector3.new(centerX - sizeX / 2 - podiumExtra - doorThick / 2, baseY + CONFIG.DoorHeight / 2, centerZ)
	end

	makePart({
		Name = "Door_5x8",
		Size = doorSize,
		Position = doorPos,
		Color = CONFIG.Colors.Door,
		Material = Enum.Material.SmoothPlastic,
		Parent = bldgModel,
	})
end

-- Build all Urban Blocks (Sidewalk Curb + Zone Lot + Buildings)
do
	local sidewalkGroup = makeModel("Road", "Sidewalk", fRoads)
	local zonePadGroup = makeModel("Layout", "ZonePad", fLayout)
	local swW = CONFIG.SidewalkWidth -- 8 studs
	local swCenterY = CONFIG.RoadSurfaceY + CONFIG.CurbHeight - sidewalkThickness / 2 -- 0.0 (Top = +0.5)

	for xi, xb in ipairs(xBands) do
		for zi, zb in ipairs(zBands) do
			local blockW = xb.max - xb.min
			local blockD = zb.max - zb.min
			local cx = (xb.min + xb.max) / 2
			local cz = (zb.min + zb.max) / 2
			local zoneKey = getZoneKey(cx, cz)
			local zCfg = CONFIG.Zones[zoneKey]

			-- Skip small slivers if any
			if blockW < 36 or blockD < 36 then
				continue
			end

			-- 1) Block Sidewalk Base Slab (TopY = +0.5, CurbHeight = 0.5 above road Y = 0)
			makePart({
				Name = string.format("Sidewalk_%02d_%02d", xi, zi),
				Size = Vector3.new(blockW, sidewalkThickness, blockD),
				Position = Vector3.new(cx, swCenterY, cz),
				Color = CONFIG.Colors.Sidewalk,
				Material = CONFIG.Materials.Sidewalk,
				Parent = sidewalkGroup,
			})

			-- 2) Inner Zone Pad (inset by 8-stud Sidewalk on all 4 sides -> clearly shows 8-stud sidewalk border!)
			local lotW = blockW - swW * 2
			local lotD = blockD - swW * 2
			if lotW >= 16 and lotD >= 16 then
				makePart({
					Name = string.format("ZonePad_%s_%02d_%02d", zoneKey, xi, zi),
					Size = Vector3.new(lotW, 0.1, lotD),
					Position = Vector3.new(cx, CONFIG.RoadSurfaceY + CONFIG.CurbHeight + 0.05, cz),
					Color = zCfg.PadColor,
					Material = Enum.Material.Concrete,
					Parent = zonePadGroup,
				})
			end

			-- Leave clear space near Expressway portal columns (Z = -276 and -236)
			local safeLotMinZ = zb.min + swW + CONFIG.BuildingSetback
			local safeLotMaxZ = zb.max - swW - CONFIG.BuildingSetback
			if math.abs(zb.max - (CONFIG.ExpresswayZ - CONFIG.SecondaryRoadWidth / 2)) < 4 then
				safeLotMaxZ -= 6 -- extra clearance for North expressway pier column at Z = -276
			end
			if math.abs(zb.min - (CONFIG.ExpresswayZ + CONFIG.SecondaryRoadWidth / 2)) < 4 then
				safeLotMinZ += 6 -- extra clearance for South expressway pier column at Z = -236
			end

			local safeLotMinX = xb.min + swW + CONFIG.BuildingSetback
			local safeLotMaxX = xb.max - swW - CONFIG.BuildingSetback
			local usableW = safeLotMaxX - safeLotMinX
			local usableD = safeLotMaxZ - safeLotMinZ

			if usableW < 16 or usableD < 16 then
				continue
			end

			-- 3) Populate Buildings According to Zone Typology
			if zoneKey == "Downtown" then
				-- 1 to 2 large towers per block
				local cols = if usableW >= 120 then 2 else 1
				local cellW = usableW / cols
				for c = 1, cols do
					local bx = safeLotMinX + cellW * (c - 0.5)
					local bw = math.clamp(math.floor((cellW - 20) / 4) * 4, 28, 60)
					local bd = math.clamp(math.floor((usableD - 20) / 4) * 4, 28, 56)
					createBuilding("Downtown", bx, (safeLotMinZ + safeLotMaxZ) / 2, bw, bd, pickFrom(zCfg.Floors), "S")
				end
			elseif zoneKey == "Media" then
				-- Medium studio / office blocks (1 per narrow block)
				local bw = math.clamp(math.floor((usableW - 8) / 4) * 4, 20, 44)
				local bd = math.clamp(math.floor((usableD - 12) / 4) * 4, 24, 56)
				createBuilding("Media", (safeLotMinX + safeLotMaxX) / 2, (safeLotMinZ + safeLotMaxZ) / 2, bw, bd, pickFrom(zCfg.Floors), "E")
			elseif zoneKey == "Suburban" then
				-- Clustered 2-3F houses/townhouses (2x2 or 2x1 per block)
				local cols = if usableW >= 72 then 2 else 1
				local rows = if usableD >= 64 then 2 else 1
				local cellW = usableW / cols
				local cellD = usableD / rows
				for c = 1, cols do
					for r = 1, rows do
						-- Reserve NW corner cell (xi=1, zi=1, c=1, r=1) for 07_Materials Palette Plaza
						if xi == 1 and zi == 1 and c == 1 and r == 1 then
							continue
						end
						local bx = safeLotMinX + cellW * (c - 0.5)
						local bz = safeLotMinZ + cellD * (r - 0.5)
						local bw = math.clamp(math.floor((cellW - 12) / 4) * 4, 16, 32)
						local bd = math.clamp(math.floor((cellD - 12) / 4) * 4, 16, 28)
						createBuilding("Suburban", bx, bz, bw, bd, pickFrom(zCfg.Floors), if r == 1 then "N" else "S")
					end
				end
			elseif zoneKey == "OldComm" then
				-- Bangkok shophouse rows (ตึกแถว) facing main/canal corridors
				local cols = if usableW >= 76 then 2 else 1
				local rows = if usableD >= 72 then 2 else 1
				local cellW = usableW / cols
				local cellD = usableD / rows
				for c = 1, cols do
					for r = 1, rows do
						local bx = safeLotMinX + cellW * (c - 0.5)
						local bz = safeLotMinZ + cellD * (r - 0.5)
						local bw = math.clamp(math.floor((cellW - 6) / 4) * 4, 16, 36)
						local bd = math.clamp(math.floor((cellD - 8) / 4) * 4, 16, 28)
						createBuilding("OldComm", bx, bz, bw, bd, pickFrom(zCfg.Floors), "S")
					end
				end
			elseif zoneKey == "Industrial" then
				-- Wide warehouse & factory halls
				local cols = if usableW >= 140 then 2 else 1
				local cellW = usableW / cols
				for c = 1, cols do
					local bx = safeLotMinX + cellW * (c - 0.5)
					local bw = math.clamp(math.floor((cellW - 16) / 4) * 4, 36, 76)
					local bd = math.clamp(math.floor((usableD - 12) / 4) * 4, 28, 68)
					createBuilding("Industrial", bx, (safeLotMinZ + safeLotMaxZ) / 2, bw, bd, pickFrom(zCfg.Floors), "N")
				end
			end
		end
	end
end

-- ============================================================================
-- 06_ENVIRONMENT & 03_BUILDING_ASSETS (Coastal / Mangrove Zone: Z in [384, 512])
-- ============================================================================
do
	local coastalLenZ = halfMap - coastalStartZ -- 128
	local coastalMidZ = (coastalStartZ + halfMap) / 2 -- 448

	-- Coastal Estuary Water & Bed (Connects seamlessly with Canal mouth at X = -192, Z = 384!)
	local waterModel = makeModel("Env", "CoastalWater", fEnv)
	makePart({
		Name = "Coastal_Seabed",
		Size = Vector3.new(CONFIG.MapSize, CONFIG.CanalBedThickness, coastalLenZ),
		Position = Vector3.new(0, -CONFIG.CanalDepth - CONFIG.CanalBedThickness / 2, coastalMidZ),
		Color = CONFIG.Colors.CanalBed,
		Material = CONFIG.Materials.Mud,
		Parent = waterModel,
	})
	local coastWaterH = CONFIG.CanalDepth + CONFIG.CoastalWaterSurfaceY -- 6.0
	makePart({
		Name = "Coastal_Water",
		Size = Vector3.new(CONFIG.MapSize, coastWaterH, coastalLenZ),
		Position = Vector3.new(0, -CONFIG.CanalDepth + coastWaterH / 2, coastalMidZ),
		Color = CONFIG.Colors.CoastalWater,
		Material = CONFIG.Materials.Water,
		Transparency = 0.35,
		CanCollide = false,
		Parent = waterModel,
	})

	-- Tidal Mangrove Mudflat Islands (Leaving Canal Mouth [-208, -176] and Main Causeway [-36, +36] completely open!)
	local mudModel = makeModel("Env", "Mudflat", fEnv)
	local mudIslands = {
		{ x = -360, z = 440, w = 240, d = 80 },
		{ x = -104, z = 436, w = 112, d = 76 },
		{ x = 160,  z = 440, w = 200, d = 80 },
		{ x = 392,  z = 436, w = 176, d = 76 },
	}
	for i, isl in ipairs(mudIslands) do
		makePart({
			Name = string.format("Mudflat_%02d", i),
			Size = Vector3.new(isl.w, 6.5, isl.d),
			Position = Vector3.new(isl.x, -4.75, isl.z), -- TopY = -1.5 (0.5 above coastal water)
			Color = CONFIG.Colors.CoastalMud,
			Material = CONFIG.Materials.Mud,
			Parent = mudModel,
		})
	end

	-- Raised Timber Mangrove Boardwalk (East & West scenic trails connected to Coastal Secondary Road Z = 368)
	local bwModel = makeModel("Env", "Boardwalk", fEnv)
	local bwTopY = 0.5
	local bwSpans = {
		{ x1 = -440, x2 = -224, z = 428 },
		{ x1 = 60,   x2 = 440,  z = 428 },
	}
	for i, sp in ipairs(bwSpans) do
		local len = sp.x2 - sp.x1
		local midX = (sp.x1 + sp.x2) / 2
		makePart({
			Name = string.format("Boardwalk_Deck_%02d", i),
			Size = Vector3.new(len, 1, 8),
			Position = Vector3.new(midX, bwTopY - 0.5, sp.z),
			Color = CONFIG.Colors.BoardwalkWood,
			Material = CONFIG.Materials.Wood,
			Parent = bwModel,
		})
		-- Connector walkways north to Coastal Road (Z = 382)
		for _, cx in ipairs({ sp.x1 + 16, sp.x2 - 16 }) do
			local connLen = (sp.z - 4) - 382
			makePart({
				Name = "Boardwalk_Connector",
				Size = Vector3.new(8, 1, connLen),
				Position = Vector3.new(cx, bwTopY - 0.5, 382 + connLen / 2),
				Color = CONFIG.Colors.BoardwalkWood,
				Material = CONFIG.Materials.Wood,
				Parent = bwModel,
			})
		end
	end

	-- Simple Coastal Stilt Pavilions (1 floor = 12 studs, with 5x8 door!) in 03_Building_Assets
	local coastalBuildings = {
		{ x = -340, z = 414 },
		{ x = -104, z = 414 },
		{ x = 180,  z = 414 },
		{ x = 360,  z = 414 },
	}
	for _, cb in ipairs(coastalBuildings) do
		local stiltModel = makeModel("Bldg", "Coastal", fBuildings)
		-- Wooden Stilt Deck Platform at Y = +0.5
		makePart({
			Name = "Stilt_Deck",
			Size = Vector3.new(24, 2, 20),
			Position = Vector3.new(cb.x, -0.5, cb.z),
			Color = CONFIG.Colors.BoardwalkWood,
			Material = CONFIG.Materials.Wood,
			Parent = stiltModel,
		})
		-- 1-Floor Shelter Mass (12 studs tall)
		makePart({
			Name = "Mass_1F",
			Size = Vector3.new(18, CONFIG.FloorHeight, 14),
			Position = Vector3.new(cb.x, 0.5 + CONFIG.FloorHeight / 2, cb.z),
			Color = CONFIG.Zones.Coastal.Colors[1],
			Material = CONFIG.Zones.Coastal.Material,
			Parent = stiltModel,
		})
		-- 5x8 Door facing North toward Coastal Road
		makePart({
			Name = "Door_5x8",
			Size = Vector3.new(CONFIG.DoorWidth, CONFIG.DoorHeight, 0.6),
			Position = Vector3.new(cb.x, 0.5 + CONFIG.DoorHeight / 2, cb.z - 7.3),
			Color = CONFIG.Colors.Door,
			Material = Enum.Material.SmoothPlastic,
			Parent = stiltModel,
		})
	end

	-- Mangrove Tree Clusters (2 parts per tree: trunk + canopy, grouped cleanly)
	local mangroveGroup = makeModel("Env", "Mangrove", fEnv)
	local treeZones = {
		{ xMin = -480, xMax = -232, zMin = 442, zMax = 492, count = 14 },
		{ xMin = -156, xMax = -52,  zMin = 428, zMax = 490, count = 7 },
		{ xMin = 64,   xMax = 256,  zMin = 442, zMax = 492, count = 11 },
		{ xMin = 288,  xMax = 480,  zMin = 442, zMax = 492, count = 10 },
	}
	for _, tz in ipairs(treeZones) do
		for i = 1, tz.count do
			local tx = tz.xMin + nextRand() * (tz.xMax - tz.xMin)
			local tzPos = tz.zMin + nextRand() * (tz.zMax - tz.zMin)
			local trunkH = 10 + math.floor(nextRand() * 6)
			local canopySize = 12 + math.floor(nextRand() * 6)
			makePart({
				Name = "Mangrove_Trunk",
				Size = Vector3.new(2, trunkH, 2),
				Position = Vector3.new(tx, -2 + trunkH / 2, tzPos),
				Color = CONFIG.Colors.MangroveTrunk,
				Material = Enum.Material.Wood,
				Parent = mangroveGroup,
			})
			makePart({
				Name = "Mangrove_Canopy",
				Size = Vector3.new(canopySize, canopySize * 0.65, canopySize),
				Position = Vector3.new(tx, -2 + trunkH + canopySize * 0.25, tzPos),
				Color = CONFIG.Colors.MangroveLeaves,
				Material = CONFIG.Materials.Leaves,
				Parent = mangroveGroup,
			})
		end
	end
end

-- ============================================================================
-- 04_STREET_ASSETS: Zone Name Signs (6 Zones) & Modular Main Road Streetlights
-- ============================================================================
do
	-- 6 Zone Name Signs (Mounted cleanly on sidewalk corners with world-scaled BillboardGui)
	local zoneOrder = { "Downtown", "Media", "Suburban", "OldComm", "Industrial", "Coastal" }
	for _, key in ipairs(zoneOrder) do
		local zCfg = CONFIG.Zones[key]
		local signModel = makeModel("Street", "ZoneSign", fStreet)
		local pos = zCfg.SignPos

		makePart({
			Name = "Sign_Pylon",
			Size = Vector3.new(1.5, 22, 1.5),
			Position = Vector3.new(pos.X, pos.Y + 11, pos.Z),
			Color = CONFIG.Colors.SignPole,
			Material = Enum.Material.Metal,
			Parent = signModel,
		})
		local board = makePart({
			Name = "Sign_Anchor",
			Size = Vector3.new(6, 4, 1),
			Position = Vector3.new(pos.X, pos.Y + 22, pos.Z),
			Color = CONFIG.Colors.SignBoard,
			Material = Enum.Material.SmoothPlastic,
			Parent = signModel,
		})
		addBillboardLabel(board, zCfg.Label, UDim2.fromScale(72, 20), Vector3.new(0, 14, 0), 1200)
	end

	-- Main Road Median Streetlights (Spaced cleanly every 96 studs along Main N-S and Main E-W)
	local lampModel = makeModel("Street", "Lamp", fStreet)
	local lampPositions: { Vector3 } = {
		-- Along Main N-S Median (avoiding intersections at -384, -256, -128, 0, 112, 208, 368)
		Vector3.new(0, 0.5, -448), Vector3.new(0, 0.5, -320), Vector3.new(0, 0.5, -192),
		Vector3.new(0, 0.5, -64),  Vector3.new(0, 0.5, 64),   Vector3.new(0, 0.5, 160),
		Vector3.new(0, 0.5, 288),
		-- Along Main E-W Median (avoiding Canal -192 & N-S roads -352, -104, 0, 256, 400)
		Vector3.new(-448, 0.5, 0), Vector3.new(-280, 0.5, 0), Vector3.new(-64, 0.5, 0),
		Vector3.new(96, 0.5, 0),   Vector3.new(184, 0.5, 0),  Vector3.new(328, 0.5, 0),
		Vector3.new(464, 0.5, 0),
	}
	for i, lp in ipairs(lampPositions) do
		makePart({
			Name = string.format("LampPole_%02d", i),
			Size = Vector3.new(1, 20, 1),
			Position = Vector3.new(lp.X, lp.Y + 10, lp.Z),
			Color = CONFIG.Colors.LampPole,
			Material = Enum.Material.Metal,
			Parent = lampModel,
		})
		local isNS = (lp.X == 0)
		makePart({
			Name = string.format("LampArm_%02d", i),
			Size = if isNS then Vector3.new(12, 0.8, 1) else Vector3.new(1, 0.8, 12),
			Position = Vector3.new(lp.X, lp.Y + 20, lp.Z),
			Color = CONFIG.Colors.LampHead,
			Material = Enum.Material.Neon,
			Parent = lampModel,
		})
	end
end

-- ============================================================================
-- 07_MATERIALS: Standard Roblox Material & Zone Palette Swatch Kit
-- ============================================================================
do
	local matModel = makeModel("Mat", "Palette", fMaterials)
	-- Placed inside the reserved open NW Suburban corner pad (xi=1, zi=1, c=1, r=1)
	local basePos = Vector3.new(-484, 0.6, -476)
	local swatches = {
		{ name = "Road_Asphalt",  color = CONFIG.Colors.RoadAsphalt,       mat = CONFIG.Materials.Road },
		{ name = "Sidewalk",      color = CONFIG.Colors.Sidewalk,          mat = CONFIG.Materials.Sidewalk },
		{ name = "Expressway",    color = CONFIG.Colors.ExpresswayConcrete,mat = CONFIG.Materials.Concrete },
		{ name = "Canal_Water",   color = CONFIG.Colors.CanalWater,        mat = CONFIG.Materials.Water },
		{ name = "Downtown",      color = CONFIG.Zones.Downtown.Colors[1], mat = CONFIG.Zones.Downtown.Material },
		{ name = "Media",         color = CONFIG.Zones.Media.Colors[1],    mat = CONFIG.Zones.Media.Material },
		{ name = "Suburban",      color = CONFIG.Zones.Suburban.Colors[1], mat = CONFIG.Zones.Suburban.Material },
		{ name = "OldCommunity",  color = CONFIG.Zones.OldComm.Colors[1],  mat = CONFIG.Zones.OldComm.Material },
		{ name = "Industrial",    color = CONFIG.Zones.Industrial.Colors[1], mat = CONFIG.Zones.Industrial.Material },
		{ name = "Coastal_Wood",  color = CONFIG.Colors.BoardwalkWood,     mat = CONFIG.Materials.Wood },
	}

	-- 2 rows of 5 swatches (compact 36 x 18 footprint, fits cleanly in reserved NW corner)
	makePart({
		Name = "Palette_Base",
		Size = Vector3.new(36, 0.5, 18),
		Position = basePos + Vector3.new(12, 0.25, 4),
		Color = Color3.fromRGB(45, 48, 54),
		Material = Enum.Material.Concrete,
		Parent = matModel,
	})
	for i, sw in ipairs(swatches) do
		local col = (i - 1) % 5
		local row = math.floor((i - 1) / 5)
		makePart({
			Name = "Swatch_" .. sw.name,
			Size = Vector3.new(4, 4, 4),
			Position = basePos + Vector3.new(col * 6, 2.5, row * 8),
			Color = sw.color,
			Material = sw.mat,
			Parent = matModel,
		})
	end
end

-- ============================================================================
-- 08_REFERENCE: Compass Markers (N/E/S/W) & Human/Door/Floor Scale Kit
-- ============================================================================
do
	-- Cardinal Compass Markers at Map Edges
	local compassModel = makeModel("Ref", "Compass", fReference)
	local cardinals = {
		{ label = "NORTH (-Z)", pos = Vector3.new(36, 12.5, -halfMap + 4), height = 24 },
		{ label = "SOUTH (+Z)", pos = Vector3.new(40, 8.0, halfMap - 8),   height = 32 },
		{ label = "EAST (+X)",  pos = Vector3.new(halfMap - 4, 12.5, -36), height = 24 },
		{ label = "WEST (-X)",  pos = Vector3.new(-halfMap + 4, 12.5, -36), height = 24 },
	}
	for _, c in ipairs(cardinals) do
		local marker = makePart({
			Name = "Compass_" .. c.label,
			Size = Vector3.new(4, c.height, 4),
			Position = c.pos,
			Color = Color3.fromRGB(224, 178, 54),
			Material = Enum.Material.SmoothPlastic,
			Parent = compassModel,
		})
		addBillboardLabel(marker, c.label, UDim2.fromScale(44, 12), Vector3.new(0, c.height / 2 + 6, 0), 1400)
	end

	-- Scale Reference Kit (Grid 4x4, Door 5x8, 1 Floor 12) near NE origin sidewalk corner
	local scaleModel = makeModel("Ref", "ScaleKit", fReference)
	local refOrigin = Vector3.new(44, 0.6, -44)

	-- 4x4 Grid Tile Reference
	makePart({
		Name = "Ref_Grid_4x4",
		Size = Vector3.new(CONFIG.GridSize, 0.4, CONFIG.GridSize),
		Position = refOrigin + Vector3.new(0, 0.2, 0),
		Color = Color3.fromRGB(235, 195, 65),
		Material = Enum.Material.SmoothPlastic,
		Parent = scaleModel,
	})
	-- Door 5x8 Reference
	makePart({
		Name = "Ref_Door_5x8",
		Size = Vector3.new(CONFIG.DoorWidth, CONFIG.DoorHeight, 1),
		Position = refOrigin + Vector3.new(8, CONFIG.DoorHeight / 2, 0),
		Color = CONFIG.Colors.Door,
		Material = Enum.Material.SmoothPlastic,
		Parent = scaleModel,
	})
	-- 1-Floor (12 studs) Column Reference
	local ref1F = makePart({
		Name = "Ref_Floor_1F_12s",
		Size = Vector3.new(4, CONFIG.FloorHeight, 4),
		Position = refOrigin + Vector3.new(16, CONFIG.FloorHeight / 2, 0),
		Color = Color3.fromRGB(90, 175, 225),
		Material = Enum.Material.SmoothPlastic,
		Parent = scaleModel,
	})
	addBillboardLabel(ref1F, "SCALE REF\nGrid=4 | Door=5x8 | 1F=12", UDim2.fromScale(28, 8), Vector3.new(0, 11, 0), 350)
end

-- ============================================================================
-- FINISH RECORDING & AUDIT SUMMARY OUTPUT
-- ============================================================================
if recordingId then
	pcall(function()
		ChangeHistoryService:FinishRecording(recordingId, Enum.FinishRecordingOperation.Commit)
	end)
end

local folderList = {
	fLayout, fRoads, fBuildings, fStreet, fCanal, fEnv, fMaterials, fReference
}
local verifiedTotal = 0
local breakdownLines: { string } = {}

for _, folder in ipairs(folderList) do
	local count = 0
	for _, desc in ipairs(folder:GetDescendants()) do
		if desc:IsA("BasePart") then
			count += 1
		end
	end
	verifiedTotal += count
	table.insert(breakdownLines, string.format("  - %-20s : %d parts", folder.Name, count))
end

local budgetStatus = if verifiedTotal <= CONFIG.MaxPartBudget then "PASS" else "EXCEEDED"

print("============================================================")
print("[BCF] BANGKOK CITY FOUNDATION - Blockout Generation Complete")
print("============================================================")
print(string.format("Root          : Workspace.%s", CONFIG.RootName))
print(string.format("Total Parts   : %d / %d (%s)", verifiedTotal, CONFIG.MaxPartBudget, budgetStatus))
print("Breakdown by Folder:")
for _, line in ipairs(breakdownLines) do
	print(line)
end
print("------------------------------------------------------------")
print("Baseplate     : " .. baseplateReport)
print("SpawnLocation : " .. spawnReport)
print("Canal         : X = -192 (Width 32, Depth 8, Walkways 8+8), 7 Bridges")
print("Expressway    : Z = -256 (TopY = 40, Width 40, 12 Portal Piers)")
print("============================================================")
