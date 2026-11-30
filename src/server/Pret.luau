-- Pret (server): vissen, de visplek, de ziplijn, gouden sterren en winkelen.
--
-- Main roept dit aan:
--   Pret.Start(api)       api.munten(player, plus) -> boolean   (min = betalen; false = te weinig geld)
--   Pret.Dal(i, j, map)   bouwt de visplek en de ziplijn in een dal (na het landschap)
--
-- De speler-voortgang (visboek, emmer, aas, gouden hengel, sterren) wordt apart opgeslagen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Landschap = require(Shared:WaitForChild("Landschap"))
local Uitjes = require(Shared:WaitForChild("Uitjes"))

local Pret = {}

local M = Enum.Material
local BASIS_SNEL = 11 -- zelfde als in Main (verklein)
local BASIS_SPRONG = 4

local api = {
	munten = function(_player: Player, _plus: number): boolean
		return false
	end,
}

local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore("LoadenCityPretV1")
end)
if not storeOk then
	store = nil
end

-- Remotes ---------------------------------------------------------------------------
local map = Instance.new("Folder")
map.Name = "PretRemotes"
map.Parent = ReplicatedStorage

local function remote(class: string, naam: string)
	local r = Instance.new(class)
	r.Name = naam
	r.Parent = map
	return r
end
local werpFn = remote("RemoteFunction", "Werp") :: RemoteFunction
local vangstFn = remote("RemoteFunction", "Vangst") :: RemoteFunction
local mislukt = remote("RemoteEvent", "Mislukt") :: RemoteEvent
local koopFn = remote("RemoteFunction", "Koop") :: RemoteFunction
local sterFn = remote("RemoteFunction", "Ster") :: RemoteFunction
local snackFn = remote("RemoteFunction", "Snack") :: RemoteFunction
local infoEv = remote("RemoteEvent", "Info") :: RemoteEvent
local berichtEv = remote("RemoteEvent", "Bericht") :: RemoteEvent

-- Spelerdata ----------------------------------------------------------------------------
type Data = {
	emmer: { { id: string, kg: number, waarde: number } },
	boek: { [string]: { n: number, kg: number } },
	aas: number,
	goud: boolean,
	sterren: { [string]: number },
	bonus: { [string]: number },
	snack: number,
	cast: any,
	laden: boolean,
	vuil: boolean,
}
local data: { [Player]: Data } = {}

local function info(player: Player)
	local d = data[player]
	if not d then
		return
	end
	infoEv:FireClient(player, {
		emmer = d.emmer,
		boek = d.boek,
		aas = d.aas,
		goud = d.goud,
		sterren = d.sterren,
	})
end

local function bericht(player: Player, tekst: string, goed: boolean?)
	berichtEv:FireClient(player, tekst, goed ~= false)
end

local function opslaan(player: Player)
	local d = data[player]
	if not d or not d.laden or not store or not d.vuil then
		return
	end
	-- Alleen sterren van het laatste uur bewaren
	local nu = os.time()
	local sterren = {}
	for k, t in d.sterren do
		if nu - t < Uitjes.SterWacht then
			sterren[k] = t
		end
	end
	local opslag = { emmer = d.emmer, boek = d.boek, aas = d.aas, goud = d.goud, sterren = sterren }
	local ok = pcall(function()
		store:SetAsync(tostring(player.UserId), opslag)
	end)
	if ok then
		d.vuil = false
	end
end

-- Hengel en eten als Tool ------------------------------------------------------------
local function onderdeel(naam: string, size: Vector3, kleur: Color3, mat: Enum.Material?, vorm: string?): Part
	local p = Instance.new("Part")
	p.Name = naam
	p.Size = size
	p.Color = kleur
	p.Material = mat or M.SmoothPlastic
	p.CanCollide = false
	p.Massless = true
	p.CastShadow = false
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
	return p
end

local function vast(tool: Tool, handle: BasePart, p: BasePart, rel: CFrame)
	p.CFrame = handle.CFrame * rel
	local w = Instance.new("WeldConstraint")
	w.Part0 = handle
	w.Part1 = p
	w.Parent = p
	p.Parent = tool
end

local function maakHengel(goud: boolean): Tool
	local tool = Instance.new("Tool")
	tool.Name = "Hengel"
	tool.ToolTip = goud and "Gouden hengel: klik op het water" or "Klik op het water om te vissen"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("Goud", goud)
	local stok = goud and Color3.fromRGB(255, 200, 40) or Color3.fromRGB(150, 95, 55)
	local handle = onderdeel("Handle", Vector3.new(0.22, 0.22, 0.9), Color3.fromRGB(60, 60, 70), M.Fabric)
	handle.CFrame = CFrame.new()
	handle.Parent = tool
	local stang = onderdeel("Stang", Vector3.new(0.1, 0.1, 3.4), stok, goud and M.Foil or M.Wood)
	vast(tool, handle, stang, CFrame.Angles(math.rad(28), 0, 0) * CFrame.new(0, 0, -2))
	local tip = Instance.new("Attachment")
	tip.Name = "Tip"
	tip.Position = Vector3.new(0, 0, -1.7)
	tip.Parent = stang
	local molen = onderdeel("Molen", Vector3.new(0.25, 0.4, 0.4), goud and Color3.fromRGB(255, 240, 150) or Color3.fromRGB(200, 60, 60), M.Metal, "cil")
	vast(tool, handle, molen, CFrame.new(0.2, -0.1, -0.15))
	-- Grip: de hengel steekt schuin omhoog naar voren
	tool.Grip = CFrame.new(0, -0.1, 0.1)
	return tool
end

