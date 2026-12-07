--!strict
-- Catálogo del Museo de Monumentos: un monumento por pozo con su receta de 3 minerales (ids de Config).

export type Ingredient = { ore: string, amount: number }
export type Monument = { id: string, pit: number, name: string, model: string, recipe: { Ingredient } }

local RAW: { { any } } = {
	{ "El Primer Pico", "Roca", 350, "Cobre", 180, "Hierro", 50 },
	{ "Obelisco Prismático", "Cuarzo", 300, "Amatista", 150, "Esmeralda", 45 },
	{ "Balanza del Minero", "Plata", 300, "Oro", 150, "Platino", 45 },
	{ "Coloso de Magma", "Basalto", 280, "Obsidiana", 140, "Magma", 40 },
	{ "Corazón Glacial", "Permafrost", 280, "Zafiro", 140, "Criocristal", 40 },
	{ "Ídolo Ancestral", "Jade", 260, "Malaquita", 130, "Reliquia", 35 },
	{ "Núcleo de Fisión", "Titanio", 260, "Uranio", 130, "Plutonio", 35 },
	{ "Esfera del Horizonte", "Sombrita", 250, "AmatistaOscura", 125, "MateriaOscura", 30 },
	{ "Fénix Estelar", "Topacio", 250, "RubiSolar", 125, "NucleoEstelar", 30 },
	{ "Corona del Cosmos", "Meteorito", 240, "CristalAstral", 120, "Singularidad", 25 },
}

local MuseumConfig = {}
MuseumConfig.Monuments = {} :: { Monument }
MuseumConfig.byId = {} :: { [string]: Monument }

for pit, row in RAW do
	local tag = string.format("P%02d", pit)
	local m: Monument = {
		id = "Mon_" .. tag,
		pit = pit,
		name = row[1],
		model = "Monument_" .. tag,
		recipe = {
			{ ore = row[2], amount = row[3] },
			{ ore = row[4], amount = row[5] },
			{ ore = row[6], amount = row[7] },
		},
	}
	table.insert(MuseumConfig.Monuments, m)
	MuseumConfig.byId[m.id] = m
end

return MuseumConfig
