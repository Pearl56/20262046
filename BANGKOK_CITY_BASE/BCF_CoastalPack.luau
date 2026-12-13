--[[
================================================================================
  BANGKOK CITY FOUNDATION (BCF) — Coastal & Mangrove Pack (Stage 1 Showcase)
  Target Workspace Container : Workspace.BCF_Coastal_Mangrove_Pack
  Staging Area (SE Outside)  : X in [240, 540], Z in [650, 830]
  WARNING: Re-running replaces Workspace.BCF_Coastal_Mangrove_Pack.
           Does NOT touch Workspace.BCF_City_Main or any existing Packs.
================================================================================
]]

local CONFIG = {
	PACK_NAME = "BCF_Coastal_Mangrove_Pack",
	ORIGIN = Vector3.new(390, 0, 740),
	WATER_Y = -2.0,
	MUD_Y = -1.5,
	BOARDWALK_Y = 0.5,
	HOUSE_FLOOR_Y = 3.0,
	DOOR_W = 5.0,
	DOOR_H = 8.0,

	COLORS = {
		Water = Color3.fromHex("2c6e85"),
		Seabed = Color3.fromHex("3c3a32"),
		MudDark = Color3.fromHex("4d4337"),
		MudMid = Color3.fromHex("5c5042"),
		Bark = Color3.fromHex("4e3b2b"),
		BarkDark = Color3.fromHex("3d2d20"),
		-- 3 Mangrove Green Palettes
		LeafYoungA = Color3.fromHex("559448"),
		LeafYoungB = Color3.fromHex("68a856"),
		LeafMidA = Color3.fromHex("366d3b"),
		LeafMidB = Color3.fromHex("468049"),
		LeafOldA = Color3.fromHex("234f2d"),
		LeafOldB = Color3.fromHex("31633a"),
		-- Wood & Boardwalk
		PlankMain = Color3.fromHex("8c6c4a"),
		PlankDark = Color3.fromHex("664d34"),
		RailWood = Color3.fromHex("785a3c"),
		Piling = Color3.fromHex("4a3828"),
		-- House A (Warm Teak + Teal + Terracotta)
		HouseA_Wall = Color3.fromHex("9a7754"),
		HouseA_Trim = Color3.fromHex("4f8082"),
		HouseA_Roof = Color3.fromHex("964d3a"),
		-- House B (Coastal Blue-Grey + Cream + Zinc)
		HouseB_Wall = Color3.fromHex("7b96a8"),
		HouseB_Trim = Color3.fromHex("dfd7c3"),
		HouseB_Roof = Color3.fromHex("768087"),
		-- House C (Olive Sage + Ochre + Dark Brown)
		HouseC_Wall = Color3.fromHex("6d8267"),
		HouseC_Lower = Color3.fromHex("b89660"),
		HouseC_Roof = Color3.fromHex("594233"),
		-- Sala & Boat
		SalaRoof = Color3.fromHex("8a3b2c"),
		SalaTrim = Color3.fromHex("c9a45c"),
		BoatHull = Color3.fromHex("7c5333"),
		BoatTrim = Color3.fromHex("d9c8a9"),
		BoatCanopy = Color3.fromHex("2f6fa3"),
		RibbonRed = Color3.fromHex("d93838"),
		RibbonYellow = Color3.fromHex("ebc434"),
		RibbonCyan = Color3.fromHex("35a8c9"),
		TireBlack = Color3.fromHex("26282b"),
		MetalDark = Color3.fromHex("3c424a"),
		WindowGlass = Color3.fromHex("6d92a8"),
		LanternGlow = Color3.fromHex("ffd480"),
		GrassA = Color3.fromHex("4d7d3d"),
		GrassB = Color3.fromHex("6c8c3e"),
		Cattail = Color3.fromHex("593c28"),
	},
}

-- Clear existing pack if re-running
local existing = workspace:FindFirstChild(CONFIG.PACK_NAME)
if existing then
	existing:Destroy()
end

local root = Instance.new("Folder")
root.Name = CONFIG.PACK_NAME
root.Parent = workspace

local fLagoon    = Instance.new("Folder"); fLagoon.Name = "00_Showcase_Lagoon"; fLagoon.Parent = root
local fMangroves = Instance.new("Folder"); fMangroves.Name = "01_Mangrove_Trees"; fMangroves.Parent = root
local fHouses    = Instance.new("Folder"); fHouses.Name = "02_Stilt_Houses"; fHouses.Parent = root
local fProps     = Instance.new("Folder"); fProps.Name = "03_Waterfront_Props"; fProps.Parent = root
local fBoardwalk = Instance.new("Folder"); fBoardwalk.Name = "04_Boardwalk_And_Grass"; fBoardwalk.Parent = root

-- Helper constructors
local function makePart(parent, name, size, cf, color, mat, opts)
	opts = opts or {}
	local p = Instance.new(opts.className or "Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = (opts.canCollide ~= false)
	p.CanTouch = false
	p.CastShadow = (opts.castShadow ~= false)
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if p:IsA("Part") and opts.shape then
		p.Shape = opts.shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	if opts.transparency then p.Transparency = opts.transparency end
	p.Parent = parent
	return p
end

local function makePivot(model, worldPos)
	local p = makePart(model, "SnapPivot", Vector3.new(0.4, 0.1, 0.4), CFrame.new(worldPos), Color3.new(1,1,1), Enum.Material.SmoothPlastic, {
		canCollide = false, castShadow = false, transparency = 1
	})
	model.PrimaryPart = p
	return p
end

local function addLabel(model, title, subtitle, offsetY)
	local anchor = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	if not anchor then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "ShowcaseLabel"
	bb.Adornee = anchor
	bb.Size = UDim2.fromScale(14, 3.6)
	bb.StudsOffset = Vector3.new(0, offsetY or 14, 0)
	bb.MaxDistance = 260
	bb.AlwaysOnTop = false
	bb.Parent = anchor

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(22, 32, 42)
	bg.BackgroundTransparency = 0.12
	bg.Parent = bb
	local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0.22, 0); cr.Parent = bg
	local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(230, 190, 95); st.Thickness = 2; st.Parent = bg

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(0.94, 0.9)
	lbl.Position = UDim2.fromScale(0.03, 0.05)
	lbl.BackgroundTransparency = 1
	lbl.Text = title .. "\n" .. subtitle
	lbl.TextColor3 = Color3.fromRGB(245, 245, 240)
	lbl.TextScaled = true
	lbl.Font = Enum.Font.GothamBold
	lbl.Parent = bg
end

local function countModelParts(m)
	local n = 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "SnapPivot" then n += 1 end
	end
	return n
end

-- ============================================================================
-- 00. SHOWCASE LAGOON & MUDFLAT STAGING AREA (X: 250..530, Z: 650..830)
-- ============================================================================
do
	local m = Instance.new("Model"); m.Name = "BCF_Coast_StagingLagoon_01"; m.Parent = fLagoon
	local O = CONFIG.ORIGIN
	makePart(m, "Lagoon_Seabed", Vector3.new(280, 2, 180), CFrame.new(O.X, -9.0, O.Z), CONFIG.COLORS.Seabed, Enum.Material.Mud)
	makePart(m, "Lagoon_Water", Vector3.new(280, 6, 180), CFrame.new(O.X, -5.0, O.Z), CONFIG.COLORS.Water, Enum.Material.Glass, {
		transparency = 0.35, castShadow = false, canCollide = false
	})
	-- Organic-looking stepped mudbank islands for trees & grass showcase
	makePart(m, "MudBank_Trees", Vector3.new(120, 6.5, 42), CFrame.new(330, -4.75, 680), CONFIG.COLORS.MudDark, Enum.Material.Mud)
	makePart(m, "MudBank_TreesB", Vector3.new(44, 6.5, 32), CFrame.new(288, -4.75, 688) * CFrame.Angles(0, math.rad(14), 0), CONFIG.COLORS.MudMid, Enum.Material.Mud)
	makePart(m, "MudBank_Grass", Vector3.new(72, 6.5, 34), CFrame.new(466, -4.75, 680) * CFrame.Angles(0, math.rad(-8), 0), CONFIG.COLORS.MudMid, Enum.Material.Mud)
	-- Sidewalk apron reference pad (Y = 0.5) for Boardwalk Entry alignment demo
	makePart(m, "Ref_SidewalkApron", Vector3.new(18, 1.0, 12), CFrame.new(430, 0.0, 666), Color3.fromHex("c4c4be"), Enum.Material.Concrete)
end

