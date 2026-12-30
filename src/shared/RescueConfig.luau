--!strict
-- Qué se celebra en cada rescate (ver "Diseño técnico - Rescate del topo" en el vault). Un rescate nuevo es una entrada más:
-- RescueCelebration.play("Id", ...) y listo. El premio de verdad lo da el servidor; aquí solo está cómo se presenta.

local CosmeticConfig = require(script.Parent.CosmeticConfig)

export type Cue = { at: number, id: string, volume: number } -- at: segundo de la secuencia
export type Rescue = {
	model: string, -- modelo dentro de ReplicatedStorage.Cosmetics
	icon: string, -- dibujo del premio (VetaSprites); también sale en lugar del modelo si falta
	title: string,
	message: { string }, -- renglones del globo
	label: string,
	name: string,
	-- Piezas de cada mano, vistas desde el jugador, y el hombro respecto al centro del cuerpo (lado, alto, frente).
	hands: { left: { string }, right: { string } },
	shoulder: Vector3,
	sounds: { Cue },
}

return {
	Mole = {
		model = "Pet_Mole",
		icon = "pz_Pet_Mole",
		title = "¡TOPO RESCATADO!",
		message = { "¡Gracias por", "encontrarme!" },
		label = "Nueva mascota",
		name = CosmeticConfig.byId.Pet_Mole.name,
		hands = {
			left = { "13_Color_ad6345", "15_Color_ffe7c4" },
			right = { "16_Color_ad6345", "17_Color_ffe7c4" },
		},
		shoulder = Vector3.new(0.408, -0.15, -0.2),
		sounds = {
			{ at = 0.25, id = "rbxassetid://9114369623", volume = 0.45 }, -- Fairy Dust 1: descubrimiento
			{ at = 2, id = "rbxassetid://1841391669", volume = 0.5 }, -- Wipsy La La Sting 3: melodía de logro
		},
	},
} :: { [string]: Rescue }
