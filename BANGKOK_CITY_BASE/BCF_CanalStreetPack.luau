--!strict
--[[
================================================================================
  BANGKOK CITY FOUNDATION (BCF) - Modular Canal & Street Pack Generator
  Target: Roblox Studio Command Bar (Place: แผนผังเมืองกรุงเทพฯ)
  Root Container: Workspace.BCF_Canal_Street_Pack
  Placement: South outside city (Z > 600) — does NOT touch city, road, or building packs

  [WARNING / คำเตือนสำคัญ]
  - การรันสคริปต์นี้ซ้ำจะลบและสร้างโฟลเดอร์ "Workspace.BCF_Canal_Street_Pack" ใหม่ทั้งหมด
  - งานที่แก้ด้วยมือภายใน "Workspace.BCF_Canal_Street_Pack" จะหายถาวรเมื่อรันซ้ำ
  - สคริปต์นี้จะไม่แตะต้อง BANGKOK_CITY_BASE, BCF_Modular_Road_Pack, BCF_Modular_Building_Pack,
    Baseplate หรือ SpawnLocation
================================================================================
]]

local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- ============================================================================
-- CONFIGURATION TABLE (Matched 1:1 with BCF_CityBlockout.luau standards)
-- ============================================================================
local CONFIG = {
	RootName = "BCF_Canal_Street_Pack",
	Prefix = "BCF",

	-- Canal Standard Scale (Matched with BCF_CityBlockout.luau)
	CanalSegmentLength = 80,   -- ชิ้นคลองยาว 80 studs ต่อกันได้พอดี
	CanalWidth = 32,           -- คลองกว้าง 32 (X in [-16, +16])
	CanalDepth = 8,            -- ลึก 8 (Y = 0 ถึง -8)
	CanalBedThickness = 2,     -- ก้นคลองคอนกรีต Y = -10 ถึง -8
	CanalWallThickness = 2,    -- ผนังตลิ่งหนาข้างละ 2 (X in [-18, -16] และ [+16, +18])
	CanalWaterSurfaceY = -2,   -- ผิวน้ำที่ Y = -2 (ลึกจากผิวน้ำ 6 studs)
	WalkwayWidth = 8,          -- ทางเดินริมน้ำกว้างข้างละ 8 (X in [-24, -16] และ [+16, +24])

	-- Road / Bridge / Sidewalk Levels (Zero Z-Fighting)
	RoadSurfaceY = 0,
	RoadThickness = 0.5,
	CurbHeight = 0.5,          -- ทางเท้า TopY = +0.5
	BridgeRoadWidth = 28,      -- สะพานมาตรฐานถนนรองกว้าง 28 + ทางเท้าข้างละ 4 = 36
	BridgeSidewalkWidth = 4,

	-- Placement South Outside City (City ends at Z = +512; ALL pieces here have Z > 600 & Z < 1024)
	CanalPrefabsZ = 680,       -- 80-stud prefabs span Z in [640, 720]
	StreetPrefabsZ = 816,      -- Street props showcase row at Z = 816
	SnapTestX = 120,           -- 3-segment 240-stud assembled canal test at X = +120, Z in [640, 880]
	SnapTestStartZ = 680,      -- Centers at 680, 760, 840

	-- Colors (Exact match with BCF_CityBlockout.luau + Bangkok street accents)
	Colors = {
		CanalWall = Color3.fromRGB(134, 132, 124),
		CanalBed = Color3.fromRGB(76, 82, 72),
		CanalWater = Color3.fromRGB(48, 104, 102),
		CanalWalkway = Color3.fromRGB(176, 170, 156),
		Sidewalk = Color3.fromRGB(186, 184, 176),
		BridgeDeck = Color3.fromRGB(62, 65, 72),
		BridgeGirder = Color3.fromRGB(145, 143, 138),
		BridgeRail = Color3.fromRGB(196, 196, 190),
		RoadYellowLine = Color3.fromRGB(224, 178, 54),
		DrainConcrete = Color3.fromRGB(118, 118, 112),
		DrainBore = Color3.fromRGB(28, 30, 34),
		SteelDark = Color3.fromRGB(62, 68, 76),
		LampPole = Color3.fromRGB(92, 96, 104),
		LampHead = Color3.fromRGB(245, 228, 176),
		Wood = Color3.fromRGB(148, 112, 76),
		BusBlue = Color3.fromRGB(36, 86, 156),
		ShopAccent = Color3.fromRGB(194, 144, 102),
		Glass = Color3.fromRGB(138, 178, 198),
		BinGreen = Color3.fromRGB(68, 154, 78),
		BinYellow = Color3.fromRGB(224, 184, 52),
		BinBlue = Color3.fromRGB(58, 124, 194),
	},

	Materials = {
		Road = Enum.Material.Asphalt,
		Sidewalk = Enum.Material.Concrete,
		Concrete = Enum.Material.Concrete,
		Water = Enum.Material.Glass,
		Metal = Enum.Material.Metal,
		Wood = Enum.Material.WoodPlanks,
		Plastic = Enum.Material.SmoothPlastic,
		Glass = Enum.Material.Glass,
		Neon = Enum.Material.Neon,
	},
}

