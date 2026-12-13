--!strict
--[[
================================================================================
  BANGKOK CITY FOUNDATION (BCF) - Building Variants Pack (13 Archetypes)
  Target: Roblox Studio Command Bar (Place: แผนผังเมืองกรุงเทพฯ)
  Root Container: Workspace.BCF_Building_Variants_Pack
  Placement: Northwest outside city (X in [-990, -600], Z in [-900, -320])

  - 13 distinct Bangkok building archetypes across 5 urban zones
  - Extends BCF_Modular_Building_Pack standards (12-stud floors, 5x8 doors, matching materials)
  - Strict low-part budget: <= 150 Parts per building (actually ~35-70 Parts each!)
  - All floors of the same building use harmonious tones (especially uniform blue/tower bases)
  - Stage 1 ONLY: Builds outside-city showcase. Does NOT modify BCF_City_Main!
================================================================================
]]

local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- ============================================================================
-- CONFIGURATION & HARMONIOUS COLOR PALETTES (2-3 Palettes per Archetype)
-- ============================================================================
local CONFIG = {
	RootName = "BCF_Building_Variants_Pack",
	Prefix = "BCF",
	BaseY = 0.5,
	FloorHeight = 12,
	DoorWidth = 5,
	DoorHeight = 8,

	-- Standard Bangkok Color Tones
	Palettes = {
		-- Downtown (Steel Blue, Concrete Gray, Warm Cream-Gray)
		DT_Blue  = { Main = Color3.fromRGB(108, 136, 168), Accent = Color3.fromRGB(142, 162, 184), Trim = Color3.fromRGB(168, 174, 182), Glass = Color3.fromRGB(72, 102, 132), Mat = Enum.Material.SmoothPlastic },
		DT_Gray  = { Main = Color3.fromRGB(154, 160, 168), Accent = Color3.fromRGB(128, 136, 146), Trim = Color3.fromRGB(186, 188, 190), Glass = Color3.fromRGB(76, 98, 118), Mat = Enum.Material.SmoothPlastic },
		DT_Cream = { Main = Color3.fromRGB(198, 192, 178), Accent = Color3.fromRGB(168, 162, 148), Trim = Color3.fromRGB(134, 136, 140), Glass = Color3.fromRGB(82, 108, 126), Mat = Enum.Material.SmoothPlastic },

		-- Media District (Teal-Blue, Slate-Purple, Concrete-Cream)
		MD_Teal   = { Main = Color3.fromRGB(94, 140, 152),  Accent = Color3.fromRGB(74, 114, 126),  Trim = Color3.fromRGB(172, 178, 182), Glass = Color3.fromRGB(62, 92, 106), Mat = Enum.Material.SmoothPlastic },
		MD_Purple = { Main = Color3.fromRGB(132, 122, 164), Accent = Color3.fromRGB(108, 100, 138), Trim = Color3.fromRGB(176, 174, 184), Glass = Color3.fromRGB(68, 78, 108), Mat = Enum.Material.SmoothPlastic },
		MD_Gray   = { Main = Color3.fromRGB(148, 152, 158), Accent = Color3.fromRGB(112, 120, 130), Trim = Color3.fromRGB(192, 188, 178), Glass = Color3.fromRGB(64, 88, 106), Mat = Enum.Material.SmoothPlastic },

		-- Industrial (Industrial Gray, Rust Brick, Muted Green)
		IN_Gray  = { Main = Color3.fromRGB(142, 148, 154), Accent = Color3.fromRGB(108, 114, 120), Trim = Color3.fromRGB(172, 118, 84),  Glass = Color3.fromRGB(78, 96, 110), Mat = Enum.Material.Metal },
		IN_Brick = { Main = Color3.fromRGB(168, 120, 88),  Accent = Color3.fromRGB(134, 94, 68),   Trim = Color3.fromRGB(148, 150, 152), Glass = Color3.fromRGB(78, 96, 110), Mat = Enum.Material.Concrete },
		IN_Green = { Main = Color3.fromRGB(118, 138, 126), Accent = Color3.fromRGB(92, 112, 100),  Trim = Color3.fromRGB(156, 158, 154), Glass = Color3.fromRGB(76, 98, 108), Mat = Enum.Material.Metal },

		-- Old Community (Warm Cream, Brick Terracotta, Muted Green)
		OC_Cream = { Main = Color3.fromRGB(214, 196, 164), Accent = Color3.fromRGB(186, 166, 134), Trim = Color3.fromRGB(152, 134, 108), Glass = Color3.fromRGB(76, 98, 114), Mat = Enum.Material.Plaster },
		OC_Brick = { Main = Color3.fromRGB(192, 142, 102), Accent = Color3.fromRGB(162, 116, 82),  Trim = Color3.fromRGB(204, 190, 166), Glass = Color3.fromRGB(76, 98, 114), Mat = Enum.Material.Plaster },
		OC_Green = { Main = Color3.fromRGB(138, 158, 140), Accent = Color3.fromRGB(112, 132, 114), Trim = Color3.fromRGB(198, 192, 176), Glass = Color3.fromRGB(76, 98, 114), Mat = Enum.Material.Plaster },

		-- Suburban (Warm Cream, Soft Concrete Gray, Muted Blue-Gray)
		SB_Cream = { Main = Color3.fromRGB(220, 204, 176), Accent = Color3.fromRGB(186, 166, 138), Trim = Color3.fromRGB(138, 106, 78),  Glass = Color3.fromRGB(84, 110, 130), Mat = Enum.Material.SmoothPlastic },
		SB_Gray  = { Main = Color3.fromRGB(182, 184, 184), Accent = Color3.fromRGB(148, 152, 156), Trim = Color3.fromRGB(92, 98, 108),   Glass = Color3.fromRGB(84, 110, 130), Mat = Enum.Material.SmoothPlastic },
		SB_Blue  = { Main = Color3.fromRGB(148, 168, 184), Accent = Color3.fromRGB(122, 142, 158), Trim = Color3.fromRGB(212, 208, 198), Glass = Color3.fromRGB(78, 102, 122), Mat = Enum.Material.SmoothPlastic },
	},

	CommonColors = {
		Door = Color3.fromRGB(48, 54, 62),
		Shutter = Color3.fromRGB(122, 128, 136),
		RoofDark = Color3.fromRGB(116, 120, 126),
		RoofTile = Color3.fromRGB(146, 86, 66),
		Wood = Color3.fromRGB(148, 112, 76),
		Steel = Color3.fromRGB(74, 80, 88),
		WarnRed = Color3.fromRGB(188, 72, 58),
		WarnWhite = Color3.fromRGB(228, 226, 220),
		Pad = Color3.fromRGB(178, 178, 172),
	},
}

type Palette = { Main: Color3, Accent: Color3, Trim: Color3, Glass: Color3, Mat: Enum.Material }

