--!strict
-- Qué se celebra: rescates y mascotas que se ganan (ver "Diseño técnico - Rescate del topo" en el vault). Una celebración nueva es una entrada más:
-- RescueCelebration.play("Id", ...) y listo. El premio de verdad lo da el servidor; aquí solo está cómo se presenta.

local CosmeticConfig = require(script.Parent.CosmeticConfig)

export type Cue = { at: number, id: string, volume: number, start: number? } -- at: segundo de la secuencia; start: silencio inicial que se salta
-- El escenario: terminación de sus piezas en VetaSprites, su lámina y los colores de lo que se tiñe.
export type Scene = { suffix: string, sheet: string, sky: Color3, rays: Color3, halo: Color3, dust: Color3 }
-- Cómo sube un brazo: cuánto se corre (afuera, arriba, al frente) y cuántos grados gira hacia adelante y hacia afuera.
export type Raise = { shift: Vector3, turn: number, spread: number }
export type Rescue = {
	pet: string?, -- mascota cuyo aviso de "ya es tuya" se cambia por esta celebración
	model: string, -- modelo dentro de ReplicatedStorage.Cosmetics
	icon: string, -- dibujo del premio (VetaSprites); también sale en lugar del modelo si falta
	title: string,
	message: { string }, -- renglones del globo
	label: string,
	name: string,
	-- Piezas de cada brazo, vistas desde el jugador, y el hombro respecto al centro del cuerpo (lado, alto, frente).
	hands: { left: { string }, right: { string } },
	shoulder: Vector3,
	raise: Raise,
	scene: Scene,
	sounds: { Cue },
}

local hex = Color3.fromHex
local EARTH: Scene = { suffix = "", sheet = "Rescate", sky = hex("FFD98A"), rays = hex("FFEBB8"), halo = hex("FFF8E2"), dust = hex("E9CBA0") }
local ICE: Scene = { suffix = "Hielo", sheet = "RescateHielo", sky = hex("8FCBEE"), rays = hex("BFE6FA"), halo = hex("EFFAFF"), dust = hex("FFFFFF") }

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
		raise = { shift = Vector3.new(0.27, 0.2, -0.1), turn = 80, spread = -10 },
		scene = EARTH,
		sounds = {
			{ at = 0.25, id = "rbxassetid://9114369623", volume = 0.45 }, -- Fairy Dust 1: descubrimiento
			{ at = 2, id = "rbxassetid://1841391669", volume = 0.5 }, -- Wipsy La La Sting 3: melodía de logro
		},
	},
	Brumito = {
		pet = "Pet_MiniBrumito",
		model = "Pet_MiniBrumito",
		icon = "pz_Pet_MiniBrumito",
		title = "¡NUEVO AMIGO!",
		message = { "¡Quiero ir", "contigo!" },
		label = "Nueva mascota",
		name = CosmeticConfig.byId.Pet_MiniBrumito.name,
		hands = { left = { "Brazo_D", "Mano_D" }, right = { "Brazo_I", "Mano_I" } },
		shoulder = Vector3.new(0.36, 0.3, 0),
		raise = { shift = Vector3.new(0.08, 0, -0.05), turn = 0, spread = 135 },
		scene = ICE,
		sounds = {
			{ at = 0.25, id = "rbxassetid://9119448154", volume = 2, start = 1.83 }, -- Sparkle Bell Tree 2: campanitas de hielo
			{ at = 2, id = "rbxassetid://1841391669", volume = 0.5 }, -- la misma melodía de logro del topo
		},
	},
} :: { [string]: Rescue }