-- ============================================================================
-- HELPERS
-- ============================================================================
local roadCenterY = CONFIG.RoadSurfaceY - CONFIG.RoadThickness / 2 -- -0.25
local walkThickness = CONFIG.RoadThickness + CONFIG.CurbHeight -- 1.0
local walkCenterY = CONFIG.RoadSurfaceY + CONFIG.CurbHeight - walkThickness / 2 -- 0.0 (Y = -0.5..+0.5)
local halfCanal = CONFIG.CanalWidth / 2 -- 16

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
		Transparency = 1,
		Parent = m,
	})
	m.PrimaryPart = pivot
	return m, pivot
end

local function addPrefabLabel(adornPart: BasePart, text: string, yOffset: number, scaleW: number?, scaleH: number?)
	local bb = Instance.new("BillboardGui")
	bb.Name = "PackLabel"
	bb.Size = UDim2.fromScale(scaleW or 26, scaleH or 7)
	bb.StudsOffset = Vector3.new(0, yOffset, 0)
	bb.MaxDistance = 750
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

local function addSurfaceSign(part: BasePart, face: Enum.NormalId, bgColor: Color3, textColor: Color3, text: string)
	local sg = Instance.new("SurfaceGui")
	sg.Name = "SignFace_" .. face.Name
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.Parent = part

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = bgColor
	bg.BorderSizePixel = 0
	bg.Parent = sg

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -12, 1, -8)
	lbl.Position = UDim2.fromOffset(6, 4)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = textColor
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Parent = bg
end

-- ============================================================================
-- 01_CANAL_PREFABS (4 Master Canal Models — Length 80, Width 32, Depth 8)
-- ============================================================================

