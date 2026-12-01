-- OV (openbaar vervoer): rijdende treinen en bussen.
--
-- Treinen: op elk stuk spoor met een station rijdt een treintje. Doodlopend spoor? Dan rijdt hij heen
-- en weer (met een cabine aan beide kanten). Een rondje? Dan rijdt hij rond. Bij elk station stopt hij
-- even. Bij een overweg gaan de slagbomen dicht en wachten de auto's.
-- Bussen: zodra er twee bushaltes aan dezelfde wegen liggen, rijdt er een bus langs alle haltes.
-- Een busstation zet er een extra bus in.
--
-- Net als het verkeer bestaat dit alleen op je eigen scherm. Je ziet ook de treinen en bussen
-- in de steden van anderen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Gebouwen = require(Shared:WaitForChild("Gebouwen"))
local Autos = require(Shared:WaitForChild("Autos"))
local Vervoer = require(Shared:WaitForChild("Vervoer"))

local CS = Config.CellSize
local WAGON = Vervoer.WAGON
local TREIN_V = 16 -- topsnelheid van de trein (studs per seconde)
local TREIN_OP = 5 -- optrekken
local TREIN_REM = 6 -- remmen
local BUS_V = 11
local BAAN = 1.5 -- rechts rijden: zoveel naast het midden van de weg
local WEGHOOGTE = 0.6
local DIRS = Vervoer.RICHTINGEN

local map = Instance.new("Folder")
map.Name = "OV"
map.Parent = workspace

local function k(x: number, z: number): string
	return math.floor(x + 0.5) .. "," .. math.floor(z + 0.5)
end
local function kv(v: Vector3): string
	return k(v.X, v.Z)
end
local function midden(c: Vector3, y: number): Vector3
	return Vector3.new((c.X + 0.5) * CS, y, (c.Z + 0.5) * CS)
end

-- Voertuigen ----------------------------------------------------------------------------
local function maakVoertuig(lijst)
	local v = { parts = {}, offsets = {}, base = {}, zicht = -1 }
	for i, o in lijst do
		local p = Autos.MaakBlok(o)
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = i <= 2
		p.Transparency = 1
		p.Parent = map
		table.insert(v.parts, p)
		table.insert(v.offsets, o[4])
		table.insert(v.base, o[7])
	end
	return v
end

local function sloop(v)
	for _, p in v.parts do
		p:Destroy()
	end
end

