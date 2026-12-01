-- Geluid (client): knoppen, munten, sfeer (vogels en stad), auto's en de geluid-aan/uit-knop.
-- Bouwen, slopen en wegen krijgen hun geluid vanuit Client (Geluid.Actie),
-- botsen en toeteren van het verkeer vanuit Verkeer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Geluid = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Geluid"))
local remotes = ReplicatedStorage:WaitForChild("CityRemotes")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

Geluid.Laden()

-- Knoppen: elke knop in het spel maakt een klikje ----------------------------------------
local geklikt = setmetatable({}, { __mode = "k" })
local function knop(b: Instance)
	if b:IsA("GuiButton") and not geklikt[b] and not b:GetAttribute("GeenKlik") then
		geklikt[b] = true
		b.Activated:Connect(function()
			if b.Name == "Inklappen" then
				Geluid.Speel("inklap")
			else
				Geluid.Speel("klik")
			end
		end)
	end
end
for _, d in playerGui:GetDescendants() do
	knop(d)
end
playerGui.DescendantAdded:Connect(knop)

-- Geld en meldingen ----------------------------------------------------------------------
-- Inkomen komt elke seconde binnen. Een muntgeluidje elke seconde is te veel,
-- dus we sparen het op en laten het ongeveer elke 8 seconden rinkelen.
local vorigeMunten: number? = nil
local verdiend = 0
local laatsteRinkel = os.clock()
local vorigeTier: number? = nil
local vorigeMelding: string? = nil

remotes:WaitForChild("State").OnClientEvent:Connect(function(st)
	if type(st) ~= "table" then
		return
	end
	local munten = tonumber(st.coins)
	if munten then
		if vorigeMunten and munten > vorigeMunten then
			verdiend += munten - vorigeMunten
		end
		vorigeMunten = munten
	end
	if verdiend > 0 and os.clock() - laatsteRinkel > 8 then
		laatsteRinkel = os.clock()
		verdiend = 0
		Geluid.Speel("munten", { vol = 0.8 })
	end
	-- Je stad gaat een niveau omhoog (dorp -> stad -> ...): feest!
	local tier = tonumber(st.tier)
	if tier then
		if vorigeTier and tier > vorigeTier then
			Geluid.Speel("feest")
		end
		vorigeTier = tier
	end
	if st.notice and st.notice ~= vorigeMelding then
		Geluid.Speel("melding")
	end
	vorigeMelding = st.notice
end)

-- Sfeer: vogeltjes overdag, verkeer in de verte als je stad groeit -------------------------
local vogels = Geluid.Maak("vogels", { lus = true, vol = 0 })
local stad = Geluid.Maak("stad", { lus = true, vol = 0 })
if vogels then
	vogels:Play()
end
if stad then
	stad:Play()
end
local inwoners = 0
remotes.State.OnClientEvent:Connect(function(st)
	if type(st) == "table" and tonumber(st.pop) then
		inwoners = tonumber(st.pop) :: number
	end
end)

local function zetSfeer()
	local t = Lighting.ClockTime
	-- 1 midden op de dag, 0 midden in de nacht
	local dag = math.clamp((math.min(t - 5, 19 - t)) / 2, 0, 1)
	local groot = math.clamp(inwoners / 1500, 0, 1) -- hoe groter de stad, hoe meer stadsgeluid
	local info = TweenInfo.new(2, Enum.EasingStyle.Sine)
	if vogels then
		local doel = Geluid.Lijst.vogels.vol * (0.08 + 0.92 * dag) * (1 - 0.5 * groot)
		TweenService:Create(vogels, info, { Volume = doel }):Play()
	end
	if stad then
		local doel = Geluid.Lijst.stad.vol * (0.15 + 0.85 * groot) * (0.6 + 0.4 * dag)
		TweenService:Create(stad, info, { Volume = doel }):Play()
	end
end
task.spawn(function()
	while true do
		zetSfeer()
		task.wait(2)
	end
end)

-- Auto rijden: deur, starten, motor (hoger bij meer gas) en toeteren -------------------------
local MAXV = 36 -- zelfde topsnelheid als in Verkeer
local motor: Sound? = nil
local mijnAuto: Model? = nil

