local Server = game:GetService("ServerScriptService").Server
local BossArena = require(Server.BossArena)
local BossService = require(Server.BossService)
local PlayerState = require(Server.PlayerState)
local Shared = game:GetService("ReplicatedStorage").Shared
local BossClimb = require(Shared.BossClimb)
local BossConfig = require(Shared.BossConfig)

local S = BossConfig.Brumito
local AT = Vector3.new(0, 3000, 0)

local function build()
	local folder = Instance.new("Folder")
	folder.Parent = workspace
	return BossArena.build(S, AT, 1, folder), folder
end

return {
	stopWithoutFight = function(t)
		BossService.stop({} :: any)
		t.truthy(true)
	end,
	-- Mientras carga el guardado no despierta: la victoria se perdería.
	needsLoadedSave = function(t)
		local state = PlayerState.new(1)
		t.eq(BossService.canWake(state), false)
		state.saveEnabled = true
		t.eq(BossService.canWake(state), true)
		state.saveEnabled = false
		state.loadFailed = true
		t.eq(BossService.canWake(state), true)
	end,
	zones = function(t)
		local function zone(x, y, z)
			return BossService.zoneOf(S, Vector3.new(x, y, z))
		end
		t.eq(zone(0, 60, -52), "Shaft", "picando arriba")
		t.eq(zone(0, 27, -52), "Ledge")
		t.eq(zone(0, 20, -30), "Air", "cayendo a la arena")
		t.eq(zone(0, 3, -30), "Arena")
		t.eq(zone(20, 18, 0), "Air", "trepando")
		t.eq(zone(0, 3, 38), "Arena", "delante del hielo")
		t.eq(zone(0, 3, 52), "Balcony")
		t.eq(zone(0, -5, 10), "Out")
		t.eq(zone(60, 3, 0), "Out")
	end,
	-- La sala: se puede apuntar al núcleo solo mientras hay plataformas.
	arenaClimb = function(t)
		local arena, folder = build()
		t.eq(arena.core.CanQuery, false)
		t.eq(arena.core:GetAttribute("Owner"), 1)
		BossArena.showClimb(arena, BossClimb.steps(S, 3, 0.5), 0.5)
		t.eq(arena.core.CanQuery, true)
		t.eq(#arena.steps:GetChildren(), 7 + 2) -- más las anclas de las dos móviles
		BossArena.setIce(arena, false)
		t.eq(arena.ice.CanCollide, false)
		BossArena.reset(arena)
		t.eq(arena.core.CanQuery, false)
		t.eq(#arena.steps:GetChildren(), 0)
		t.eq(arena.ice.CanCollide, true)
		folder:Destroy()
	end,
	-- Hay suelo bajo la repisa, el balcón y todo el anillo donde se pelea, y techo salvo bajo el pozo.
	arenaHasFloor = function(t)
		local arena, folder = build()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { folder }
		local function hitY(p: Vector3, dir: number): number?
			local hit = workspace:Raycast(p, Vector3.new(0, dir, 0), params)
			return if hit then hit.Position.Y - AT.Y else nil
		end
		t.near(hitY(arena.ledge, -12) or -1, 24, 0.05)
		t.near(hitY(AT + Vector3.new(0, 3, 52), -12) or -1, 0, 0.05)
		t.eq(hitY(arena.ledge, 40), nil, "el pozo queda abierto sobre la repisa")
		t.near(hitY(AT + Vector3.new(0, 3, 52), 60) or -1, 40, 0.05, "techo del balcón")
		for d = 0, 359, 15 do
			for _, r in { 14, 38 } do
				local a = math.rad(d)
				t.near(hitY(AT + Vector3.new(math.sin(a) * r, 3, math.cos(a) * r), -12) or -1, 0, 0.05, "suelo " .. d .. " " .. r)
			end
		end
		folder:Destroy()
	end,
}
