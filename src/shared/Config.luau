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
