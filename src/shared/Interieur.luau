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
