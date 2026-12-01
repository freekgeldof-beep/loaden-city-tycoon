-- Server: open wereld, land kopen, economie, plaatsen van gebouwen en opslaan.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage.Shared.Config)
local Gebouwen = require(ReplicatedStorage.Shared.Gebouwen)
local Landschap = require(ReplicatedStorage.Shared.Landschap)
local Autos = require(ReplicatedStorage.Shared.Autos)
-- Vervoer: spoor, treinstation, bushaltes en parkeerplaatsen (voegt ook het tabblad "Vervoer" toe)
local Vervoer = require(ReplicatedStorage.Shared.Vervoer)
require(ReplicatedStorage.Shared:WaitForChild("Uitjes")) -- reserveert de vakjes onder de visplek
local Pret = require(script.Parent:WaitForChild("Pret")) -- vissen, ziplijn, sterren, winkelen
-- In een niet-gepubliceerde place geeft GetDataStore een fout; dan spelen we zonder opslaan.
local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore("LoadenCityTycoonV2")
end)
if not storeOk then
	store = nil
	warn("Opslaan staat uit (publiceer de place en zet API-toegang aan om op te slaan)")
end

-- Remotes -------------------------------------------------------------------
local remotes = Instance.new("Folder")
remotes.Name = "CityRemotes"
remotes.Parent = ReplicatedStorage

local stateEvent = Instance.new("RemoteEvent")
stateEvent.Name = "State"
stateEvent.Parent = remotes

local placeFn = Instance.new("RemoteFunction")
placeFn.Name = "Place"
placeFn.Parent = remotes

local buyFn = Instance.new("RemoteFunction")
buyFn.Name = "Buy"
buyFn.Parent = remotes

local undoRoadsFn = Instance.new("RemoteFunction")
undoRoadsFn.Name = "UndoRoads"
undoRoadsFn.Parent = remotes

local roadsFn = Instance.new("RemoteFunction")
roadsFn.Name = "PlaceRoads"
roadsFn.Parent = remotes

local demolishFn = Instance.new("RemoteFunction")
demolishFn.Name = "Demolish"
demolishFn.Parent = remotes

-- Wereld ------------------------------------------------------------------------
local parcelsFolder = Instance.new("Folder")
parcelsFolder.Name = "Parcels"
parcelsFolder.Parent = workspace

-- Het grijze startblok (SpawnLocation) weg; we maken een onzichtbare startplek.
for _, d in workspace:GetDescendants() do
	if d:IsA("SpawnLocation") then
		d:Destroy()
	end
end
do
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Startplek"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = Vector3.new(Config.ParcelSize / 2, -0.5, Config.ParcelSize / 2 - 12) -- naast de startweg
	spawn.Transparency = 1
	spawn.CanQuery = false
	spawn.Parent = workspace
end

-- Ver weg, achter de heuvels: een lager grasland (een Part mag maximaal 2048 studs zijn, dus tegels).
-- Waar het landschap al gemaakt is, zit dit eronder en zie je het niet.
do
	local TILE = 2048
	for ix = -1, 4 do
		for iz = -1, 2 do
			local tile = Instance.new("Part")
			tile.Name = "Verre vlakte"
			tile.Anchored = true
			tile.CanQuery = false
			tile.Size = Vector3.new(TILE, 2, TILE)
			tile.Position = Vector3.new(ix * TILE + TILE / 2, -13.5, iz * TILE + TILE / 2)
			tile.Color = Color3.fromRGB(100, 165, 75)
			tile.Material = Enum.Material.Grass
			tile.TopSurface = Enum.SurfaceType.Smooth
			tile.Parent = workspace
		end
	end
end

-- Landschap: heuvels, rivier en meer per dal. Een dal wordt pas gemaakt als er iemand in de buurt woont.
local landFolder = Instance.new("Folder")
landFolder.Name = "Landschap"
landFolder.Parent = workspace
Landschap.Sfeer()

local tegels: { [string]: string } = {} -- "i,j" -> "bezig" of "klaar"

local function maakTegel(i: number, j: number)
	local k = i .. "," .. j
	if tegels[k] then
		return
	end
	tegels[k] = "bezig"
	local ok, err = pcall(Landschap.MaakTegel, i, j, landFolder)
	if not ok then
		warn("Landschap maken mislukt:", err)
	end
	Pret.Dal(i, j, landFolder) -- visplek en ziplijn
	tegels[k] = "klaar"
end

-- Maakt eerst het eigen dal (en wacht daarop), daarna op de achtergrond de dalen eromheen.
local function landschapRond(px: number, pz: number)
	local i, j = Landschap.TegelVan(px, pz)
	maakTegel(i, j)
	while tegels[i .. "," .. j] ~= "klaar" do
		task.wait(0.1)
	end
	task.spawn(function()
		for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } } do
			maakTegel(i + d[1], j + d[2])
		end
	end)
end

-- Sfeer: zonnige blauwe lucht met witte wolkjes
Lighting.ClockTime = 14
Gebouwen.DagNacht() -- zon gaat rond; 's nachts gaan de ramen branden
Lighting.Brightness = 3
Lighting.OutdoorAmbient = Color3.fromRGB(170, 170, 190)
local atmosphere = Instance.new("Atmosphere")
atmosphere.Density = 0.15
atmosphere.Color = Color3.fromRGB(150, 200, 255)
atmosphere.Parent = Lighting
local clouds = Instance.new("Clouds")
clouds.Cover = 0.55
clouds.Density = 0.35
clouds.Parent = workspace.Terrain

-- Iedereen is geel
local YELLOW = Color3.fromRGB(255, 217, 15)
local function yellowify(char: Model)
	local bc = char:FindFirstChildOfClass("BodyColors") or Instance.new("BodyColors")
	bc.HeadColor3, bc.TorsoColor3 = YELLOW, YELLOW
	bc.LeftArmColor3, bc.RightArmColor3 = YELLOW, YELLOW
	bc.LeftLegColor3, bc.RightLegColor3 = YELLOW, YELLOW
	bc.Parent = char
end

-- Iedereen is ook kleiner, zodat je past bij de deuren en de auto's (Autos.SCHAAL).
local function verklein(char: Model)
	local hum = char:WaitForChild("Humanoid", 5) :: Humanoid?
	if not hum or not char.Parent then
		return
	end
	if math.abs(char:GetScale() - Autos.SCHAAL) > 0.01 then
		local ok, err = pcall(function()
			char:ScaleTo(Autos.SCHAAL)
		end)
		if not ok then
			warn("Kleiner maken lukte niet:", err)
		end
	end
	hum.WalkSpeed = 11
	hum.UseJumpPower = false
	hum.JumpHeight = 4
end

local function opmaken(char: Model)
	yellowify(char)
	verklein(char)
end

-- Spelerstatus ---------------------------------------------------------------
type State = {
	coins: number,
	slot: number,
	home: Vector3,
	parcels: { [string]: Part },
	parcelCount: number,
	list: { any }, -- gebouwen: { id, gx, gz, def, model, income }
	occ: { [string]: any }, -- vakje -> gebouw
	cur: Instance,
	lastAct: number,
	income: number,
	pop: number,
	folder: Folder,
	loaded: boolean,
	notice: string?,
	noticeUntil: number,
	stroom: number, -- gemaakte stroom
	stroomNodig: number, -- gebruikte stroom
	autos: { Model }, -- geparkeerde en geleende auto's van deze speler
	noRoad: number, -- gebouwen zonder weg
	roadUndo: { { any } }, -- laatst gebouwde stukken weg, om ongedaan te maken
	verbind: { [string]: number }, -- per spoorvakje: welke kanten verbonden zijn (zie Vervoer.Bit)
	wissel: { any }, -- stations die net spoor kregen of kwijtraakten (buren opnieuw rekenen)
}

local states: { [Player]: State } = {}
local usedSlots: { [number]: boolean } = {}
local owners: { [string]: Player } = {} -- parcelnaam -> eigenaar

local function key(a: number, b: number): string
	return a .. "," .. b
end

local function isInt(n: any): boolean
	return typeof(n) == "number" and n == math.floor(n) and math.abs(n) < 100000
end

local function claimParcel(player: Player, s: State, px: number, pz: number)
	local name = Config.ParcelName(px, pz)
	local ps = Config.ParcelSize
	local cs = Config.CellSize
	-- Het stuk land zelf is onzichtbaar; alleen de grasvakjes worden lichtgroen.
	-- Zo blijven water en strand gewoon zichtbaar.
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Transparency = 1
	part.Size = Vector3.new(ps, 0.4, ps)
	part.Position = Vector3.new((px + 0.5) * ps, 0.1, (pz + 0.5) * ps)
	part:SetAttribute("OwnerId", player.UserId)
	local n = Config.ParcelCells
	for z = 0, n - 1 do
		-- Per rij: aaneengesloten stukjes gras samen in een Part
		local start = nil
		for x = 0, n do
			local gras = x < n and Landschap.Soort(px * n + x, pz * n + z) == "land"
			if gras and not start then
				start = x
			elseif not gras and start then
				local strook = Instance.new("Part")
				strook.Name = "Gras"
				strook.Anchored = true
				strook.Size = Vector3.new((x - start) * cs, 0.4, cs)
				strook.Position = Vector3.new((px * n + (start + x) / 2) * cs, 0.1, (pz * n + z + 0.5) * cs)
				strook.Color = Color3.fromRGB(175, 225, 120)
				strook.Material = Enum.Material.Grass
				strook.TopSurface = Enum.SurfaceType.Smooth
				strook.Parent = part
				start = nil
			end
		end
	end
	part.Parent = parcelsFolder
	owners[name] = player
	s.parcels[key(px, pz)] = part
	s.parcelCount += 1
end

local function ownsParcel(s: State, px: number, pz: number): boolean
	return s.parcels[key(px, pz)] ~= nil
