-- Regenerar pozo (ver "Diseño técnico - Regenerar pozo"): pagar para dejar un pozo como nuevo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Server = game:GetService("ServerScriptService").Server
local TravelService = require(Server.TravelService)
local PlayerState = require(Server.PlayerState)
local PitMemory = require(Server.PitMemory)
local Formulas = require(ReplicatedStorage.Shared.Formulas)

-- Jugador cargado con los pozos 1 y 2 picados y el 2 desbloqueado.
local function mined(): PlayerState.State
	local s = PlayerState.new(1)
	s.saveEnabled = true
	s.unlockedPit = 2
	s.money = 200000
	PitMemory.record(PitMemory.forPit(s.memory, 1), 3, 1, 1, 0)
	PitMemory.record(PitMemory.forPit(s.memory, 2), 5, 2, 2, 0)
	s.deepest[1] = 30
	s.deepest[2] = 12
	s.chestsClaimed[1] = true
	return s
end

return {
	["el precio es el 10% del valor base del pozo"] = function(t)
		t.eq(Formulas.regenCost(1), 3384)
		t.eq(Formulas.regenCost(2), 128520)
		t.eq(Formulas.regenCost(99), nil)
		t.eq(Formulas.regenCost("1"), nil)
	end,
	["regenerar cobra y deja ese pozo como nuevo"] = function(t)
		local s = mined()
		local ok, cost = TravelService.regenerate(s, 2)
		t.eq(ok, true)
		t.eq(cost, 128520)
		t.eq(s.money, 200000 - 128520)
		t.eq(PitMemory.hpAt(PitMemory.forPit(s.memory, 2), 5, 2, 2), nil, "el pozo 2 se olvida")
		t.eq(PitMemory.hpAt(PitMemory.forPit(s.memory, 1), 3, 1, 1), 0, "el pozo 1 sigue picado")
	end,
	["no toca el récord, el cofre ni lo desbloqueado"] = function(t)
		local s = mined()
		t.eq((TravelService.regenerate(s, 1)), true)
		t.eq(s.deepest[1], 30)
		t.eq(s.chestsClaimed[1], true)
		t.eq(s.unlockedPit, 2)
	end,
	["rechaza sin cobrar"] = function(t)
		local s = mined()
		local cases = {
			{ 3, "Rejected" }, -- bloqueado
			{ 0, "Rejected" },
			{ "2", "Rejected" },
			{ 1.5, "Rejected" },
		}
		for _, case in cases do
			local ok, reason = TravelService.regenerate(s, case[1])
			t.eq(ok, false)
			t.eq(reason, case[2])
		end
		s.money = 3383
		t.eq(select(2, TravelService.regenerate(s, 1)), "NotEnoughMoney")
		s.money = 200000
		s.travelling = true
		t.eq(select(2, TravelService.regenerate(s, 1)), "Busy")
		s.travelling = false
		local loading = PlayerState.new(2)
		loading.money = 200000
		t.eq(select(2, TravelService.regenerate(loading, 1)), "Loading")
		t.eq(s.money, 200000)
		t.eq(PitMemory.hpAt(PitMemory.forPit(s.memory, 1), 3, 1, 1), 0)
	end,
}
