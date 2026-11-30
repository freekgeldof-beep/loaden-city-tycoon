-- Geluid: alle geluidseffecten van Loaden City op een plek.
-- Alleen gratis geluiden uit de Roblox Creator Store (van Roblox zelf, ProSoundEffects en APM).
-- Elk id is gecontroleerd: het bestaat, is openbaar en bevat echt geluid.
-- Wordt alleen op de client gebruikt: ieder hoort zijn eigen geluiden.

local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")

local Geluid = {}

-- naam = { id, volume, toonhoogte, variatie (hoeveel de toonhoogte willekeurig mag verschillen) }
Geluid.Lijst = {
	-- Menu en knoppen
	klik = { id = 15675059323, vol = 0.45, toon = 1.05, var = 0.06 }, -- Roblox_UI_Bright_Click
	kies = { id = 15675055424, vol = 0.5, toon = 1.1, var = 0.05 }, -- Roblox_UI_Cute_Pop
	inklap = { id = 15674975792, vol = 0.35, toon = 1.1, var = 0.05 }, -- Roblox_UI_Whoosh_03
	fout = { id = 17208353912, vol = 0.6, toon = 1, var = 0 }, -- Roblox GUI - Negative
	melding = { id = 17208361335, vol = 0.45, toon = 1, var = 0 }, -- Roblox GUI - Notification High
	-- Bouwen en slopen
	bouw = { id = 9114756156, vol = 0.7, toon = 1.15, var = 0.08 }, -- Hammer Nail Into Wood 9
	plop = { id = 15675055424, vol = 0.35, toon = 0.8, var = 0.05 }, -- zelfde pop, lager: gebouw "ploppt" neer
	weg = { id = 9114657970, vol = 0.6, toon = 1.1, var = 0.08 }, -- Gravel Shovel And Scrape 1
	terug = { id = 10066926605, vol = 1, toon = 1, var = 0 }, -- RBLX UI Delete (weg ongedaan maken)
	sloop = { id = 9120479801, vol = 0.28, toon = 1.15, var = 0.08 }, -- Wall Crash 1
	-- Geld
	kopen = { id = 9113728049, vol = 0.9, toon = 1, var = 0.03 }, -- Cash Register 2
	munten = { id = 9113849492, vol = 0.9, toon = 1.1, var = 0.08 }, -- Coins Or Keys Jingle 6
	feest = { id = 1844584698, vol = 0.35, toon = 1, var = 0 }, -- Winner (APM): je stad wordt groter!
	-- Auto's
	start = { id = 9112952102, vol = 0.4, toon = 1.1, var = 0.04 }, -- 1965 Jaguar E-Type cold start
	motor = { id = 80317022777602, vol = 0.45, toon = 1, var = 0 }, -- Car-Engine-Loop (loopt rond)
	toeter = { id = 9113013987, vol = 0.8, toon = 1.15, var = 0.05 }, -- Ford Expedition horn honk
	deur = { id = 9113204879, vol = 0.9, toon = 1, var = 0.05 }, -- Audi car door
	boing = { id = 9113537815, vol = 0.8, toon = 1.3, var = 0.1 }, -- Boink Wet Suction Pop Blip Hollow 3 (cartoon-boing)
	bots = { id = 9116546325, vol = 0.25, toon = 1.2, var = 0.1 }, -- Metal Crash 1
	-- Sfeer (loopt steeds rond)
	vogels = { id = 9117064941, vol = 0.55, toon = 1, var = 0 }, -- Neighborhood Quiet Suburbs Happy Birds 1
	stad = { id = 9112772102, vol = 0.5, toon = 1, var = 0 }, -- Distant Traffic 3
}

local groep: SoundGroup? = nil
local sjablonen: { [string]: Sound } = {}
local aan = true

