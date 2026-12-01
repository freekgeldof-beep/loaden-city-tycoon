-- Client: HUD, bouwmenu met categorieen, land kopen, slopen en plaatsen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Gebouwen = require(ReplicatedStorage.Shared:WaitForChild("Gebouwen"))
local Landschap = require(ReplicatedStorage.Shared:WaitForChild("Landschap"))
local Geluid = require(ReplicatedStorage.Shared:WaitForChild("Geluid"))
-- Vervoer voegt het tabblad "Vervoer" toe (spoor, station, bus, parkeren): eerst laden, dan het menu maken
local Vervoer = require(ReplicatedStorage.Shared:WaitForChild("Vervoer"))
Gebouwen.NachtLichten() -- 's nachts gaan de ramen branden
local remotes = ReplicatedStorage:WaitForChild("CityRemotes")
local parcels = workspace:WaitForChild("Parcels")

local player = Players.LocalPlayer
local mouse = player:GetMouse()

local INK = Color3.fromRGB(40, 40, 90)
local YELLOW = Color3.fromRGB(255, 217, 15)

local state = nil
local mode: string? = nil -- nil | "build" | "land" | "demolish"
local selected = nil
local ghost: Part? = nil
local buttons = {} -- knoppen van de getoonde categorie
local activeCat = 1
local infoGui: BillboardGui? = nil -- tekstje boven het spookgebouw (buren-bonus)
local infoLabel: TextLabel? = nil
local lastPreview = ""

local function fmt(n: number): string
	if n >= 1e9 then
		return string.format("%.1fB", n / 1e9)
	elseif n >= 1e6 then
		return string.format("%.1fM", n / 1e6)
	elseif n >= 1e4 then
		return string.format("%.1fK", n / 1e3)
	elseif n < 100 and n ~= math.floor(n) then
		return string.format("%.1f", n) -- bijv. 1.5 per seconde door buren-bonus
	end
	return tostring(math.floor(n))
end

-- UI -----------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "StadUI"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function label(parent, size, pos, textSize)
	local l = Instance.new("TextLabel")
	l.Size = size
	l.Position = pos
	l.BackgroundTransparency = 1
	l.TextColor3 = INK
	l.Font = Enum.Font.FredokaOne
	l.TextSize = textSize
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

local function style(frame: GuiObject, radius: number)
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, radius)
	local stroke = Instance.new("UIStroke", frame)
	stroke.Thickness = 3
	stroke.Color = INK
end

local function panel(parent, size, pos)
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = YELLOW
	f.BorderSizePixel = 0
	f.Parent = parent
	style(f, 12)
	return f
end

local function button(parent, size, text: string, color: Color3)
	local b = Instance.new("TextButton")
	b.Size = size
	b.BackgroundColor3 = color
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.FredokaOne
	b.TextSize = 14
	b.TextWrapped = true
	b.Text = text
	b.Parent = parent
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	return b
end

-- Rechtsboven: linksboven ligt het chatvenster van Roblox eroverheen.
local top = panel(gui, UDim2.fromOffset(340, 138), UDim2.new(1, -12, 0, 12))
top.AnchorPoint = Vector2.new(1, 0)
local coinsLabel = label(top, UDim2.new(1, -20, 0, 32), UDim2.fromOffset(12, 6), 26)
local cityLabel = label(top, UDim2.new(1, -20, 0, 22), UDim2.fromOffset(12, 40), 16)
local incomeLabel = label(top, UDim2.new(1, -20, 0, 22), UDim2.fromOffset(12, 64), 16)
incomeLabel.TextColor3 = Color3.fromRGB(30, 120, 50)
local powerLabel = label(top, UDim2.new(1, -20, 0, 22), UDim2.fromOffset(12, 88), 16)
local roadLabel = label(top, UDim2.new(1, -20, 0, 22), UDim2.fromOffset(12, 110), 16)
roadLabel.TextColor3 = Color3.fromRGB(190, 40, 40)

local toast = label(gui, UDim2.fromOffset(460, 30), UDim2.new(0.5, -230, 0, 20), 20)
toast.TextXAlignment = Enum.TextXAlignment.Center
toast.TextTransparency = 1
toast.TextStrokeTransparency = 0

local toastToken = 0
local function showToast(text: string, good: boolean)
	toastToken += 1
	local token = toastToken
	toast.Text = text
	toast.TextColor3 = good and Color3.fromRGB(140, 230, 140) or Color3.fromRGB(255, 120, 120)
	toast.TextTransparency = 0
	task.delay(2, function()
		if token == toastToken then
			toast.TextTransparency = 1
		end
	end)
end

