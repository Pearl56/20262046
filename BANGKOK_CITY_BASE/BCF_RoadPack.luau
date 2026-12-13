--!strict
--[[
================================================================================
  BANGKOK CITY FOUNDATION (BCF) - Modular Main Road Pack Generator
  Target: Roblox Studio Command Bar (Local Test Place ONLY)
  Root Container: Workspace.BCF_Modular_Road_Pack
  Placement: East outside city (X > 600) — does NOT modify BANGKOK_CITY_BASE

  [WARNING / คำเตือนสำคัญ]
  - การรันสคริปต์นี้ซ้ำจะลบและสร้างโฟลเดอร์ "Workspace.BCF_Modular_Road_Pack" ใหม่ทั้งหมด
  - งานที่แก้ด้วยมือภายใน "Workspace.BCF_Modular_Road_Pack" จะหายถาวรเมื่อรันซ้ำ
  - สคริปต์นี้จะไม่แตะต้อง Workspace.BANGKOK_CITY_BASE, Baseplate หรือ SpawnLocation
================================================================================
]]

local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- ============================================================================
-- CONFIGURATION TABLE (Matched 1:1 with BCF_CityBlockout.luau standards)
-- ============================================================================
local CONFIG = {
	RootName = "BCF_Modular_Road_Pack",
	Prefix = "BCF",

	-- Main Road Standard Scale (64 roadway + 8 sidewalk each side = 80 tile)
	TileSize = 80,            -- 80 x 80 for Straight, T-Junction, 4-Way Intersection
	CurveTileSize = 160,      -- 160 x 160 (2 x 2 tiles) for 90-degree Curve
	GridSize = 4,

	MainRoadWidth = 64,       -- 4 lanes (28 + 28) + median (8)
	MainMedianWidth = 8,
	SidewalkWidth = 8,
	LaneLineOffset = 18,      -- Matches BCF_CityBlockout.luau Main Road lane dividers (±18)
	LaneLineWidth = 0.4,

	-- Vertical Levels (Identical to BCF_CityBlockout.luau)
	RoadSurfaceY = 0,         -- Road top surface Y = 0.0
	RoadThickness = 0.5,      -- Spans Y = -0.5 to 0.0
	CurbHeight = 0.5,         -- Sidewalk & Median top Y = +0.5
	MedianGrassHeight = 0.2,  -- Grass top Y = +0.7
	MarkingThickness = 0.05,  -- Markings sit at Y = 0.0 to 0.05 (Zero Z-fighting)

	-- Curve Geometry (160 x 160 with 8-stud straight tangent lead-in at both ports)
	CurveLeadIn = 8,          -- Exact straight port collar so port ends are 100% flush on grid
	CurveSegments = 12,       -- 7.5 deg per segment across 90 deg

	-- Crosswalk Specs (Junctions ONLY: T-Junction & 4-Way Intersection)
	CrosswalkDepth = 5.5,     -- Stripe length along road direction
	CrosswalkInset = 1.5,     -- Distance from tile edge (±40) to outer edge of crosswalk
	CrosswalkStripeWidth = 2.5,
	CrosswalkStripeOffsets = { -27, -21, -15, -9, 9, 15, 21, 27 }, -- Clear of ±4 center median
	StopBarWidth = 1.0,
	StopBarOffset = 31.5,     -- Inside intersection edge just before crosswalk

	-- Placement East Outside City (City ends at X = 512; all pieces here have X > 600)
	PrefabShowcaseX = 680,    -- 80x80 prefabs span X in [640, 720]; Curve90 spans [640, 800]
	TestStripOriginX = 920,   -- 5x5 test circuit spans X in [880, 1280], Z in [-200, +200]
	TestStripOriginZ = -160,

	-- Colors (Exact match with BCF_CityBlockout.luau)
	Colors = {
		RoadAsphalt = Color3.fromRGB(54, 57, 63),
		RoadMarking = Color3.fromRGB(235, 225, 195),
		Sidewalk = Color3.fromRGB(186, 184, 176),
		Median = Color3.fromRGB(165, 165, 160),
		MedianGrass = Color3.fromRGB(88, 132, 76),
	},

	-- Materials (Exact match with BCF_CityBlockout.luau)
	Materials = {
		Road = Enum.Material.Asphalt,
		Sidewalk = Enum.Material.Concrete,
		Concrete = Enum.Material.Concrete,
		Grass = Enum.Material.Grass,
		Marking = Enum.Material.SmoothPlastic,
	},
}

