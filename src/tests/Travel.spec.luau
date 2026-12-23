local Server = game:GetService("ServerScriptService").Server
local TravelService = require(Server.TravelService)
local PitService = require(Server.PitService)
local PlayerState = require(Server.PlayerState)
local PitMemory = require(Server.PitMemory)
local PitLayout = require(game:GetService("ReplicatedStorage").Shared.PitLayout)
local Kit = require(Server.Kit)

-- Jugador falso: un personaje con HumanoidRootPart y los métodos que usa el viaje.
local function fakePlayer(): (any, Model)
	local model = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Anchored = true
	root.Parent = model
	model.PrimaryPart = root
	local player = {
		Character = model,
		SetAttribute = function() end,
		RequestStreamAroundAsync = function() end,
	}
	return player, model
end

local function eachBlock(slot: number, layer: number, fn: (BasePart) -> ())
	for _, d in workspace.Pits["Slot_" .. slot].Blocks:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Layer") == layer and d:GetAttribute("X") == 1 and d:GetAttribute("Z") == 1 then
			fn(d)
		end
	end
end

-- Rompe el bloque (layer, 1, 1) del espacio como lo haría un golpe: lo borra y lo recuerda.
local function breakBlock(slot: number, layer: number)
	local mem = PitService.memoryOf(slot) :: PitMemory.Memory
	PitMemory.record(mem, layer, 1, 1, 0)
	eachBlock(slot, layer, function(block)
		block:Destroy()
	end)
end

local function blockExists(slot: number, layer: number): boolean
	local found = false
	eachBlock(slot, layer, function()
		found = true
	end)
	return found
end

-- Bloques de Blocks que tocan una caja de 2×5×2 alrededor del punto.
local function blocksAround(slot: number, position: Vector3): number
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Pits["Slot_" .. slot].Blocks }
	return #workspace:GetPartBoundsInBox(CFrame.new(position), Vector3.new(2, 5, 2), params)
end

local function findBlock(slot: number, layer: number, x: number, z: number): BasePart?
	for _, d in workspace.Pits["Slot_" .. slot].Blocks:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Layer") == layer and d:GetAttribute("X") == x and d:GetAttribute("Z") == z then
			return d
		end
	end
	return nil
end

-- Rompe (en memoria y en el mundo) el bloque (layer, x, z).
local function breakAt(slot: number, layer: number, x: number, z: number)
	PitMemory.record(PitService.memoryOf(slot) :: PitMemory.Memory, layer, x, z, 0)
	local block = findBlock(slot, layer, x, z)
	if block then
		block:Destroy()
	end
end

-- Daña (en memoria y en el mundo) el bloque (layer, x, z) dejándole hp de vida.
local function damageAt(slot: number, layer: number, x: number, z: number, hp: number)
	PitMemory.record(PitService.memoryOf(slot) :: PitMemory.Memory, layer, x, z, hp)
	local block = findBlock(slot, layer, x, z)
	if block then
		block:SetAttribute("HP", hp)
	end
end

local function cleanup(state: PlayerState.State, model: Model)
	model:Destroy()
	if state.slot then
		PitService.freeSlot(state.slot)
	end
end

