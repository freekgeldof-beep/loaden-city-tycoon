-- LOADEN CITY TYCOON - installer
-- Plak dit hele bestand in de Command Bar van Roblox Studio (View > Command Bar) en druk op Enter.

local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")

local function put(class, name, parent, source)
	local old = parent:FindFirstChild(name)
	if old then old:Destroy() end
	local inst = Instance.new(class)
	inst.Name = name
	inst.Source = source
	inst.Parent = parent
	return inst
end

local shared = RS:FindFirstChild("Shared") or Instance.new("Folder")
shared.Name = "Shared"
shared.Parent = RS

put("ModuleScript", "Config", shared, [==[
-- Gedeelde instellingen: gebouwen, stadsniveaus en grondgebied.
-- Alles wat je wilt balanceren staat hier.

local Config = {}

Config.CellSize = 8 -- studs per rastervakje
Config.ParcelCells = 6 -- een stuk land is 6x6 vakjes
Config.ParcelSize = 48 -- = ParcelCells * CellSize
Config.StartCoins = 100
Config.ParcelSpacing = 16 -- afstand tussen startplekken van spelers, in stukken land

-- Stadsniveau hangt af van het aantal inwoners.
Config.Tiers = {
	{ name = "Gehucht", pop = 0 },
	{ name = "Dorp", pop = 20 },
	{ name = "Stad", pop = 100 },
	{ name = "Grote stad", pop = 400 },
	{ name = "Metropool", pop = 1500 },
	{ name = "Wereldstad", pop = 5000 },
	{ name = "Megastad", pop = 15000 },
	{ name = "Utopia", pop = 50000 },
}

-- tier = vanaf welk stadsniveau het gebouw te koop is.
-- cells = footprint in rastervakjes, height = hoogte in studs.
Config.Categories = { "Wonen", "Winkels", "Eten", "Publiek", "Vrije tijd", "Industrie", "Kantoor", "Wegen", "Energie" }
Config.CatRoads = 8
Config.CatPower = 9
-- Volgorde van de tabbladen in het bouwmenu: eerst wegen en stroom, dan de rest.
Config.TabOrder = { 8, 9, 1, 2, 3, 4, 5, 6, 7 }

-- 40 gebouwtypes x 25 uitvoeringen = 1000 gebouwen.
-- { key, naam, categorie, cellen, hoogte, kosten, inkomen, inwoners, niveau, kleur, dak }
-- De kolom inkomen wordt niet meer gebruikt: het echte inkomen volgt alleen uit de prijs
-- (Config.Payback, zie onder). Zo verdient een duurder gebouw altijd meer.
local ARCHETYPES = {
	{ "House", "Huisje", 1, { 1, 1 }, 6, 50, 1, 4, 1, { 252, 228, 150 }, { 205, 95, 65 } },
	{ "Bungalow", "Bungalow", 1, { 1, 1 }, 5, 90, 2, 6, 1, { 200, 230, 200 }, { 150, 90, 70 } },
	{ "Villa", "Villa", 1, { 2, 2 }, 9, 400, 7, 16, 2, { 255, 235, 205 }, { 170, 70, 60 } },
	{ "Townhouse", "Rijtjeshuis", 1, { 3, 1 }, 9, 300, 6, 12, 2, { 225, 150, 120 }, { 110, 70, 60 } },
	{ "Apartment", "Flat", 1, { 2, 2 }, 24, 900, 20, 40, 3, { 214, 160, 110 }, { 120, 120, 130 } },
	{ "Tower", "Woontoren", 1, { 2, 2 }, 50, 4000, 90, 160, 4, { 170, 190, 215 }, { 90, 90, 110 } },
	{ "Kiosk", "Kiosk", 2, { 1, 1 }, 5, 120, 3, 0, 1, { 255, 170, 60 }, { 230, 80, 80 } },
	{ "Bakery", "Bakkerij", 2, { 1, 1 }, 7, 180, 4, 1, 1, { 240, 200, 150 }, { 160, 90, 60 } },
	{ "Shop", "Donutwinkel", 2, { 1, 1 }, 9, 250, 6, 2, 2, { 255, 150, 190 }, { 255, 235, 200 } },
	{ "Supermarket", "Supermarkt", 2, { 3, 2 }, 8, 650, 16, 4, 2, { 120, 200, 140 }, { 90, 90, 100 } },
	{ "Market", "Markt", 2, { 3, 2 }, 4, 700, 20, 0, 2, { 230, 190, 120 }, { 200, 70, 70 } },
	{ "Mall", "Winkelcentrum", 2, { 4, 3 }, 14, 3500, 80, 10, 4, { 220, 220, 235 }, { 100, 100, 120 } },
	{ "Cafe", "Café", 3, { 1, 1 }, 7, 220, 6, 0, 1, { 235, 200, 160 }, { 120, 80, 60 } },
	{ "Bar", "Kroeg", 3, { 2, 1 }, 8, 400, 10, 0, 2, { 150, 100, 70 }, { 80, 50, 40 } },
	{ "Restaurant", "Restaurant", 3, { 2, 1 }, 9, 600, 16, 0, 2, { 235, 170, 150 }, { 90, 60, 60 } },
	{ "FastFood", "Snackbar", 3, { 2, 2 }, 8, 1100, 32, 0, 3, { 255, 210, 60 }, { 210, 50, 50 } },
	{ "Church", "Kerkje", 4, { 2, 2 }, 10, 500, 8, 6, 2, { 235, 235, 225 }, { 150, 80, 70 } },
	{ "School", "School", 4, { 3, 2 }, 10, 1400, 30, 20, 3, { 230, 190, 110 }, { 160, 70, 60 } },
	{ "Library", "Bibliotheek", 4, { 2, 2 }, 12, 1600, 34, 6, 3, { 225, 215, 200 }, { 110, 100, 95 } },
	{ "Firestation", "Brandweerkazerne", 4, { 2, 2 }, 10, 1500, 25, 10, 3, { 220, 70, 60 }, { 90, 90, 100 } },
	{ "Police", "Politiebureau", 4, { 2, 2 }, 11, 1500, 26, 10, 3, { 90, 120, 190 }, { 60, 70, 100 } },
	{ "CityHall", "Stadhuis", 4, { 3, 2 }, 14, 3000, 55, 20, 3, { 235, 225, 205 }, { 120, 110, 100 } },
	{ "Hospital", "Ziekenhuis", 4, { 3, 3 }, 20, 5000, 130, 80, 4, { 245, 245, 250 }, { 150, 150, 160 } },
	{ "Museum", "Museum", 4, { 3, 2 }, 13, 4200, 100, 10, 4, { 235, 225, 205 }, { 130, 120, 110 } },
	{ "Park", "Parkje", 5, { 2, 2 }, 1, 80, 1, 0, 1, { 110, 200, 90 }, nil },
	{ "Gym", "Sportschool", 5, { 2, 2 }, 9, 1300, 30, 0, 3, { 150, 150, 160 }, { 80, 80, 90 } },
	{ "Pool", "Zwembad", 5, { 3, 2 }, 2, 1700, 40, 0, 3, { 90, 170, 230 }, nil },
	{ "Cinema", "Bioscoop", 5, { 2, 2 }, 12, 1800, 45, 0, 3, { 120, 90, 170 }, { 70, 60, 90 } },
	{ "Theater", "Theater", 5, { 3, 2 }, 14, 2800, 70, 0, 3, { 150, 50, 70 }, { 70, 40, 50 } },
	{ "Stadium", "Stadion", 5, { 4, 4 }, 12, 9000, 260, 0, 4, { 190, 190, 200 }, nil },
	{ "Funfair", "Pretpark", 5, { 4, 4 }, 2, 40000, 1400, 0, 5, { 110, 200, 90 }, nil },
	{ "Farm", "Boerderij", 6, { 3, 2 }, 8, 700, 14, 2, 2, { 200, 60, 50 }, { 110, 80, 60 } },
	{ "Warehouse", "Magazijn", 6, { 3, 2 }, 9, 1200, 28, 0, 3, { 170, 150, 120 }, { 110, 110, 115 } },
	{ "Recycling", "Recyclingstation", 6, { 2, 2 }, 7, 1000, 22, 0, 3, { 110, 190, 120 }, { 70, 100, 80 } },
	{ "Factory", "Kerncentrale", 6, { 3, 2 }, 14, 2500, 70, 10, 4, { 160, 180, 160 }, { 90, 90, 100 } },
	{ "Bank", "Bank", 7, { 2, 2 }, 16, 3500, 90, 0, 4, { 220, 210, 170 }, { 110, 100, 70 } },
	{ "Office", "Kantoor", 7, { 2, 2 }, 45, 6000, 180, 60, 4, { 120, 170, 225 }, { 80, 80, 100 } },
	{ "Hotel", "Hotel", 7, { 2, 2 }, 36, 7500, 200, 100, 4, { 230, 170, 120 }, { 90, 60, 60 } },
	{ "Skyscraper", "Wolkenkrabber", 7, { 2, 2 }, 90, 25000, 800, 200, 5, { 245, 205, 80 }, { 80, 80, 100 } },
	{ "Radio", "Zendmast", 7, { 2, 2 }, 120, 30000, 900, 0, 5, { 235, 235, 235 }, nil },
}

-- { muurkleur, dakkleur }
local PALETTES = {
	{ { 252, 228, 150 }, { 205, 95, 65 } },
	{ { 255, 170, 170 }, { 150, 60, 70 } },
	{ { 170, 220, 255 }, { 70, 100, 160 } },
	{ { 200, 235, 170 }, { 90, 130, 80 } },
	{ { 255, 200, 120 }, { 160, 100, 50 } },
	{ { 220, 190, 240 }, { 110, 80, 150 } },
	{ { 255, 235, 200 }, { 190, 90, 60 } },
	{ { 150, 210, 200 }, { 60, 110, 110 } },
	{ { 245, 150, 110 }, { 120, 60, 50 } },
	{ { 235, 235, 150 }, { 150, 150, 60 } },
	{ { 190, 200, 240 }, { 80, 90, 150 } },
	{ { 255, 190, 210 }, { 170, 70, 110 } },
	{ { 210, 170, 130 }, { 100, 70, 55 } },
	{ { 170, 230, 210 }, { 70, 130, 110 } },
	{ { 250, 210, 90 }, { 140, 100, 30 } },
	{ { 200, 200, 215 }, { 95, 95, 115 } },
	{ { 240, 120, 100 }, { 110, 40, 40 } },
	{ { 140, 190, 235 }, { 50, 80, 130 } },
	{ { 225, 245, 190 }, { 110, 150, 70 } },
	{ { 255, 215, 230 }, { 200, 100, 140 } },
	{ { 245, 225, 175 }, { 130, 95, 70 } },
	{ { 190, 160, 220 }, { 80, 60, 120 } },
	{ { 255, 150, 60 }, { 120, 70, 30 } },
	{ { 210, 235, 245 }, { 90, 130, 160 } },
}

local ADJECTIVES = {
	"Klassiek", "Gezellig", "Modern", "Zonnig", "Retro", "Chique", "Knus", "Fleurig", "Strak", "Landelijk",
	"Stads", "Luxe", "Oud", "Nieuw", "Groot", "Compact", "Trots", "Vrolijk", "Statig", "Speels",
	"Elegant", "Robuust", "Koninklijk", "Futuristisch", "Legendarisch",
}
Config.Variants = #ADJECTIVES

local FLAT = { Park = true, Pool = true, Funfair = true }

-- Inkomen hangt alleen af van de prijs, dus duurder = altijd meer munten per seconde.
-- Terugverdientijd zonder bonussen: 100 s voor een gebouw van 50 munten,
-- ongeveer 6 minuten voor 4.000 en 25 minuten voor 500.000.
-- Stroom en voorzieningen maken dat 2 tot 4 keer zo snel (zie Buren-bonus en stroom).
Config.PaybackStart = 100
Config.PaybackGrowth = 0.3
function Config.Payback(cost: number): number
	return Config.PaybackStart * (cost / 50) ^ Config.PaybackGrowth
end

-- Huizen geven ook inwoners en voorzieningen geven bonussen aan anderen,
-- daarom verdienen ze zelf iets minder.
Config.CatIncome = { [1] = 0.85, [4] = 0.9 }

function Config.IncomeFor(cost: number, cat: number): number
	local inc = cost / Config.Payback(cost) * (Config.CatIncome[cat] or 1)
	return math.max(0.1, math.floor(inc * 10 + 0.5) / 10)
end

local function rgb(c)
	return Color3.fromRGB(c[1], c[2], c[3])
end

Config.Buildings = {}
Config.ById = {}
for a, row in ARCHETYPES do
	local key, name, cat, cells, height, cost, income, pop, tier, body, roof = table.unpack(row)
	for v = 0, Config.Variants - 1 do
		local pal = PALETTES[(v * 5 + a * 3) % #PALETTES + 1]
		local vTier = math.min(#Config.Tiers, tier + v // 6)
		local vCost = math.floor(cost * 1.13 ^ v + 0.5)
		local def = {
			id = string.format("A%d_%d", a, v),
			arch = key,
			variant = v,
			name = name .. " " .. ADJECTIVES[v + 1],
			cat = cat,
			cells = cells,
			height = FLAT[key] and height or math.floor(height * (1 + 0.045 * v) + 0.5),
			cost = vCost,
			income = Config.IncomeFor(vCost, cat),
			pop = math.floor(pop * 1.14 ^ v + 0.5), -- groeit iets sneller dan de prijs
			tier = vTier,
			color = v == 0 and rgb(body) or rgb(pal[1]),
			roof = roof and (v == 0 and rgb(roof) or rgb(pal[2])) or nil,
		}
		table.insert(Config.Buildings, def)
		Config.ById[def.id] = def
		if v == 0 then
			Config.ById[key] = def -- korte alias voor oude opslag
		end
	end
end

-- Wegen en energie ----------------------------------------------------------------
-- Net als in SimCity: elk gebouw moet aan een weg liggen, anders verdient het niets.
-- Gebouwen gebruiken stroom (⚡). Centrales maken stroom. Is er te weinig stroom,
-- dan krijgen gebouwen minder stroom-bonus.
Config.BaseStroom = 10 -- gratis stroom van het net, genoeg voor de eerste huisjes
Config.StroomBonus = 0.5 -- gebouw met stroom verdient 50% meer

local function extra(def)
	table.insert(Config.Buildings, def)
	Config.ById[def.id] = def
	if def.variant == 0 then
		Config.ById[def.arch] = def
	end
end

-- Soorten wegen. Ze sluiten allemaal op elkaar aan; alleen het uiterlijk en de buren-bonus verschillen.
-- De gewone straat houdt id "Road", zodat oude opgeslagen steden blijven werken.
-- { id, naam, kosten, niveau, stijl, uitleg }
local ROADS = {
	{ "Road_Zand", "Zandpad", 4, 1, "zand", "Goedkoop, zonder stoep" },
	{ "Road", "Straat", 10, 1, "straat", "Stoep, zebrapad, stoplicht" },
	{ "Road_Klinker", "Dorpsstraat", 15, 1, "klinker", "Rode klinkers, gezellig" },
	{ "Road_Laan", "Laan met bomen", 30, 2, "laan", "Woning ernaast +10%, rotonde" },
	{ "Road_Snelweg", "Snelweg", 45, 3, "snelweg", "Winkels/kantoor +15%, huizen -15%" },
}
for _, r in ROADS do
	local id, name, cost, tier, stijl, desc = table.unpack(r)
	extra({
		id = id,
		arch = id,
		variant = 0,
		name = name,
		desc = desc,
		cat = Config.CatRoads,
		cells = { 1, 1 },
		height = 0.4,
		cost = cost,
		income = 0,
		pop = 0,
		tier = tier,
		color = rgb({ 70, 70, 78 }),
		isRoad = true,
		roadStyle = stijl,
		roadRange = stijl == "snelweg" and 2 or 1, -- tot hoever een nieuwe weg buren beinvloedt
	})
end

-- { key, naam, cellen, hoogte, kosten, stroom, niveau, kleur }
local PLANTS = {
	{ "Windmill", "Windmolen", { 1, 1 }, 18, 80, 10, 1, { 245, 245, 245 } },
	{ "Solar", "Zonnepark", { 2, 2 }, 1, 450, 70, 2, { 60, 80, 140 } },
	{ "Coal", "Kolencentrale", { 3, 2 }, 12, 2500, 450, 3, { 120, 110, 105 } },
	{ "Gas", "Gascentrale", { 3, 3 }, 14, 12000, 2500, 5, { 200, 200, 190 } },
	{ "Fusion", "Fusiecentrale", { 4, 4 }, 20, 90000, 20000, 7, { 150, 220, 255 } },
}
for _, row in PLANTS do
	local key, name, cells, height, cost, power, tier, color = table.unpack(row)
	extra({
		id = "E_" .. key,
		arch = key,
		variant = 0,
		name = name,
		cat = Config.CatPower,
		cells = cells,
		height = height,
		cost = cost,
		income = 0,
		pop = 0,
		tier = tier,
		color = rgb(color),
		power = power,
	})
end

-- Stroomverbruik: groter en hoger niveau = meer stroom. Parkjes gebruiken niets.
local NO_POWER = { Park = true }
for _, def in Config.Buildings do
	def.power = def.power or 0
	if def.arch == "Factory" then
		-- De Kerncentrale uit Industrie maakt nu ook stroom.
		def.power = math.floor(300 * 1.13 ^ def.variant + 0.5)
	end
	if def.isRoad or def.power > 0 or NO_POWER[def.arch] then
		def.use = 0
	else
		def.use = def.cells[1] * def.cells[2] * def.tier
	end
end

-- Ligt er een weg direct naast dit gebouw (niet schuin)?
-- isRoad(x, z) geeft true als op dat vakje een weg ligt.
function Config.HasRoad(def, gx: number, gz: number, isRoad): boolean
	if def.isRoad then
		return true
	end
	local w, d = def.cells[1], def.cells[2]
	for x = gx, gx + w - 1 do
		if isRoad(x, gz - 1) or isRoad(x, gz + d) then
			return true
		end
	end
	for z = gz, gz + d - 1 do
		if isRoad(gx - 1, z) or isRoad(gx + w, z) then
			return true
		end
	end
	return false
end

-- Stoplichten ------------------------------------------------------------------------
-- Alle stoplichten volgen dezelfde klok (servertijd), elk kruispunt met een eigen verschuiving.
-- Eerst groen voor verkeer langs X (oost-west), dan voor verkeer langs Z (noord-zuid).
Config.StoplichtCyclus = 16
function Config.Stoplicht(t: number, gx: number, gz: number, as: string): string
	local f = (t + (gx * 7 + gz * 13) % Config.StoplichtCyclus) % Config.StoplichtCyclus
	if as == "z" then
		f = (f + Config.StoplichtCyclus / 2) % Config.StoplichtCyclus
	end
	if f < 6 then
		return "groen"
	elseif f < 7.5 then
		return "oranje"
	end
	return "rood"
end

-- Vermenigvuldiger voor gebouwen die stroom gebruiken: 1,5 bij genoeg stroom,
-- minder als er te weinig is (bij helemaal geen stroom 1, dus nooit minder dan normaal).
function Config.StroomFactor(supply: number, demand: number): number
	local r = demand <= 0 and 1 or math.min(1, supply / demand)
	return 1 + Config.StroomBonus * r
end

-- Buren-bonus ---------------------------------------------------------------------
-- Een gebouw verdient meer of minder afhankelijk van wat er naast staat.
-- van = welk gebouw de bonus geeft, voor = welk gebouw de bonus krijgt.
-- arch = gebouwsoort (key uit ARCHETYPES), cat = categorienummer, "alles" = elk gebouw.
-- afstand = hoeveel vakjes tussen de gebouwen mag zitten (1 = ernaast, ook schuin).
-- Elke regel telt maar één keer per gebouw, ook als er meer van zulke buren zijn.
local GEBOUWEN = { cat = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true, [7] = true } }
local WONEN = { cat = { [1] = true } }
Config.NeighborRules = {
	{ naam = "Parkje", van = { arch = { Park = true } }, voor = WONEN, bonus = 0.5, afstand = 1 },
	{ naam = "Veel klanten", van = { arch = { Apartment = true, Tower = true } }, voor = { arch = { Bakery = true, Cafe = true } }, bonus = 0.3, afstand = 1 },
	{ naam = "Industrie", van = { cat = { [6] = true } }, voor = WONEN, bonus = -0.25, afstand = 1 },
	{ naam = "Kerkje", van = { arch = { Church = true } }, voor = WONEN, bonus = 0.15, afstand = 2 },
	-- Voorzieningen met een bereik (in vakjes; een stuk land is 6 vakjes breed)
	{ naam = "Politie", van = { arch = { Police = true } }, voor = GEBOUWEN, bonus = 0.25, afstand = 6, voorziening = true },
	{ naam = "Brandweer", van = { arch = { Firestation = true } }, voor = GEBOUWEN, bonus = 0.25, afstand = 6, voorziening = true },
	{ naam = "Ziekenhuis", van = { arch = { Hospital = true } }, voor = WONEN, bonus = 0.25, afstand = 8, voorziening = true },
	{ naam = "School", van = { arch = { School = true, Library = true } }, voor = WONEN, bonus = 0.25, afstand = 6, voorziening = true },
	{ naam = "Uitgaan", van = { cat = { [5] = true }, niet = { Park = true } }, voor = WONEN, bonus = 0.15, afstand = 4, voorziening = true },
	{ naam = "Winkels", van = { cat = { [2] = true, [3] = true } }, voor = WONEN, bonus = 0.15, afstand = 3, voorziening = true },
	{ naam = "Vieze lucht", van = { arch = { Coal = true } }, voor = WONEN, bonus = -0.3, afstand = 3 },
	-- Soorten wegen
	{ naam = "Mooie laan", van = { arch = { Road_Laan = true } }, voor = WONEN, bonus = 0.1, afstand = 1 },
	{ naam = "Lawaai snelweg", van = { arch = { Road_Snelweg = true } }, voor = WONEN, bonus = -0.15, afstand = 1 },
	{ naam = "Snelweg dichtbij", van = { arch = { Road_Snelweg = true } }, voor = { cat = { [2] = true, [3] = true, [6] = true, [7] = true } }, bonus = 0.15, afstand = 2 },
}

Config.NeighborMaxRange = 0
for _, rule in Config.NeighborRules do
	Config.NeighborMaxRange = math.max(Config.NeighborMaxRange, rule.afstand)
end

local function matches(sel, def): boolean
	if sel == "alles" then
		return true
	end
	-- niet = gebouwsoorten die er niet bij horen (een Parkje heeft al een eigen regel)
	if sel.niet and sel.niet[def.arch] then
		return false
	end
	return (sel.arch ~= nil and sel.arch[def.arch] == true) or (sel.cat ~= nil and sel.cat[def.cat] == true)
end

local function inside(def, gx: number, gz: number, x: number, z: number): boolean
	return x >= gx and x < gx + def.cells[1] and z >= gz and z < gz + def.cells[2]
end

-- Zoekt het eerste gebouw rond een footprint dat aan check voldoet.
-- lookup(x, z) geeft het gebouw op dat vakje: { def, gx, gz } of nil.
local function findAround(def, gx: number, gz: number, range: number, lookup, check)
	for x = gx - range, gx + def.cells[1] - 1 + range do
		for z = gz - range, gz + def.cells[2] - 1 + range do
			if not inside(def, gx, gz, x, z) then
				local other = lookup(x, z)
				if other and check(other) then
					return other
				end
			end
		end
	end
	return nil
end

-- Welke buren helpen of hinderen dit gebouw op deze plek?
-- Geeft de vermenigvuldiger (1 = normaal, 1.5 = +50%) en een lijst { regel, bron }.
function Config.NeighborEffects(def, gx: number, gz: number, lookup): (number, { any })
	local found = {}
	local sum = 0
	for _, rule in Config.NeighborRules do
		if matches(rule.voor, def) then
			local src = findAround(def, gx, gz, rule.afstand, lookup, function(o)
				return o.actief ~= false and matches(rule.van, o.def) -- (een station zonder spoor telt niet)
			end)
			if src then
				sum += rule.bonus
				table.insert(found, { regel = rule, bron = src })
			end
		end
	end
	return math.max(0, 1 + sum), found
end

-- Hoe ver reikt deze voorziening (politie, school...)? 0 als het geen voorziening is.
function Config.ServiceRange(def): (number, string?)
	local best, name = 0, nil
	for _, rule in Config.NeighborRules do
		if rule.voorziening and matches(rule.van, def) and rule.afstand > best then
			best, name = rule.afstand, rule.naam
		end
	end
	return best, name
end

-- Welke bestaande gebouwen veranderen als je dit gebouw hier neerzet?
-- Geeft een lijst { regel, doel } met alleen effecten die er nu nog niet zijn.
function Config.NeighborTargets(def, gx: number, gz: number, lookup): { any }
	local out = {}
	local seen = {}
	for _, rule in Config.NeighborRules do
		if matches(rule.van, def) then
			local r = rule.afstand
			for x = gx - r, gx + def.cells[1] - 1 + r do
				for z = gz - r, gz + def.cells[2] - 1 + r do
					local t = not inside(def, gx, gz, x, z) and lookup(x, z)
					if t and not seen[t] and matches(rule.voor, t.def) then
						seen[t] = true
						-- Heeft dit doel deze regel al van een ander gebouw?
						local already = findAround(t.def, t.gx, t.gz, r, lookup, function(o)
							return o.actief ~= false and matches(rule.van, o.def)
						end)
						if not already then
							table.insert(out, { regel = rule, doel = t })
						end
					end
				end
			end
			seen = {}
		end
	end
	return out
end

-- Inkomen met bonus, afgerond op 0,1 munt.
function Config.BonusIncome(base: number, mult: number): number
	return math.floor(base * mult * 10 + 0.5) / 10
end

function Config.GetTier(pop: number): number
	local tier = 1
	for i, t in Config.Tiers do
		if pop >= t.pop then
			tier = i
		end
	end
	return tier
end

-- Prijs van het volgende stuk land, afhankelijk van hoeveel je er al hebt.
function Config.ParcelCost(owned: number): number
	return math.floor(150 * 1.12 ^ (owned - 1))
end

function Config.ParcelName(px: number, pz: number): string
	return "P_" .. px .. "_" .. pz
end

-- Welk stuk land hoort bij een wereldpositie / rastervakje
function Config.SnapParcel(worldCoord: number): number
	return math.floor(worldCoord / Config.ParcelSize)
end

function Config.ParcelOfCell(cell: number): number
	return math.floor(cell / Config.ParcelCells)
end

-- Rekent een wereldpositie om naar het hoekvakje van een gebouw,
-- zodat het gebouw rond de muis gecentreerd wordt.
function Config.SnapCell(def, x: number, z: number): (number, number)
	local fx, fz = def.cells[1], def.cells[2]
	local gx = math.floor(x / Config.CellSize - fx / 2 + 0.5)
	local gz = math.floor(z / Config.CellSize - fz / 2 + 0.5)
	return gx, gz
end

return Config
]==])

put("ModuleScript", "Gebouwen", shared, [==[
-- Gebouwen: hoe elk gebouw eruitziet.
--
-- Elk gebouwtype heeft hieronder een eigen functie: Types.<Key>(k), met dezelfde Key als in
-- Config (bijvoorbeeld Types.House voor "Huisje"). Een nieuw gebouw toevoegen? Schrijf een
-- nieuwe functie Types.<Key> en gebruik de bouwstenen van de Kit: muur, raam, deur, zadeldak,
-- platDak, luifel, bord, boom, enzovoort. Een gebouw zonder eigen functie krijgt vanzelf een
-- nette standaardvorm (zie Types.Standaard onderaan).
--
-- Afspraken:
--   * De voorkant (met de deur) is de -Z kant. x = links/rechts, y = omhoog, z = voor/achter.
--   * Posities zijn ten opzichte van het midden van het gebouw op de grond.
--   * k.w, k.d, k.h = breedte, diepte en hoogte van het gebouw in studs.
--   * Ramen steken door het hele gebouw heen: met één raam zie je er een aan de voor- en de
--     achterkant. Dat scheelt de helft van de Parts.

local Config = require(script.Parent:WaitForChild("Config"))
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local Gebouwen = {}

local M = Enum.Material
local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local KLEUR = {
	glas = rgb(150, 200, 230),
	glasDonker = rgb(60, 100, 140),
	glasWarm = rgb(255, 215, 140),
	kozijn = rgb(250, 248, 240),
	deur = rgb(115, 72, 45),
	stoep = rgb(205, 205, 200),
	grijs = rgb(185, 185, 190),
	donker = rgb(60, 60, 70),
	goud = rgb(240, 200, 70),
	steen = rgb(240, 235, 225),
	dakGrijs = rgb(95, 95, 102),
	groen = rgb(75, 160, 70),
	stam = rgb(115, 80, 50),
	water = rgb(70, 165, 235),
	rood = rgb(220, 60, 55),
}
Gebouwen.Kleur = KLEUR

-- Bouwstijl per uitvoering, afgeleid van het bijvoeglijk naamwoord in Config (ADJECTIVES):
-- 0 Klassiek, 1 Gezellig, 2 Modern, 3 Zonnig, 4 Retro, 5 Chique, 6 Knus, 7 Fleurig, 8 Strak,
-- 9 Landelijk, 10 Stads, 11 Luxe, 12 Oud, 13 Nieuw, 14 Groot, 15 Compact, 16 Trots, 17 Vrolijk,
-- 18 Statig, 19 Speels, 20 Elegant, 21 Robuust, 22 Koninklijk, 23 Futuristisch, 24 Legendarisch
local STIJL_VAN = {
	[0] = "klassiek", "landelijk", "modern", "vrolijk", "vrolijk", "klassiek", "landelijk", "vrolijk", "modern",
	"landelijk", "modern", "klassiek", "landelijk", "modern", "klassiek", "modern", "klassiek", "vrolijk",
	"klassiek", "vrolijk", "modern", "landelijk", "klassiek", "futur", "futur",
}
function Gebouwen.Stijl(variant: number): string
	return STIJL_VAN[variant] or "klassiek"
end

-- Wat de stijl verandert aan gebouwen zonder eigen stijlontwerp (winkels, voorzieningen...)
local STIJL_KOZIJN = {
	klassiek = KLEUR.kozijn,
	landelijk = rgb(40, 95, 60),
	modern = rgb(45, 45, 50),
	vrolijk = nil, -- per uitvoering een vrolijke kleur, zie Kit:raam
	futur = rgb(235, 245, 255),
}
local STIJL_MUUR = { landelijk = M.WoodPlanks, modern = M.Concrete }
local VROLIJKE_KOZIJNEN = { rgb(255, 120, 150), rgb(90, 200, 255), rgb(255, 210, 60), rgb(150, 230, 120), rgb(200, 140, 255) }

-- Kit: de bouwdoos voor één gebouw ------------------------------------------------
local Kit = {}
Kit.__index = Kit

-- Richting van de voordeur (waar de weg ligt):
--   0 = -Z (standaard), 1 = +Z, 2 = -X, 3 = +X
-- Het gebouw wordt in zijn eigen assenstelsel gebouwd (voorkant altijd -Z) en daarna gedraaid.
local DRAAI = { [0] = 0, [1] = math.pi, [2] = math.pi / 2, [3] = -math.pi / 2 }

function Kit.new(def, gx: number, gz: number, parent: Instance, richting: number?)
	local cs = Config.CellSize
	local k = setmetatable({}, Kit)
	richting = DRAAI[richting or 0] and richting or 0
	def = def.basis or def -- altijd het ongedraaide gebouw
	k.def = def
	k.v = def.variant or 0
	-- De voorgevel is altijd de breedte uit Config (cells[1]); het gebouw zelf staat
	-- een kwartslag gedraaid op het land als de deur naar -X of +X wijst.
	local fx, fz = def.cells[1], def.cells[2]
	if richting >= 2 then
		fx, fz = fz, fx
	end
	k.w = def.cells[1] * cs - 0.6
	k.d = def.cells[2] * cs - 0.6
	k.h = def.height
	k.base = CFrame.new((gx + fx / 2) * cs, 0.2, (gz + fz / 2) * cs) * CFrame.Angles(0, DRAAI[richting], 0)
	k.parent = parent
	k.count = 0
	k.top = 0
	k.wall = def.color
	k.roof = def.roof or def.color:Lerp(BLACK, 0.4)
	k.trim = def.color:Lerp(BLACK, 0.35)
	k.ramen = 0
	k.stijl = Gebouwen.Stijl(k.v)
	-- Onzichtbaar ankerpunt in het midden: hier hangen bordjes (zoals "Geen weg!") aan.
	local anker = Instance.new("Part")
	anker.Name = "Anker"
	anker.Anchored = true
	anker.Transparency = 1
	anker.CanCollide = false
	anker.CanTouch = false
	anker.CanQuery = false
	anker.Size = Vector3.new(1, 1, 1)
	anker.CFrame = k.base * CFrame.new(0, def.height / 2, 0)
	anker.Parent = parent
	if parent:IsA("Model") then
		parent.PrimaryPart = anker
	end
	return k
end

-- Ramen die 's nachts gaan branden. Niet allemaal: ongeveer 7 van de 10, zoals in een echte stad.
function Kit:licht(p: BasePart, altijd: boolean?)
	self.ramen += 1
	if altijd or (self.ramen * 7 + self.v * 3) % 10 < 7 then
		CollectionService:AddTag(p, "NachtLicht")
	end
	return p
end

-- Maak het gebouw kleiner dan het vakje, zodat er voor de deur ruimte is voor een stoep,
-- luifel of terras zonder dat het in het vakje van de buren steekt.
function Kit:krimp(voor: number, zij: number?, achter: number?)
	achter = achter or 0
	self.d -= voor + achter
	self.w -= 2 * (zij or 0)
	self.base = self.base * CFrame.new(0, 0, (voor - achter) / 2)
	self.voor = (self.voor or 0) + voor
end

-- Tuintje rond een vrijstaand huis. Roep dit aan VOOR k:krimp, dan is het hele vakje nog beschikbaar.
-- deurX = waar de deur komt (voor het tuinpad). o.achter = false: geen haag achter.
function Kit:tuin(deurX: number, o)
	o = o or {}
	local w, d = self.w, self.d
	local haag = KLEUR.groen:Lerp(BLACK, 0.2)
	local hek = o.hek or KLEUR.kozijn
	self:detail("Gazon", w, 0.3, d, 0, 0.15, 0, rgb(120, 205, 95), M.Grass)
	-- pad van de voordeur naar de straat
	self:detail("Tuinpad", 1.4, 0.34, o.padLengte or 2.2, deurX, 0.17, -d / 2 + (o.padLengte or 2.2) / 2, rgb(215, 200, 170), M.Pebble)
	-- haag langs de zijkanten (en achter)
	if o.zijHaag ~= false then
		for _, s in { -1, 1 } do
			self:detail("Haag", 0.6, 1, d - 1.4, s * (w / 2 - 0.3), 0.5, 0.4, haag, M.Grass)
		end
	end
	if o.achter ~= false then
		self:detail("Haag", w, 1, 0.6, 0, 0.5, d / 2 - 0.3, haag, M.Grass)
	end
	-- wit hekje aan de voorkant, met een opening voor het pad
	local links, rechts = -w / 2, deurX - 0.8
	if rechts - links > 0.3 then
		self:detail("Hekje", rechts - links, 0.8, 0.2, (links + rechts) / 2, 0.55, -d / 2 + 0.15, hek)
	end
	links, rechts = deurX + 0.8, w / 2
	if rechts - links > 0.3 then
		self:detail("Hekje", rechts - links, 0.8, 0.2, (links + rechts) / 2, 0.55, -d / 2 + 0.15, hek)
	end
	if o.futur then
		-- gloeiende paaltjes langs het pad in plaats van bloemen
		for _, s in { -1, 1 } do
			self:detail("Lichtpaal", 0.3, 0.8, 0.3, deurX + s * 1, 0.55, -d / 2 + 1, rgb(0, 230, 255), M.Neon)
		end
		return
	end
	-- bloemen en een brievenbus
	local bloemen = { rgb(255, 110, 150), rgb(255, 215, 70), rgb(170, 120, 255), rgb(255, 150, 60) }
	local bx = deurX > 0 and -w / 2 + 1.1 or w / 2 - 1.1
	for i = 0, 2 do
		self:bol("Bloem", 0.6, bx + (i - 1) * 0.6 * (deurX > 0 and 1 or -1), 0.55, -d / 2 + 0.9 + (i % 2) * 0.4, bloemen[(self.v + i) % #bloemen + 1])
	end
	self:detail("Brievenbuspaal", 0.2, 1.2, 0.2, deurX - 1.2, 0.6, -d / 2 + 0.35, KLEUR.donker)
	self:detail("Brievenbus", 0.5, 0.45, 0.7, deurX - 1.2, 1.35, -d / 2 + 0.35, KLEUR.rood)
end

function Kit:add(class: string, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, fijn: boolean?): BasePart
	local p = Instance.new(class) :: BasePart
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = self.base * cf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanTouch = false
	if fijn then
		-- kleine details: geen schaduw en niet botsen, dat is goedkoper
		p.CastShadow = false
		p.CanCollide = false
	end
	p.Parent = self.parent
	self.count += 1
	self.top = math.max(self.top, cf.Position.Y + size.Y / 2)
	return p
end

-- Blok: naam, breedte, hoogte, diepte, x, y (midden), z, kleur, materiaal
function Kit:blok(name, sx, sy, sz, x, y, z, color, material)
	return self:add("Part", name, Vector3.new(sx, sy, sz), CFrame.new(x, y, z), color, material)
end

-- Klein detail (zelfde als blok, maar zonder schaduw en botsen)
function Kit:detail(name, sx, sy, sz, x, y, z, color, material)
	return self:add("Part", name, Vector3.new(sx, sy, sz), CFrame.new(x, y, z), color, material, true)
end

function Kit:bol(name, size, x, y, z, color, material)
	local p = self:add("Part", name, Vector3.new(size, size, size), CFrame.new(x, y, z), color, material, true)
	p.Shape = Enum.PartType.Ball
	return p
end

-- Staande cilinder: hoogte, doorsnede, x, onderkant y, z
function Kit:cilinder(name, hoog, dia, x, y, z, color, material, fijn)
	local p = self:add("Part", name, Vector3.new(hoog, dia, dia), CFrame.new(x, y + hoog / 2, z) * CFrame.Angles(0, 0, math.pi / 2), color, material, fijn)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- Ronde schijf die naar voren kijkt (klok, roosvenster, wiel): dikte, doorsnede, midden x/y/z
function Kit:schijf(name, dik, dia, x, y, z, color, material)
	local p = self:add("Part", name, Vector3.new(dik, dia, dia), CFrame.new(x, y, z) * CFrame.Angles(0, math.pi / 2, 0), color, material, true)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- Stenen voetje rond het gebouw
function Kit:sokkel(hoog: number?, kleur: Color3?)
	hoog = hoog or 0.6
	self:blok("Sokkel", self.w + 0.3, hoog, self.d + 0.3, 0, hoog / 2, 0, kleur or self.trim)
end

function Kit:muur(hoog: number, kleur: Color3?, material: Enum.Material?)
	return self:blok("Muur", self.w, hoog, self.d, 0, hoog / 2, 0, kleur or self.wall, material or STIJL_MUUR[self.stijl])
end

-- Raam met kozijn dat door het gebouw steekt (voor + achter, of met o.zij links + rechts).
-- pos = plek langs de gevel, y = midden van het raam, rb/rh = breedte/hoogte van het glas.
-- o: kruis (roedes), bank (vensterbank), luiken (kleur), kozijn, glas, zij, diepte, mid
function Kit:raam(pos: number, y: number, rb: number, rh: number, o)
	o = o or {}
	local zij = o.zij
	local diep = o.diepte or (zij and self.w or self.d)
	local breedte = zij and self.d or self.w
	local mid = o.mid or 0
	local function stuk(name, b, hg, dd, p, yy, color, mat)
		if zij then
			return self:detail(name, dd, hg, b, mid, yy, p, color, mat)
		else
			return self:detail(name, b, hg, dd, p, yy, mid, color, mat)
		end
	end
	local kozijn = o.kozijn or STIJL_KOZIJN[self.stijl]
		or (self.stijl == "vrolijk" and VROLIJKE_KOZIJNEN[self.v % #VROLIJKE_KOZIJNEN + 1])
		or KLEUR.kozijn
	stuk("Kozijn", rb + 0.5, rh + 0.5, diep + 0.2, pos, y, kozijn)
	self:licht(stuk("Raam", rb, rh, diep + 0.3, pos, y, o.glas or KLEUR.glas, M.Glass))
	if o.kruis then
		stuk("Roede", 0.18, rh, diep + 0.36, pos, y, kozijn)
		stuk("Roede", rb, 0.18, diep + 0.36, pos, y + rh * 0.12, kozijn)
	end
	if o.bank then
		stuk("Vensterbank", rb + 0.9, 0.25, diep + 0.7, pos, y - rh / 2 - 0.3, kozijn)
	end
	-- luiken alleen als ze binnen de gevel passen
	if o.luiken and math.abs(pos) + rb / 2 + 0.3 + rb * 0.45 <= breedte / 2 then
		for _, s in { -1, 1 } do
			stuk("Luik", rb * 0.45, rh + 0.3, diep + 0.24, pos + s * (rb / 2 + 0.3 + rb * 0.225), y, o.luiken)
		end
	end
end

-- Een rij gelijke ramen op dezelfde hoogte, netjes verdeeld over breedte b rond het midden.
function Kit:ramenRij(n: number, b: number, y: number, rb: number, rh: number, o)
	for i = 1, n do
		local x = -b / 2 + (i - 0.5) * b / n
		self:raam(x + ((o and o.x) or 0), y, rb, rh, o)
	end
end

-- Hoge gebouwen: per verdieping een raamstrook rondom, met stijlen ertussen.
-- Dat zijn maar 2 Parts per verdieping, hoe breed het gebouw ook is.
function Kit:raamstroken(y0: number, y1: number, o)
	o = o or {}
	local w, d = self.w, self.d
	local maxN = o.max or 14
	local n = math.clamp(math.floor((y1 - y0) / (o.verd or 4.5)), 1, maxN)
	local verdH = (y1 - y0) / n
	local rh = verdH * (o.deel or 0.55)
	local glas = o.glas or KLEUR.glas
	for i = 0, n - 1 do
		local y = y0 + (i + 0.55) * verdH
		self:licht(self:detail("Raamstrook", w - 1.4, rh, d + 0.2, 0, y, 0, glas, M.Glass))
		self:licht(self:detail("Raamstrook", w + 0.2, rh, d - 1.4, 0, y, 0, glas, M.Glass))
	end
	local stijl = o.stijl or self.wall
	local nx = o.nx or math.max(2, math.floor(w / 5))
	local nz = o.nz or math.max(2, math.floor(d / 5))
	for i = 1, nx - 1 do
		self:detail("Stijl", 0.6, y1 - y0, d + 0.4, -w / 2 + i * w / nx, (y0 + y1) / 2, 0, stijl)
	end
	for i = 1, nz - 1 do
		self:detail("Stijl", w + 0.4, y1 - y0, 0.6, 0, (y0 + y1) / 2, -d / 2 + i * d / nz, stijl)
	end
	return n, verdH
end

-- Glazen torens: banden tussen de verdiepingen (1 Part per verdieping, rondom).
function Kit:banden(y0: number, y1: number, verd: number, kleur: Color3, maxN: number?)
	local n = math.clamp(math.floor((y1 - y0) / verd), 1, maxN or 16)
	local step = (y1 - y0) / n
	for i = 0, n do
		self:detail("Band", self.w + 0.3, 0.6, self.d + 0.3, 0, y0 + i * step, 0, kleur)
	end
	return n, step
end

-- Deur in de voorgevel. o: breed, hoog, kleur, glas, afdak (kleur), z
function Kit:deur(x: number, o)
	o = o or {}
	local db, dh = o.breed or 1.8, o.hoog or 3.4
	local z = o.z or -self.d / 2
	self:detail("Deurkozijn", db + 0.5, dh + 0.25, 0.3, x, dh / 2 + 0.12, z - 0.1, o.kozijn or KLEUR.kozijn)
	if o.glas then
		self:detail("Deur", db, dh, 0.4, x, dh / 2, z - 0.15, KLEUR.glasDonker, M.Glass)
		self:detail("Deurstijl", 0.2, dh, 0.45, x, dh / 2, z - 0.15, o.kozijn or KLEUR.kozijn)
	else
		self:detail("Deur", db, dh, 0.4, x, dh / 2, z - 0.15, o.kleur or KLEUR.deur)
		self:bol("Klink", 0.3, x + db * 0.3, dh * 0.48, z - 0.4, KLEUR.goud, M.Metal)
	end
	self:detail("Stoep", db + 1.6, 0.3, 1.2, x, 0.15, z - 0.6, KLEUR.stoep)
	if o.afdak then
		self:detail("Afdak", db + 1.4, 0.3, 1.5, x, dh + 0.6, z - 0.75, o.afdak)
	end
end

-- Grote garage- of laaddeur met horizontale lijnen
function Kit:poort(x: number, b: number, hg: number, kleur: Color3, z: number?)
	z = z or -self.d / 2
	self:detail("Poortkozijn", b + 0.6, hg + 0.3, 0.3, x, hg / 2 + 0.15, z - 0.1, self.trim)
	self:detail("Poort", b, hg, 0.4, x, hg / 2, z - 0.15, kleur)
	for i = 1, 2 do
		self:detail("Lijn", b, 0.15, 0.45, x, hg * i / 3, z - 0.15, kleur:Lerp(BLACK, 0.25))
	end
end

-- Grote etalage in de voorgevel (alleen voor)
function Kit:etalage(x: number, b: number, hg: number, y: number?, kozijn: Color3?)
	local z = -self.d / 2
	y = y or 0.6 + hg / 2
	self:detail("Etalagekozijn", b + 0.6, hg + 0.6, 0.3, x, y, z - 0.1, kozijn or KLEUR.kozijn)
	self:licht(self:detail("Etalage", b, hg, 0.4, x, y, z - 0.15, KLEUR.glas, M.Glass), true)
end

-- Zadeldak. y0 = waar het dak begint, stijg = hoe hoog het dak wordt.
-- De nok loopt van links naar rechts; o.nokDiep = true laat de nok naar achteren lopen,
-- dan staat de puntgevel aan de voorkant. o.x/o.z/o.breed/o.diep: dak op een deel van het gebouw.
function Kit:zadeldak(y0: number, stijg: number, o)
	o = o or {}
	local over = o.over or 0.6
	local breed, diep = o.breed or self.w, o.diep or self.d
	local len, span = breed, diep
	local R = CFrame.new(o.x or 0, 0, o.z or 0)
	if o.nokDiep then
		len, span = diep, breed
		R = R * CFrame.Angles(0, math.pi / 2, 0)
	end
	local half = span / 2
	local schuin = math.sqrt(half * half + stijg * stijg)
	local t = 0.5
	local gevel = o.gevel or self.wall
	-- driehoekige gevels in muurkleur (WedgePart: hoge kant aan de achterkant)
	self:add("WedgePart", "Gevel", Vector3.new(len, stijg, half), R * CFrame.new(0, y0 + stijg / 2, -half / 2), gevel, o.gevelMat)
	self:add("WedgePart", "Gevel", Vector3.new(len, stijg, half), R * CFrame.new(0, y0 + stijg / 2, half / 2) * CFrame.Angles(0, math.pi, 0), gevel, o.gevelMat)
	-- twee dakvlakken met overstek
	for _, s in { -1, 1 } do
		local n = Vector3.new(0, half, s * stijg) / schuin
		local u = Vector3.new(0, stijg, -s * half) / schuin
		local pos = Vector3.new(0, y0 + stijg / 2, s * half / 2) + n * (t / 2) - u * (over / 2)
		self:add("Part", "Dak", Vector3.new(len + over * 2, t, schuin + over), R * CFrame.fromMatrix(pos, Vector3.xAxis, n), o.kleur or self.roof, o.mat)
	end
	self:add("Part", "Nok", Vector3.new(len + over * 2 + 0.1, 0.45, 0.8), R * CFrame.new(0, y0 + stijg + t * 0.55, 0), o.nok or (o.kleur or self.roof):Lerp(BLACK, 0.25), nil, true)
end

-- Plat dak met een rand rondom
function Kit:platDak(y: number, o)
	o = o or {}
	local w, d = self.w, self.d
	local rk = o.rand or (self.stijl == "modern" and rgb(45, 45, 50))
		or (self.stijl == "vrolijk" and VROLIJKE_KOZIJNEN[(self.v + 1) % #VROLIJKE_KOZIJNEN + 1])
		or (self.stijl == "futur" and WHITE)
		or self.trim
	local t = o.randHoog or 1.1
	self:blok("Dak", w - 0.2, 0.3, d - 0.2, 0, y + 0.15, 0, o.kleur or KLEUR.dakGrijs)
	self:detail("Dakrand", w + 0.6, t, 0.6, 0, y + t / 2, -d / 2, rk)
	self:detail("Dakrand", w + 0.6, t, 0.6, 0, y + t / 2, d / 2, rk)
	self:detail("Dakrand", 0.6, t, d - 0.6, -w / 2, y + t / 2, 0, rk)
	self:detail("Dakrand", 0.6, t, d - 0.6, w / 2, y + t / 2, 0, rk)
end

-- Iets op een plat dak, wisselt per uitvoering: airco, watertank, zonnepanelen of daktuin
function Kit:dakDetails(y: number)
	local w, d, k = self.w, self.d, self.v % 4
	if k == 0 then
		self:detail("Airco", math.min(4, w * 0.3), 1.8, math.min(3, d * 0.3), -w * 0.2, y + 0.9, d * 0.15, KLEUR.grijs)
		self:detail("Rooster", math.min(3, w * 0.22), 0.2, math.min(2.2, d * 0.22), -w * 0.2, y + 1.9, d * 0.15, KLEUR.donker)
	elseif k == 1 then
		self:cilinder("Watertank", 3, math.min(3.5, w * 0.3), w * 0.2, y, d * 0.1, rgb(160, 120, 85), M.Wood)
	elseif k == 2 then
		for _, s in { -1, 1 } do
			self:add("Part", "Zonnepaneel", Vector3.new(w * 0.35, 0.2, math.min(4, d * 0.4)),
				CFrame.new(s * w * 0.2, y + 0.9, 0) * CFrame.Angles(math.rad(-25), 0, 0), rgb(40, 60, 120), M.Glass, true)
		end
	else
		self:detail("Daktuin", w * 0.5, 0.4, d * 0.4, 0, y + 0.5, d * 0.1, KLEUR.groen, M.Grass)
		self:bol("Struik", 2, w * 0.15, y + 1.3, d * 0.1, KLEUR.groen:Lerp(BLACK, 0.15), M.Grass)
	end
end

-- Gestreepte schuine luifel boven de voorgevel. x = midden, y = bovenkant aan de muur.
function Kit:luifel(x: number, breed: number, y: number, kleurA: Color3, kleurB: Color3, o)
	o = o or {}
	local n = o.strepen or 5
	local diep = o.diep or 2.4
	local a = math.rad(22)
	local z0 = -self.d / 2
	local sb = breed / n
	for i = 0, n - 1 do
		local cx = x - breed / 2 + sb * (i + 0.5)
		local cf = CFrame.new(cx, y - math.sin(a) * diep / 2, z0 - math.cos(a) * diep / 2) * CFrame.Angles(-a, 0, 0)
		self:add("Part", "Luifel", Vector3.new(sb, 0.2, diep), cf, i % 2 == 0 and kleurA or kleurB, M.Fabric, true)
	end
end

-- Bord met tekst die naar voren kijkt
function Kit:bord(tekst: string, breed: number, hoog: number, x: number, y: number, z: number, kleur: Color3, tekstKleur: Color3?, neon: boolean?)
	local p = self:detail("Bord", breed, hoog, 0.4, x, y, z, kleur, neon and M.Neon or nil)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = tekst
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = tekstKleur or WHITE
	label.Parent = gui
	gui.Parent = p
	return p
end

function Kit:boom(x: number, z: number, s: number?)
	s = s or 1
	self:detail("Stam", 0.8 * s, 3 * s, 0.8 * s, x, 1.5 * s, z, KLEUR.stam, M.Wood)
	self:bol("Kruin", 4 * s, x, 4 * s, z, KLEUR.groen, M.Grass)
end

-- Schoorsteen die van hoogte y0 tot y1 loopt
function Kit:schoorsteen(x: number, z: number, y0: number, y1: number)
	self:blok("Schoorsteen", 1.3, y1 - y0, 1.3, x, (y0 + y1) / 2, z, rgb(150, 85, 70), M.Brick)
	self:detail("Schoorsteenkap", 1.7, 0.3, 1.7, x, y1 + 0.15, z, KLEUR.donker)
end

-- Spitse torenpunt van vier wiggen
function Kit:spits(x: number, y: number, z: number, b: number, hoog: number, kleur: Color3)
	for i = 0, 3 do
		self:add("WedgePart", "Spits", Vector3.new(b, hoog, b / 2),
			CFrame.new(x, y + hoog / 2, z) * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0, -b / 4), kleur)
	end
end

-- Zuilen met trap en fronton (driehoek) voor een klassiek gebouw (bibliotheek, museum, bank).
-- Roep eerst k:krimp(3.4) aan, de zuilen staan in die ruimte.
function Kit:portiek(b: number, zuilH: number, n: number, steen: Color3)
	local z = -self.d / 2
	self:detail("Trap", b + 1, 0.4, 3.4, 0, 0.2, z - 1.7, KLEUR.stoep)
	self:detail("Trap", b + 0.4, 0.4, 2.6, 0, 0.6, z - 1.3, KLEUR.stoep)
	for i = 1, n do
		local x = -b / 2 + (i - 0.5) * b / n
		self:cilinder("Zuil", zuilH, 1.1, x, 0.8, z - 2.2, steen)
	end
	self:detail("Balk", b + 0.6, 1, 3.2, 0, 0.8 + zuilH + 0.5, z - 1.5, steen)
	self:zadeldak(0.8 + zuilH + 1, math.min(3.5, b * 0.18), { nokDiep = true, breed = b + 0.6, diep = 3.2, z = z - 1.5, over = 0.3, gevel = steen, kleur = steen:Lerp(BLACK, 0.15) })
end

-- Dakkapel op de voorkant van een zadeldak (nok van links naar rechts).
-- y0/stijg/half: zelfde als bij k:zadeldak (half = halve diepte van het dak).
function Kit:dakkapel(x: number, y0: number, stijg: number, half: number)
	local zf = -half * 0.55 -- voorkant van de dakkapel
	local yb = y0 + stijg * 0.3
	local hg = 1.8
	local diep = -zf
	self:blok("Dakkapel", 1.9, hg, diep, x, yb + hg / 2, zf + diep / 2, self.wall)
	self:licht(self:detail("Dakkapelraam", 1.2, 1.1, 0.3, x, yb + hg * 0.5, zf - 0.1, KLEUR.glas, M.Glass))
	self:detail("Dakkapelkozijn", 1.5, 1.4, 0.2, x, yb + hg * 0.5, zf - 0.02, STIJL_KOZIJN[self.stijl] or KLEUR.kozijn)
	self:zadeldak(yb + hg, 0.9, { nokDiep = true, breed = 1.9, diep = diep, x = x, z = zf + diep / 2, over = 0.25 })
end

-- Blok met ronde hoeken (voor futuristische gebouwen): 2 blokken en 4 cilinders.
function Kit:rondBlok(name: string, b: number, hg: number, dd: number, r: number, y0: number, kleur: Color3, mat: Enum.Material?)
	r = math.min(r, b / 2, dd / 2)
	self:blok(name, b - 2 * r, hg, dd, 0, y0 + hg / 2, 0, kleur, mat)
	self:blok(name, b, hg, dd - 2 * r, 0, y0 + hg / 2, 0, kleur, mat)
	for _, q in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
		self:cilinder(name, hg, 2 * r, q[1] * (b / 2 - r), y0, q[2] * (dd / 2 - r), kleur, mat)
	end
end

-- Futuristische laag voor gebouwen zonder eigen futuristisch ontwerp:
-- gloeiende neonrand onderaan, groen dakje en een zwevende ring boven het gebouw.
function Kit:futurLaag()
	local neon = ({ rgb(0, 230, 255), rgb(255, 60, 200), rgb(140, 255, 90), rgb(255, 170, 40) })[self.v % 4 + 1]
	self:detail("Neonrand", self.w + 0.5, 0.25, self.d + 0.5, 0, 0.75, 0, neon, M.Neon)
	local top = self.top
	local dia = math.clamp(math.min(self.w, self.d) * 0.8, 3, 12)
	local ring = self:cilinder("Zweefring", 0.3, dia, 0, top + 2.5, 0, neon, M.Neon, true)
	ring.Transparency = 0.35
	self:cilinder("Zweefkern", 0.5, dia * 0.35, 0, top + 2.4, 0, WHITE, M.Glass, true)
end

Gebouwen.Kit = Kit

-- Gebouwtypes -----------------------------------------------------------------------
local Types = {}
Gebouwen.Types = Types

local function kies(k, lijst)
	return lijst[k.v % #lijst + 1]
end

-- Wonen ---------------------------------------------------------------------------

-- Elk huistype heeft vijf bouwstijlen. Welke stijl een uitvoering krijgt, hangt af van
-- het bijvoeglijk naamwoord (zie Gebouwen.Stijl): klassiek, landelijk, modern, vrolijk of futuristisch.
local RIET = rgb(176, 146, 88)
local NEON = { rgb(0, 230, 255), rgb(255, 60, 200), rgb(140, 255, 90), rgb(255, 170, 40) }
local VROLIJK = { rgb(255, 120, 150), rgb(90, 200, 255), rgb(255, 210, 60), rgb(150, 230, 120), rgb(200, 140, 255) }

local function neonKleur(k)
	return NEON[k.v % #NEON + 1]
end

-- Huisje ---------------------------------------------------------------------------
local HUIS = {}

function HUIS.klassiek(k)
	local v = k.v
	local deurX = 0
	k:tuin(deurX, { padLengte = 2.2 })
	k:krimp(2.1, 0.9, 0.8)
	local w, d, h = k.w, k.d, k.h
	local hw = math.max(4.6, h * 0.62)
	local stijg = math.max(3, h - hw + 1.8)
	k:sokkel(0.6, KLEUR.steen:Lerp(BLACK, 0.2))
	k:muur(hw, nil, M.Brick)
	k:detail("Lijst", w + 0.3, 0.3, d + 0.3, 0, hw - 0.15, 0, KLEUR.kozijn)
	k:deur(deurX, { breed = 1.4, kleur = kies(k, { KLEUR.deur, rgb(40, 70, 50), rgb(120, 30, 40) }), afdak = KLEUR.kozijn })
	for _, s in { -1, 1 } do
		k:raam(s * w * 0.33, 2.3, 1.1, 1.7, { kruis = true, bank = true })
	end
	k:raam(0, 2.3, 1.4, 1.6, { zij = true, kruis = true, bank = true })
	if hw >= 7.6 then
		k:ramenRij(3, w * 0.75, hw * 0.5 + 2.6, 1, 1.5, { kruis = true })
	end
	k:zadeldak(hw, stijg, { mat = M.Slate })
	k:dakkapel(0, hw, stijg, d / 2)
	k:schoorsteen(w * 0.3, 0.6, hw, hw + stijg + 1)
	k:schoorsteen(-w * 0.3, 0.6, hw, hw + stijg + 1)
end

function HUIS.landelijk(k)
	local deurX = -1
	k:tuin(deurX, { padLengte = 2.2, hek = rgb(150, 110, 70) })
	k:krimp(2.1, 0.9, 0.8)
	local w, d, h = k.w, k.d, k.h
	local hw = 3.8
	local stijg = math.max(4, h - hw + 2)
	k:sokkel(0.5, rgb(120, 110, 100))
	k:muur(hw, k.wall:Lerp(WHITE, 0.55), k.v % 2 == 0 and M.WoodPlanks or M.Plaster)
	local groen = rgb(40, 95, 60)
	k:deur(deurX, { breed = 1.4, hoog = 3, kleur = groen })
	k:detail("Onderdeur", 1.4, 0.15, 0.45, deurX, 1.5, -d / 2 - 0.2, WHITE)
	k:raam(1.4, 2.1, 1.3, 1.3, { kruis = true, luiken = groen, kozijn = WHITE })
	k:detail("Bloembak", 1.8, 0.4, 0.5, 1.4, 1.2, -d / 2 - 0.35, rgb(150, 100, 60), M.Wood)
	k:detail("Bloemen", 1.6, 0.35, 0.4, 1.4, 1.55, -d / 2 - 0.35, kies(k, VROLIJK), M.Grass)
	k:raam(0, 2.1, 1.3, 1.3, { zij = true, kruis = true, luiken = groen })
	-- dik rieten dak dat bijna tot de grond komt
	k:zadeldak(hw, stijg, { over = 0.9, mat = M.Grass, kleur = RIET, nok = rgb(120, 95, 55) })
	k:raam(0, hw + stijg * 0.3, 0.9, 0.9, { zij = true })
	k:schoorsteen(-w * 0.28, 0.4, hw, hw + stijg + 0.8)
	k:bol("Struik", 1.4, w / 2 - 0.3, 0.8, -d / 2 - 1.1, KLEUR.groen, M.Grass)
end

function HUIS.modern(k)
	local deurX = -1.6
	k:tuin(deurX, { padLengte = 2.2, hek = KLEUR.donker })
	k:krimp(2.1, 0.7, 0.8)
	local w, d, h = k.w, k.d, k.h
	local h1 = 3.4
	local h2 = math.clamp(h - h1, 2.8, 3.6)
	local donker = rgb(45, 45, 50)
	local boven = k.v % 2 == 0 and rgb(245, 245, 245) or rgb(60, 62, 70)
	k:sokkel(0.3, donker)
	k:blok("Benedenbouw", w, h1, d, 0, h1 / 2, 0, k.wall:Lerp(WHITE, 0.4))
	k:detail("Houtgevel", 1.6, h1 - 0.3, 0.2, -w / 2 + 0.8, h1 / 2, -d / 2 - 0.1, rgb(165, 115, 70), M.WoodPlanks)
	k:deur(deurX, { breed = 1.1, hoog = 3, kleur = donker, kozijn = donker })
	k:etalage(w * 0.2, w * 0.42, 2.2, 1.6, donker)
	k:raam(0, 2, 2.2, 1.2, { zij = true, kozijn = donker })
	-- uitkragende bovenbouw
	local bw, bx = w * 0.82, w * 0.09
	k:blok("Bovenbouw", bw, h2, d + 0.9, bx, h1 + h2 / 2, -0.45, boven)
	k:licht(k:detail("Glasgevel", bw * 0.75, h2 * 0.65, 0.3, bx, h1 + h2 * 0.5, -d / 2 - 0.95, KLEUR.glasDonker, M.Glass), true)
	k:detail("Dakrand", bw + 0.2, 0.3, d + 1.1, bx, h1 + h2 + 0.15, -0.45, donker)
	k:detail("Dakrand", w + 0.2, 0.25, d + 0.2, 0, h1 + 0.12, 0, donker)
end

function HUIS.vrolijk(k)
	local deurX = 0.6
	k:tuin(deurX, { padLengte = 2.2, hek = kies(k, VROLIJK) })
	k:krimp(2.1, 0.9, 0.8)
	local w, d, h = k.w, k.d, k.h
	local hw = math.max(4.4, h * 0.6)
	local stijg = math.max(2.8, h - hw + 1.5)
	local a, b = VROLIJK[k.v % #VROLIJK + 1], VROLIJK[(k.v + 2) % #VROLIJK + 1]
	k:sokkel(0.5, b)
	k:muur(hw, k.wall)
	k:deur(deurX, { breed = 1.3, kleur = a, kozijn = b })
	k:raam(-w * 0.12, 2.3, 1.3, 1.5, { kruis = true, bank = true, kozijn = b })
	k:luifel(-w * 0.12, 2, 3.4, a, WHITE, { strepen = 4, diep = 1 })
	k:zadeldak(hw, stijg, { nokDiep = true, kleur = a })
	-- rond zolderraam in de puntgevel
	k:schijf("Rondraam", 0.3, 1.5, 0, hw + stijg * 0.38, -d / 2 - 0.1, b)
	k:licht(k:schijf("Rondraamglas", 0.35, 1.1, 0, hw + stijg * 0.38, -d / 2 - 0.12, KLEUR.glas, M.Glass), true)
	-- torentje op de hoek
	local tx, tz = -w / 2 + 0.7, -d / 2 + 0.7
	k:cilinder("Torentje", hw + 1.6, 1.9, tx, 0, tz, b)
	k:licht(k:cilinder("Torenraam", 0.9, 2, tx, hw - 0.5, tz, KLEUR.glas, M.Glass, true))
	k:spits(tx, hw + 1.6, tz, 2.3, 2.6, a)
	k:raam(0, 2.3, 1.2, 1.3, { zij = true, kozijn = b })
end

function HUIS.futur(k)
	local deurX = 0
	k:tuin(deurX, { padLengte = 1.8, hek = rgb(90, 200, 230), futur = true })
	k:krimp(1.6, 0.5, 0.5)
	local w, d, h = k.w, k.d, k.h
	local D = math.min(w, d)
	local hw = math.clamp(h * 0.45, 3.4, 5)
	local neon = neonKleur(k)
	-- rond huis met een glazen koepel en een zwevende schijf erboven
	k:cilinder("Voet", 0.4, D + 0.6, 0, 0, 0, KLEUR.donker)
	k:cilinder("Neonring", 0.2, D + 0.7, 0, 0.4, 0, neon, M.Neon, true)
	k:cilinder("Huis", hw, D, 0, 0.4, 0, k.wall:Lerp(WHITE, 0.7))
	k:licht(k:cilinder("Raamband", 1.3, D + 0.15, 0, hw * 0.45, 0, KLEUR.glasDonker, M.Glass, true), true)
	k:deur(deurX, { glas = true, breed = 1.4, hoog = 2.8, z = -D / 2 + 0.15, kozijn = neon })
	local koepel = k:bol("Koepel", D * 0.85, 0, hw + 0.4, 0, rgb(170, 220, 255), M.Glass)
	koepel.Transparency = 0.3
	local zy = hw + 0.4 + D * 0.42 + 1.4
	k:cilinder("Zweefschijf", 0.35, D * 0.6, 0, zy, 0, WHITE, nil, true)
	k:cilinder("Zweefgloed", 0.12, D * 0.5, 0, zy - 0.12, 0, neon, M.Neon, true)
	k:cilinder("Groendak", 0.15, D * 0.45, 0, zy + 0.35, 0, KLEUR.groen, M.Grass, true)
	k.futurKlaar = true
end

function Types.House(k)
	HUIS[k.stijl](k)
end

-- Bungalow ---------------------------------------------------------------------------
-- Altijd laag en breed met één verdieping, ook bij dure uitvoeringen.
local BUNGALOW = {}

local function bungalowBasis(k, o)
	local v = k.v
	local deurX = -1.9
	k:tuin(deurX, { padLengte = 1.9, zijHaag = false, hek = o.hek })
	k:krimp(1.9, 0.3, 0.5)
	local w, d = k.w, k.d
	local hw = 3.2
	k:sokkel(0.4, o.sokkel)
	k:muur(hw, o.muur, o.mat)
	k:deur(deurX, { breed = 1.3, hoog = 2.6, kleur = o.deur or kies(k, { KLEUR.deur, rgb(70, 120, 150), rgb(200, 170, 80) }), kozijn = o.kozijn })
	k:raam(1.2, 1.75, 3, 1.4, { kruis = o.kruis ~= false, bank = true, kozijn = o.kozijn })
	k:raam(-0.4, 1.9, 2.4, 1.1, { zij = true, kruis = o.kruis ~= false, kozijn = o.kozijn })
	return w, d, hw, deurX
end

function BUNGALOW.klassiek(k)
	local w, d, hw, deurX = bungalowBasis(k, { mat = M.Brick })
	k:zadeldak(hw, 1.4, { over = 0.8, mat = M.Slate })
	k:cilinder("Zuiltje", hw - 0.1, 0.35, deurX - 0.9, 0, -d / 2 - 1.1, KLEUR.kozijn)
	k:detail("Afdakje", 2.4, 0.25, 1.4, deurX, hw - 0.05, -d / 2 - 0.65, k.roof)
	k:schoorsteen(w * 0.3, d * 0.2, hw, hw + 2.6)
end

function BUNGALOW.landelijk(k)
	local w, d, hw, deurX = bungalowBasis(k, { mat = M.WoodPlanks, muur = k.wall:Lerp(rgb(160, 110, 70), 0.5), hek = rgb(150, 110, 70) })
	k:zadeldak(hw, 2.2, { over = 1, mat = M.Grass, kleur = RIET, nok = rgb(120, 95, 55) })
	-- veranda met houten palen
	k:detail("Veranda", w, 0.25, 1.4, 0, 0.3, -d / 2 - 0.75, rgb(150, 105, 65), M.WoodPlanks)
	for _, x in { -w / 2 + 0.3, w / 2 - 0.3 } do
		k:detail("Paal", 0.3, hw - 0.2, 0.3, x, (hw - 0.2) / 2 + 0.3, -d / 2 - 1.3, rgb(120, 80, 50), M.Wood)
	end
	k:schoorsteen(-w * 0.25, d * 0.2, hw, hw + 3)
end

function BUNGALOW.modern(k)
	local donker = rgb(45, 45, 50)
	local w, d, hw = bungalowBasis(k, { muur = k.wall:Lerp(WHITE, 0.5), kozijn = donker, deur = donker, kruis = false, hek = donker, sokkel = donker })
	k:detail("Daklijst", w + 1.5, 0.25, d + 1.5, 0, hw + 0.12, 0, donker)
	k:blok("Dak", w + 1.3, 0.45, d + 1.3, 0, hw + 0.47, 0, k.wall:Lerp(WHITE, 0.6))
	k:detail("Houtgevel", 1.4, hw - 0.3, 0.2, w / 2 - 0.8, hw / 2, -d / 2 - 0.1, rgb(165, 115, 70), M.WoodPlanks)
	k:dakDetails(hw + 0.7)
end

function BUNGALOW.vrolijk(k)
	local a, b = VROLIJK[k.v % #VROLIJK + 1], VROLIJK[(k.v + 3) % #VROLIJK + 1]
	local w, d, hw, deurX = bungalowBasis(k, { deur = a, kozijn = b, hek = b })
	k:zadeldak(hw, 1.5, { over = 0.8, kleur = a })
	k:luifel(deurX, 2.6, hw - 0.2, a, WHITE, { strepen = 4, diep = 1.4 })
	k:schijf("Rondraam", 0.3, 1.2, w / 2 - 0.9, hw - 0.9, -d / 2 - 0.1, b)
end

function BUNGALOW.futur(k)
	-- vliegende schotel op pootjes
	k:tuin(0, { padLengte = 1.9, zijHaag = false, hek = rgb(90, 200, 230), futur = true })
	k:krimp(1.6, 0.2, 0.3)
	local w, d = k.w, k.d
	local D = math.min(w, d) + 1
	local neon = neonKleur(k)
	for i = 0, 2 do
		local a = i * math.pi * 2 / 3 + math.pi / 2
		k:detail("Poot", 0.3, 1.6, 0.3, math.cos(a) * D * 0.3, 0.8, math.sin(a) * D * 0.3, KLEUR.grijs, M.Metal)
	end
	k:cilinder("Schotel", 0.6, D, 0, 1.4, 0, KLEUR.grijs, M.Metal)
	k:cilinder("Gloed", 0.15, D * 0.8, 0, 1.3, 0, neon, M.Neon, true)
	k:cilinder("Huis", 2.2, D * 0.82, 0, 2, 0, k.wall:Lerp(WHITE, 0.7))
	k:licht(k:cilinder("Raamband", 0.9, D * 0.84, 0, 2.6, 0, KLEUR.glasDonker, M.Glass, true), true)
	k:cilinder("Rand", 0.3, D + 0.4, 0, 4.2, 0, WHITE, nil, true)
	local koepel = k:bol("Koepel", D * 0.55, 0, 4.4, 0, rgb(170, 220, 255), M.Glass)
	koepel.Transparency = 0.3
	k:add("Part", "Trap", Vector3.new(1.4, 0.2, 2.2), CFrame.new(0, 1, -D / 2 - 0.4) * CFrame.Angles(math.rad(-25), 0, 0), KLEUR.grijs, M.DiamondPlate, true)
	k.futurKlaar = true
end

function Types.Bungalow(k)
	BUNGALOW[k.stijl](k)
end

-- Villa -------------------------------------------------------------------------------
local VILLA = {}

local function villaKlassiek(k, o)
	o = o or {}
	k:tuin(k.w * 0.12, { padLengte = 2.6 })
	k:boom(-k.w / 2 + 1.6, k.d / 2 - 1.6, 0.7)
	k:krimp(2.4, 0.9, 1.4)
	local w, d, h = k.w, k.d, k.h
	local hw = math.max(7.5, h * 0.7)
	local stijg = math.max(3, h - hw + 2)
	k:sokkel(0.7, KLEUR.steen:Lerp(BLACK, 0.2))
	k:muur(hw, o.muur, o.mat)
	local rb = w * 0.36
	k:blok("Erker", rb, hw, 1.2, w * 0.12, hw / 2, -d / 2 - 0.3, (o.muur or k.wall):Lerp(WHITE, 0.15))
	k:zadeldak(hw, stijg * 0.85, { nokDiep = true, breed = rb, diep = 2.4, x = w * 0.12, z = -d / 2 + 0.3, over = 0.4, kleur = o.dak })
	k:deur(w * 0.12, { z = -d / 2 - 0.9, hoog = 3.6, breed = 2.2, afdak = o.dak or k.roof, kleur = o.deur })
	k:raam(w * 0.12, hw * 0.72, 2.4, 2, { kruis = true, diepte = 1.2, mid = -d / 2 - 0.3, kozijn = o.kozijn })
	k:poort(-w * 0.28, 4.4, 3.6, o.poort or KLEUR.kozijn)
	k:ramenRij(2, w * 0.5, 2.4, 1.6, 1.8, { kruis = true, bank = true, x = w * 0.2, mid = 0, kozijn = o.kozijn })
	k:ramenRij(3, w * 0.8, hw * 0.72, 1.5, 1.7, { kruis = true, luiken = o.luiken, kozijn = o.kozijn })
	k:ramenRij(2, d * 0.6, 2.4, 1.8, 1.8, { zij = true, kruis = true, bank = true, kozijn = o.kozijn })
	k:ramenRij(2, d * 0.6, hw * 0.72, 1.6, 1.6, { zij = true, kruis = true, kozijn = o.kozijn })
	k:zadeldak(hw, stijg, { kleur = o.dak, mat = o.dakMat })
	return w, d, hw, stijg
end

function VILLA.klassiek(k)
	local w, d, hw, stijg = villaKlassiek(k, { mat = M.Brick, dakMat = M.Slate, luiken = k.roof })
	for _, s in { -1, 1 } do
		k:cilinder("Zuil", 3.6, 0.5, w * 0.12 + s * 1.5, 0, -d / 2 - 1.5, KLEUR.steen)
	end
	k:dakkapel(-w * 0.3, hw, stijg, d / 2)
	k:dakkapel(w * 0.35, hw, stijg, d / 2)
	k:schoorsteen(-w * 0.1, d * 0.15, hw, hw + stijg + 1.2)
end

function VILLA.vrolijk(k)
	local a, b = VROLIJK[k.v % #VROLIJK + 1], VROLIJK[(k.v + 2) % #VROLIJK + 1]
	local w, d, hw, stijg = villaKlassiek(k, { dak = a, kozijn = b, deur = b, poort = b, luiken = a })
	local tx, tz = w / 2 - 1.4, -d / 2 + 1.4
	k:cilinder("Toren", hw + 3, 3, tx, 0, tz, k.wall:Lerp(WHITE, 0.3))
	k:licht(k:cilinder("Torenramen", 1.2, 3.1, tx, hw + 0.8, tz, KLEUR.glas, M.Glass, true))
	k:spits(tx, hw + 3, tz, 3.6, 4, a)
	k:bol("Vlagbal", 0.6, tx, hw + 7.3, tz, b)
end

function VILLA.landelijk(k)
	-- boerderijvilla: lage muren, enorm rieten dak, staldeuren
	k:tuin(-k.w * 0.15, { padLengte = 2.6, hek = rgb(150, 110, 70) })
	k:boom(k.w / 2 - 1.6, k.d / 2 - 1.6, 0.8)
	k:krimp(2.4, 0.9, 1.4)
	local w, d, h = k.w, k.d, k.h
	local hw = 4.6
	local stijg = math.max(6, h - hw + 3)
	local groen = rgb(40, 95, 60)
	k:sokkel(0.6, rgb(120, 110, 100))
	k:muur(hw, k.wall:Lerp(WHITE, 0.5), M.Plaster)
	k:deur(-w * 0.15, { breed = 1.6, hoog = 3.4, kleur = groen })
	k:poort(w * 0.25, 4, 3.8, groen)
	k:detail("Kruislat", 3.6, 0.3, 0.1, w * 0.25, 1.9, -d / 2 - 0.45, WHITE)
	k:ramenRij(2, w * 0.4, 2.3, 1.4, 1.4, { kruis = true, luiken = groen, x = -w * 0.32, kozijn = WHITE })
	k:ramenRij(2, d * 0.6, 2.3, 1.4, 1.4, { zij = true, kruis = true, luiken = groen, kozijn = WHITE })
	k:zadeldak(hw, stijg, { over = 1, mat = M.Grass, kleur = RIET, nok = rgb(120, 95, 55), nokDiep = true })
	k:raam(0, hw + stijg * 0.35, 1.8, 1.6, { kruis = true, kozijn = WHITE })
	k:schoorsteen(w * 0.2, d * 0.25, hw, hw + stijg + 0.6)
end

function VILLA.modern(k)
	-- twee witte dozen kruislings op elkaar, veel glas, dakterras en een zwembadje
	k:tuin(-k.w * 0.25, { padLengte = 2.6, hek = KLEUR.donker })
	k:krimp(2.4, 0.9, 1.4)
	local w, d, h = k.w, k.d, k.h
	local donker = rgb(45, 45, 50)
	local wit = k.wall:Lerp(WHITE, 0.75)
	local h1, h2 = 3.6, math.clamp(h - 3.6, 3.2, 4.4)
	k:sokkel(0.3, donker)
	k:blok("Benedenbouw", w * 0.9, h1, d, -w * 0.05, h1 / 2, 0, wit)
	k:licht(k:detail("Glaspui", w * 0.45, h1 - 0.8, 0.3, w * 0.15, h1 / 2 + 0.1, -d / 2 - 0.1, KLEUR.glasDonker, M.Glass), true)
	k:deur(-w * 0.25, { breed = 1.2, hoog = 3, kleur = donker, kozijn = donker })
	k:detail("Houtgevel", w * 0.18, h1 - 0.4, 0.2, -w * 0.4, h1 / 2, -d / 2 - 0.1, rgb(165, 115, 70), M.WoodPlanks)
	-- bovenbouw steekt naar voren uit
	local bw = w * 0.55
	k:blok("Bovenbouw", bw, h2, d * 0.8, w * 0.2, h1 + h2 / 2, -d * 0.1 - 0.8, k.v % 2 == 0 and wit or rgb(60, 62, 70))
	k:licht(k:detail("Glasgevel", bw * 0.85, h2 * 0.6, 0.3, w * 0.2, h1 + h2 * 0.5, -d * 0.5 - 0.95, KLEUR.glasDonker, M.Glass), true)
	k:detail("Dakrand", bw + 0.2, 0.3, d * 0.8 + 0.2, w * 0.2, h1 + h2 + 0.15, -d * 0.1 - 0.8, donker)
	-- dakterras op de benedenbouw met glazen hekje
	k:detail("Terras", w * 0.33, 0.2, d * 0.9, -w * 0.3, h1 + 0.1, 0, rgb(165, 115, 70), M.WoodPlanks)
	k:detail("Glashek", w * 0.33, 1, 0.15, -w * 0.3, h1 + 0.7, -d / 2 + 0.1, KLEUR.glas, M.Glass)
	k:raam(0, 2, 3, 1.4, { zij = true, kozijn = donker })
	-- zwembadje in de voortuin
	k:detail("Zwembadrand", 4.6, 0.35, 1.9, w * 0.25, 0.3, -d / 2 - 1.25, WHITE)
	k:detail("Zwembad", 4.2, 0.4, 1.5, w * 0.25, 0.32, -d / 2 - 1.25, KLEUR.water, M.Glass)
end

function VILLA.futur(k)
	k:tuin(0, { padLengte = 2.6, hek = rgb(90, 200, 230), futur = true })
	k:krimp(2.4, 0.9, 1.4)
	local w, d, h = k.w, k.d, k.h
	local neon = neonKleur(k)
	local wit = k.wall:Lerp(WHITE, 0.8)
	local h1 = 3.6
	-- afgeronde benedenbouw
	k:rondBlok("Benedenbouw", w * 0.85, h1, d * 0.85, 2, 0, wit)
	k:licht(k:detail("Raamband", w * 0.85 - 4, 1.4, d * 0.85 + 0.2, 0, h1 * 0.55, 0, KLEUR.glasDonker, M.Glass), true)
	k:licht(k:detail("Raamband", w * 0.85 + 0.2, 1.4, d * 0.85 - 4, 0, h1 * 0.55, 0, KLEUR.glasDonker, M.Glass), true)
	k:deur(0, { glas = true, breed = 1.8, hoog = 3, z = -d * 0.425, kozijn = neon })
	k:detail("Neon", w * 0.85 + 0.3, 0.2, d * 0.85 + 0.3, 0, 0.5, 0, neon, M.Neon)
	-- zwevende bovenbouw op glazen buizen, met groen dak
	local zy = h1 + 1.2
	for _, s in { -1, 1 } do
		k:cilinder("Buis", 1.2, 0.8, s * w * 0.15, h1, 0, KLEUR.glas, M.Glass, true)
	end
	k:rondBlok("Zweefdeel", w * 0.6, 2.8, d * 0.55, 1.4, zy, wit)
	k:detail("Gloed", w * 0.55, 0.15, d * 0.5, 0, zy - 0.08, 0, neon, M.Neon)
	k:licht(k:detail("Panorama", w * 0.6 - 2.8, 1.5, d * 0.55 + 0.2, 0, zy + 1.4, 0, KLEUR.glasDonker, M.Glass), true)
	k:detail("Groendak", w * 0.55, 0.3, d * 0.5, 0, zy + 2.95, 0, KLEUR.groen, M.Grass)
	local koepel = k:bol("Koepel", 3, w * 0.12, zy + 3, 0, rgb(170, 220, 255), M.Glass)
	koepel.Transparency = 0.3
	k:detail("Zwembad", 4.2, 0.4, 1.5, -w * 0.25, 0.32, -d / 2 - 1.25, neon:Lerp(KLEUR.water, 0.6), M.Glass)
	k.futurKlaar = true
end

function Types.Villa(k)
	VILLA[k.stijl](k)
end

-- Rijtjeshuis --------------------------------------------------------------------------
function Types.Townhouse(k)
	k:krimp(1.2)
	local w, d, h, v, stijl = k.w, k.d, k.h, k.v, k.stijl
	local cols = { rgb(240, 160, 140), rgb(170, 205, 235), rgb(245, 225, 140), rgb(200, 230, 190), rgb(230, 190, 230) }
	if stijl == "vrolijk" or stijl == "futur" then
		cols = VROLIJK
	elseif stijl == "modern" then
		cols = { rgb(240, 240, 240), rgb(70, 72, 80), rgb(190, 140, 100) }
	elseif stijl == "klassiek" then
		cols = { rgb(170, 80, 60), rgb(130, 60, 45), rgb(150, 100, 70), rgb(110, 70, 55) }
	end
	local hw = math.max(6.5, h * 0.68)
	local stijg = math.max(3, h - hw + 2)
	local n = math.max(1, math.floor(w / 7 + 0.5))
	local ub = w / n
	local neon = neonKleur(k)
	k:sokkel(0.5)
	for j = 1, n do
		local i = j - (n + 1) / 2
		local x = i * ub
		local kleur = cols[(v + j) % #cols + 1]
		local uh = hw
		if stijl == "modern" then
			uh = hw + ((j % 2 == 0) and 1.4 or 0) -- verspringende hoogtes
		end
		local mat = stijl == "klassiek" and M.Brick or (stijl == "landelijk" and (v + j) % 2 == 0 and M.WoodPlanks or nil)
		k:blok("Huis", ub - 0.1, uh, d, x, uh / 2, 0, kleur, mat)
		if stijl == "modern" then
			local donker = rgb(45, 45, 50)
			k:deur(x - ub * 0.3, { kleur = donker, kozijn = donker, breed = 1.1, hoog = 3 })
			k:licht(k:detail("Glasgevel", ub * 0.5, uh - 4, 0.3, x + ub * 0.1, 3.8 + (uh - 4) / 2, -d / 2 - 0.1, KLEUR.glasDonker, M.Glass), true)
			k:etalage(x + ub * 0.15, ub * 0.4, 2.2, 1.5, donker)
			k:detail("Dakrand", ub, 0.3, d + 0.2, x, uh + 0.15, 0, donker)
		elseif stijl == "futur" then
			k:deur(x - ub * 0.2, { glas = true, kozijn = neon, breed = 1.4 })
			k:licht(k:detail("Glasgevel", ub * 0.7, uh - 4.4, 0.3, x, 4 + (uh - 4.4) / 2, -d / 2 - 0.1, KLEUR.glasDonker, M.Glass), true)
			-- boogdak: liggende halve cilinder
			local p = k:add("Part", "Boogdak", Vector3.new(d + 0.4, ub - 0.2, ub - 0.2), CFrame.new(x, uh, 0) * CFrame.Angles(0, math.pi / 2, 0), kleur:Lerp(WHITE, 0.5))
			p.Shape = Enum.PartType.Cylinder
			k:detail("Neon", ub - 0.2, 0.2, 0.2, x, uh, -d / 2 - 0.2, neon, M.Neon)
		else
			local luiken = stijl == "landelijk" and kleur:Lerp(BLACK, 0.4) or nil
			k:deur(x - ub * 0.22, { kleur = kleur:Lerp(BLACK, 0.45), hoog = 3.3 })
			k:raam(x + ub * 0.17, 2.3, 2.2, 1.6, { bank = true, kruis = stijl ~= "vrolijk" })
			k:ramenRij(2, ub * 0.6, hw * 0.5 + 2.4, 1.3, 1.6, { x = x, luiken = luiken, kruis = stijl == "klassiek" })
			local hs = stijg + ((n == 3 and i == 0) and 0.8 or 0)
			k:zadeldak(hw, hs, { nokDiep = true, breed = ub - 0.1, x = x, over = 0.3, gevel = kleur, kleur = stijl == "vrolijk" and kleur:Lerp(BLACK, 0.3) or k.roof })
			if stijl == "klassiek" then
				-- trapgevel: treden over de puntgevel heen
				for t = 0, 2 do
					k:detail("Trapgevel", (ub - 0.1) * (0.92 - 0.3 * t), hs / 3, 0.6, x, hw + hs / 3 * (t + 0.5), -d / 2 + 0.3, kleur)
					k:detail("Dekplaat", (ub - 0.1) * (0.92 - 0.3 * t) + 0.2, 0.2, 0.7, x, hw + hs / 3 * (t + 1), -d / 2 + 0.3, KLEUR.steen)
				end
			elseif stijl == "vrolijk" then
				k:schijf("Rondraam", 0.4, 1.2, x, hw + hs * 0.35, -d / 2 - 0.05, WHITE)
			else
				k:raam(x, hw + hs * 0.35, 0.9, 1, {})
			end
		end
	end
	if n == 1 then
		k:ramenRij(math.floor(d / 6), d * 0.7, 2.4, 1.4, 1.6, { zij = true, bank = true })
		k:ramenRij(math.floor(d / 6), d * 0.7, hw * 0.5 + 2.4, 1.3, 1.6, { zij = true })
	end
	if stijl == "futur" then
		k.futurKlaar = true
	end
end

-- Gebouw met verdiepingen, raamstroken en balkons (flat, woontoren, ziekenhuis...)
local function flatgebouw(k, o)
	local w, d, h = k.w, k.d, k.h
	k:sokkel(0.8)
	k:muur(h, nil, o.mat)
	local n, verdH = k:raamstroken(3.2, h - 1, { glas = o.glas, stijl = o.stijl, deel = o.deel })
	if o.balkons then
		local stap = n > 8 and 2 or 1
		for i = 1, n - 1, stap do
			local y = 3.2 + i * verdH
			local bk = o.balkonKleuren and o.balkonKleuren[i % #o.balkonKleuren + 1] or k.trim
			k:detail("Balkon", w * 0.7, 0.4, 1.6, 0, y, -d / 2 - 0.8, bk)
			if o.planten then
				k:detail("Planten", w * 0.66, 0.6, 0.5, 0, y + 0.5, -d / 2 - 1.3, KLEUR.groen, M.Grass)
			else
				k:detail("Balustrade", w * 0.7, 1.1, 0.2, 0, y + 0.75, -d / 2 - 1.5, KLEUR.glas, M.Glass)
			end
		end
	end
	k:etalage(0, w * 0.4, 2.6, 1.6, k.trim)
	k:deur(0, { glas = true, breed = 2.4, afdak = o.afdak or k.trim })
	k:platDak(h, { rand = o.rand or k.trim })
	k:detail("Liftopbouw", w * 0.25, 2.4, d * 0.25, w * 0.2, h + 1.2, d * 0.15, k.wall:Lerp(BLACK, 0.1))
	k:dakDetails(h + 0.3)
end

-- Ronde glazen toren met groene ringen en een zwevende ring erboven
local function futurToren(k)
	local w, d, h = k.w, k.d, k.h
	local D = math.min(w, d)
	local neon = neonKleur(k)
	k:cilinder("Voet", 0.8, D + 0.4, 0, 0, 0, KLEUR.donker)
	local kern = k:cilinder("Toren", h, D * 0.78, 0, 0.8, 0, KLEUR.glasDonker, M.Glass)
	kern:SetAttribute("NachtKleur", rgb(150, 125, 85))
	k:licht(kern, true)
	local n = math.clamp(math.floor(h / 5), 2, 12)
	for i = 1, n do
		local y = 0.8 + i * h / n - 0.3
		k:cilinder("Verdieping", 0.45, D * (i % 2 == 0 and 0.95 or 0.88), 0, y, 0, i % 3 == 0 and KLEUR.groen or WHITE, i % 3 == 0 and M.Grass or nil, true)
	end
	k:cilinder("Neonring", 0.25, D * 0.8, 0, h * 0.5, 0, neon, M.Neon, true)
	k:deur(0, { glas = true, breed = 2.4, z = -D * 0.39, kozijn = neon })
	local halo = k:cilinder("Zweefring", 0.3, D * 1.1, 0, h + 4, 0, neon, M.Neon, true)
	halo.Transparency = 0.35
	k:detail("Spits", 0.5, 10, 0.5, 0, h + 5.8, 0, WHITE, M.Metal)
	k.futurKlaar = true
end

local FLAT = {
	klassiek = { balkons = true, mat = M.Brick },
	landelijk = { balkons = true, mat = M.Brick, planten = true },
	modern = { balkons = false, glas = KLEUR.glasDonker, stijl = rgb(240, 240, 240), rand = rgb(45, 45, 50) },
	vrolijk = { balkons = true, balkonKleuren = VROLIJK },
}

function Types.Apartment(k)
	k:krimp(1.6)
	if k.stijl == "futur" then
		futurToren(k)
	else
		flatgebouw(k, FLAT[k.stijl])
	end
end

function Types.Tower(k)
	k:krimp(1.6)
	if k.stijl == "futur" then
		futurToren(k)
		return
	end
	local o = table.clone(FLAT[k.stijl])
	o.glas = o.glas or KLEUR.glasDonker
	o.stijl = o.stijl or k.trim
	flatgebouw(k, o)
	k:detail("Antenne", 0.5, 12, 0.5, -k.w * 0.25, k.h + 6, -k.d * 0.2, KLEUR.grijs)
	k:bol("Lampje", 0.8, -k.w * 0.25, k.h + 12.2, -k.d * 0.2, KLEUR.rood, M.Neon)
end

-- Winkels en eten --------------------------------------------------------------------

-- Winkelpand: etalage, deur, luifel, bord. Erboven ramen als het hoog genoeg is.
local function winkelpand(k, o)
	local w, d, h = k.w, k.d, k.h
	-- de bouwstijl van de uitvoering verandert dak, luifel en deur
	o = table.clone(o)
	if k.stijl == "landelijk" and o.dak == nil then
		o.dak, o.nokDiep, o.stijg = "zadel", true, 3
	elseif k.stijl == "modern" then
		o.luifel, o.glasDeur, o.dak = false, true, nil
		o.kozijn = rgb(45, 45, 50)
	elseif k.stijl == "vrolijk" then
		o.luifelA = VROLIJKE_KOZIJNEN[k.v % #VROLIJKE_KOZIJNEN + 1]
		o.luifelB = WHITE
	elseif k.stijl == "klassiek" and o.dak == nil then
		o.kruis, o.luiken = true, o.luiken or k.roof
	end
	k:sokkel(0.5)
	k:muur(h, nil, o.mat)
	local onder = math.min(h - 1.5, 4.6) -- hoogte van de winkelverdieping
	local db = o.deurBreed or 1.8
	local deurX = o.deurX or (w / 2 - db / 2 - 0.9)
	local eb = w - db - 3.2
	if eb > 1.5 then
		k:etalage(deurX - db / 2 - 0.6 - eb / 2, eb, onder - 1.6, nil, o.kozijn)
	end
	k:deur(deurX, { glas = o.glasDeur, breed = db, hoog = math.min(3.4, onder - 0.6), kleur = o.deurKleur })
	if o.luifel ~= false then
		k:luifel(0, w + 0.4, onder + 0.1, o.luifelA or KLEUR.rood, o.luifelB or WHITE, { strepen = math.max(3, math.floor(w / 2.5)) })
	end
	if o.bord then
		k:bord(o.bord, math.min(w - 1, #o.bord * 1.2 + 1), 1.6, 0, onder + 1.3, -d / 2 - 0.25, o.bordKleur or k.trim, o.tekstKleur, o.neon)
	end
	if h - onder >= 3.5 then
		local n = math.max(1, math.floor(w / 3.4))
		k:ramenRij(n, w * 0.8, onder + 2.4 + (h - onder - 2.4) / 2 - 0.4, 1.4, 1.7, { kruis = o.kruis, bank = true, luiken = o.luiken })
	end
	if o.zijRaam ~= false then
		k:raam(0, math.min(2.6, onder * 0.55), math.min(2.4, d * 0.4), 1.6, { zij = true })
	end
	if o.dak == "zadel" then
		k:zadeldak(h, o.stijg or 3, { nokDiep = o.nokDiep })
	else
		k:platDak(h, { rand = o.rand })
	end
end

function Types.Kiosk(k)
	k:krimp(2, 0.6)
	local w, d, h = k.w, k.d, k.h
	k:sokkel(0.4)
	k:muur(h, nil, M.WoodPlanks)
	k:detail("Loket", w * 0.7, 1.8, 0.4, 0, 2.8, -d / 2 - 0.15, KLEUR.glasWarm, M.Glass)
	k:detail("Toonbank", w * 0.8, 0.3, 1, 0, 1.8, -d / 2 - 0.5, KLEUR.kozijn)
	k:luifel(0, w + 0.6, h - 0.8, rgb(255, 170, 40), WHITE, { strepen = 3, diep = 1.8 })
	k:detail("Dak", w + 1.4, 0.5, d + 1.4, 0, h + 0.25, 0, k.roof)
	k:bord("KIOSK", w * 0.8, 1, 0, h + 1, -d / 2 + 0.6, k.roof, WHITE)
	for i = -1, 1 do
		k:detail("Krant", 0.9, 1.1, 0.15, w / 2 - 0.2, 1.6, i * 1.1, kies(k, { KLEUR.rood, rgb(60, 120, 200), rgb(240, 200, 60) }))
	end
end

function Types.Bakery(k)
	k:krimp(2.2, 0.2)
	winkelpand(k, { bord = "BAKKER", bordKleur = rgb(250, 240, 220), tekstKleur = rgb(140, 80, 40),
		luifelA = rgb(200, 120, 60), luifelB = rgb(250, 235, 200), dak = "zadel", nokDiep = true, stijg = 3, kruis = true,
		mat = k.v % 2 == 0 and M.Brick or nil, deurKleur = rgb(150, 90, 50) })
	k:schoorsteen(-k.w * 0.25, k.d * 0.2, k.h, k.h + 4)
	k:bol("Brood", 1.4, k.w / 2 - 1.2, k.h + 0.4, -k.d / 2 + 0.2, rgb(215, 160, 90), M.SmoothPlastic)
end

function Types.Shop(k)
	k:krimp(2.2, 0.2)
	winkelpand(k, { bord = "DONUTS", bordKleur = rgb(255, 150, 190), luifelA = rgb(255, 120, 170), luifelB = WHITE, glasDeur = true })
	local w, d, h = k.w, k.d, k.h
	-- grote donut op het dak
	k:detail("Steun", 0.6, 1.6, 0.6, 0, h + 1.3, 0, KLEUR.grijs)
	k:schijf("Donut", 1.4, 5.6, 0, h + 4.6, 0, rgb(215, 165, 100))
	k:schijf("Glazuur", 1.5, 4.8, 0, h + 4.6, -0.05, rgb(255, 140, 190))
	k:schijf("Gat", 1.6, 1.8, 0, h + 4.6, -0.05, rgb(215, 165, 100))
	k:detail("Hagelslag", 0.6, 0.15, 0.1, 1.2, h + 5.8, -0.85, rgb(90, 200, 230))
	k:detail("Hagelslag", 0.6, 0.15, 0.1, -1.4, h + 4, -0.85, rgb(250, 230, 90))
end

function Types.Supermarket(k)
	k:krimp(2.4, 0.4)
	local w, d, h = k.w, k.d, k.h
	k:sokkel(0.5)
	k:muur(h)
	k:etalage(-w * 0.18, w * 0.55, 4, 2.7)
	k:deur(w * 0.3, { glas = true, breed = 4, hoog = 3.8 })
	k:detail("Kleurband", w + 0.2, 1.2, d + 0.2, 0, h - 1.6, 0, kies(k, { rgb(230, 60, 60), rgb(60, 150, 90), rgb(240, 140, 40), rgb(60, 110, 200) }))
	k:bord("SUPERMARKT", math.min(w * 0.6, 14), 2, 0, h + 1.4, -d / 2 + 0.4, WHITE, rgb(220, 50, 50))
	k:raam(0, 2.6, d * 0.5, 2, { zij = true })
	k:platDak(h, { rand = k.trim })
	k:detail("Airco", 3, 1.6, 2.5, w * 0.25, h + 1.1, d * 0.2, KLEUR.grijs)
	k:detail("Airco", 3, 1.6, 2.5, -w * 0.3, h + 1.1, d * 0.2, KLEUR.grijs)
	-- winkelwagentjes
	for i = 0, 2 do
		k:detail("Winkelwagen", 1.1, 1.1, 1.6, -w / 2 + 1.2 + i * 0.5, 0.75, -d / 2 - 1.4, rgb(200, 200, 210), M.DiamondPlate)
	end
end

function Types.Market(k)
	local w, d, h = k.w, k.d, k.h
	k:detail("Plein", w, 0.3, d, 0, 0.15, 0, rgb(200, 190, 170), M.Cobblestone)
	local doeken = { rgb(230, 70, 70), rgb(70, 170, 90), rgb(240, 180, 50), rgb(70, 130, 210) }
	local fruit = { rgb(240, 80, 60), rgb(250, 200, 50), rgb(120, 200, 70), rgb(240, 140, 40) }
	local kb = math.min(5.6, w * 0.27) -- breedte van een kraam
	for i = -1, 1 do
		for _, rij in { -1, 1 } do
			local x, z = i * w * 0.31, rij * d * 0.24
			local c = doeken[(k.v + i + rij + 4) % #doeken + 1]
			k:detail("Kraam", kb, 2.4, 2.6, x, 1.5, z, rgb(150, 105, 70), M.Wood)
			k:detail("Waar", kb - 0.6, 0.5, 2, x, 2.95, z, fruit[(i + rij + 4) % #fruit + 1])
			for _, s in { -1, 1 } do
				k:detail("Paal", 0.3, h + 1.6, 0.3, x + s * kb / 2, (h + 1.6) / 2 + 0.3, z, KLEUR.grijs)
			end
			k:detail("Doek", kb + 0.8, 0.3, 3.6, x, h + 2, z, c, M.Fabric)
			k:detail("Doekrand", kb + 0.8, 0.6, 0.15, x, h + 1.7, z - 1.8, WHITE, M.Fabric)
		end
	end
end

function Types.Mall(k)
	k:krimp(2.4, 0.4)
	local w, d, h = k.w, k.d, k.h
	k:sokkel(0.6)
	k:muur(h)
	-- glazen entree in het midden
	k:blok("Entree", w * 0.3, h + 2, 2.5, 0, (h + 2) / 2, -d / 2 - 0.6, KLEUR.glas, M.Glass)
	k:detail("Entreekader", w * 0.3 + 0.6, 0.8, 3, 0, h + 2.2, -d / 2 - 0.6, k.trim)
	k:deur(0, { glas = true, breed = 4.4, hoog = 4, z = -d / 2 - 1.85 })
	for _, s in { -1, 1 } do
		k:etalage(s * w * 0.32, w * 0.24, 3.4, 2.4)
		k:luifel(s * w * 0.32, w * 0.26, 4.8, kies(k, { rgb(255, 120, 60), rgb(60, 160, 220) }), WHITE, { strepen = 5, diep = 1.6 })
	end
	k:raamstroken(6, h - 1, { glas = KLEUR.glasDonker, stijl = k.wall, verd = 4.5, max = 3 })
	k:bord("WINKELCENTRUM", math.min(w * 0.55, 18), 2.2, 0, h + 4, -d / 2 - 0.6, rgb(255, 120, 60), WHITE, true)
	k:platDak(h, { rand = k.trim })
	k:detail("Lichtkoepel", w * 0.4, 1.2, d * 0.35, 0, h + 0.9, d * 0.1, KLEUR.glas, M.Glass)
	k:dakDetails(h + 0.3)
end

function Types.Cafe(k)
	k:krimp(3.4, 0.2)
	local w, d = k.w, k.d
	winkelpand(k, { bord = "CAFÉ", bordKleur = rgb(60, 45, 35), tekstKleur = rgb(255, 230, 170),
		luifelA = rgb(40, 110, 70), luifelB = rgb(240, 235, 215), dak = k.v % 2 == 0 and "zadel" or nil, nokDiep = true, kruis = true })
	-- terras met parasol
	k:detail("Tafel", 1.4, 0.2, 1.4, -w * 0.22, 1.7, -d / 2 - 2.2, WHITE)
	k:detail("Tafelpoot", 0.2, 1.6, 0.2, -w * 0.22, 0.8, -d / 2 - 2.2, KLEUR.donker)
	k:detail("Parasolstok", 0.2, 3.6, 0.2, -w * 0.22, 2, -d / 2 - 2.2, KLEUR.grijs)
	k:add("Part", "Parasol", Vector3.new(0.4, 3.6, 3.6), CFrame.new(-w * 0.22, 3.9, -d / 2 - 2.2) * CFrame.Angles(0, 0, math.pi / 2), kies(k, { KLEUR.rood, rgb(40, 110, 70), rgb(240, 180, 50) }), M.Fabric, true).Shape = Enum.PartType.Cylinder
	for _, s in { -1, 1 } do
		k:detail("Stoel", 0.7, 1, 0.7, -w * 0.22 + s * 1.1, 0.5, -d / 2 - 2.2, rgb(150, 100, 60), M.Wood)
	end
end

function Types.Bar(k)
	k:krimp(1.6, 0.2)
	local w, d, h = k.w, k.d, k.h
	k:sokkel(0.5)
	k:muur(h, nil, M.Brick)
	k:detail("Pui", w * 0.92, 4.2, 0.3, 0, 2.4, -d / 2 - 0.1, rgb(70, 45, 30), M.Wood)
	for _, s in { -1, 1 } do
		k:licht(k:detail("Raam", w * 0.28, 2.2, 0.4, s * w * 0.25, 2.6, -d / 2 - 0.15, KLEUR.glasWarm, M.Glass), true)
	end
	k:deur(0, { kleur = rgb(50, 30, 20), breed = 2, hoog = 3.6 })
	k:bord("KROEG", w * 0.5, 1.5, 0, 5.4, -d / 2 - 0.3, rgb(255, 225, 90), rgb(120, 40, 20), true)
	for _, s in { -1, 1 } do
		k:detail("Lampje", 0.5, 0.7, 0.5, s * w * 0.42, 5, -d / 2 - 0.45, rgb(255, 220, 140), M.Neon)
	end
	if h >= 7 then
		k:ramenRij(3, w * 0.7, h - 1.8, 1.3, 1.6, { kruis = true, bank = true })
	end
	k:raam(0, 2.6, 2, 1.6, { zij = true, glas = KLEUR.glasWarm })
	k:platDak(h, { rand = rgb(70, 45, 30) })
	k:dakDetails(h + 0.3)
end

function Types.Restaurant(k)
	k:krimp(3.6, 0.35)
	local w, d = k.w, k.d
	winkelpand(k, { bord = "RESTAURANT", bordKleur = rgb(250, 245, 230), tekstKleur = rgb(150, 40, 40),
		luifelA = rgb(150, 40, 40), luifelB = rgb(250, 240, 220), kruis = true, luiken = k.roof,
		dak = k.v % 3 == 1 and "zadel" or nil, stijg = 3 })
	for _, x in { -w * 0.3, w * 0.05 } do
		k:detail("Tafel", 1.6, 0.2, 1.6, x, 1.7, -d / 2 - 2.2, WHITE)
		k:detail("Tafelpoot", 0.2, 1.6, 0.2, x, 0.8, -d / 2 - 2.2, KLEUR.donker)
		k:detail("Kaars", 0.25, 0.4, 0.25, x, 2, -d / 2 - 2.2, rgb(255, 200, 120), M.Neon)
	end
	k:detail("Plantenbak", w * 0.8, 0.8, 0.6, 0, 0.4, -d / 2 - 3.3, rgb(150, 100, 60), M.Wood)
	k:detail("Planten", w * 0.78, 0.6, 0.5, 0, 1.1, -d / 2 - 3.3, KLEUR.groen, M.Grass)
end

function Types.FastFood(k)
	k:krimp(2.4, 0.4)
	local w, d, h = k.w, k.d, k.h
	k:sokkel(0.5)
	k:muur(h)
	k:etalage(-w * 0.15, w * 0.55, 3.4, 2.5)
	k:deur(w * 0.3, { glas = true, breed = 2.4 })
	k:detail("Dakband", w + 0.4, 1.6, d + 0.4, 0, h - 0.8, 0, rgb(210, 50, 50))
	k:raam(0, 2.4, d * 0.5, 2, { zij = true })
	k:platDak(h, { rand = rgb(210, 50, 50) })
	-- hoog bord met frietje
	k:detail("Paal", 0.8, h + 6, 0.8, w / 2 - 1, (h + 6) / 2, d / 2 - 1, KLEUR.grijs)
	k:bord("SNACK", 5.5, 2.6, w / 2 - 2.9, h + 7, d / 2 - 1.5, rgb(255, 210, 0), rgb(200, 40, 40), true)
	k:detail("Frietbak", 1.6, 1.8, 0.8, -w * 0.2, h + 1.6, 0, rgb(220, 50, 50))
	for i = -2, 2 do
		k:detail("Friet", 0.3, 2.2, 0.3, -w * 0.2 + i * 0.3, h + 2.6 + (i % 2) * 0.3, 0, rgb(255, 215, 80))
	end
end

-- Publiek ---------------------------------------------------------------------------

function Types.Church(k)
	k:krimp(1.4, 0.3)
	local w, d, h, v = k.w, k.d, k.h, k.v
	local hw = h * 0.6
	local stijg = h - hw + 2
	k:sokkel(0.6, KLEUR.steen:Lerp(BLACK, 0.25))
	k:muur(hw, nil, v % 2 == 0 and M.Brick or nil)
	k:ramenRij(3, d * 0.7, hw * 0.55, 1, hw * 0.55, { zij = true, glas = rgb(120, 90, 200), kozijn = KLEUR.steen })
	k:zadeldak(hw, stijg, { nokDiep = true })
	-- toren aan de voorkant
	local tb = math.min(4.4, w * 0.32)
	local th = h + 7
	k:blok("Toren", tb, th, tb, 0, th / 2, -d / 2 + tb / 2 - 0.6, k.wall)
	k:deur(0, { z = -d / 2 - 0.6, breed = 2, hoog = 3.8, kleur = rgb(110, 60, 35) })
	k:schijf("Roosvenster", 0.4, 1.8, 0, hw + 1.2, -d / 2 - 0.8, rgb(150, 100, 220), M.Glass)
	k:schijf("Klok", 0.3, 2, 0, th - 2, -d / 2 - 0.75, WHITE)
	k:detail("Wijzer", 0.15, 0.8, 0.1, 0, th - 1.7, -d / 2 - 0.95, KLEUR.donker)
	k:spits(0, th, -d / 2 + tb / 2 - 0.6, tb + 0.4, 6, k.roof)
	k:detail("Kruis", 0.3, 2.4, 0.3, 0, th + 7, -d / 2 + tb / 2 - 0.6, KLEUR.goud, M.Metal)
	k:detail("Kruis", 1.4, 0.3, 0.3, 0, th + 7.3, -d / 2 + tb / 2 - 0.6, KLEUR.goud, M.Metal)
end

function Types.School(k)
	k:krimp(2, 0.4)
	local w, d, h = k.w, k.d, k.h
	k:sokkel(0.6)
	k:muur(h, nil, M.Brick)
	k:raamstroken(1.6, h - 1, { verd = 4.6, max = 3, stijl = k.wall, nx = 6 })
	k:detail("Entree", 5, 4.4, 1.4, 0, 2.2, -d / 2 - 0.4, KLEUR.steen)
	k:deur(0, { glas = true, breed = 2.6, hoog = 3.4, z = -d / 2 - 1.1, afdak = rgb(235, 70, 70) })
	k:bord("SCHOOL", 6, 1.4, 0, h - 0.4, -d / 2 - 0.25, WHITE, rgb(40, 80, 160))
	k:schijf("Klok", 0.3, 2.4, w * 0.3, h - 1.4, -d / 2 - 0.2, WHITE)
	k:detail("Wijzer", 0.15, 0.9, 0.1, w * 0.3, h - 1.1, -d / 2 - 0.4, KLEUR.donker)
	k:zadeldak(h, 3.5, { over = 0.6 })
	k:detail("Vlaggenstok", 0.3, 9, 0.3, -w / 2 + 0.6, 4.5, -d / 2 - 1.4, KLEUR.grijs)
	k:detail("Vlag", 2.6, 1.6, 0.1, -w / 2 + 2, 8, -d / 2 - 1.4, rgb(235, 70, 70))
	k:detail("Vlagwit", 2.6, 0.55, 0.12, -w / 2 + 2, 8, -d / 2 - 1.4, WHITE)
end

local function klassiek(k, tekst, o)
	o = o or {}
	k:krimp(3.4, 0.3)
	local w, d, h = k.w, k.d, k.h
	local steen = o.steen or KLEUR.steen
	k:sokkel(0.8, steen:Lerp(BLACK, 0.2))
	k:muur(h)
	local zuilH = math.min(h * 0.72, h - 3)
	k:portiek(w * 0.62, zuilH, o.zuilen or 4, steen)
	k:deur(0, { breed = 2.4, hoog = math.min(4.6, zuilH - 1), kleur = rgb(100, 60, 35) })
	k:ramenRij(2, w * 0.85, zuilH * 0.55, 1.6, zuilH * 0.4, { kruis = true, kozijn = steen, x = 0 })
	k:ramenRij(2, d * 0.6, zuilH * 0.55, 1.6, zuilH * 0.4, { zij = true, kruis = true, kozijn = steen })
	k:detail("Kroonlijst", w + 0.8, 0.8, d + 0.8, 0, h - 0.4, 0, steen)
	k:bord(tekst, math.min(w * 0.6, #tekst * 1.1 + 1), 1.2, 0, 0.8 + zuilH + 0.5, -k.d / 2 - 3.15, steen, rgb(80, 60, 40))
	k:platDak(h, { rand = steen })
end

function Types.Library(k)
	klassiek(k, "BIBLIOTHEEK")
	k:dakDetails(k.h + 0.3)
end

function Types.Museum(k)
	klassiek(k, "MUSEUM", { zuilen = 6 })
	-- koepel
	k:cilinder("Trommel", 1.6, math.min(k.w, k.d) * 0.45, 0, k.h, 0, KLEUR.steen)
	k:bol("Koepel", math.min(k.w, k.d) * 0.42, 0, k.h + 1.6, 0, rgb(120, 170, 150))
end

function Types.Bank(k)
	klassiek(k, "BANK", { steen = rgb(235, 225, 195) })
	k:bord("€", 2.4, 2.4, 0, k.h + 1.8, 0, KLEUR.goud, WHITE, true)
end

function Types.CityHall(k)
	klassiek(k, "STADHUIS", { zuilen = 5 })
	local h = k.h
	k:blok("Klokkentoren", 5, 9, 5, 0, h + 4.5, 0, k.wall)
	k:detail("Torenrand", 5.8, 0.6, 5.8, 0, h + 9.3, 0, KLEUR.steen)
	k:schijf("Klok", 0.3, 3.2, 0, h + 5.6, -2.6, WHITE)
	k:detail("Wijzer", 0.2, 1.2, 0.1, 0, h + 6.1, -2.8, KLEUR.donker)
	k:detail("Wijzer", 0.9, 0.2, 0.1, 0.4, h + 5.6, -2.8, KLEUR.donker)
	k:spits(0, h + 9.6, 0, 5.4, 5, k.roof)
	k:detail("Vlaggenstok", 0.25, 3, 0.25, 0, h + 16, 0, KLEUR.grijs)
	k:detail("Vlag", 1.8, 1.1, 0.1, 0.95, h + 17, 0, kies(k, { KLEUR.rood, rgb(240, 140, 40), rgb(60, 110, 200) }))
end

function Types.Firestation(k)
	k:krimp(1.6, 0.3)
	local w, d, h = k.w, k.d, k.h
	k:sokkel(0.5)
	k:muur(h, rgb(200, 60, 50), M.Brick)
	for _, x in { -w * 0.22, w * 0.18 } do
		k:poort(x, 5, 5.4, rgb(245, 245, 245))
	end
	k:bord("BRANDWEER", w * 0.7, 1.5, -w * 0.02, 6.8, -d / 2 - 0.3, WHITE, rgb(200, 40, 40))
	k:ramenRij(3, w * 0.75, h - 1.8, 1.4, 1.5, { kruis = true, bank = true })
	k:raam(0, 3, d * 0.4, 1.6, { zij = true })
	k:platDak(h, { rand = KLEUR.steen })
	-- slangentoren
	local tx, tz = w / 2 - 2, d / 2 - 2
	k:blok("Slangentoren", 3.6, h + 8, 3.6, tx, (h + 8) / 2, tz, rgb(190, 55, 45), M.Brick)
	k:raam(0, h + 5, 1, 2, { zij = true, diepte = 3.6, mid = tx })
	k:zadeldak(h + 8, 2.2, { x = tx, z = tz, breed = 3.6, diep = 3.6, over = 0.3, kleur = KLEUR.dakGrijs })
	k:detail("Sirene", 1.2, 0.8, 1.2, -w * 0.3, h + 0.7, 0, rgb(255, 60, 40), M.Neon)
end

function Types.Police(k)
	k:krimp(1.8, 0.3)
	local w, d, h = k.w, k.d, k.h
	k:sokkel(0.6)
	k:muur(h, rgb(235, 238, 245))
	k:raamstroken(4.4, h - 1, { verd = 3.6, max = 3, stijl = rgb(235, 238, 245) })
	k:detail("Streep", w + 0.3, 1.2, d + 0.3, 0, 4, 0, rgb(40, 70, 160))
	k:detail("Streep", w + 0.32, 0.3, d + 0.32, 0, 3.2, 0, rgb(230, 60, 60))
	k:deur(-w * 0.15, { glas = true, breed = 2.4, hoog = 2.9, afdak = rgb(40, 70, 160) })
	k:bord("POLITIE", w * 0.45, 1.1, w * 0.2, 4, -d / 2 - 0.4, rgb(40, 70, 160), WHITE)
	k:platDak(h, { rand = rgb(40, 70, 160) })
	k:detail("Zwaailicht", 1.6, 0.8, 1.6, -w * 0.25, h + 0.7, 0, rgb(60, 120, 255), M.Neon)
	k:detail("Zwaailicht", 1.6, 0.8, 1.6, w * 0.25, h + 0.7, 0, rgb(255, 60, 60), M.Neon)
	k:detail("Antenne", 0.3, 6, 0.3, w * 0.35, h + 3, d * 0.3, KLEUR.grijs)
end

function Types.Hospital(k)
	k:krimp(2.6, 0.3)
	local w, d, h = k.w, k.d, k.h
	flatgebouw(k, { glas = rgb(130, 190, 230), stijl = WHITE, afdak = rgb(230, 60, 60) })
	k:detail("Kruis", 5, 1.6, 0.4, w * 0.3, h - 3, -d / 2 - 0.25, rgb(230, 40, 40), M.Neon)
	k:detail("Kruis", 1.6, 5, 0.4, w * 0.3, h - 3, -d / 2 - 0.25, rgb(230, 40, 40), M.Neon)
	k:bord("ZIEKENHUIS", math.min(w * 0.5, 12), 1.4, -w * 0.15, 4.4, -d / 2 - 0.3, WHITE, rgb(230, 40, 40))
	-- helikopterplatform
	k:cilinder("Heliplatform", 0.4, math.min(w, d) * 0.45, -w * 0.15, h + 2.4, -d * 0.1, rgb(80, 85, 90), nil, true)
	k:detail("H", 0.6, 0.1, 3, -w * 0.15 - 0.9, h + 2.85, -d * 0.1, WHITE)
	k:detail("H", 0.6, 0.1, 3, -w * 0.15 + 0.9, h + 2.85, -d * 0.1, WHITE)
	k:detail("H", 1.4, 0.1, 0.6, -w * 0.15, h + 2.85, -d * 0.1, WHITE)
end

-- Vrije tijd -------------------------------------------------------------------------

-- Parkje: zes soorten (vijver, speeltuin, fontein, bloemperken, muziektent, bos)
local PARK = {}

function PARK.vijver(k, w, d)
	k:cilinder("Vijverrand", 0.3, 8.4, -w * 0.12, 0.3, d * 0.1, rgb(190, 180, 160), M.Cobblestone, true)
	k:cilinder("Vijver", 0.35, 7.6, -w * 0.12, 0.32, d * 0.1, KLEUR.water, M.Glass, true)
	k:detail("Bruggetje", 1.6, 0.3, 8.8, -w * 0.12, 0.8, d * 0.1, rgb(150, 100, 60), M.WoodPlanks)
	for i = 0, 2 do
		k:bol("Eendje", 0.6, -w * 0.12 + 1.6 + i * 0.7, 0.8, d * 0.1 - 1.6 + i * 0.9, rgb(255, 220, 60))
	end
	for i = 0, 3 do
		k:detail("Riet", 0.2, 1.6, 0.2, -w * 0.12 - 3.4 + i * 0.4, 1, d * 0.1 + 2.2 - i * 0.3, rgb(110, 150, 70))
	end
	k:boom(w * 0.3, -d * 0.3, 1.1)
	k:boom(w * 0.32, d * 0.3, 0.8)
end

function PARK.speeltuin(k, w, d)
	k:detail("Zand", w * 0.55, 0.4, d * 0.55, -w * 0.15, 0.22, d * 0.1, rgb(235, 215, 160), M.Sand)
	-- schommel
	local sx, sz = -w * 0.25, d * 0.2
	for _, s in { -1, 1 } do
		k:detail("Schommelpaal", 0.3, 3.6, 0.3, sx + s * 1.8, 2.2, sz, rgb(220, 70, 60))
	end
	k:detail("Schommelbalk", 3.9, 0.3, 0.3, sx, 4, sz, rgb(220, 70, 60))
	for _, s in { -1, 1 } do
		k:detail("Ketting", 0.08, 2.6, 0.08, sx + s * 0.8, 2.7, sz, KLEUR.grijs)
		k:detail("Zitje", 0.8, 0.15, 0.5, sx + s * 0.8, 1.35, sz, rgb(60, 120, 220))
	end
	-- glijbaan
	local gx, gz = w * 0.05, -d * 0.05
	k:detail("Trapje", 1, 3, 0.3, gx, 1.9, gz + 1.6, rgb(250, 200, 50))
	k:detail("Platform", 1.2, 0.3, 1.2, gx, 3.3, gz + 1, rgb(250, 200, 50))
	k:add("WedgePart", "Glijbaan", Vector3.new(1, 3, 3.2), CFrame.new(gx, 1.85, gz - 1.1), rgb(60, 190, 110), nil, true)
	-- wip
	k:detail("Wipvoet", 0.4, 0.6, 0.4, -w * 0.1, 0.7, -d * 0.25, KLEUR.grijs)
	k:add("Part", "Wip", Vector3.new(4, 0.25, 0.5), CFrame.new(-w * 0.1, 1, -d * 0.25) * CFrame.Angles(0, 0, math.rad(12)), rgb(250, 140, 50), nil, true)
	k:boom(w * 0.32, d * 0.3, 1)
	k:boom(w * 0.3, -d * 0.32, 0.8)
end

function PARK.fontein(k, w, d)
	k:detail("Plein", w * 0.5, 0.42, d * 0.5, 0, 0.22, 0, rgb(210, 200, 185), M.Cobblestone)
	k:cilinder("Bassin", 0.9, 6, 0, 0.2, 0, rgb(225, 220, 210), M.Marble)
	k:cilinder("Water", 0.2, 5.2, 0, 0.95, 0, KLEUR.water, M.Glass, true)
	k:cilinder("Zuil", 2, 0.9, 0, 1, 0, rgb(225, 220, 210), M.Marble)
	k:cilinder("Schaal", 0.4, 2.6, 0, 3, 0, rgb(225, 220, 210), M.Marble, true)
	local straal = k:cilinder("Straal", 2.2, 0.5, 0, 3.4, 0, rgb(170, 220, 255), M.Glass, true)
	straal.Transparency = 0.3
	for _, q in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
		k:boom(q[1] * w * 0.33, q[2] * d * 0.33, 0.8)
	end
end

function PARK.bloemen(k, w, d)
	local kleuren = { rgb(255, 90, 120), rgb(255, 210, 60), rgb(170, 110, 255), rgb(255, 150, 60), rgb(255, 255, 255) }
	for i = 0, 4 do
		k:detail("Bloemperk", w * 0.7, 0.5, 1.4, 0, 0.3, -d * 0.35 + i * d * 0.175, kleuren[(k.v + i) % #kleuren + 1], M.Grass)
	end
	k:detail("Haag", w * 0.9, 1, 0.6, 0, 0.5, d / 2 - 0.6, KLEUR.groen:Lerp(BLACK, 0.2), M.Grass)
	k:detail("Haag", w * 0.9, 1, 0.6, 0, 0.5, -d / 2 + 0.6, KLEUR.groen:Lerp(BLACK, 0.2), M.Grass)
	k:detail("Sokkel", 1.4, 1.2, 1.4, w * 0.4, 0.6, 0, KLEUR.steen, M.Marble)
	k:bol("Beeld", 1.2, w * 0.4, 1.9, 0, rgb(120, 170, 150), M.Metal)
end

function PARK.muziektent(k, w, d)
	k:cilinder("Tentvloer", 0.8, 7, 0, 0.2, 0, WHITE)
	for i = 0, 5 do
		local a = i * math.pi / 3
		k:detail("Paal", 0.3, 3.4, 0.3, math.cos(a) * 3, 2.7, math.sin(a) * 3, WHITE)
	end
	k:cilinder("Tentdak", 0.4, 7.6, 0, 4.4, 0, kies(k, { rgb(60, 130, 90), rgb(200, 60, 60), rgb(60, 90, 160) }))
	k:spits(0, 4.8, 0, 5, 2.6, kies(k, { rgb(60, 130, 90), rgb(200, 60, 60), rgb(60, 90, 160) }))
	for _, x in { -w * 0.35, w * 0.35 } do
		k:detail("Bankje", 2.4, 0.3, 0.8, x, 0.9, -d * 0.3, rgb(150, 100, 60), M.Wood)
	end
	k:boom(-w * 0.32, d * 0.32, 1)
	k:boom(w * 0.32, d * 0.32, 0.9)
end

function PARK.bos(k, w, d)
	local plekken = { { -0.3, -0.3, 1.1 }, { 0.25, -0.32, 0.8 }, { -0.05, -0.05, 1.3 }, { 0.32, 0.15, 1 }, { -0.32, 0.25, 0.9 }, { 0.05, 0.33, 0.7 } }
	for _, p in plekken do
		k:boom(p[1] * w, p[2] * d, p[3])
	end
	k:detail("Picknicktafel", 2.6, 0.25, 1.3, w * 0.2, 1.3, -d * 0.05, rgb(150, 100, 60), M.WoodPlanks)
	for _, s in { -1, 1 } do
		k:detail("Picknickbank", 2.6, 0.2, 0.5, w * 0.2, 0.8, -d * 0.05 + s * 1.1, rgb(150, 100, 60), M.WoodPlanks)
	end
	k:bol("Paddenstoel", 0.8, -w * 0.15, 0.6, d * 0.15, KLEUR.rood)
end

local PARK_SOORTEN = { "vijver", "speeltuin", "fontein", "bloemen", "muziektent", "bos" }

function Types.Park(k)
	local w, d = k.w, k.d
	local soort = PARK_SOORTEN[k.v % #PARK_SOORTEN + 1]
	k:detail("Gras", w, 0.4, d, 0, 0.2, 0, rgb(110, 200, 90), M.Grass)
	if soort ~= "bloemen" then
		k:detail("Pad", w, 0.45, 1.4, 0, 0.22, -d * 0.4, rgb(225, 205, 160), M.Sand)
	end
	PARK[soort](k, w, d)
	-- lantaarn; in futuristische parken gloeien de bomen
	k:detail("Lantaarn", 0.25, 3.4, 0.25, w * 0.42, 1.9, -d * 0.42, KLEUR.donker)
	k:bol("Lamp", 0.7, w * 0.42, 3.7, -d * 0.42, rgb(255, 240, 190), M.Neon)
	if k.stijl == "futur" then
		for _, p in k.parent:GetChildren() do
			if p.Name == "Kruin" then
				p.Material = M.Neon
				p.Color = neonKleur(k)
			end
		end
		k.futurKlaar = true
	end
end

function Types.Gym(k)
	k:krimp(1.6, 0.3)
	local w, d, h = k.w, k.d, k.h
	k:sokkel(0.4)
	k:muur(h, nil, k.v % 2 == 0 and M.Concrete or nil)
	k:etalage(-w * 0.12, w * 0.6, 3.6, 2.6, KLEUR.donker)
	k:deur(w * 0.32, { glas = true, kozijn = KLEUR.donker })
	k:raamstroken(5.4, h - 0.8, { verd = 3.5, max = 2, glas = KLEUR.glasDonker, nx = 4 })
	k:bord("GYM", 4.4, 1.6, 0, 5, -d / 2 - 0.3, rgb(255, 120, 60), WHITE, true)
	k:platDak(h, { rand = KLEUR.donker })
	-- halter op het dak
	local p = k:add("Part", "Halter", Vector3.new(5, 0.5, 0.5), CFrame.new(0, h + 1.8, 0), KLEUR.grijs, M.Metal, true)
	p.Shape = Enum.PartType.Cylinder
	for _, s in { -1, 1 } do
		local g = k:add("Part", "Gewicht", Vector3.new(0.8, 2.6, 2.6), CFrame.new(s * 2, h + 1.8, 0), KLEUR.donker, nil, true)
		g.Shape = Enum.PartType.Cylinder
	end
end

function Types.Pool(k)
	local w, d, h = k.w, k.d, k.h
	k:detail("Tegels", w, h, d, 0, h / 2, 0, rgb(235, 235, 240))
	k:detail("Water", w - 4, 0.2, d - 4, 0, h + 0.05, 0, KLEUR.water, M.Glass)
	for i = -1, 1 do
		k:detail("Baanlijn", w - 5, 0.1, 0.25, 0, h + 0.2, i * (d - 4) / 4, rgb(240, 80, 80))
	end
	k:detail("Duikplank", 1.2, 0.3, 4, w / 2 - 3, h + 1.2, 0, WHITE)
	k:detail("Duikvoet", 1.2, 1, 1, w / 2 - 1.8, h + 0.5, 0, KLEUR.grijs)
	for _, x in { -w / 2 + 1, -w / 2 + 3 } do
		k:detail("Ligbed", 1.2, 0.4, 2.4, x, h + 0.2, d / 2 - 1.6, WHITE)
	end
	k:detail("Parasolstok", 0.2, 3.4, 0.2, -w / 2 + 2, h + 1.7, -d / 2 + 1.2, KLEUR.grijs)
	k:add("Part", "Parasol", Vector3.new(0.4, 3.2, 3.2), CFrame.new(-w / 2 + 2, h + 3.4, -d / 2 + 1.2) * CFrame.Angles(0, 0, math.pi / 2), rgb(255, 200, 60), M.Fabric, true).Shape = Enum.PartType.Cylinder
	k:detail("Zwemband", 1.4, 0.4, 1.4, -w * 0.1, h + 0.3, d * 0.15, rgb(255, 90, 90))
end

function Types.Cinema(k)
	k:krimp(1.8, 0.3)
	local w, d, h = k.w, k.d, k.h
	k:sokkel(0.4)
	k:muur(h)
	k:deur(-1.4, { glas = true, breed = 2.2, kozijn = KLEUR.goud })
	k:deur(1.4, { glas = true, breed = 2.2, kozijn = KLEUR.goud })
	for _, s in { -1, 1 } do
		k:detail("Poster", 2, 2.8, 0.3, s * w * 0.36, 2.4, -d / 2 - 0.1, kies(k, { rgb(240, 80, 80), rgb(60, 130, 220), rgb(250, 200, 60) }))
	end
	k:detail("Marquee", w * 0.8, 1.6, 1.8, 0, 4.6, -d / 2 - 0.8, rgb(40, 30, 50))
	k:detail("Lichtrand", w * 0.8 + 0.2, 0.3, 1.9, 0, 3.85, -d / 2 - 0.8, rgb(255, 235, 150), M.Neon)
	k:bord("BIOSCOOP", w * 0.6, 1.4, 0, h - 2.6, -d / 2 - 0.3, rgb(255, 80, 200), WHITE, true)
	k:platDak(h, { rand = rgb(255, 220, 120) })
	k:dakDetails(h + 0.3)
end

function Types.Theater(k)
	k:krimp(2.4, 0.3)
	local w, d, h = k.w, k.d, k.h
	k:sokkel(0.6, KLEUR.steen)
	k:muur(h)
	for i = -1, 1 do
		k:deur(i * 3, { kleur = rgb(110, 30, 40), breed = 2, hoog = 3.8, kozijn = KLEUR.goud })
	end
	k:detail("Marquee", w * 0.6, 2.4, 2, 0, 5.4, -d / 2 - 1, rgb(255, 230, 100), M.Neon)
	k:ramenRij(5, w * 0.85, h * 0.62, 1.2, 3, { kruis = true, kozijn = KLEUR.goud, glas = KLEUR.glasWarm })
	k:bord("THEATER", w * 0.45, 1.6, 0, h + 1.6, -d / 2 + 0.5, rgb(160, 30, 50), rgb(255, 230, 150))
	k:detail("Kroonlijst", w + 0.8, 0.8, d + 0.8, 0, h - 0.4, 0, KLEUR.goud)
	k:zadeldak(h, 3.6, { nokDiep = true, kleur = k.roof })
end

function Types.Stadium(k)
	local w, d, h = k.w, k.d, k.h
	k:cilinder("Tribune", h, w, 0, 0, 0, k.wall)
	k:cilinder("Rand", 1, w + 0.6, 0, h - 1, 0, k.wall:Lerp(BLACK, 0.25), nil, true)
	k:cilinder("Stoelen", 0.4, w - 3, 0, h, 0, kies(k, { rgb(220, 60, 60), rgb(60, 110, 200), rgb(250, 200, 50) }), nil, true)
	k:cilinder("Veld", 0.5, w * 0.62, 0, h, 0, rgb(90, 190, 80), M.Grass, true)
	k:detail("Middenlijn", 0.3, 0.1, w * 0.5, 0, h + 0.55, 0, WHITE)
	k:cilinder("Middencirkel", 0.08, 4, 0, h + 0.5, 0, WHITE, nil, true)
	for _, s in { -1, 1 } do
		k:detail("Doel", 0.4, 1.6, 3.2, s * w * 0.26, h + 1.3, 0, WHITE)
	end
	for i = 0, 3 do
		local a = math.pi / 4 + i * math.pi / 2
		local x, z = math.cos(a) * w * 0.44, math.sin(a) * d * 0.44
		k:detail("Mast", 1, 12, 1, x, h + 6, z, KLEUR.grijs)
		k:detail("Lampen", 3.4, 1.6, 0.6, x, h + 12.6, z, rgb(255, 250, 210), M.Neon)
	end
	for i = 0, 5 do
		local a = i * math.pi / 3
		k:detail("Ingang", 3, 4, 0.5, math.cos(a) * (w / 2 + 0.1), 2, math.sin(a) * (d / 2 + 0.1), KLEUR.donker).CFrame =
			k.base * CFrame.new(math.cos(a) * (w / 2 + 0.05), 2, math.sin(a) * (d / 2 + 0.05)) * CFrame.Angles(0, -a + math.pi / 2, 0)
	end
end

function Types.Funfair(k)
	local w, d, h = k.w, k.d, k.h
	k:detail("Grond", w, h, d, 0, h / 2, 0, k.wall, M.Grass)
	k:detail("Pad", w * 0.9, 0.2, 2.4, 0, h + 0.1, -d * 0.3, rgb(225, 205, 160), M.Sand)
	-- reuzenrad achteraan
	local rx, ry, rz = -2.5, 15, d * 0.15
	k:schijf("Rad", 0.8, 24, rx, ry, rz, rgb(235, 80, 80))
	k:schijf("RadBinnen", 0.9, 21, rx, ry, rz, rgb(255, 250, 235))
	for i = 0, 2 do
		k:add("Part", "Spaak", Vector3.new(21, 0.4, 0.4), CFrame.new(rx, ry, rz - 0.5) * CFrame.Angles(0, 0, i * math.pi / 3), KLEUR.grijs, M.Metal, true)
	end
	k:schijf("As", 2, 2, rx, ry, rz, KLEUR.donker)
	for _, s in { -1, 1 } do
		k:add("Part", "Poot", Vector3.new(1.2, 16, 1.2), CFrame.new(rx + s * 3.5, ry / 2, rz + 1) * CFrame.Angles(0, 0, s * math.rad(13)), KLEUR.grijs, M.Metal)
	end
	local bakjes = { rgb(255, 200, 60), rgb(80, 170, 240), rgb(120, 210, 100), rgb(240, 120, 200) }
	for i = 0, 5 do
		local a = i * math.pi / 3
		k:detail("Bakje", 1.8, 1.6, 1.6, rx + math.cos(a) * 12, ry + math.sin(a) * 12 - 0.9, rz - 1, bakjes[i % #bakjes + 1])
	end
	-- draaimolen vooraan
	local mx, mz = w * 0.25, -d * 0.05
	k:cilinder("Molenvloer", 0.8, 9, mx, h, mz, rgb(250, 235, 200))
	k:cilinder("Molenpaal", 5, 1, mx, h + 0.8, mz, KLEUR.goud, M.Metal, true)
	k:cilinder("Molendak", 1, 10, mx, h + 5.8, mz, rgb(230, 70, 90))
	k:cilinder("Molentop", 1, 6, mx, h + 6.8, mz, WHITE)
	for i = 0, 3 do
		local a = i * math.pi / 2
		k:detail("Paardje", 0.8, 1.4, 1.8, mx + math.cos(a) * 3, h + 2, mz + math.sin(a) * 3, bakjes[i + 1])
	end
	-- kraampjes
	for _, s in { -1, 1 } do
		local x = s * w * 0.32
		k:detail("Kraam", 5, 3, 3, x, h + 1.5, -d / 2 + 2.4, rgb(255, 245, 230))
		k:detail("Dakje", 5.6, 0.5, 3.6, x, h + 3.3, -d / 2 + 2.4, s < 0 and rgb(255, 150, 190) or rgb(255, 215, 60), M.Fabric)
	end
end

-- Industrie -------------------------------------------------------------------------

function Types.Farm(k)
	k:krimp(1, 0.2)
	local w, d, h = k.w, k.d, k.h
	local bw = w * 0.62
	local bx = -w / 2 + bw / 2
	local hw = h * 0.55
	k:blok("Schuur", bw, hw, d, bx, hw / 2, 0, k.wall, M.WoodPlanks)
	k:zadeldak(hw, h - hw + 3, { nokDiep = true, breed = bw, x = bx, kleur = k.roof, over = 0.5 })
	local pb, ph = bw * 0.4, math.min(hw - 0.6, 5)
	k:detail("Deurrand", pb + 0.6, ph + 0.3, 0.3, bx, ph / 2, -d / 2 - 0.1, WHITE)
	k:detail("Staldeur", pb, ph, 0.4, bx, ph / 2, -d / 2 - 0.15, k.wall:Lerp(BLACK, 0.2), M.WoodPlanks)
	local diag = math.sqrt(pb * pb + ph * ph)
	for _, s in { -1, 1 } do
		k:add("Part", "Kruislat", Vector3.new(diag - 0.6, 0.35, 0.1), CFrame.new(bx, ph / 2, -d / 2 - 0.4) * CFrame.Angles(0, 0, s * math.atan2(ph, pb)), WHITE, nil, true)
	end
	k:raam(bx, hw + 1.6, 1.4, 1.4, { kozijn = WHITE })
	-- silo
	local sx = w / 2 - 2.6
	k:cilinder("Silo", h + 4, 4.4, sx, 0, d * 0.2, KLEUR.grijs, M.Metal)
	k:bol("Silokap", 4.4, sx, h + 4, d * 0.2, rgb(150, 155, 165), M.Metal)
	for i = 1, 3 do
		k:cilinder("Ring", 0.3, 4.6, sx, i * (h + 4) / 4, d * 0.2, KLEUR.grijs:Lerp(BLACK, 0.2), M.Metal, true)
	end
	-- hooibalen
	for i = 0, 1 do
		local p = k:add("Part", "Hooibaal", Vector3.new(1.8, 1.8, 1.8), CFrame.new(sx - 0.6 + i * 1.9, 0.9, -d / 2 + 1.2), rgb(230, 200, 100), M.Fabric, true)
		p.Shape = Enum.PartType.Cylinder
	end
	k:detail("Hek", w * 0.35, 1, 0.2, w * 0.3, 0.9, -d / 2 - 0.3, WHITE, M.Wood)
end

function Types.Warehouse(k)
	k:krimp(2.2, 0.2)
	local w, d, h = k.w, k.d, k.h
	k:muur(h, nil, M.CorrodedMetal)
	k:detail("Laadperron", w, 1.2, 2, 0, 0.6, -d / 2 - 1, rgb(160, 160, 160), M.Concrete)
	for i = -1, 1 do
		k:poort(i * w * 0.3, math.min(5, w * 0.24), 5.2, kies(k, { rgb(240, 180, 40), rgb(70, 120, 190), rgb(200, 70, 60) }))
	end
	k:detail("Band", w + 0.3, 0.6, d + 0.3, 0, h - 1.4, 0, KLEUR.donker)
	k:raam(0, h - 2.4, d * 0.6, 1, { zij = true })
	k:zadeldak(h, 2.4, { over = 0.4, kleur = KLEUR.grijs })
	for i = 0, 1 do
		k:detail("Pallet", 1.6, 0.3, 1.6, w / 2 - 1.4 - i * 1.9, 1.35, -d / 2 - 1.2, rgb(170, 130, 80), M.Wood)
		k:detail("Doos", 1.3, 1.1, 1.3, w / 2 - 1.4 - i * 1.9, 2.05, -d / 2 - 1.2, rgb(200, 160, 110), M.Cardboard)
	end
end

function Types.Recycling(k)
	k:krimp(2.6, 0.2)
	local w, d, h = k.w, k.d, k.h
	k:sokkel(0.4)
	k:muur(h, nil, M.Concrete)
	k:poort(-w * 0.2, 5, 4.6, rgb(90, 160, 100))
	k:bord("RECYCLING", w * 0.55, 1.2, w * 0.15, h - 1, -d / 2 - 0.3, rgb(70, 170, 90), WHITE)
	k:raam(0, 3, d * 0.4, 1.4, { zij = true })
	k:zadeldak(h, 2.2, { over = 0.4 })
	local bins = { rgb(70, 170, 90), rgb(70, 120, 210), rgb(240, 200, 60) }
	for i = 0, 2 do
		local x = w * 0.12 + i * 2.2
		k:detail("Bak", 1.8, 2, 1.8, x, 1, -d / 2 - 1.3, bins[i + 1])
		k:detail("Deksel", 2, 0.3, 2, x, 2.15, -d / 2 - 1.3, bins[i + 1]:Lerp(BLACK, 0.3))
	end
end

function Types.Factory(k)
	k:krimp(1.4, 0.2)
	local w, d, h = k.w, k.d, k.h
	local hw = h * 0.5
	k:sokkel(0.4)
	k:muur(hw, nil, M.Concrete)
	k:raamstroken(1.2, hw - 0.6, { verd = 4, max = 1, glas = KLEUR.glasDonker, nx = 4 })
	k:poort(-w * 0.3, 4, 4.2, rgb(240, 200, 60))
	k:platDak(hw, { rand = KLEUR.donker })
	k:bord("KERN", 3.4, 1.4, w * 0.3, hw - 1.6, -d / 2 - 0.3, rgb(250, 210, 40), BLACK)
	-- koeltorens: breed onder, smal in het midden, iets breder bovenaan
	for _, dx in { -w / 4, w / 4 } do
		local tb = math.min(7, w * 0.3)
		k:cilinder("Koeltoren", h * 0.5, tb, dx, hw, d * 0.1, rgb(190, 198, 190), M.Concrete)
		k:cilinder("Koeltoren", h * 0.4, tb * 0.82, dx, hw + h * 0.5, d * 0.1, rgb(190, 198, 190), M.Concrete)
		k:cilinder("Koeltorenrand", 0.6, tb * 0.9, dx, hw + h * 0.9, d * 0.1, rgb(220, 90, 70), nil, true)
		local stoom = k:bol("Stoom", tb * 0.9, dx, hw + h * 0.9 + tb * 0.4, d * 0.1, WHITE)
		stoom.Transparency = 0.35
	end
end

-- Kantoor -----------------------------------------------------------------------------

-- Glazen toren met banden tussen de verdiepingen
local function glastoren(k, o)
	local w, d, h = k.w, k.d, k.h
	k:sokkel(0.8, o.band)
	local gevel = k:blok("Glasgevel", w, h, d, 0, h / 2, 0, o.glas or KLEUR.glasDonker, M.Glass)
	gevel:SetAttribute("NachtKleur", rgb(150, 125, 85)) -- zachte gloed, niet verblindend
	k:licht(gevel, true)
	k:banden(4.4, h, o.verd or 5, o.band, 16)
	for i = 1, 2 do
		k:detail("Stijl", 0.5, h - 4.4, d + 0.4, -w / 2 + i * w / 3, (h + 4.4) / 2, 0, o.band)
		k:detail("Stijl", w + 0.4, h - 4.4, 0.5, 0, (h + 4.4) / 2, -d / 2 + i * d / 3, o.band)
	end
	k:detail("Lobby", w * 0.7, 4.4, 1.4, 0, 2.2, -d / 2 - 0.4, KLEUR.glas, M.Glass)
	k:detail("Luifel", w * 0.8, 0.4, 2.4, 0, 4.6, -d / 2 - 1.2, o.band)
	k:deur(0, { glas = true, breed = 2.6, hoog = 3.6, z = -d / 2 - 1.1, kozijn = o.band })
	k:platDak(h, { rand = o.band })
end

function Types.Office(k)
	k:krimp(2.4)
	glastoren(k, { band = k.wall, glas = k.wall:Lerp(KLEUR.glasDonker, 0.7) })
	k:dakDetails(k.h + 0.3)
	k:detail("Antenne", 0.6, 10, 0.6, k.w * 0.25, k.h + 5, k.d * 0.25, KLEUR.grijs)
end

function Types.Hotel(k)
	k:krimp(2.4)
	local w, d, h = k.w, k.d, k.h
	flatgebouw(k, { balkons = k.v % 2 == 0, stijl = k.wall, afdak = rgb(150, 40, 40), glas = KLEUR.glasWarm })
	k:detail("Loper", 2.6, 0.1, 2, 0, 0.45, -d / 2 - 1.1, rgb(180, 30, 40), M.Fabric)
	k:bord("HOTEL", w * 0.8, 3, 0, h + 3.6, 0, rgb(150, 40, 40), rgb(255, 215, 60), false)
	k:detail("Bordpoot", 0.4, 2, 0.4, -w * 0.3, h + 1.2, 0, KLEUR.grijs)
	k:detail("Bordpoot", 0.4, 2, 0.4, w * 0.3, h + 1.2, 0, KLEUR.grijs)
end

function Types.Skyscraper(k)
	k:krimp(2.4)
	local w, d, h = k.w, k.d, k.h
	local band = k.wall
	-- drie delen die steeds smaller worden
	local h1, h2 = h * 0.55, h * 0.82
	glastoren(k, { band = band, glas = KLEUR.glasDonker, verd = h / 16 })
	-- de glastoren heeft de hele hoogte; trap er inspringende delen bovenop met andere breedtes
	k:detail("Insprong", w + 0.8, 1, d + 0.8, 0, h1, 0, band)
	k:detail("Insprong", w + 0.8, 1, d + 0.8, 0, h2, 0, band)
	local tw, td = w * 0.6, d * 0.6
	k:blok("Top", tw, 8, td, 0, h + 4, 0, KLEUR.glasDonker, M.Glass)
	k:detail("Topband", tw + 0.4, 0.6, td + 0.4, 0, h + 8, 0, band)
	k:detail("Topband", tw + 0.4, 0.6, td + 0.4, 0, h + 4, 0, band)
	k:spits(0, h + 8.3, 0, tw * 0.8, 6, band)
	k:detail("Spits", 0.6, 14, 0.6, 0, h + 14 + 7, 0, KLEUR.grijs, M.Metal)
	k:bol("Lampje", 1, 0, h + 28.5, 0, KLEUR.rood, M.Neon)
end

function Types.Radio(k)
	local w, d, h = k.w, k.d, k.h
	k:detail("Erf", w, 0.3, d, 0, 0.15, 0, rgb(180, 180, 175), M.Concrete)
	k:blok("Zendhuisje", w * 0.4, 4, d * 0.3, 0, 2.3, -d * 0.3, rgb(200, 200, 205))
	k:deur(0, { z = -d * 0.45, hoog = 3, kleur = KLEUR.grijs })
	for i = 0, 7 do
		local t = 3 - i * 0.3
		local y0 = 0.3 + i * h / 8
		k:blok("Mast", t, h / 8, t, 0, y0 + h / 16, d * 0.1, i % 2 == 0 and rgb(220, 60, 60) or rgb(245, 245, 245))
	end
	for i, y in { h * 0.6, h * 0.75, h * 0.88 } do
		local a = i * 2.1
		local dish = k:add("Part", "Schotel", Vector3.new(0.6, 3.4, 3.4), CFrame.new(math.cos(a) * 1.8, y, d * 0.1 + math.sin(a) * 1.8) * CFrame.Angles(0, -a, 0), WHITE, nil, true)
		dish.Shape = Enum.PartType.Cylinder
	end
	k:bol("Lamp", 1.6, 0, h + 1.1, d * 0.1, rgb(255, 60, 60), M.Neon)
	k:detail("Hek", w, 1.4, 0.2, 0, 1, d / 2 - 0.1, KLEUR.grijs, M.DiamondPlate)
end

-- Standaard: voor gebouwen die (nog) geen eigen functie hebben.
function Types.Standaard(k)
	local h = k.h
	if h < 2 then
		k:detail("Vlak", k.w, math.max(0.2, h), k.d, 0, math.max(0.2, h) / 2, 0, k.wall)
		return
	end
	local naam = string.upper(string.match(k.def.name or "", "^(%S+)") or "")
	if h >= 20 then
		k:krimp(1.6)
		flatgebouw(k, { balkons = false, stijl = k.wall })
		k:bord(naam, math.min(k.w * 0.8, #naam * 1.2 + 1), 1.6, 0, h + 2, 0, k.trim, WHITE)
	else
		k:krimp(2.2, 0.2)
		winkelpand(k, { bord = naam, luifelA = k.roof, luifelB = WHITE, glasDeur = true })
		k:dakDetails(h + 0.3)
	end
end

-- Bouwen ------------------------------------------------------------------------------

-- Bouwt het model van een gebouw in 'parent'. Geeft het aantal Parts terug.
-- richting: kant van de voordeur, zie Kit.new (0 = -Z, 1 = +Z, 2 = -X, 3 = +X).
function Gebouwen.Bouw(def, gx: number, gz: number, parent: Instance, richting: number?): number
	local k = Kit.new(def, gx, gz, parent, richting)
	local bouwer = Types[def.arch] or Types.Standaard
	local ok, err = pcall(bouwer, k)
	if not ok then
		-- nooit het hele spel laten vastlopen op één model: zet dan een simpel blok neer
		warn("Gebouw " .. tostring(def.arch) .. " kon niet gebouwd worden: " .. tostring(err))
		parent:ClearAllChildren()
		k = Kit.new(def, gx, gz, parent, richting)
		k:muur(math.max(1, def.height))
	end
	if ok and k.stijl == "futur" and not k.futurKlaar then
		k:futurLaag()
	end
	-- Prestige: dure uitvoeringen krijgen een gouden ster bovenop
	if (def.variant or 0) >= 20 then
		-- Geen Neon: dat gaf 's nachts een grote gele vlek door bloom
		k:bol("Ster", 1.2, 0, k.top + 1.4, 0, KLEUR.goud, M.Metal)
	end
	return k.count
end

-- Richting ---------------------------------------------------------------------------

-- Aan welke kant van het gebouw ligt de meeste weg? Daar komt de voordeur.
-- isRoad(x, z) zegt of op dat vakje een weg ligt. Geeft 0 = -Z, 1 = +Z, 2 = -X, 3 = +X, of nil zonder weg.
-- Server en client gebruiken allebei deze functie, zodat het spookblok dezelfde kant laat zien.
function Gebouwen.WegKant(def, gx: number, gz: number, isRoad, toegestaan: { number }?): number?
	local w, d = def.cells[1], def.cells[2]
	local counts = { [0] = 0, [1] = 0, [2] = 0, [3] = 0 }
	for x = gx, gx + w - 1 do
		if isRoad(x, gz - 1) then
			counts[0] += 1
		end
		if isRoad(x, gz + d) then
			counts[1] += 1
		end
	end
	for z = gz, gz + d - 1 do
		if isRoad(gx - 1, z) then
			counts[2] += 1
		end
		if isRoad(gx + w, z) then
			counts[3] += 1
		end
	end
	local best, bestCount = nil, 0
	for _, side in toegestaan or { 0, 1, 2, 3 } do
		if counts[side] > bestCount then
			best, bestCount = side, counts[side]
		end
	end
	return best
end

-- Voetafdruk op het land voor een richting: bij -X/+X staat een niet-vierkant gebouw dwars,
-- dan wisselen de vakjes (3x1 wordt 1x3). Geeft een kopie van def met gedraaide cells
-- (def.basis = het origineel), of def zelf als er niets verandert.
local gedraaid = {}
function Gebouwen.Voetafdruk(def, richting: number?)
	def = def.basis or def
	if (richting or 0) < 2 or def.cells[1] == def.cells[2] then
		return def
	end
	local kopie = gedraaid[def]
	if not kopie then
		kopie = table.clone(def)
		kopie.cells = { def.cells[2], def.cells[1] }
		kopie.basis = def
		gedraaid[def] = kopie
	end
	return kopie
end

-- Kiest automatisch de richting voor een gebouw onder het punt (x, z): de kant met
-- de meeste weg vóór de voorgevel, zodat bijvoorbeeld een rijtjeshuis met de lange
-- kant langs de weg komt. toegestaan (optioneel): lijst met richtingen die mogen.
-- Geeft richting, voetafdruk-def, gx, gz terug.
function Gebouwen.KiesRichting(def, x: number, z: number, isRoad, toegestaan: { number }?)
	local beste, besteScore, besteDef, bgx, bgz = nil, 0, nil, 0, 0
	for _, f in toegestaan or { 0, 1, 2, 3 } do
		local fdef = Gebouwen.Voetafdruk(def, f)
		local gx, gz = Config.SnapCell(fdef, x, z)
		local w, d = fdef.cells[1], fdef.cells[2]
		local score = 0
		if f == 0 or f == 1 then
			local rz = f == 0 and gz - 1 or gz + d
			for cx = gx, gx + w - 1 do
				if isRoad(cx, rz) then
					score += 1
				end
			end
		else
			local rx = f == 2 and gx - 1 or gx + w
			for cz = gz, gz + d - 1 do
				if isRoad(rx, cz) then
					score += 1
				end
			end
		end
		if beste == nil or score > besteScore then
			beste, besteScore, besteDef, bgx, bgz = f, score, fdef, gx, gz
		end
	end
	return beste, besteDef, bgx, bgz
end

-- Richting als wereldvector (waar de voordeur naar kijkt)
Gebouwen.Richting = {
	[0] = Vector3.new(0, 0, -1),
	[1] = Vector3.new(0, 0, 1),
	[2] = Vector3.new(-1, 0, 0),
	[3] = Vector3.new(1, 0, 0),
}

-- Dag en nacht ----------------------------------------------------------------------

-- Server: laat de zon langzaam rond gaan. Een hele dag duurt 12 minuten,
-- de nacht gaat twee keer zo snel als de dag.
function Gebouwen.DagNacht()
	task.spawn(function()
		local DAG_SEC = 8 * 60 -- 06:00 tot 18:00
		local NACHT_SEC = 4 * 60 -- 18:00 tot 06:00
		while true do
			local dt = task.wait(0.5)
			local t = Lighting.ClockTime
			local nacht = t < 6 or t >= 18
			Lighting.ClockTime = (t + dt * 12 / (nacht and NACHT_SEC or DAG_SEC)) % 24
		end
	end)
end

local NACHT_KLEUR = rgb(255, 214, 140)

-- Client: zet de ramen met tag "NachtLicht" aan als het donker is.
-- Dit gebeurt alleen op je eigen computer, de server hoeft er niets voor te doen.
function Gebouwen.NachtLichten()
	local aan = false
	local dagKleur: { [BasePart]: Color3 } = setmetatable({}, { __mode = "k" }) :: any

	local function zet(p: BasePart)
		if aan then
			if not dagKleur[p] then
				dagKleur[p] = p.Color
			end
			p.Color = p:GetAttribute("NachtKleur") or NACHT_KLEUR
			p.Material = M.Neon
		elseif dagKleur[p] then
			p.Color = dagKleur[p]
			p.Material = M.Glass
			dagKleur[p] = nil
		end
	end

	local function check()
		local t = Lighting.ClockTime
		local nacht = t < 6.4 or t > 17.8
		if nacht ~= aan then
			aan = nacht
			for _, p in CollectionService:GetTagged("NachtLicht") do
				zet(p)
			end
		end
	end

	CollectionService:GetInstanceAddedSignal("NachtLicht"):Connect(function(p)
		if aan then
			zet(p)
		end
	end)
	Lighting:GetPropertyChangedSignal("ClockTime"):Connect(check)
	check()
end

return Gebouwen
]==])

put("ModuleScript", "Landschap", shared, [==[
-- Landschap: heuvels, rivieren, meren en strand.
--
-- Elke startplek ligt midden in een eigen vlak dal. Rond het dal liggen heuvels, door het dal
-- stroomt een rivier en er ligt een meertje met strand. Server en client gebruiken dezelfde
-- formules, zodat ze het altijd eens zijn over waar water ligt.
--
-- Spelregels:
--   * "land" en "strand": hier mag je bouwen.
--   * "water": alleen een weg, en die wordt dan een brug (duurder).
--   * "heuvel": te steil. Land met heuvels erop kun je niet kopen.

local Config = require(script.Parent.Config)

local Landschap = {}

Landschap.WaterY = -1.6 -- hoogte van het wateroppervlak (de grond is 0)
Landschap.BrugKosten = 50 -- prijs van een stuk weg over water (gewone weg: zie Config)

local DAL = Config.ParcelSpacing * Config.ParcelCells -- 96 vakjes tussen twee startplekken
local MIDDEN = Config.ParcelCells / 2 -- het midden van het eerste stuk land, in vakjes
local VLAK = 39 -- tot zover (in vakjes vanaf het midden van het dal) is het land vlak

local function clamp(x: number, a: number, b: number): number
	return math.max(a, math.min(b, x))
end

local function smooth(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- In welk dal ligt dit punt (u, v in vakjes), en hoe ver van het midden?
local function dal(u: number): (number, number)
	local i = math.floor((u - MIDDEN) / DAL + 0.5)
	return i, u - (i * DAL + MIDDEN)
end

-- Afstand tot de rivier in vakjes (negatief = in het water). De rivier stroomt van noord naar zuid,
-- rechts van de startplek, met mooie bochten.
local function rivier(u: number, v: number): number
	local i = dal(u)
	local midden = i * DAL + MIDDEN + 22 + 7 * math.sin(v / 15 + i * 1.7) + 9 * math.noise(v * 0.035, i * 1.37 + 0.5, 2.71)
	local half = 1.3 + 0.8 * clamp(math.noise(v * 0.02, i + 0.3, 4.4) + 0.5, 0, 1)
	return math.abs(u - midden) - half
end

-- Meertje linksvoor in elk dal. Geeft een getal: onder 1 = water, iets erboven = strand.
local function meer(u: number, v: number): (number, number)
	local i = dal(u)
	local j = dal(v)
	local mu = i * DAL + MIDDEN - 20 + 5 * math.noise(i + 0.2, j + 0.7, 1.1)
	local mv = j * DAL + MIDDEN - 18 + 5 * math.noise(i + 0.6, j + 0.1, 2.2)
	local r = 7 + 3 * math.noise(i + 0.9, j + 0.4, 3.3)
	local afstand = math.sqrt((u - mu) ^ 2 + (v - mv) ^ 2)
	return afstand / r + 0.18 * math.noise(u * 0.18, v * 0.18, 6.6), r
end

-- Midden en straal van het meertje in dal (i, j), in vakjes
function Landschap.MeerMidden(i: number, j: number): (number, number, number)
	local mu = i * DAL + MIDDEN - 20 + 5 * math.noise(i + 0.2, j + 0.7, 1.1)
	local mv = j * DAL + MIDDEN - 18 + 5 * math.noise(i + 0.6, j + 0.1, 2.2)
	local r = 7 + 3 * math.noise(i + 0.9, j + 0.4, 3.3)
	return mu, mv, r
end

-- Voor vissen en uitjes: in welk dal ligt vakje-coordinaat u? Is dit water een meer of rivier?
Landschap.Dal = dal
Landschap.MIDDEN = MIDDEN
Landschap.DAL = DAL
function Landschap.IsMeer(gx: number, gz: number): boolean
	return (meer(gx + 0.5, gz + 0.5)) < 1
end

-- Andere onderdelen (zoals de visplek) kunnen vakjes reserveren: function(gx, gz) -> reden of nil
Landschap.Gereserveerd = nil :: any

-- Hoe hoog is de heuvel hier (in studs)? 0 in het vlakke dal.
local function heuvel(u: number, v: number): number
	local _, cx = dal(u)
	local _, cz = dal(v)
	local d = math.max(math.abs(cx), math.abs(cz))
	if d <= VLAK then
		return 0
	end
	local h = 14 + 34 * (math.noise(u * 0.045, v * 0.045, 7.7) + 0.5) + 4 * math.noise(u * 0.21, v * 0.21, 8.8)
	h = smooth((d - VLAK) / 8) * clamp(h, 6, 44)
	-- De rivier slijt een dal uit tussen de heuvels
	local rd = rivier(u, v)
	if rd < 7 then
		h *= smooth(rd / 7)
	end
	return h
end
Landschap.Hoogte = heuvel

-- Wat ligt er op dit rastervakje? "land", "strand", "water" of "heuvel".
function Landschap.Soort(gx: number, gz: number): string
	local u, v = gx + 0.5, gz + 0.5
	if rivier(u, v) < 0 then
		return "water"
	end
	local m, r = meer(u, v)
	if m < 1 then
		return "water"
	end
	local _, cx = dal(u)
	local _, cz = dal(v)
	if math.max(math.abs(cx), math.abs(cz)) > VLAK then
		return "heuvel"
	end
	if m < 1 + 2.3 / r then
		return "strand"
	end
	return "land"
end

-- Mag dit gebouw hier staan? Wegen mogen over water (als brug), de rest alleen op land of strand.
function Landschap.Past(def, gx: number, gz: number): (boolean, string?)
	for x = gx, gx + def.cells[1] - 1 do
		for z = gz, gz + def.cells[2] - 1 do
			local s = Landschap.Soort(x, z)
			local bezet = Landschap.Gereserveerd and Landschap.Gereserveerd(x, z)
			if bezet then
				return false, bezet
			end
			if s == "heuvel" then
				return false, "Te steil, hier liggen heuvels"
			elseif s == "water" and not (def.isRoad or def.isRail) then
				return false, "Hier is water. Een weg kan er wel overheen!"
			end
		end
	end
	return true
end

-- Wat kost dit gebouw op deze plek? Een weg over water is een brug en kost meer.
function Landschap.Kosten(def, gx: number, gz: number): number
	if (def.isRoad or def.isRail) and Landschap.Soort(gx, gz) == "water" then
		return def.brugKosten or Landschap.BrugKosten
	end
	return def.cost
end

-- Kun je dit stuk land kopen? Niet als er heuvels op liggen.
function Landschap.LandOk(px: number, pz: number): boolean
	local n = Config.ParcelCells
	for x = px * n, px * n + n - 1 do
		for z = pz * n, pz * n + n - 1 do
			if Landschap.Soort(x, z) == "heuvel" then
				return false
			end
		end
	end
	return true
end

-- Het dal (tegel) waar een stuk land in ligt
function Landschap.TegelVan(px: number, pz: number): (number, number)
	local n = Config.ParcelCells
	return (dal(px * n + MIDDEN)), (dal(pz * n + MIDDEN))
end

-- Alleen op de server: terrein maken ----------------------------------------------------
local M = Enum.Material
local GRAS = M.Grass

local function hash(a: number, b: number): number
	local x = math.sin(a * 12.9898 + b * 78.233) * 43758.5453
	return x - math.floor(x)
end

local function boom(parent: Instance, pos: Vector3, s: number, soort: number)
	local function part(name, size, cf, color, material, shape)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = name == "Stam"
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = true
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material
		if shape then
			p.Shape = shape
		end
		p.Parent = parent
		return p
	end
	local stamH = 4 * s
	part("Stam", Vector3.new(stamH, 1 * s, 1 * s), CFrame.new(pos + Vector3.new(0, stamH / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(120, 85, 55), M.Wood, Enum.PartType.Cylinder)
	if soort < 0.4 then
		-- Den: smalle donkere kruin
		part("Kruin", Vector3.new(4 * s, 7 * s, 4 * s), CFrame.new(pos + Vector3.new(0, stamH + 3 * s, 0)), Color3.fromRGB(45, 110, 60), M.Grass, Enum.PartType.Ball)
	else
		local groen = Color3.fromRGB(70 + math.floor(soort * 40), 150 + math.floor(soort * 30), 60)
		part("Kruin", Vector3.new(6 * s, 5.5 * s, 6 * s), CFrame.new(pos + Vector3.new(0, stamH + 2 * s, 0)), groen, M.Grass, Enum.PartType.Ball)
	end
end

local function bootje(parent: Instance, pos: Vector3)
	local model = Instance.new("Model")
	model.Name = "Bootje"
	local function part(name, size, offset, color, material)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanQuery = false
		p.Size = size
		p.CFrame = CFrame.new(pos + offset)
		p.Color = color
		p.Material = material or M.SmoothPlastic
		p.Parent = model
		return p
	end
	part("Romp", Vector3.new(3, 1, 7), Vector3.new(0, 0.2, 0), Color3.fromRGB(240, 240, 235), M.Wood)
	part("Rand", Vector3.new(3.2, 0.3, 7.2), Vector3.new(0, 0.8, 0), Color3.fromRGB(200, 60, 50))
	part("Mast", Vector3.new(0.3, 8, 0.3), Vector3.new(0, 4.6, -0.5), Color3.fromRGB(150, 110, 70), M.Wood)
	part("Zeil", Vector3.new(0.1, 6, 3.5), Vector3.new(0, 5, 1.3), Color3.fromRGB(255, 250, 235), M.Fabric)
	model.Parent = parent
end

-- Mooie kleuren voor het terrein en het water (één keer aanroepen)
function Landschap.Sfeer()
	local t = workspace.Terrain
	t.WaterColor = Color3.fromRGB(40, 150, 200)
	t.WaterTransparency = 0.45
	t.WaterReflectance = 0.5
	t.WaterWaveSize = 0.08
	t.WaterWaveSpeed = 8
	t:SetMaterialColor(M.Grass, Color3.fromRGB(115, 185, 80))
	t:SetMaterialColor(M.LeafyGrass, Color3.fromRGB(95, 165, 70))
	t:SetMaterialColor(M.Sand, Color3.fromRGB(240, 220, 160))
	t:SetMaterialColor(M.Rock, Color3.fromRGB(140, 135, 130))
	t:SetMaterialColor(M.Mud, Color3.fromRGB(120, 100, 75))
end

local ONDER, BOVEN = -12, 48 -- het terrein loopt van y = -12 tot y = 48
local LAGEN = (BOVEN - ONDER) // 4

-- Maakt één stuk terrein van 32 x 32 vakjes (64 x 64 voxels van 4 studs).
local function stuk(gx0: number, gz0: number, n: number, bomen: Instance)
	local cs = Config.CellSize
	local nv = n * 2 -- 2 voxels per vakje
	-- Eerst per vakje: wat ligt er?
	local soorten = {}
	for a = 0, n - 1 do
		local rij = {}
		for b = 0, n - 1 do
			rij[b] = Landschap.Soort(gx0 + a, gz0 + b)
		end
		soorten[a] = rij
	end
	local mats, occ = table.create(nv), table.create(nv)
	for vx = 1, nv do
		local mx, ox = table.create(LAGEN), table.create(LAGEN)
		for k = 1, LAGEN do
			mx[k], ox[k] = table.create(nv), table.create(nv)
		end
		mats[vx], occ[vx] = mx, ox
		local a = (vx - 1) // 2
		local u = gx0 + (vx - 0.5) / 2
		for vz = 1, nv do
			local b = (vz - 1) // 2
			local v = gz0 + (vz - 0.5) / 2
			local soort = soorten[a][b]
			local top, mat = 0, GRAS
			if soort == "water" then
				top, mat = -9, M.Mud
			elseif soort == "strand" then
				mat = M.Sand
			elseif soort == "heuvel" then
				top = heuvel(u, v)
				mat = top > 30 and M.Rock or GRAS
			elseif math.noise(u * 0.08, v * 0.08, 12.3) > 0.25 then
				mat = M.LeafyGrass -- wat variatie in het gras
			end
			for k = 1, LAGEN do
				local yb = ONDER + (k - 1) * 4
				-- Roblox laat het oppervlak van vast terrein 2 studs hoger zien dan de vulling; daarom top - 2
				local vol = clamp((top - 2 - yb) / 4, 0, 1)
				if vol > 0 then
					mx[k][vz], ox[k][vz] = mat, vol
				elseif soort == "water" and yb < Landschap.WaterY then
					mx[k][vz], ox[k][vz] = M.Water, clamp((Landschap.WaterY - yb) / 4, 0, 1)
				else
					mx[k][vz], ox[k][vz] = M.Air, 0
				end
			end
		end
	end
	local x0, z0 = gx0 * cs, gz0 * cs
	local region = Region3.new(Vector3.new(x0, ONDER, z0), Vector3.new(x0 + n * cs, BOVEN, z0 + n * cs))
	workspace.Terrain:WriteVoxels(region, 4, mats, occ)

	-- Bomen op de heuvels
	for a = 0, n - 1 do
		for b = 0, n - 1 do
			local gx, gz = gx0 + a, gz0 + b
			local kans = hash(gx, gz)
			if soorten[a][b] == "heuvel" and kans < 0.07 then
				local u = gx + 0.2 + 0.6 * hash(gz, gx)
				local v = gz + 0.2 + 0.6 * hash(gx + 7, gz)
				local h = heuvel(u, v)
				if h > 1.5 and h < 34 then
					boom(bomen, Vector3.new(u * cs, h - 0.6, v * cs), 0.9 + hash(gx + 3, gz + 5) * 0.8, kans / 0.07)
				end
			end
		end
	end
end

-- Maakt het dal (i, j) met de helft van de heuvels eromheen: 96 x 96 vakjes.
-- Dit duurt even, dus het wacht tussendoor even zodat het spel blijft lopen.
function Landschap.MaakTegel(i: number, j: number, parent: Instance)
	local folder = Instance.new("Model")
	folder.Name = "Dal_" .. i .. "_" .. j
	folder.Parent = parent
	local n = 32
	local gx0 = i * DAL + MIDDEN - DAL // 2
	local gz0 = j * DAL + MIDDEN - DAL // 2
	-- Eerst het middelste stuk (daar staat de speler), dan de rest
	local volgorde = { { 1, 1 }, { 0, 1 }, { 2, 1 }, { 1, 0 }, { 1, 2 }, { 0, 0 }, { 2, 0 }, { 0, 2 }, { 2, 2 } }
	for _, s in volgorde do
		stuk(gx0 + s[1] * n, gz0 + s[2] * n, n, folder)
		task.wait()
	end
	-- Een bootje op het meer
	local mu, mv = Landschap.MeerMidden(i, j)
	local cs = Config.CellSize
	if Landschap.Soort(math.floor(mu), math.floor(mv)) == "water" then
		bootje(folder, Vector3.new(mu * cs, Landschap.WaterY, mv * cs))
	end
end

return Landschap
]==])

put("ModuleScript", "Autos", shared, [==[
-- Autos: hoe de auto's eruitzien.
-- Het verkeer (op je eigen scherm) en de auto's waar je in kunt stappen (op de server)
-- gebruiken allebei deze bouwtekening, zodat ze er hetzelfde uitzien.
--
-- Cartoonstijl: felle kleuren, ronde koplampen, dikke chromen bumpers en grote wielen met naafdoppen.
-- Acht modellen: hatchback, sedan, SUV, sportauto, busje, taxi, ijscowagen en pizzabusje.
-- Ongeveer 40 tot 50 blokjes per auto.

local Autos = {}

Autos.SCHAAL = 0.55 -- zo groot is een speler (1 = standaard Roblox). Past bij de deuren van de gebouwen.

-- De bouwtekeningen hieronder zijn op "grote" maat getekend. Zo veel kleiner wordt elke auto echt
-- (breedte, hoogte, lengte). Zo passen twee auto's naast elkaar op een straat (rijstrook 2,4 tot 2,8 breed)
-- en past een speler er nog in. Een auto is dan ongeveer 2 studs breed.
local KX, KY, KZ = 0.68, 0.88, 0.75
Autos.Maat = Vector3.new(KX, KY, KZ)

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Lakkleuren: fel en vrolijk
Autos.KLEUREN = {
	rgb(230, 50, 50), -- 1 rood
	rgb(40, 110, 230), -- 2 knalblauw
	rgb(250, 250, 245), -- 3 wit
	rgb(35, 35, 40), -- 4 zwart
	rgb(255, 110, 180), -- 5 roze
	rgb(40, 200, 190), -- 6 turquoise
	rgb(255, 210, 40), -- 7 geel
	rgb(140, 210, 50), -- 8 limoen
	rgb(140, 80, 210), -- 9 paars
	rgb(255, 140, 40), -- 10 oranje
	rgb(250, 140, 120), -- 11 zalm
	rgb(150, 230, 190), -- 12 mint
}

-- Afmetingen per model. L = lengte, W = breedte, vrij = ruimte onder de auto, romp = hoogte van de onderkant,
-- wiel = doorsnede van de wielen, as = afstand van wiel tot voor/achterkant, cabH/cabL/cabZ = de cabine
-- (hoogte, lengte, plek), ruitV/ruitA = schuine voor- en achterruit, kleuren = welke lakkleuren passen.
local MODELLEN = {
	hatchback = { naam = "Hatchback", L = 4.8, W = 2.6, vrij = 0.55, romp = 1.1, wiel = 1.35, as = 0.95, cabH = 1.7, cabL = 2.1, cabZ = 0.75, ruitV = 0.9, ruitA = 0.35, deuren = 2 },
	sedan = { naam = "Sedan", L = 5.6, W = 2.7, vrij = 0.5, romp = 1.0, wiel = 1.35, as = 1.1, cabH = 1.85, cabL = 2.0, cabZ = 0.3, ruitV = 1.0, ruitA = 0.8, deuren = 4 },
	suv = { naam = "SUV", L = 5.6, W = 2.9, vrij = 0.8, romp = 1.35, wiel = 1.75, as = 1.15, cabH = 1.7, cabL = 3.0, cabZ = 0.55, ruitV = 0.8, ruitA = 0.3, deuren = 4, suv = true },
	sport = { naam = "Sportauto", L = 5.4, W = 2.8, vrij = 0.35, romp = 0.8, wiel = 1.3, as = 1.0, cabH = 0.7, cabL = 1.5, cabZ = 0.6, ruitV = 1.1, ruitA = 0, deuren = 2, sport = true, cabrio = true, kleuren = { 1, 7, 10, 4, 8, 2, 5 } },
	busje = { naam = "Busje", L = 6.4, W = 2.9, vrij = 0.6, romp = 1.2, wiel = 1.45, as = 1.15, cabH = 1.7, cabL = 4.6, cabZ = 0.9, ruitV = 0.9, ruitA = 0, busje = true, kleuren = { 3, 6, 11, 7, 2 } },
	taxi = { naam = "Taxi", L = 5.6, W = 2.7, vrij = 0.5, romp = 1.0, wiel = 1.35, as = 1.1, cabH = 1.85, cabL = 2.0, cabZ = 0.3, ruitV = 1.0, ruitA = 0.8, deuren = 4, taxi = true, kleuren = { 7 } },
	ijs = { naam = "IJscowagen", L = 6.4, W = 2.9, vrij = 0.6, romp = 1.2, wiel = 1.45, as = 1.15, cabH = 1.7, cabL = 4.6, cabZ = 0.9, ruitV = 0.9, ruitA = 0, busje = true, ijs = true, kleuren = { 5, 12, 3 } },
	pizza = { naam = "Pizzabusje", L = 6.4, W = 2.9, vrij = 0.6, romp = 1.2, wiel = 1.45, as = 1.15, cabH = 1.7, cabL = 4.6, cabZ = 0.9, ruitV = 0.9, ruitA = 0, busje = true, pizza = true, kleuren = { 1, 3, 10 } },
}

-- Welke modellen rijden er rond, en hoe vaak (gewone auto's het meest)
Autos.Modellen = {
	"hatchback", "hatchback", "hatchback", "sedan", "sedan", "sedan", "suv", "suv",
	"sport", "sport", "busje", "taxi", "taxi", "ijs", "pizza",
}

function Autos.Bestaat(model: any): boolean
	return type(model) == "string" and MODELLEN[model] ~= nil
end

function Autos.Naam(model: string): string
	return MODELLEN[model].naam
end

-- Een willekeurig model met een kleur die erbij past. Geeft (model, kleurnummer).
function Autos.Kies(): (string, number)
	local model = Autos.Modellen[math.random(#Autos.Modellen)]
	local k = MODELLEN[model].kleuren
	local nr = k and k[math.random(#k)] or math.random(#Autos.KLEUREN)
	return model, nr
end

function Autos.Kleur(nr: number): Color3
	return Autos.KLEUREN[math.clamp(math.floor(nr), 1, #Autos.KLEUREN)]
end

-- Hoe lang is de auto (voor botsen)
function Autos.Lengte(model: string): number
	return MODELLEN[model].L * KZ
end

-- Hoe breed is de auto (zonder spiegels)
function Autos.Breedte(model: string): number
	return MODELLEN[model].W * KX
end

-- Hoogte van het midden van de romp (het hoofdblok) boven het wegdek
function Autos.RompY(model: string): number
	local m = MODELLEN[model]
	return (m.vrij + m.romp / 2) * KY
end

-- In Roblox Studio gemeten: als je zit, is de bovenkant van je hoofd 2,4 en van je haar ongeveer 2,55 studs
-- boven het midden van de stoel. Hoe groot de auto ook is, de stoel staat zo laag dat je hoofd onder het dak blijft.
local HOOFD = 2.55 -- hoofd + haar
local MARGE = 0.2

-- Hoogte van de binnenkant van het dak (boven het wegdek): het hoofd van de bestuurder moet hieronder.
-- Een cabrio heeft geen dak.
function Autos.DakY(model: string): number
	local m = MODELLEN[model]
	if m.cabrio then
		return math.huge
	end
	return (m.vrij + m.romp + m.cabH) * KY
end

-- Waar zit de bestuurder (ten opzichte van het midden van de auto op het wegdek)
function Autos.Stoel(model: string): Vector3
	local m = MODELLEN[model]
	local y = (m.vrij + m.romp * 0.15) * KY
	if not m.cabrio then
		y = math.min(y, Autos.DakY(model) - HOOFD - MARGE)
	end
	return Vector3.new(-0.45 * KX, math.max(0.2, y), (m.cabZ - m.cabL / 2 + 0.9) * KZ)
end

local ZWART = rgb(28, 28, 30)
local RUBBER = rgb(32, 32, 36)
local GLAS = rgb(70, 110, 150)
local CHROOM = rgb(225, 228, 235)
local BINNEN = rgb(60, 50, 55)
local M = Enum.Material
local CIL = Enum.PartType.Cylinder
local BOL = Enum.PartType.Ball

-- Draaiingen voor cilinders (een cilinder ligt standaard langs X)
local LANGS_Z = CFrame.Angles(0, math.pi / 2, 0) -- schijf die naar voren kijkt
local STAAND = CFrame.Angles(0, 0, math.pi / 2) -- staande cilinder / liggende schijf

-- Een iets lichtere of donkerdere tint van de lak
local function tint(c: Color3, f: number): Color3
	if f > 1 then
		return c:Lerp(Color3.new(1, 1, 1), f - 1)
	end
	return c:Lerp(Color3.new(0, 0, 0), 1 - f)
end

-- De blokjes van een auto, ten opzichte van het midden van de auto op het wegdek (y = 0).
-- De voorkant is -Z. Het eerste blok ("Romp") is het hoofdblok.
-- Elk blok: { klasse, naam, grootte, CFrame, kleur, materiaal, doorzichtig, vorm, tekst }
-- tekst = { tekst, kleur, kantA, kantB } (optioneel): tekst op twee kanten van het blok.
function Autos.Onderdelen(model: string, lak: Color3)
	local m = MODELLEN[model]
	local L, W, vrij, romp, wiel = m.L, m.W, m.vrij, m.romp, m.wiel
	local boven = vrij + romp -- bovenkant van de romp
	local lijst = {}
	local function blok(naam, size, cf, kleur, materiaal, doorzichtig, vorm, klasse, tekst)
		table.insert(lijst, { klasse or "Part", naam, size, cf, kleur, materiaal or M.SmoothPlastic, doorzichtig or 0, vorm, tekst })
	end
	local function at(x, y, z)
		return CFrame.new(x, y, z)
	end
	local licht = tint(lak, 1.35)
	local donker = tint(lak, 0.75)

	-- Romp (hoofdblok), dorpel, een bies in een lichte tint en een motorkap met een bobbel
	blok("Romp", Vector3.new(W, romp, L), at(0, vrij + romp / 2, 0), lak)
	blok("Dorpel", Vector3.new(W + 0.06, 0.25, L - 1.6), at(0, vrij + 0.12, 0), ZWART)
	blok("Bies", Vector3.new(W + 0.04, 0.14, L - 0.3), at(0, vrij + romp * 0.62, 0), m.taxi and ZWART or licht)
	local kapL = L / 2 + m.cabZ - m.cabL / 2 - m.ruitV -- lengte van de motorkap
	if not m.busje and kapL > 0.6 then
		blok("Motorkap", Vector3.new(W * 0.55, 0.12, kapL * 0.8), at(0, boven + 0.06, -L / 2 + kapL * 0.45), donker)
	end

	-- Vier grote ronde wielen: band, chromen velg en een naafdop in de lakkleur
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local x, z = sx * (W / 2 - 0.25), sz * (L / 2 - m.as)
			blok("Band", Vector3.new(0.65, wiel, wiel), at(x, wiel / 2, z), RUBBER, M.SmoothPlastic, 0, CIL)
			blok("Velg", Vector3.new(0.7, wiel * 0.62, wiel * 0.62), at(x, wiel / 2, z), CHROOM, M.Metal, 0, CIL)
			blok("Naafdop", Vector3.new(0.76, wiel * 0.28, wiel * 0.28), at(x, wiel / 2, z), lak, M.SmoothPlastic, 0, CIL)
		end
	end

	-- Cabine met ramen rondom en een dak in de lakkleur
	local cabH, cabL, cabZ = m.cabH, m.cabL, m.cabZ
	local cabY = boven + cabH / 2
	local voorZ = cabZ - cabL / 2 -- waar de cabine begint
	if m.busje then
		-- Busje: hoge opbouw van de voorruit tot de achterkant
		local opL = L / 2 - voorZ
		local opZ = voorZ + opL / 2
		blok("Opbouw", Vector3.new(W, cabH, opL), at(0, cabY, opZ), lak)
		blok("Zijramen", Vector3.new(W + 0.04, cabH * 0.48, 1.5), at(0, cabY + cabH * 0.12, voorZ + 0.9), GLAS, M.Glass, 0.1)
		blok("Achterruit", Vector3.new(W - 0.8, cabH * 0.42, 0.06), at(0, cabY + cabH * 0.12, L / 2 + 0.02), GLAS, M.Glass, 0.1)
		blok("Dak", Vector3.new(W + 0.08, 0.2, opL + 0.08), at(0, boven + cabH + 0.1, opZ), m.ijs and rgb(255, 255, 255) or licht)
		blok("Voorruit", Vector3.new(W - 0.1, cabH, m.ruitV), at(0, cabY, voorZ - m.ruitV / 2), GLAS, M.Glass, 0.1, nil, "WedgePart")
		blok("Schuifdeur", Vector3.new(W + 0.03, cabH + romp * 0.6, 0.08), at(0, boven + cabH / 2 - romp * 0.3, opZ - 0.2), donker)
		if m.ijs then
			-- IJscowagen: verkoopluik met een streepjesluifel en een groot ijsje op het dak
			blok("Luik", Vector3.new(W + 0.05, cabH * 0.5, opL * 0.4), at(0, cabY + 0.05, opZ + 0.5), rgb(255, 245, 225))
			blok("Luifel", Vector3.new(W + 0.5, 0.12, opL * 0.45), at(0, boven + cabH * 0.86, opZ + 0.5), rgb(255, 90, 140))
			blok("Hoorn", Vector3.new(1.2, 0.8, 0.8), at(0, boven + cabH + 0.8, opZ) * STAAND, rgb(225, 175, 105), M.SmoothPlastic, 0, CIL)
			blok("Bol", Vector3.new(1.3, 1.3, 1.3), at(0, boven + cabH + 1.65, opZ), rgb(255, 170, 200), M.SmoothPlastic, 0, BOL)
			blok("Bol", Vector3.new(1.05, 1.05, 1.05), at(0, boven + cabH + 2.45, opZ), rgb(160, 235, 200), M.SmoothPlastic, 0, BOL)
			blok("Kers", Vector3.new(0.4, 0.4, 0.4), at(0, boven + cabH + 3.05, opZ), rgb(220, 20, 40), M.SmoothPlastic, 0, BOL)
		elseif m.pizza then
			-- Pizzabusje: een reuzenpizza op het dak en PIZZA op de zijkant
			local y = boven + cabH + 0.35
			blok("Pizza", Vector3.new(0.25, 2.6, 2.6), at(0, y, opZ) * STAAND, rgb(235, 190, 110), M.SmoothPlastic, 0, CIL)
			blok("Saus", Vector3.new(0.27, 2.2, 2.2), at(0, y + 0.02, opZ) * STAAND, rgb(215, 50, 35), M.SmoothPlastic, 0, CIL)
			blok("Kaas", Vector3.new(0.29, 1.6, 1.6), at(0.1, y + 0.03, opZ - 0.1) * STAAND, rgb(255, 220, 90), M.SmoothPlastic, 0, CIL)
			for _, p in { { 0.5, 0.4 }, { -0.5, 0.2 }, { 0.1, -0.6 }, { -0.3, 0.75 } } do
				blok("Salami", Vector3.new(0.31, 0.45, 0.45), at(p[1], y + 0.04, opZ + p[2]) * STAAND, rgb(170, 30, 30), M.SmoothPlastic, 0, CIL)
			end
			blok("Bord", Vector3.new(W + 0.06, 0.7, opL * 0.6), at(0, cabY - 0.15, opZ + 0.4), rgb(255, 220, 80), M.SmoothPlastic, 0, nil, nil, { "PIZZA!", rgb(215, 40, 30), Enum.NormalId.Left, Enum.NormalId.Right })
		else
			blok("Imperiaal", Vector3.new(W - 0.5, 0.12, opL * 0.6), at(0, boven + cabH + 0.32, opZ), ZWART)
		end
	else
		if m.cabrio then
			-- Cabrio: geen dak! Alleen een lage voorruit, een rolbeugel en het opgevouwen dak achterin.
			blok("Voorruit", Vector3.new(W - 0.3, cabH, m.ruitV), at(0, cabY, voorZ - m.ruitV / 2), GLAS, M.Glass, 0.25, nil, "WedgePart")
			blok("Ruitrand", Vector3.new(W - 0.24, 0.1, 0.12), at(0, boven + cabH, voorZ - 0.03), ZWART)
			for _, sx in { -1, 1 } do
				blok("Hoofdsteun", Vector3.new(0.5, 0.45, 0.2), at(sx * 0.45, boven + 0.65, cabZ + cabL * 0.25), BINNEN)
				blok("Beugelpoot", Vector3.new(0.14, 0.75, 0.14), at(sx * (W / 2 - 0.35), boven + 0.37, cabZ + cabL * 0.45), CHROOM, M.Metal)
			end
			blok("Rolbeugel", Vector3.new(W - 0.56, 0.14, 0.14), at(0, boven + 0.75, cabZ + cabL * 0.45), CHROOM, M.Metal)
			blok("Kap", Vector3.new(W - 0.5, 0.25, 0.55), at(0, boven + 0.12, cabZ + cabL / 2 + 0.2), ZWART)
		else
			blok("Cabine", Vector3.new(W - 0.3, cabH, cabL), at(0, cabY, cabZ), GLAS, M.Glass, 0.25)
			blok("Dak", Vector3.new(W - 0.16, 0.2, cabL + 0.12), at(0, boven + cabH + 0.1, cabZ), lak)
			blok("Stijl", Vector3.new(W - 0.24, cabH, 0.24), at(0, cabY, cabZ + (m.deuren == 4 and 0 or cabL * 0.25)), lak)
			blok("Voorruit", Vector3.new(W - 0.3, cabH, m.ruitV), at(0, cabY, voorZ - m.ruitV / 2), GLAS, M.Glass, 0.25, nil, "WedgePart")
		end
		if m.ruitA > 0 and not m.cabrio then
			blok("Achterruit", Vector3.new(W - 0.3, cabH, m.ruitA), at(0, cabY, cabZ + cabL / 2 + m.ruitA / 2) * CFrame.Angles(0, math.pi, 0), GLAS, M.Glass, 0.25, nil, "WedgePart")
		end
		-- Binnenin: stoelen en een stuur (zie je door de ramen)
		blok("Stoelen", Vector3.new(W - 0.9, 0.6, cabL * 0.55), at(0, boven + 0.3, cabZ + 0.1), BINNEN)
		blok("Stuur", Vector3.new(0.1, 0.55, 0.55), at(-0.45, boven + 0.4, voorZ + 0.2) * LANGS_Z, ZWART, M.SmoothPlastic, 0, CIL)
		-- Deurgrepen (één blokje steekt aan beide kanten uit)
		blok("Deurgreep", Vector3.new(W + 0.08, 0.1, 0.35), at(0, boven - 0.2, voorZ + 0.5), CHROOM, M.Metal)
		if m.deuren == 4 then
			blok("Deurgreep", Vector3.new(W + 0.08, 0.1, 0.35), at(0, boven - 0.2, cabZ + 0.4), CHROOM, M.Metal)
		end
		if not m.cabrio then
			blok("Antenne", Vector3.new(0.06, 1.1, 0.06), at(W / 2 - 0.4, boven + cabH + 0.6, cabZ + cabL / 2 - 0.2), ZWART)
		end
	end

	-- Voorkant: chromen grille, ronde koplampen, dikke ronde bumper en kenteken
	local vz, az = -L / 2, L / 2
	blok("Grille", Vector3.new(W * 0.5, romp * 0.42, 0.08), at(0, vrij + romp * 0.5, vz - 0.03), CHROOM, M.Metal)
	blok("Grillegat", Vector3.new(W * 0.42, romp * 0.3, 0.1), at(0, vrij + romp * 0.5, vz - 0.04), ZWART)
	for _, sx in { -1, 1 } do
		local lx = sx * (W / 2 - 0.5)
		local ly = vrij + romp * 0.6
		blok("Lamprand", Vector3.new(0.1, 0.72, 0.72), at(lx, ly, vz - 0.04) * LANGS_Z, CHROOM, M.Metal, 0, CIL)
		blok("Koplamp", Vector3.new(0.12, 0.55, 0.55), at(lx, ly, vz - 0.05) * LANGS_Z, rgb(255, 250, 220), M.Neon, 0, CIL)
		blok("Achterlicht", Vector3.new(0.12, 0.5, 0.5), at(sx * (W / 2 - 0.45), ly, az + 0.05) * LANGS_Z, rgb(230, 30, 35), M.Neon, 0, CIL)
		-- Spiegel naast de voorruit
		local sz = m.busje and (voorZ + 0.2) or (voorZ - m.ruitV * 0.2)
		blok("Spiegel", Vector3.new(0.35, 0.32, 0.22), at(sx * (W / 2 + 0.15), boven + 0.28, sz), lak)
	end
	blok("Bumper", Vector3.new(W + 0.2, 0.42, 0.42), at(0, vrij + 0.15, vz - 0.12), CHROOM, M.Metal, 0, CIL)
	blok("Bumper", Vector3.new(W + 0.2, 0.42, 0.42), at(0, vrij + 0.15, az + 0.12), CHROOM, M.Metal, 0, CIL)
	blok("Kenteken", Vector3.new(0.9, 0.28, 0.05), at(0, vrij + 0.48, vz - 0.07), rgb(250, 210, 40))
	blok("Kenteken", Vector3.new(0.9, 0.28, 0.05), at(0, vrij + 0.48, az + 0.07), rgb(250, 210, 40))
	blok("Uitlaat", Vector3.new(0.5, 0.22, 0.22), at(-W / 2 + 0.5, vrij + 0.05, az + 0.2) * LANGS_Z, CHROOM, M.Metal, 0, CIL)

	-- Extra's per model
	if m.suv then
		for _, sx in { -1, 1 } do
			blok("Dakdrager", Vector3.new(0.15, 0.15, cabL), at(sx * (W / 2 - 0.35), boven + cabH + 0.28, cabZ), ZWART)
		end
		blok("Reservewiel", Vector3.new(0.5, 1.3, 1.3), at(0, boven - 0.1, az + 0.35) * LANGS_Z, RUBBER, M.SmoothPlastic, 0, CIL)
		blok("Wieldop", Vector3.new(0.54, 0.7, 0.7), at(0, boven - 0.1, az + 0.37) * LANGS_Z, lak, M.SmoothPlastic, 0, CIL)
		blok("Bullbar", Vector3.new(W * 0.7, 0.15, 0.15), at(0, vrij + romp * 0.85, vz - 0.25), CHROOM, M.Metal)
	end
	if m.sport then
		blok("Spoiler", Vector3.new(W - 0.1, 0.12, 0.7), at(0, boven + 0.6, az - 0.35), ZWART)
		for _, sx in { -1, 1 } do
			blok("Spoilerpoot", Vector3.new(0.15, 0.5, 0.25), at(sx * (W / 2 - 0.5), boven + 0.3, az - 0.35), ZWART)
			blok("Streep", Vector3.new(0.35, 0.03, L - 0.2), at(sx * 0.3, boven + 0.015, 0), rgb(250, 250, 250))
		end
		blok("Luchtgat", Vector3.new(W + 0.04, 0.25, 0.5), at(0, vrij + romp * 0.5, -L * 0.2), ZWART)
		blok("Luchthapper", Vector3.new(0.9, 0.3, 0.9), at(0, boven + 0.15, -L / 2 + 1.2), ZWART)
	end
	if m.taxi then
		blok("Taxibord", Vector3.new(1.2, 0.45, 0.45), at(0, boven + cabH + 0.42, cabZ), rgb(255, 245, 200), M.Neon, 0, nil, nil, { "TAXI", ZWART, Enum.NormalId.Front, Enum.NormalId.Back })
		blok("Ruitjes", Vector3.new(W + 0.05, 0.22, L - 1.2), at(0, vrij + romp * 0.35, 0), ZWART)
	end

	-- Alles kleiner maken (zie KX, KY, KZ bovenaan). Alle blokjes staan recht of een kwartslag gedraaid,
	-- dus per kant van een blokje kijken we langs welke richting in de wereld die ligt.
	local maat = Vector3.new(KX, KY, KZ)
	local function factor(richting: Vector3): number
		return math.abs(richting.X) * KX + math.abs(richting.Y) * KY + math.abs(richting.Z) * KZ
	end
	for _, o in lijst do
		local cf: CFrame = o[4]
		local size: Vector3 = o[3]
		local fx, fy, fz = factor(cf.RightVector), factor(cf.UpVector), factor(-cf.LookVector)
		if o[8] == CIL then
			-- Cilinder: de twee kanten van de doorsnede even groot houden, anders wordt hij niet rond.
			-- Ligt de doorsnede rechtop (wielen), dan volgen we de hoogte zodat het wiel de grond raakt.
			local d = (math.abs(cf.RightVector.Y) < 0.5) and KY or math.min(fy, fz)
			fy, fz = d, d
		elseif o[8] == BOL then
			fx, fy, fz = KY, KY, KY
		end
		o[3] = Vector3.new(size.X * fx, size.Y * fy, size.Z * fz)
		o[4] = (cf - cf.Position) + cf.Position * maat
	end
	return lijst
end

-- Maakt één blokje uit de lijst van Autos.Onderdelen (met tekst als die erbij hoort).
-- Vastzetten, botsen en de plek regelt degene die het aanroept.
function Autos.MaakBlok(o): BasePart
	local p = Instance.new(o[1]) :: BasePart
	p.Name = o[2]
	p.Size = o[3]
	p.Color = o[5]
	p.Material = o[6]
	p.Transparency = o[7]
	if o[8] then
		(p :: Part).Shape = o[8]
	end
	local t = o[9]
	if t then
		for i = 3, 4 do
			local sg = Instance.new("SurfaceGui")
			sg.Face = t[i]
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sg.PixelsPerStud = 40
			sg.LightInfluence = 0
			local l = Instance.new("TextLabel")
			l.Size = UDim2.fromScale(1, 1)
			l.BackgroundTransparency = 1
			l.Font = Enum.Font.FredokaOne
			l.TextScaled = true
			l.TextColor3 = t[2]
			l.Text = t[1]
			l.Parent = sg
			sg.Parent = p
		end
	end
	return p
end

return Autos
]==])

put("ModuleScript", "Geluid", shared, [==[
-- Geluid: alle geluidseffecten van Loaden City op een plek.
-- Alleen gratis geluiden uit de Roblox Creator Store (van Roblox zelf, ProSoundEffects en APM).
-- Elk id is gecontroleerd: het bestaat, is openbaar en bevat echt geluid.
-- Wordt alleen op de client gebruikt: ieder hoort zijn eigen geluiden.

local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")

local Geluid = {}

-- naam = { id, volume, toonhoogte, variatie (hoeveel de toonhoogte willekeurig mag verschillen) }
Geluid.Lijst = {
	-- Menu en knoppen
	klik = { id = 15675059323, vol = 0.45, toon = 1.05, var = 0.06 }, -- Roblox_UI_Bright_Click
	kies = { id = 15675055424, vol = 0.5, toon = 1.1, var = 0.05 }, -- Roblox_UI_Cute_Pop
	inklap = { id = 15674975792, vol = 0.35, toon = 1.1, var = 0.05 }, -- Roblox_UI_Whoosh_03
	fout = { id = 17208353912, vol = 0.6, toon = 1, var = 0 }, -- Roblox GUI - Negative
	melding = { id = 17208361335, vol = 0.45, toon = 1, var = 0 }, -- Roblox GUI - Notification High
	-- Bouwen en slopen
	bouw = { id = 9114756156, vol = 0.7, toon = 1.15, var = 0.08 }, -- Hammer Nail Into Wood 9
	plop = { id = 15675055424, vol = 0.35, toon = 0.8, var = 0.05 }, -- zelfde pop, lager: gebouw "ploppt" neer
	weg = { id = 9114657970, vol = 0.6, toon = 1.1, var = 0.08 }, -- Gravel Shovel And Scrape 1
	terug = { id = 10066926605, vol = 1, toon = 1, var = 0 }, -- RBLX UI Delete (weg ongedaan maken)
	sloop = { id = 9120479801, vol = 0.28, toon = 1.15, var = 0.08 }, -- Wall Crash 1
	-- Geld
	kopen = { id = 9113728049, vol = 0.9, toon = 1, var = 0.03 }, -- Cash Register 2
	munten = { id = 9113849492, vol = 0.9, toon = 1.1, var = 0.08 }, -- Coins Or Keys Jingle 6
	feest = { id = 1844584698, vol = 0.35, toon = 1, var = 0 }, -- Winner (APM): je stad wordt groter!
	-- Auto's
	start = { id = 9112952102, vol = 0.4, toon = 1.1, var = 0.04 }, -- 1965 Jaguar E-Type cold start
	motor = { id = 80317022777602, vol = 0.45, toon = 1, var = 0 }, -- Car-Engine-Loop (loopt rond)
	toeter = { id = 9113013987, vol = 0.8, toon = 1.15, var = 0.05 }, -- Ford Expedition horn honk
	deur = { id = 9113204879, vol = 0.9, toon = 1, var = 0.05 }, -- Audi car door
	boing = { id = 9113537815, vol = 0.8, toon = 1.3, var = 0.1 }, -- Boink Wet Suction Pop Blip Hollow 3 (cartoon-boing)
	bots = { id = 9116546325, vol = 0.25, toon = 1.2, var = 0.1 }, -- Metal Crash 1
	-- Sfeer (loopt steeds rond)
	vogels = { id = 9117064941, vol = 0.55, toon = 1, var = 0 }, -- Neighborhood Quiet Suburbs Happy Birds 1
	stad = { id = 9112772102, vol = 0.5, toon = 1, var = 0 }, -- Distant Traffic 3
}

local groep: SoundGroup? = nil
local sjablonen: { [string]: Sound } = {}
local aan = true

-- De SoundGroup waar al onze geluiden in zitten (zo kan alles in een keer zachter of uit).
function Geluid.Groep(): SoundGroup
	if groep and groep.Parent then
		return groep
	end
	local g = SoundService:FindFirstChild("LoadenGeluid")
	if not (g and g:IsA("SoundGroup")) then
		g = Instance.new("SoundGroup")
		g.Name = "LoadenGeluid"
		g.Volume = 1
		g.Parent = SoundService
	end
	groep = g :: SoundGroup
	return groep :: SoundGroup
end

local function sjabloon(naam: string): Sound?
	local s = sjablonen[naam]
	if s then
		return s
	end
	local info = Geluid.Lijst[naam]
	if not info then
		warn("Geluid: onbekend geluid " .. tostring(naam))
		return nil
	end
	s = Instance.new("Sound")
	s.Name = naam
	s.SoundId = "rbxassetid://" .. info.id
	s.Volume = info.vol
	s.PlaybackSpeed = info.toon
	s.SoundGroup = Geluid.Groep()
	sjablonen[naam] = s
	return s
end

-- Alle geluiden alvast laden, zodat het eerste klikje niet te laat komt.
function Geluid.Laden()
	local lijst = {}
	for naam in Geluid.Lijst do
		local s = sjabloon(naam)
		if s then
			table.insert(lijst, s)
		end
	end
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(lijst)
		end)
	end)
end

-- Maak een nieuw Sound-object (nog niet afgespeeld).
-- opties: vol (keer), toon (keer), plek (BasePart of Attachment = 3D geluid), lus (true = blijft rondgaan)
function Geluid.Maak(naam: string, opties: { [string]: any }?): Sound?
	local basis = sjabloon(naam)
	if not basis then
		return nil
	end
	local info = Geluid.Lijst[naam]
	local o = opties or {}
	local s = basis:Clone()
	s.Volume = info.vol * (o.vol or 1)
	local var = info.var or 0
	s.PlaybackSpeed = info.toon * (o.toon or 1) * (1 + (math.random() * 2 - 1) * var)
	s.Looped = o.lus == true
	s.SoundGroup = Geluid.Groep()
	if o.plek then
		-- 3D: je hoort het waar het gebeurt, verder weg zachter
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = o.min or 10
		s.RollOffMaxDistance = o.max or 150
		s.Parent = o.plek
	else
		s.Parent = SoundService
	end
	return s
end

-- Speel een kort geluid een keer af. Het Sound-object ruimt zichzelf op.
function Geluid.Speel(naam: string, opties: { [string]: any }?): Sound?
	if not aan then
		return nil
	end
	local s = Geluid.Maak(naam, opties)
	if not s then
		return nil
	end
	s:Play()
	local lengte = s.TimeLength > 0 and s.TimeLength or 6
	Debris:AddItem(s, lengte / math.max(s.PlaybackSpeed, 0.1) + 1)
	return s
end

-- Zelfde, maar als 3D-geluid op een plek in de wereld.
function Geluid.Op(naam: string, plek: Instance?, opties: { [string]: any }?): Sound?
	local o = table.clone(opties or {})
	if plek and plek.Parent then
		o.plek = plek
	end
	return Geluid.Speel(naam, o)
end

-- Wat de speler deed (land kopen, bouwen, slopen, wegen) en of het lukte.
function Geluid.Actie(soort: string?, ok: boolean?)
	if not ok then
		Geluid.Speel("fout")
	elseif soort == "land" then
		Geluid.Speel("kopen")
	elseif soort == "build" then
		Geluid.Speel("bouw")
		task.delay(0.18, Geluid.Speel, "plop")
	elseif soort == "demolish" then
		Geluid.Speel("sloop")
	elseif soort == "road" then
		Geluid.Speel("weg")
	elseif soort == "undo" then
		Geluid.Speel("terug")
	end
end

-- Geluid aan of uit (de knop rechtsboven en de M-toets).
function Geluid.ZetAan(nieuw: boolean)
	aan = nieuw
	Geluid.Groep().Volume = nieuw and 1 or 0
end

function Geluid.IsAan(): boolean
	return aan
end

return Geluid
]==])

put("ModuleScript", "Vervoer", shared, [==[
-- Vervoer: parkeerplaatsen, het treintje (spoor + station) en de bussen (bushalte + busstation).
--
-- Dit bestand:
--   * voegt het tabblad "Vervoer" met zijn gebouwen toe aan Config (en de bonussen voor bereikbaarheid),
--   * zegt hoe die gebouwen eruitzien (Gebouwen.Types.Station enzovoort),
--   * tekent het spoor en de spoorwegovergangen (overwegen),
--   * heeft de bouwtekeningen van de trein en de bus.
-- De rijdende treinen en bussen staan in OV.client.luau: net als het verkeer bestaan ze
-- alleen op je eigen scherm, zodat de server er geen werk aan heeft.

local Shared = script.Parent
local Config = require(Shared:WaitForChild("Config"))
local Gebouwen = require(Shared:WaitForChild("Gebouwen"))
local Landschap = require(Shared:WaitForChild("Landschap"))
local Autos = require(Shared:WaitForChild("Autos"))

local Vervoer = {}

local M = Enum.Material
local CIL = Enum.PartType.Cylinder
local BOL = Enum.PartType.Ball
local WIT = Color3.new(1, 1, 1)
local CS = Config.CellSize

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Gedeeld op de client: OV.client schrijft, Verkeer.client leest (zelfde tabel, want een
-- ModuleScript wordt op één computer maar één keer geladen).
Vervoer.Dicht = {} :: { [string]: boolean } -- "x,z" -> true: de overweg is dicht, er komt een trein
Vervoer.Bussen = {} :: { CFrame } -- waar de bussen nu rijden (auto's wachten achter een bus)

Vervoer.SPOOR_Y = 0.8 -- bovenkant van de rails (de weg ligt op 0.6)
Vervoer.SPOORWIJDTE = 2.2 -- afstand tussen de twee rails
Vervoer.OverwegKosten = 30 -- spoor over een weg leggen
Vervoer.WAGON = 8 -- afstand tussen het midden van twee treinwagons (= een vakje)

-- Voor het verkeer (Verkeer.client): moet een auto wachten voor een dichte overweg of
-- achter een bus? cell/uit = vakje en richting van de auto, t = hoe ver hij in het vakje is.
function Vervoer.MoetWachten(cell: Vector3, uit: Vector3, t: number, cf: CFrame?): boolean
	if t >= 0.55 then
		local x, z = math.floor(cell.X + 0.5), math.floor(cell.Z + 0.5)
		if Vervoer.Dicht[(x + math.floor(uit.X + 0.5)) .. "," .. (z + math.floor(uit.Z + 0.5))] and not Vervoer.Dicht[x .. "," .. z] then
			return true
		end
	end
	if cf then
		local voor = cf.Position + cf.LookVector * 5
		for _, b in Vervoer.Bussen do
			if (b.Position - voor).Magnitude < 5 and b.LookVector:Dot(cf.LookVector) > 0.3 then
				return true
			end
		end
	end
	return false
end

-- Nieuwe gebouwen --------------------------------------------------------------------------
if not Config.CatVervoer then
	local cat = #Config.Categories + 1
	Config.Categories[cat] = "Vervoer"
	Config.CatVervoer = cat
	-- Tabblad direct na Wegen en Energie
	local plek = table.find(Config.TabOrder, Config.CatPower)
	table.insert(Config.TabOrder, plek and plek + 1 or #Config.TabOrder + 1, cat)

	local function nieuw(d)
		d.arch = d.arch or d.id
		d.variant = 0
		d.cat = cat
		d.income = 0
		d.pop = 0
		d.power = 0
		d.use = d.use or 0
		table.insert(Config.Buildings, d)
		Config.ById[d.id] = d
	end

	nieuw({
		id = "Rail",
		name = "Spoor",
		cells = { 1, 1 },
		height = 0.6,
		cost = 15,
		tier = 2,
		color = rgb(150, 120, 90),
		isRail = true,
		sleep = true, -- je legt het door te slepen, net als een weg
		brugKosten = 60, -- spoorbrug over water
	})
	nieuw({
		id = "Station",
		name = "Treinstation",
		cells = { 3, 1 },
		height = 9,
		cost = 600,
		tier = 2,
		use = 3,
		color = rgb(200, 85, 65),
		roof = rgb(70, 150, 110),
		needsRail = true, -- moet naast het spoor liggen
	})
	nieuw({
		id = "Bushalte",
		name = "Bushalte",
		cells = { 1, 1 },
		height = 4,
		cost = 120,
		tier = 1,
		color = rgb(255, 160, 40),
	})
	nieuw({
		id = "Parkeerplaats",
		name = "Parkeerplaats",
		cells = { 2, 2 },
		height = 1,
		cost = 200,
		tier = 1,
		color = rgb(80, 80, 90),
	})
	nieuw({
		id = "Busstation",
		name = "Busstation",
		cells = { 3, 2 },
		height = 8,
		cost = 2500,
		tier = 3,
		use = 6,
		color = rgb(60, 190, 200),
	})
	nieuw({
		id = "Parkeergarage",
		name = "Parkeergarage",
		cells = { 2, 2 },
		height = 14,
		cost = 3000,
		tier = 3,
		use = 4,
		color = rgb(190, 190, 195),
	})

	-- Bereikbaarheid: wie goed bereikbaar is, krijgt meer klanten en bewoners.
	local GEBOUWEN = { cat = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true, [7] = true } }
	local KLANTEN = { cat = { [2] = true, [3] = true, [5] = true, [7] = true } } -- winkels, eten, vrije tijd, kantoor
	local REIZIGERS = { cat = { [1] = true, [2] = true, [3] = true, [7] = true } } -- wonen, winkels, eten, kantoor
	for _, regel in {
		{ naam = "Treinstation", van = { arch = { Station = true } }, voor = GEBOUWEN, bonus = 0.3, afstand = 8, voorziening = true },
		{ naam = "Busstation", van = { arch = { Busstation = true } }, voor = GEBOUWEN, bonus = 0.2, afstand = 7, voorziening = true },
		{ naam = "Bushalte", van = { arch = { Bushalte = true } }, voor = REIZIGERS, bonus = 0.15, afstand = 4, voorziening = true },
		{ naam = "Parkeerplaats", van = { arch = { Parkeerplaats = true } }, voor = KLANTEN, bonus = 0.15, afstand = 3, voorziening = true },
		{ naam = "Parkeergarage", van = { arch = { Parkeergarage = true } }, voor = KLANTEN, bonus = 0.25, afstand = 5, voorziening = true },
	} do
		table.insert(Config.NeighborRules, regel)
		Config.NeighborMaxRange = math.max(Config.NeighborMaxRange, regel.afstand)
	end
end

-- Ligt er spoor direct naast dit gebouw (niet schuin)? isRail(x, z) zegt of daar spoor ligt.
function Vervoer.HasRail(def, gx: number, gz: number, isRail): boolean
	local w, d = def.cells[1], def.cells[2]
	for x = gx, gx + w - 1 do
		if isRail(x, gz - 1) or isRail(x, gz + d) then
			return true
		end
	end
	for z = gz, gz + d - 1 do
		if isRail(gx - 1, z) or isRail(gx + w, z) then
			return true
		end
	end
	return false
end

-- Bordje boven een gebouw (bijvoorbeeld "Geen spoor!" boven een station zonder spoor).
function Vervoer.Bordje(model: Instance, naam: string, tekst: string?, hoogte: number)
	local oud = model:FindFirstChild(naam)
	if not tekst then
		if oud then
			oud:Destroy()
		end
		return
	end
	if oud then
		return
	end
	local base = (model:IsA("Model") and model.PrimaryPart) or model:FindFirstChildWhichIsA("BasePart")
	if not base then
		return
	end
	local sign = Instance.new("BillboardGui")
	sign.Name = naam
	sign.Adornee = base
	sign.Size = UDim2.fromOffset(140, 34)
	sign.StudsOffsetWorldSpace = Vector3.new(0, hoogte / 2 + 4, 0)
	sign.MaxDistance = 250
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundColor3 = Color3.fromRGB(230, 60, 50)
	l.TextColor3 = WIT
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = tekst
	l.Parent = sign
	Instance.new("UICorner", l).CornerRadius = UDim.new(0, 8)
	sign.Parent = model
end

-- Losse onderdelen -------------------------------------------------------------------------
local function onderdeel(parent: Instance, naam: string, size: Vector3, cf: CFrame, kleur: Color3, mat: Enum.Material?, vorm: Enum.PartType?, schaduw: boolean?): Part
	local p = Instance.new("Part")
	p.Name = naam
	p.Anchored = true
	p.CanTouch = false
	p.CanCollide = false
	p.CastShadow = schaduw == true
	p.Size = size
	p.CFrame = cf
	p.Color = kleur
	p.Material = mat or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if vorm then
		p.Shape = vorm
	end
	p.Parent = parent
	return p
end

-- Tekst op een of meer kanten van een onderdeel
local function tekstOp(p: BasePart, tekst: string, kleur: Color3, kanten: { Enum.NormalId })
	for _, kant in kanten do
		local gui = Instance.new("SurfaceGui")
		gui.Face = kant
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.LightInfluence = 0
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.TextColor3 = kleur
		l.Text = tekst
		l.Parent = gui
		gui.Parent = p
	end
end

-- Spoor ------------------------------------------------------------------------------------
local RICHTINGEN = { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) }
Vervoer.RICHTINGEN = RICHTINGEN

-- Naar welke kanten loopt het spoor vanaf dit vakje verder?
-- Welke kanten van een stuk spoor zijn verbonden? Een getal met een bit per kant
-- (+X = 1, -X = 2, +Z = 4, -Z = 8). Zo worden twee sporen naast elkaar niet één groot net.
-- nil = onbekend (oud opgeslagen spoor): dan telt elke buur met spoor.
function Vervoer.Bit(dx: number, dz: number): number
	if dx > 0 then
		return 1
	elseif dx < 0 then
		return 2
	elseif dz > 0 then
		return 4
	end
	return 8
end

function Vervoer.Heeft(mask: number?, dx: number, dz: number): boolean
	return mask == nil or bit32.band(mask, Vervoer.Bit(dx, dz)) ~= 0
end

function Vervoer.Aantal(mask: number?): number
	local n = 0
	for _, d in RICHTINGEN do
		if mask and bit32.band(mask, Vervoer.Bit(d.X, d.Z)) ~= 0 then
			n += 1
		end
	end
	return n
end

-- Zijn de vakjes a en b (buren) met elkaar verbonden? maskA en maskB mogen nil zijn.
function Vervoer.Verbonden(maskA: number?, maskB: number?, dx: number, dz: number): boolean
	return Vervoer.Heeft(maskA, dx, dz) and Vervoer.Heeft(maskB, -dx, -dz)
end

function Vervoer.Buren(gx: number, gz: number, isRail): { Vector3 }
	local lijst = {}
	for _, d in RICHTINGEN do
		if isRail(gx + d.X, gz + d.Z) then
			table.insert(lijst, d)
		end
	end
	return lijst
end

-- Punt op een boogje: van p0 via het midden m naar p2 (een Bezier-kromme, net als de auto's).
function Vervoer.Boog(p0: Vector3, m: Vector3, p2: Vector3, t: number): Vector3
	return (1 - t) ^ 2 * p0 + 2 * (1 - t) * t * m + t ^ 2 * p2
end

-- Welke stukken spoor liggen er in dit vakje? Elk stuk is { van, naar } (richtingen vanaf het midden);
-- naar = nil betekent: alleen van de rand tot het midden.
local function stukken(buren: { Vector3 }): { { any } }
	if #buren == 0 then
		return { { Vector3.new(-1, 0, 0), Vector3.new(1, 0, 0) } }
	elseif #buren == 1 then
		return { { buren[1], -buren[1] } } -- doodlopend: helemaal door, met een stootblok aan het eind
	elseif #buren == 2 then
		return { { buren[1], buren[2] } }
	end
	local lijst = {}
	for _, d in buren do
		table.insert(lijst, { d })
	end
	return lijst
end

-- Punten langs een stuk spoor (wereldcoordinaten, y = 0)
local function puntenVan(c: Vector3, stuk, n: number): { Vector3 }
	local a, b = stuk[1], stuk[2]
	local pts = {}
	if not b then
		table.insert(pts, c + a * (CS / 2))
		table.insert(pts, c)
		return pts
	end
	local p0, p2 = c + a * (CS / 2), c + b * (CS / 2)
	local recht = a == -b
	local stappen = recht and 1 or n
	for i = 0, stappen do
		table.insert(pts, Vervoer.Boog(p0, c, p2, i / stappen))
	end
	return pts
end

-- Twee rails langs een lijst punten
local function rails(parent: Instance, pts: { Vector3 }, y: number, hoog: number, kleur: Color3)
	local half = Vervoer.SPOORWIJDTE / 2
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local dir = (b - a)
		if dir.Magnitude > 0.01 then
			dir = dir.Unit
			local n = Vector3.new(-dir.Z, 0, dir.X)
			for _, kant in { -1, 1 } do
				local pa, pb = a + n * half * kant, b + n * half * kant
				local mid = (pa + pb) / 2 + Vector3.new(0, y, 0)
				local len = (pb - pa).Magnitude + 0.2
				onderdeel(parent, "Rail", Vector3.new(0.3, hoog, len), CFrame.lookAt(mid, mid + (pb - pa)), kleur, M.Metal)
			end
		end
	end
end

-- Dwarsliggers: om de 2 studs een houten balk dwars onder de rails
local function dwarsliggers(parent: Instance, c: Vector3, stuk)
	local a, b = stuk[1], stuk[2]
	local p0 = c + a * (CS / 2)
	local p2 = b and c + b * (CS / 2) or c
	local m = b and c or (p0 + p2) / 2
	local n = b and 4 or 2
	for i = 0, n - 1 do
		local t = (i + 0.5) / n
		local p = Vervoer.Boog(p0, m, p2, t)
		local verder = Vervoer.Boog(p0, m, p2, math.min(1, t + 0.05)) - Vervoer.Boog(p0, m, p2, math.max(0, t - 0.05))
		local pos = p + Vector3.new(0, 0.5, 0)
		onderdeel(parent, "Dwarsligger", Vector3.new(3.4, 0.2, 0.7), CFrame.lookAt(pos, pos + verder), rgb(120, 80, 55), M.Wood)
	end
end

-- Tekent een stuk spoor in een vakje. isRail(x, z) zegt waar nog meer spoor (of een overweg) ligt.
function Vervoer.TekenSpoor(parent: Instance, gx: number, gz: number, isRail)
	local c = Vector3.new((gx + 0.5) * CS, 0, (gz + 0.5) * CS)
	local buren = Vervoer.Buren(gx, gz, isRail)
	local brug = Landschap.Soort(gx, gz) == "water"
	local grind = rgb(165, 150, 135)
	-- Grind (ballastbed): een vierkant in het midden en een strook naar elke buur
	onderdeel(parent, "Grind", Vector3.new(4.6, 0.3, 4.6), CFrame.new(c + Vector3.new(0, 0.3, 0)), grind, M.Pebble)
	local kanten = #buren > 0 and buren or { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0) }
	if #buren == 1 then
		kanten = { buren[1], -buren[1] }
	end
	for _, d in kanten do
		local size = d.X ~= 0 and Vector3.new(CS / 2, 0.3, 4.6) or Vector3.new(4.6, 0.3, CS / 2)
		onderdeel(parent, "Grind", size, CFrame.new(c + d * (CS / 4) + Vector3.new(0, 0.3, 0)), grind, M.Pebble)
	end
	if brug then
		-- Spoorbrug: dik dek, een pijler en rode leuningen aan de kanten zonder spoor
		onderdeel(parent, "Brugdek", Vector3.new(CS, 1, CS), CFrame.new(c + Vector3.new(0, -0.35, 0)), rgb(215, 205, 190), M.Concrete, nil, true)
		onderdeel(parent, "Pijler", Vector3.new(11, 2.2, 2.2), CFrame.new(c + Vector3.new(0, -6.3, 0)) * CFrame.Angles(0, 0, math.pi / 2), rgb(215, 205, 190), M.Concrete, CIL, true)
		for _, d in RICHTINGEN do
			if not table.find(kanten, d) then
				local side = c + d * (CS / 2 - 0.3)
				local size = d.X ~= 0 and Vector3.new(0.4, 0.3, CS) or Vector3.new(CS, 0.3, 0.4)
				onderdeel(parent, "Leuning", size, CFrame.new(side + Vector3.new(0, 2, 0)), rgb(60, 120, 200), M.Metal)
				for _, t in { -1, 1 } do
					local post = d.X ~= 0 and Vector3.new(0, 0, t * (CS / 2 - 0.3)) or Vector3.new(t * (CS / 2 - 0.3), 0, 0)
					onderdeel(parent, "Paaltje", Vector3.new(0.3, 1.8, 0.3), CFrame.new(side + post + Vector3.new(0, 1.1, 0)), rgb(60, 120, 200), M.Metal)
				end
			end
		end
	end
	for _, stuk in stukken(buren) do
		dwarsliggers(parent, c, stuk)
		rails(parent, puntenVan(c, stuk, 6), Vervoer.SPOOR_Y - 0.125, 0.25, rgb(170, 170, 180))
	end
	if #buren == 1 then
		-- Stootblok aan het doodlopende eind: rood-wit met twee buffers
		local d = -buren[1]
		local pos = c + d * (CS / 2 - 0.6) + Vector3.new(0, 1, 0)
		local cf = CFrame.lookAt(pos, pos - d)
		onderdeel(parent, "Stootblok", Vector3.new(3.2, 1.2, 0.8), cf, rgb(220, 50, 50), nil, nil, true)
		onderdeel(parent, "Streep", Vector3.new(3.25, 0.35, 0.82), cf * CFrame.new(0, 0.1, 0), WIT)
		for _, x in { -1, 1 } do
			onderdeel(parent, "Buffer", Vector3.new(0.6, 0.7, 0.7), cf * CFrame.new(x * 1.1, 0.1, -0.6) * CFrame.Angles(0, math.pi / 2, 0), rgb(60, 60, 65), M.Metal, CIL)
		end
	end
end

-- Spoorwegovergang: rails in het asfalt, een andreaskruis, knipperlichten en twee slagbomen.
-- De slagbomen staan open (omhoog). OV.client laat ze zakken als er een trein komt.
-- Elk stukje slagboom heeft een attribuut "Pivot" (het scharnier) en "Afstand" (vanaf het scharnier).
Vervoer.BOOM_OPEN = math.rad(80)

function Vervoer.TekenOverweg(parent: Instance, gx: number, gz: number, isRail)
	local c = Vector3.new((gx + 0.5) * CS, 0, (gz + 0.5) * CS)
	local buren = Vervoer.Buren(gx, gz, isRail)
	for _, stuk in stukken(buren) do
		local pts = puntenVan(c, stuk, 6)
		rails(parent, pts, 0.7, 0.2, rgb(150, 150, 160))
		-- rubberen platen tussen de rails
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			if (b - a).Magnitude > 0.01 then
				local mid = (a + b) / 2 + Vector3.new(0, 0.63, 0)
				onderdeel(parent, "Plaat", Vector3.new(1.9, 0.08, (b - a).Magnitude + 0.1), CFrame.lookAt(mid, mid + (b - a)), rgb(45, 45, 50), M.Rubber)
			end
		end
	end
	-- Langs welke as loopt het spoor? De weg kruist het dwars.
	local R = Vector3.new(1, 0, 0)
	for _, d in buren do
		if d.Z ~= 0 then
			R = Vector3.new(0, 0, 1)
		end
		if d.X ~= 0 then
			R = Vector3.new(1, 0, 0)
			break
		end
	end
	local Q = Vector3.new(R.Z, 0, R.X) -- richting van de weg
	for _, kant in { -1, 1 } do
		-- Paal rechts van de aankomende rijbaan, de boom gaat over die rijbaan heen
		local voet = c + Q * kant * 3.4 + R * kant * 3.5
		onderdeel(parent, "Paal", Vector3.new(0.4, 3.6, 0.4), CFrame.new(voet + Vector3.new(0, 2.4, 0)), WIT, M.Metal, nil, true)
		onderdeel(parent, "Kastje", Vector3.new(0.8, 0.9, 0.8), CFrame.new(voet + Vector3.new(0, 1.05, 0)), rgb(240, 240, 235), M.Metal)
		-- Andreaskruis bovenop
		local kruisPos = voet + Vector3.new(0, 4.1, 0)
		local kijk = CFrame.lookAt(kruisPos, kruisPos + Q * kant)
		for _, hoek in { 40, -40 } do
			local balk = onderdeel(parent, "Kruis", Vector3.new(2.2, 0.35, 0.1), kijk * CFrame.Angles(0, 0, math.rad(hoek)), WIT)
			onderdeel(parent, "KruisRand", Vector3.new(2.3, 0.45, 0.06), balk.CFrame * CFrame.new(0, 0, 0.05), rgb(220, 40, 40))
		end
		-- Twee knipperlichten
		for i, x in { -0.45, 0.45 } do
			local lamp = onderdeel(parent, "Knipper", Vector3.new(0.45, 0.45, 0.2), kijk * CFrame.new(x, -1.0, -0.15), rgb(90, 20, 20), M.SmoothPlastic, BOL)
			lamp:SetAttribute("Kant", i)
		end
		-- Slagboom: rood-witte stukjes vanaf het scharnier
		local scharnier = voet + Vector3.new(0, 1.4, 0) + Q * kant * 0.35
		local pivot = CFrame.fromMatrix(scharnier, -R * kant, Vector3.yAxis)
		for i = 0, 3 do
			local afstand = 0.45 + 0.9 * i
			local stukje = onderdeel(parent, "Slagboom", Vector3.new(0.9, 0.25, 0.25), pivot * CFrame.Angles(0, 0, Vervoer.BOOM_OPEN) * CFrame.new(afstand, 0, 0), i % 2 == 0 and rgb(220, 40, 40) or WIT)
			stukje:SetAttribute("Pivot", pivot)
			stukje:SetAttribute("Afstand", afstand)
		end
	end
end

-- Voertuigen -------------------------------------------------------------------------------
-- Zelfde opbouw als Autos.Onderdelen, zodat Autos.MaakBlok ze kan maken:
-- { klasse, naam, grootte, CFrame, kleur, materiaal, doorzichtig, vorm, tekst }
-- De voorkant is -Z, y = 0 is de bovenkant van de rails (trein) of het wegdek (bus).
local function lijstje()
	local lijst = {}
	local function blok(naam, size, cf, kleur, mat, doorzichtig, vorm, tekst)
		table.insert(lijst, { "Part", naam, size, cf, kleur, mat or M.SmoothPlastic, doorzichtig or 0, vorm, tekst })
	end
	return lijst, blok
end

local GLAS = rgb(70, 120, 170)
local ZWART = rgb(30, 30, 34)
local CHROOM = rgb(225, 228, 235)

-- Treinwagon. soort = "loc" (met cabine voorop) of "wagon".
Vervoer.TREIN_ROOD = rgb(225, 55, 50)
Vervoer.TREIN_GEEL = rgb(255, 205, 40)
function Vervoer.TreinDelen(soort: string)
	local lijst, blok = lijstje()
	local L, W = 7.4, 3.3
	local lak, accent = Vervoer.TREIN_ROOD, Vervoer.TREIN_GEEL
	local at = CFrame.new
	blok("Romp", Vector3.new(W, 2.9, L), at(0, 2.35, 0), lak)
	blok("Onderstel", Vector3.new(W - 0.5, 0.5, L - 0.8), at(0, 0.8, 0), ZWART, M.Metal)
	blok("Dak", Vector3.new(W + 0.1, 0.3, L), at(0, 3.95, 0), rgb(245, 245, 245))
	blok("Dak2", Vector3.new(W - 1, 0.3, L - 0.8), at(0, 4.25, 0), rgb(225, 225, 230))
	blok("Bies", Vector3.new(W + 0.06, 0.35, L - 0.1), at(0, 1.55, 0), accent)
	-- Ramen: een donkere band met stijlen ertussen
	blok("Ramen", Vector3.new(W + 0.04, 1.0, L - 1.4), at(0, 2.75, 0), GLAS, M.Glass, 0.1)
	for _, z in { -1.7, 0, 1.7 } do
		blok("Stijl", Vector3.new(W + 0.08, 1.0, 0.25), at(0, 2.75, z), lak)
	end
	-- Wielen: twee draaistellen met elk vier wielen
	for _, z0 in { -2.6, 2.6 } do
		blok("Draaistel", Vector3.new(W - 0.9, 0.35, 2.2), at(0, 0.55, z0), rgb(60, 60, 65), M.Metal)
		for _, dz in { -0.6, 0.6 } do
			for _, x in { -1.1, 1.1 } do
				blok("Wiel", Vector3.new(0.3, 0.9, 0.9), at(x, 0.45, z0 + dz), ZWART, M.Metal, 0, CIL)
			end
		end
	end
	-- Koppeling voor en achter
	blok("Koppeling", Vector3.new(0.6, 0.4, 0.4), at(0, 1.0, -L / 2 - 0.15), ZWART, M.Metal)
	blok("Koppeling", Vector3.new(0.6, 0.4, 0.4), at(0, 1.0, L / 2 + 0.15), ZWART, M.Metal)
	if soort == "loc" then
		-- Cabine voorop: grote voorruit, gele neus, koplampen en een stroomafnemer
		blok("Voorruit", Vector3.new(W - 0.5, 1.1, 0.12), at(0, 2.85, -L / 2 - 0.04), GLAS, M.Glass)
		blok("Neus", Vector3.new(W - 0.1, 1.3, 0.14), at(0, 1.55, -L / 2 - 0.05), accent)
		blok("Koplamp", Vector3.new(0.12, 0.7, 0.7), at(0, 3.55, -L / 2 - 0.08) * CFrame.Angles(0, math.pi / 2, 0), rgb(255, 250, 210), M.Neon, 0, CIL)
		for _, x in { -1.05, 1.05 } do
			blok("Lampje", Vector3.new(0.12, 0.45, 0.45), at(x, 1.2, -L / 2 - 0.12) * CFrame.Angles(0, math.pi / 2, 0), rgb(255, 245, 200), M.Neon, 0, CIL)
		end
		blok("Baanschuiver", Vector3.new(W - 0.6, 0.35, 0.5), at(0, 0.45, -L / 2 - 0.25), ZWART, M.Metal)
		blok("Machinist", Vector3.new(0.8, 0.8, 0.8), at(-0.8, 2.75, -L / 2 + 0.35), rgb(255, 217, 15), M.SmoothPlastic, 0, BOL)
		blok("Pet", Vector3.new(0.9, 0.25, 0.9), at(-0.8, 3.2, -L / 2 + 0.35), rgb(40, 60, 140))
		-- Stroomafnemer (ruitvorm op het dak)
		blok("Beugel", Vector3.new(0.12, 0.12, 1.8), at(0, 4.85, -1.2) * CFrame.Angles(math.rad(35), 0, 0), ZWART, M.Metal)
		blok("Beugel", Vector3.new(0.12, 0.12, 1.8), at(0, 4.85, -0.2) * CFrame.Angles(math.rad(-35), 0, 0), ZWART, M.Metal)
		blok("Sleepstuk", Vector3.new(1.6, 0.12, 0.25), at(0, 5.35, -0.7), rgb(90, 90, 95), M.Metal)
		blok("Naambord", Vector3.new(W + 0.08, 0.6, 3.2), at(0, 1.98, 1.4), lak, M.SmoothPlastic, 0, nil, { "LOADEN EXPRESS", accent, Enum.NormalId.Left, Enum.NormalId.Right })
	else
		-- Wagon: gele deuren aan beide kanten
		for _, z in { -2.3, 2.3 } do
			blok("Deur", Vector3.new(W + 0.1, 2.3, 1.2), at(0, 2.05, z), accent)
			blok("Deurraam", Vector3.new(W + 0.14, 0.8, 0.6), at(0, 2.6, z), GLAS, M.Glass)
		end
		-- Een paar gele reizigers achter de ramen
		for i, z in { -0.85, 0.85 } do
			blok("Reiziger", Vector3.new(0.75, 0.75, 0.75), at(i == 1 and -1.25 or 1.25, 2.7, z), rgb(255, 217, 15), M.SmoothPlastic, 0, BOL)
		end
	end
	return lijst
end

-- Stadsbus: knaloranje met een wit dak, een lijnbord voorop en deuren aan de rechterkant.
Vervoer.BUS_KLEUREN = { rgb(255, 150, 30), rgb(60, 170, 230), rgb(120, 200, 80) }
Vervoer.BUS_LENGTE = 8.6
function Vervoer.BusDelen(lak: Color3, lijn: string?)
	local lijst, blok = lijstje()
	local L, W = Vervoer.BUS_LENGTE, 3.0
	local at = CFrame.new
	local voor = -L / 2
	blok("Romp", Vector3.new(W, 2.6, L), at(0, 1.85, 0), lak)
	blok("Dak", Vector3.new(W - 0.1, 0.3, L - 0.3), at(0, 3.3, 0), rgb(250, 250, 248))
	blok("Airco", Vector3.new(1.8, 0.4, 2.2), at(0, 3.6, 1.2), rgb(220, 220, 225))
	blok("Ramen", Vector3.new(W + 0.05, 1.0, L - 2.4), at(0, 2.5, 0.5), GLAS, M.Glass, 0.1)
	for _, z in { -1.2, 0.6, 2.4 } do
		blok("Stijl", Vector3.new(W + 0.09, 1.0, 0.25), at(0, 2.5, z), lak)
	end
	blok("Voorruit", Vector3.new(W - 0.3, 1.5, 0.12), at(0, 2.2, voor - 0.04), GLAS, M.Glass)
	blok("Lijnbord", Vector3.new(W - 0.5, 0.45, 0.14), at(0, 3.08, voor - 0.06), ZWART, M.SmoothPlastic, 0, nil, { lijn or "1  CENTRUM", rgb(255, 170, 40), Enum.NormalId.Front, Enum.NormalId.Front })
	blok("Achterruit", Vector3.new(W - 0.6, 0.8, 0.12), at(0, 2.5, -voor + 0.04), GLAS, M.Glass)
	blok("Streep", Vector3.new(W + 0.05, 0.3, L - 0.1), at(0, 1.0, 0), rgb(250, 250, 248))
	blok("Naam", Vector3.new(W + 0.06, 0.6, 3.6), at(0, 1.5, 1.2), lak, M.SmoothPlastic, 0, nil, { "LOADEN BUS", WIT, Enum.NormalId.Left, Enum.NormalId.Right })
	-- Deuren rechts (+X), met een ruitje
	for _, z in { voor + 1.0, 0.0 } do
		blok("Deur", Vector3.new(0.12, 2.1, 1.2), at(W / 2 + 0.02, 1.65, z), rgb(250, 250, 248))
		blok("Deurraam", Vector3.new(0.16, 1.3, 0.8), at(W / 2 + 0.03, 1.9, z), GLAS, M.Glass)
	end
	-- Chauffeur
	blok("Chauffeur", Vector3.new(0.75, 0.75, 0.75), at(-0.7, 2.35, voor + 0.7), rgb(255, 217, 15), M.SmoothPlastic, 0, BOL)
	-- Wielen met naafdoppen
	for _, z in { voor + 1.5, -voor - 1.6 } do
		for _, x in { -1, 1 } do
			blok("Wiel", Vector3.new(0.5, 1.3, 1.3), at(x * (W / 2 - 0.2), 0.65, z), ZWART, M.SmoothPlastic, 0, CIL)
			blok("Naaf", Vector3.new(0.1, 0.65, 0.65), at(x * (W / 2 + 0.06), 0.65, z), CHROOM, M.Metal, 0, CIL)
		end
	end
	-- Lampen en bumpers
	for _, x in { -1.0, 1.0 } do
		blok("Koplamp", Vector3.new(0.1, 0.45, 0.45), at(x, 1.05, voor - 0.06) * CFrame.Angles(0, math.pi / 2, 0), rgb(255, 250, 215), M.Neon, 0, CIL)
		blok("Achterlicht", Vector3.new(0.4, 0.5, 0.1), at(x, 1.15, -voor + 0.05), rgb(230, 30, 30), M.Neon)
	end
	blok("Bumper", Vector3.new(W + 0.1, 0.35, 0.3), at(0, 0.62, voor - 0.1), rgb(60, 60, 65))
	blok("Bumper", Vector3.new(W + 0.1, 0.35, 0.3), at(0, 0.62, -voor + 0.1), rgb(60, 60, 65))
	for _, x in { -1, 1 } do
		blok("Spiegel", Vector3.new(0.15, 0.6, 0.3), at(x * (W / 2 + 0.35), 2.6, voor + 0.3), ZWART)
	end
	return lijst
end

-- Zet een voertuig uit zo'n lijst neer (vast, niet botsend). cf = midden op de grond.
local function zetNeer(lijst, cf: CFrame, parent: Instance): number
	for i, o in lijst do
		local p = Autos.MaakBlok(o)
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CastShadow = i <= 2
		p.CFrame = cf * o[4]
		p.Parent = parent
	end
	return #lijst
end

-- Geparkeerde auto (gewone modellen die in een parkeervak passen)
local PARKEER_MODELLEN = { "hatchback", "hatchback", "sedan", "sedan", "suv", "sport", "taxi" }
local function parkeerAuto(k, cf: CFrame, rng: Random)
	local model = PARKEER_MODELLEN[rng:NextInteger(1, #PARKEER_MODELLEN)]
	local kleur = model == "taxi" and 7 or rng:NextInteger(1, #Autos.KLEUREN)
	k.count += zetNeer(Autos.Onderdelen(model, Autos.Kleur(kleur)), k.base * cf, k.parent)
end

-- Vaste "toevallige" keuzes per plek, zodat een gebouw er na laden hetzelfde uitziet
local function rngVoor(k): Random
	local p = k.base.Position
	return Random.new(math.floor(p.X) * 7919 + math.floor(p.Z) * 104729)
end

-- Bord met tekst aan de achterkant (+Z) van het gebouw
local function bordAchter(k, tekst: string, breed: number, hoog: number, x: number, y: number, z: number, kleur: Color3, tekstKleur: Color3)
	local p = k:detail("Bord", breed, hoog, 0.4, x, y, z, kleur)
	tekstOp(p, tekst, tekstKleur, { Enum.NormalId.Back })
	return p
end

-- Lantaarnpaal met een gloeiende bol ('s nachts aan)
local function lantaarn(k, x: number, z: number, hoog: number?)
	hoog = hoog or 5
	k:cilinder("Lantaarnpaal", hoog, 0.35, x, 0, z, rgb(60, 70, 80), M.Metal, true)
	local bol = k:bol("Lamp", 0.9, x, hoog + 0.2, z, rgb(255, 240, 190), M.Neon)
	k:licht(bol, true)
end

-- Rood-witte slagboom (open, schuin omhoog) bij een in- of uitgang
local function slagboomOpen(k, x: number, z: number, lengte: number, kant: number)
	k:detail("Boomkast", 0.8, 1.2, 0.8, x, 0.6, z, rgb(240, 200, 40))
	local scharnier = CFrame.new(x, 1.2, z) * CFrame.Angles(0, 0, kant * math.rad(55))
	local n = math.max(2, math.floor(lengte / 0.9))
	local s = lengte / n
	for i = 0, n - 1 do
		k:add("Part", "Slagboom", Vector3.new(s, 0.22, 0.22), scharnier * CFrame.new(kant * (s * (i + 0.5)), 0, 0), i % 2 == 0 and rgb(220, 40, 40) or WIT, M.SmoothPlastic, true)
	end
end

-- Hoe de gebouwen eruitzien ---------------------------------------------------------------
local Types = Gebouwen.Types

-- Treinstation. De voorkant (-Z) is de perronkant: daar ligt het spoor.
-- Het gebouw draait zelf met het perron naar het spoor; de ingang zit aan de achterkant.
function Types.Station(k)
	local w, d, h = k.w, k.d, k.h
	local steen = k.def.color
	local room = rgb(250, 238, 210)
	local dak = k.def.roof
	-- Perron: loopt tot over de rand, vlak naast de trein
	local z0, z1 = -d / 2 - 1.9, -0.4
	k:blok("Perron", w + 0.6, 1.0, z1 - z0, 0, 0.5, (z0 + z1) / 2, rgb(205, 205, 200), M.Concrete)
	k:detail("Veiligheidslijn", w + 0.6, 0.05, 0.35, 0, 1.02, z0 + 0.5, rgb(255, 220, 40))
	k:detail("Rand", w + 0.6, 0.2, 0.3, 0, 0.95, z0 + 0.1, rgb(240, 240, 235))
	-- Stationsgebouw in het midden
	local bw, bd, bh = w * 0.62, d - z1 - d / 2 + 0.2, h - 2
	local bz = (z1 + d / 2) / 2
	k:blok("Gebouw", bw, bh, bd, 0, 1 + bh / 2 - 0.5, bz, steen, M.Brick)
	k:detail("Plint", bw + 0.2, 0.6, bd + 0.2, 0, 0.8, bz, room)
	k:detail("Lijst", bw + 0.3, 0.4, bd + 0.3, 0, bh + 0.3, bz, room)
	-- Dak: schuin aflopend met een witte rand
	k:blok("Dak", bw + 1.2, 0.5, bd + 1.4, 0, bh + 0.8, bz, dak)
	k:blok("Dak2", bw - 1.0, 0.6, bd - 0.6, 0, bh + 1.3, bz, dak)
	-- Hoge ramen met boogjes, voor en achter
	for i = -2, 2 do
		if i ~= 0 then
			local x = i * bw / 5.2
			for _, kant in { -1, 1 } do
				local z = bz + kant * (bd / 2 + 0.05)
				k:detail("Raam", 1.4, 2.6, 0.15, x, 3.6, z, rgb(255, 225, 150), M.Glass)
				k:detail("Kozijn", 1.7, 0.3, 0.2, x, 5.0, z, room)
				k:schijf("Boogje", 0.18, 1.5, x, 4.95, z, rgb(255, 225, 150), M.Glass)
			end
		end
	end
	-- Klokkentoren in het midden met een klok voor en achter
	local th = bh + 5.5
	k:blok("Toren", 3.6, th, 3.6, 0, th / 2 + 0.5, bz, steen, M.Brick)
	k:detail("Torenlijst", 4.0, 0.4, 4.0, 0, th + 0.7, bz, room)
	k:spits(0, th + 0.9, bz, 4.2, 3.2, dak)
	for _, kant in { -1, 1 } do
		local z = bz + kant * 1.85
		k:schijf("Klok", 0.2, 2.4, 0, th - 1.2, z, WIT)
		k:schijf("Klokrand", 0.15, 2.7, 0, th - 1.2, z - kant * 0.05, room:Lerp(Color3.new(0, 0, 0), 0.4))
		k:detail("Wijzer", 0.15, 1.0, 0.1, 0, th - 0.85, z + kant * 0.12, ZWART)
		k:detail("Wijzer", 0.7, 0.15, 0.1, 0.3, th - 1.2, z + kant * 0.12, ZWART)
	end
	-- Deuren: voor naar het perron, achter de ingang vanaf de straat
	k:detail("Perrondeur", 2.2, 3.2, 0.2, 0, 2.6, bz - bd / 2 - 0.05, rgb(110, 70, 45))
	k:detail("Ingang", 2.6, 3.4, 0.2, 0, 2.2, bz + bd / 2 + 0.05, rgb(110, 70, 45))
	k:detail("Trapje", 3.4, 0.5, 1.0, 0, 0.25, d / 2 + 0.2, rgb(205, 205, 200), M.Concrete)
	k:bord("LOADEN CITY", bw * 0.6, 1.3, 0, bh - 0.6, bz - bd / 2 - 0.25, rgb(40, 60, 140), rgb(255, 230, 90))
	bordAchter(k, "STATION", bw * 0.5, 1.3, 0, bh - 0.6, bz + bd / 2 + 0.25, rgb(40, 60, 140), rgb(255, 230, 90))
	-- Overkapping boven het perron: groen dak op witte palen
	local kz = (z0 + z1) / 2
	local kap = k:add("Part", "Overkapping", Vector3.new(w + 0.4, 0.35, z1 - z0 + 0.4), CFrame.new(0, 5.6, kz) * CFrame.Angles(math.rad(-6), 0, 0), dak, M.SmoothPlastic)
	kap.CastShadow = true
	k:detail("Daklijst", w + 0.5, 0.3, 0.3, 0, 5.35, z0 - 0.05, WIT)
	for i = -3, 3 do
		local x = i * w / 7
		if math.abs(x) > bw / 2 + 0.5 or math.abs(i) == 0 then
			k:cilinder("Paal", 4.8, 0.35, x, 1.0, z0 + 1.1, WIT, M.Metal, true)
		end
	end
	-- Hangend bordje "Spoor 1", bankjes, prullenbak en bloembakken
	local bordje = k:detail("Spoorbordje", 2.4, 0.8, 0.15, -bw / 2 - 2.2, 4.4, z0 + 1.6, rgb(40, 60, 140))
	tekstOp(bordje, "SPOOR 1", WIT, { Enum.NormalId.Front, Enum.NormalId.Back })
	k:detail("Ophanging", 0.1, 0.8, 0.1, -bw / 2 - 2.2, 5.1, z0 + 1.6, ZWART)
	for _, x in { -bw / 2 - 2.6, bw / 2 + 2.6 } do
		k:detail("Bankje", 2.4, 0.25, 0.8, x, 1.55, z1 - 0.8, rgb(150, 100, 60), M.Wood)
		k:detail("Leuning", 2.4, 0.6, 0.15, x, 1.95, z1 - 0.4, rgb(150, 100, 60), M.Wood)
		k:detail("Bankpoot", 0.2, 0.5, 0.6, x - 1, 1.25, z1 - 0.8, ZWART)
		k:detail("Bankpoot", 0.2, 0.5, 0.6, x + 1, 1.25, z1 - 0.8, ZWART)
	end
	k:cilinder("Prullenbak", 0.9, 0.7, bw / 2 + 0.8, 1.0, z1 - 0.6, rgb(60, 140, 80), nil, true)
	for _, x in { -w / 2 + 1.2, w / 2 - 1.2 } do
		k:detail("Bloembak", 1.6, 0.6, 0.8, x, 1.3, z1 - 0.6, rgb(150, 100, 60), M.Wood)
		k:bol("Bloemen", 0.9, x - 0.35, 1.8, z1 - 0.6, rgb(255, 120, 160))
		k:bol("Bloemen", 0.9, x + 0.35, 1.8, z1 - 0.6, rgb(255, 210, 60))
	end
	-- Fietsenrek naast de ingang
	for i = 0, 3 do
		k:detail("Fietsbeugel", 0.15, 1.0, 1.4, bw / 2 + 1.2 + i * 0.7, 0.5, d / 2 - 1.2, rgb(150, 150, 160), M.Metal)
	end
	k:detail("Fiets", 0.2, 0.9, 1.6, bw / 2 + 1.55, 0.7, d / 2 - 1.2, rgb(230, 60, 120))
	lantaarn(k, -w / 2 + 0.6, d / 2 - 0.6, 4.5)
	lantaarn(k, w / 2 - 0.6, d / 2 - 0.6, 4.5)
end

-- Bushalte: wachthokje met dak, bankje, reclame en een paal met het busbord.
function Types.Bushalte(k)
	local w, d = k.w, k.d
	local oranje = k.def.color
	k:blok("Stoep", w, 0.5, d, 0, 0.25, 0, rgb(205, 205, 200), M.Concrete)
	k:detail("Tegels", w - 0.6, 0.04, d - 0.6, 0, 0.52, 0, rgb(225, 220, 210))
	k:detail("Stoeprand", w, 0.55, 0.4, 0, 0.27, -d / 2 + 0.2, rgb(240, 240, 235))
	-- Hokje
	local hz = 1.0 -- midden van het hokje
	local hb = 4.6
	k:detail("Achterwand", hb, 2.6, 0.15, 0, 1.8, hz + 1.2, rgb(190, 225, 240), M.Glass).Transparency = 0.35
	for _, s in { -1, 1 } do
		local zijwand = k:detail("Zijwand", 0.15, 2.6, 2.2, s * hb / 2, 1.8, hz + 0.1, rgb(190, 225, 240), M.Glass)
		zijwand.Transparency = 0.35
		k:detail("Stijl", 0.25, 2.8, 0.25, s * hb / 2, 1.9, hz + 1.2, rgb(70, 70, 80), M.Metal)
		k:detail("Stijl", 0.25, 2.8, 0.25, s * hb / 2, 1.9, hz - 1.0, rgb(70, 70, 80), M.Metal)
	end
	k:blok("Dak", hb + 0.8, 0.3, 3.2, 0, 3.4, hz + 0.1, oranje)
	k:detail("Daklijst", hb + 0.9, 0.2, 0.2, 0, 3.4, hz - 1.5, WIT)
	-- Bankje
	k:detail("Bankje", hb - 1.0, 0.25, 0.7, 0, 1.25, hz + 0.6, rgb(150, 100, 60), M.Wood)
	k:detail("Bankpoot", 0.2, 0.7, 0.5, -1.5, 0.85, hz + 0.6, rgb(70, 70, 80))
	k:detail("Bankpoot", 0.2, 0.7, 0.5, 1.5, 0.85, hz + 0.6, rgb(70, 70, 80))
	-- Reclame aan de zijkant (eigen merk, geen echte)
	local reclame = k:detail("Reclame", 0.2, 1.8, 1.6, hb / 2 + 0.2, 2.0, hz + 0.2, rgb(255, 120, 170))
	tekstOp(reclame, "DONUTS!", WIT, { Enum.NormalId.Left, Enum.NormalId.Right })
	-- Paal met het bord "BUS" en een dienstregeling
	local px, pz = -w / 2 + 0.7, -d / 2 + 0.8
	k:cilinder("Bushaltepaal", 3.6, 0.25, px, 0.5, pz, rgb(70, 70, 80), M.Metal, true)
	local bord = k:detail("Busbord", 1.4, 1.1, 0.15, px, 3.6, pz, rgb(255, 220, 40))
	tekstOp(bord, "BUS", rgb(30, 60, 140), { Enum.NormalId.Front, Enum.NormalId.Back })
	local tijden = k:detail("Dienstregeling", 0.7, 0.9, 0.1, px, 2.2, pz - 0.15, WIT)
	tekstOp(tijden, "1 2 3", ZWART, { Enum.NormalId.Front })
	-- Prullenbak en een gele wachtende reiziger
	k:cilinder("Prullenbak", 0.9, 0.6, w / 2 - 0.6, 0.5, -d / 2 + 0.9, rgb(60, 140, 80), nil, true)
	k:cilinder("Reiziger", 1.4, 0.7, 1.2, 0.5, hz - 0.3, rgb(60, 120, 200), nil, true)
	k:bol("Hoofd", 0.75, 1.2, 2.3, hz - 0.3, rgb(255, 217, 15))
end

-- Parkeerplaats: middenpad van voor naar achter met aan beide kanten vier vakken.
function Types.Parkeerplaats(k)
	local w, d = k.w, k.d
	local rng = rngVoor(k)
	k:blok("Asfalt", w, 0.35, d, 0, 0.175, 0, rgb(75, 75, 82), M.Asphalt)
	local pad = 4.2
	local vak = 3.6
	local zStart = -d / 2 + 0.9
	-- Witte vaklijnen
	for _, s in { -1, 1 } do
		local xm = s * (pad / 2 + (w / 2 - pad / 2) / 2)
		local lw = w / 2 - pad / 2 - 0.4
		for i = 0, 4 do
			k:detail("Vaklijn", lw, 0.04, 0.2, xm, 0.37, zStart + i * vak, WIT)
		end
		k:detail("Haag", 0.6, 0.9, d - 1.2, s * (w / 2 - 0.3), 0.8, 0.4, rgb(70, 150, 70), M.Grass)
	end
	k:detail("Haag", w, 0.9, 0.6, 0, 0.8, d / 2 - 0.3, rgb(70, 150, 70), M.Grass)
	-- Pijlen op het middenpad
	for _, z in { -2.5, 2.5 } do
		k:detail("Pijl", 0.3, 0.04, 1.6, 0, 0.37, z, WIT)
		local a = k:add("Part", "Pijlpunt", Vector3.new(0.3, 0.04, 0.9), CFrame.new(-0.3, 0.37, z - 0.6) * CFrame.Angles(0, math.rad(-40), 0), WIT, nil, true)
		a.Name = "Pijlpunt"
		k:add("Part", "Pijlpunt", Vector3.new(0.3, 0.04, 0.9), CFrame.new(0.3, 0.37, z - 0.6) * CFrame.Angles(0, math.rad(40), 0), WIT, nil, true)
	end
	-- Auto's in een deel van de vakken, met de neus naar buiten
	for _, s in { -1, 1 } do
		for i = 0, 3 do
			if rng:NextNumber() < 0.65 then
				local cz = zStart + (i + 0.5) * vak
				local cx = s * (pad / 2 + 2.75)
				local pos = Vector3.new(cx, 0.35, cz)
				parkeerAuto(k, CFrame.lookAt(pos, pos + Vector3.new(s, 0, 0)), rng)
			end
		end
	end
	-- Blauw P-bord, een lantaarn en een slagboom bij de ingang
	local px, pz = w / 2 - 0.9, -d / 2 + 0.5
	k:cilinder("Paal", 3.8, 0.3, px, 0.35, pz, rgb(70, 70, 80), M.Metal, true)
	local bord = k:detail("Parkeerbord", 1.6, 1.6, 0.15, px, 4.2, pz, rgb(40, 90, 200))
	tekstOp(bord, "P", WIT, { Enum.NormalId.Front, Enum.NormalId.Back })
	lantaarn(k, 0, d / 2 - 1.0, 5)
	slagboomOpen(k, -pad / 2 - 0.5, -d / 2 + 0.6, pad - 0.4, 1)
	k:detail("Kaartjesautomaat", 0.8, 1.6, 0.6, pad / 2 + 0.5, 1.15, -d / 2 + 0.6, rgb(240, 200, 40))
end

-- Parkeergarage: drie open verdiepingen met auto's, een trappenhuis en een groot P-bord.
function Types.Parkeergarage(k)
	local w, d, h = k.w, k.d, k.h
	local rng = rngVoor(k)
	local beton = rgb(200, 200, 198)
	local band = { rgb(255, 200, 40), rgb(70, 160, 230), rgb(240, 90, 80) }
	local vloeren = { 0.35, 4.85, 9.35 }
	k:blok("Vloer", w, 0.35, d, 0, 0.175, 0, rgb(90, 90, 96), M.Asphalt)
	for i, y in vloeren do
		if i > 1 then
			k:blok("Vloer", w, 0.5, d, 0, y - 0.25, 0, beton, M.Concrete)
		end
		-- Borstwering met gekleurde band (niet aan de voorkant van de begane grond: daar is de ingang)
		local bandH = 1.0
		for _, s in { -1, 1 } do
			k:blok("Wand", 0.4, bandH, d, s * (w / 2 - 0.2), y + bandH / 2, 0, band[i], M.SmoothPlastic)
		end
		k:blok("Wand", w, bandH, 0.4, 0, y + bandH / 2, d / 2 - 0.2, band[i], M.SmoothPlastic)
		if i > 1 then
			k:blok("Wand", w, bandH, 0.4, 0, y + bandH / 2, -d / 2 + 0.2, band[i], M.SmoothPlastic)
		end
		-- Twee auto's per verdieping
		for _, s in { -1, 1 } do
			if i == 1 or rng:NextNumber() < 0.85 then
				local pos = Vector3.new(s * 3.4, y, rng:NextNumber() * 3 - 1.5)
				local kant = rng:NextNumber() < 0.5 and 1 or -1
				parkeerAuto(k, CFrame.lookAt(pos, pos + Vector3.new(0, 0, kant)), rng)
			end
		end
	end
	-- Dak (bovenste verdieping) met auto's
	local dakY = 13.85
	k:blok("Dakvloer", w, 0.5, d, 0, dakY - 0.25, 0, beton, M.Concrete)
	for _, s in { -1, 1 } do
		k:detail("Dakrand", 0.3, 0.8, d, s * (w / 2 - 0.15), dakY + 0.4, 0, WIT)
	end
	k:detail("Dakrand", w, 0.8, 0.3, 0, dakY + 0.4, -d / 2 + 0.15, WIT)
	k:detail("Dakrand", w, 0.8, 0.3, 0, dakY + 0.4, d / 2 - 0.15, WIT)
	local pos = Vector3.new(-3.2, dakY, 1.5)
	parkeerAuto(k, CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1)), rng)
	-- Pilaren
	for _, x in { -w / 2 + 0.5, 0, w / 2 - 0.5 } do
		for _, z in { -d / 2 + 0.5, d / 2 - 0.5 } do
			k:blok("Pilaar", 0.8, dakY, 0.8, x, dakY / 2, z, beton, M.Concrete)
		end
	end
	-- Trappenhuis rechtsachter, met een groot P-bord dat boven alles uitsteekt
	k:blok("Trappenhuis", 3.0, dakY + 3, 3.0, w / 2 - 1.5, (dakY + 3) / 2, d / 2 - 1.5, rgb(255, 200, 40))
	k:detail("Trapraam", 3.1, dakY - 2, 0.8, w / 2 - 1.5, dakY / 2 + 1, d / 2 - 1.5, rgb(150, 200, 230), M.Glass)
	k:detail("Trapdak", 3.4, 0.4, 3.4, w / 2 - 1.5, dakY + 3.2, d / 2 - 1.5, rgb(70, 70, 80))
	local bord = k:detail("Parkeerbord", 3.0, 3.0, 0.3, w / 2 - 1.5, dakY + 5.2, d / 2 - 3.1, rgb(40, 90, 200))
	tekstOp(bord, "P", WIT, { Enum.NormalId.Front, Enum.NormalId.Back })
	k:detail("Bordpaal", 0.3, 1.6, 0.3, w / 2 - 1.5, dakY + 3.4, d / 2 - 3.1, rgb(70, 70, 80))
	-- Ingang met een slagboom en een bordje
	slagboomOpen(k, -w / 2 + 1.2, -d / 2 + 0.6, 4, 1)
	k:bord("PARKEREN", 5, 1, 0, 4.2, -d / 2 - 0.25, rgb(40, 90, 200), WIT)
	lantaarn(k, w / 2 - 0.6, -d / 2 + 0.6, 4)
end

-- Busstation: grote golvende overkapping, twee bussen in de vakken en een wachthal achterin.
function Types.Busstation(k)
	local w, d = k.w, k.d
	local kleur = k.def.color
	k:blok("Asfalt", w, 0.3, d, 0, 0.15, 0, rgb(80, 80, 88), M.Asphalt)
	-- Wachthal achterin
	local hz = d / 2 - 2.3
	k:blok("Wachthal", w - 4, 5, 4.2, 0, 2.8, hz, rgb(245, 245, 240))
	k:detail("Glaswand", w - 4.6, 3.2, 0.15, 0, 2.3, hz - 2.15, rgb(150, 210, 235), M.Glass)
	k:detail("Deur", 2.2, 2.8, 0.2, 0, 1.7, hz - 2.2, rgb(60, 70, 90))
	k:blok("Hal dak", w - 3.4, 0.5, 4.8, 0, 5.55, hz, kleur)
	k:bord("BUSSTATION", 9, 1.4, 0, 6.6, hz - 1.6, kleur, WIT)
	bordAchter(k, "BUSSTATION", 9, 1.4, 0, 4.2, hz + 2.25, kleur, WIT)
	-- Golvende overkapping op palen boven de bussen
	local kz = -1.6
	for i = 0, 5 do
		local x = -w / 2 + 2 + i * (w - 4) / 6 + (w - 4) / 12
		local kap = k:add("Part", "Overkapping", Vector3.new((w - 4) / 6 + 0.1, 0.35, 9.5), CFrame.new(x, 7.2 + (i % 2) * 0.6, kz) * CFrame.Angles(0, 0, math.rad(i % 2 == 0 and 6 or -6)), i % 2 == 0 and kleur or WIT, M.SmoothPlastic)
		kap.CastShadow = true
	end
	for _, x in { -w / 2 + 2, 0, w / 2 - 2 } do
		k:cilinder("Paal", 7.2, 0.5, x, 0.3, kz - 3.5, WIT, M.Metal, true)
		k:cilinder("Paal", 7.2, 0.5, x, 0.3, kz + 3.5, WIT, M.Metal, true)
	end
	-- Twee bussen in de vakken (met de neus naar links)
	for i, z in { -3.6, 0.6 } do
		local pos = Vector3.new(i == 1 and -3 or 4, 0.3, z)
		k.count += zetNeer(Vervoer.BusDelen(Vervoer.BUS_KLEUREN[i], i == 1 and "1  CENTRUM" or "2  STRAND"), k.base * CFrame.lookAt(pos, pos + Vector3.new(-1, 0, 0)), k.parent)
	end
	-- Witte vakken en een gele rand
	for _, z in { -5.6, -1.4, 2.8 } do
		k:detail("Vaklijn", w - 2, 0.04, 0.2, 0, 0.31, z, WIT)
	end
	-- Lichtbord met vertrektijden en bankjes
	local bord = k:detail("Vertrekbord", 3.2, 1.0, 0.2, -w / 2 + 3.5, 3.4, hz - 2.6, ZWART)
	tekstOp(bord, "1 CENTRUM  2 STRAND", rgb(255, 170, 40), { Enum.NormalId.Front })
	k:detail("Bordpaal", 0.2, 3.0, 0.2, -w / 2 + 3.5, 1.7, hz - 2.6, rgb(70, 70, 80))
	for _, x in { -5, 5 } do
		k:detail("Bankje", 2.4, 0.25, 0.7, x, 1.0, hz - 2.8, rgb(150, 100, 60), M.Wood)
	end
	k:bol("Reiziger", 0.75, -5.5, 1.9, hz - 2.8, rgb(255, 217, 15))
	k:bol("Reiziger", 0.75, 4.6, 1.9, hz - 2.8, rgb(255, 217, 15))
	lantaarn(k, -w / 2 + 0.6, -d / 2 + 0.6, 5)
	lantaarn(k, w / 2 - 0.6, -d / 2 + 0.6, 5)
end

return Vervoer
]==])

put("ModuleScript", "Uitjes", shared, [==[
-- Uitjes: leuke dingen om te doen in de stad, buiten het bouwen.
--
-- Hier staat alles wat server en client allebei moeten weten:
--   * de vissen (namen, kleuren, prijzen, hoe moeilijk ze te vangen zijn)
--   * wat je in winkels kunt kopen
--   * waar in elk dal de visplek, de ziplijn en de gouden sterren liggen
--   * hoe een vis eruitziet (MaakVis), voor het visboek en als je er een vangt
--
-- Alles wordt uit dezelfde formules berekend, zodat server en client het altijd eens zijn.

local Config = require(script.Parent:WaitForChild("Config"))
local Landschap = require(script.Parent:WaitForChild("Landschap"))

local Uitjes = {}

local CS = Config.CellSize
local M = Enum.Material

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function hash(a: number, b: number): number
	local x = math.sin(a * 12.9898 + b * 78.233) * 43758.5453
	return x - math.floor(x)
end
Uitjes.Hash = hash

-- Vissen ------------------------------------------------------------------------------
-- zeld: 1 gewoon, 2 bijzonder, 3 zeldzaam, 4 episch, 5 legendarisch
-- water: "meer", "rivier" of "beide". nacht = alleen 's nachts.
-- moeite: 1 (makkelijk) tot 5 (heel moeilijk) in het vang-spelletje
-- kg: van-tot gewicht. prijs = munten voor een vis van gemiddeld gewicht.
Uitjes.Zeldzaam = {
	{ naam = "Gewoon", kleur = rgb(200, 200, 200) },
	{ naam = "Bijzonder", kleur = rgb(110, 220, 110) },
	{ naam = "Zeldzaam", kleur = rgb(80, 160, 255) },
	{ naam = "Episch", kleur = rgb(200, 100, 255) },
	{ naam = "Legendarisch", kleur = rgb(255, 190, 30) },
}

Uitjes.Vissen = {
	{ id = "Zonnebaars", naam = "Zonnebaarsje", zeld = 1, water = "beide", moeite = 1, kg = { 0.2, 0.6 }, prijs = 5,
		kleur = rgb(255, 200, 40), kleur2 = rgb(255, 120, 40), vorm = "rond", tekst = "Klein, rond en altijd vrolijk." },
	{ id = "Bliek", naam = "Blauwe Bliek", zeld = 1, water = "beide", moeite = 1, kg = { 0.1, 0.4 }, prijs = 4,
		kleur = rgb(90, 160, 240), kleur2 = rgb(220, 240, 255), vorm = "slank", tekst = "Zwemt altijd in groepjes." },
	{ id = "Modderkarper", naam = "Modderkarper", zeld = 1, water = "meer", moeite = 2, kg = { 0.8, 2.5 }, prijs = 7,
		kleur = rgb(150, 115, 70), kleur2 = rgb(200, 170, 110), vorm = "dik", tekst = "Woont in de modder en vindt dat prima." },
	{ id = "Stekeltje", naam = "Stekeltje", zeld = 1, water = "rivier", moeite = 1, kg = { 0.05, 0.2 }, prijs = 4,
		kleur = rgb(110, 180, 90), kleur2 = rgb(230, 80, 60), vorm = "stekels", tekst = "Au! Pak hem voorzichtig vast." },
	{ id = "Forel", naam = "Regenboogforel", zeld = 2, water = "rivier", moeite = 2, kg = { 0.5, 2 }, prijs = 16,
		kleur = rgb(140, 170, 150), kleur2 = rgb(255, 110, 170), vorm = "streep", tekst = "Heeft alle kleuren van de regenboog." },
	{ id = "RozeKarper", naam = "Roze Karper", zeld = 2, water = "meer", moeite = 2, kg = { 1, 4 }, prijs = 15,
		kleur = rgb(255, 150, 180), kleur2 = rgb(255, 230, 240), vorm = "dik", tekst = "Zo roze als suikerspin." },
	{ id = "Snoek", naam = "Snoek", zeld = 2, water = "beide", moeite = 3, kg = { 2, 8 }, prijs = 20,
		kleur = rgb(90, 140, 70), kleur2 = rgb(220, 230, 150), vorm = "lang", tekst = "Heel veel tanden. Niet aaien." },
	{ id = "Paling", naam = "Paling", zeld = 2, water = "rivier", moeite = 3, kg = { 0.5, 2 }, prijs = 18,
		kleur = rgb(70, 80, 60), kleur2 = rgb(200, 190, 120), vorm = "paling", tekst = "Glibberig! Glipt zo uit je handen." },
	{ id = "Kogelvis", naam = "Kogelvis", zeld = 3, water = "meer", moeite = 3, kg = { 0.5, 1.5 }, prijs = 45,
		kleur = rgb(250, 230, 140), kleur2 = rgb(120, 90, 50), vorm = "bol", tekst = "Blaast zich op als hij schrikt." },
	{ id = "Meerval", naam = "Meerval Snorremans", zeld = 3, water = "meer", moeite = 4, kg = { 5, 20 }, prijs = 60,
		kleur = rgb(80, 75, 90), kleur2 = rgb(180, 170, 190), vorm = "snor", tekst = "De oudste en wijste vis van het meer." },
	{ id = "Zalm", naam = "Zilveren Zalm", zeld = 3, water = "rivier", moeite = 4, kg = { 3, 9 }, prijs = 50,
		kleur = rgb(200, 210, 225), kleur2 = rgb(255, 140, 110), vorm = "slank", tekst = "Zwemt tegen de stroom in, gewoon omdat het kan." },
	{ id = "Goudkarper", naam = "Gouden Karper", zeld = 4, water = "beide", moeite = 4, kg = { 2, 6 }, prijs = 160,
		kleur = rgb(255, 205, 40), kleur2 = rgb(255, 245, 170), vorm = "dik", glans = true, tekst = "Brengt geluk. En heel veel munten." },
	{ id = "Lichtvis", naam = "Lichtvis", zeld = 4, water = "beide", nacht = true, moeite = 4, kg = { 0.3, 1 }, prijs = 180,
		kleur = rgb(60, 240, 255), kleur2 = rgb(200, 255, 255), vorm = "slank", neon = true, tekst = "Alleen 's nachts. Hij geeft licht!" },
	{ id = "Koning", naam = "Koning Snoeshaan", zeld = 5, water = "meer", moeite = 5, kg = { 15, 40 }, prijs = 600,
		kleur = rgb(150, 60, 200), kleur2 = rgb(255, 200, 60), vorm = "koning", tekst = "De koning van het meer. Draagt altijd zijn kroon." },
}

-- Rommel en een schatkistje: geen vissen, maar je kunt ze wel aan de haak slaan.
Uitjes.Rommel = {
	{ id = "Laars", naam = "Oude laars", zeld = 1, water = "beide", moeite = 1, kg = { 0.5, 0.5 }, prijs = 1,
		kleur = rgb(110, 80, 50), kleur2 = rgb(60, 45, 30), vorm = "laars", rommel = true, tekst = "Iemand mist hier een laars." },
	{ id = "Blikje", naam = "Roestig blikje", zeld = 1, water = "beide", moeite = 1, kg = { 0.1, 0.1 }, prijs = 1,
		kleur = rgb(200, 60, 60), kleur2 = rgb(190, 190, 195), vorm = "blik", rommel = true, tekst = "Netjes opruimen is ook goed!" },
	{ id = "Schat", naam = "Schatkistje", zeld = 4, water = "beide", moeite = 3, kg = { 2, 2 }, prijs = 0,
		kleur = rgb(150, 95, 45), kleur2 = rgb(255, 205, 40), vorm = "kist", schat = true, tekst = "Vol met gouden munten!" },
}

Uitjes.ById = {}
for _, v in Uitjes.Vissen do
	Uitjes.ById[v.id] = v
end
for _, v in Uitjes.Rommel do
	Uitjes.ById[v.id] = v
end

Uitjes.EmmerMax = 20 -- zoveel vissen passen in je emmer
Uitjes.WerpAfstand = 40 -- zo ver kun je je lijn gooien (studs)

-- Kies een vis. geluk: 0 = normaal, elke punt maakt zeldzame vissen vaker.
-- water = "meer" of "rivier", nacht = true/false, r = random getal-functie (0..1).
function Uitjes.KiesVis(geluk: number, water: string, nacht: boolean, r: () -> number)
	-- Eerst rommel of een schat?
	local x = r()
	if x < 0.06 then
		return Uitjes.Rommel[r() < 0.5 and 1 or 2]
	elseif x < 0.06 + 0.008 * (1 + geluk) then
		return Uitjes.ById.Schat
	end
	local gewicht = { 64, 26, 8, 1.6, 0.15 }
	for _ = 1, geluk do
		gewicht[2] *= 1.25
		gewicht[3] *= 1.6
		gewicht[4] *= 1.7
		gewicht[5] *= 1.8
	end
	local som = 0
	for _, g in gewicht do
		som += g
	end
	local t = r() * som
	local zeld = 1
	for z, g in gewicht do
		t -= g
		if t <= 0 then
			zeld = z
			break
		end
	end
	-- Welke vissen van deze zeldzaamheid zwemmen hier? Anders een niveau lager proberen.
	for z = zeld, 1, -1 do
		local lijst = {}
		for _, v in Uitjes.Vissen do
			if v.zeld == z and (v.water == "beide" or v.water == water) and (not v.nacht or nacht) then
				table.insert(lijst, v)
			end
		end
		if #lijst > 0 then
			return lijst[math.floor(r() * #lijst) + 1]
		end
	end
	return Uitjes.Vissen[1]
end

-- Wat is een vis van dit gewicht waard?
function Uitjes.Waarde(vis, kg: number): number
	if vis.schat then
		return 0
	end
	local gem = (vis.kg[1] + vis.kg[2]) / 2
	return math.max(1, math.floor(vis.prijs * (0.6 + 0.4 * kg / gem) + 0.5))
end

function Uitjes.IsNacht(klok: number): boolean
	return klok < 6.4 or klok > 17.8
end

-- Winkelen ---------------------------------------------------------------------------
-- effect: snel = sneller lopen, sprong = hoger springen, zweef = je zweeft (ballon), sec = hoe lang
Uitjes.Items = {
	Ijsje = { naam = "IJsje", prijs = 6, snel = 17, sec = 30, tekst = "Sneller lopen (30 s)", eten = true },
	Donut = { naam = "Donut", prijs = 6, sprong = 9, sec = 30, tekst = "Hoger springen (30 s)", eten = true },
	Broodje = { naam = "Broodje", prijs = 4, snel = 15, sec = 25, tekst = "Sneller lopen (25 s)", eten = true },
	Koffie = { naam = "Koffie", prijs = 4, snel = 19, sec = 20, tekst = "Supersnel! (20 s)", eten = true },
	Burger = { naam = "Burger", prijs = 10, snel = 16, sprong = 8, sec = 40, tekst = "Sneller en hoger (40 s)", eten = true },
	Limonade = { naam = "Prik-limonade", prijs = 5, sprong = 11, sec = 20, tekst = "Boing! Heel hoog springen (20 s)", eten = true },
	Popcorn = { naam = "Popcorn", prijs = 3, sprong = 7, sec = 30, tekst = "Een beetje hoger springen (30 s)", eten = true },
	Sportdrank = { naam = "Sportdrank", prijs = 8, snel = 17, sec = 60, tekst = "Lang sneller lopen (60 s)", eten = true },
	Appel = { naam = "Appel", prijs = 0, snel = 14, sec = 15, tekst = "Gratis uit de koelkast", eten = true },
	Ballon = { naam = "Ballon", prijs = 20, zweef = true, sprong = 10, sec = 40, tekst = "Zweef door de lucht (40 s)", eten = false },
	Aas = { naam = "Visaas (10x)", prijs = 15, tekst = "Vissen bijten sneller en vaker zeldzaam" },
	GoudenHengel = { naam = "Gouden hengel", prijs = 750, tekst = "Groter vangvak en meer zeldzame vissen. Voor altijd!" },
}

-- Wat verkoopt elke winkel? (sleutels uit Config: House, Kiosk, Bakery, ...)
Uitjes.Winkel = {
	Kiosk = { "Ijsje", "Ballon", "Aas" },
	Bakery = { "Broodje", "Donut" },
	Shop = { "Donut", "Koffie" },
	Supermarket = { "Aas", "Broodje", "Ijsje", "Popcorn" },
	Mall = { "GoudenHengel", "Ballon", "Ijsje", "Aas" },
	Cafe = { "Koffie", "Ijsje", "Donut" },
	Bar = { "Limonade", "Burger" },
	Restaurant = { "Burger", "Limonade" },
	FastFood = { "Burger", "Ijsje", "Limonade" },
	Cinema = { "Popcorn", "Limonade" },
	Gym = { "Sportdrank" },
}

-- Plekken in elk dal --------------------------------------------------------------------
local DAL, MIDDEN = Landschap.DAL, Landschap.MIDDEN

function Uitjes.DalVan(pos: Vector3): (number, number)
	return (Landschap.Dal(pos.X / CS)), (Landschap.Dal(pos.Z / CS))
end

-- De visplek: een houten steiger het meer in, met een viskraam op het eind.
-- Geeft: start (wereld, op de oever), richting (het meer in), lengte van het looppad,
-- midden van het platform, en welke water-vakjes eronder liggen.
local visCache = {}
function Uitjes.Visplek(i: number, j: number)
	local key = i .. "," .. j
	if visCache[key] then
		return visCache[key]
	end
	local mu, mv = Landschap.MeerMidden(i, j)
	local cu, cv = i * DAL + MIDDEN, j * DAL + MIDDEN
	local dx, dz = cu - mu, cv - mv
	local len = math.sqrt(dx * dx + dz * dz)
	dx, dz = dx / len, dz / len
	-- Van het midden van het meer naar de stad lopen tot de oever
	local t = 0
	while t < 20 and Landschap.Soort(math.floor(mu + dx * t), math.floor(mv + dz * t)) == "water" do
		t += 0.05
	end
	local oever = Vector3.new((mu + dx * t) * CS, 0, (mv + dz * t) * CS)
	local richting = Vector3.new(-dx, 0, -dz) -- het meer in
	local diepte = t * CS -- hoe ver het water doorloopt tot het midden
	local PD, PB = 12, 14 -- platform diep en breed
	local loop = math.clamp(diepte - PD - 10, 4, 14)
	local start = oever - richting * 1.5 -- een klein stukje op de oever
	local cf = CFrame.lookAt(start, start + richting)
	local platform = cf * CFrame.new(0, 0, -(1.5 + loop + PD / 2))
	-- Welke vakjes liggen onder de steiger? Alleen water-vakjes worden gereserveerd (geen bruggen erdoor).
	local cellen = {}
	local function markeer(lc: CFrame, b: number, d: number)
		for a = -b / 2, b / 2, 1 do
			for c = -d / 2, d / 2, 1 do
				local p = (lc * CFrame.new(a, 0, c)).Position
				local gx, gz = math.floor(p.X / CS), math.floor(p.Z / CS)
				if Landschap.Soort(gx, gz) == "water" then
					cellen[gx .. "," .. gz] = true
				end
			end
		end
	end
	markeer(cf * CFrame.new(0, 0, -(1.5 + loop) / 2), 4, 1.5 + loop)
	markeer(platform, PB, PD)
	local r = {
		start = start,
		richting = richting,
		cf = cf, -- op het begin van de steiger, kijkend het meer in
		loop = loop,
		platform = platform, -- midden van het platform
		PD = PD,
		PB = PB,
		cellen = cellen,
		meer = Vector3.new(mu * CS, Landschap.WaterY, mv * CS),
	}
	visCache[key] = r
	return r
end

-- De ziplijn: een houten toren op de heuvel achter het meer, met een kabel tot boven het water.
local zipCache = {}
function Uitjes.Ziplijn(i: number, j: number)
	local key = i .. "," .. j
	if zipCache[key] then
		return zipCache[key]
	end
	local mu, mv = Landschap.MeerMidden(i, j)
	local cu, cv = i * DAL + MIDDEN, j * DAL + MIDDEN
	local dx, dz = mu - cu, mv - cv -- van de stad af
	local len = math.sqrt(dx * dx + dz * dz)
	dx, dz = dx / len, dz / len
	local t = 0
	while t < 40 and Landschap.Soort(math.floor(mu + dx * t), math.floor(mv + dz * t)) ~= "heuvel" do
		t += 0.5
	end
	t += 2.5
	local bu, bv = mu + dx * t, mv + dz * t
	local grond = Landschap.Hoogte(bu, bv)
	local voet = Vector3.new(bu * CS, grond, bv * CS)
	-- Eindpunt: boven het meer, een stukje voor het midden (aan de kant van de toren)
	local eu, ev = mu + dx * 1.5, mv + dz * 1.5
	local eind = Vector3.new(eu * CS, Landschap.WaterY + 5, ev * CS)
	-- Hoe hoog moet de toren zijn zodat de kabel overal ruim boven de grond hangt?
	local hoog = 16
	for _ = 1, 20 do
		local top = voet + Vector3.new(0, hoog, 0)
		local ok = true
		for s = 0, 1, 0.025 do
			local p = top:Lerp(eind, s)
			local u, v = p.X / CS, p.Z / CS
			local g = 0
			local soort = Landschap.Soort(math.floor(u), math.floor(v))
			if soort == "heuvel" then
				g = Landschap.Hoogte(u, v) + 3 -- bomen
			elseif soort == "water" then
				g = Landschap.WaterY
			end
			if p.Y - 5 < g then
				ok = false
				break
			end
		end
		if ok then
			break
		end
		hoog += 3
	end
	local r = {
		voet = voet,
		top = voet + Vector3.new(0, hoog, 0),
		hoog = hoog,
		eind = eind,
	}
	zipCache[key] = r
	return r
end

-- Gouden sterren om te zoeken: 15 per dal. Op de heuvels, in het water, op de toren.
Uitjes.SterWacht = 600 -- na 10 minuten komt een gepakte ster terug
Uitjes.SterBonus = 100 -- alle 15 sterren van een dal gevonden
local sterCache = {}
function Uitjes.Sterren(i: number, j: number)
	local key = i .. "," .. j
	if sterCache[key] then
		return sterCache[key]
	end
	local lijst = {}
	local cu, cv = i * DAL + MIDDEN, j * DAL + MIDDEN
	-- 9 op de heuvels rondom, telkens op een andere hoek
	local n = 0
	local poging = 0
	while n < 9 and poging < 200 do
		poging += 1
		local hoek = (n / 9 + hash(i * 7 + poging, j * 3) * 0.08) * math.pi * 2
		local afstand = 42 + hash(i + poging, j - poging) * 5
		local u = cu + math.cos(hoek) * afstand
		local v = cv + math.sin(hoek) * afstand
		if Landschap.Soort(math.floor(u), math.floor(v)) == "heuvel" then
			local h = Landschap.Hoogte(u, v)
			if h > 2 and h < 40 then
				n += 1
				table.insert(lijst, { pos = Vector3.new(u * CS, h + 3, v * CS), waarde = 15 + math.floor(h / 2) })
			end
		end
	end
	-- 2 boven het meer
	local mu, mv, r = Landschap.MeerMidden(i, j)
	for s = 1, 2 do
		local hoek = s * 2.4 + hash(i, j) * 3
		local u, v = mu + math.cos(hoek) * r * 0.45, mv + math.sin(hoek) * r * 0.45
		table.insert(lijst, { pos = Vector3.new(u * CS, Landschap.WaterY + 1.2, v * CS), waarde = 12 })
	end
	-- 2 in de rivier: loop dwars door het dal en zoek het water
	for s = 1, 2 do
		local v = cv + (s == 1 and -22 or 18)
		for u = cu + 5, cu + 38, 0.25 do
			if Landschap.Soort(math.floor(u), math.floor(v)) == "water" then
				table.insert(lijst, { pos = Vector3.new((u + 1) * CS, Landschap.WaterY + 1.2, v * CS), waarde = 12 })
				break
			end
		end
	end
	-- 1 bovenop de ziplijntoren en 1 op het eind van de steiger
	local zip = Uitjes.Ziplijn(i, j)
	table.insert(lijst, { pos = zip.top + Vector3.new(0, 4, 0), waarde = 25 })
	local vis = Uitjes.Visplek(i, j)
	table.insert(lijst, { pos = (vis.platform * CFrame.new(-4, 3, -vis.PD / 2 + 2)).Position, waarde = 10 })
	-- Te weinig plekken gevonden? Vul aan met extra plekken op de heuvels.
	poging = 0
	while #lijst < 15 and poging < 300 do
		poging += 1
		local hoek = hash(poging * 3.1 + i, j * 1.7) * math.pi * 2
		local u = cu + math.cos(hoek) * 44
		local v = cv + math.sin(hoek) * 44
		if Landschap.Soort(math.floor(u), math.floor(v)) == "heuvel" then
			local h = Landschap.Hoogte(u, v)
			table.insert(lijst, { pos = Vector3.new(u * CS, h + 3, v * CS), waarde = 15 })
		end
	end
	sterCache[key] = lijst
	return lijst
end

-- Vakjes onder de steiger: daar kun je geen brug bouwen.
Landschap.Gereserveerd = function(gx: number, gz: number): string?
	if Landschap.Soort(gx, gz) ~= "water" then
		return nil
	end
	local i, j = Landschap.Dal(gx + 0.5), Landschap.Dal(gz + 0.5)
	if Uitjes.Visplek(i, j).cellen[gx .. "," .. gz] then
		return "Hier ligt de visplek"
	end
	return nil
end

-- Hoe een vis eruitziet --------------------------------------------------------------
-- Geeft een Model van ongeveer 'lengte' studs lang, met de kop naar +X.
local function deel(model: Model, naam: string, size: Vector3, cf: CFrame, kleur: Color3, mat: Enum.Material?, vorm: string?)
	local p = Instance.new("Part")
	p.Name = naam
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = kleur
	p.Material = mat or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if vorm == "bol" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	elseif vorm == "cil" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Parent = model
	return p
end

function Uitjes.MaakVis(id: string, lengte: number?): Model
	local v = Uitjes.ById[id] or Uitjes.Vissen[1]
	local L = lengte or 2
	local s = L / 2 -- alles hieronder is gemaakt voor een vis van 2 studs
	local model = Instance.new("Model")
	model.Name = v.naam
	local mat = v.neon and M.Neon or (v.glans and M.Foil or M.SmoothPlastic)
	local c1, c2 = v.kleur, v.kleur2
	local function P(naam, sx, sy, sz, x, y, z, kleur, m, vorm, rot)
		local cf = CFrame.new(x * s, y * s, z * s)
		if rot then
			cf *= rot
		end
		return deel(model, naam, Vector3.new(sx * s, sy * s, sz * s), cf, kleur, m, vorm)
	end
	local function ogen(x, y, z, g)
		for _, kant in { -1, 1 } do
			P("Oogwit", g, g, g * 0.5, x, y, kant * z, Color3.new(1, 1, 1), M.SmoothPlastic, "bol")
			P("Pupil", g * 0.5, g * 0.5, g * 0.3, x + g * 0.12, y, kant * (z + g * 0.15), Color3.new(0.05, 0.05, 0.1), M.SmoothPlastic, "bol")
		end
	end
	local function staart(x, h, kleur)
		-- Twee platte ovaaltjes in een V vormen de staart
		P("Staart", 0.75, h * 0.45, 0.1, x - 0.15, h * 0.28, 0, kleur, mat, "bol", CFrame.Angles(0, 0, math.rad(-38)))
		P("Staart", 0.75, h * 0.45, 0.1, x - 0.15, -h * 0.28, 0, kleur, mat, "bol", CFrame.Angles(0, 0, math.rad(38)))
	end
	local function vin(x, y, b, h, kleur)
		P("Vin", b, h, 0.08, x, y, 0, kleur, mat, "bol", CFrame.Angles(0, 0, math.rad(-12)))
	end
	local function mond(x, y)
		P("Mond", 0.12, 0.08, 0.3, x, y, 0, Color3.fromRGB(60, 30, 40))
	end

	local vorm = v.vorm
	if vorm == "laars" then
		P("Schacht", 0.7, 1.4, 0.7, -0.3, 0.3, 0, c1, M.Fabric)
		P("Voet", 1.4, 0.6, 0.7, 0.05, -0.4, 0, c1, M.Fabric)
		P("Zool", 1.5, 0.15, 0.75, 0.05, -0.75, 0, c2)
		P("Wier", 0.1, 0.8, 0.1, -0.4, 1.2, 0.2, Color3.fromRGB(80, 170, 70), M.Grass)
	elseif vorm == "blik" then
		P("Blik", 1.2, 0.7, 0.7, 0, 0, 0, c1, M.SmoothPlastic, "cil")
		P("Rand", 0.08, 0.72, 0.72, 0.6, 0, 0, c2, M.Metal, "cil")
		P("Rand", 0.08, 0.72, 0.72, -0.6, 0, 0, c2, M.Metal, "cil")
		P("Band", 0.4, 0.74, 0.74, 0, 0, 0, Color3.new(1, 1, 1), M.SmoothPlastic, "cil")
	elseif vorm == "kist" then
		P("Kist", 1.4, 0.8, 0.9, 0, -0.1, 0, c1, M.Wood)
		P("Deksel", 1.45, 0.4, 0.95, 0, 0.45, 0, c1:Lerp(Color3.new(0, 0, 0), 0.15), M.Wood)
		P("Band", 0.15, 1.3, 0.97, -0.45, 0.05, 0, c2, M.Metal)
		P("Band", 0.15, 1.3, 0.97, 0.45, 0.05, 0, c2, M.Metal)
		P("Slot", 0.25, 0.3, 0.1, 0, 0.2, -0.5, c2, M.Metal)
		for a = -1, 1 do
			P("Munt", 0.05, 0.3, 0.3, a * 0.35, 0.75, 0, c2, M.Neon, "cil", CFrame.Angles(0, math.rad(90), math.rad(20 * a)))
		end
	elseif vorm == "rond" then
		P("Lijf", 1.6, 1.2, 0.6, 0, 0, 0, c1, mat, "bol")
		P("Buik", 1.0, 0.6, 0.62, 0.15, -0.25, 0, c2, mat, "bol")
		staart(-0.95, 0.7, c2)
		vin(0, 0.55, 0.7, 0.4, c2)
		ogen(0.5, 0.15, 0.22, 0.32)
		mond(0.8, -0.1)
	elseif vorm == "slank" or vorm == "streep" then
		P("Lijf", 1.9, 0.75, 0.5, 0, 0, 0, c1, mat, "bol")
		P("Buik", 1.5, 0.35, 0.52, 0.05, -0.18, 0, c2:Lerp(Color3.new(1, 1, 1), vorm == "streep" and 0.6 or 0), mat, "bol")
		if vorm == "streep" then
			P("Streep", 1.6, 0.2, 0.54, 0, 0.02, 0, c2, M.SmoothPlastic, "bol")
		end
		staart(-1.1, 0.6, c1:Lerp(c2, 0.4))
		vin(0, 0.38, 0.6, 0.35, c2)
		ogen(0.62, 0.1, 0.19, 0.26)
		mond(0.93, -0.08)
	elseif vorm == "dik" then
		P("Lijf", 1.8, 1.05, 0.75, 0, 0, 0, c1, mat, "bol")
		P("Buik", 1.3, 0.5, 0.77, 0.1, -0.25, 0, c2, mat, "bol")
		staart(-1.05, 0.75, c1:Lerp(c2, 0.3))
		vin(-0.05, 0.55, 0.8, 0.45, c1:Lerp(c2, 0.3))
		ogen(0.58, 0.15, 0.27, 0.3)
		P("Lip", 0.15, 0.2, 0.3, 0.9, -0.05, 0, c2, M.SmoothPlastic, "bol")
	elseif vorm == "stekels" then
		P("Lijf", 1.6, 0.7, 0.45, 0, 0, 0, c1, mat, "bol")
		P("Buik", 1.0, 0.3, 0.47, 0.1, -0.18, 0, c2, mat, "bol")
		for a = -2, 2 do
			P("Stekel", 0.07, 0.35, 0.07, a * 0.22, 0.45, 0, Color3.fromRGB(240, 240, 220), M.SmoothPlastic, nil, CFrame.Angles(0, 0, math.rad(-20)))
		end
		staart(-0.95, 0.5, c1)
		ogen(0.52, 0.1, 0.17, 0.25)
		mond(0.8, -0.05)
	elseif vorm == "lang" then
		P("Lijf", 2.4, 0.6, 0.5, 0, 0, 0, c1, mat, "bol")
		P("Buik", 2.0, 0.28, 0.52, 0.05, -0.15, 0, c2, mat, "bol")
		for a = -3, 3 do
			P("Vlek", 0.18, 0.18, 0.53, a * 0.28, 0.08, 0, c2, M.SmoothPlastic, "bol")
		end
		staart(-1.35, 0.6, c1)
		vin(-0.6, 0.3, 0.4, 0.35, c1)
		ogen(0.75, 0.12, 0.17, 0.22)
		-- tanden!
		for a = 0, 2 do
			P("Tand", 0.06, 0.1, 0.06, 1.0 + a * 0.08, -0.08, 0.1, Color3.new(1, 1, 1))
		end
		P("Bek", 0.45, 0.25, 0.3, 1.1, -0.02, 0, c1, mat, "bol")
	elseif vorm == "paling" then
		for a = 0, 5 do
			local x = 1.1 - a * 0.42
			P("Lijf", 0.55, 0.32, 0.3, x, math.sin(a * 1.1) * 0.12, 0, c1:Lerp(c2, a % 2 * 0.15), mat, "bol")
		end
		ogen(1.2, 0.06, 0.1, 0.16)
		vin(-0.4, 0.2, 1.6, 0.15, c2)
	elseif vorm == "bol" then
		P("Lijf", 1.4, 1.4, 1.4, 0, 0, 0, c1, mat, "bol")
		for a = 0, 9 do
			local h = a / 10 * math.pi * 2
			P("Stekel", 0.12, 0.3, 0.12, math.cos(h) * 0.68, math.sin(h) * 0.68, 0, c2, M.SmoothPlastic, nil, CFrame.Angles(0, 0, h - math.pi / 2))
		end
		staart(-0.8, 0.5, c2)
		ogen(0.45, 0.25, 0.45, 0.38)
		P("Mond", 0.12, 0.15, 0.15, 0.7, -0.2, 0, Color3.fromRGB(230, 120, 120), M.SmoothPlastic, "bol")
	elseif vorm == "snor" or vorm == "koning" then
		P("Lijf", 2.2, 1.0, 0.85, 0, 0, 0, c1, mat, "bol")
		P("Buik", 1.7, 0.45, 0.87, 0.1, -0.27, 0, c2, mat, "bol")
		staart(-1.25, 0.8, c1)
		vin(-0.1, 0.5, 0.9, 0.4, c1)
		ogen(0.65, 0.18, 0.3, 0.3)
		P("Mond", 0.12, 0.1, 0.5, 1.07, -0.12, 0, Color3.fromRGB(50, 30, 40))
		-- snorharen
		for _, kant in { -1, 1 } do
			P("Snor", 0.9, 0.06, 0.06, 1.3, -0.15, kant * 0.25, Color3.fromRGB(40, 35, 40), M.SmoothPlastic, nil, CFrame.Angles(0, kant * math.rad(30), math.rad(-15)))
		end
		if vorm == "koning" then
			local goud = Color3.fromRGB(255, 205, 40)
			P("Kroon", 0.25, 0.6, 0.6, 0.15, 0.6, 0, goud, M.Foil, "cil", CFrame.Angles(0, 0, math.rad(90)))
			for a = 0, 4 do
				local h = a / 5 * math.pi * 2
				P("Punt", 0.1, 0.25, 0.1, 0.15 + math.cos(h) * 0.26, 0.95, math.sin(h) * 0.26, goud, M.Foil)
			end
			P("Juweel", 0.15, 0.15, 0.15, 0.15, 0.62, -0.3, Color3.fromRGB(230, 40, 60), M.Neon, "bol")
		end
	end
	if v.neon then
		local licht = Instance.new("PointLight")
		licht.Color = c1
		licht.Range = 8
		licht.Brightness = 2
		licht.Parent = model:FindFirstChild("Lijf") or model:GetChildren()[1]
	end
	model.PrimaryPart = model:FindFirstChild("Lijf") or model:FindFirstChildWhichIsA("BasePart")
	return model
end

-- Een vrolijk poppetje (verkoper, visser). Even groot als een speler (ongeveer 3 studs).
-- cf = waar het poppetje staat (voeten op de grond, kijkt naar -Z). o: shirt, broek, hoed, schort
function Uitjes.MaakPoppetje(cf: CFrame, o, parent: Instance): Model
	o = o or {}
	local model = Instance.new("Model")
	model.Name = o.naam or "Poppetje"
	local GEEL = Color3.fromRGB(255, 217, 15)
	local function P(naam, sx, sy, sz, x, y, z, kleur, vorm, mat)
		return deel(model, naam, Vector3.new(sx, sy, sz), cf * CFrame.new(x, y, z), kleur, mat, vorm)
	end
	local broek = o.broek or Color3.fromRGB(60, 90, 160)
	local shirt = o.shirt or Color3.fromRGB(240, 240, 240)
	for _, k in { -1, 1 } do
		P("Been", 0.42, 0.95, 0.42, k * 0.24, 0.55, 0, broek)
		P("Schoen", 0.46, 0.22, 0.6, k * 0.24, 0.11, -0.06, Color3.fromRGB(60, 45, 40))
		P("Arm", 0.32, 0.9, 0.32, k * 0.72, 1.5, 0, GEEL)
		P("Mouw", 0.36, 0.4, 0.36, k * 0.72, 1.78, 0, shirt)
	end
	P("Romp", 1.1, 1.0, 0.6, 0, 1.5, 0, shirt)
	if o.schort then
		P("Schort", 0.9, 1.1, 0.05, 0, 1.25, -0.32, o.schort)
	end
	P("Hoofd", 0.9, 0.95, 0.85, 0, 2.45, 0, GEEL, "bol")
	for _, k in { -1, 1 } do
		P("Oog", 0.34, 0.34, 0.2, k * 0.17, 2.58, -0.38, Color3.new(1, 1, 1), "bol")
		P("Pupil", 0.1, 0.1, 0.06, k * 0.17, 2.58, -0.49, Color3.new(0.05, 0.05, 0.1), "bol")
	end
	P("Neus", 0.16, 0.16, 0.2, 0, 2.43, -0.45, GEEL, "bol")
	P("Mond", 0.34, 0.06, 0.06, 0, 2.25, -0.4, Color3.fromRGB(90, 40, 40))
	if o.hoed == "visser" then
		P("Hoed", 0.3, 0.95, 0.95, 0, 2.95, 0, Color3.fromRGB(110, 140, 90), "cil", M.Fabric).CFrame = cf * CFrame.new(0, 2.95, 0) * CFrame.Angles(0, 0, math.rad(90))
		P("Rand", 0.08, 1.4, 1.4, 0, 2.82, 0, Color3.fromRGB(110, 140, 90), "cil", M.Fabric).CFrame = cf * CFrame.new(0, 2.82, 0) * CFrame.Angles(0, 0, math.rad(90))
	elseif o.hoed == "koks" then
		P("Muts", 0.7, 0.6, 0.7, 0, 3.1, 0, Color3.new(1, 1, 1), "bol")
		P("Band", 0.75, 0.2, 0.75, 0, 2.85, 0, Color3.new(1, 1, 1))
	elseif o.hoed == "pet" then
		P("Pet", 0.92, 0.3, 0.92, 0, 2.85, 0, o.petKleur or Color3.fromRGB(220, 60, 60), "bol")
		P("Klep", 0.6, 0.08, 0.4, 0, 2.8, -0.5, o.petKleur or Color3.fromRGB(220, 60, 60))
	else
		P("Haar", 0.92, 0.4, 0.88, 0, 2.8, 0.05, o.haar or Color3.fromRGB(90, 60, 40), "bol")
	end
	model.Parent = parent
	return model
end

return Uitjes
]==])

put("ModuleScript", "Interieur", shared, [==[
-- Interieur: hoe het er binnen in een gebouw uitziet.
--
-- Als je door een voordeur loopt, bouwt je eigen computer (de client) hoog in de lucht een kamer
-- met meubels, en zet je daar neer. Elk gebouwtype heeft een eigen inrichting (THEMA hieronder):
-- huizen hebben een bank, tv, keuken en bed; winkels een toonbank met verkoper; de bioscoop een
-- groot scherm, enzovoort. Dezelfde deur geeft altijd dezelfde kamer.
--
-- Afspraken:
--   * De kamer staat met het midden van de vloer op 'origin'. De deur zit in de voorwand (-Z).
--   * Meubels krijgen een plek 'at' (CFrame op de vloer). De voorkant van een meubel is -Z.
--   * Maten zijn voor de kleine spelers (ongeveer 3 studs lang).
--   * Interieur.Bouw geeft een lijst 'acties' terug (zitten, winkelen, tv aan...).
--     De client maakt daar knoppen (ProximityPrompts) voor.

local Uitjes = require(script.Parent:WaitForChild("Uitjes"))

local Interieur = {}

local M = Enum.Material
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local WIT = rgb(255, 255, 255)
local ZWART = rgb(20, 20, 25)
local HOUT = rgb(165, 115, 70)
local HOUT_DONKER = rgb(110, 75, 45)
local I = CFrame.new()

local function donker(c: Color3, f: number?): Color3
	return c:Lerp(ZWART, f or 0.25)
end
local function licht(c: Color3, f: number?): Color3
	return c:Lerp(WIT, f or 0.35)
end

-- Kamer -------------------------------------------------------------------------------------
local Kamer = {}
Kamer.__index = Kamer

function Kamer.new(origin: CFrame, B: number, D: number, H: number, parent: Instance, rng: Random)
	return setmetatable({
		origin = origin,
		B = B,
		D = D,
		H = H,
		parent = parent,
		rng = rng,
		acties = {},
	}, Kamer)
end

-- Basis: een Part op plek cf (in kamer-coordinaten)
function Kamer:deel(naam: string, size: Vector3, cf: CFrame, kleur: Color3, mat: Enum.Material?, vorm: string?, botst: boolean?): BasePart
	local p = Instance.new("Part")
	p.Name = naam
	p.Anchored = true
	p.CastShadow = false
	p.CanTouch = false
	p.CanCollide = botst ~= false
	p.Size = size
	p.CFrame = self.origin * cf
	p.Color = kleur
	p.Material = mat or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if vorm == "bol" then
		p.Shape = Enum.PartType.Ball
	elseif vorm == "cil" then
		p.Shape = Enum.PartType.Cylinder
	elseif vorm == "ei" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	p.Parent = self.parent
	return p
end

-- Blok met de onderkant op y0
function Kamer:b(at: CFrame, naam: string, sx: number, sy: number, sz: number, x: number, y0: number, z: number, kleur: Color3, mat: Enum.Material?, botst: boolean?): BasePart
	return self:deel(naam, Vector3.new(sx, sy, sz), at * CFrame.new(x, y0 + sy / 2, z), kleur, mat, nil, botst)
end

-- Staande cilinder met de onderkant op y0
function Kamer:c(at: CFrame, naam: string, hoog: number, dia: number, x: number, y0: number, z: number, kleur: Color3, mat: Enum.Material?, botst: boolean?): BasePart
	return self:deel(naam, Vector3.new(hoog, dia, dia), at * CFrame.new(x, y0 + hoog / 2, z) * CFrame.Angles(0, 0, math.pi / 2), kleur, mat, "cil", botst)
end

-- Bol of ei (midden op y)
function Kamer:o(at: CFrame, naam: string, sx: number, sy: number, sz: number, x: number, y: number, z: number, kleur: Color3, mat: Enum.Material?, botst: boolean?): BasePart
	local rond = sx == sy and sy == sz
	return self:deel(naam, Vector3.new(sx, sy, sz), at * CFrame.new(x, y, z), kleur, mat, rond and "bol" or "ei", botst)
end

function Kamer:actie(part: BasePart, soort: string, extra: { [string]: any }?)
	local a = extra or {}
	a.part = part
	a.soort = soort
	table.insert(self.acties, a)
	return a
end

-- Tekst op de voorkant (-Z) van een Part
local function zetTekst(part: BasePart, tekst: string, kleur: Color3, face: Enum.NormalId?, font: Enum.Font?)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face or Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 50
	sg.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.Name = "Tekst"
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Text = tekst
	l.TextScaled = true
	l.TextWrapped = true
	l.Font = font or Enum.Font.FredokaOne
	l.TextColor3 = kleur
	l.Parent = sg
	sg.Parent = part
	return l
end
Interieur.ZetTekst = zetTekst

function Kamer:bord(at: CFrame, tekst: string, b: number, h: number, x: number, y: number, z: number, achter: Color3, kleur: Color3, mat: Enum.Material?)
	local p = self:deel("Bord", Vector3.new(b, h, 0.12), at * CFrame.new(x, y, z), achter, mat, nil, false)
	zetTekst(p, tekst, kleur)
	return p
end

-- Plek op een muur: kant "A" (achter), "L" (links), "R" (rechts), "V" (voor).
-- pos = plek langs de muur, y = hoogte. -Z van de CFrame wijst de kamer in.
function Kamer:muur(kant: string, pos: number, y: number?): CFrame
	local B, D = self.B, self.D
	y = y or 0
	if kant == "A" then
		return CFrame.new(pos, y, D / 2)
	elseif kant == "L" then
		return CFrame.new(-B / 2, y, pos) * CFrame.Angles(0, -math.pi / 2, 0)
	elseif kant == "R" then
		return CFrame.new(B / 2, y, pos) * CFrame.Angles(0, math.pi / 2, 0)
	end
	return CFrame.new(pos, y, -D / 2) * CFrame.Angles(0, math.pi, 0)
end

-- Vloer, muren, plafond, voordeur (open, met daglicht) en deurmat.
function Kamer:schil(muurKleur: Color3, vloerKleur: Color3, vloerMat: Enum.Material?, o)
	o = o or {}
	local B, D, H = self.B, self.D, self.H
	self:b(I, "Vloer", B + 0.8, 0.4, D + 0.8, 0, -0.4, 0, vloerKleur, vloerMat or M.WoodPlanks)
	self:b(I, "Plafond", B + 0.8, 0.4, D + 0.8, 0, H, 0, o.plafond or rgb(250, 248, 240))
	self:b(I, "Muur", B + 0.8, H, 0.4, 0, 0, D / 2 + 0.2, muurKleur, o.muurMat)
	self:b(I, "Muur", 0.4, H, D, -B / 2 - 0.2, 0, 0, muurKleur, o.muurMat)
	self:b(I, "Muur", 0.4, H, D, B / 2 + 0.2, 0, 0, muurKleur, o.muurMat)
	local DB, DH = 2.2, 3.8 -- deuropening
	local zij = (B + 0.8 - DB) / 2
	self:b(I, "Muur", zij, H, 0.4, -B / 2 - 0.4 + zij / 2, 0, -D / 2 - 0.2, muurKleur, o.muurMat)
	self:b(I, "Muur", zij, H, 0.4, B / 2 + 0.4 - zij / 2, 0, -D / 2 - 0.2, muurKleur, o.muurMat)
	self:b(I, "Muur", DB, H - DH, 0.4, 0, DH, -D / 2 - 0.2, muurKleur, o.muurMat)
	-- lambrisering / plint onderaan de muren
	local plint = o.plint or donker(muurKleur, 0.3)
	local ph = o.lambris and 1.3 or 0.35
	self:b(I, "Plint", B, ph, 0.12, 0, 0, D / 2 - 0.06, plint, nil, false)
	self:b(I, "Plint", 0.12, ph, D, -B / 2 + 0.06, 0, 0, plint, nil, false)
	self:b(I, "Plint", 0.12, ph, D, B / 2 - 0.06, 0, 0, plint, nil, false)
	-- deurkozijn en daglicht buiten
	local kozijn = o.kozijn or WIT
	self:b(I, "Kozijn", 0.3, DH, 0.6, -DB / 2 - 0.15, 0, -D / 2 - 0.1, kozijn)
	self:b(I, "Kozijn", 0.3, DH, 0.6, DB / 2 + 0.15, 0, -D / 2 - 0.1, kozijn)
	self:b(I, "Kozijn", DB + 0.6, 0.3, 0.6, 0, DH, -D / 2 - 0.1, kozijn)
	-- het daglicht botst niet: je loopt de deuropening in en dan sta je buiten
	local buiten = self:b(I, "Buiten", DB, DH, 0.1, 0, 0, -D / 2 - 0.45, rgb(255, 250, 225), M.Neon, false)
	local stop = self:b(I, "BuitenStop", DB + 0.6, DH, 0.3, 0, 0, -D / 2 - 1.8, rgb(255, 250, 225), nil, true)
	stop.Transparency = 1
	self.uitgangPart = buiten
	-- de deur staat open tegen de muur
	self:b(CFrame.new(-DB / 2 - 0.1, 0, -D / 2 + 0.95) * CFrame.Angles(0, math.pi / 2, 0), "Deur", 1.7, 3.5, 0.2, 0, 0, 0, o.deur or HOUT, M.Wood, false)
	local mat = self:b(I, "Deurmat", 2.4, 0.06, 1.4, 0, 0, -D / 2 + 1, rgb(160, 110, 60), M.Fabric, false)
	zetTekst(mat, "WELKOM", rgb(255, 230, 160), Enum.NormalId.Top)
	-- bordje "Uitgang" boven de deur
	local uit = self:deel("Uitgangbord", Vector3.new(1.6, 0.5, 0.1), CFrame.new(0, DH + 0.6, -D / 2 + 0.06) * CFrame.Angles(0, math.pi, 0), rgb(40, 170, 80), M.Neon, nil, false)
	zetTekst(uit, "UITGANG", WIT)
	-- plafondlampen
	local nx = math.max(1, math.floor(B / 12))
	local nz = math.max(1, math.floor(D / 12))
	for a = 1, nx do
		for c = 1, nz do
			self:plafondlamp(-B / 2 + (a - 0.5) * B / nx, -D / 2 + (c - 0.5) * D / nz, o.lampKleur)
		end
	end
end

function Kamer:plafondlamp(x: number, z: number, kleur: Color3?)
	local lamp = self:c(I, "Lamp", 0.2, 1.6, x, self.H - 0.2, z, kleur or rgb(255, 245, 215), M.Neon, false)
	local l = Instance.new("PointLight")
	l.Range = 20
	l.Brightness = 0.9
	l.Color = kleur or rgb(255, 235, 200)
	l.Parent = lamp
end

-- Raam met uitzicht (felblauwe lucht), roeden en gordijnen
function Kamer:raam(kant: string, pos: number, y: number, b: number, h: number, gordijn: Color3?)
	local at = self:muur(kant, pos, 0)
	self:b(at, "Kozijn", b + 0.4, h + 0.4, 0.15, 0, y - 0.2, -0.05, WIT, nil, false)
	self:b(at, "Lucht", b, h, 0.1, 0, y, -0.12, rgb(165, 215, 255), M.Neon, false)
	self:b(at, "Roede", 0.15, h, 0.12, 0, y, -0.2, WIT, nil, false)
	self:b(at, "Roede", b, 0.15, 0.12, 0, y + h * 0.55, -0.2, WIT, nil, false)
	self:b(at, "Vensterbank", b + 0.6, 0.15, 0.5, 0, y - 0.25, -0.3, WIT, nil, false)
	if gordijn then
		for _, s in { -1, 1 } do
			self:b(at, "Gordijn", 0.7, h + 0.8, 0.12, s * (b / 2 + 0.25), y - 0.3, -0.35, gordijn, M.Fabric, false)
		end
		self:b(at, "Roe", b + 2.2, 0.1, 0.1, 0, y + h + 0.5, -0.4, HOUT_DONKER, nil, false)
	end
end

-- Schilderij: een zonnig landschapje of vrolijke vlakken
function Kamer:schilderij(kant: string, pos: number, y: number, b: number, h: number)
	local at = self:muur(kant, pos, 0)
	local rng = self.rng
	self:b(at, "Lijst", b + 0.3, h + 0.3, 0.12, 0, y - 0.15, -0.06, rgb(200, 160, 60), M.Wood, false)
	if rng:NextNumber() < 0.6 then
		self:b(at, "Doek", b, h, 0.05, 0, y, -0.13, rgb(150, 210, 255), nil, false)
		self:o(at, "Heuvel", b * 0.9, h * 0.7, 0.05, -b * 0.2, y + 0.05, -0.15, rgb(110, 190, 90), nil, false)
		self:o(at, "Heuvel", b * 0.8, h * 0.5, 0.05, b * 0.25, y + 0.02, -0.16, rgb(90, 170, 80), nil, false)
		self:o(at, "Zon", h * 0.3, h * 0.3, 0.05, b * 0.3, y + h * 0.75, -0.15, rgb(255, 215, 60), M.Neon, false)
		self:b(at, "Lijst", b + 0.3, 0.3, 0.14, 0, y - 0.25, -0.07, rgb(200, 160, 60), M.Wood, false)
	else
		local kleuren = { rgb(240, 90, 80), rgb(255, 210, 60), rgb(80, 150, 230), rgb(120, 200, 120), rgb(200, 120, 220) }
		self:b(at, "Doek", b, h, 0.05, 0, y, -0.13, rgb(250, 245, 235), nil, false)
		for a = 1, 3 do
			local kl = kleuren[rng:NextInteger(1, #kleuren)]
			local w = b * rng:NextNumber(0.2, 0.45)
			local hh = h * rng:NextNumber(0.25, 0.6)
			self:b(at, "Vlak", w, hh, 0.05, rng:NextNumber(-b / 2 + w / 2, b / 2 - w / 2), y + rng:NextNumber(0.05, h - hh - 0.05), -0.15 - a * 0.005, kl, nil, false)
		end
	end
end

-- Meubels ------------------------------------------------------------------------------------
function Kamer:zit(part: BasePart, at: CFrame, x: number, y: number, z: number, tekst: string?)
	return self:actie(part, "zit", { cf = self.origin * at * CFrame.new(x, y, z), tekst = tekst })
end

function Kamer:bank(at: CFrame, kleur: Color3, breed: number?)
	local b = breed or 3.6
	self:b(at, "Voet", b, 0.3, 1.3, 0, 0, 0, HOUT_DONKER)
	local zitting = self:b(at, "Zitting", b, 0.55, 1.4, 0, 0.3, 0, kleur, M.Fabric)
	self:b(at, "Rug", b, 1.25, 0.45, 0, 0.55, 0.55, donker(kleur, 0.12), M.Fabric)
	for _, s in { -1, 1 } do
		self:b(at, "Leuning", 0.45, 0.8, 1.5, s * (b / 2 + 0.2), 0.3, 0, donker(kleur, 0.12), M.Fabric)
	end
	local n = b > 2.5 and 2 or 1
	for a = 1, n do
		local x = n == 1 and 0 or (a == 1 and -b / 4 or b / 4)
		self:b(at, "Kussen", b / n - 0.15, 0.22, 1.05, x, 0.85, -0.1, licht(kleur, 0.15), M.Fabric, false)
		self:zit(zitting, at, x, 1.07, -0.1)
	end
	self:o(at, "Sierkussen", 0.6, 0.6, 0.25, -b / 2 + 0.45, 1.35, 0.22, rgb(255, 210, 80), M.Fabric, false)
end

function Kamer:stoel(at: CFrame, kleur: Color3)
	local zitting = self:b(at, "Zitting", 0.95, 0.15, 0.95, 0, 0.75, 0, kleur, M.Wood)
	for _, x in { -0.38, 0.38 } do
		for _, z in { -0.38, 0.38 } do
			self:b(at, "Poot", 0.12, 0.75, 0.12, x, 0, z, donker(kleur), M.Wood, false)
		end
	end
	self:b(at, "Leuning", 0.95, 1.0, 0.12, 0, 0.9, 0.42, kleur, M.Wood)
	self:zit(zitting, at, 0, 0.9, 0)
end

function Kamer:kruk(at: CFrame, kleur: Color3)
	self:c(at, "Poot", 1.1, 0.2, 0, 0, 0, rgb(170, 170, 180), M.Metal, false)
	self:c(at, "Voet", 0.1, 0.8, 0, 0, 0, rgb(170, 170, 180), M.Metal, false)
	local zitting = self:c(at, "Zitting", 0.25, 0.9, 0, 1.1, 0, kleur, M.Fabric)
	self:zit(zitting, at, 0, 1.35, 0)
end

function Kamer:tafel(at: CFrame, b: number, d: number, kleur: Color3, rond: boolean?, hoog: number?)
	local h = hoog or 1.35
	local blad
	if rond then
		blad = self:c(at, "Tafelblad", 0.15, b, 0, h, 0, kleur, M.Wood)
		self:c(at, "Poot", h, 0.25, 0, 0, 0, donker(kleur), M.Wood)
		self:c(at, "Voet", 0.1, b * 0.5, 0, 0, 0, donker(kleur), M.Wood)
	else
		blad = self:b(at, "Tafelblad", b, 0.15, d, 0, h, 0, kleur, M.Wood)
		for _, x in { -b / 2 + 0.2, b / 2 - 0.2 } do
			for _, z in { -d / 2 + 0.2, d / 2 - 0.2 } do
				self:b(at, "Poot", 0.18, h, 0.18, x, 0, z, donker(kleur), M.Wood)
			end
		end
	end
	return blad
end

-- Tafel met stoelen eromheen (n = 2 of 4)
function Kamer:eethoek(at: CFrame, kleur: Color3, stoelKleur: Color3, n: number, rond: boolean?)
	self:tafel(at, rond and 2 or 2.4, 1.6, kleur, rond)
	local plekken = { { 0, -1.35, 0 }, { 0, 1.35, math.pi }, { -1.6, 0, -math.pi / 2 }, { 1.6, 0, math.pi / 2 } }
	for a = 1, n do
		local p = plekken[a]
		-- de stoel kijkt naar de tafel
		self:stoel(at * CFrame.new(p[1], 0, p[2]) * CFrame.Angles(0, p[3] + math.pi, 0), stoelKleur)
	end
end

function Kamer:kleed(at: CFrame, b: number, d: number, kleur: Color3)
	self:b(at, "Kleed", b, 0.05, d, 0, 0, 0, kleur, M.Fabric, false)
	self:b(at, "Kleedrand", b - 0.6, 0.06, d - 0.6, 0, 0, 0, licht(kleur, 0.3), M.Fabric, false)
	self:b(at, "Kleedmidden", b - 1.0, 0.07, d - 1.0, 0, 0, 0, kleur, M.Fabric, false)
end

function Kamer:plant(at: CFrame, s: number?)
	s = s or 1
	self:c(at, "Pot", 0.75 * s, 0.8 * s, 0, 0, 0, rgb(205, 110, 70), M.SmoothPlastic)
	local groen = { rgb(80, 170, 70), rgb(60, 150, 60), rgb(100, 190, 80) }
	self:o(at, "Blad", 1.0 * s, 1.1 * s, 1.0 * s, 0, 1.25 * s, 0, groen[1], M.Grass, false)
	self:o(at, "Blad", 0.8 * s, 0.9 * s, 0.8 * s, 0.3 * s, 1.75 * s, 0.1 * s, groen[2], M.Grass, false)
	self:o(at, "Blad", 0.7 * s, 0.8 * s, 0.7 * s, -0.25 * s, 1.9 * s, -0.1 * s, groen[3], M.Grass, false)
end

function Kamer:lamp(at: CFrame, kap: Color3?)
	self:c(at, "Voet", 0.12, 0.7, 0, 0, 0, rgb(60, 60, 70), M.Metal)
	self:c(at, "Paal", 2.6, 0.12, 0, 0.1, 0, rgb(60, 60, 70), M.Metal, false)
	local k = self:c(at, "Kap", 0.7, 1.0, 0, 2.5, 0, kap or rgb(255, 235, 190), M.Fabric, false)
	local l = Instance.new("PointLight")
	l.Range = 12
	l.Brightness = 1
	l.Color = rgb(255, 220, 160)
	l.Parent = k
end

function Kamer:boekenkast(at: CFrame, b: number, h: number, kleur: Color3?)
	local rng = self.rng
	local hout = kleur or HOUT
	self:b(at, "Kast", b, h, 0.15, 0, 0, 0.45, donker(hout, 0.15), M.Wood)
	self:b(at, "Zijkant", 0.15, h, 1.0, -b / 2, 0, 0, hout, M.Wood)
	self:b(at, "Zijkant", 0.15, h, 1.0, b / 2, 0, 0, hout, M.Wood)
	local boekKleuren = { rgb(200, 60, 60), rgb(60, 110, 200), rgb(240, 190, 60), rgb(70, 160, 90), rgb(150, 80, 170), rgb(240, 130, 60), rgb(230, 230, 220) }
	local planken = math.floor(h / 0.95)
	for p = 0, planken do
		local y = p * (h - 0.12) / planken
		self:b(at, "Plank", b, 0.12, 1.0, 0, y, 0, hout, M.Wood)
		if p < planken then
			local x = -b / 2 + 0.15
			while x < b / 2 - 0.4 do
				local w = b >= 4 and rng:NextNumber(0.3, 0.6) or rng:NextNumber(0.14, 0.28)
				local bh = rng:NextNumber(0.5, 0.72)
				if rng:NextNumber() < 0.88 then
					self:b(at, "Boek", w, bh, 0.7, x + w / 2, y + 0.12, 0.05, boekKleuren[rng:NextInteger(1, #boekKleuren)], nil, false)
				end
				x += w + 0.02
			end
		end
	end
end

function Kamer:tv(at: CFrame)
	self:b(at, "Tvkast", 3.4, 0.85, 1.0, 0, 0, 0, HOUT_DONKER, M.Wood)
	self:b(at, "Tvvoet", 0.6, 0.35, 0.4, 0, 0.85, 0.1, ZWART)
	self:b(at, "Tvrand", 3.0, 1.75, 0.18, 0, 1.15, 0.15, ZWART)
	local scherm = self:b(at, "Scherm", 2.8, 1.55, 0.06, 0, 1.25, 0.04, rgb(25, 30, 60), M.SmoothPlastic, false)
	self:actie(scherm, "tv")
	return scherm
end

function Kamer:bed(at: CFrame, kleur: Color3)
	self:b(at, "Bedframe", 2.3, 0.5, 3.8, 0, 0, 0, HOUT, M.Wood)
	self:b(at, "Hoofdeinde", 2.3, 1.7, 0.25, 0, 0, 1.95, HOUT_DONKER, M.Wood)
	local matras = self:b(at, "Matras", 2.1, 0.35, 3.6, 0, 0.5, 0, WIT, M.Fabric)
	self:b(at, "Deken", 2.18, 0.14, 2.5, 0, 0.82, -0.55, kleur, M.Fabric, false)
	self:b(at, "Omslag", 2.18, 0.16, 0.35, 0, 0.83, 0.75, licht(kleur, 0.5), M.Fabric, false)
	self:o(at, "Kussen", 1.5, 0.35, 0.7, 0, 1.0, 1.4, WIT, M.Fabric, false)
	self:zit(matras, at, 0, 0.95, 0.2, "Ga liggen")
end

function Kamer:koelkast(at: CFrame, kleur: Color3?)
	local k = self:b(at, "Koelkast", 1.4, 3.4, 1.2, 0, 0, 0, kleur or rgb(240, 245, 250))
	self:b(at, "Naad", 1.42, 0.06, 1.22, 0, 2.2, 0, rgb(180, 185, 190), nil, false)
	self:b(at, "Handvat", 0.1, 0.8, 0.12, 0.5, 2.5, -0.65, rgb(170, 170, 175), M.Metal, false)
	self:b(at, "Handvat", 0.1, 1.0, 0.12, 0.5, 0.9, -0.65, rgb(170, 170, 175), M.Metal, false)
	local magneten = { rgb(255, 80, 80), rgb(80, 180, 255), rgb(255, 210, 60) }
	for a, kl in magneten do
		self:o(at, "Magneet", 0.2, 0.2, 0.08, -0.3 + a * 0.15, 2.7 - a * 0.25, -0.62, kl, nil, false)
	end
	self:b(at, "Tekening", 0.5, 0.6, 0.04, -0.15, 1.2, -0.62, rgb(255, 250, 230), nil, false)
	self:actie(k, "koelkast")
end

function Kamer:keuken(at: CFrame, b: number, kastKleur: Color3)
	self:b(at, "Keukenkast", b, 1.45, 1.2, 0, 0, 0, kastKleur)
	self:b(at, "Aanrecht", b + 0.1, 0.12, 1.3, 0, 1.45, -0.02, rgb(70, 70, 80), M.Granite)
	for x = -b / 2 + 0.75, b / 2 - 0.5, 1.5 do
		self:b(at, "Knopje", 0.25, 0.08, 0.08, x, 1.15, -0.62, rgb(200, 200, 205), M.Metal, false)
	end
	-- fornuis links
	local fx = -b / 2 + 0.9
	self:b(at, "Kookplaat", 1.2, 0.05, 1.0, fx, 1.57, -0.05, ZWART, nil, false)
	for _, p in { { -0.28, -0.25 }, { 0.28, -0.25 }, { -0.28, 0.22 }, { 0.28, 0.22 } } do
		self:c(at, "Pit", 0.06, 0.35, fx + p[1], 1.6, -0.05 + p[2], rgb(200, 60, 40), M.Neon, false)
	end
	self:b(at, "Oven", 1.1, 0.8, 0.06, fx, 0.3, -0.62, rgb(40, 40, 50), M.Glass, false)
	-- pan met soep
	self:c(at, "Pan", 0.4, 0.6, fx + 0.28, 1.62, -0.25, rgb(180, 180, 190), M.Metal, false)
	-- gootsteen rechts
	local gx = b / 2 - 1.1
	self:b(at, "Gootsteen", 1.0, 0.06, 0.7, gx, 1.56, -0.05, rgb(190, 195, 200), M.Metal, false)
	self:c(at, "Kraan", 0.6, 0.12, gx, 1.57, 0.4, rgb(190, 195, 200), M.Metal, false)
	self:b(at, "Kraantuit", 0.12, 0.1, 0.45, gx, 2.1, 0.22, rgb(190, 195, 200), M.Metal, false)
	-- kastjes boven
	self:b(at, "Bovenkast", b, 1.0, 0.65, 0, 2.7, 0.27, kastKleur)
	-- fruitschaal
	self:c(at, "Schaal", 0.15, 0.8, 0, 1.57, 0, WIT, nil, false)
	for a, kl in { rgb(230, 50, 50), rgb(255, 200, 40), rgb(120, 200, 60) } do
		self:o(at, "Fruit", 0.25, 0.25, 0.25, -0.18 + a * 0.12, 1.82, (a % 2) * 0.1 - 0.05, kl, nil, false)
	end
end

-- Toonbank met kassa en een verkoper erachter. items = lijst uit Uitjes.Winkel
function Kamer:toonbank(at: CFrame, b: number, kleur: Color3, items: { string }?, naam: string?, verkoper)
	local tb = self:b(at, "Toonbank", b, 1.6, 1.1, 0, 0, 0, kleur, M.Wood)
	self:b(at, "Blad", b + 0.2, 0.15, 1.3, 0, 1.6, 0, licht(kleur, 0.5), M.Marble)
	self:b(at, "Kassa", 0.9, 0.5, 0.7, b / 2 - 0.8, 1.75, 0, rgb(60, 60, 70))
	self:b(at, "Kassascherm", 0.6, 0.4, 0.08, b / 2 - 0.8, 2.25, 0.2, rgb(90, 230, 140), M.Neon, false)
	self:b(at, "Bel", 0.3, 0.12, 0.3, -b / 2 + 0.5, 1.75, -0.2, rgb(230, 190, 60), M.Metal, false)
	if verkoper ~= false then
		Uitjes.MaakPoppetje(self.origin * at * CFrame.new(0, 0, 1.3), verkoper or {}, self.parent)
	end
	if items then
		self:actie(tb, "winkel", { items = items, naam = naam or "Winkel" })
	end
	return tb
end

-- Schap vol producten. soort = "dozen", "flessen", "fruit", "brood", "snoep"
function Kamer:schap(at: CFrame, b: number, soort: string?, kleur: Color3?)
	local rng = self.rng
	local hout = kleur or rgb(235, 235, 240)
	self:b(at, "Achterwand", b, 3.0, 0.15, 0, 0, 0.5, hout)
	for _, x in { -b / 2, b / 2 } do
		self:b(at, "Zijkant", 0.12, 3.0, 1.1, x, 0, 0, hout)
	end
	local kleuren = { rgb(230, 70, 70), rgb(70, 140, 230), rgb(250, 200, 50), rgb(90, 190, 100), rgb(240, 130, 60), rgb(200, 110, 210), WIT }
	for laag = 0, 2 do
		local y = 0.3 + laag * 0.95
		self:b(at, "Plank", b, 0.1, 1.0, 0, y - 0.1, 0, hout)
		local x = -b / 2 + 0.35
		while x < b / 2 - 0.3 do
			local kl = kleuren[rng:NextInteger(1, #kleuren)]
			if soort == "flessen" then
				self:c(at, "Fles", 0.6, 0.28, x, y, 0, kl, M.Glass, false)
				if b <= 6 then
					self:c(at, "Dop", 0.12, 0.14, x, y + 0.6, 0, WIT, nil, false)
				end
				x += b > 6 and 0.5 or 0.38
			elseif soort == "fruit" then
				for r = 0, 1 do
					self:o(at, "Fruit", 0.3, 0.3, 0.3, x, y + 0.15, -0.25 + r * 0.35, kl, nil, false)
				end
				x += 0.33
			elseif soort == "brood" then
				self:o(at, "Brood", 0.7, 0.35, 0.4, x + 0.1, y + 0.17, 0, rgb(205, 145, 75), nil, false)
				x += 0.8
			elseif soort == "snoep" then
				if b <= 6 then
					self:c(at, "Pot", 0.55, 0.45, x, y, 0, rgb(220, 235, 245), M.Glass, false)
				end
				self:o(at, "Snoep", 0.35, 0.3, 0.35, x, y + 0.2, 0, kl, M.Neon, false)
				x += b > 6 and 0.6 or 0.55
			elseif b > 6 then
				-- lang schap: hele rijtjes dozen in een keer (scheelt veel onderdelen)
				local w = rng:NextNumber(0.9, 1.8)
				local h = rng:NextNumber(0.45, 0.75)
				self:b(at, "Dozen", w, h, 0.6, x + w / 2 - 0.19, y, 0, kl, nil, false)
				x += w + 0.06
			else
				local h = rng:NextNumber(0.45, 0.75)
				self:b(at, "Doos", 0.38, h, 0.6, x, y, 0, kl, nil, false)
				self:b(at, "Etiket", 0.3, h * 0.35, 0.02, x, y + h * 0.4, -0.31, WIT, nil, false)
				x += 0.44
			end
		end
	end
end

-- Toonbank met glazen vitrine (bakker, donutwinkel, ijs)
function Kamer:vitrine(at: CFrame, b: number, kleur: Color3, soort: string)
	local rng = self.rng
	self:b(at, "Vitrinekast", b, 1.0, 1.2, 0, 0, 0, kleur, M.Wood)
	self:b(at, "Vitrine", b, 0.9, 1.1, 0, 1.0, 0, rgb(210, 235, 250), M.Glass, false).Transparency = 0.6
	self:b(at, "Vitrineblad", b + 0.1, 0.1, 1.2, 0, 1.9, 0, WIT, nil, false)
	for x = -b / 2 + 0.45, b / 2 - 0.4, 0.75 do
		if soort == "donut" then
			local kl = ({ rgb(255, 130, 190), rgb(120, 70, 40), rgb(255, 240, 200), rgb(130, 200, 255) })[rng:NextInteger(1, 4)]
			self:c(at, "Donut", 0.2, 0.6, x, 1.02, -0.1, rgb(220, 170, 100), nil, false)
			self:c(at, "Glazuur", 0.08, 0.55, x, 1.2, -0.1, kl, nil, false)
			self:c(at, "Gat", 0.1, 0.2, x, 1.22, -0.1, rgb(120, 80, 50), nil, false)
		elseif soort == "ijs" then
			local kl = ({ rgb(255, 160, 200), rgb(160, 230, 200), rgb(255, 240, 170), rgb(140, 90, 60) })[rng:NextInteger(1, 4)]
			self:b(at, "Bak", 0.65, 0.3, 0.8, x, 1.0, -0.05, rgb(200, 200, 210), M.Metal, false)
			self:o(at, "Ijs", 0.55, 0.3, 0.7, x, 1.3, -0.05, kl, nil, false)
		elseif soort == "taart" then
			self:c(at, "Taart", 0.35, 0.65, x, 1.02, -0.1, rgb(255, 230, 240), nil, false)
			self:c(at, "Laag", 0.08, 0.67, x, 1.2, -0.1, rgb(240, 120, 160), nil, false)
			self:o(at, "Kers", 0.15, 0.15, 0.15, x, 1.45, -0.1, rgb(220, 30, 50), nil, false)
		else
			self:o(at, "Brood", 0.65, 0.32, 0.4, x, 1.17, -0.1, rgb(205, 145, 75), nil, false)
		end
	end
end

-- Thema's per gebouwtype ----------------------------------------------------------------
local THEMA = {}

local function woning(k, kleur: Color3, groot: boolean, hoog: boolean)
	local B, D = k.B, k.D
	local rng = k.rng
	local behang = licht(kleur, 0.55)
	k:schil(behang, rgb(185, 130, 85), M.WoodPlanks, { lambris = rng:NextNumber() < 0.5 })
	local stof = ({ rgb(90, 140, 210), rgb(220, 90, 90), rgb(110, 180, 110), rgb(240, 170, 60), rgb(160, 110, 200) })[rng:NextInteger(1, 5)]
	-- woonkamer links achter: tv tegen de achtermuur, bank ervoor
	local lx = -B / 4
	k:kleed(CFrame.new(lx, 0, D / 2 - 6), 7, 6, donker(stof, 0.1))
	k:tv(CFrame.new(lx, 0, D / 2 - 0.7))
	k:bank(CFrame.new(lx, 0, D / 2 - 8) * CFrame.Angles(0, math.pi, 0), stof)
	k:tafel(CFrame.new(lx, 0, D / 2 - 5), 2.4, 1.2, HOUT, false, 0.7)
	k:o(CFrame.new(lx + 0.5, 0, D / 2 - 5), "Kopje", 0.3, 0.25, 0.3, 0, 0.97, 0, WIT, nil, false)
	k:lamp(CFrame.new(lx - 4.2, 0, D / 2 - 8.5))
	k:plant(CFrame.new(-B / 2 + 1, 0, D / 2 - 1))
	-- keuken rechts achter
	k:keuken(CFrame.new(B / 4 - 0.5, 0, D / 2 - 0.7), math.min(8, B / 2 - 3), ({ WIT, rgb(150, 200, 230), rgb(250, 230, 160), rgb(180, 220, 170) })[rng:NextInteger(1, 4)])
	k:koelkast(CFrame.new(B / 2 - 1, 0, D / 2 - 0.7))
	k:eethoek(CFrame.new(B / 4, 0, D / 2 - 6), HOUT, rgb(230, 230, 230):Lerp(stof, 0.3), 4)
	-- slaaphoek links voor
	k:bed(CFrame.new(-B / 2 + 1.6, 0, -D / 2 + 5) * CFrame.Angles(0, math.pi / 2, 0), stof)
	k:b(CFrame.new(-B / 2 + 0.9, 0, -D / 2 + 2.3), "Nachtkastje", 1.0, 0.9, 1.0, 0, 0, 0, HOUT)
	k:c(CFrame.new(-B / 2 + 0.9, 0, -D / 2 + 2.3), "Wekker", 0.35, 0.4, 0, 0.9, 0, rgb(230, 70, 70), nil, false)
	-- boekenkast rechts voor
	k:boekenkast(CFrame.new(B / 2 - 0.7, 0, -D / 2 + 4) * CFrame.Angles(0, math.pi / 2, 0), 3, 3.6)
	k:plant(CFrame.new(B / 2 - 1, 0, -D / 2 + 1.3), 0.8)
	-- ramen en schilderijen
	local gordijn = ({ rgb(220, 80, 80), rgb(90, 140, 210), rgb(240, 200, 80), rgb(120, 190, 120) })[rng:NextInteger(1, 4)]
	k:raam("L", D / 2 - 6, 2.2, 3, 2.4, gordijn)
	k:raam("R", 0, 2.2, 3, 2.4, gordijn)
	k:raam("L", -2, 2.2, 3, 2.4, gordijn)
	k:schilderij("A", 0, 3.6, 2.4, 1.8)
	k:schilderij("R", D / 2 - 6, 3.8, 1.6, 1.2)
	if groot then
		-- aquarium met vissen uit het meer!
		local at = CFrame.new(-B / 4 + 2, 0, -D / 2 + 3) * CFrame.Angles(0, math.pi, 0)
		k:b(at, "Aquariumkast", 3.6, 1.2, 1.4, 0, 0, 0, HOUT_DONKER, M.Wood)
		local bak = k:b(at, "Aquarium", 3.4, 1.8, 1.2, 0, 1.2, 0, rgb(80, 180, 240), M.Glass, false)
		bak.Transparency = 0.55
		k:b(at, "Zand", 3.3, 0.15, 1.1, 0, 1.22, 0, rgb(240, 220, 160), M.Sand, false)
		for a, id in { "Zonnebaars", "Goudkarper", "Bliek" } do
			local vis = Uitjes.MaakVis(id, 0.7)
			vis:PivotTo(k.origin * at * CFrame.new(-1 + (a - 1), 1.9 + (a % 2) * 0.4, 0) * CFrame.Angles(0, a % 2 == 0 and math.pi or 0, 0))
			vis.Parent = k.parent
		end
		k:actie(bak, "tekst", { knop = "Kijk naar de vissen", teksten = { "Blub blub! De Gouden Karper zwaait naar je.", "Het Zonnebaarsje doet een rondje. Wat een kunstje!", "De vissen vinden jou ook interessant." } })
		-- piano
		local pat = CFrame.new(B / 4, 0, -D / 2 + 3) * CFrame.Angles(0, math.pi, 0)
		local piano = k:b(pat, "Piano", 3.0, 2.0, 1.0, 0, 0, 0.2, ZWART)
		k:b(pat, "Toetsen", 2.8, 0.1, 0.5, 0, 1.25, -0.45, WIT, nil, false)
		for x = -1.3, 1.3, 0.35 do
			k:b(pat, "Zwart", 0.12, 0.08, 0.3, x, 1.33, -0.35, ZWART, nil, false)
		end
		k:actie(piano, "piano")
	end
	if hoog then
		k:bord(k:muur("A", B / 4 - 0.5), "Uitzicht vanaf de " .. rng:NextInteger(4, 30) .. "e verdieping!", 4, 0.6, 0, 4.4, -0.1, rgb(255, 250, 230), rgb(80, 80, 120))
	end
end

THEMA.House = function(k, d)
	woning(k, d.kleur, false, false)
end
THEMA.Bungalow = THEMA.House
THEMA.Townhouse = THEMA.House
THEMA.Villa = function(k, d)
	woning(k, d.kleur, true, false)
end
THEMA.Apartment = function(k, d)
	woning(k, d.kleur, false, true)
end
THEMA.Tower = function(k, d)
	woning(k, d.kleur, true, true)
end

-- Winkels ----------------------------------------------------------------------------------
local function winkelSchil(k, kleur: Color3, vloer: Color3?)
	k:schil(licht(kleur, 0.6), vloer or rgb(235, 230, 220), M.Marble, { plint = donker(kleur, 0.2) })
end

THEMA.Kiosk = function(k, d)
	local B, D = k.B, k.D
	winkelSchil(k, d.kleur)
	k:toonbank(CFrame.new(0, 0, D / 2 - 2.5), 5, d.kleur, Uitjes.Winkel.Kiosk, "Kiosk", { naam = "Kioskjuf Kim", shirt = rgb(255, 140, 60), haar = rgb(200, 80, 40) })
	k:schap(CFrame.new(-B / 2 + 0.8, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0), D - 6, "snoep")
	k:vitrine(CFrame.new(B / 2 - 1.2, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), 4, rgb(120, 200, 240), "ijs")
	k:bord(k:muur("A", 0), "KIOSK", 4, 1, 0, 4.6, -0.1, d.kleur, WIT)
	-- krantenrek
	local at = CFrame.new(B / 2 - 1.2, 0, -D / 2 + 2.5) * CFrame.Angles(0, math.pi / 2, 0)
	k:b(at, "Rek", 2, 2.4, 0.6, 0, 0, 0.2, rgb(90, 90, 100), M.Metal)
	for a = 0, 2 do
		local krant = k:b(at, "Krant", 1.6, 0.55, 0.06, 0, 0.5 + a * 0.7, -0.15, rgb(245, 245, 235), nil, false)
		zetTekst(krant, ({ "LOADEN NIEUWS", "VIS GEVANGEN!", "STERREN GEZIEN" })[a + 1], rgb(40, 40, 60), Enum.NormalId.Front, Enum.Font.Arial)
	end
end

THEMA.Bakery = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(255, 240, 215), rgb(200, 140, 90), M.WoodPlanks, { lambris = true, plint = rgb(170, 110, 70) })
	k:vitrine(CFrame.new(-1.5, 0, D / 2 - 3.5), 6, rgb(170, 110, 70), "brood")
	k:vitrine(CFrame.new(-1.5 - 6, 0, D / 2 - 3.5), 3, rgb(170, 110, 70), "taart")
	k:toonbank(CFrame.new(B / 2 - 4, 0, D / 2 - 3.5), 3.5, rgb(170, 110, 70), Uitjes.Winkel.Bakery, "Bakkerij", { naam = "Bakker Bram", shirt = WIT, schort = rgb(240, 240, 240), hoed = "koks" })
	k:schap(CFrame.new(0, 0, D / 2 - 0.8), B - 4, "brood", rgb(190, 140, 90))
	k:bord(k:muur("A", 0), "VERS GEBAKKEN", 5, 0.8, 0, 4.8, -0.1, rgb(170, 110, 70), rgb(255, 230, 160))
	k:eethoek(CFrame.new(-B / 4, 0, -D / 2 + 4), HOUT, rgb(230, 180, 120), 2, true)
	k:eethoek(CFrame.new(B / 4, 0, -D / 2 + 4), HOUT, rgb(230, 180, 120), 2, true)
	k:raam("L", 0, 2, 3, 2.2, rgb(240, 200, 120))
end

THEMA.Shop = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(255, 205, 225), rgb(255, 250, 250), M.Marble, { plint = rgb(220, 100, 150) })
	k:vitrine(CFrame.new(-2, 0, D / 2 - 3.5), 6, rgb(220, 100, 150), "donut")
	k:toonbank(CFrame.new(B / 2 - 3.5, 0, D / 2 - 3.5), 3.5, rgb(220, 100, 150), Uitjes.Winkel.Shop, "Donutwinkel", { naam = "Donut-Dien", shirt = rgb(255, 130, 190), hoed = "pet", petKleur = rgb(255, 130, 190) })
	-- reuzendonut aan de muur
	local at = k:muur("A", 0, 0)
	k:deel("Reuzedonut", Vector3.new(0.6, 3.2, 3.2), at * CFrame.new(-4, 5.2, -0.4) * CFrame.Angles(0, math.pi / 2, 0), rgb(220, 170, 100), nil, "cil", false)
	k:deel("Glazuur", Vector3.new(0.3, 2.9, 2.9), at * CFrame.new(-4, 5.2, -0.65) * CFrame.Angles(0, math.pi / 2, 0), rgb(255, 120, 180), nil, "cil", false)
	k:deel("Gat", Vector3.new(0.4, 1.0, 1.0), at * CFrame.new(-4, 5.2, -0.7) * CFrame.Angles(0, math.pi / 2, 0), licht(rgb(255, 205, 225), 0.6), nil, "cil", false)
	k:bord(at, "DONUTS!", 4, 1, 3, 5.2, -0.1, rgb(220, 100, 150), WIT)
	for _, x in { -B / 2 + 3.5, -3.5, 3.5, B / 2 - 3.5 } do
		k:tafel(CFrame.new(x, 0, -D / 2 + 4), 1.6, 1.6, rgb(255, 255, 255), true)
		k:kruk(CFrame.new(x - 1.3, 0, -D / 2 + 4), rgb(255, 130, 190))
		k:kruk(CFrame.new(x + 1.3, 0, -D / 2 + 4), rgb(130, 200, 255))
	end
end

THEMA.Supermarket = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(245, 245, 240), rgb(230, 235, 235), M.Marble, { plint = rgb(70, 160, 90), lampKleur = rgb(240, 250, 255) })
	-- vier gangpaden met schappen
	local soorten = { "dozen", "flessen", "dozen", "snoep" }
	for a = 1, 4 do
		local x = -B / 2 + a * B / 5
		k:schap(CFrame.new(x - 0.6, 0, 2) * CFrame.Angles(0, math.pi / 2, 0), D - 12, soorten[a])
		k:schap(CFrame.new(x + 0.6, 0, 2) * CFrame.Angles(0, -math.pi / 2, 0), D - 12, soorten[(a % 4) + 1])
		k:bord(CFrame.new(x, 0, 2 - (D - 12) / 2 - 0.3), "GANG " .. a, 2, 0.6, 0, 4.2, 0, rgb(70, 160, 90), WIT)
	end
	-- koelvakken achterin
	for x = -B / 2 + 2, B / 2 - 2, 3 do
		local at = CFrame.new(x, 0, D / 2 - 0.9)
		k:b(at, "Koelvak", 2.9, 3.4, 1.4, 0, 0, 0, rgb(200, 210, 220), M.Metal)
		k:b(at, "Koelglas", 2.6, 2.6, 0.08, 0, 0.5, -0.72, rgb(150, 220, 255), M.Neon, false).Transparency = 0.4
	end
	-- fruitkraam
	k:schap(CFrame.new(-B / 2 + 4, 0, -D / 2 + 6), 5, "fruit", rgb(170, 120, 70))
	-- kassa's voorin
	k:toonbank(CFrame.new(B / 4, 0, -D / 2 + 5) * CFrame.Angles(0, math.pi / 2, 0), 4, rgb(70, 160, 90), Uitjes.Winkel.Supermarket, "Supermarkt", { naam = "Kassier Kees", shirt = rgb(70, 160, 90), hoed = "pet", petKleur = rgb(70, 160, 90) })
	k:toonbank(CFrame.new(B / 4 + 5, 0, -D / 2 + 5) * CFrame.Angles(0, math.pi / 2, 0), 4, rgb(70, 160, 90), nil, nil, { naam = "Kassier Karin", shirt = rgb(70, 160, 90), haar = rgb(240, 200, 80) })
	-- winkelkarretjes
	for a = 0, 2 do
		local at = CFrame.new(-2 + a * 0.5, 0, -D / 2 + 2.2)
		k:b(at, "Karretje", 1.2, 1.0, 1.6, 0, 0.6, 0, rgb(200, 200, 210), M.DiamondPlate, false)
		k:b(at, "Duwstang", 1.2, 0.12, 0.12, 0, 1.8, 0.85, rgb(220, 60, 60), nil, false)
	end
	k:bord(k:muur("A", 0), "VERS & VOORDELIG", 8, 1.2, 0, 5.2, -0.1, rgb(70, 160, 90), WIT)
end

THEMA.Mall = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(245, 240, 250), rgb(225, 225, 235), M.Marble, { plint = rgb(150, 140, 170) })
	-- fontein in het midden
	local at = CFrame.new(0, 0, 1)
	k:c(at, "Bassin", 0.9, 7, 0, 0, 0, rgb(230, 225, 215), M.Marble)
	k:c(at, "Water", 0.1, 6.4, 0, 0.85, 0, rgb(90, 190, 250), M.Glass, false)
	k:c(at, "Zuil", 2.5, 0.8, 0, 0.9, 0, rgb(230, 225, 215), M.Marble)
	k:c(at, "Schaal", 0.3, 2.4, 0, 3.2, 0, rgb(230, 225, 215), M.Marble)
	k:o(at, "Straal", 0.6, 1.6, 0.6, 0, 4.2, 0, rgb(160, 220, 255), M.Neon, false).Transparency = 0.3
	k:actie(k:c(at, "Muntjes", 0.05, 6, 0, 0.9, 0, rgb(90, 190, 250), M.Glass, false), "tekst", { knop = "Gooi een muntje", teksten = { "Plons! Je mag een wens doen.", "Je wens: de Koning Snoeshaan vangen!", "Het muntje glinstert op de bodem." } })
	-- winkelpuien langs de muren
	local winkels = {
		{ "SPEELGOED", rgb(240, 90, 80) },
		{ "SCHOENEN", rgb(80, 150, 230) },
		{ "KLEDING", rgb(200, 110, 210) },
		{ "SNOEP", rgb(255, 170, 60) },
	}
	for a, w in winkels do
		local kant = a <= 2 and "L" or "R"
		local pos = (a % 2 == 1) and -D / 4 or D / 4
		local m = k:muur(kant, pos, 0)
		k:b(m, "Pui", 7, 5, 0.3, 0, 0, -0.2, w[2])
		k:b(m, "Etalage", 5.5, 3, 0.1, 0, 0.6, -0.4, rgb(180, 220, 250), M.Glass, false).Transparency = 0.2
		k:bord(m, w[1], 5, 1, 0, 4.4, -0.45, WIT, w[2])
	end
	-- sportwinkel met hengels en een balie
	k:toonbank(CFrame.new(0, 0, D / 2 - 3), 6, rgb(90, 170, 90), Uitjes.Winkel.Mall, "Sport & Vis", { naam = "Visgids Vera", shirt = rgb(90, 170, 90), hoed = "visser" })
	k:bord(k:muur("A", 0), "SPORT & VIS", 6, 1.1, 0, 5.4, -0.1, rgb(90, 170, 90), rgb(255, 230, 120))
	for x = -2, 2, 2 do
		local hengel = k:b(CFrame.new(x, 0, D / 2 - 0.5), "Hengel", 0.15, 4.5, 0.15, 0, 0.8, 0, rgb(255, 205, 40), M.Foil, false)
		hengel.CFrame = hengel.CFrame * CFrame.Angles(0, 0, math.rad(12))
	end
	for _, x in { -B / 2 + 5, B / 2 - 5 } do
		k:bank(CFrame.new(x, 0, 1), rgb(120, 110, 160), 3)
		k:plant(CFrame.new(x, 0, 4), 1.3)
	end
end

-- Eten en drinken ---------------------------------------------------------------------------
local function menuBord(k, at: CFrame, titel: string, items: { string }, kleur: Color3)
	local regels = { titel }
	for _, id in items do
		local it = Uitjes.Items[id]
		if it then
			table.insert(regels, it.naam .. " ... " .. it.prijs)
		end
	end
	local bord = k:b(at, "Menubord", 4, 2.6, 0.12, 0, 3.0, -0.1, rgb(40, 50, 45), nil, false)
	local l = zetTekst(bord, table.concat(regels, "\n"), kleur, Enum.NormalId.Front, Enum.Font.PermanentMarker)
	l.TextScaled = true
end

THEMA.Cafe = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(245, 225, 200), rgb(150, 100, 65), M.WoodPlanks, { lambris = true, plint = rgb(120, 80, 55), lampKleur = rgb(255, 220, 170) })
	k:toonbank(CFrame.new(B / 4, 0, D / 2 - 3), 7, rgb(120, 80, 55), Uitjes.Winkel.Cafe, "Café", { naam = "Barista Bo", shirt = rgb(60, 60, 70), schort = rgb(130, 90, 60), haar = rgb(40, 30, 25) })
	-- koffiemachine
	local at = CFrame.new(B / 4 - 2, 0, D / 2 - 3)
	k:b(at, "Koffiemachine", 1.4, 1.2, 0.8, 0, 1.75, 0.1, rgb(190, 190, 200), M.Metal, false)
	k:b(at, "Lampje", 0.2, 0.2, 0.05, 0.4, 2.6, -0.32, rgb(90, 255, 120), M.Neon, false)
	menuBord(k, k:muur("A", B / 4), "MENU", Uitjes.Winkel.Cafe, WIT)
	for a = 0, 2 do
		k:eethoek(CFrame.new(-B / 2 + 4 + a * 5, 0, -D / 2 + 4.5 + (a % 2) * 4), HOUT, rgb(90, 140, 120), 2, true)
	end
	k:bank(CFrame.new(-B / 4, 0, D / 2 - 1.2) * CFrame.Angles(0, 0, 0), rgb(160, 70, 60), 4)
	k:raam("L", 0, 2, 3.5, 2.4, rgb(160, 70, 60))
	k:plant(CFrame.new(B / 2 - 1, 0, -D / 2 + 1.3))
end

THEMA.Bar = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(120, 75, 50), rgb(90, 60, 40), M.WoodPlanks, { lambris = true, plint = rgb(60, 40, 25), lampKleur = rgb(255, 200, 130), plafond = rgb(80, 55, 40), muurMat = M.Wood })
	k:toonbank(CFrame.new(0, 0, D / 2 - 3), B - 6, rgb(80, 50, 30), Uitjes.Winkel.Bar, "Kroeg", { naam = "Waard Willem", shirt = WIT, schort = rgb(30, 30, 30), haar = rgb(150, 150, 150) })
	k:schap(CFrame.new(0, 0, D / 2 - 0.8), B - 6, "flessen", rgb(70, 45, 30))
	for x = -B / 2 + 5, B / 2 - 5, 2.4 do
		k:kruk(CFrame.new(x, 0, D / 2 - 4.6), rgb(150, 40, 40))
	end
	-- dartbord
	local m = k:muur("L", 0, 0)
	local bord = k:deel("Dartbord", Vector3.new(0.15, 1.8, 1.8), m * CFrame.new(0, 3, -0.1) * CFrame.Angles(0, math.pi / 2, 0), rgb(30, 30, 30), nil, "cil", false)
	k:deel("Ring", Vector3.new(0.17, 1.2, 1.2), m * CFrame.new(0, 3, -0.12) * CFrame.Angles(0, math.pi / 2, 0), rgb(220, 50, 50), nil, "cil", false)
	k:deel("Ring", Vector3.new(0.19, 0.7, 0.7), m * CFrame.new(0, 3, -0.14) * CFrame.Angles(0, math.pi / 2, 0), rgb(240, 230, 200), nil, "cil", false)
	k:deel("Roos", Vector3.new(0.21, 0.2, 0.2), m * CFrame.new(0, 3, -0.16) * CFrame.Angles(0, math.pi / 2, 0), rgb(40, 170, 70), nil, "cil", false)
	k:actie(bord, "dart")
	-- pooltafel
	local at = CFrame.new(B / 6, 0, -D / 2 + 5)
	local pool = k:b(at, "Pooltafel", 3.6, 1.3, 2.2, 0, 0, 0, rgb(100, 60, 35), M.Wood)
	k:b(at, "Laken", 3.2, 0.06, 1.8, 0, 1.3, 0, rgb(40, 140, 70), M.Fabric, false)
	for a, kl in { rgb(255, 255, 255), rgb(240, 200, 30), rgb(220, 40, 40), rgb(40, 80, 200), rgb(20, 20, 20) } do
		k:o(at, "Bal", 0.2, 0.2, 0.2, -1 + a * 0.35, 1.46, (a % 2) * 0.3 - 0.15, kl, nil, false)
	end
	k:actie(pool, "tekst", { knop = "Speel pool", teksten = { "Klak! Bal 3 in de hoek. Netjes!", "Mis! De witte bal rolt weg...", "Wauw, twee ballen tegelijk!" } })
	k:eethoek(CFrame.new(-B / 4, 0, -D / 2 + 4), HOUT_DONKER, rgb(150, 40, 40), 4)
	k:bord(k:muur("A", 0), "DE GOUDEN HENGEL", 6, 0.9, 0, 5.3, -0.1, rgb(60, 40, 25), rgb(255, 200, 60))
end

THEMA.Restaurant = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(250, 235, 220), rgb(140, 40, 40), M.Carpet, { lambris = true, plint = rgb(120, 40, 40), lampKleur = rgb(255, 220, 170) })
	k:toonbank(CFrame.new(B / 2 - 5, 0, D / 2 - 3), 6, rgb(240, 240, 240), Uitjes.Winkel.Restaurant, "Restaurant", { naam = "Kok Kaatje", shirt = WIT, hoed = "koks" })
	for _, x in { -B / 2 + 4, -B / 4 + 0.5, B / 4 - 0.5, B / 2 - 4 } do
		for _, z in { -D / 2 + 5, 1 } do
			local at = CFrame.new(x, 0, z)
			k:eethoek(at, WIT, rgb(150, 40, 40), 4)
			k:b(at, "Tafelkleed", 2.6, 0.05, 1.8, 0, 1.5, 0, rgb(250, 250, 250), M.Fabric, false)
			k:c(at, "Kaars", 0.5, 0.15, 0, 1.55, 0, rgb(255, 250, 230), nil, false)
			local vlam = k:o(at, "Vlam", 0.15, 0.25, 0.15, 0, 2.15, 0, rgb(255, 180, 60), M.Neon, false)
			local l = Instance.new("PointLight")
			l.Range = 6
			l.Color = rgb(255, 190, 100)
			l.Parent = vlam
			for _, z2 in { -0.55, 0.55 } do
				k:c(at, "Bord", 0.05, 0.6, 0, 1.56, z2, WIT, nil, false)
			end
		end
	end
	menuBord(k, k:muur("A", -B / 4), "VANDAAG", Uitjes.Winkel.Restaurant, rgb(255, 240, 200))
	k:raam("L", 0, 2, 3, 2.6, rgb(140, 40, 40))
	k:raam("R", 0, 2, 3, 2.6, rgb(140, 40, 40))
	k:plant(CFrame.new(-B / 2 + 1, 0, D / 2 - 1), 1.2)
end

THEMA.FastFood = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(255, 235, 150), rgb(240, 240, 240), M.Marble, { plint = rgb(220, 50, 50), lampKleur = WIT })
	k:toonbank(CFrame.new(0, 0, D / 2 - 3), 8, rgb(220, 50, 50), Uitjes.Winkel.FastFood, "Snackbar", { naam = "Frits", shirt = rgb(220, 50, 50), hoed = "pet", petKleur = rgb(255, 210, 40) })
	local menu = k:b(k:muur("A", 0), "Lichtbak", 10, 2.2, 0.2, 0, 4.2, -0.1, rgb(30, 30, 30), M.Neon, false)
	zetTekst(menu, "BURGER 10  ·  IJSJE 6  ·  PRIK 5", rgb(255, 220, 60))
	-- zitjes (banken tegenover elkaar)
	for z = -D / 2 + 4, D / 2 - 8, 5 do
		for _, x in { -B / 2 + 3, B / 2 - 3 } do
			local at = CFrame.new(x, 0, z)
			k:tafel(at, 1.6, 2.4, rgb(255, 210, 40), false)
			k:bank(at * CFrame.new(0, 0, -1.9) * CFrame.Angles(0, math.pi, 0), rgb(220, 50, 50), 2.2)
			k:bank(at * CFrame.new(0, 0, 1.9), rgb(220, 50, 50), 2.2)
		end
	end
	-- frisdrankautomaat
	local at = CFrame.new(B / 2 - 1, 0, D / 2 - 6) * CFrame.Angles(0, math.pi / 2, 0)
	k:b(at, "Automaat", 2, 3.4, 1, 0, 0, 0, rgb(40, 120, 220))
	k:b(at, "Knopjes", 1.4, 0.8, 0.05, 0, 2, -0.52, rgb(255, 255, 255), M.Neon, false)
end

-- Publieke gebouwen --------------------------------------------------------------------------
THEMA.School = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(250, 240, 200), rgb(170, 200, 230), M.SmoothPlastic, { plint = rgb(90, 140, 200) })
	local bord = k:b(k:muur("A", 0), "Schoolbord", 9, 3, 0.15, 0, 2, -0.1, rgb(40, 80, 60), nil, false)
	zetTekst(bord, "Vandaag:\nvissen tellen!\n3 + 4 = 🐟🐟🐟🐟🐟🐟🐟", WIT, Enum.NormalId.Front, Enum.Font.PermanentMarker)
	k:actie(bord, "tekst", { knop = "Lees het bord", teksten = { "Wist je dat? Bij de visplek bijten meer zeldzame vissen.", "Wist je dat? De Lichtvis zwemt alleen 's nachts.", "Wist je dat? Op de heuvels liggen gouden sterren!", "Wist je dat? Met aas bijten vissen sneller." } })
	local at = CFrame.new(-B / 2 + 4, 0, D / 2 - 4)
	k:tafel(at, 3, 1.6, HOUT)
	k:stoel(at * CFrame.new(0, 0, 1.3) * CFrame.Angles(0, math.pi, 0), rgb(200, 60, 60))
	k:o(at, "Appel", 0.3, 0.3, 0.3, 0.8, 1.65, 0, rgb(220, 40, 50), nil, false)
	k:c(at, "Wereldbol", 0.3, 0.3, -0.8, 1.5, 0, HOUT_DONKER, nil, false)
	k:o(at, "Wereldbol", 0.8, 0.8, 0.8, -0.8, 2.25, 0, rgb(80, 150, 230), nil, false)
	local kleuren = { rgb(230, 80, 80), rgb(80, 150, 230), rgb(250, 200, 60), rgb(100, 190, 100) }
	for rij = 0, 2 do
		for kol = -1, 1 do
			local pos = CFrame.new(kol * 6, 0, -D / 2 + 6.5 + rij * 4) * CFrame.Angles(0, math.pi, 0)
			k:tafel(pos, 2.2, 1.2, rgb(220, 200, 160), false, 1.2)
			k:stoel(pos * CFrame.new(0, 0, -1.1) * CFrame.Angles(0, math.pi, 0), kleuren[(rij + kol + 2) % 4 + 1])
		end
	end
	k:raam("L", -2, 2, 3, 2.4, nil)
	k:raam("L", 4, 2, 3, 2.4, nil)
	k:raam("R", 0, 2, 3, 2.4, nil)
	k:bord(k:muur("R", D / 2 - 4), "A B C D E F G", 5, 0.8, 0, 5, -0.1, WIT, rgb(220, 60, 60))
end

THEMA.Library = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(235, 220, 195), rgb(130, 90, 60), M.WoodPlanks, { lambris = true, plint = rgb(100, 70, 45), lampKleur = rgb(255, 225, 180) })
	for x = -B / 2 + 4, B / 2 - 4, 5 do
		k:boekenkast(CFrame.new(x, 0, D / 2 - 4) * CFrame.Angles(0, math.pi, 0), 4, 4.6)
		local kast = k:boekenkast(CFrame.new(x, 0, D / 2 - 5.2), 4, 4.6)
		local _ = kast
	end
	for _, kant in { "L", "R" } do
		for pos = -D / 2 + 5, D / 2 - 8, 5 do
			k:boekenkast(k:muur(kant, pos, 0) * CFrame.new(0, 0, -0.6), 4, 4.6)
		end
	end
	for _, x in { -B / 4, B / 4 } do
		local at = CFrame.new(x, 0, -D / 2 + 5)
		k:eethoek(at, HOUT, rgb(90, 120, 80), 4)
		local leeslamp = k:c(at, "Leeslamp", 0.5, 0.15, 0, 1.5, 0, rgb(60, 120, 70), M.Metal, false)
		k:o(at, "Kap", 0.6, 0.3, 0.4, 0, 2.05, 0, rgb(50, 140, 80), M.Glass, false)
		local l = Instance.new("PointLight")
		l.Range = 6
		l.Color = rgb(255, 230, 170)
		l.Parent = leeslamp
	end
	local stil = k:bord(k:muur("A", 0), "SSST! STIL!", 4, 0.8, 0, 5.3, -0.1, rgb(250, 245, 230), rgb(200, 60, 60))
	local _ = stil
	k:actie(k:b(CFrame.new(-B / 4, 0, -D / 2 + 5), "Boek", 0.8, 0.15, 0.6, 0, 1.5, 0, rgb(200, 60, 60), nil, false), "tekst", { knop = "Lees een boek", teksten = { "'De Koning van het Meer' - spannend!", "'1000 Manieren om een Laars te Vangen' - hmm.", "'Bouw je Stad in 7 Dagen' - handig!", "'Ziplijnen voor Durfals' - wiiieee!" } })
end

THEMA.Museum = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(245, 240, 230), rgb(200, 190, 180), M.Marble, { plint = rgb(150, 140, 130) })
	local function sokkel(x: number, z: number, titel: string, tekstje: string)
		local at = CFrame.new(x, 0, z)
		local s = k:b(at, "Sokkel", 1.8, 1.6, 1.8, 0, 0, 0, WIT, M.Marble)
		k:bord(at * CFrame.new(0, 0, -0.95), titel, 1.6, 0.4, 0, 1.1, 0, rgb(40, 40, 50), rgb(255, 220, 120))
		k:actie(s, "tekst", { knop = "Bekijk", teksten = { tekstje } })
		-- touwtjes eromheen
		for _, p in { { -1.6, -1.6 }, { 1.6, -1.6 } } do
			k:c(at, "Paaltje", 1.3, 0.2, p[1], 0, p[2], rgb(220, 190, 60), M.Metal, false)
		end
		k:b(at, "Touw", 3.2, 0.12, 0.12, 0, 1.1, -1.6, rgb(200, 30, 50), M.Fabric, false)
		return at
	end
	-- gouden vis
	local at = sokkel(-B / 4, 0, "KONING SNOESHAAN", "Een gouden beeld van de Koning Snoeshaan. Heeft iemand hem ooit echt gevangen?")
	local vis = Uitjes.MaakVis("Koning", 2.6)
	for _, p in vis:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Pupil" and p.Name ~= "Oogwit" then
			p.Color = rgb(255, 200, 50)
			p.Material = M.Foil
		end
	end
	vis:PivotTo(k.origin * at * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, math.pi / 2, 0))
	vis.Parent = k.parent
	-- dino-skelet
	local dat = sokkel(B / 4, 0, "DINO-BOTTEN", "Een echt dinosaurusskelet, gevonden bij het meer. Brrr!")
	for a = 0, 5 do
		k:b(dat, "Rib", 0.15, 1.0 - math.abs(a - 2.5) * 0.12, 0.8, -0.9 + a * 0.36, 2.0, 0, rgb(245, 240, 225), nil, false)
	end
	k:b(dat, "Ruggengraat", 2.6, 0.2, 0.2, 0, 2.55, 0, rgb(245, 240, 225), nil, false)
	k:o(dat, "Schedel", 0.8, 0.6, 0.5, 1.6, 2.7, 0, rgb(245, 240, 225), nil, false)
	k:b(dat, "Staart", 1.2, 0.15, 0.15, -1.8, 2.3, 0, rgb(245, 240, 225), nil, false)
	-- vaas
	local vat = sokkel(0, D / 2 - 4, "OUDE VAAS", "Deze vaas is 1000 jaar oud. Niet tegenaan stoten!")
	k:o(vat, "Vaas", 0.9, 1.3, 0.9, 0, 2.3, 0, rgb(60, 120, 200), nil, false)
	k:c(vat, "Hals", 0.5, 0.4, 0, 2.9, 0, rgb(60, 120, 200), nil, false)
	k:schilderij("L", 0, 2.6, 4, 2.8)
	k:schilderij("R", 0, 2.6, 4, 2.8)
	k:schilderij("A", -B / 4, 2.6, 3, 2.2)
	k:schilderij("A", B / 4, 2.6, 3, 2.2)
	Uitjes.MaakPoppetje(k.origin * CFrame.new(-B / 2 + 2, 0, -D / 2 + 3) * CFrame.Angles(0, -math.pi / 2, 0), { naam = "Suppoost Sam", shirt = rgb(60, 70, 110), hoed = "pet", petKleur = rgb(60, 70, 110) }, k.parent)
	k:bank(CFrame.new(-B / 4, 0, -D / 2 + 4) * CFrame.Angles(0, math.pi, 0), rgb(140, 40, 50), 3)
end

THEMA.Bank = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(240, 235, 215), rgb(60, 70, 90), M.Marble, { lambris = true, plint = rgb(120, 100, 60) })
	k:b(CFrame.new(0, 0, D / 2 - 4), "Balie", B - 6, 1.7, 1.2, 0, 0, 0, rgb(120, 90, 50), M.Wood)
	k:b(CFrame.new(0, 0, D / 2 - 4), "Glas", B - 6, 1.6, 0.1, 0, 1.8, 0, rgb(200, 230, 250), M.Glass, false).Transparency = 0.6
	for a, x in { -B / 4, B / 4 } do
		Uitjes.MaakPoppetje(k.origin * CFrame.new(x, 0, D / 2 - 2.8), { naam = "Bankier " .. a, shirt = rgb(50, 60, 90), haar = rgb(60, 40, 30) }, k.parent)
	end
	-- kluisdeur achterin
	local at = k:muur("A", 0, 0)
	local kluis = k:deel("Kluis", Vector3.new(0.6, 4, 4), at * CFrame.new(0, 2.6, -0.3) * CFrame.Angles(0, math.pi / 2, 0), rgb(150, 155, 165), M.DiamondPlate, "cil", false)
	k:deel("Wiel", Vector3.new(0.3, 1.4, 1.4), at * CFrame.new(0, 2.6, -0.7) * CFrame.Angles(0, math.pi / 2, 0), rgb(220, 190, 60), M.Metal, "cil", false)
	k:actie(kluis, "tekst", { knop = "Gluur in de kluis", teksten = { "Wauw! Stapels goud! Maar het zit op slot.", "In de kluis ligt ook een gouden hengel... die koop je in het winkelcentrum!" } })
	for a = 0, 2 do
		for c = 0, 2 - a do
			k:b(CFrame.new(-B / 2 + 3, 0, -D / 2 + 3), "Goudstaaf", 0.9, 0.4, 0.45, c * 0.95 + a * 0.47 - 1, 1.6 + a * 0.4, 0, rgb(255, 205, 40), M.Foil, false)
		end
	end
	k:b(CFrame.new(-B / 2 + 3, 0, -D / 2 + 3), "Vitrine", 3.6, 1.6, 1.2, 0, 0, 0, rgb(120, 90, 50), M.Wood)
	k:plant(CFrame.new(B / 2 - 1.5, 0, -D / 2 + 1.5), 1.2)
	k:bank(CFrame.new(B / 4, 0, -D / 2 + 3) * CFrame.Angles(0, math.pi, 0), rgb(40, 80, 60), 3)
end

THEMA.CityHall = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(240, 230, 210), rgb(200, 190, 175), M.Marble, { lambris = true, plint = rgb(150, 120, 80) })
	k:b(I, "Loper", 3, 0.06, D - 2, 0, 0, 0, rgb(200, 40, 50), M.Fabric, false)
	local at = CFrame.new(0, 0, D / 2 - 4)
	local bureau = k:b(at, "Bureau", 5, 1.5, 2, 0, 0, 0, HOUT_DONKER, M.Wood)
	k:b(at, "Bureaublad", 5.2, 0.15, 2.2, 0, 1.5, 0, rgb(60, 110, 70), M.Fabric, false)
	Uitjes.MaakPoppetje(k.origin * at * CFrame.new(0, 0, 1.8) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, math.pi, 0), { naam = "Burgemeester", shirt = rgb(40, 40, 60), haar = rgb(200, 200, 200) }, k.parent)
	k:actie(bureau, "tekst", { knop = "Praat met de burgemeester", teksten = { "Burgemeester: 'Goed bezig! Deze stad wordt prachtig.'", "Burgemeester: 'Heb je de gouden sterren op de heuvels al gevonden?'", "Burgemeester: 'Bouw een park naast de huizen, dan zijn de mensen blij!'" } })
	for _, x in { -3.5, 3.5 } do
		k:c(CFrame.new(x, 0, D / 2 - 2), "Vlaggenstok", 5.5, 0.15, 0, 0, 0, rgb(220, 190, 60), M.Metal, false)
		k:b(CFrame.new(x, 0, D / 2 - 2), "Vlag", 0.1, 1.4, 2, 0, 3.9, -1, x < 0 and rgb(255, 217, 15) or rgb(60, 130, 230), M.Fabric, false)
	end
	k:schilderij("A", 0, 3.4, 2.6, 2.4)
	for z = -D / 2 + 4, 0, 4 do
		k:bank(CFrame.new(-B / 4 - 1, 0, z) * CFrame.Angles(0, math.pi, 0), rgb(120, 60, 50), 4)
		k:bank(CFrame.new(B / 4 + 1, 0, z) * CFrame.Angles(0, math.pi, 0), rgb(120, 60, 50), 4)
	end
end

THEMA.Firestation = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(235, 225, 215), rgb(150, 150, 155), M.Concrete, { plint = rgb(200, 50, 40) })
	-- brandweerwagen
	local at = CFrame.new(-B / 6, 0, 1)
	local auto = k:b(at, "Brandweerauto", 3.2, 2.4, 8, 0, 0.6, 0, rgb(220, 40, 35))
	k:b(at, "Cabine", 3.2, 1.2, 2.5, 0, 3.0, -2.6, rgb(220, 40, 35))
	k:b(at, "Ruit", 2.8, 0.9, 0.1, 0, 3.1, -3.86, rgb(150, 210, 240), M.Glass, false)
	k:b(at, "Ladder", 0.9, 0.3, 6, 0, 3.1, 1.2, rgb(220, 220, 225), M.Metal, false)
	k:b(at, "Zwaailicht", 1.6, 0.3, 0.4, 0, 4.2, -2.6, rgb(60, 140, 255), M.Neon, false)
	k:b(at, "Streep", 3.25, 0.25, 8.05, 0, 1.6, 0, rgb(255, 230, 60), M.Neon, false)
	for _, x in { -1.6, 1.6 } do
		for _, z in { -2.6, 2.6 } do
			k:deel("Wiel", Vector3.new(0.6, 1.3, 1.3), at * CFrame.new(x, 0.65, z), ZWART, nil, "cil", false)
		end
	end
	k:actie(auto, "tekst", { knop = "Laat de sirene loeien", teksten = { "TATUU TATAA! Iedereen opzij!", "WIEUWIEUWIEUW! De brandweer komt eraan!" } })
	-- helmen aan de muur
	for a = 0, 3 do
		local m = k:muur("R", -D / 2 + 3 + a * 2, 0)
		k:b(m, "Kapstok", 0.2, 0.2, 0.4, 0, 3, -0.2, HOUT_DONKER, nil, false)
		k:o(m, "Helm", 0.9, 0.6, 0.9, 0, 3.45, -0.5, rgb(255, 210, 40), nil, false)
		k:b(m, "Jas", 1.0, 1.6, 0.4, 0, 1.4, -0.4, rgb(70, 60, 50), M.Fabric, false)
	end
	-- glijpaal
	k:c(CFrame.new(B / 2 - 3, 0, D / 2 - 3), "Glijpaal", k.H, 0.3, 0, 0, 0, rgb(230, 200, 80), M.Metal)
	k:c(CFrame.new(B / 2 - 3, 0, D / 2 - 3), "Mat", 0.2, 2.4, 0, 0, 0, rgb(220, 50, 40), nil, false)
	k:eethoek(CFrame.new(B / 4, 0, -D / 2 + 4), HOUT, rgb(220, 50, 40), 4)
	k:bord(k:muur("A", -B / 6), "KAZERNE 112", 5, 0.9, 0, 5.4, -0.1, rgb(220, 40, 35), WIT)
end

THEMA.Police = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(220, 230, 245), rgb(170, 175, 185), M.SmoothPlastic, { plint = rgb(40, 70, 160) })
	-- cel met tralies
	local cx = B / 2 - 4
	for z = 0, D / 2 - 0.5, 0.7 do
		k:c(CFrame.new(cx - 3, 0, z), "Tralie", k.H, 0.15, 0, 0, 0, rgb(120, 120, 130), M.Metal)
	end
	for x = cx - 3, B / 2, 0.7 do
		k:c(CFrame.new(x, 0, 0), "Tralie", k.H, 0.15, 0, 0, 0, rgb(120, 120, 130), M.Metal)
	end
	k:bank(CFrame.new(cx, 0, D / 2 - 1.2), rgb(120, 120, 130), 3)
	local poster = k:bord(k:muur("A", cx - 7), "GEZOCHT:\nKOGELVIS\n(blaast zich op)", 2.4, 2.4, 0, 3, -0.1, rgb(250, 240, 210), rgb(90, 60, 40))
	k:actie(poster, "tekst", { knop = "Lees de poster", teksten = { "GEZOCHT: de Kogelvis. Laatst gezien in het meer. Vang hem!" } })
	-- bureaus met computers
	for _, x in { -B / 4 - 2, -B / 4 + 4 } do
		local at = CFrame.new(x, 0, -2)
		k:tafel(at, 3, 1.6, rgb(200, 200, 210))
		k:b(at, "Scherm", 1.4, 1.0, 0.12, 0, 1.6, 0.4, ZWART, nil, false)
		k:b(at, "Beeld", 1.2, 0.8, 0.05, 0, 1.7, 0.33, rgb(80, 150, 255), M.Neon, false)
		k:stoel(at * CFrame.new(0, 0, -1.3) * CFrame.Angles(0, 0, 0), rgb(40, 70, 160))
		k:c(at, "Donutdoos", 0.2, 0.8, -1.0, 1.5, 0, rgb(255, 140, 190), nil, false)
	end
	Uitjes.MaakPoppetje(k.origin * CFrame.new(-B / 4, 0, D / 2 - 3) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, math.pi, 0), { naam = "Agent Anouk", shirt = rgb(40, 70, 160), hoed = "pet", petKleur = rgb(30, 40, 90) }, k.parent)
	k:bord(k:muur("A", -B / 4), "POLITIE", 4, 0.9, 0, 5.4, -0.1, rgb(40, 70, 160), WIT)
end

THEMA.Hospital = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(240, 248, 250), rgb(200, 225, 230), M.SmoothPlastic, { plint = rgb(90, 180, 200), lampKleur = WIT })
	for a = 0, 2 do
		local x = -B / 2 + 4 + a * 5
		k:bed(CFrame.new(x, 0, D / 2 - 2.2) * CFrame.Angles(0, 0, 0), rgb(140, 200, 230))
		k:b(CFrame.new(x + 2.5, 0, D / 2 - 3), "Gordijn", 0.1, 3.4, 3.6, 0, 0.3, 0, rgb(170, 220, 200), M.Fabric, false)
	end
	k:toonbank(CFrame.new(B / 4, 0, -D / 2 + 5), 5, rgb(90, 180, 200), nil, nil, { naam = "Zuster Zoë", shirt = rgb(120, 200, 220), haar = rgb(70, 40, 30) })
	local kruis = k:muur("R", 0, 0)
	k:b(kruis, "Kruis", 2.6, 0.8, 0.12, 0, 3.6, -0.1, rgb(220, 40, 50), M.Neon, false)
	k:b(kruis, "Kruis", 0.8, 2.6, 0.12, 0, 2.7, -0.1, rgb(220, 40, 50), M.Neon, false)
	k:actie(k:b(CFrame.new(-B / 4, 0, -D / 2 + 3), "Weegschaal", 1, 0.2, 1, 0, 0, 0, rgb(200, 200, 205), M.Metal, false), "tekst", { knop = "Ga op de weegschaal", teksten = { "Je weegt precies genoeg. Gezond!", "Hmm, een beetje lichter dan een Meerval." } })
	k:plant(CFrame.new(-B / 2 + 1.3, 0, -D / 2 + 1.3), 1.2)
end

THEMA.Church = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(245, 240, 230), rgb(180, 170, 160), M.Slate, { plint = rgb(150, 120, 90), lampKleur = rgb(255, 230, 190) })
	k:b(I, "Loper", 2.6, 0.06, D - 2, 0, 0, 0, rgb(180, 40, 50), M.Fabric, false)
	for z = -D / 2 + 4, D / 2 - 6, 2.6 do
		for _, x in { -B / 4 - 0.5, B / 4 + 0.5 } do
			k:bank(CFrame.new(x, 0, z) * CFrame.Angles(0, math.pi, 0), HOUT, math.min(6, B / 2 - 3))
		end
	end
	local at = CFrame.new(0, 0, D / 2 - 2.5)
	k:b(at, "Altaar", 4, 1.6, 1.6, 0, 0, 0, WIT, M.Marble)
	for _, x in { -1.4, 1.4 } do
		k:c(at, "Kaars", 0.8, 0.25, x, 1.6, 0, rgb(255, 250, 230), nil, false)
		k:o(at, "Vlam", 0.2, 0.3, 0.2, x, 2.55, 0, rgb(255, 190, 70), M.Neon, false)
	end
	-- glas-in-loodramen
	local kleuren = { rgb(230, 60, 60), rgb(60, 120, 230), rgb(250, 210, 60), rgb(80, 190, 100) }
	for _, kant in { "L", "R" } do
		for pos = -D / 2 + 4, D / 2 - 4, 5 do
			local m = k:muur(kant, pos, 0)
			for a = 0, 3 do
				k:b(m, "Glas", 0.9, 1.6, 0.1, (a % 2) * 0.9 - 0.45, 2 + math.floor(a / 2) * 1.6, -0.1, kleuren[(a + math.floor(pos)) % 4 + 1], M.Neon, false)
			end
			k:b(m, "Lood", 1.9, 0.12, 0.12, 0, 3.6, -0.15, ZWART, nil, false)
			k:b(m, "Lood", 0.12, 3.3, 0.12, 0, 2, -0.15, ZWART, nil, false)
		end
	end
	-- orgel
	local orgel = k:b(k:muur("A", B / 2 - 4), "Orgel", 3, 1.6, 1.2, 0, 0, -0.7, HOUT_DONKER, M.Wood)
	for a = 0, 5 do
		k:c(k:muur("A", B / 2 - 4), "Pijp", 2.5 + (a % 3) * 0.8, 0.35, -1.25 + a * 0.5, 1.6, -0.4, rgb(220, 190, 80), M.Metal, false)
	end
	k:actie(orgel, "piano")
end

-- Vrije tijd ------------------------------------------------------------------------------------
THEMA.Gym = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(220, 225, 235), rgb(70, 70, 80), M.Rubber, { plint = rgb(240, 120, 40) })
	for a = 0, 2 do
		local at = CFrame.new(-B / 2 + 4 + a * 4, 0, D / 2 - 3)
		local band = k:b(at, "Loopband", 1.6, 0.4, 3.4, 0, 0, 0, rgb(40, 40, 45), M.Rubber)
		k:b(at, "Stang", 0.15, 2.0, 0.15, -0.7, 0.4, -1.5, rgb(180, 180, 190), M.Metal, false)
		k:b(at, "Stang", 0.15, 2.0, 0.15, 0.7, 0.4, -1.5, rgb(180, 180, 190), M.Metal, false)
		k:b(at, "Scherm", 1.6, 0.5, 0.2, 0, 2.3, -1.5, rgb(240, 120, 40), M.Neon, false)
		k:actie(band, "rennen", { cf = k.origin * at * CFrame.new(0, 0.4, 0) })
	end
	-- gewichten
	local at = CFrame.new(B / 4, 0, D / 2 - 1.5)
	k:b(at, "Rek", 4, 1.2, 0.8, 0, 0, 0, rgb(60, 60, 70), M.Metal)
	for x = -1.5, 1.5, 0.75 do
		k:deel("Halter", Vector3.new(0.7, 0.3, 0.3), at * CFrame.new(x, 1.35, 0), rgb(40, 40, 45), M.Metal, "cil", false)
	end
	local bank = k:b(CFrame.new(B / 4, 0, 0), "Bankje", 1, 0.9, 3, 0, 0, 0, rgb(200, 50, 50), M.Fabric)
	k:actie(bank, "tekst", { knop = "Til gewichten", teksten = { "Hup! Hup! Je spieren groeien!", "Zwaaar... nog eentje... JA!", "Je bent nu iets sterker. Echt waar." } })
	k:b(k:muur("L", 0), "Spiegel", 8, 3.5, 0.1, 0, 1, -0.1, rgb(200, 220, 235), M.Glass, false)
	for x = -B / 4, B / 4, 3 do
		k:b(CFrame.new(x, 0, -D / 2 + 4), "Matje", 1.4, 0.08, 2.6, 0, 0, 0, rgb(80, 180, 220), M.Rubber, false)
	end
	k:toonbank(CFrame.new(B / 2 - 3, 0, -D / 2 + 4) * CFrame.Angles(0, math.pi / 2, 0), 3, rgb(240, 120, 40), Uitjes.Winkel.Gym, "Sportschool", { naam = "Coach Kevin", shirt = rgb(240, 120, 40), haar = rgb(30, 30, 30) })
	k:bord(k:muur("A", -B / 4), "ZWEETPLEK", 5, 0.9, 0, 5.4, -0.1, rgb(240, 120, 40), WIT)
end

THEMA.Cinema = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(70, 40, 60), rgb(110, 30, 40), M.Carpet, { plint = rgb(40, 20, 30), lampKleur = rgb(255, 200, 150), plafond = rgb(40, 25, 35) })
	local scherm = k:b(k:muur("A", 0), "Filmdoek", B - 6, k.H - 2.6, 0.1, 0, 1.8, -0.15, rgb(20, 20, 30), M.SmoothPlastic, false)
	k:actie(scherm, "film")
	for _, s in { -1, 1 } do
		k:b(k:muur("A", s * (B / 2 - 1.6)), "Gordijn", 2.8, k.H, 0.3, 0, 0, -0.4, rgb(190, 30, 50), M.Fabric, false)
	end
	for rij = 0, 3 do
		local z = D / 2 - 9 - rij * 2.6
		for x = -B / 2 + 4, B / 2 - 4, 1.4 do
			local at = CFrame.new(x, rij * 0.25, z) * CFrame.Angles(0, math.pi, 0)
			k:b(at, "Verhoging", 1.4, rij * 0.25, 1.4, 0, -rij * 0.25, 0, rgb(110, 30, 40), M.Carpet)
			local zit = k:b(at, "Stoel", 1.1, 0.4, 1.0, 0, 0.5, 0, rgb(200, 40, 50), M.Fabric)
			k:b(at, "Rug", 1.1, 1.2, 0.25, 0, 0.5, 0.5, rgb(200, 40, 50), M.Fabric)
			k:b(at, "Voet", 0.9, 0.5, 0.8, 0, 0, 0, rgb(40, 30, 35))
			k:zit(zit, at, 0, 0.9, 0, "Ga zitten")
		end
	end
	k:toonbank(CFrame.new(B / 2 - 3, 0, -D / 2 + 3.5) * CFrame.Angles(0, math.pi / 2, 0), 3.5, rgb(255, 200, 40), Uitjes.Winkel.Cinema, "Bioscoop", { naam = "Popcorn-Piet", shirt = rgb(200, 40, 50), hoed = "pet", petKleur = rgb(255, 200, 40) })
	k:c(CFrame.new(B / 2 - 2.2, 0, -D / 2 + 7), "Popcornmachine", 2.4, 1.4, 0, 0, 0, rgb(220, 40, 50))
	k:o(CFrame.new(B / 2 - 2.2, 0, -D / 2 + 7), "Popcorn", 1.2, 0.6, 1.2, 0, 2.5, 0, rgb(255, 240, 170), nil, false)
end

THEMA.Theater = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(120, 40, 50), rgb(110, 30, 40), M.Carpet, { plint = rgb(220, 180, 60), lampKleur = rgb(255, 210, 150), plafond = rgb(80, 30, 40) })
	local at = CFrame.new(0, 0, D / 2 - 4)
	local podium = k:b(at, "Podium", B - 2, 1.4, 8, 0, 0, 0, HOUT, M.WoodPlanks)
	for _, s in { -1, 1 } do
		k:b(at, "Gordijn", 4, k.H - 1.4, 0.4, s * (B / 2 - 3), 1.4, -2, rgb(200, 30, 50), M.Fabric, false)
	end
	k:b(at, "Lambrekijn", B - 2, 1.2, 0.4, 0, k.H - 1.2, -2, rgb(200, 30, 50), M.Fabric, false)
	local spot = k:o(at, "Spot", 1.4, 0.1, 1.4, 0, 1.46, -1, rgb(255, 245, 200), M.Neon, false)
	local l = Instance.new("SpotLight")
	l.Face = Enum.NormalId.Top
	l.Range = 10
	l.Brightness = 2
	l.Parent = spot
	k:actie(podium, "tekst", { knop = "Doe een dansje", teksten = { "Applaus! Het publiek (dat er niet is) juicht!", "Wat een sterren-optreden!", "Bravo! Bravo! Nog een keer!" } })
	-- piano op het podium
	local pat = at * CFrame.new(B / 2 - 6, 1.4, 1) * CFrame.Angles(0, math.pi / 2, 0)
	local piano = k:b(pat, "Vleugel", 2.6, 1.3, 3.4, 0, 0, 0, ZWART)
	k:b(pat, "Toetsen", 2.4, 0.1, 0.5, 0, 1.0, -1.8, WIT, nil, false)
	k:actie(piano, "piano")
	for rij = 0, 2 do
		for x = -B / 2 + 4, B / 2 - 4, 1.4 do
			local sat = CFrame.new(x, 0, -2 - rij * 2.6) * CFrame.Angles(0, math.pi, 0)
			local zit = k:b(sat, "Stoel", 1.1, 0.4, 1.0, 0, 0.5, 0, rgb(200, 40, 50), M.Fabric)
			k:b(sat, "Rug", 1.1, 1.2, 0.25, 0, 0.5, 0.5, rgb(200, 40, 50), M.Fabric)
			k:b(sat, "Voet", 0.9, 0.5, 0.8, 0, 0, 0, rgb(40, 30, 35))
			k:zit(zit, sat, 0, 0.9, 0, "Ga zitten")
		end
	end
end

-- Werk en industrie --------------------------------------------------------------------------
local function kantoor(k, d, opschrift: string)
	local B, D = k.B, k.D
	k:schil(rgb(235, 238, 242), rgb(140, 150, 170), M.Carpet, { plint = rgb(90, 100, 120), lampKleur = WIT })
	for _, x in { -B / 2 + 4, -B / 4 + 0.5, B / 4 - 0.5, B / 2 - 4 } do
		for _, z in { -D / 2 + 5, 1 } do
			local at = CFrame.new(x, 0, z)
			k:tafel(at, 3.2, 1.6, rgb(240, 240, 245))
			k:b(at, "Scherm", 1.4, 1.0, 0.12, 0, 1.6, 0.45, ZWART, nil, false)
			local beeld = k:b(at, "Beeld", 1.25, 0.85, 0.05, 0, 1.68, 0.38, rgb(90, 170, 255), M.Neon, false)
			k:b(at, "Toetsenbord", 1.1, 0.06, 0.4, 0, 1.5, -0.2, rgb(60, 60, 70), nil, false)
			k:stoel(at * CFrame.new(0, 0, -1.3), rgb(60, 60, 70))
			if x < 0 then
				k:actie(beeld, "tekst", { knop = "Werk even", teksten = { "Tik tik tik... je verdient vandaag niks, maar het voelt goed.", "Je stuurt een e-mail: 'Zullen we gaan vissen?'", "Je kijkt naar plaatjes van de Gouden Karper." } })
			end
		end
	end
	-- waterkoeler
	local at = CFrame.new(B / 2 - 1.2, 0, D / 2 - 1.2)
	k:b(at, "Koeler", 1, 2, 1, 0, 0, 0, WIT)
	k:c(at, "Waterfles", 1.2, 0.8, 0, 2, 0, rgb(120, 190, 255), M.Glass, false)
	k:plant(CFrame.new(-B / 2 + 1.2, 0, D / 2 - 1.2), 1.3)
	k:plant(CFrame.new(B / 2 - 1.2, 0, -D / 2 + 1.2), 1.0)
	k:bord(k:muur("A", 0), opschrift, 6, 1, 0, 5.2, -0.1, rgb(60, 100, 170), WIT)
	k:raam("L", 0, 2, 4, 2.6)
	k:raam("R", 0, 2, 4, 2.6)
end

THEMA.Office = function(k, d)
	kantoor(k, d, "LOADEN & CO")
end
THEMA.Skyscraper = function(k, d)
	kantoor(k, d, "HOOFDKANTOOR")
end

THEMA.Hotel = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(245, 230, 210), rgb(150, 40, 50), M.Carpet, { lambris = true, plint = rgb(180, 150, 80), lampKleur = rgb(255, 225, 170) })
	local balie = k:toonbank(CFrame.new(0, 0, D / 2 - 3.5), 7, rgb(120, 80, 45), nil, nil, { naam = "Receptionist Ruud", shirt = rgb(150, 40, 50), haar = rgb(40, 30, 25) })
	k:actie(balie, "bel")
	-- kroonluchter
	local kl = k:o(CFrame.new(0, 0, 0), "Kroonluchter", 2, 1, 2, 0, k.H - 1.2, 0, rgb(255, 230, 150), M.Neon, false)
	local l = Instance.new("PointLight")
	l.Range = 20
	l.Color = rgb(255, 220, 160)
	l.Parent = kl
	for _, x in { -B / 2 + 4, B / 2 - 4 } do
		k:bank(CFrame.new(x, 0, -2) * CFrame.Angles(0, x < 0 and -math.pi / 2 or math.pi / 2, 0), rgb(90, 60, 120), 3)
		k:plant(CFrame.new(x, 0, 2.5), 1.3)
	end
	-- liftdeuren
	local m = k:muur("A", B / 2 - 4, 0)
	k:b(m, "Lift", 3, 3.8, 0.2, 0, 0, -0.1, rgb(200, 180, 120), M.Metal, false)
	k:b(m, "Liftnaad", 0.06, 3.8, 0.22, 0, 0, -0.1, rgb(120, 100, 60), nil, false)
	local knop = k:b(m, "Liftknop", 0.3, 0.3, 0.1, 1.9, 1.9, -0.2, rgb(255, 230, 120), M.Neon, false)
	k:actie(knop, "tekst", { knop = "Druk op de lift", teksten = { "Ping! De lift is... nog onderweg. Heel lang onderweg.", "Er hangt een briefje: 'Lift in onderhoud. Neem de ziplijn!'" } })
	-- bagagekarretje
	local at = CFrame.new(-B / 4, 0, D / 2 - 3)
	k:b(at, "Karretje", 2, 0.3, 1.2, 0, 0.3, 0, rgb(220, 190, 70), M.Metal, false)
	for a, kl2 in { rgb(200, 60, 60), rgb(60, 120, 200), rgb(90, 160, 90) } do
		k:b(at, "Koffer", 0.9, 0.9, 0.5, -0.4 + (a % 2) * 0.8, 0.6 + math.floor(a / 3) * 0.9, 0, kl2, nil, false)
	end
	k:bord(k:muur("A", -B / 4 + 2), "HOTEL LOADEN", 6, 1, 0, 5.4, -0.1, rgb(150, 40, 50), rgb(255, 220, 120))
end

THEMA.Radio = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(80, 80, 95), rgb(60, 60, 70), M.Carpet, { plint = rgb(40, 40, 50), lampKleur = rgb(220, 230, 255), plafond = rgb(50, 50, 60) })
	local onair = k:b(k:muur("A", 0), "OnAir", 4, 1.1, 0.15, 0, 4.8, -0.1, rgb(230, 30, 40), M.Neon, false)
	zetTekst(onair, "ON AIR", WIT)
	local at = CFrame.new(0, 0, D / 2 - 4)
	local tafel = k:b(at, "Mengtafel", 6, 1.4, 2, 0, 0, 0, rgb(40, 40, 50))
	for x = -2.6, 2.6, 0.4 do
		k:b(at, "Schuif", 0.15, 0.1, 0.6, x, 1.4, -0.3 + (math.floor(x * 10) % 3) * 0.15, rgb(230, 230, 235), nil, false)
		k:b(at, "Knop", 0.15, 0.1, 0.15, x, 1.4, 0.5, ({ rgb(255, 80, 80), rgb(80, 255, 120), rgb(80, 160, 255) })[math.floor(x * 10) % 3 + 1], M.Neon, false)
	end
	for _, x in { -2, 2 } do
		k:c(at, "Microfoonpaal", 1.2, 0.08, x, 1.4, -0.8, rgb(60, 60, 60), M.Metal, false)
		k:o(at, "Microfoon", 0.4, 0.6, 0.4, x, 2.75, -0.8, rgb(40, 40, 45), M.Metal, false)
		k:stoel(at * CFrame.new(x, 0, -1.9), rgb(230, 30, 40))
	end
	k:actie(tafel, "tekst", { knop = "Praat in de microfoon", teksten = { "'Goedemiddag Loaden City! Het is prachtig visweer!'", "'En nu: het weerbericht. Zon! En misschien een ziplijn.'", "'Luisteraars, wie heeft de Koning Snoeshaan al gevangen?'" } })
	for z = -D / 2 + 2, D / 2 - 2, 1.5 do
		for _, kant in { "L", "R" } do
			k:b(k:muur(kant, z, 0), "Schuim", 1.3, k.H - 1, 0.3, 0, 0.5, -0.15, rgb(50, 50, 60), M.Fabric, false)
		end
	end
	k:boekenkast(CFrame.new(-B / 2 + 3, 0, -D / 2 + 3), 4, 3.6, rgb(60, 60, 70))
end

THEMA.Farm = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(190, 70, 55), rgb(170, 140, 90), M.WoodPlanks, { plint = rgb(110, 60, 40), plafond = rgb(140, 90, 60), muurMat = M.WoodPlanks })
	k:b(I, "Stro", B - 1, 0.1, D - 1, 0, 0, 0, rgb(230, 200, 110), M.Grass, false)
	for a = 0, 3 do
		k:b(CFrame.new(-B / 2 + 2 + (a % 2) * 2.2, 0, D / 2 - 2 - math.floor(a / 2) * 1.6), "Hooibaal", 2, 1.3, 1.4, 0, math.floor(a / 2) * 0, 0, rgb(235, 205, 100), M.Grass)
	end
	k:b(CFrame.new(-B / 2 + 3, 0, D / 2 - 2), "Hooibaal", 2, 1.3, 1.4, 0, 1.3, 0, rgb(235, 205, 100), M.Grass)
	-- koe
	local at = CFrame.new(B / 4, 0, 1) * CFrame.Angles(0, math.pi / 2, 0)
	local lijf = k:b(at, "Koe", 1.6, 1.4, 3, 0, 1.1, 0, WIT)
	for _, p in { { -0.4, 1.6, -0.6 }, { 0.5, 1.9, 0.5 }, { -0.3, 1.4, 1.0 } } do
		k:b(at, "Vlek", 1.62, 0.5, 0.7, p[1] * 0, p[2], p[3], ZWART, nil, false)
	end
	for _, x in { -0.55, 0.55 } do
		for _, z in { -1.1, 1.1 } do
			k:b(at, "Poot", 0.35, 1.1, 0.35, x, 0, z, WIT)
		end
	end
	k:b(at, "Kop", 1.1, 1.0, 1.1, 0, 2.0, -1.9, WIT)
	k:b(at, "Snuit", 1.0, 0.5, 0.4, 0, 2.0, -2.5, rgb(255, 180, 190), nil, false)
	for _, x in { -0.25, 0.25 } do
		k:o(at, "Oog", 0.3, 0.3, 0.1, x, 2.3, -2.46, WIT, nil, false)
		k:o(at, "Pupil", 0.12, 0.12, 0.05, x, 2.3, -2.52, ZWART, nil, false)
		k:b(at, "Hoorn", 0.15, 0.4, 0.15, x * 2, 2.6, -1.9, rgb(240, 230, 200), nil, false)
	end
	k:actie(lijf, "tekst", { knop = "Aai de koe", teksten = { "BOEEEE! De koe vindt je lief.", "De koe kauwt rustig verder. Boe.", "Boe! (Dat betekent 'hallo' in koe-taal.)" } })
	-- kippen
	for a = 0, 2 do
		local cat = CFrame.new(-B / 4 + a * 1.5, 0, -D / 2 + 4 + (a % 2))
		k:o(cat, "Kip", 0.7, 0.6, 0.9, 0, 0.45, 0, WIT, nil, false)
		k:o(cat, "Kopje", 0.35, 0.35, 0.35, 0, 0.85, -0.4, WIT, nil, false)
		k:b(cat, "Kam", 0.08, 0.15, 0.2, 0, 1.08, -0.4, rgb(230, 40, 40), nil, false)
		k:b(cat, "Snavel", 0.12, 0.1, 0.15, 0, 0.82, -0.6, rgb(255, 180, 40), nil, false)
	end
	k:b(CFrame.new(B / 2 - 2, 0, -D / 2 + 2), "Hek", 3, 1.2, 0.2, 0, 0, 0, HOUT, M.Wood)
	Uitjes.MaakPoppetje(k.origin * CFrame.new(0, 0, D / 2 - 3) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, math.pi, 0), { naam = "Boer Bas", shirt = rgb(200, 60, 60), broek = rgb(60, 90, 160), hoed = "visser" }, k.parent)
end

THEMA.Warehouse = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(200, 200, 205), rgb(150, 150, 155), M.Concrete, { plint = rgb(250, 200, 40) })
	for x = -B / 2 + 3, B / 2 - 3, 6 do
		local at = CFrame.new(x, 0, D / 2 - 2)
		k:b(at, "Stelling", 4.6, 0.2, 2, 0, 2.4, 0, rgb(240, 130, 40), M.Metal)
		k:b(at, "Stelling", 4.6, 0.2, 2, 0, 4.8, 0, rgb(240, 130, 40), M.Metal)
		for _, s in { -1, 1 } do
			k:b(at, "Staander", 0.2, 6, 0.2, s * 2.3, 0, -0.9, rgb(40, 80, 160), M.Metal)
		end
		for laag = 0, 2 do
			for c = -1, 1 do
				k:b(at, "Krat", 1.3, 1.3, 1.6, c * 1.45, laag * 2.4 + (laag > 0 and 0.2 or 0), 0, rgb(185, 140, 90), M.WoodPlanks)
			end
		end
	end
	-- heftruck
	local at = CFrame.new(-B / 4, 0, -2)
	local truck = k:b(at, "Heftruck", 2, 1.6, 3, 0, 0.4, 0, rgb(250, 200, 40))
	k:b(at, "Mast", 1.6, 3.4, 0.2, 0, 0.4, -1.6, rgb(50, 50, 55), M.Metal)
	k:b(at, "Vork", 1.4, 0.15, 1.6, 0, 0.5, -2.4, rgb(50, 50, 55), M.Metal, false)
	k:b(at, "Dak", 2, 0.15, 1.8, 0, 3.6, 0.3, rgb(50, 50, 55), M.Metal)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			k:deel("Wiel", Vector3.new(0.5, 0.9, 0.9), at * CFrame.new(x * 1.05, 0.45, z * 1), ZWART, nil, "cil", false)
		end
	end
	k:actie(truck, "tekst", { knop = "Toeter", teksten = { "PIEP PIEP! Heftruck komt eraan!" } })
	k:b(I, "Streep", B - 2, 0.05, 0.3, 0, 0, -D / 2 + 6, rgb(250, 200, 40), nil, false)
end

THEMA.Recycling = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(210, 235, 215), rgb(150, 160, 150), M.Concrete, { plint = rgb(70, 150, 90) })
	local soorten = { { "PAPIER", rgb(60, 120, 220) }, { "GLAS", rgb(80, 170, 90) }, { "PLASTIC", rgb(250, 200, 40) }, { "BLIKJES", rgb(200, 70, 60) } }
	for a, s in soorten do
		local at = CFrame.new(-B / 2 + a * B / 5, 0, D / 2 - 2)
		local bak = k:b(at, "Bak", 3, 2.4, 2, 0, 0, 0, s[2])
		k:bord(at * CFrame.new(0, 0, -1.05), s[1], 2.6, 0.6, 0, 1.6, 0, WIT, s[2])
		k:actie(bak, "tekst", { knop = "Gooi iets weg", teksten = { "Netjes gescheiden! De aarde zegt dankjewel.", "Klonk! Weer een " .. string.lower(s[1]) .. " gerecycled." } })
	end
	-- lopende band
	local at = CFrame.new(0, 0, -1)
	k:b(at, "Band", B - 8, 1.2, 1.6, 0, 0, 0, rgb(50, 50, 55), M.Metal)
	k:b(at, "Bandoppervlak", B - 8, 0.06, 1.4, 0, 1.2, 0, rgb(30, 30, 30), M.Rubber, false)
	for x = -B / 2 + 6, B / 2 - 6, 1.6 do
		k:b(at, "Afval", 0.6, 0.4, 0.5, x, 1.26, 0, ({ rgb(60, 120, 220), rgb(80, 170, 90), rgb(250, 200, 40), rgb(200, 70, 60) })[math.floor(x) % 4 + 1], nil, false)
	end
	Uitjes.MaakPoppetje(k.origin * CFrame.new(2, 0, -3), { naam = "Sorteerder Sanne", shirt = rgb(250, 140, 40), hoed = "pet", petKleur = rgb(70, 150, 90) }, k.parent)
end

THEMA.Factory = function(k, d)
	local B, D = k.B, k.D
	k:schil(rgb(200, 210, 200), rgb(120, 130, 125), M.DiamondPlate, { plint = rgb(250, 200, 40), lampKleur = rgb(220, 255, 220) })
	-- reactor achter glas
	local at = CFrame.new(0, 0, D / 2 - 4)
	k:c(at, "Reactor", k.H - 1, 4, 0, 0, 0, rgb(80, 255, 120), M.Neon, false)
	k:b(at, "Glaswand", B - 4, k.H, 0.2, 0, 0, -2.6, rgb(180, 230, 200), M.Glass, true).Transparency = 0.6
	for x = -B / 2 + 2, B / 2 - 2, 1.2 do
		k:b(CFrame.new(x, 0, D / 2 - 6.8), "Waarschuwing", 0.6, 0.12, 0.6, 0, 0, 0, (math.floor(x) % 2 == 0) and rgb(250, 200, 40) or ZWART, nil, false)
	end
	-- bedieningspanelen
	for _, x in { -B / 4, B / 4 } do
		local pat = CFrame.new(x, 0, 0)
		local paneel = k:b(pat, "Paneel", 4, 1.5, 1.4, 0, 0, 0, rgb(170, 180, 175), M.Metal)
		k:b(pat, "Schuin", 4, 0.1, 1.2, 0, 1.5, 0, rgb(60, 70, 65), nil, false)
		for b = -1.6, 1.6, 0.4 do
			k:b(pat, "Lampje", 0.2, 0.12, 0.2, b, 1.6, -0.2 + (math.floor(b * 10) % 2) * 0.35, ({ rgb(255, 60, 60), rgb(60, 255, 100), rgb(255, 210, 40) })[math.floor(b * 10) % 3 + 1], M.Neon, false)
		end
		k:actie(paneel, "tekst", { knop = "Druk op een knop", teksten = { "Bliep! Alles werkt prima.", "Bloep bloep! De stroom stroomt.", "De groene knop knippert vrolijk. Niet aankomen!" } })
	end
	Uitjes.MaakPoppetje(k.origin * CFrame.new(0, 0, -D / 2 + 4) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, math.pi, 0), { naam = "Professor Pim", shirt = WIT, haar = rgb(220, 220, 230) }, k.parent)
	k:bord(k:muur("L", 0), "VEILIGHEID VOOR ALLES", 5, 0.8, 0, 4.5, -0.1, rgb(250, 200, 40), ZWART)
end

THEMA.Standaard = function(k, d)
	kantoor(k, d, string.upper(d.naam or "WELKOM"))
end

-- Hoe groot is de kamer per gebouwtype? { breed, diep, hoog }
local MAAT = {
	House = { 26, 22, 8 },
	Bungalow = { 26, 22, 8 },
	Townhouse = { 26, 22, 8 },
	Villa = { 32, 26, 9 },
	Apartment = { 26, 22, 8 },
	Tower = { 32, 26, 9 },
	Kiosk = { 16, 14, 7 },
	Bakery = { 22, 18, 8 },
	Shop = { 22, 18, 8 },
	Supermarket = { 40, 32, 9 },
	Mall = { 44, 34, 11 },
	Cafe = { 22, 18, 8 },
	Bar = { 26, 20, 8 },
	Restaurant = { 28, 22, 8 },
	FastFood = { 26, 22, 8 },
	School = { 30, 24, 9 },
	Library = { 28, 24, 9 },
	Museum = { 30, 24, 10 },
	Bank = { 28, 22, 10 },
	CityHall = { 30, 26, 10 },
	Firestation = { 30, 24, 10 },
	Police = { 28, 22, 8 },
	Hospital = { 28, 22, 8 },
	Church = { 26, 32, 12 },
	Gym = { 28, 22, 8 },
	Cinema = { 30, 28, 10 },
	Theater = { 32, 28, 12 },
	Office = { 28, 22, 8 },
	Skyscraper = { 28, 22, 8 },
	Hotel = { 30, 24, 10 },
	Radio = { 22, 18, 8 },
	Farm = { 28, 22, 9 },
	Warehouse = { 32, 24, 10 },
	Recycling = { 30, 22, 9 },
	Factory = { 30, 24, 11 },
}

-- Bouwt de kamer. d = { arch, naam, kleur, seed }. Geeft info terug:
--   binnen = waar je staat als je binnenkomt, uitgang = midden van de deuropening (op de vloer),
--   uitgangPart = het daglicht in de deur, acties = lijst met knoppen.
function Interieur.Bouw(d, origin: CFrame, parent: Instance)
	local maat = MAAT[d.arch] or { 28, 22, 8 }
	local k = Kamer.new(origin, maat[1], maat[2], maat[3], parent, Random.new(d.seed or 1))
	local thema = THEMA[d.arch] or THEMA.Standaard
	local ok, err = pcall(thema, k, d)
	if not ok then
		warn("Interieur " .. tostring(d.arch) .. " mislukt: " .. tostring(err))
		parent:ClearAllChildren()
		k = Kamer.new(origin, maat[1], maat[2], maat[3], parent, Random.new(1))
		k:schil(rgb(240, 235, 225), HOUT, M.WoodPlanks)
	end
	return {
		binnen = origin * CFrame.new(0, 0, -k.D / 2 + 3),
		uitgang = origin * CFrame.new(0, 0, -k.D / 2),
		uitgangPart = k.uitgangPart,
		acties = k.acties,
		B = k.B,
		D = k.D,
		H = k.H,
	}
end

Interieur.Maat = MAAT
Interieur.Heeft = THEMA

return Interieur
]==])

put("ModuleScript", "Pret", SSS, [==[
-- Pret (server): vissen, de visplek, de ziplijn, gouden sterren en winkelen.
--
-- Main roept dit aan:
--   Pret.Start(api)       api.munten(player, plus) -> boolean   (min = betalen; false = te weinig geld)
--   Pret.Dal(i, j, map)   bouwt de visplek en de ziplijn in een dal (na het landschap)
--
-- De speler-voortgang (visboek, emmer, aas, gouden hengel, sterren) wordt apart opgeslagen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Landschap = require(Shared:WaitForChild("Landschap"))
local Uitjes = require(Shared:WaitForChild("Uitjes"))

local Pret = {}

local M = Enum.Material
local BASIS_SNEL = 11 -- zelfde als in Main (verklein)
local BASIS_SPRONG = 4

local api = {
	munten = function(_player: Player, _plus: number): boolean
		return false
	end,
}

local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore("LoadenCityPretV1")
end)
if not storeOk then
	store = nil
end

-- Remotes ---------------------------------------------------------------------------
local map = Instance.new("Folder")
map.Name = "PretRemotes"
map.Parent = ReplicatedStorage

local function remote(class: string, naam: string)
	local r = Instance.new(class)
	r.Name = naam
	r.Parent = map
	return r
end
local werpFn = remote("RemoteFunction", "Werp") :: RemoteFunction
local vangstFn = remote("RemoteFunction", "Vangst") :: RemoteFunction
local mislukt = remote("RemoteEvent", "Mislukt") :: RemoteEvent
local koopFn = remote("RemoteFunction", "Koop") :: RemoteFunction
local sterFn = remote("RemoteFunction", "Ster") :: RemoteFunction
local snackFn = remote("RemoteFunction", "Snack") :: RemoteFunction
local infoEv = remote("RemoteEvent", "Info") :: RemoteEvent
local berichtEv = remote("RemoteEvent", "Bericht") :: RemoteEvent

-- Spelerdata ----------------------------------------------------------------------------
type Data = {
	emmer: { { id: string, kg: number, waarde: number } },
	boek: { [string]: { n: number, kg: number } },
	aas: number,
	goud: boolean,
	sterren: { [string]: number },
	bonus: { [string]: number },
	snack: number,
	cast: any,
	laden: boolean,
	vuil: boolean,
}
local data: { [Player]: Data } = {}

local function info(player: Player)
	local d = data[player]
	if not d then
		return
	end
	infoEv:FireClient(player, {
		emmer = d.emmer,
		boek = d.boek,
		aas = d.aas,
		goud = d.goud,
		sterren = d.sterren,
	})
end

local function bericht(player: Player, tekst: string, goed: boolean?)
	berichtEv:FireClient(player, tekst, goed ~= false)
end

local function opslaan(player: Player)
	local d = data[player]
	if not d or not d.laden or not store or not d.vuil then
		return
	end
	-- Alleen sterren van het laatste uur bewaren
	local nu = os.time()
	local sterren = {}
	for k, t in d.sterren do
		if nu - t < Uitjes.SterWacht then
			sterren[k] = t
		end
	end
	local opslag = { emmer = d.emmer, boek = d.boek, aas = d.aas, goud = d.goud, sterren = sterren }
	local ok = pcall(function()
		store:SetAsync(tostring(player.UserId), opslag)
	end)
	if ok then
		d.vuil = false
	end
end

-- Hengel en eten als Tool ------------------------------------------------------------
local function onderdeel(naam: string, size: Vector3, kleur: Color3, mat: Enum.Material?, vorm: string?): Part
	local p = Instance.new("Part")
	p.Name = naam
	p.Size = size
	p.Color = kleur
	p.Material = mat or M.SmoothPlastic
	p.CanCollide = false
	p.Massless = true
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if vorm == "bol" then
		p.Shape = Enum.PartType.Ball
	elseif vorm == "cil" then
		p.Shape = Enum.PartType.Cylinder
	elseif vorm == "ei" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	return p
end

local function vast(tool: Tool, handle: BasePart, p: BasePart, rel: CFrame)
	p.CFrame = handle.CFrame * rel
	local w = Instance.new("WeldConstraint")
	w.Part0 = handle
	w.Part1 = p
	w.Parent = p
	p.Parent = tool
end

local function maakHengel(goud: boolean): Tool
	local tool = Instance.new("Tool")
	tool.Name = "Hengel"
	tool.ToolTip = goud and "Gouden hengel: klik op het water" or "Klik op het water om te vissen"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("Goud", goud)
	local stok = goud and Color3.fromRGB(255, 200, 40) or Color3.fromRGB(150, 95, 55)
	local handle = onderdeel("Handle", Vector3.new(0.22, 0.22, 0.9), Color3.fromRGB(60, 60, 70), M.Fabric)
	handle.CFrame = CFrame.new()
	handle.Parent = tool
	local stang = onderdeel("Stang", Vector3.new(0.1, 0.1, 3.4), stok, goud and M.Foil or M.Wood)
	vast(tool, handle, stang, CFrame.Angles(math.rad(28), 0, 0) * CFrame.new(0, 0, -2))
	local tip = Instance.new("Attachment")
	tip.Name = "Tip"
	tip.Position = Vector3.new(0, 0, -1.7)
	tip.Parent = stang
	local molen = onderdeel("Molen", Vector3.new(0.25, 0.4, 0.4), goud and Color3.fromRGB(255, 240, 150) or Color3.fromRGB(200, 60, 60), M.Metal, "cil")
	vast(tool, handle, molen, CFrame.new(0.2, -0.1, -0.15))
	-- Grip: de hengel steekt schuin omhoog naar voren
	tool.Grip = CFrame.new(0, -0.1, 0.1)
	return tool
end

local ETEN_MODEL = {
	Ijsje = function(tool, h)
		h.Size, h.Color = Vector3.new(0.35, 0.6, 0.35), Color3.fromRGB(215, 160, 90)
		vast(tool, h, onderdeel("Bol", Vector3.new(0.5, 0.5, 0.5), Color3.fromRGB(255, 150, 190), nil, "bol"), CFrame.new(0, 0.45, 0))
		vast(tool, h, onderdeel("Bol", Vector3.new(0.42, 0.42, 0.42), Color3.fromRGB(150, 230, 200), nil, "bol"), CFrame.new(0, 0.8, 0))
		vast(tool, h, onderdeel("Kers", Vector3.new(0.16, 0.16, 0.16), Color3.fromRGB(220, 30, 40), nil, "bol"), CFrame.new(0, 1.05, 0))
	end,
	Donut = function(tool, h)
		h.Size, h.Color = Vector3.new(0.25, 0.75, 0.75), Color3.fromRGB(220, 170, 100)
		h.Shape = Enum.PartType.Cylinder
		vast(tool, h, onderdeel("Glazuur", Vector3.new(0.08, 0.7, 0.7), Color3.fromRGB(255, 130, 190), nil, "cil"), CFrame.new(0.13, 0, 0))
		vast(tool, h, onderdeel("Gat", Vector3.new(0.3, 0.22, 0.22), Color3.fromRGB(110, 70, 40), nil, "cil"), CFrame.new(0.02, 0, 0))
	end,
	Broodje = function(tool, h)
		h.Size, h.Color = Vector3.new(0.5, 0.35, 0.7), Color3.fromRGB(220, 165, 90)
		vast(tool, h, onderdeel("Bovenkant", Vector3.new(0.5, 0.3, 0.7), Color3.fromRGB(200, 140, 70), nil, "ei"), CFrame.new(0, 0.18, 0))
	end,
	Koffie = function(tool, h)
		h.Size, h.Color = Vector3.new(0.6, 0.4, 0.4), Color3.new(1, 1, 1)
		h.Shape = Enum.PartType.Cylinder
		h.CFrame = CFrame.Angles(0, 0, math.rad(90))
		vast(tool, h, onderdeel("Koffie", Vector3.new(0.05, 0.35, 0.35), Color3.fromRGB(90, 55, 30), nil, "cil"), CFrame.new(0.3, 0, 0))
	end,
	Burger = function(tool, h)
		h.Size, h.Color = Vector3.new(0.6, 0.2, 0.6), Color3.fromRGB(220, 160, 80)
		vast(tool, h, onderdeel("Vlees", Vector3.new(0.62, 0.14, 0.62), Color3.fromRGB(110, 60, 40)), CFrame.new(0, 0.16, 0))
		vast(tool, h, onderdeel("Sla", Vector3.new(0.66, 0.06, 0.66), Color3.fromRGB(100, 200, 70)), CFrame.new(0, 0.26, 0))
		vast(tool, h, onderdeel("Kaas", Vector3.new(0.64, 0.05, 0.64), Color3.fromRGB(255, 210, 50)), CFrame.new(0, 0.3, 0))
		vast(tool, h, onderdeel("Broodje", Vector3.new(0.62, 0.3, 0.62), Color3.fromRGB(225, 165, 80), nil, "ei"), CFrame.new(0, 0.42, 0))
	end,
	Limonade = function(tool, h)
		h.Size, h.Color, h.Material = Vector3.new(0.3, 0.8, 0.3), Color3.fromRGB(120, 220, 90), M.Glass
		h.Transparency = 0.2
		vast(tool, h, onderdeel("Dop", Vector3.new(0.18, 0.15, 0.18), Color3.fromRGB(230, 50, 50)), CFrame.new(0, 0.48, 0))
		vast(tool, h, onderdeel("Rietje", Vector3.new(0.05, 0.5, 0.05), Color3.fromRGB(255, 255, 255)), CFrame.new(0.05, 0.7, 0) * CFrame.Angles(0, 0, math.rad(-15)))
	end,
	Popcorn = function(tool, h)
		h.Size, h.Color = Vector3.new(0.5, 0.6, 0.5), Color3.fromRGB(230, 50, 50)
		vast(tool, h, onderdeel("Streep", Vector3.new(0.52, 0.6, 0.15), Color3.new(1, 1, 1)), CFrame.new())
		for a = 0, 4 do
			vast(tool, h, onderdeel("Pop", Vector3.new(0.2, 0.2, 0.2), Color3.fromRGB(255, 240, 180), nil, "bol"), CFrame.new(math.cos(a * 1.3) * 0.13, 0.35 + (a % 2) * 0.08, math.sin(a * 1.3) * 0.13))
		end
	end,
	Sportdrank = function(tool, h)
		h.Size, h.Color = Vector3.new(0.3, 0.8, 0.3), Color3.fromRGB(60, 140, 255)
		vast(tool, h, onderdeel("Dop", Vector3.new(0.2, 0.2, 0.2), Color3.fromRGB(255, 255, 255)), CFrame.new(0, 0.5, 0))
		vast(tool, h, onderdeel("Etiket", Vector3.new(0.32, 0.3, 0.32), Color3.fromRGB(255, 220, 40)), CFrame.new(0, 0, 0))
	end,
	Appel = function(tool, h)
		h.Size, h.Color, h.Shape = Vector3.new(0.5, 0.5, 0.5), Color3.fromRGB(220, 40, 50), Enum.PartType.Ball
		vast(tool, h, onderdeel("Steel", Vector3.new(0.05, 0.2, 0.05), Color3.fromRGB(100, 70, 40)), CFrame.new(0, 0.3, 0))
		vast(tool, h, onderdeel("Blad", Vector3.new(0.18, 0.05, 0.1), Color3.fromRGB(90, 190, 70)), CFrame.new(0.1, 0.35, 0))
	end,
	Ballon = function(tool, h)
		h.Size, h.Color = Vector3.new(0.2, 0.3, 0.2), Color3.fromRGB(255, 255, 255)
		vast(tool, h, onderdeel("Touwtje", Vector3.new(0.04, 2.4, 0.04), Color3.new(1, 1, 1)), CFrame.new(0, 1.3, 0))
		vast(tool, h, onderdeel("Ballon", Vector3.new(1.3, 1.6, 1.3), Color3.fromRGB(255, 60, 90), M.SmoothPlastic, "ei"), CFrame.new(0, 3.2, 0))
	end,
}

-- Tijdelijke krachten (sneller, hoger, zweven) ----------------------------------------
local tokens: { [Player]: { [string]: number } } = {}

local function effect(player: Player, item)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not root or hum.Health <= 0 then
		return
	end
	local t = tokens[player] or {}
	tokens[player] = t
	local function zet(soort: string, aan: () -> (), uit: () -> ())
		t[soort] = (t[soort] or 0) + 1
		local mijn = t[soort]
		aan()
		task.delay(item.sec or 20, function()
			if t[soort] == mijn and char.Parent then
				uit()
			end
		end)
	end
	if item.snel then
		zet("snel", function()
			hum.WalkSpeed = item.snel
			local oud = root:FindFirstChild("SnelGlitter")
			if not oud then
				local s = Instance.new("Sparkles")
				s.Name = "SnelGlitter"
				s.SparkleColor = Color3.fromRGB(255, 230, 80)
				s.Parent = root
			end
		end, function()
			hum.WalkSpeed = BASIS_SNEL
			local s = root:FindFirstChild("SnelGlitter")
			if s then
				s:Destroy()
			end
		end)
	end
	if item.sprong then
		zet("sprong", function()
			hum.UseJumpPower = false
			hum.JumpHeight = item.sprong
		end, function()
			hum.JumpHeight = BASIS_SPRONG
		end)
	end
	if item.zweef then
		zet("zweef", function()
			local oud = root:FindFirstChild("Zweven")
			if oud then
				oud:Destroy()
			end
			local att = root:FindFirstChild("ZweefPunt") or Instance.new("Attachment")
			att.Name = "ZweefPunt"
			att.Parent = root
			local kracht = Instance.new("VectorForce")
			kracht.Name = "Zweven"
			kracht.Attachment0 = att
			kracht.RelativeTo = Enum.ActuatorRelativeTo.World
			kracht.ApplyAtCenterOfMass = true
			kracht.Force = Vector3.new(0, root.AssemblyMass * workspace.Gravity * 0.72, 0)
			kracht.Parent = root
			-- Een ballon boven je hoofd
			local ballon = Instance.new("Part")
			ballon.Name = "ZweefBallon"
			ballon.Shape = Enum.PartType.Ball
			ballon.Size = Vector3.new(1.6, 1.6, 1.6)
			ballon.Color = Color3.fromRGB(255, 60, 90)
			ballon.CanCollide = false
			ballon.Massless = true
			ballon.CFrame = root.CFrame * CFrame.new(0.6, 3.6, 0)
			local w = Instance.new("WeldConstraint")
			w.Part0 = root
			w.Part1 = ballon
			w.Parent = ballon
			ballon.Parent = char
		end, function()
			for _, naam in { "Zweven", "ZweefPunt" } do
				local x = root:FindFirstChild(naam)
				if x then
					x:Destroy()
				end
			end
			local b = char:FindFirstChild("ZweefBallon")
			if b then
				b:Destroy()
			end
		end)
	end
end

local function geefEten(player: Player, id: string)
	local item = Uitjes.Items[id]
	local bouw = ETEN_MODEL[id]
	if not item or not bouw then
		return
	end
	local tool = Instance.new("Tool")
	tool.Name = item.naam
	tool.ToolTip = "Klik om te " .. (item.eten and "eten" or "gebruiken") .. ": " .. item.tekst
	tool.CanBeDropped = false
	local h = onderdeel("Handle", Vector3.new(0.4, 0.4, 0.4), Color3.new(1, 1, 1))
	h.Parent = tool
	bouw(tool, h)
	tool.Grip = CFrame.new(0, -0.1, 0)
	local op = false
	tool.Activated:Connect(function()
		if op then
			return
		end
		op = true
		effect(player, item)
		bericht(player, (item.eten and "Mmm, " or "Wiii, ") .. string.lower(item.naam) .. "! " .. item.tekst)
		task.wait(0.3)
		tool:Destroy()
	end)
	tool.Parent = player:FindFirstChildOfClass("Backpack")
end

-- Hoeveel eten heb je al bij je? (zodat je rugzak niet overloopt)
local function aantalEten(player: Player): number
	local n = 0
	for _, plek in { player:FindFirstChildOfClass("Backpack"), player.Character } do
		if plek then
			for _, t in plek:GetChildren() do
				if t:IsA("Tool") and t.Name ~= "Hengel" then
					n += 1
				end
			end
		end
	end
	return n
end

-- Geef de speler een hengel (en zet er een in StarterGear, zodat je hem na doodgaan nog hebt)
local function geefHengel(player: Player)
	local d = data[player]
	local goud = d and d.goud or false
	for _, plek in { player:FindFirstChildOfClass("Backpack"), player.Character, player:FindFirstChild("StarterGear") } do
		if plek then
			for _, t in plek:GetChildren() do
				if t:IsA("Tool") and t.Name == "Hengel" then
					t:Destroy()
				end
			end
		end
	end
	local gear = player:FindFirstChild("StarterGear")
	if gear then
		maakHengel(goud).Parent = gear
	end
	local bp = player:FindFirstChildOfClass("Backpack")
	if bp then
		maakHengel(goud).Parent = bp
	end
end

local function heeftHengel(player: Player): boolean
	for _, plek in { player:FindFirstChildOfClass("Backpack"), player.Character } do
		if plek and plek:FindFirstChild("Hengel") then
			return true
		end
	end
	return false
end

-- De visplek bouwen ---------------------------------------------------------------------
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local HOUT = rgb(170, 120, 75)
local HOUT_DONKER = rgb(120, 80, 50)

local function P(parent: Instance, naam: string, size: Vector3, cf: CFrame, kleur: Color3, mat: Enum.Material?, vorm: string?, botst: boolean?): Part
	local p = Instance.new("Part")
	p.Name = naam
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = kleur
	p.Material = mat or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = botst ~= false
	p.CanTouch = false
	if vorm == "cil" then
		p.Shape = Enum.PartType.Cylinder
	elseif vorm == "bol" then
		p.Shape = Enum.PartType.Ball
	end
	p.Parent = parent
	return p
end

-- Staande paal: cf = onderkant
local function paal(parent: Instance, cf: CFrame, hoog: number, dik: number, kleur: Color3, mat: Enum.Material?)
	return P(parent, "Paal", Vector3.new(hoog, dik, dik), cf * CFrame.new(0, hoog / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), kleur, mat or M.Wood, "cil")
end

local function bordTekst(part: BasePart, tekst: string, kleur: Color3, achter: boolean?)
	for _, face in achter and { Enum.NormalId.Front, Enum.NormalId.Back } or { Enum.NormalId.Front } do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 40
		sg.LightInfluence = 0.3
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Text = tekst
		l.TextScaled = true
		l.Font = Enum.Font.FredokaOne
		l.TextColor3 = kleur
		l.TextStrokeTransparency = 0
		l.TextStrokeColor3 = rgb(40, 40, 90)
		l.Parent = sg
		sg.Parent = part
	end
end

local function prompt(part: BasePart, actie: string, object: string, afstand: number?): ProximityPrompt
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = actie
	pp.ObjectText = object
	pp.HoldDuration = 0
	pp.MaxActivationDistance = afstand or 8
	pp.RequiresLineOfSight = false
	pp.Parent = part
	return pp
end

local function verkoop(player: Player)
	local d = data[player]
	if not d then
		return
	end
	if #d.emmer == 0 then
		bericht(player, "Je emmer is leeg. Vang eerst een paar vissen!", false)
		return
	end
	local som, n = 0, #d.emmer
	for _, v in d.emmer do
		som += v.waarde
	end
	d.emmer = {}
	d.vuil = true
	api.munten(player, som)
	bericht(player, "Je verkocht " .. n .. (n == 1 and " vis" or " vissen") .. " voor " .. som .. " munten!")
	infoEv:FireClient(player, { verkocht = som })
	info(player)
end

local function bouwVisplek(i: number, j: number, parent: Instance)
	local v = Uitjes.Visplek(i, j)
	local model = Instance.new("Model")
	model.Name = "Visplek"
	local cf = v.cf -- begin van de steiger, -Z = het meer in
	local DEK = 0.55 -- midden van de planken
	local lengte = 1.5 + v.loop
	-- Looppad
	local n = math.floor(lengte / 0.85)
	for a = 0, n - 1 do
		local kleur = a % 3 == 0 and HOUT_DONKER or HOUT
		P(model, "Plank", Vector3.new(4, 0.3, 0.75), cf * CFrame.new(0, DEK, -(a + 0.5) * lengte / n), kleur, M.WoodPlanks)
	end
	P(model, "Balk", Vector3.new(0.4, 0.3, lengte), cf * CFrame.new(-1.8, DEK - 0.3, -lengte / 2), HOUT_DONKER, M.Wood)
	P(model, "Balk", Vector3.new(0.4, 0.3, lengte), cf * CFrame.new(1.8, DEK - 0.3, -lengte / 2), HOUT_DONKER, M.Wood)
	for z = 3, lengte, 4 do
		for _, x in { -1.9, 1.9 } do
			paal(model, cf * CFrame.new(x, -9, -z), 11.2, 0.45, HOUT_DONKER)
		end
	end
	-- Touwen langs het looppad
	for _, x in { -1.9, 1.9 } do
		P(model, "Touw", Vector3.new(lengte - 2, 0.12, 0.12), cf * CFrame.new(x, 1.9, -(lengte + 2) / 2) * CFrame.Angles(0, math.rad(90), 0), rgb(230, 215, 170), M.Fabric, "cil", false)
	end
	-- Platform
	local pf = v.platform
	local PD, PB = v.PD, v.PB
	for a = 0, math.floor(PD / 0.85) - 1 do
		local kleur = a % 3 == 1 and HOUT_DONKER or HOUT
		P(model, "Plank", Vector3.new(PB, 0.3, 0.8), pf * CFrame.new(0, DEK, PD / 2 - (a + 0.5) * 0.85), kleur, M.WoodPlanks)
	end
	for _, x in { -PB / 2 + 0.3, 0, PB / 2 - 0.3 } do
		for _, z in { -PD / 2 + 0.3, 0, PD / 2 - 0.3 } do
			paal(model, pf * CFrame.new(x, -9, z), 9.6 + (math.abs(x) > 1 and 1.6 or 0), 0.5, HOUT_DONKER)
		end
	end
	-- Reling aan de zijkanten, voor een lage rand zodat je eroverheen kunt vissen
	for _, x in { -PB / 2 + 0.3, PB / 2 - 0.3 } do
		P(model, "Reling", Vector3.new(0.25, 0.25, PD), pf * CFrame.new(x, 2.1, 0), HOUT, M.Wood)
	end
	P(model, "Rand", Vector3.new(PB, 0.35, 0.35), pf * CFrame.new(0, 0.85, -PD / 2 + 0.2), HOUT_DONKER, M.Wood)
	-- Bankje voorin, met uitzicht over het meer
	local bank = pf * CFrame.new(3.5, DEK + 0.15, -PD / 2 + 2.2)
	P(model, "Zitting", Vector3.new(3.2, 0.25, 0.9), bank * CFrame.new(0, 0.75, 0), rgb(70, 140, 210), M.Wood)
	P(model, "Leuning", Vector3.new(3.2, 0.8, 0.2), bank * CFrame.new(0, 1.3, 0.45), rgb(70, 140, 210), M.Wood)
	for _, x in { -1.3, 1.3 } do
		P(model, "Poot", Vector3.new(0.25, 0.75, 0.8), bank * CFrame.new(x, 0.37, 0), HOUT_DONKER, M.Wood)
	end
	-- Lantaarns
	for _, x in { -PB / 2 + 0.3, PB / 2 - 0.3 } do
		local voet = pf * CFrame.new(x, DEK + 0.15, -PD / 2 + 0.3)
		paal(model, voet, 4.2, 0.3, rgb(50, 50, 60), M.Metal)
		local lamp = P(model, "Lamp", Vector3.new(0.7, 0.7, 0.7), voet * CFrame.new(0, 4.4, 0), rgb(255, 230, 150), M.Neon, "bol", false)
		local licht = Instance.new("PointLight")
		licht.Range = 14
		licht.Brightness = 1.2
		licht.Color = rgb(255, 220, 150)
		licht.Parent = lamp
		CollectionService:AddTag(lamp, "NachtLicht")
	end
	-- Reddingsboei aan een paal
	local boei = pf * CFrame.new(PB / 2 - 0.1, 1.9, 1.5)
	for a = 0, 7 do
		local h = a / 8 * math.pi * 2
		P(model, "Boei", Vector3.new(0.32, 0.55, 0.32), boei * CFrame.Angles(h, 0, 0) * CFrame.new(0, 0.55, 0), a % 2 == 0 and rgb(230, 50, 50) or rgb(255, 255, 255), M.SmoothPlastic, nil, false)
	end

	-- Viskraam links achter op het platform
	local kraam = pf * CFrame.new(-PB / 2 + 3, DEK + 0.15, PD / 2 - 2.2) * CFrame.Angles(0, math.rad(180), 0)
	local toonbank = P(model, "Toonbank", Vector3.new(4.6, 1.6, 1.3), kraam * CFrame.new(0, 0.8, 0), rgb(60, 130, 210), M.Wood)
	P(model, "Blad", Vector3.new(4.8, 0.2, 1.5), kraam * CFrame.new(0, 1.7, 0), rgb(240, 240, 245), M.SmoothPlastic)
	P(model, "IJs", Vector3.new(3.6, 0.15, 1.0), kraam * CFrame.new(0, 1.85, 0), rgb(220, 245, 255), M.Ice, nil, false)
	for a, id in { "Zonnebaars", "Forel", "Bliek" } do
		local vis = Uitjes.MaakVis(id, 1.1)
		vis:PivotTo(kraam * CFrame.new(-1.3 + (a - 1) * 1.3, 2.05, 0) * CFrame.Angles(math.rad(90), 0, math.rad(15 * a)))
		vis.Parent = model
	end
	for _, x in { -2.2, 2.2 } do
		for _, z in { -0.6, 1.6 } do
			paal(model, kraam * CFrame.new(x, 0, z), 4, 0.22, rgb(255, 255, 255), M.SmoothPlastic)
		end
	end
	for a = 0, 5 do
		P(model, "Luifel", Vector3.new(0.8, 0.2, 2.8), kraam * CFrame.new(-2 + a * 0.8, 4.1, 0.5) * CFrame.Angles(math.rad(-12), 0, 0), a % 2 == 0 and rgb(60, 130, 230) or rgb(255, 255, 255), M.Fabric, nil, false)
	end
	local bord = P(model, "Bord", Vector3.new(4.4, 1.1, 0.2), kraam * CFrame.new(0, 4.9, -0.7), rgb(255, 217, 15), M.SmoothPlastic, nil, false)
	-- het bord kijkt naar de speler (de voorkant van de kraam)
	bord.CFrame = bord.CFrame * CFrame.Angles(0, math.rad(180), 0)
	bordTekst(bord, "VERSE VIS", rgb(40, 90, 200), true)
	local bordVis = Uitjes.MaakVis("Koning", 2.2)
	bordVis:PivotTo(kraam * CFrame.new(0, 6.1, -0.7) * CFrame.Angles(0, math.rad(90), 0))
	bordVis.Parent = model
	Uitjes.MaakPoppetje(kraam * CFrame.new(0, 0, 1.4) * CFrame.Angles(0, math.rad(180), 0), {
		naam = "Visboer Bert",
		shirt = rgb(240, 240, 240),
		broek = rgb(70, 110, 70),
		schort = rgb(60, 130, 210),
		hoed = "visser",
	}, model)
	local pp = prompt(toonbank, "Verkoop je vissen", "Viskraam")
	pp.Triggered:Connect(verkoop)

	-- Hengelrek rechts achter
	local rek = pf * CFrame.new(PB / 2 - 2.2, DEK + 0.15, PD / 2 - 1.2) * CFrame.Angles(0, math.rad(180), 0)
	local rekBalk = P(model, "Rek", Vector3.new(3, 0.3, 0.4), rek * CFrame.new(0, 1.4, 0.2), HOUT_DONKER, M.Wood)
	P(model, "Rek", Vector3.new(3, 0.3, 0.6), rek * CFrame.new(0, 0.15, 0.2), HOUT_DONKER, M.Wood)
	for a = -1, 1 do
		P(model, "Hengel", Vector3.new(0.12, 3.6, 0.12), rek * CFrame.new(a * 0.9, 1.8, 0.1) * CFrame.Angles(math.rad(-8), 0, 0), HOUT, M.Wood, nil, false)
		P(model, "Molen", Vector3.new(0.2, 0.35, 0.35), rek * CFrame.new(a * 0.9 + 0.12, 0.9, 0), rgb(200, 60, 60), M.Metal, "cil", false)
	end
	local rekBord = P(model, "Bord", Vector3.new(3, 0.8, 0.15), rek * CFrame.new(0, 2.4, 0.35), rgb(255, 255, 255), M.SmoothPlastic, nil, false)
	rekBord.CFrame = rekBord.CFrame * CFrame.Angles(0, math.rad(180), 0)
	bordTekst(rekBord, "HENGELS GRATIS!", rgb(220, 60, 60), true)
	local rp = prompt(rekBalk, "Pak een hengel", "Hengelrek")
	rp.Triggered:Connect(function(player)
		if heeftHengel(player) then
			bericht(player, "Je hebt al een hengel! Pak hem onderin (toets 1) en klik op het water.")
		else
			geefHengel(player)
			bericht(player, "Je hebt een hengel! Pak hem (toets 1) en klik op het water om te vissen.")
		end
	end)

	-- Poort met "VISPLEK" bij het begin van de steiger
	for _, x in { -2.3, 2.3 } do
		paal(model, cf * CFrame.new(x, -1, -0.5), 6.6, 0.55, HOUT_DONKER)
	end
	local poort = P(model, "Poortbord", Vector3.new(5.6, 1.3, 0.3), cf * CFrame.new(0, 5.1, -0.5), rgb(60, 130, 230), M.Wood, nil, false)
	-- voorkant naar de stad (de +Z kant van cf)
	poort.CFrame = poort.CFrame * CFrame.Angles(0, math.rad(180), 0)
	bordTekst(poort, "VISPLEK", rgb(255, 217, 15), true)
	local poortVis = Uitjes.MaakVis("Goudkarper", 2.4)
	poortVis:PivotTo(cf * CFrame.new(0, 6.6, -0.5) * CFrame.Angles(0, math.rad(90), math.rad(10)))
	poortVis.Parent = model

	model.Parent = parent

	-- Het bootje van het landschap niet tegen de steiger aan laten liggen
	local dal = parent:FindFirstChild("Dal_" .. i .. "_" .. j)
	local boot = dal and dal:FindFirstChild("Bootje")
	if boot and boot:IsA("Model") then
		local p = boot:GetPivot().Position
		local mid = pf.Position
		if Vector3.new(p.X - mid.X, 0, p.Z - mid.Z).Magnitude < 16 then
			local naar = p + v.richting * 16
			if Landschap.Soort(math.floor(naar.X / Config.CellSize), math.floor(naar.Z / Config.CellSize)) == "water" then
				boot:PivotTo(boot:GetPivot() + v.richting * 16)
			end
		end
	end
end

-- De ziplijntoren bouwen ----------------------------------------------------------------
local function bouwZiplijn(i: number, j: number, parent: Instance)
	local z = Uitjes.Ziplijn(i, j)
	local model = Instance.new("Model")
	model.Name = "Ziplijn"
	local naar = Vector3.new(z.eind.X - z.voet.X, 0, z.eind.Z - z.voet.Z).Unit
	local cf = CFrame.lookAt(z.voet, z.voet + naar) -- -Z = naar het meer
	local H = z.hoog
	local B = 6 -- breedte van de toren
	local onder = -6
	for _, x in { -B / 2, B / 2 } do
		for _, zz in { -B / 2, B / 2 } do
			paal(model, cf * CFrame.new(x, onder, zz), H - onder + 0.2, 0.6, HOUT_DONKER)
		end
	end
	-- kruisbalken
	for y = 3, H - 2, 5 do
		for _, kant in { -1, 1 } do
			P(model, "Balk", Vector3.new(B, 0.35, 0.35), cf * CFrame.new(0, y, kant * B / 2), HOUT, M.Wood)
			P(model, "Balk", Vector3.new(0.35, 0.35, B), cf * CFrame.new(kant * B / 2, y + 1.5, 0), HOUT, M.Wood)
		end
	end
	-- vloer bovenin
	P(model, "Vloer", Vector3.new(B + 0.6, 0.4, B + 0.6), cf * CFrame.new(0, H, 0), HOUT, M.WoodPlanks)
	-- leuning aan 3 kanten (de kant naar het meer is open)
	for _, kant in { -1, 1 } do
		P(model, "Leuning", Vector3.new(0.3, 1.6, B + 0.6), cf * CFrame.new(kant * (B / 2 + 0.15), H + 1, 0), rgb(230, 70, 60), M.Wood)
	end
	P(model, "Leuning", Vector3.new(B - 2.2, 1.6, 0.3), cf * CFrame.new(-1.6, H + 1, B / 2 + 0.15), rgb(230, 70, 60), M.Wood)
	-- ladder aan de achterkant (TrussPart = klimmen)
	local ladderH = math.floor((H - onder + 2) / 2) * 2
	local ladder = Instance.new("TrussPart")
	ladder.Name = "Ladder"
	ladder.Anchored = true
	ladder.Size = Vector3.new(2, ladderH, 2)
	ladder.CFrame = cf * CFrame.new(B / 2 - 1.6, H + 1.5 - ladderH / 2, B / 2 + 1.1)
	ladder.Color = rgb(255, 200, 60)
	ladder.Parent = model
	-- dak met vlag
	for _, x in { -B / 2, B / 2 } do
		paal(model, cf * CFrame.new(x, H, B / 2), 4.5, 0.4, HOUT_DONKER)
	end
	P(model, "Dak", Vector3.new(B + 1, 0.3, 3), cf * CFrame.new(0, H + 4.6, B / 2 - 1) * CFrame.Angles(math.rad(10), 0, 0), rgb(230, 70, 60), M.Wood)
	paal(model, cf * CFrame.new(-B / 2, H + 4.6, B / 2), 4, 0.15, rgb(240, 240, 240), M.Metal)
	P(model, "Vlag", Vector3.new(0.1, 1.2, 2), cf * CFrame.new(-B / 2, H + 7.8, B / 2 - 1.05), rgb(255, 217, 15), M.Fabric, nil, false)
	-- startpunt (de client maakt hier de knop "Ziplijn!")
	local start = P(model, "ZipStart", Vector3.new(3, 0.2, 2), cf * CFrame.new(0, H + 0.3, -B / 2 + 1.2), rgb(80, 200, 90), M.SmoothPlastic, nil, false)
	start:SetAttribute("I", i)
	start:SetAttribute("J", j)
	CollectionService:AddTag(start, "ZipStart")
	-- kabel van de toren naar de paal in het meer
	local a = (cf * CFrame.new(0, H + 5.2, -B / 2)).Position
	local b = z.eind + Vector3.new(0, 1.5, 0)
	start:SetAttribute("KabelA", a)
	start:SetAttribute("KabelB", b)
	for _, x in { -1.2, 1.2 } do
		paal(model, cf * CFrame.new(x, H, -B / 2), 5.4, 0.35, rgb(60, 60, 70), M.Metal)
	end
	P(model, "Kabelbalk", Vector3.new(2.8, 0.35, 0.35), cf * CFrame.new(0, H + 5.2, -B / 2), rgb(60, 60, 70), M.Metal)
	local lengte = (b - a).Magnitude
	P(model, "Kabel", Vector3.new(lengte, 0.12, 0.12), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), rgb(40, 40, 45), M.Metal, "cil", false)
	-- paal in het water
	paal(model, CFrame.new(z.eind.X, -9, z.eind.Z), z.eind.Y + 11, 0.6, rgb(60, 60, 70), M.Metal)
	P(model, "Boei", Vector3.new(1.4, 1.4, 1.4), CFrame.new(z.eind.X, Landschap.WaterY + 0.2, z.eind.Z), rgb(255, 120, 30), M.SmoothPlastic, "bol", false)
	-- bord onderaan
	local bordVoet = cf * CFrame.new(B / 2 - 1.6, 0, B / 2 + 3.4)
	paal(model, bordVoet * CFrame.new(-1.2, -1, 0), 4.6, 0.3, HOUT_DONKER)
	paal(model, bordVoet * CFrame.new(1.2, -1, 0), 4.6, 0.3, HOUT_DONKER)
	local bord = P(model, "Bord", Vector3.new(3.4, 1.4, 0.2), bordVoet * CFrame.new(0, 2.8, 0), rgb(255, 217, 15), M.Wood, nil, false)
	bordTekst(bord, "ZIPLIJN!\nKlim de ladder op", rgb(220, 60, 60), true)
	model.Parent = parent
end

function Pret.Dal(i: number, j: number, parent: Instance)
	local ok, err = pcall(bouwVisplek, i, j, parent)
	if not ok then
		warn("Visplek bouwen mislukt:", err)
	end
	ok, err = pcall(bouwZiplijn, i, j, parent)
	if not ok then
		warn("Ziplijn bouwen mislukt:", err)
	end
end

-- Vissen ---------------------------------------------------------------------------------
local rng = Random.new()

local function rootVan(player: Player): BasePart?
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

werpFn.OnServerInvoke = function(player: Player, doel: any)
	local d = data[player]
	local root = rootVan(player)
	if not d or not root or typeof(doel) ~= "Vector3" then
		return false, "Even wachten..."
	end
	if (Vector3.new(doel.X, root.Position.Y, doel.Z) - root.Position).Magnitude > Uitjes.WerpAfstand + 8 then
		return false, "Dat is te ver weg!"
	end
	local CS = Config.CellSize
	local gx, gz = math.floor(doel.X / CS), math.floor(doel.Z / CS)
	if Landschap.Soort(gx, gz) ~= "water" then
		return false, "Gooi je lijn in het water!"
	end
	local geluk = 0
	local i, j = Uitjes.DalVan(doel)
	local plek = Uitjes.Visplek(i, j)
	local bijPlek = (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(plek.platform.X, 0, plek.platform.Z)).Magnitude < 30
	if bijPlek then
		geluk += 1
	end
	local aas = d.aas > 0
	if aas then
		d.aas -= 1
		d.vuil = true
		geluk += 1
	end
	if d.goud then
		geluk += 1
	end
	local water = Landschap.IsMeer(gx, gz) and "meer" or "rivier"
	local vis = Uitjes.KiesVis(geluk, water, Uitjes.IsNacht(Lighting.ClockTime), function()
		return rng:NextNumber()
	end)
	local kg = math.floor(rng:NextNumber(vis.kg[1], vis.kg[2]) * 10 + 0.5) / 10
	local beet = rng:NextNumber(2.5, 7) * (aas and 0.6 or 1)
	local id = (d.cast and d.cast.id or 0) + 1
	d.cast = { id = id, t0 = os.clock(), beet = beet, vis = vis, kg = kg }
	if aas then
		info(player)
	end
	return true, id, beet, vis.moeite, bijPlek, aas
end

mislukt.OnServerEvent:Connect(function(player: Player)
	local d = data[player]
	if d then
		d.cast = nil
	end
end)

vangstFn.OnServerInvoke = function(player: Player, id: any)
	local d = data[player]
	if not d or not d.cast or d.cast.id ~= id then
		return false
	end
	local c = d.cast
	d.cast = nil
	local verstreken = os.clock() - c.t0
	if verstreken < c.beet + 0.8 or verstreken > c.beet + 90 then
		return false
	end
	local vis = c.vis
	local res = { id = vis.id, kg = c.kg, waarde = Uitjes.Waarde(vis, c.kg), nieuw = false, record = false }
	if vis.schat then
		local munten = rng:NextInteger(25, 90)
		res.waarde = munten
		api.munten(player, munten)
	elseif #d.emmer >= Uitjes.EmmerMax then
		res.vol = true
	else
		table.insert(d.emmer, { id = vis.id, kg = c.kg, waarde = res.waarde })
	end
	local b = d.boek[vis.id]
	if not b then
		res.nieuw = true
		d.boek[vis.id] = { n = 1, kg = c.kg }
	else
		b.n += 1
		if c.kg > b.kg then
			b.kg = c.kg
			res.record = not vis.rommel and not vis.schat
		end
	end
	d.vuil = true
	info(player)
	return true, res
end

-- Sterren ----------------------------------------------------------------------------------
sterFn.OnServerInvoke = function(player: Player, i: any, j: any, n: any)
	local d = data[player]
	local root = rootVan(player)
	if not d or not root or type(i) ~= "number" or type(j) ~= "number" or type(n) ~= "number" then
		return false
	end
	if i ~= math.floor(i) or j ~= math.floor(j) or math.abs(i) > 50 or math.abs(j) > 50 then
		return false
	end
	local lijst = Uitjes.Sterren(i, j)
	local ster = lijst[n]
	if not ster or (ster.pos - root.Position).Magnitude > 12 then
		return false
	end
	local key = i .. "," .. j .. "," .. n
	local nu = os.time()
	if d.sterren[key] and nu - d.sterren[key] < Uitjes.SterWacht then
		return false
	end
	d.sterren[key] = nu
	d.vuil = true
	api.munten(player, ster.waarde)
	-- Allemaal gevonden?
	local gevonden = 0
	for m = 1, #lijst do
		local t = d.sterren[i .. "," .. j .. "," .. m]
		if t and nu - t < Uitjes.SterWacht then
			gevonden += 1
		end
	end
	local bonus = 0
	local dk = i .. "," .. j
	if gevonden == #lijst and (not d.bonus[dk] or nu - d.bonus[dk] > 3600) then
		d.bonus[dk] = nu
		bonus = Uitjes.SterBonus
		api.munten(player, bonus)
	end
	info(player)
	return true, ster.waarde, gevonden, #lijst, bonus
end

-- Winkelen -----------------------------------------------------------------------------
koopFn.OnServerInvoke = function(player: Player, id: any)
	local d = data[player]
	local item = type(id) == "string" and Uitjes.Items[id]
	if not d or not item or item.prijs <= 0 then
		return false, "Dat kun je hier niet kopen"
	end
	if id == "GoudenHengel" and d.goud then
		return false, "Je hebt al een gouden hengel!"
	end
	if ETEN_MODEL[id] and aantalEten(player) >= 6 then
		return false, "Je rugzak zit vol. Eet eerst iets op!"
	end
	if not api.munten(player, -item.prijs) then
		return false, "Je hebt niet genoeg munten"
	end
	if id == "Aas" then
		d.aas += 10
		d.vuil = true
		info(player)
		return true, "Je hebt 10 visaas! Vissen bijten nu sneller."
	elseif id == "GoudenHengel" then
		d.goud = true
		d.vuil = true
		geefHengel(player)
		info(player)
		return true, "Je hebt een gouden hengel! Zeldzame vissen, wij komen eraan!"
	end
	geefEten(player, id)
	return true, "Gekocht: " .. item.naam .. "! Pak het onderin (je rugzak) en klik om te " .. (item.eten and "eten." or "gebruiken.")
end

snackFn.OnServerInvoke = function(player: Player)
	local d = data[player]
	if not d then
		return false, ""
	end
	if os.clock() - d.snack < 30 then
		return false, "De koelkast is even leeg. Probeer het straks nog eens!"
	end
	if aantalEten(player) >= 6 then
		return false, "Je rugzak zit vol. Eet eerst iets op!"
	end
	d.snack = os.clock()
	geefEten(player, "Appel")
	return true, "Je pakte een appel uit de koelkast!"
end

-- Spelers ----------------------------------------------------------------------------------
local function erbij(player: Player)
	local d: Data = {
		emmer = {},
		boek = {},
		aas = 0,
		goud = false,
		sterren = {},
		bonus = {},
		snack = -100,
		cast = nil,
		laden = store == nil,
		vuil = false,
	}
	data[player] = d
	if store then
		local ok, opgeslagen = pcall(function()
			return store:GetAsync(tostring(player.UserId))
		end)
		if ok then
			d.laden = true
			if type(opgeslagen) == "table" then
				if type(opgeslagen.emmer) == "table" then
					for _, v in opgeslagen.emmer do
						if type(v) == "table" and Uitjes.ById[v.id] and type(v.kg) == "number" and type(v.waarde) == "number" and #d.emmer < Uitjes.EmmerMax then
							table.insert(d.emmer, { id = v.id, kg = v.kg, waarde = v.waarde })
						end
					end
				end
				if type(opgeslagen.boek) == "table" then
					for id, b in opgeslagen.boek do
						if Uitjes.ById[id] and type(b) == "table" and type(b.n) == "number" and type(b.kg) == "number" then
							d.boek[id] = { n = b.n, kg = b.kg }
						end
					end
				end
				d.aas = type(opgeslagen.aas) == "number" and math.clamp(math.floor(opgeslagen.aas), 0, 9999) or 0
				d.goud = opgeslagen.goud == true
				if type(opgeslagen.sterren) == "table" then
					for k, t in opgeslagen.sterren do
						if type(k) == "string" and type(t) == "number" then
							d.sterren[k] = t
						end
					end
				end
			end
		end
	end
	if not player.Parent then
		return
	end
	-- Wie al een hengel had (gouden of gewone), krijgt hem meteen weer
	if d.goud or next(d.boek) then
		geefHengel(player)
	end
	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		info(player)
	end)
	info(player)
end

function Pret.Start(a)
	api = a
	Players.PlayerAdded:Connect(erbij)
	for _, p in Players:GetPlayers() do
		task.spawn(erbij, p)
	end
	Players.PlayerRemoving:Connect(function(player)
		opslaan(player)
		data[player] = nil
		tokens[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(60)
			for p in data do
				opslaan(p)
			end
		end
	end)
	game:BindToClose(function()
		for p in data do
			opslaan(p)
		end
	end)
end

return Pret
]==])

put("Script", "Main", SSS, [==[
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
]==])

put("LocalScript", "Client", SPS, [==[
-- Client: HUD, bouwmenu met categorieen, land kopen, slopen en plaatsen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Gebouwen = require(ReplicatedStorage.Shared:WaitForChild("Gebouwen"))
local Landschap = require(ReplicatedStorage.Shared:WaitForChild("Landschap"))
local Geluid = require(ReplicatedStorage.Shared:WaitForChild("Geluid"))
-- Vervoer voegt het tabblad "Vervoer" toe (spoor, station, bus, parkeren): eerst laden, dan het menu maken
local Vervoer = require(ReplicatedStorage.Shared:WaitForChild("Vervoer"))
Gebouwen.NachtLichten() -- 's nachts gaan de ramen branden
local remotes = ReplicatedStorage:WaitForChild("CityRemotes")
local parcels = workspace:WaitForChild("Parcels")

local player = Players.LocalPlayer
local mouse = player:GetMouse()

local INK = Color3.fromRGB(40, 40, 90)
local YELLOW = Color3.fromRGB(255, 217, 15)

local state = nil
local mode: string? = nil -- nil | "build" | "land" | "demolish"
local selected = nil
local ghost: Part? = nil
local buttons = {} -- knoppen van de getoonde categorie
local activeCat = 1
local infoGui: BillboardGui? = nil -- tekstje boven het spookgebouw (buren-bonus)
local infoLabel: TextLabel? = nil
local lastPreview = ""

local function fmt(n: number): string
	if n >= 1e9 then
		return string.format("%.1fB", n / 1e9)
	elseif n >= 1e6 then
		return string.format("%.1fM", n / 1e6)
	elseif n >= 1e4 then
		return string.format("%.1fK", n / 1e3)
	elseif n < 100 and n ~= math.floor(n) then
		return string.format("%.1f", n) -- bijv. 1.5 per seconde door buren-bonus
	end
	return tostring(math.floor(n))
end

-- UI -----------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "StadUI"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function label(parent, size, pos, textSize)
	local l = Instance.new("TextLabel")
	l.Size = size
	l.Position = pos
	l.BackgroundTransparency = 1
	l.TextColor3 = INK
	l.Font = Enum.Font.FredokaOne
	l.TextSize = textSize
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

local function style(frame: GuiObject, radius: number)
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, radius)
	local stroke = Instance.new("UIStroke", frame)
	stroke.Thickness = 3
	stroke.Color = INK
end

local function panel(parent, size, pos)
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = YELLOW
	f.BorderSizePixel = 0
	f.Parent = parent
	style(f, 12)
	return f
end

local function button(parent, size, text: string, color: Color3)
	local b = Instance.new("TextButton")
	b.Size = size
	b.BackgroundColor3 = color
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.FredokaOne
	b.TextSize = 14
	b.TextWrapped = true
	b.Text = text
	b.Parent = parent
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	return b
end

-- Rechtsboven: linksboven ligt het chatvenster van Roblox eroverheen.
local top = panel(gui, UDim2.fromOffset(340, 138), UDim2.new(1, -12, 0, 12))
top.AnchorPoint = Vector2.new(1, 0)
local coinsLabel = label(top, UDim2.new(1, -20, 0, 32), UDim2.fromOffset(12, 6), 26)
local cityLabel = label(top, UDim2.new(1, -20, 0, 22), UDim2.fromOffset(12, 40), 16)
local incomeLabel = label(top, UDim2.new(1, -20, 0, 22), UDim2.fromOffset(12, 64), 16)
incomeLabel.TextColor3 = Color3.fromRGB(30, 120, 50)
local powerLabel = label(top, UDim2.new(1, -20, 0, 22), UDim2.fromOffset(12, 88), 16)
local roadLabel = label(top, UDim2.new(1, -20, 0, 22), UDim2.fromOffset(12, 110), 16)
roadLabel.TextColor3 = Color3.fromRGB(190, 40, 40)

local toast = label(gui, UDim2.fromOffset(460, 30), UDim2.new(0.5, -230, 0, 20), 20)
toast.TextXAlignment = Enum.TextXAlignment.Center
toast.TextTransparency = 1
toast.TextStrokeTransparency = 0

local toastToken = 0
local function showToast(text: string, good: boolean)
	toastToken += 1
	local token = toastToken
	toast.Text = text
	toast.TextColor3 = good and Color3.fromRGB(140, 230, 140) or Color3.fromRGB(255, 120, 120)
	toast.TextTransparency = 0
	task.delay(2, function()
		if token == toastToken then
			toast.TextTransparency = 1
		end
	end)
end

-- Telefoon of tablet: kleiner menu, zodat je je stad nog ziet.
local SMALL = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local PANEL_H = SMALL and 120 or 146 -- één rij knoppen; scroll voor meer
local BTN_W = SMALL and 120 or 150

-- Onderpaneel: categorieen + lijst met gebouwen
local bottom = panel(gui, UDim2.new(1, -24, 0, PANEL_H), UDim2.new(0, 12, 1, -PANEL_H - 12))

-- Knop om het menu in en uit te klappen
local collapsed = false
local foldButton = button(gui, UDim2.fromOffset(80, 30), "Verberg", INK)
foldButton.Name = "Inklappen" -- voor het woesj-geluid
foldButton.AnchorPoint = Vector2.new(1, 1)
foldButton.TextSize = 14

local tabs = Instance.new("ScrollingFrame")
tabs.Size = UDim2.new(1, -(2 * BTN_W + 16), 0, 38)
tabs.Position = UDim2.fromOffset(8, 8)
tabs.BackgroundTransparency = 1
tabs.BorderSizePixel = 0
tabs.ScrollingDirection = Enum.ScrollingDirection.X
tabs.AutomaticCanvasSize = Enum.AutomaticSize.X
tabs.CanvasSize = UDim2.new()
tabs.ScrollBarThickness = 0
tabs.Parent = bottom
local tabsLayout = Instance.new("UIListLayout")
tabsLayout.FillDirection = Enum.FillDirection.Horizontal
tabsLayout.Padding = UDim.new(0, 6)
tabsLayout.Parent = tabs

local landButton = button(bottom, UDim2.fromOffset(BTN_W, 38), "", Color3.fromRGB(150, 100, 40))
landButton.AnchorPoint = Vector2.new(1, 0)
landButton.Position = UDim2.new(1, -BTN_W - 18, 0, 8)
local demoButton = button(bottom, UDim2.fromOffset(BTN_W, 38), "Slopen (50% terug)", Color3.fromRGB(190, 70, 60))
demoButton.AnchorPoint = Vector2.new(1, 0)
demoButton.Position = UDim2.new(1, -8, 0, 8)
demoButton.TextSize = 13

local grid = Instance.new("ScrollingFrame")
grid.Size = UDim2.new(1, -16, 1, -60)
grid.Position = UDim2.fromOffset(8, 52)
grid.BackgroundTransparency = 1
grid.BorderSizePixel = 0
grid.ScrollingDirection = Enum.ScrollingDirection.Y
grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
grid.CanvasSize = UDim2.new()
grid.ScrollBarThickness = 8
grid.Parent = bottom
local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = SMALL and UDim2.fromOffset(124, 58) or UDim2.fromOffset(150, 74)
gridLayout.CellPadding = UDim2.fromOffset(8, 8)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = grid

-- Knop om een gebouw te draaien (ook met de R-toets). Alleen zichtbaar tijdens het bouwen.
local DRAAI_STAPPEN = { "auto", 0, 3, 1, 2 } -- automatisch, dan met de klok mee
local DRAAI_PIJL = { [0] = "↑", [3] = "→", [1] = "↓", [2] = "←" }
local draaiStap = 1
local rotateButton = button(gui, UDim2.fromOffset(SMALL and 96 or 120, 30), "", Color3.fromRGB(70, 120, 200))
rotateButton.AnchorPoint = Vector2.new(1, 1)
rotateButton.TextSize = 14
rotateButton.Visible = false

-- nil = automatisch met de deur naar de weg, anders 0 = -Z, 1 = +Z, 2 = -X, 3 = +X
local function chosenFacing(): number?
	local stap = DRAAI_STAPPEN[draaiStap]
	return stap ~= "auto" and stap or nil
end
local function updateRotateText()
	local f = chosenFacing()
	rotateButton.Text = f and ("↻ Draai (R) " .. DRAAI_PIJL[f]) or "↻ Draai (R): auto"
end
local function rotate()
	draaiStap = draaiStap % #DRAAI_STAPPEN + 1
	updateRotateText()
end
rotateButton.Activated:Connect(rotate)
updateRotateText()

local function layoutPanel()
	local h = collapsed and 54 or PANEL_H
	bottom.Size = UDim2.new(1, -24, 0, h)
	bottom.Position = UDim2.new(0, 12, 1, -h - 12)
	grid.Visible = not collapsed
	foldButton.Text = collapsed and "Menu" or "Verberg"
	foldButton.Position = UDim2.new(1, -12, 1, -h - 16)
	rotateButton.Position = UDim2.new(1, -100, 1, -h - 16)
end
foldButton.Activated:Connect(function()
	collapsed = not collapsed
	layoutPanel()
end)
layoutPanel()

-- Gebouwen per categorie, gesorteerd op niveau en prijs
local byCat = {}
for i = 1, #Config.Categories do
	byCat[i] = {}
end
for _, def in Config.Buildings do
	table.insert(byCat[def.cat], def)
end
for _, list in byCat do
	table.sort(list, function(a, b)
		if a.tier ~= b.tier then
			return a.tier < b.tier
		end
		return a.cost < b.cost
	end)
end

-- Spookvorm onder de muis ---------------------------------------------------------
local rangePart: Part? = nil -- vierkant dat het bereik van een voorziening laat zien
local doorMarker: Model? = nil -- deurtje en pijl die laten zien waar de voordeur komt
local dragFolder: Folder? = nil -- voorbeeld van de weg die je aan het slepen bent
local dragCells: { { number } } = {}
local dragSeen: { [string]: boolean } = {}
local dragging = false
local dragCost = 0 -- wat de gesleepte weg kost (bruggen zijn duurder)

local function clearDrag()
	dragging = false
	dragCells, dragSeen = {}, {}
	dragCost = 0
	lastPreview = ""
	if dragFolder then
		dragFolder:Destroy()
		dragFolder = nil
	end
end

local function clearGhost()
	if ghost then
		ghost:Destroy()
		ghost = nil
	end
	if rangePart then
		rangePart:Destroy()
		rangePart = nil
	end
	if doorMarker then
		doorMarker:Destroy()
		doorMarker = nil
	end
	rotateButton.Visible = false
	clearDrag()
	infoGui, infoLabel, lastPreview = nil, nil, ""
	mode, selected = nil, nil
	mouse.TargetFilter = nil
end

-- In een auto stappen: bouw- of sloopmodus uit, anders rijdt de spookdoos mee.
local function letOpInstappen(char: Model)
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if hum then
		hum:GetPropertyChangedSignal("SeatPart"):Connect(function()
			if hum.SeatPart then
				clearGhost()
			end
		end)
	end
end
if player.Character then
	task.spawn(letOpInstappen, player.Character)
end
player.CharacterAdded:Connect(letOpInstappen)

local function makeGhost(size: Vector3)
	local g = Instance.new("Part")
	g.Anchored = true
	g.CanCollide = false
	g.CanQuery = false
	g.Transparency = 0.5
	g.Material = Enum.Material.Neon
	g.Size = size
	g.Parent = workspace
	ghost = g
	mouse.TargetFilter = g
end

local function selectBuilding(def)
	clearGhost()
	mode, selected = "build", def
	makeGhost(Vector3.new(def.cells[1] * Config.CellSize, math.max(def.height, 0.6), def.cells[2] * Config.CellSize))
	if not def.isRoad and not def.isRail and def.cat ~= Config.CatPower then
		-- Deurtje + pijl op de grond: zo zie je welke kant de voordeur op komt
		local m = Instance.new("Model")
		m.Name = "Voordeur"
		for _, info in { { "Deur", Vector3.new(2, 3.4, 0.4), Color3.fromRGB(120, 75, 45) }, { "Pijl", Vector3.new(2.4, 0.3, 2), Color3.fromRGB(255, 220, 60) } } do
			local p = Instance.new("Part")
			p.Name = info[1]
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Size = info[2]
			p.Color = info[3]
			p.Material = Enum.Material.Neon
			p.Parent = m
		end
		m.Parent = workspace
		doorMarker = m
		rotateButton.Visible = true
	end
	local r = Config.ServiceRange(def)
	if r > 0 then
		local cs = Config.CellSize
		local p = Instance.new("Part")
		p.Name = "Bereik"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Transparency = 0.75
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(90, 180, 255)
		p.Size = Vector3.new((def.cells[1] + 2 * r) * cs, 0.2, (def.cells[2] + 2 * r) * cs)
		p.Parent = workspace
		rangePart = p
	end
end

local function selectLand()
	clearGhost()
	mode = "land"
	makeGhost(Vector3.new(Config.ParcelSize, 1, Config.ParcelSize))
end

local function selectDemolish()
	clearGhost()
	mode = "demolish"
	makeGhost(Vector3.new(Config.CellSize, 6, Config.CellSize))
end

landButton.Activated:Connect(function()
	if mode == "land" then
		clearGhost()
	else
		selectLand()
	end
end)
demoButton.Activated:Connect(function()
	if mode == "demolish" then
		clearGhost()
	else
		selectDemolish()
	end
end)

-- Lijst opbouwen ---------------------------------------------------------------------
local function refreshUI()
	if not state then
		return
	end
	coinsLabel.Text = "💰 " .. fmt(math.floor(state.coins)) -- hele munten
	cityLabel.Text = string.format("%s · %s inwoners", Config.Tiers[state.tier].name, fmt(state.pop))
	incomeLabel.Text = "+" .. fmt(state.income) .. " per seconde"
	local supply, demand = state.stroom or 0, state.stroomNodig or 0
	if demand > supply then
		local pct = math.floor((Config.StroomFactor(supply, demand) - 1) * 100 + 0.5)
		powerLabel.Text = string.format("⚡ %s / %s  Te weinig stroom! (+%d%%)", fmt(demand), fmt(supply), pct)
		powerLabel.TextColor3 = Color3.fromRGB(190, 40, 40)
	else
		local pct = math.floor(Config.StroomBonus * 100 + 0.5)
		powerLabel.Text = string.format("⚡ Stroom %s/%s · inkomen +%d%%", fmt(demand), fmt(supply), pct)
		powerLabel.TextColor3 = Color3.fromRGB(40, 90, 170)
	end
	local noRoad = state.noRoad or 0
	roadLabel.Text = noRoad > 0 and string.format("🚧 %d gebouw%s zonder weg", noRoad, noRoad == 1 and "" or "en") or ""
	landButton.Text = string.format("Land kopen\n💰 %s (%d stuks)", fmt(state.parcelCost), state.parcelCount)
	for id, b in buttons do
		local def = Config.ById[id]
		if state.tier >= def.tier then
			local extra = ""
			if def.power > 0 then
				extra = "\n⚡ +" .. fmt(def.power) .. " stroom"
			elseif def.use > 0 then
				extra = "\n⚡ -" .. fmt(def.use)
			end
			if def.isRail then
				b.Text = string.format("%s · 💰 %s\nOver een weg: overweg\nSlepen · rechts = terug", def.name, fmt(def.cost))
			elseif def.isRoad then
				b.Text = string.format("%s · 💰 %s\n%s\nSlepen · rechts = terug", def.name, fmt(def.cost), def.desc or "")
			elseif def.income > 0 then
				b.Text = string.format("%s\n💰 %s · +%s/s%s", def.name, fmt(def.cost), fmt(def.income), extra)
			else
				b.Text = string.format("%s\n💰 %s%s", def.name, fmt(def.cost), extra)
			end
			b.BackgroundColor3 = state.coins >= def.cost and Color3.fromRGB(70, 130, 220) or Color3.fromRGB(120, 120, 135)
		else
			b.Text = string.format("%s\n🔒 %s", def.name, Config.Tiers[def.tier].name)
			b.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
		end
	end
end

local tabButtons = {}
local function showCategory(i: number)
	activeCat = i
	for j, tb in tabButtons do
		tb.BackgroundColor3 = j == i and INK or Color3.fromRGB(70, 130, 220)
	end
	for _, child in grid:GetChildren() do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	buttons = {}
	for order, def in byCat[i] do
		local b = button(grid, UDim2.new(), "", Color3.fromRGB(70, 130, 220))
		b.LayoutOrder = order
		b.TextSize = 13
		b.Activated:Connect(function()
			if state and state.tier >= def.tier then
				if selected == def then
					clearGhost()
				else
					selectBuilding(def)
				end
			else
				showToast("Nog niet ontgrendeld: bereik " .. Config.Tiers[def.tier].name, false)
			end
		end)
		buttons[def.id] = b
	end
	grid.CanvasPosition = Vector2.zero
	refreshUI()
end

for order, i in Config.TabOrder do
	local name = Config.Categories[i]
	local tb = button(tabs, UDim2.fromOffset(SMALL and 96 or 110, 36), string.format("%s (%d)", name, #byCat[i]), Color3.fromRGB(70, 130, 220))
	tb.LayoutOrder = order
	tb.Activated:Connect(function()
		showCategory(i)
	end)
	tabButtons[i] = tb
end
showCategory(Config.TabOrder[1])

local lastNotice = nil
remotes:WaitForChild("State").OnClientEvent:Connect(function(newState)
	state = newState
	refreshUI()
	if newState.notice and newState.notice ~= lastNotice then
		showToast(newState.notice, true)
	end
	lastNotice = newState.notice
end)

-- Plaatsen, land kopen en slopen ------------------------------------------------------
local function parcelPart(px: number, pz: number)
	return parcels:FindFirstChild(Config.ParcelName(px, pz))
end

local function owns(px: number, pz: number): boolean
	local p = parcelPart(px, pz)
	return p ~= nil and p:GetAttribute("OwnerId") == player.UserId
end

local function canBuy(px: number, pz: number): boolean
	if parcelPart(px, pz) or not Landschap.LandOk(px, pz) then
		return false
	end
	return owns(px + 1, pz) or owns(px - 1, pz) or owns(px, pz + 1) or owns(px, pz - 1)
end

local function footprintOwned(def, gx: number, gz: number): boolean
	for x = gx, gx + def.cells[1] - 1 do
		for z = gz, gz + def.cells[2] - 1 do
			if not owns(Config.ParcelOfCell(x), Config.ParcelOfCell(z)) then
				return false
			end
		end
	end
	return true
end

local GREEN = Color3.fromRGB(80, 255, 120)
local RED = Color3.fromRGB(255, 80, 80)

-- Waar wijst de speler naar? Met de muis is dat mouse.Hit, bij tikken een straal vanuit de camera.
local lastTouch: Vector2? = nil
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function worldAt(screenPos: Vector2): Vector3?
	local cam = workspace.CurrentCamera
	local ray = cam:ScreenPointToRay(screenPos.X, screenPos.Y)
	local ignore = {}
	if ghost then
		table.insert(ignore, ghost)
	end
	if player.Character then
		table.insert(ignore, player.Character)
	end
	rayParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 3000, rayParams)
	return hit and hit.Position or nil
end

local function pointer(): Vector3?
	local p = if lastTouch then worldAt(lastTouch) else mouse.Hit.Position
	-- Wijs je naar water? Dan raak je de bodem van de rivier. Neem dan de plek op
	-- grondhoogte (y = 0), anders schuift je brug een vakje op.
	if p and p.Y < -0.5 then
		local cam = workspace.CurrentCamera
		local ray = if lastTouch then cam:ScreenPointToRay(lastTouch.X, lastTouch.Y) else mouse.UnitRay
		if ray.Direction.Y < -0.01 then
			p = ray.Origin + ray.Direction * (-ray.Origin.Y / ray.Direction.Y)
		end
	end
	return p
end

-- Buren-bonus vooraf tonen ----------------------------------------------------------
-- We lezen de eigen gebouwen uit de wereld (attributen die de server zet).
local occCache = nil
local watchedFolder = nil

local function myFolder()
	local f = workspace:FindFirstChild("Stad_" .. player.Name)
	if f and f ~= watchedFolder then
		watchedFolder = f
		occCache = nil
		f.ChildAdded:Connect(function()
			occCache = nil
		end)
		f.ChildRemoved:Connect(function()
			occCache = nil
		end)
	end
	return f
end

local function getOcc()
	local f = myFolder()
	if occCache then
		return occCache
	end
	local occ = {}
	if f then
		for _, m in f:GetChildren() do
			local def = Config.ById[m:GetAttribute("BuildingId") or ""]
			if def then
				-- dwars gedraaide gebouwen nemen andere vakjes in (3x1 wordt 1x3)
				def = Gebouwen.Voetafdruk(def, m:GetAttribute("Richting"))
			end
			local gx, gz = m:GetAttribute("GX"), m:GetAttribute("GZ")
			if def and gx and gz then
				-- spoor = een overweg op deze weg; actief = false bij een station zonder spoor
				local rec = { def = def, gx = gx, gz = gz, model = m, spoor = m:GetAttribute("Spoor"), actief = m:GetAttribute("Actief") }
				for x = gx, gx + def.cells[1] - 1 do
					for z = gz, gz + def.cells[2] - 1 do
						occ[x .. "," .. z] = rec
					end
				end
			end
		end
	end
	occCache = occ
	return occ
end

local function lookup(x: number, z: number)
	return getOcc()[x .. "," .. z]
end

local function isRoadCell(x: number, z: number): boolean
	local rec = lookup(x, z)
	return rec ~= nil and rec.def.isRoad == true
end

local function isRailCell(x: number, z: number): boolean
	local rec = lookup(x, z)
	return rec ~= nil and (rec.def.isRail == true or rec.spoor == true)
end

-- Kun je hier een overweg maken? (spoor over een weg, of een weg over het spoor)
local function kruising(here, def, gx: number, gz: number): boolean
	if not here or Landschap.Soort(gx, gz) == "water" then
		return false
	end
	return (def.isRail == true and here.def.isRoad == true and not here.spoor) or (def.isRoad == true and here.def.isRail == true)
end

-- Weg slepen: elk vakje waar je overheen gaat wordt weg.
-- Tussen twee vakjes vullen we de gaten op, zonder schuine stappen.
local function addDragCell(gx: number, gz: number)
	local k = gx .. "," .. gz
	if dragSeen[k] or #dragCells >= 200 then
		return
	end
	dragSeen[k] = true
	table.insert(dragCells, { gx, gz })
	if not dragFolder then
		dragFolder = Instance.new("Folder")
		dragFolder.Name = "WegVoorbeeld"
		dragFolder.Parent = workspace
	end
	local cs = Config.CellSize
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 0.4
	p.Material = Enum.Material.Neon
	p.Size = Vector3.new(cs - 0.4, 0.5, cs - 0.4)
	p.Position = Vector3.new((gx + 0.5) * cs, 0.5, (gz + 0.5) * cs)
	-- Een andere soort weg mag je overbouwen (die wordt dan vervangen)
	local here = lookup(gx, gz)
	local kruis = kruising(here, selected, gx, gz)
	local vervang = here ~= nil and here.def.isRoad and selected.isRoad and here.def ~= selected
	local free = (here == nil or vervang or kruis) and owns(Config.ParcelOfCell(gx), Config.ParcelOfCell(gz)) and Landschap.Past(selected, gx, gz)
	local brug = Landschap.Soort(gx, gz) == "water"
	if kruis and selected.isRail then
		dragCost += Vervoer.OverwegKosten
	elseif here == nil or vervang or kruis then
		dragCost += Landschap.Kosten(selected, gx, gz)
	end
	-- Groen = weg/spoor, blauw = brug over water, geel = overweg, rood = kan niet
	p.Color = not free and Color3.fromRGB(255, 80, 80)
		or (kruis and Color3.fromRGB(255, 220, 60))
		or (brug and Color3.fromRGB(80, 180, 255) or Color3.fromRGB(80, 255, 120))
	p.Parent = dragFolder
end

local function dragTo(gx: number, gz: number)
	local last = dragCells[#dragCells]
	if not last then
		addDragCell(gx, gz)
		return
	end
	local x, z = last[1], last[2]
	local steps = 0
	while (x ~= gx or z ~= gz) and steps < 400 do
		steps += 1
		if math.abs(gx - x) >= math.abs(gz - z) then
			x += gx > x and 1 or -1
		else
			z += gz > z and 1 or -1
		end
		addDragCell(x, z)
	end
end


local function pctText(b: number): string
	local pct = math.floor(b * 100 + 0.5)
	return (pct >= 0 and "+" or "") .. pct .. "%"
end

local function clearHighlights()
	if ghost then
		for _, h in ghost:GetChildren() do
			if h:IsA("Highlight") then
				h:Destroy()
			end
		end
	end
end

local function highlight(model: Instance, good: boolean)
	if not ghost then
		return
	end
	local h = Instance.new("Highlight")
	h.Adornee = model
	h.FillColor = good and GREEN or RED
	h.OutlineColor = good and GREEN or RED
	h.FillTransparency = 0.6
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = ghost
end

local function updatePreview(def, gx: number, gz: number)
	-- Alleen opnieuw rekenen als de plek verandert of er iets gebouwd/gesloopt is
	local k = def.id .. ":" .. def.cells[1] .. ":" .. gx .. "," .. gz
	if k == lastPreview and occCache then
		return
	end
	if not infoGui and ghost then
		local bg = Instance.new("BillboardGui")
		bg.Size = UDim2.fromOffset(240, 90)
		bg.AlwaysOnTop = true
		bg.LightInfluence = 0
		bg.Parent = ghost
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.FredokaOne
		l.TextSize = 16
		l.TextColor3 = Color3.new(1, 1, 1)
		l.TextStrokeTransparency = 0
		l.TextWrapped = true
		l.TextYAlignment = Enum.TextYAlignment.Bottom
		l.Parent = bg
		infoGui, infoLabel = bg, l
	end
	if not (infoGui and infoLabel) then
		return
	end
	infoGui.StudsOffset = Vector3.new(0, def.height / 2 + 4, 0)
	clearHighlights()
	getOcc()
	lastPreview = k

	local landOk, landWhy = Landschap.Past(def, gx, gz)
	if not landOk then
		infoLabel.Text = "🚧 " .. landWhy
		infoLabel.TextColor3 = RED
		return
	end
	if (def.isRoad or def.isRail) and Landschap.Soort(gx, gz) == "water" then
		infoLabel.Text = "🌉 Brug over het water: " .. Landschap.Kosten(def, gx, gz) .. " munten per stuk"
		infoLabel.TextColor3 = Color3.fromRGB(140, 210, 255)
		return
	end
	if kruising(lookup(gx, gz), def, gx, gz) then
		infoLabel.Text = "🚦 Spoorwegovergang" .. (def.isRail and (": " .. Vervoer.OverwegKosten .. " munten") or "")
		infoLabel.TextColor3 = Color3.fromRGB(255, 220, 60)
		return
	end
	local mult, found = Config.NeighborEffects(def, gx, gz, lookup)
	local lines = {}
	local shown = 0
	local geenWeg = not def.isRoad and not def.isRail and not Config.HasRoad(def, gx, gz, isRoadCell)
	if def.needsRail and not Vervoer.HasRail(def, gx, gz, isRailCell) then
		table.insert(lines, geenWeg and "🚧 Geen spoor en geen weg ernaast! Spoor aan de ene kant, weg aan de andere" or "🚧 Geen spoor ernaast! Het perron komt aan de spoorkant")
	elseif geenWeg then
		table.insert(lines, "🚧 Geen weg ernaast!")
	end
	local range, rangeName = Config.ServiceRange(def)
	if range > 0 then
		table.insert(lines, "Bereik " .. rangeName .. ": " .. range .. " vakjes")
	end
	for _, f in found do
		table.insert(lines, pctText(f.regel.bonus) .. " " .. f.regel.naam)
		if shown < 15 then
			highlight(f.bron.model, f.regel.bonus > 0)
			shown += 1
		end
	end
	local helps, hurts = 0, 0
	for _, t in Config.NeighborTargets(def, gx, gz, lookup) do
		if t.regel.bonus > 0 then
			helps += 1
		else
			hurts += 1
		end
		if shown < 25 then
			highlight(t.doel.model, t.regel.bonus > 0)
			shown += 1
		end
	end
	if helps > 0 then
		table.insert(lines, "Helpt " .. helps .. " buur" .. (helps > 1 and "gebouwen" or "gebouw"))
	end
	if hurts > 0 then
		table.insert(lines, "Hindert " .. hurts .. " buur" .. (hurts > 1 and "gebouwen" or "gebouw"))
	end
	if #lines == 0 then
		infoLabel.Text = ""
		return
	end
	if string.find(lines[1], "Geen ", 1, true) then
		infoLabel.Text = table.concat(lines, "\n")
		infoLabel.TextColor3 = RED
		return
	end
	if def.income > 0 and #found > 0 then
		table.insert(lines, 1, "Inkomen " .. pctText(mult - 1) .. " (+" .. fmt(Config.BonusIncome(def.income, mult)) .. "/s)")
	end
	infoLabel.Text = table.concat(lines, "\n")
	infoLabel.TextColor3 = mult > 1 and GREEN or (mult < 1 and RED or Color3.new(1, 1, 1))
end

RunService.RenderStepped:Connect(function()
	if not (ghost and state) then
		return
	end
	local p = pointer()
	if not p then
		return
	end
	local cs = Config.CellSize
	if mode == "land" then
		local px, pz = Config.SnapParcel(p.X), Config.SnapParcel(p.Z)
		ghost.Position = Vector3.new((px + 0.5) * Config.ParcelSize, 0.8, (pz + 0.5) * Config.ParcelSize)
		ghost.Color = (canBuy(px, pz) and state.coins >= state.parcelCost) and GREEN or RED
	elseif mode == "build" and selected then
		-- Richting kiezen: zelf gedraaid, of automatisch met de voorgevel naar de weg.
		-- def wordt de voetafdruk op het land (bij -X/+X wisselen de vakjes).
		local def, gx, gz, f = selected, 0, 0, 0
		if selected.isRoad or selected.isRail or selected.cat == Config.CatPower then
			gx, gz = Config.SnapCell(def, p.X, p.Z)
		elseif chosenFacing() then
			f = chosenFacing() :: number
			def = Gebouwen.Voetafdruk(selected, f)
			gx, gz = Config.SnapCell(def, p.X, p.Z)
		else
			-- een station kijkt met het perron naar het spoor
			f, def, gx, gz = Gebouwen.KiesRichting(selected, p.X, p.Z, selected.needsRail and isRailCell or isRoadCell)
		end
		local size = Vector3.new(def.cells[1] * cs, ghost.Size.Y, def.cells[2] * cs)
		if ghost.Size ~= size then
			ghost.Size = size
			if rangePart then
				local r = Config.ServiceRange(selected)
				rangePart.Size = Vector3.new((def.cells[1] + 2 * r) * cs, 0.2, (def.cells[2] + 2 * r) * cs)
			end
		end
		ghost.Position = Vector3.new((gx + def.cells[1] / 2) * cs, ghost.Size.Y / 2 + 0.2, (gz + def.cells[2] / 2) * cs)
		local roadOk = def.isRoad or def.isRail or (Config.HasRoad(def, gx, gz, isRoadCell) and (not def.needsRail or Vervoer.HasRail(def, gx, gz, isRailCell)))
		local landOk = Landschap.Past(def, gx, gz)
		ghost.Color = (footprintOwned(def, gx, gz) and landOk and state.coins >= Landschap.Kosten(def, gx, gz) and roadOk) and GREEN or RED
		if rangePart then
			rangePart.Position = Vector3.new(ghost.Position.X, 0.45, ghost.Position.Z)
		end
		if doorMarker then
			local dir = Gebouwen.Richting[f]
			local half = (f >= 2 and def.cells[1] or def.cells[2]) * cs / 2
			local mid = Vector3.new(ghost.Position.X, 0, ghost.Position.Z)
			local deur = mid + dir * (half + 0.25) + Vector3.new(0, 1.9, 0)
			local pijl = mid + dir * (half + 1.4) + Vector3.new(0, 0.4, 0)
			doorMarker.Deur.CFrame = CFrame.lookAt(deur, deur + dir)
			doorMarker.Pijl.CFrame = CFrame.lookAt(pijl, pijl + dir)
		end
		if dragging and (def.isRoad or def.isRail) then
			dragTo(gx, gz)
			if infoLabel then
				infoLabel.Text = string.format("%d stukken %s · 💰 %s", #dragCells, def.isRail and "spoor" or "weg", fmt(dragCost))
				infoLabel.TextColor3 = state.coins >= dragCost and GREEN or RED
			end
		else
			updatePreview(def, gx, gz)
		end
	elseif mode == "demolish" then
		local gx, gz = math.floor(p.X / cs), math.floor(p.Z / cs)
		ghost.Position = Vector3.new((gx + 0.5) * cs, 3.2, (gz + 0.5) * cs)
		ghost.Color = Color3.fromRGB(255, 160, 40)
	end
end)

local function act(p: Vector3)
	local ok, msg
	local soort = mode
	if mode == "land" then
		ok, msg = remotes:WaitForChild("Buy"):InvokeServer(Config.SnapParcel(p.X), Config.SnapParcel(p.Z))
	elseif mode == "build" and selected then
		ok, msg = remotes:WaitForChild("Place"):InvokeServer(selected.id, p, chosenFacing())
	elseif mode == "demolish" then
		ok, msg = remotes:WaitForChild("Demolish"):InvokeServer(p)
	end
	if soort and (ok or msg) then
		Geluid.Actie(soort, ok)
	end
	if msg then
		showToast(msg, ok)
	end
end

-- Tikken: alleen een korte tik telt, slepen is de camera draaien.
local touchStart: Vector2? = nil
local touchTime = 0

-- Rechtermuisknop bij wegen: kort klikken = laatste weg ongedaan maken.
-- (Rechts ingedrukt houden en slepen draait nog steeds de camera.)
local rightStart: Vector2? = nil
local rightTime = 0

local function roadMode(): boolean
	return mode == "build" and selected ~= nil and (selected.isRoad == true or selected.isRail == true)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not state then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton2 and roadMode() then
		if dragging then
			-- Tijdens het slepen: deze weg niet bouwen
			clearDrag()
			showToast("Weg geannuleerd", true)
		else
			rightStart = UserInputService:GetMouseLocation()
			rightTime = os.clock()
		end
		return
	end
	if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.X then
		clearGhost()
	elseif input.KeyCode == Enum.KeyCode.R and doorMarker then
		rotate()
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 and mode == "build" and selected and (selected.isRoad or selected.isRail) then
		-- Weg: muis ingedrukt houden en slepen, loslaten om te bouwen
		lastTouch = nil
		clearDrag()
		dragging = true
		local p = pointer() or mouse.Hit.Position
		local gx, gz = Config.SnapCell(selected, p.X, p.Z)
		addDragCell(gx, gz)
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 and mode then
		lastTouch = nil
		act(pointer() or mouse.Hit.Position)
	elseif input.UserInputType == Enum.UserInputType.Touch then
		touchStart = Vector2.new(input.Position.X, input.Position.Y)
		touchTime = os.clock()
	end
end)

UserInputService.InputEnded:Connect(function(input, processed)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		local start = rightStart
		rightStart = nil
		if start and roadMode() and os.clock() - rightTime < 0.35 and (UserInputService:GetMouseLocation() - start).Magnitude < 8 then
			local ok, msg = remotes:WaitForChild("UndoRoads"):InvokeServer()
			Geluid.Actie("undo", ok)
			if msg then
				showToast(msg, ok)
			end
		end
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 and dragging then
		local cells = dragCells
		clearDrag()
		if #cells > 0 then
			local ok, msg
			if selected and selected.isRail then
				ok, msg = remotes:WaitForChild("PlaceRails"):InvokeServer(cells)
			else
				ok, msg = remotes:WaitForChild("PlaceRoads"):InvokeServer(cells, selected and selected.id)
			end
			Geluid.Actie("road", ok)
			if msg then
				showToast(msg, ok)
			end
		end
		return
	end
	if input.UserInputType ~= Enum.UserInputType.Touch or not touchStart then
		return
	end
	local pos = Vector2.new(input.Position.X, input.Position.Y)
	local isTap = (pos - touchStart).Magnitude < 12 and os.clock() - touchTime < 0.5
	touchStart = nil
	if processed or not isTap or not (state and mode) then
		return
	end
	lastTouch = pos
	local p = worldAt(pos)
	if p then
		act(p)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement then
		lastTouch = nil
	end
end)
]==])

put("LocalScript", "Verkeer", SPS, [==[
-- Verkeer: af en toe rijden er autootjes en busjes over je wegen en bruggen.
-- Dit gebeurt alleen op je eigen scherm, zodat de server er niets van merkt.
-- Hoe meer weg je hebt, hoe meer auto's er rijden (maximaal MAX tegelijk).
-- Ga voor een auto staan: hij stopt en je kunt vriendelijk vragen of je mag rijden.
-- Onderaan staat ook het zelf rijden in een auto (geparkeerd of geleend).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Autos = require(ReplicatedStorage.Shared:WaitForChild("Autos"))
local Geluid = require(ReplicatedStorage.Shared:WaitForChild("Geluid"))
local Vervoer = require(ReplicatedStorage.Shared:WaitForChild("Vervoer")) -- treinen en bussen (overwegen)
local remotes = ReplicatedStorage:WaitForChild("CityRemotes")
local player = Players.LocalPlayer

local CS = Config.CellSize
local SNELHEID = 14 -- studs per seconde
local BAAN = 1.3 -- we rijden rechts: zoveel studs naast het midden van de weg (midden van je rijstrook; auto is ~2 breed)
local WEGHOOGTE = 0.6 -- bovenkant van het asfalt
local MAX = 30 -- nooit meer auto's dan dit
local WEG_PER_AUTO = 3 -- per 3 stukken weg mag er een auto bij

local DIRS = { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) }

local carFolder = Instance.new("Folder")
carFolder.Name = "Verkeer"
carFolder.Parent = workspace

-- Welke vakjes zijn weg? We lezen de eigen stad uit (de server zet BuildingId, GX en GZ).
local wegen: { [string]: boolean } = {}
local wegModel: { [string]: Instance } = {} -- om te zien of er een stoplicht staat
local wegLijst: { Vector3 } = {}
local vuil = true
local stad: Instance? = nil

local function k(x: number, z: number): string
	return x .. "," .. z
end

local function isWeg(x: number, z: number): boolean
	return wegen[k(x, z)] == true
end

local function wegenLezen()
	wegen, wegLijst, wegModel = {}, {}, {}
	if stad then
		for _, m in stad:GetChildren() do
			local def = Config.ById[m:GetAttribute("BuildingId") or ""]
			if def and def.isRoad then -- alle soorten wegen (straat, laan, snelweg...)
				local gx, gz = m:GetAttribute("GX"), m:GetAttribute("GZ")
				if gx and gz then
					wegen[k(gx, gz)] = true
					wegModel[k(gx, gz)] = m
					table.insert(wegLijst, Vector3.new(gx, 0, gz))
				end
			end
		end
	end
	vuil = false
end

task.spawn(function()
	while not stad do
		stad = workspace:FindFirstChild("Stad_" .. player.Name)
		if not stad then
			task.wait(1)
		end
	end
	local function markeer()
		vuil = true
	end
	stad.ChildAdded:Connect(markeer)
	stad.ChildRemoved:Connect(markeer)
	vuil = true
end)

local ANTWOORDEN = {
	"Natuurlijk! Veel plezier 😊",
	"Tuurlijk, rij voorzichtig!",
	"Ga je gang, ik loop wel 🚶",
	"Leuk dat je het vraagt. Hier, de sleutels!",
}

local vraag -- (hieronder) vraagt de bestuurder of je mag rijden

-- Een auto (of soms een busje) van een paar blokjes, met dezelfde bouwtekening als de server.
local function maakAuto()
	local model, kleurNr = Autos.Kies()
	local auto = { parts = {}, offsets = {}, base = {}, model = model, kleurNr = kleurNr }
	for i, o in Autos.Onderdelen(model, Autos.Kleur(kleurNr)) do
		local p = Autos.MaakBlok(o)
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = i <= 2
		p.Transparency = 1 -- eerst onzichtbaar, daarna langzaam tevoorschijn
		p.Parent = carFolder
		table.insert(auto.parts, p)
		table.insert(auto.offsets, o[4])
		table.insert(auto.base, o[7])
	end
	-- Knop om de bestuurder iets te vragen (alleen als je dichtbij staat)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Mag ik rijden?"
	prompt.ObjectText = "Vraag de bestuurder"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = auto.parts[1]
	prompt.Triggered:Connect(function()
		vraag(auto)
	end)
	auto.prompt = prompt
	return auto
end

local autos = {}

-- Stoplichten ----------------------------------------------------------------------------
-- Mag een auto die in richting `dir` rijdt het kruispunt op vakje (x, z) op?
local function groenVoor(x: number, z: number, dir: Vector3): boolean
	local m = wegModel[k(x, z)]
	if not (m and m.Parent and m:GetAttribute("Stoplicht")) then
		return true
	end
	local as = math.abs(dir.X) > 0.5 and "x" or "z"
	return Config.Stoplicht(workspace:GetServerTimeNow(), x, z, as) == "groen"
end

-- Lampjes aan en uit zetten (iedereen ziet dezelfde kleur, want het hangt van de servertijd af).
task.spawn(function()
	while true do
		task.wait(0.25)
		local t = workspace:GetServerTimeNow()
		for _, m in wegModel do
			if m.Parent and m:GetAttribute("Stoplicht") then
				local gx, gz = m:GetAttribute("GX"), m:GetAttribute("GZ")
				for _, lamp in m:GetChildren() do
					local as = lamp:GetAttribute("As")
					if as and gx and gz then
						local aan = Config.Stoplicht(t, gx, gz, as) == lamp:GetAttribute("Kleur")
						lamp.Transparency = aan and 0 or 0.6
					end
				end
			end
		end
	end
end)

-- Welke kant gaat de auto op na dit vakje? Liefst rechtdoor, nooit terug.
local function kiesRichting(x: number, z: number, binnen: Vector3): Vector3?
	local opties = {}
	for _, d in DIRS do
		if d ~= -binnen and isWeg(x + d.X, z + d.Z) then
			table.insert(opties, d)
			if d == binnen then
				table.insert(opties, d) -- rechtdoor telt dubbel
			end
		end
	end
	if #opties == 0 then
		return nil
	end
	return opties[math.random(#opties)]
end

local function nieuweAuto()
	if #wegLijst == 0 then
		return
	end
	-- Een paar keer proberen een stuk weg te vinden met een buurweg
	for _ = 1, 6 do
		local c = wegLijst[math.random(#wegLijst)]
		local buren = {}
		for _, d in DIRS do
			if isWeg(c.X - d.X, c.Z - d.Z) then
				table.insert(buren, d)
			end
		end
		local midden = Vector3.new((c.X + 0.5) * CS, WEGHOOGTE, (c.Z + 0.5) * CS)
		-- Niet op een overweg beginnen waar net een trein aankomt
		local bezet = Vervoer.Dicht[c.X .. "," .. c.Z] == true
		for _, b in autos do
			if b.cf and (b.cf.Position - midden).Magnitude < 7 then
				bezet = true
				break
			end
		end
		if #buren > 0 and not bezet then
			local binnen = buren[math.random(#buren)]
			local uit = kiesRichting(c.X, c.Z, binnen)
			if uit then
				local auto = maakAuto()
				auto.cell = c
				auto.binnen = binnen
				auto.uit = uit
				auto.t = 0
				auto.zicht = 0
				auto.weg = false
				auto.over = math.random(20, 60) -- zoveel vakjes rijdt hij, dan gaat hij "naar huis"
				table.insert(autos, auto)
				return
			end
		end
	end
end

local function opruimen(auto)
	for _, p in auto.parts do
		p:Destroy()
	end
end

local cfs = {}
local volgende = 0

local rijdt = false -- zit de speler zelf in een auto?
local mijnPlek: Vector3? = nil -- waar staat de speler (om auto's te laten stoppen)

RunService.Heartbeat:Connect(function(dt)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	mijnPlek = hrp and hrp.Position or nil -- ook als je rijdt: het verkeer stopt voor je auto
	if vuil then
		wegenLezen()
	end
	local doel = #wegLijst >= 2 and math.min(MAX, math.ceil(#wegLijst / WEG_PER_AUTO)) or 0
	volgende -= dt
	if volgende <= 0 then
		volgende = 0.3 + math.random() * 0.6 -- regelmatig een nieuwe auto
		if #autos < doel then
			nieuweAuto()
		end
	end

	for i = #autos, 1, -1 do
		local a = autos[i]
		-- Weg onder de auto gesloopt? Dan verdwijnt hij.
		if not isWeg(a.cell.X, a.cell.Z) then
			a.weg = true
		end
		a.zicht = math.clamp(a.zicht + (a.weg and -dt or dt) * 2, 0, 1)
		if a.weg and a.zicht <= 0 then
			opruimen(a)
			table.remove(autos, i)
			continue
		end
		local midden = Vector3.new((a.cell.X + 0.5) * CS, WEGHOOGTE, (a.cell.Z + 0.5) * CS)
		local p0 = midden - a.binnen * (CS / 2)
		local p2 = midden + a.uit * (CS / 2)
		local lengte = a.binnen == a.uit and CS or CS * 0.8
		-- Staat er iemand voor de auto? Dan stopt hij (zo kun je een auto aanhouden).
		local wacht = a.gestopt or (a.wachtTot ~= nil and os.clock() < a.wachtTot)
		if not wacht and mijnPlek and a.cf then
			-- Alleen als je echt op zijn rijstrook staat, vlak voor de auto
			local voor = a.cf.Position + a.cf.LookVector * 3.5
			wacht = math.abs(mijnPlek.Y - voor.Y) < 5 and (Vector3.new(mijnPlek.X, voor.Y, mijnPlek.Z) - voor).Magnitude < 1.8
		end
		-- Rijdt er vlak voor ons een auto dezelfde kant op? Dan even wachten (geen botsingen).
		if not wacht and a.cf and not a.weg then
			local voor = a.cf.Position + a.cf.LookVector * 5
			for _, b in autos do
				if b ~= a and b.cf and not b.weg and (b.cf.Position - voor).Magnitude < 3.2 and b.cf.LookVector:Dot(a.cf.LookVector) > 0.3 then
					wacht = true
					break
				end
			end
		end
		-- Rood of oranje stoplicht op het volgende vakje? Dan wachten voor de streep.
		if not wacht and not a.weg and a.t >= 0.6 and a.t < 1 then
			local volgend = a.cell + a.uit
			if not groenVoor(volgend.X, volgend.Z, a.uit) then
				wacht = true
			end
		end
		-- Overweg dicht (er komt een trein) of een bus vlak voor ons? Dan wachten.
		-- (Ook een auto die aan het verdwijnen is: die rijdt anders nog net de overweg op.)
		if not wacht then
			wacht = Vervoer.MoetWachten(a.cell, a.uit, a.t, a.cf)
		end
		if (not a.weg or a.zicht > 0) and not wacht then
			a.t += SNELHEID * dt / lengte
		end
		if a.t >= 1 then
			-- Door naar het volgende vakje
			local volgendVak = a.cell + a.uit
			a.over -= 1
			if not isWeg(volgendVak.X, volgendVak.Z) or a.over <= 0 then
				a.weg = true
				a.t = 1
			else
				local uit = kiesRichting(volgendVak.X, volgendVak.Z, a.uit)
				if uit then
					a.cell, a.binnen, a.uit, a.t = volgendVak, a.uit, uit, a.t - 1
				else
					a.weg = true -- doodlopende weg: de auto verdwijnt
					a.t = 1
				end
			end
			midden = Vector3.new((a.cell.X + 0.5) * CS, WEGHOOGTE, (a.cell.Z + 0.5) * CS)
			p0 = midden - a.binnen * (CS / 2)
			p2 = midden + a.uit * (CS / 2)
		end
		-- Mooie bocht door het midden van het vakje (een Bezier-boogje)
		local t = math.clamp(a.t, 0, 1)
		local pos = (1 - t) ^ 2 * p0 + 2 * (1 - t) * t * midden + t ^ 2 * p2
		local richting = 2 * (1 - t) * (midden - p0) + 2 * t * (p2 - midden)
		if richting.Magnitude < 0.01 then
			richting = a.uit
		end
		richting = richting.Unit
		local rechts = Vector3.new(-richting.Z, 0, richting.X)
		pos += rechts * BAAN
		-- Geschrokken na een botsing: een sprongetje
		if a.hop and a.hop > 0 then
			a.hop -= dt * 1.8
			pos += Vector3.new(0, math.sin((1 - math.max(a.hop, 0)) * math.pi) * 1.3, 0)
		end
		local cf = CFrame.lookAt(pos, pos + richting)
		a.cf = cf
		a.prompt.Enabled = not rijdt and not a.weg
		table.clear(cfs)
		for j, p in a.parts do
			cfs[j] = cf * a.offsets[j]
			p.Transparency = 1 - (1 - a.base[j]) * a.zicht
		end
		workspace:BulkMoveTo(a.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

-- Vriendelijk vragen ----------------------------------------------------------------------
local function tekstballon(part: BasePart, tekst: string, duur: number?)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(220, 50)
	bb.StudsOffset = Vector3.new(0, 3.5, 0)
	bb.AlwaysOnTop = true
	bb.Adornee = part
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundColor3 = Color3.new(1, 1, 1)
	l.TextColor3 = Color3.fromRGB(40, 40, 90)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = tekst
	l.Parent = bb
	Instance.new("UICorner", l).CornerRadius = UDim.new(0, 12)
	bb.Parent = part
	if duur then
		task.delay(duur, function()
			bb:Destroy()
		end)
	end
	return bb, l
end

vraag = function(auto)
	if auto.gestopt or rijdt or not auto.cf then
		return
	end
	auto.gestopt = true
	auto.prompt.Enabled = false
	tekstballon(auto.parts[1], ANTWOORDEN[math.random(#ANTWOORDEN)])
	task.wait(1.2)
	-- De server zet een echte auto neer op dezelfde plek, en jij stapt in
	local midden = auto.cf.Position - auto.cf.RightVector * BAAN
	local ok = remotes:WaitForChild("VraagAuto"):InvokeServer(CFrame.lookAt(midden, midden + auto.cf.LookVector) + auto.cf.RightVector * BAAN, auto.model, auto.kleurNr)
	if ok then
		-- Deze auto (alleen op jouw scherm) is nu van jou: hij verdwijnt meteen
		for _, p in auto.parts do
			p.Transparency = 1
		end
		auto.weg = true
		auto.zicht = 0
	else
		auto.gestopt = false
		auto.prompt.Enabled = true
	end
end

-- Zelf rijden -------------------------------------------------------------------------------
-- Pijltjes of WASD (of de stuurknuppel op je telefoon): W/omhoog = gas, S/omlaag = rem en achteruit,
-- A/D = sturen. Springen = uitstappen.
local MAXV = 36 -- studs per seconde
local ACHTERUIT = 10
local controls = nil
task.spawn(function()
	local ok, mod = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
	end)
	if ok and mod then
		controls = mod:GetControls()
	end
end)

local snelheid = 0

-- Botsen: cartoonachtig stuiteren, een sprongetje, sterretjes en een schuddend beeld.
local KNAL = { "💥 BOINK!", "💫 KADENG!", "⭐ OEPS!", "💥 BOEM!", "💫 TOET TOET!", "⭐ KRAK!" }
local botsTot = 0 -- even niet opnieuw botsen
local hop = 0 -- sprongetje van je eigen auto (1 = net gebotst)
local hopHoog = 0
local schud = 0 -- beeld schudden

local function knalTekst(part: BasePart, tekst: string)
	local bb, l = tekstballon(part, tekst, 1.1)
	l.BackgroundColor3 = Color3.fromRGB(255, 230, 60)
	l.TextColor3 = Color3.fromRGB(200, 30, 30)
	bb.Size = UDim2.fromOffset(60, 20)
	bb.StudsOffset = Vector3.new(0, 4, 0)
	-- Ploppend groter worden
	local TweenService = game:GetService("TweenService")
	TweenService:Create(bb, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(200, 60) }):Play()
end

local stuiterTot = 0
local function botsing(root: BasePart, ander)
	if os.clock() < botsTot then
		snelheid = 0
		return
	end
	botsTot = os.clock() + 0.6
	local hard = math.abs(snelheid)
	if hard < 4 then
		snelheid = 0 -- zachtjes ertegenaan: gewoon stoppen
		return
	end
	-- Terugstuiteren (even geen gas, zodat je het terugstuiteren ook ziet als je W ingedrukt houdt)
	snelheid = -math.sign(snelheid) * math.clamp(hard * 0.45, 4, 14)
	stuiterTot = os.clock() + 0.45
	hop, hopHoog = 1, math.clamp(hard / 20, 0.4, 1.4)
	schud = 0.35
	knalTekst(root, KNAL[math.random(#KNAL)])
	Geluid.Op("boing", root)
	Geluid.Op("bots", root, { vol = math.clamp(hard / 20, 0.5, 1.2) })
	if ander then
		-- De andere auto schrikt: sprongetje, toeteren en even stilstaan
		ander.hop = 1
		ander.wachtTot = os.clock() + 2.5
		tekstballon(ander.parts[1], "📯 TOET TOET!", 1.5)
		task.delay(0.25, Geluid.Op, "toeter", ander.parts[1], { toon = 1.1 })
		task.delay(0.55, Geluid.Op, "toeter", ander.parts[1], { toon = 1.1 })
	end
end
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = false

local function rijHulp(auto: Model, dt: number)
	local root = auto.PrimaryPart
	if not root then
		return
	end
	local mv = controls and controls:GetMoveVector() or Vector3.zero
	local gas, stuur = -mv.Z, mv.X
	if os.clock() < stuiterTot then
		gas = 0 -- we stuiteren nog terug
	end
	if gas > 0.1 then
		if snelheid < 0 then
			snelheid = math.min(0, snelheid + 40 * dt)
		else
			snelheid = math.min(MAXV, snelheid + 16 * dt * gas)
		end
	elseif gas < -0.1 then
		if snelheid > 0 then
			snelheid = math.max(0, snelheid - 40 * dt) -- remmen
		else
			snelheid = math.max(-ACHTERUIT, snelheid - 10 * dt)
		end
	else
		-- uitrollen
		local rem = math.min(math.abs(snelheid), 8 * dt)
		snelheid -= rem * math.sign(snelheid)
	end

	local rompY = auto:GetAttribute("RompY") or 1.35
	local lengte = auto:GetAttribute("Lengte") or 5.4
	local look = root.CFrame.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	yaw -= stuur * 1.9 * dt * math.clamp(snelheid / 10, -1, 1)
	local richting = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
	local basis = root.Position - Vector3.new(0, rompY, 0)
	local nieuw = basis + richting * snelheid * dt

	rayParams.FilterDescendantsInstances = { auto, player.Character, carFolder }
	-- Botsen we ergens tegenaan (een gebouw, een boom, een geparkeerde auto)? Dan stuiteren we terug.
	if math.abs(snelheid) > 0.01 then
		local vooruit = richting * math.sign(snelheid)
		local hit = workspace:Raycast(basis + Vector3.new(0, 1.3, 0), vooruit * (math.abs(snelheid * dt) + lengte / 2 + 0.3), rayParams)
		if hit and hit.Instance ~= workspace.Terrain then
			botsing(root, nil)
			nieuw = basis
		else
			-- Auto's van het verkeer (die bestaan alleen op jouw scherm)
			local voorPunt = basis + vooruit * (lengte / 2 + 1.2)
			for _, a in autos do
				if a.cf and not a.weg and a.zicht > 0.5 and (Vector3.new(a.cf.Position.X, basis.Y, a.cf.Position.Z) - voorPunt).Magnitude < 2 then
					botsing(root, a)
					nieuw = basis
					break
				end
			end
		end
	end
	-- De grond onder de auto: weg, brug, gras of heuvel. Niet het water in!
	local grond = workspace:Raycast(nieuw + Vector3.new(0, 6, 0), Vector3.new(0, -30, 0), rayParams)
	if not grond or grond.Material == Enum.Material.Water or grond.Position.Y - basis.Y > 2.5 then
		snelheid = 0
		nieuw = basis
	else
		nieuw = Vector3.new(nieuw.X, grond.Position.Y, nieuw.Z)
	end
	-- Sprongetje en wiebelen na een botsing
	local extraY, kantel = 0, 0
	if hop > 0 then
		hop = math.max(0, hop - dt * 2.2)
		extraY = math.sin((1 - hop) * math.pi) * hopHoog
		kantel = math.sin((1 - hop) * math.pi * 3) * 0.12 * hop
	end
	root.CFrame = CFrame.new(nieuw + Vector3.new(0, rompY + extraY, 0)) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(kantel, 0, 0)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		if schud > 0 then
			schud = math.max(0, schud - dt)
			hum.CameraOffset = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * schud * 2
		else
			hum.CameraOffset = Vector3.zero
		end
	end
	root.AssemblyLinearVelocity = richting * snelheid
	root.AssemblyAngularVelocity = Vector3.zero
end

RunService.Heartbeat:Connect(function(dt)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	local auto = seat and seat.Name == "Bestuurder" and seat.Parent
	if auto and auto:IsA("Model") and auto:GetAttribute("Rijdbaar") then
		rijdt = true
		rijHulp(auto, dt)
	else
		rijdt = false
		snelheid = 0
	end
end)
]==])

put("LocalScript", "Geluid", SPS, [==[
-- Geluid (client): knoppen, munten, sfeer (vogels en stad), auto's en de geluid-aan/uit-knop.
-- Bouwen, slopen en wegen krijgen hun geluid vanuit Client (Geluid.Actie),
-- botsen en toeteren van het verkeer vanuit Verkeer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Geluid = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Geluid"))
local remotes = ReplicatedStorage:WaitForChild("CityRemotes")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

Geluid.Laden()

-- Knoppen: elke knop in het spel maakt een klikje ----------------------------------------
local geklikt = setmetatable({}, { __mode = "k" })
local function knop(b: Instance)
	if b:IsA("GuiButton") and not geklikt[b] and not b:GetAttribute("GeenKlik") then
		geklikt[b] = true
		b.Activated:Connect(function()
			if b.Name == "Inklappen" then
				Geluid.Speel("inklap")
			else
				Geluid.Speel("klik")
			end
		end)
	end
end
for _, d in playerGui:GetDescendants() do
	knop(d)
end
playerGui.DescendantAdded:Connect(knop)

-- Geld en meldingen ----------------------------------------------------------------------
-- Inkomen komt elke seconde binnen. Een muntgeluidje elke seconde is te veel,
-- dus we sparen het op en laten het ongeveer elke 8 seconden rinkelen.
local vorigeMunten: number? = nil
local verdiend = 0
local laatsteRinkel = os.clock()
local vorigeTier: number? = nil
local vorigeMelding: string? = nil

remotes:WaitForChild("State").OnClientEvent:Connect(function(st)
	if type(st) ~= "table" then
		return
	end
	local munten = tonumber(st.coins)
	if munten then
		if vorigeMunten and munten > vorigeMunten then
			verdiend += munten - vorigeMunten
		end
		vorigeMunten = munten
	end
	if verdiend > 0 and os.clock() - laatsteRinkel > 8 then
		laatsteRinkel = os.clock()
		verdiend = 0
		Geluid.Speel("munten", { vol = 0.8 })
	end
	-- Je stad gaat een niveau omhoog (dorp -> stad -> ...): feest!
	local tier = tonumber(st.tier)
	if tier then
		if vorigeTier and tier > vorigeTier then
			Geluid.Speel("feest")
		end
		vorigeTier = tier
	end
	if st.notice and st.notice ~= vorigeMelding then
		Geluid.Speel("melding")
	end
	vorigeMelding = st.notice
end)

-- Sfeer: vogeltjes overdag, verkeer in de verte als je stad groeit -------------------------
local vogels = Geluid.Maak("vogels", { lus = true, vol = 0 })
local stad = Geluid.Maak("stad", { lus = true, vol = 0 })
if vogels then
	vogels:Play()
end
if stad then
	stad:Play()
end
local inwoners = 0
remotes.State.OnClientEvent:Connect(function(st)
	if type(st) == "table" and tonumber(st.pop) then
		inwoners = tonumber(st.pop) :: number
	end
end)

local function zetSfeer()
	local t = Lighting.ClockTime
	-- 1 midden op de dag, 0 midden in de nacht
	local dag = math.clamp((math.min(t - 5, 19 - t)) / 2, 0, 1)
	local groot = math.clamp(inwoners / 1500, 0, 1) -- hoe groter de stad, hoe meer stadsgeluid
	local info = TweenInfo.new(2, Enum.EasingStyle.Sine)
	if vogels then
		local doel = Geluid.Lijst.vogels.vol * (0.08 + 0.92 * dag) * (1 - 0.5 * groot)
		TweenService:Create(vogels, info, { Volume = doel }):Play()
	end
	if stad then
		local doel = Geluid.Lijst.stad.vol * (0.15 + 0.85 * groot) * (0.6 + 0.4 * dag)
		TweenService:Create(stad, info, { Volume = doel }):Play()
	end
end
task.spawn(function()
	while true do
		zetSfeer()
		task.wait(2)
	end
end)

-- Auto rijden: deur, starten, motor (hoger bij meer gas) en toeteren -------------------------
local MAXV = 36 -- zelfde topsnelheid als in Verkeer
local motor: Sound? = nil
local mijnAuto: Model? = nil

local toetGui = Instance.new("ScreenGui")
toetGui.Name = "ToeterKnop"
toetGui.ResetOnSpawn = false
toetGui.Enabled = false
toetGui.Parent = playerGui
local toetKnop = Instance.new("TextButton")
toetKnop.Name = "Toeter"
toetKnop:SetAttribute("GeenKlik", true)
toetKnop.Size = UDim2.fromOffset(84, 84)
toetKnop.AnchorPoint = Vector2.new(1, 0.5)
toetKnop.Position = UDim2.new(1, -24, 0.45, 0)
toetKnop.BackgroundColor3 = Color3.fromRGB(255, 217, 15)
toetKnop.TextColor3 = Color3.fromRGB(40, 40, 90)
toetKnop.Font = Enum.Font.FredokaOne
toetKnop.TextSize = 18
toetKnop.Text = "📯\nTOET (H)"
toetKnop.Parent = toetGui
Instance.new("UICorner", toetKnop).CornerRadius = UDim.new(1, 0)
local rand = Instance.new("UIStroke")
rand.Thickness = 3
rand.Color = Color3.fromRGB(40, 40, 90)
rand.Parent = toetKnop

local laatsteToet = 0
local function toeter()
	if not mijnAuto or os.clock() - laatsteToet < 0.35 then
		return
	end
	laatsteToet = os.clock()
	Geluid.Op("toeter", mijnAuto.PrimaryPart)
	-- klein sprongetje van de knop
	toetKnop.Size = UDim2.fromOffset(94, 94)
	TweenService:Create(toetKnop, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(84, 84) }):Play()
end
toetKnop.Activated:Connect(toeter)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.H then
		toeter()
	end
end)

local function instappen(auto: Model)
	mijnAuto = auto
	local root = auto.PrimaryPart
	Geluid.Op("deur", root)
	task.delay(0.35, function()
		if mijnAuto == auto then
			Geluid.Op("start", auto.PrimaryPart)
		end
	end)
	task.delay(1.1, function()
		if mijnAuto == auto and auto.PrimaryPart and not motor then
			motor = Geluid.Maak("motor", { plek = auto.PrimaryPart, lus = true, min = 15, max = 120 })
			if motor then
				motor:Play()
			end
		end
	end)
	toetGui.Enabled = true
end

local function uitstappen()
	local auto = mijnAuto
	mijnAuto = nil
	toetGui.Enabled = false
	if motor then
		local m = motor
		motor = nil
		TweenService:Create(m, TweenInfo.new(0.4), { Volume = 0, PlaybackSpeed = 0.5 }):Play()
		task.delay(0.5, function()
			m:Destroy()
		end)
	end
	if auto and auto.PrimaryPart then
		Geluid.Op("deur", auto.PrimaryPart)
	else
		Geluid.Speel("deur")
	end
end

RunService.Heartbeat:Connect(function()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	local auto = seat and seat.Name == "Bestuurder" and seat.Parent
	if not (auto and auto:IsA("Model") and auto.PrimaryPart) then
		auto = nil
	end
	if auto ~= mijnAuto then
		if mijnAuto then
			uitstappen()
		end
		if auto then
			instappen(auto :: Model)
		end
	end
	if motor and mijnAuto and mijnAuto.PrimaryPart then
		-- Motor: hoger en harder als je harder rijdt
		local v = mijnAuto.PrimaryPart.AssemblyLinearVelocity
		local hard = math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude / MAXV, 0, 1)
		motor.PlaybackSpeed = 0.75 + 0.85 * hard
		motor.Volume = Geluid.Lijst.motor.vol * (0.6 + 0.6 * hard)
	end
end)

-- Geluid aan/uit: knop rechtsboven of de M-toets -----------------------------------------
local muteGui = Instance.new("ScreenGui")
muteGui.Name = "GeluidKnop"
muteGui.ResetOnSpawn = false
muteGui.Parent = playerGui
local muteKnop = Instance.new("TextButton")
muteKnop.Name = "GeluidAanUit"
muteKnop:SetAttribute("GeenKlik", true)
muteKnop.Size = UDim2.fromOffset(48, 48)
-- Links naast het muntenpaneel rechtsboven (linksboven ligt de chat eroverheen)
muteKnop.AnchorPoint = Vector2.new(1, 0)
muteKnop.Position = UDim2.new(1, -12 - 340 - 10, 0, 12)
muteKnop.BackgroundColor3 = Color3.fromRGB(255, 217, 15)
muteKnop.TextSize = 26
muteKnop.Font = Enum.Font.FredokaOne
muteKnop.Parent = muteGui
Instance.new("UICorner", muteKnop).CornerRadius = UDim.new(0, 12)
local muteRand = Instance.new("UIStroke")
muteRand.Thickness = 3
muteRand.Color = Color3.fromRGB(40, 40, 90)
muteRand.Parent = muteKnop

local function toonMute()
	muteKnop.Text = Geluid.IsAan() and "🔊" or "🔇"
end
local function wissel()
	Geluid.ZetAan(not Geluid.IsAan())
	toonMute()
	if Geluid.IsAan() then
		Geluid.Speel("klik")
	end
end
toonMute()
muteKnop.Activated:Connect(wissel)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.M then
		wissel()
	end
end)
]==])

put("LocalScript", "OV", SPS, [==[
-- OV (openbaar vervoer): rijdende treinen en bussen.
--
-- Treinen: op elk stuk spoor met een station rijdt een treintje. Doodlopend spoor? Dan rijdt hij heen
-- en weer (met een cabine aan beide kanten). Een rondje? Dan rijdt hij rond. Bij elk station stopt hij
-- even. Bij een overweg gaan de slagbomen dicht en wachten de auto's.
-- Bussen: zodra er twee bushaltes aan dezelfde wegen liggen, rijdt er een bus langs alle haltes.
-- Een busstation zet er een extra bus in.
--
-- Net als het verkeer bestaat dit alleen op je eigen scherm. Je ziet ook de treinen en bussen
-- in de steden van anderen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Gebouwen = require(Shared:WaitForChild("Gebouwen"))
local Autos = require(Shared:WaitForChild("Autos"))
local Vervoer = require(Shared:WaitForChild("Vervoer"))

local CS = Config.CellSize
local WAGON = Vervoer.WAGON
local TREIN_V = 16 -- topsnelheid van de trein (studs per seconde)
local TREIN_OP = 5 -- optrekken
local TREIN_REM = 6 -- remmen
local BUS_V = 11
local BAAN = 1.5 -- rechts rijden: zoveel naast het midden van de weg
local WEGHOOGTE = 0.6
local DIRS = Vervoer.RICHTINGEN

local map = Instance.new("Folder")
map.Name = "OV"
map.Parent = workspace

local function k(x: number, z: number): string
	return math.floor(x + 0.5) .. "," .. math.floor(z + 0.5)
end
local function kv(v: Vector3): string
	return k(v.X, v.Z)
end
local function midden(c: Vector3, y: number): Vector3
	return Vector3.new((c.X + 0.5) * CS, y, (c.Z + 0.5) * CS)
end

-- Voertuigen ----------------------------------------------------------------------------
local function maakVoertuig(lijst)
	local v = { parts = {}, offsets = {}, base = {}, zicht = -1 }
	for i, o in lijst do
		local p = Autos.MaakBlok(o)
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = i <= 2
		p.Transparency = 1
		p.Parent = map
		table.insert(v.parts, p)
		table.insert(v.offsets, o[4])
		table.insert(v.base, o[7])
	end
	return v
end

local function sloop(v)
	for _, p in v.parts do
		p:Destroy()
	end
end

local cfs = {}
local function plaats(v, cf: CFrame, zicht: number)
	if zicht ~= v.zicht then
		v.zicht = zicht
		for j, p in v.parts do
			p.Transparency = 1 - (1 - v.base[j]) * zicht
		end
	end
	table.clear(cfs)
	for j in v.parts do
		cfs[j] = cf * v.offsets[j]
	end
	workspace:BulkMoveTo(v.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Staat er een speler op deze plek (op het spoor of de rijbaan)?
local function spelerOp(pos: Vector3, straal: number): boolean
	for _, pl in Players:GetPlayers() do
		local char = pl.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hrp and not (hum and hum.SeatPart) then
			local d = hrp.Position - pos
			if math.abs(d.Y) < 6 and Vector3.new(d.X, 0, d.Z).Magnitude < straal then
				return true
			end
		end
	end
	return false
end

-- De stad lezen ---------------------------------------------------------------------------
local function lees(stad: Instance)
	local d = { rails = {}, verbind = {}, wegen = {}, wegModel = {}, overwegen = {}, stations = {}, haltes = {}, depots = {} }
	local railSleutels, wegSleutels = {}, {}
	for _, m in stad:GetChildren() do
		local def = Config.ById[m:GetAttribute("BuildingId") or ""]
		local gx, gz = m:GetAttribute("GX"), m:GetAttribute("GZ")
		if def and gx and gz then
			local key = k(gx, gz)
			local f = m:GetAttribute("Richting") or 0
			local mask = m:GetAttribute("Verbind")
			if def.isRail then
				d.rails[key] = true
				d.verbind[key] = mask
				table.insert(railSleutels, key .. ":" .. tostring(mask))
			elseif def.isRoad then
				d.wegen[key] = true
				d.wegModel[key] = m
				table.insert(wegSleutels, key)
				if m:GetAttribute("Spoor") then
					d.rails[key] = true
					d.verbind[key] = mask
					d.overwegen[key] = m
					table.insert(railSleutels, "o" .. key .. ":" .. tostring(mask))
				end
			elseif def.arch == "Station" then
				table.insert(d.stations, { def = Gebouwen.Voetafdruk(def, f), gx = gx, gz = gz })
				table.insert(railSleutels, "s" .. key .. "/" .. f)
			elseif def.arch == "Bushalte" or def.arch == "Busstation" then
				local lijst = def.arch == "Bushalte" and d.haltes or d.depots
				table.insert(lijst, { def = Gebouwen.Voetafdruk(def, f), gx = gx, gz = gz, f = f })
				table.insert(wegSleutels, def.arch .. key .. "/" .. f)
			end
		end
	end
	table.sort(railSleutels)
	table.sort(wegSleutels)
	d.railSig = table.concat(railSleutels, ";")
	d.wegSig = table.concat(wegSleutels, ";")
	return d
end

local function railBuren(d, c: Vector3): { Vector3 }
	local lijst = {}
	local mc = d.verbind[kv(c)]
	for _, dir in DIRS do
		local n = kv(c + dir)
		if d.rails[n] and Vervoer.Verbonden(mc, d.verbind[n], dir.X, dir.Z) then
			table.insert(lijst, dir)
		end
	end
	return lijst
end

-- Treinen ----------------------------------------------------------------------------------

-- Staat er een auto of bus vlak voor de trein (bijvoorbeeld nog op de overweg)?
local verkeerMap: Instance? = nil
local function voertuigOp(pos: Vector3): boolean
	local p = Vector3.new(pos.X, 0, pos.Z)
	for _, cf in Vervoer.Bussen do
		local d = cf:PointToObjectSpace(Vector3.new(p.X, cf.Position.Y, p.Z))
		if math.abs(d.X) < 2.6 and math.abs(d.Z) < 5.5 then
			return true
		end
	end
	verkeerMap = verkeerMap and verkeerMap.Parent and verkeerMap or workspace:FindFirstChild("Verkeer")
	if verkeerMap then
		for _, q in verkeerMap:GetChildren() do
			if q.Name == "Romp" and q:IsA("BasePart") and q.Transparency < 0.9 then
				if (Vector3.new(q.Position.X, 0, q.Position.Z) - p).Magnitude < 3.5 then
					return true
				end
			end
		end
	end
	return false
end

-- Spoorvakjes direct naast een station (daar stopt de trein)
local function stationVakjes(d): { [string]: boolean }
	local stops = {}
	for _, st in d.stations do
		local w, h = st.def.cells[1], st.def.cells[2]
		for x = st.gx - 1, st.gx + w do
			for z = st.gz - 1, st.gz + h do
				local buitenX = x < st.gx or x >= st.gx + w
				local buitenZ = z < st.gz or z >= st.gz + h
				if buitenX ~= buitenZ and d.rails[k(x, z)] then
					stops[k(x, z)] = true
				end
			end
		end
	end
	return stops
end

-- Rijd vanaf cur verder in richting `richting` over het spoor. Bij een wissel kiest de trein
-- steeds een andere tak, zodat hij na een paar ritjes overal is geweest (ook op zijtakken).
-- Geeft de vakjes na cur terug, en of het spoor daarna nog verder gaat (false = stootblok).
local wisselTeller: { [string]: number } = {}
local function rijVerder(d, cur: Vector3, richting: Vector3, max: number): ({ Vector3 }, boolean)
	local lijst = {}
	while #lijst < max do
		local opties = {}
		for _, dd in railBuren(d, cur) do
			if dd ~= -richting then
				table.insert(opties, dd)
			end
		end
		if #opties == 0 then
			return lijst, false
		end
		local keuze = opties[1]
		if #opties > 1 then
			-- rechtdoor eerst, dan de rest
			table.sort(opties, function(p, q)
				local rp, rq = p == richting and 0 or 1, q == richting and 0 or 1
				if rp ~= rq then
					return rp < rq
				end
				return p.X * 3 + p.Z < q.X * 3 + q.Z
			end)
			local wk = kv(cur) .. "/" .. kv(richting)
			local n = wisselTeller[wk] or 0
			wisselTeller[wk] = n + 1
			keuze = opties[n % #opties + 1]
		end
		cur, richting = cur + keuze, keuze
		table.insert(lijst, cur)
	end
	return lijst, true
end

-- Maakt van een rij vakjes een pad van punten (door het midden van elk vakje, met bochtjes)
local function maakPad(cellen: { Vector3 }, ring: boolean)
	local pts = {}
	local celS = {} -- index van het middelste punt per vakje
	local n = #cellen
	for i = 1, n do
		local cur = midden(cellen[i], 0)
		local vorige = ring and cellen[(i - 2) % n + 1] or cellen[i - 1]
		local volgende = ring and cellen[i % n + 1] or cellen[i + 1]
		local a = vorige and (cellen[i] - vorige)
		local b = volgende and (volgende - cellen[i])
		if a and b then
			local p0, p2 = cur - a * (CS / 2), cur + b * (CS / 2)
			local stappen = a == b and 2 or 6
			for s = 0, stappen - 1 do
				table.insert(pts, Vervoer.Boog(p0, cur, p2, s / stappen))
				if s == stappen / 2 then
					celS[i] = #pts
				end
			end
		elseif b then
			table.insert(pts, cur)
			celS[i] = #pts
		elseif a then
			table.insert(pts, cur - a * (CS / 2))
			table.insert(pts, cur)
			celS[i] = #pts
		end
	end
	if ring then
		table.insert(pts, pts[1])
	end
	local cum = { 0 }
	for i = 2, #pts do
		cum[i] = cum[i - 1] + (pts[i] - pts[i - 1]).Magnitude
	end
	local pad = { pts = pts, cum = cum, L = cum[#cum], ring = ring, cellen = cellen, celS = {} }
	for i, idx in celS do
		pad.celS[i] = cum[idx]
	end
	return pad
end

-- Punt op het pad op afstand s vanaf het begin
local function puntOp(pad, s: number): Vector3
	local pts, cum, L = pad.pts, pad.cum, pad.L
	if pad.ring then
		s %= L
	elseif s <= 0 then
		return pts[1] + (pts[1] - pts[2]).Unit * -s
	elseif s >= L then
		local n = #pts
		return pts[n] + (pts[n] - pts[n - 1]).Unit * (s - L)
	end
	local lo, hi = 1, #cum
	while hi - lo > 1 do
		local m = (lo + hi) // 2
		if cum[m] <= s then
			lo = m
		else
			hi = m
		end
	end
	local seg = cum[lo + 1] - cum[lo]
	if seg <= 0 then
		return pts[lo]
	end
	return pts[lo]:Lerp(pts[lo + 1], (s - cum[lo]) / seg)
end

local RIT = 40 -- zoveel vakjes vooruit plant de trein zijn rit

-- Maak een pad van een rij vakjes, met de stations en overwegen erop
local function vulPad(d, cellen: { Vector3 }, verder: boolean)
	local stops = stationVakjes(d)
	local pad = maakPad(cellen, false)
	pad.verder = verder
	pad.stops, pad.overwegen = {}, {}
	for i, c in cellen do
		local ck = kv(c)
		if stops[ck] and pad.celS[i] then
			table.insert(pad.stops, pad.celS[i])
		end
		if d.overwegen[ck] and pad.celS[i] then
			table.insert(pad.overwegen, { key = ck, s = pad.celS[i] })
		end
	end
	-- Een station ligt langs een paar vakjes: de trein stopt één keer, in het midden
	table.sort(pad.stops)
	local samen = {}
	for _, st in pad.stops do
		local laatste = samen[#samen]
		if laatste and st - laatste.tot <= WAGON + 0.5 then
			laatste.tot = st
		else
			table.insert(samen, { van = st, tot = st })
		end
	end
	pad.stops = {}
	for _, g in samen do
		table.insert(pad.stops, (g.van + g.tot) / 2)
	end
	return pad
end

-- Een rit vanaf vakje start in richting dir
local function ritVanaf(d, start: Vector3, dir: Vector3)
	local cellen = { start, start + dir }
	local verder, door = rijVerder(d, start + dir, dir, RIT)
	for _, c in verder do
		table.insert(cellen, c)
	end
	return cellen, door
end

-- Stukken spoor die echt met elkaar verbonden zijn
local function netVan(d, start: Vector3): { [string]: boolean }
	local net, rij = { [kv(start)] = true }, { start }
	while #rij > 0 do
		local c = table.remove(rij)
		for _, dir in railBuren(d, c) do
			local n = c + dir
			if not net[kv(n)] then
				net[kv(n)] = true
				table.insert(rij, n)
			end
		end
	end
	return net
end

local function celVan(p: Vector3): Vector3
	return Vector3.new(math.floor(p.X / CS), 0, math.floor(p.Z / CS))
end

-- Eén trein per stuk spoor met een station (hoogstens 3). Geeft { start, dir, oud } terug.
local function treinRoutes(d, oud)
	local stops = stationVakjes(d)
	local stopLijst = {}
	for key in stops do
		table.insert(stopLijst, key)
	end
	table.sort(stopLijst)
	local routes, gedekt, gebruikt = {}, {}, {}
	for _, key in stopLijst do
		if #routes >= 3 then
			break
		end
		if not gedekt[key] then
			local x, z = string.match(key, "^(-?%d+),(-?%d+)$")
			local start = Vector3.new(tonumber(x), 0, tonumber(z))
			local net = netVan(d, start)
			for k2 in net do
				gedekt[k2] = true
			end
			-- Reed hier al een trein? Dan rijdt die verder waar hij was.
			local vorige = nil
			for _, tr in oud do
				if not gebruikt[tr] and tr.achter and net[kv(celVan(tr.achter))] then
					vorige = tr
					gebruikt[tr] = true
					break
				end
			end
			local van = vorige and celVan(vorige.achter) or start
			local buren = railBuren(d, van)
			if #buren > 0 then
				-- De kant op met het langste stuk spoor (of de kant op waar de trein al reed)
				local best, bestL, bestDoor = nil, -1, false
				for _, dir in buren do
					local cellen, door = ritVanaf(d, van, dir)
					local score = #cellen + (door and 100 or 0)
					if vorige and vorige.richting and dir:Dot(vorige.richting) > 0.5 then
						score += 1000
					end
					if score > bestL then
						best, bestL, bestDoor = cellen, score, door
					end
				end
				local pad = vulPad(d, best, bestDoor)
				if pad.L >= 12 then
					table.insert(routes, { pad = pad, oud = vorige })
				end
			end
		end
	end
	return routes
end

local function nieuweTrein(pad, oud)
	local n = math.clamp(math.floor(pad.L / 16), 1, 3)
	local span = n * WAGON
	if pad.L < span then
		return nil
	end
	local tr = { pad = pad, n = n, span = span, dir = 1, v = 0, wacht = 2, wagons = {}, zicht = 0 }
	if oud then
		tr.sBack = 0
		tr.zicht = 1
		tr.wacht = 0.5
	else
		local c = pad.stops[1] or span / 2
		tr.sBack = math.clamp(c - span / 2, 0, pad.L - span)
	end
	for i = 1, n do
		local soort = (i == 1 or i == n) and "loc" or "wagon"
		local w = maakVoertuig(Vervoer.TreinDelen(soort))
		w.achteruit = n > 1 and i == 1
		table.insert(tr.wagons, w)
	end
	return tr
end

-- Een nieuw stuk rit plannen. omkeren = true: de trein staat bij een stootblok en rijdt terug.
local function nieuweRit(d, tr, omkeren: boolean)
	local pad = tr.pad
	local cellen, celS = pad.cellen, pad.celS
	local n = #cellen
	-- Vakje j: het laatste vakje waarvan het midden van het vakje erna nog achter de trein ligt
	local j = 1
	for i = 1, n - 1 do
		if celS[i + 1] and celS[i + 1] <= tr.sBack - 0.1 then
			j = i
		end
	end
	local nieuw = {}
	local verder, door
	local ref -- afstand op het oude pad van het midden van vakje j+1
	if omkeren then
		for i = n, j, -1 do
			table.insert(nieuw, cellen[i])
		end
		local richting = j < n and (cellen[j] - cellen[j + 1]) or Vector3.new(1, 0, 0)
		verder, door = rijVerder(d, cellen[j], richting, RIT)
	else
		for i = j, n do
			table.insert(nieuw, cellen[i])
		end
		local richting = n > 1 and (cellen[n] - cellen[n - 1]) or Vector3.new(1, 0, 0)
		verder, door = rijVerder(d, cellen[n], richting, RIT)
	end
	for _, c in verder do
		table.insert(nieuw, c)
	end
	local nieuwPad = vulPad(d, nieuw, door)
	if j < n and celS[j + 1] then
		ref = celS[j + 1]
		local refNieuw = omkeren and nieuwPad.celS[n - j] or nieuwPad.celS[2]
		if omkeren then
			-- afstand s op het oude pad hoort bij refNieuw + (ref - s) op het nieuwe
			tr.sBack = refNieuw + (ref - (tr.sBack + tr.span))
		else
			tr.sBack = refNieuw + (tr.sBack - ref)
		end
	elseif omkeren then
		tr.sBack = math.max(0, pad.L - (tr.sBack + tr.span))
	end
	tr.sBack = math.clamp(tr.sBack, 0, math.max(0, nieuwPad.L - tr.span))
	tr.pad = nieuwPad
	if omkeren then
		-- De voorste loc wordt de achterste: de lijst met wagons andersom
		local w = tr.wagons
		for i = 1, #w // 2 do
			w[i], w[#w + 1 - i] = w[#w + 1 - i], w[i]
		end
		for i, wagon in w do
			wagon.achteruit = #w > 1 and i == 1
		end
	end
end

local function treinWeg(tr)
	for _, w in tr.wagons do
		sloop(w)
	end
end

local function treinStap(tr, dt: number, d)
	if d and tr.pad.verder and tr.sBack + tr.span >= tr.pad.L - 5 * CS then
		nieuweRit(d, tr, false) -- het spoor gaat nog verder: alvast de volgende stukken plannen
	end
	local pad, span = tr.pad, tr.span
	tr.zicht = math.min(1, tr.zicht + dt * 1.5)
	if tr.wacht > 0 then
		tr.wacht -= dt
		tr.v = 0
	else
		local c = tr.sBack + span / 2
		local afstand, eind = math.huge, false
		if pad.ring then
			for _, s in pad.stops do
				local dd = (s - c) % pad.L
				if dd > 0.3 and dd < afstand then
					afstand = dd
				end
			end
		else
			local lo, hi = span / 2, pad.L - span / 2
			for _, s in pad.stops do
				local dd = (math.clamp(s, lo, hi) - c) * tr.dir
				if dd > 0.3 and dd < afstand then
					afstand = dd
				end
			end
			local de = ((tr.dir > 0 and hi or lo) - c) * tr.dir
			if not pad.verder and de <= afstand then
				afstand, eind = math.max(0, de), true
			end
		end
		-- Iemand op het spoor? Dan remt de trein op tijd (hoe harder hij rijdt, hoe verder hij kijkt).
		local neus = tr.dir > 0 and tr.sBack + span or tr.sBack
		local kijk = 3 + tr.v * tr.v / (2 * 30)
		local blok = false
		for a = 0.5, kijk, 1.5 do
			local p = puntOp(pad, neus + tr.dir * a) + Vector3.new(0, 2, 0)
			if spelerOp(p, 2.2) or voertuigOp(p) then
				blok = true
				break
			end
		end
		if blok then
			tr.v = math.max(0, tr.v - 30 * dt)
		else
			local vmax = math.sqrt(2 * TREIN_REM * math.max(0, afstand)) + 0.6
			tr.v = math.min(tr.v + TREIN_OP * dt, TREIN_V, vmax)
		end
		local stap = math.min(tr.v * dt, afstand)
		tr.sBack += tr.dir * stap
		if not pad.ring then
			tr.sBack = math.clamp(tr.sBack, 0, math.max(0, pad.L - span))
		end
		if not blok and afstand - stap <= 0.02 then
			-- Aangekomen bij een station (of het eind van het spoor)
			tr.v = 0
			tr.wacht = 3.5
			if eind then
				local bijStation = false
				local cNu = tr.sBack + span / 2
				for _, s in pad.stops do
					if math.abs(math.clamp(s, span / 2, pad.L - span / 2) - cNu) < 1 then
						bijStation = true
					end
				end
				tr.wacht = bijStation and 3.5 or 1.5
				if d then
					nieuweRit(d, tr, true) -- terug, en bij een wissel misschien een andere tak op
					pad = tr.pad
				else
					tr.dir = -tr.dir
				end
			end
		end
	end
	-- Wagons neerzetten: elk wagon op twee draaistellen, zodat hij netjes de bocht om gaat
	local laatste = nil
	for i, w in tr.wagons do
		local sc = tr.sBack + (i - 0.5) * WAGON
		local pf, pr = puntOp(pad, sc + 2.6), puntOp(pad, sc - 2.6)
		local mid = (pf + pr) / 2 + Vector3.new(0, Vervoer.SPOOR_Y, 0)
		local kijk = pf - pr
		if kijk.Magnitude < 0.01 then
			kijk = Vector3.new(0, 0, -1)
		end
		local cf = CFrame.lookAt(mid, mid + kijk)
		local achteruit = w.achteruit or (tr.n == 1 and tr.dir < 0)
		if achteruit then
			cf *= CFrame.Angles(0, math.pi, 0)
		end
		plaats(w, cf, tr.zicht)
		laatste = mid
	end
	tr.plek = laatste and puntOp(pad, tr.sBack + span / 2) or nil
	tr.achter = puntOp(pad, tr.sBack + (tr.dir > 0 and 0 or span))
	tr.richting = (puntOp(pad, tr.sBack + span / 2 + 1) - puntOp(pad, tr.sBack + span / 2 - 1)) * tr.dir
end

-- Is de overweg op afstand s bezet door deze trein (met wat marge ervoor en erachter)?
local function overwegDicht(tr, s: number): boolean
	-- Ruim op tijd dicht (zo'n 2 seconden voor de trein er is), zodat auto's er niet meer op rijden
	local a, b = tr.sBack - 30, tr.sBack + tr.span + 30
	if tr.pad.ring then
		local L = tr.pad.L
		local rel = (s - a) % L
		return rel <= b - a
	end
	return s >= a and s <= b
end

-- Slagbomen en knipperlichten
local boomHoek: { [string]: number } = {}
local ROOD_AAN, ROOD_UIT = Color3.fromRGB(255, 40, 40), Color3.fromRGB(90, 20, 20)
local function overwegen(d, dt: number)
	local knipper = (os.clock() * 2) % 2 < 1
	for key, m in d.overwegen do
		if m.Parent then
			local dicht = Vervoer.Dicht[key] == true
			local h = boomHoek[key] or Vervoer.BOOM_OPEN
			local doel = dicht and 0 or Vervoer.BOOM_OPEN
			local stap = math.rad(70) * dt
			h = h < doel and math.min(doel, h + stap) or math.max(doel, h - stap)
			boomHoek[key] = h
			if dicht or h < Vervoer.BOOM_OPEN - 0.001 or m:GetAttribute("OVBezig") then
				m:SetAttribute("OVBezig", dicht or h < Vervoer.BOOM_OPEN - 0.001)
				for _, p in m:GetChildren() do
					if p.Name == "Slagboom" then
						local piv, af = p:GetAttribute("Pivot"), p:GetAttribute("Afstand")
						if typeof(piv) == "CFrame" and typeof(af) == "number" then
							p.CFrame = piv * CFrame.Angles(0, 0, h) * CFrame.new(af, 0, 0)
						end
					elseif p.Name == "Knipper" then
						local aan = dicht and ((p:GetAttribute("Kant") == 1) == knipper)
						p.Color = aan and ROOD_AAN or ROOD_UIT
						p.Material = aan and Enum.Material.Neon or Enum.Material.SmoothPlastic
					end
				end
			end
		end
	end
end

-- Bussen -----------------------------------------------------------------------------------

-- Op welk wegvakje stopt de bus bij deze halte? Liefst recht voor de deur.
local function halteVak(d, h): Vector3?
	local w, hh = h.def.cells[1], h.def.cells[2]
	local dir = Gebouwen.Richting[h.f] or Gebouwen.Richting[0]
	local kandidaten = {}
	if dir.Z < 0 then
		for x = h.gx, h.gx + w - 1 do
			table.insert(kandidaten, Vector3.new(x, 0, h.gz - 1))
		end
	elseif dir.Z > 0 then
		for x = h.gx, h.gx + w - 1 do
			table.insert(kandidaten, Vector3.new(x, 0, h.gz + hh))
		end
	elseif dir.X < 0 then
		for z = h.gz, h.gz + hh - 1 do
			table.insert(kandidaten, Vector3.new(h.gx - 1, 0, z))
		end
	else
		for z = h.gz, h.gz + hh - 1 do
			table.insert(kandidaten, Vector3.new(h.gx + w, 0, z))
		end
	end
	-- het middelste vakje eerst
	local mid = (#kandidaten + 1) / 2
	local beste, besteAfst = nil, math.huge
	for i, c in kandidaten do
		if d.wegen[kv(c)] and math.abs(i - mid) < besteAfst then
			beste, besteAfst = c, math.abs(i - mid)
		end
	end
	if beste then
		return beste
	end
	-- anders: elk wegvakje dat ertegenaan ligt
	for x = h.gx - 1, h.gx + w do
		for z = h.gz - 1, h.gz + hh do
			local buitenX = x < h.gx or x >= h.gx + w
			local buitenZ = z < h.gz or z >= h.gz + hh
			if buitenX ~= buitenZ and d.wegen[k(x, z)] then
				return Vector3.new(x, 0, z)
			end
		end
	end
	return nil
end

-- Kortste weg over de wegen (breedte-eerst zoeken)
local function zoek(d, van: Vector3)
	local vorige = { [kv(van)] = false }
	local afst = { [kv(van)] = 0 }
	local rij = { van }
	local i = 1
	while i <= #rij and i < 20000 do
		local c = rij[i]
		i += 1
		for _, dir in DIRS do
			local v = c + dir
			local key = kv(v)
			if d.wegen[key] and vorige[key] == nil then
				vorige[key] = c
				afst[key] = afst[kv(c)] + 1
				table.insert(rij, v)
			end
		end
	end
	return vorige, afst
end

local function padNaar(vorige, van: Vector3, naar: Vector3): { Vector3 }
	local lijst = {}
	local c: Vector3? = naar
	while c and #lijst < 20000 do
		table.insert(lijst, 1, c)
		if c == van then
			break
		end
		c = vorige[kv(c)] or nil
	end
	return lijst
end

-- De buslijn: van halte naar halte (de dichtstbijzijnde eerst) en weer terug naar de eerste.
local function busRoute(d)
	local stops, gezien = {}, {}
	for _, lijst in { d.depots, d.haltes } do
		for _, h in lijst do
			local c = halteVak(d, h)
			if c and not gezien[kv(c)] then
				gezien[kv(c)] = true
				table.insert(stops, c)
			end
		end
	end
	if #stops < 2 then
		return nil
	end
	local zoekCache = {}
	local function zoekVan(c: Vector3)
		local key = kv(c)
		if not zoekCache[key] then
			local v, a = zoek(d, c)
			zoekCache[key] = { v, a }
		end
		return zoekCache[key][1], zoekCache[key][2]
	end
	local orde = { stops[1] }
	local rest = {}
	for i = 2, #stops do
		table.insert(rest, stops[i])
	end
	while #rest > 0 do
		local _, afst = zoekVan(orde[#orde])
		local beste, besteI = math.huge, nil
		for i, c in rest do
			local a = afst[kv(c)]
			if a and a < beste then
				beste, besteI = a, i
			end
		end
		if not besteI then
			break
		end
		table.insert(orde, table.remove(rest, besteI))
	end
	if #orde < 2 then
		return nil
	end
	local route = {}
	for i = 1, #orde do
		local a, b = orde[i], orde[i % #orde + 1]
		local vorige = zoekVan(a)
		local pad = padNaar(vorige, a, b)
		for j = (i == 1) and 1 or 2, #pad do
			table.insert(route, pad[j])
		end
	end
	table.remove(route) -- het laatste vakje is weer het eerste
	if #route < 2 then
		return nil
	end
	local isStop = {}
	for _, c in orde do
		isStop[kv(c)] = true
	end
	local halte = {}
	for i, c in route do
		halte[i] = isStop[kv(c)] == true
	end
	return { cellen = route, halte = halte, aantalHaltes = #orde }
end

local busNr = 0
local function nieuweBus(route, i: number)
	busNr += 1
	local kleur = Vervoer.BUS_KLEUREN[(busNr - 1) % #Vervoer.BUS_KLEUREN + 1]
	local lijn = ({ "1  CENTRUM", "2  STRAND", "3  STATION", "4  PARK" })[(busNr - 1) % 4 + 1]
	return { v = maakVoertuig(Vervoer.BusDelen(kleur, lijn)), i = i, t = 0, zicht = 0, wacht = 1, vast = 0, negeer = 0 }
end

local function groenVoor(d, c: Vector3, dir: Vector3): boolean
	local m = d.wegModel[kv(c)]
	if not (m and m.Parent and m:GetAttribute("Stoplicht")) then
		return true
	end
	local as = math.abs(dir.X) > 0.5 and "x" or "z"
	return Config.Stoplicht(workspace:GetServerTimeNow(), math.floor(c.X + 0.5), math.floor(c.Z + 0.5), as) == "groen"
end

local function voertuigVoor(stad, bus, cf: CFrame): boolean
	local voor = cf.Position + cf.LookVector * 6
	for _, b in stad.bussen do
		if b ~= bus and b.cf and not b.weg and (b.cf.Position - voor).Magnitude < 4.5 and b.cf.LookVector:Dot(cf.LookVector) > 0.3 then
			return true
		end
	end
	verkeerMap = verkeerMap and verkeerMap.Parent and verkeerMap or workspace:FindFirstChild("Verkeer")
	if verkeerMap then
		for _, p in verkeerMap:GetChildren() do
			if p.Name == "Romp" and p:IsA("BasePart") and p.Transparency < 0.9 then
				if (p.Position - voor).Magnitude < 3.5 and p.CFrame.LookVector:Dot(cf.LookVector) > 0.3 then
					return true
				end
			end
		end
	end
	return false
end

local function busStap(stad, bus, dt: number)
	local route = stad.route
	if bus.weg or not route then
		bus.weg = true
		bus.zicht = math.max(0, bus.zicht - dt * 2)
		if bus.cf then
			plaats(bus.v, bus.cf, bus.zicht)
		end
		return
	end
	local d = stad.data
	local cellen = route.cellen
	local n = #cellen
	bus.i = (bus.i - 1) % n + 1
	local c = cellen[bus.i]
	local binnen = c - cellen[(bus.i - 2) % n + 1]
	local uit = cellen[bus.i % n + 1] - c
	local keren = binnen == -uit
	local lengte = binnen == uit and CS or (keren and CS * 1.3 or CS * 0.8)
	bus.zicht = math.min(1, bus.zicht + dt * 2)

	-- Wachten: bij de halte, voor een speler, achter een auto of bus, bij rood of bij een dichte overweg
	local wacht = false
	if bus.wacht > 0 then
		bus.wacht -= dt
		wacht = true
	end
	local cf = bus.cf
	if not wacht and cf then
		if spelerOp(cf.Position + cf.LookVector * 5.5, 2.6) then
			wacht = true
		elseif bus.negeer <= 0 and voertuigVoor(stad, bus, cf) then
			wacht = true
			bus.vast += dt
			if bus.vast > 5 then
				-- Al heel lang vast (iedereen wacht op elkaar)? Dan rijdt de bus toch door.
				bus.negeer, bus.vast = 1.5, 0
			end
		else
			bus.vast = 0
		end
	end
	bus.negeer -= dt
	if not wacht and bus.t >= 0.55 and bus.t < 1 then
		local volgend = c + uit
		if not groenVoor(d, volgend, uit) then
			wacht = true
		elseif Vervoer.Dicht[kv(volgend)] and not Vervoer.Dicht[kv(c)] then
			wacht = true
		end
	end
	if not wacht then
		local oud = bus.t
		bus.t += BUS_V * dt / lengte
		if route.halte[bus.i] and oud < 0.5 and bus.t >= 0.5 then
			bus.t = 0.5
			bus.wacht = 3 -- deuren open, mensen in en uit
		end
		if bus.t >= 1 then
			bus.t -= 1
			bus.i = bus.i % n + 1
			return busStap(stad, bus, 0)
		end
	end

	-- Waar staat de bus nu? Een bochtje door het midden van het vakje, of keren op een doodlopend eind.
	local t = bus.t
	local m = midden(c, WEGHOOGTE)
	local pos, richting
	if keren then
		local p0 = m - binnen * (CS / 2)
		if t < 0.35 then
			pos, richting = p0:Lerp(m, t / 0.35), binnen
		elseif t < 0.65 then
			local hoek = (t - 0.35) / 0.3 * math.pi
			local links = Vector3.new(binnen.Z, 0, -binnen.X)
			pos, richting = m, binnen * math.cos(hoek) + links * math.sin(hoek)
		else
			pos, richting = m:Lerp(m + uit * (CS / 2), (t - 0.65) / 0.35), uit
		end
	else
		local p0, p2 = m - binnen * (CS / 2), m + uit * (CS / 2)
		pos = Vervoer.Boog(p0, m, p2, t)
		richting = 2 * (1 - t) * (m - p0) + 2 * t * (p2 - m)
		if richting.Magnitude < 0.01 then
			richting = uit
		end
	end
	richting = richting.Unit
	pos += Vector3.new(-richting.Z, 0, richting.X) * BAAN
	bus.cf = CFrame.lookAt(pos, pos + richting)
	plaats(bus.v, bus.cf, bus.zicht)
end

-- Per stad bijhouden ------------------------------------------------------------------------
local steden: { [Instance]: any } = {}

local function volgStad(f: Instance)
	if steden[f] or not f:IsA("Folder") or string.sub(f.Name, 1, 5) ~= "Stad_" then
		return
	end
	local stad = { folder = f, vuil = true, railSig = nil, wegSig = nil, treinen = {}, bussen = {}, route = nil, data = nil, check = 0 }
	steden[f] = stad
	local function markeer()
		stad.vuil = true
	end
	f.ChildAdded:Connect(markeer)
	f.ChildRemoved:Connect(markeer)
end

for _, f in workspace:GetChildren() do
	volgStad(f)
end
workspace.ChildAdded:Connect(volgStad)

local function herlees(stad)
	local d = lees(stad.folder)
	stad.data = d
	if d.railSig ~= stad.railSig then
		stad.railSig = d.railSig
		local oud = stad.treinen
		stad.treinen = {}
		for _, r in treinRoutes(d, oud) do
			local tr = nieuweTrein(r.pad, r.oud)
			if tr then
				table.insert(stad.treinen, tr)
			end
		end
		for _, tr in oud do
			treinWeg(tr)
		end
	end
	if d.wegSig ~= stad.wegSig then
		stad.wegSig = d.wegSig
		local route = busRoute(d)
		stad.route = route
		if not route then
			for _, b in stad.bussen do
				b.weg = true
			end
			return
		end
		-- Bestaande bussen rijden verder op de nieuwe lijn (als hun stukje weg er nog is)
		local plek = {}
		for i, c in route.cellen do
			plek[kv(c)] = plek[kv(c)] or i
		end
		local actief = 0
		for _, b in stad.bussen do
			if not b.weg then
				local cOud = b.cel
				local j = cOud and plek[kv(cOud)]
				if j then
					b.i = j
					actief += 1
				else
					b.weg = true
				end
			end
		end
		local aantal = math.clamp(route.aantalHaltes // 2, 1, 3) + (#d.depots > 0 and 1 or 0)
		local n = #route.cellen
		aantal = math.min(aantal, math.max(1, n // 6))
		for _, b in stad.bussen do
			if not b.weg and actief > aantal then
				b.weg = true
				actief -= 1
			end
		end
		local nieuw = 0
		while actief < aantal do
			local i = math.floor(nieuw * n / aantal) % n + 1
			table.insert(stad.bussen, nieuweBus(route, i))
			actief += 1
			nieuw += 1
		end
	end
end

RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	table.clear(Vervoer.Dicht)
	table.clear(Vervoer.Bussen)
	for f, stad in steden do
		if not f.Parent then
			for _, tr in stad.treinen do
				treinWeg(tr)
			end
			for _, b in stad.bussen do
				sloop(b.v)
			end
			steden[f] = nil
			continue
		end
		stad.check -= dt
		if stad.vuil or stad.check <= 0 then
			stad.vuil = false
			stad.check = 1.5 -- af en toe opnieuw kijken (bijvoorbeeld als een weg een overweg wordt)
			local ok, err = pcall(herlees, stad)
			if not ok then
				warn("OV: " .. tostring(err))
			end
		end
		for _, tr in stad.treinen do
			treinStap(tr, dt, stad.data)
			for _, o in tr.pad.overwegen do
				if overwegDicht(tr, o.s) then
					Vervoer.Dicht[o.key] = true
				end
			end
		end
		for i = #stad.bussen, 1, -1 do
			local b = stad.bussen[i]
			busStap(stad, b, dt)
			if b.route ~= stad.route then
				b.route = stad.route
			end
			if stad.route and not b.weg then
				b.cel = stad.route.cellen[b.i]
			end
			if b.weg and b.zicht <= 0 then
				sloop(b.v)
				table.remove(stad.bussen, i)
			elseif b.cf and not b.weg then
				table.insert(Vervoer.Bussen, b.cf)
			end
		end
	end
	for _, stad in steden do
		if stad.data then
			overwegen(stad.data, dt)
		end
	end
end)
]==])

put("LocalScript", "Pret", SPS, [==[
-- Pret (client): vissen met het vang-spelletje, het visboek, gouden sterren zoeken en de ziplijn.
-- De server (ServerScriptService.Pret) beslist welke vis je vangt en geeft de munten.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ContextActionService = game:GetService("ContextActionService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Landschap = require(Shared:WaitForChild("Landschap"))
local Uitjes = require(Shared:WaitForChild("Uitjes"))
local Geluid = require(Shared:WaitForChild("Geluid"))
local R = ReplicatedStorage:WaitForChild("PretRemotes")

local player = Players.LocalPlayer
local CS = Config.CellSize
local INK = Color3.fromRGB(40, 40, 90)
local GEEL = Color3.fromRGB(255, 217, 15)
local WIT = Color3.new(1, 1, 1)

local function speel(naam: string, opties: any?)
	pcall(Geluid.Speel, naam, opties)
end

-- Plons (geluid uit Roblox zelf)
local function plons(plek: Instance?)
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/impact_water.mp3"
	s.Volume = 0.7
	s.PlaybackSpeed = 1 + math.random() * 0.2
	pcall(function()
		s.SoundGroup = Geluid.Groep()
	end)
	s.Parent = plek or workspace
	s:Play()
	Debris:AddItem(s, 3)
end

local data = { emmer = {}, boek = {}, aas = 0, goud = false, sterren = {} }

-- UI -------------------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "PretUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
-- Sibling: kinderen tekenen altijd boven hun ouder (anders was het Visboek leeg)
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function hoek(g: GuiObject, r: number, rand: boolean?)
	Instance.new("UICorner", g).CornerRadius = UDim.new(0, r)
	if rand ~= false then
		local s = Instance.new("UIStroke")
		s.Thickness = 3
		s.Color = INK
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = g
	end
end

local function tekst(parent: Instance, t: string, size: number, kleur: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.Text = t
	l.TextSize = size
	l.TextColor3 = kleur or INK
	l.TextWrapped = true
	l.Parent = parent
	return l
end

local function knop(parent: Instance, t: string, kleur: Color3): TextButton
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = kleur
	b.Font = Enum.Font.FredokaOne
	b.TextColor3 = WIT
	b.TextSize = 16
	b.Text = t
	b.AutoButtonColor = true
	b.Parent = parent
	hoek(b, 10)
	return b
end

-- Melding midden boven in beeld
local melding = tekst(gui, "", 22, WIT)
melding.Size = UDim2.new(0.8, 0, 0, 34)
melding.Position = UDim2.new(0.1, 0, 0, 58)
melding.TextStrokeTransparency = 0
melding.TextStrokeColor3 = INK
melding.TextTransparency = 1
melding.TextStrokeTransparency = 1
local meldToken = 0
local function meld(t: string, goed: boolean?)
	meldToken += 1
	local mijn = meldToken
	melding.Text = t
	melding.TextColor3 = goed == false and Color3.fromRGB(255, 150, 150) or Color3.fromRGB(255, 245, 160)
	melding.TextTransparency = 0
	melding.TextStrokeTransparency = 0
	task.delay(3.2, function()
		if mijn == meldToken then
			TweenService:Create(melding, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end
R:WaitForChild("Bericht").OnClientEvent:Connect(function(t: string, goed: boolean)
	meld(t, goed)
	if goed == false then
		speel("fout")
	end
end)

-- Klein paneel links: emmer, visboek, sterren
local paneel = Instance.new("Frame")
paneel.Name = "PretPaneel"
paneel.BackgroundColor3 = Color3.fromRGB(120, 200, 255)
paneel.Size = UDim2.fromOffset(190, 84)
-- Links, onder het chatvenster van Roblox (dat is ongeveer 312 px hoog vanaf boven), boven het bouwmenu
paneel.Position = UDim2.fromOffset(12, 330)
paneel.Parent = gui
hoek(paneel, 12)
local emmerLabel = tekst(paneel, "", 15)
emmerLabel.Size = UDim2.new(1, -16, 0, 20)
emmerLabel.Position = UDim2.fromOffset(10, 6)
emmerLabel.TextXAlignment = Enum.TextXAlignment.Left
local sterLabel = tekst(paneel, "", 15)
sterLabel.Size = UDim2.new(1, -16, 0, 20)
sterLabel.Position = UDim2.fromOffset(10, 27)
sterLabel.TextXAlignment = Enum.TextXAlignment.Left
local boekKnop = knop(paneel, "Visboek", Color3.fromRGB(60, 130, 230))
boekKnop.Size = UDim2.new(1, -16, 0, 26)
boekKnop.Position = UDim2.fromOffset(8, 51)
boekKnop.TextSize = 15

local alleVissen = {}
for _, v in Uitjes.Vissen do
	table.insert(alleVissen, v)
end
for _, v in Uitjes.Rommel do
	table.insert(alleVissen, v)
end

local function telBoek(): number
	local n = 0
	for _, v in alleVissen do
		if data.boek[v.id] then
			n += 1
		end
	end
	return n
end

local huidigDal = { 0, 0 }
local function sterrenGevonden(i: number, j: number): (number, number)
	local lijst = Uitjes.Sterren(i, j)
	local nu = workspace:GetServerTimeNow()
	local n = 0
	for m = 1, #lijst do
		local t = data.sterren[i .. "," .. j .. "," .. m]
		if t and nu - t < Uitjes.SterWacht then
			n += 1
		end
	end
	return n, #lijst
end

local function verversPaneel()
	local aas = data.aas > 0 and ("  ·  aas " .. data.aas) or ""
	emmerLabel.Text = "Emmer: " .. #data.emmer .. "/" .. Uitjes.EmmerMax .. aas
	local n, tot = sterrenGevonden(huidigDal[1], huidigDal[2])
	sterLabel.Text = "Sterren: " .. n .. "/" .. tot .. "   Boek: " .. telBoek() .. "/" .. #alleVissen
end

-- Een vis in een ViewportFrame laten zien (draait langzaam rond als draai = true)
local draaiers: { [ViewportFrame]: Model } = setmetatable({}, { __mode = "k" }) :: any
local function visBeeld(parent: Instance, id: string, zwart: boolean?, draai: boolean?): ViewportFrame
	local vf = Instance.new("ViewportFrame")
	vf.BackgroundTransparency = 1
	vf.Ambient = Color3.fromRGB(190, 190, 200)
	vf.LightColor = WIT
	vf.LightDirection = Vector3.new(-0.4, -1, -0.6)
	vf.Parent = parent
	local model = Uitjes.MaakVis(id, 2)
	if zwart then
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				p.Color = Color3.fromRGB(30, 35, 60)
				p.Material = Enum.Material.SmoothPlastic
			elseif p:IsA("Light") then
				p:Destroy()
			end
		end
	end
	model:PivotTo(CFrame.new())
	model.Parent = vf
	local cam = Instance.new("Camera")
	cam.FieldOfView = 40
	cam.CFrame = CFrame.lookAt(Vector3.new(0.4, 0.8, 4.3), Vector3.new(0, 0, 0))
	cam.Parent = vf
	vf.CurrentCamera = cam
	if draai then
		draaiers[vf] = model
	end
	return vf
end

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for vf, model in draaiers do
		if vf.Parent and vf.Visible then
			model:PivotTo(CFrame.Angles(0, math.sin(t * 1.3) * 0.6, math.sin(t * 2.1) * 0.08))
		end
	end
end)

-- Visboek ----------------------------------------------------------------------------------
local boek = Instance.new("Frame")
boek.Name = "Visboek"
boek.AnchorPoint = Vector2.new(0.5, 0.5)
boek.Position = UDim2.fromScale(0.5, 0.47)
boek.Size = UDim2.fromScale(0.9, 0.78)
boek.BackgroundColor3 = Color3.fromRGB(255, 245, 210)
boek.Visible = false
boek.ZIndex = 5
boek.Parent = gui
hoek(boek, 16)
local maat = Instance.new("UISizeConstraint")
maat.MaxSize = Vector2.new(720, 520)
maat.Parent = boek
local boekTitel = tekst(boek, "Visboek", 26)
boekTitel.Size = UDim2.new(1, -120, 0, 40)
boekTitel.Position = UDim2.fromOffset(16, 8)
boekTitel.TextXAlignment = Enum.TextXAlignment.Left
local sluit = knop(boek, "Sluiten", Color3.fromRGB(220, 70, 60))
sluit.Size = UDim2.fromOffset(96, 34)
sluit.AnchorPoint = Vector2.new(1, 0)
sluit.Position = UDim2.new(1, -12, 0, 10)
local lijstFrame = Instance.new("ScrollingFrame")
lijstFrame.BackgroundTransparency = 1
lijstFrame.BorderSizePixel = 0
lijstFrame.Size = UDim2.new(1, -24, 1, -62)
lijstFrame.Position = UDim2.fromOffset(12, 54)
lijstFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
lijstFrame.CanvasSize = UDim2.new()
lijstFrame.ScrollBarThickness = 8
lijstFrame.Parent = boek
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.fromOffset(150, 150)
grid.CellPadding = UDim2.fromOffset(10, 10)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = lijstFrame

local function vulBoek()
	for _, c in lijstFrame:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	boekTitel.Text = "Visboek  " .. telBoek() .. "/" .. #alleVissen
	for n, v in alleVissen do
		local b = data.boek[v.id]
		local kaart = Instance.new("Frame")
		kaart.LayoutOrder = n
		kaart.BackgroundColor3 = b and WIT or Color3.fromRGB(215, 215, 225)
		kaart.Parent = lijstFrame
		Instance.new("UICorner", kaart).CornerRadius = UDim.new(0, 12)
		local rand = Instance.new("UIStroke")
		rand.Thickness = 3
		rand.Color = b and Uitjes.Zeldzaam[v.zeld].kleur or Color3.fromRGB(150, 150, 165)
		rand.Parent = kaart
		local vf = visBeeld(kaart, v.id, not b, false)
		vf.Size = UDim2.new(1, -10, 0, 82)
		vf.Position = UDim2.fromOffset(5, 4)
		local naam = tekst(kaart, b and v.naam or "???", 15)
		naam.Size = UDim2.new(1, -8, 0, 20)
		naam.Position = UDim2.fromOffset(4, 86)
		local onder = tekst(kaart, "", 12, Color3.fromRGB(90, 90, 120))
		onder.Size = UDim2.new(1, -8, 0, 40)
		onder.Position = UDim2.fromOffset(4, 106)
		if b then
			local z = Uitjes.Zeldzaam[v.zeld].naam
			if v.schat then
				onder.Text = z .. " · " .. b.n .. "x gevonden"
			else
				onder.Text = z .. " · " .. b.n .. "x\nrecord " .. b.kg .. " kg"
			end
		else
			local waar = v.water == "meer" and "in het meer" or v.water == "rivier" and "in de rivier" or "overal"
			onder.Text = "Nog niet gevangen\n(" .. waar .. (v.nacht and ", 's nachts" or "") .. ")"
		end
	end
end
boekKnop.Activated:Connect(function()
	boek.Visible = not boek.Visible
	if boek.Visible then
		vulBoek()
	end
end)
sluit.Activated:Connect(function()
	boek.Visible = false
end)

-- Vangst-kaartje ---------------------------------------------------------------------------
local kaart = Instance.new("Frame")
kaart.Name = "Vangst"
kaart.AnchorPoint = Vector2.new(0.5, 0)
kaart.Position = UDim2.new(0.5, 0, 0, 96)
kaart.Size = UDim2.fromOffset(400, 150)
kaart.BackgroundColor3 = WIT
kaart.Visible = false
kaart.Parent = gui
hoek(kaart, 16)
local kaartRand = kaart:FindFirstChildOfClass("UIStroke") :: UIStroke
local kaartBeeld: ViewportFrame? = nil
local kaartTitel = tekst(kaart, "", 24)
kaartTitel.Size = UDim2.new(1, -160, 0, 30)
kaartTitel.Position = UDim2.fromOffset(150, 10)
kaartTitel.TextXAlignment = Enum.TextXAlignment.Left
local kaartNaam = tekst(kaart, "", 20)
kaartNaam.Size = UDim2.new(1, -160, 0, 26)
kaartNaam.Position = UDim2.fromOffset(150, 42)
kaartNaam.TextXAlignment = Enum.TextXAlignment.Left
kaartNaam.TextStrokeTransparency = 0.6
local kaartInfo = tekst(kaart, "", 15, Color3.fromRGB(80, 80, 110))
kaartInfo.Size = UDim2.new(1, -160, 0, 70)
kaartInfo.Position = UDim2.fromOffset(150, 70)
kaartInfo.TextXAlignment = Enum.TextXAlignment.Left
kaartInfo.TextYAlignment = Enum.TextYAlignment.Top
local kaartToken = 0

local function toonVangst(res)
	local v = Uitjes.ById[res.id]
	if not v then
		return
	end
	kaartToken += 1
	local mijn = kaartToken
	if kaartBeeld then
		kaartBeeld:Destroy()
	end
	kaartBeeld = visBeeld(kaart, v.id, false, true)
	local beeld = kaartBeeld :: ViewportFrame
	beeld.Size = UDim2.fromOffset(140, 130)
	beeld.Position = UDim2.fromOffset(6, 10)
	local z = Uitjes.Zeldzaam[v.zeld]
	kaartRand.Color = z.kleur
	kaartRand.Thickness = 5
	if v.schat then
		kaartTitel.Text = "Een schat!"
		kaartInfo.Text = "+" .. res.waarde .. " munten!\n" .. v.tekst
	elseif v.rommel then
		kaartTitel.Text = "Ehh... rommel"
		kaartInfo.Text = v.tekst .. "\nWaard: " .. res.waarde .. " munt"
	else
		kaartTitel.Text = res.nieuw and "NIEUW! Gevangen!" or (res.record and "Nieuw record!" or "Gevangen!")
		kaartInfo.Text = res.kg .. " kg  ·  " .. res.waarde .. " munten  ·  " .. z.naam .. "\n" .. v.tekst
	end
	if res.vol then
		kaartInfo.Text = "Je emmer is vol! Verkoop je vissen bij de viskraam."
	end
	kaartNaam.Text = v.naam
	kaartNaam.TextColor3 = z.kleur:Lerp(INK, 0.25)
	kaart.Visible = true
	kaart.Size = UDim2.fromOffset(300, 110)
	TweenService:Create(kaart, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(400, 150) }):Play()
	task.delay(4.5, function()
		if mijn == kaartToken then
			kaart.Visible = false
		end
	end)
end

-- Vang-spelletje ----------------------------------------------------------------------------
local spel = Instance.new("Frame")
spel.Name = "VangSpel"
spel.AnchorPoint = Vector2.new(1, 0.5)
spel.Position = UDim2.new(1, -24, 0.45, 0)
spel.Size = UDim2.fromOffset(150, 380)
spel.BackgroundColor3 = GEEL
spel.Visible = false
spel.Parent = gui
hoek(spel, 16)
local spelTitel = tekst(spel, "Vangen!", 22)
spelTitel.Size = UDim2.new(1, 0, 0, 30)
spelTitel.Position = UDim2.fromOffset(0, 6)
local balk = Instance.new("Frame")
balk.Name = "Water"
balk.Size = UDim2.fromOffset(70, 290)
balk.Position = UDim2.fromOffset(18, 40)
balk.BackgroundColor3 = Color3.fromRGB(70, 160, 230)
balk.ClipsDescendants = true
balk.Parent = spel
hoek(balk, 10)
local verloop = Instance.new("UIGradient")
verloop.Rotation = 90
verloop.Color = ColorSequence.new(Color3.fromRGB(120, 210, 255), Color3.fromRGB(30, 80, 170))
verloop.Parent = balk
local vak = Instance.new("Frame")
vak.Name = "Vangvak"
vak.BackgroundColor3 = Color3.fromRGB(120, 255, 120)
vak.BackgroundTransparency = 0.35
vak.Size = UDim2.new(1, -8, 0.3, 0)
vak.Position = UDim2.new(0, 4, 0.7, 0)
vak.Parent = balk
hoek(vak, 8, false)
local vakRand = Instance.new("UIStroke")
vakRand.Thickness = 2
vakRand.Color = Color3.fromRGB(40, 150, 40)
vakRand.Parent = vak
local visIcoon = tekst(balk, "🐟", 30)
visIcoon.Size = UDim2.fromOffset(40, 36)
visIcoon.AnchorPoint = Vector2.new(0.5, 0.5)
visIcoon.Position = UDim2.fromScale(0.5, 0.5)
visIcoon.ZIndex = 3
local voortgang = Instance.new("Frame")
voortgang.Size = UDim2.fromOffset(24, 290)
voortgang.Position = UDim2.fromOffset(104, 40)
voortgang.BackgroundColor3 = Color3.fromRGB(60, 60, 80)
voortgang.ClipsDescendants = true
voortgang.Parent = spel
hoek(voortgang, 8)
local vulling = Instance.new("Frame")
vulling.AnchorPoint = Vector2.new(0, 1)
vulling.Position = UDim2.fromScale(0, 1)
vulling.Size = UDim2.fromScale(1, 0.3)
vulling.BackgroundColor3 = Color3.fromRGB(120, 230, 90)
vulling.BorderSizePixel = 0
vulling.Parent = voortgang
local spelUitleg = tekst(spel, "Houd ingedrukt!", 14)
spelUitleg.Size = UDim2.new(1, -8, 0, 36)
spelUitleg.Position = UDim2.fromOffset(4, 336)

-- Vis-status ---------------------------------------------------------------------------------
local staat = "klaar" -- klaar | werpen | wachten | beet | spel | binnen
local castId = 0
local castMoeite = 1
local dobber: BasePart? = nil
local dobberPos = Vector3.zero
local lijn: Beam? = nil
local uitroep: BillboardGui? = nil
local ingedrukt = false
-- Tijdens het vangspel: spatie (en A op de controller) houdt de vis vast in plaats van te springen
local function vangToets(_, st: Enum.UserInputState)
	if st == Enum.UserInputState.Begin then
		ingedrukt = true
	elseif st == Enum.UserInputState.End or st == Enum.UserInputState.Cancel then
		ingedrukt = false
	end
	return Enum.ContextActionResult.Sink
end
local function blokSprong(aan: boolean)
	if aan then
		ContextActionService:BindActionAtPriority("VangspelHouden", vangToets, false, Enum.ContextActionPriority.High.Value + 100, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
	else
		ContextActionService:UnbindAction("VangspelHouden")
	end
end
local actieveHengel: Tool? = nil

local lijnMap = Instance.new("Folder")
lijnMap.Name = "VisLijn"
lijnMap.Parent = workspace

local function opruimen()
	if dobber then
		dobber:Destroy()
		dobber = nil
	end
	if lijn then
		lijn:Destroy()
		lijn = nil
	end
	if uitroep then
		uitroep:Destroy()
		uitroep = nil
	end
	spel.Visible = false
	blokSprong(false)
end

local function stop(tekstje: string?, goed: boolean?)
	if staat == "wachten" or staat == "beet" or staat == "spel" then
		R.Mislukt:FireServer()
	end
	staat = "klaar"
	opruimen()
	if tekstje then
		meld(tekstje, goed)
	end
end

local function tipVan(tool: Tool): Attachment?
	local stang = tool:FindFirstChild("Stang")
	return stang and stang:FindFirstChild("Tip") :: Attachment?
end

-- Waar gooien we de lijn? Eerst waar je met de muis op het water klikt, anders recht voor je.
local function zoekWater(root: BasePart): Vector3?
	local cam = workspace.CurrentCamera
	local muis = UserInputService:GetMouseLocation()
	local ray = cam:ViewportPointToRay(muis.X, muis.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character :: Instance, lijnMap }
	params.IgnoreWater = false
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, params)
	if hit and hit.Material == Enum.Material.Water then
		local p = hit.Position
		local plat = Vector3.new(p.X - root.Position.X, 0, p.Z - root.Position.Z)
		if plat.Magnitude <= Uitjes.WerpAfstand and Landschap.Soort(math.floor(p.X / CS), math.floor(p.Z / CS)) == "water" then
			return Vector3.new(p.X, Landschap.WaterY, p.Z)
		end
	end
	-- Recht vooruit zoeken
	local kijk = root.CFrame.LookVector
	kijk = Vector3.new(kijk.X, 0, kijk.Z).Unit
	for afstand = 5, Uitjes.WerpAfstand - 4, 1 do
		local p = root.Position + kijk * afstand
		if Landschap.Soort(math.floor(p.X / CS), math.floor(p.Z / CS)) == "water" then
			-- een stukje verder het water in
			local q = p + kijk * 4
			if Landschap.Soort(math.floor(q.X / CS), math.floor(q.Z / CS)) == "water" then
				p = q
			end
			return Vector3.new(p.X, Landschap.WaterY, p.Z)
		end
	end
	return nil
end

local function maakDobber(): BasePart
	local d = Instance.new("Part")
	d.Name = "Dobber"
	d.Shape = Enum.PartType.Ball
	d.Size = Vector3.new(0.5, 0.5, 0.5)
	d.Color = Color3.fromRGB(230, 40, 40)
	d.Anchored = true
	d.CanCollide = false
	d.CanQuery = false
	d.CanTouch = false
	d.Parent = lijnMap
	local band = Instance.new("Part")
	band.Name = "Band"
	band.Shape = Enum.PartType.Cylinder
	band.Size = Vector3.new(0.12, 0.52, 0.52)
	band.Color = WIT
	band.Anchored = true
	band.CanCollide = false
	band.CanQuery = false
	band.Parent = d
	local stokje = Instance.new("Part")
	stokje.Name = "Stokje"
	stokje.Size = Vector3.new(0.08, 0.4, 0.08)
	stokje.Color = Color3.fromRGB(255, 220, 40)
	stokje.Anchored = true
	stokje.CanCollide = false
	stokje.CanQuery = false
	stokje.Parent = d
	local att = Instance.new("Attachment")
	att.Name = "Lijn"
	att.Position = Vector3.new(0, 0.25, 0)
	att.Parent = d
	return d
end

local function zetDobber(p: Vector3)
	local d = dobber
	if not d then
		return
	end
	d.CFrame = CFrame.new(p)
	local band = d:FindFirstChild("Band") :: BasePart
	band.CFrame = CFrame.new(p) * CFrame.Angles(0, 0, math.rad(90))
	local stokje = d:FindFirstChild("Stokje") :: BasePart
	stokje.CFrame = CFrame.new(p + Vector3.new(0, 0.4, 0))
end

local function rimpel(p: Vector3, groot: number)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.Material = Enum.Material.Neon
	ring.Color = WIT
	ring.Transparency = 0.3
	ring.Size = Vector3.new(0.05, 0.6, 0.6)
	ring.CFrame = CFrame.new(p.X, Landschap.WaterY + 0.05, p.Z) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = lijnMap
	TweenService:Create(ring, TweenInfo.new(0.8), { Size = Vector3.new(0.05, groot, groot), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.9)
end

local function maakUitroep(char: Model)
	local head = char:FindFirstChild("Head")
	if not head then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(70, 70)
	bb.StudsOffset = Vector3.new(0, 2.2, 0)
	bb.AlwaysOnTop = true
	local l = tekst(bb, "!", 60, Color3.fromRGB(255, 60, 60))
	l.Size = UDim2.fromScale(1, 1)
	l.TextStrokeTransparency = 0
	l.TextStrokeColor3 = WIT
	bb.Parent = head
	uitroep = bb
	TweenService:Create(l, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1, true), { TextSize = 72 }):Play()
end

-- Na het vangen: de vis vliegt uit het water naar je toe
local function visVliegt(id: string, van: Vector3, naar: BasePart)
	local model = Uitjes.MaakVis(id, 1.3)
	model.Parent = lijnMap
	local t0 = os.clock()
	local verbinding
	verbinding = RunService.RenderStepped:Connect(function()
		local s = math.min(1, (os.clock() - t0) / 0.6)
		local doel = naar.Position + Vector3.new(0, 2.5, 0)
		local p = van:Lerp(doel, s) + Vector3.new(0, 6 * s * (1 - s), 0)
		model:PivotTo(CFrame.new(p) * CFrame.Angles(0, s * 8, math.sin(s * 20) * 0.4))
		if s >= 1 then
			verbinding:Disconnect()
			task.delay(0.6, function()
				model:Destroy()
			end)
		end
	end)
end

local function speelVangspel(moeite: number, goud: boolean): boolean
	staat = "spel"
	spel.Visible = true
	blokSprong(true)
	spelUitleg.Text = UserInputService.TouchEnabled and "Houd je vinger op het scherm!" or "Houd de muis of spatie ingedrukt!"
	local vakH = (goud and 0.34 or 0.27) * (1 - (moeite - 1) * 0.07)
	vak.Size = UDim2.new(1, -8, vakH, 0)
	local zp, zv = 0, 0 -- onderkant van het vangvak (0 = onder, 1 = boven) en snelheid
	local fp, ft = 0.3, 0.5 -- vis: plek en doel
	local volgende = 0
	local stand = 0.3
	local klaar: boolean? = nil
	local t = os.clock()
	while klaar == nil do
		local dt = math.min(RunService.RenderStepped:Wait(), 0.05)
		if staat ~= "spel" then
			return false
		end
		t += dt
		-- Vangvak
		if ingedrukt then
			zv += 2.8 * dt
		else
			zv -= 2.5 * dt
		end
		zv = math.clamp(zv, -1.4, 1.4)
		zp += zv * dt
		if zp < 0 then
			zp, zv = 0, -zv * 0.25
		elseif zp > 1 - vakH then
			zp, zv = 1 - vakH, -zv * 0.25
		end
		-- Vis zwemt naar steeds een nieuw doel; moeilijke vissen schieten soms weg
		if t > volgende then
			ft = math.random()
			volgende = t + (0.5 + math.random() * 1.3) / (0.6 + moeite * 0.25)
			if moeite >= 3 and math.random() < 0.25 then
				ft = fp < 0.5 and 0.9 + math.random() * 0.1 or math.random() * 0.1
			end
		end
		local snelheid = 0.18 + moeite * 0.11
		fp += math.clamp(ft - fp, -snelheid * dt, snelheid * dt) + math.sin(t * (3 + moeite)) * 0.002 * moeite
		fp = math.clamp(fp, 0.03, 0.97)
		local binnen = fp >= zp and fp <= zp + vakH
		if binnen then
			stand += 0.3 * dt
		else
			stand -= (0.16 + 0.03 * moeite) * dt
		end
		stand = math.clamp(stand, 0, 1)
		-- Tekenen (UI: 0 = boven)
		vak.Position = UDim2.new(0, 4, 1 - zp - vakH, 0)
		vak.BackgroundColor3 = binnen and Color3.fromRGB(120, 255, 120) or Color3.fromRGB(255, 200, 120)
		visIcoon.Position = UDim2.fromScale(0.5, 1 - fp)
		visIcoon.Rotation = math.sin(t * 9) * 12
		vulling.Size = UDim2.fromScale(1, stand)
		vulling.BackgroundColor3 = Color3.fromRGB(255, 90, 70):Lerp(Color3.fromRGB(120, 230, 90), stand)
		if dobber then
			zetDobber(dobberPos + Vector3.new(math.sin(t * 13) * 0.15, -0.2 + math.sin(t * 7) * 0.12, math.cos(t * 11) * 0.15))
			if math.random() < dt * 3 then
				rimpel(dobberPos, 2.5)
			end
		end
		if stand >= 1 then
			klaar = true
		elseif stand <= 0 then
			klaar = false
		end
	end
	spel.Visible = false
	blokSprong(false)
	return klaar == true
end

local function werp(tool: Tool)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local tip = tipVan(tool)
	if not root or not tip then
		return
	end
	local doel = zoekWater(root)
	if not doel then
		meld("Ga dichter bij het water staan en klik op het water!", false)
		return
	end
	staat = "werpen"
	speel("inklap", { toon = 0.9 })
	local ok, id, beet, moeite, bijPlek, aas = R.Werp:InvokeServer(doel)
	if staat ~= "werpen" then
		return
	end
	if not ok then
		staat = "klaar"
		meld(tostring(id), false)
		return
	end
	castId, castMoeite = id, moeite
	-- Dobber vliegt in een boog naar het water
	dobber = maakDobber()
	local van = tip.WorldPosition
	dobberPos = doel
	local beam = Instance.new("Beam")
	beam.Attachment0 = tip
	beam.Attachment1 = (dobber :: BasePart):FindFirstChild("Lijn") :: Attachment
	beam.Width0, beam.Width1 = 0.04, 0.04
	beam.Color = ColorSequence.new(Color3.fromRGB(240, 240, 240))
	beam.FaceCamera = true
	beam.Segments = 12
	beam.CurveSize0 = 0
	beam.CurveSize1 = -1.5
	beam.Parent = dobber
	lijn = beam
	local t0 = os.clock()
	while true do
		local s = math.min(1, (os.clock() - t0) / 0.7)
		zetDobber(van:Lerp(doel, s) + Vector3.new(0, 7 * s * (1 - s), 0))
		if s >= 1 then
			break
		end
		RunService.RenderStepped:Wait()
		if staat ~= "werpen" then
			return
		end
	end
	plons(dobber)
	rimpel(doel, 3)
	if bijPlek then
		meld(aas and "Visplek + aas: hier bijten de mooiste vissen!" or "Bij de visplek bijten meer zeldzame vissen!")
	end
	staat = "wachten"
	local mijnCast = castId
	-- Wachten op een beet. De dobber deint, soms knabbelt er een visje.
	local start = os.clock()
	local knabbel = start + beet * (0.3 + math.random() * 0.4)
	while staat == "wachten" and castId == mijnCast do
		local t = os.clock()
		local diep = 0
		if t > knabbel and t < knabbel + 0.25 then
			diep = -0.18
		elseif t > knabbel + 0.25 and knabbel < start + beet - 1 then
			knabbel = t + 0.6 + math.random() * 1.2
			rimpel(doel, 1.5)
		end
		zetDobber(doel + Vector3.new(0, 0.1 + math.sin(t * 2.5) * 0.06 + diep, 0))
		if t - start >= beet then
			break
		end
		-- Te ver weggelopen?
		local r = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not r or (Vector3.new(r.Position.X - doel.X, 0, r.Position.Z - doel.Z)).Magnitude > Uitjes.WerpAfstand + 12 then
			stop("Je lijn is te ver weg. Gooi opnieuw!", false)
			return
		end
		RunService.RenderStepped:Wait()
	end
	if staat ~= "wachten" or castId ~= mijnCast then
		return
	end
	-- Beet!
	staat = "beet"
	zetDobber(doel + Vector3.new(0, -0.45, 0))
	rimpel(doel, 4)
	plons(dobber)
	speel("melding", { toon = 1.2 })
	maakUitroep(char :: Model)
	meld("BEET! Klik snel!")
	local beetTot = os.clock() + 1.4
	while staat == "beet" and os.clock() < beetTot do
		zetDobber(doel + Vector3.new(math.sin(os.clock() * 25) * 0.1, -0.45, 0))
		RunService.RenderStepped:Wait()
	end
	if staat == "beet" and castId == mijnCast then
		stop("Te laat! De vis is weggezwommen.", false)
	end
end

local function binnenhalen(tool: Tool)
	if uitroep then
		uitroep:Destroy()
		uitroep = nil
	end
	local mijnCast = castId
	local gelukt = speelVangspel(castMoeite, tool:GetAttribute("Goud") == true)
	if castId ~= mijnCast or staat ~= "spel" then
		return
	end
	if not gelukt then
		stop("Oei, hij is losgeschoten! Probeer het nog eens.", false)
		return
	end
	staat = "binnen"
	local van = dobberPos
	local ok, res = R.Vangst:InvokeServer(mijnCast)
	opruimen()
	staat = "klaar"
	if not ok then
		meld("Hij glipte toch nog weg...", false)
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		visVliegt(res.id, van, root)
	end
	plons(root)
	local v = Uitjes.ById[res.id]
	if v and v.schat then
		speel("munten")
	elseif v and v.zeld >= 3 then
		speel("feest")
	else
		speel("kies", { toon = 1.2 })
	end
	task.delay(0.5, toonVangst, res)
end

local verbonden: { [Tool]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local tipGetoond = false
local function hengelGevonden(tool: Instance)
	if not tool:IsA("Tool") or tool.Name ~= "Hengel" or verbonden[tool] then
		return
	end
	verbonden[tool] = true
	tool.Equipped:Connect(function()
		actieveHengel = tool
		if not tipGetoond then
			tipGetoond = true
			meld("Klik op het water om je lijn uit te gooien!")
		end
	end)
	tool.Unequipped:Connect(function()
		if actieveHengel == tool then
			actieveHengel = nil
			stop()
		end
	end)
	tool.Activated:Connect(function()
		if staat == "klaar" then
			task.spawn(werp, tool)
		elseif staat == "wachten" then
			stop("Te vroeg! Wacht tot de dobber onder water gaat.", false)
		elseif staat == "beet" then
			task.spawn(binnenhalen, tool)
		end
	end)
end

local function volgRugzak()
	local bp = player:WaitForChild("Backpack")
	for _, t in bp:GetChildren() do
		hengelGevonden(t)
	end
	bp.ChildAdded:Connect(hengelGevonden)
end
player.CharacterAdded:Connect(function(char)
	stop()
	char.ChildAdded:Connect(hengelGevonden)
	task.spawn(volgRugzak)
end)
if player.Character then
	player.Character.ChildAdded:Connect(hengelGevonden)
end
task.spawn(volgRugzak)

-- Ingedrukt houden (muis, vinger, spatie, controller)
local HOUD = {
	[Enum.UserInputType.MouseButton1] = true,
	[Enum.UserInputType.Touch] = true,
}
UserInputService.InputBegan:Connect(function(input)
	if HOUD[input.UserInputType] or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonR2 or input.KeyCode == Enum.KeyCode.ButtonA then
		ingedrukt = true
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if HOUD[input.UserInputType] or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonR2 or input.KeyCode == Enum.KeyCode.ButtonA then
		ingedrukt = false
	end
end)

-- Info van de server --------------------------------------------------------------------
R:WaitForChild("Info").OnClientEvent:Connect(function(nieuw)
	if nieuw.verkocht then
		speel("munten")
		speel("kopen")
		return
	end
	for k, v in nieuw do
		data[k] = v
	end
	verversPaneel()
	if boek.Visible then
		vulBoek()
	end
end)

-- Gouden sterren --------------------------------------------------------------------------
local sterMap = Instance.new("Folder")
sterMap.Name = "Sterren"
sterMap.Parent = workspace

type Ster = { i: number, j: number, n: number, pos: Vector3, waarde: number, delen: { { part: BasePart, rel: CFrame } }, bezig: boolean, zichtbaar: boolean }
local sterren: { Ster } = {}
local dalKlaar: { [string]: boolean } = {}

local function maakSter(i: number, j: number, n: number, info): Ster
	local delen = {}
	local function deel(size: Vector3, rel: CFrame, vorm: Enum.PartType?)
		local p = Instance.new("Part")
		p.Name = "Ster"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(255, 205, 40)
		p.Size = size
		if vorm then
			p.Shape = vorm
		end
		p.Parent = sterMap
		table.insert(delen, { part = p, rel = rel })
		return p
	end
	local kern = deel(Vector3.new(1.1, 1.1, 1.1), CFrame.new(), Enum.PartType.Ball)
	for a = 0, 4 do
		local h = a / 5 * math.pi * 2
		deel(Vector3.new(0.55, 1.2, 0.35), CFrame.Angles(0, 0, h) * CFrame.new(0, 0.85, 0))
	end
	local licht = Instance.new("PointLight")
	licht.Color = Color3.fromRGB(255, 210, 80)
	licht.Range = 10
	licht.Brightness = 1.5
	licht.Parent = kern
	return { i = i, j = j, n = n, pos = info.pos, waarde = info.waarde, delen = delen, bezig = false, zichtbaar = true }
end

local function zetZichtbaar(s: Ster, aan: boolean)
	if s.zichtbaar == aan then
		return
	end
	s.zichtbaar = aan
	for _, d in s.delen do
		d.part.Transparency = aan and 0 or 1
		local l = d.part:FindFirstChildOfClass("PointLight")
		if l then
			l.Enabled = aan
		end
	end
end

local function gepakt(s: Ster): boolean
	local t = data.sterren[s.i .. "," .. s.j .. "," .. s.n]
	return t ~= nil and workspace:GetServerTimeNow() - t < Uitjes.SterWacht
end

local function sterrenVoorDal(i: number, j: number)
	local k = i .. "," .. j
	if dalKlaar[k] then
		return
	end
	dalKlaar[k] = true
	for n, info in Uitjes.Sterren(i, j) do
		table.insert(sterren, maakSter(i, j, n, info))
	end
end

local function sterPakken(s: Ster)
	s.bezig = true
	zetZichtbaar(s, false)
	local ok, waarde, gevonden, totaal, bonus = R.Ster:InvokeServer(s.i, s.j, s.n)
	s.bezig = false
	if not ok then
		return
	end
	speel("munten", { toon = 1.2 })
	-- glinster-wolkje
	for a = 1, 6 do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(0.4, 0.4, 0.4)
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(255, 220, 80)
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CFrame = CFrame.new(s.pos)
		p.Parent = sterMap
		local h = a / 6 * math.pi * 2
		TweenService:Create(p, TweenInfo.new(0.6), { CFrame = CFrame.new(s.pos + Vector3.new(math.cos(h) * 3, 2, math.sin(h) * 3)), Transparency = 1 }):Play()
		Debris:AddItem(p, 0.7)
	end
	if bonus > 0 then
		speel("feest")
		meld("ALLE " .. totaal .. " sterren gevonden! +" .. waarde .. " en een bonus van +" .. bonus .. " munten!")
	else
		meld("Gouden ster! +" .. waarde .. " munten  (" .. gevonden .. "/" .. totaal .. " in dit dal)")
	end
end

-- Elke frame: sterren draaien en oppakken, en kijken in welk dal je bent
local laatsteDal = ""
RunService.Heartbeat:Connect(function()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local pos = root.Position
	if pos.Y > 200 then
		return -- binnen in een gebouw
	end
	local i, j = Uitjes.DalVan(pos)
	local k = i .. "," .. j
	if k ~= laatsteDal then
		laatsteDal = k
		huidigDal = { i, j }
		sterrenVoorDal(i, j)
		verversPaneel()
	end
	local t = os.clock()
	for _, s in sterren do
		local afstand = (s.pos - pos).Magnitude
		if afstand < 260 then
			local zien = not gepakt(s) and not s.bezig
			zetZichtbaar(s, zien)
			if zien then
				local basis = CFrame.new(s.pos + Vector3.new(0, math.sin(t * 2 + s.n) * 0.3, 0)) * CFrame.Angles(0, t * 1.6 + s.n, 0)
				for _, d in s.delen do
					d.part.CFrame = basis * d.rel
				end
				if afstand < 3.6 then
					task.spawn(sterPakken, s)
				end
			end
		elseif s.zichtbaar then
			zetZichtbaar(s, false)
		end
	end
end)

-- Elke 5 seconden het paneel verversen (sterren komen na 10 minuten terug)
task.spawn(function()
	while true do
		task.wait(5)
		verversPaneel()
	end
end)

-- Ziplijn -----------------------------------------------------------------------------------
local opZiplijn = false

local function rit(start: BasePart)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local a, b = start:GetAttribute("KabelA"), start:GetAttribute("KabelB")
	if opZiplijn or not root or not hum or hum.Sit or typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then
		return
	end
	opZiplijn = true
	local richting = (b - a).Unit
	local plat = Vector3.new(richting.X, 0, richting.Z).Unit
	-- Katrol op de kabel
	local katrol = Instance.new("Part")
	katrol.Name = "Katrol"
	katrol.Anchored = true
	katrol.CanCollide = false
	katrol.CanQuery = false
	katrol.Size = Vector3.new(0.6, 0.8, 0.6)
	katrol.Color = Color3.fromRGB(230, 70, 60)
	katrol.Parent = lijnMap
	local stang = Instance.new("Part")
	stang.Name = "Handvat"
	stang.Anchored = true
	stang.CanCollide = false
	stang.CanQuery = false
	stang.Size = Vector3.new(2, 0.2, 0.2)
	stang.Color = Color3.fromRGB(255, 217, 15)
	stang.Parent = lijnMap
	local touw = Instance.new("Part")
	touw.Anchored = true
	touw.CanCollide = false
	touw.CanQuery = false
	touw.Size = Vector3.new(0.1, 1.1, 0.1)
	touw.Color = Color3.fromRGB(60, 60, 60)
	touw.Parent = lijnMap
	root.Anchored = true
	speel("inklap", { toon = 0.7 })
	pcall(function()
		hum:ChangeState(Enum.HumanoidStateType.Freefall)
	end)
	local lengte = (b - a).Magnitude
	local afgelegd, snelheid = 0, 6
	local zoef = Instance.new("Sound")
	zoef.SoundId = "rbxasset://sounds/action_falling.mp3"
	zoef.Looped = true
	zoef.Volume = 0.25
	pcall(function()
		zoef.SoundGroup = Geluid.Groep()
	end)
	zoef.Parent = root
	zoef:Play()
	while afgelegd < lengte do
		local dt = RunService.Heartbeat:Wait()
		if not root.Parent or hum.Health <= 0 then
			break
		end
		snelheid = math.min(46, snelheid + 16 * dt)
		afgelegd = math.min(lengte, afgelegd + snelheid * dt)
		local p = a + richting * afgelegd
		local kcf = CFrame.lookAt(p, p + plat)
		katrol.CFrame = kcf
		touw.CFrame = kcf * CFrame.new(0, -0.9, 0)
		stang.CFrame = kcf * CFrame.new(0, -1.45, 0)
		root.CFrame = kcf * CFrame.new(0, -2.6, 0)
		zoef.PlaybackSpeed = 0.8 + snelheid / 60
	end
	zoef:Destroy()
	katrol:Destroy()
	stang:Destroy()
	touw:Destroy()
	root.Anchored = false
	if root.Parent and hum.Health > 0 then
		root.AssemblyLinearVelocity = plat * 22 + Vector3.new(0, 10, 0)
		speel("boing")
		meld("Wiiiieeee! PLONS!")
		task.delay(0.9, plons, root)
	end
	task.wait(1)
	opZiplijn = false
end

local function zipKnop(start: Instance)
	if not start:IsA("BasePart") or start:FindFirstChild("ZipKnop") then
		return
	end
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "ZipKnop"
	pp.ActionText = "Ziplijn!"
	pp.ObjectText = "Spring erop"
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 8
	pp.RequiresLineOfSight = false
	pp.Parent = start
	pp.Triggered:Connect(function()
		task.spawn(rit, start)
	end)
end
for _, s in CollectionService:GetTagged("ZipStart") do
	zipKnop(s)
end
CollectionService:GetInstanceAddedSignal("ZipStart"):Connect(zipKnop)

verversPaneel()
]==])

put("LocalScript", "Binnen", SPS, [==[
-- Binnen (client): deuren die opengaan en naar binnen lopen in huizen, winkels en andere gebouwen.
--
-- Loop je naar een voordeur, dan zwaait die open. Loop je erdoor (of druk je op E), dan bouwt
-- jouw computer het interieur (zie Shared.Interieur) hoog in de lucht en zet je daar neer.
-- Door de deur met het daglicht loop je weer naar buiten. Binnen kun je zitten, tv kijken,
-- winkelen, darten, piano spelen en meer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Uitjes = require(Shared:WaitForChild("Uitjes"))
local Interieur = require(Shared:WaitForChild("Interieur"))
local Geluid = require(Shared:WaitForChild("Geluid"))
local R = ReplicatedStorage:WaitForChild("PretRemotes")

local player = Players.LocalPlayer
local INK = Color3.fromRGB(40, 40, 90)
local GEEL = Color3.fromRGB(255, 217, 15)
local WIT = Color3.new(1, 1, 1)
local HOOGTE = 400 -- hier in de lucht staan de kamers
local OPEN_HOEK = math.rad(100)

local function speel(naam: string, opties: any?)
	pcall(Geluid.Speel, naam, opties)
end

-- UI ------------------------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "BinnenUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local zwart = Instance.new("Frame")
zwart.Size = UDim2.fromScale(1, 1)
zwart.BackgroundColor3 = Color3.new(0, 0, 0)
zwart.BackgroundTransparency = 1
zwart.ZIndex = 50
zwart.Parent = gui

local function vervaag(naar: number, tijd: number?)
	local t = TweenService:Create(zwart, TweenInfo.new(tijd or 0.25), { BackgroundTransparency = naar })
	t:Play()
	t.Completed:Wait()
end

local function hoek(g: GuiObject, r: number)
	Instance.new("UICorner", g).CornerRadius = UDim.new(0, r)
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = INK
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = g
end

local function tekst(parent: Instance, t: string, size: number, kleur: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.Text = t
	l.TextSize = size
	l.TextColor3 = kleur or INK
	l.TextWrapped = true
	l.Parent = parent
	return l
end

-- Tekstballon onderin beeld (wat er gebeurt als je iets doet)
local ballon = Instance.new("Frame")
ballon.AnchorPoint = Vector2.new(0.5, 1)
ballon.Position = UDim2.new(0.5, 0, 1, -40)
ballon.Size = UDim2.fromOffset(520, 64)
ballon.BackgroundColor3 = WIT
ballon.Visible = false
ballon.Parent = gui
hoek(ballon, 18)
local ballonTekst = tekst(ballon, "", 20)
ballonTekst.Size = UDim2.new(1, -24, 1, -8)
ballonTekst.Position = UDim2.fromOffset(12, 4)
local ballonToken = 0
local function zeg(t: string, goed: boolean?)
	ballonToken += 1
	local mijn = ballonToken
	ballonTekst.Text = t
	ballonTekst.TextColor3 = goed == false and Color3.fromRGB(200, 50, 50) or INK
	ballon.Visible = true
	ballon.Size = UDim2.fromOffset(440, 56)
	TweenService:Create(ballon, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(520, 64) }):Play()
	task.delay(3.5, function()
		if mijn == ballonToken then
			ballon.Visible = false
		end
	end)
end

-- Winkelvenster
local winkel = Instance.new("Frame")
winkel.AnchorPoint = Vector2.new(0.5, 0.5)
winkel.Position = UDim2.fromScale(0.5, 0.45)
winkel.Size = UDim2.fromOffset(460, 360)
winkel.BackgroundColor3 = GEEL
winkel.Visible = false
winkel.Parent = gui
hoek(winkel, 16)
local winkelTitel = tekst(winkel, "Winkel", 26)
winkelTitel.Size = UDim2.new(1, -130, 0, 40)
winkelTitel.Position = UDim2.fromOffset(16, 8)
winkelTitel.TextXAlignment = Enum.TextXAlignment.Left
local winkelSluit = Instance.new("TextButton")
winkelSluit.Text = "Sluiten"
winkelSluit.Font = Enum.Font.FredokaOne
winkelSluit.TextSize = 16
winkelSluit.TextColor3 = WIT
winkelSluit.BackgroundColor3 = Color3.fromRGB(220, 70, 60)
winkelSluit.Size = UDim2.fromOffset(96, 34)
winkelSluit.AnchorPoint = Vector2.new(1, 0)
winkelSluit.Position = UDim2.new(1, -12, 0, 10)
winkelSluit.Parent = winkel
hoek(winkelSluit, 10)
local winkelLijst = Instance.new("ScrollingFrame")
winkelLijst.BackgroundTransparency = 1
winkelLijst.BorderSizePixel = 0
winkelLijst.Size = UDim2.new(1, -24, 1, -64)
winkelLijst.Position = UDim2.fromOffset(12, 54)
winkelLijst.AutomaticCanvasSize = Enum.AutomaticSize.Y
winkelLijst.CanvasSize = UDim2.new()
winkelLijst.ScrollBarThickness = 8
winkelLijst.Parent = winkel
local winkelLayout = Instance.new("UIListLayout")
winkelLayout.Padding = UDim.new(0, 8)
winkelLayout.SortOrder = Enum.SortOrder.LayoutOrder
winkelLayout.Parent = winkelLijst
winkelSluit.Activated:Connect(function()
	winkel.Visible = false
end)

local function openWinkel(naam: string, items: { string })
	winkelTitel.Text = naam
	for _, c in winkelLijst:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	for n, id in items do
		local item = Uitjes.Items[id]
		if item then
			local rij = Instance.new("Frame")
			rij.LayoutOrder = n
			rij.Size = UDim2.new(1, -12, 0, 62)
			rij.BackgroundColor3 = WIT
			rij.Parent = winkelLijst
			Instance.new("UICorner", rij).CornerRadius = UDim.new(0, 10)
			local naamL = tekst(rij, item.naam, 19)
			naamL.Size = UDim2.new(1, -140, 0, 26)
			naamL.Position = UDim2.fromOffset(12, 4)
			naamL.TextXAlignment = Enum.TextXAlignment.Left
			local uitleg = tekst(rij, item.tekst, 14, Color3.fromRGB(90, 90, 120))
			uitleg.Size = UDim2.new(1, -140, 0, 28)
			uitleg.Position = UDim2.fromOffset(12, 30)
			uitleg.TextXAlignment = Enum.TextXAlignment.Left
			local koop = Instance.new("TextButton")
			koop.Text = "Koop  " .. item.prijs
			koop.Font = Enum.Font.FredokaOne
			koop.TextSize = 17
			koop.TextColor3 = WIT
			koop.BackgroundColor3 = Color3.fromRGB(60, 170, 80)
			koop.Size = UDim2.fromOffset(112, 42)
			koop.AnchorPoint = Vector2.new(1, 0.5)
			koop.Position = UDim2.new(1, -10, 0.5, 0)
			koop.Parent = rij
			hoek(koop, 10)
			koop.Activated:Connect(function()
				local ok, bericht = R.Koop:InvokeServer(id)
				if ok then
					speel("kopen")
				else
					speel("fout")
				end
				zeg(bericht or "", ok)
			end)
		end
	end
	winkel.Visible = true
end

-- Deuren ------------------------------------------------------------------------------------
type Deur = {
	part: BasePart,
	model: Instance,
	orig: CFrame,
	size: Vector3,
	poort: boolean,
	extra: { { part: BasePart, rel: CFrame, transp: number } },
	hoek: number,
	doel: number,
	opening: BasePart?,
	index: number,
}
local deuren: { [BasePart]: Deur } = {}
local binnen = nil -- de kamer waar je nu in bent
local bezig = false

local function gebouwVan(part: Instance): Instance?
	local m = part.Parent
	if m and m:GetAttribute("BuildingId") then
		return m
	end
	return nil
end

local function zetDeur(d: Deur)
	local cf
	if d.poort then
		-- garagedeur rolt omhoog
		local f = d.hoek / OPEN_HOEK
		cf = d.orig * CFrame.new(0, d.size.Y * 0.45 * f, 0)
		d.part.Size = Vector3.new(d.size.X, math.max(0.2, d.size.Y * (1 - 0.9 * f)), d.size.Z)
		d.part.CFrame = cf
		for _, e in d.extra do
			e.part.LocalTransparencyModifier = f
		end
		return
	end
	-- draaien rond het scharnier aan de linkerkant (naar buiten)
	cf = d.orig * CFrame.new(-d.size.X / 2, 0, 0) * CFrame.Angles(0, d.hoek, 0) * CFrame.new(d.size.X / 2, 0, 0)
	d.part.CFrame = cf
	for _, e in d.extra do
		e.part.CFrame = cf * e.rel
	end
end

local naarBinnen: (Deur) -> ()

local function nieuweDeur(part: Instance)
	if not part:IsA("BasePart") or (part.Name ~= "Deur" and part.Name ~= "Poort") or deuren[part] then
		return
	end
	local model = gebouwVan(part)
	if not model then
		return
	end
	local id = model:GetAttribute("BuildingId")
	local def = Config.ById[id]
	if not def or def.isRoad or def.cat == Config.CatPower then
		return
	end
	-- Poorten alleen als het gebouw geen gewone deur heeft
	if part.Name == "Poort" and model:FindFirstChild("Deur") then
		return
	end
	local d: Deur = {
		part = part,
		model = model,
		orig = part.CFrame,
		size = part.Size,
		poort = part.Name == "Poort",
		extra = {},
		hoek = 0,
		doel = 0,
		opening = nil,
		index = 0,
	}
	-- welke deur van het gebouw is dit? (voor rijtjeshuizen met meerdere deuren)
	local n = 0
	for _, c in model:GetChildren() do
		if c.Name == part.Name and c:IsA("BasePart") then
			n += 1
			if c == part then
				d.index = n
			end
		end
	end
	-- klink, deurstijl of poortlijnen bewegen mee
	for _, c in model:GetChildren() do
		if c:IsA("BasePart") and (c.Name == "Klink" or c.Name == "Deurstijl" or c.Name == "Lijn") then
			local rel = part.CFrame:PointToObjectSpace(c.Position)
			if math.abs(rel.X) <= part.Size.X / 2 + 0.2 and math.abs(rel.Y) <= part.Size.Y / 2 + 0.2 and math.abs(rel.Z) < 0.6 then
				table.insert(d.extra, { part = c, rel = part.CFrame:ToObjectSpace(c.CFrame), transp = c.Transparency })
			end
		end
	end
	-- warm licht achter de deur, alleen te zien als hij open is
	local op = Instance.new("Part")
	op.Name = "Deuropening"
	op.Anchored = true
	op.CanCollide = false
	op.CanQuery = false
	op.CanTouch = false
	op.CastShadow = false
	op.Material = Enum.Material.Neon
	op.Color = Color3.fromRGB(255, 205, 140)
	op.Size = Vector3.new(part.Size.X - 0.05, part.Size.Y - 0.05, 0.05)
	op.CFrame = part.CFrame * CFrame.new(0, 0, 0.16)
	op.Transparency = 1
	op.Parent = model
	d.opening = op
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "NaarBinnen"
	pp.ActionText = "Naar binnen"
	pp.ObjectText = def.name
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 6
	pp.RequiresLineOfSight = false
	pp.KeyboardKeyCode = Enum.KeyCode.F
	pp.GamepadKeyCode = Enum.KeyCode.ButtonY
	pp.Parent = part
	pp.Triggered:Connect(function()
		naarBinnen(d)
	end)
	deuren[part] = d
	part.AncestryChanged:Connect(function()
		if not part:IsDescendantOf(workspace) then
			deuren[part] = nil
			if op.Parent then
				op:Destroy()
			end
		end
	end)
end

for _, p in workspace:GetDescendants() do
	nieuweDeur(p)
end
workspace.DescendantAdded:Connect(function(p)
	if p.Name == "Deur" or p.Name == "Poort" then
		task.defer(nieuweDeur, p)
	end
end)

-- Acties in de kamer --------------------------------------------------------------------------
local zitten: { root: BasePart, hum: Humanoid }? = nil
local schermen: { { part: BasePart, soort: string, label: TextLabel, beeld: Frame, aan: boolean } } = {}

local function opstaan()
	local z = zitten
	if not z then
		return
	end
	zitten = nil
	z.root.Anchored = false
	z.hum.Sit = false
	z.root.CFrame = z.root.CFrame * CFrame.new(0, 0.6, -1.4)
end

local function ga(cf: CFrame, tekstje: string?)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then
		return
	end
	opstaan()
	local zitY = hum.HipHeight * 0.45 + root.Size.Y / 2
	root.Anchored = true
	root.CFrame = cf * CFrame.new(0, zitY, 0)
	hum.Sit = true
	zitten = { root = root, hum = hum }
	zeg(tekstje == "Ga liggen" and "Zzzz... Lekker! (spring om op te staan)" or "Lekker zitten! (spring om op te staan)")
end
UserInputService.JumpRequest:Connect(function()
	if zitten then
		opstaan()
	end
end)

local KANALEN = {
	{ "LOADEN TV", "Het beste van de stad!", Color3.fromRGB(60, 130, 230) },
	{ "VISSEN-JOURNAAL", "De Koning Snoeshaan is gezien in het meer!", Color3.fromRGB(40, 150, 120) },
	{ "STERRENJACHT", "Zoek de gouden sterren op de heuvels!", Color3.fromRGB(230, 160, 30) },
	{ "WEERBERICHT", "Zon! Perfect ziplijn-weer.", Color3.fromRGB(80, 170, 240) },
	{ "RECLAME", "IJsje = sneller lopen! Nu bij de kiosk.", Color3.fromRGB(230, 90, 150) },
	{ "AUTORACES", "Vroem vroem! Wie wint er vandaag?", Color3.fromRGB(210, 60, 60) },
}

local function maakScherm(part: BasePart, soort: string)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 60
	sg.LightInfluence = 0
	local beeld = Instance.new("Frame")
	beeld.Size = UDim2.fromScale(1, 1)
	beeld.BackgroundColor3 = Color3.fromRGB(10, 10, 20)
	beeld.Parent = sg
	local l = tekst(beeld, soort == "tv" and "" or "DE GROTE VISSENFILM", 30, WIT)
	l.Size = UDim2.fromScale(1, 1)
	l.TextScaled = true
	l.TextStrokeTransparency = 0.3
	sg.Parent = part
	local s = { part = part, soort = soort, label = l, beeld = beeld, aan = soort == "film" }
	table.insert(schermen, s)
	return s
end

local DART = { 20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5 }
local VADER_JACOB = { 1, 9 / 8, 5 / 4, 1, 1, 9 / 8, 5 / 4, 1, 5 / 4, 4 / 3, 3 / 2, 5 / 4, 4 / 3, 3 / 2 }

local function knopVoor(a, k)
	local part = a.part :: BasePart
	local pp = Instance.new("ProximityPrompt")
	pp.HoldDuration = 0
	pp.RequiresLineOfSight = false
	pp.MaxActivationDistance = 6
	pp.ObjectText = ""
	pp.Exclusivity = Enum.ProximityPromptExclusivity.OneGlobally -- alleen de dichtstbijzijnde knop
	local soort = a.soort
	if soort == "zit" then
		pp.ActionText = a.tekst or "Ga zitten"
		pp.MaxActivationDistance = 3.5
	elseif soort == "winkel" then
		pp.ActionText = "Winkelen"
		pp.ObjectText = a.naam
		pp.MaxActivationDistance = 8
	elseif soort == "koelkast" then
		pp.ActionText = "Pak een snack"
		pp.ObjectText = "Koelkast"
	elseif soort == "tv" then
		pp.ActionText = "Tv aan"
		pp.ObjectText = "Televisie"
		pp.MaxActivationDistance = 10
		a.scherm = maakScherm(part, "tv")
	elseif soort == "film" then
		a.scherm = maakScherm(part, "film")
		pp:Destroy()
		return
	elseif soort == "tekst" then
		pp.ActionText = a.knop or "Bekijk"
	elseif soort == "dart" then
		pp.ActionText = "Gooi een pijltje"
		pp.ObjectText = "Dartbord"
		pp.MaxActivationDistance = 12
	elseif soort == "piano" then
		pp.ActionText = "Speel een liedje"
	elseif soort == "rennen" then
		pp.ActionText = "Rennen!"
		pp.ObjectText = "Loopband"
	elseif soort == "bel" then
		pp.ActionText = "Druk op de bel"
		pp.ObjectText = "Receptie"
	end
	pp.Parent = part
	pp.Triggered:Connect(function()
		if soort == "zit" then
			ga(a.cf, a.tekst)
		elseif soort == "winkel" then
			openWinkel(a.naam, a.items)
		elseif soort == "koelkast" then
			local ok, bericht = R.Snack:InvokeServer()
			speel(ok and "kies" or "fout")
			zeg(bericht, ok)
		elseif soort == "tv" then
			local s = a.scherm
			s.aan = not s.aan
			pp.ActionText = s.aan and "Tv uit" or "Tv aan"
			speel("klik")
			if not s.aan then
				s.label.Text = ""
				s.beeld.BackgroundColor3 = Color3.fromRGB(10, 10, 20)
			end
		elseif soort == "tekst" then
			local lijst = a.teksten or { "..." }
			zeg(lijst[math.random(1, #lijst)])
			speel("kies")
		elseif soort == "dart" then
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				local pijl = Instance.new("Part")
				pijl.Size = Vector3.new(0.1, 0.1, 0.6)
				pijl.Color = Color3.fromRGB(220, 40, 40)
				pijl.Anchored = true
				pijl.CanCollide = false
				pijl.CanQuery = false
				local doel = part.Position + Vector3.new(0, (math.random() - 0.5) * 1.2, (math.random() - 0.5) * 1.2)
				pijl.CFrame = CFrame.lookAt(root.Position, doel)
				pijl.Parent = binnen and binnen.map or workspace
				TweenService:Create(pijl, TweenInfo.new(0.35), { CFrame = CFrame.lookAt(doel, doel + (doel - root.Position).Unit) }):Play()
				task.delay(3, function()
					pijl:Destroy()
				end)
			end
			task.wait(0.35)
			local r = math.random()
			local punten, uitleg
			if r < 0.06 then
				punten, uitleg = 50, "ROOS! 50 punten!"
			elseif r < 0.15 then
				punten = DART[math.random(1, 20)] * 3
				uitleg = "Triple! " .. punten .. " punten!"
			elseif r < 0.25 then
				punten, uitleg = 0, "Mis! Het pijltje ligt op de grond."
			else
				punten = DART[math.random(1, 20)]
				uitleg = punten .. " punten."
			end
			speel(punten >= 50 and "feest" or "kies", { toon = 0.9 + math.random() * 0.2 })
			zeg(uitleg, punten > 0)
		elseif soort == "piano" then
			zeg("Tingeling... je speelt 'Vader Jacob'!")
			for _, toon in VADER_JACOB do
				speel("kies", { toon = toon * 0.9 })
				task.wait(0.28)
			end
		elseif soort == "rennen" then
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not root or not hum then
				return
			end
			opstaan()
			zeg("Rennen, rennen, rennen!")
			local plek = a.cf * CFrame.new(0, hum.HipHeight + root.Size.Y / 2, 0)
			local tot = os.clock() + 5
			while os.clock() < tot and root.Parent and binnen do
				hum:Move(plek.LookVector)
				root.CFrame = plek
				root.AssemblyLinearVelocity = plek.LookVector * 12
				RunService.Heartbeat:Wait()
			end
			hum:Move(Vector3.zero)
			zeg("Pfoe! Je rende " .. math.random(300, 900) .. " meter. Sportief!")
		elseif soort == "bel" then
			speel("klik", { toon = 1.6 })
			zeg("Ping! 'Welkom in Hotel Loaden! Alle kamers zijn helaas vol.'")
		end
	end)
end

-- Schermen laten bewegen (tv's en de bioscoopfilm)
local filmVis: TextLabel? = nil
task.spawn(function()
	local kanaal = 1
	while true do
		task.wait(2.5)
		kanaal = kanaal % #KANALEN + 1
		for _, s in schermen do
			if s.part.Parent and s.aan and s.soort == "tv" then
				local k = KANALEN[(kanaal + math.floor(s.part.Position.X)) % #KANALEN + 1]
				s.beeld.BackgroundColor3 = k[3]
				s.label.Text = k[1] .. "\n" .. k[2]
			end
		end
	end
end)
RunService.RenderStepped:Connect(function()
	if not binnen then
		return
	end
	local t = os.clock()
	for _, s in schermen do
		if s.soort == "film" and s.part.Parent then
			-- een zee met een vis die heen en weer zwemt, en af en toe een titel
			local fase = math.floor(t / 6) % 3
			s.beeld.BackgroundColor3 = Color3.fromRGB(40, 120, 200):Lerp(Color3.fromRGB(20, 50, 120), (math.sin(t) + 1) / 4)
			if not filmVis or filmVis.Parent ~= s.beeld then
				filmVis = tekst(s.beeld, "🐟", 80, WIT)
				local fv = filmVis :: TextLabel
				fv.Size = UDim2.fromScale(0.25, 0.4)
				fv.TextScaled = true
				fv.AnchorPoint = Vector2.new(0.5, 0.5)
			end
			local fv = filmVis :: TextLabel
			fv.Position = UDim2.fromScale(0.5 + math.sin(t * 0.7) * 0.38, 0.6 + math.sin(t * 2.3) * 0.08)
			fv.Rotation = math.cos(t * 0.7) > 0 and 0 or 180
			s.label.Text = fase == 0 and "DE GROTE VISSENFILM" or (fase == 1 and "Deel 2: De Koning keert terug" or "")
			s.label.Size = UDim2.fromScale(1, 0.3)
		end
	end
end)

-- Naar binnen en naar buiten -------------------------------------------------------------------
local oudeZoom = 0
local oudeUI: { ScreenGui } = {}

local function naarBuiten()
	local b = binnen
	if not b or bezig then
		return
	end
	bezig = true
	opstaan()
	winkel.Visible = false
	vervaag(0, 0.2)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = false
		local kijk = b.kijk
		local p = b.deurPos + kijk * 2.4
		char:PivotTo(CFrame.lookAt(p, p + kijk))
		root.AssemblyLinearVelocity = Vector3.zero
	end
	b.map:Destroy()
	table.clear(schermen)
	filmVis = nil
	binnen = nil
	player.CameraMaxZoomDistance = oudeZoom
	for _, g in oudeUI do
		g.Enabled = true
	end
	oudeUI = {}
	vervaag(1, 0.3)
	-- de deur gaat vanzelf weer dicht als je wegloopt
	bezig = false
end

naarBinnen = function(d: Deur)
	if binnen or bezig then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 or hum.Sit then
		return
	end
	bezig = true
	d.doel = OPEN_HOEK
	speel("deur", { toon = 1.15 })
	vervaag(0, 0.25)
	local model = d.model
	local def = Config.ById[model:GetAttribute("BuildingId")]
	local gx = model:GetAttribute("GX") or 0
	local gz = model:GetAttribute("GZ") or 0
	local kijk = d.orig.LookVector
	kijk = Vector3.new(kijk.X, 0, kijk.Z).Unit
	local deurPos = d.orig.Position - Vector3.new(0, d.size.Y / 2, 0)
	local arch = def and def.arch or "Standaard"
	local maat = Interieur.Maat[arch] or { 28, 22, 8 }
	local midden = Vector3.new(deurPos.X, HOOGTE, deurPos.Z) - kijk * (maat[2] / 2)
	local origin = CFrame.lookAt(midden, midden + kijk)
	local map = Instance.new("Model")
	map.Name = "Binnen"
	map.Parent = workspace
	local seed = (gx * 7919 + gz * 104729 + d.index * 31) % 2147483 + (def and def.variant or 0)
	local ok, info = pcall(Interieur.Bouw, {
		arch = arch,
		naam = def and def.name or "Gebouw",
		kleur = def and def.color or Color3.fromRGB(240, 230, 210),
		seed = seed,
	}, origin, map)
	if not ok then
		warn("Interieur bouwen mislukt:", info)
		map:Destroy()
		vervaag(1)
		bezig = false
		return
	end
	binnen = { map = map, info = info, deur = d, kijk = kijk, deurPos = deurPos }
	for _, a in info.acties do
		knopVoor(a, binnen)
	end
	-- uitgang: knop op het daglicht in de deur
	if info.uitgangPart then
		local pp = Instance.new("ProximityPrompt")
		pp.ActionText = "Naar buiten"
		pp.ObjectText = ""
		pp.HoldDuration = 0
		pp.MaxActivationDistance = 6
		pp.RequiresLineOfSight = false
		pp.KeyboardKeyCode = Enum.KeyCode.F
		pp.Parent = info.uitgangPart
		pp.Triggered:Connect(naarBuiten)
	end
	-- naar binnen zetten, met je gezicht de kamer in
	local p = info.binnen.Position + Vector3.new(0, hum.HipHeight + root.Size.Y / 2 + 0.3, 0)
	char:PivotTo(CFrame.lookAt(p, p - kijk))
	root.AssemblyLinearVelocity = Vector3.zero
	oudeZoom = player.CameraMaxZoomDistance
	player.CameraMaxZoomDistance = math.min(oudeZoom, 16)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if pg then
		for _, naam in { "StadUI" } do
			local g = pg:FindFirstChild(naam)
			if g and g:IsA("ScreenGui") and g.Enabled then
				g.Enabled = false
				table.insert(oudeUI, g)
			end
		end
	end
	task.wait(0.1)
	vervaag(1, 0.35)
	bezig = false
	zeg("Welkom in " .. (def and def.name or "dit gebouw") .. "!")
end

player.CharacterAdded:Connect(function()
	if binnen then
		binnen.map:Destroy()
		table.clear(schermen)
		binnen = nil
		player.CameraMaxZoomDistance = oudeZoom
		for _, g in oudeUI do
			g.Enabled = true
		end
		oudeUI = {}
	end
	zitten = nil
	winkel.Visible = false
	zwart.BackgroundTransparency = 1
	bezig = false
end)

-- Elke frame: deuren open/dicht en kijken of je naar binnen of buiten loopt ---------------------
RunService.Heartbeat:Connect(function(dt)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then
		return
	end
	local pos = root.Position
	local beweeg = hum.MoveDirection
	for _, d in deuren do
		local afstand = (d.orig.Position - pos).Magnitude
		if not binnen then
			if afstand < 7 and d.doel == 0 then
				d.doel = OPEN_HOEK
				speel("deur", { toon = 1.2, vol = 0.5 })
			elseif afstand > 9.5 then
				d.doel = 0
			end
		end
		if d.hoek ~= d.doel then
			local stap = dt * 4.5
			if d.hoek < d.doel then
				d.hoek = math.min(d.doel, d.hoek + stap)
			else
				d.hoek = math.max(d.doel, d.hoek - stap)
			end
			zetDeur(d)
			if d.opening then
				d.opening.Transparency = d.hoek > 0.2 and 0.15 or 1
			end
		end
		-- door de open deur lopen = naar binnen
		if not binnen and not bezig and afstand < 4 and d.hoek > 1.0 then
			local rel = d.orig:PointToObjectSpace(pos)
			local naarDeur = beweeg:Dot(-d.orig.LookVector)
			if math.abs(rel.X) < d.size.X / 2 + 0.5 and rel.Z > -1.6 and rel.Z < 1.5 and naarDeur > 0.4 then
				task.spawn(naarBinnen, d)
			end
		end
	end
	if binnen and not bezig then
		local u = binnen.info.uitgang
		local rel = u:PointToObjectSpace(pos)
		local naarBuitenToe = beweeg:Dot(u.LookVector)
		if (math.abs(rel.X) < 1.4 and rel.Z > -1.8 and rel.Z < 1.0 and naarBuitenToe > 0.3) or pos.Y < HOOGTE - 25 then
			task.spawn(naarBuiten)
		end
	end
end)
]==])

local base = workspace:FindFirstChild("Baseplate")
if base then base:Destroy() end
-- Het grijze startblok weg (het spel maakt zelf een onzichtbare startplek)
for _, d in workspace:GetDescendants() do
	if d:IsA("SpawnLocation") then d:Destroy() end
end

print("Loaden City Tycoon geinstalleerd! Druk op Play.")