local cfs = {}
local function plaats(v, cf: CFrame, zicht: number)
	if zicht ~= v.zicht then
		v.zicht = zicht
		for j, p in v.parts do
			p.Transparency = 1 - (1 - v.base[j]) * zicht
		end
	end
	table.clear(cfs)
	for j in v.parts do
		cfs[j] = cf * v.offsets[j]
	end
	workspace:BulkMoveTo(v.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Staat er een speler op deze plek (op het spoor of de rijbaan)?
local function spelerOp(pos: Vector3, straal: number): boolean
	for _, pl in Players:GetPlayers() do
		local char = pl.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hrp and not (hum and hum.SeatPart) then
			local d = hrp.Position - pos
			if math.abs(d.Y) < 6 and Vector3.new(d.X, 0, d.Z).Magnitude < straal then
				return true
			end
		end
	end
	return false
end

-- De stad lezen ---------------------------------------------------------------------------
local function lees(stad: Instance)
	local d = { rails = {}, verbind = {}, wegen = {}, wegModel = {}, overwegen = {}, stations = {}, haltes = {}, depots = {} }
	local railSleutels, wegSleutels = {}, {}
	for _, m in stad:GetChildren() do
		local def = Config.ById[m:GetAttribute("BuildingId") or ""]
		local gx, gz = m:GetAttribute("GX"), m:GetAttribute("GZ")
		if def and gx and gz then
			local key = k(gx, gz)
			local f = m:GetAttribute("Richting") or 0
			local mask = m:GetAttribute("Verbind")
			if def.isRail then
				d.rails[key] = true
				d.verbind[key] = mask
				table.insert(railSleutels, key .. ":" .. tostring(mask))
			elseif def.isRoad then
				d.wegen[key] = true
				d.wegModel[key] = m
				table.insert(wegSleutels, key)
				if m:GetAttribute("Spoor") then
					d.rails[key] = true
					d.verbind[key] = mask
					d.overwegen[key] = m
					table.insert(railSleutels, "o" .. key .. ":" .. tostring(mask))
				end
			elseif def.arch == "Station" then
				table.insert(d.stations, { def = Gebouwen.Voetafdruk(def, f), gx = gx, gz = gz })
				table.insert(railSleutels, "s" .. key .. "/" .. f)
			elseif def.arch == "Bushalte" or def.arch == "Busstation" then
				local lijst = def.arch == "Bushalte" and d.haltes or d.depots
				table.insert(lijst, { def = Gebouwen.Voetafdruk(def, f), gx = gx, gz = gz, f = f })
				table.insert(wegSleutels, def.arch .. key .. "/" .. f)
			end
		end
	end
	table.sort(railSleutels)
	table.sort(wegSleutels)
	d.railSig = table.concat(railSleutels, ";")
	d.wegSig = table.concat(wegSleutels, ";")
	return d
end

local function railBuren(d, c: Vector3): { Vector3 }
	local lijst = {}
	local mc = d.verbind[kv(c)]
	for _, dir in DIRS do
		local n = kv(c + dir)
		if d.rails[n] and Vervoer.Verbonden(mc, d.verbind[n], dir.X, dir.Z) then
			table.insert(lijst, dir)
		end
	end
	return lijst
end

-- Treinen ----------------------------------------------------------------------------------

-- Staat er een auto of bus vlak voor de trein (bijvoorbeeld nog op de overweg)?
local verkeerMap: Instance? = nil
local function voertuigOp(pos: Vector3): boolean
	local p = Vector3.new(pos.X, 0, pos.Z)
	for _, cf in Vervoer.Bussen do
		local d = cf:PointToObjectSpace(Vector3.new(p.X, cf.Position.Y, p.Z))
		if math.abs(d.X) < 2.6 and math.abs(d.Z) < 5.5 then
			return true
		end
	end
	verkeerMap = verkeerMap and verkeerMap.Parent and verkeerMap or workspace:FindFirstChild("Verkeer")
	if verkeerMap then
		for _, q in verkeerMap:GetChildren() do
			if q.Name == "Romp" and q:IsA("BasePart") and q.Transparency < 0.9 then
				if (Vector3.new(q.Position.X, 0, q.Position.Z) - p).Magnitude < 3.5 then
					return true
				end
			end
		end
	end
	return false
end

-- Spoorvakjes direct naast een station (daar stopt de trein)
local function stationVakjes(d): { [string]: boolean }
	local stops = {}
	for _, st in d.stations do
		local w, h = st.def.cells[1], st.def.cells[2]
		for x = st.gx - 1, st.gx + w do
			for z = st.gz - 1, st.gz + h do
				local buitenX = x < st.gx or x >= st.gx + w
				local buitenZ = z < st.gz or z >= st.gz + h
				if buitenX ~= buitenZ and d.rails[k(x, z)] then
					stops[k(x, z)] = true
				end
			end
		end
	end
	return stops
end

-- Rijd vanaf cur verder in richting `richting` over het spoor. Bij een wissel kiest de trein
-- steeds een andere tak, zodat hij na een paar ritjes overal is geweest (ook op zijtakken).
-- Geeft de vakjes na cur terug, en of het spoor daarna nog verder gaat (false = stootblok).
local wisselTeller: { [string]: number } = {}
local function rijVerder(d, cur: Vector3, richting: Vector3, max: number): ({ Vector3 }, boolean)
	local lijst = {}
	while #lijst < max do
		local opties = {}
		for _, dd in railBuren(d, cur) do
			if dd ~= -richting then
				table.insert(opties, dd)
			end
		end
		if #opties == 0 then
			return lijst, false
		end
		local keuze = opties[1]
		if #opties > 1 then
			-- rechtdoor eerst, dan de rest
			table.sort(opties, function(p, q)
				local rp, rq = p == richting and 0 or 1, q == richting and 0 or 1
				if rp ~= rq then
					return rp < rq
				end
				return p.X * 3 + p.Z < q.X * 3 + q.Z
			end)
			local wk = kv(cur) .. "/" .. kv(richting)
			local n = wisselTeller[wk] or 0
			wisselTeller[wk] = n + 1
			keuze = opties[n % #opties + 1]
		end
		cur, richting = cur + keuze, keuze
		table.insert(lijst, cur)
	end
	return lijst, true
end

-- Maakt van een rij vakjes een pad van punten (door het midden van elk vakje, met bochtjes)
local function maakPad(cellen: { Vector3 }, ring: boolean)
	local pts = {}
	local celS = {} -- index van het middelste punt per vakje
	local n = #cellen
	for i = 1, n do
		local cur = midden(cellen[i], 0)
		local vorige = ring and cellen[(i - 2) % n + 1] or cellen[i - 1]
		local volgende = ring and cellen[i % n + 1] or cellen[i + 1]
		local a = vorige and (cellen[i] - vorige)
		local b = volgende and (volgende - cellen[i])
		if a and b then
			local p0, p2 = cur - a * (CS / 2), cur + b * (CS / 2)
			local stappen = a == b and 2 or 6
			for s = 0, stappen - 1 do
				table.insert(pts, Vervoer.Boog(p0, cur, p2, s / stappen))
				if s == stappen / 2 then
					celS[i] = #pts
				end
			end
		elseif b then
			table.insert(pts, cur)
			celS[i] = #pts
		elseif a then
			table.insert(pts, cur - a * (CS / 2))
			table.insert(pts, cur)
			celS[i] = #pts
		end
	end
	if ring then
		table.insert(pts, pts[1])
	end
	local cum = { 0 }
	for i = 2, #pts do
		cum[i] = cum[i - 1] + (pts[i] - pts[i - 1]).Magnitude
	end
	local pad = { pts = pts, cum = cum, L = cum[#cum], ring = ring, cellen = cellen, celS = {} }
	for i, idx in celS do
		pad.celS[i] = cum[idx]
	end
	return pad
end

-- Punt op het pad op afstand s vanaf het begin
local function puntOp(pad, s: number): Vector3
	local pts, cum, L = pad.pts, pad.cum, pad.L
	if pad.ring then
		s %= L
	elseif s <= 0 then
		return pts[1] + (pts[1] - pts[2]).Unit * -s
	elseif s >= L then
		local n = #pts
		return pts[n] + (pts[n] - pts[n - 1]).Unit * (s - L)
	end
	local lo, hi = 1, #cum
	while hi - lo > 1 do
		local m = (lo + hi) // 2
		if cum[m] <= s then
			lo = m
		else
			hi = m
		end
	end
	local seg = cum[lo + 1] - cum[lo]
	if seg <= 0 then
		return pts[lo]
	end
	return pts[lo]:Lerp(pts[lo + 1], (s - cum[lo]) / seg)
end

local RIT = 40 -- zoveel vakjes vooruit plant de trein zijn rit

-- Maak een pad van een rij vakjes, met de stations en overwegen erop
local function vulPad(d, cellen: { Vector3 }, verder: boolean)
	local stops = stationVakjes(d)
	local pad = maakPad(cellen, false)
	pad.verder = verder
	pad.stops, pad.overwegen = {}, {}
	for i, c in cellen do
		local ck = kv(c)
		if stops[ck] and pad.celS[i] then
			table.insert(pad.stops, pad.celS[i])
		end
		if d.overwegen[ck] and pad.celS[i] then
			table.insert(pad.overwegen, { key = ck, s = pad.celS[i] })
		end
	end
	-- Een station ligt langs een paar vakjes: de trein stopt één keer, in het midden
	table.sort(pad.stops)
	local samen = {}
	for _, st in pad.stops do
		local laatste = samen[#samen]
		if laatste and st - laatste.tot <= WAGON + 0.5 then
			laatste.tot = st
		else
			table.insert(samen, { van = st, tot = st })
		end
	end
	pad.stops = {}
	for _, g in samen do
		table.insert(pad.stops, (g.van + g.tot) / 2)
	end
	return pad
end

-- Een rit vanaf vakje start in richting dir
local function ritVanaf(d, start: Vector3, dir: Vector3)
	local cellen = { start, start + dir }
	local verder, door = rijVerder(d, start + dir, dir, RIT)
	for _, c in verder do
		table.insert(cellen, c)
	end
	return cellen, door
end

-- Stukken spoor die echt met elkaar verbonden zijn
local function netVan(d, start: Vector3): { [string]: boolean }
	local net, rij = { [kv(start)] = true }, { start }
	while #rij > 0 do
		local c = table.remove(rij)
		for _, dir in railBuren(d, c) do
			local n = c + dir
			if not net[kv(n)] then
				net[kv(n)] = true
				table.insert(rij, n)
			end
		end
	end
	return net
end

local function celVan(p: Vector3): Vector3
	return Vector3.new(math.floor(p.X / CS), 0, math.floor(p.Z / CS))
end

-- Eén trein per stuk spoor met een station (hoogstens 3). Geeft { start, dir, oud } terug.
local function treinRoutes(d, oud)
	local stops = stationVakjes(d)
	local stopLijst = {}
	for key in stops do
		table.insert(stopLijst, key)
	end
	table.sort(stopLijst)
	local routes, gedekt, gebruikt = {}, {}, {}
	for _, key in stopLijst do
		if #routes >= 3 then
			break
		end
		if not gedekt[key] then
			local x, z = string.match(key, "^(-?%d+),(-?%d+)$")
			local start = Vector3.new(tonumber(x), 0, tonumber(z))
			local net = netVan(d, start)
			for k2 in net do
				gedekt[k2] = true
			end
			-- Reed hier al een trein? Dan rijdt die verder waar hij was.
			local vorige = nil
			for _, tr in oud do
				if not gebruikt[tr] and tr.achter and net[kv(celVan(tr.achter))] then
					vorige = tr
					gebruikt[tr] = true
					break
				end
			end
			local van = vorige and celVan(vorige.achter) or start
			local buren = railBuren(d, van)
			if #buren > 0 then
				-- De kant op met het langste stuk spoor (of de kant op waar de trein al reed)
				local best, bestL, bestDoor = nil, -1, false
				for _, dir in buren do
					local cellen, door = ritVanaf(d, van, dir)
					local score = #cellen + (door and 100 or 0)
					if vorige and vorige.richting and dir:Dot(vorige.richting) > 0.5 then
						score += 1000
					end
					if score > bestL then
						best, bestL, bestDoor = cellen, score, door
					end
				end
				local pad = vulPad(d, best, bestDoor)
				if pad.L >= 12 then
					table.insert(routes, { pad = pad, oud = vorige })
				end
			end
		end
	end
	return routes
end

local function nieuweTrein(pad, oud)
	local n = math.clamp(math.floor(pad.L / 16), 1, 3)
	local span = n * WAGON
	if pad.L < span then
		return nil
	end
	local tr = { pad = pad, n = n, span = span, dir = 1, v = 0, wacht = 2, wagons = {}, zicht = 0 }
	if oud then
		tr.sBack = 0
		tr.zicht = 1
		tr.wacht = 0.5
	else
		local c = pad.stops[1] or span / 2
		tr.sBack = math.clamp(c - span / 2, 0, pad.L - span)
	end
	for i = 1, n do
		local soort = (i == 1 or i == n) and "loc" or "wagon"
		local w = maakVoertuig(Vervoer.TreinDelen(soort))
		w.achteruit = n > 1 and i == 1
		table.insert(tr.wagons, w)
	end
	return tr
end

-- Een nieuw stuk rit plannen. omkeren = true: de trein staat bij een stootblok en rijdt terug.
local function nieuweRit(d, tr, omkeren: boolean)
	local pad = tr.pad
	local cellen, celS = pad.cellen, pad.celS
	local n = #cellen
	-- Vakje j: het laatste vakje waarvan het midden van het vakje erna nog achter de trein ligt
	local j = 1
	for i = 1, n - 1 do
		if celS[i + 1] and celS[i + 1] <= tr.sBack - 0.1 then
			j = i
		end
	end
	local nieuw = {}
	local verder, door
	local ref -- afstand op het oude pad van het midden van vakje j+1
	if omkeren then
		for i = n, j, -1 do
			table.insert(nieuw, cellen[i])
		end
		local richting = j < n and (cellen[j] - cellen[j + 1]) or Vector3.new(1, 0, 0)
		verder, door = rijVerder(d, cellen[j], richting, RIT)
	else
		for i = j, n do
			table.insert(nieuw, cellen[i])
		end
		local richting = n > 1 and (cellen[n] - cellen[n - 1]) or Vector3.new(1, 0, 0)
		verder, door = rijVerder(d, cellen[n], richting, RIT)
	end
	for _, c in verder do
		table.insert(nieuw, c)
	end
	local nieuwPad = vulPad(d, nieuw, door)
	if j < n and celS[j + 1] then
		ref = celS[j + 1]
		local refNieuw = omkeren and nieuwPad.celS[n - j] or nieuwPad.celS[2]
		if omkeren then
			-- afstand s op het oude pad hoort bij refNieuw + (ref - s) op het nieuwe
			tr.sBack = refNieuw + (ref - (tr.sBack + tr.span))
		else
			tr.sBack = refNieuw + (tr.sBack - ref)
		end
	elseif omkeren then
		tr.sBack = math.max(0, pad.L - (tr.sBack + tr.span))
	end
	tr.sBack = math.clamp(tr.sBack, 0, math.max(0, nieuwPad.L - tr.span))
	tr.pad = nieuwPad
	if omkeren then
		-- De voorste loc wordt de achterste: de lijst met wagons andersom
		local w = tr.wagons
		for i = 1, #w // 2 do
			w[i], w[#w + 1 - i] = w[#w + 1 - i], w[i]
		end
		for i, wagon in w do
			wagon.achteruit = #w > 1 and i == 1
		end
	end
end

local function treinWeg(tr)
	for _, w in tr.wagons do
		sloop(w)
	end
end

local function treinStap(tr, dt: number, d)
	if d and tr.pad.verder and tr.sBack + tr.span >= tr.pad.L - 5 * CS then
		nieuweRit(d, tr, false) -- het spoor gaat nog verder: alvast de volgende stukken plannen
	end
	local pad, span = tr.pad, tr.span
	tr.zicht = math.min(1, tr.zicht + dt * 1.5)
	if tr.wacht > 0 then
		tr.wacht -= dt
		tr.v = 0
	else
		local c = tr.sBack + span / 2
		local afstand, eind = math.huge, false
		if pad.ring then
			for _, s in pad.stops do
				local dd = (s - c) % pad.L
				if dd > 0.3 and dd < afstand then
					afstand = dd
				end
			end
		else
			local lo, hi = span / 2, pad.L - span / 2
			for _, s in pad.stops do
				local dd = (math.clamp(s, lo, hi) - c) * tr.dir
				if dd > 0.3 and dd < afstand then
					afstand = dd
				end
			end
			local de = ((tr.dir > 0 and hi or lo) - c) * tr.dir
			if not pad.verder and de <= afstand then
				afstand, eind = math.max(0, de), true
			end
		end
		-- Iemand op het spoor? Dan remt de trein op tijd (hoe harder hij rijdt, hoe verder hij kijkt).
		local neus = tr.dir > 0 and tr.sBack + span or tr.sBack
		local kijk = 3 + tr.v * tr.v / (2 * 30)
		local blok = false
		for a = 0.5, kijk, 1.5 do
			local p = puntOp(pad, neus + tr.dir * a) + Vector3.new(0, 2, 0)
			if spelerOp(p, 2.2) or voertuigOp(p) then
				blok = true
				break
			end
		end
		if blok then
			tr.v = math.max(0, tr.v - 30 * dt)
		else
			local vmax = math.sqrt(2 * TREIN_REM * math.max(0, afstand)) + 0.6
			tr.v = math.min(tr.v + TREIN_OP * dt, TREIN_V, vmax)
		end
		local stap = math.min(tr.v * dt, afstand)
		tr.sBack += tr.dir * stap
		if not pad.ring then
			tr.sBack = math.clamp(tr.sBack, 0, math.max(0, pad.L - span))
		end
		if not blok and afstand - stap <= 0.02 then
			-- Aangekomen bij een station (of het eind van het spoor)
			tr.v = 0
			tr.wacht = 3.5
			if eind then
				local bijStation = false
				local cNu = tr.sBack + span / 2
				for _, s in pad.stops do
					if math.abs(math.clamp(s, span / 2, pad.L - span / 2) - cNu) < 1 then
						bijStation = true
					end
				end
				tr.wacht = bijStation and 3.5 or 1.5
				if d then
					nieuweRit(d, tr, true) -- terug, en bij een wissel misschien een andere tak op
					pad = tr.pad
				else
					tr.dir = -tr.dir
				end
			end
		end
	end
	-- Wagons neerzetten: elk wagon op twee draaistellen, zodat hij netjes de bocht om gaat
	local laatste = nil
	for i, w in tr.wagons do
		local sc = tr.sBack + (i - 0.5) * WAGON
		local pf, pr = puntOp(pad, sc + 2.6), puntOp(pad, sc - 2.6)
		local mid = (pf + pr) / 2 + Vector3.new(0, Vervoer.SPOOR_Y, 0)
		local kijk = pf - pr
		if kijk.Magnitude < 0.01 then
			kijk = Vector3.new(0, 0, -1)
		end
		local cf = CFrame.lookAt(mid, mid + kijk)
		local achteruit = w.achteruit or (tr.n == 1 and tr.dir < 0)
		if achteruit then
			cf *= CFrame.Angles(0, math.pi, 0)
		end
		plaats(w, cf, tr.zicht)
		laatste = mid
	end
	tr.plek = laatste and puntOp(pad, tr.sBack + span / 2) or nil
	tr.achter = puntOp(pad, tr.sBack + (tr.dir > 0 and 0 or span))
	tr.richting = (puntOp(pad, tr.sBack + span / 2 + 1) - puntOp(pad, tr.sBack + span / 2 - 1)) * tr.dir
end

-- Is de overweg op afstand s bezet door deze trein (met wat marge ervoor en erachter)?
local function overwegDicht(tr, s: number): boolean
	-- Ruim op tijd dicht (zo'n 2 seconden voor de trein er is), zodat auto's er niet meer op rijden
	local a, b = tr.sBack - 30, tr.sBack + tr.span + 30
	if tr.pad.ring then
		local L = tr.pad.L
		local rel = (s - a) % L
		return rel <= b - a
	end
	return s >= a and s <= b
end

-- Slagbomen en knipperlichten
local boomHoek: { [string]: number } = {}
local ROOD_AAN, ROOD_UIT = Color3.fromRGB(255, 40, 40), Color3.fromRGB(90, 20, 20)
local function overwegen(d, dt: number)
	local knipper = (os.clock() * 2) % 2 < 1
	for key, m in d.overwegen do
		if m.Parent then
			local dicht = Vervoer.Dicht[key] == true
			local h = boomHoek[key] or Vervoer.BOOM_OPEN
			local doel = dicht and 0 or Vervoer.BOOM_OPEN
			local stap = math.rad(70) * dt
			h = h < doel and math.min(doel, h + stap) or math.max(doel, h - stap)
			boomHoek[key] = h
			if dicht or h < Vervoer.BOOM_OPEN - 0.001 or m:GetAttribute("OVBezig") then
				m:SetAttribute("OVBezig", dicht or h < Vervoer.BOOM_OPEN - 0.001)
				for _, p in m:GetChildren() do
					if p.Name == "Slagboom" then
						local piv, af = p:GetAttribute("Pivot"), p:GetAttribute("Afstand")
						if typeof(piv) == "CFrame" and typeof(af) == "number" then
							p.CFrame = piv * CFrame.Angles(0, 0, h) * CFrame.new(af, 0, 0)
						end
					elseif p.Name == "Knipper" then
						local aan = dicht and ((p:GetAttribute("Kant") == 1) == knipper)
						p.Color = aan and ROOD_AAN or ROOD_UIT
						p.Material = aan and Enum.Material.Neon or Enum.Material.SmoothPlastic
					end
				end
			end
		end
	end
end

-- Bussen -----------------------------------------------------------------------------------

-- Op welk wegvakje stopt de bus bij deze halte? Liefst recht voor de deur.
local function halteVak(d, h): Vector3?
	local w, hh = h.def.cells[1], h.def.cells[2]
	local dir = Gebouwen.Richting[h.f] or Gebouwen.Richting[0]
	local kandidaten = {}
	if dir.Z < 0 then
		for x = h.gx, h.gx + w - 1 do
			table.insert(kandidaten, Vector3.new(x, 0, h.gz - 1))
		end
	elseif dir.Z > 0 then
		for x = h.gx, h.gx + w - 1 do
			table.insert(kandidaten, Vector3.new(x, 0, h.gz + hh))
		end
	elseif dir.X < 0 then
		for z = h.gz, h.gz + hh - 1 do
			table.insert(kandidaten, Vector3.new(h.gx - 1, 0, z))
		end
	else
		for z = h.gz, h.gz + hh - 1 do
			table.insert(kandidaten, Vector3.new(h.gx + w, 0, z))
		end
	end
	-- het middelste vakje eerst
	local mid = (#kandidaten + 1) / 2
	local beste, besteAfst = nil, math.huge
	for i, c in kandidaten do
		if d.wegen[kv(c)] and math.abs(i - mid) < besteAfst then
			beste, besteAfst = c, math.abs(i - mid)
		end
	end
	if beste then
		return beste
	end
	-- anders: elk wegvakje dat ertegenaan ligt
	for x = h.gx - 1, h.gx + w do
		for z = h.gz - 1, h.gz + hh do
			local buitenX = x < h.gx or x >= h.gx + w
			local buitenZ = z < h.gz or z >= h.gz + hh
			if buitenX ~= buitenZ and d.wegen[k(x, z)] then
				return Vector3.new(x, 0, z)
			end
		end
	end
	return nil
end

-- Kortste weg over de wegen (breedte-eerst zoeken)
local function zoek(d, van: Vector3)
	local vorige = { [kv(van)] = false }
	local afst = { [kv(van)] = 0 }
	local rij = { van }
	local i = 1
	while i <= #rij and i < 20000 do
		local c = rij[i]
		i += 1
		for _, dir in DIRS do
			local v = c + dir
			local key = kv(v)
			if d.wegen[key] and vorige[key] == nil then
				vorige[key] = c
				afst[key] = afst[kv(c)] + 1
				table.insert(rij, v)
			end
		end
	end
	return vorige, afst
end

local function padNaar(vorige, van: Vector3, naar: Vector3): { Vector3 }
	local lijst = {}
	local c: Vector3? = naar
	while c and #lijst < 20000 do
		table.insert(lijst, 1, c)
		if c == van then
			break
		end
		c = vorige[kv(c)] or nil
	end
	return lijst
end

-- De buslijn: van halte naar halte (de dichtstbijzijnde eerst) en weer terug naar de eerste.
local function busRoute(d)
	local stops, gezien = {}, {}
	for _, lijst in { d.depots, d.haltes } do
		for _, h in lijst do
			local c = halteVak(d, h)
			if c and not gezien[kv(c)] then
				gezien[kv(c)] = true
				table.insert(stops, c)
			end
		end
	end
	if #stops < 2 then
		return nil
	end
	local zoekCache = {}
	local function zoekVan(c: Vector3)
		local key = kv(c)
		if not zoekCache[key] then
			local v, a = zoek(d, c)
			zoekCache[key] = { v, a }
		end
		return zoekCache[key][1], zoekCache[key][2]
	end
	local orde = { stops[1] }
	local rest = {}
	for i = 2, #stops do
		table.insert(rest, stops[i])
	end
	while #rest > 0 do
		local _, afst = zoekVan(orde[#orde])
		local beste, besteI = math.huge, nil
		for i, c in rest do
			local a = afst[kv(c)]
			if a and a < beste then
				beste, besteI = a, i
			end
		end
		if not besteI then
			break
		end
		table.insert(orde, table.remove(rest, besteI))
	end
	if #orde < 2 then
		return nil
	end
	local route = {}
	for i = 1, #orde do
		local a, b = orde[i], orde[i % #orde + 1]
		local vorige = zoekVan(a)
		local pad = padNaar(vorige, a, b)
		for j = (i == 1) and 1 or 2, #pad do
			table.insert(route, pad[j])
		end
	end
	table.remove(route) -- het laatste vakje is weer het eerste
	if #route < 2 then
		return nil
	end
	local isStop = {}
	for _, c in orde do
		isStop[kv(c)] = true
	end
	local halte = {}
	for i, c in route do
		halte[i] = isStop[kv(c)] == true
	end
	return { cellen = route, halte = halte, aantalHaltes = #orde }
end

local busNr = 0
local function nieuweBus(route, i: number)
	busNr += 1
	local kleur = Vervoer.BUS_KLEUREN[(busNr - 1) % #Vervoer.BUS_KLEUREN + 1]
	local lijn = ({ "1  CENTRUM", "2  STRAND", "3  STATION", "4  PARK" })[(busNr - 1) % 4 + 1]
	return { v = maakVoertuig(Vervoer.BusDelen(kleur, lijn)), i = i, t = 0, zicht = 0, wacht = 1, vast = 0, negeer = 0 }
end

local function groenVoor(d, c: Vector3, dir: Vector3): boolean
	local m = d.wegModel[kv(c)]
	if not (m and m.Parent and m:GetAttribute("Stoplicht")) then
		return true
	end
	local as = math.abs(dir.X) > 0.5 and "x" or "z"
	return Config.Stoplicht(workspace:GetServerTimeNow(), math.floor(c.X + 0.5), math.floor(c.Z + 0.5), as) == "groen"
end

local function voertuigVoor(stad, bus, cf: CFrame): boolean
	local voor = cf.Position + cf.LookVector * 6
	for _, b in stad.bussen do
		if b ~= bus and b.cf and not b.weg and (b.cf.Position - voor).Magnitude < 4.5 and b.cf.LookVector:Dot(cf.LookVector) > 0.3 then
			return true
		end
	end
	verkeerMap = verkeerMap and verkeerMap.Parent and verkeerMap or workspace:FindFirstChild("Verkeer")
	if verkeerMap then
		for _, p in verkeerMap:GetChildren() do
			if p.Name == "Romp" and p:IsA("BasePart") and p.Transparency < 0.9 then
				if (p.Position - voor).Magnitude < 3.5 and p.CFrame.LookVector:Dot(cf.LookVector) > 0.3 then
					return true
				end
			end
		end
	end
	return false
end

local function busStap(stad, bus, dt: number)
	local route = stad.route
	if bus.weg or not route then
		bus.weg = true
		bus.zicht = math.max(0, bus.zicht - dt * 2)
		if bus.cf then
			plaats(bus.v, bus.cf, bus.zicht)
		end
		return
	end
	local d = stad.data
	local cellen = route.cellen
	local n = #cellen
	bus.i = (bus.i - 1) % n + 1
	local c = cellen[bus.i]
	local binnen = c - cellen[(bus.i - 2) % n + 1]
	local uit = cellen[bus.i % n + 1] - c
	local keren = binnen == -uit
	local lengte = binnen == uit and CS or (keren and CS * 1.3 or CS * 0.8)
	bus.zicht = math.min(1, bus.zicht + dt * 2)

	-- Wachten: bij de halte, voor een speler, achter een auto of bus, bij rood of bij een dichte overweg
	local wacht = false
	if bus.wacht > 0 then
		bus.wacht -= dt
		wacht = true
	end
	local cf = bus.cf
	if not wacht and cf then
		if spelerOp(cf.Position + cf.LookVector * 5.5, 2.6) then
			wacht = true
		elseif bus.negeer <= 0 and voertuigVoor(stad, bus, cf) then
			wacht = true
			bus.vast += dt
			if bus.vast > 5 then
				-- Al heel lang vast (iedereen wacht op elkaar)? Dan rijdt de bus toch door.
				bus.negeer, bus.vast = 1.5, 0
			end
		else
			bus.vast = 0
		end
	end
	bus.negeer -= dt
	if not wacht and bus.t >= 0.55 and bus.t < 1 then
		local volgend = c + uit
		if not groenVoor(d, volgend, uit) then
			wacht = true
		elseif Vervoer.Dicht[kv(volgend)] and not Vervoer.Dicht[kv(c)] then
			wacht = true
		end
	end
	if not wacht then
		local oud = bus.t
		bus.t += BUS_V * dt / lengte
		if route.halte[bus.i] and oud < 0.5 and bus.t >= 0.5 then
			bus.t = 0.5
			bus.wacht = 3 -- deuren open, mensen in en uit
		end
		if bus.t >= 1 then
			bus.t -= 1
			bus.i = bus.i % n + 1
			return busStap(stad, bus, 0)
		end
	end

	-- Waar staat de bus nu? Een bochtje door het midden van het vakje, of keren op een doodlopend eind.
	local t = bus.t
	local m = midden(c, WEGHOOGTE)
	local pos, richting
	if keren then
		local p0 = m - binnen * (CS / 2)
		if t < 0.35 then
			pos, richting = p0:Lerp(m, t / 0.35), binnen
		elseif t < 0.65 then
			local hoek = (t - 0.35) / 0.3 * math.pi
			local links = Vector3.new(binnen.Z, 0, -binnen.X)
			pos, richting = m, binnen * math.cos(hoek) + links * math.sin(hoek)
		else
			pos, richting = m:Lerp(m + uit * (CS / 2), (t - 0.65) / 0.35), uit
		end
	else
		local p0, p2 = m - binnen * (CS / 2), m + uit * (CS / 2)
		pos = Vervoer.Boog(p0, m, p2, t)
		richting = 2 * (1 - t) * (m - p0) + 2 * t * (p2 - m)
		if richting.Magnitude < 0.01 then
			richting = uit
		end
	end
	richting = richting.Unit
	pos += Vector3.new(-richting.Z, 0, richting.X) * BAAN
	bus.cf = CFrame.lookAt(pos, pos + richting)
	plaats(bus.v, bus.cf, bus.zicht)
end

-- Per stad bijhouden ------------------------------------------------------------------------
local steden: { [Instance]: any } = {}

local function volgStad(f: Instance)
	if steden[f] or not f:IsA("Folder") or string.sub(f.Name, 1, 5) ~= "Stad_" then
		return
	end
	local stad = { folder = f, vuil = true, railSig = nil, wegSig = nil, treinen = {}, bussen = {}, route = nil, data = nil, check = 0 }
	steden[f] = stad
	local function markeer()
		stad.vuil = true
	end
	f.ChildAdded:Connect(markeer)
	f.ChildRemoved:Connect(markeer)
end

for _, f in workspace:GetChildren() do
	volgStad(f)
end
workspace.ChildAdded:Connect(volgStad)

local function herlees(stad)
	local d = lees(stad.folder)
	stad.data = d
	if d.railSig ~= stad.railSig then
		stad.railSig = d.railSig
		local oud = stad.treinen
		stad.treinen = {}
		for _, r in treinRoutes(d, oud) do
			local tr = nieuweTrein(r.pad, r.oud)
			if tr then
				table.insert(stad.treinen, tr)
			end
		end
		for _, tr in oud do
			treinWeg(tr)
		end
	end
	if d.wegSig ~= stad.wegSig then
		stad.wegSig = d.wegSig
		local route = busRoute(d)
		stad.route = route
		if not route then
			for _, b in stad.bussen do
				b.weg = true
			end
			return
		end
		-- Bestaande bussen rijden verder op de nieuwe lijn (als hun stukje weg er nog is)
		local plek = {}
		for i, c in route.cellen do
			plek[kv(c)] = plek[kv(c)] or i
		end
		local actief = 0
		for _, b in stad.bussen do
			if not b.weg then
				local cOud = b.cel
				local j = cOud and plek[kv(cOud)]
				if j then
					b.i = j
					actief += 1
				else
					b.weg = true
				end
			end
		end
		local aantal = math.clamp(route.aantalHaltes // 2, 1, 3) + (#d.depots > 0 and 1 or 0)
		local n = #route.cellen
		aantal = math.min(aantal, math.max(1, n // 6))
		for _, b in stad.bussen do
			if not b.weg and actief > aantal then
				b.weg = true
				actief -= 1
			end
		end
		local nieuw = 0
		while actief < aantal do
			local i = math.floor(nieuw * n / aantal) % n + 1
			table.insert(stad.bussen, nieuweBus(route, i))
			actief += 1
			nieuw += 1
		end
	end
end

RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	table.clear(Vervoer.Dicht)
	table.clear(Vervoer.Bussen)
	for f, stad in steden do
		if not f.Parent then
			for _, tr in stad.treinen do
				treinWeg(tr)
			end
			for _, b in stad.bussen do
				sloop(b.v)
			end
			steden[f] = nil
			continue
		end
		stad.check -= dt
		if stad.vuil or stad.check <= 0 then
			stad.vuil = false
			stad.check = 1.5 -- af en toe opnieuw kijken (bijvoorbeeld als een weg een overweg wordt)
			local ok, err = pcall(herlees, stad)
			if not ok then
				warn("OV: " .. tostring(err))
			end
		end
		for _, tr in stad.treinen do
			treinStap(tr, dt, stad.data)
			for _, o in tr.pad.overwegen do
				if overwegDicht(tr, o.s) then
					Vervoer.Dicht[o.key] = true
				end
			end
		end
		for i = #stad.bussen, 1, -1 do
			local b = stad.bussen[i]
			busStap(stad, b, dt)
			if b.route ~= stad.route then
				b.route = stad.route
			end
			if stad.route and not b.weg then
				b.cel = stad.route.cellen[b.i]
			end
			if b.weg and b.zicht <= 0 then
				sloop(b.v)
				table.remove(stad.bussen, i)
			elseif b.cf and not b.weg then
				table.insert(Vervoer.Bussen, b.cf)
			end
		end
	end
	for _, stad in steden do
		if stad.data then
			overwegen(stad.data, dt)
		end
	end
end)