-- ============================================================================
-- LOW-PART MOBILE-OPTIMIZED BUILDER HELPERS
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
	Material: Enum.Material?,
	Shape: Enum.PartType?,
	IsWedge: boolean?,
	Transparency: number?,
	Reflectance: number?,
	CastShadow: boolean?,
	CanCollide: boolean?,
	Parent: Instance,
}): BasePart
	local p: BasePart
	if props.IsWedge then
		p = Instance.new("WedgePart")
	else
		local pt = Instance.new("Part")
		pt.Shape = props.Shape or Enum.PartType.Block
		p = pt
	end
	p.Name = props.Name
	p.Size = props.Size
	p.CFrame = props.CFrame
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Transparency = props.Transparency or 0
	p.Reflectance = props.Reflectance or 0
	p.Anchored = true
	p.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	p.CanTouch = false
	p.CastShadow = if props.CastShadow == nil then true else props.CastShadow
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
	return p
end

local function createBuildingModel(name: string, parent: Instance): (Model, Part)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent

	local pivot = makePart({
		Name = "SnapPivot",
		Size = Vector3.new(0.2, 0.05, 0.2),
		CFrame = CFrame.new(0, 0, 0),
		Color = Color3.fromRGB(255, 255, 255),
		Transparency = 1,
		CanCollide = false,
		CastShadow = false,
		Parent = m,
	}) :: Part
	m.PrimaryPart = pivot
	return m, pivot
end

local function addLabel(adorn: BasePart, text: string, yOff: number, w: number?, h: number?)
	local bb = Instance.new("BillboardGui")
	bb.Name = "VariantLabel"
	bb.Size = UDim2.fromScale(w or 28, h or 7)
	bb.StudsOffset = Vector3.new(0, yOff, 0)
	bb.MaxDistance = 750
	bb.AlwaysOnTop = false
	bb.Parent = adorn

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(22, 28, 38)
	bg.BackgroundTransparency = 0.15
	bg.BorderSizePixel = 0
	bg.Parent = bb

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = bg

	local st = Instance.new("UIStroke")
	st.Color = Color3.fromRGB(230, 190, 90)
	st.Thickness = 2
	st.Parent = bg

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

-- Helper: Add a 5x8 modular entrance door + canopy on front (+Z) face
local function addEntranceDoor(m: Model, x: number, zFace: number, trimColor: Color3)
	makePart({
		Name = "Door_5x8",
		Size = Vector3.new(CONFIG.DoorWidth, CONFIG.DoorHeight, 0.4),
		CFrame = CFrame.new(x, CONFIG.DoorHeight / 2, zFace + 0.2),
		Color = CONFIG.CommonColors.Door,
		Material = Enum.Material.SmoothPlastic,
		CastShadow = false,
		Parent = m,
	})
	makePart({
		Name = "Door_Canopy",
		Size = Vector3.new(CONFIG.DoorWidth + 2.5, 0.45, 1.8),
		CFrame = CFrame.new(x, CONFIG.DoorHeight + 0.35, zFace + 0.9),
		Color = trimColor,
		Material = Enum.Material.Concrete,
		CastShadow = false,
		Parent = m,
	})
end

-- Helper: Add a Roll-up Shutter Door (ประตูม้วน) on front (+Z) face
local function addRollupDoor(m: Model, x: number, zFace: number, w: number, h: number)
	makePart({
		Name = "Rollup_Door",
		Size = Vector3.new(w, h, 0.45),
		CFrame = CFrame.new(x, h / 2, zFace + 0.225),
		Color = CONFIG.CommonColors.Shutter,
		Material = Enum.Material.DiamondPlate,
		CastShadow = false,
		Parent = m,
	})
	makePart({
		Name = "Rollup_HeaderBox",
		Size = Vector3.new(w + 0.8, 1.0, 0.9),
		CFrame = CFrame.new(x, h + 0.5, zFace + 0.45),
		Color = CONFIG.CommonColors.Steel,
		Material = Enum.Material.Metal,
		CastShadow = false,
		Parent = m,
	})
end

-- Helper: Add simple low-part wrap-around ribbon window band for a floor (1 Part wraps all 4 facades!)
local function addRibbonWindowBand(m: Model, w: number, d: number, yCenter: number, bandH: number, glassColor: Color3)
	makePart({
		Name = "WindowBand",
		Size = Vector3.new(w + 0.25, bandH, d + 0.25),
		CFrame = CFrame.new(0, yCenter, 0),
		Color = glassColor,
		Material = Enum.Material.SmoothPlastic,
		Reflectance = 0.28,
		CastShadow = false,
		Parent = m,
	})
end

-- Helper: Add 4-sided pitched gable roof (2 WedgeParts — only 2 parts!)
local function addGableRoof(m: Model, w: number, d: number, baseY: number, peakH: number, roofColor: Color3, mat: Enum.Material)
	-- Ridge runs along X axis (slopes face +Z and -Z)
	-- Slope facing +Z: WedgePart default slope faces -Z, so rotate 180 deg for +Z slope
	makePart({
		Name = "Roof_SlopeS",
		IsWedge = true,
		Size = Vector3.new(w + 1.2, peakH, d / 2 + 0.8),
		CFrame = CFrame.new(0, baseY + peakH / 2, (d / 2 + 0.8) / 2) * CFrame.Angles(0, math.rad(180), 0),
		Color = roofColor,
		Material = mat,
		Parent = m,
	})
	makePart({
		Name = "Roof_SlopeN",
		IsWedge = true,
		Size = Vector3.new(w + 1.2, peakH, d / 2 + 0.8),
		CFrame = CFrame.new(0, baseY + peakH / 2, -(d / 2 + 0.8) / 2),
		Color = roofColor,
		Material = mat,
		Parent = m,
	})
end

-- ============================================================================
-- DOWNTOWN (3 HIGH-RISE ARCHETYPES — Simple Low-Part Windows, Uniform Floor Tones)
-- ============================================================================