local ETEN_MODEL = {
	Ijsje = function(tool, h)
		h.Size, h.Color = Vector3.new(0.35, 0.6, 0.35), Color3.fromRGB(215, 160, 90)
		vast(tool, h, onderdeel("Bol", Vector3.new(0.5, 0.5, 0.5), Color3.fromRGB(255, 150, 190), nil, "bol"), CFrame.new(0, 0.45, 0))
		vast(tool, h, onderdeel("Bol", Vector3.new(0.42, 0.42, 0.42), Color3.fromRGB(150, 230, 200), nil, "bol"), CFrame.new(0, 0.8, 0))
		vast(tool, h, onderdeel("Kers", Vector3.new(0.16, 0.16, 0.16), Color3.fromRGB(220, 30, 40), nil, "bol"), CFrame.new(0, 1.05, 0))
	end,
	Donut = function(tool, h)
		h.Size, h.Color = Vector3.new(0.25, 0.75, 0.75), Color3.fromRGB(220, 170, 100)
		h.Shape = Enum.PartType.Cylinder
		vast(tool, h, onderdeel("Glazuur", Vector3.new(0.08, 0.7, 0.7), Color3.fromRGB(255, 130, 190), nil, "cil"), CFrame.new(0.13, 0, 0))
		vast(tool, h, onderdeel("Gat", Vector3.new(0.3, 0.22, 0.22), Color3.fromRGB(110, 70, 40), nil, "cil"), CFrame.new(0.02, 0, 0))
	end,
	Broodje = function(tool, h)
		h.Size, h.Color = Vector3.new(0.5, 0.35, 0.7), Color3.fromRGB(220, 165, 90)
		vast(tool, h, onderdeel("Bovenkant", Vector3.new(0.5, 0.3, 0.7), Color3.fromRGB(200, 140, 70), nil, "ei"), CFrame.new(0, 0.18, 0))
	end,
	Koffie = function(tool, h)
		h.Size, h.Color = Vector3.new(0.6, 0.4, 0.4), Color3.new(1, 1, 1)
		h.Shape = Enum.PartType.Cylinder
		h.CFrame = CFrame.Angles(0, 0, math.rad(90))
		vast(tool, h, onderdeel("Koffie", Vector3.new(0.05, 0.35, 0.35), Color3.fromRGB(90, 55, 30), nil, "cil"), CFrame.new(0.3, 0, 0))
	end,
	Burger = function(tool, h)
		h.Size, h.Color = Vector3.new(0.6, 0.2, 0.6), Color3.fromRGB(220, 160, 80)
		vast(tool, h, onderdeel("Vlees", Vector3.new(0.62, 0.14, 0.62), Color3.fromRGB(110, 60, 40)), CFrame.new(0, 0.16, 0))
		vast(tool, h, onderdeel("Sla", Vector3.new(0.66, 0.06, 0.66), Color3.fromRGB(100, 200, 70)), CFrame.new(0, 0.26, 0))
		vast(tool, h, onderdeel("Kaas", Vector3.new(0.64, 0.05, 0.64), Color3.fromRGB(255, 210, 50)), CFrame.new(0, 0.3, 0))
		vast(tool, h, onderdeel("Broodje", Vector3.new(0.62, 0.3, 0.62), Color3.fromRGB(225, 165, 80), nil, "ei"), CFrame.new(0, 0.42, 0))
	end,
	Limonade = function(tool, h)
		h.Size, h.Color, h.Material = Vector3.new(0.3, 0.8, 0.3), Color3.fromRGB(120, 220, 90), M.Glass
		h.Transparency = 0.2
		vast(tool, h, onderdeel("Dop", Vector3.new(0.18, 0.15, 0.18), Color3.fromRGB(230, 50, 50)), CFrame.new(0, 0.48, 0))
		vast(tool, h, onderdeel("Rietje", Vector3.new(0.05, 0.5, 0.05), Color3.fromRGB(255, 255, 255)), CFrame.new(0.05, 0.7, 0) * CFrame.Angles(0, 0, math.rad(-15)))
	end,
	Popcorn = function(tool, h)
		h.Size, h.Color = Vector3.new(0.5, 0.6, 0.5), Color3.fromRGB(230, 50, 50)
		vast(tool, h, onderdeel("Streep", Vector3.new(0.52, 0.6, 0.15), Color3.new(1, 1, 1)), CFrame.new())
		for a = 0, 4 do
			vast(tool, h, onderdeel("Pop", Vector3.new(0.2, 0.2, 0.2), Color3.fromRGB(255, 240, 180), nil, "bol"), CFrame.new(math.cos(a * 1.3) * 0.13, 0.35 + (a % 2) * 0.08, math.sin(a * 1.3) * 0.13))
		end
	end,
	Sportdrank = function(tool, h)
		h.Size, h.Color = Vector3.new(0.3, 0.8, 0.3), Color3.fromRGB(60, 140, 255)
		vast(tool, h, onderdeel("Dop", Vector3.new(0.2, 0.2, 0.2), Color3.fromRGB(255, 255, 255)), CFrame.new(0, 0.5, 0))
		vast(tool, h, onderdeel("Etiket", Vector3.new(0.32, 0.3, 0.32), Color3.fromRGB(255, 220, 40)), CFrame.new(0, 0, 0))
	end,
	Appel = function(tool, h)
		h.Size, h.Color, h.Shape = Vector3.new(0.5, 0.5, 0.5), Color3.fromRGB(220, 40, 50), Enum.PartType.Ball
		vast(tool, h, onderdeel("Steel", Vector3.new(0.05, 0.2, 0.05), Color3.fromRGB(100, 70, 40)), CFrame.new(0, 0.3, 0))
		vast(tool, h, onderdeel("Blad", Vector3.new(0.18, 0.05, 0.1), Color3.fromRGB(90, 190, 70)), CFrame.new(0.1, 0.35, 0))
	end,
	Ballon = function(tool, h)
		h.Size, h.Color = Vector3.new(0.2, 0.3, 0.2), Color3.fromRGB(255, 255, 255)
		vast(tool, h, onderdeel("Touwtje", Vector3.new(0.04, 2.4, 0.04), Color3.new(1, 1, 1)), CFrame.new(0, 1.3, 0))
		vast(tool, h, onderdeel("Ballon", Vector3.new(1.3, 1.6, 1.3), Color3.fromRGB(255, 60, 90), M.SmoothPlastic, "ei"), CFrame.new(0, 3.2, 0))
	end,
}

