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
-- Het inkomen hieronder bepaalt alleen of een soort iets sneller of trager terugverdient
-- dan gemiddeld. Het echte inkomen volgt uit de prijs en Config.Payback (zie onder).
local ARCHETYPES = {
	{ "House", "Huisje", 1, { 1, 1 }, 6, 50, 1, 4, 1, { 252, 228, 150 }, { 205, 95, 65 } },
	{ "Bungalow", "Bungalow", 1, { 1, 1 }, 5, 90, 2, 6, 1, { 200, 230, 200 }, { 150, 90, 70 } },
	{ "Villa", "Villa", 1, { 2, 2 }, 9, 400, 7, 10, 2, { 255, 235, 205 }, { 170, 70, 60 } },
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

-- Terugverdientijd in seconden per stadsniveau: 90 s bij Gehucht, ongeveer 16 minuten bij Utopia.
-- Hogere niveaus verdienen meer per vakje, maar het duurt langer voor ze zich terugbetalen.
Config.PaybackStart = 90
Config.PaybackGrowth = 1.4
function Config.Payback(tier: number): number
	return Config.PaybackStart * Config.PaybackGrowth ^ (tier - 1)
end

local function rgb(c)
	return Color3.fromRGB(c[1], c[2], c[3])
end

Config.Buildings = {}
Config.ById = {}
for a, row in ARCHETYPES do
	local key, name, cat, cells, height, cost, income, pop, tier, body, roof = table.unpack(row)
	-- Iets sneller of trager dan gemiddeld (40 s in de tabel), maar nooit veel.
	local speed = math.clamp((cost / income) / 40, 0.85, 1.2)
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
			income = math.max(1, math.floor(vCost / (Config.Payback(vTier) * speed) + 0.5)),
			pop = math.floor(pop * 1.1 ^ v + 0.5),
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
-- dan verdienen alle gebouwen die stroom nodig hebben minder.
Config.BaseStroom = 10 -- gratis stroom van het net, genoeg voor de eerste huisjes
Config.MinStroomFactor = 0.3 -- zonder stroom verdient een gebouw nog 30%

local function extra(def)
	table.insert(Config.Buildings, def)
	Config.ById[def.id] = def
	if def.variant == 0 then
		Config.ById[def.arch] = def
	end
end

extra({
	id = "Road",
	arch = "Road",
	variant = 0,
	name = "Weg",
	cat = Config.CatRoads,
	cells = { 1, 1 },
	height = 0.4,
	cost = 10,
	income = 0,
	pop = 0,
	tier = 1,
	color = rgb({ 70, 70, 78 }),
	isRoad = true,
})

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

-- Hoeveel verdienen gebouwen nog bij deze hoeveelheid stroom?
function Config.StroomFactor(supply: number, demand: number): number
	if demand <= supply then
		return 1
	end
	local r = supply / demand
	return Config.MinStroomFactor + (1 - Config.MinStroomFactor) * r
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
	{ naam = "Politie", van = { arch = { Police = true } }, voor = GEBOUWEN, bonus = 0.15, afstand = 6, voorziening = true },
	{ naam = "Brandweer", van = { arch = { Firestation = true } }, voor = GEBOUWEN, bonus = 0.15, afstand = 6, voorziening = true },
	{ naam = "Ziekenhuis", van = { arch = { Hospital = true } }, voor = WONEN, bonus = 0.15, afstand = 8, voorziening = true },
	{ naam = "School", van = { arch = { School = true, Library = true } }, voor = WONEN, bonus = 0.15, afstand = 6, voorziening = true },
	{ naam = "Uitgaan", van = { cat = { [5] = true } }, voor = WONEN, bonus = 0.1, afstand = 4, voorziening = true },
	{ naam = "Winkels", van = { cat = { [2] = true, [3] = true } }, voor = WONEN, bonus = 0.1, afstand = 3, voorziening = true },
	{ naam = "Vieze lucht", van = { arch = { Coal = true } }, voor = WONEN, bonus = -0.3, afstand = 3 },
}

Config.NeighborMaxRange = 0
for _, rule in Config.NeighborRules do
	Config.NeighborMaxRange = math.max(Config.NeighborMaxRange, rule.afstand)
end

local function matches(sel, def): boolean
	if sel == "alles" then
		return true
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

put("Script", "Main", SSS, [==[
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
]==])

