-- Server: open wereld, land kopen, economie, plaatsen van gebouwen en opslaan.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage.Shared.Config)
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

local roadsFn = Instance.new("RemoteFunction")
roadsFn.Name = "PlaceRoads"
roadsFn.Parent = remotes

local demolishFn = Instance.new("RemoteFunction")
demolishFn.Name = "Demolish"
demolishFn.Parent = remotes

-- Wereld: grote grasvlakte (een Part mag maximaal 2048 studs zijn, dus tegels) --
local parcelsFolder = Instance.new("Folder")
parcelsFolder.Name = "Parcels"
parcelsFolder.Parent = workspace

do
	local TILE = 2048
	for ix = -1, 4 do
		for iz = -1, 2 do
			local tile = Instance.new("Part")
			tile.Name = "Gras"
			tile.Anchored = true
			tile.Size = Vector3.new(TILE, 2, TILE)
			tile.Position = Vector3.new(ix * TILE + TILE / 2, -1, iz * TILE + TILE / 2)
			tile.Color = Color3.fromRGB(120, 190, 85)
			tile.Material = Enum.Material.Grass
			tile.TopSurface = Enum.SurfaceType.Smooth
			tile.Parent = workspace
		end
	end
end

-- Sfeer: zonnige blauwe lucht met witte wolkjes
Lighting.ClockTime = 14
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
	noRoad: number, -- gebouwen zonder weg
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
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = Vector3.new(ps, 0.4, ps)
	part.Position = Vector3.new((px + 0.5) * ps, 0.1, (pz + 0.5) * ps)
	part.Color = Color3.fromRGB(175, 225, 120)
	part.Material = Enum.Material.Grass
	part:SetAttribute("OwnerId", player.UserId)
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
	return true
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

local GOLD = rgb(240, 200, 70)
local GREY = rgb(190, 190, 195)