-- Telefoon of tablet: kleiner menu, zodat je je stad nog ziet.
local SMALL = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local PANEL_H = SMALL and 120 or 146 -- één rij knoppen; scroll voor meer
local BTN_W = SMALL and 120 or 150

-- Onderpaneel: categorieen + lijst met gebouwen
local bottom = panel(gui, UDim2.new(1, -24, 0, PANEL_H), UDim2.new(0, 12, 1, -PANEL_H - 12))

-- Knop om het menu in en uit te klappen
local collapsed = false
local foldButton = button(gui, UDim2.fromOffset(80, 30), "Verberg", INK)
foldButton.Name = "Inklappen" -- voor het woesj-geluid
foldButton.AnchorPoint = Vector2.new(1, 1)
foldButton.TextSize = 14

local tabs = Instance.new("ScrollingFrame")
tabs.Size = UDim2.new(1, -(2 * BTN_W + 16), 0, 38)
tabs.Position = UDim2.fromOffset(8, 8)
tabs.BackgroundTransparency = 1
tabs.BorderSizePixel = 0
tabs.ScrollingDirection = Enum.ScrollingDirection.X
tabs.AutomaticCanvasSize = Enum.AutomaticSize.X
tabs.CanvasSize = UDim2.new()
tabs.ScrollBarThickness = 0
tabs.Parent = bottom
local tabsLayout = Instance.new("UIListLayout")
tabsLayout.FillDirection = Enum.FillDirection.Horizontal
tabsLayout.Padding = UDim.new(0, 6)
tabsLayout.Parent = tabs

local landButton = button(bottom, UDim2.fromOffset(BTN_W, 38), "", Color3.fromRGB(150, 100, 40))
landButton.AnchorPoint = Vector2.new(1, 0)
landButton.Position = UDim2.new(1, -BTN_W - 18, 0, 8)
local demoButton = button(bottom, UDim2.fromOffset(BTN_W, 38), "Slopen (50% terug)", Color3.fromRGB(190, 70, 60))
demoButton.AnchorPoint = Vector2.new(1, 0)
demoButton.Position = UDim2.new(1, -8, 0, 8)
demoButton.TextSize = 13

local grid = Instance.new("ScrollingFrame")
grid.Size = UDim2.new(1, -16, 1, -60)
grid.Position = UDim2.fromOffset(8, 52)
grid.BackgroundTransparency = 1
grid.BorderSizePixel = 0
grid.ScrollingDirection = Enum.ScrollingDirection.Y
grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
grid.CanvasSize = UDim2.new()
grid.ScrollBarThickness = 8
grid.Parent = bottom
local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = SMALL and UDim2.fromOffset(124, 58) or UDim2.fromOffset(150, 74)
gridLayout.CellPadding = UDim2.fromOffset(8, 8)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = grid

-- Knop om een gebouw te draaien (ook met de R-toets). Alleen zichtbaar tijdens het bouwen.
local DRAAI_STAPPEN = { "auto", 0, 3, 1, 2 } -- automatisch, dan met de klok mee
local DRAAI_PIJL = { [0] = "↑", [3] = "→", [1] = "↓", [2] = "←" }
local draaiStap = 1
local rotateButton = button(gui, UDim2.fromOffset(SMALL and 96 or 120, 30), "", Color3.fromRGB(70, 120, 200))
rotateButton.AnchorPoint = Vector2.new(1, 1)
rotateButton.TextSize = 14
rotateButton.Visible = false

-- nil = automatisch met de deur naar de weg, anders 0 = -Z, 1 = +Z, 2 = -X, 3 = +X
local function chosenFacing(): number?
	local stap = DRAAI_STAPPEN[draaiStap]
	return stap ~= "auto" and stap or nil
end
local function updateRotateText()
	local f = chosenFacing()
	rotateButton.Text = f and ("↻ Draai (R) " .. DRAAI_PIJL[f]) or "↻ Draai (R): auto"
end
local function rotate()
	draaiStap = draaiStap % #DRAAI_STAPPEN + 1
	updateRotateText()
end
rotateButton.Activated:Connect(rotate)
updateRotateText()

local function layoutPanel()
	local h = collapsed and 54 or PANEL_H
	bottom.Size = UDim2.new(1, -24, 0, h)
	bottom.Position = UDim2.new(0, 12, 1, -h - 12)
	grid.Visible = not collapsed
	foldButton.Text = collapsed and "Menu" or "Verberg"
	foldButton.Position = UDim2.new(1, -12, 1, -h - 16)
	rotateButton.Position = UDim2.new(1, -100, 1, -h - 16)
end
foldButton.Activated:Connect(function()
	collapsed = not collapsed
	layoutPanel()
end)
layoutPanel()

-- Gebouwen per categorie, gesorteerd op niveau en prijs
local byCat = {}
for i = 1, #Config.Categories do
	byCat[i] = {}
