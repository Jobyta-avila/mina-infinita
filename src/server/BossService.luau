--!strict
-- Peleas contra jefes en curso, una por jugador. Une las reglas (BossRun), la sala (BossArena) y los avisos al cliente.
-- Versión de prueba: la arena se arma lejos de los pozos, solo con el modo prueba (menú de admin, en Studio), y ganar
-- no entrega nada.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BossClimb = require(Shared.BossClimb)
local BossConfig = require(Shared.BossConfig)
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local BossArena = require(script.Parent.BossArena)
local BossRun = require(script.Parent.BossRun)
local PlayerState = require(script.Parent.PlayerState)
local TravelService = require(script.Parent.TravelService)

type Fight = {
	state: PlayerState.State,
	arena: BossArena.Arena,
	run: BossRun.Run?, -- nil: todavía en la repisa
	startPhase: number,
}

local BossService = {}

local fights: { [Player]: Fight } = {}

local ORIGIN = Vector3.new(2000, 200, 2000)
local WAKE_HEIGHT = 8 -- el torso por debajo de esto: ya saltó a la arena
local LEAVE_DISTANCE = 150
local SPEC = BossConfig.Brumito

function BossService.canFight(state: PlayerState.State): boolean
	return state.testMode and not state.travelling
end

-- Termina la pelea y borra su arena. Se puede llamar aunque no haya.
function BossService.stop(player: Player)
	local fight = fights[player]
	if not fight then
		return
	end
	fights[player] = nil
	if fight.run then
		BossRun.cancel(fight.run)
	end
	BossArena.destroy(fight.arena)
	if player.Parent then
		Remotes.get("Boss"):FireClient(player, "Leave")
	end
end

function BossService.start(player: Player, state: PlayerState.State, startPhase: number): TravelService.TravelResult
	if not BossService.canFight(state) then
		return "Busy"
	end
	local arena: BossArena.Arena? = nil
	local result = TravelService.toPoint(player, state, function()
		BossService.stop(player)
		local slot = state.slot :: number
		local built = BossArena.build(SPEC, ORIGIN + Vector3.new((slot - 1) * Config.Pit.SlotSpacing, 0, 0), state.userId)
		arena = built
		return built.ledge
	end)
	if arena then
		local built: BossArena.Arena = arena
		if player.Parent and result == "Ok" then
			fights[player] = { state = state, arena = built, run = nil, startPhase = startPhase }
			Remotes.get("Boss"):FireClient(player, "Enter", { center = built.center })
		else
			BossArena.destroy(built)
		end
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

-- Lleva los eventos de las reglas al mundo y al cliente.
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
			BossArena.openBalcony(arena)
		elseif e.kind == "Retry" and player.Character then
			teleport(player.Character, arena.edge, arena.center)
		end
		Remotes.get("Boss"):FireClient(player, "Event", e)
	end
end

local function update(player: Player, fight: Fight, now: number)
	local state = fight.state
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if PlayerState.get(player) ~= state or not state.testMode or state.travelling or state.pit ~= nil
		or not character or not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		BossService.stop(player)
		return
	end
	local arena = fight.arena
	local pos = root.Position - arena.center
	if pos.Magnitude > LEAVE_DISTANCE then
		BossService.stop(player)
		return
	end
	local flat = math.sqrt(pos.X ^ 2 + pos.Z ^ 2)
	local strip = math.abs(pos.X) <= 14 and math.abs(pos.Z) <= arena.spec.arenaRadius + 26 -- repisa y balcón
	if pos.Y < 0 or (flat > arena.spec.arenaRadius + 5 and not strip) then
		teleport(character, if fight.run then arena.edge else arena.ledge, arena.center)
		return
	end
	local run = fight.run
	if not run then
		if pos.Y >= WAKE_HEIGHT or flat > arena.spec.arenaRadius then
			return
		end
		run = BossRun.new(arena.spec, Random.new(), now, fight.startPhase)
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

local started = false
function BossService.init()
	if started then
		return
	end
	started = true
	Remotes.get("Boss")
	Remotes.get("HitCore").OnServerEvent:Connect(hitCore)
	Players.PlayerRemoving:Connect(BossService.stop)
	RunService.Heartbeat:Connect(function()
		local now = workspace:GetServerTimeNow()
		for player, fight in fights do
			local ok, err = pcall(update, player, fight, now)
			if not ok then
				warn("Jefe: " .. tostring(err))
				BossService.stop(player)
			end
		end
	end)
end

return BossService
