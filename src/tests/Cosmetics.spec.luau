local Shared = game:GetService("ReplicatedStorage").Shared
local CosmeticConfig = require(Shared.CosmeticConfig)
local Cosmetics = require(Shared.Cosmetics)

local function count(set: { [string]: boolean }): number
	local n = 0
	for _ in set do
		n += 1
	end
	return n
end

return {
	["sin nada solo se tienen el casco clásico y el topo"] = function(t)
		local owned = Cosmetics.owned(0, 1, {})
		t.eq(owned.Acc_Hat_ClassicMiner, true)
		t.eq(owned.Pet_Mole, true)
		t.eq(count(owned), 2)
	end,
	["el primer prestigio da la mochila de explorador y el Pozo 10 la corona"] = function(t)
		t.eq(Cosmetics.owned(1, 1, {}).Acc_Backpack_Explorer, true)
		t.eq(Cosmetics.owned(0, 9, {}).Acc_Hat_CrystalCrown, nil)
		t.eq(Cosmetics.owned(0, 10, {}).Acc_Hat_CrystalCrown, true)
	end,
	["un pase comprado da su pieza"] = function(t)
		local owned = Cosmetics.owned(0, 1, { Acc_Hat_Explorer = true })
		t.eq(owned.Acc_Hat_Explorer, true)
		t.eq(owned.Acc_Backpack_CosmicCore, nil)
	end,
	["equipar solo acepta una pieza de esa ranura o nada"] = function(t)
		t.eq(Cosmetics.validEquip("Hat", "Acc_Hat_ClassicMiner"), true)
		t.eq(Cosmetics.validEquip("Hat", "Acc_Backpack_Explorer"), false)
		t.eq(Cosmetics.validEquip("Back", ""), true)
		t.eq(Cosmetics.validEquip("Pies", ""), false)
		t.eq(Cosmetics.validEquip(1, 2), false)
		t.eq(Cosmetics.validEquip(nil, nil), false)
		t.eq(Cosmetics.validEquip("Back", "Acc_Inventada"), false)
	end,
	["las piezas nuevas tras un prestigio"] = function(t)
		local before = Cosmetics.owned(0, 3, {})
		local after = Cosmetics.owned(1, 3, {})
		local new = Cosmetics.newlyOwned(before, after)
		t.eq(#new, 2)
		t.eq(new[1], "Acc_Backpack_Explorer")
		t.eq(new[2], "Pet_QuartzBat")
	end,
	["texto de las piezas bloqueadas"] = function(t)
		t.eq(Cosmetics.lockText("Acc_Backpack_Explorer"), "Haz tu primer prestigio")
		t.eq(Cosmetics.lockText("Acc_Hat_CrystalCrown"), "Llega al Pozo 10")
		t.eq(Cosmetics.lockText("Acc_Hat_Explorer"), nil)
	end,
	["las doce piezas tienen id único, ranura y precio si son de pase"] = function(t)
		local seen = {}
		t.eq(#CosmeticConfig.items, 13)
		for _, item in CosmeticConfig.items do
			t.eq(seen[item.id], nil, item.id)
			seen[item.id] = true
			t.truthy(item.slot == "Hat" or item.slot == "Back" or item.slot == "Pet", item.id)
			t.eq(CosmeticConfig.byId[item.id], item)
			if item.unlock == "Pass" then
				t.truthy(typeof(item.price) == "number", item.id)
			end
		end
		t.eq(CosmeticConfig.byId.Acc_Backpack_CosmicCore.price, 199)
	end,
	["el precio del botón es el que cobra Roblox, o el de la config si no respondió"] = function(t)
		local item = CosmeticConfig.byId.Pet_IceFox
		t.eq(Cosmetics.priceText(item, 162), "R$ 162")
		t.eq(Cosmetics.priceText(item, nil), "R$ 249")
		t.eq(Cosmetics.priceText(item, -5), "R$ 249", "un precio raro no se muestra")
		t.eq(Cosmetics.priceText(item, 0 / 0), "R$ 249")
	end,
}
