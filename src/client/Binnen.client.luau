-- Binnen (client): deuren die opengaan en naar binnen lopen in huizen, winkels en andere gebouwen.
--
-- Loop je naar een voordeur, dan zwaait die open. Loop je erdoor (of druk je op E), dan bouwt
-- jouw computer het interieur (zie Shared.Interieur) hoog in de lucht en zet je daar neer.
-- Door de deur met het daglicht loop je weer naar buiten. Binnen kun je zitten, tv kijken,
-- winkelen, darten, piano spelen en meer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Uitjes = require(Shared:WaitForChild("Uitjes"))
local Interieur = require(Shared:WaitForChild("Interieur"))
local Geluid = require(Shared:WaitForChild("Geluid"))
local R = ReplicatedStorage:WaitForChild("PretRemotes")

local player = Players.LocalPlayer
local INK = Color3.fromRGB(40, 40, 90)
local GEEL = Color3.fromRGB(255, 217, 15)
local WIT = Color3.new(1, 1, 1)
local HOOGTE = 400 -- hier in de lucht staan de kamers
local OPEN_HOEK = math.rad(100)

local function speel(naam: string, opties: any?)
	pcall(Geluid.Speel, naam, opties)
end

-- UI ------------------------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "BinnenUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local zwart = Instance.new("Frame")
zwart.Size = UDim2.fromScale(1, 1)
zwart.BackgroundColor3 = Color3.new(0, 0, 0)
zwart.BackgroundTransparency = 1
zwart.ZIndex = 50
zwart.Parent = gui

local function vervaag(naar: number, tijd: number?)
	local t = TweenService:Create(zwart, TweenInfo.new(tijd or 0.25), { BackgroundTransparency = naar })
	t:Play()
	t.Completed:Wait()
end

local function hoek(g: GuiObject, r: number)
	Instance.new("UICorner", g).CornerRadius = UDim.new(0, r)
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = INK
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = g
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

-- Tekstballon onderin beeld (wat er gebeurt als je iets doet)
local ballon = Instance.new("Frame")
ballon.AnchorPoint = Vector2.new(0.5, 1)
ballon.Position = UDim2.new(0.5, 0, 1, -40)
ballon.Size = UDim2.fromOffset(520, 64)
ballon.BackgroundColor3 = WIT
ballon.Visible = false
ballon.Parent = gui
hoek(ballon, 18)
local ballonTekst = tekst(ballon, "", 20)
ballonTekst.Size = UDim2.new(1, -24, 1, -8)
ballonTekst.Position = UDim2.fromOffset(12, 4)
local ballonToken = 0
local function zeg(t: string, goed: boolean?)
	ballonToken += 1
	local mijn = ballonToken
	ballonTekst.Text = t
	ballonTekst.TextColor3 = goed == false and Color3.fromRGB(200, 50, 50) or INK
	ballon.Visible = true
	ballon.Size = UDim2.fromOffset(440, 56)
	TweenService:Create(ballon, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(520, 64) }):Play()
	task.delay(3.5, function()
		if mijn == ballonToken then
			ballon.Visible = false
		end
	end)
end