local function buildModel(s: State, def, gx: number, gz: number)
	local cs = Config.CellSize
	local w, d, h = def.cells[1] * cs - 0.6, def.cells[2] * cs - 0.6, def.height
	local c = Vector3.new((gx + def.cells[1] / 2) * cs, 0.2, (gz + def.cells[2] / 2) * cs)
	local id, v = def.arch, def.variant

	local function at(x: number, y: number, z: number): Vector3
		return c + Vector3.new(x, y, z)
	end
	-- P(naam, breedte, hoogte, diepte, x, y, z, kleur, materiaal, vorm)
	local function P(name, sx, sy, sz, x, y, z, color, material, shape): Part
		return add(s, name, Vector3.new(sx, sy, sz), at(x, y, z), color, material, shape)
	end
	local function upright(part: Part)
		part.Orientation = Vector3.new(0, 0, 90) -- cilinder rechtop
	end

	-- Gebouwen met een eigen vorm
	if id == "Stadium" then
		upright(P(id, h, w, d, 0, h / 2, 0, def.color, nil, Enum.PartType.Cylinder))
		upright(P("Veld", 0.4, w * 0.7, d * 0.7, 0, h + 0.2, 0, rgb(90, 190, 80), Enum.Material.Grass, Enum.PartType.Cylinder))
		for _, q in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
			P("Mast", 1, 12, 1, q[1] * w * 0.4, h + 6, q[2] * d * 0.4, rgb(120, 120, 130))
			P("Lamp", 3, 1, 3, q[1] * w * 0.4, h + 12.5, q[2] * d * 0.4, rgb(255, 250, 200), Enum.Material.Neon)
		end
		return
	elseif id == "Radio" then
		P("Zendhuisje", w * 0.6, 5, d * 0.6, 0, 2.5, 0, rgb(200, 200, 205))
		for i = 0, 5 do
			local t = 3 - i * 0.3
			P("Mast", t, h / 6, t, 0, h / 12 + i * h / 6, 0, i % 2 == 0 and rgb(220, 60, 60) or rgb(240, 240, 240))
		end
		P("Lamp", 2, 2, 2, 0, h + 1, 0, rgb(255, 80, 80), Enum.Material.Neon, Enum.PartType.Ball)
		return
	elseif id == "Funfair" then
		P("Grond", w, h, d, 0, h / 2, 0, def.color, Enum.Material.Grass)
		P("Rad", 1, 26, 26, 0, 15, 0, rgb(235, 80, 80), nil, Enum.PartType.Cylinder)
		P("RadBinnen", 1.2, 22, 22, 0, 15, 0, rgb(255, 250, 235), nil, Enum.PartType.Cylinder)
		P("Poot", 2, 15, 2, 0, 7.5, -3, rgb(120, 120, 130))
		P("Poot", 2, 15, 2, 0, 7.5, 3, rgb(120, 120, 130))
		P("Kraam", 8, 6, 8, -w / 2 + 6, 4, d / 2 - 6, rgb(255, 150, 190))
		P("Kraam", 8, 6, 8, w / 2 - 6, 4, d / 2 - 6, rgb(255, 215, 60))
		return
	end

	P(id, w, h, d, 0, h / 2, 0, def.color, (id == "Park") and Enum.Material.Grass or nil)
	local top = h
	if def.roof then
		P("Dak", w + 1, 0.8, d + 1, 0, top + 0.4, 0, def.roof)
	end

	-- Ramen als banden (weinig parts, goedkoop voor de server)
	if h >= 20 then
		for y = 6, h - 6, 8 do
			for _, side in { -1, 1 } do
				P("Ramen", w - 4, 3, 0.3, 0, y, side * (d / 2 + 0.1), rgb(255, 240, 150), Enum.Material.Neon)
			end
		end
	end

	-- Herkenningspunten per type
	if id == "House" then
		P("Deur", 1.6, 3, 0.3, 0, 1.5, -d / 2 - 0.1, rgb(120, 80, 50))
	elseif id == "Bungalow" then
		P("Schoorsteen", 1.6, 4, 1.6, w / 4, top + 2.8, 0, rgb(130, 90, 80))
	elseif id == "Villa" then
		P("Garage", w * 0.4, 5, 4, -w / 4, 2.5, -d / 2 - 2, def.color:Lerp(rgb(0, 0, 0), 0.12))
		P("Deur", 2, 4, 0.3, w / 4, 2, -d / 2 - 0.1, rgb(120, 80, 50))
	elseif id == "Townhouse" then
		local cols = { rgb(240, 150, 150), rgb(150, 200, 240), rgb(240, 220, 130) }
		for i = -1, 1 do
			P("Gevel", w / 3 - 0.6, h * 0.9, 0.4, i * w / 3, h * 0.45, -d / 2 - 0.2, cols[i + 2])
		end
	elseif id == "Apartment" then
		for y = 6, h - 6, 6 do
			P("Balkon", w * 0.8, 0.5, 1.5, 0, y, -d / 2 - 0.75, rgb(90, 90, 100))
		end
	elseif id == "Tower" then
		P("Antenne", 0.6, 14, 0.6, 0, top + 7, 0, GREY)
	elseif id == "Factory" then
		for _, dx in { -w / 4, w / 4 } do
			upright(P("Koeltoren", 22, 7, 7, dx, top + 11.8, 0, rgb(185, 195, 185), nil, Enum.PartType.Cylinder))
		end
	elseif id == "Shop" then
		upright(P("Donut", 2, 6, 6, 0, top + 3.5, 0, rgb(235, 150, 190), nil, Enum.PartType.Cylinder))
	elseif id == "Park" then
		for _, q in { { -8, -8 }, { 9, 6 }, { -3, 10 } } do
			P("Stam", 1, 5, 1, q[1], 2.5, q[2], rgb(120, 82, 48))
			P("Kruin", 6, 6, 6, q[1], 7, q[2], rgb(60, 154, 60), nil, Enum.PartType.Ball)
		end
	elseif id == "Kiosk" or id == "Bakery" then
		P("Luifel", w + 2, 0.6, 3, 0, h - 1, -d / 2 - 1.5, rgb(235, 235, 235))
		P("Luifel", w / 3, 0.65, 3.1, -w / 3, h - 1, -d / 2 - 1.5, rgb(230, 80, 80))
		P("Luifel", w / 3, 0.65, 3.1, w / 3, h - 1, -d / 2 - 1.5, rgb(230, 80, 80))
		if id == "Bakery" then
			P("Schoorsteen", 1.6, 4, 1.6, w / 4, top + 2.8, d / 4, rgb(130, 90, 80))
		end
	elseif id == "Market" then
		for i = -1, 1 do
			P("Kraam", 6, 3, 4, i * w * 0.3, 1.5, -d * 0.1, rgb(150, 105, 70))
			P("Luifel", 7, 0.5, 5, i * w * 0.3, 5, -d * 0.1, i == 0 and rgb(230, 70, 70) or rgb(70, 170, 90))
		end
	elseif id == "Mall" then
		P("Bord", w * 0.5, 4, 1, 0, h + 2.5, -d / 2, rgb(255, 120, 60), Enum.Material.Neon)
		P("Glas", w * 0.8, 6, 0.3, 0, 4, -d / 2 - 0.1, rgb(190, 230, 250), Enum.Material.Glass)
	elseif id == "Cafe" then
		for _, sx in { -1, 1 } do
			P("Paal", 0.4, 5, 0.4, sx * w * 0.3, 2.5, -d / 2 - 3, GREY)
			P("Parasol", 4, 0.5, 4, sx * w * 0.3, 5.2, -d / 2 - 3, rgb(230, 70, 70))
		end
	elseif id == "Bar" then
		P("Bord", 6, 2.5, 0.6, 0, h - 1.5, -d / 2 - 0.3, rgb(255, 230, 80), Enum.Material.Neon)
		P("Deur", 2, 4, 0.4, 0, 2, -d / 2 - 0.2, rgb(70, 40, 30))
	elseif id == "Restaurant" then
		P("Bord", 5, 2, 0.5, 0, h - 1.5, -d / 2 - 0.3, rgb(255, 230, 80), Enum.Material.Neon)
		P("Terras", w * 0.8, 0.3, 4, 0, 0.3, -d / 2 - 2.5, rgb(150, 105, 70))
	elseif id == "FastFood" then
		P("Paal", 1, 14, 1, w / 2 + 2, 7, -d / 2, GREY)
		P("Bord", 6, 6, 1, w / 2 + 2, 15, -d / 2, rgb(255, 210, 0), Enum.Material.Neon)
	elseif id == "Church" then
		P("Toren", 4, 10, 4, 0, top + 5, 0, def.color)
		P("Spits", 3, 5, 3, 0, top + 12.5, 0, def.roof, nil, Enum.PartType.Wedge)
		P("Kruis", 0.6, 4, 0.6, 0, top + 17, 0, GOLD)
		P("Kruis", 2.4, 0.6, 0.6, 0, top + 17.5, 0, GOLD)
	elseif id == "Supermarket" then
		P("Bord", w * 0.55, 3, 0.6, 0, h - 2, -d / 2 - 0.3, rgb(230, 60, 60))
		P("Ruit", w * 0.6, 3.5, 0.3, 0, 3.2, -d / 2 - 0.1, rgb(190, 230, 250), Enum.Material.Glass)
	elseif id == "School" then
		P("Vlaggenstok", 0.5, 12, 0.5, w / 2 - 3, top + 6, 0, GREY)
		P("Vlag", 4, 2.5, 0.2, w / 2 - 5, top + 11, 0, rgb(235, 70, 70))
		P("Klok", 4, 4, 0.4, 0, h - 3, -d / 2 - 0.2, rgb(255, 250, 235), Enum.Material.Neon)
	elseif id == "Library" or id == "Museum" or id == "Bank" then
		P("Trap", w * 0.7, 1, 3, 0, 0.5, -d / 2 - 1.5, rgb(215, 215, 220))
		for i = -2, 2 do
			P("Zuil", 1.2, h - 2, 1.2, i * w * 0.18, (h - 2) / 2 + 1, -d / 2 - 1.2, rgb(250, 245, 235))
		end
		if id == "Bank" then
			P("Bord", w * 0.6, 2, 0.5, 0, h + 1.5, -d / 2, GOLD, Enum.Material.Neon)
		end
	elseif id == "Firestation" then
		P("Toren", 5, h + 10, 5, w / 2 - 3, (h + 10) / 2, d / 2 - 3, rgb(200, 55, 50))
		P("Torendak", 6, 0.8, 6, w / 2 - 3, h + 10.4, d / 2 - 3, def.roof)
		P("Poort", 7, 6, 0.4, -3, 3, -d / 2 - 0.2, rgb(245, 245, 245))
	elseif id == "Police" then
		P("Streep", w + 0.2, 2, d + 0.2, 0, h * 0.45, 0, rgb(40, 60, 150))
		P("Zwaailicht", 2, 1.2, 2, 0, top + 1.4, 0, rgb(60, 120, 255), Enum.Material.Neon)
	elseif id == "CityHall" then
		P("Klokkentoren", 6, 14, 6, 0, top + 7.5, 0, def.color)
		P("Klok", 3.4, 3.4, 0.4, 0, top + 10, -3.2, rgb(255, 250, 235), Enum.Material.Neon)
		P("Spits", 6, 4, 6, 0, top + 16.5, 0, def.roof, nil, Enum.PartType.Wedge)
		for i = -2, 2 do
			P("Zuil", 1.2, h - 2, 1.2, i * 4.5, (h - 2) / 2, -d / 2 - 1.2, rgb(250, 245, 235))
		end
	elseif id == "Hospital" then
		P("Kruis", 8, 2.4, 0.5, 0, h - 5, -d / 2 - 0.3, rgb(230, 40, 40), Enum.Material.Neon)
		P("Kruis", 2.4, 8, 0.5, 0, h - 5, -d / 2 - 0.3, rgb(230, 40, 40), Enum.Material.Neon)
		P("Landingsplek", 10, 0.3, 10, 0, top + 1, 0, rgb(220, 220, 225))
	elseif id == "Cinema" then
		P("Reclame", w * 0.7, 4, 1, 0, top + 3, -d / 2 + 2, rgb(255, 80, 200), Enum.Material.Neon)
		P("Luifel", w * 0.7, 0.6, 3, 0, 5, -d / 2 - 1.5, rgb(80, 40, 120))
	elseif id == "Theater" then
		P("Marquee", w * 0.6, 3, 1.2, 0, 5, -d / 2 - 0.8, rgb(255, 230, 100), Enum.Material.Neon)
		P("Bord", w * 0.5, 3, 0.6, 0, h + 2, -d / 2 + 1, rgb(200, 40, 60), Enum.Material.Neon)
	elseif id == "Pool" then
		P("Water", w - 3, 0.4, d - 3, 0, h + 0.2, 0, rgb(70, 160, 240), Enum.Material.Glass)
		P("Duikplank", 1.5, 0.3, 6, w / 2 - 4, h + 1.5, 0, rgb(245, 245, 245))
	elseif id == "Gym" then
		P("Bord", w * 0.5, 2.5, 0.5, 0, h - 1.8, -d / 2 - 0.3, rgb(255, 120, 60), Enum.Material.Neon)
	elseif id == "Warehouse" then
		for i = -1, 1 do
			P("Deur", 5, 6, 0.3, i * w * 0.28, 3, -d / 2 - 0.1, rgb(150, 150, 160))
		end
	elseif id == "Farm" then
		upright(P("Silo", 14, 5, 5, w / 2 - 4, 7, d / 2 - 4, GREY, nil, Enum.PartType.Cylinder))
		P("Schuur", w * 0.5, 2, d + 1, -w / 4, top + 1, 0, rgb(120, 40, 35))
	elseif id == "Recycling" then
		local bins = { rgb(70, 170, 90), rgb(70, 120, 210), rgb(240, 200, 60) }
		for i = -1, 1 do
			P("Bak", 3, 2.5, 3, i * 5, 1.3, -d / 2 - 2.5, bins[i + 2])
		end
	elseif id == "Hotel" then
		P("Bord", 10, 3, 1, 0, top + 2.5, 0, rgb(255, 215, 60), Enum.Material.Neon)
		P("Luifel", w * 0.6, 0.6, 4, 0, 5, -d / 2 - 2, rgb(150, 40, 40))
	elseif id == "Skyscraper" or id == "Office" then
		P("Antenne", 0.8, 16, 0.8, 0, top + 8, 0, GREY)
	end

	-- Variatie per uitvoering: dezelfde soort ziet er per variant net anders uit
	local k = v % 5
	if k == 1 then
		P("Schoorsteen", 2, 4, 2, w / 4, top + 2.8, d / 4, rgb(130, 90, 80))
	elseif k == 2 then
		P("Airco", 4, 2, 4, -w / 4, top + 1.8, 0, rgb(200, 200, 205))
	elseif k == 3 then
		P("Luifel", w * 0.6, 0.6, 2.5, 0, 4.5, -d / 2 - 1.25, def.roof or rgb(200, 70, 70))
	elseif k == 4 then
		P("Antenne", 0.5, 8, 0.5, w / 4, top + 4.8, -d / 4, GREY)
	end
	if v >= 12 then
		P("Sierrand", w + 1.4, 0.5, d + 1.4, 0, h * 0.55, 0, GOLD)
	end
	if v >= 20 then
		P("Ster", 3, 3, 3, 0, top + 20, 0, GOLD, Enum.Material.Neon, Enum.PartType.Ball)
	end