-- ============================================================================
-- 01. MANGROVE TREES (3 Distinct Sizes, Splayed Stilt Roots, Organic Canopies)
-- ============================================================================
local function buildMangrove(name, pos, spec)
	local m = Instance.new("Model"); m.Name = name; m.Parent = fMangroves
	makePivot(m, pos)

	-- Main trunk (slightly tilted for natural organic posture)
	local trunkTopY = pos.Y + spec.trunkH
	local trunkCF = CFrame.new(pos.X, pos.Y + spec.trunkH * 0.5 + 1.2, pos.Z)
		* CFrame.Angles(math.rad(spec.leanX), 0, math.rad(spec.leanZ))
	makePart(m, "Trunk_Main", Vector3.new(spec.trunkW, spec.trunkH, spec.trunkW), trunkCF, spec.barkColor, Enum.Material.Wood)

	-- Splayed stilt roots arching from trunk down into mud/water (below pos.Y)
	for i = 1, spec.numRoots do
		local ang = (i - 1) * (math.pi * 2 / spec.numRoots) + spec.rootPhase
		local rLen = spec.rootLen
		local attachY = pos.Y + spec.rootAttachH
		local footX = pos.X + math.cos(ang) * spec.rootSpread
		local footZ = pos.Z + math.sin(ang) * spec.rootSpread
		local footY = pos.Y - 1.4
		local pA = Vector3.new(pos.X + math.cos(ang)*0.3, attachY, pos.Z + math.sin(ang)*0.3)
		local pB = Vector3.new(footX, footY, footZ)
		local mid = (pA + pB) * 0.5
		local dist = (pB - pA).Magnitude
		local cf = CFrame.lookAt(mid, pB) * CFrame.Angles(math.pi * 0.5, 0, 0)
		makePart(m, string.format("StiltRoot_%02d", i), Vector3.new(spec.rootThick, dist, spec.rootThick), cf, spec.barkColor, Enum.Material.Wood, {
			canCollide = false
		})
	end

	-- Side branches (for mid & old trees)
	for i, br in ipairs(spec.branches) do
		local pA = Vector3.new(pos.X, pos.Y + br.startY, pos.Z)
		local pB = Vector3.new(pos.X + br.dx, pos.Y + br.endY, pos.Z + br.dz)
		local mid = (pA + pB) * 0.5
		local cf = CFrame.lookAt(mid, pB) * CFrame.Angles(math.pi * 0.5, 0, 0)
		makePart(m, string.format("Branch_%02d", i), Vector3.new(br.thick, (pB - pA).Magnitude, br.thick), cf, spec.barkColor, Enum.Material.Wood, {
			canCollide = false
		})
	end

	-- Organic layered canopy clusters (Ellipsoid via SpecialMesh Sphere for natural broad mangrove crown!)
	for i, cl in ipairs(spec.canopies) do
		local cf = CFrame.new(pos.X + cl.dx, pos.Y + cl.dy, pos.Z + cl.dz)
			* CFrame.Angles(math.rad(cl.rx or 0), math.rad(cl.ry or 0), math.rad(cl.rz or 0))
		local p = makePart(m, string.format("Canopy_%02d", i), Vector3.new(cl.sx, cl.sy, cl.sz), cf, cl.col, Enum.Material.LeafyGrass, {
			canCollide = false
		})
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end

	local cnt = countModelParts(m)
	addLabel(m, spec.label, string.format("%s (%dp)", name, cnt), spec.trunkH + 6)
	return m, cnt
end

local C = CONFIG.COLORS
local summary = {}

-- Mangrove 1: Young (Small, bright green)
do
	local _, cnt = buildMangrove("BCF_Coast_Mangrove_Young_01", Vector3.new(290, CONFIG.MUD_Y, 680), {
		label = "MANGROVE YOUNG (Small)",
		trunkH = 7.5, trunkW = 1.0, leanX = 4, leanZ = -3,
		barkColor = C.Bark,
		numRoots = 4, rootAttachH = 3.2, rootSpread = 2.6, rootThick = 0.45, rootPhase = 0.3,
		branches = {},
		canopies = {
			{dx= 0.2, dy= 9.2, dz= 0.0, sx=6.4, sy=4.8, sz=6.2, col=C.LeafYoungA},
			{dx=-1.8, dy= 8.4, dz= 1.4, sx=4.8, sy=3.8, sz=4.6, col=C.LeafYoungB},
			{dx= 1.9, dy= 8.7, dz=-1.2, sx=4.6, sy=3.6, sz=4.8, col=C.LeafYoungB},
			{dx= 0.0, dy=11.0, dz= 0.3, sx=4.4, sy=3.4, sz=4.4, col=C.LeafYoungA},
		}
	})
	table.insert(summary, {"BCF_Coast_Mangrove_Young_01", cnt})
end

-- Mangrove 2: Medium (Balanced coastal green, 6 stilt roots, 2 branches)
do
	local _, cnt = buildMangrove("BCF_Coast_Mangrove_Mid_02", Vector3.new(330, CONFIG.MUD_Y, 680), {
		label = "MANGROVE MID (Medium)",
		trunkH = 10.5, trunkW = 1.4, leanX = -3, leanZ = 4,
		barkColor = C.Bark,
		numRoots = 6, rootAttachH = 4.4, rootSpread = 4.0, rootThick = 0.55, rootPhase = 0.2,
		branches = {
			{startY=7.5, endY=11.0, dx=-3.2, dz= 1.6, thick=0.7},
			{startY=8.0, endY=11.4, dx= 3.0, dz=-1.8, thick=0.7},
		},
		canopies = {
			{dx= 0.0, dy=12.6, dz= 0.0, sx=8.8, sy=5.8, sz=8.6, col=C.LeafMidA},
			{dx=-3.4, dy=11.4, dz= 1.8, sx=6.4, sy=4.6, sz=6.2, col=C.LeafMidB},
			{dx= 3.2, dy=11.8, dz=-2.0, sx=6.2, sy=4.6, sz=6.4, col=C.LeafMidB},
			{dx= 0.8, dy=11.5, dz= 3.0, sx=5.8, sy=4.2, sz=5.6, col=C.LeafMidA},
			{dx=-1.4, dy=11.6, dz=-2.8, sx=5.6, sy=4.2, sz=5.8, col=C.LeafMidB},
			{dx= 0.2, dy=14.6, dz=-0.2, sx=5.8, sy=4.0, sz=5.8, col=C.LeafMidA},
		}
	})
	table.insert(summary, {"BCF_Coast_Mangrove_Mid_02", cnt})
end

-- Mangrove 3: Old (Large spreading ancient canopy, deep green, 8 stilt roots)
do
	local _, cnt = buildMangrove("BCF_Coast_Mangrove_Old_03", Vector3.new(374, CONFIG.MUD_Y, 680), {
		label = "MANGROVE OLD (Large)",
		trunkH = 13.5, trunkW = 1.9, leanX = 2, leanZ = -2,
		barkColor = C.BarkDark,
		numRoots = 8, rootAttachH = 5.6, rootSpread = 5.6, rootThick = 0.65, rootPhase = 0.1,
		branches = {
			{startY=9.0,  endY=13.8, dx=-4.8, dz= 2.2, thick=0.9},
			{startY=9.5,  endY=14.2, dx= 4.6, dz=-2.0, thick=0.9},
			{startY=10.2, endY=14.6, dx= 0.6, dz= 4.4, thick=0.8},
		},
		canopies = {
			{dx= 0.0, dy=15.4, dz= 0.0, sx=11.0, sy=6.6, sz=10.8, col=C.LeafOldA},
			{dx=-5.0, dy=14.0, dz= 2.4, sx= 7.8, sy=5.2, sz= 7.6, col=C.LeafOldB},
			{dx= 4.8, dy=14.4, dz=-2.2, sx= 7.6, sy=5.2, sz= 7.8, col=C.LeafOldB},
			{dx= 0.8, dy=14.2, dz= 4.8, sx= 7.4, sy=5.0, sz= 7.2, col=C.LeafOldA},
			{dx=-1.2, dy=14.2, dz=-4.6, sx= 7.2, sy=5.0, sz= 7.4, col=C.LeafOldB},
			{dx=-3.4, dy=16.8, dz=-1.4, sx= 6.4, sy=4.4, sz= 6.4, col=C.LeafMidA},
			{dx= 2.8, dy=17.0, dz= 1.6, sx= 6.6, sy=4.4, sz= 6.4, col=C.LeafOldA},
			{dx= 0.0, dy=18.2, dz= 0.0, sx= 6.8, sy=4.2, sz= 6.8, col=C.LeafOldB},
		}
	})
	table.insert(summary, {"BCF_Coast_Mangrove_Old_03", cnt})
end

