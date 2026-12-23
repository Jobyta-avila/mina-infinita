--!strict
-- Peleas contra jefes en curso, una por jugador. Une las reglas (BossRun), la sala del fondo del pozo (BossArena, la arma
-- ParkourService) y los avisos al cliente. Lo que se gana al vencer lo entrega Main (Hooks).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BossClimb = require(Shared.BossClimb)
local BossConfig = require(Shared.BossConfig)
local Remotes = require(Shared.Remotes)
local BossArena = require(script.Parent.BossArena)
local BossRun = require(script.Parent.BossRun)
local ParkourService = require(script.Parent.ParkourService)
local PlayerState = require(script.Parent.PlayerState)
local TravelService = require(script.Parent.TravelService)

type Fight = {
	state: PlayerState.State,
	pit: number,
	arena: BossArena.Arena,
	run: BossRun.Run?, -- nil: todavía dormido
	resting: boolean, -- llegó por el atajo: no despierta
	toldLoading: boolean,
}

export type Hooks = {
	woke: (Player, PlayerState.State, number) -> (),
	retry: (Player, PlayerState.State, number, number) -> (), -- pozo, fase
	won: (Player, PlayerState.State, number, number) -> (), -- pozo, ms
}

-- Shaft: todavía en el pozo; Ledge: repisa; Air: cayendo o trepando; Arena: en el suelo; Balcony: detrás del hielo.
export type Zone = "Shaft" | "Ledge" | "Air" | "Arena" | "Balcony" | "Out"

local BossService = {}

local fights: { [Player]: Fight } = {}
local testPhase: { [Player]: number } = {} -- fase pedida desde el menú de admin para la próxima pelea
local hooks: Hooks? = nil

local WAKE_HEIGHT = 8 -- el torso por debajo de esto: ya saltó a la arena
local ROOM_HEIGHT = 40 -- el techo de la sala

-- Dónde está el jugador; pos: su torso respecto al centro de la arena.
function BossService.zoneOf(spec: BossConfig.Spec, pos: Vector3): Zone
	local R = spec.arenaRadius
	local strip = math.abs(pos.X) <= spec.sideSize / 2 + 2 and math.abs(pos.Z) <= R + spec.sideSize + 2
	local flat = math.sqrt(pos.X ^ 2 + pos.Z ^ 2)
	if pos.Y >= ROOM_HEIGHT then
		return "Shaft"
	elseif pos.Y < 0 or not (strip or flat <= R + 5) then
		return "Out"
	elseif strip and pos.Z >= R + 2 then
		return "Balcony"
	elseif strip and pos.Z <= -R and pos.Y >= spec.ledgeHeight then
		return "Ledge"
	end
	return if pos.Y < WAKE_HEIGHT and flat <= R then "Arena" else "Air"
end

-- Mientras carga el guardado no despierta: la victoria no se podría anotar.
function BossService.canWake(state: PlayerState.State): boolean
	return state.saveEnabled or state.loadFailed
end

-- Corta la pelea y deja la sala como nueva. Se puede llamar aunque no haya.
function BossService.stop(player: Player)
	local fight = fights[player]
	if not fight then
		return
	end
	fights[player] = nil
	if fight.run then
		BossRun.cancel(fight.run)
	end
	BossArena.reset(fight.arena)
	if player.Parent then
		Remotes.get("Boss"):FireClient(player, "Leave")
	end
end

-- Menú de admin: a la repisa del pozo, con la próxima pelea empezando en esa fase.
function BossService.test(player: Player, state: PlayerState.State, pit: number, phase: number): TravelService.TravelResult
	if not state.testMode then
		return "Busy"
	end
	local result = TravelService.toRoom(player, state, pit)
	if result == "Ok" then
		BossService.stop(player)
		testPhase[player] = phase
	end
	return result
end

local function teleport(character: Model, to: Vector3, center: Vector3)
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.AssemblyLinearVelocity = Vector3.zero
	end
	character:PivotTo(CFrame.lookAt(to, Vector3.new(center.X, to.Y, center.Z)))
end