-- 1) Downtown Tower A: 12F Ribbon-Glass Modern Office Tower (44 x 36, H = 144)
local function buildDowntownTowerA(name: string, pal: Palette, parent: Instance): Model
	local m, _ = createBuildingModel(name, parent)
	local W, D, floors = 44, 36, 12
	local H = floors * CONFIG.FloorHeight -- 144

	-- Main Tower Core (Uniform tone from 1F to 12F!)
	makePart({ Name = "Tower_Core", Size = Vector3.new(W, H, D), CFrame = CFrame.new(0, H / 2, 0), Color = pal.Main, Material = pal.Mat, Parent = m })
	-- Simple Wrap-Around Ribbon Window Bands (Floors 2..12 -> 11 parts!)
	for f = 2, floors do
		addRibbonWindowBand(m, W, D, (f - 1) * 12 + 6.5, 5.2, pal.Glass)
	end
	-- Ground Floor Lobby Glazing & 5x8 Main Entrance
	makePart({ Name = "Lobby_Glass", Size = Vector3.new(W - 8, 8.5, 0.3), CFrame = CFrame.new(0, 4.25, D / 2 + 0.15), Color = pal.Glass, Material = Enum.Material.SmoothPlastic, Reflectance = 0.25, CastShadow = false, Parent = m })
	addEntranceDoor(m, 0, D / 2 + 0.15, pal.Trim)
	-- 4 Vertical Corner Pilasters (breaks up silhouette cleanly!)
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			makePart({ Name = "CornerPilaster", Size = Vector3.new(3.2, H + 2, 3.2), CFrame = CFrame.new(sx * (W / 2 - 1), (H + 2) / 2, sz * (D / 2 - 1)), Color = pal.Accent, Material = pal.Mat, CastShadow = false, Parent = m })
		end
	end
	-- Roof Parapet & Mechanical Penthouse
	makePart({ Name = "Roof_Cap", Size = Vector3.new(W + 1, 2.5, D + 1), CFrame = CFrame.new(0, H + 1.25, 0), Color = pal.Trim, Material = Enum.Material.Concrete, Parent = m })
	makePart({ Name = "Roof_Mech", Size = Vector3.new(18, 9, 14), CFrame = CFrame.new(0, H + 7, 0), Color = pal.Accent, Material = Enum.Material.Concrete, Parent = m })
	return m
end

-- 2) Downtown Tower B: 15F Stepped Setback Tower (48 x 38 -> 34 x 28, H = 180)
local function buildDowntownTowerB(name: string, pal: Palette, parent: Instance): Model
	local m, _ = createBuildingModel(name, parent)
	local W1, D1, fLow = 48, 38, 8
	local W2, D2, fHigh = 34, 28, 7
	local H1 = fLow * 12 -- 96
	local H2 = fHigh * 12 -- 84 (Total 180)

	makePart({ Name = "Lower_Shaft", Size = Vector3.new(W1, H1, D1), CFrame = CFrame.new(0, H1 / 2, 0), Color = pal.Main, Material = pal.Mat, Parent = m })
	makePart({ Name = "Upper_Shaft", Size = Vector3.new(W2, H2, D2), CFrame = CFrame.new(0, H1 + H2 / 2, 0), Color = pal.Main, Material = pal.Mat, Parent = m })

	for f = 2, fLow do
		addRibbonWindowBand(m, W1, D1, (f - 1) * 12 + 6.5, 4.8, pal.Glass)
	end
	for f = 1, fHigh do
		addRibbonWindowBand(m, W2, D2, H1 + (f - 1) * 12 + 6.5, 5.0, pal.Glass)
	end

	-- Vertical Accent Fins on Front & Back
	for _, xOff in ipairs({ -10, 0, 10 }) do
		makePart({ Name = "Fin_Front", Size = Vector3.new(1.6, H1 + H2, 1.2), CFrame = CFrame.new(xOff, (H1 + H2) / 2, D2 / 2 + 0.5), Color = pal.Accent, Material = pal.Mat, CastShadow = false, Parent = m })
	end
	addEntranceDoor(m, 0, D1 / 2, pal.Trim)
	makePart({ Name = "Setback_Ledge", Size = Vector3.new(W1 + 1.2, 2.0, D1 + 1.2), CFrame = CFrame.new(0, H1 + 1.0, 0), Color = pal.Trim, Material = Enum.Material.Concrete, Parent = m })
	makePart({ Name = "Crown_Parapet", Size = Vector3.new(W2 + 1.2, 4.0, D2 + 1.2), CFrame = CFrame.new(0, H1 + H2 + 2.0, 0), Color = pal.Trim, Material = Enum.Material.Concrete, Parent = m })
	makePart({ Name = "Crown_Spire", Size = Vector3.new(2, 16, 2), CFrame = CFrame.new(0, H1 + H2 + 12, 0), Color = CONFIG.CommonColors.Steel, Material = Enum.Material.Metal, CastShadow = false, Parent = m })
	return m
end

-- 3) Downtown Tower C: 14F Slender High-Rise Condo/Office with Balcony Slabs (40 x 36, H = 168)
local function buildDowntownTowerC(name: string, pal: Palette, parent: Instance): Model
	local m, _ = createBuildingModel(name, parent)
	local W, D, floors = 40, 36, 14
	local H = floors * 12 -- 168

	makePart({ Name = "Main_Shaft", Size = Vector3.new(W, H, D), CFrame = CFrame.new(0, H / 2, 0), Color = pal.Main, Material = pal.Mat, Parent = m })
	-- Alternating Window Bands + Horizontal Floor Slab Louvers every 2 floors
	for f = 2, floors do
		addRibbonWindowBand(m, W - 4, D, (f - 1) * 12 + 6.5, 5.0, pal.Glass)
		if f % 2 == 0 then
			makePart({ Name = "Balcony_Slab", Size = Vector3.new(W + 2.4, 0.8, D + 2.4), CFrame = CFrame.new(0, (f - 1) * 12 + 0.4, 0), Color = pal.Trim, Material = Enum.Material.Concrete, CastShadow = false, Parent = m })
		end
	end
	addEntranceDoor(m, 0, D / 2, pal.Trim)
	makePart({ Name = "Roof_Crown", Size = Vector3.new(W + 1.6, 3.0, D + 1.6), CFrame = CFrame.new(0, H + 1.5, 0), Color = pal.Accent, Material = pal.Mat, Parent = m })
	makePart({ Name = "Roof_HelipadMark", Size = Vector3.new(22, 0.3, 22), CFrame = CFrame.new(0, H + 3.15, 0), Color = CONFIG.CommonColors.RoofDark, Material = Enum.Material.Concrete, CastShadow = false, Parent = m })
	return m
end

-- ============================================================================
-- MEDIA DISTRICT (2 ARCHETYPES — Fits narrow 40-stud West Media lots cleanly!)
-- ============================================================================

