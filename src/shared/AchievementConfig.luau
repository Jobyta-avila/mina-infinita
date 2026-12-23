--!strict
-- Emblemas del juego (ver "Diseño técnico - Emblemas" en el vault). Cada uno es también un emblema de Roblox:
-- badgeId es el número que da el panel de Roblox al crearlo; 0 = todavía no existe (se gana igual y se entrega después).
-- Los id se guardan en la partida: no cambiarlos ni reutilizarlos.

export type Achievement = {
	id: string,
	name: string,
	detail: string,
	rarity: string, -- clave de RarityOrder
	badgeId: number,
	icon: string, -- dibujo del juego (VetaSprites) mientras no hay emblema de Roblox
}

local AchievementConfig = {}

AchievementConfig.RarityOrder = { "Comun", "PocoComun" } -- de menos a más raro
AchievementConfig.RarityName = { Comun = "Común", PocoComun = "Poco común" } :: { [string]: string }
AchievementConfig.RarityColor = {
	Comun = Color3.fromHex("F0B27A"), -- como el aro de cada medalla
	PocoComun = Color3.fromHex("9BEB86"),
} :: { [string]: Color3 }

AchievementConfig.List = {
	{ id = "Inicio_Entrar", name = "¡Comienza la aventura!", detail = "Entraste a la mina infinita.", rarity = "Comun", badgeId = 2653866401067316, icon = "pz_Hat_ClassicMiner" },
	{ id = "Inicio_Mina", name = "Hacia las profundidades", detail = "Bajaste a tu primer pozo.", rarity = "Comun", badgeId = 3530672844945195, icon = "ico_lantern" },
	{ id = "Inicio_Mineral", name = "El primer golpe", detail = "Sacaste tu primer mineral.", rarity = "Comun", badgeId = 4422815112175024, icon = "min_Copper" },
	{ id = "Inicio_Venta", name = "Mi primera fortuna", detail = "Vendiste tus minerales por primera vez.", rarity = "Comun", badgeId = 32176857060861, icon = "ico_money" },
	{ id = "Inicio_Mejora", name = "¡Más poder!", detail = "Compraste tu primera mejora.", rarity = "PocoComun", badgeId = 192649880360171, icon = "ico_power" },
} :: { Achievement }

AchievementConfig.byId = {} :: { [string]: Achievement }
for _, achievement in AchievementConfig.List do
	AchievementConfig.byId[achievement.id] = achievement
end

return AchievementConfig