-- 1) CANAL BANK / EMBANKMENT (80 long, 32 channel + 2+2 retaining walls, Depth 8)
local function buildCanalBank(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_CanalPack_Bank_01", parent)
	local L = CONFIG.CanalSegmentLength -- 80
	local W = CONFIG.CanalWidth -- 32
	local D = CONFIG.CanalDepth -- 8
	local wallT = CONFIG.CanalWallThickness -- 2

	-- Concrete Canal Bed (Y = -10..-8)
	makePart({
		Name = "Canal_Bed",
		Size = Vector3.new(W + wallT * 2, CONFIG.CanalBedThickness, L),
		CFrame = CFrame.new(0, -D - CONFIG.CanalBedThickness / 2, 0),
		Color = CONFIG.Colors.CanalBed,
		Material = CONFIG.Materials.Concrete,
		Parent = m,
	})

	-- Translucent Canal Water (Y = -8..-2, CanCollide = false)
	local waterH = D + CONFIG.CanalWaterSurfaceY -- 6.0
	makePart({
		Name = "Canal_Water",
		Size = Vector3.new(W, waterH, L),
		CFrame = CFrame.new(0, -D + waterH / 2, 0),
		Color = CONFIG.Colors.CanalWater,
		Material = CONFIG.Materials.Water,
		Transparency = 0.35,
		CanCollide = false,
		Parent = m,
	})

	-- West & East Retaining Walls (Y = -8..-0.5, flush beneath Walkways & Bridges with ZERO overlap!)
	local wallH = D - CONFIG.RoadThickness -- 7.5
	local wallY = -D + wallH / 2 -- -4.25
	for _, side in ipairs({ -1, 1 }) do
		makePart({
			Name = if side == -1 then "BankWall_W" else "BankWall_E",
			Size = Vector3.new(wallT, wallH, L),
			CFrame = CFrame.new(side * (halfCanal + wallT / 2), wallY, 0),
			Color = CONFIG.Colors.CanalWall,
			Material = CONFIG.Materials.Concrete,
			Parent = m,
		})
		-- Submerged concrete footing toe inside canal floor corner
		makePart({
			Name = if side == -1 then "BankFooting_W" else "BankFooting_E",
			Size = Vector3.new(1.0, 1.0, L),
			CFrame = CFrame.new(side * (halfCanal - 0.5), -D + 0.5, 0),
			Color = CONFIG.Colors.CanalBed,
			Material = CONFIG.Materials.Concrete,
			Parent = m,
		})
	end

	return m
end

-- 2) WATERFRONT WALKWAY (Width 8 on BOTH banks, Length 80, drops seamlessly onto Bank_01!)
local function buildCanalWalkway(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_CanalPack_Walkway_01", parent)
	local L = CONFIG.CanalSegmentLength -- 80
	local ww = CONFIG.WalkwayWidth -- 8
	local postZOffsets = { -38, -19, 0, 19, 38 }

	for _, side in ipairs({ -1, 1 }) do
		local tag = if side == -1 then "W" else "E"
		local walkX = side * (halfCanal + ww / 2) -- ±20 (spans [16, 24])
		local railX = side * (halfCanal + 0.6)    -- ±16.6 (along canal edge)

		-- Main 8-stud Walkway Deck (Y = -0.5..+0.5)
		makePart({
			Name = "WalkwayDeck_" .. tag,
			Size = Vector3.new(ww, walkThickness, L),
			CFrame = CFrame.new(walkX, walkCenterY, 0),
			Color = CONFIG.Colors.CanalWalkway,
			Material = CONFIG.Materials.Sidewalk,
			Parent = m,
		})

		-- Low concrete edge curb along canal side (Y = +0.5..+0.9)
		makePart({
			Name = "WalkwayCurb_" .. tag,
			Size = Vector3.new(0.8, 0.4, L),
			CFrame = CFrame.new(side * (halfCanal + 0.4), 0.7, 0),
			Color = CONFIG.Colors.BridgeRail,
			Material = CONFIG.Materials.Concrete,
			Parent = m,
		})

		-- Continuous Steel Top & Mid Safety Rails (Full 80 studs so consecutive segments join cleanly!)
		makePart({
			Name = "TopRail_" .. tag,
			Size = Vector3.new(0.25, 0.25, L),
			CFrame = CFrame.new(railX, 3.4, 0),
			Color = CONFIG.Colors.SteelDark,
			Material = CONFIG.Materials.Metal,
			Parent = m,
		})
		makePart({
			Name = "MidRail_" .. tag,
			Size = Vector3.new(0.2, 0.2, L),
			CFrame = CFrame.new(railX, 2.1, 0),
			Color = CONFIG.Colors.SteelDark,
			Material = CONFIG.Materials.Metal,
			Parent = m,
		})

		-- Evenly spaced Railing Posts (strictly inside [-40, +40])
		for i, pz in ipairs(postZOffsets) do
			makePart({
				Name = string.format("RailPost_%s_%02d", tag, i),
				Size = Vector3.new(0.35, 2.7, 0.35),
				CFrame = CFrame.new(railX, 2.25, pz),
				Color = CONFIG.Colors.SteelDark,
				Material = CONFIG.Materials.Metal,
				Parent = m,
			})
		end
	end

	return m
end

-- 3) CANAL BRIDGE MODULE (80-stud Canal Tile Footprint: Spans 32 Canal + 8+8 Approaches, Open Walkway Transitions!)
local function buildCanalBridge(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_CanalPack_Bridge_01", parent)
	local L = CONFIG.CanalSegmentLength -- 80
	local W = CONFIG.CanalWidth -- 32
	local ww = CONFIG.WalkwayWidth -- 8
	local roadW = CONFIG.BridgeRoadWidth -- 28 (Z in [-14, +14])
	local bWalkW = CONFIG.BridgeSidewalkWidth -- 4 (Z in [-18, -14] and [+14, +18])
	local bridgeHalfZ = roadW / 2 + bWalkW -- 18
	local totalX = W + ww * 2 -- 48

	-- Roadway Deck across Canal + Bank Approaches (Full X = 48 at TopY = 0.0)
	makePart({
		Name = "Bridge_RoadDeck",
		Size = Vector3.new(totalX, CONFIG.RoadThickness, roadW),
		CFrame = CFrame.new(0, roadCenterY, 0),
		Color = CONFIG.Colors.BridgeDeck,
		Material = CONFIG.Materials.Road,
		Parent = m,
	})
	-- Yellow Centerline (Zero Z-fighting at Y = +0.025)
	makePart({
		Name = "Bridge_CenterLine",
		Size = Vector3.new(totalX - 2, 0.05, 0.4),
		CFrame = CFrame.new(0, 0.025, 0),
		Color = CONFIG.Colors.RoadYellowLine,
		Material = CONFIG.Materials.Plastic,
		CanCollide = false,
		Parent = m,
	})

	-- Structural Under-Deck Girder (Y = -1.5..-0.5, clears water at Y = -2.0 cleanly!)
	makePart({
		Name = "Bridge_Girder",
		Size = Vector3.new(W + 4, 1.0, roadW + bWalkW * 2),
		CFrame = CFrame.new(0, -1.0, 0),
		Color = CONFIG.Colors.BridgeGirder,
		Material = CONFIG.Materials.Concrete,
		Parent = m,
	})

	-- North & South Pedestrian Bridge Sidewalks (X = 48) + Safety Railings over Canal Span ONLY (X = 32)
	for _, zSide in ipairs({ -1, 1 }) do
		local zTag = if zSide == -1 then "N" else "S"
		makePart({
			Name = "Bridge_Sidewalk_" .. zTag,
			Size = Vector3.new(totalX, walkThickness, bWalkW),
			CFrame = CFrame.new(0, walkCenterY, zSide * (roadW / 2 + bWalkW / 2)),
			Color = CONFIG.Colors.Sidewalk,
			Material = CONFIG.Materials.Sidewalk,
			Parent = m,
		})
		-- Concrete Parapet Rail strictly over the 32-stud canal water -> pedestrian entry from canal walkways stays 100% OPEN!
		makePart({
			Name = "Bridge_Parapet_" .. zTag,
			Size = Vector3.new(W, 3.0, 0.8),
			CFrame = CFrame.new(0, 2.0, zSide * (bridgeHalfZ - 0.4)),
			Color = CONFIG.Colors.BridgeRail,
			Material = CONFIG.Materials.Concrete,
			Parent = m,
		})
	end

	-- North & South Bank Walkway Transitions (Z in [-40, -18] and [+18, +40], length = 22 studs)
	-- Matches Walkway_01 profile seamlessly at Z = ±40!
	local stubLen = L / 2 - bridgeHalfZ -- 40 - 18 = 22
	for _, xSide in ipairs({ -1, 1 }) do
		local xTag = if xSide == -1 then "W" else "E"
		local walkX = xSide * (halfCanal + ww / 2) -- ±20
		local railX = xSide * (halfCanal + 0.6)    -- ±16.6

		for _, zSide in ipairs({ -1, 1 }) do
			local zTag = if zSide == -1 then "N" else "S"
			local stubMidZ = zSide * (bridgeHalfZ + stubLen / 2) -- ±29

			makePart({
				Name = string.format("WalkStub_%s_%s", xTag, zTag),
				Size = Vector3.new(ww, walkThickness, stubLen),
				CFrame = CFrame.new(walkX, walkCenterY, stubMidZ),
				Color = CONFIG.Colors.CanalWalkway,
				Material = CONFIG.Materials.Sidewalk,
				Parent = m,
			})
			makePart({
				Name = string.format("CurbStub_%s_%s", xTag, zTag),
				Size = Vector3.new(0.8, 0.4, stubLen),
				CFrame = CFrame.new(xSide * (halfCanal + 0.4), 0.7, stubMidZ),
				Color = CONFIG.Colors.BridgeRail,
				Material = CONFIG.Materials.Concrete,
				Parent = m,
			})
			makePart({
				Name = string.format("TopRailStub_%s_%s", xTag, zTag),
				Size = Vector3.new(0.25, 0.25, stubLen),
				CFrame = CFrame.new(railX, 3.4, stubMidZ),
				Color = CONFIG.Colors.SteelDark,
				Material = CONFIG.Materials.Metal,
				Parent = m,
			})
			makePart({
				Name = string.format("MidRailStub_%s_%s", xTag, zTag),
				Size = Vector3.new(0.2, 0.2, stubLen),
				CFrame = CFrame.new(railX, 2.1, stubMidZ),
				Color = CONFIG.Colors.SteelDark,
				Material = CONFIG.Materials.Metal,
				Parent = m,
			})
			makePart({
				Name = string.format("PostStub_%s_%s", xTag, zTag),
				Size = Vector3.new(0.35, 2.7, 0.35),
				CFrame = CFrame.new(railX, 2.25, zSide * (bridgeHalfZ + 1.0)),
				Color = CONFIG.Colors.SteelDark,
				Material = CONFIG.Materials.Metal,
				Parent = m,
			})
		end
	end

	return m
end

-- 4) DRAINAGE OUTFALL PIPE (ท่อระบายน้ำริมตลิ่ง — Mounts flush on canal wall at Y = 0, outfall at Y = -2.2)
local function buildDrainPipe(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_CanalPack_DrainPipe_01", parent)
	-- Local convention: X = 0 sits flush against canal wall inner face; +X projects into the canal water!
	local pipeY = -2.2

	-- Concrete Retaining Headwall Plate (mounted flush on canal wall face)
	makePart({
		Name = "Drain_Headwall",
		Size = Vector3.new(0.8, 4.6, 5.6),
		CFrame = CFrame.new(0.4, pipeY, 0),
		Color = CONFIG.Colors.DrainConcrete,
		Material = CONFIG.Materials.Concrete,
		Parent = m,
	})
	-- Top concrete lintel hood above pipe
	makePart({
		Name = "Drain_Hood",
		Size = Vector3.new(1.8, 0.5, 5.6),
		CFrame = CFrame.new(0.9, pipeY + 2.05, 0),
		Color = CONFIG.Colors.DrainConcrete,
		Material = CONFIG.Materials.Concrete,
		Parent = m,
	})
	-- Outer Reinforced Concrete Cylinder Pipe (Cylinder axis is local X!)
	makePart({
		Name = "Drain_PipeOuter",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2.2, 3.2, 3.2),
		CFrame = CFrame.new(1.1, pipeY, 0),
		Color = CONFIG.Colors.DrainConcrete,
		Material = CONFIG.Materials.Concrete,
		Parent = m,
	})
	-- Dark Inner Bore
	makePart({
		Name = "Drain_PipeBore",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2.26, 2.3, 2.3),
		CFrame = CFrame.new(1.12, pipeY, 0),
		Color = CONFIG.Colors.DrainBore,
		Material = CONFIG.Materials.Concrete,
		Parent = m,
	})
	-- 3 Vertical Steel Trash Grate Bars across outfall mouth
	for i, gz in ipairs({ -0.65, 0, 0.65 }) do
		makePart({
			Name = string.format("Drain_Grate_%02d", i),
			Size = Vector3.new(0.18, 2.3, 0.18),
			CFrame = CFrame.new(2.15, pipeY, gz),
			Color = CONFIG.Colors.SteelDark,
			Material = CONFIG.Materials.Metal,
			Parent = m,
		})
	end

	return m
