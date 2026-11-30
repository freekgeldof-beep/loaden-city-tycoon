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