return {
	["se puede viajar al empezar"] = function(t)
		local s = PlayerState.new(1)
		t.eq(TravelService.canTravel(s, 0), true)
	end,
	["hay que esperar 5 segundos entre viajes"] = function(t)
		local s = PlayerState.new(1)
		s.lastTravel = 0
		t.eq(TravelService.canTravel(s, 4.9), false)
		t.eq(TravelService.canTravel(s, 5), true)
	end,
	["sin haber picado, la última profundidad es la capa 1"] = function(t)
		local s = PlayerState.new(1)
		t.eq(TravelService.deepestStartLayer(s, 1), 1)
	end,
	["solo se entra a pozos desbloqueados"] = function(t)
		local s = PlayerState.new(1)
		t.eq(TravelService.canEnter(s, 1), true)
		t.eq(TravelService.canEnter(s, 2), false)
		s.unlockedPit = 2
		t.eq(TravelService.canEnter(s, 2), true)
	end,
	["destinos inválidos se rechazan"] = function(t)
		local s = PlayerState.new(1)
		s.unlockedPit = 10
		for _, bad in { 0, 11, 99, 1.5, "1", nil, {}, 0 / 0 } do
			t.eq(TravelService.canEnter(s, bad :: any), false, tostring(bad))
		end
	end,
	["no se puede viajar al Pozo 11"] = function(t)
		local s = PlayerState.new(1)
		s.unlockedPit = 11
		t.eq(TravelService.canEnter(s, 10), true)
		t.eq(TravelService.canEnter(s, 11), false)
	end,
	["la última profundidad se cuenta por pozo"] = function(t)
		local s = PlayerState.new(1)
		s.deepest[1] = 17
		t.eq(TravelService.deepestStartLayer(s, 1), 17)
		t.eq(TravelService.deepestStartLayer(s, 2), 1)
	end,
	["quien entró sin pozo libre recibe uno al viajar"] = function(t)
		local s = PlayerState.new(4242)
		local ok = TravelService.ensureSlot(s)
		local slot = s.slot
		if slot then
			PitService.freeSlot(slot)
		end
		t.eq(ok, true)
		t.truthy(slot ~= nil, "no se asignó pozo")
	end,
	["con todos los pozos ocupados no se puede entrar"] = function(t)
		local taken = {}
		while true do
			local slot = PitService.allocateSlot(5000 + #taken)
			if slot == nil then
				break
			end
			table.insert(taken, slot)
		end
		local s = PlayerState.new(4243)
		-- pcall: los espacios se liberan aunque falle, si no el jugador real se queda sin pozo.
		local called, ok = pcall(TravelService.ensureSlot, s)
		for _, slot in taken do
			PitService.freeSlot(slot)
		end
		if s.slot then
			PitService.freeSlot(s.slot)
		end
		t.truthy(called, tostring(ok))
		t.eq(ok, false)
		t.eq(s.slot, nil)
	end,
	["no empieza un viaje mientras otro sigue en curso"] = function(t)
		local s = PlayerState.new(1)
		t.eq(TravelService.tryBegin(s), true)
		t.eq(TravelService.tryBegin(s), false)
		TravelService.finish(s)
		t.eq(TravelService.tryBegin(s), true)
	end,
	["toRoom deja al jugador en la sala del pozo"] = function(t)
		local player, model = fakePlayer()
		local s = PlayerState.new(7010)
		s.unlockedPit = 2
		s.deepest[2] = 30
		local result = TravelService.toRoom(player, s, 2)
		local slot = s.slot :: number
		local position = model:GetPivot().Position
		local expected = PitLayout.roomStandPosition(slot, 2)
		cleanup(s, model)
		t.eq(result, "Ok")
		t.eq(s.pit, 2)
		t.near((position - expected).Magnitude, 0, 0.01)
	end,
	["durante el viaje el jugador queda quieto en el aire y al llegar se suelta sin velocidad"] = function(t)
		-- Los pozos comparten lugar: al armar el 2 desaparece el suelo del 1 mientras la zona todavía carga.
		local player, model = fakePlayer()
		local root = model.PrimaryPart :: BasePart
		root.Anchored = false
		local heldWhileLoading = false
		player.RequestStreamAroundAsync = function()
			heldWhileLoading = root.Anchored
		end
		local s = PlayerState.new(7011)
		s.unlockedPit = 2
		TravelService.toPit(player, s, 2, 1)
		local anchored = root.Anchored
		cleanup(s, model)
		t.eq(heldWhileLoading, true, "cae mientras carga la zona")
		t.eq(anchored, false, "quedó congelado")
	end,
	["quien viaja sentado en una banca se levanta antes de moverse"] = function(t)
		-- El asiento une al personaje con un Weld ("SeatWeld"): si sigue ahí al moverlo, lo regresa a la banca.
		local player, model = fakePlayer()
		local root = model.PrimaryPart :: BasePart
		root.Anchored = false
		local humanoid = Instance.new("Humanoid")
		humanoid.Parent = model
		model.Parent = workspace
		local seat = Instance.new("Part")
		seat.Anchored = true
		seat.Parent = workspace
		local weld = Instance.new("Weld")
		weld.Name = "SeatWeld"
		weld.Part0, weld.Part1 = seat, root
		weld.Parent = seat
		humanoid.Sit = true
		local weldedWhileLoading = true
		player.RequestStreamAroundAsync = function()
			weldedWhileLoading = weld.Parent ~= nil
		end
		local s = PlayerState.new(7099)
		TravelService.toSpawn(player, s)
		local sitting = humanoid.Sit
		cleanup(s, model)
		seat:Destroy()
		t.eq(weldedWhileLoading, false, "sigue unido a la banca")
		t.eq(sitting, false, "sigue sentado")
	end,
	["si el viaje falla, el jugador no queda congelado"] = function(t)
		local player, model = fakePlayer()
		local root = model.PrimaryPart :: BasePart
		root.Anchored = false
		player.SetAttribute = function()
			error("falla a propósito (prueba)")
		end
		local s = PlayerState.new(7012)
		TravelService.toPit(player, s, 1, 1)
		local anchored, travelling = root.Anchored, s.travelling
		cleanup(s, model)
		t.eq(anchored, false)
		t.eq(travelling, false)
	end,
	["ir al spawn no borra el pozo"] = function(t)
		local player, model = fakePlayer()
		local s = PlayerState.new(7001)
		TravelService.toPit(player, s, 1, 1)
		TravelService.toSpawn(player, s)
		local slot = s.slot :: number
		local count, current = PitService.blockCount(slot), PitService.currentPit(slot)
		cleanup(s, model)
		t.truthy(count > 0, "el pozo se borró")
		t.eq(current, 1)
	end,
	["morir no borra el pozo"] = function(t)
		local player, model = fakePlayer()
		local s = PlayerState.new(7002)
		TravelService.toPit(player, s, 1, 1)
		TravelService.leavePit(player, s)
		local slot = s.slot :: number
		local count, pit = PitService.blockCount(slot), s.pit
		cleanup(s, model)
		t.truthy(count > 0, "el pozo se borró")
		t.eq(pit, nil)
	end,
	["volver al mismo pozo no lo rearma"] = function(t)
		local player, model = fakePlayer()
		local s = PlayerState.new(7003)
		TravelService.toPit(player, s, 1, 1)
		local slot = s.slot :: number
		breakBlock(slot, 1)
		TravelService.toSpawn(player, s)
		TravelService.toDeepest(player, s, 1)
		local exists = blockExists(slot, 1)
		cleanup(s, model)
		t.eq(exists, false)
	end,
	["cambiar de pozo y volver conserva la memoria"] = function(t)
		local player, model = fakePlayer()
		local s = PlayerState.new(7004)
		TravelService.toPit(player, s, 1, 1)
		local slot = s.slot :: number
		breakBlock(slot, 1)
		TravelService.toPit(player, s, 2, 1)
		breakBlock(slot, 1)
		TravelService.toPit(player, s, 1, 1)
		local back1 = blockExists(slot, 1)
		TravelService.toPit(player, s, 2, 1)
		local back2 = blockExists(slot, 1)
		cleanup(s, model)
		t.eq(back1, false, "el Pozo 1 olvidó el bloque")
		t.eq(back2, false, "el Pozo 2 olvidó el bloque")
	end,
	["la entrada rearma el Pozo 1 si había otro"] = function(t)
		local player, model = fakePlayer()
		local s = PlayerState.new(7005)
		TravelService.toPit(player, s, 2, 1)
		TravelService.enterMine(player, s)
		local slot = s.slot :: number
		local current = PitService.currentPit(slot)
		local others = 0
		for _, d in workspace.Pits["Slot_" .. slot].Blocks:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("Pit") == 2 then
				others += 1
			end
		end
		cleanup(s, model)
		t.eq(current, 1)
		t.eq(others, 0)
	end,
	["al llegar al pozo el pico queda en la mano"] = function(t)
		local player, model = fakePlayer()
		Instance.new("Humanoid").Parent = model
		model.Parent = workspace
		local backpack = Instance.new("Backpack")
		Kit.make(1).Parent = backpack
		player.FindFirstChildOfClass = function(_, class: string)
			return if class == "Backpack" then backpack else nil
		end
		local s = PlayerState.new(7008)
		TravelService.enterMine(player, s)
		local held = model:FindFirstChild("Pico") ~= nil
		cleanup(s, model)
		backpack:Destroy()
		t.truthy(held, "el pico sigue guardado")
	end,
	["la entrada lleva a la plataforma"] = function(t)
		local player, model = fakePlayer()
		local s = PlayerState.new(7006)
		TravelService.enterMine(player, s)
		local slot = s.slot :: number
		local distance = (model:GetPivot().Position - PitLayout.platformPosition(slot)).Magnitude
		local pit = s.pit
		cleanup(s, model)
		t.eq(pit, 1)
		t.truthy(distance < 1, "lejos de la plataforma: " .. distance)
	end,
	["volver con el portal abierto no lo duplica"] = function(t)
		local player, model = fakePlayer()
		local s = PlayerState.new(7007)
		s.deepest[1] = 30
		TravelService.toDeepest(player, s, 1)
		TravelService.toSpawn(player, s)
		TravelService.toDeepest(player, s, 1)
		local slot = s.slot :: number
		local portals = 0
		for _, c in workspace.Pits["Slot_" .. slot]:GetChildren() do
			if c.Name == "Portal" then
				portals += 1
			end
		end
		cleanup(s, model)
		t.eq(portals, 1)
	end,
	["toPit llega a una capa que existe"] = function(t)
		local player, model = fakePlayer()
		local s = PlayerState.new(7008)
		PitMemory.forPit(s.memory, 2).lo = 6
		TravelService.toPit(player, s, 2, 1)
		local slot = s.slot :: number
		local y = model:GetPivot().Position.Y
		local expected = PitLayout.standPosition(slot, 6).Y
		cleanup(s, model)
		t.eq(y, expected)
	end,
	["teletransportar al pozo cae en una columna cavada, no dentro de bloques"] = function(t)
		local player, model = fakePlayer()
		local s = PlayerState.new(7009)
		s.deepest[1] = 10
		PitMemory.forPit(s.memory, 1).lo = 5
		TravelService.toPit(player, s, 1, 1) -- arma las capas 5 a 15
		local slot = s.slot :: number
		for layer = 5, 9 do
			breakAt(slot, layer, 2, 3)
		end
		TravelService.toSpawn(player, s)
		TravelService.toPit(player, s, 1, 10)
		local position = model:GetPivot().Position
		local expected = PitLayout.standPositionAt(slot, 10, 2, 3)
		local around = blocksAround(slot, position)
		cleanup(s, model)
		t.truthy((position - expected).Magnitude < 0.01, "posición " .. tostring(position))
		t.eq(around, 0)
	end,
	-- 2026-12-20: el menú de viajar y el portal dejan en la plataforma de arriba, como el marco del spawn.
	["el menú de viajar sin la caverna abierta deja en la plataforma, aunque haya cavado hondo"] = function(t)
		local player, model = fakePlayer()
		local s = PlayerState.new(7015)
		s.unlockedPit = 2
		s.deepest[2] = 12
		PitMemory.forPit(s.memory, 2).lo = 5
		local result = TravelService.toDeepest(player, s, 2)
		local slot = s.slot :: number
		local distance = (model:GetPivot().Position - PitLayout.platformPosition(slot)).Magnitude
		local pit, built = s.pit, PitService.currentPit(slot)
		cleanup(s, model)
		t.eq(result, "Ok")
		t.eq(pit, 2)
		t.eq(built, 2)
		t.truthy(distance < 1, "lejos de la plataforma: " .. distance)
	end,
	["toPlatform (el portal) deja en la plataforma del pozo nuevo"] = function(t)
		local player, model = fakePlayer()
		local s = PlayerState.new(7016)
		s.unlockedPit = 2
		TravelService.toPit(player, s, 1, 1)
		local result = TravelService.toPlatform(player, s, 2)
		local slot = s.slot :: number
		local distance = (model:GetPivot().Position - PitLayout.platformPosition(slot)).Magnitude
		local pit, built = s.pit, PitService.currentPit(slot)
		cleanup(s, model)
		t.eq(result, "Ok")
		t.eq(pit, 2)
		t.eq(built, 2)
		t.truthy(distance < 1, "lejos de la plataforma: " .. distance)
	end,
	["con la capa 30 rota en una columna, el viaje deja en el inicio del parkour"] = function(t)
		local player, model = fakePlayer()
		local s = PlayerState.new(7011)
		s.deepest[1] = 30
		local mem = PitMemory.forPit(s.memory, 1)
		for layer = 1, 29 do
			for x = 1, 6 do
				for z = 1, 6 do
					PitMemory.record(mem, layer, x, z, 0)
				end
			end
		end
		PitMemory.record(mem, 30, 3, 3, 0) -- el túnel más cercano al centro llega hasta la caverna
		TravelService.toDeepest(player, s, 1)
		local slot = s.slot :: number
		local position = model:GetPivot().Position
		local expected = PitLayout.startStand(slot)
		cleanup(s, model)
		t.near((position - expected).Magnitude, 0, 0.01)
	end,
	["sin columna cavada se queda en la capa más alta que existe"] = function(t)
		local player, model = fakePlayer()
		local s = PlayerState.new(7010)
		s.deepest[1] = 10
		PitMemory.forPit(s.memory, 1).lo = 5
		TravelService.toPit(player, s, 1, 10)
		local slot = s.slot :: number
		local position = model:GetPivot().Position
		local around = blocksAround(slot, position)
		cleanup(s, model)
		t.truthy((position - PitLayout.standPosition(slot, 5)).Magnitude < 0.01, "posición " .. tostring(position))
		t.eq(around, 0)
	end,
	["reiniciar los pozos los arma nuevos desde la capa 1"] = function(t)
		local player, model = fakePlayer()
		local s = PlayerState.new(7011)
		TravelService.toPit(player, s, 1, 1)
		local slot = s.slot :: number
		breakBlock(slot, 1)
		TravelService.toSpawn(player, s)
		TravelService.resetPits(s)
		TravelService.enterMine(player, s)
		local exists = blockExists(slot, 1)
		local mem = PitService.memoryOf(slot) :: PitMemory.Memory
		local lo, empty = mem.lo, next(mem.blocks) == nil
		cleanup(s, model)
		t.eq(exists, true)
		t.eq(lo, 1)
		t.eq(empty, true)
	end,
	["un bloque dañado conserva su vida tras ir al spawn y volver"] = function(t)
		local player, model = fakePlayer()
		local s = PlayerState.new(7012)
		TravelService.toPit(player, s, 1, 1)
		local slot = s.slot :: number
		damageAt(slot, 1, 2, 2, 3)
		TravelService.toSpawn(player, s)
		TravelService.toDeepest(player, s, 1)
		local after = findBlock(slot, 1, 2, 2)
		local hp = after and after:GetAttribute("HP")
		cleanup(s, model)
		t.eq(hp, 3)
	end,
	["tras morir y entrar por la entrada, lo roto sigue roto y lo dañado conserva su vida"] = function(t)
		local player, model = fakePlayer()
		local s = PlayerState.new(7013)
		TravelService.toPit(player, s, 1, 1)
		local slot = s.slot :: number
		breakBlock(slot, 1)
		damageAt(slot, 1, 2, 2, 3)
		TravelService.leavePit(player, s)
		TravelService.enterMine(player, s)
		local broken = blockExists(slot, 1)
		local after = findBlock(slot, 1, 2, 2)
		local hp = after and after:GetAttribute("HP")
		cleanup(s, model)
		t.eq(broken, false)
		t.eq(hp, 3)
	end,
	["volver a un pozo con el cofre reclamado lo muestra abierto"] = function(t)
		local player, model = fakePlayer()
		local s = PlayerState.new(7014)
		s.unlockedPit = 2
		s.chestsClaimed[1] = true
		TravelService.toPit(player, s, 2, 1)
		TravelService.toPit(player, s, 1, 1)
		local slot = s.slot :: number
		local chest = PitService.chest(slot)
		local text = chest and chest:GetAttribute("ActionText")
		cleanup(s, model)
		t.eq(text, "Cofre ya reclamado")
	end,
	["roomOpen: algún bloque roto en la capa 30"] = function(t)
		local s = PlayerState.new(7020)
		t.eq(TravelService.roomOpen(s, 2), false)
		local mem = PitMemory.forPit(s.memory, 2)
		PitMemory.record(mem, 30, 3, 3, 5)
		t.eq(TravelService.roomOpen(s, 2), false, "dañado no es roto")
		PitMemory.record(mem, 30, 3, 4, 0)
		t.eq(TravelService.roomOpen(s, 2), true)
	end,
	["volver a la sala sin vencerlo deja en el inicio"] = function(t)
		-- Ronda guardada de antes del parkour: capa 30 abierta y el cofre sin reclamar.
		local player, model = fakePlayer()
		local s = PlayerState.new(7021)
		s.unlockedPit = 2
		s.deepest[2] = 30
		local mem = PitMemory.forPit(s.memory, 2)
		mem.lo = 30
		for x = 1, 6 do
			for z = 1, 6 do
				PitMemory.record(mem, 30, x, z, 0)
			end
		end
		local result = TravelService.toDeepest(player, s, 2)
		local slot = s.slot :: number
		local position = model:GetPivot().Position
		local expected = PitLayout.startStand(slot)
		cleanup(s, model)
		t.eq(result, "Ok")
		t.near((position - expected).Magnitude, 0, 0.01)
	end,
	["vencido en otra ronda pero sin terminarlo en esta deja en el inicio"] = function(t)
		-- 2026-12-21: la marca del parkour es permanente; volver del spawn a media ronda no debe saltarse el recorrido.
		local player, model = fakePlayer()
		local s = PlayerState.new(7023)
		s.unlockedPit = 2
		s.deepest[2] = 30
		s.parkour[2] = 45000
		local mem = PitMemory.forPit(s.memory, 2)
		PitMemory.record(mem, 30, 1, 1, 0)
		TravelService.toDeepest(player, s, 2)
		local slot = s.slot :: number
		local position = model:GetPivot().Position
		local expected = PitLayout.startStand(slot)
		cleanup(s, model)
		t.near((position - expected).Magnitude, 0, 0.01)
	end,
	["finishedThisRound: cofre abierto o portal cruzado en esta ronda"] = function(t)
		local s = PlayerState.new(7024)
		s.unlockedPit = 2
		t.eq(TravelService.finishedThisRound(s, 1), false, "nunca vencido")
		s.parkour[1] = 13000
		t.eq(TravelService.finishedThisRound(s, 1), true, "portal cruzado")
		s.unlockedPit = 1
		t.eq(TravelService.finishedThisRound(s, 1), false, "marca de otra ronda")
		s.chestsClaimed[1] = true
		t.eq(TravelService.finishedThisRound(s, 1), true, "cofre abierto")
		s.chestsClaimed[1] = nil
		s.startPit, s.unlockedPit = 3, 3
		t.eq(TravelService.finishedThisRound(s, 1), false, "abierto por empezar en el Pozo 3")
	end,
	["volver a la sala con el cofre de esta ronda abierto deja en la meta"] = function(t)
		local player, model = fakePlayer()
		local s = PlayerState.new(7022)
		s.unlockedPit = 2
		s.deepest[2] = 30
		s.parkour[2] = 45000
		s.chestsClaimed[2] = true
		local mem = PitMemory.forPit(s.memory, 2)
		PitMemory.record(mem, 30, 1, 1, 0)
		TravelService.toDeepest(player, s, 2)
		local slot = s.slot :: number
		local position = model:GetPivot().Position
		local expected = PitLayout.finishStand(slot, 2)
		cleanup(s, model)
		t.near((position - expected).Magnitude, 0, 0.01)
	end,
}