-- Tijdelijke krachten (sneller, hoger, zweven) ----------------------------------------
local tokens: { [Player]: { [string]: number } } = {}

local function effect(player: Player, item)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not root or hum.Health <= 0 then
		return
	end
	local t = tokens[player] or {}
	tokens[player] = t
	local function zet(soort: string, aan: () -> (), uit: () -> ())
		t[soort] = (t[soort] or 0) + 1
		local mijn = t[soort]
		aan()
		task.delay(item.sec or 20, function()
			if t[soort] == mijn and char.Parent then
				uit()
			end
		end)
	end
	if item.snel then
		zet("snel", function()
			hum.WalkSpeed = item.snel
			local oud = root:FindFirstChild("SnelGlitter")
			if not oud then
				local s = Instance.new("Sparkles")
				s.Name = "SnelGlitter"
				s.SparkleColor = Color3.fromRGB(255, 230, 80)
				s.Parent = root
			end
		end, function()
			hum.WalkSpeed = BASIS_SNEL
			local s = root:FindFirstChild("SnelGlitter")
			if s then
				s:Destroy()
			end
		end)
	end
	if item.sprong then
		zet("sprong", function()
			hum.UseJumpPower = false
			hum.JumpHeight = item.sprong
		end, function()
			hum.JumpHeight = BASIS_SPRONG
		end)
	end
	if item.zweef then
		zet("zweef", function()
			local oud = root:FindFirstChild("Zweven")
			if oud then
				oud:Destroy()
			end
			local att = root:FindFirstChild("ZweefPunt") or Instance.new("Attachment")
			att.Name = "ZweefPunt"
			att.Parent = root
			local kracht = Instance.new("VectorForce")
			kracht.Name = "Zweven"
			kracht.Attachment0 = att
			kracht.RelativeTo = Enum.ActuatorRelativeTo.World
			kracht.ApplyAtCenterOfMass = true
			kracht.Force = Vector3.new(0, root.AssemblyMass * workspace.Gravity * 0.72, 0)
			kracht.Parent = root
			-- Een ballon boven je hoofd
			local ballon = Instance.new("Part")
			ballon.Name = "ZweefBallon"
			ballon.Shape = Enum.PartType.Ball
			ballon.Size = Vector3.new(1.6, 1.6, 1.6)
			ballon.Color = Color3.fromRGB(255, 60, 90)
			ballon.CanCollide = false
			ballon.Massless = true
			ballon.CFrame = root.CFrame * CFrame.new(0.6, 3.6, 0)
			local w = Instance.new("WeldConstraint")
			w.Part0 = root
			w.Part1 = ballon
			w.Parent = ballon
			ballon.Parent = char
		end, function()
			for _, naam in { "Zweven", "ZweefPunt" } do
				local x = root:FindFirstChild(naam)
				if x then
					x:Destroy()
				end
			end
			local b = char:FindFirstChild("ZweefBallon")
			if b then
				b:Destroy()
			end
		end)
	end
end

local function geefEten(player: Player, id: string)
	local item = Uitjes.Items[id]
	local bouw = ETEN_MODEL[id]
	if not item or not bouw then
		return
	end
	local tool = Instance.new("Tool")
	tool.Name = item.naam
	tool.ToolTip = "Klik om te " .. (item.eten and "eten" or "gebruiken") .. ": " .. item.tekst
	tool.CanBeDropped = false
	local h = onderdeel("Handle", Vector3.new(0.4, 0.4, 0.4), Color3.new(1, 1, 1))
	h.Parent = tool
	bouw(tool, h)
	tool.Grip = CFrame.new(0, -0.1, 0)
	local op = false
	tool.Activated:Connect(function()
		if op then
			return
		end
		op = true
		effect(player, item)
		bericht(player, (item.eten and "Mmm, " or "Wiii, ") .. string.lower(item.naam) .. "! " .. item.tekst)
		task.wait(0.3)
		tool:Destroy()
	end)
	tool.Parent = player:FindFirstChildOfClass("Backpack")
end

-- Hoeveel eten heb je al bij je? (zodat je rugzak niet overloopt)
local function aantalEten(player: Player): number
	local n = 0
	for _, plek in { player:FindFirstChildOfClass("Backpack"), player.Character } do
		if plek then
			for _, t in plek:GetChildren() do
				if t:IsA("Tool") and t.Name ~= "Hengel" then
					n += 1
				end
			end
		end
	end
	return n
end

-- Geef de speler een hengel (en zet er een in StarterGear, zodat je hem na doodgaan nog hebt)
local function geefHengel(player: Player)
	local d = data[player]
	local goud = d and d.goud or false
	for _, plek in { player:FindFirstChildOfClass("Backpack"), player.Character, player:FindFirstChild("StarterGear") } do
		if plek then
			for _, t in plek:GetChildren() do
				if t:IsA("Tool") and t.Name == "Hengel" then
					t:Destroy()
				end
			end
		end
	end
	local gear = player:FindFirstChild("StarterGear")
	if gear then
		maakHengel(goud).Parent = gear
	end
	local bp = player:FindFirstChildOfClass("Backpack")
	if bp then
		maakHengel(goud).Parent = bp
	end
end

local function heeftHengel(player: Player): boolean
	for _, plek in { player:FindFirstChildOfClass("Backpack"), player.Character } do
		if plek and plek:FindFirstChild("Hengel") then
			return true
		end
	end
	return false
end

-- De visplek bouwen ---------------------------------------------------------------------
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local HOUT = rgb(170, 120, 75)
local HOUT_DONKER = rgb(120, 80, 50)