-- Lleva los eventos de las reglas al mundo, al cliente y a los premios.
local function apply(player: Player, fight: Fight, events: { BossRun.Event })
	local arena = fight.arena
	for _, e in events do
		if e.kind == "Tired" then
			BossArena.showClimb(arena, BossClimb.steps(arena.spec, e.phase, e.yaw :: number), e.yaw :: number)
		elseif e.kind == "Blink" then
			BossArena.blink(arena)
		elseif e.kind == "Recover" or e.kind == "PhaseDone" then
			BossArena.hideClimb(arena)
		elseif e.kind == "Won" then
			BossArena.hideClimb(arena)
			BossArena.setIce(arena, false)
		elseif e.kind == "Retry" and player.Character then
			teleport(player.Character, arena.edge, arena.center)
		end
		Remotes.get("Boss"):FireClient(player, "Event", e)
		if hooks then
			if e.kind == "Wake" then
				hooks.woke(player, fight.state, fight.pit)
			elseif e.kind == "Retry" then
				hooks.retry(player, fight.state, fight.pit, e.phase)
			elseif e.kind == "Won" then
				hooks.won(player, fight.state, fight.pit, e.ms :: number)
			end
		end
	end
end

-- La arena en la que está el jugador ahora mismo (nil si no está en un pozo con jefe).
local function currentArena(state: PlayerState.State?): BossArena.Arena?
	local slot = state and state.slot
	if not state or not slot or not state.pit or state.travelling or ParkourService.pitOf(slot) ~= state.pit then
		return nil
	end
	return ParkourService.arenaOf(slot)
end

local function update(player: Player, now: number)
	local state = PlayerState.get(player)
	local arena = currentArena(state)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not state or not arena or not character or not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		BossService.stop(player)
		return
	end
	local fight = fights[player]
	if fight and fight.arena ~= arena then -- el pozo se rearmó
		BossService.stop(player)
		return
	end
	local pos = root.Position - arena.center
	local zone = BossService.zoneOf(arena.spec, pos)
	if zone == "Shaft" then
		BossService.stop(player)
		return
	end
	if not fight then
		fight = { state = state, pit = state.pit :: number, arena = arena, run = nil, resting = false, toldLoading = false }
		fights[player] = fight
		Remotes.get("Boss"):FireClient(player, "Enter", { center = arena.center })
	end
	local run = fight.run
	local won = run ~= nil and run.state == "Won"
	if zone == "Ledge" then
		if run or fight.resting then -- volvió al inicio: todo de nuevo
			BossService.stop(player)
		end
		return
	elseif zone == "Balcony" then
		if not run and not fight.resting and PlayerState.passed(state, fight.pit) then
			fight.resting = true
			BossArena.setIce(arena, false)
			Remotes.get("Boss"):FireClient(player, "Rest")
		elseif not won and not fight.resting then -- cruzó el hielo sin ganar
			teleport(character, if run then arena.edge else arena.ledge, arena.center)
		end
		return
	elseif zone == "Out" then
		teleport(character, if run or fight.resting then arena.edge else arena.ledge, arena.center)
		return
	elseif fight.resting then
		return
	end
	if not run then
		if zone ~= "Arena" then
			return
		end
		if not BossService.canWake(state) then
			if not fight.toldLoading then
				fight.toldLoading = true
				Remotes.get("Notify"):FireClient(player, "Loading")
			end
			return
		end
		run = BossRun.new(arena.spec, Random.new(), now, if state.testMode then testPhase[player] else nil)
		testPhase[player] = nil
		fight.run = run
	end
	apply(player, fight, BossRun.step(run :: BossRun.Run, now, pos))
end

-- Golpe al núcleo pedido por el cliente (sin datos): vale solo lo que ve el servidor.
local function hitCore(player: Player)
	local fight = fights[player]
	local run = fight and fight.run
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not run or not character or not root or not root:IsA("BasePart") or not character:FindFirstChild("Pico") then
		return
	end
	local spec = fight.arena.spec
	local onFinal = BossClimb.onFinal(spec, run.phase, run.yaw, root.Position - fight.arena.center)
	apply(player, fight, BossRun.hitCore(run, workspace:GetServerTimeNow(), onFinal))
end

function BossService.init(rewards: Hooks)
	if hooks then
		return
	end
	hooks = rewards
	Remotes.get("Boss")
	Remotes.get("HitCore").OnServerEvent:Connect(hitCore)
	Players.PlayerRemoving:Connect(function(player)
		BossService.stop(player)
		testPhase[player] = nil
	end)
	RunService.Heartbeat:Connect(function()
		local now = workspace:GetServerTimeNow()
		for _, player in Players:GetPlayers() do
			local ok, err = pcall(update, player, now)
			if not ok then
				warn("Jefe: " .. tostring(err))
				BossService.stop(player)
			end
		end
	end)
end

return BossService
