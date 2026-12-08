--!strict
-- Piezas del stand de skins: accesorios cosméticos (no cambian ninguna estadística).
-- Los modelos salen de tools/blender-accesorios.py y viven en ReplicatedStorage.Cosmetics como Accessory.
-- unlock: "Free" (siempre), "Prestige" (con 1 prestigio), "Pit10" (habiendo llegado al Pozo 10) o "Pass" (pase de
-- juego; gamePassId = 0 mientras no exista y su botón dice "Próximamente").

export type Slot = "Hat" | "Back"
export type Unlock = "Free" | "Prestige" | "Pit10" | "Pass"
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
	{ id = "Acc_Hat_Explorer", name = "Sombrero de excavador", slot = "Hat", unlock = "Pass", price = 49, gamePassId = 2114940719 },
	{ id = "Acc_Hat_CrystalCrown", name = "Corona de cristal", slot = "Hat", unlock = "Pit10", gamePassId = 0 },
	{ id = "Acc_Backpack_Explorer", name = "Mochila de explorador", slot = "Back", unlock = "Prestige", gamePassId = 0 },
	{ id = "Acc_Backpack_CrystalBasket", name = "Canasta de cristales", slot = "Back", unlock = "Pass", price = 99, gamePassId = 2113538690 },
	{ id = "Acc_Backpack_MagmaTank", name = "Tanque de magma", slot = "Back", unlock = "Pass", price = 149, gamePassId = 2113328675 },
	{ id = "Acc_Backpack_CosmicCore", name = "Mochila cósmica", slot = "Back", unlock = "Pass", price = 199, gamePassId = 2114248668 },
} :: { Item }

CosmeticConfig.byId = {} :: { [string]: Item }
for _, item in CosmeticConfig.items do
	CosmeticConfig.byId[item.id] = item
end

CosmeticConfig.Slots = { "Hat", "Back" } :: { Slot }

return CosmeticConfig