local function P(parent: Instance, naam: string, size: Vector3, cf: CFrame, kleur: Color3, mat: Enum.Material?, vorm: string?, botst: boolean?): Part
	local p = Instance.new("Part")
	p.Name = naam
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = kleur
	p.Material = mat or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = botst ~= false
	p.CanTouch = false
	if vorm == "cil" then
		p.Shape = Enum.PartType.Cylinder
	elseif vorm == "bol" then
		p.Shape = Enum.PartType.Ball
	end
	p.Parent = parent
	return p
end

-- Staande paal: cf = onderkant
local function paal(parent: Instance, cf: CFrame, hoog: number, dik: number, kleur: Color3, mat: Enum.Material?)
	return P(parent, "Paal", Vector3.new(hoog, dik, dik), cf * CFrame.new(0, hoog / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), kleur, mat or M.Wood, "cil")
end

local function bordTekst(part: BasePart, tekst: string, kleur: Color3, achter: boolean?)
	for _, face in achter and { Enum.NormalId.Front, Enum.NormalId.Back } or { Enum.NormalId.Front } do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 40
		sg.LightInfluence = 0.3
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Text = tekst
		l.TextScaled = true
		l.Font = Enum.Font.FredokaOne
		l.TextColor3 = kleur
		l.TextStrokeTransparency = 0
		l.TextStrokeColor3 = rgb(40, 40, 90)
		l.Parent = sg
		sg.Parent = part
	end
end

local function prompt(part: BasePart, actie: string, object: string, afstand: number?): ProximityPrompt
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = actie
	pp.ObjectText = object
	pp.HoldDuration = 0
	pp.MaxActivationDistance = afstand or 8
	pp.RequiresLineOfSight = false
	pp.Parent = part
	return pp
end

local function verkoop(player: Player)
	local d = data[player]
	if not d then
		return
	end
	if #d.emmer == 0 then
		bericht(player, "Je emmer is leeg. Vang eerst een paar vissen!", false)
		return
	end
	local som, n = 0, #d.emmer
	for _, v in d.emmer do
		som += v.waarde
	end
	d.emmer = {}
	d.vuil = true
	api.munten(player, som)
	bericht(player, "Je verkocht " .. n .. (n == 1 and " vis" or " vissen") .. " voor " .. som .. " munten!")
	infoEv:FireClient(player, { verkocht = som })
	info(player)
end