-- 4) Media Studio A: 6F Broadcast Studio & Antenna Mast (28 x 44, H = 72)
local function buildMediaStudioA(name: string, pal: Palette, parent: Instance): Model
	local m, _ = createBuildingModel(name, parent)
	local W, D, floors = 28, 44, 6
	local H = floors * 12 -- 72

	makePart({ Name = "Studio_Body", Size = Vector3.new(W, H, D), CFrame = CFrame.new(0, H / 2, 0), Color = pal.Main, Material = pal.Mat, Parent = m })
	-- Soundstage accent band on Floors 1-2 + Studio ribbon windows on Floors 3-6
	makePart({ Name = "Studio_Band", Size = Vector3.new(W + 0.8, 1.4, D + 0.8), CFrame = CFrame.new(0, 24, 0), Color = pal.Trim, Material = Enum.Material.Concrete, CastShadow = false, Parent = m })
	for f = 3, floors do
		addRibbonWindowBand(m, W, D, (f - 1) * 12 + 6.5, 4.8, pal.Glass)
	end
	-- Front entrance on +Z and side glass bay on +X
	addEntranceDoor(m, 0, D / 2, pal.Trim)
	makePart({ Name = "Sign_Marquee", Size = Vector3.new(16, 4.5, 0.8), CFrame = CFrame.new(0, 17, D / 2 + 0.4), Color = pal.Accent, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = m })
	-- Roof Broadcast Tower & Dish
	makePart({ Name = "Roof_Parapet", Size = Vector3.new(W + 1, 2.2, D + 1), CFrame = CFrame.new(0, H + 1.1, 0), Color = pal.Trim, Material = Enum.Material.Concrete, Parent = m })
	makePart({ Name = "Roof_StudioBox", Size = Vector3.new(14, 7, 16), CFrame = CFrame.new(0, H + 4.5, -6), Color = pal.Accent, Material = Enum.Material.Concrete, Parent = m })
	makePart({ Name = "Broadcast_Mast", Shape = Enum.PartType.Cylinder, Size = Vector3.new(22, 1.2, 1.2), CFrame = CFrame.new(0, H + 18, -6) * CFrame.Angles(0, 0, math.rad(90)), Color = CONFIG.CommonColors.Steel, Material = Enum.Material.Metal, CastShadow = false, Parent = m })
	-- Grounded Satellite Dish with Steel Pedestal Stand + Feed Arm (no floating!)
	makePart({ Name = "Broadcast_DishBase", Size = Vector3.new(3.2, 1.0, 3.2), CFrame = CFrame.new(4, H + 2.5, 8), Color = CONFIG.CommonColors.Steel, Material = Enum.Material.Concrete, CastShadow = false, Parent = m })
	makePart({ Name = "Broadcast_DishStand", Size = Vector3.new(1.2, 5.5, 1.2), CFrame = CFrame.new(4, H + 5.5, 8), Color = CONFIG.CommonColors.Steel, Material = Enum.Material.Metal, CastShadow = false, Parent = m })
	local dishCF = CFrame.new(4, H + 8.5, 8) * CFrame.Angles(0, math.rad(35), math.rad(25))
	makePart({ Name = "Broadcast_Dish", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 6.8, 6.8), CFrame = dishCF, Color = pal.Trim, Material = Enum.Material.Metal, CastShadow = false, Parent = m })
	makePart({ Name = "Broadcast_DishFeed", Size = Vector3.new(2.2, 0.4, 0.4), CFrame = dishCF * CFrame.new(1.3, 0, 0), Color = CONFIG.CommonColors.Steel, Material = Enum.Material.Metal, CastShadow = false, Parent = m })
	return m
end

-- 5) Media Office B: 8F Creative Media Tower with Sun Louvers (28 x 40, H = 96)
local function buildMediaOfficeB(name: string, pal: Palette, parent: Instance): Model
	local m, _ = createBuildingModel(name, parent)
	local W, D, floors = 28, 40, 8
	local H = floors * 12 -- 96

	makePart({ Name = "Office_Body", Size = Vector3.new(W, H, D), CFrame = CFrame.new(0, H / 2, 0), Color = pal.Main, Material = pal.Mat, Parent = m })
	for f = 2, floors do
		addRibbonWindowBand(m, W, D, (f - 1) * 12 + 6.5, 5.4, pal.Glass)
		makePart({ Name = "SunLouver", Size = Vector3.new(W + 1.4, 0.5, D + 1.4), CFrame = CFrame.new(0, (f - 1) * 12 + 9.4, 0), Color = pal.Trim, Material = Enum.Material.Metal, CastShadow = false, Parent = m })
	end
	addEntranceDoor(m, 0, D / 2, pal.Trim)
	makePart({ Name = "Roof_PergolaFrame", Size = Vector3.new(W + 0.8, 3.0, D + 0.8), CFrame = CFrame.new(0, H + 1.5, 0), Color = pal.Accent, Material = pal.Mat, Parent = m })
	makePart({ Name = "Roof_Core", Size = Vector3.new(12, 8, 12), CFrame = CFrame.new(0, H + 5, 0), Color = pal.Trim, Material = Enum.Material.Concrete, Parent = m })
	return m
end

-- ============================================================================
-- INDUSTRIAL (3 ARCHETYPES — Gable Roof, Roll-up Shutters, Smokestack, Water Tank)
-- ============================================================================

-- 6) Industrial A: Gable-Roof Factory + Twin Roll-up Shutters (48 x 32, 2F + Gable)
local function buildIndustrialGableA(name: string, pal: Palette, parent: Instance): Model
	local m, _ = createBuildingModel(name, parent)
	local W, D, H = 48, 32, 24 -- 2F

	makePart({ Name = "Hall_Body", Size = Vector3.new(W, H, D), CFrame = CFrame.new(0, H / 2, 0), Color = pal.Main, Material = pal.Mat, Parent = m })
	makePart({ Name = "Base_Trim", Size = Vector3.new(W + 0.4, 4.0, D + 0.4), CFrame = CFrame.new(0, 2.0, 0), Color = pal.Accent, Material = Enum.Material.Concrete, CastShadow = false, Parent = m })
	addGableRoof(m, W, D, H, 7.5, CONFIG.CommonColors.RoofDark, Enum.Material.DiamondPlate)
	-- Twin Roll-up Shutter Doors + Personnel 5x8 Door + Clerestory Ribbon Window
	addRollupDoor(m, -12, D / 2, 11, 11)
	addRollupDoor(m, 4, D / 2, 11, 11)
	addEntranceDoor(m, 18, D / 2, pal.Trim)
	addRibbonWindowBand(m, W, D, 19.5, 3.2, pal.Glass)
	-- Roof Ridge Ventilator
	makePart({ Name = "Roof_Vent", Size = Vector3.new(26, 2.2, 4.0), CFrame = CFrame.new(0, H + 8.0, 0), Color = pal.Trim, Material = Enum.Material.Metal, CastShadow = false, Parent = m })
	return m
end

