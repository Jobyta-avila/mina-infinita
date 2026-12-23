--!strict
-- Qué suena en cada lugar: una lista de canciones para el spawn, otra de trabajo para todos los pozos y un
-- ambiente en bucle por bioma. Pozo 0 = spawn. Todo es de APM Music o de los efectos de Pro Sound Effects,
-- licenciados por Roblox para cualquier juego.

export type Track = { id: string, volume: number }

local Soundscape = {}

local SPAWN: { Track } = {
	{ id = "rbxassetid://9043255712", volume = 0.25 }, -- Growing Sunshine (orquesta suave, sin percusión)
	{ id = "rbxassetid://9042589035", volume = 0.25 }, -- Summer Dawn (cuerdas y piano)
	{ id = "rbxassetid://9043504705", volume = 0.25 }, -- Clock Tower (b) (cuerdas punteadas y arpa)
	{ id = "rbxassetid://1842785357", volume = 0.25 }, -- Quiet Reflection
}

local MINE: { Track } = {
	{ id = "rbxassetid://9042427120", volume = 0.2 }, -- Sound 4 (ritmo electrónico)
	{ id = "rbxassetid://1842185105", volume = 0.2 }, -- Explore OL (b) (electrónica de aventura)
	{ id = "rbxassetid://1841034282", volume = 0.2 }, -- Clean Science (a)
	{ id = "rbxassetid://1846800304", volume = 0.2 }, -- Step It Up B
	{ id = "rbxassetid://1846094023", volume = 0.2 }, -- Run Wild B
}

local AMBIENCE: { [number]: Track } = {
	[1] = { id = "rbxassetid://9112893362", volume = 0.35 }, -- Mina Superficial: gotas
	[2] = { id = "rbxassetid://1845216043", volume = 0.25 }, -- Caverna Cristalina: Crystalline
	[3] = { id = "rbxassetid://1840048700", volume = 0.2 }, -- Cámara Áurea: piano ambiental
	[4] = { id = "rbxassetid://9112889917", volume = 0.35 }, -- Núcleo Volcánico: burbujeo grave
	[5] = { id = "rbxassetid://9114057128", volume = 0.3 }, -- Glaciar Abisal: viento
	[6] = { id = "rbxassetid://1843756051", volume = 0.25 }, -- Ruinas Preciosas: zumbido grave
	[7] = { id = "rbxassetid://9114373209", volume = 0.12 }, -- Fosa Radiactiva: contador Geiger
	[8] = { id = "rbxassetid://1843756318", volume = 0.3 }, -- Abismo del Vacío: zumbido profundo
	[9] = { id = "rbxassetid://9125615158", volume = 0.2 }, -- Fragua Solar: magma y rugido
	[10] = { id = "rbxassetid://1837629627", volume = 0.25 }, -- Dimensión Cósmica: Open Space
}

-- La pelea contra el jefe, en bucle.
Soundscape.Fight = { id = "rbxassetid://9043602056", volume = 0.2 } :: Track -- Ghost Ship (a 60): aventura fantástica de orquesta

-- La lista de la zona: la del spawn o la de la mina (la misma tabla para todos los pozos).
function Soundscape.playlistFor(pit: number): { Track }
	return if pit == 0 then SPAWN else MINE
end

-- Una canción al azar de la lista que no sea la anterior (salvo que la lista tenga una sola).
function Soundscape.nextTrack(list: { Track }, lastId: string?, rng: Random): Track
	local options = {}
	for _, track in list do
		if track.id ~= lastId then
			table.insert(options, track)
		end
	end
	if #options == 0 then
		return list[1]
	end
	return options[rng:NextInteger(1, #options)]
end

-- nil en el spawn y en pozos que no existen.
function Soundscape.ambienceFor(pit: number): Track?
	return AMBIENCE[pit]
end

return Soundscape
