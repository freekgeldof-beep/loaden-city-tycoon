-- Verkeer: af en toe rijden er autootjes en busjes over je wegen en bruggen.
-- Dit gebeurt alleen op je eigen scherm, zodat de server er niets van merkt.
-- Hoe meer weg je hebt, hoe meer auto's er rijden (maximaal MAX tegelijk).
-- Ga voor een auto staan: hij stopt en je kunt vriendelijk vragen of je mag rijden.
-- Onderaan staat ook het zelf rijden in een auto (geparkeerd of geleend).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Autos = require(ReplicatedStorage.Shared:WaitForChild("Autos"))
local remotes = ReplicatedStorage:WaitForChild("CityRemotes")
local player = Players.LocalPlayer

local CS = Config.CellSize
local SNELHEID = 14 -- studs per seconde
local BAAN = 1.7 -- we rijden rechts: zoveel studs naast het midden van de weg
local WEGHOOGTE = 0.6 -- bovenkant van het asfalt
local MAX = 30 -- nooit meer auto's dan dit
local WEG_PER_AUTO = 3 -- per 3 stukken weg mag er een auto bij

local DIRS = { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) }

local carFolder = Instance.new("Folder")
carFolder.Name = "Verkeer"
carFolder.Parent = workspace

-- Welke vakjes zijn weg? We lezen de eigen stad uit (de server zet BuildingId, GX en GZ).
local wegen: { [string]: boolean } = {}
local wegModel: { [string]: Instance } = {} -- om te zien of er een stoplicht staat
local wegLijst: { Vector3 } = {}
local vuil = true
local stad: Instance? = nil

local function k(x: number, z: number): string
	return x .. "," .. z
end

local function isWeg(x: number, z: number): boolean
	return wegen[k(x, z)] == true
end

local function wegenLezen()
	wegen, wegLijst, wegModel = {}, {}, {}
	if stad then
		for _, m in stad:GetChildren() do
			local def = Config.ById[m:GetAttribute("BuildingId") or ""]
			if def and def.isRoad then -- alle soorten wegen (straat, laan, snelweg...)
				local gx, gz = m:GetAttribute("GX"), m:GetAttribute("GZ")
				if gx and gz then
					wegen[k(gx, gz)] = true
					wegModel[k(gx, gz)] = m
					table.insert(wegLijst, Vector3.new(gx, 0, gz))
				end
			end
		end
	end
	vuil = false
end

task.spawn(function()
	while not stad do
		stad = workspace:FindFirstChild("Stad_" .. player.Name)
		if not stad then
			task.wait(1)
		end
	end
	local function markeer()
		vuil = true
	end
	stad.ChildAdded:Connect(markeer)
	stad.ChildRemoved:Connect(markeer)
	vuil = true
end)

local ANTWOORDEN = {
	"Natuurlijk! Veel plezier 😊",
	"Tuurlijk, rij voorzichtig!",
	"Ga je gang, ik loop wel 🚶",
	"Leuk dat je het vraagt. Hier, de sleutels!",
}

local vraag -- (hieronder) vraagt de bestuurder of je mag rijden

-- Een auto (of soms een busje) van een paar blokjes, met dezelfde bouwtekening als de server.
local function maakAuto()
	local model, kleurNr = Autos.Kies()
	local auto = { parts = {}, offsets = {}, base = {}, model = model, kleurNr = kleurNr }
	for i, o in Autos.Onderdelen(model, Autos.Kleur(kleurNr)) do
		local p = Autos.MaakBlok(o)
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = i <= 2
		p.Transparency = 1 -- eerst onzichtbaar, daarna langzaam tevoorschijn
		p.Parent = carFolder
		table.insert(auto.parts, p)
		table.insert(auto.offsets, o[4])
		table.insert(auto.base, o[7])
	end
	-- Knop om de bestuurder iets te vragen (alleen als je dichtbij staat)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Mag ik rijden?"
	prompt.ObjectText = "Vraag de bestuurder"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = auto.parts[1]
	prompt.Triggered:Connect(function()
		vraag(auto)
	end)
	auto.prompt = prompt
	return auto
end

local autos = {}

