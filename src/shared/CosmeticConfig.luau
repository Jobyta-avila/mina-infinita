--!strict
-- Piezas del stand de skins: accesorios cosméticos (no cambian ninguna estadística).
-- Los modelos salen de tools/blender-accesorios.py y viven en ReplicatedStorage.Cosmetics como Accessory.
-- unlock: "Free" (siempre), "Prestige" (con 1 prestigio), "Pit10" (habiendo llegado al Pozo 10), "Boss5" (venciendo a Brumito) o "Pass" (pase de
-- juego; gamePassId = 0 mientras no exista y su botón dice "Próximamente"). `price` es el precio de lista: el botón
-- muestra el que Roblox le cobra a cada jugador (precios administrados) y usa este solo si Roblox no responde.

export type Slot = "Hat" | "Back" | "Pet"
export type Unlock = "Free" | "Prestige" | "Pit10" | "Boss5" | "Pass"
export type Item = {
	id: string,
	name: string,
	slot: Slot,
	unlock: Unlock,
	price: number?, -- Robux, solo los de pase
	gamePassId: number,
}

local CosmeticConfig = {}

CosmeticConfig.items = {
	{ id = "Acc_Hat_ClassicMiner", name = "Casco clásico de minero", slot = "Hat", unlock = "Free", gamePassId = 0 },
	{ id = "Acc_Hat_Explorer", name = "Sombrero de excavador", slot = "Hat", unlock = "Pass", price = 99, gamePassId = 2117232323 },
	{ id = "Acc_Hat_CrystalCrown", name = "Corona de cristal", slot = "Hat", unlock = "Pit10", gamePassId = 0 },
	{ id = "Acc_Backpack_Explorer", name = "Mochila de explorador", slot = "Back", unlock = "Prestige", gamePassId = 0 },
	{ id = "Acc_Backpack_CrystalBasket", name = "Canasta de cristales", slot = "Back", unlock = "Pass", price = 99, gamePassId = 2118354329 },
	{ id = "Acc_Backpack_MagmaTank", name = "Tanque de magma", slot = "Back", unlock = "Pass", price = 149, gamePassId = 2116536348 },
	{ id = "Acc_Backpack_CosmicCore", name = "Mochila cósmica", slot = "Back", unlock = "Pass", price = 199, gamePassId = 2117532330 },
	-- Mascotas: un Model (no Accessory) que cada cliente hace flotar junto al jugador. Solo estética.
	{ id = "Pet_Mole", name = "Topo minero", slot = "Pet", unlock = "Free", gamePassId = 0 },
	{ id = "Pet_QuartzBat", name = "Murciélago de cuarzo", slot = "Pet", unlock = "Prestige", gamePassId = 0 },
	{ id = "Pet_LavaGolem", name = "Golem de lava", slot = "Pet", unlock = "Pass", price = 99, gamePassId = 2116783193 },
	{ id = "Pet_IceFox", name = "Zorro de hielo", slot = "Pet", unlock = "Pass", price = 249, gamePassId = 2117323111 },
	{ id = "Pet_CosmicSpirit", name = "Espíritu cósmico", slot = "Pet", unlock = "Pit10", gamePassId = 0 },
	{ id = "Pet_MiniBrumito", name = "Mini Brumito", slot = "Pet", unlock = "Boss5", gamePassId = 0 },
} :: { Item }

CosmeticConfig.byId = {} :: { [string]: Item }
for _, item in CosmeticConfig.items do
	CosmeticConfig.byId[item.id] = item
end

CosmeticConfig.Slots = { "Hat", "Back", "Pet" } :: { Slot }

return CosmeticConfig