-- ============================================================================
-- HELPERS
-- ============================================================================
local roadCenterY = CONFIG.RoadSurfaceY - CONFIG.RoadThickness / 2 -- -0.25
local sidewalkThickness = CONFIG.RoadThickness + CONFIG.CurbHeight -- 1.0
local sidewalkCenterY = CONFIG.RoadSurfaceY + CONFIG.CurbHeight - sidewalkThickness / 2 -- 0.0
local medianCenterY = CONFIG.RoadSurfaceY + CONFIG.CurbHeight / 2 -- 0.25
local medianGrassCenterY = CONFIG.RoadSurfaceY + CONFIG.CurbHeight + CONFIG.MedianGrassHeight / 2 -- 0.60
local markingCenterY = CONFIG.RoadSurfaceY + CONFIG.MarkingThickness / 2 -- 0.025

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
	p.Parent = props.Parent
	return p
end

local function createModelWithPivot(modelName: string, parent: Instance): (Model, Part)
	local m = Instance.new("Model")
	m.Name = modelName
	m.Parent = parent

	-- Centered SnapPivot at exact local (0, 0, 0) so 90-degree PivotTo() snaps cleanly to the 80-stud grid
	local pivot = makePart({
		Name = "SnapPivot",
		Size = Vector3.new(4, 0.2, 4),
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

local function addPrefabLabel(adornPart: BasePart, text: string)
	local bb = Instance.new("BillboardGui")
	bb.Name = "PrefabLabel"
	bb.Size = UDim2.fromScale(44, 11)
	bb.StudsOffset = Vector3.new(0, 14, 0)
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

-- Helper: Add a Crosswalk + Stop Bars + Port Lane-Line Alignment Stubs on one open junction arm
-- armDir: "N" (-Z), "S" (+Z), "E" (+X), "W" (-X)
local function addJunctionArmMarkings(parent: Instance, armDir: "N" | "S" | "E" | "W")
	local halfTile = CONFIG.TileSize / 2 -- 40
	local cwCenterDist = halfTile - CONFIG.CrosswalkInset - CONFIG.CrosswalkDepth / 2 -- 40 - 1.5 - 2.75 = 35.75
	local stubLen = CONFIG.CrosswalkInset -- 1.5 (spans 38.5..40.0, meeting Straight/Curve lane lines at exactly ±40!)
	local stubCenterDist = halfTile - stubLen / 2 -- 39.25
	local stopDist = CONFIG.StopBarOffset -- 31.5

	local isNS = (armDir == "N" or armDir == "S")
	local sign = if (armDir == "S" or armDir == "E") then 1 else -1

	-- 1) Crosswalk Zebra Stripes (8 stripes, leaving ±4 center median clear)
	for i, lateral in ipairs(CONFIG.CrosswalkStripeOffsets) do
		local size: Vector3
		local pos: Vector3
		if isNS then
			size = Vector3.new(CONFIG.CrosswalkStripeWidth, CONFIG.MarkingThickness, CONFIG.CrosswalkDepth)
			pos = Vector3.new(lateral, markingCenterY, sign * cwCenterDist)
		else
			size = Vector3.new(CONFIG.CrosswalkDepth, CONFIG.MarkingThickness, CONFIG.CrosswalkStripeWidth)
			pos = Vector3.new(sign * cwCenterDist, markingCenterY, lateral)
		end
		makePart({
			Name = string.format("Crosswalk_%s_%02d", armDir, i),
			Size = size,
			CFrame = CFrame.new(pos),
			Color = CONFIG.Colors.RoadMarking,
			Material = CONFIG.Materials.Marking,
			CanCollide = false,
			Parent = parent,
		})
	end

	-- 2) Two Stop Bars (one per carriageway half, leaving center ±4 clear)
	for _, side in ipairs({ -1, 1 }) do
		local barCenterLat = side * 18 -- spans [5, 31] (width 26)
		local size: Vector3
		local pos: Vector3
		if isNS then
			size = Vector3.new(26, CONFIG.MarkingThickness, CONFIG.StopBarWidth)
			pos = Vector3.new(barCenterLat, markingCenterY, sign * stopDist)
		else
			size = Vector3.new(CONFIG.StopBarWidth, CONFIG.MarkingThickness, 26)
			pos = Vector3.new(sign * stopDist, markingCenterY, barCenterLat)
		end
		makePart({
			Name = string.format("StopBar_%s_%s", armDir, if side == -1 then "L" else "R"),
			Size = size,
			CFrame = CFrame.new(pos),
			Color = CONFIG.Colors.RoadMarking,
			Material = CONFIG.Materials.Marking,
			CanCollide = false,
			Parent = parent,
		})
	end

	-- 3) Port Edge Lane-Line Alignment Stubs at ±18 (meet adjacent Straight/Curve lane lines cleanly at ±40)
	for _, side in ipairs({ -1, 1 }) do
		local lat = side * CONFIG.LaneLineOffset
		local size: Vector3
		local pos: Vector3
		if isNS then
			size = Vector3.new(CONFIG.LaneLineWidth, CONFIG.MarkingThickness, stubLen)
			pos = Vector3.new(lat, markingCenterY, sign * stubCenterDist)
		else
			size = Vector3.new(stubLen, CONFIG.MarkingThickness, CONFIG.LaneLineWidth)
			pos = Vector3.new(sign * stubCenterDist, markingCenterY, lat)
		end
		makePart({
			Name = string.format("LaneStub_%s_%s", armDir, if side == -1 then "L" else "R"),
			Size = size,
			CFrame = CFrame.new(pos),
			Color = CONFIG.Colors.RoadMarking,
			Material = CONFIG.Materials.Marking,
			CanCollide = false,
			Parent = parent,
		})
	end