end

-- ============================================================================
-- 02_STREET_PREFABS (5 Standalone Street Prop Models — Base at Local Y = 0)
-- ============================================================================

-- 1) STREET LAMP (เสาไฟ — Height 20 studs, arm extends toward +Z)
local function buildStreetLamp(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_StreetPack_Lamp_01", parent)

	makePart({
		Name = "Lamp_Base",
		Size = Vector3.new(1.6, 1.4, 1.6),
		CFrame = CFrame.new(0, 0.7, 0),
		Color = CONFIG.Colors.BridgeGirder,
		Material = CONFIG.Materials.Concrete,
		Parent = m,
	})
	makePart({
		Name = "Lamp_Pole",
		Size = Vector3.new(0.65, 18.6, 0.65),
		CFrame = CFrame.new(0, 1.4 + 9.3, 0),
		Color = CONFIG.Colors.LampPole,
		Material = CONFIG.Materials.Metal,
		Parent = m,
	})
	makePart({
		Name = "Lamp_Arm",
		Size = Vector3.new(0.4, 0.4, 5.2),
		CFrame = CFrame.new(0, 19.6, 2.4),
		Color = CONFIG.Colors.LampPole,
		Material = CONFIG.Materials.Metal,
		Parent = m,
	})
	makePart({
		Name = "Lamp_Housing",
		Size = Vector3.new(1.2, 0.45, 2.2),
		CFrame = CFrame.new(0, 19.55, 4.8),
		Color = CONFIG.Colors.SteelDark,
		Material = CONFIG.Materials.Metal,
		Parent = m,
	})
	makePart({
		Name = "Lamp_Light",
		Size = Vector3.new(0.9, 0.2, 1.8),
		CFrame = CFrame.new(0, 19.25, 4.8),
		Color = CONFIG.Colors.LampHead,
		Material = CONFIG.Materials.Neon,
		Parent = m,
	})

	return m
end

-- 2) SHOP SIGN (ป้ายร้าน — Twin-post illuminated Thai shophouse sidewalk sign)
local function buildShopSign(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_StreetPack_ShopSign_01", parent)

	for _, side in ipairs({ -1, 1 }) do
		makePart({
			Name = if side == -1 then "Sign_PostL" else "Sign_PostR",
			Size = Vector3.new(0.35, 11.0, 0.35),
			CFrame = CFrame.new(side * 2.3, 5.5, 0),
			Color = CONFIG.Colors.SteelDark,
			Material = CONFIG.Materials.Metal,
			Parent = m,
		})
		makePart({
			Name = if side == -1 then "Sign_FootL" else "Sign_FootR",
			Size = Vector3.new(1.0, 0.3, 1.0),
			CFrame = CFrame.new(side * 2.3, 0.15, 0),
			Color = CONFIG.Colors.SteelDark,
			Material = CONFIG.Materials.Metal,
			Parent = m,
		})
	end

	local signBox = makePart({
		Name = "Sign_LightBox",
		Size = Vector3.new(5.6, 2.8, 0.7),
		CFrame = CFrame.new(0, 9.4, 0),
		Color = CONFIG.Colors.ShopAccent,
		Material = CONFIG.Materials.Plastic,
		Parent = m,
	})
	addSurfaceSign(signBox, Enum.NormalId.Front, Color3.fromRGB(34, 42, 56), Color3.fromRGB(245, 224, 150), "ร้านค้าชุมชน\nBANGKOK SHOP")
	addSurfaceSign(signBox, Enum.NormalId.Back, Color3.fromRGB(34, 42, 56), Color3.fromRGB(245, 224, 150), "ร้านค้าชุมชน\nBANGKOK SHOP")

	-- Accent border cap
	makePart({
		Name = "Sign_TopCap",
		Size = Vector3.new(5.9, 0.25, 0.9),
		CFrame = CFrame.new(0, 10.925, 0),
		Color = CONFIG.Colors.SteelDark,
		Material = CONFIG.Materials.Metal,
		Parent = m,
	})

	return m
end

-- 3) BUS STOP SHELTER (ป้ายรถเมล์ — 16 wide x 6 deep x 10 tall; fits cleanly on 8-stud sidewalk!)
local function buildBusStop(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_StreetPack_BusStop_01", parent)
	-- Local +Z faces the street; -Z is the back wall

	-- 3 Rear Steel Columns
	for i, px in ipairs({ -6.8, 0, 6.8 }) do
		makePart({
			Name = string.format("Shelter_Col_%02d", i),
			Size = Vector3.new(0.45, 9.4, 0.45),
			CFrame = CFrame.new(px, 4.7, -2.4),
			Color = CONFIG.Colors.SteelDark,
			Material = CONFIG.Materials.Metal,
			Parent = m,
		})
	end

	-- Roof Canopy + Fascia Strip
	makePart({
		Name = "Shelter_Roof",
		Size = Vector3.new(16.0, 0.5, 6.0),
		CFrame = CFrame.new(0, 9.65, 0),
		Color = CONFIG.Colors.SteelDark,
		Material = CONFIG.Materials.Metal,
		Parent = m,
	})
	local fascia = makePart({
		Name = "Shelter_Fascia",
		Size = Vector3.new(16.0, 1.0, 0.25),
		CFrame = CFrame.new(0, 9.4, 3.125),
		Color = CONFIG.Colors.BusBlue,
		Material = CONFIG.Materials.Plastic,
		Parent = m,
	})
	addSurfaceSign(fascia, Enum.NormalId.Back, CONFIG.Colors.BusBlue, Color3.fromRGB(255, 255, 255), "ป้ายรถประจำทาง  |  BANGKOK BUS STOP")
	addSurfaceSign(fascia, Enum.NormalId.Front, CONFIG.Colors.BusBlue, Color3.fromRGB(255, 255, 255), "ป้ายรถประจำทาง  |  BANGKOK BUS STOP")

	-- Rear Glass Windbreak Panels
	for i, gx in ipairs({ -3.4, 3.4 }) do
		makePart({
			Name = string.format("Shelter_Glass_%02d", i),
			Size = Vector3.new(6.2, 6.8, 0.2),
			CFrame = CFrame.new(gx, 4.4, -2.4),
			Color = CONFIG.Colors.Glass,
			Material = CONFIG.Materials.Glass,
			Transparency = 0.45,
			Parent = m,
		})
	end

	-- Built-in Waiting Bench inside Shelter (Seat Y = 1.6)
	makePart({
		Name = "Shelter_BenchSeat",
		Size = Vector3.new(11.0, 0.35, 1.7),
		CFrame = CFrame.new(0, 1.6, -1.2),
		Color = CONFIG.Colors.Wood,
		Material = CONFIG.Materials.Wood,
		Parent = m,
	})
	for _, bx in ipairs({ -4.5, 0, 4.5 }) do
		makePart({
			Name = "Shelter_BenchLeg",
			Size = Vector3.new(0.3, 1.45, 1.4),
			CFrame = CFrame.new(bx, 0.725, -1.2),
			Color = CONFIG.Colors.SteelDark,
			Material = CONFIG.Materials.Metal,
			Parent = m,
		})
	end

	-- Roadside Bus Stop Sign Pole (spaced cleanly outside +8.0 roof edge: board left edge at +9.1)
	makePart({
		Name = "BusSign_Pole",
		Size = Vector3.new(0.35, 11.2, 0.35),
		CFrame = CFrame.new(10.2, 5.6, 2.0),
		Color = CONFIG.Colors.SteelDark,
		Material = CONFIG.Materials.Metal,
		Parent = m,
	})
	local busSign = makePart({
		Name = "BusSign_Board",
		Size = Vector3.new(2.2, 2.8, 0.3),
		CFrame = CFrame.new(10.2, 10.2, 2.0),
		Color = CONFIG.Colors.BusBlue,
		Material = CONFIG.Materials.Plastic,
		Parent = m,
	})
	addSurfaceSign(busSign, Enum.NormalId.Front, CONFIG.Colors.BusBlue, Color3.fromRGB(255, 255, 255), "BUS\nป้ายรถเมล์")
	addSurfaceSign(busSign, Enum.NormalId.Back, CONFIG.Colors.BusBlue, Color3.fromRGB(255, 255, 255), "BUS\nป้ายรถเมล์")

	return m
end

-- 4) TRASH BIN SET (ถังขยะ — Bangkok 3-Bin Sorting Station: Green / Yellow / Blue)
local function buildTrashBin(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_StreetPack_TrashBin_01", parent)

	-- Base Tray
	makePart({
		Name = "Bin_BaseTray",
		Size = Vector3.new(5.0, 0.2, 2.0),
		CFrame = CFrame.new(0, 0.1, 0),
		Color = CONFIG.Colors.SteelDark,
		Material = CONFIG.Materials.Metal,
		Parent = m,
	})

	local bins = {
		{ tag = "Organic",  x = -1.6, color = CONFIG.Colors.BinGreen },
		{ tag = "Recycle",  x = 0.0,  color = CONFIG.Colors.BinYellow },
		{ tag = "General",  x = 1.6,  color = CONFIG.Colors.BinBlue },
	}
	for _, b in ipairs(bins) do
		makePart({
			Name = "BinBody_" .. b.tag,
			Size = Vector3.new(1.35, 2.4, 1.5),
			CFrame = CFrame.new(b.x, 0.2 + 1.2, 0),
			Color = b.color,
			Material = CONFIG.Materials.Plastic,
			Parent = m,
		})
		makePart({
			Name = "BinHood_" .. b.tag,
			Size = Vector3.new(1.4, 0.65, 1.55),
			CFrame = CFrame.new(b.x, 2.6 + 0.325, 0),
			Color = CONFIG.Colors.SteelDark,
			Material = CONFIG.Materials.Metal,
			Parent = m,
		})
		makePart({
			Name = "BinSlot_" .. b.tag,
			Size = Vector3.new(0.85, 0.35, 0.15),
			CFrame = CFrame.new(b.x, 2.9, 0.78),
			Color = CONFIG.Colors.DrainBore,
			Material = CONFIG.Materials.Plastic,
			Parent = m,
		})
	end

	return m
end

-- 5) STREET BENCH (ม้านั่ง — 6.4 long x 2.4 deep, R15 seat height 1.6)
local function buildStreetBench(parent: Instance): Model
	local m, _ = createModelWithPivot(CONFIG.Prefix .. "_StreetPack_Bench_01", parent)

	-- Left & Right Steel Leg Frames + Armrests
	for _, side in ipairs({ -1, 1 }) do
		local tag = if side == -1 then "L" else "R"
		makePart({
			Name = "Bench_Leg_" .. tag,
			Size = Vector3.new(0.35, 1.5, 2.0),
			CFrame = CFrame.new(side * 2.7, 0.75, 0),
			Color = CONFIG.Colors.SteelDark,
			Material = CONFIG.Materials.Metal,
			Parent = m,
		})
		makePart({
			Name = "Bench_BackPost_" .. tag,
			Size = Vector3.new(0.3, 1.8, 0.3),
			CFrame = CFrame.new(side * 2.7, 2.35, -0.85) * CFrame.Angles(math.rad(-10), 0, 0),
			Color = CONFIG.Colors.SteelDark,
			Material = CONFIG.Materials.Metal,
			Parent = m,
		})
	end

	-- 2 Wooden Seat Planks (Y = 1.6)
	for i, sz in ipairs({ -0.35, 0.45 }) do
		makePart({
			Name = string.format("Bench_Seat_%02d", i),
			Size = Vector3.new(6.4, 0.25, 0.7),
			CFrame = CFrame.new(0, 1.625, sz),
			Color = CONFIG.Colors.Wood,
			Material = CONFIG.Materials.Wood,
			Parent = m,
		})
	end

	-- 2 Wooden Backrest Planks
	for i, by in ipairs({ 2.35, 3.0 }) do
		makePart({
			Name = string.format("Bench_Back_%02d", i),
			Size = Vector3.new(6.4, 0.5, 0.22),
			CFrame = CFrame.new(0, by, -0.85 - (i - 1) * 0.1) * CFrame.Angles(math.rad(-10), 0, 0),
			Color = CONFIG.Colors.Wood,
			Material = CONFIG.Materials.Wood,
			Parent = m,
		})
	end

	return m