local toetGui = Instance.new("ScreenGui")
toetGui.Name = "ToeterKnop"
toetGui.ResetOnSpawn = false
toetGui.Enabled = false
toetGui.Parent = playerGui
local toetKnop = Instance.new("TextButton")
toetKnop.Name = "Toeter"
toetKnop:SetAttribute("GeenKlik", true)
toetKnop.Size = UDim2.fromOffset(84, 84)
toetKnop.AnchorPoint = Vector2.new(1, 0.5)
toetKnop.Position = UDim2.new(1, -24, 0.45, 0)
toetKnop.BackgroundColor3 = Color3.fromRGB(255, 217, 15)
toetKnop.TextColor3 = Color3.fromRGB(40, 40, 90)
toetKnop.Font = Enum.Font.FredokaOne
toetKnop.TextSize = 18
toetKnop.Text = "📯\nTOET (H)"
toetKnop.Parent = toetGui
Instance.new("UICorner", toetKnop).CornerRadius = UDim.new(1, 0)
local rand = Instance.new("UIStroke")
rand.Thickness = 3
rand.Color = Color3.fromRGB(40, 40, 90)
rand.Parent = toetKnop

local laatsteToet = 0
local function toeter()
	if not mijnAuto or os.clock() - laatsteToet < 0.35 then
		return
	end
	laatsteToet = os.clock()
	Geluid.Op("toeter", mijnAuto.PrimaryPart)
	-- klein sprongetje van de knop
	toetKnop.Size = UDim2.fromOffset(94, 94)
	TweenService:Create(toetKnop, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(84, 84) }):Play()
end
toetKnop.Activated:Connect(toeter)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.H then
		toeter()
	end
end)

local function instappen(auto: Model)
	mijnAuto = auto
	local root = auto.PrimaryPart
	Geluid.Op("deur", root)
	task.delay(0.35, function()
		if mijnAuto == auto then
			Geluid.Op("start", auto.PrimaryPart)
		end
	end)
	task.delay(1.1, function()
		if mijnAuto == auto and auto.PrimaryPart and not motor then
			motor = Geluid.Maak("motor", { plek = auto.PrimaryPart, lus = true, min = 15, max = 120 })
			if motor then
				motor:Play()
			end
		end
	end)
	toetGui.Enabled = true
end

local function uitstappen()
	local auto = mijnAuto
	mijnAuto = nil
	toetGui.Enabled = false
	if motor then
		local m = motor
		motor = nil
		TweenService:Create(m, TweenInfo.new(0.4), { Volume = 0, PlaybackSpeed = 0.5 }):Play()
		task.delay(0.5, function()
			m:Destroy()
		end)
	end
	if auto and auto.PrimaryPart then
		Geluid.Op("deur", auto.PrimaryPart)
	else
		Geluid.Speel("deur")
	end
end

RunService.Heartbeat:Connect(function()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	local auto = seat and seat.Name == "Bestuurder" and seat.Parent
	if not (auto and auto:IsA("Model") and auto.PrimaryPart) then
		auto = nil
	end
	if auto ~= mijnAuto then
		if mijnAuto then
			uitstappen()
		end
		if auto then
			instappen(auto :: Model)
		end
	end
	if motor and mijnAuto and mijnAuto.PrimaryPart then
		-- Motor: hoger en harder als je harder rijdt
		local v = mijnAuto.PrimaryPart.AssemblyLinearVelocity
		local hard = math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude / MAXV, 0, 1)
		motor.PlaybackSpeed = 0.75 + 0.85 * hard
		motor.Volume = Geluid.Lijst.motor.vol * (0.6 + 0.6 * hard)
	end
end)

-- Geluid aan/uit: knop rechtsboven of de M-toets -----------------------------------------
local muteGui = Instance.new("ScreenGui")
muteGui.Name = "GeluidKnop"
muteGui.ResetOnSpawn = false
muteGui.Parent = playerGui
local muteKnop = Instance.new("TextButton")
muteKnop.Name = "GeluidAanUit"
muteKnop:SetAttribute("GeenKlik", true)
muteKnop.Size = UDim2.fromOffset(48, 48)
-- Links naast het muntenpaneel rechtsboven (linksboven ligt de chat eroverheen)
muteKnop.AnchorPoint = Vector2.new(1, 0)
muteKnop.Position = UDim2.new(1, -12 - 340 - 10, 0, 12)
muteKnop.BackgroundColor3 = Color3.fromRGB(255, 217, 15)
muteKnop.TextSize = 26
muteKnop.Font = Enum.Font.FredokaOne
muteKnop.Parent = muteGui
Instance.new("UICorner", muteKnop).CornerRadius = UDim.new(0, 12)
local muteRand = Instance.new("UIStroke")
muteRand.Thickness = 3
muteRand.Color = Color3.fromRGB(40, 40, 90)
muteRand.Parent = muteKnop

local function toonMute()
	muteKnop.Text = Geluid.IsAan() and "🔊" or "🔇"
end
local function wissel()
	Geluid.ZetAan(not Geluid.IsAan())
	toonMute()
	if Geluid.IsAan() then
		Geluid.Speel("klik")
	end
end
toonMute()
muteKnop.Activated:Connect(wissel)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.M then
		wissel()
	end
end)