local function bouwVisplek(i: number, j: number, parent: Instance)
	local v = Uitjes.Visplek(i, j)
	local model = Instance.new("Model")
	model.Name = "Visplek"
	local cf = v.cf -- begin van de steiger, -Z = het meer in
	local DEK = 0.55 -- midden van de planken
	local lengte = 1.5 + v.loop
	-- Looppad
	local n = math.floor(lengte / 0.85)
	for a = 0, n - 1 do
		local kleur = a % 3 == 0 and HOUT_DONKER or HOUT
		P(model, "Plank", Vector3.new(4, 0.3, 0.75), cf * CFrame.new(0, DEK, -(a + 0.5) * lengte / n), kleur, M.WoodPlanks)
	end
	P(model, "Balk", Vector3.new(0.4, 0.3, lengte), cf * CFrame.new(-1.8, DEK - 0.3, -lengte / 2), HOUT_DONKER, M.Wood)
	P(model, "Balk", Vector3.new(0.4, 0.3, lengte), cf * CFrame.new(1.8, DEK - 0.3, -lengte / 2), HOUT_DONKER, M.Wood)
	for z = 3, lengte, 4 do
		for _, x in { -1.9, 1.9 } do
			paal(model, cf * CFrame.new(x, -9, -z), 11.2, 0.45, HOUT_DONKER)
		end
	end
	-- Touwen langs het looppad
	for _, x in { -1.9, 1.9 } do
		P(model, "Touw", Vector3.new(lengte - 2, 0.12, 0.12), cf * CFrame.new(x, 1.9, -(lengte + 2) / 2) * CFrame.Angles(0, math.rad(90), 0), rgb(230, 215, 170), M.Fabric, "cil", false)
	end
	-- Platform
	local pf = v.platform
	local PD, PB = v.PD, v.PB
	for a = 0, math.floor(PD / 0.85) - 1 do
		local kleur = a % 3 == 1 and HOUT_DONKER or HOUT
		P(model, "Plank", Vector3.new(PB, 0.3, 0.8), pf * CFrame.new(0, DEK, PD / 2 - (a + 0.5) * 0.85), kleur, M.WoodPlanks)
	end
	for _, x in { -PB / 2 + 0.3, 0, PB / 2 - 0.3 } do
		for _, z in { -PD / 2 + 0.3, 0, PD / 2 - 0.3 } do
			paal(model, pf * CFrame.new(x, -9, z), 9.6 + (math.abs(x) > 1 and 1.6 or 0), 0.5, HOUT_DONKER)
		end
	end
	-- Reling aan de zijkanten, voor een lage rand zodat je eroverheen kunt vissen
	for _, x in { -PB / 2 + 0.3, PB / 2 - 0.3 } do
		P(model, "Reling", Vector3.new(0.25, 0.25, PD), pf * CFrame.new(x, 2.1, 0), HOUT, M.Wood)
	end
	P(model, "Rand", Vector3.new(PB, 0.35, 0.35), pf * CFrame.new(0, 0.85, -PD / 2 + 0.2), HOUT_DONKER, M.Wood)
	-- Bankje voorin, met uitzicht over het meer
	local bank = pf * CFrame.new(3.5, DEK + 0.15, -PD / 2 + 2.2)
	P(model, "Zitting", Vector3.new(3.2, 0.25, 0.9), bank * CFrame.new(0, 0.75, 0), rgb(70, 140, 210), M.Wood)
	P(model, "Leuning", Vector3.new(3.2, 0.8, 0.2), bank * CFrame.new(0, 1.3, 0.45), rgb(70, 140, 210), M.Wood)
	for _, x in { -1.3, 1.3 } do
		P(model, "Poot", Vector3.new(0.25, 0.75, 0.8), bank * CFrame.new(x, 0.37, 0), HOUT_DONKER, M.Wood)
	end
	-- Lantaarns
	for _, x in { -PB / 2 + 0.3, PB / 2 - 0.3 } do
		local voet = pf * CFrame.new(x, DEK + 0.15, -PD / 2 + 0.3)
		paal(model, voet, 4.2, 0.3, rgb(50, 50, 60), M.Metal)
		local lamp = P(model, "Lamp", Vector3.new(0.7, 0.7, 0.7), voet * CFrame.new(0, 4.4, 0), rgb(255, 230, 150), M.Neon, "bol", false)
		local licht = Instance.new("PointLight")
		licht.Range = 14
		licht.Brightness = 1.2
		licht.Color = rgb(255, 220, 150)
		licht.Parent = lamp
		CollectionService:AddTag(lamp, "NachtLicht")
	end
	-- Reddingsboei aan een paal
	local boei = pf * CFrame.new(PB / 2 - 0.1, 1.9, 1.5)
	for a = 0, 7 do
		local h = a / 8 * math.pi * 2
		P(model, "Boei", Vector3.new(0.32, 0.55, 0.32), boei * CFrame.Angles(h, 0, 0) * CFrame.new(0, 0.55, 0), a % 2 == 0 and rgb(230, 50, 50) or rgb(255, 255, 255), M.SmoothPlastic, nil, false)
	end

	-- Viskraam links achter op het platform
	local kraam = pf * CFrame.new(-PB / 2 + 3, DEK + 0.15, PD / 2 - 2.2) * CFrame.Angles(0, math.rad(180), 0)
	local toonbank = P(model, "Toonbank", Vector3.new(4.6, 1.6, 1.3), kraam * CFrame.new(0, 0.8, 0), rgb(60, 130, 210), M.Wood)
	P(model, "Blad", Vector3.new(4.8, 0.2, 1.5), kraam * CFrame.new(0, 1.7, 0), rgb(240, 240, 245), M.SmoothPlastic)
	P(model, "IJs", Vector3.new(3.6, 0.15, 1.0), kraam * CFrame.new(0, 1.85, 0), rgb(220, 245, 255), M.Ice, nil, false)
	for a, id in { "Zonnebaars", "Forel", "Bliek" } do
		local vis = Uitjes.MaakVis(id, 1.1)
		vis:PivotTo(kraam * CFrame.new(-1.3 + (a - 1) * 1.3, 2.05, 0) * CFrame.Angles(math.rad(90), 0, math.rad(15 * a)))
		vis.Parent = model
	end
	for _, x in { -2.2, 2.2 } do
		for _, z in { -0.6, 1.6 } do
			paal(model, kraam * CFrame.new(x, 0, z), 4, 0.22, rgb(255, 255, 255), M.SmoothPlastic)
		end
	end
	for a = 0, 5 do
		P(model, "Luifel", Vector3.new(0.8, 0.2, 2.8), kraam * CFrame.new(-2 + a * 0.8, 4.1, 0.5) * CFrame.Angles(math.rad(-12), 0, 0), a % 2 == 0 and rgb(60, 130, 230) or rgb(255, 255, 255), M.Fabric, nil, false)
	end
	local bord = P(model, "Bord", Vector3.new(4.4, 1.1, 0.2), kraam * CFrame.new(0, 4.9, -0.7), rgb(255, 217, 15), M.SmoothPlastic, nil, false)
	-- het bord kijkt naar de speler (de voorkant van de kraam)
	bord.CFrame = bord.CFrame * CFrame.Angles(0, math.rad(180), 0)
	bordTekst(bord, "VERSE VIS", rgb(40, 90, 200), true)
	local bordVis = Uitjes.MaakVis("Koning", 2.2)
	bordVis:PivotTo(kraam * CFrame.new(0, 6.1, -0.7) * CFrame.Angles(0, math.rad(90), 0))
	bordVis.Parent = model
	Uitjes.MaakPoppetje(kraam * CFrame.new(0, 0, 1.4) * CFrame.Angles(0, math.rad(180), 0), {
		naam = "Visboer Bert",
		shirt = rgb(240, 240, 240),
		broek = rgb(70, 110, 70),
		schort = rgb(60, 130, 210),
		hoed = "visser",
	}, model)
	local pp = prompt(toonbank, "Verkoop je vissen", "Viskraam")
	pp.Triggered:Connect(verkoop)

	-- Hengelrek rechts achter
	local rek = pf * CFrame.new(PB / 2 - 2.2, DEK + 0.15, PD / 2 - 1.2) * CFrame.Angles(0, math.rad(180), 0)
	local rekBalk = P(model, "Rek", Vector3.new(3, 0.3, 0.4), rek * CFrame.new(0, 1.4, 0.2), HOUT_DONKER, M.Wood)
	P(model, "Rek", Vector3.new(3, 0.3, 0.6), rek * CFrame.new(0, 0.15, 0.2), HOUT_DONKER, M.Wood)
	for a = -1, 1 do
		P(model, "Hengel", Vector3.new(0.12, 3.6, 0.12), rek * CFrame.new(a * 0.9, 1.8, 0.1) * CFrame.Angles(math.rad(-8), 0, 0), HOUT, M.Wood, nil, false)
		P(model, "Molen", Vector3.new(0.2, 0.35, 0.35), rek * CFrame.new(a * 0.9 + 0.12, 0.9, 0), rgb(200, 60, 60), M.Metal, "cil", false)
	end
	local rekBord = P(model, "Bord", Vector3.new(3, 0.8, 0.15), rek * CFrame.new(0, 2.4, 0.35), rgb(255, 255, 255), M.SmoothPlastic, nil, false)
	rekBord.CFrame = rekBord.CFrame * CFrame.Angles(0, math.rad(180), 0)
	bordTekst(rekBord, "HENGELS GRATIS!", rgb(220, 60, 60), true)
	local rp = prompt(rekBalk, "Pak een hengel", "Hengelrek")
	rp.Triggered:Connect(function(player)
		if heeftHengel(player) then
			bericht(player, "Je hebt al een hengel! Pak hem onderin (toets 1) en klik op het water.")
		else
			geefHengel(player)
			bericht(player, "Je hebt een hengel! Pak hem (toets 1) en klik op het water om te vissen.")
		end
	end)

	-- Poort met "VISPLEK" bij het begin van de steiger
	for _, x in { -2.3, 2.3 } do
		paal(model, cf * CFrame.new(x, -1, -0.5), 6.6, 0.55, HOUT_DONKER)
	end
	local poort = P(model, "Poortbord", Vector3.new(5.6, 1.3, 0.3), cf * CFrame.new(0, 5.1, -0.5), rgb(60, 130, 230), M.Wood, nil, false)
	-- voorkant naar de stad (de +Z kant van cf)
	poort.CFrame = poort.CFrame * CFrame.Angles(0, math.rad(180), 0)
	bordTekst(poort, "VISPLEK", rgb(255, 217, 15), true)
	local poortVis = Uitjes.MaakVis("Goudkarper", 2.4)
	poortVis:PivotTo(cf * CFrame.new(0, 6.6, -0.5) * CFrame.Angles(0, math.rad(90), math.rad(10)))
	poortVis.Parent = model

	model.Parent = parent

	-- Het bootje van het landschap niet tegen de steiger aan laten liggen
	local dal = parent:FindFirstChild("Dal_" .. i .. "_" .. j)
	local boot = dal and dal:FindFirstChild("Bootje")
	if boot and boot:IsA("Model") then
		local p = boot:GetPivot().Position
		local mid = pf.Position
		if Vector3.new(p.X - mid.X, 0, p.Z - mid.Z).Magnitude < 16 then
			local naar = p + v.richting * 16
			if Landschap.Soort(math.floor(naar.X / Config.CellSize), math.floor(naar.Z / Config.CellSize)) == "water" then
				boot:PivotTo(boot:GetPivot() + v.richting * 16)
			end
		end
	end