put("LocalScript", "Client", SPS, [==[
-- Client: HUD, bouwmenu met categorieen, land kopen, slopen en plaatsen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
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
local PANEL_H = SMALL and 168 or 236
local BTN_W = SMALL and 120 or 150

-- Onderpaneel: categorieen + lijst met gebouwen
local bottom = panel(gui, UDim2.new(1, -24, 0, PANEL_H), UDim2.new(0, 12, 1, -PANEL_H - 12))

-- Knop om het menu in en uit te klappen
local collapsed = false
local foldButton = button(gui, UDim2.fromOffset(80, 30), "Verberg", INK)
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

local function layoutPanel()
	local h = collapsed and 54 or PANEL_H
	bottom.Size = UDim2.new(1, -24, 0, h)
	bottom.Position = UDim2.new(0, 12, 1, -h - 12)
	grid.Visible = not collapsed
	foldButton.Text = collapsed and "Menu" or "Verberg"
	foldButton.Position = UDim2.new(1, -12, 1, -h - 16)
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
local dragFolder: Folder? = nil -- voorbeeld van de weg die je aan het slepen bent
local dragCells: { { number } } = {}
local dragSeen: { [string]: boolean } = {}
local dragging = false

local function clearDrag()
	dragging = false
	dragCells, dragSeen = {}, {}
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
	clearDrag()
	infoGui, infoLabel, lastPreview = nil, nil, ""
	mode, selected = nil, nil
	mouse.TargetFilter = nil
end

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
	coinsLabel.Text = "💰 " .. fmt(state.coins)
	cityLabel.Text = string.format("%s · %s inwoners", Config.Tiers[state.tier].name, fmt(state.pop))
	incomeLabel.Text = "+" .. fmt(state.income) .. " per seconde"
	local supply, demand = state.stroom or 0, state.stroomNodig or 0
	if demand > supply then
		local pct = math.floor(Config.StroomFactor(supply, demand) * 100 + 0.5)
		powerLabel.Text = string.format("⚡ %s / %s  Te weinig stroom! (%d%%)", fmt(demand), fmt(supply), pct)
		powerLabel.TextColor3 = Color3.fromRGB(190, 40, 40)
	else
		powerLabel.Text = string.format("⚡ Stroom: %s van %s gebruikt", fmt(demand), fmt(supply))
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
				b.Text = string.format("%s\n💰 %s per vakje\nSleep om te bouwen", def.name, fmt(def.cost))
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
	if parcelPart(px, pz) then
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
	if lastTouch then
		return worldAt(lastTouch)
	end
	return mouse.Hit.Position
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
	local free = lookup(gx, gz) == nil and owns(Config.ParcelOfCell(gx), Config.ParcelOfCell(gz))
	p.Color = free and Color3.fromRGB(80, 255, 120) or Color3.fromRGB(255, 80, 80)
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
	local k = def.id .. ":" .. gx .. "," .. gz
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
		local def = selected
		local gx, gz = Config.SnapCell(def, p.X, p.Z)
		ghost.Position = Vector3.new((gx + def.cells[1] / 2) * cs, ghost.Size.Y / 2 + 0.2, (gz + def.cells[2] / 2) * cs)
		local roadOk = def.isRoad or Config.HasRoad(def, gx, gz, isRoadCell)
		ghost.Color = (footprintOwned(def, gx, gz) and state.coins >= def.cost and roadOk) and GREEN or RED
		if rangePart then
			rangePart.Position = Vector3.new(ghost.Position.X, 0.45, ghost.Position.Z)
		end
		if dragging and def.isRoad then
			dragTo(gx, gz)
			if infoLabel then
				infoLabel.Text = string.format("%d stukken weg · 💰 %s", #dragCells, fmt(#dragCells * def.cost))
				infoLabel.TextColor3 = state.coins >= #dragCells * def.cost and GREEN or RED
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
	if mode == "land" then
		ok, msg = remotes:WaitForChild("Buy"):InvokeServer(Config.SnapParcel(p.X), Config.SnapParcel(p.Z))
	elseif mode == "build" and selected then
		ok, msg = remotes:WaitForChild("Place"):InvokeServer(selected.id, p)
	elseif mode == "demolish" then
		ok, msg = remotes:WaitForChild("Demolish"):InvokeServer(p)
	end
	if msg then
		showToast(msg, ok)
	end
end

-- Tikken: alleen een korte tik telt, slepen is de camera draaien.
local touchStart: Vector2? = nil
local touchTime = 0

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not state then
		return
	end
	if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.X then
		clearGhost()
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 and mode == "build" and selected and selected.isRoad then
		-- Weg: muis ingedrukt houden en slepen, loslaten om te bouwen
		lastTouch = nil
		clearDrag()
		dragging = true
		local p = mouse.Hit.Position
		local gx, gz = Config.SnapCell(selected, p.X, p.Z)
		addDragCell(gx, gz)
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 and mode then
		lastTouch = nil
		act(mouse.Hit.Position)
	elseif input.UserInputType == Enum.UserInputType.Touch then
		touchStart = Vector2.new(input.Position.X, input.Position.Y)
		touchTime = os.clock()
	end
end)

UserInputService.InputEnded:Connect(function(input, processed)
	if input.UserInputType == Enum.UserInputType.MouseButton1 and dragging then
		local cells = dragCells
		clearDrag()
		if #cells > 0 then
			local ok, msg = remotes:WaitForChild("PlaceRoads"):InvokeServer(cells)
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

local base = workspace:FindFirstChild("Baseplate")
if base then base:Destroy() end

print("Loaden City Tycoon geinstalleerd! Druk op Play.")