-- 7) Industrial B: Manufacturing Plant + Smokestack + Elevated Water Tank (50 x 32, 2F)
local function buildIndustrialPlantB(name: string, pal: Palette, parent: Instance): Model
	local m, _ = createBuildingModel(name, parent)
	local W, D, H = 42, 32, 24 -- Main hall 42x32 + 8-stud side utility zone = 50x32 total

	makePart({ Name = "Plant_Hall", Size = Vector3.new(W, H, D), CFrame = CFrame.new(-4, H / 2, 0), Color = pal.Main, Material = pal.Mat, Parent = m })
	makePart({ Name = "Roof_Parapet", Size = Vector3.new(W + 0.8, 2.0, D + 0.8), CFrame = CFrame.new(-4, H + 1.0, 0), Color = pal.Trim, Material = Enum.Material.Metal, Parent = m })
	addRollupDoor(m, -12, D / 2, 12, 11)
	addEntranceDoor(m, 8, D / 2, pal.Trim)
	makePart({ Name = "Clerestory_F", Size = Vector3.new(W - 4, 3.5, 0.3), CFrame = CFrame.new(-4, 19.5, D / 2 + 0.15), Color = pal.Glass, Material = Enum.Material.SmoothPlastic, Reflectance = 0.2, CastShadow = false, Parent = m })

	-- Industrial Smokestack (ปล่องควัน) at (+21, -8)
	makePart({ Name = "Stack_Base", Size = Vector3.new(6, 8, 6), CFrame = CFrame.new(21, 4, -8), Color = pal.Accent, Material = Enum.Material.Concrete, Parent = m })
	makePart({ Name = "Stack_Shaft", Shape = Enum.PartType.Cylinder, Size = Vector3.new(34, 3.4, 3.4), CFrame = CFrame.new(21, 25, -8) * CFrame.Angles(0, 0, math.rad(90)), Color = CONFIG.CommonColors.Steel, Material = Enum.Material.Metal, Parent = m })
	makePart({ Name = "Stack_BandRed", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.5, 3.6, 3.6), CFrame = CFrame.new(21, 38, -8) * CFrame.Angles(0, 0, math.rad(90)), Color = CONFIG.CommonColors.WarnRed, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = m })
	makePart({ Name = "Stack_BandWhite", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.5, 3.6, 3.6), CFrame = CFrame.new(21, 34.5, -8) * CFrame.Angles(0, 0, math.rad(90)), Color = CONFIG.CommonColors.WarnWhite, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = m })

	-- Cylindrical Water Tank (ถังเก็บน้ำ) on Steel Stand at (+21, +8)
	makePart({ Name = "Tank_Stand", Size = Vector3.new(5.5, 10, 5.5), CFrame = CFrame.new(21, 5, 8), Color = CONFIG.CommonColors.Steel, Material = Enum.Material.Metal, Parent = m })
	makePart({ Name = "Water_Tank", Shape = Enum.PartType.Cylinder, Size = Vector3.new(10, 6.8, 6.8), CFrame = CFrame.new(21, 15, 8) * CFrame.Angles(0, 0, math.rad(90)), Color = pal.Trim, Material = Enum.Material.Metal, Parent = m })
	return m
end

-- 8) Industrial C: Logistics Warehouse + 3 Roll-up Bays + Loading Canopy + Roof Tank (52 x 34, 2F)
local function buildIndustrialWarehouseC(name: string, pal: Palette, parent: Instance): Model
	local m, _ = createBuildingModel(name, parent)
	local W, D, H = 52, 32, 24

	makePart({ Name = "Warehouse_Hall", Size = Vector3.new(W, H, D), CFrame = CFrame.new(0, H / 2, 0), Color = pal.Main, Material = pal.Mat, Parent = m })
	-- Sloped Shed Roof Accent (Wedge)
	makePart({ Name = "Shed_Roof", IsWedge = true, Size = Vector3.new(W + 1, 4.5, D + 1), CFrame = CFrame.new(0, H + 2.25, 0) * CFrame.Angles(0, math.rad(180), 0), Color = CONFIG.CommonColors.RoofDark, Material = Enum.Material.DiamondPlate, Parent = m })
	-- 3 Roll-up Loading Bays + Awning Canopy
	for _, bx in ipairs({ -16, -2, 12 }) do
		addRollupDoor(m, bx, D / 2, 10, 10.5)
	end
	makePart({ Name = "Loading_Canopy", Size = Vector3.new(40, 0.6, 4.5), CFrame = CFrame.new(-2, 12.6, D / 2 + 2.25), Color = pal.Trim, Material = Enum.Material.Metal, CastShadow = false, Parent = m })
	addEntranceDoor(m, 22, D / 2, pal.Trim)
	-- Rooftop Water Tank
	makePart({ Name = "Roof_Tank", Shape = Enum.PartType.Cylinder, Size = Vector3.new(5.5, 5.0, 5.0), CFrame = CFrame.new(-18, H + 5.5, -8) * CFrame.Angles(0, 0, math.rad(90)), Color = pal.Accent, Material = Enum.Material.Metal, CastShadow = false, Parent = m })
	return m
end

-- ============================================================================
-- OLD COMMUNITY (3 ARCHETYPES — Bangkok Shophouses & Canal House, Fits <= 28 x 24!)
-- ============================================================================

-- 9) OldComm A: 3F Classic Bangkok Shophouse with Storefront Awning (28 x 24, 3F = 36)
local function buildOldCommShophouseA(name: string, pal: Palette, parent: Instance): Model
	local m, _ = createBuildingModel(name, parent)
	local W, D, H = 28, 24, 36 -- 3F

	makePart({ Name = "Shophouse_Body", Size = Vector3.new(W, H, D), CFrame = CFrame.new(0, H / 2, 0), Color = pal.Main, Material = pal.Mat, Parent = m })
	-- Twin Shophouse Units (left & right bays: roll-up / door + slanted awning!)
	addRollupDoor(m, -7, D / 2, 9, 8.5)
	addEntranceDoor(m, 7, D / 2, pal.Trim)
	makePart({ Name = "Storefront_Awning", IsWedge = true, Size = Vector3.new(W + 0.6, 2.2, 4.0), CFrame = CFrame.new(0, 11.4, D / 2 + 2.0) * CFrame.Angles(0, math.rad(180), 0), Color = pal.Accent, Material = Enum.Material.DiamondPlate, CastShadow = false, Parent = m })
	-- Upper Floor Windows & Balcony Railings (Floors 2 & 3)
	for _, fy in ipairs({ 12, 24 }) do
		for _, bx in ipairs({ -7, 7 }) do
			makePart({ Name = "Window_Bay", Size = Vector3.new(7.5, 5.0, 0.35), CFrame = CFrame.new(bx, fy + 6.5, D / 2 + 0.175), Color = pal.Glass, Material = Enum.Material.SmoothPlastic, Reflectance = 0.2, CastShadow = false, Parent = m })
		end
		makePart({ Name = "Balcony_Ledge", Size = Vector3.new(W + 0.8, 0.7, 2.0), CFrame = CFrame.new(0, fy + 0.5, D / 2 + 1.0), Color = pal.Trim, Material = Enum.Material.Concrete, CastShadow = false, Parent = m })
		makePart({ Name = "Balcony_Rail", Size = Vector3.new(W + 0.4, 2.4, 0.3), CFrame = CFrame.new(0, fy + 2.0, D / 2 + 1.85), Color = CONFIG.CommonColors.Steel, Material = Enum.Material.Metal, CastShadow = false, Parent = m })
	end
	-- Vertical Party-Wall Divider between the 2 Shophouse Units
	makePart({ Name = "Unit_Divider", Size = Vector3.new(1.0, H + 1.5, 1.2), CFrame = CFrame.new(0, (H + 1.5) / 2, D / 2 + 0.4), Color = pal.Trim, Material = Enum.Material.Concrete, CastShadow = false, Parent = m })
	makePart({ Name = "Roof_Parapet", Size = Vector3.new(W + 0.8, 2.2, D + 0.8), CFrame = CFrame.new(0, H + 1.1, 0), Color = pal.Trim, Material = Enum.Material.Concrete, Parent = m })
	return m