end

-- De ziplijntoren bouwen ----------------------------------------------------------------
local function bouwZiplijn(i: number, j: number, parent: Instance)
	local z = Uitjes.Ziplijn(i, j)
	local model = Instance.new("Model")
	model.Name = "Ziplijn"
	local naar = Vector3.new(z.eind.X - z.voet.X, 0, z.eind.Z - z.voet.Z).Unit
	local cf = CFrame.lookAt(z.voet, z.voet + naar) -- -Z = naar het meer
	local H = z.hoog
	local B = 6 -- breedte van de toren
	local onder = -6
	for _, x in { -B / 2, B / 2 } do
		for _, zz in { -B / 2, B / 2 } do
			paal(model, cf * CFrame.new(x, onder, zz), H - onder + 0.2, 0.6, HOUT_DONKER)
		end
	end
	-- kruisbalken
	for y = 3, H - 2, 5 do
		for _, kant in { -1, 1 } do
			P(model, "Balk", Vector3.new(B, 0.35, 0.35), cf * CFrame.new(0, y, kant * B / 2), HOUT, M.Wood)
			P(model, "Balk", Vector3.new(0.35, 0.35, B), cf * CFrame.new(kant * B / 2, y + 1.5, 0), HOUT, M.Wood)
		end
	end
	-- vloer bovenin
	P(model, "Vloer", Vector3.new(B + 0.6, 0.4, B + 0.6), cf * CFrame.new(0, H, 0), HOUT, M.WoodPlanks)
	-- leuning aan 3 kanten (de kant naar het meer is open)
	for _, kant in { -1, 1 } do
		P(model, "Leuning", Vector3.new(0.3, 1.6, B + 0.6), cf * CFrame.new(kant * (B / 2 + 0.15), H + 1, 0), rgb(230, 70, 60), M.Wood)
	end
	P(model, "Leuning", Vector3.new(B - 2.2, 1.6, 0.3), cf * CFrame.new(-1.6, H + 1, B / 2 + 0.15), rgb(230, 70, 60), M.Wood)
	-- ladder aan de achterkant (TrussPart = klimmen)
	local ladderH = math.floor((H - onder + 2) / 2) * 2
	local ladder = Instance.new("TrussPart")
	ladder.Name = "Ladder"
	ladder.Anchored = true
	ladder.Size = Vector3.new(2, ladderH, 2)
	ladder.CFrame = cf * CFrame.new(B / 2 - 1.6, H + 1.5 - ladderH / 2, B / 2 + 1.1)
	ladder.Color = rgb(255, 200, 60)
	ladder.Parent = model
	-- dak met vlag
	for _, x in { -B / 2, B / 2 } do
		paal(model, cf * CFrame.new(x, H, B / 2), 4.5, 0.4, HOUT_DONKER)
	end
	P(model, "Dak", Vector3.new(B + 1, 0.3, 3), cf * CFrame.new(0, H + 4.6, B / 2 - 1) * CFrame.Angles(math.rad(10), 0, 0), rgb(230, 70, 60), M.Wood)
	paal(model, cf * CFrame.new(-B / 2, H + 4.6, B / 2), 4, 0.15, rgb(240, 240, 240), M.Metal)
	P(model, "Vlag", Vector3.new(0.1, 1.2, 2), cf * CFrame.new(-B / 2, H + 7.8, B / 2 - 1.05), rgb(255, 217, 15), M.Fabric, nil, false)
	-- startpunt (de client maakt hier de knop "Ziplijn!")
	local start = P(model, "ZipStart", Vector3.new(3, 0.2, 2), cf * CFrame.new(0, H + 0.3, -B / 2 + 1.2), rgb(80, 200, 90), M.SmoothPlastic, nil, false)
	start:SetAttribute("I", i)
	start:SetAttribute("J", j)
	CollectionService:AddTag(start, "ZipStart")
	-- kabel van de toren naar de paal in het meer
	local a = (cf * CFrame.new(0, H + 5.2, -B / 2)).Position
	local b = z.eind + Vector3.new(0, 1.5, 0)
	start:SetAttribute("KabelA", a)
	start:SetAttribute("KabelB", b)
	for _, x in { -1.2, 1.2 } do
		paal(model, cf * CFrame.new(x, H, -B / 2), 5.4, 0.35, rgb(60, 60, 70), M.Metal)
	end
	P(model, "Kabelbalk", Vector3.new(2.8, 0.35, 0.35), cf * CFrame.new(0, H + 5.2, -B / 2), rgb(60, 60, 70), M.Metal)
	local lengte = (b - a).Magnitude
	P(model, "Kabel", Vector3.new(lengte, 0.12, 0.12), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), rgb(40, 40, 45), M.Metal, "cil", false)
	-- paal in het water
	paal(model, CFrame.new(z.eind.X, -9, z.eind.Z), z.eind.Y + 11, 0.6, rgb(60, 60, 70), M.Metal)
	P(model, "Boei", Vector3.new(1.4, 1.4, 1.4), CFrame.new(z.eind.X, Landschap.WaterY + 0.2, z.eind.Z), rgb(255, 120, 30), M.SmoothPlastic, "bol", false)
	-- bord onderaan
	local bordVoet = cf * CFrame.new(B / 2 - 1.6, 0, B / 2 + 3.4)
	paal(model, bordVoet * CFrame.new(-1.2, -1, 0), 4.6, 0.3, HOUT_DONKER)
	paal(model, bordVoet * CFrame.new(1.2, -1, 0), 4.6, 0.3, HOUT_DONKER)
	local bord = P(model, "Bord", Vector3.new(3.4, 1.4, 0.2), bordVoet * CFrame.new(0, 2.8, 0), rgb(255, 217, 15), M.Wood, nil, false)
	bordTekst(bord, "ZIPLIJN!\nKlim de ladder op", rgb(220, 60, 60), true)
	model.Parent = parent
