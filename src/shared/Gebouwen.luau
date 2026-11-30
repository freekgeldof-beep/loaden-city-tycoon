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