end

-- Wegen en centrales ---------------------------------------------------------------
local function isRoadAt(s: State, x: number, z: number): boolean
	local rec = s.occ[key(x, z)]
	return rec ~= nil and rec.def.isRoad == true
end

local DIRS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local ASFALT = rgb(70, 70, 78)
local STOEP = rgb(200, 200, 195)

-- Een weg ziet er anders uit afhankelijk van de wegen ernaast:
-- witte streepjes naar elke aansluitende weg, een stoep aan de andere kanten.
local function drawRoad(s: State, rec)
	local model = rec.model
	model:ClearAllChildren()
	local cs = Config.CellSize
	local c = Vector3.new((rec.gx + 0.5) * cs, 0, (rec.gz + 0.5) * cs)
	local prev = s.cur
	s.cur = model
	add(s, "Asfalt", Vector3.new(cs, 0.4, cs), c + Vector3.new(0, 0.4, 0), ASFALT, Enum.Material.Asphalt)
	local links = 0
	for _, dir in DIRS do
		local dx, dz = dir[1], dir[2]
		if isRoadAt(s, rec.gx + dx, rec.gz + dz) then
			links += 1
			local size = dx ~= 0 and Vector3.new(2.2, 0.1, 0.4) or Vector3.new(0.4, 0.1, 2.2)
			add(s, "Streep", size, c + Vector3.new(dx * 2.4, 0.65, dz * 2.4), rgb(250, 250, 250))
		else
			local size = dx ~= 0 and Vector3.new(1.2, 0.3, cs) or Vector3.new(cs, 0.3, 1.2)
			add(s, "Stoep", size, c + Vector3.new(dx * (cs / 2 - 0.6), 0.75, dz * (cs / 2 - 0.6)), STOEP, Enum.Material.Concrete)
		end
	end
	if links >= 3 then
		-- Kruispunt: geen streep in het midden, wel een zebrapad-gevoel met een lichte tegel
		add(s, "Kruispunt", Vector3.new(2, 0.1, 2), c + Vector3.new(0, 0.65, 0), rgb(110, 110, 118))
	elseif links > 0 then
		add(s, "Streep", Vector3.new(0.4, 0.1, 0.4), c + Vector3.new(0, 0.65, 0), rgb(250, 250, 250))
	end
	s.cur = prev