-- Winkelvenster
local winkel = Instance.new("Frame")
winkel.AnchorPoint = Vector2.new(0.5, 0.5)
winkel.Position = UDim2.fromScale(0.5, 0.45)
winkel.Size = UDim2.fromOffset(460, 360)
winkel.BackgroundColor3 = GEEL
winkel.Visible = false
winkel.Parent = gui
hoek(winkel, 16)
local winkelTitel = tekst(winkel, "Winkel", 26)
winkelTitel.Size = UDim2.new(1, -130, 0, 40)
winkelTitel.Position = UDim2.fromOffset(16, 8)
winkelTitel.TextXAlignment = Enum.TextXAlignment.Left
local winkelSluit = Instance.new("TextButton")
winkelSluit.Text = "Sluiten"
winkelSluit.Font = Enum.Font.FredokaOne
winkelSluit.TextSize = 16
winkelSluit.TextColor3 = WIT
winkelSluit.BackgroundColor3 = Color3.fromRGB(220, 70, 60)
winkelSluit.Size = UDim2.fromOffset(96, 34)
winkelSluit.AnchorPoint = Vector2.new(1, 0)
winkelSluit.Position = UDim2.new(1, -12, 0, 10)
winkelSluit.Parent = winkel
hoek(winkelSluit, 10)
local winkelLijst = Instance.new("ScrollingFrame")
winkelLijst.BackgroundTransparency = 1
winkelLijst.BorderSizePixel = 0
winkelLijst.Size = UDim2.new(1, -24, 1, -64)
winkelLijst.Position = UDim2.fromOffset(12, 54)
winkelLijst.AutomaticCanvasSize = Enum.AutomaticSize.Y
winkelLijst.CanvasSize = UDim2.new()
winkelLijst.ScrollBarThickness = 8
winkelLijst.Parent = winkel
local winkelLayout = Instance.new("UIListLayout")
winkelLayout.Padding = UDim.new(0, 8)
winkelLayout.SortOrder = Enum.SortOrder.LayoutOrder
winkelLayout.Parent = winkelLijst
winkelSluit.Activated:Connect(function()
	winkel.Visible = false
end)

local function openWinkel(naam: string, items: { string })
	winkelTitel.Text = naam
	for _, c in winkelLijst:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	for n, id in items do
		local item = Uitjes.Items[id]
		if item then
			local rij = Instance.new("Frame")
			rij.LayoutOrder = n
			rij.Size = UDim2.new(1, -12, 0, 62)
			rij.BackgroundColor3 = WIT
			rij.Parent = winkelLijst
			Instance.new("UICorner", rij).CornerRadius = UDim.new(0, 10)
			local naamL = tekst(rij, item.naam, 19)
			naamL.Size = UDim2.new(1, -140, 0, 26)
			naamL.Position = UDim2.fromOffset(12, 4)
			naamL.TextXAlignment = Enum.TextXAlignment.Left
			local uitleg = tekst(rij, item.tekst, 14, Color3.fromRGB(90, 90, 120))
			uitleg.Size = UDim2.new(1, -140, 0, 28)
			uitleg.Position = UDim2.fromOffset(12, 30)
			uitleg.TextXAlignment = Enum.TextXAlignment.Left
			local koop = Instance.new("TextButton")
			koop.Text = "Koop  " .. item.prijs
			koop.Font = Enum.Font.FredokaOne
			koop.TextSize = 17
			koop.TextColor3 = WIT
			koop.BackgroundColor3 = Color3.fromRGB(60, 170, 80)
			koop.Size = UDim2.fromOffset(112, 42)
			koop.AnchorPoint = Vector2.new(1, 0.5)
			koop.Position = UDim2.new(1, -10, 0.5, 0)
			koop.Parent = rij
			hoek(koop, 10)
			koop.Activated:Connect(function()
				local ok, bericht = R.Koop:InvokeServer(id)
				if ok then
					speel("kopen")
				else
					speel("fout")
				end
				zeg(bericht or "", ok)
			end)
		end
	end
	winkel.Visible = true
end

-- Deuren ------------------------------------------------------------------------------------
type Deur = {
	part: BasePart,
	model: Instance,
	orig: CFrame,
	size: Vector3,
	poort: boolean,
	extra: { { part: BasePart, rel: CFrame, transp: number } },
	hoek: number,
	doel: number,
	opening: BasePart?,
	index: number,
}
local deuren: { [BasePart]: Deur } = {}
local binnen = nil -- de kamer waar je nu in bent
local bezig = false

local function gebouwVan(part: Instance): Instance?
	local m = part.Parent
	if m and m:GetAttribute("BuildingId") then
		return m
	end
	return nil
end