end

local function push(player: Player, s: State)
	stateEvent:FireClient(player, {
		coins = s.coins,
		income = s.income,
		pop = s.pop,
		tier = Config.GetTier(s.pop),
		parcelCount = s.parcelCount,
		parcelCost = Config.ParcelCost(s.parcelCount),
		notice = os.clock() < s.noticeUntil and s.notice or nil,
		stroom = s.stroom,
		stroomNodig = s.stroomNodig,
		noRoad = s.noRoad,
	})
end

local function footprintOk(s: State, def, gx: number, gz: number): (boolean, string?)
	for x = gx, gx + def.cells[1] - 1 do
		for z = gz, gz + def.cells[2] - 1 do
			if not ownsParcel(s, Config.ParcelOfCell(x), Config.ParcelOfCell(z)) then
				return false, "Dat land is niet van jou"
			end
			if s.occ[key(x, z)] then
				return false, "Hier staat al iets"
			end
		end
	end
	return Landschap.Past(def, gx, gz)
end

-- Gebouwen bouwen --------------------------------------------------------------
local function add(s: State, name: string, size: Vector3, pos: Vector3, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = pos
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		part.Shape = shape
	end
	part.Parent = s.cur
	return part
end

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end


-- Hoe elk gebouw eruitziet staat in ReplicatedStorage.Shared.Gebouwen (per gebouwtype een functie).
local function buildModel(s: State, def, gx: number, gz: number, facing: number?)
	Gebouwen.Bouw(def, gx, gz, s.cur, facing)
end

-- Wegen en centrales ---------------------------------------------------------------
local function isRoadAt(s: State, x: number, z: number): boolean
	local rec = s.occ[key(x, z)]
	return rec ~= nil and rec.def.isRoad == true
end

-- Spoor: een stuk spoor, of een weg met een spoorwegovergang (rec.spoor)
local function isRailAt(s: State, x: number, z: number): boolean
	local rec = s.occ[key(x, z)]
	return rec ~= nil and (rec.def.isRail == true or rec.spoor == true)
end

-- Ligt er spoor op x, z dat ook echt verbonden is met het spoor op vx, vz (de buurman)?
local function spoorVerbonden(s: State, vx: number, vz: number, x: number, z: number): boolean
	if not isRailAt(s, x, z) then
		return false
	end
	return Vervoer.Verbonden(s.verbind[key(vx, vz)], s.verbind[key(x, z)], x - vx, z - vz)
end

-- Aan welke kant ligt de meeste weg? Daar komt de voordeur (0 = -Z, 1 = +Z, 2 = -X, 3 = +X).
-- def is de voetafdruk op het land. Een niet-vierkant gebouw dat al staat kan alleen nog
-- omdraaien (voor <-> achter), want een kwartslag zou een andere plek op het land vragen.
local function roadFacing(s: State, def, gx: number, gz: number, current: number?): number?
	local naar = def.needsRail and isRailAt or isRoadAt -- een station kijkt met het perron naar het spoor
	local best = Gebouwen.WegKant(def, gx, gz, function(x, z)
		return naar(s, x, z)
	end)
	if best and current and def.cells[1] ~= def.cells[2] and (best >= 2) ~= (current >= 2) then
		-- alleen de twee lange kanten tellen
		local fam = current >= 2 and { 2, 3 } or { 0, 1 }
		local ok = Gebouwen.WegKant(def, gx, gz, function(x, z)
			return naar(s, x, z)
		end, fam)
		return ok
	end
	return best
end

local DIRS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local ASFALT = rgb(70, 70, 78)
local STOEP = rgb(200, 200, 195)
local BRUG = rgb(215, 205, 190)
local LEUNING = rgb(230, 90, 60)

-- Een weg ziet er anders uit afhankelijk van de soort en van de wegen ernaast:
-- streepjes naar elke aansluitende weg, stoep of berm aan de andere kanten,
-- stoepbochtjes, zebrapaden en stoplichten bij kruispunten, en een rotonde op een laan.
local WIT = rgb(250, 250, 250)
local GEEL = rgb(255, 217, 15) -- Simpsons-geel
local STIJL = {
	straat = { asfalt = ASFALT, mat = Enum.Material.Asphalt, rand = "stoep", streep = WIT },
	zand = { asfalt = rgb(214, 180, 120), mat = Enum.Material.Sand, rand = "gras" },
	klinker = { asfalt = rgb(185, 95, 70), mat = Enum.Material.Brick, rand = "stoep" },
	laan = { asfalt = ASFALT, mat = Enum.Material.Asphalt, rand = "bomen", streep = WIT },
	snelweg = { asfalt = rgb(52, 52, 60), mat = Enum.Material.Asphalt, rand = "vangrail", streep = GEEL },
}

local function deco(part: Part): Part
	part.CanCollide = false -- auto's en spelers rijden/lopen er gewoon overheen
	return part
end

local function drawRoad(s: State, rec)
	local model = rec.model
	model:ClearAllChildren()
	model:SetAttribute("Stoplicht", nil)
	local cs = Config.CellSize
	local c = Vector3.new((rec.gx + 0.5) * cs, 0, (rec.gz + 0.5) * cs)
	local prev = s.cur
	s.cur = model
	local st = STIJL[rec.def.roadStyle or "straat"] or STIJL.straat
	local brug = Landschap.Soort(rec.gx, rec.gz) == "water"
	local function A(name, size, off, color, mat, shape): Part
		return add(s, name, size, c + off, color, mat, shape)
	end
	A("Asfalt", Vector3.new(cs, 0.4, cs), Vector3.new(0, 0.4, 0), st.asfalt, st.mat)
	if brug then
		-- Brug: dik dek met een pijler tot in de rivierbodem
		A("Brugdek", Vector3.new(cs, 1, cs), Vector3.new(0, -0.3, 0), BRUG, Enum.Material.Concrete)
		local pijler = A("Pijler", Vector3.new(11, 2.2, 2.2), Vector3.new(0, -6.3, 0), BRUG, Enum.Material.Concrete, Enum.PartType.Cylinder)
		pijler.Orientation = Vector3.new(0, 0, 90)
	end
	local road = {}
	local links = 0
	for i, dir in DIRS do
		road[i] = isRoadAt(s, rec.gx + dir[1], rec.gz + dir[2])
		if road[i] then
			links += 1
		end
	end
	local kruis = links >= 3

	for i, dir in DIRS do
		local dx, dz = dir[1], dir[2]
		local alongX = dx ~= 0
		if road[i] then
			if st.streep and not kruis then
				local size = alongX and Vector3.new(2.2, 0.1, 0.4) or Vector3.new(0.4, 0.1, 2.2)
				if rec.def.roadStyle == "snelweg" then
					-- dubbele gele middenstreep en witte rijstrookstrepen
					for _, o in { -0.35, 0.35 } do
						local sz = alongX and Vector3.new(cs / 2, 0.1, 0.25) or Vector3.new(0.25, 0.1, cs / 2)
						deco(A("Middenstreep", sz, Vector3.new(dx * cs / 4 + (alongX and 0 or o), 0.65, dz * cs / 4 + (alongX and o or 0)), GEEL))
					end
					for _, o in { -2.6, 2.6 } do
						deco(A("Streep", size, Vector3.new(dx * 2.4 + (alongX and 0 or o), 0.65, dz * 2.4 + (alongX and o or 0)), WIT))
					end
				else
					deco(A("Streep", size, Vector3.new(dx * 2.4, 0.65, dz * 2.4), st.streep))
				end
			elseif kruis and rec.def.roadStyle ~= "zand" then
				-- Zebrapad over elke arm van het kruispunt
				for z = -2, 2 do
					local size = alongX and Vector3.new(1.4, 0.1, 0.7) or Vector3.new(0.7, 0.1, 1.4)
					local off = alongX and Vector3.new(dx * 3.1, 0.65, z * 1.3) or Vector3.new(z * 1.3, 0.65, dz * 3.1)
					deco(A("Zebra", size, off, WIT))
				end
			end
		elseif brug then
			-- Leuning aan de kant van het water
			local side = c + Vector3.new(dx * (cs / 2 - 0.3), 0, dz * (cs / 2 - 0.3))
			local along = alongX and Vector3.new(0.4, 0.3, cs) or Vector3.new(cs, 0.3, 0.4)
			add(s, "Rand", alongX and Vector3.new(0.6, 0.4, cs) or Vector3.new(cs, 0.4, 0.6), side + Vector3.new(0, 0.8, 0), BRUG, Enum.Material.Concrete)
			add(s, "Leuning", along, side + Vector3.new(0, 2.2, 0), LEUNING, Enum.Material.Metal)
			for _, t in { -1, 1 } do
				local post = alongX and Vector3.new(0, 0, t * (cs / 2 - 0.3)) or Vector3.new(t * (cs / 2 - 0.3), 0, 0)
				add(s, "Paaltje", Vector3.new(0.3, 1.4, 0.3), side + post + Vector3.new(0, 1.5, 0), LEUNING, Enum.Material.Metal)
			end
		else
			local edge = Vector3.new(dx * (cs / 2 - 0.6), 0, dz * (cs / 2 - 0.6))
			local strip = alongX and Vector3.new(1.2, 0.3, cs) or Vector3.new(cs, 0.3, 1.2)
			if st.rand == "stoep" then
				A("Stoep", strip, edge + Vector3.new(0, 0.75, 0), STOEP, Enum.Material.Concrete)
			elseif st.rand == "gras" then
				-- Zandpad: plukjes gras langs de kant
				for t = -1, 1 do
					local o = alongX and Vector3.new(0, 0, t * 2.6) or Vector3.new(t * 2.6, 0, 0)
					deco(A("Gras", Vector3.new(1.1, 1.1, 1.1), edge + o + Vector3.new(0, 0.7, 0), rgb(110, 185, 70), Enum.Material.Grass, Enum.PartType.Ball))
				end
			elseif st.rand == "bomen" then
				-- Laan: groene berm met een rond cartoonboompje
				A("Berm", alongX and Vector3.new(1.6, 0.3, cs) or Vector3.new(cs, 0.3, 1.6), Vector3.new(dx * (cs / 2 - 0.8), 0.75, dz * (cs / 2 - 0.8)), rgb(120, 200, 80), Enum.Material.Grass)
				local b = Vector3.new(dx * (cs / 2 - 0.8), 0, dz * (cs / 2 - 0.8))
				A("Stam", Vector3.new(0.5, 3, 0.5), b + Vector3.new(0, 2.3, 0), rgb(130, 85, 50), Enum.Material.Wood)
				A("Kruin", Vector3.new(3, 3, 3), b + Vector3.new(0, 4.6, 0), rgb(70, 170, 70), Enum.Material.Grass, Enum.PartType.Ball)
				A("Kruin", Vector3.new(2, 2, 2), b + Vector3.new(0.5, 5.8, 0.3), rgb(95, 195, 85), Enum.Material.Grass, Enum.PartType.Ball)
			elseif st.rand == "vangrail" then
				local side = Vector3.new(dx * (cs / 2 - 0.4), 0, dz * (cs / 2 - 0.4))
				A("Vangrail", alongX and Vector3.new(0.3, 0.6, cs) or Vector3.new(cs, 0.6, 0.3), side + Vector3.new(0, 1.4, 0), rgb(200, 205, 215), Enum.Material.Metal)
				for _, t in { -1, 1 } do
					local post = alongX and Vector3.new(0, 0, t * 2.5) or Vector3.new(t * 2.5, 0, 0)
					A("Paaltje", Vector3.new(0.3, 1.2, 0.3), side + post + Vector3.new(0, 1, 0), rgb(150, 150, 160), Enum.Material.Metal)
				end
			end
		end
	end

	-- Stoepbochtjes: in elke hoek tussen twee aansluitende wegen een klein stukje stoep
	if not brug and (st.rand == "stoep" or st.rand == "bomen") then
		for _, q in { { 1, 3, 1, 1 }, { 1, 4, 1, -1 }, { 2, 3, -1, 1 }, { 2, 4, -1, -1 } } do
			if road[q[1]] and road[q[2]] then
				deco(A("Hoekje", Vector3.new(1.2, 0.3, 1.2), Vector3.new(q[3] * (cs / 2 - 0.6), 0.75, q[4] * (cs / 2 - 0.6)), STOEP, Enum.Material.Concrete))
			end
		end
	end

	if kruis and not brug then
		if rec.def.roadStyle == "laan" and links == 4 then
			-- Mini-rotonde: wit rondje met een bloemetje (auto's rijden eromheen)
			local r = deco(A("Rotonde", Vector3.new(0.25, 2.6, 2.6), Vector3.new(0, 0.7, 0), WIT, nil, Enum.PartType.Cylinder))
			r.Orientation = Vector3.new(0, 0, 90)
			local g = deco(A("Rotondegras", Vector3.new(0.3, 1.9, 1.9), Vector3.new(0, 0.75, 0), rgb(120, 200, 80), Enum.Material.Grass, Enum.PartType.Cylinder))
			g.Orientation = Vector3.new(0, 0, 90)
			deco(A("Bloem", Vector3.new(0.8, 0.8, 0.8), Vector3.new(0, 1.2, 0), rgb(255, 110, 170), nil, Enum.PartType.Ball))
		elseif rec.def.roadStyle == "straat" or rec.def.roadStyle == "klinker" then
			-- Echt werkend stoplicht (cartoon: gele kasten). Auto's stoppen bij rood en oranje.
			-- Twee kasten op een paal: een voor verkeer langs X, een voor verkeer langs Z.
			-- De lampen gaan aan en uit op het scherm van de speler (Verkeer-script).
			model:SetAttribute("Stoplicht", true)
			local hoek = Vector3.new(cs / 2 - 0.6, 0, -(cs / 2 - 0.6))
			A("Paal", Vector3.new(0.35, 6, 0.35), hoek + Vector3.new(0, 3.7, 0), rgb(90, 90, 100), Enum.Material.Metal)
			local lampen = { { "rood", rgb(255, 60, 50) }, { "oranje", rgb(255, 170, 40) }, { "groen", rgb(80, 230, 90) } }
			for _, as in { "x", "z" } do
				-- De kast kijkt naar het verkeer dat aankomt: X-kast naar -X, Z-kast naar +Z (naar de weg toe)
				local voor = as == "x" and Vector3.new(-1, 0, 0) or Vector3.new(0, 0, 1)
				local kast = hoek + voor * 0.55 + Vector3.new(0, 6.4, 0)
				A("Kast", as == "x" and Vector3.new(0.8, 2.7, 1) or Vector3.new(1, 2.7, 0.8), kast, GEEL)
				for i, l in lampen do
					local lamp = A("Lamp", Vector3.new(0.6, 0.6, 0.6), kast + voor * 0.45 + Vector3.new(0, 1.65 - i * 0.8, 0), l[2], Enum.Material.Neon, Enum.PartType.Ball)
					lamp:SetAttribute("As", as)
					lamp:SetAttribute("Kleur", l[1])
					lamp.Transparency = l[1] == "rood" and 0 or 0.6
				end
			end
		end
	elseif links > 0 and st.streep and rec.def.roadStyle ~= "snelweg" then
		deco(A("Streep", Vector3.new(0.4, 0.1, 0.4), Vector3.new(0, 0.65, 0), st.streep))
	end
	if rec.spoor then
		-- Spoorwegovergang: rails in het asfalt, andreaskruis en slagbomen
		model:SetAttribute("Verbind", s.verbind[key(rec.gx, rec.gz)])
		Vervoer.TekenOverweg(model, rec.gx, rec.gz, function(x, z)
			return spoorVerbonden(s, rec.gx, rec.gz, x, z)
		end)
	else
		model:SetAttribute("Verbind", nil)
	end
	s.cur = prev
end

local function drawRail(s: State, rec)
	rec.model:ClearAllChildren()
	rec.model:SetAttribute("Verbind", s.verbind[key(rec.gx, rec.gz)])
	Vervoer.TekenSpoor(rec.model, rec.gx, rec.gz, function(x, z)
		return spoorVerbonden(s, rec.gx, rec.gz, x, z)
	end)
end

-- Na bouwen of slopen van een weg: deze weg en de wegen ernaast opnieuw tekenen.
local function redrawRoadsAround(s: State, gx: number, gz: number)
	for _, dir in { { 0, 0 }, table.unpack(DIRS) } do
		local rec = s.occ[key(gx + dir[1], gz + dir[2])]
		if rec and rec.def.isRoad then
			drawRoad(s, rec)
		elseif rec and rec.def.isRail then
			drawRail(s, rec)
		end
	end
end

-- Centrales en wegen hebben een eigen model (los van de gewone gebouwen).
local function buildInfra(s: State, def, gx: number, gz: number)
	local cs = Config.CellSize
	local w, d, h = def.cells[1] * cs - 0.6, def.cells[2] * cs - 0.6, def.height
	local c = Vector3.new((gx + def.cells[1] / 2) * cs, 0.2, (gz + def.cells[2] / 2) * cs)
	local function P(name, sx, sy, sz, x, y, z, color, material, shape): Part
		return add(s, name, Vector3.new(sx, sy, sz), c + Vector3.new(x, y, z), color, material, shape)
	end
	local function upright(part: Part)
		part.Orientation = Vector3.new(0, 0, 90)
	end
	local id = def.arch
	if id == "Windmill" then
		P("Voet", 3, 0.6, 3, 0, 0.3, 0, rgb(170, 170, 175), Enum.Material.Concrete)
		upright(P("Mast", h, 1.4, 1.4, 0, h / 2, 0, def.color, nil, Enum.PartType.Cylinder))
		P("Gondel", 1.8, 1.6, 3, 0, h + 0.5, 0, def.color)
		local hub = c + Vector3.new(0, h + 0.5, -1.8)
		P("Naaf", 1, 1, 1, 0, h + 0.5, -1.8, rgb(220, 60, 60), nil, Enum.PartType.Ball)
		for i = 0, 2 do
			local blade = P("Wiek", 0.5, 7, 0.2, 0, 0, 0, def.color)
			blade.CFrame = CFrame.new(hub) * CFrame.Angles(0, 0, math.rad(i * 120 + 15)) * CFrame.new(0, 3.6, 0)
		end
	elseif id == "Solar" then
		P("Grond", w, 0.3, d, 0, 0.15, 0, rgb(150, 160, 150), Enum.Material.Concrete)
		for row = -1, 1 do
			local panel = P("Paneel", w - 2, 0.3, 3.2, 0, 1.6, row * 4.6, def.color, Enum.Material.Glass)
			panel.CFrame = panel.CFrame * CFrame.Angles(math.rad(-25), 0, 0)
			P("Poot", 0.3, 1.2, 0.3, -w / 2 + 2, 0.6, row * 4.6, rgb(160, 160, 165))
			P("Poot", 0.3, 1.2, 0.3, w / 2 - 2, 0.6, row * 4.6, rgb(160, 160, 165))
		end
	elseif id == "Coal" then
		P("Hal", w * 0.65, h, d, -w * 0.15, h / 2, 0, def.color, Enum.Material.Brick)
		P("Dak", w * 0.65 + 1, 0.8, d + 1, -w * 0.15, h + 0.4, 0, rgb(80, 75, 70))
		for _, dz in { -d / 4, d / 4 } do
			upright(P("Schoorsteen", h + 18, 3, 3, w * 0.3, (h + 18) / 2, dz, rgb(170, 160, 150), Enum.Material.Concrete, Enum.PartType.Cylinder))
			upright(P("Rand", 1, 3.4, 3.4, w * 0.3, h + 17, dz, rgb(200, 60, 50), nil, Enum.PartType.Cylinder))
		end
		P("Kolen", 5, 5, 5, w * 0.3, 1, -d / 2 + 2, rgb(30, 30, 32), Enum.Material.Slate, Enum.PartType.Ball)
		P("Bord", 6, 2, 0.4, -w * 0.15, h - 2, -d / 2 - 0.2, rgb(255, 210, 60), Enum.Material.Neon)
	elseif id == "Gas" then
		P("Hal", w, h * 0.6, d * 0.45, 0, h * 0.3, -d * 0.25, def.color, Enum.Material.Concrete)
		for _, dx in { -w / 4, w / 4 } do
			upright(P("Tank", 10, 8, 8, dx, 5.2, d * 0.22, rgb(240, 240, 235), nil, Enum.PartType.Cylinder))
			P("Koepel", 8, 8, 8, dx, 10.2, d * 0.22, rgb(240, 240, 235), nil, Enum.PartType.Ball)
		end
		upright(P("Schoorsteen", h + 10, 2.4, 2.4, w / 2 - 2, (h + 10) / 2, -d / 2 + 2, rgb(190, 190, 195), nil, Enum.PartType.Cylinder))
		P("Streep", w + 0.2, 1.2, d * 0.45 + 0.2, 0, h * 0.45, -d * 0.25, rgb(60, 140, 220))
	elseif id == "Fusion" then
		P("Voet", w, 3, d, 0, 1.5, 0, rgb(225, 230, 240), Enum.Material.Concrete)
		P("Koepel", w * 0.7, w * 0.7, w * 0.7, 0, 3 + w * 0.2, 0, rgb(235, 240, 250), nil, Enum.PartType.Ball)
		local ring = P("Ring", 1.5, w * 0.95, w * 0.95, 0, 3 + w * 0.2, 0, def.color, Enum.Material.Neon, Enum.PartType.Cylinder)
		ring.Orientation = Vector3.new(0, 0, 90)
		ring.Transparency = 0.3
		P("Kern", 4, 4, 4, 0, 3 + w * 0.55, 0, def.color, Enum.Material.Neon, Enum.PartType.Ball)
	end
end

-- Bordje "Geen weg!" boven een gebouw dat niet aan een weg ligt.
local function setNoRoadSign(rec, show: boolean)
	local sign = rec.model:FindFirstChild("GeenWeg")
	if show and not sign then
		local base = rec.model:FindFirstChildWhichIsA("BasePart")
		if not base then
			return
		end
		sign = Instance.new("BillboardGui")
		sign.Name = "GeenWeg"
		sign.Adornee = base
		sign.Size = UDim2.fromOffset(120, 34)
		sign.StudsOffsetWorldSpace = Vector3.new(0, rec.def.height / 2 + 4, 0)
		sign.MaxDistance = 250
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundColor3 = Color3.fromRGB(230, 60, 50)
		l.TextColor3 = Color3.new(1, 1, 1)
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.Text = "🚧 Geen weg!"
		l.Parent = sign
		Instance.new("UICorner", l).CornerRadius = UDim.new(0, 8)
		sign.Parent = rec.model
	elseif not show and sign then
		sign:Destroy()
	end
end

-- Buren-bonus ---------------------------------------------------------------------
local function updateRec(s: State, rec)
	if rec.def.isRoad or rec.def.isRail then
		rec.base, rec.income, rec.connected = 0, 0, true
		return
	end
	if rec.def.needsRail then
		-- Een station zonder spoor doet niets (geen trein, geen bonus voor de buren)
		local actief = Vervoer.HasRail(rec.def, rec.gx, rec.gz, function(x, z)
			return isRailAt(s, x, z)
		end)
		if rec.actief ~= nil and rec.actief ~= actief then
			table.insert(s.wissel, rec)
		end
		rec.actief = actief
		rec.model:SetAttribute("Actief", actief)
	end
	rec.connected = Config.HasRoad(rec.def, rec.gx, rec.gz, function(x, z)
		return isRoadAt(s, x, z)
	end)
	-- Voordeur naar de weg: draai het gebouw als er aan een andere kant (meer) weg ligt.
	-- (niet als de speler zelf een richting heeft gekozen)
	if rec.def.cat ~= Config.CatPower and not rec.fixed then
		local facing = roadFacing(s, rec.def, rec.gx, rec.gz, rec.facing)
		if facing and facing ~= rec.facing then
			rec.facing = facing
			rec.model:ClearAllChildren() -- ook het "Geen weg!"-bordje; dat komt hieronder zo nodig terug
			Gebouwen.Bouw(rec.def, rec.gx, rec.gz, rec.model, facing)
		end
	end
	setNoRoadSign(rec, not rec.connected)
	if rec.def.needsRail then
		Vervoer.Bordje(rec.model, "GeenSpoor", rec.connected and not rec.actief and "🚆 Geen spoor!" or nil, rec.def.height)
	end
	local mult = Config.NeighborEffects(rec.def, rec.gx, rec.gz, function(x, z)
		return s.occ[key(x, z)]
	end)
	-- Zonder weg komt er niemand: dan verdient het gebouw niets.
	rec.base = rec.connected and Config.BonusIncome(rec.def.income, mult) or 0
	rec.model:SetAttribute("Bonus", mult)
	rec.model:SetAttribute("Weg", rec.connected)
end

-- Telt stroom en inkomen van de hele stad op.
local function sumIncome(s: State)
	local supply, demand, noRoad, pop = Config.BaseStroom, 0, 0, 0
	for _, rec in s.list do
		if rec.connected then
			supply += rec.def.power
			demand += rec.def.use
			-- alleen huizen aan een weg hebben bewoners
			pop += rec.def.pop
		elseif not rec.def.isRoad then
			noRoad += 1
		end
	end
	local factor = Config.StroomFactor(supply, demand)
	local total = 0
	for _, rec in s.list do
		local base = rec.base or 0
		rec.income = rec.def.use > 0 and math.floor(base * factor * 10 + 0.5) / 10 or base
		total += rec.income
	end
	s.stroom, s.stroomNodig, s.noRoad, s.pop = supply, demand, noRoad, pop
	s.income = math.floor(total * 10 + 0.5) / 10
end

-- Alle gebouwen opnieuw uitrekenen (na het laden).
local function recalc(s: State)
	for _, rec in s.list do
		updateRec(s, rec)
	end
	table.clear(s.wissel)
	sumIncome(s)
end

-- Alleen de gebouwen rond een plek opnieuw uitrekenen (na bouwen of slopen).
-- Een weg verandert alleen iets voor gebouwen er direct naast, dus dan is range 1 genoeg.
local function recalcNear(s: State, def, gx: number, gz: number, range: number?)
	local r = range or ((def.isRoad or def.isRail) and (def.roadRange or 1) or Config.NeighborMaxRange)
	local done = {}
	for x = gx - r, gx + def.cells[1] - 1 + r do
		for z = gz - r, gz + def.cells[2] - 1 + r do
			local rec = s.occ[key(x, z)]
			if rec and not done[rec] then
				done[rec] = true
				updateRec(s, rec)
			end
		end
	end
	sumIncome(s)
	-- Kreeg een station net spoor (of raakte het dat kwijt)? Dan veranderen de buren tot ver weg.
	while #s.wissel > 0 do
		local st = table.remove(s.wissel)
		if s.occ[key(st.gx, st.gz)] == st then
			recalcNear(s, st.def, st.gx, st.gz)
		end
	end
end

local function isFacing(f: any): boolean
	return typeof(f) == "number" and (f == 0 or f == 1 or f == 2 or f == 3)
end

-- Auto's waar je in kunt stappen ---------------------------------------------------
-- Een auto staat stil (vastgezet). Stap je in, dan mag jouw computer hem besturen
-- (zie Verkeer.client.luau). Stap je uit (springen), dan blijft hij daar staan.
local autosFolder = Instance.new("Folder")
autosFolder.Name = "Autos"
autosFolder.Parent = workspace

-- merk = "hatchback", "sedan", "suv", "sport" of "busje" (zie Autos.luau)
local function maakAuto(s: State, cf: CFrame, kleur: Color3, merk: string, soort: string): Model
	local model = Instance.new("Model")
	model.Name = Autos.Naam(merk)
	model:SetAttribute("Rijdbaar", true)
	model:SetAttribute("Soort", soort) -- "geparkeerd" of "geleend"
	model:SetAttribute("RompY", Autos.RompY(merk))
	model:SetAttribute("Lengte", Autos.Lengte(merk))
	local root: BasePart
	for i, o in Autos.Onderdelen(merk, kleur) do
		local p = Autos.MaakBlok(o)
		p.CFrame = cf * o[4]
		p.CastShadow = i <= 2
		p.CanCollide = false
		p.CanTouch = false
		p.Anchored = i == 1
		p.Parent = model
		if i == 1 then
			root = p
		else
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = root, p
			w.Parent = p
		end
	end
	model.PrimaryPart = root
	-- Stoel voor de bestuurder, net achter het midden
	local seat = Instance.new("Seat")
	seat.Name = "Bestuurder"
	seat.Size = Vector3.new(1, 0.3, 1)
	seat.CFrame = cf * CFrame.new(Autos.Stoel(merk))
	seat.Transparency = 1
	seat.CanCollide = false
	seat.CanTouch = false -- alleen instappen via de knop, niet per ongeluk
	seat.Anchored = false
	seat.Parent = model
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = root, seat
	w.Parent = seat

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Instappen"
	prompt.ObjectText = Autos.Naam(merk)
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	prompt.Triggered:Connect(function(who)
		local char = who.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if seat.Occupant or not hum or hum.Health <= 0 or hum.SeatPart then
			return
		end
		seat:Sit(hum)
	end)

	-- Benen van de bestuurder zijn onzichtbaar zolang hij rijdt (ze zitten in de auto en zouden
	-- anders onder de auto uitsteken als hij dieper in zijn stoel zakt).
	local verstopt: { [BasePart]: number } = {}
	local function benenTerug()
		for p, t in verstopt do
			if p.Parent then
				p.Transparency = t
			end
		end
		table.clear(verstopt)
	end
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local hum = seat.Occupant
		if hum then
			local driver = Players:GetPlayerFromCharacter(hum.Parent)
			prompt.Enabled = false
			benenTerug()
			for _, p in hum.Parent:GetChildren() do
				if p:IsA("BasePart") and (p.Name:find("Leg") or p.Name:find("Foot")) then
					verstopt[p] = p.Transparency
					p.Transparency = 1
				end
			end
			-- Past de bestuurder? Steekt het hoofd door het dak, dan zakt hij dieper in zijn stoel.
			-- We meten een paar keer (het zitten duurt even voordat het lichaam op zijn plek zit).
			task.spawn(function()
				local basisC0: CFrame? = nil
				local omlaag = 0
				for _ = 1, 12 do
					task.wait(0.2)
					if seat.Occupant ~= hum then
						return
					end
					local weld = seat:FindFirstChild("SeatWeld") :: Weld?
					local head = hum.Parent and hum.Parent:FindFirstChild("Head") :: BasePart?
					if weld and head then
						basisC0 = basisC0 or weld.C0
						local top = seat.CFrame:PointToObjectSpace(head.Position + Vector3.new(0, head.Size.Y / 2, 0)).Y
						local dak = Autos.DakY(merk) - Autos.Stoel(merk).Y - 0.2
						if top > dak + 0.05 then
							omlaag += top - dak
							weld.C0 = (basisC0 :: CFrame) * CFrame.new(0, -omlaag, 0)
						end
					end
				end
			end)
			root.Anchored = false
			if driver then
				pcall(function()
					root:SetNetworkOwner(driver)
				end)
			end
		else
			-- Uitgestapt: benen weer zichtbaar, auto rechtop zetten en vastzetten waar hij staat
			benenTerug()
			local look = root.CFrame.LookVector
			local pos = root.Position
			root.Anchored = true
			root.CFrame = CFrame.lookAt(pos, pos + Vector3.new(look.X, 0, look.Z))
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			prompt.Enabled = true
		end
	end)
	model.Parent = autosFolder
	table.insert(s.autos, model)
	return model
end

local function autoBezet(model: Model): boolean
	local seat = model:FindFirstChild("Bestuurder") :: Seat?
	return seat ~= nil and seat.Occupant ~= nil
end

-- Geparkeerde auto's op een plek waar nu gebouwd wordt, rijden weg.
local function autosWegUit(s: State, def, gx: number, gz: number)
	local cs = Config.CellSize
	for i = #s.autos, 1, -1 do
		local m = s.autos[i]
		local root = m.PrimaryPart
		if root and not autoBezet(m) then
			local x, z = math.floor(root.Position.X / cs), math.floor(root.Position.Z / cs)
			if x >= gx and x < gx + def.cells[1] and z >= gz and z < gz + def.cells[2] then
				m:Destroy()
				table.remove(s.autos, i)
			end
		end
	end
end

-- def = de voetafdruk op het land (Gebouwen.Voetafdruk; bij een gedraaid gebouw een kopie).
-- facing: richting van de voordeur (0-3), of nil = automatisch naar de weg.
-- fixed: de speler heeft zelf gedraaid, dan draait het gebouw later niet meer vanzelf.
local function addBuilding(s: State, def, gx: number, gz: number, skipRecalc: boolean?, facing: number?, fixed: boolean?)
	local model = Instance.new("Model")
	model.Name = def.name
	-- De client gebruikt deze attributen om de buren-bonus vooraf te tonen
	model:SetAttribute("BuildingId", def.id)
	model:SetAttribute("GX", gx)
	model:SetAttribute("GZ", gz)
	model.Parent = s.folder
	s.cur = model
	if def.cat == Config.CatPower or def.isRoad or def.isRail then
		facing, fixed = 0, false
		if def.cat == Config.CatPower then
			buildInfra(s, def, gx, gz)
		end
	else
		if not isFacing(facing) then
			facing = roadFacing(s, def, gx, gz, def.basis and 2 or 0) or (def.basis and 2 or 0)
			fixed = false
		end
		buildModel(s, def, gx, gz, facing)
	end
	model:SetAttribute("Richting", facing) -- de client leest hieruit de gedraaide voetafdruk
	s.cur = s.folder

	local rec = { id = def.id, gx = gx, gz = gz, def = def, model = model, income = 0, base = 0, connected = false, facing = facing, fixed = fixed == true }
	for x = gx, gx + def.cells[1] - 1 do
		for z = gz, gz + def.cells[2] - 1 do
			s.occ[key(x, z)] = rec
		end
	end
	table.insert(s.list, rec)
	if not def.isRoad then
		autosWegUit(s, def, gx, gz)
	end
	if def.isRoad or def.isRail then
		redrawRoadsAround(s, gx, gz)
	end
	if not skipRecalc then
		recalcNear(s, def, gx, gz)
	end
	return rec
end

-- Spoorwegovergang aan of uit op een weg. De weg blijft, het spoor loopt erdoorheen.
local function zetOverweg(s: State, rec, aan: boolean)
	rec.spoor = aan or nil
	rec.model:SetAttribute("Spoor", aan or nil)
	redrawRoadsAround(s, rec.gx, rec.gz)
end

-- Opslaan -----------------------------------------------------------------------
local function save(player: Player)
	local s = states[player]
	if not s or not s.loaded or not store then
		return
	end
	local parcelList = {}
	for _, part in s.parcels do
		table.insert(parcelList, { Config.SnapParcel(part.Position.X), Config.SnapParcel(part.Position.Z) })
	end
	local buildingList = {}
	for _, rec in s.list do
		-- f = richting van de voordeur, m = 1 als de speler die zelf heeft gekozen
		-- s = 1: op deze weg ligt ook spoor (een overweg)
		table.insert(buildingList, { id = rec.id, gx = rec.gx, gz = rec.gz, f = rec.facing, m = rec.fixed and 1 or 0, s = rec.spoor and 1 or nil, v = (rec.def.isRail or rec.spoor) and s.verbind[key(rec.gx, rec.gz)] or nil })
	end
	local data = { coins = s.coins, parcels = parcelList, buildings = buildingList }
	for _ = 1, 3 do
		local ok = pcall(function()
			store:SetAsync(tostring(player.UserId), data)
		end)
		if ok then
			return
		end
		task.wait(1)
	end
	warn("Opslaan mislukt voor", player.Name)
end

-- Spelers laden ---------------------------------------------------------------------
local function slotParcel(slot: number): (number, number)
	return (slot % 8) * Config.ParcelSpacing, math.floor(slot / 8) * Config.ParcelSpacing
end

-- Is dit stuk land (verschoven met dx, dz) nog van niemand?
local function areaFree(list, dx: number, dz: number): boolean
	for _, p in list do
		if owners[Config.ParcelName(p[1] + dx, p[2] + dz)] then
			return false
		end
	end
	return true
end

-- Een startplek is vrij als de plek zelf en alles eromheen nog van niemand is.
local function slotFree(slot: number): boolean
	if usedSlots[slot] then
		return false
	end
	local sx, sz = slotParcel(slot)
	for ox = -1, 1 do
		for oz = -1, 1 do
			if owners[Config.ParcelName(sx + ox, sz + oz)] then
				return false
			end
		end
	end
	return true
end

-- Korte melding voor de speler, een paar seconden lang meegestuurd met de status.
local function notice(s: State, text: string)
	s.notice = text
	s.noticeUntil = os.clock() + 10
end

local function setup(player: Player)
	local folder = Instance.new("Folder")
	folder.Name = "Stad_" .. player.Name
	folder.Parent = workspace

	local s: State = {
		coins = Config.StartCoins,
		slot = -1,
		home = Vector3.zero,
		parcels = {},
		parcelCount = 0,
		list = {},
		occ = {},
		cur = folder,
		lastAct = 0,
		income = 0,
		pop = 0,
		folder = folder,
		loaded = false,
		notice = nil,
		noticeUntil = 0,
		stroom = Config.BaseStroom,
		stroomNodig = 0,
		noRoad = 0,
		roadUndo = {},
		wissel = {},
		verbind = {},
		autos = {},
	}
	states[player] = s

	-- Opgeslagen voortgang laden
	local ok, data = false, nil
	if store then
		ok, data = pcall(function()
			return store:GetAsync(tostring(player.UserId))
		end)
	end
	local saved = {}
	if ok and typeof(data) == "table" then
		s.coins = tonumber(data.coins) or s.coins
		for _, p in data.parcels or {} do
			if type(p) == "table" and isInt(p[1]) and isInt(p[2]) then
				table.insert(saved, { p[1], p[2] })
			end
		end
	end

	-- Staat er iemand op je oude plek? Dan verhuist je hele stad naar een vrije plek.
	-- Zo raak je nooit land of gebouwen kwijt.
	local dx, dz = 0, 0
	if #saved > 0 and not areaFree(saved, 0, 0) then
		local ax, az = saved[1][1], saved[1][2]
		local slot = 0
		while true do
			local sx, sz = slotParcel(slot)
			if slotFree(slot) and areaFree(saved, sx - ax, sz - az) then
				dx, dz = sx - ax, sz - az
				break
			end
			slot += 1
		end
		usedSlots[slot] = true
		s.slot = slot
		notice(s, "Je oude plek was bezet. Je stad is verhuisd!")
	end
	for _, p in saved do
		local px, pz = p[1] + dx, p[2] + dz
		if not ownsParcel(s, px, pz) then
			claimParcel(player, s, px, pz)
		end
	end

	-- Nieuwe speler: eigen startplek zoeken
	if s.parcelCount == 0 then
		local slot = 0
		while not slotFree(slot) do
			slot += 1
		end
		usedSlots[slot] = true
		s.slot = slot
		local px, pz = slotParcel(slot)
		claimParcel(player, s, px, pz)
		-- Gratis startweg dwars over je eerste stuk land
		local roadDef = Config.ById.Road
		local rz = pz * Config.ParcelCells + Config.ParcelCells // 2
		for i = 0, Config.ParcelCells - 1 do
			addBuilding(s, roadDef, px * Config.ParcelCells + i, rz, true)
		end
		recalc(s)
	end

	for _, part in s.parcels do
		s.home = part.Position
		break
	end
	-- Eerst het landschap rond je stad maken, anders val je erdoorheen
	landschapRond(Config.SnapParcel(s.home.X), Config.SnapParcel(s.home.Z))

	if ok and typeof(data) == "table" then
		local refund = 0
		for _, b in data.buildings or {} do
			local def = type(b) == "table" and Config.ById[b.id]
			if def and isInt(b.gx) and isInt(b.gz) then
				local gx, gz = b.gx + dx * Config.ParcelCells, b.gz + dz * Config.ParcelCells
				local f, fixed = nil, false
				if isFacing(b.f) then
					if b.m ~= nil then
						f, fixed = b.f, b.m == 1
					elseif b.f < 2 or def.cells[1] == def.cells[2] then
						f, fixed = b.f, true -- opgeslagen met een oudere versie
					end
				end
				def = Gebouwen.Voetafdruk(def, f)
				if footprintOk(s, def, gx, gz) then
					if isInt(b.v) and b.v >= 0 and b.v < 16 and (def.isRail or b.s == 1) then
						s.verbind[key(gx, gz)] = b.v
					end
					local rec = addBuilding(s, def, gx, gz, true, f, fixed)
					if b.s == 1 and def.isRoad then
						zetOverweg(s, rec, true)
					end
				else
					-- Past niet meer (bijvoorbeeld omdat een gebouw groter is geworden): geld terug.
					refund += def.cost
				end
			end
		end
		-- Spoor uit een oudere versie (zonder verbindingen): verbind met alle buren met spoor,
		-- zoals het toen werkte.
		for _, rec in s.list do
			local k = key(rec.gx, rec.gz)
			if (rec.def.isRail or rec.spoor) and s.verbind[k] == nil then
				local mask = 0
				for _, d in Vervoer.RICHTINGEN do
					if isRailAt(s, rec.gx + d.X, rec.gz + d.Z) then
						mask = bit32.bor(mask, Vervoer.Bit(d.X, d.Z))
					end
				end
				s.verbind[k] = mask
			end
		end
		if refund > 0 then
			s.coins += refund
			notice(s, "Sommige gebouwen pasten niet meer. Je kreeg " .. refund .. " munten terug.")
		end
		recalc(s)
		if s.noRoad > 0 and refund == 0 then
			notice(s, s.noRoad .. " gebouwen liggen niet aan een weg. Leg er een weg naast!")
		end
	end
	s.loaded = ok -- bij een DataStore-fout niet overschrijven

	local function spawnAt(char: Model)
		task.wait()
		verklein(char)
		-- Naast de startweg (die loopt midden over je land), niet erop: anders stopt al het verkeer voor je
		char:PivotTo(CFrame.new(s.home + Vector3.new(0, 4, -12)))
	end
	player.CharacterAppearanceLoaded:Connect(opmaken)
	if player.Character then
		yellowify(player.Character)
		spawnAt(player.Character)
	end
	player.CharacterAdded:Connect(spawnAt)

	push(player, s)
end

-- Acties ----------------------------------------------------------------------------
local function throttled(s: State): boolean
	local now = os.clock()
	if now - s.lastAct < 0.15 then
		return true
	end
	s.lastAct = now
	return false
end

local legSpoor -- (hieronder) spoor leggen over een rij vakjes

placeFn.OnServerInvoke = function(player, id, worldPos, facing)
	local s = states[player]
	if not s or typeof(id) ~= "string" or typeof(worldPos) ~= "Vector3" then
		return false, "Ongeldig verzoek"
	end
	if throttled(s) then
		return false, "Rustig aan"
	end
	local def = Config.ById[id]
	if not def then
		return false, "Onbekend gebouw"
	end
	if Config.GetTier(s.pop) < def.tier then
		return false, "Nog niet ontgrendeld"
	end
	if def.isRail then
		-- Een stukje spoor (tikken op een telefoon): zelfde als slepen over één vakje
		local ok, msg = legSpoor(s, { { Config.SnapCell(def, worldPos.X, worldPos.Z) } })
		push(player, s)
		return ok, msg
	end
	-- Richting: zelf gekozen (0-3) of automatisch met de voorgevel naar de weg.
	-- Bij -X/+X staat een niet-vierkant gebouw dwars en wisselen de vakjes (3x1 wordt 1x3).
	local gx, gz
	local fixed = false
	if def.isRoad or def.cat == Config.CatPower then
		facing = 0
		gx, gz = Config.SnapCell(def, worldPos.X, worldPos.Z)
	elseif isFacing(facing) then
		fixed = true
		def = Gebouwen.Voetafdruk(def, facing)
		gx, gz = Config.SnapCell(def, worldPos.X, worldPos.Z)
	else
		-- (een station kijkt met het perron naar het spoor, de rest met de deur naar de weg)
		local naar = def.needsRail and isRailAt or isRoadAt
		facing, def, gx, gz = Gebouwen.KiesRichting(def, worldPos.X, worldPos.Z, function(x, z)
			return naar(s, x, z)
		end)
	end
	local cost = Landschap.Kosten(def, gx, gz) -- een weg over water (brug) is duurder
	if s.coins < cost then
		return false, "Te weinig munten"
	end
	local fits, why = footprintOk(s, def, gx, gz)
	if not fits then
		return false, why
	end
	local heeftWeg = Config.HasRoad(def, gx, gz, function(x, z)
		return isRoadAt(s, x, z)
	end)
	if def.needsRail and not Vervoer.HasRail(def, gx, gz, function(x, z)
		return isRailAt(s, x, z)
	end) then
		if not heeftWeg then
			return false, "Een station heeft spoor aan de ene kant en een weg aan de andere kant nodig"
		end
		return false, "Leg eerst spoor ernaast (het perron komt aan de spoorkant)"
	end
	if not heeftWeg then
		return false, "Bouw eerst een weg ernaast"
	end
	s.coins -= cost
	local rec = addBuilding(s, def, gx, gz, nil, facing, fixed)
	push(player, s)
	if def.isRoad then
		table.insert(s.roadUndo, { rec }) -- rechts klikken haalt hem weer weg
		if #s.roadUndo > 20 then
			table.remove(s.roadUndo, 1)
		end
		return true, "Weg aangelegd"
	end
	local mult = rec.model:GetAttribute("Bonus") or 1
	local pct = math.floor((mult - 1) * 100 + 0.5)
	if pct > 0 then
		return true, def.name .. " gebouwd! Buren-bonus +" .. pct .. "%"
	elseif pct < 0 then
		return true, def.name .. " gebouwd, maar buren kosten " .. pct .. "%"
	end
	return true, def.name .. " gebouwd!"
end

-- Haalt een gebouw of weg weg (zonder geld terug; dat regelt de aanroeper).
local function removeRec(s: State, rec, skipRecalc: boolean?)
	local def = rec.def
	for x = rec.gx, rec.gx + def.cells[1] - 1 do
		for z = rec.gz, rec.gz + def.cells[2] - 1 do
			s.occ[key(x, z)] = nil
		end
	end
	rec.model:Destroy()
	table.remove(s.list, table.find(s.list, rec))
	if def.isRoad or def.isRail then
		redrawRoadsAround(s, rec.gx, rec.gz)
	end
	if not skipRecalc then
		recalcNear(s, def, rec.gx, rec.gz)
	end
end

-- Onthoud een groep net gebouwde wegen, zodat rechts klikken ze weer weghaalt.
local function rememberRoads(s: State, recs: { any })
	if #recs == 0 then
		return
	end
	table.insert(s.roadUndo, recs)
	if #s.roadUndo > 20 then
		table.remove(s.roadUndo, 1)
	end
end

-- Rechts klikken bij het bouwen van wegen: de laatste weg weer weghalen, met al je geld terug.
undoRoadsFn.OnServerInvoke = function(player)
	local s = states[player]
	if not s then
		return false, "Ongeldig verzoek"
	end
	if throttled(s) then
		return false, "Rustig aan"
	end
	while #s.roadUndo > 0 do
		local batch = table.remove(s.roadUndo)
		local removed, refund = 0, 0
		local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
		for _, rec in batch do
			if rec.overweg then
				-- Spoor over een weg gelegd: de overweg gaat weer weg, de weg blijft
				local weg = rec.overweg
				if s.occ[key(weg.gx, weg.gz)] == weg and weg.spoor then
					zetOverweg(s, weg, false)
					refund += Vervoer.OverwegKosten
					removed += 1
					x0, z0 = math.min(x0, weg.gx), math.min(z0, weg.gz)
					x1, z1 = math.max(x1, weg.gx), math.max(z1, weg.gz)
				end
			-- Alleen als die weg er nog ligt (niet al gesloopt)
			elseif s.occ[key(rec.gx, rec.gz)] == rec then
				local hadSpoor = rec.spoor
				removeRec(s, rec, true)
				refund += Landschap.Kosten(rec.def, rec.gx, rec.gz)
				removed += 1
				if rec.vervangen then
					-- Deze weg verving een andere soort: die oude weg komt terug,
					-- en het geld dat je daarvoor terugkreeg gaat er weer af.
					local terug = addBuilding(s, rec.vervangen, rec.gx, rec.gz, true)
					refund -= Landschap.Kosten(rec.vervangen, rec.gx, rec.gz)
					if hadSpoor then
						zetOverweg(s, terug, true)
					end
				elseif hadSpoor then
					addBuilding(s, Config.ById.Rail, rec.gx, rec.gz, true) -- het spoor blijft liggen
				end
				x0, z0 = math.min(x0, rec.gx), math.min(z0, rec.gz)
				x1, z1 = math.max(x1, rec.gx), math.max(z1, rec.gz)
			end
		end
		if removed > 0 then
			recalcNear(s, { cells = { x1 - x0 + 1, z1 - z0 + 1 } }, x0, z0, 2)
			s.coins += refund
			push(player, s)
			return true, removed .. " stukken weggehaald (+" .. refund .. ")"
		end
	end
	return false, "Niets om ongedaan te maken"
end

demolishFn.OnServerInvoke = function(player, worldPos)
	local s = states[player]
	if not s or typeof(worldPos) ~= "Vector3" then
		return false, "Ongeldig verzoek"
	end
	if throttled(s) then
		return false, "Rustig aan"
	end
	local cs = Config.CellSize
	local rec = s.occ[key(math.floor(worldPos.X / cs), math.floor(worldPos.Z / cs))]
	if not rec then
		return false, "Hier staat niets"
	end
	local def = rec.def
	local refund = math.floor(Landschap.Kosten(def, rec.gx, rec.gz) * 0.5)
	s.coins += refund
	local hadSpoor = rec.spoor
	removeRec(s, rec)
	if hadSpoor then
		-- Een overweg slopen: eerst gaat de weg weg, het spoor blijft liggen
		addBuilding(s, Config.ById.Rail, rec.gx, rec.gz)
		push(player, s)
		return true, def.name .. " gesloopt, het spoor blijft (+" .. refund .. ")"
	end
	push(player, s)
	return true, def.name .. " gesloopt (+" .. refund .. ")"
end

-- Een hele weg in een keer: de client stuurt de lijst met vakjes die je hebt gesleept.
roadsFn.OnServerInvoke = function(player, cells, roadId)
	local s = states[player]
	if not s or type(cells) ~= "table" then
		return false, "Ongeldig verzoek"
	end
	if throttled(s) then
		return false, "Rustig aan"
	end
	-- Welke soort weg? (zandpad, straat, laan, snelweg...)
	local def = typeof(roadId) == "string" and Config.ById[roadId] or Config.ById.Road
	if not def.isRoad then
		def = Config.ById.Road
	end
	if Config.GetTier(s.pop) < def.tier then
		return false, def.name .. " is nog niet ontgrendeld"
	end
	local replaced = 0
	local placed, why, spent, bridges = 0, nil, 0, 0
	local placedCells = {}
	local placedRecs = {}
	for i, cell in ipairs(cells) do
		if i > 200 then
			break
		end
		if type(cell) == "table" and isInt(cell[1]) and isInt(cell[2]) then
			local gx, gz = cell[1], cell[2]
			local cost = Landschap.Kosten(def, gx, gz)
			-- Ligt er al een andere soort weg? Dan vervangen we die: je betaalt alleen het verschil.
			-- (Die plek is al van jou en ligt goed, dus de nieuwe weg past daar altijd.)
			local old = s.occ[key(gx, gz)]
			local oldDef = old and old.def.isRoad and old.def ~= def and old.def or nil
			local oldCost = oldDef and Landschap.Kosten(oldDef, gx, gz) or 0
			if s.coins + oldCost < cost then
				why = "Te weinig munten"
				break
			end
			local metSpoor = false
			if oldDef then
				metSpoor = old.spoor == true -- een overweg blijft een overweg
				s.coins += oldCost
				removeRec(s, old, true)
				replaced += 1
			elseif old and old.def.isRail and Landschap.Soort(gx, gz) ~= "water" then
				-- Weg over het spoor: daar komt een spoorwegovergang
				metSpoor = true
				removeRec(s, old, true)
			end
			local fits, reason = footprintOk(s, def, gx, gz)
			if not fits and oldDef then
				-- Toch niet gelukt: oude weg terugzetten en het geld weer afhalen
				local terug = addBuilding(s, oldDef, gx, gz, true)
				if metSpoor then
					zetOverweg(s, terug, true)
				end
				s.coins -= oldCost
				replaced -= 1
			elseif not fits and metSpoor then
				addBuilding(s, Config.ById.Rail, gx, gz, true) -- spoor terug
			end
			if fits then
				s.coins -= cost
				spent += cost - oldCost -- bij vervangen alleen het verschil
				if cost ~= def.cost then
					bridges += 1
				end
				local nieuw = addBuilding(s, def, gx, gz, true)
				nieuw.vervangen = oldDef -- zodat rechts klikken de oude weg terugzet
				if metSpoor then
					zetOverweg(s, nieuw, true)
				end
				table.insert(placedRecs, nieuw)
				table.insert(placedCells, { gx, gz })
				placed += 1
			else
				why = why or reason
			end
		end
	end
	rememberRoads(s, placedRecs)
	if placed > 0 then
		-- Een keer opnieuw rekenen voor het hele gebied rond de nieuwe weg
		local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
		for _, c in placedCells do
			x0, z0 = math.min(x0, c[1]), math.min(z0, c[2])
			x1, z1 = math.max(x1, c[1]), math.max(z1, c[2])
		end
		recalcNear(s, { cells = { x1 - x0 + 1, z1 - z0 + 1 } }, x0, z0, 2)
	end
	push(player, s)
	if placed > 0 and replaced > 0 then
		return true, placed .. " stukken " .. def.name .. " (" .. replaced .. " vervangen, -" .. spent .. ")"
	end
	if placed == 0 then
		return false, why or "Hier kan geen weg"
	end
	if bridges > 0 then
		return true, placed .. " stukken weg aangelegd, waarvan " .. bridges .. " brug (-" .. spent .. ")"
	end
	return true, placed .. " stukken " .. def.name .. " aangelegd (-" .. spent .. ")"
end

-- Spoor leggen ------------------------------------------------------------------------------

-- Verbindt de gesleepte vakjes met elkaar (in de volgorde van slepen) en de uiteinden met het
-- spoor dat er al lag: rechtdoor, of een los eindje dat precies naar dit vakje wijst.
-- Een spoor dat ernaast ligt (parallel) wordt dus niet verbonden.
-- Nieuw stuk spoor: nog nergens mee verbonden (ook oude verbindingen van buren naar hier vergeten)
local function nieuwSpoor(s: State, gx: number, gz: number)
	s.verbind[key(gx, gz)] = 0
	for _, d in Vervoer.RICHTINGEN do
		local nk = key(gx + d.X, gz + d.Z)
		local nm = s.verbind[nk]
		if nm then
			s.verbind[nk] = bit32.band(nm, bit32.bnot(Vervoer.Bit(-d.X, -d.Z)))
		end
	end
end

local function verbindLijn(s: State, lijn)
	local veranderd = {}
	local function maak(ax: number, az: number, bx: number, bz: number)
		local ka, kb = key(ax, az), key(bx, bz)
		s.verbind[ka] = bit32.bor(s.verbind[ka] or 0, Vervoer.Bit(bx - ax, bz - az))
		s.verbind[kb] = bit32.bor(s.verbind[kb] or 0, Vervoer.Bit(ax - bx, az - bz))
		veranderd[ka] = { ax, az }
		veranderd[kb] = { bx, bz }
	end
	local inLijn = {}
	for _, c in lijn do
		if c then
			inLijn[key(c[1], c[2])] = true
		end
	end
	for i = 2, #lijn do
		local a, b = lijn[i - 1], lijn[i]
		if a and b and math.abs(a[1] - b[1]) + math.abs(a[2] - b[2]) == 1 then
			maak(a[1], a[2], b[1], b[2])
		end
	end
	-- Uiteinden: elk stukje dat aan één kant (of nergens) aan de lijn vastzit
	for i, c in lijn do
		if c then
			local voor, na = lijn[i - 1], lijn[i + 1]
			local binnen = nil -- richting vanaf c de lijn in
			local losVoor = not (voor and math.abs(voor[1] - c[1]) + math.abs(voor[2] - c[2]) == 1)
			local losNa = not (na and math.abs(na[1] - c[1]) + math.abs(na[2] - c[2]) == 1)
			if losVoor ~= losNa then
				local o = losVoor and na or voor
				binnen = Vector3.new(o[1] - c[1], 0, o[2] - c[2])
			end
			if losVoor or losNa then
				for _, d in Vervoer.RICHTINGEN do
					local nx, nz = c[1] + d.X, c[2] + d.Z
					local nk = key(nx, nz)
					if not inLijn[nk] and isRailAt(s, nx, nz) and (not binnen or d ~= binnen) then
						local nm = s.verbind[nk]
						local rechtdoor = binnen ~= nil and d == -binnen
						-- Los eindje van het oude spoor dat recht naar dit vakje doorloopt
						local eindje = nm ~= nil and (nm == 0 or (Vervoer.Aantal(nm) == 1 and Vervoer.Heeft(nm, d.X, d.Z)))
						if rechtdoor or eindje then
							maak(c[1], c[2], nx, nz)
						end
					end
				end
			end
		end
	end
	for _, c in veranderd do
		redrawRoadsAround(s, c[1], c[2])
	end
end
-- Net als een weg: slepen over vakjes. Over water wordt het een spoorbrug, over een weg een overweg.
legSpoor = function(s: State, cells): (boolean, string)
	local def = Config.ById.Rail
	if Config.GetTier(s.pop) < def.tier then
		return false, "Spoor kan vanaf " .. Config.Tiers[def.tier].name
	end
	local placed, overwegen, bruggen, spent = 0, 0, 0, 0
	local why = nil
	local recs, gedaan = {}, {}
	local lijn = {} -- de vakjes waar nu spoor ligt, in de volgorde van slepen (false = onderbroken)
	for i, cell in ipairs(cells) do
		if i > 200 then
			break
		end
		if type(cell) == "table" and isInt(cell[1]) and isInt(cell[2]) then
			local gx, gz = cell[1], cell[2]
			local old = s.occ[key(gx, gz)]
			if old and old.def.isRoad and not old.spoor then
				if Landschap.Soort(gx, gz) == "water" then
					why = why or "Geen overweg op een brug"
				elseif s.coins < Vervoer.OverwegKosten then
					why = "Te weinig munten"
					break
				else
					s.coins -= Vervoer.OverwegKosten
					spent += Vervoer.OverwegKosten
					zetOverweg(s, old, true)
					table.insert(recs, { overweg = old })
					table.insert(gedaan, { gx, gz })
					nieuwSpoor(s, gx, gz)
					table.insert(lijn, { gx, gz })
					overwegen += 1
				end
			elseif old and (old.def.isRail or old.spoor) then
				-- hier ligt al spoor
				table.insert(lijn, { gx, gz })
			else
				local cost = Landschap.Kosten(def, gx, gz)
				if s.coins < cost then
					why = "Te weinig munten"
					break
				end
				local fits, reason = footprintOk(s, def, gx, gz)
				if fits then
					s.coins -= cost
					spent += cost
					if cost ~= def.cost then
						bruggen += 1
					end
					nieuwSpoor(s, gx, gz)
					table.insert(recs, addBuilding(s, def, gx, gz, true))
					table.insert(gedaan, { gx, gz })
					table.insert(lijn, { gx, gz })
					placed += 1
				else
					why = why or reason
					table.insert(lijn, false)
				end
			end
		end
	end
	rememberRoads(s, recs)
	verbindLijn(s, lijn)
	if #gedaan == 0 then
		return false, why or "Hier kan geen spoor"
	end
	local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
	for _, c in gedaan do
		x0, z0 = math.min(x0, c[1]), math.min(z0, c[2])
		x1, z1 = math.max(x1, c[1]), math.max(z1, c[2])
	end
	recalcNear(s, { cells = { x1 - x0 + 1, z1 - z0 + 1 } }, x0, z0, 1)
	local msg = placed .. " stukken spoor"
	if bruggen > 0 then
		msg ..= ", waarvan " .. bruggen .. " brug"
	end
	if overwegen > 0 then
		msg ..= " en " .. overwegen .. (overwegen == 1 and " overweg" or " overwegen")
	end
	return true, msg .. " (-" .. spent .. ")"
end

local railsFn = Instance.new("RemoteFunction")
railsFn.Name = "PlaceRails"
railsFn.Parent = remotes

railsFn.OnServerInvoke = function(player, cells)
	local s = states[player]
	if not s or type(cells) ~= "table" then
		return false, "Ongeldig verzoek"
	end
	if throttled(s) then
		return false, "Rustig aan"
	end
	local ok, msg = legSpoor(s, cells)
	push(player, s)
	return ok, msg
end

buyFn.OnServerInvoke = function(player, px, pz)
	local s = states[player]
	if not s or not isInt(px) or not isInt(pz) then
		return false, "Ongeldig verzoek"
	end
	if throttled(s) then
		return false, "Rustig aan"
	end
	if owners[Config.ParcelName(px, pz)] then
		return false, "Dit land is al van iemand"
	end
	if
		not (
			ownsParcel(s, px + 1, pz)
			or ownsParcel(s, px - 1, pz)
			or ownsParcel(s, px, pz + 1)
			or ownsParcel(s, px, pz - 1)
		)
	then
		return false, "Koop land naast je eigen stad"
	end
	if not Landschap.LandOk(px, pz) then
		return false, "Daar liggen heuvels, daar kun je niet bouwen"
	end
	local cost = Config.ParcelCost(s.parcelCount)
	if s.coins < cost then
		return false, "Te weinig munten"
	end
	s.coins -= cost
	claimParcel(player, s, px, pz)
	push(player, s)
	return true, "Land gekocht!"
end

-- Geparkeerde auto's ------------------------------------------------------------------
-- Naast je wegen staan een paar auto's op een oprit. Hoe meer weg, hoe meer auto's (max 8).
local function parkeerPlek(s: State): CFrame?
	local cs = Config.CellSize
	local wegen = {}
	for _, rec in s.list do
		if rec.def.isRoad then
			table.insert(wegen, rec)
		end
	end
	if #wegen == 0 then
		return nil
	end
	for _ = 1, 12 do
		local w = wegen[math.random(#wegen)]
		local d = DIRS[math.random(#DIRS)]
		local x, z = w.gx + d[1], w.gz + d[2]
		local soort = Landschap.Soort(x, z)
		if not s.occ[key(x, z)] and ownsParcel(s, Config.ParcelOfCell(x), Config.ParcelOfCell(z)) and (soort == "land" or soort == "strand") then
			local vrij = true
			for _, m in s.autos do
				local r = m.PrimaryPart
				if r and math.floor(r.Position.X / cs) == x and math.floor(r.Position.Z / cs) == z then
					vrij = false
				end
			end
			if vrij then
				-- Met de neus naar de weg, op de oprit
				local pos = Vector3.new((x + 0.5) * cs, 0.3, (z + 0.5) * cs)
				return CFrame.lookAt(pos, pos - Vector3.new(d[1], 0, d[2]))
			end
		end
	end
	return nil
end

task.spawn(function()
	while true do
		task.wait(8)
		for _, s in states do
			local wegen, geparkeerd = 0, 0
			for _, rec in s.list do
				if rec.def.isRoad then
					wegen += 1
				end
			end
			for _, m in s.autos do
				if m:GetAttribute("Soort") == "geparkeerd" then
					geparkeerd += 1
				end
			end
			if wegen > 0 and geparkeerd < math.min(8, 1 + wegen // 8) then
				local cf = parkeerPlek(s)
				if cf then
					local merk, kleur = Autos.Kies()
					maakAuto(s, cf, Autos.Kleur(kleur), merk, "geparkeerd")
				end
			end
		end
	end
end)

-- Een rijdende auto aanhouden en vriendelijk vragen of je mag rijden.
-- De auto's van het verkeer bestaan alleen op jouw scherm; de server zet er een echte auto neer.
local vraagFn = Instance.new("RemoteFunction")
vraagFn.Name = "VraagAuto"
vraagFn.Parent = remotes

vraagFn.OnServerInvoke = function(player, cf, merk, kleur)
	local s = states[player]
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not s or typeof(cf) ~= "CFrame" or not Autos.Bestaat(merk) or not isInt(kleur) or not hrp or not hum then
		return false
	end
	if throttled(s) or hum.SeatPart or (hrp.Position - cf.Position).Magnitude > 20 then
		return false
	end
	-- Alleen op je eigen wegen
	local cs = Config.CellSize
	if not isRoadAt(s, math.floor(cf.Position.X / cs), math.floor(cf.Position.Z / cs)) then
		return false
	end
	-- Hoogstens 2 geleende auto's tegelijk: de oudste lege gaat terug
	local geleend = {}
	for i, m in s.autos do
		if m:GetAttribute("Soort") == "geleend" and not autoBezet(m) then
			table.insert(geleend, i)
		end
	end
	if #geleend >= 2 then
		s.autos[geleend[1]]:Destroy()
		table.remove(s.autos, geleend[1])
	end
	local look = cf.LookVector
	local pos = Vector3.new(cf.Position.X, 0.6, cf.Position.Z)
	local model = maakAuto(s, CFrame.lookAt(pos, pos + Vector3.new(look.X, 0, look.Z)), Autos.Kleur(kleur), merk, "geleend")
	local seat = model:FindFirstChild("Bestuurder") :: Seat
	seat:Sit(hum)
	return true
end

-- Inkomsten ---------------------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(1)
		for player, s in states do
			s.coins = math.floor((s.coins + s.income) * 10 + 0.5) / 10 -- inkomen kan 0,1 munt zijn
			push(player, s) -- ook zonder inkomen: zo krijgt een nieuwe client altijd zijn status
		end
	end
end)

-- Uitjes (vissen, sterren, winkelen) mogen munten geven en vragen
Pret.Start({
	munten = function(player: Player, plus: number): boolean
		local s = states[player]
		if not s then
			return false
		end
		if plus < 0 and s.coins < -plus then
			return false
		end
		s.coins += plus
		push(player, s)
		return true
	end,
})

-- Levenscyclus ------------------------------------------------------------------------
Players.PlayerAdded:Connect(setup)
for _, p in Players:GetPlayers() do
	task.spawn(setup, p)
end

Players.PlayerRemoving:Connect(function(player)
	save(player)
	local s = states[player]
	if s then
		if s.slot >= 0 then
			usedSlots[s.slot] = nil
		end
		for _, part in s.parcels do
			owners[part.Name] = nil
			part:Destroy()
		end
		s.folder:Destroy()
		for _, m in s.autos do
			m:Destroy()
		end
	end
	states[player] = nil
end)

game:BindToClose(function()
	for player in states do
		task.spawn(save, player)
	end
	task.wait(2)
end)

-- Autosave elke 60 seconden
task.spawn(function()
	while true do
		task.wait(60)
		for player in states do
			task.spawn(save, player)
		end
	end
end)