-- De SoundGroup waar al onze geluiden in zitten (zo kan alles in een keer zachter of uit).
function Geluid.Groep(): SoundGroup
	if groep and groep.Parent then
		return groep
	end
	local g = SoundService:FindFirstChild("LoadenGeluid")
	if not (g and g:IsA("SoundGroup")) then
		g = Instance.new("SoundGroup")
		g.Name = "LoadenGeluid"
		g.Volume = 1
		g.Parent = SoundService
	end
	groep = g :: SoundGroup
	return groep :: SoundGroup
end

local function sjabloon(naam: string): Sound?
	local s = sjablonen[naam]
	if s then
		return s
	end
	local info = Geluid.Lijst[naam]
	if not info then
		warn("Geluid: onbekend geluid " .. tostring(naam))
		return nil
	end
	s = Instance.new("Sound")
	s.Name = naam
	s.SoundId = "rbxassetid://" .. info.id
	s.Volume = info.vol
	s.PlaybackSpeed = info.toon
	s.SoundGroup = Geluid.Groep()
	sjablonen[naam] = s
	return s
end

-- Alle geluiden alvast laden, zodat het eerste klikje niet te laat komt.
function Geluid.Laden()
	local lijst = {}
	for naam in Geluid.Lijst do
		local s = sjabloon(naam)
		if s then
			table.insert(lijst, s)
		end
	end
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(lijst)
		end)
	end)
end

-- Maak een nieuw Sound-object (nog niet afgespeeld).
-- opties: vol (keer), toon (keer), plek (BasePart of Attachment = 3D geluid), lus (true = blijft rondgaan)
function Geluid.Maak(naam: string, opties: { [string]: any }?): Sound?
	local basis = sjabloon(naam)
	if not basis then
		return nil
	end
	local info = Geluid.Lijst[naam]
	local o = opties or {}
	local s = basis:Clone()
	s.Volume = info.vol * (o.vol or 1)
	local var = info.var or 0
	s.PlaybackSpeed = info.toon * (o.toon or 1) * (1 + (math.random() * 2 - 1) * var)
	s.Looped = o.lus == true
	s.SoundGroup = Geluid.Groep()
	if o.plek then
		-- 3D: je hoort het waar het gebeurt, verder weg zachter
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = o.min or 10
		s.RollOffMaxDistance = o.max or 150
		s.Parent = o.plek
	else
		s.Parent = SoundService
	end
	return s
end

-- Speel een kort geluid een keer af. Het Sound-object ruimt zichzelf op.
function Geluid.Speel(naam: string, opties: { [string]: any }?): Sound?
	if not aan then
		return nil
	end
	local s = Geluid.Maak(naam, opties)
	if not s then
		return nil
	end
	s:Play()
	local lengte = s.TimeLength > 0 and s.TimeLength or 6
	Debris:AddItem(s, lengte / math.max(s.PlaybackSpeed, 0.1) + 1)
	return s
end

-- Zelfde, maar als 3D-geluid op een plek in de wereld.
function Geluid.Op(naam: string, plek: Instance?, opties: { [string]: any }?): Sound?
	local o = table.clone(opties or {})
	if plek and plek.Parent then
		o.plek = plek
	end
	return Geluid.Speel(naam, o)
end

-- Wat de speler deed (land kopen, bouwen, slopen, wegen) en of het lukte.
function Geluid.Actie(soort: string?, ok: boolean?)
	if not ok then
		Geluid.Speel("fout")
	elseif soort == "land" then
		Geluid.Speel("kopen")
	elseif soort == "build" then
		Geluid.Speel("bouw")
		task.delay(0.18, Geluid.Speel, "plop")
	elseif soort == "demolish" then
		Geluid.Speel("sloop")
	elseif soort == "road" then
		Geluid.Speel("weg")
	elseif soort == "undo" then
		Geluid.Speel("terug")
	end
end

-- Geluid aan of uit (de knop rechtsboven en de M-toets).
function Geluid.ZetAan(nieuw: boolean)
	aan = nieuw
	Geluid.Groep().Volume = nieuw and 1 or 0
end

function Geluid.IsAan(): boolean
	return aan
end

return Geluid