end

-- Na bouwen of slopen van een weg: deze weg en de wegen ernaast opnieuw tekenen.
local function redrawRoadsAround(s: State, gx: number, gz: number)
	for _, dir in { { 0, 0 }, table.unpack(DIRS) } do
		local rec = s.occ[key(gx + dir[1], gz + dir[2])]
		if rec and rec.def.isRoad then
			drawRoad(s, rec)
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
	if rec.def.isRoad then
		rec.base, rec.income, rec.connected = 0, 0, true
		return
	end
	rec.connected = Config.HasRoad(rec.def, rec.gx, rec.gz, function(x, z)
		return isRoadAt(s, x, z)
	end)
	setNoRoadSign(rec, not rec.connected)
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
	local supply, demand, noRoad = Config.BaseStroom, 0, 0
	for _, rec in s.list do
		if rec.connected then
			supply += rec.def.power
			demand += rec.def.use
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
	s.stroom, s.stroomNodig, s.noRoad = supply, demand, noRoad
	s.income = math.floor(total * 10 + 0.5) / 10
end

-- Alle gebouwen opnieuw uitrekenen (na het laden).
local function recalc(s: State)
	for _, rec in s.list do
		updateRec(s, rec)
	end
	sumIncome(s)
end

-- Alleen de gebouwen rond een plek opnieuw uitrekenen (na bouwen of slopen).
-- Een weg verandert alleen iets voor gebouwen er direct naast, dus dan is range 1 genoeg.
local function recalcNear(s: State, def, gx: number, gz: number, range: number?)
	local r = range or (def.isRoad and 1 or Config.NeighborMaxRange)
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
end

