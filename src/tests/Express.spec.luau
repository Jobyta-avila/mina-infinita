-- Pase Venta Express: quién puede vender desde el pozo y cómo se comprueba el pase.
local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Cosmetics = require(Shared.Cosmetics)
local PassConfig = require(Shared.PassConfig)
local ExpressService = require(Server.ExpressService)
local PassService = require(Server.PassService)
local PlayerState = require(Server.PlayerState)
local PrestigeService = require(Server.PrestigeService)

local function noWait() end

-- Jugador con el pase, dentro del Pozo 1 y con minerales.
local function ready(): PlayerState.State
	local s = PlayerState.new(1)
	s.passes.VentaExpress = true
	s.pit = 1
	s.backpack.counts = { Roca = 3 }
	s.backpack.used = 3
	return s
end

local function why(s: PlayerState.State, now: number): string?
	return (select(2, ExpressService.canSell(s, now)))
end

-- Corre fn con un número de pase de prueba y lo deja como estaba.
local function withId(id: number, fn: () -> ())
	local saved = PassConfig.VentaExpress.gamePassId
	PassConfig.VentaExpress.gamePassId = id
	local ok, err = pcall(fn)
	PassConfig.VentaExpress.gamePassId = saved
	if not ok then
		error(err, 0)
	end
end

return {
	["con el pase, en el pozo y con minerales se vende"] = function(t)
		t.eq(ExpressService.canSell(ready(), 10), true)
	end,
	["sin el pase no se vende"] = function(t)
		local s = ready()
		s.passes = {}
		t.eq(why(s, 10), "NoPass")
	end,
	["en el spawn no se vende con el botón"] = function(t)
		local s = ready()
		s.pit = nil
		t.eq(why(s, 10), "NotInPit")
	end,
	["durante un viaje no se vende"] = function(t)
		local s = ready()
		s.travelling = true
		t.eq(why(s, 10), "Busy")
	end,
	["con la mochila vacía no se vende"] = function(t)
		local s = ready()
		s.backpack.counts, s.backpack.used = {}, 0
		t.eq(why(s, 10), "Empty")
	end,
	["dos pedidos seguidos venden una sola vez"] = function(t)
		local s = ready()
		s.lastExpress = 10
		t.eq(why(s, 10.4), "Cooldown")
		t.eq(ExpressService.canSell(s, 10.5), true)
	end,
	["sin número de pase no se pregunta a Roblox"] = function(t)
		withId(0, function()
			local s = PlayerState.new(1)
			local asked = 0
			t.eq(PassService.check(s, function()
				asked += 1
				return true
			end, noWait), true)
			t.eq(asked, 0)
			t.eq(s.passes.VentaExpress, nil)
		end)
	end,
	["si Roblox dice que lo tiene, queda anotado"] = function(t)
		withId(77, function()
			local s = PlayerState.new(1)
			t.eq(PassService.check(s, function(id)
				return id == 77
			end, noWait), true)
			t.eq(s.passes.VentaExpress, true)
		end)
	end,
	["si Roblox no responde se reintenta y no cuenta como que no lo tiene"] = function(t)
		withId(77, function()
			local s = PlayerState.new(1)
			local asked = 0
			t.eq(PassService.check(s, function(): boolean
				asked += 1
				error("caído")
			end, noWait), false)
			t.eq(asked, Config.Save.Retries)
			t.eq(s.passes.VentaExpress, nil)
			t.eq(PassService.check(s, function()
				return true
			end, noWait), true)
			t.eq(s.passes.VentaExpress, true)
		end)
	end,
	["una compra anota el pase; otro número o basura no"] = function(t)
		withId(77, function()
			local s = PlayerState.new(1)
			t.eq(PassService.grant(s, 78), nil)
			t.eq(PassService.grant(s, 0), nil)
			t.eq(PassService.grant(s, "77" :: any), nil)
			t.eq(s.passes.VentaExpress, nil)
			t.eq(PassService.grant(s, 77), "VentaExpress")
			t.eq(s.passes.VentaExpress, true)
		end)
	end,
	["el pase no aparece como skin"] = function(t)
		t.eq(Cosmetics.owned(0, 1, { VentaExpress = true }).VentaExpress, nil)
	end,
	["el pase sigue después de prestigiar"] = function(t)
		local s = ready()
		s.pit = nil
		s.saveEnabled = true
		s.unlockedPit = 2
		s.deepest = { [1] = 30, [2] = 4 }
		t.truthy(PrestigeService.prestige(s), "debía prestigiar")
		t.eq(s.passes.VentaExpress, true)
	end,
}