end
for _, def in Config.Buildings do
	table.insert(byCat[def.cat], def)
end
for _, list in byCat do
	table.sort(list, function(a, b)
		if a.tier ~= b.tier then
			return a.tier < b.tier
		end
		return a.cost < b.cost
	end)
end

-- Spookvorm onder de muis ---------------------------------------------------------
local rangePart: Part? = nil -- vierkant dat het bereik van een voorziening laat zien
local doorMarker: Model? = nil -- deurtje en pijl die laten zien waar de voordeur komt
local dragFolder: Folder? = nil -- voorbeeld van de weg die je aan het slepen bent
local dragCells: { { number } } = {}
local dragSeen: { [string]: boolean } = {}
local dragging = false
local dragCost = 0 -- wat de gesleepte weg kost (bruggen zijn duurder)

local function clearDrag()
	dragging = false
	dragCells, dragSeen = {}, {}
	dragCost = 0
	lastPreview = ""
	if dragFolder then
		dragFolder:Destroy()
		dragFolder = nil
	end
end

local function clearGhost()
	if ghost then
		ghost:Destroy()
		ghost = nil
	end
	if rangePart then
		rangePart:Destroy()
		rangePart = nil
	end
	if doorMarker then
		doorMarker:Destroy()
		doorMarker = nil
	end
	rotateButton.Visible = false
	clearDrag()
	infoGui, infoLabel, lastPreview = nil, nil, ""
	mode, selected = nil, nil
	mouse.TargetFilter = nil
end

-- In een auto stappen: bouw- of sloopmodus uit, anders rijdt de spookdoos mee.
local function letOpInstappen(char: Model)
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if hum then
		hum:GetPropertyChangedSignal("SeatPart"):Connect(function()
			if hum.SeatPart then
				clearGhost()
			end
		end)
	end
end
if player.Character then
	task.spawn(letOpInstappen, player.Character)
end
player.CharacterAdded:Connect(letOpInstappen)

local function makeGhost(size: Vector3)
	local g = Instance.new("Part")
	g.Anchored = true
	g.CanCollide = false
	g.CanQuery = false
	g.Transparency = 0.5
	g.Material = Enum.Material.Neon
	g.Size = size
	g.Parent = workspace
	ghost = g
	mouse.TargetFilter = g
end

local function selectBuilding(def)
	clearGhost()
	mode, selected = "build", def
	makeGhost(Vector3.new(def.cells[1] * Config.CellSize, math.max(def.height, 0.6), def.cells[2] * Config.CellSize))
	if not def.isRoad and not def.isRail and def.cat ~= Config.CatPower then
		-- Deurtje + pijl op de grond: zo zie je welke kant de voordeur op komt
		local m = Instance.new("Model")
		m.Name = "Voordeur"
		for _, info in { { "Deur", Vector3.new(2, 3.4, 0.4), Color3.fromRGB(120, 75, 45) }, { "Pijl", Vector3.new(2.4, 0.3, 2), Color3.fromRGB(255, 220, 60) } } do
			local p = Instance.new("Part")
			p.Name = info[1]
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Size = info[2]
			p.Color = info[3]
			p.Material = Enum.Material.Neon
			p.Parent = m
		end
		m.Parent = workspace
		doorMarker = m
		rotateButton.Visible = true
	end
	local r = Config.ServiceRange(def)
	if r > 0 then
		local cs = Config.CellSize
		local p = Instance.new("Part")
		p.Name = "Bereik"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Transparency = 0.75
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(90, 180, 255)
		p.Size = Vector3.new((def.cells[1] + 2 * r) * cs, 0.2, (def.cells[2] + 2 * r) * cs)
		p.Parent = workspace
		rangePart = p
	end
end

local function selectLand()
	clearGhost()
	mode = "land"
	makeGhost(Vector3.new(Config.ParcelSize, 1, Config.ParcelSize))
end

local function selectDemolish()
	clearGhost()
	mode = "demolish"
	makeGhost(Vector3.new(Config.CellSize, 6, Config.CellSize))
end

landButton.Activated:Connect(function()
	if mode == "land" then
		clearGhost()
	else
		selectLand()
	end
end)
demoButton.Activated:Connect(function()
	if mode == "demolish" then
		clearGhost()
	else
		selectDemolish()
	end
end)

