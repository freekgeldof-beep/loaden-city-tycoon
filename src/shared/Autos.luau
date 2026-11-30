-- Autos: hoe een auto of busje eruitziet.
-- Het verkeer (op je eigen scherm) en de auto's waar je in kunt stappen (op de server)
-- gebruiken allebei deze bouwtekening, zodat ze er hetzelfde uitzien.

local Autos = {}

Autos.SCHAAL = 0.55 -- zo groot is een speler (1 = standaard Roblox). Past bij de deuren van de gebouwen.

Autos.KLEUREN = {
	Color3.fromRGB(220, 60, 50),
	Color3.fromRGB(60, 120, 220),
	Color3.fromRGB(255, 200, 40),
	Color3.fromRGB(80, 180, 90),
	Color3.fromRGB(245, 245, 245),
	Color3.fromRGB(40, 40, 50),
	Color3.fromRGB(255, 140, 40),
	Color3.fromRGB(170, 90, 200),
}
Autos.BUSKLEUR = Color3.fromRGB(255, 205, 40)

-- Hoe lang is een auto of busje (voor botsen en parkeren)
function Autos.Lengte(bus: boolean): number
	return bus and 7.6 or 5.4
end

-- De blokjes van een auto, ten opzichte van het midden van de auto op het wegdek (y = 0).
-- De voorkant is -Z. Het eerste blok ("Romp") is het hoofdblok.
-- Elk blok: { naam, grootte, plek, kleur, materiaal, doorzichtig }
function Autos.Onderdelen(bus: boolean, kleur: Color3)
	local L = Autos.Lengte(bus)
	local W = 2.8
	local H = bus and 3 or 1.3
	local glas = Color3.fromRGB(170, 215, 255)
	local lijst = {
		{ "Romp", Vector3.new(W, H, L), Vector3.new(0, 0.7 + H / 2, 0), kleur, Enum.Material.SmoothPlastic, 0 },
		{ "Wielen", Vector3.new(W + 0.2, 1, L - 1.8), Vector3.new(0, 0.5, 0), Color3.fromRGB(30, 30, 30), Enum.Material.SmoothPlastic, 0 },
		{ "Lampen", Vector3.new(W - 0.6, 0.3, 0.1), Vector3.new(0, 0.7 + H * 0.5, -L / 2 - 0.05), Color3.fromRGB(255, 245, 200), Enum.Material.Neon, 0 },
		{ "Achterlicht", Vector3.new(W - 0.6, 0.25, 0.1), Vector3.new(0, 0.7 + H * 0.5, L / 2 + 0.05), Color3.fromRGB(220, 40, 40), Enum.Material.Neon, 0 },
	}
	if bus then
		table.insert(lijst, { "Ramen", Vector3.new(W + 0.05, 0.9, L - 1.2), Vector3.new(0, 0.7 + H - 0.8, 0.2), glas, Enum.Material.Glass, 0.2 })
	else
		table.insert(lijst, { "Cabine", Vector3.new(W - 0.3, 1.1, L * 0.5), Vector3.new(0, 0.7 + H + 0.55, 0.3), glas, Enum.Material.Glass, 0.45 })
	end
	return lijst
end

-- Hoogte van het midden van de romp boven het wegdek
function Autos.RompY(bus: boolean): number
	return 0.7 + (bus and 3 or 1.3) / 2
end

return Autos