-- Stoplichten ----------------------------------------------------------------------------
-- Mag een auto die in richting `dir` rijdt het kruispunt op vakje (x, z) op?
local function groenVoor(x: number, z: number, dir: Vector3): boolean
	local m = wegModel[k(x, z)]
	if not (m and m.Parent and m:GetAttribute("Stoplicht")) then
		return true
	end
	local as = math.abs(dir.X) > 0.5 and "x" or "z"
	return Config.Stoplicht(workspace:GetServerTimeNow(), x, z, as) == "groen"
end

-- Lampjes aan en uit zetten (iedereen ziet dezelfde kleur, want het hangt van de servertijd af).
task.spawn(function()
	while true do
		task.wait(0.25)
		local t = workspace:GetServerTimeNow()
		for _, m in wegModel do
			if m.Parent and m:GetAttribute("Stoplicht") then
				local gx, gz = m:GetAttribute("GX"), m:GetAttribute("GZ")
				for _, lamp in m:GetChildren() do
					local as = lamp:GetAttribute("As")
					if as and gx and gz then
						local aan = Config.Stoplicht(t, gx, gz, as) == lamp:GetAttribute("Kleur")
						lamp.Transparency = aan and 0 or 0.6
					end
				end
			end
		end
	end
end)

-- Welke kant gaat de auto op na dit vakje? Liefst rechtdoor, nooit terug.
local function kiesRichting(x: number, z: number, binnen: Vector3): Vector3?
	local opties = {}
	for _, d in DIRS do
		if d ~= -binnen and isWeg(x + d.X, z + d.Z) then
			table.insert(opties, d)
			if d == binnen then
				table.insert(opties, d) -- rechtdoor telt dubbel
			end
		end
	end
	if #opties == 0 then
		return nil
	end
	return opties[math.random(#opties)]
end

local function nieuweAuto()
	if #wegLijst == 0 then
		return
	end
	-- Een paar keer proberen een stuk weg te vinden met een buurweg
	for _ = 1, 6 do
		local c = wegLijst[math.random(#wegLijst)]
		local buren = {}
		for _, d in DIRS do
			if isWeg(c.X - d.X, c.Z - d.Z) then
				table.insert(buren, d)
			end
		end
		local midden = Vector3.new((c.X + 0.5) * CS, WEGHOOGTE, (c.Z + 0.5) * CS)
		local bezet = false
		for _, b in autos do
			if b.cf and (b.cf.Position - midden).Magnitude < 7 then
				bezet = true
				break
			end
		end
		if #buren > 0 and not bezet then
			local binnen = buren[math.random(#buren)]
			local uit = kiesRichting(c.X, c.Z, binnen)
			if uit then
				local auto = maakAuto()
				auto.cell = c
				auto.binnen = binnen
				auto.uit = uit
				auto.t = 0
				auto.zicht = 0
				auto.weg = false
				auto.over = math.random(20, 60) -- zoveel vakjes rijdt hij, dan gaat hij "naar huis"
				table.insert(autos, auto)
				return
			end
		end
	end
end

local function opruimen(auto)
	for _, p in auto.parts do
		p:Destroy()
	end
end

local cfs = {}
local volgende = 0

local rijdt = false -- zit de speler zelf in een auto?
local mijnPlek: Vector3? = nil -- waar staat de speler (om auto's te laten stoppen)

RunService.Heartbeat:Connect(function(dt)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	mijnPlek = hrp and not rijdt and hrp.Position or nil
	if vuil then
		wegenLezen()
	end
	local doel = #wegLijst >= 2 and math.min(MAX, math.ceil(#wegLijst / WEG_PER_AUTO)) or 0
	volgende -= dt
	if volgende <= 0 then
		volgende = 0.3 + math.random() * 0.6 -- regelmatig een nieuwe auto
		if #autos < doel then
			nieuweAuto()
		end
	end

	for i = #autos, 1, -1 do
		local a = autos[i]
		-- Weg onder de auto gesloopt? Dan verdwijnt hij.
		if not isWeg(a.cell.X, a.cell.Z) then
			a.weg = true
		end
		a.zicht = math.clamp(a.zicht + (a.weg and -dt or dt) * 2, 0, 1)
		if a.weg and a.zicht <= 0 then
			opruimen(a)
			table.remove(autos, i)
			continue
		end
		local midden = Vector3.new((a.cell.X + 0.5) * CS, WEGHOOGTE, (a.cell.Z + 0.5) * CS)
		local p0 = midden - a.binnen * (CS / 2)
		local p2 = midden + a.uit * (CS / 2)
		local lengte = a.binnen == a.uit and CS or CS * 0.8
		-- Staat er iemand voor de auto? Dan stopt hij (zo kun je een auto aanhouden).
		local wacht = a.gestopt
		if not wacht and mijnPlek and a.cf then
			local voor = a.cf.Position + a.cf.LookVector * 4
			wacht = (Vector3.new(mijnPlek.X, voor.Y, mijnPlek.Z) - voor).Magnitude < 4.5
		end
		-- Rijdt er vlak voor ons een auto dezelfde kant op? Dan even wachten (geen botsingen).
		if not wacht and a.cf and not a.weg then
			local voor = a.cf.Position + a.cf.LookVector * 5
			for _, b in autos do
				if b ~= a and b.cf and not b.weg and (b.cf.Position - voor).Magnitude < 3.2 and b.cf.LookVector:Dot(a.cf.LookVector) > 0.3 then
					wacht = true
					break
				end
			end
		end
		-- Rood of oranje stoplicht op het volgende vakje? Dan wachten voor de streep.
		if not wacht and not a.weg and a.t >= 0.6 and a.t < 1 then
			local volgend = a.cell + a.uit
			if not groenVoor(volgend.X, volgend.Z, a.uit) then
				wacht = true
			end
		end
		if (not a.weg or a.zicht > 0) and not wacht then
			a.t += SNELHEID * dt / lengte
		end
		if a.t >= 1 then
			-- Door naar het volgende vakje
			local volgendVak = a.cell + a.uit
			a.over -= 1
			if not isWeg(volgendVak.X, volgendVak.Z) or a.over <= 0 then
				a.weg = true
				a.t = 1
			else
				local uit = kiesRichting(volgendVak.X, volgendVak.Z, a.uit)
				if uit then
					a.cell, a.binnen, a.uit, a.t = volgendVak, a.uit, uit, a.t - 1
				else
					a.weg = true -- doodlopende weg: de auto verdwijnt
					a.t = 1
				end
			end
			midden = Vector3.new((a.cell.X + 0.5) * CS, WEGHOOGTE, (a.cell.Z + 0.5) * CS)
			p0 = midden - a.binnen * (CS / 2)
			p2 = midden + a.uit * (CS / 2)
		end
		-- Mooie bocht door het midden van het vakje (een Bezier-boogje)
		local t = math.clamp(a.t, 0, 1)
		local pos = (1 - t) ^ 2 * p0 + 2 * (1 - t) * t * midden + t ^ 2 * p2
		local richting = 2 * (1 - t) * (midden - p0) + 2 * t * (p2 - midden)
		if richting.Magnitude < 0.01 then
			richting = a.uit
		end
		richting = richting.Unit
		local rechts = Vector3.new(-richting.Z, 0, richting.X)
		pos += rechts * BAAN
		local cf = CFrame.lookAt(pos, pos + richting)
		a.cf = cf
		a.prompt.Enabled = not rijdt and not a.weg
		table.clear(cfs)
		for j, p in a.parts do
			cfs[j] = cf * a.offsets[j]
			p.Transparency = 1 - (1 - a.base[j]) * a.zicht
		end
		workspace:BulkMoveTo(a.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

-- Vriendelijk vragen ----------------------------------------------------------------------
local function tekstballon(part: BasePart, tekst: string)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(220, 50)
	bb.StudsOffset = Vector3.new(0, 3.5, 0)
	bb.AlwaysOnTop = true
	bb.Adornee = part
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundColor3 = Color3.new(1, 1, 1)
	l.TextColor3 = Color3.fromRGB(40, 40, 90)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = tekst
	l.Parent = bb
	Instance.new("UICorner", l).CornerRadius = UDim.new(0, 12)
	bb.Parent = part
end

vraag = function(auto)
	if auto.gestopt or rijdt or not auto.cf then
		return
	end
	auto.gestopt = true
	auto.prompt.Enabled = false
	tekstballon(auto.parts[1], ANTWOORDEN[math.random(#ANTWOORDEN)])
	task.wait(1.2)
	-- De server zet een echte auto neer op dezelfde plek, en jij stapt in
	local midden = auto.cf.Position - auto.cf.RightVector * BAAN
	local ok = remotes:WaitForChild("VraagAuto"):InvokeServer(CFrame.lookAt(midden, midden + auto.cf.LookVector) + auto.cf.RightVector * BAAN, auto.model, auto.kleurNr)
	if ok then
		-- Deze auto (alleen op jouw scherm) is nu van jou: hij verdwijnt meteen
		for _, p in auto.parts do
			p.Transparency = 1
		end
		auto.weg = true
		auto.zicht = 0
	else
		auto.gestopt = false
		auto.prompt.Enabled = true
	end
end

-- Zelf rijden -------------------------------------------------------------------------------
-- Pijltjes of WASD (of de stuurknuppel op je telefoon): W/omhoog = gas, S/omlaag = rem en achteruit,
-- A/D = sturen. Springen = uitstappen.
local MAXV = 36 -- studs per seconde
local ACHTERUIT = 10
local controls = nil
task.spawn(function()
	local ok, mod = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
	end)
	if ok and mod then
		controls = mod:GetControls()
	end
end)

local snelheid = 0
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = false

local function rijHulp(auto: Model, dt: number)
	local root = auto.PrimaryPart
	if not root then
		return
	end
	local mv = controls and controls:GetMoveVector() or Vector3.zero
	local gas, stuur = -mv.Z, mv.X
	if gas > 0.1 then
		if snelheid < 0 then
			snelheid = math.min(0, snelheid + 40 * dt)
		else
			snelheid = math.min(MAXV, snelheid + 16 * dt * gas)
		end
	elseif gas < -0.1 then
		if snelheid > 0 then
			snelheid = math.max(0, snelheid - 40 * dt) -- remmen
		else
			snelheid = math.max(-ACHTERUIT, snelheid - 10 * dt)
		end
	else
		-- uitrollen
		local rem = math.min(math.abs(snelheid), 8 * dt)
		snelheid -= rem * math.sign(snelheid)
	end

	local rompY = auto:GetAttribute("RompY") or 1.35
	local lengte = auto:GetAttribute("Lengte") or 5.4
	local look = root.CFrame.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	yaw -= stuur * 1.9 * dt * math.clamp(snelheid / 10, -1, 1)
	local richting = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
	local basis = root.Position - Vector3.new(0, rompY, 0)
	local nieuw = basis + richting * snelheid * dt

	rayParams.FilterDescendantsInstances = { auto, player.Character, carFolder }
	-- Botsen we ergens tegenaan (een gebouw, een boom)? Dan stoppen we.
	if math.abs(snelheid) > 0.01 then
		local vooruit = richting * math.sign(snelheid)
		local hit = workspace:Raycast(basis + Vector3.new(0, 1.3, 0), vooruit * (math.abs(snelheid * dt) + lengte / 2 + 0.3), rayParams)
		if hit and hit.Instance ~= workspace.Terrain then
			snelheid = 0
			nieuw = basis
		end
	end
	-- De grond onder de auto: weg, brug, gras of heuvel. Niet het water in!
	local grond = workspace:Raycast(nieuw + Vector3.new(0, 6, 0), Vector3.new(0, -30, 0), rayParams)
	if not grond or grond.Material == Enum.Material.Water or grond.Position.Y - basis.Y > 2.5 then
		snelheid = 0
		nieuw = basis
	else
		nieuw = Vector3.new(nieuw.X, grond.Position.Y, nieuw.Z)
	end
	root.CFrame = CFrame.new(nieuw + Vector3.new(0, rompY, 0)) * CFrame.Angles(0, yaw, 0)
	root.AssemblyLinearVelocity = richting * snelheid
	root.AssemblyAngularVelocity = Vector3.zero
end

RunService.Heartbeat:Connect(function(dt)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	local auto = seat and seat.Name == "Bestuurder" and seat.Parent
	if auto and auto:IsA("Model") and auto:GetAttribute("Rijdbaar") then
		rijdt = true
		rijHulp(auto, dt)
	else
		rijdt = false
		snelheid = 0
	end
end)
