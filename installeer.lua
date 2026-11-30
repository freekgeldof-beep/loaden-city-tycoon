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
				return matches(rule.van, o.def)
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
							return matches(rule.van, o.def)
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
			if s == "heuvel" then
				return false, "Te steil, hier liggen heuvels"
			elseif s == "water" and not def.isRoad then
				return false, "Hier is water. Een weg kan er wel overheen!"
			end
		end
	end
	return true
end

-- Wat kost dit gebouw op deze plek? Een weg over water is een brug en kost meer.
function Landschap.Kosten(def, gx: number, gz: number): number
	if def.isRoad and Landschap.Soort(gx, gz) == "water" then
		return Landschap.BrugKosten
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
	local mu = i * DAL + MIDDEN - 20 + 5 * math.noise(i + 0.2, j + 0.7, 1.1)
	local mv = j * DAL + MIDDEN - 18 + 5 * math.noise(i + 0.6, j + 0.1, 2.2)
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
	hatchback = { naam = "Hatchback", L = 4.8, W = 2.6, vrij = 0.55, romp = 1.1, wiel = 1.35, as = 0.95, cabH = 1.6, cabL = 2.1, cabZ = 0.75, ruitV = 0.9, ruitA = 0.35, deuren = 2 },
	sedan = { naam = "Sedan", L = 5.6, W = 2.7, vrij = 0.5, romp = 1.0, wiel = 1.35, as = 1.1, cabH = 1.75, cabL = 2.0, cabZ = 0.3, ruitV = 1.0, ruitA = 0.8, deuren = 4 },
	suv = { naam = "SUV", L = 5.6, W = 2.9, vrij = 0.8, romp = 1.35, wiel = 1.75, as = 1.15, cabH = 1.7, cabL = 3.0, cabZ = 0.55, ruitV = 0.8, ruitA = 0.3, deuren = 4, suv = true },
	sport = { naam = "Sportauto", L = 5.4, W = 2.8, vrij = 0.35, romp = 0.8, wiel = 1.3, as = 1.0, cabH = 0.7, cabL = 1.5, cabZ = 0.6, ruitV = 1.1, ruitA = 0, deuren = 2, sport = true, cabrio = true, kleuren = { 1, 7, 10, 4, 8, 2, 5 } },
	busje = { naam = "Busje", L = 6.4, W = 2.9, vrij = 0.6, romp = 1.2, wiel = 1.45, as = 1.15, cabH = 1.7, cabL = 4.6, cabZ = 0.9, ruitV = 0.9, ruitA = 0, busje = true, kleuren = { 3, 6, 11, 7, 2 } },
	taxi = { naam = "Taxi", L = 5.6, W = 2.7, vrij = 0.5, romp = 1.0, wiel = 1.35, as = 1.1, cabH = 1.75, cabL = 2.0, cabZ = 0.3, ruitV = 1.0, ruitA = 0.8, deuren = 4, taxi = true, kleuren = { 7 } },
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
local MARGE = 0.1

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