end

function Pret.Dal(i: number, j: number, parent: Instance)
	local ok, err = pcall(bouwVisplek, i, j, parent)
	if not ok then
		warn("Visplek bouwen mislukt:", err)
	end
	ok, err = pcall(bouwZiplijn, i, j, parent)
	if not ok then
		warn("Ziplijn bouwen mislukt:", err)
	end
end

-- Vissen ---------------------------------------------------------------------------------
local rng = Random.new()

local function rootVan(player: Player): BasePart?
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

werpFn.OnServerInvoke = function(player: Player, doel: any)
	local d = data[player]
	local root = rootVan(player)
	if not d or not root or typeof(doel) ~= "Vector3" then
		return false, "Even wachten..."
	end
	if (Vector3.new(doel.X, root.Position.Y, doel.Z) - root.Position).Magnitude > Uitjes.WerpAfstand + 8 then
		return false, "Dat is te ver weg!"
	end
	local CS = Config.CellSize
	local gx, gz = math.floor(doel.X / CS), math.floor(doel.Z / CS)
	if Landschap.Soort(gx, gz) ~= "water" then
		return false, "Gooi je lijn in het water!"
	end
	local geluk = 0
	local i, j = Uitjes.DalVan(doel)
	local plek = Uitjes.Visplek(i, j)
	local bijPlek = (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(plek.platform.X, 0, plek.platform.Z)).Magnitude < 30
	if bijPlek then
		geluk += 1
	end
	local aas = d.aas > 0
	if aas then
		d.aas -= 1
		d.vuil = true
		geluk += 1
	end
	if d.goud then
		geluk += 1
	end
	local water = Landschap.IsMeer(gx, gz) and "meer" or "rivier"
	local vis = Uitjes.KiesVis(geluk, water, Uitjes.IsNacht(Lighting.ClockTime), function()
		return rng:NextNumber()
	end)
	local kg = math.floor(rng:NextNumber(vis.kg[1], vis.kg[2]) * 10 + 0.5) / 10
	local beet = rng:NextNumber(2.5, 7) * (aas and 0.6 or 1)
	local id = (d.cast and d.cast.id or 0) + 1
	d.cast = { id = id, t0 = os.clock(), beet = beet, vis = vis, kg = kg }
	if aas then
		info(player)
	end
	return true, id, beet, vis.moeite, bijPlek, aas
end

mislukt.OnServerEvent:Connect(function(player: Player)
	local d = data[player]
	if d then
		d.cast = nil
	end
end)

vangstFn.OnServerInvoke = function(player: Player, id: any)
	local d = data[player]
	if not d or not d.cast or d.cast.id ~= id then
		return false
	end
	local c = d.cast
	d.cast = nil
	local verstreken = os.clock() - c.t0
	if verstreken < c.beet + 0.8 or verstreken > c.beet + 90 then
		return false
	end
	local vis = c.vis
	local res = { id = vis.id, kg = c.kg, waarde = Uitjes.Waarde(vis, c.kg), nieuw = false, record = false }
	if vis.schat then
		local munten = rng:NextInteger(25, 90)
		res.waarde = munten
		api.munten(player, munten)
	elseif #d.emmer >= Uitjes.EmmerMax then
		res.vol = true
	else
		table.insert(d.emmer, { id = vis.id, kg = c.kg, waarde = res.waarde })
	end
	local b = d.boek[vis.id]
	if not b then
		res.nieuw = true
		d.boek[vis.id] = { n = 1, kg = c.kg }
	else
		b.n += 1
		if c.kg > b.kg then
			b.kg = c.kg
			res.record = not vis.rommel and not vis.schat
		end
	end
	d.vuil = true
	info(player)
	return true, res