local function addBuilding(s: State, def, gx: number, gz: number, skipRecalc: boolean?)
	local model = Instance.new("Model")
	model.Name = def.name
	-- De client gebruikt deze attributen om de buren-bonus vooraf te tonen
	model:SetAttribute("BuildingId", def.id)
	model:SetAttribute("GX", gx)
	model:SetAttribute("GZ", gz)
	model.Parent = s.folder
	s.cur = model
	if def.cat == Config.CatPower then
		buildInfra(s, def, gx, gz)
	elseif not def.isRoad then
		buildModel(s, def, gx, gz)
	end
	s.cur = s.folder

	local rec = { id = def.id, gx = gx, gz = gz, def = def, model = model, income = 0, base = 0, connected = false }
	for x = gx, gx + def.cells[1] - 1 do
		for z = gz, gz + def.cells[2] - 1 do
			s.occ[key(x, z)] = rec
		end
	end
	s.pop += def.pop
	table.insert(s.list, rec)
	if def.isRoad then
		redrawRoadsAround(s, gx, gz)
	end
	if not skipRecalc then
		recalcNear(s, def, gx, gz)
	end
	return rec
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
		table.insert(buildingList, { id = rec.id, gx = rec.gx, gz = rec.gz })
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

	if ok and typeof(data) == "table" then
		local refund = 0
		for _, b in data.buildings or {} do
			local def = type(b) == "table" and Config.ById[b.id]
			if def and isInt(b.gx) and isInt(b.gz) then
				local gx, gz = b.gx + dx * Config.ParcelCells, b.gz + dz * Config.ParcelCells
				if footprintOk(s, def, gx, gz) then
					addBuilding(s, def, gx, gz, true)
				else
					-- Past niet meer (bijvoorbeeld omdat een gebouw groter is geworden): geld terug.
					refund += def.cost
				end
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
		char:PivotTo(CFrame.new(s.home + Vector3.new(0, 6, 0)))
	end
	player.CharacterAppearanceLoaded:Connect(yellowify)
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