-- Lijst opbouwen ---------------------------------------------------------------------
local function refreshUI()
	if not state then
		return
	end
	coinsLabel.Text = "💰 " .. fmt(math.floor(state.coins)) -- hele munten
	cityLabel.Text = string.format("%s · %s inwoners", Config.Tiers[state.tier].name, fmt(state.pop))
	incomeLabel.Text = "+" .. fmt(state.income) .. " per seconde"
	local supply, demand = state.stroom or 0, state.stroomNodig or 0
	if demand > supply then
		local pct = math.floor((Config.StroomFactor(supply, demand) - 1) * 100 + 0.5)
		powerLabel.Text = string.format("⚡ %s / %s  Te weinig stroom! (+%d%%)", fmt(demand), fmt(supply), pct)
		powerLabel.TextColor3 = Color3.fromRGB(190, 40, 40)
	else
		local pct = math.floor(Config.StroomBonus * 100 + 0.5)
		powerLabel.Text = string.format("⚡ Stroom %s/%s · inkomen +%d%%", fmt(demand), fmt(supply), pct)
		powerLabel.TextColor3 = Color3.fromRGB(40, 90, 170)
	end
	local noRoad = state.noRoad or 0
	roadLabel.Text = noRoad > 0 and string.format("🚧 %d gebouw%s zonder weg", noRoad, noRoad == 1 and "" or "en") or ""
	landButton.Text = string.format("Land kopen\n💰 %s (%d stuks)", fmt(state.parcelCost), state.parcelCount)
	for id, b in buttons do
		local def = Config.ById[id]
		if state.tier >= def.tier then
			local extra = ""
			if def.power > 0 then
				extra = "\n⚡ +" .. fmt(def.power) .. " stroom"
			elseif def.use > 0 then
				extra = "\n⚡ -" .. fmt(def.use)
			end
			if def.isRail then
				b.Text = string.format("%s · 💰 %s\nOver een weg: overweg\nSlepen · rechts = terug", def.name, fmt(def.cost))
			elseif def.isRoad then
				b.Text = string.format("%s · 💰 %s\n%s\nSlepen · rechts = terug", def.name, fmt(def.cost), def.desc or "")
			elseif def.income > 0 then
				b.Text = string.format("%s\n💰 %s · +%s/s%s", def.name, fmt(def.cost), fmt(def.income), extra)
			else
				b.Text = string.format("%s\n💰 %s%s", def.name, fmt(def.cost), extra)
			end
			b.BackgroundColor3 = state.coins >= def.cost and Color3.fromRGB(70, 130, 220) or Color3.fromRGB(120, 120, 135)
		else
			b.Text = string.format("%s\n🔒 %s", def.name, Config.Tiers[def.tier].name)
			b.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
		end
	end
end

local tabButtons = {}
local function showCategory(i: number)
	activeCat = i
	for j, tb in tabButtons do
		tb.BackgroundColor3 = j == i and INK or Color3.fromRGB(70, 130, 220)
	end
	for _, child in grid:GetChildren() do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	buttons = {}
	for order, def in byCat[i] do
		local b = button(grid, UDim2.new(), "", Color3.fromRGB(70, 130, 220))
		b.LayoutOrder = order
		b.TextSize = 13
		b.Activated:Connect(function()
			if state and state.tier >= def.tier then
				if selected == def then
					clearGhost()
				else
					selectBuilding(def)
				end
			else
				showToast("Nog niet ontgrendeld: bereik " .. Config.Tiers[def.tier].name, false)
			end
		end)
		buttons[def.id] = b
	end
	grid.CanvasPosition = Vector2.zero
	refreshUI()
end

