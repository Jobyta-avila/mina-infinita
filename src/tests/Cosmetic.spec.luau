local Server = game:GetService("ServerScriptService").Server
local CosmeticService = require(Server.CosmeticService)
local PlayerState = require(Server.PlayerState)
local CosmeticConfig = require(game:GetService("ReplicatedStorage").Shared.CosmeticConfig)

local function noWait() end

-- Corre fn con un gamePassId de prueba en el Sombrero de excavador, y lo deja como estaba.
local function withPass(passId: number, fn: () -> ())
	local item = CosmeticConfig.byId.Acc_Hat_Explorer
	local saved = item.gamePassId
	item.gamePassId = passId
	local ok, err = pcall(fn)
	item.gamePassId = saved
	if not ok then
		error(err, 0)
	end
end

return {
	["equipar el casco clásico y quitarlo"] = function(t)
		local s = PlayerState.new(1)
		t.eq(CosmeticService.equip(s, "Hat", "Acc_Hat_ClassicMiner"), true)
		t.eq(s.equippedHat, "Acc_Hat_ClassicMiner")
		t.eq(s.permDirty, true)
		t.eq(CosmeticService.equip(s, "Hat", ""), true)
		t.eq(s.equippedHat, "")
	end,
	["no se equipa lo que no tienes ni lo de otra ranura"] = function(t)
		local s = PlayerState.new(1)
		t.eq(CosmeticService.equip(s, "Hat", "Acc_Hat_Explorer"), false)
		t.eq(CosmeticService.equip(s, "Hat", "Acc_Backpack_Explorer"), false)
		t.eq(CosmeticService.equip(s, "Pies", ""), false)
		t.eq(CosmeticService.equip(s, nil, 5), false)
		t.eq(s.equippedHat, "")
		t.eq(s.equippedBack, "")
		t.eq(s.permDirty, false)
	end,
	["la consulta de pases anota los comprados"] = function(t)
		withPass(111, function()
			local s = PlayerState.new(1)
			local asked = {}
			local ok = CosmeticService.checkPasses(s, function(passId)
				table.insert(asked, passId)
				return passId == 111
			end, noWait)
			t.eq(ok, true)
			t.eq(#asked, 1, "solo se preguntan los pases con id")
			t.eq(s.passes.Acc_Hat_Explorer, true)
			t.eq(CosmeticService.owned(s).Acc_Hat_Explorer, true)
		end)
	end,
	["si la consulta falla no se anota nada"] = function(t)
		withPass(111, function()
			local s = PlayerState.new(1)
			local ok = CosmeticService.checkPasses(s, function()
				error("sin conexión")
			end, noWait)
			t.eq(ok, false)
			t.eq(s.passes.Acc_Hat_Explorer, nil)
		end)
	end,
	["lo guardado sin confirmar no se pone ni se borra"] = function(t)
		local s = PlayerState.new(1)
		s.equippedBack = "Acc_Backpack_CosmicCore"
		s.equippedHat = "Acc_Hat_ClassicMiner"
		local worn = CosmeticService.worn(s)
		t.eq(worn.Back, "")
		t.eq(worn.Hat, "Acc_Hat_ClassicMiner")
		t.eq(s.equippedBack, "Acc_Backpack_CosmicCore")
	end,
	["comprar un pase lo anota y devuelve su pieza"] = function(t)
		withPass(111, function()
			local s = PlayerState.new(1)
			t.eq(CosmeticService.grantPass(s, 111), "Acc_Hat_Explorer")
			t.eq(CosmeticService.owned(s).Acc_Hat_Explorer, true)
			t.eq(CosmeticService.grantPass(s, 999), nil)
			t.eq(CosmeticService.grantPass(s, 0), nil)
		end)
	end,
}
