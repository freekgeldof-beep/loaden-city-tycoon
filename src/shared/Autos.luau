-- Autos: hoe de auto's eruitzien.
-- Het verkeer (op je eigen scherm) en de auto's waar je in kunt stappen (op de server)
-- gebruiken allebei deze bouwtekening, zodat ze er hetzelfde uitzien.
--
-- Vijf modellen: hatchback, sedan, SUV, sportauto en busje. Elk heeft ronde wielen met velgen,
-- ramen, een dak, koplampen, achterlichten, bumpers, een grille, kentekens en spiegels.
-- Ongeveer 25 tot 30 blokjes per auto.

local Autos = {}

Autos.SCHAAL = 0.55 -- zo groot is een speler (1 = standaard Roblox). Past bij de deuren van de gebouwen.

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Kleuren per model (lak). Busjes en sportauto's hebben hun eigen kleurtjes.
Autos.KLEUREN = {
	rgb(200, 40, 45), -- rood
	rgb(35, 90, 190), -- blauw
	rgb(245, 245, 245), -- wit
	rgb(30, 30, 35), -- zwart
	rgb(160, 165, 172), -- zilver
	rgb(40, 120, 70), -- groen
	rgb(250, 190, 30), -- geel
	rgb(110, 30, 60), -- wijnrood
	rgb(90, 170, 220), -- lichtblauw
	rgb(235, 110, 30), -- oranje
}

-- Afmetingen per model. L = lengte, W = breedte, vrij = ruimte onder de auto, romp = hoogte van de onderkant,
-- wiel = doorsnede van de wielen, as = afstand van wiel tot voor/achterkant, cabH/cabL/cabZ = de cabine
-- (hoogte, lengte, plek), ruitV/ruitA = schuine voor- en achterruit.
local MODELLEN = {
	hatchback = { naam = "Hatchback", L = 4.8, W = 2.6, vrij = 0.55, romp = 1.1, wiel = 1.3, as = 0.95, cabH = 1.15, cabL = 2.1, cabZ = 0.75, ruitV = 0.9, ruitA = 0.35 },
	sedan = { naam = "Sedan", L = 5.6, W = 2.7, vrij = 0.5, romp = 1.0, wiel = 1.3, as = 1.1, cabH = 1.05, cabL = 2.0, cabZ = 0.3, ruitV = 1.0, ruitA = 0.8 },
	suv = { naam = "SUV", L = 5.6, W = 2.9, vrij = 0.8, romp = 1.35, wiel = 1.7, as = 1.15, cabH = 1.3, cabL = 3.0, cabZ = 0.55, ruitV = 0.8, ruitA = 0.3, rails = true },
	sport = { naam = "Sportauto", L = 5.4, W = 2.8, vrij = 0.35, romp = 0.8, wiel = 1.2, as = 1.0, cabH = 0.85, cabL = 1.5, cabZ = 0.6, ruitV = 1.4, ruitA = 1.1, spoiler = true },
	busje = { naam = "Busje", L = 6.4, W = 2.9, vrij = 0.6, romp = 1.2, wiel = 1.4, as = 1.15, cabH = 1.5, cabL = 4.6, cabZ = 0.9, ruitV = 0.9, ruitA = 0, busje = true },
}

-- Welke modellen rijden er rond, en hoe vaak (sedans en hatchbacks het meest)
Autos.Modellen = { "hatchback", "hatchback", "sedan", "sedan", "sedan", "suv", "suv", "sport", "busje" }

function Autos.Bestaat(model: any): boolean
	return type(model) == "string" and MODELLEN[model] ~= nil
end

function Autos.Naam(model: string): string
	return MODELLEN[model].naam
end

