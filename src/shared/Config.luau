--!strict
-- Todos los números ajustables del juego. Ningún otro archivo debe tener números de balance.

export type Ore = {
	id: string,
	name: string,
	hp: number,
	reward: number,
	firstLayer: number,
	lastLayer: number,
	color: Color3,
}

export type UpgradeDef = {
	base: number,
	perLevel: number,
	max: number?,
}

local Config = {}

-- Minerales del Pozo 1 (vida y recompensa vienen del GDD).
Config.Ores = {
	{ id = "Roca", name = "Roca", hp = 10, reward = 2, firstLayer = 1, lastLayer = 10, color = Color3.fromRGB(120, 120, 120) },
	{ id = "Cobre", name = "Cobre", hp = 50, reward = 12, firstLayer = 11, lastLayer = 20, color = Color3.fromRGB(184, 115, 51) },
	{ id = "Hierro", name = "Hierro", hp = 300, reward = 80, firstLayer = 21, lastLayer = 30, color = Color3.fromRGB(165, 156, 148) },
} :: { Ore }

Config.Pit = {
	Layers = 30,
	Width = 6,
	BlockSize = 4,
	PreloadLayers = 5,
	MaxSlots = 12,
	SlotSpacing = 200,
	Origin = Vector3.new(2000, 0, 0),
}

Config.Upgrades = {
	Power = { base = 2, perLevel = 1 },
	Speed = { base = 2, perLevel = 0.2, max = 10 },
	Value = { base = 1, perLevel = 0.1 },
	Capacity = { base = 20, perLevel = 5 },
} :: { [string]: UpgradeDef }

Config.UpgradeBaseCost = 10
Config.UpgradeCostGrowth = 1.15
Config.TeleportCooldown = 5
Config.Reach = 12
Config.HitTolerance = 0.8

return Config
