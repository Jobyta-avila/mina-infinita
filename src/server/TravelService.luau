--!strict
-- Viajes: entrada de la mina, al spawn y a la última profundidad. Salir no borra el pozo: se rearma desde su memoria al cambiar de pozo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local PitLayout = require(Shared.PitLayout)
local Remotes = require(Shared.Remotes)
local PitMemory = require(script.Parent.PitMemory)
local PitService = require(script.Parent.PitService)
local PlayerState = require(script.Parent.PlayerState)
local PortalService = require(script.Parent.PortalService)
local VeinService = require(script.Parent.VeinService)
local Excavation = require(script.Parent.Excavation)
local Rescue = require(script.Parent.MoleRescue)

-- "Ok": viajó. "Busy": ya había un viaje en curso. "NoSlot": todos los pozos están ocupados.
export type TravelResult = "Ok" | "Busy" | "NoSlot"

local TravelService = {}

function TravelService.canTravel(state: PlayerState.State, now: number): boolean
	return now - state.lastTravel >= Config.TeleportCooldown
end

function TravelService.deepestStartLayer(state: PlayerState.State, pit: number): number
	return math.max(1, PlayerState.deepestIn(state, pit))
end

-- Quien entró al juego cuando no quedaban pozos recibe uno en cuanto se libere.
function TravelService.ensureSlot(state: PlayerState.State): boolean
	if state.slot == nil then
		state.slot = PitService.allocateSlot(state.userId)
	end
	return state.slot ~= nil
end

-- Un viaje a la vez por jugador: mientras uno espera a que cargue la zona, otro no puede rehacer el pozo.
function TravelService.tryBegin(state: PlayerState.State): boolean
	if state.travelling then
		return false
	end
	state.travelling = true
	return true
end

function TravelService.finish(state: PlayerState.State)
	state.travelling = false
end

-- Levanta a quien está sentado en una banca. El asiento lo une con un Weld; si sigue ahí al moverlo, lo regresa.
local function standUp(character: Model)
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") and root:IsDescendantOf(workspace) then
		for _, joint in root:GetJoints() do
			if joint.Name == "SeatWeld" then
				joint:Destroy()
			end
		end
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Sit = false
	end
end

-- Deja quieto al jugador mientras viaja. Todos los pozos del jugador se arman en el mismo lugar: al armar el nuevo
-- desaparece el suelo que pisa y, si la zona tarda en cargar, caería al vacío. Devuelve la función que lo suelta.
local function hold(player: Player): () -> ()
	local character = player.Character
	if character then
		standUp(character)
	end
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") or root.Anchored then
		return function() end
	end
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = true
	return function()
		root.Anchored = false
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

-- Espera a que el dispositivo del jugador vea el suelo bajo "position" (client/Landing). Si ahí no hay suelo, no espera.
local landingId = 0
local function waitForLanding(player: Player, position: Vector3)
	if typeof(player) ~= "Instance" then
		return -- jugador falso de los tests: no hay dispositivo
	end
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.FilterDescendantsInstances = { player.Character :: any }
	if not workspace:Raycast(position, Vector3.new(0, -Config.Landing.FloorDistance, 0), params) then
		return
	end
	landingId += 1
	local id, landed = landingId, false
	local remote = Remotes.get("Landing")
	local connection = remote.OnServerEvent:Connect(function(sender: Player, value: any)
		if sender == player and value == id then
			landed = true
		end
	end)
	remote:FireClient(player, id, position)
	local giveUp = os.clock() + Config.Landing.Timeout
	while not landed and player.Parent and os.clock() < giveUp do
		task.wait()
	end
	connection:Disconnect()
end

local function moveTo(player: Player, target: CFrame)
	pcall(function()
		player:RequestStreamAroundAsync(target.Position)
	end)
	local character = player.Character
	if character then
		character:PivotTo(target)
		waitForLanding(player, target.Position)
	end
end

-- Llega al spawn mirando hacia donde mira el SpawnLocation (la fuente y el Museo), como al aparecer.
local function spawnTarget(): CFrame
	local spawnLocation = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	if spawnLocation then
		return CFrame.new(spawnLocation.Position + Vector3.new(0, 4, 0)) * spawnLocation.CFrame.Rotation
	end
	return CFrame.new(0, 10, 0)
end

-- ¿Puede entrar a ese pozo? Acepta cualquier valor (el cliente puede mandar basura).
function TravelService.canEnter(state: PlayerState.State, pit: any): boolean
	return Formulas.pitAvailable(pit) and pit <= state.unlockedPit
end