end

-- ============================================================================
-- GENERATE WORKSPACE.BCF_CANAL_STREET_PACK (Clean Replace on Re-run)
-- ============================================================================
local recordingId: string? = nil
local okRec, recRes = pcall(function()
	return ChangeHistoryService:TryBeginRecording("Generate_BCF_Canal_Street_Pack")
end)
if okRec then
	recordingId = recRes
end

local existingRoot = workspace:FindFirstChild(CONFIG.RootName)
if existingRoot then
	existingRoot:Destroy()
end

local root = makeFolder(CONFIG.RootName, workspace)
local fCanalPrefabs  = makeFolder("01_Canal_Prefabs", root)
local fStreetPrefabs = makeFolder("02_Street_Prefabs", root)
local fSnapTest      = makeFolder("03_Canal_Snap_Test", root)

-- 1) Place 4 Master Canal Prefabs along X at Z = 680 (Z in [640, 720], strictly Z > 600!)
local prefBank    = buildCanalBank(fCanalPrefabs)
local prefWalkway = buildCanalWalkway(fCanalPrefabs)
local prefBridge  = buildCanalBridge(fCanalPrefabs)
local prefDrain   = buildDrainPipe(fCanalPrefabs)

prefBank:PivotTo(CFrame.new(-220, 0, CONFIG.CanalPrefabsZ))
addPrefabLabel(prefBank.PrimaryPart :: BasePart, "CANAL BANK (32x8x80)\nBCF_CanalPack_Bank_01", 10, 32, 8)