end

-- 10) OldComm B: 4F Retro Bangkok Commercial Shophouse with Vertical Concrete Fins (28 x 24, 4F = 48)
local function buildOldCommShophouseB(name: string, pal: Palette, parent: Instance): Model
	local m, _ = createBuildingModel(name, parent)
	local W, D, H = 28, 24, 48 -- 4F

	makePart({ Name = "Retro_Body", Size = Vector3.new(W, H, D), CFrame = CFrame.new(0, H / 2, 0), Color = pal.Main, Material = pal.Mat, Parent = m })
	addEntranceDoor(m, -6, D / 2, pal.Trim)
	addRollupDoor(m, 6, D / 2, 8.5, 8.5)
	-- Floors 2-4 Window Bands + Classic Bangkok Vertical Concrete Sun-Breakers
	for f = 2, 4 do
		makePart({ Name = "Window_Strip", Size = Vector3.new(W - 4, 4.8, 0.3), CFrame = CFrame.new(0, (f - 1) * 12 + 6.5, D / 2 + 0.15), Color = pal.Glass, Material = Enum.Material.SmoothPlastic, Reflectance = 0.2, CastShadow = false, Parent = m })
		makePart({ Name = "Floor_Band", Size = Vector3.new(W + 1.0, 0.9, 1.6), CFrame = CFrame.new(0, (f - 1) * 12 + 0.45, D / 2 + 0.8), Color = pal.Trim, Material = Enum.Material.Concrete, CastShadow = false, Parent = m })
	end
	for _, fx in ipairs({ -12, -4, 4, 12 }) do
		makePart({ Name = "SunFin", Size = Vector3.new(0.8, 36, 1.8), CFrame = CFrame.new(fx, 30, D / 2 + 0.9), Color = pal.Accent, Material = Enum.Material.Concrete, CastShadow = false, Parent = m })
	end
	makePart({ Name = "Roof_Cornice", Size = Vector3.new(W + 1.2, 2.5, D + 1.2), CFrame = CFrame.new(0, H + 1.25, 0), Color = pal.Trim, Material = Enum.Material.Concrete, Parent = m })
	return m
end

-- 11) OldComm C: 2F Half-Masonry / Half-Wood Canal Community House + Gable Roof (26 x 22, 2F + Gable)
local function buildOldCommCanalHouseC(name: string, pal: Palette, parent: Instance): Model
	local m, _ = createBuildingModel(name, parent)
	local W, D = 26, 20 -- + 2-stud front porch = 22 total depth

	-- Lower Floor (Masonry, matching palette Main) & Upper Floor (Harmonious Accent/WoodPlanks)
	makePart({ Name = "Lower_Floor", Size = Vector3.new(W, 12, D), CFrame = CFrame.new(0, 6, 0), Color = pal.Main, Material = pal.Mat, Parent = m })
	makePart({ Name = "Upper_FloorWood", Size = Vector3.new(W + 0.8, 12, D + 0.8), CFrame = CFrame.new(0, 18, 0), Color = pal.Accent, Material = Enum.Material.WoodPlanks, Parent = m })
	addGableRoof(m, W + 1.4, D + 1.4, 24, 6.0, CONFIG.CommonColors.RoofTile, Enum.Material.DiamondPlate)

	-- Wooden Front Veranda Porch + Door + Shutters
	makePart({ Name = "Porch_Deck", Size = Vector3.new(W, 0.8, 3.0), CFrame = CFrame.new(0, 0.4, D / 2 + 1.5), Color = CONFIG.CommonColors.Wood, Material = Enum.Material.WoodPlanks, CastShadow = false, Parent = m })
	addEntranceDoor(m, -5, D / 2, pal.Trim)
	makePart({ Name = "Window_1F", Size = Vector3.new(6.5, 4.5, 0.35), CFrame = CFrame.new(6, 6.2, D / 2 + 0.175), Color = pal.Glass, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = m })
	for _, bx in ipairs({ -6, 6 }) do
		makePart({ Name = "Window_2F", Size = Vector3.new(6.5, 4.8, 0.35), CFrame = CFrame.new(bx, 18.2, D / 2 + 0.55), Color = pal.Glass, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = m })
	end
	return m
end

-- ============================================================================
-- SUBURBAN (2 LOW-RISE ARCHETYPES — Fits every 32x20 / 32x24 / 32x28 Suburban lot!)
-- ============================================================================

-- 12) Suburban A: 2F Thai Mooban Detached House + Side Carport + Gable Roof (28 x 18)
local function buildSuburbanHouseA(name: string, pal: Palette, parent: Instance): Model
	local m, _ = createBuildingModel(name, parent)
	local W, D = 20, 18 -- 20-stud house + 8-stud carport = 28x18 total!

	makePart({ Name = "House_Body", Size = Vector3.new(W, 24, D), CFrame = CFrame.new(-4, 12, 0), Color = pal.Main, Material = pal.Mat, Parent = m })
	-- Harmonious Floor Trim Band
	makePart({ Name = "Mid_Band", Size = Vector3.new(W + 0.6, 0.8, D + 0.6), CFrame = CFrame.new(-4, 12, 0), Color = pal.Accent, Material = Enum.Material.Concrete, CastShadow = false, Parent = m })
	-- Gable Roof over main house
	makePart({ Name = "Roof_S", IsWedge = true, Size = Vector3.new(W + 1.6, 5.5, D / 2 + 1.0), CFrame = CFrame.new(-4, 24 + 2.75, (D / 2 + 1.0) / 2) * CFrame.Angles(0, math.rad(180), 0), Color = pal.Trim, Material = Enum.Material.Slate, Parent = m })
	makePart({ Name = "Roof_N", IsWedge = true, Size = Vector3.new(W + 1.6, 5.5, D / 2 + 1.0), CFrame = CFrame.new(-4, 24 + 2.75, -(D / 2 + 1.0) / 2), Color = pal.Trim, Material = Enum.Material.Slate, Parent = m })

	-- Side Carport Canopy (+X side: X in [+6, +14])
	makePart({ Name = "Carport_Roof", Size = Vector3.new(8.5, 0.7, D - 2), CFrame = CFrame.new(10, 10.5, 0), Color = pal.Accent, Material = Enum.Material.Concrete, Parent = m })
	for _, cz in ipairs({ -6.5, 6.5 }) do
		makePart({ Name = "Carport_Post", Size = Vector3.new(0.8, 10.2, 0.8), CFrame = CFrame.new(13.6, 5.1, cz), Color = pal.Trim, Material = Enum.Material.Concrete, CastShadow = false, Parent = m })
	end

	-- Front 5x8 Door + Windows
	addEntranceDoor(m, -9, D / 2, pal.Accent)
	makePart({ Name = "Win_1F", Size = Vector3.new(6.0, 4.5, 0.35), CFrame = CFrame.new(1, 6.2, D / 2 + 0.175), Color = pal.Glass, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = m })
	for _, bx in ipairs({ -9, 1 }) do
		makePart({ Name = "Win_2F", Size = Vector3.new(6.0, 4.8, 0.35), CFrame = CFrame.new(bx, 18.2, D / 2 + 0.175), Color = pal.Glass, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = m })
	end
	return m
