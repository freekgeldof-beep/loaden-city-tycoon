-- Verkeer: af en toe rijden er autootjes en busjes over je wegen en bruggen.
-- Dit gebeurt alleen op je eigen scherm, zodat de server er niets van merkt.
-- Hoe meer weg je hebt, hoe meer auto's er rijden (maximaal MAX tegelijk).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local player = Players.LocalPlayer

local CS = Config.CellSize
local SNELHEID = 14 -- studs per seconde
local BAAN = 1.5 -- we rijden rechts: zoveel studs naast het midden van de weg
local WEGHOOGTE = 0.6 -- bovenkant van het asfalt
local MAX = 12 -- nooit meer auto's dan dit
local WEG_PER_AUTO = 10 -- per 10 stukken weg mag er een auto bij

local KLEUREN = {
	Color3.fromRGB(220, 60, 50),
	Color3.fromRGB(60, 120, 220),
	Color3.fromRGB(255, 200, 40),
	Color3.fromRGB(80, 180, 90),
	Color3.fromRGB(245, 245, 245),
	Color3.fromRGB(40, 40, 50),
	Color3.fromRGB(255, 140, 40),
	Color3.fromRGB(170, 90, 200),
}
local DIRS = { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) }

local carFolder = Instance.new("Folder")
carFolder.Name = "Verkeer"
carFolder.Parent = workspace

-- Welke vakjes zijn weg? We lezen de eigen stad uit (de server zet BuildingId, GX en GZ).
local wegen: { [string]: boolean } = {}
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
	wegen, wegLijst = {}, {}
	if stad then
		for _, m in stad:GetChildren() do
			if m:GetAttribute("BuildingId") == "Road" then
				local gx, gz = m:GetAttribute("GX"), m:GetAttribute("GZ")
				if gx and gz then
					wegen[k(gx, gz)] = true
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

-- Een auto (of soms een busje) van een paar blokjes. Voorkant = -Z.
local function maakAuto()
	local bus = math.random() < 0.15
	local L = bus and 6.6 or 4.4
	local W = 2.6
	local H = bus and 2.6 or 1.2
	local kleur = bus and Color3.fromRGB(255, 205, 40) or KLEUREN[math.random(#KLEUREN)]
	local auto = { parts = {}, offsets = {}, base = {} }
	local function blok(name, size, offset, color, material, transparency)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Size = size
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.Transparency = 1 -- eerst onzichtbaar, daarna langzaam tevoorschijn
		p.Parent = carFolder
		table.insert(auto.parts, p)
		table.insert(auto.offsets, CFrame.new(offset))
		table.insert(auto.base, transparency or 0)
	end
	blok("Wielen", Vector3.new(W + 0.2, 0.9, L - 1.6), Vector3.new(0, 0.45, 0), Color3.fromRGB(30, 30, 30))
	blok("Romp", Vector3.new(W, H, L), Vector3.new(0, 0.6 + H / 2, 0), kleur)
	if bus then
		blok("Ramen", Vector3.new(W + 0.05, 0.8, L - 1.2), Vector3.new(0, 0.6 + H - 0.7, 0.2), Color3.fromRGB(170, 215, 255), Enum.Material.Glass, 0.1)
	else
		blok("Cabine", Vector3.new(W - 0.3, 0.9, L * 0.5), Vector3.new(0, 0.6 + H + 0.45, 0.3), Color3.fromRGB(170, 215, 255), Enum.Material.Glass, 0.15)
	end
	blok("Lampen", Vector3.new(W - 0.6, 0.3, 0.1), Vector3.new(0, 0.6 + H * 0.5, -L / 2 - 0.05), Color3.fromRGB(255, 245, 200), Enum.Material.Neon)
	return auto
end

local autos = {}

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
		if #buren > 0 then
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

RunService.Heartbeat:Connect(function(dt)
	if vuil then
		wegenLezen()
	end
	local doel = #wegLijst >= 4 and math.min(MAX, math.ceil(#wegLijst / WEG_PER_AUTO)) or 0
	volgende -= dt
	if volgende <= 0 then
		volgende = 1.5 + math.random() * 3 -- af en toe een nieuwe auto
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
		if not a.weg or a.zicht > 0 then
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
		table.clear(cfs)
		for j, p in a.parts do
			cfs[j] = cf * a.offsets[j]
			p.Transparency = 1 - (1 - a.base[j]) * a.zicht
		end
		workspace:BulkMoveTo(a.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
