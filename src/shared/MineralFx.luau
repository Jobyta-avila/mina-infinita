--!strict
-- Aspecto de los efectos de picar: 8 familias de partículas y dos colores por mineral.
-- Solo presentación: nada de aquí cambia daño, dinero ni velocidad.
-- Ver "Diseño técnico - Game feel del minado" en el vault.

local MineralFx = {}

export type Family = {
	texture: string?, -- hoja 2×2 con cuatro formas en gris (tools/blender-particulas.py); nil = destello de Roblox
	glow: number, -- LightEmission de los trozos
	gravity: number, -- aceleración vertical (positiva = suben, como las brasas)
	speed: number, -- velocidad de salida
	life: number, -- segundos
	size: number, -- studs
	spin: number, -- grados por segundo
	inward: boolean?, -- al romperse, los trozos van hacia el centro
}
-- volume iguala los audios entre sí (se midió su pico); start salta el silencio del principio del audio.
export type Clip = { id: string, volume: number, start: number }
export type FamilySound = { hits: { Clip }, broken: Clip }
export type Look = { family: string, main: Color3, accent: Color3 }

MineralFx.Families = {
	Piedra = { texture = "rbxassetid://129301760343535", glow = 0, gravity = -45, speed = 13, life = 0.5, size = 0.55, spin = 200 },
	Metal = { texture = "rbxassetid://102891365092385", glow = 0.35, gravity = -50, speed = 15, life = 0.45, size = 0.45, spin = 320 },
	Cristal = { texture = "rbxassetid://105997690254245", glow = 0.45, gravity = -32, speed = 14, life = 0.5, size = 0.6, spin = 160 },
	Hielo = { texture = "rbxassetid://105127531492172", glow = 0.3, gravity = -24, speed = 12, life = 0.55, size = 0.55, spin = 120 },
	Tallada = { texture = "rbxassetid://104783286546315", glow = 0.1, gravity = -42, speed = 12, life = 0.5, size = 0.55, spin = 220 },
	Incandescente = { texture = "rbxassetid://71142444339729", glow = 0.55, gravity = 9, speed = 9, life = 0.6, size = 0.45, spin = 60 },
	Radiactiva = { texture = "rbxassetid://95914659123763", glow = 0.8, gravity = -14, speed = 10, life = 0.55, size = 0.5, spin = 0 },
	Vacio = { texture = "rbxassetid://81163734839357", glow = 0.7, gravity = 0, speed = 8, life = 0.5, size = 0.5, spin = 260, inward = true },
} :: { [string]: Family }

local function clip(id: string, volume: number, start: number?): Clip
	return { id = "rbxassetid://" .. id, volume = volume, start = start or 0 }
end

-- Tres golpes y una rotura por familia, elegidos de oído por la dueña del juego (21 de diciembre de 2026).
-- Biblioteca de Roblox, Pro Sound Effects: gratis para cualquier juego.
MineralFx.Sounds = {
	-- Rock Impacts 19, 7 y 18; Shale Break 8.
	Piedra = { hits = { clip("9118623491", 0.74), clip("9118622414", 0.58), clip("9118623464", 1.32) }, broken = clip("9119044662", 0.76) },
	-- Blade Hits Metal Rod 10, 5 y 7; Coin Throws 3.
	Metal = { hits = { clip("9113449585", 0.53), clip("9113449377", 0.42), clip("9113449415", 0.47) }, broken = clip("9113849651", 0.92) },
	-- Tea Cup Impacts 13, 5 y 9; Glass Break 9.
	Cristal = { hits = { clip("9119927028", 1.44), clip("9119936428", 1.32), clip("9119923655", 2) }, broken = clip("9114591164", 1.8) },
	-- Ice Cube Drops 1, 4 y 2; Ice Cubes Drop Falling To Floor.
	Hielo = { hits = { clip("9114861568", 1.68), clip("9114861758", 1.9), clip("9114861581", 2, 0.12) }, broken = clip("9125610927", 2, 0.2) },
	-- Statue Hits 15, 19 y 16; Pottery Breaks 1.
	Tallada = { hits = { clip("9119603662", 0.73), clip("9119605027", 0.66), clip("9119603659", 0.67) }, broken = clip("9117859890", 1.13, 0.31) },
	-- Rock Impact Dirt Hard Muted Thuds 1, 2 y 7; Pyro Fire Ball Burst 1.
	Incandescente = { hits = { clip("9118616114", 0.77, 0.06), clip("9118616398", 0.63), clip("9118616650", 0.95, 0.06) }, broken = clip("9117987817", 0.81) },
	-- Bubble Bloop High Pitched Cute 6, 5 y 1; Bubble Whooshes Liquid Pass By 1.
	Radiactiva = { hits = { clip("9112751731", 0.93), clip("9112751804", 0.86), clip("9112751536", 2) }, broken = clip("9113604979", 1.74, 0.14) },
	-- Magic Poofs Thumpy Wheezy Exhale; Whoosh Sweep Low End Thumping Repetitive 18.
	Vacio = { hits = { clip("9116406610", 0.76), clip("9116406643", 1.2, 0.06), clip("9116407225", 0.62, 0.1) }, broken = clip("9120740884", 0.66, 0.03) },
} :: { [string]: FamilySound }