prefWalkway:PivotTo(CFrame.new(-148, 0, CONFIG.CanalPrefabsZ))
addPrefabLabel(prefWalkway.PrimaryPart :: BasePart, "WALKWAY (W=8 x L=80)\nBCF_CanalPack_Walkway_01", 10, 32, 8)

prefBridge:PivotTo(CFrame.new(-72, 0, CONFIG.CanalPrefabsZ))
addPrefabLabel(prefBridge.PrimaryPart :: BasePart, "BRIDGE (Span 32 | L=80)\nBCF_CanalPack_Bridge_01", 10, 32, 8)

prefDrain:PivotTo(CFrame.new(-20, 0, CONFIG.CanalPrefabsZ))
addPrefabLabel(prefDrain.PrimaryPart :: BasePart, "DRAIN PIPE\nBCF_CanalPack_DrainPipe_01", 7, 26, 7)

-- 2) Place 5 Master Street Prefabs on a clean Staging Sidewalk Pad at Z = 816 (strictly Z > 600!)
do
	local padModel = Instance.new("Model")
	padModel.Name = CONFIG.Prefix .. "_StreetPack_StagingPad_01"
	padModel.Parent = fStreetPrefabs
	makePart({
		Name = "StreetProps_SidewalkPad",
		Size = Vector3.new(180, 1, 24),
		CFrame = CFrame.new(-140, 0, CONFIG.StreetPrefabsZ), -- TopY = +0.5
		Color = CONFIG.Colors.Sidewalk,
		Material = CONFIG.Materials.Sidewalk,
		Parent = padModel,
	})