end

-- Sterren ----------------------------------------------------------------------------------
sterFn.OnServerInvoke = function(player: Player, i: any, j: any, n: any)
	local d = data[player]
	local root = rootVan(player)
	if not d or not root or type(i) ~= "number" or type(j) ~= "number" or type(n) ~= "number" then
		return false
	end
	if i ~= math.floor(i) or j ~= math.floor(j) or math.abs(i) > 50 or math.abs(j) > 50 then
		return false
	end
	local lijst = Uitjes.Sterren(i, j)
	local ster = lijst[n]
	if not ster or (ster.pos - root.Position).Magnitude > 12 then
		return false
	end
	local key = i .. "," .. j .. "," .. n
	local nu = os.time()
	if d.sterren[key] and nu - d.sterren[key] < Uitjes.SterWacht then
		return false
	end
	d.sterren[key] = nu
	d.vuil = true
	api.munten(player, ster.waarde)
	-- Allemaal gevonden?
	local gevonden = 0
	for m = 1, #lijst do
		local t = d.sterren[i .. "," .. j .. "," .. m]
		if t and nu - t < Uitjes.SterWacht then
			gevonden += 1
		end
	end
	local bonus = 0
	local dk = i .. "," .. j
	if gevonden == #lijst and (not d.bonus[dk] or nu - d.bonus[dk] > 3600) then
		d.bonus[dk] = nu
		bonus = Uitjes.SterBonus
		api.munten(player, bonus)
	end
	info(player)
	return true, ster.waarde, gevonden, #lijst, bonus
end

-- Winkelen -----------------------------------------------------------------------------
koopFn.OnServerInvoke = function(player: Player, id: any)
	local d = data[player]
	local item = type(id) == "string" and Uitjes.Items[id]
	if not d or not item or item.prijs <= 0 then
		return false, "Dat kun je hier niet kopen"
	end
	if id == "GoudenHengel" and d.goud then
		return false, "Je hebt al een gouden hengel!"
	end
	if ETEN_MODEL[id] and aantalEten(player) >= 6 then
		return false, "Je rugzak zit vol. Eet eerst iets op!"
	end
	if not api.munten(player, -item.prijs) then
		return false, "Je hebt niet genoeg munten"
	end
	if id == "Aas" then
		d.aas += 10
		d.vuil = true
		info(player)
		return true, "Je hebt 10 visaas! Vissen bijten nu sneller."
	elseif id == "GoudenHengel" then
		d.goud = true
		d.vuil = true
		geefHengel(player)
		info(player)
		return true, "Je hebt een gouden hengel! Zeldzame vissen, wij komen eraan!"
	end
	geefEten(player, id)
	return true, "Gekocht: " .. item.naam .. "! Pak het onderin (je rugzak) en klik om te " .. (item.eten and "eten." or "gebruiken.")
end

snackFn.OnServerInvoke = function(player: Player)
	local d = data[player]
	if not d then
		return false, ""
	end
	if os.clock() - d.snack < 30 then
		return false, "De koelkast is even leeg. Probeer het straks nog eens!"
	end
	if aantalEten(player) >= 6 then
		return false, "Je rugzak zit vol. Eet eerst iets op!"
	end
	d.snack = os.clock()
	geefEten(player, "Appel")
	return true, "Je pakte een appel uit de koelkast!"
end

-- Spelers ----------------------------------------------------------------------------------
local function erbij(player: Player)
	local d: Data = {
		emmer = {},
		boek = {},
		aas = 0,
		goud = false,
		sterren = {},
		bonus = {},
		snack = -100,
		cast = nil,
		laden = store == nil,
		vuil = false,
	}
	data[player] = d
	if store then
		local ok, opgeslagen = pcall(function()
			return store:GetAsync(tostring(player.UserId))
		end)
		if ok then
			d.laden = true
			if type(opgeslagen) == "table" then
				if type(opgeslagen.emmer) == "table" then
					for _, v in opgeslagen.emmer do
						if type(v) == "table" and Uitjes.ById[v.id] and type(v.kg) == "number" and type(v.waarde) == "number" and #d.emmer < Uitjes.EmmerMax then
							table.insert(d.emmer, { id = v.id, kg = v.kg, waarde = v.waarde })
						end
					end
				end
				if type(opgeslagen.boek) == "table" then
					for id, b in opgeslagen.boek do
						if Uitjes.ById[id] and type(b) == "table" and type(b.n) == "number" and type(b.kg) == "number" then
							d.boek[id] = { n = b.n, kg = b.kg }
						end
					end
				end
				d.aas = type(opgeslagen.aas) == "number" and math.clamp(math.floor(opgeslagen.aas), 0, 9999) or 0
				d.goud = opgeslagen.goud == true
				if type(opgeslagen.sterren) == "table" then
					for k, t in opgeslagen.sterren do
						if type(k) == "string" and type(t) == "number" then
							d.sterren[k] = t
						end
					end
				end
			end
		end
	end
	if not player.Parent then
		return
	end
	-- Wie al een hengel had (gouden of gewone), krijgt hem meteen weer
	if d.goud or next(d.boek) then
		geefHengel(player)
	end
	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		info(player)
	end)
	info(player)
end

function Pret.Start(a)
	api = a
	Players.PlayerAdded:Connect(erbij)
	for _, p in Players:GetPlayers() do
		task.spawn(erbij, p)
	end
	Players.PlayerRemoving:Connect(function(player)
		opslaan(player)
		data[player] = nil
		tokens[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(60)
			for p in data do
				opslaan(p)
			end
		end
	end)
	game:BindToClose(function()
		for p in data do
			opslaan(p)
		end
	end)
end

return Pret