local function zetDeur(d: Deur)
	local cf
	if d.poort then
		-- garagedeur rolt omhoog
		local f = d.hoek / OPEN_HOEK
		cf = d.orig * CFrame.new(0, d.size.Y * 0.45 * f, 0)
		d.part.Size = Vector3.new(d.size.X, math.max(0.2, d.size.Y * (1 - 0.9 * f)), d.size.Z)
		d.part.CFrame = cf
		for _, e in d.extra do
			e.part.LocalTransparencyModifier = f
		end
		return
	end
	-- draaien rond het scharnier aan de linkerkant (naar buiten)
	cf = d.orig * CFrame.new(-d.size.X / 2, 0, 0) * CFrame.Angles(0, d.hoek, 0) * CFrame.new(d.size.X / 2, 0, 0)
	d.part.CFrame = cf
	for _, e in d.extra do
		e.part.CFrame = cf * e.rel
	end
end

local naarBinnen: (Deur) -> ()

local function nieuweDeur(part: Instance)
	if not part:IsA("BasePart") or (part.Name ~= "Deur" and part.Name ~= "Poort") or deuren[part] then
		return
	end
	local model = gebouwVan(part)
	if not model then
		return
	end
	local id = model:GetAttribute("BuildingId")
	local def = Config.ById[id]
	if not def or def.isRoad or def.cat == Config.CatPower then
		return
	end
	-- Poorten alleen als het gebouw geen gewone deur heeft
	if part.Name == "Poort" and model:FindFirstChild("Deur") then
		return
	end
	local d: Deur = {
		part = part,
		model = model,
		orig = part.CFrame,
		size = part.Size,
		poort = part.Name == "Poort",
		extra = {},
		hoek = 0,
		doel = 0,
		opening = nil,
		index = 0,
	}
	-- welke deur van het gebouw is dit? (voor rijtjeshuizen met meerdere deuren)
	local n = 0
	for _, c in model:GetChildren() do
		if c.Name == part.Name and c:IsA("BasePart") then
			n += 1
			if c == part then
				d.index = n
			end
		end
	end
	-- klink, deurstijl of poortlijnen bewegen mee
	for _, c in model:GetChildren() do
		if c:IsA("BasePart") and (c.Name == "Klink" or c.Name == "Deurstijl" or c.Name == "Lijn") then
			local rel = part.CFrame:PointToObjectSpace(c.Position)
			if math.abs(rel.X) <= part.Size.X / 2 + 0.2 and math.abs(rel.Y) <= part.Size.Y / 2 + 0.2 and math.abs(rel.Z) < 0.6 then
				table.insert(d.extra, { part = c, rel = part.CFrame:ToObjectSpace(c.CFrame), transp = c.Transparency })
			end
		end
	end
	-- warm licht achter de deur, alleen te zien als hij open is
	local op = Instance.new("Part")
	op.Name = "Deuropening"
	op.Anchored = true
	op.CanCollide = false
	op.CanQuery = false
	op.CanTouch = false
	op.CastShadow = false
	op.Material = Enum.Material.Neon
	op.Color = Color3.fromRGB(255, 205, 140)
	op.Size = Vector3.new(part.Size.X - 0.05, part.Size.Y - 0.05, 0.05)
	op.CFrame = part.CFrame * CFrame.new(0, 0, 0.16)
	op.Transparency = 1
	op.Parent = model
	d.opening = op
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "NaarBinnen"
	pp.ActionText = "Naar binnen"
	pp.ObjectText = def.name
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 6
	pp.RequiresLineOfSight = false
	pp.KeyboardKeyCode = Enum.KeyCode.F
	pp.GamepadKeyCode = Enum.KeyCode.ButtonY
	pp.Parent = part
	pp.Triggered:Connect(function()
		naarBinnen(d)
	end)
	deuren[part] = d
	part.AncestryChanged:Connect(function()
		if not part:IsDescendantOf(workspace) then
			deuren[part] = nil
			if op.Parent then
				op:Destroy()
			end
		end
	end)
end

for _, p in workspace:GetDescendants() do
	nieuweDeur(p)
end
workspace.DescendantAdded:Connect(function(p)
	if p.Name == "Deur" or p.Name == "Poort" then
		task.defer(nieuweDeur, p)
	end
end)

-- Acties in de kamer --------------------------------------------------------------------------
local zitten: { root: BasePart, hum: Humanoid }? = nil
local schermen: { { part: BasePart, soort: string, label: TextLabel, beeld: Frame, aan: boolean } } = {}

