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