end

local prefLamp     = buildStreetLamp(fStreetPrefabs)
local prefShopSign = buildShopSign(fStreetPrefabs)
local prefBusStop  = buildBusStop(fStreetPrefabs)
local prefTrashBin = buildTrashBin(fStreetPrefabs)
local prefBench    = buildStreetBench(fStreetPrefabs)

local streetShowcase = {
	{ m = prefLamp,     x = -212, lbl = "STREET LAMP\nBCF_StreetPack_Lamp_01",     yL = 24 },
	{ m = prefShopSign, x = -182, lbl = "SHOP SIGN\nBCF_StreetPack_ShopSign_01",   yL = 16 },
	{ m = prefBusStop,  x = -140, lbl = "BUS STOP\nBCF_StreetPack_BusStop_01",     yL = 16 },
	{ m = prefTrashBin, x = -96,  lbl = "TRASH BIN\nBCF_StreetPack_TrashBin_01",   yL = 8 },
	{ m = prefBench,    x = -72,  lbl = "BENCH\nBCF_StreetPack_Bench_01",          yL = 8 },
}

for _, item in ipairs(streetShowcase) do
	item.m:PivotTo(CFrame.new(item.x, 0.5, CONFIG.StreetPrefabsZ))
	addPrefabLabel(item.m.PrimaryPart :: BasePart, item.lbl, item.yL, 22, 6)
end

-- 3) 03_Canal_Snap_Test: 3-Segment 240-Stud Connected Canal + Bridge + Street Props Test Strip (X = +120, Z in [640, 880])
local cloneCounter = 0
local function placeTestClone(prefab: Model, tag: string, cf: CFrame)
	cloneCounter += 1
	local c = prefab:Clone()
	local cp = c.PrimaryPart
	if cp then
		local lbl = cp:FindFirstChild("PackLabel")
		if lbl then
			lbl:Destroy()
		end
	end
	c.Name = string.format("%s_CanalTest_%s_%02d", CONFIG.Prefix, tag, cloneCounter)
	c.Parent = fSnapTest
	c:PivotTo(cf)