placeFn.OnServerInvoke = function(player, id, worldPos)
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
	if s.coins < def.cost then
		return false, "Te weinig munten"
	end
	local gx, gz = Config.SnapCell(def, worldPos.X, worldPos.Z)
	local fits, why = footprintOk(s, def, gx, gz)
	if not fits then
		return false, why
	end
	if not Config.HasRoad(def, gx, gz, function(x, z)
		return isRoadAt(s, x, z)
	end) then
		return false, "Bouw eerst een weg ernaast"
	end
	s.coins -= def.cost
	local rec = addBuilding(s, def, gx, gz)
	push(player, s)
	if def.isRoad then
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
	for x = rec.gx, rec.gx + def.cells[1] - 1 do
		for z = rec.gz, rec.gz + def.cells[2] - 1 do
			s.occ[key(x, z)] = nil
		end
	end
	s.pop -= def.pop
	local refund = math.floor(def.cost * 0.5)
	s.coins += refund
	rec.model:Destroy()
	table.remove(s.list, table.find(s.list, rec))
	if def.isRoad then
		redrawRoadsAround(s, rec.gx, rec.gz)
	end
	recalcNear(s, def, rec.gx, rec.gz)
	push(player, s)
	return true, def.name .. " gesloopt (+" .. refund .. ")"
end

-- Een hele weg in een keer: de client stuurt de lijst met vakjes die je hebt gesleept.
roadsFn.OnServerInvoke = function(player, cells)
	local s = states[player]
	if not s or type(cells) ~= "table" then
		return false, "Ongeldig verzoek"
	end
	if throttled(s) then
		return false, "Rustig aan"
	end
	local def = Config.ById.Road
	local placed, why = 0, nil
	local placedCells = {}
	for i, cell in ipairs(cells) do
		if i > 200 then
			break
		end
		if type(cell) == "table" and isInt(cell[1]) and isInt(cell[2]) then
			local gx, gz = cell[1], cell[2]
			if s.coins < def.cost then
				why = "Te weinig munten"
				break
			end
			local fits, reason = footprintOk(s, def, gx, gz)
			if fits then
				s.coins -= def.cost
				addBuilding(s, def, gx, gz, true)
				table.insert(placedCells, { gx, gz })
				placed += 1
			else
				why = why or reason
			end
		end
	end
	if placed > 0 then
		-- Een keer opnieuw rekenen voor het hele gebied rond de nieuwe weg
		local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
		for _, c in placedCells do
			x0, z0 = math.min(x0, c[1]), math.min(z0, c[2])
			x1, z1 = math.max(x1, c[1]), math.max(z1, c[2])
		end
		recalcNear(s, { cells = { x1 - x0 + 1, z1 - z0 + 1 } }, x0, z0, 1)
	end
	push(player, s)
	if placed == 0 then
		return false, why or "Hier kan geen weg"
	end
	return true, placed .. " stukken weg aangelegd (-" .. placed * def.cost .. ")"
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
	local cost = Config.ParcelCost(s.parcelCount)
	if s.coins < cost then
		return false, "Te weinig munten"
	end
	s.coins -= cost
	claimParcel(player, s, px, pz)
	push(player, s)
	return true, "Land gekocht!"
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