end

-- ============================================================================
-- 1. STRAIGHT PREFAB (80 x 80, Open Ports: N & S, NO Crosswalk)
-- ============================================================================
local function buildStraight(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_RoadPack_Straight_01", parent)
	local L = CONFIG.TileSize -- 80

	-- Road Asphalt (64 x 80)
	makePart({
		Name = "Asphalt_Main",
		Size = Vector3.new(CONFIG.MainRoadWidth, CONFIG.RoadThickness, L),
		CFrame = CFrame.new(0, roadCenterY, 0),
		Color = CONFIG.Colors.RoadAsphalt,
		Material = CONFIG.Materials.Road,
		Parent = m,
	})

	-- West & East Sidewalks (8 x 80 each, TopY = +0.5)
	for _, side in ipairs({ -1, 1 }) do
		makePart({
			Name = if side == -1 then "Sidewalk_W" else "Sidewalk_E",
			Size = Vector3.new(CONFIG.SidewalkWidth, sidewalkThickness, L),
			CFrame = CFrame.new(side * (CONFIG.MainRoadWidth / 2 + CONFIG.SidewalkWidth / 2), sidewalkCenterY, 0),
			Color = CONFIG.Colors.Sidewalk,
			Material = CONFIG.Materials.Sidewalk,
			Parent = m,
		})
	end

	-- Center Median Curb (8 x 80) + Median Grass Strip (6 x 80)
	makePart({
		Name = "Median_Curb",
		Size = Vector3.new(CONFIG.MainMedianWidth, CONFIG.CurbHeight, L),
		CFrame = CFrame.new(0, medianCenterY, 0),
		Color = CONFIG.Colors.Median,
		Material = CONFIG.Materials.Concrete,
		Parent = m,
	})
	makePart({
		Name = "Median_Grass",
		Size = Vector3.new(CONFIG.MainMedianWidth - 2, CONFIG.MedianGrassHeight, L),
		CFrame = CFrame.new(0, medianGrassCenterY, 0),
		Color = CONFIG.Colors.MedianGrass,
		Material = CONFIG.Materials.Grass,
		Parent = m,
	})

	-- Lane Dividers at ±18 (Full 80 studs so snapped pieces connect seamlessly)
	for _, side in ipairs({ -1, 1 }) do
		makePart({
			Name = if side == -1 then "LaneLine_W" else "LaneLine_E",
			Size = Vector3.new(CONFIG.LaneLineWidth, CONFIG.MarkingThickness, L),
			CFrame = CFrame.new(side * CONFIG.LaneLineOffset, markingCenterY, 0),
			Color = CONFIG.Colors.RoadMarking,
			Material = CONFIG.Materials.Marking,
			CanCollide = false,
			Parent = m,
		})
	end

	return m
end

-- ============================================================================
-- 2. 90-DEGREE CURVE PREFAB (160 x 160 = 2x2 Tiles, Ports: S(-40,+80) & E(+80,-40))
-- ============================================================================
local function buildCurve90(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_RoadPack_Curve90_01", parent)
	local halfC = CONFIG.CurveTileSize / 2 -- 80
	local lead = CONFIG.CurveLeadIn -- 8
	local cx = halfC - lead -- +72
	local cz = halfC - lead -- +72
	local rCenter = cx - (-CONFIG.TileSize / 2) -- 72 - (-40) = 112

	-- Exact radial bands from Arc Center C = (+72, +72):
	-- Inner Sidewalk: [72, 80] (width 8)
	-- Road Asphalt:   [80, 144] (width 64)
	-- Outer Sidewalk: [144, 152] (width 8)
	-- Median Curb:    [108, 116] (width 8), Grass: [109, 115] (width 6)
	-- Lane Lines:     R = 94 (inner) and R = 130 (outer)

	-- 2A. Exact 8-stud Straight Tangent Port Aprons (guarantees 0.000-stud flush square port boundaries!)
	-- South Port Apron: X in [-80, 0] (center X = -40), Z in [72, 80] (center Z = 76)
	local function addPortApron(tag: string, cf: CFrame)
		makePart({
			Name = "Asphalt_Apron_" .. tag,
			Size = Vector3.new(CONFIG.MainRoadWidth, CONFIG.RoadThickness, lead),
			CFrame = cf * CFrame.new(0, roadCenterY, 0),
			Color = CONFIG.Colors.RoadAsphalt,
			Material = CONFIG.Materials.Road,
			Parent = m,
		})
		for _, side in ipairs({ -1, 1 }) do
			makePart({
				Name = string.format("Sidewalk_Apron_%s_%s", tag, if side == -1 then "L" else "R"),
				Size = Vector3.new(CONFIG.SidewalkWidth, sidewalkThickness, lead),
				CFrame = cf * CFrame.new(side * 36, sidewalkCenterY, 0),
				Color = CONFIG.Colors.Sidewalk,
				Material = CONFIG.Materials.Sidewalk,
				Parent = m,
			})
			makePart({
				Name = string.format("LaneLine_Apron_%s_%s", tag, if side == -1 then "L" else "R"),
				Size = Vector3.new(CONFIG.LaneLineWidth, CONFIG.MarkingThickness, lead),
				CFrame = cf * CFrame.new(side * CONFIG.LaneLineOffset, markingCenterY, 0),
				Color = CONFIG.Colors.RoadMarking,
				Material = CONFIG.Materials.Marking,
				CanCollide = false,
				Parent = m,
			})
		end
		makePart({
			Name = "Median_Apron_" .. tag,
			Size = Vector3.new(CONFIG.MainMedianWidth, CONFIG.CurbHeight, lead),
			CFrame = cf * CFrame.new(0, medianCenterY, 0),
			Color = CONFIG.Colors.Median,
			Material = CONFIG.Materials.Concrete,
			Parent = m,
		})
		makePart({
			Name = "MedianGrass_Apron_" .. tag,
			Size = Vector3.new(CONFIG.MainMedianWidth - 2, CONFIG.MedianGrassHeight, lead),
			CFrame = cf * CFrame.new(0, medianGrassCenterY, 0),
			Color = CONFIG.Colors.MedianGrass,
			Material = CONFIG.Materials.Grass,
			Parent = m,
		})
	end

	-- South port apron: local +Z aligns with world +Z
	addPortApron("S", CFrame.new(-40, 0, halfC - lead / 2))
	-- East port apron: rotated +90 deg so local +Z points West (-X) and local -Z points East (+X)
	addPortApron("E", CFrame.new(halfC - lead / 2, 0, -40) * CFrame.Angles(0, math.rad(90), 0))

	-- 2B. Smooth 90-degree Arc Segments (angle sweeps from pi [West/-X] to 1.5*pi [North/-Z])
	local nSegs = CONFIG.CurveSegments
	local dTheta = (math.pi / 2) / nSegs
	local halfD = dTheta / 2
	local tanHalf = math.tan(halfD)

	-- Helper to place one radial ring segment with tiny alternating Y offset (0.002 studs) to guarantee ZERO Z-fighting
	local function addArcBand(
		namePrefix: string,
		segIdx: number,
		thetaMid: number,
		rIn: number,
		rOut: number,
		yCenter: number,
		thickness: number,
		color: Color3,
		material: Enum.Material,
		canCollide: boolean
	)
		local rMid = (rIn + rOut) / 2
		local radialW = rOut - rIn
		-- Outer-radius tangent length closes all outer seams cleanly with zero wedge gap
		local segLen = 2 * rOut * tanHalf + 0.04
		-- Micro-stagger alternating segments by 0.002 studs (0.5mm) so overlapping inner corners never Z-fight
		local yJitter = if (segIdx % 2 == 0) then -0.002 else -0.004

		-- Point on arc at thetaMid: X = cx + rMid*cos(t), Z = cz + rMid*sin(t)
		local px = cx + rMid * math.cos(thetaMid)
		local pz = cz + rMid * math.sin(thetaMid)
		-- Radial outward unit vector = (cos(t), 0, sin(t))
		-- Tangential forward unit vector (increasing t from pi to 1.5pi) = (-sin(t), 0, cos(t))
		local rightVec = Vector3.new(math.cos(thetaMid), 0, math.sin(thetaMid))
		local upVec = Vector3.new(0, 1, 0)
		local backVec = rightVec:Cross(upVec) -- Wait: CFrame.fromMatrix(pos, X, Y, Z) uses X=right, Y=up, Z=back
		local cf = CFrame.fromMatrix(Vector3.new(px, yCenter + yJitter, pz), rightVec, upVec, backVec)

		makePart({
			Name = string.format("%s_%02d", namePrefix, segIdx),
			Size = Vector3.new(radialW, thickness, segLen),
			CFrame = cf,
			Color = color,
			Material = material,
			CanCollide = canCollide,
			Parent = m,
		})
	end

	for i = 1, nSegs do
		local thetaMid = math.pi + (i - 0.5) * dTheta
		-- Road Asphalt [80, 144]
		addArcBand("Asphalt_Arc", i, thetaMid, rCenter - 32, rCenter + 32, roadCenterY, CONFIG.RoadThickness, CONFIG.Colors.RoadAsphalt, CONFIG.Materials.Road, true)
		-- Inner Sidewalk [72, 80] & Outer Sidewalk [144, 152]
		addArcBand("Sidewalk_In", i, thetaMid, rCenter - 40, rCenter - 32, sidewalkCenterY, sidewalkThickness, CONFIG.Colors.Sidewalk, CONFIG.Materials.Sidewalk, true)
		addArcBand("Sidewalk_Out", i, thetaMid, rCenter + 32, rCenter + 40, sidewalkCenterY, sidewalkThickness, CONFIG.Colors.Sidewalk, CONFIG.Materials.Sidewalk, true)
		-- Median Curb [108, 116] & Median Grass [109, 115]
		addArcBand("Median_Arc", i, thetaMid, rCenter - 4, rCenter + 4, medianCenterY, CONFIG.CurbHeight, CONFIG.Colors.Median, CONFIG.Materials.Concrete, true)
		addArcBand("MedianGrass_Arc", i, thetaMid, rCenter - 3, rCenter + 3, medianGrassCenterY, CONFIG.MedianGrassHeight, CONFIG.Colors.MedianGrass, CONFIG.Materials.Grass, true)
		-- Inner & Outer Lane Lines (R = 94 and R = 130)
		addArcBand("LaneLine_In", i, thetaMid, rCenter - CONFIG.LaneLineOffset - CONFIG.LaneLineWidth / 2, rCenter - CONFIG.LaneLineOffset + CONFIG.LaneLineWidth / 2, markingCenterY, CONFIG.MarkingThickness, CONFIG.Colors.RoadMarking, CONFIG.Materials.Marking, false)
		addArcBand("LaneLine_Out", i, thetaMid, rCenter + CONFIG.LaneLineOffset - CONFIG.LaneLineWidth / 2, rCenter + CONFIG.LaneLineOffset + CONFIG.LaneLineWidth / 2, markingCenterY, CONFIG.MarkingThickness, CONFIG.Colors.RoadMarking, CONFIG.Materials.Marking, false)
	end

	return m
end

-- ============================================================================
-- 3. T-JUNCTION PREFAB (80 x 80, Open Ports: N, S, E; Closed W Sidewalk; 3 Crosswalks)
-- ============================================================================
local function buildTJunction(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_RoadPack_TJunction_01", parent)
	local L = CONFIG.TileSize -- 80
	local sw = CONFIG.SidewalkWidth -- 8

	-- Split Asphalt (Zero overlap with sidewalks!)
	-- Main N-S roadway: X in [-32, +32], Z in [-40, +40]
	makePart({
		Name = "Asphalt_MainNS",
		Size = Vector3.new(CONFIG.MainRoadWidth, CONFIG.RoadThickness, L),
		CFrame = CFrame.new(0, roadCenterY, 0),
		Color = CONFIG.Colors.RoadAsphalt,
		Material = CONFIG.Materials.Road,
		Parent = m,
	})
	-- East opening wing: X in [+32, +40], Z in [-32, +32]
	makePart({
		Name = "Asphalt_WingE",
		Size = Vector3.new(sw, CONFIG.RoadThickness, CONFIG.MainRoadWidth),
		CFrame = CFrame.new(36, roadCenterY, 0),
		Color = CONFIG.Colors.RoadAsphalt,
		Material = CONFIG.Materials.Road,
		Parent = m,
	})

	-- Continuous West Sidewalk (8 x 80)
	makePart({
		Name = "Sidewalk_W",
		Size = Vector3.new(sw, sidewalkThickness, L),
		CFrame = CFrame.new(-36, sidewalkCenterY, 0),
		Color = CONFIG.Colors.Sidewalk,
		Material = CONFIG.Materials.Sidewalk,
		Parent = m,
	})
	-- NE & SE Corner Sidewalks (8 x 8 each)
	for _, zSign in ipairs({ -1, 1 }) do
		makePart({
			Name = if zSign == -1 then "Sidewalk_CornerNE" else "Sidewalk_CornerSE",
			Size = Vector3.new(sw, sidewalkThickness, sw),
			CFrame = CFrame.new(36, sidewalkCenterY, zSign * 36),
			Color = CONFIG.Colors.Sidewalk,
			Material = CONFIG.Materials.Sidewalk,
			Parent = m,
		})
	end

	-- Crosswalks + Stop Bars + Lane Alignment Stubs on all 3 Open Arms (N, S, E)
	addJunctionArmMarkings(m, "N")
	addJunctionArmMarkings(m, "S")
	addJunctionArmMarkings(m, "E")

	return m
end

-- ============================================================================
-- 4. 4-WAY INTERSECTION PREFAB (80 x 80, Open Ports: N, S, E, W; 4 Crosswalks)
-- ============================================================================
local function buildIntersection4(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_RoadPack_Intersection4_01", parent)
	local L = CONFIG.TileSize -- 80
	local sw = CONFIG.SidewalkWidth -- 8

	-- Split Asphalt (Zero overlap with the 4 corner sidewalks!)
	makePart({
		Name = "Asphalt_MainNS",
		Size = Vector3.new(CONFIG.MainRoadWidth, CONFIG.RoadThickness, L),
		CFrame = CFrame.new(0, roadCenterY, 0),
		Color = CONFIG.Colors.RoadAsphalt,
		Material = CONFIG.Materials.Road,
		Parent = m,
	})
	for _, xSign in ipairs({ -1, 1 }) do
		makePart({
			Name = if xSign == -1 then "Asphalt_WingW" else "Asphalt_WingE",
			Size = Vector3.new(sw, CONFIG.RoadThickness, CONFIG.MainRoadWidth),
			CFrame = CFrame.new(xSign * 36, roadCenterY, 0),
			Color = CONFIG.Colors.RoadAsphalt,
			Material = CONFIG.Materials.Road,
			Parent = m,
		})
	end

	-- 4 Corner Sidewalks (8 x 8 each at NW, NE, SW, SE)
	for _, xSign in ipairs({ -1, 1 }) do
		for _, zSign in ipairs({ -1, 1 }) do
			local tag = (if zSign == -1 then "N" else "S") .. (if xSign == -1 then "W" else "E")
			makePart({
				Name = "Sidewalk_Corner" .. tag,
				Size = Vector3.new(sw, sidewalkThickness, sw),
				CFrame = CFrame.new(xSign * 36, sidewalkCenterY, zSign * 36),
				Color = CONFIG.Colors.Sidewalk,
				Material = CONFIG.Materials.Sidewalk,
				Parent = m,
			})
		end
	end

	-- Crosswalks + Stop Bars + Lane Alignment Stubs on all 4 Open Arms (N, S, E, W)
	addJunctionArmMarkings(m, "N")
	addJunctionArmMarkings(m, "S")
	addJunctionArmMarkings(m, "E")
	addJunctionArmMarkings(m, "W")

	return m
end

-- ============================================================================
-- GENERATE WORKSPACE.BCF_MODULAR_ROAD_PACK (Clean Replace on Re-run)
-- ============================================================================
local recordingId: string? = nil
local okRec, recRes = pcall(function()
	return ChangeHistoryService:TryBeginRecording("Generate_BCF_Modular_Road_Pack")
end)
if okRec then
	recordingId = recRes
end

local existingRoot = workspace:FindFirstChild(CONFIG.RootName)
if existingRoot then
	existingRoot:Destroy()
end

local root = makeFolder(CONFIG.RootName, workspace)
local fPrefabs = makeFolder("01_Prefabs", root)
local fTestStrip = makeFolder("02_Snap_Test_Strip", root)

-- Build the 4 Master Prefabs and place them cleanly east of the city (X > 600)
local prefabStraight = buildStraight(fPrefabs)
prefabStraight:PivotTo(CFrame.new(CONFIG.PrefabShowcaseX, 0, -240))
addPrefabLabel(prefabStraight.PrimaryPart :: BasePart, "STRAIGHT (80x80)\nBCF_RoadPack_Straight_01")

local prefabTJunction = buildTJunction(fPrefabs)
prefabTJunction:PivotTo(CFrame.new(CONFIG.PrefabShowcaseX, 0, -120))
addPrefabLabel(prefabTJunction.PrimaryPart :: BasePart, "T-JUNCTION (80x80)\nBCF_RoadPack_TJunction_01")

local prefabIntersection4 = buildIntersection4(fPrefabs)
prefabIntersection4:PivotTo(CFrame.new(CONFIG.PrefabShowcaseX, 0, 0))
addPrefabLabel(prefabIntersection4.PrimaryPart :: BasePart, "4-WAY INTERSECTION (80x80)\nBCF_RoadPack_Intersection4_01")

local prefabCurve90 = buildCurve90(fPrefabs)
prefabCurve90:PivotTo(CFrame.new(CONFIG.PrefabShowcaseX + 40, 0, 160))
addPrefabLabel(prefabCurve90.PrimaryPart :: BasePart, "CURVE 90 DEG (160x160)\nBCF_RoadPack_Curve90_01")

-- ============================================================================
-- 02_SNAP_TEST_STRIP: Closed 5x5 Modular Circuit Testing All 4 Pieces & All 4 Rotations
-- ============================================================================
-- Grid helper: tile (gx, gz) sits at (TestStripOriginX + gx*80, 0, TestStripOriginZ + gz*80)
-- 2x2 Curve90 uses half-integer grid centers (0.5, 0.5), (3.5, 0.5), (0.5, 3.5), (3.5, 3.5)
local testCounter = 0
local function placeClone(prefab: Model, labelKind: string, gx: number, gz: number, rotDeg: number)
	testCounter += 1
	local clone = prefab:Clone()
	-- Remove showcase BillboardGui from test clones to keep the test track clean
	local pivot = clone.PrimaryPart
	if pivot then
		local lbl = pivot:FindFirstChild("PrefabLabel")
		if lbl then
			lbl:Destroy()
		end
	end
	clone.Name = string.format("%s_RoadTest_%s_%02d", CONFIG.Prefix, labelKind, testCounter)
	local wx = CONFIG.TestStripOriginX + gx * CONFIG.TileSize
	local wz = CONFIG.TestStripOriginZ + gz * CONFIG.TileSize
	clone.Parent = fTestStrip
	clone:PivotTo(CFrame.new(wx, 0, wz) * CFrame.Angles(0, math.rad(rotDeg), 0))
end

-- 4 Corner Curves (all 4 rotations: 0, 90, 180, 270)
placeClone(prefabCurve90, "Curve90", 0.5, 0.5, 0)     -- NW Corner (Ports S & E)
placeClone(prefabCurve90, "Curve90", 3.5, 0.5, 270)   -- NE Corner (Ports W & S)
placeClone(prefabCurve90, "Curve90", 0.5, 3.5, 90)    -- SW Corner (Ports N & E)
placeClone(prefabCurve90, "Curve90", 3.5, 3.5, 180)   -- SE Corner (Ports N & W)

-- 4 Edge T-Junctions (all 4 rotations: 0, 90, 180, 270)
placeClone(prefabTJunction, "TJunction", 0, 2, 0)     -- West Edge (Ports N, S, E)
placeClone(prefabTJunction, "TJunction", 2, 0, 270)   -- North Edge (Ports W, E, S)
placeClone(prefabTJunction, "TJunction", 4, 2, 180)   -- East Edge (Ports N, S, W)
placeClone(prefabTJunction, "TJunction", 2, 4, 90)    -- South Edge (Ports W, E, N)

-- 4 Inner Straight Connectors (all 4 rotations: 0, 90, 180, 270)
placeClone(prefabStraight, "Straight", 2, 1, 0)       -- North Arm (N-S)
placeClone(prefabStraight, "Straight", 2, 3, 180)     -- South Arm (N-S)
placeClone(prefabStraight, "Straight", 1, 2, 90)      -- West Arm (E-W)
placeClone(prefabStraight, "Straight", 3, 2, 270)     -- East Arm (E-W)

-- 1 Center 4-Way Intersection
placeClone(prefabIntersection4, "Intersection4", 2, 2, 0)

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

local pStraight = countParts(prefabStraight)
local pCurve90 = countParts(prefabCurve90)
local pTJunc = countParts(prefabTJunction)
local pInter4 = countParts(prefabIntersection4)
local pPrefabsTotal = countParts(fPrefabs)
local pTestTotal = countParts(fTestStrip)
local pGrandTotal = countParts(root)

print("============================================================")
print("[BCF] Modular Main Road Pack Generated")
print("============================================================")
print(string.format("Root : Workspace.%s", CONFIG.RootName))
print("01_Prefabs (Master Pieces, X >= 640):")
print(string.format("  - %-32s : %d parts (80x80)", prefabStraight.Name, pStraight))
print(string.format("  - %-32s : %d parts (160x160)", prefabCurve90.Name, pCurve90))
print(string.format("  - %-32s : %d parts (80x80)", prefabTJunction.Name, pTJunc))
print(string.format("  - %-32s : %d parts (80x80)", prefabIntersection4.Name, pInter4))
print(string.format("  Subtotal 01_Prefabs              : %d parts", pPrefabsTotal))
print(string.format("02_Snap_Test_Strip (13 pieces, X in [880, 1280]) : %d parts", pTestTotal))
print(string.format("Grand Total Parts                  : %d parts", pGrandTotal))
print("============================================================")