end

-- 13) Suburban B: 3F Modern Suburban Townhome Pair (28 x 18, 3F = 36)
local function buildSuburbanTownhomeB(name: string, pal: Palette, parent: Instance): Model
	local m, _ = createBuildingModel(name, parent)
	local W, D, H = 28, 18, 36 -- 3F

	makePart({ Name = "Townhome_Body", Size = Vector3.new(W, H, D), CFrame = CFrame.new(0, H / 2, 0), Color = pal.Main, Material = pal.Mat, Parent = m })
	-- Twin Modern Unit Framing (Vertical accent + overhanging flat roof)
	makePart({ Name = "Center_Divider", Size = Vector3.new(1.2, H + 1.2, 1.4), CFrame = CFrame.new(0, (H + 1.2) / 2, D / 2 + 0.5), Color = pal.Accent, Material = Enum.Material.Concrete, CastShadow = false, Parent = m })
	makePart({ Name = "Roof_Canopy", Size = Vector3.new(W + 2.0, 1.4, D + 2.0), CFrame = CFrame.new(0, H + 0.7, 0), Color = pal.Trim, Material = Enum.Material.Concrete, Parent = m })

	for _, ux in ipairs({ -7, 7 }) do
		addEntranceDoor(m, ux, D / 2, pal.Accent)
		for _, fy in ipairs({ 12, 24 }) do
			makePart({ Name = "Win_Unit", Size = Vector3.new(8.0, 5.2, 0.35), CFrame = CFrame.new(ux, fy + 6.5, D / 2 + 0.175), Color = pal.Glass, Material = Enum.Material.SmoothPlastic, Reflectance = 0.2, CastShadow = false, Parent = m })
		end
	end
	-- 2F Shared Accent Balcony Ledge
	makePart({ Name = "Balcony_2F", Size = Vector3.new(W + 0.8, 0.7, 2.2), CFrame = CFrame.new(0, 12.35, D / 2 + 1.1), Color = pal.Accent, Material = Enum.Material.Concrete, CastShadow = false, Parent = m })
	return m
end

-- ============================================================================
-- GENERATE WORKSPACE.BCF_BUILDING_VARIANTS_PACK (Stage 1 Outside Showcase ONLY!)
-- ============================================================================
local recordingId: string? = nil
local okRec, recRes = pcall(function()
	return ChangeHistoryService:TryBeginRecording("Generate_BCF_Building_Variants_Pack")
end)
if okRec then recordingId = recRes end

local oldRoot = workspace:FindFirstChild(CONFIG.RootName)
if oldRoot then oldRoot:Destroy() end

local root = makeFolder(CONFIG.RootName, workspace)
local fPad        = makeFolder("00_Showcase_Pad", root)
local fDowntown   = makeFolder("01_Downtown", root)
local fMedia      = makeFolder("02_Media_District", root)
local fIndustrial = makeFolder("03_Industrial", root)
local fOldComm    = makeFolder("04_Old_Community", root)
local fSuburban   = makeFolder("05_Suburban", root)

-- Clean Northwest Showcase Staging Platform: X in [-990, -610] (380 wide), Z in [-900, -320] (580 deep)
do
	local padM = Instance.new("Model")
	padM.Name = CONFIG.Prefix .. "_Variants_ShowcasePad_01"
	padM.Parent = fPad
	makePart({
		Name = "Showcase_BasePad",
		Size = Vector3.new(380, 1, 580),
		CFrame = CFrame.new(-800, CONFIG.BaseY - 0.5, -610),
		Color = CONFIG.CommonColors.Pad,
		Material = Enum.Material.Concrete,
		Parent = padM,
	})
end

local P = CONFIG.Palettes

type VariantRowItem = {
	folder: Folder,
	name: string,
	label: string,
	builder: (string, Palette, Instance) -> Model,
	pal: Palette,
	x: number,
	z: number,
	yLabel: number,
}