-- Arma el espacio con ese pozo solo si no es el que ya está armado (con su memoria).
-- Quien ya llegó al fondo encuentra el portal abierto.
function TravelService.ensurePit(state: PlayerState.State, pit: number)
	local slot = state.slot :: number
	if PitService.currentPit(slot) == pit then
		return
	end
	local mem = PitMemory.forPit(state.memory, pit)
	local deepest = PlayerState.deepestIn(state, pit)
	PitService.build(slot, state.userId, pit, mem.lo, math.max(mem.lo, deepest), mem, state.chestsClaimed[pit] == true)
	state.pit = pit -- el portal se abre según el pozo del estado
	if deepest >= Config.Pit.Layers then
		PortalService.openIn(state)
	end
end

-- Un viaje completo: espacio, viaje en curso y destino. "destination" arma el pozo y devuelve a dónde ir.
local function travel(player: Player, state: PlayerState.State, destination: () -> Vector3): TravelResult
	if not TravelService.ensureSlot(state) then
		return "NoSlot"
	end
	if not TravelService.tryBegin(state) then
		return "Busy"
	end
	local release = hold(player) -- antes de armar el pozo: "destination" borra el suelo que pisa
	local ok, err = pcall(function()
		local position = destination()
		Excavation.reveal(state,position)
		Rescue.mark(state,position)
		moveTo(player, CFrame.new(position))
		PlayerState.publish(player, state)
	end)
	release()
	TravelService.finish(state) -- siempre, aunque falle, para no bloquear los viajes
	if not ok then
		warn("Fallo al entrar al pozo: " .. tostring(err))
	end
	return "Ok"
end

-- Las capas lo..layer-1 siguen en el mundo: se para sobre la capa en una columna cuyos bloques de todas esas capas
-- estén rotos y cuyo bloque en "layer" siga sano (si no, caería a la sala sin nada que picar). Entre ellas, la más
-- cercana al centro. Sin ninguna, una columna abierta aunque "layer" esté roto; sin eso, la capa lo.
local function safeStandPosition(slot: number, mem: PitMemory.Memory, layer: number): Vector3
	if layer <= mem.lo then
		return PitLayout.standPosition(slot, mem.lo) -- nada encima: el centro es seguro
	end
	local center = (Config.Pit.Width + 1) / 2
	local bestX, bestZ, bestDistance = nil, nil, math.huge
	local anyX, anyZ, anyDistance = nil, nil, math.huge
	for x = 1, Config.Pit.Width do
		for z = 1, Config.Pit.Width do
			local open = true
			for above = mem.lo, layer - 1 do
				if PitMemory.hpAt(mem, above, x, z) ~= 0 then
					open = false
					break
				end
			end
			local distance = (x - center) ^ 2 + (z - center) ^ 2
			if open and distance < anyDistance then
				anyX, anyZ, anyDistance = x, z, distance
			end
			if open and PitMemory.hpAt(mem, layer, x, z) ~= 0 and distance < bestDistance then
				bestX, bestZ, bestDistance = x, z, distance
			end
		end
	end
	bestX, bestZ = bestX or anyX, bestZ or anyZ
	if bestX and bestZ then
		return PitLayout.standPositionAt(slot, layer, bestX, bestZ)
	end
	return PitLayout.standPosition(slot, mem.lo)
end

function TravelService.toPit(player: Player, state: PlayerState.State, pit: number, layer: number): TravelResult
	return travel(player, state, function()
		local slot = state.slot :: number
		TravelService.ensurePit(state, pit)
		state.pit = pit
		local mem = PitMemory.forPit(state.memory, pit)
		return safeStandPosition(slot, mem, math.max(layer, mem.lo))
	end)
end

-- Deja al jugador de pie en la sala del fondo del pozo (lo usa el modo prueba del menú de admin).
function TravelService.toRoom(player: Player, state: PlayerState.State, pit: number): TravelResult
	return travel(player, state, function()
		TravelService.ensurePit(state, pit)
		state.pit = pit
		return PitLayout.roomStandPosition(state.slot :: number, pit)
	end)
end

-- Deja un pozo como nuevo por dinero (menú de Mejoras). Olvida solo su memoria: el récord, el cofre abierto y lo
-- desbloqueado quedan. Si está armado en su espacio, lo desarma para que la próxima entrada lo arme desde la capa 1.
-- Devuelve (true, costo) o (false, motivo). Acepta cualquier valor en `pit`.
function TravelService.regenerate(state: PlayerState.State, pit: any): (boolean, any)
	if not (state.saveEnabled or state.loadFailed) then
		return false, "Loading"
	end
	if not TravelService.canEnter(state, pit) then
		return false, "Rejected"
	end
	if state.travelling then
		return false, "Busy"
	end
	local cost = Formulas.regenCost(pit) :: number
	if state.money < cost then
		return false, "NotEnoughMoney"
	end
	state.money -= cost
	state.memory[pit] = nil
	if state.slot and PitService.currentPit(state.slot) == pit then
		PitService.clear(state.slot)
	end
	return true, cost
