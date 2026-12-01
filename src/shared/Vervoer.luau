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