-- Place all 13 archetypes with 2-3 color variants side-by-side (26 total showcase buildings!)
local items: { VariantRowItem } = {
	-- Row 1 (Z = -840): Downtown (3 Archetypes x 2 Colors = 6)
	{ folder = fDowntown, name = "BCF_Var_Downtown_TowerA_01", label = "DT Tower A (Blue)\n12F Ribbon Glass",   builder = buildDowntownTowerA, pal = P.DT_Blue,  x = -950, z = -840, yLabel = 160 },
	{ folder = fDowntown, name = "BCF_Var_Downtown_TowerA_02", label = "DT Tower A (Gray)\n12F Ribbon Glass",   builder = buildDowntownTowerA, pal = P.DT_Gray,  x = -892, z = -840, yLabel = 160 },
	{ folder = fDowntown, name = "BCF_Var_Downtown_TowerB_01", label = "DT Tower B (Blue)\n15F Setback",        builder = buildDowntownTowerB, pal = P.DT_Blue,  x = -830, z = -840, yLabel = 196 },
	{ folder = fDowntown, name = "BCF_Var_Downtown_TowerB_02", label = "DT Tower B (Cream)\n15F Setback",       builder = buildDowntownTowerB, pal = P.DT_Cream, x = -768, z = -840, yLabel = 196 },
	{ folder = fDowntown, name = "BCF_Var_Downtown_TowerC_01", label = "DT Tower C (Gray)\n14F Balcony Tower",  builder = buildDowntownTowerC, pal = P.DT_Gray,  x = -708, z = -840, yLabel = 182 },
	{ folder = fDowntown, name = "BCF_Var_Downtown_TowerC_02", label = "DT Tower C (Cream)\n14F Balcony Tower", builder = buildDowntownTowerC, pal = P.DT_Cream, x = -652, z = -840, yLabel = 182 },

	-- Row 2 (Z = -720): Media District (2 Archetypes x 2 Colors = 4)
	{ folder = fMedia, name = "BCF_Var_Media_StudioA_01", label = "Media Studio A (Teal)\n6F + Mast",      builder = buildMediaStudioA, pal = P.MD_Teal,   x = -920, z = -720, yLabel = 102 },
	{ folder = fMedia, name = "BCF_Var_Media_StudioA_02", label = "Media Studio A (Gray)\n6F + Mast",      builder = buildMediaStudioA, pal = P.MD_Gray,   x = -840, z = -720, yLabel = 102 },
	{ folder = fMedia, name = "BCF_Var_Media_OfficeB_01", label = "Media Office B (Purple)\n8F Louvers",   builder = buildMediaOfficeB, pal = P.MD_Purple, x = -760, z = -720, yLabel = 112 },
	{ folder = fMedia, name = "BCF_Var_Media_OfficeB_02", label = "Media Office B (Teal)\n8F Louvers",     builder = buildMediaOfficeB, pal = P.MD_Teal,   x = -680, z = -720, yLabel = 112 },

	-- Row 3 (Z = -600): Industrial (3 Archetypes x 2 Colors = 6)
	{ folder = fIndustrial, name = "BCF_Var_Industrial_GableA_01",     label = "Ind Gable A (Gray)\nGable + Shutters",   builder = buildIndustrialGableA,     pal = P.IN_Gray,  x = -952, z = -600, yLabel = 42 },
	{ folder = fIndustrial, name = "BCF_Var_Industrial_GableA_02",     label = "Ind Gable A (Brick)\nGable + Shutters",  builder = buildIndustrialGableA,     pal = P.IN_Brick, x = -892, z = -600, yLabel = 42 },
	{ folder = fIndustrial, name = "BCF_Var_Industrial_PlantB_01",     label = "Ind Plant B (Gray)\nStack + Tank",       builder = buildIndustrialPlantB,     pal = P.IN_Gray,  x = -830, z = -600, yLabel = 48 },
	{ folder = fIndustrial, name = "BCF_Var_Industrial_PlantB_02",     label = "Ind Plant B (Green)\nStack + Tank",      builder = buildIndustrialPlantB,     pal = P.IN_Green, x = -768, z = -600, yLabel = 48 },
	{ folder = fIndustrial, name = "BCF_Var_Industrial_WarehouseC_01", label = "Ind Warehouse C (Brick)\n3x Shutters",   builder = buildIndustrialWarehouseC, pal = P.IN_Brick, x = -706, z = -600, yLabel = 40 },
	{ folder = fIndustrial, name = "BCF_Var_Industrial_WarehouseC_02", label = "Ind Warehouse C (Green)\n3x Shutters",   builder = buildIndustrialWarehouseC, pal = P.IN_Green, x = -644, z = -600, yLabel = 40 },

	-- Row 4 (Z = -480): Old Community (3 Archetypes x 2 Colors = 6)
	{ folder = fOldComm, name = "BCF_Var_OldComm_ShophouseA_01", label = "OldComm Shop A (Brick)\n3F Awning",    builder = buildOldCommShophouseA,  pal = P.OC_Brick, x = -940, z = -480, yLabel = 46 },
	{ folder = fOldComm, name = "BCF_Var_OldComm_ShophouseA_02", label = "OldComm Shop A (Cream)\n3F Awning",    builder = buildOldCommShophouseA,  pal = P.OC_Cream, x = -884, z = -480, yLabel = 46 },
	{ folder = fOldComm, name = "BCF_Var_OldComm_ShophouseB_01", label = "OldComm Shop B (Green)\n4F Retro Fin", builder = buildOldCommShophouseB,  pal = P.OC_Green, x = -828, z = -480, yLabel = 58 },
	{ folder = fOldComm, name = "BCF_Var_OldComm_ShophouseB_02", label = "OldComm Shop B (Cream)\n4F Retro Fin", builder = buildOldCommShophouseB,  pal = P.OC_Cream, x = -772, z = -480, yLabel = 58 },
	{ folder = fOldComm, name = "BCF_Var_OldComm_CanalHouseC_01",label = "OldComm Canal C (Brick)\n2F Wood/Gable",builder = buildOldCommCanalHouseC, pal = P.OC_Brick, x = -716, z = -480, yLabel = 38 },
	{ folder = fOldComm, name = "BCF_Var_OldComm_CanalHouseC_02",label = "OldComm Canal C (Green)\n2F Wood/Gable",builder = buildOldCommCanalHouseC, pal = P.OC_Green, x = -660, z = -480, yLabel = 38 },

	-- Row 5 (Z = -370): Suburban (2 Archetypes x 2 Colors = 4)
	{ folder = fSuburban, name = "BCF_Var_Suburban_HouseA_01",    label = "Suburban House A (Cream)\n2F Carport",   builder = buildSuburbanHouseA,    pal = P.SB_Cream, x = -910, z = -370, yLabel = 38 },
	{ folder = fSuburban, name = "BCF_Var_Suburban_HouseA_02",    label = "Suburban House A (Blue)\n2F Carport",    builder = buildSuburbanHouseA,    pal = P.SB_Blue,  x = -836, z = -370, yLabel = 38 },
	{ folder = fSuburban, name = "BCF_Var_Suburban_TownhomeB_01", label = "Suburban Town B (Gray)\n3F Townhome",    builder = buildSuburbanTownhomeB, pal = P.SB_Gray,  x = -762, z = -370, yLabel = 46 },
	{ folder = fSuburban, name = "BCF_Var_Suburban_TownhomeB_02", label = "Suburban Town B (Cream)\n3F Townhome",   builder = buildSuburbanTownhomeB, pal = P.SB_Cream, x = -688, z = -370, yLabel = 46 },
}

local function countParts(inst: Instance): number
	local n = 0
	for _, d in ipairs(inst:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
	return n
end

local reportLines: { string } = {}
local seenArchetype: { [string]: boolean } = {}
for _, it in ipairs(items) do
	local m = it.builder(it.name, it.pal, it.folder)
	m:PivotTo(CFrame.new(it.x, CONFIG.BaseY, it.z))
	addLabel(m.PrimaryPart :: BasePart, it.label, it.yLabel, 24, 6.5)

	local archKey = string.gsub(it.name, "_%d+$", "")
	if not seenArchetype[archKey] then
		seenArchetype[archKey] = true
		local pCount = countParts(m)
		local _, sz = m:GetBoundingBox()
		table.insert(reportLines, string.format("  - %-32s : %2d parts (Size ~%dx%dx%d)", archKey, pCount, math.floor(sz.X+0.5), math.floor(sz.Y+0.5), math.floor(sz.Z+0.5)))
	end
end

if recordingId then
	pcall(function()
		ChangeHistoryService:FinishRecording(recordingId, Enum.FinishRecordingOperation.Commit)
	end)
end

print("============================================================")
print("[BCF] Stage 1 Building Variants Showcase Complete")
print("============================================================")
print("Root : Workspace." .. CONFIG.RootName .. " (26 showcase models = 13 archetypes x 2 colors)")
for _, l in ipairs(reportLines) do print(l) end
print(string.format("Showcase Pack Total Parts : %d parts (incl. 1 Staging Pad)", countParts(root)))
print("============================================================")