-- Aan welke kant ligt de meeste weg? Daar komt de voordeur (0 = -Z, 1 = +Z, 2 = -X, 3 = +X).
-- def is de voetafdruk op het land. Een niet-vierkant gebouw dat al staat kan alleen nog
-- omdraaien (voor <-> achter), want een kwartslag zou een andere plek op het land vragen.
local function roadFacing(s: State, def, gx: number, gz: number, current: number?): number?
	local best = Gebouwen.WegKant(def, gx, gz, function(x, z)
		return isRoadAt(s, x, z)
	end)
	if best and current and def.cells[1] ~= def.cells[2] and (best >= 2) ~= (current >= 2) then
		-- alleen de twee lange kanten tellen
		local fam = current >= 2 and { 2, 3 } or { 0, 1 }
		local ok = Gebouwen.WegKant(def, gx, gz, function(x, z)
			return isRoadAt(s, x, z)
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
	sumIncome(s)
end

-- Alleen de gebouwen rond een plek opnieuw uitrekenen (na bouwen of slopen).
-- Een weg verandert alleen iets voor gebouwen er direct naast, dus dan is range 1 genoeg.
local function recalcNear(s: State, def, gx: number, gz: number, range: number?)
	local r = range or (def.isRoad and (def.roadRange or 1) or Config.NeighborMaxRange)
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
	if def.cat == Config.CatPower or def.isRoad then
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
		-- f = richting van de voordeur, m = 1 als de speler die zelf heeft gekozen
		table.insert(buildingList, { id = rec.id, gx = rec.gx, gz = rec.gz, f = rec.facing, m = rec.fixed and 1 or 0 })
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
					addBuilding(s, def, gx, gz, true, f, fixed)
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
		facing, def, gx, gz = Gebouwen.KiesRichting(def, worldPos.X, worldPos.Z, function(x, z)
			return isRoadAt(s, x, z)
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
	if not Config.HasRoad(def, gx, gz, function(x, z)
		return isRoadAt(s, x, z)
	end) then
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
	if def.isRoad then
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
			-- Alleen als die weg er nog ligt (niet al gesloopt)
			if s.occ[key(rec.gx, rec.gz)] == rec then
				removeRec(s, rec, true)
				refund += Landschap.Kosten(rec.def, rec.gx, rec.gz)
				removed += 1
				if rec.vervangen then
					-- Deze weg verving een andere soort: die oude weg komt terug,
					-- en het geld dat je daarvoor terugkreeg gaat er weer af.
					addBuilding(s, rec.vervangen, rec.gx, rec.gz, true)
					refund -= Landschap.Kosten(rec.vervangen, rec.gx, rec.gz)
				end
				x0, z0 = math.min(x0, rec.gx), math.min(z0, rec.gz)
				x1, z1 = math.max(x1, rec.gx), math.max(z1, rec.gz)
			end
		end
		if removed > 0 then
			recalcNear(s, { cells = { x1 - x0 + 1, z1 - z0 + 1 } }, x0, z0, 2)
			s.coins += refund
			push(player, s)
			return true, removed .. " stukken weg weggehaald (+" .. refund .. ")"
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
	removeRec(s, rec)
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
			if oldDef then
				s.coins += oldCost
				removeRec(s, old, true)
				replaced += 1
			end
			local fits, reason = footprintOk(s, def, gx, gz)
			if not fits and oldDef then
				-- Toch niet gelukt: oude weg terugzetten en het geld weer afhalen
				addBuilding(s, oldDef, gx, gz, true)
				s.coins -= oldCost
				replaced -= 1
			end
			if fits then
				s.coins -= cost
				spent += cost - oldCost -- bij vervangen alleen het verschil
				if cost ~= def.cost then
					bridges += 1
				end
				local nieuw = addBuilding(s, def, gx, gz, true)
				nieuw.vervangen = oldDef -- zodat rechts klikken de oude weg terugzet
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

local top = panel(gui, UDim2.fromOffset(340, 138), UDim2.fromOffset(12, 12))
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
	if not def.isRoad and def.cat ~= Config.CatPower then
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
			if def.isRoad then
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
				local rec = { def = def, gx = gx, gz = gz, model = m }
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
	local free = (here == nil or (here.def.isRoad and here.def ~= selected)) and owns(Config.ParcelOfCell(gx), Config.ParcelOfCell(gz)) and Landschap.Past(selected, gx, gz)
	local brug = Landschap.Soort(gx, gz) == "water"
	dragCost += Landschap.Kosten(selected, gx, gz)
	-- Groen = weg, blauw = brug over water, rood = kan niet
	p.Color = not free and Color3.fromRGB(255, 80, 80) or (brug and Color3.fromRGB(80, 180, 255) or Color3.fromRGB(80, 255, 120))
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
	if def.isRoad and Landschap.Soort(gx, gz) == "water" then
		infoLabel.Text = "🌉 Brug over het water: " .. Landschap.BrugKosten .. " munten per stuk"
		infoLabel.TextColor3 = Color3.fromRGB(140, 210, 255)
		return
	end
	local mult, found = Config.NeighborEffects(def, gx, gz, lookup)
	local lines = {}
	local shown = 0
	if not def.isRoad and not Config.HasRoad(def, gx, gz, isRoadCell) then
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
	if lines[1] == "🚧 Geen weg ernaast!" then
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
		if selected.isRoad or selected.cat == Config.CatPower then
			gx, gz = Config.SnapCell(def, p.X, p.Z)
		elseif chosenFacing() then
			f = chosenFacing() :: number
			def = Gebouwen.Voetafdruk(selected, f)
			gx, gz = Config.SnapCell(def, p.X, p.Z)
		else
			f, def, gx, gz = Gebouwen.KiesRichting(selected, p.X, p.Z, isRoadCell)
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
		local roadOk = def.isRoad or Config.HasRoad(def, gx, gz, isRoadCell)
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
		if dragging and def.isRoad then
			dragTo(gx, gz)
			if infoLabel then
				infoLabel.Text = string.format("%d stukken weg · 💰 %s", #dragCells, fmt(dragCost))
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
	return mode == "build" and selected ~= nil and selected.isRoad == true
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
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 and mode == "build" and selected and selected.isRoad then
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
			local ok, msg = remotes:WaitForChild("PlaceRoads"):InvokeServer(cells, selected and selected.id)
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
		local bezet = false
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
-- Naast het muntenpaneel linksboven (rechtsboven staat de spelerslijst van Roblox)
muteKnop.Position = UDim2.fromOffset(362, 12)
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

local base = workspace:FindFirstChild("Baseplate")
if base then base:Destroy() end
-- Het grijze startblok weg (het spel maakt zelf een onzichtbare startplek)
for _, d in workspace:GetDescendants() do
	if d:IsA("SpawnLocation") then d:Destroy() end
end

print("Loaden City Tycoon geinstalleerd! Druk op Play.")
