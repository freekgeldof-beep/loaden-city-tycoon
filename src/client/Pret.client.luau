-- Pret (client): vissen met het vang-spelletje, het visboek, gouden sterren zoeken en de ziplijn.
-- De server (ServerScriptService.Pret) beslist welke vis je vangt en geeft de munten.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ContextActionService = game:GetService("ContextActionService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Landschap = require(Shared:WaitForChild("Landschap"))
local Uitjes = require(Shared:WaitForChild("Uitjes"))
local Geluid = require(Shared:WaitForChild("Geluid"))
local R = ReplicatedStorage:WaitForChild("PretRemotes")

local player = Players.LocalPlayer
local CS = Config.CellSize
local INK = Color3.fromRGB(40, 40, 90)
local GEEL = Color3.fromRGB(255, 217, 15)
local WIT = Color3.new(1, 1, 1)

local function speel(naam: string, opties: any?)
	pcall(Geluid.Speel, naam, opties)
end

-- Plons (geluid uit Roblox zelf)
local function plons(plek: Instance?)
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/impact_water.mp3"
	s.Volume = 0.7
	s.PlaybackSpeed = 1 + math.random() * 0.2
	pcall(function()
		s.SoundGroup = Geluid.Groep()
	end)
	s.Parent = plek or workspace
	s:Play()
	Debris:AddItem(s, 3)
end

local data = { emmer = {}, boek = {}, aas = 0, goud = false, sterren = {} }

-- UI -------------------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "PretUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
-- Sibling: kinderen tekenen altijd boven hun ouder (anders was het Visboek leeg)
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function hoek(g: GuiObject, r: number, rand: boolean?)
	Instance.new("UICorner", g).CornerRadius = UDim.new(0, r)
	if rand ~= false then
		local s = Instance.new("UIStroke")
		s.Thickness = 3
		s.Color = INK
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = g
	end
end

local function tekst(parent: Instance, t: string, size: number, kleur: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.Text = t
	l.TextSize = size
	l.TextColor3 = kleur or INK
	l.TextWrapped = true
	l.Parent = parent
	return l
end

local function knop(parent: Instance, t: string, kleur: Color3): TextButton
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = kleur
	b.Font = Enum.Font.FredokaOne
	b.TextColor3 = WIT
	b.TextSize = 16
	b.Text = t
	b.AutoButtonColor = true
	b.Parent = parent
	hoek(b, 10)
	return b
end

-- Melding midden boven in beeld
local melding = tekst(gui, "", 22, WIT)
melding.Size = UDim2.new(0.8, 0, 0, 34)
melding.Position = UDim2.new(0.1, 0, 0, 58)
melding.TextStrokeTransparency = 0
melding.TextStrokeColor3 = INK
melding.TextTransparency = 1
melding.TextStrokeTransparency = 1
local meldToken = 0
local function meld(t: string, goed: boolean?)
	meldToken += 1
	local mijn = meldToken
	melding.Text = t
	melding.TextColor3 = goed == false and Color3.fromRGB(255, 150, 150) or Color3.fromRGB(255, 245, 160)
	melding.TextTransparency = 0
	melding.TextStrokeTransparency = 0
	task.delay(3.2, function()
		if mijn == meldToken then
			TweenService:Create(melding, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end
R:WaitForChild("Bericht").OnClientEvent:Connect(function(t: string, goed: boolean)
	meld(t, goed)
	if goed == false then
		speel("fout")
	end
end)

-- Klein paneel links: emmer, visboek, sterren
local paneel = Instance.new("Frame")
paneel.Name = "PretPaneel"
paneel.BackgroundColor3 = Color3.fromRGB(120, 200, 255)
paneel.Size = UDim2.fromOffset(190, 84)
-- Links, onder het chatvenster van Roblox (dat is ongeveer 312 px hoog vanaf boven), boven het bouwmenu
paneel.Position = UDim2.fromOffset(12, 330)
paneel.Parent = gui
hoek(paneel, 12)
local emmerLabel = tekst(paneel, "", 15)
emmerLabel.Size = UDim2.new(1, -16, 0, 20)
emmerLabel.Position = UDim2.fromOffset(10, 6)
emmerLabel.TextXAlignment = Enum.TextXAlignment.Left
local sterLabel = tekst(paneel, "", 15)
sterLabel.Size = UDim2.new(1, -16, 0, 20)
sterLabel.Position = UDim2.fromOffset(10, 27)
sterLabel.TextXAlignment = Enum.TextXAlignment.Left
local boekKnop = knop(paneel, "Visboek", Color3.fromRGB(60, 130, 230))
boekKnop.Size = UDim2.new(1, -16, 0, 26)
boekKnop.Position = UDim2.fromOffset(8, 51)
boekKnop.TextSize = 15

local alleVissen = {}
for _, v in Uitjes.Vissen do
	table.insert(alleVissen, v)
end
for _, v in Uitjes.Rommel do
	table.insert(alleVissen, v)
end

local function telBoek(): number
	local n = 0
	for _, v in alleVissen do
		if data.boek[v.id] then
			n += 1
		end
	end
	return n
end

local huidigDal = { 0, 0 }
local function sterrenGevonden(i: number, j: number): (number, number)
	local lijst = Uitjes.Sterren(i, j)
	local nu = workspace:GetServerTimeNow()
	local n = 0
	for m = 1, #lijst do
		local t = data.sterren[i .. "," .. j .. "," .. m]
		if t and nu - t < Uitjes.SterWacht then
			n += 1
		end
	end
	return n, #lijst
end

local function verversPaneel()
	local aas = data.aas > 0 and ("  ·  aas " .. data.aas) or ""
	emmerLabel.Text = "Emmer: " .. #data.emmer .. "/" .. Uitjes.EmmerMax .. aas
	local n, tot = sterrenGevonden(huidigDal[1], huidigDal[2])
	sterLabel.Text = "Sterren: " .. n .. "/" .. tot .. "   Boek: " .. telBoek() .. "/" .. #alleVissen
end

-- Een vis in een ViewportFrame laten zien (draait langzaam rond als draai = true)
local draaiers: { [ViewportFrame]: Model } = setmetatable({}, { __mode = "k" }) :: any
local function visBeeld(parent: Instance, id: string, zwart: boolean?, draai: boolean?): ViewportFrame
	local vf = Instance.new("ViewportFrame")
	vf.BackgroundTransparency = 1
	vf.Ambient = Color3.fromRGB(190, 190, 200)
	vf.LightColor = WIT
	vf.LightDirection = Vector3.new(-0.4, -1, -0.6)
	vf.Parent = parent
	local model = Uitjes.MaakVis(id, 2)
	if zwart then
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				p.Color = Color3.fromRGB(30, 35, 60)
				p.Material = Enum.Material.SmoothPlastic
			elseif p:IsA("Light") then
				p:Destroy()
			end
		end
	end
	model:PivotTo(CFrame.new())
	model.Parent = vf
	local cam = Instance.new("Camera")
	cam.FieldOfView = 40
	cam.CFrame = CFrame.lookAt(Vector3.new(0.4, 0.8, 4.3), Vector3.new(0, 0, 0))
	cam.Parent = vf
	vf.CurrentCamera = cam
	if draai then
		draaiers[vf] = model
	end
	return vf
end

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for vf, model in draaiers do
		if vf.Parent and vf.Visible then
			model:PivotTo(CFrame.Angles(0, math.sin(t * 1.3) * 0.6, math.sin(t * 2.1) * 0.08))
		end
	end
end)

-- Visboek ----------------------------------------------------------------------------------
local boek = Instance.new("Frame")
boek.Name = "Visboek"
boek.AnchorPoint = Vector2.new(0.5, 0.5)
boek.Position = UDim2.fromScale(0.5, 0.47)
boek.Size = UDim2.fromScale(0.9, 0.78)
boek.BackgroundColor3 = Color3.fromRGB(255, 245, 210)
boek.Visible = false
boek.ZIndex = 5
boek.Parent = gui
hoek(boek, 16)
local maat = Instance.new("UISizeConstraint")
maat.MaxSize = Vector2.new(720, 520)
maat.Parent = boek
local boekTitel = tekst(boek, "Visboek", 26)
boekTitel.Size = UDim2.new(1, -120, 0, 40)
boekTitel.Position = UDim2.fromOffset(16, 8)
boekTitel.TextXAlignment = Enum.TextXAlignment.Left
local sluit = knop(boek, "Sluiten", Color3.fromRGB(220, 70, 60))
sluit.Size = UDim2.fromOffset(96, 34)
sluit.AnchorPoint = Vector2.new(1, 0)
sluit.Position = UDim2.new(1, -12, 0, 10)
local lijstFrame = Instance.new("ScrollingFrame")
lijstFrame.BackgroundTransparency = 1
lijstFrame.BorderSizePixel = 0
lijstFrame.Size = UDim2.new(1, -24, 1, -62)
lijstFrame.Position = UDim2.fromOffset(12, 54)
lijstFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
lijstFrame.CanvasSize = UDim2.new()
lijstFrame.ScrollBarThickness = 8
lijstFrame.Parent = boek
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.fromOffset(150, 150)
grid.CellPadding = UDim2.fromOffset(10, 10)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = lijstFrame

local function vulBoek()
	for _, c in lijstFrame:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	boekTitel.Text = "Visboek  " .. telBoek() .. "/" .. #alleVissen
	for n, v in alleVissen do
		local b = data.boek[v.id]
		local kaart = Instance.new("Frame")
		kaart.LayoutOrder = n
		kaart.BackgroundColor3 = b and WIT or Color3.fromRGB(215, 215, 225)
		kaart.Parent = lijstFrame
		Instance.new("UICorner", kaart).CornerRadius = UDim.new(0, 12)
		local rand = Instance.new("UIStroke")
		rand.Thickness = 3
		rand.Color = b and Uitjes.Zeldzaam[v.zeld].kleur or Color3.fromRGB(150, 150, 165)
		rand.Parent = kaart
		local vf = visBeeld(kaart, v.id, not b, false)
		vf.Size = UDim2.new(1, -10, 0, 82)
		vf.Position = UDim2.fromOffset(5, 4)
		local naam = tekst(kaart, b and v.naam or "???", 15)
		naam.Size = UDim2.new(1, -8, 0, 20)
		naam.Position = UDim2.fromOffset(4, 86)
		local onder = tekst(kaart, "", 12, Color3.fromRGB(90, 90, 120))
		onder.Size = UDim2.new(1, -8, 0, 40)
		onder.Position = UDim2.fromOffset(4, 106)
		if b then
			local z = Uitjes.Zeldzaam[v.zeld].naam
			if v.schat then
				onder.Text = z .. " · " .. b.n .. "x gevonden"
			else
				onder.Text = z .. " · " .. b.n .. "x\nrecord " .. b.kg .. " kg"
			end
		else
			local waar = v.water == "meer" and "in het meer" or v.water == "rivier" and "in de rivier" or "overal"
			onder.Text = "Nog niet gevangen\n(" .. waar .. (v.nacht and ", 's nachts" or "") .. ")"
		end
	end
end
boekKnop.Activated:Connect(function()
	boek.Visible = not boek.Visible
	if boek.Visible then
		vulBoek()
	end
end)
sluit.Activated:Connect(function()
	boek.Visible = false
end)

-- Vangst-kaartje ---------------------------------------------------------------------------
local kaart = Instance.new("Frame")
kaart.Name = "Vangst"
kaart.AnchorPoint = Vector2.new(0.5, 0)
kaart.Position = UDim2.new(0.5, 0, 0, 96)
kaart.Size = UDim2.fromOffset(400, 150)
kaart.BackgroundColor3 = WIT
kaart.Visible = false
kaart.Parent = gui
hoek(kaart, 16)
local kaartRand = kaart:FindFirstChildOfClass("UIStroke") :: UIStroke
local kaartBeeld: ViewportFrame? = nil
local kaartTitel = tekst(kaart, "", 24)
kaartTitel.Size = UDim2.new(1, -160, 0, 30)
kaartTitel.Position = UDim2.fromOffset(150, 10)
kaartTitel.TextXAlignment = Enum.TextXAlignment.Left
local kaartNaam = tekst(kaart, "", 20)
kaartNaam.Size = UDim2.new(1, -160, 0, 26)
kaartNaam.Position = UDim2.fromOffset(150, 42)
kaartNaam.TextXAlignment = Enum.TextXAlignment.Left
kaartNaam.TextStrokeTransparency = 0.6
local kaartInfo = tekst(kaart, "", 15, Color3.fromRGB(80, 80, 110))
kaartInfo.Size = UDim2.new(1, -160, 0, 70)
kaartInfo.Position = UDim2.fromOffset(150, 70)
kaartInfo.TextXAlignment = Enum.TextXAlignment.Left
kaartInfo.TextYAlignment = Enum.TextYAlignment.Top
local kaartToken = 0

local function toonVangst(res)
	local v = Uitjes.ById[res.id]
	if not v then
		return
	end
	kaartToken += 1
	local mijn = kaartToken
	if kaartBeeld then
		kaartBeeld:Destroy()
	end
	kaartBeeld = visBeeld(kaart, v.id, false, true)
	local beeld = kaartBeeld :: ViewportFrame
	beeld.Size = UDim2.fromOffset(140, 130)
	beeld.Position = UDim2.fromOffset(6, 10)
	local z = Uitjes.Zeldzaam[v.zeld]
	kaartRand.Color = z.kleur
	kaartRand.Thickness = 5
	if v.schat then
		kaartTitel.Text = "Een schat!"
		kaartInfo.Text = "+" .. res.waarde .. " munten!\n" .. v.tekst
	elseif v.rommel then
		kaartTitel.Text = "Ehh... rommel"
		kaartInfo.Text = v.tekst .. "\nWaard: " .. res.waarde .. " munt"
	else
		kaartTitel.Text = res.nieuw and "NIEUW! Gevangen!" or (res.record and "Nieuw record!" or "Gevangen!")
		kaartInfo.Text = res.kg .. " kg  ·  " .. res.waarde .. " munten  ·  " .. z.naam .. "\n" .. v.tekst
	end
	if res.vol then
		kaartInfo.Text = "Je emmer is vol! Verkoop je vissen bij de viskraam."
	end
	kaartNaam.Text = v.naam
	kaartNaam.TextColor3 = z.kleur:Lerp(INK, 0.25)
	kaart.Visible = true
	kaart.Size = UDim2.fromOffset(300, 110)
	TweenService:Create(kaart, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(400, 150) }):Play()
	task.delay(4.5, function()
		if mijn == kaartToken then
			kaart.Visible = false
		end
	end)
end

-- Vang-spelletje ----------------------------------------------------------------------------
local spel = Instance.new("Frame")
spel.Name = "VangSpel"
spel.AnchorPoint = Vector2.new(1, 0.5)
spel.Position = UDim2.new(1, -24, 0.45, 0)
spel.Size = UDim2.fromOffset(150, 380)
spel.BackgroundColor3 = GEEL
spel.Visible = false
spel.Parent = gui
hoek(spel, 16)
local spelTitel = tekst(spel, "Vangen!", 22)
spelTitel.Size = UDim2.new(1, 0, 0, 30)
spelTitel.Position = UDim2.fromOffset(0, 6)
local balk = Instance.new("Frame")
balk.Name = "Water"
balk.Size = UDim2.fromOffset(70, 290)
balk.Position = UDim2.fromOffset(18, 40)
balk.BackgroundColor3 = Color3.fromRGB(70, 160, 230)
balk.ClipsDescendants = true
balk.Parent = spel
hoek(balk, 10)
local verloop = Instance.new("UIGradient")
verloop.Rotation = 90
verloop.Color = ColorSequence.new(Color3.fromRGB(120, 210, 255), Color3.fromRGB(30, 80, 170))
verloop.Parent = balk
local vak = Instance.new("Frame")
vak.Name = "Vangvak"
vak.BackgroundColor3 = Color3.fromRGB(120, 255, 120)
vak.BackgroundTransparency = 0.35
vak.Size = UDim2.new(1, -8, 0.3, 0)
vak.Position = UDim2.new(0, 4, 0.7, 0)
vak.Parent = balk
hoek(vak, 8, false)
local vakRand = Instance.new("UIStroke")
vakRand.Thickness = 2
vakRand.Color = Color3.fromRGB(40, 150, 40)
vakRand.Parent = vak
local visIcoon = tekst(balk, "🐟", 30)
visIcoon.Size = UDim2.fromOffset(40, 36)
visIcoon.AnchorPoint = Vector2.new(0.5, 0.5)
visIcoon.Position = UDim2.fromScale(0.5, 0.5)
visIcoon.ZIndex = 3
local voortgang = Instance.new("Frame")
voortgang.Size = UDim2.fromOffset(24, 290)
voortgang.Position = UDim2.fromOffset(104, 40)
voortgang.BackgroundColor3 = Color3.fromRGB(60, 60, 80)
voortgang.ClipsDescendants = true
voortgang.Parent = spel
hoek(voortgang, 8)
local vulling = Instance.new("Frame")
vulling.AnchorPoint = Vector2.new(0, 1)
vulling.Position = UDim2.fromScale(0, 1)
vulling.Size = UDim2.fromScale(1, 0.3)
vulling.BackgroundColor3 = Color3.fromRGB(120, 230, 90)
vulling.BorderSizePixel = 0
vulling.Parent = voortgang
local spelUitleg = tekst(spel, "Houd ingedrukt!", 14)
spelUitleg.Size = UDim2.new(1, -8, 0, 36)
spelUitleg.Position = UDim2.fromOffset(4, 336)

-- Vis-status ---------------------------------------------------------------------------------
local staat = "klaar" -- klaar | werpen | wachten | beet | spel | binnen
local castId = 0
local castMoeite = 1
local dobber: BasePart? = nil
local dobberPos = Vector3.zero
local lijn: Beam? = nil
local uitroep: BillboardGui? = nil
local ingedrukt = false
-- Tijdens het vangspel: spatie (en A op de controller) houdt de vis vast in plaats van te springen
local function vangToets(_, st: Enum.UserInputState)
	if st == Enum.UserInputState.Begin then
		ingedrukt = true
	elseif st == Enum.UserInputState.End or st == Enum.UserInputState.Cancel then
		ingedrukt = false
	end
	return Enum.ContextActionResult.Sink
end
local function blokSprong(aan: boolean)
	if aan then
		ContextActionService:BindActionAtPriority("VangspelHouden", vangToets, false, Enum.ContextActionPriority.High.Value + 100, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
	else
		ContextActionService:UnbindAction("VangspelHouden")
	end
end
local actieveHengel: Tool? = nil

local lijnMap = Instance.new("Folder")
lijnMap.Name = "VisLijn"
lijnMap.Parent = workspace

local function opruimen()
	if dobber then
		dobber:Destroy()
		dobber = nil
	end
	if lijn then
		lijn:Destroy()
		lijn = nil
	end
	if uitroep then
		uitroep:Destroy()
		uitroep = nil
	end
	spel.Visible = false
	blokSprong(false)
end

local function stop(tekstje: string?, goed: boolean?)
	if staat == "wachten" or staat == "beet" or staat == "spel" then
		R.Mislukt:FireServer()
	end
	staat = "klaar"
	opruimen()
	if tekstje then
		meld(tekstje, goed)
	end
end

local function tipVan(tool: Tool): Attachment?
	local stang = tool:FindFirstChild("Stang")
	return stang and stang:FindFirstChild("Tip") :: Attachment?
end

-- Waar gooien we de lijn? Eerst waar je met de muis op het water klikt, anders recht voor je.
local function zoekWater(root: BasePart): Vector3?
	local cam = workspace.CurrentCamera
	local muis = UserInputService:GetMouseLocation()
	local ray = cam:ViewportPointToRay(muis.X, muis.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character :: Instance, lijnMap }
	params.IgnoreWater = false
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, params)
	if hit and hit.Material == Enum.Material.Water then
		local p = hit.Position
		local plat = Vector3.new(p.X - root.Position.X, 0, p.Z - root.Position.Z)
		if plat.Magnitude <= Uitjes.WerpAfstand and Landschap.Soort(math.floor(p.X / CS), math.floor(p.Z / CS)) == "water" then
			return Vector3.new(p.X, Landschap.WaterY, p.Z)
		end
	end
	-- Recht vooruit zoeken
	local kijk = root.CFrame.LookVector
	kijk = Vector3.new(kijk.X, 0, kijk.Z).Unit
	for afstand = 5, Uitjes.WerpAfstand - 4, 1 do
		local p = root.Position + kijk * afstand
		if Landschap.Soort(math.floor(p.X / CS), math.floor(p.Z / CS)) == "water" then
			-- een stukje verder het water in
			local q = p + kijk * 4
			if Landschap.Soort(math.floor(q.X / CS), math.floor(q.Z / CS)) == "water" then
				p = q
			end
			return Vector3.new(p.X, Landschap.WaterY, p.Z)
		end
	end
	return nil
end

local function maakDobber(): BasePart
	local d = Instance.new("Part")
	d.Name = "Dobber"
	d.Shape = Enum.PartType.Ball
	d.Size = Vector3.new(0.5, 0.5, 0.5)
	d.Color = Color3.fromRGB(230, 40, 40)
	d.Anchored = true
	d.CanCollide = false
	d.CanQuery = false
	d.CanTouch = false
	d.Parent = lijnMap
	local band = Instance.new("Part")
	band.Name = "Band"
	band.Shape = Enum.PartType.Cylinder
	band.Size = Vector3.new(0.12, 0.52, 0.52)
	band.Color = WIT
	band.Anchored = true
	band.CanCollide = false
	band.CanQuery = false
	band.Parent = d
	local stokje = Instance.new("Part")
	stokje.Name = "Stokje"
	stokje.Size = Vector3.new(0.08, 0.4, 0.08)
	stokje.Color = Color3.fromRGB(255, 220, 40)
	stokje.Anchored = true
	stokje.CanCollide = false
	stokje.CanQuery = false
	stokje.Parent = d
	local att = Instance.new("Attachment")
	att.Name = "Lijn"
	att.Position = Vector3.new(0, 0.25, 0)
	att.Parent = d
	return d
end

local function zetDobber(p: Vector3)
	local d = dobber
	if not d then
		return
	end
	d.CFrame = CFrame.new(p)
	local band = d:FindFirstChild("Band") :: BasePart
	band.CFrame = CFrame.new(p) * CFrame.Angles(0, 0, math.rad(90))
	local stokje = d:FindFirstChild("Stokje") :: BasePart
	stokje.CFrame = CFrame.new(p + Vector3.new(0, 0.4, 0))
end

local function rimpel(p: Vector3, groot: number)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.Material = Enum.Material.Neon
	ring.Color = WIT
	ring.Transparency = 0.3
	ring.Size = Vector3.new(0.05, 0.6, 0.6)
	ring.CFrame = CFrame.new(p.X, Landschap.WaterY + 0.05, p.Z) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = lijnMap
	TweenService:Create(ring, TweenInfo.new(0.8), { Size = Vector3.new(0.05, groot, groot), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.9)
end

local function maakUitroep(char: Model)
	local head = char:FindFirstChild("Head")
	if not head then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(70, 70)
	bb.StudsOffset = Vector3.new(0, 2.2, 0)
	bb.AlwaysOnTop = true
	local l = tekst(bb, "!", 60, Color3.fromRGB(255, 60, 60))
	l.Size = UDim2.fromScale(1, 1)
	l.TextStrokeTransparency = 0
	l.TextStrokeColor3 = WIT
	bb.Parent = head
	uitroep = bb
	TweenService:Create(l, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1, true), { TextSize = 72 }):Play()
end

-- Na het vangen: de vis vliegt uit het water naar je toe
local function visVliegt(id: string, van: Vector3, naar: BasePart)
	local model = Uitjes.MaakVis(id, 1.3)
	model.Parent = lijnMap
	local t0 = os.clock()
	local verbinding
	verbinding = RunService.RenderStepped:Connect(function()
		local s = math.min(1, (os.clock() - t0) / 0.6)
		local doel = naar.Position + Vector3.new(0, 2.5, 0)
		local p = van:Lerp(doel, s) + Vector3.new(0, 6 * s * (1 - s), 0)
		model:PivotTo(CFrame.new(p) * CFrame.Angles(0, s * 8, math.sin(s * 20) * 0.4))
		if s >= 1 then
			verbinding:Disconnect()
			task.delay(0.6, function()
				model:Destroy()
			end)
		end
	end)
end

local function speelVangspel(moeite: number, goud: boolean): boolean
	staat = "spel"
	spel.Visible = true
	blokSprong(true)
	spelUitleg.Text = UserInputService.TouchEnabled and "Houd je vinger op het scherm!" or "Houd de muis of spatie ingedrukt!"
	local vakH = (goud and 0.34 or 0.27) * (1 - (moeite - 1) * 0.07)
	vak.Size = UDim2.new(1, -8, vakH, 0)
	local zp, zv = 0, 0 -- onderkant van het vangvak (0 = onder, 1 = boven) en snelheid
	local fp, ft = 0.3, 0.5 -- vis: plek en doel
	local volgende = 0
	local stand = 0.3
	local klaar: boolean? = nil
	local t = os.clock()
	while klaar == nil do
		local dt = math.min(RunService.RenderStepped:Wait(), 0.05)
		if staat ~= "spel" then
			return false
		end
		t += dt
		-- Vangvak
		if ingedrukt then
			zv += 2.8 * dt
		else
			zv -= 2.5 * dt
		end
		zv = math.clamp(zv, -1.4, 1.4)
		zp += zv * dt
		if zp < 0 then
			zp, zv = 0, -zv * 0.25
		elseif zp > 1 - vakH then
			zp, zv = 1 - vakH, -zv * 0.25
		end
		-- Vis zwemt naar steeds een nieuw doel; moeilijke vissen schieten soms weg
		if t > volgende then
			ft = math.random()
			volgende = t + (0.5 + math.random() * 1.3) / (0.6 + moeite * 0.25)
			if moeite >= 3 and math.random() < 0.25 then
				ft = fp < 0.5 and 0.9 + math.random() * 0.1 or math.random() * 0.1
			end
		end
		local snelheid = 0.18 + moeite * 0.11
		fp += math.clamp(ft - fp, -snelheid * dt, snelheid * dt) + math.sin(t * (3 + moeite)) * 0.002 * moeite
		fp = math.clamp(fp, 0.03, 0.97)
		local binnen = fp >= zp and fp <= zp + vakH
		if binnen then
			stand += 0.3 * dt
		else
			stand -= (0.16 + 0.03 * moeite) * dt
		end
		stand = math.clamp(stand, 0, 1)
		-- Tekenen (UI: 0 = boven)
		vak.Position = UDim2.new(0, 4, 1 - zp - vakH, 0)
		vak.BackgroundColor3 = binnen and Color3.fromRGB(120, 255, 120) or Color3.fromRGB(255, 200, 120)
		visIcoon.Position = UDim2.fromScale(0.5, 1 - fp)
		visIcoon.Rotation = math.sin(t * 9) * 12
		vulling.Size = UDim2.fromScale(1, stand)
		vulling.BackgroundColor3 = Color3.fromRGB(255, 90, 70):Lerp(Color3.fromRGB(120, 230, 90), stand)
		if dobber then
			zetDobber(dobberPos + Vector3.new(math.sin(t * 13) * 0.15, -0.2 + math.sin(t * 7) * 0.12, math.cos(t * 11) * 0.15))
			if math.random() < dt * 3 then
				rimpel(dobberPos, 2.5)
			end
		end
		if stand >= 1 then
			klaar = true
		elseif stand <= 0 then
			klaar = false
		end
	end
	spel.Visible = false
	blokSprong(false)
	return klaar == true
end

local function werp(tool: Tool)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local tip = tipVan(tool)
	if not root or not tip then
		return
	end
	local doel = zoekWater(root)
	if not doel then
		meld("Ga dichter bij het water staan en klik op het water!", false)
		return
	end
	staat = "werpen"
	speel("inklap", { toon = 0.9 })
	local ok, id, beet, moeite, bijPlek, aas = R.Werp:InvokeServer(doel)
	if staat ~= "werpen" then
		return
	end
	if not ok then
		staat = "klaar"
		meld(tostring(id), false)
		return
	end
	castId, castMoeite = id, moeite
	-- Dobber vliegt in een boog naar het water
	dobber = maakDobber()
	local van = tip.WorldPosition
	dobberPos = doel
	local beam = Instance.new("Beam")
	beam.Attachment0 = tip
	beam.Attachment1 = (dobber :: BasePart):FindFirstChild("Lijn") :: Attachment
	beam.Width0, beam.Width1 = 0.04, 0.04
	beam.Color = ColorSequence.new(Color3.fromRGB(240, 240, 240))
	beam.FaceCamera = true
	beam.Segments = 12
	beam.CurveSize0 = 0
	beam.CurveSize1 = -1.5
	beam.Parent = dobber
	lijn = beam
	local t0 = os.clock()
	while true do
		local s = math.min(1, (os.clock() - t0) / 0.7)
		zetDobber(van:Lerp(doel, s) + Vector3.new(0, 7 * s * (1 - s), 0))
		if s >= 1 then
			break
		end
		RunService.RenderStepped:Wait()
		if staat ~= "werpen" then
			return
		end
	end
	plons(dobber)
	rimpel(doel, 3)
	if bijPlek then
		meld(aas and "Visplek + aas: hier bijten de mooiste vissen!" or "Bij de visplek bijten meer zeldzame vissen!")
	end
	staat = "wachten"
	local mijnCast = castId
	-- Wachten op een beet. De dobber deint, soms knabbelt er een visje.
	local start = os.clock()
	local knabbel = start + beet * (0.3 + math.random() * 0.4)
	while staat == "wachten" and castId == mijnCast do
		local t = os.clock()
		local diep = 0
		if t > knabbel and t < knabbel + 0.25 then
			diep = -0.18
		elseif t > knabbel + 0.25 and knabbel < start + beet - 1 then
			knabbel = t + 0.6 + math.random() * 1.2
			rimpel(doel, 1.5)
		end
		zetDobber(doel + Vector3.new(0, 0.1 + math.sin(t * 2.5) * 0.06 + diep, 0))
		if t - start >= beet then
			break
		end
		-- Te ver weggelopen?
		local r = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not r or (Vector3.new(r.Position.X - doel.X, 0, r.Position.Z - doel.Z)).Magnitude > Uitjes.WerpAfstand + 12 then
			stop("Je lijn is te ver weg. Gooi opnieuw!", false)
			return
		end
		RunService.RenderStepped:Wait()
	end
	if staat ~= "wachten" or castId ~= mijnCast then
		return
	end
	-- Beet!
	staat = "beet"
	zetDobber(doel + Vector3.new(0, -0.45, 0))
	rimpel(doel, 4)
	plons(dobber)
	speel("melding", { toon = 1.2 })
	maakUitroep(char :: Model)
	meld("BEET! Klik snel!")
	local beetTot = os.clock() + 1.4
	while staat == "beet" and os.clock() < beetTot do
		zetDobber(doel + Vector3.new(math.sin(os.clock() * 25) * 0.1, -0.45, 0))
		RunService.RenderStepped:Wait()
	end
	if staat == "beet" and castId == mijnCast then
		stop("Te laat! De vis is weggezwommen.", false)
	end
end

local function binnenhalen(tool: Tool)
	if uitroep then
		uitroep:Destroy()
		uitroep = nil
	end
	local mijnCast = castId
	local gelukt = speelVangspel(castMoeite, tool:GetAttribute("Goud") == true)
	if castId ~= mijnCast or staat ~= "spel" then
		return
	end
	if not gelukt then
		stop("Oei, hij is losgeschoten! Probeer het nog eens.", false)
		return
	end
	staat = "binnen"
	local van = dobberPos
	local ok, res = R.Vangst:InvokeServer(mijnCast)
	opruimen()
	staat = "klaar"
	if not ok then
		meld("Hij glipte toch nog weg...", false)
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		visVliegt(res.id, van, root)
	end
	plons(root)
	local v = Uitjes.ById[res.id]
	if v and v.schat then
		speel("munten")
	elseif v and v.zeld >= 3 then
		speel("feest")
	else
		speel("kies", { toon = 1.2 })
	end
	task.delay(0.5, toonVangst, res)
end

local verbonden: { [Tool]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local tipGetoond = false
local function hengelGevonden(tool: Instance)
	if not tool:IsA("Tool") or tool.Name ~= "Hengel" or verbonden[tool] then
		return
	end
	verbonden[tool] = true
	tool.Equipped:Connect(function()
		actieveHengel = tool
		if not tipGetoond then
			tipGetoond = true
			meld("Klik op het water om je lijn uit te gooien!")
		end
	end)
	tool.Unequipped:Connect(function()
		if actieveHengel == tool then
			actieveHengel = nil
			stop()
		end
	end)
	tool.Activated:Connect(function()
		if staat == "klaar" then
			task.spawn(werp, tool)
		elseif staat == "wachten" then
			stop("Te vroeg! Wacht tot de dobber onder water gaat.", false)
		elseif staat == "beet" then
			task.spawn(binnenhalen, tool)
		end
	end)
end

local function volgRugzak()
	local bp = player:WaitForChild("Backpack")
	for _, t in bp:GetChildren() do
		hengelGevonden(t)
	end
	bp.ChildAdded:Connect(hengelGevonden)
end
player.CharacterAdded:Connect(function(char)
	stop()
	char.ChildAdded:Connect(hengelGevonden)
	task.spawn(volgRugzak)
end)
if player.Character then
	player.Character.ChildAdded:Connect(hengelGevonden)
end
task.spawn(volgRugzak)

-- Ingedrukt houden (muis, vinger, spatie, controller)
local HOUD = {
	[Enum.UserInputType.MouseButton1] = true,
	[Enum.UserInputType.Touch] = true,
}
UserInputService.InputBegan:Connect(function(input)
	if HOUD[input.UserInputType] or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonR2 or input.KeyCode == Enum.KeyCode.ButtonA then
		ingedrukt = true
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if HOUD[input.UserInputType] or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonR2 or input.KeyCode == Enum.KeyCode.ButtonA then
		ingedrukt = false
	end
end)

-- Info van de server --------------------------------------------------------------------
R:WaitForChild("Info").OnClientEvent:Connect(function(nieuw)
	if nieuw.verkocht then
		speel("munten")
		speel("kopen")
		return
	end
	for k, v in nieuw do
		data[k] = v
	end
	verversPaneel()
	if boek.Visible then
		vulBoek()
	end
end)

-- Gouden sterren --------------------------------------------------------------------------
local sterMap = Instance.new("Folder")
sterMap.Name = "Sterren"
sterMap.Parent = workspace

type Ster = { i: number, j: number, n: number, pos: Vector3, waarde: number, delen: { { part: BasePart, rel: CFrame } }, bezig: boolean, zichtbaar: boolean }
local sterren: { Ster } = {}
local dalKlaar: { [string]: boolean } = {}

local function maakSter(i: number, j: number, n: number, info): Ster
	local delen = {}
	local function deel(size: Vector3, rel: CFrame, vorm: Enum.PartType?)
		local p = Instance.new("Part")
		p.Name = "Ster"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(255, 205, 40)
		p.Size = size
		if vorm then
			p.Shape = vorm
		end
		p.Parent = sterMap
		table.insert(delen, { part = p, rel = rel })
		return p
	end
	local kern = deel(Vector3.new(1.1, 1.1, 1.1), CFrame.new(), Enum.PartType.Ball)
	for a = 0, 4 do
		local h = a / 5 * math.pi * 2
		deel(Vector3.new(0.55, 1.2, 0.35), CFrame.Angles(0, 0, h) * CFrame.new(0, 0.85, 0))
	end
	local licht = Instance.new("PointLight")
	licht.Color = Color3.fromRGB(255, 210, 80)
	licht.Range = 10
	licht.Brightness = 1.5
	licht.Parent = kern
	return { i = i, j = j, n = n, pos = info.pos, waarde = info.waarde, delen = delen, bezig = false, zichtbaar = true }
end

local function zetZichtbaar(s: Ster, aan: boolean)
	if s.zichtbaar == aan then
		return
	end
	s.zichtbaar = aan
	for _, d in s.delen do
		d.part.Transparency = aan and 0 or 1
		local l = d.part:FindFirstChildOfClass("PointLight")
		if l then
			l.Enabled = aan
		end
	end
end

local function gepakt(s: Ster): boolean
	local t = data.sterren[s.i .. "," .. s.j .. "," .. s.n]
	return t ~= nil and workspace:GetServerTimeNow() - t < Uitjes.SterWacht
end

local function sterrenVoorDal(i: number, j: number)
	local k = i .. "," .. j
	if dalKlaar[k] then
		return
	end
	dalKlaar[k] = true
	for n, info in Uitjes.Sterren(i, j) do
		table.insert(sterren, maakSter(i, j, n, info))
	end
end

local function sterPakken(s: Ster)
	s.bezig = true
	zetZichtbaar(s, false)
	local ok, waarde, gevonden, totaal, bonus = R.Ster:InvokeServer(s.i, s.j, s.n)
	s.bezig = false
	if not ok then
		return
	end
	speel("munten", { toon = 1.2 })
	-- glinster-wolkje
	for a = 1, 6 do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(0.4, 0.4, 0.4)
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(255, 220, 80)
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CFrame = CFrame.new(s.pos)
		p.Parent = sterMap
		local h = a / 6 * math.pi * 2
		TweenService:Create(p, TweenInfo.new(0.6), { CFrame = CFrame.new(s.pos + Vector3.new(math.cos(h) * 3, 2, math.sin(h) * 3)), Transparency = 1 }):Play()
		Debris:AddItem(p, 0.7)
	end
	if bonus > 0 then
		speel("feest")
		meld("ALLE " .. totaal .. " sterren gevonden! +" .. waarde .. " en een bonus van +" .. bonus .. " munten!")
	else
		meld("Gouden ster! +" .. waarde .. " munten  (" .. gevonden .. "/" .. totaal .. " in dit dal)")
	end
end

-- Elke frame: sterren draaien en oppakken, en kijken in welk dal je bent
local laatsteDal = ""
RunService.Heartbeat:Connect(function()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local pos = root.Position
	if pos.Y > 200 then
		return -- binnen in een gebouw
	end
	local i, j = Uitjes.DalVan(pos)
	local k = i .. "," .. j
	if k ~= laatsteDal then
		laatsteDal = k
		huidigDal = { i, j }
		sterrenVoorDal(i, j)
		verversPaneel()
	end
	local t = os.clock()
	for _, s in sterren do
		local afstand = (s.pos - pos).Magnitude
		if afstand < 260 then
			local zien = not gepakt(s) and not s.bezig
			zetZichtbaar(s, zien)
			if zien then
				local basis = CFrame.new(s.pos + Vector3.new(0, math.sin(t * 2 + s.n) * 0.3, 0)) * CFrame.Angles(0, t * 1.6 + s.n, 0)
				for _, d in s.delen do
					d.part.CFrame = basis * d.rel
				end
				if afstand < 3.6 then
					task.spawn(sterPakken, s)
				end
			end
		elseif s.zichtbaar then
			zetZichtbaar(s, false)
		end
	end
end)

-- Elke 5 seconden het paneel verversen (sterren komen na 10 minuten terug)
task.spawn(function()
	while true do
		task.wait(5)
		verversPaneel()
	end
end)

-- Ziplijn -----------------------------------------------------------------------------------
local opZiplijn = false

local function rit(start: BasePart)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local a, b = start:GetAttribute("KabelA"), start:GetAttribute("KabelB")
	if opZiplijn or not root or not hum or hum.Sit or typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then
		return
	end
	opZiplijn = true
	local richting = (b - a).Unit
	local plat = Vector3.new(richting.X, 0, richting.Z).Unit
	-- Katrol op de kabel
	local katrol = Instance.new("Part")
	katrol.Name = "Katrol"
	katrol.Anchored = true
	katrol.CanCollide = false
	katrol.CanQuery = false
	katrol.Size = Vector3.new(0.6, 0.8, 0.6)
	katrol.Color = Color3.fromRGB(230, 70, 60)
	katrol.Parent = lijnMap
	local stang = Instance.new("Part")
	stang.Name = "Handvat"
	stang.Anchored = true
	stang.CanCollide = false
	stang.CanQuery = false
	stang.Size = Vector3.new(2, 0.2, 0.2)
	stang.Color = Color3.fromRGB(255, 217, 15)
	stang.Parent = lijnMap
	local touw = Instance.new("Part")
	touw.Anchored = true
	touw.CanCollide = false
	touw.CanQuery = false
	touw.Size = Vector3.new(0.1, 1.1, 0.1)
	touw.Color = Color3.fromRGB(60, 60, 60)
	touw.Parent = lijnMap
	root.Anchored = true
	speel("inklap", { toon = 0.7 })
	pcall(function()
		hum:ChangeState(Enum.HumanoidStateType.Freefall)
	end)
	local lengte = (b - a).Magnitude
	local afgelegd, snelheid = 0, 6
	local zoef = Instance.new("Sound")
	zoef.SoundId = "rbxasset://sounds/action_falling.mp3"
	zoef.Looped = true
	zoef.Volume = 0.25
	pcall(function()
		zoef.SoundGroup = Geluid.Groep()
	end)
	zoef.Parent = root
	zoef:Play()
	while afgelegd < lengte do
		local dt = RunService.Heartbeat:Wait()
		if not root.Parent or hum.Health <= 0 then
			break
		end
		snelheid = math.min(46, snelheid + 16 * dt)
		afgelegd = math.min(lengte, afgelegd + snelheid * dt)
		local p = a + richting * afgelegd
		local kcf = CFrame.lookAt(p, p + plat)
		katrol.CFrame = kcf
		touw.CFrame = kcf * CFrame.new(0, -0.9, 0)
		stang.CFrame = kcf * CFrame.new(0, -1.45, 0)
		root.CFrame = kcf * CFrame.new(0, -2.6, 0)
		zoef.PlaybackSpeed = 0.8 + snelheid / 60
	end
	zoef:Destroy()
	katrol:Destroy()
	stang:Destroy()
	touw:Destroy()
	root.Anchored = false
	if root.Parent and hum.Health > 0 then
		root.AssemblyLinearVelocity = plat * 22 + Vector3.new(0, 10, 0)
		speel("boing")
		meld("Wiiiieeee! PLONS!")
		task.delay(0.9, plons, root)
	end
	task.wait(1)
	opZiplijn = false
end

local function zipKnop(start: Instance)
	if not start:IsA("BasePart") or start:FindFirstChild("ZipKnop") then
		return
	end
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "ZipKnop"
	pp.ActionText = "Ziplijn!"
	pp.ObjectText = "Spring erop"
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 8
	pp.RequiresLineOfSight = false
	pp.Parent = start
	pp.Triggered:Connect(function()
		task.spawn(rit, start)
	end)
end
for _, s in CollectionService:GetTagged("ZipStart") do
	zipKnop(s)
end
CollectionService:GetInstanceAddedSignal("ZipStart"):Connect(zipKnop)

verversPaneel()