local function opstaan()
	local z = zitten
	if not z then
		return
	end
	zitten = nil
	z.root.Anchored = false
	z.hum.Sit = false
	z.root.CFrame = z.root.CFrame * CFrame.new(0, 0.6, -1.4)
end

local function ga(cf: CFrame, tekstje: string?)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then
		return
	end
	opstaan()
	local zitY = hum.HipHeight * 0.45 + root.Size.Y / 2
	root.Anchored = true
	root.CFrame = cf * CFrame.new(0, zitY, 0)
	hum.Sit = true
	zitten = { root = root, hum = hum }
	zeg(tekstje == "Ga liggen" and "Zzzz... Lekker! (spring om op te staan)" or "Lekker zitten! (spring om op te staan)")
end
UserInputService.JumpRequest:Connect(function()
	if zitten then
		opstaan()
	end
end)

local KANALEN = {
	{ "LOADEN TV", "Het beste van de stad!", Color3.fromRGB(60, 130, 230) },
	{ "VISSEN-JOURNAAL", "De Koning Snoeshaan is gezien in het meer!", Color3.fromRGB(40, 150, 120) },
	{ "STERRENJACHT", "Zoek de gouden sterren op de heuvels!", Color3.fromRGB(230, 160, 30) },
	{ "WEERBERICHT", "Zon! Perfect ziplijn-weer.", Color3.fromRGB(80, 170, 240) },
	{ "RECLAME", "IJsje = sneller lopen! Nu bij de kiosk.", Color3.fromRGB(230, 90, 150) },
	{ "AUTORACES", "Vroem vroem! Wie wint er vandaag?", Color3.fromRGB(210, 60, 60) },
}

local function maakScherm(part: BasePart, soort: string)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 60
	sg.LightInfluence = 0
	local beeld = Instance.new("Frame")
	beeld.Size = UDim2.fromScale(1, 1)
	beeld.BackgroundColor3 = Color3.fromRGB(10, 10, 20)
	beeld.Parent = sg
	local l = tekst(beeld, soort == "tv" and "" or "DE GROTE VISSENFILM", 30, WIT)
	l.Size = UDim2.fromScale(1, 1)
	l.TextScaled = true
	l.TextStrokeTransparency = 0.3
	sg.Parent = part
	local s = { part = part, soort = soort, label = l, beeld = beeld, aan = soort == "film" }
	table.insert(schermen, s)
	return s
end

local DART = { 20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5 }
local VADER_JACOB = { 1, 9 / 8, 5 / 4, 1, 1, 9 / 8, 5 / 4, 1, 5 / 4, 4 / 3, 3 / 2, 5 / 4, 4 / 3, 3 / 2 }