end

local tx = CONFIG.SnapTestX -- +120
local z1 = CONFIG.SnapTestStartZ                           -- 680 (Z in [640, 720])
local z2 = CONFIG.SnapTestStartZ + CONFIG.CanalSegmentLength     -- 760 (Z in [720, 800])
local z3 = CONFIG.SnapTestStartZ + CONFIG.CanalSegmentLength * 2 -- 840 (Z in [800, 880])

-- 3 Continuous Bank Segments (240 studs total!)
placeTestClone(prefBank, "Bank", CFrame.new(tx, 0, z1))
placeTestClone(prefBank, "Bank", CFrame.new(tx, 0, z2))
placeTestClone(prefBank, "Bank", CFrame.new(tx, 0, z3))

-- Walkway + Bridge + Walkway seamlessly snapped along the 240-stud canal!
placeTestClone(prefWalkway, "Walkway", CFrame.new(tx, 0, z1))
placeTestClone(prefBridge,  "Bridge",  CFrame.new(tx, 0, z2))
placeTestClone(prefWalkway, "Walkway", CFrame.new(tx, 0, z3))

-- Drain Pipes mounted cleanly on West bank (X = tx - 16) and East bank (X = tx + 16, rot 180)
placeTestClone(prefDrain, "DrainPipe", CFrame.new(tx - halfCanal, 0, z1 + 12))
placeTestClone(prefDrain, "DrainPipe", CFrame.new(tx + halfCanal, 0, z3 - 12) * CFrame.Angles(0, math.rad(180), 0))

-- Street Props placed along the 8-stud Waterfront Walkways (TopY = +0.5) to verify human scale & fit!
-- West Walkway center X = tx - 20 = 100 (X in [96, 104]); East Walkway center X = tx + 20 = 140 (X in [136, 144])
placeTestClone(prefLamp,     "Lamp",     CFrame.new(tx - 22, 0.5, z1 - 20) * CFrame.Angles(0, math.rad(90), 0))
placeTestClone(prefLamp,     "Lamp",     CFrame.new(tx + 22, 0.5, z1 + 20) * CFrame.Angles(0, math.rad(-90), 0))
placeTestClone(prefBench,    "Bench",    CFrame.new(tx - 21.5, 0.5, z1) * CFrame.Angles(0, math.rad(90), 0))
placeTestClone(prefTrashBin, "TrashBin", CFrame.new(tx - 21.8, 0.5, z1 + 10) * CFrame.Angles(0, math.rad(90), 0))
placeTestClone(prefShopSign, "ShopSign", CFrame.new(tx - 21.5, 0.5, z3 - 16) * CFrame.Angles(0, math.rad(90), 0))
placeTestClone(prefBusStop,  "BusStop",  CFrame.new(tx + 21.0, 0.5, z3 + 8) * CFrame.Angles(0, math.rad(-90), 0))
placeTestClone(prefLamp,     "Lamp",     CFrame.new(tx + 22, 0.5, z3 - 20) * CFrame.Angles(0, math.rad(-90), 0))
placeTestClone(prefBench,    "Bench",    CFrame.new(tx + 21.5, 0.5, z3 - 10) * CFrame.Angles(0, math.rad(-90), 0))
placeTestClone(prefTrashBin, "TrashBin", CFrame.new(tx + 21.8, 0.5, z3 + 24) * CFrame.Angles(0, math.rad(-90), 0))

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

print("============================================================")
print("[BCF] Modular Canal & Street Pack Generated")
print("============================================================")
print(string.format("Root : Workspace.%s", CONFIG.RootName))
print("01_Canal_Prefabs (Z in [640, 720]):")
print(string.format("  - %-32s : %d parts (L=80, W=32, D=8)", prefBank.Name, countParts(prefBank)))
print(string.format("  - %-32s : %d parts (L=80, W=8+8)", prefWalkway.Name, countParts(prefWalkway)))
print(string.format("  - %-32s : %d parts (L=80, Span=32)", prefBridge.Name, countParts(prefBridge)))
print(string.format("  - %-32s : %d parts", prefDrain.Name, countParts(prefDrain)))
print(string.format("  Subtotal 01_Canal_Prefabs        : %d parts", countParts(fCanalPrefabs)))
print("02_Street_Prefabs (Z = 816):")
print(string.format("  - %-32s : %d parts", prefLamp.Name, countParts(prefLamp)))
print(string.format("  - %-32s : %d parts", prefShopSign.Name, countParts(prefShopSign)))
print(string.format("  - %-32s : %d parts", prefBusStop.Name, countParts(prefBusStop)))
print(string.format("  - %-32s : %d parts", prefTrashBin.Name, countParts(prefTrashBin)))
print(string.format("  - %-32s : %d parts", prefBench.Name, countParts(prefBench)))
print(string.format("  Subtotal 02_Street_Prefabs (+pad): %d parts", countParts(fStreetPrefabs)))
print(string.format("03_Canal_Snap_Test (240s strip)    : %d parts", countParts(fSnapTest)))
print(string.format("Grand Total Parts                  : %d parts", countParts(root)))
print("============================================================")