-- ============================================================================
-- 02. STILT HOUSES (3 Distinct Thai Waterfront Styles & Color Palettes)
--     Base Pivot at Y = 0.5 (Boardwalk level); stilts extend down to Y = -4.5;
--     Main floor deck at Y = 3.0; stairs connect Y = 3.0 down to Y = 0.5!
--     Front faces local +Z.
-- ============================================================================
local function addStiltsAndDeck(m, pos, deckW, deckD, floorY, stiltXList, stiltZList)
	local baseY = pos.Y -- 0.5
	local stiltBot = -4.5
	local stiltH = (floorY - 0.3) - stiltBot
	local stiltMidY = (stiltBot + (floorY - 0.3)) * 0.5
	for ix, sx in ipairs(stiltXList) do
		for iz, sz in ipairs(stiltZList) do
			makePart(m, string.format("Stilt_%d_%d", ix, iz), Vector3.new(0.85, stiltH, 0.85),
				CFrame.new(pos.X + sx, stiltMidY, pos.Z + sz), C.Piling, Enum.Material.Wood)
		end
	end
	-- Under-deck support girders
	makePart(m, "Beam_F", Vector3.new(deckW - 1, 0.5, 0.7), CFrame.new(pos.X, floorY - 0.55, pos.Z + stiltZList[#stiltZList]), C.PlankDark, Enum.Material.Wood)
	makePart(m, "Beam_B", Vector3.new(deckW - 1, 0.5, 0.7), CFrame.new(pos.X, floorY - 0.55, pos.Z + stiltZList[1]), C.PlankDark, Enum.Material.Wood)
	-- Main wooden plank deck
	makePart(m, "Deck_Floor", Vector3.new(deckW, 0.5, deckD), CFrame.new(pos.X, floorY - 0.25, pos.Z), C.PlankMain, Enum.Material.WoodPlanks)
	-- Walkable front stairs (4 steps from Y = 0.5 up to floorY = 3.0 on local +Z)
	local stairZ0 = pos.Z + deckD * 0.5
	local numSteps = 4
	local stepH = (floorY - baseY) / numSteps
	for s = 1, numSteps do
		local sy = baseY + stepH * (s - 0.5)
		local sz = stairZ0 + (numSteps - s + 0.5) * 1.15
		makePart(m, "Stair_" .. s, Vector3.new(5.2, stepH, 1.2), CFrame.new(pos.X, sy, sz), C.PlankDark, Enum.Material.WoodPlanks)
	end
end

local function addWindow(m, name, cf, w, h, trimCol)
	makePart(m, name .. "_Glass", Vector3.new(w, h, 0.25), cf, C.WindowGlass, Enum.Material.Glass, {castShadow = false})
	makePart(m, name .. "_Frame", Vector3.new(w + 0.6, h + 0.6, 0.15), cf * CFrame.new(0, 0, -0.05), trimCol, Enum.Material.Wood, {castShadow = false})
end

-- HOUSE A: Traditional Teak & Teal Gable Stilt House
do
	local name = "BCF_Coast_StiltHouse_A_01"
	local pos = Vector3.new(295, CONFIG.BOARDWALK_Y, 745)
	local m = Instance.new("Model"); m.Name = name; m.Parent = fHouses
	makePivot(m, pos)

	local fy = CONFIG.HOUSE_FLOOR_Y -- 3.0
	addStiltsAndDeck(m, pos, 20, 20, fy, {-8.5, 0, 8.5}, {-8.5, 0, 8.5})

	-- Room box: W=18, D=14, H=10 centered at Z = -2 (leaves 5-stud front veranda at Z = +5..+10)
	local rz, rw, rd, rh = pos.Z - 2.0, 18.0, 14.0, 10.0
	makePart(m, "Wall_Back",  Vector3.new(rw, rh, 0.8), CFrame.new(pos.X, fy + rh*0.5, rz - rd*0.5 + 0.4), C.HouseA_Wall, Enum.Material.WoodPlanks)
	makePart(m, "Wall_Left",  Vector3.new(0.8, rh, rd), CFrame.new(pos.X - rw*0.5 + 0.4, fy + rh*0.5, rz), C.HouseA_Wall, Enum.Material.WoodPlanks)
	makePart(m, "Wall_Right", Vector3.new(0.8, rh, rd), CFrame.new(pos.X + rw*0.5 - 0.4, fy + rh*0.5, rz), C.HouseA_Wall, Enum.Material.WoodPlanks)
	-- Front wall split around 5x8 door
	local fz = rz + rd*0.5 - 0.4
	makePart(m, "Wall_FrontL", Vector3.new(6.5, rh, 0.8), CFrame.new(pos.X - 5.75, fy + rh*0.5, fz), C.HouseA_Wall, Enum.Material.WoodPlanks)
	makePart(m, "Wall_FrontR", Vector3.new(6.5, rh, 0.8), CFrame.new(pos.X + 5.75, fy + rh*0.5, fz), C.HouseA_Wall, Enum.Material.WoodPlanks)
	makePart(m, "Wall_FrontTop", Vector3.new(5.0, rh - CONFIG.DOOR_H, 0.8), CFrame.new(pos.X, fy + CONFIG.DOOR_H + (rh - CONFIG.DOOR_H)*0.5, fz), C.HouseA_Wall, Enum.Material.WoodPlanks)
	makePart(m, "Door_Wood", Vector3.new(CONFIG.DOOR_W, CONFIG.DOOR_H, 0.4), CFrame.new(pos.X, fy + CONFIG.DOOR_H*0.5, fz), C.PlankDark, Enum.Material.Wood)

	-- Windows
	addWindow(m, "Win_FL", CFrame.new(pos.X - 5.8, fy + 5.5, fz + 0.35), 3.4, 3.4, C.HouseA_Trim)
	addWindow(m, "Win_FR", CFrame.new(pos.X + 5.8, fy + 5.5, fz + 0.35), 3.4, 3.4, C.HouseA_Trim)
	addWindow(m, "Win_L",  CFrame.new(pos.X - rw*0.5 - 0.05, fy + 5.5, rz) * CFrame.Angles(0, -math.pi*0.5, 0), 4.0, 3.4, C.HouseA_Trim)
	addWindow(m, "Win_R",  CFrame.new(pos.X + rw*0.5 + 0.05, fy + 5.5, rz) * CFrame.Angles(0,  math.pi*0.5, 0), 4.0, 3.4, C.HouseA_Trim)

	-- Veranda posts & front rails (supported cleanly at both ends, leaving center 5.5 studs open for stairs)
	makePart(m, "PorchPost_L", Vector3.new(0.6, 8.5, 0.6), CFrame.new(pos.X - 9.2, fy + 4.25, pos.Z + 9.4), C.HouseA_Trim, Enum.Material.Wood)
	makePart(m, "PorchPost_R", Vector3.new(0.6, 8.5, 0.6), CFrame.new(pos.X + 9.2, fy + 4.25, pos.Z + 9.4), C.HouseA_Trim, Enum.Material.Wood)
	makePart(m, "RailPost_ML", Vector3.new(0.45, 3.0, 0.45), CFrame.new(pos.X - 2.9, fy + 1.5, pos.Z + 9.5), C.HouseA_Trim, Enum.Material.Wood)
	makePart(m, "RailPost_MR", Vector3.new(0.45, 3.0, 0.45), CFrame.new(pos.X + 2.9, fy + 1.5, pos.Z + 9.5), C.HouseA_Trim, Enum.Material.Wood)
	makePart(m, "PorchRail_L", Vector3.new(6.8, 0.4, 0.4), CFrame.new(pos.X - 6.1, fy + 2.8, pos.Z + 9.5), C.HouseA_Trim, Enum.Material.Wood)
	makePart(m, "PorchRail_R", Vector3.new(6.8, 0.4, 0.4), CFrame.new(pos.X + 6.1, fy + 2.8, pos.Z + 9.5), C.HouseA_Trim, Enum.Material.Wood)

	-- Gable Roof (pitched left-right slopes + gable triangles + veranda eave + ridge)
	local roofY = fy + rh
	makePart(m, "Ceiling_Slab", Vector3.new(rw - 0.2, 0.4, rd - 0.2), CFrame.new(pos.X, roofY - 0.2, rz), C.PlankDark, Enum.Material.Wood)
	local bz = rz - rd*0.5 + 0.4
	makePart(m, "Gable_Front",  Vector3.new(0.8, 4.8, rw*0.5), CFrame.new(pos.X - rw*0.25, roofY + 2.4, fz) * CFrame.Angles(0, math.pi*0.5, 0), C.HouseA_Trim, Enum.Material.Wood, {className="WedgePart"})
	makePart(m, "Gable_Front2", Vector3.new(0.8, 4.8, rw*0.5), CFrame.new(pos.X + rw*0.25, roofY + 2.4, fz) * CFrame.Angles(0, -math.pi*0.5, 0), C.HouseA_Trim, Enum.Material.Wood, {className="WedgePart"})
	makePart(m, "Gable_Back",   Vector3.new(0.8, 4.8, rw*0.5), CFrame.new(pos.X - rw*0.25, roofY + 2.4, bz) * CFrame.Angles(0, math.pi*0.5, 0), C.HouseA_Trim, Enum.Material.Wood, {className="WedgePart"})
	makePart(m, "Gable_Back2",  Vector3.new(0.8, 4.8, rw*0.5), CFrame.new(pos.X + rw*0.25, roofY + 2.4, bz) * CFrame.Angles(0, -math.pi*0.5, 0), C.HouseA_Trim, Enum.Material.Wood, {className="WedgePart"})
	makePart(m, "Roof_SlopeL", Vector3.new(12.2, 0.5, 22.5), CFrame.new(pos.X - 5.3, roofY + 2.3, pos.Z + 0.5) * CFrame.Angles(0, 0, math.rad(26)), C.HouseA_Roof, Enum.Material.DiamondPlate)
	makePart(m, "Roof_SlopeR", Vector3.new(12.2, 0.5, 22.5), CFrame.new(pos.X + 5.3, roofY + 2.3, pos.Z + 0.5) * CFrame.Angles(0, 0, math.rad(-26)), C.HouseA_Roof, Enum.Material.DiamondPlate)
	makePart(m, "Roof_Ridge",  Vector3.new(1.0, 0.6, 22.8), CFrame.new(pos.X, roofY + 4.9, pos.Z + 0.5), C.HouseA_Trim, Enum.Material.Metal)
	makePart(m, "Porch_Lantern", Vector3.new(0.8, 1.0, 0.8), CFrame.new(pos.X + 3.2, fy + 8.6, fz + 0.8), C.LanternGlow, Enum.Material.Neon, {castShadow=false, canCollide=false})

	local cnt = countModelParts(m)
	addLabel(m, "STILT HOUSE A (Teak/Teal)", string.format("%s (%dp)", name, cnt), 21)
	table.insert(summary, {name, cnt})
end

-- HOUSE B: Coastal Blue-Grey Fisherman Split-Roof Stilt House with Side Drying Deck
do
	local name = "BCF_Coast_StiltHouse_B_02"
	local pos = Vector3.new(350, CONFIG.BOARDWALK_Y, 745)
	local m = Instance.new("Model"); m.Name = name; m.Parent = fHouses
	makePivot(m, pos)

	local fy = CONFIG.HOUSE_FLOOR_Y
	addStiltsAndDeck(m, pos, 24, 18, fy, {-10.5, -3.5, 3.5, 10.5}, {-7.5, 0, 7.5})

	-- Main room shifted Left (X = -3, W = 15, D = 13, H = 10.5); Back wall raised & sloped side wedges seal shed roof 100%!
	local rx, rz, rw, rd, rh = pos.X - 3.0, pos.Z - 1.5, 15.0, 13.0, 10.5
	local backH = rh + 2.7
	makePart(m, "Wall_Back",  Vector3.new(rw, backH, 0.8), CFrame.new(rx, fy + backH*0.5, rz - rd*0.5 + 0.4), C.HouseB_Wall, Enum.Material.WoodPlanks)
	makePart(m, "Wall_Left",  Vector3.new(0.8, rh, rd), CFrame.new(rx - rw*0.5 + 0.4, fy + rh*0.5, rz), C.HouseB_Wall, Enum.Material.WoodPlanks)
	makePart(m, "Wall_Right", Vector3.new(0.8, rh, rd), CFrame.new(rx + rw*0.5 - 0.4, fy + rh*0.5, rz), C.HouseB_Wall, Enum.Material.WoodPlanks)
	makePart(m, "Wall_SlopeL", Vector3.new(0.8, 2.7, rd), CFrame.new(rx - rw*0.5 + 0.4, fy + rh + 1.35, rz) * CFrame.Angles(0, math.pi, 0), C.HouseB_Wall, Enum.Material.WoodPlanks, {className="WedgePart"})
	makePart(m, "Wall_SlopeR", Vector3.new(0.8, 2.7, rd), CFrame.new(rx + rw*0.5 - 0.4, fy + rh + 1.35, rz) * CFrame.Angles(0, math.pi, 0), C.HouseB_Wall, Enum.Material.WoodPlanks, {className="WedgePart"})
	makePart(m, "Ceiling_Slab", Vector3.new(rw - 0.2, 0.4, rd - 0.2), CFrame.new(rx, fy + rh - 0.2, rz), C.HouseB_Trim, Enum.Material.Wood)
	local fz = rz + rd*0.5 - 0.4
	makePart(m, "Wall_FrontL", Vector3.new(5.0, rh, 0.8), CFrame.new(rx - 5.0, fy + rh*0.5, fz), C.HouseB_Wall, Enum.Material.WoodPlanks)
	makePart(m, "Wall_FrontR", Vector3.new(5.0, rh, 0.8), CFrame.new(rx + 5.0, fy + rh*0.5, fz), C.HouseB_Wall, Enum.Material.WoodPlanks)
	makePart(m, "Wall_FrontTop", Vector3.new(5.0, rh - CONFIG.DOOR_H, 0.8), CFrame.new(rx, fy + CONFIG.DOOR_H + (rh - CONFIG.DOOR_H)*0.5, fz), C.HouseB_Wall, Enum.Material.WoodPlanks)
	makePart(m, "Door_Wood", Vector3.new(CONFIG.DOOR_W, CONFIG.DOOR_H, 0.4), CFrame.new(rx, fy + CONFIG.DOOR_H*0.5, fz), C.HouseB_Trim, Enum.Material.Wood)

	-- Accent trim band + windows
	makePart(m, "Trim_Base", Vector3.new(rw + 0.3, 1.2, rd + 0.3), CFrame.new(rx, fy + 0.6, rz), C.HouseB_Trim, Enum.Material.Wood)
	addWindow(m, "Win_F", CFrame.new(rx - 5.0, fy + 5.8, fz + 0.35), 3.2, 3.4, C.HouseB_Trim)
	addWindow(m, "Win_R", CFrame.new(rx + rw*0.5 + 0.05, fy + 5.8, rz) * CFrame.Angles(0, math.pi*0.5, 0), 4.4, 3.4, C.HouseB_Trim)
	addWindow(m, "Win_L", CFrame.new(rx - rw*0.5 - 0.05, fy + 5.8, rz) * CFrame.Angles(0, -math.pi*0.5, 0), 4.0, 3.4, C.HouseB_Trim)

	-- Side covered fishing veranda (Right side X = +4.5..+11.5) + full rail corner/stair posts (trimmed cleanly under side roof!)
	makePart(m, "SidePost_F", Vector3.new(0.6, 7.6, 0.6), CFrame.new(pos.X + 11.2, fy + 3.8, pos.Z + 8.4), C.HouseB_Trim, Enum.Material.Wood)
	makePart(m, "SidePost_B", Vector3.new(0.6, 7.6, 0.6), CFrame.new(pos.X + 11.2, fy + 3.8, pos.Z - 7.8), C.HouseB_Trim, Enum.Material.Wood)
	makePart(m, "RailPost_FL", Vector3.new(0.45, 3.0, 0.45), CFrame.new(pos.X - 11.3, fy + 1.5, pos.Z + 8.4), C.HouseB_Trim, Enum.Material.Wood)
	makePart(m, "RailPost_ML", Vector3.new(0.45, 3.0, 0.45), CFrame.new(pos.X - 3.3, fy + 1.5, pos.Z + 8.4), C.HouseB_Trim, Enum.Material.Wood)
	makePart(m, "RailPost_MR", Vector3.new(0.45, 3.0, 0.45), CFrame.new(pos.X + 3.2, fy + 1.5, pos.Z + 8.4), C.HouseB_Trim, Enum.Material.Wood)
	makePart(m, "SideRail_R", Vector3.new(0.4, 0.4, 16.4), CFrame.new(pos.X + 11.3, fy + 2.8, pos.Z + 0.3), C.HouseB_Trim, Enum.Material.Wood)
	makePart(m, "FrontRail_R", Vector3.new(8.2, 0.4, 0.4), CFrame.new(pos.X + 7.2, fy + 2.8, pos.Z + 8.4), C.HouseB_Trim, Enum.Material.Wood)
	makePart(m, "FrontRail_L", Vector3.new(8.2, 0.4, 0.4), CFrame.new(pos.X - 7.3, fy + 2.8, pos.Z + 8.4), C.HouseB_Trim, Enum.Material.Wood)

	-- Split-level sloped zinc roofs (distinct modern-rustic fisherman silhouette)
	makePart(m, "Roof_Main", Vector3.new(18.0, 0.5, 17.5), CFrame.new(rx, fy + rh + 1.4, rz + 0.5) * CFrame.Angles(math.rad(12), 0, 0), C.HouseB_Roof, Enum.Material.DiamondPlate)
	makePart(m, "Roof_SideShed", Vector3.new(9.0, 0.45, 18.5), CFrame.new(pos.X + 8.2, fy + 8.8, pos.Z + 0.2) * CFrame.Angles(0, 0, math.rad(-14)), C.HouseB_Roof, Enum.Material.DiamondPlate)
	makePart(m, "Porch_Lantern", Vector3.new(0.8, 1.0, 0.8), CFrame.new(rx + 3.2, fy + 8.8, fz + 0.8), C.LanternGlow, Enum.Material.Neon, {castShadow=false, canCollide=false})

	local cnt = countModelParts(m)
	addLabel(m, "STILT HOUSE B (Blue/Zinc)", string.format("%s (%dp)", name, cnt), 21)
	table.insert(summary, {name, cnt})
end

-- HOUSE C: Olive Sage & Ochre Thai Double-Tier Roof Stilt House
do
	local name = "BCF_Coast_StiltHouse_C_03"
	local pos = Vector3.new(408, CONFIG.BOARDWALK_Y, 745)
	local m = Instance.new("Model"); m.Name = name; m.Parent = fHouses
	makePivot(m, pos)

	local fy = CONFIG.HOUSE_FLOOR_Y
	addStiltsAndDeck(m, pos, 22, 20, fy, {-9.5, 0, 9.5}, {-8.5, 0, 8.5})

	-- Two-tone siding (Warm Ochre lower 4 studs + Olive Sage upper 6 studs)
	local rz, rw, rd, rh = pos.Z - 2.0, 18.0, 14.0, 10.0
	makePart(m, "Wall_Back_Lo",  Vector3.new(rw, 4.0, 0.8), CFrame.new(pos.X, fy + 2.0, rz - rd*0.5 + 0.4), C.HouseC_Lower, Enum.Material.WoodPlanks)
	makePart(m, "Wall_Back_Hi",  Vector3.new(rw, 6.0, 0.8), CFrame.new(pos.X, fy + 7.0, rz - rd*0.5 + 0.4), C.HouseC_Wall, Enum.Material.WoodPlanks)
	makePart(m, "Wall_Left_Lo",  Vector3.new(0.8, 4.0, rd), CFrame.new(pos.X - rw*0.5 + 0.4, fy + 2.0, rz), C.HouseC_Lower, Enum.Material.WoodPlanks)
	makePart(m, "Wall_Left_Hi",  Vector3.new(0.8, 6.0, rd), CFrame.new(pos.X - rw*0.5 + 0.4, fy + 7.0, rz), C.HouseC_Wall, Enum.Material.WoodPlanks)
	makePart(m, "Wall_Right_Lo", Vector3.new(0.8, 4.0, rd), CFrame.new(pos.X + rw*0.5 - 0.4, fy + 2.0, rz), C.HouseC_Lower, Enum.Material.WoodPlanks)
	makePart(m, "Wall_Right_Hi", Vector3.new(0.8, 6.0, rd), CFrame.new(pos.X + rw*0.5 - 0.4, fy + 7.0, rz), C.HouseC_Wall, Enum.Material.WoodPlanks)
	local fz = rz + rd*0.5 - 0.4
	makePart(m, "Wall_FrontL", Vector3.new(6.5, rh, 0.8), CFrame.new(pos.X - 5.75, fy + rh*0.5, fz), C.HouseC_Wall, Enum.Material.WoodPlanks)
	makePart(m, "Wall_FrontR", Vector3.new(6.5, rh, 0.8), CFrame.new(pos.X + 5.75, fy + rh*0.5, fz), C.HouseC_Wall, Enum.Material.WoodPlanks)
	makePart(m, "Wall_FrontTop", Vector3.new(5.0, rh - CONFIG.DOOR_H, 0.8), CFrame.new(pos.X, fy + CONFIG.DOOR_H + (rh - CONFIG.DOOR_H)*0.5, fz), C.HouseC_Wall, Enum.Material.WoodPlanks)
	makePart(m, "Door_Wood", Vector3.new(CONFIG.DOOR_W, CONFIG.DOOR_H, 0.4), CFrame.new(pos.X, fy + CONFIG.DOOR_H*0.5, fz), C.HouseC_Roof, Enum.Material.Wood)

	addWindow(m, "Win_FL", CFrame.new(pos.X - 5.8, fy + 5.8, fz + 0.35), 3.4, 3.2, C.HouseC_Lower)
	addWindow(m, "Win_FR", CFrame.new(pos.X + 5.8, fy + 5.8, fz + 0.35), 3.4, 3.2, C.HouseC_Lower)
	addWindow(m, "Win_L",  CFrame.new(pos.X - rw*0.5 - 0.05, fy + 5.8, rz) * CFrame.Angles(0, -math.pi*0.5, 0), 4.0, 3.2, C.HouseC_Lower)
	addWindow(m, "Win_R",  CFrame.new(pos.X + rw*0.5 + 0.05, fy + 5.8, rz) * CFrame.Angles(0,  math.pi*0.5, 0), 4.0, 3.2, C.HouseC_Lower)

	-- Wrap-around porch posts & rails
	makePart(m, "PorchPost_L", Vector3.new(0.6, 8.2, 0.6), CFrame.new(pos.X - 10.2, fy + 4.1, pos.Z + 9.4), C.HouseC_Roof, Enum.Material.Wood)
	makePart(m, "PorchPost_R", Vector3.new(0.6, 8.2, 0.6), CFrame.new(pos.X + 10.2, fy + 4.1, pos.Z + 9.4), C.HouseC_Roof, Enum.Material.Wood)
	makePart(m, "RailPost_ML", Vector3.new(0.45, 3.0, 0.45), CFrame.new(pos.X - 3.1, fy + 1.5, pos.Z + 9.5), C.HouseC_Roof, Enum.Material.Wood)
	makePart(m, "RailPost_MR", Vector3.new(0.45, 3.0, 0.45), CFrame.new(pos.X + 3.1, fy + 1.5, pos.Z + 9.5), C.HouseC_Roof, Enum.Material.Wood)
	makePart(m, "PorchRail_L", Vector3.new(7.4, 0.4, 0.4), CFrame.new(pos.X - 6.7, fy + 2.8, pos.Z + 9.5), C.HouseC_Lower, Enum.Material.Wood)
	makePart(m, "PorchRail_R", Vector3.new(7.4, 0.4, 0.4), CFrame.new(pos.X + 6.7, fy + 2.8, pos.Z + 9.5), C.HouseC_Lower, Enum.Material.Wood)

	-- Front-back pitched Thai roof + sealed left/right gables + ceiling + lower veranda eave
	local roofY = fy + rh
	makePart(m, "Ceiling_Slab",  Vector3.new(rw - 0.2, 0.4, rd - 0.2), CFrame.new(pos.X, roofY - 0.2, rz), C.HouseC_Roof, Enum.Material.Wood)
	makePart(m, "Gable_Left_B",  Vector3.new(0.8, 4.8, rd*0.5), CFrame.new(pos.X - rw*0.5 + 0.4, roofY + 2.4, rz - rd*0.25), C.HouseC_Wall, Enum.Material.WoodPlanks, {className="WedgePart"})
	makePart(m, "Gable_Left_F",  Vector3.new(0.8, 4.8, rd*0.5), CFrame.new(pos.X - rw*0.5 + 0.4, roofY + 2.4, rz + rd*0.25) * CFrame.Angles(0, math.pi, 0), C.HouseC_Wall, Enum.Material.WoodPlanks, {className="WedgePart"})
	makePart(m, "Gable_Right_B", Vector3.new(0.8, 4.8, rd*0.5), CFrame.new(pos.X + rw*0.5 - 0.4, roofY + 2.4, rz - rd*0.25), C.HouseC_Wall, Enum.Material.WoodPlanks, {className="WedgePart"})
	makePart(m, "Gable_Right_F", Vector3.new(0.8, 4.8, rd*0.5), CFrame.new(pos.X + rw*0.5 - 0.4, roofY + 2.4, rz + rd*0.25) * CFrame.Angles(0, math.pi, 0), C.HouseC_Wall, Enum.Material.WoodPlanks, {className="WedgePart"})
	makePart(m, "Roof_BackSlope",  Vector3.new(23.5, 0.5, 11.0), CFrame.new(pos.X, roofY + 2.5, rz - 4.5) * CFrame.Angles(math.rad(-28), 0, 0), C.HouseC_Roof, Enum.Material.WoodPlanks)
	makePart(m, "Roof_FrontSlope", Vector3.new(23.5, 0.5, 11.0), CFrame.new(pos.X, roofY + 2.5, rz + 4.5) * CFrame.Angles(math.rad(28), 0, 0), C.HouseC_Roof, Enum.Material.WoodPlanks)
	makePart(m, "Roof_PorchEave",  Vector3.new(23.5, 0.4, 6.2),  CFrame.new(pos.X, fy + 8.6, pos.Z + 7.6) * CFrame.Angles(math.rad(14), 0, 0), C.HouseC_Roof, Enum.Material.WoodPlanks)
	makePart(m, "Roof_Ridge",      Vector3.new(23.8, 0.6, 0.9),  CFrame.new(pos.X, roofY + 5.1, rz), C.HouseC_Lower, Enum.Material.Wood)
	makePart(m, "Porch_Lantern",   Vector3.new(0.8, 1.0, 0.8),   CFrame.new(pos.X - 3.2, fy + 8.2, fz + 0.8), C.LanternGlow, Enum.Material.Neon, {castShadow=false, canCollide=false})

	local cnt = countModelParts(m)
	addLabel(m, "STILT HOUSE C (Sage/Ochre)", string.format("%s (%dp)", name, cnt), 21)
	table.insert(summary, {name, cnt})
end

-- ============================================================================
-- 03. WATERFRONT PROPS (Thai Sala, Wooden Pier, Longtail Boat)
-- ============================================================================

-- 3A. SALA RIM NAM (Thai Waterfront Pavilion, walkable at Y = 0.5!)
do
	local name = "BCF_Coast_Sala_01"
	local pos = Vector3.new(295, CONFIG.BOARDWALK_Y, 800)
	local m = Instance.new("Model"); m.Name = name; m.Parent = fProps
	makePivot(m, pos)

	-- Stilts down to Y = -4.5
	for _, sx in ipairs({-6.2, 0, 6.2}) do
		for _, sz in ipairs({-6.2, 6.2}) do
			makePart(m, "Sala_Stilt", Vector3.new(0.8, 4.7, 0.8), CFrame.new(pos.X + sx, -2.15, pos.Z + sz), C.Piling, Enum.Material.Wood)
		end
	end
	-- Platform deck (14x14, top Y = 0.5)
	makePart(m, "Sala_Deck", Vector3.new(14.0, 0.6, 14.0), CFrame.new(pos.X, pos.Y - 0.3, pos.Z), C.PlankMain, Enum.Material.WoodPlanks)

	-- 4 Teak corner columns
	for _, sx in ipairs({-5.8, 5.8}) do
		for _, sz in ipairs({-5.8, 5.8}) do
			makePart(m, "Sala_Column", Vector3.new(0.85, 10.0, 0.85), CFrame.new(pos.X + sx, pos.Y + 5.0, pos.Z + sz), C.PlankDark, Enum.Material.Wood)
		end
	end

	-- 3-sided wooden benches + backrests (North -Z is open entrance!)
	makePart(m, "Bench_S", Vector3.new(10.6, 0.4, 2.0), CFrame.new(pos.X, pos.Y + 1.6, pos.Z + 5.4), C.PlankMain, Enum.Material.WoodPlanks)
	makePart(m, "Bench_W", Vector3.new(2.0, 0.4, 10.6), CFrame.new(pos.X - 5.4, pos.Y + 1.6, pos.Z), C.PlankMain, Enum.Material.WoodPlanks)
	makePart(m, "Bench_E", Vector3.new(2.0, 0.4, 10.6), CFrame.new(pos.X + 5.4, pos.Y + 1.6, pos.Z), C.PlankMain, Enum.Material.WoodPlanks)
	makePart(m, "Rail_S",  Vector3.new(11.8, 0.4, 0.35), CFrame.new(pos.X, pos.Y + 3.1, pos.Z + 6.4), C.RailWood, Enum.Material.Wood)
	makePart(m, "Rail_W",  Vector3.new(0.35, 0.4, 11.8), CFrame.new(pos.X - 6.4, pos.Y + 3.1, pos.Z), C.RailWood, Enum.Material.Wood)
	makePart(m, "Rail_E",  Vector3.new(0.35, 0.4, 11.8), CFrame.new(pos.X + 6.4, pos.Y + 3.1, pos.Z), C.RailWood, Enum.Material.Wood)

	-- Perimeter roof eaves beams
	makePart(m, "Beam_N", Vector3.new(12.6, 0.7, 0.7), CFrame.new(pos.X, pos.Y + 9.7, pos.Z - 5.8), C.PlankDark, Enum.Material.Wood)
	makePart(m, "Beam_S", Vector3.new(12.6, 0.7, 0.7), CFrame.new(pos.X, pos.Y + 9.7, pos.Z + 5.8), C.PlankDark, Enum.Material.Wood)
	makePart(m, "Beam_W", Vector3.new(0.7, 0.7, 12.6), CFrame.new(pos.X - 5.8, pos.Y + 9.7, pos.Z), C.PlankDark, Enum.Material.Wood)
	makePart(m, "Beam_E", Vector3.new(0.7, 0.7, 12.6), CFrame.new(pos.X + 5.8, pos.Y + 9.7, pos.Z), C.PlankDark, Enum.Material.Wood)

	-- 2-Tier Thai Roof (Lower wide skirt + Upper steep gable + Golden Ridge Finials!)
	local ry = pos.Y + 10.0
	makePart(m, "Roof_LowL", Vector3.new(10.0, 0.45, 18.2), CFrame.new(pos.X - 4.8, ry + 1.4, pos.Z) * CFrame.Angles(0, 0, math.rad(22)), C.SalaRoof, Enum.Material.WoodPlanks)
	makePart(m, "Roof_LowR", Vector3.new(10.0, 0.45, 18.2), CFrame.new(pos.X + 4.8, ry + 1.4, pos.Z) * CFrame.Angles(0, 0, math.rad(-22)), C.SalaRoof, Enum.Material.WoodPlanks)
	makePart(m, "Roof_TopL", Vector3.new(6.8, 0.45, 15.2),  CFrame.new(pos.X - 2.3, ry + 4.8, pos.Z) * CFrame.Angles(0, 0, math.rad(42)), C.SalaRoof, Enum.Material.WoodPlanks)
	makePart(m, "Roof_TopR", Vector3.new(6.8, 0.45, 15.2),  CFrame.new(pos.X + 2.3, ry + 4.8, pos.Z) * CFrame.Angles(0, 0, math.rad(-42)), C.SalaRoof, Enum.Material.WoodPlanks)
	makePart(m, "Roof_Ridge", Vector3.new(0.8, 0.7, 16.0),  CFrame.new(pos.X, ry + 7.2, pos.Z), C.SalaTrim, Enum.Material.Wood)
	makePart(m, "Finial_N",   Vector3.new(0.5, 2.2, 0.5),   CFrame.new(pos.X, ry + 8.1, pos.Z - 7.8) * CFrame.Angles(math.rad(-20), 0, 0), C.SalaTrim, Enum.Material.Wood, {castShadow=false})
	makePart(m, "Finial_S",   Vector3.new(0.5, 2.2, 0.5),   CFrame.new(pos.X, ry + 8.1, pos.Z + 7.8) * CFrame.Angles(math.rad(20), 0, 0), C.SalaTrim, Enum.Material.Wood, {castShadow=false})
	makePart(m, "Sala_Lantern", Vector3.new(1.0, 1.4, 1.0), CFrame.new(pos.X, ry - 0.8, pos.Z), C.LanternGlow, Enum.Material.Neon, {castShadow=false, canCollide=false})

	local cnt = countModelParts(m)
	addLabel(m, "SALA RIM NAM (Pavilion)", string.format("%s (%dp)", name, cnt), 20)
	table.insert(summary, {name, cnt})
end

-- 3B. WOODEN PIER (Timber Jetty, W = 10, L = 28, deck Y = 0.5)
do
	local name = "BCF_Coast_Pier_01"
	local pos = Vector3.new(350, CONFIG.BOARDWALK_Y, 792) -- Pivot at North entry end; extends +Z to 820
	local m = Instance.new("Model"); m.Name = name; m.Parent = fProps
	makePivot(m, pos)

	local L = 28.0
	local zMid = pos.Z + L * 0.5
	-- Main timber deck + side toe curbs + under-beams
	makePart(m, "Pier_Deck",    Vector3.new(10.0, 0.6, L), CFrame.new(pos.X, pos.Y - 0.3, zMid), C.PlankMain, Enum.Material.WoodPlanks)
	makePart(m, "Pier_StringL", Vector3.new(0.7, 0.8, L),  CFrame.new(pos.X - 4.2, pos.Y - 0.9, zMid), C.PlankDark, Enum.Material.Wood)
	makePart(m, "Pier_StringR", Vector3.new(0.7, 0.8, L),  CFrame.new(pos.X + 4.2, pos.Y - 0.9, zMid), C.PlankDark, Enum.Material.Wood)
	makePart(m, "Pier_CurbL",   Vector3.new(0.5, 0.35, L), CFrame.new(pos.X - 4.75, pos.Y + 0.17, zMid), C.RailWood, Enum.Material.Wood)
	makePart(m, "Pier_CurbR",   Vector3.new(0.5, 0.35, L), CFrame.new(pos.X + 4.75, pos.Y + 0.17, zMid), C.RailWood, Enum.Material.Wood)

	-- 10 Timber pilings (rising slightly above deck as mooring bollards!)
	for i, dz in ipairs({1.5, 8.0, 14.5, 21.0, 26.8}) do
		local rise = (i == 1 or i == 5) and 2.4 or 1.4
		local h = rise + 6.0
		local yMid = (pos.Y + rise - 6.0) * 0.5
		makePart(m, "Piling_L_" .. i, Vector3.new(1.0, h, 1.0), CFrame.new(pos.X - 4.9, yMid, pos.Z + dz), C.Piling, Enum.Material.Wood, {shape=Enum.PartType.Cylinder,})
		makePart(m, "Piling_R_" .. i, Vector3.new(1.0, h, 1.0), CFrame.new(pos.X + 4.9, yMid, pos.Z + dz), C.Piling, Enum.Material.Wood, {shape=Enum.PartType.Cylinder,})
	end
	-- Wait: Roblox Cylinder axis is local X! Rotate 90 deg around Z so pilings stand vertically!
	for _, p in ipairs(m:GetChildren()) do
		if string.find(p.Name, "Piling_") then
			local h = p.Size.Y
			p.Size = Vector3.new(h, 1.0, 1.0)
			p.CFrame = p.CFrame * CFrame.Angles(0, 0, math.pi * 0.5)
		end
	end

	-- 3 Rubber tire bumpers along East docking side
	for i, dz in ipairs({7.0, 15.0, 23.0}) do
		makePart(m, "TireBumper_" .. i, Vector3.new(0.8, 2.0, 2.0), CFrame.new(pos.X + 5.2, pos.Y - 1.2, pos.Z + dz), C.TireBlack, Enum.Material.Asphalt, {
			shape = Enum.PartType.Cylinder, castShadow = false
		})
	end

	-- End lantern post on West tip
	makePart(m, "Lantern_Post", Vector3.new(0.5, 8.5, 0.5), CFrame.new(pos.X - 4.2, pos.Y + 4.25, pos.Z + L - 1.2), C.Piling, Enum.Material.Wood)
	makePart(m, "Lantern_Arm",  Vector3.new(1.8, 0.35, 0.35), CFrame.new(pos.X - 3.4, pos.Y + 8.3, pos.Z + L - 1.2), C.MetalDark, Enum.Material.Metal)
	makePart(m, "Lantern_Glow", Vector3.new(0.8, 1.0, 0.8), CFrame.new(pos.X - 2.6, pos.Y + 7.8, pos.Z + L - 1.2), C.LanternGlow, Enum.Material.Neon, {castShadow=false, canCollide=false})

	local cnt = countModelParts(m)
	addLabel(m, "WOODEN PIER (Jetty)", string.format("%s (%dp)", name, cnt), 12)
	table.insert(summary, {name, cnt})
end

-- 3C. THAI LONGTAIL BOAT (เรือหางยาว, floating at WATER_Y = -2.0!)
do
	local name = "BCF_Coast_LongtailBoat_01"
	local pos = Vector3.new(382, CONFIG.WATER_Y, 806) -- Parked right beside Pier!
	local m = Instance.new("Model"); m.Name = name; m.Parent = fProps
	makePivot(m, pos)

	local wy = pos.Y
	-- Main hull bottom + tapered bow/stern wedges + raised gunwales
	makePart(m, "Hull_Bottom", Vector3.new(4.2, 0.6, 14.0), CFrame.new(pos.X, wy - 0.1, pos.Z), C.BoatHull, Enum.Material.WoodPlanks)
	makePart(m, "Hull_SideL",  Vector3.new(0.45, 1.6, 14.4), CFrame.new(pos.X - 2.15, wy + 0.6, pos.Z) * CFrame.Angles(0, 0, math.rad(12)), C.BoatHull, Enum.Material.WoodPlanks)
	makePart(m, "Hull_SideR",  Vector3.new(0.45, 1.6, 14.4), CFrame.new(pos.X + 2.15, wy + 0.6, pos.Z) * CFrame.Angles(0, 0, math.rad(-12)), C.BoatHull, Enum.Material.WoodPlanks)
	makePart(m, "Hull_TrimL",  Vector3.new(0.55, 0.3, 14.6), CFrame.new(pos.X - 2.35, wy + 1.45, pos.Z), C.BoatTrim, Enum.Material.Wood)
	makePart(m, "Hull_TrimR",  Vector3.new(0.55, 0.3, 14.6), CFrame.new(pos.X + 2.35, wy + 1.45, pos.Z), C.BoatTrim, Enum.Material.Wood)
	-- Tapered Bow (front +Z) & Stern (rear -Z)
	makePart(m, "Bow_Deck",    Vector3.new(3.4, 1.4, 4.4), CFrame.new(pos.X, wy + 0.6, pos.Z + 8.8) * CFrame.Angles(math.rad(-14), 0, 0), C.BoatHull, Enum.Material.WoodPlanks)
	makePart(m, "Stern_Deck",  Vector3.new(3.6, 1.3, 3.2), CFrame.new(pos.X, wy + 0.55, pos.Z - 8.2) * CFrame.Angles(math.rad(10), 0, 0), C.BoatHull, Enum.Material.WoodPlanks)
	-- Iconic Upswept Thai Bowstem (หัวเรือเชิด) + Colorful Cloth Ribbons (ผ้าผูกหัวเรือ)
	makePart(m, "Bow_Stem",    Vector3.new(0.65, 5.2, 0.8), CFrame.new(pos.X, wy + 3.0, pos.Z + 11.4) * CFrame.Angles(math.rad(28), 0, 0), C.BoatHull, Enum.Material.Wood)
	makePart(m, "Ribbon_Red",  Vector3.new(0.9, 1.8, 0.3),  CFrame.new(pos.X - 0.3, wy + 3.9, pos.Z + 11.7) * CFrame.Angles(0, 0, math.rad(12)), C.RibbonRed, Enum.Material.Fabric, {castShadow=false})
	makePart(m, "Ribbon_Yel",  Vector3.new(0.9, 1.6, 0.3),  CFrame.new(pos.X + 0.3, wy + 3.6, pos.Z + 11.6) * CFrame.Angles(0, 0, math.rad(-14)), C.RibbonYellow, Enum.Material.Fabric, {castShadow=false})
	makePart(m, "Ribbon_Cyn",  Vector3.new(0.85, 1.5, 0.3), CFrame.new(pos.X, wy + 3.2, pos.Z + 11.4) * CFrame.Angles(math.rad(15), 0, 0), C.RibbonCyan, Enum.Material.Fabric, {castShadow=false})

	-- 4 Interior cross benches
	for i, dz in ipairs({-3.6, -0.8, 2.0, 4.8}) do
		makePart(m, "Seat_" .. i, Vector3.new(3.9, 0.3, 1.1), CFrame.new(pos.X, wy + 0.85, pos.Z + dz), C.PlankMain, Enum.Material.WoodPlanks)
	end

	-- Lightweight passenger sun canopy (4 slender poles + fabric top)
	for i, cpos in ipairs({{-2.0,-3.2},{2.0,-3.2},{-2.0,3.8},{2.0,3.8}}) do
		makePart(m, "CanopyPost_" .. i, Vector3.new(0.22, 4.2, 0.22), CFrame.new(pos.X + cpos[1], wy + 3.4, pos.Z + cpos[2]), C.MetalDark, Enum.Material.Metal, {castShadow=false})
	end
	makePart(m, "Canopy_Roof", Vector3.new(4.8, 0.25, 8.2), CFrame.new(pos.X, wy + 5.5, pos.Z + 0.3), C.BoatCanopy, Enum.Material.Fabric)

	-- Iconic Rear Engine + Longtail Propeller Shaft (เครื่องท้ายเรือหางยาว!)
	makePart(m, "Engine_Mount", Vector3.new(0.6, 1.2, 0.6), CFrame.new(pos.X, wy + 1.6, pos.Z - 9.2), C.MetalDark, Enum.Material.Metal)
	makePart(m, "Engine_Block", Vector3.new(1.8, 1.5, 2.2), CFrame.new(pos.X, wy + 2.4, pos.Z - 8.8), C.MetalDark, Enum.Material.DiamondPlate)
	makePart(m, "Longtail_Shaft", Vector3.new(0.25, 0.25, 7.6), CFrame.new(pos.X, wy + 0.8, pos.Z - 12.4) * CFrame.Angles(math.rad(-26), 0, 0), Color3.fromHex("adb4bc"), Enum.Material.Metal)
	makePart(m, "Propeller", Vector3.new(1.1, 0.2, 0.35), CFrame.new(pos.X, wy - 0.8, pos.Z - 15.8), C.SalaTrim, Enum.Material.Metal, {castShadow=false})

	local cnt = countModelParts(m)
	addLabel(m, "LONGTAIL BOAT (เรือหางยาว)", string.format("%s (%dp)", name, cnt), 11)
	table.insert(summary, {name, cnt})
end

-- ============================================================================
-- 04. ELEVATED WOODEN BOARDWALKS & MARSH GRASS TUFTS
-- ============================================================================

-- 4A. Elevated Boardwalk Straight (W = 8, L = 24, deck top Y = 0.5, rails both sides)
do
	local name = "BCF_Coast_Boardwalk_Straight_01"
	local pos = Vector3.new(460, CONFIG.BOARDWALK_Y, 745)
	local m = Instance.new("Model"); m.Name = name; m.Parent = fBoardwalk
	makePivot(m, pos)

	local L = 24.0
	makePart(m, "Deck",    Vector3.new(8.0, 0.5, L), CFrame.new(pos.X, pos.Y - 0.25, pos.Z), C.PlankMain, Enum.Material.WoodPlanks)
	makePart(m, "Beam_L",  Vector3.new(0.55, 0.65, L), CFrame.new(pos.X - 3.3, pos.Y - 0.82, pos.Z), C.PlankDark, Enum.Material.Wood)
	makePart(m, "Beam_R",  Vector3.new(0.55, 0.65, L), CFrame.new(pos.X + 3.3, pos.Y - 0.82, pos.Z), C.PlankDark, Enum.Material.Wood)
	-- 6 Pilings down to Y = -5.0
	for i, dz in ipairs({-10.5, 0.0, 10.5}) do
		makePart(m, "Piling_L_"..i, Vector3.new(0.75, 4.8, 0.75), CFrame.new(pos.X - 3.3, pos.Y - 3.0, pos.Z + dz), C.Piling, Enum.Material.Wood)
		makePart(m, "Piling_R_"..i, Vector3.new(0.75, 4.8, 0.75), CFrame.new(pos.X + 3.3, pos.Y - 3.0, pos.Z + dz), C.Piling, Enum.Material.Wood)
	end
	-- Wooden railings both sides (Y = 0.5..3.6)
	for _, sx in ipairs({-3.75, 3.75}) do
		local tag = (sx < 0) and "L" or "R"
		makePart(m, "TopRail_"..tag, Vector3.new(0.32, 0.28, L), CFrame.new(pos.X + sx, pos.Y + 3.0, pos.Z), C.RailWood, Enum.Material.Wood)
		makePart(m, "MidRail_"..tag, Vector3.new(0.24, 0.22, L), CFrame.new(pos.X + sx, pos.Y + 1.65, pos.Z), C.RailWood, Enum.Material.Wood)
		for i, dz in ipairs({-11.0, -3.7, 3.7, 11.0}) do
			makePart(m, "Post_"..tag.."_"..i, Vector3.new(0.36, 3.1, 0.36), CFrame.new(pos.X + sx, pos.Y + 1.55, pos.Z + dz), C.PlankDark, Enum.Material.Wood)
		end
	end

	local cnt = countModelParts(m)
	addLabel(m, "BOARDWALK STRAIGHT (8x24)", string.format("%s (%dp)", name, cnt), 10)
	table.insert(summary, {name, cnt})
end

-- 4B. Elevated Boardwalk Corner / Landing (12 x 12, open N & E, railed S & W)
do
	local name = "BCF_Coast_Boardwalk_Corner_01"
	local pos = Vector3.new(460, CONFIG.BOARDWALK_Y, 795)
	local m = Instance.new("Model"); m.Name = name; m.Parent = fBoardwalk
	makePivot(m, pos)

	makePart(m, "Deck", Vector3.new(12.0, 0.5, 12.0), CFrame.new(pos.X, pos.Y - 0.25, pos.Z), C.PlankMain, Enum.Material.WoodPlanks)
	for ix, sx in ipairs({-4.8, 4.8}) do
		for iz, sz in ipairs({-4.8, 4.8}) do
			makePart(m, "Piling_"..ix.."_"..iz, Vector3.new(0.8, 5.0, 0.8), CFrame.new(pos.X + sx, pos.Y - 3.0, pos.Z + sz), C.Piling, Enum.Material.Wood)
		end
	end
	-- Outer railings on South (+Z) and West (-X)
	makePart(m, "TopRail_S", Vector3.new(12.0, 0.28, 0.32), CFrame.new(pos.X, pos.Y + 3.0, pos.Z + 5.75), C.RailWood, Enum.Material.Wood)
	makePart(m, "MidRail_S", Vector3.new(12.0, 0.22, 0.24), CFrame.new(pos.X, pos.Y + 1.65, pos.Z + 5.75), C.RailWood, Enum.Material.Wood)
	makePart(m, "TopRail_W", Vector3.new(0.32, 0.28, 12.0), CFrame.new(pos.X - 5.75, pos.Y + 3.0, pos.Z), C.RailWood, Enum.Material.Wood)
	makePart(m, "MidRail_W", Vector3.new(0.24, 0.22, 12.0), CFrame.new(pos.X - 5.75, pos.Y + 1.65, pos.Z), C.RailWood, Enum.Material.Wood)
	for i, pt in ipairs({{-5.75, 5.75}, {0, 5.75}, {5.75, 5.75}, {-5.75, 0}, {-5.75, -5.75}}) do
		makePart(m, "Post_"..i, Vector3.new(0.38, 3.1, 0.38), CFrame.new(pos.X + pt[1], pos.Y + 1.55, pos.Z + pt[2]), C.PlankDark, Enum.Material.Wood)
	end

	local cnt = countModelParts(m)
	addLabel(m, "BOARDWALK CORNER (12x12)", string.format("%s (%dp)", name, cnt), 10)
	table.insert(summary, {name, cnt})
end

-- 4C. Boardwalk Sidewalk Entry Connector (W = 8, L = 12, with entry lantern posts)
do
	local name = "BCF_Coast_Boardwalk_Entry_01"
	local pos = Vector3.new(430, CONFIG.BOARDWALK_Y, 678) -- Snapped cleanly to Ref_SidewalkApron at Z = 672!
	local m = Instance.new("Model"); m.Name = name; m.Parent = fBoardwalk
	makePivot(m, pos)

	local L = 12.0
	makePart(m, "Deck", Vector3.new(8.0, 0.5, L), CFrame.new(pos.X, pos.Y - 0.25, pos.Z), C.PlankMain, Enum.Material.WoodPlanks)
	makePart(m, "Threshold", Vector3.new(8.4, 0.12, 1.2), CFrame.new(pos.X, pos.Y + 0.04, pos.Z - L*0.5 + 0.5), C.PlankDark, Enum.Material.Wood)
	for i, sx in ipairs({-3.3, 3.3}) do
		makePart(m, "Piling_F_"..i, Vector3.new(0.75, 4.8, 0.75), CFrame.new(pos.X + sx, pos.Y - 3.0, pos.Z + 4.5), C.Piling, Enum.Material.Wood)
	end
	for _, sx in ipairs({-3.75, 3.75}) do
		local tag = (sx < 0) and "L" or "R"
		makePart(m, "TopRail_"..tag, Vector3.new(0.32, 0.28, L), CFrame.new(pos.X + sx, pos.Y + 3.0, pos.Z), C.RailWood, Enum.Material.Wood)
		makePart(m, "MidRail_"..tag, Vector3.new(0.24, 0.22, L), CFrame.new(pos.X + sx, pos.Y + 1.65, pos.Z), C.RailWood, Enum.Material.Wood)
		makePart(m, "EntryPost_"..tag, Vector3.new(0.6, 5.2, 0.6), CFrame.new(pos.X + sx, pos.Y + 2.6, pos.Z - L*0.5 + 0.4), C.PlankDark, Enum.Material.Wood)
		makePart(m, "EntryGlow_"..tag, Vector3.new(0.55, 0.7, 0.55), CFrame.new(pos.X + sx, pos.Y + 5.5, pos.Z - L*0.5 + 0.4), C.LanternGlow, Enum.Material.Neon, {castShadow=false, canCollide=false})
		makePart(m, "EndPost_"..tag, Vector3.new(0.36, 3.1, 0.36), CFrame.new(pos.X + sx, pos.Y + 1.55, pos.Z + L*0.5 - 0.5), C.PlankDark, Enum.Material.Wood)
	end

	local cnt = countModelParts(m)
	addLabel(m, "BOARDWALK ENTRY (8x12)", string.format("%s (%dp)", name, cnt), 11)
	table.insert(summary, {name, cnt})
end

-- 4D. Marsh Grass Low Clump (กอหญ้าริมเลนแบบเตี้ย)
do
	local name = "BCF_Coast_MarshGrass_01"
	local pos = Vector3.new(464, CONFIG.MUD_Y, 680)
	local m = Instance.new("Model"); m.Name = name; m.Parent = fBoardwalk
	makePivot(m, pos)

	local blades = {
		{dx= 0.0, dz= 0.0, h=3.0, tx= 8,  tz= 6,  col=C.GrassA},
		{dx= 0.9, dz= 0.5, h=2.7, tx= 18, tz=-14, col=C.GrassB},
		{dx=-0.9, dz= 0.6, h=2.8, tx=-16, tz= 14, col=C.GrassA},
		{dx= 0.7, dz=-0.8, h=2.5, tx= 20, tz= 16, col=C.GrassB},
		{dx=-0.8, dz=-0.7, h=2.6, tx=-18, tz=-18, col=C.GrassA},
		{dx= 1.5, dz=-0.1, h=2.2, tx= 28, tz= 4,  col=C.GrassB},
		{dx=-1.4, dz= 0.1, h=2.3, tx=-26, tz=-8,  col=C.GrassA},
		{dx= 0.1, dz= 1.4, h=2.4, tx= 4,  tz= 26, col=C.GrassB},
		{dx=-0.2, dz=-1.3, h=2.3, tx=-6,  tz=-24, col=C.GrassA},
	}
	for i, b in ipairs(blades) do
		local cf = CFrame.new(pos.X + b.dx, pos.Y + b.h * 0.42, pos.Z + b.dz) * CFrame.Angles(math.rad(b.tx), math.rad(i*25), math.rad(b.tz))
		makePart(m, "Blade_"..i, Vector3.new(0.45, b.h, 0.18), cf, b.col, Enum.Material.Grass, {canCollide=false, castShadow=false})
	end

	local cnt = countModelParts(m)
	addLabel(m, "MARSH GRASS LOW", string.format("%s (%dp)", name, cnt), 7)
	table.insert(summary, {name, cnt})
end

-- 4E. Marsh Grass Tall Cattails (กอกก/ธูปฤาษีริมเลน)
do
	local name = "BCF_Coast_MarshGrass_02"
	local pos = Vector3.new(484, CONFIG.MUD_Y, 680)
	local m = Instance.new("Model"); m.Name = name; m.Parent = fBoardwalk
	makePivot(m, pos)

	local reeds = {
		{dx= 0.0, dz= 0.0, h=5.0, tx= 6,  tz=-6,  col=C.GrassA, head=true},
		{dx= 0.9, dz= 0.7, h=4.6, tx= 14, tz= 10, col=C.GrassB, head=true},
		{dx=-0.9, dz=-0.6, h=4.8, tx=-12, tz=-12, col=C.GrassA, head=true},
		{dx= 1.3, dz=-0.5, h=3.8, tx= 22, tz=-14, col=C.GrassB, head=false},
		{dx=-1.3, dz= 0.6, h=3.9, tx=-22, tz= 14, col=C.GrassA, head=false},
		{dx= 0.3, dz= 1.3, h=3.6, tx= 10, tz= 24, col=C.GrassB, head=false},
		{dx=-0.4, dz=-1.3, h=3.7, tx=-8,  tz=-24, col=C.GrassA, head=false},
		{dx= 0.6, dz= 0.0, h=3.4, tx= 16, tz= 4,  col=C.GrassB, head=false},
	}
	for i, r in ipairs(reeds) do
		local cf = CFrame.new(pos.X + r.dx, pos.Y + r.h * 0.44, pos.Z + r.dz) * CFrame.Angles(math.rad(r.tx), math.rad(i*30), math.rad(r.tz))
		makePart(m, "Reed_"..i, Vector3.new(0.35, r.h, 0.22), cf, r.col, Enum.Material.Grass, {canCollide=false, castShadow=false})
		if r.head then
			local topCF = cf * CFrame.new(0, r.h * 0.36, 0) * CFrame.Angles(0, 0, math.pi * 0.5)
			makePart(m, "Cattail_"..i, Vector3.new(1.1, 0.42, 0.42), topCF, C.Cattail, Enum.Material.Fabric, {
				shape = Enum.PartType.Cylinder, canCollide = false, castShadow = false
			})
		end
	end

	local cnt = countModelParts(m)
	addLabel(m, "MARSH REEDS + CATTAILS", string.format("%s (%dp)", name, cnt), 9)
	table.insert(summary, {name, cnt})
end

-- Print summary
local totalPackParts = 0
for _, d in ipairs(root:GetDescendants()) do
	if d:IsA("BasePart") then totalPackParts += 1 end
end
local lines = {"=== BCF_Coastal_Mangrove_Pack CREATED (Total=" .. totalPackParts .. " parts incl. staging) ==="}
for _, s in ipairs(summary) do
	table.insert(lines, string.format("  %-34s : %2d parts", s[1], s[2]))
end
print(table.concat(lines, "\n"))
return table.concat(lines, "\n")
