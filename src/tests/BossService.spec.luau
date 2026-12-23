local Server = game:GetService("ServerScriptService").Server
local BossService = require(Server.BossService)
local PlayerState = require(Server.PlayerState)
local BossArena = require(Server.BossArena)
local Shared = game:GetService("ReplicatedStorage").Shared
local BossClimb = require(Shared.BossClimb)
local BossConfig = require(Shared.BossConfig)

local S = BossConfig.Brumito
local AT = Vector3.new(0, 3000, 0)

return {
	needsTestMode = function(t)
		local state = PlayerState.new(1)
		t.eq(BossService.canFight(state), false)
		state.testMode = true
		t.eq(BossService.canFight(state), true)
	end,
	busyWhileTravelling = function(t)
		local state = PlayerState.new(1)
		state.testMode = true
		state.travelling = true
		t.eq(BossService.canFight(state), false)
	end,
	stopWithoutFight = function(t)
		BossService.stop({} :: any)
		t.truthy(true)
	end,
	-- La sala: se puede apuntar al núcleo solo mientras hay plataformas, y destruirla no deja nada.
	arenaClimb = function(t)
		local arena = BossArena.build(S, AT, 1)
		t.eq(arena.core.CanQuery, false)
		t.eq(arena.core:GetAttribute("Owner"), 1)
		BossArena.showClimb(arena, BossClimb.steps(S, 3, 0.5), 0.5)
		t.eq(arena.core.CanQuery, true)
		t.eq(#arena.folder.Plataformas:GetChildren(), 7 + 2) -- más las anclas de las dos móviles
		BossArena.hideClimb(arena)
		t.eq(arena.core.CanQuery, false)
		t.eq(#arena.folder.Plataformas:GetChildren(), 0)
		local folder = arena.folder
		BossArena.destroy(arena)
		t.eq(folder.Parent, nil)
	end,
	-- Hay suelo bajo la repisa, el borde y todo el anillo donde se pelea.
	arenaHasFloor = function(t)
		local arena = BossArena.build(S, AT, 1)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { arena.folder }
		local function floorAt(p: Vector3): number?
			local hit = workspace:Raycast(p, Vector3.new(0, -12, 0), params)
			return if hit then hit.Position.Y - AT.Y else nil
		end
		t.near(floorAt(arena.ledge) or -1, 24, 0.05)
		for d = 0, 359, 15 do
			for _, r in { 14, 38 } do
				local a = math.rad(d)
				t.near(floorAt(AT + Vector3.new(math.sin(a) * r, 3, math.cos(a) * r)) or -1, 0, 0.05, "suelo " .. d .. " " .. r)
			end
		end
		BossArena.destroy(arena)
	end,
}