end

-- Para el prestigio (Fase 2B): olvida los pozos y borra el armado, para que el próximo se arme nuevo desde la capa 1.
function TravelService.resetPits(state: PlayerState.State)
	PitMemory.reset(state.memory)
	if state.slot then
		PitService.clear(state.slot)
	end
end

-- Deja al jugador en la plataforma sobre la boca del pozo, nunca encima de los bloques (portal, menú de viajar).
function TravelService.toPlatform(player: Player, state: PlayerState.State, pit: number): TravelResult
	return travel(player, state, function()
		TravelService.ensurePit(state, pit)
		state.pit = pit
		return PitLayout.platformPosition(state.slot :: number)
	end)
end

-- La entrada de la mina deja al jugador en la plataforma sobre su Pozo 1.
function TravelService.enterMine(player: Player, state: PlayerState.State): TravelResult
	return TravelService.toPlatform(player, state, 1)
end

-- La capa 30 de ese pozo tiene algún bloque roto: el jugador ya llegó a la caverna del parkour.
function TravelService.roomOpen(state: PlayerState.State, pit: number): boolean
	local mem = state.memory[pit]
	if not mem then
		return false
	end
	local layer = Config.Pit.Layers
	for x = 1, Config.Pit.Width do
		for z = 1, Config.Pit.Width do
			if PitMemory.hpAt(mem, layer, x, z) == 0 then
				return true
			end
		end
	end
	return false
end

-- ¿Ya pasó por la meta de ese pozo en esta ronda? state.parkour no sirve: es la mejor marca y sobrevive al prestigio.
-- Lo dicen el cofre abierto o el portal cruzado (un pozo anterior al inicial está abierto sin haber pasado por él).
function TravelService.finishedThisRound(state: PlayerState.State, pit: number): boolean
	if not state.parkour[pit] then
		return false
	end
	return state.chestsClaimed[pit] == true or (pit >= state.startPit and state.unlockedPit > pit)
end

-- Menú de viajar. Con la caverna abierta: a la meta si ya la alcanzó en esta ronda, si no al inicio (ahí está el atajo).
-- Si no, a la plataforma de arriba, como por el marco del spawn (desde el 2026-12-20; antes, a la capa más honda).
function TravelService.toDeepest(player: Player, state: PlayerState.State, pit: number): TravelResult
	if TravelService.roomOpen(state, pit) then
		return travel(player, state, function()
			TravelService.ensurePit(state, pit)
			state.pit = pit
			local slot = state.slot :: number
			return if TravelService.finishedThisRound(state, pit) then PitLayout.finishStand(slot, pit) else PitLayout.startStand(slot)
		end)
	end
	return TravelService.toPlatform(player, state, pit)
end

-- Sale del pozo sin mover al jugador (por ejemplo, al morir): el pozo queda como estaba.
-- Solo se apaga la Veta Sobrecargada: no se cobra fuera del pozo.
function TravelService.leavePit(player: Player, state: PlayerState.State)
	state.pit = nil
	if state.slot then
		VeinService.clear(state.slot)
	end
	PlayerState.publish(player, state)
end

-- Saca al jugador del pozo y lo lleva a un punto que "prepare" arma (la arena de un jefe).
function TravelService.toPoint(player: Player, state: PlayerState.State, prepare: () -> Vector3): TravelResult
	if not TravelService.ensureSlot(state) then
		return "NoSlot"
	end
	if not TravelService.tryBegin(state) then
		return "Busy"
	end
	local release = hold(player)
	local ok, err = pcall(function()
		TravelService.leavePit(player, state)
		moveTo(player, CFrame.new(prepare()) * CFrame.Angles(0, math.pi, 0)) -- mirando a +Z
	end)
	release()
	TravelService.finish(state)
	if not ok then
		warn("Fallo al viajar: " .. tostring(err))
	end
	return "Ok"
end

function TravelService.toSpawn(player: Player, state: PlayerState.State): TravelResult
	if not TravelService.tryBegin(state) then
		return "Busy"
	end
	local release = hold(player)
	local ok, err = pcall(function()
		TravelService.leavePit(player, state)
		moveTo(player, spawnTarget())
	end)
	release()
	TravelService.finish(state)
	if not ok then
		warn("Fallo al volver al spawn: " .. tostring(err))
	end
	return "Ok"
end

return TravelService