-- Een willekeurig model met een kleur die erbij past. Geeft (model, kleurnummer).
function Autos.Kies(): (string, number)
	local model = Autos.Modellen[math.random(#Autos.Modellen)]
	local nr = math.random(#Autos.KLEUREN)
	if model == "sport" then
		nr = ({ 1, 4, 7, 10, 2 })[math.random(5)] -- sportauto's: rood, zwart, geel, oranje of blauw
	elseif model == "busje" then
		nr = ({ 3, 3, 7, 9, 5 })[math.random(5)] -- busjes: wit, geel, lichtblauw of zilver
	end
	return model, nr
end

function Autos.Kleur(nr: number): Color3
	return Autos.KLEUREN[math.clamp(math.floor(nr), 1, #Autos.KLEUREN)]
end

-- Hoe lang is de auto (voor botsen)
function Autos.Lengte(model: string): number
	return MODELLEN[model].L
end

-- Hoogte van het midden van de romp (het hoofdblok) boven het wegdek
function Autos.RompY(model: string): number
	local m = MODELLEN[model]
	return m.vrij + m.romp / 2
end

-- Waar zit de bestuurder (ten opzichte van het midden van de auto op het wegdek)
function Autos.Stoel(model: string): Vector3
	local m = MODELLEN[model]
	return Vector3.new(-0.45, m.vrij + m.romp * 0.3, m.cabZ - m.cabL / 2 + 0.9)
end

local ZWART = rgb(28, 28, 30)
local RUBBER = rgb(35, 35, 38)
local VELG = rgb(200, 202, 208)
local GLAS = rgb(55, 75, 95)
local CHROOM = rgb(215, 215, 220)
local M = Enum.Material

-- De blokjes van een auto, ten opzichte van het midden van de auto op het wegdek (y = 0).
-- De voorkant is -Z. Het eerste blok ("Romp") is het hoofdblok.
-- Elk blok: { klasse, naam, grootte, CFrame, kleur, materiaal, doorzichtig, vorm }
function Autos.Onderdelen(model: string, lak: Color3)
	local m = MODELLEN[model]
	local L, W, vrij, romp, wiel = m.L, m.W, m.vrij, m.romp, m.wiel
	local boven = vrij + romp -- bovenkant van de romp
	local lijst = {}
	local function blok(naam, size, cf, kleur, materiaal, doorzichtig, vorm, klasse)
		table.insert(lijst, { klasse or "Part", naam, size, cf, kleur, materiaal or M.SmoothPlastic, doorzichtig or 0, vorm })
	end
	local function at(x, y, z)
		return CFrame.new(x, y, z)
	end

	-- Romp (hoofdblok), met een donkere rand onderlangs
	blok("Romp", Vector3.new(W, romp, L), at(0, vrij + romp / 2, 0), lak)
	blok("Dorpel", Vector3.new(W + 0.06, 0.25, L - 1.6), at(0, vrij + 0.12, 0), ZWART)

	-- Vier ronde wielen met een glimmende velg
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local x, z = sx * (W / 2 - 0.25), sz * (L / 2 - m.as)
			blok("Band", Vector3.new(0.6, wiel, wiel), at(x, wiel / 2, z), RUBBER, M.SmoothPlastic, 0, Enum.PartType.Cylinder)
			blok("Velg", Vector3.new(0.64, wiel * 0.58, wiel * 0.58), at(x, wiel / 2, z), VELG, M.Metal, 0, Enum.PartType.Cylinder)
		end
	end

	-- Cabine met ramen rondom en een dak in de lakkleur
	local cabH, cabL, cabZ = m.cabH, m.cabL, m.cabZ
	local cabY = boven + cabH / 2
	if m.busje then
		-- Busje: hoge opbouw van de voorruit tot de achterkant
		local voor = cabZ - cabL / 2
		local opL = L / 2 - voor
		blok("Opbouw", Vector3.new(W, cabH, opL), at(0, cabY, voor + opL / 2), lak)
		blok("Zijramen", Vector3.new(W + 0.04, cabH * 0.5, opL - 1.4), at(0, cabY + cabH * 0.1, voor + opL / 2 - 0.3), GLAS, M.Glass, 0.15)
		blok("Achterruit", Vector3.new(W - 0.6, cabH * 0.45, 0.06), at(0, cabY + cabH * 0.1, L / 2 + 0.02), GLAS, M.Glass, 0.15)
		blok("Dak", Vector3.new(W - 0.1, 0.15, opL - 0.2), at(0, boven + cabH + 0.07, voor + opL / 2), CHROOM)
		blok("Voorruit", Vector3.new(W - 0.1, cabH, m.ruitV), CFrame.new(0, cabY, voor - m.ruitV / 2), GLAS, M.Glass, 0.15, nil, "WedgePart")
	else
		blok("Cabine", Vector3.new(W - 0.3, cabH, cabL), at(0, cabY, cabZ), GLAS, M.Glass, 0.15)
		blok("Dak", Vector3.new(W - 0.2, 0.16, cabL + 0.1), at(0, boven + cabH + 0.08, cabZ), lak)
		blok("Stijl", Vector3.new(W - 0.24, cabH, 0.22), at(0, cabY, cabZ), lak) -- tussen voor- en achterdeur
		blok("Voorruit", Vector3.new(W - 0.3, cabH, m.ruitV), at(0, cabY, cabZ - cabL / 2 - m.ruitV / 2), GLAS, M.Glass, 0.15, nil, "WedgePart")
		if m.ruitA > 0 then
			blok("Achterruit", Vector3.new(W - 0.3, cabH, m.ruitA), at(0, cabY, cabZ + cabL / 2 + m.ruitA / 2) * CFrame.Angles(0, math.pi, 0), GLAS, M.Glass, 0.15, nil, "WedgePart")
		end
	end

	-- Voorkant: grille, koplampen, bumper en kenteken
	local vz, az = -L / 2, L / 2
	blok("Grille", Vector3.new(W * 0.45, romp * 0.35, 0.08), at(0, vrij + romp * 0.55, vz - 0.03), ZWART)
	for _, sx in { -1, 1 } do
		blok("Koplamp", Vector3.new(0.6, 0.28, 0.08), at(sx * (W / 2 - 0.45), vrij + romp * 0.7, vz - 0.03), rgb(255, 248, 215), M.Neon)
		blok("Achterlicht", Vector3.new(0.55, 0.3, 0.08), at(sx * (W / 2 - 0.4), vrij + romp * 0.7, az + 0.03), rgb(210, 25, 30), M.Neon)
		-- Spiegel naast de voorruit
		local sz = m.busje and (cabZ - cabL / 2 + 0.2) or (cabZ - cabL / 2 - m.ruitV * 0.2)
		blok("Spiegel", Vector3.new(0.4, 0.28, 0.2), at(sx * (W / 2 + 0.18), boven + 0.25, sz), lak)
	end
	blok("Bumper", Vector3.new(W + 0.1, 0.35, 0.3), at(0, vrij + 0.15, vz - 0.1), ZWART)
	blok("Bumper", Vector3.new(W + 0.1, 0.35, 0.3), at(0, vrij + 0.15, az + 0.1), ZWART)
	blok("Kenteken", Vector3.new(0.9, 0.28, 0.05), at(0, vrij + 0.2, vz - 0.27), rgb(250, 210, 40))
	blok("Kenteken", Vector3.new(0.9, 0.28, 0.05), at(0, vrij + 0.2, az + 0.27), rgb(250, 210, 40))

	-- Extra's per model
	if m.rails then
		for _, sx in { -1, 1 } do
			blok("Dakdrager", Vector3.new(0.15, 0.15, cabL), at(sx * (W / 2 - 0.35), boven + cabH + 0.23, cabZ), ZWART)
		end
	end
	if m.spoiler then
		blok("Spoiler", Vector3.new(W - 0.2, 0.12, 0.6), at(0, boven + 0.55, az - 0.35), ZWART)
		blok("Spoilerpoot", Vector3.new(W * 0.5, 0.45, 0.15), at(0, boven + 0.25, az - 0.35), ZWART)
		blok("Streep", Vector3.new(0.5, 0.03, L * 0.45), at(0, boven + 0.01, vz + L * 0.22), rgb(250, 250, 250))
	end
	return lijst
end

return Autos
