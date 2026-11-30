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