local rgb = Color3.fromRGB
local function look(family: string, main: Color3, accent: Color3): Look
	return { family = family, main = main, accent = accent }
end

-- "main" es el color del mineral; "accent", el segundo color de su bloque. Los minerales oscuros usan
-- un tono más claro que el del bloque: casi negro no se vería contra la pared del pozo.
MineralFx.Looks = {
	Roca = look("Piedra", rgb(150, 148, 145), rgb(182, 168, 150)),
	Cobre = look("Metal", rgb(214, 128, 62), rgb(92, 180, 150)),
	Hierro = look("Metal", rgb(196, 200, 206), rgb(178, 104, 66)),
	Cuarzo = look("Cristal", rgb(226, 240, 252), rgb(178, 214, 240)),
	Amatista = look("Cristal", rgb(168, 96, 224), rgb(222, 184, 255)),
	Esmeralda = look("Cristal", rgb(44, 204, 118), rgb(164, 255, 212)),
	Plata = look("Metal", rgb(206, 210, 216), rgb(255, 246, 230)),
	Oro = look("Metal", rgb(242, 192, 58), rgb(255, 232, 140)),
	Platino = look("Metal", rgb(226, 234, 246), rgb(168, 206, 255)),
	Basalto = look("Piedra", rgb(112, 108, 110), rgb(255, 128, 48)),
	Obsidiana = look("Cristal", rgb(96, 74, 140), rgb(190, 140, 255)),
	Magma = look("Incandescente", rgb(255, 112, 32), rgb(255, 214, 84)),
	Permafrost = look("Hielo", rgb(150, 200, 232), rgb(150, 116, 88)),
	Zafiro = look("Cristal", rgb(44, 112, 224), rgb(150, 196, 255)),
	Criocristal = look("Hielo", rgb(40, 240, 226), rgb(232, 252, 255)),
	Jade = look("Tallada", rgb(104, 196, 120), rgb(182, 188, 146)),
	Malaquita = look("Tallada", rgb(20, 158, 128), rgb(128, 232, 196)),
	Reliquia = look("Metal", rgb(230, 182, 74), rgb(72, 232, 158)),
	Titanio = look("Metal", rgb(150, 166, 190), rgb(218, 230, 246)),
	Uranio = look("Radiactiva", rgb(88, 255, 56), rgb(200, 255, 150)),
	Plutonio = look("Radiactiva", rgb(170, 240, 60), rgb(255, 196, 60)),
	Sombrita = look("Piedra", rgb(92, 84, 112), rgb(176, 100, 255)),
	AmatistaOscura = look("Cristal", rgb(122, 66, 206), rgb(186, 134, 255)),
	MateriaOscura = look("Vacio", rgb(176, 92, 255), rgb(255, 118, 214)),
	Topacio = look("Cristal", rgb(250, 176, 46), rgb(255, 234, 172)),
	RubiSolar = look("Cristal", rgb(236, 54, 58), rgb(255, 206, 92)),
	NucleoEstelar = look("Incandescente", rgb(255, 208, 72), rgb(255, 250, 214)),
	Meteorito = look("Piedra", rgb(96, 118, 152), rgb(110, 236, 255)),
	CristalAstral = look("Cristal", rgb(44, 204, 232), rgb(255, 222, 124)),
	Singularidad = look("Vacio", rgb(40, 244, 222), rgb(255, 130, 220)),
} :: { [string]: Look }

function MineralFx.look(oreId: any, blockColor: Color3): Look
	local known = if typeof(oreId) == "string" then MineralFx.Looks[oreId] else nil
	return known or look("Piedra", blockColor, blockColor:Lerp(Color3.new(1, 1, 1), 0.4))
end

-- Qué variación suena ahora: nunca la misma dos veces seguidas. roll va de 0 a 1 (sin llegar a 1).
function MineralFx.nextHit(last: number, count: number, roll: number): number
	if count <= 1 then
		return 1
	end
	if last < 1 or last > count then
		return 1 + math.floor(roll * count)
	end
	return (last + math.floor(roll * (count - 1))) % count + 1
end

-- Cuánto falta para romper el bloque: 0 = entero, 1 = roto.
function MineralFx.progress(hp: any, maxHp: any): number
	if typeof(hp) ~= "number" or typeof(maxHp) ~= "number" or maxHp <= 0 then
		return 0
	end
	return math.clamp(1 - hp / maxHp, 0, 1)
end

-- Trozos y polvo de un golpe. Suman 6 como mucho, y 3 en modo ligero.
function MineralFx.hitCount(progress: number, lite: boolean): (number, number)
	if lite then
		return 2, 1
	end
	return 2 + math.floor(math.clamp(progress, 0, 1) * 2 + 0.5), 2
end

return MineralFx