local function knopVoor(a, k)
	local part = a.part :: BasePart
	local pp = Instance.new("ProximityPrompt")
	pp.HoldDuration = 0
	pp.RequiresLineOfSight = false
	pp.MaxActivationDistance = 6
	pp.ObjectText = ""
	pp.Exclusivity = Enum.ProximityPromptExclusivity.OneGlobally -- alleen de dichtstbijzijnde knop
	local soort = a.soort
	if soort == "zit" then
		pp.ActionText = a.tekst or "Ga zitten"
		pp.MaxActivationDistance = 3.5
	elseif soort == "winkel" then
		pp.ActionText = "Winkelen"
		pp.ObjectText = a.naam
		pp.MaxActivationDistance = 8
	elseif soort == "koelkast" then
		pp.ActionText = "Pak een snack"
		pp.ObjectText = "Koelkast"
	elseif soort == "tv" then
		pp.ActionText = "Tv aan"
		pp.ObjectText = "Televisie"
		pp.MaxActivationDistance = 10
		a.scherm = maakScherm(part, "tv")
	elseif soort == "film" then
		a.scherm = maakScherm(part, "film")
		pp:Destroy()
		return
	elseif soort == "tekst" then
		pp.ActionText = a.knop or "Bekijk"
	elseif soort == "dart" then
		pp.ActionText = "Gooi een pijltje"
		pp.ObjectText = "Dartbord"
		pp.MaxActivationDistance = 12
	elseif soort == "piano" then
		pp.ActionText = "Speel een liedje"
	elseif soort == "rennen" then
		pp.ActionText = "Rennen!"
		pp.ObjectText = "Loopband"
	elseif soort == "bel" then
		pp.ActionText = "Druk op de bel"
		pp.ObjectText = "Receptie"
	end
	pp.Parent = part
	pp.Triggered:Connect(function()
		if soort == "zit" then
			ga(a.cf, a.tekst)
		elseif soort == "winkel" then
			openWinkel(a.naam, a.items)
		elseif soort == "koelkast" then
			local ok, bericht = R.Snack:InvokeServer()
			speel(ok and "kies" or "fout")
			zeg(bericht, ok)
		elseif soort == "tv" then
			local s = a.scherm
			s.aan = not s.aan
			pp.ActionText = s.aan and "Tv uit" or "Tv aan"
			speel("klik")
			if not s.aan then
				s.label.Text = ""
				s.beeld.BackgroundColor3 = Color3.fromRGB(10, 10, 20)
			end
		elseif soort == "tekst" then
			local lijst = a.teksten or { "..." }
			zeg(lijst[math.random(1, #lijst)])
			speel("kies")
		elseif soort == "dart" then
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				local pijl = Instance.new("Part")
				pijl.Size = Vector3.new(0.1, 0.1, 0.6)
				pijl.Color = Color3.fromRGB(220, 40, 40)
				pijl.Anchored = true
				pijl.CanCollide = false
				pijl.CanQuery = false
				local doel = part.Position + Vector3.new(0, (math.random() - 0.5) * 1.2, (math.random() - 0.5) * 1.2)
				pijl.CFrame = CFrame.lookAt(root.Position, doel)
				pijl.Parent = binnen and binnen.map or workspace
				TweenService:Create(pijl, TweenInfo.new(0.35), { CFrame = CFrame.lookAt(doel, doel + (doel - root.Position).Unit) }):Play()
				task.delay(3, function()
					pijl:Destroy()
				end)
			end
			task.wait(0.35)
			local r = math.random()
			local punten, uitleg
			if r < 0.06 then
				punten, uitleg = 50, "ROOS! 50 punten!"
			elseif r < 0.15 then
				punten = DART[math.random(1, 20)] * 3
				uitleg = "Triple! " .. punten .. " punten!"
			elseif r < 0.25 then
				punten, uitleg = 0, "Mis! Het pijltje ligt op de grond."
			else
				punten = DART[math.random(1, 20)]
				uitleg = punten .. " punten."
			end
			speel(punten >= 50 and "feest" or "kies", { toon = 0.9 + math.random() * 0.2 })
			zeg(uitleg, punten > 0)
		elseif soort == "piano" then
			zeg("Tingeling... je speelt 'Vader Jacob'!")
			for _, toon in VADER_JACOB do
				speel("kies", { toon = toon * 0.9 })
				task.wait(0.28)
			end
		elseif soort == "rennen" then
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not root or not hum then
				return
			end
			opstaan()
			zeg("Rennen, rennen, rennen!")
			local plek = a.cf * CFrame.new(0, hum.HipHeight + root.Size.Y / 2, 0)
			local tot = os.clock() + 5
			while os.clock() < tot and root.Parent and binnen do
				hum:Move(plek.LookVector)
				root.CFrame = plek
				root.AssemblyLinearVelocity = plek.LookVector * 12
				RunService.Heartbeat:Wait()
			end
			hum:Move(Vector3.zero)
			zeg("Pfoe! Je rende " .. math.random(300, 900) .. " meter. Sportief!")
		elseif soort == "bel" then
			speel("klik", { toon = 1.6 })
			zeg("Ping! 'Welkom in Hotel Loaden! Alle kamers zijn helaas vol.'")
		end
	end)
end

-- Schermen laten bewegen (tv's en de bioscoopfilm)
local filmVis: TextLabel? = nil
task.spawn(function()
	local kanaal = 1
	while true do
		task.wait(2.5)
		kanaal = kanaal % #KANALEN + 1
		for _, s in schermen do
			if s.part.Parent and s.aan and s.soort == "tv" then
				local k = KANALEN[(kanaal + math.floor(s.part.Position.X)) % #KANALEN + 1]
				s.beeld.BackgroundColor3 = k[3]
				s.label.Text = k[1] .. "\n" .. k[2]
			end
		end
	end
end)
RunService.RenderStepped:Connect(function()
	if not binnen then
		return
	end
	local t = os.clock()
	for _, s in schermen do
		if s.soort == "film" and s.part.Parent then
			-- een zee met een vis die heen en weer zwemt, en af en toe een titel
			local fase = math.floor(t / 6) % 3
			s.beeld.BackgroundColor3 = Color3.fromRGB(40, 120, 200):Lerp(Color3.fromRGB(20, 50, 120), (math.sin(t) + 1) / 4)
			if not filmVis or filmVis.Parent ~= s.beeld then
				filmVis = tekst(s.beeld, "🐟", 80, WIT)
				local fv = filmVis :: TextLabel
				fv.Size = UDim2.fromScale(0.25, 0.4)
				fv.TextScaled = true
				fv.AnchorPoint = Vector2.new(0.5, 0.5)
			end
			local fv = filmVis :: TextLabel
			fv.Position = UDim2.fromScale(0.5 + math.sin(t * 0.7) * 0.38, 0.6 + math.sin(t * 2.3) * 0.08)
			fv.Rotation = math.cos(t * 0.7) > 0 and 0 or 180
			s.label.Text = fase == 0 and "DE GROTE VISSENFILM" or (fase == 1 and "Deel 2: De Koning keert terug" or "")
			s.label.Size = UDim2.fromScale(1, 0.3)
		end
	end
end)

-- Naar binnen en naar buiten -------------------------------------------------------------------
local oudeZoom = 0
local oudeUI: { ScreenGui } = {}

local function naarBuiten()
	local b = binnen
	if not b or bezig then
		return
	end
	bezig = true
	opstaan()
	winkel.Visible = false
	vervaag(0, 0.2)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = false
		local kijk = b.kijk
		local p = b.deurPos + kijk * 2.4
		char:PivotTo(CFrame.lookAt(p, p + kijk))
		root.AssemblyLinearVelocity = Vector3.zero
	end
	b.map:Destroy()
	table.clear(schermen)
	filmVis = nil
	binnen = nil
	player.CameraMaxZoomDistance = oudeZoom
	for _, g in oudeUI do
		g.Enabled = true
	end
	oudeUI = {}
	vervaag(1, 0.3)
	-- de deur gaat vanzelf weer dicht als je wegloopt
	bezig = false
end

naarBinnen = function(d: Deur)
	if binnen or bezig then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 or hum.Sit then
		return
	end
	bezig = true
	d.doel = OPEN_HOEK
	speel("deur", { toon = 1.15 })
	vervaag(0, 0.25)
	local model = d.model
	local def = Config.ById[model:GetAttribute("BuildingId")]
	local gx = model:GetAttribute("GX") or 0
	local gz = model:GetAttribute("GZ") or 0
	local kijk = d.orig.LookVector
	kijk = Vector3.new(kijk.X, 0, kijk.Z).Unit
	local deurPos = d.orig.Position - Vector3.new(0, d.size.Y / 2, 0)
	local arch = def and def.arch or "Standaard"
	local maat = Interieur.Maat[arch] or { 28, 22, 8 }
	local midden = Vector3.new(deurPos.X, HOOGTE, deurPos.Z) - kijk * (maat[2] / 2)
	local origin = CFrame.lookAt(midden, midden + kijk)
	local map = Instance.new("Model")
	map.Name = "Binnen"
	map.Parent = workspace
	local seed = (gx * 7919 + gz * 104729 + d.index * 31) % 2147483 + (def and def.variant or 0)
	local ok, info = pcall(Interieur.Bouw, {
		arch = arch,
		naam = def and def.name or "Gebouw",
		kleur = def and def.color or Color3.fromRGB(240, 230, 210),
		seed = seed,
	}, origin, map)
	if not ok then
		warn("Interieur bouwen mislukt:", info)
		map:Destroy()
		vervaag(1)
		bezig = false
		return
	end
	binnen = { map = map, info = info, deur = d, kijk = kijk, deurPos = deurPos }
	for _, a in info.acties do
		knopVoor(a, binnen)
	end
	-- uitgang: knop op het daglicht in de deur
	if info.uitgangPart then
		local pp = Instance.new("ProximityPrompt")
		pp.ActionText = "Naar buiten"
		pp.ObjectText = ""
		pp.HoldDuration = 0
		pp.MaxActivationDistance = 6
		pp.RequiresLineOfSight = false
		pp.KeyboardKeyCode = Enum.KeyCode.F
		pp.Parent = info.uitgangPart
		pp.Triggered:Connect(naarBuiten)
	end
	-- naar binnen zetten, met je gezicht de kamer in
	local p = info.binnen.Position + Vector3.new(0, hum.HipHeight + root.Size.Y / 2 + 0.3, 0)
	char:PivotTo(CFrame.lookAt(p, p - kijk))
	root.AssemblyLinearVelocity = Vector3.zero
	oudeZoom = player.CameraMaxZoomDistance
	player.CameraMaxZoomDistance = math.min(oudeZoom, 16)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if pg then
		for _, naam in { "StadUI" } do
			local g = pg:FindFirstChild(naam)
			if g and g:IsA("ScreenGui") and g.Enabled then
				g.Enabled = false
				table.insert(oudeUI, g)
			end
		end
	end
	task.wait(0.1)
	vervaag(1, 0.35)
	bezig = false
	zeg("Welkom in " .. (def and def.name or "dit gebouw") .. "!")
end

player.CharacterAdded:Connect(function()
	if binnen then
		binnen.map:Destroy()
		table.clear(schermen)
		binnen = nil
		player.CameraMaxZoomDistance = oudeZoom
		for _, g in oudeUI do
			g.Enabled = true
		end
		oudeUI = {}
	end
	zitten = nil
	winkel.Visible = false
	zwart.BackgroundTransparency = 1
	bezig = false
end)

-- Elke frame: deuren open/dicht en kijken of je naar binnen of buiten loopt ---------------------
RunService.Heartbeat:Connect(function(dt)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then
		return
	end
	local pos = root.Position
	local beweeg = hum.MoveDirection
	for _, d in deuren do
		local afstand = (d.orig.Position - pos).Magnitude
		if not binnen then
			if afstand < 7 and d.doel == 0 then
				d.doel = OPEN_HOEK
				speel("deur", { toon = 1.2, vol = 0.5 })
			elseif afstand > 9.5 then
				d.doel = 0
			end
		end
		if d.hoek ~= d.doel then
			local stap = dt * 4.5
			if d.hoek < d.doel then
				d.hoek = math.min(d.doel, d.hoek + stap)
			else
				d.hoek = math.max(d.doel, d.hoek - stap)
			end
			zetDeur(d)
			if d.opening then
				d.opening.Transparency = d.hoek > 0.2 and 0.15 or 1
			end
		end
		-- door de open deur lopen = naar binnen
		if not binnen and not bezig and afstand < 4 and d.hoek > 1.0 then
			local rel = d.orig:PointToObjectSpace(pos)
			local naarDeur = beweeg:Dot(-d.orig.LookVector)
			if math.abs(rel.X) < d.size.X / 2 + 0.5 and rel.Z > -1.6 and rel.Z < 1.5 and naarDeur > 0.4 then
				task.spawn(naarBinnen, d)
			end
		end
	end
	if binnen and not bezig then
		local u = binnen.info.uitgang
		local rel = u:PointToObjectSpace(pos)
		local naarBuitenToe = beweeg:Dot(u.LookVector)
		if (math.abs(rel.X) < 1.4 and rel.Z > -0.5 and rel.Z < 1.3 and naarBuitenToe > 0.4) or pos.Y < HOOGTE - 25 then
			task.spawn(naarBuiten)
		end
	end
end)