for order, i in Config.TabOrder do
	local name = Config.Categories[i]
	local tb = button(tabs, UDim2.fromOffset(SMALL and 96 or 110, 36), string.format("%s (%d)", name, #byCat[i]), Color3.fromRGB(70, 130, 220))
	tb.LayoutOrder = order
	tb.Activated:Connect(function()
		showCategory(i)
	end)
	tabButtons[i] = tb
end
showCategory(Config.TabOrder[1])

local lastNotice = nil
remotes:WaitForChild("State").OnClientEvent:Connect(function(newState)
	state = newState
	refreshUI()
	if newState.notice and newState.notice ~= lastNotice then
		showToast(newState.notice, true)
	end
	lastNotice = newState.notice
end)

-- Plaatsen, land kopen en slopen ------------------------------------------------------
local function parcelPart(px: number, pz: number)
	return parcels:FindFirstChild(Config.ParcelName(px, pz))
end

local function owns(px: number, pz: number): boolean
	local p = parcelPart(px, pz)
	return p ~= nil and p:GetAttribute("OwnerId") == player.UserId
end

local function canBuy(px: number, pz: number): boolean
	if parcelPart(px, pz) or not Landschap.LandOk(px, pz) then
		return false
	end
	return owns(px + 1, pz) or owns(px - 1, pz) or owns(px, pz + 1) or owns(px, pz - 1)
end

local function footprintOwned(def, gx: number, gz: number): boolean
	for x = gx, gx + def.cells[1] - 1 do
		for z = gz, gz + def.cells[2] - 1 do
			if not owns(Config.ParcelOfCell(x), Config.ParcelOfCell(z)) then
				return false
			end
		end
	end
	return true
end

local GREEN = Color3.fromRGB(80, 255, 120)
local RED = Color3.fromRGB(255, 80, 80)

-- Waar wijst de speler naar? Met de muis is dat mouse.Hit, bij tikken een straal vanuit de camera.
local lastTouch: Vector2? = nil
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function worldAt(screenPos: Vector2): Vector3?
	local cam = workspace.CurrentCamera
	local ray = cam:ScreenPointToRay(screenPos.X, screenPos.Y)
	local ignore = {}
	if ghost then
		table.insert(ignore, ghost)
	end
	if player.Character then
		table.insert(ignore, player.Character)
	end
	rayParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 3000, rayParams)
	return hit and hit.Position or nil
end

local function pointer(): Vector3?
	local p = if lastTouch then worldAt(lastTouch) else mouse.Hit.Position
	-- Wijs je naar water? Dan raak je de bodem van de rivier. Neem dan de plek op
	-- grondhoogte (y = 0), anders schuift je brug een vakje op.
	if p and p.Y < -0.5 then
		local cam = workspace.CurrentCamera
		local ray = if lastTouch then cam:ScreenPointToRay(lastTouch.X, lastTouch.Y) else mouse.UnitRay
		if ray.Direction.Y < -0.01 then
			p = ray.Origin + ray.Direction * (-ray.Origin.Y / ray.Direction.Y)
		end
	end
	return p
end

-- Buren-bonus vooraf tonen ----------------------------------------------------------
-- We lezen de eigen gebouwen uit de wereld (attributen die de server zet).
local occCache = nil
local watchedFolder = nil

local function myFolder()
	local f = workspace:FindFirstChild("Stad_" .. player.Name)
	if f and f ~= watchedFolder then
		watchedFolder = f
		occCache = nil
		f.ChildAdded:Connect(function()
			occCache = nil
		end)
		f.ChildRemoved:Connect(function()
			occCache = nil
		end)
	end
	return f
end

local function getOcc()
	local f = myFolder()
	if occCache then
		return occCache
	end
	local occ = {}
	if f then
		for _, m in f:GetChildren() do
			local def = Config.ById[m:GetAttribute("BuildingId") or ""]
			if def then
				-- dwars gedraaide gebouwen nemen andere vakjes in (3x1 wordt 1x3)
				def = Gebouwen.Voetafdruk(def, m:GetAttribute("Richting"))
			end
			local gx, gz = m:GetAttribute("GX"), m:GetAttribute("GZ")
			if def and gx and gz then
				-- spoor = een overweg op deze weg; actief = false bij een station zonder spoor
				local rec = { def = def, gx = gx, gz = gz, model = m, spoor = m:GetAttribute("Spoor"), actief = m:GetAttribute("Actief") }
				for x = gx, gx + def.cells[1] - 1 do
					for z = gz, gz + def.cells[2] - 1 do
						occ[x .. "," .. z] = rec
					end
				end
			end
		end
	end
	occCache = occ
	return occ
end

local function lookup(x: number, z: number)
	return getOcc()[x .. "," .. z]
end

local function isRoadCell(x: number, z: number): boolean
	local rec = lookup(x, z)
	return rec ~= nil and rec.def.isRoad == true
end

local function isRailCell(x: number, z: number): boolean
	local rec = lookup(x, z)
	return rec ~= nil and (rec.def.isRail == true or rec.spoor == true)
end

-- Kun je hier een overweg maken? (spoor over een weg, of een weg over het spoor)
local function kruising(here, def, gx: number, gz: number): boolean
	if not here or Landschap.Soort(gx, gz) == "water" then
		return false
	end
	return (def.isRail == true and here.def.isRoad == true and not here.spoor) or (def.isRoad == true and here.def.isRail == true)
end

-- Weg slepen: elk vakje waar je overheen gaat wordt weg.
-- Tussen twee vakjes vullen we de gaten op, zonder schuine stappen.
local function addDragCell(gx: number, gz: number)
	local k = gx .. "," .. gz
	if dragSeen[k] or #dragCells >= 200 then
		return
	end
	dragSeen[k] = true
	table.insert(dragCells, { gx, gz })
	if not dragFolder then
		dragFolder = Instance.new("Folder")
		dragFolder.Name = "WegVoorbeeld"
		dragFolder.Parent = workspace
	end
	local cs = Config.CellSize
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 0.4
	p.Material = Enum.Material.Neon
	p.Size = Vector3.new(cs - 0.4, 0.5, cs - 0.4)
	p.Position = Vector3.new((gx + 0.5) * cs, 0.5, (gz + 0.5) * cs)
	-- Een andere soort weg mag je overbouwen (die wordt dan vervangen)
	local here = lookup(gx, gz)
	local kruis = kruising(here, selected, gx, gz)
	local vervang = here ~= nil and here.def.isRoad and selected.isRoad and here.def ~= selected
	local free = (here == nil or vervang or kruis) and owns(Config.ParcelOfCell(gx), Config.ParcelOfCell(gz)) and Landschap.Past(selected, gx, gz)
	local brug = Landschap.Soort(gx, gz) == "water"
	if kruis and selected.isRail then
		dragCost += Vervoer.OverwegKosten
	elseif here == nil or vervang or kruis then
		dragCost += Landschap.Kosten(selected, gx, gz)
	end
	-- Groen = weg/spoor, blauw = brug over water, geel = overweg, rood = kan niet
	p.Color = not free and Color3.fromRGB(255, 80, 80)
		or (kruis and Color3.fromRGB(255, 220, 60))
		or (brug and Color3.fromRGB(80, 180, 255) or Color3.fromRGB(80, 255, 120))
	p.Parent = dragFolder
end

local function dragTo(gx: number, gz: number)
	local last = dragCells[#dragCells]
	if not last then
		addDragCell(gx, gz)
		return
	end
	local x, z = last[1], last[2]
	local steps = 0
	while (x ~= gx or z ~= gz) and steps < 400 do
		steps += 1
		if math.abs(gx - x) >= math.abs(gz - z) then
			x += gx > x and 1 or -1
		else
			z += gz > z and 1 or -1
		end
		addDragCell(x, z)
	end
end


local function pctText(b: number): string
	local pct = math.floor(b * 100 + 0.5)
	return (pct >= 0 and "+" or "") .. pct .. "%"
end

local function clearHighlights()
	if ghost then
		for _, h in ghost:GetChildren() do
			if h:IsA("Highlight") then
				h:Destroy()
			end
		end
	end
end

local function highlight(model: Instance, good: boolean)
	if not ghost then
		return
	end
	local h = Instance.new("Highlight")
	h.Adornee = model
	h.FillColor = good and GREEN or RED
	h.OutlineColor = good and GREEN or RED
	h.FillTransparency = 0.6
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = ghost
end

local function updatePreview(def, gx: number, gz: number)
	-- Alleen opnieuw rekenen als de plek verandert of er iets gebouwd/gesloopt is
	local k = def.id .. ":" .. def.cells[1] .. ":" .. gx .. "," .. gz
	if k == lastPreview and occCache then
		return
	end
	if not infoGui and ghost then
		local bg = Instance.new("BillboardGui")
		bg.Size = UDim2.fromOffset(240, 90)
		bg.AlwaysOnTop = true
		bg.LightInfluence = 0
		bg.Parent = ghost
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.FredokaOne
		l.TextSize = 16
		l.TextColor3 = Color3.new(1, 1, 1)
		l.TextStrokeTransparency = 0
		l.TextWrapped = true
		l.TextYAlignment = Enum.TextYAlignment.Bottom
		l.Parent = bg
		infoGui, infoLabel = bg, l
	end
	if not (infoGui and infoLabel) then
		return
	end
	infoGui.StudsOffset = Vector3.new(0, def.height / 2 + 4, 0)
	clearHighlights()
	getOcc()
	lastPreview = k

	local landOk, landWhy = Landschap.Past(def, gx, gz)
	if not landOk then
		infoLabel.Text = "🚧 " .. landWhy
		infoLabel.TextColor3 = RED
		return
	end
	if (def.isRoad or def.isRail) and Landschap.Soort(gx, gz) == "water" then
		infoLabel.Text = "🌉 Brug over het water: " .. Landschap.Kosten(def, gx, gz) .. " munten per stuk"
		infoLabel.TextColor3 = Color3.fromRGB(140, 210, 255)
		return
	end
	if kruising(lookup(gx, gz), def, gx, gz) then
		infoLabel.Text = "🚦 Spoorwegovergang" .. (def.isRail and (": " .. Vervoer.OverwegKosten .. " munten") or "")
		infoLabel.TextColor3 = Color3.fromRGB(255, 220, 60)
		return
	end
	local mult, found = Config.NeighborEffects(def, gx, gz, lookup)
	local lines = {}
	local shown = 0
	local geenWeg = not def.isRoad and not def.isRail and not Config.HasRoad(def, gx, gz, isRoadCell)
	if def.needsRail and not Vervoer.HasRail(def, gx, gz, isRailCell) then
		table.insert(lines, geenWeg and "🚧 Geen spoor en geen weg ernaast! Spoor aan de ene kant, weg aan de andere" or "🚧 Geen spoor ernaast! Het perron komt aan de spoorkant")
	elseif geenWeg then
		table.insert(lines, "🚧 Geen weg ernaast!")
	end
	local range, rangeName = Config.ServiceRange(def)
	if range > 0 then
		table.insert(lines, "Bereik " .. rangeName .. ": " .. range .. " vakjes")
	end
	for _, f in found do
		table.insert(lines, pctText(f.regel.bonus) .. " " .. f.regel.naam)
		if shown < 15 then
			highlight(f.bron.model, f.regel.bonus > 0)
			shown += 1
		end
	end
	local helps, hurts = 0, 0
	for _, t in Config.NeighborTargets(def, gx, gz, lookup) do
		if t.regel.bonus > 0 then
			helps += 1
		else
			hurts += 1
		end
		if shown < 25 then
			highlight(t.doel.model, t.regel.bonus > 0)
			shown += 1
		end
	end
	if helps > 0 then
		table.insert(lines, "Helpt " .. helps .. " buur" .. (helps > 1 and "gebouwen" or "gebouw"))
	end
	if hurts > 0 then
		table.insert(lines, "Hindert " .. hurts .. " buur" .. (hurts > 1 and "gebouwen" or "gebouw"))
	end
	if #lines == 0 then
		infoLabel.Text = ""
		return
	end
	if string.find(lines[1], "Geen ", 1, true) then
		infoLabel.Text = table.concat(lines, "\n")
		infoLabel.TextColor3 = RED
		return
	end
	if def.income > 0 and #found > 0 then
		table.insert(lines, 1, "Inkomen " .. pctText(mult - 1) .. " (+" .. fmt(Config.BonusIncome(def.income, mult)) .. "/s)")
	end
	infoLabel.Text = table.concat(lines, "\n")
	infoLabel.TextColor3 = mult > 1 and GREEN or (mult < 1 and RED or Color3.new(1, 1, 1))
end

RunService.RenderStepped:Connect(function()
	if not (ghost and state) then
		return
	end
	local p = pointer()
	if not p then
		return
	end
	local cs = Config.CellSize
	if mode == "land" then
		local px, pz = Config.SnapParcel(p.X), Config.SnapParcel(p.Z)
		ghost.Position = Vector3.new((px + 0.5) * Config.ParcelSize, 0.8, (pz + 0.5) * Config.ParcelSize)
		ghost.Color = (canBuy(px, pz) and state.coins >= state.parcelCost) and GREEN or RED
	elseif mode == "build" and selected then
		-- Richting kiezen: zelf gedraaid, of automatisch met de voorgevel naar de weg.
		-- def wordt de voetafdruk op het land (bij -X/+X wisselen de vakjes).
		local def, gx, gz, f = selected, 0, 0, 0
		if selected.isRoad or selected.isRail or selected.cat == Config.CatPower then
			gx, gz = Config.SnapCell(def, p.X, p.Z)
		elseif chosenFacing() then
			f = chosenFacing() :: number
			def = Gebouwen.Voetafdruk(selected, f)
			gx, gz = Config.SnapCell(def, p.X, p.Z)
		else
			-- een station kijkt met het perron naar het spoor
			f, def, gx, gz = Gebouwen.KiesRichting(selected, p.X, p.Z, selected.needsRail and isRailCell or isRoadCell)
		end
		local size = Vector3.new(def.cells[1] * cs, ghost.Size.Y, def.cells[2] * cs)
		if ghost.Size ~= size then
			ghost.Size = size
			if rangePart then
				local r = Config.ServiceRange(selected)
				rangePart.Size = Vector3.new((def.cells[1] + 2 * r) * cs, 0.2, (def.cells[2] + 2 * r) * cs)
			end
		end
		ghost.Position = Vector3.new((gx + def.cells[1] / 2) * cs, ghost.Size.Y / 2 + 0.2, (gz + def.cells[2] / 2) * cs)
		local roadOk = def.isRoad or def.isRail or (Config.HasRoad(def, gx, gz, isRoadCell) and (not def.needsRail or Vervoer.HasRail(def, gx, gz, isRailCell)))
		local landOk = Landschap.Past(def, gx, gz)
		ghost.Color = (footprintOwned(def, gx, gz) and landOk and state.coins >= Landschap.Kosten(def, gx, gz) and roadOk) and GREEN or RED
		if rangePart then
			rangePart.Position = Vector3.new(ghost.Position.X, 0.45, ghost.Position.Z)
		end
		if doorMarker then
			local dir = Gebouwen.Richting[f]
			local half = (f >= 2 and def.cells[1] or def.cells[2]) * cs / 2
			local mid = Vector3.new(ghost.Position.X, 0, ghost.Position.Z)
			local deur = mid + dir * (half + 0.25) + Vector3.new(0, 1.9, 0)
			local pijl = mid + dir * (half + 1.4) + Vector3.new(0, 0.4, 0)
			doorMarker.Deur.CFrame = CFrame.lookAt(deur, deur + dir)
			doorMarker.Pijl.CFrame = CFrame.lookAt(pijl, pijl + dir)
		end
		if dragging and (def.isRoad or def.isRail) then
			dragTo(gx, gz)
			if infoLabel then
				infoLabel.Text = string.format("%d stukken %s · 💰 %s", #dragCells, def.isRail and "spoor" or "weg", fmt(dragCost))
				infoLabel.TextColor3 = state.coins >= dragCost and GREEN or RED
			end
		else
			updatePreview(def, gx, gz)
		end
	elseif mode == "demolish" then
		local gx, gz = math.floor(p.X / cs), math.floor(p.Z / cs)
		ghost.Position = Vector3.new((gx + 0.5) * cs, 3.2, (gz + 0.5) * cs)
		ghost.Color = Color3.fromRGB(255, 160, 40)
	end
end)

local function act(p: Vector3)
	local ok, msg
	local soort = mode
	if mode == "land" then
		ok, msg = remotes:WaitForChild("Buy"):InvokeServer(Config.SnapParcel(p.X), Config.SnapParcel(p.Z))
	elseif mode == "build" and selected then
		ok, msg = remotes:WaitForChild("Place"):InvokeServer(selected.id, p, chosenFacing())
	elseif mode == "demolish" then
		ok, msg = remotes:WaitForChild("Demolish"):InvokeServer(p)
	end
	if soort and (ok or msg) then
		Geluid.Actie(soort, ok)
	end
	if msg then
		showToast(msg, ok)
	end
end

-- Tikken: alleen een korte tik telt, slepen is de camera draaien.
local touchStart: Vector2? = nil
local touchTime = 0

-- Rechtermuisknop bij wegen: kort klikken = laatste weg ongedaan maken.
-- (Rechts ingedrukt houden en slepen draait nog steeds de camera.)
local rightStart: Vector2? = nil
local rightTime = 0

local function roadMode(): boolean
	return mode == "build" and selected ~= nil and (selected.isRoad == true or selected.isRail == true)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not state then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton2 and roadMode() then
		if dragging then
			-- Tijdens het slepen: deze weg niet bouwen
			clearDrag()
			showToast("Weg geannuleerd", true)
		else
			rightStart = UserInputService:GetMouseLocation()
			rightTime = os.clock()
		end
		return
	end
	if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.X then
		clearGhost()
	elseif input.KeyCode == Enum.KeyCode.R and doorMarker then
		rotate()
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 and mode == "build" and selected and (selected.isRoad or selected.isRail) then
		-- Weg: muis ingedrukt houden en slepen, loslaten om te bouwen
		lastTouch = nil
		clearDrag()
		dragging = true
		local p = pointer() or mouse.Hit.Position
		local gx, gz = Config.SnapCell(selected, p.X, p.Z)
		addDragCell(gx, gz)
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 and mode then
		lastTouch = nil
		act(pointer() or mouse.Hit.Position)
	elseif input.UserInputType == Enum.UserInputType.Touch then
		touchStart = Vector2.new(input.Position.X, input.Position.Y)
		touchTime = os.clock()
	end
end)

UserInputService.InputEnded:Connect(function(input, processed)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		local start = rightStart
		rightStart = nil
		if start and roadMode() and os.clock() - rightTime < 0.35 and (UserInputService:GetMouseLocation() - start).Magnitude < 8 then
			local ok, msg = remotes:WaitForChild("UndoRoads"):InvokeServer()
			Geluid.Actie("undo", ok)
			if msg then
				showToast(msg, ok)
			end
		end
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 and dragging then
		local cells = dragCells
		clearDrag()
		if #cells > 0 then
			local ok, msg
			if selected and selected.isRail then
				ok, msg = remotes:WaitForChild("PlaceRails"):InvokeServer(cells)
			else
				ok, msg = remotes:WaitForChild("PlaceRoads"):InvokeServer(cells, selected and selected.id)
			end
			Geluid.Actie("road", ok)
			if msg then
				showToast(msg, ok)
			end
		end
		return
	end
	if input.UserInputType ~= Enum.UserInputType.Touch or not touchStart then
		return
	end
	local pos = Vector2.new(input.Position.X, input.Position.Y)
	local isTap = (pos - touchStart).Magnitude < 12 and os.clock() - touchTime < 0.5
	touchStart = nil
	if processed or not isTap or not (state and mode) then
		return
	end
	lastTouch = pos
	local p = worldAt(pos)
	if p then
		act(p)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement then
		lastTouch = nil
	end
end)
