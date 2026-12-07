--!strict
-- Catálogo de reliquias y títulos (ver "Museo y Reliquias (especificación)" en el vault). Solo datos.
-- 4 reliquias por pozo: 1–2 comunes, 3 rara, 4 mítica. icon = "" hasta subir los íconos de Figma.

export type Relic = { id: string, name: string, pit: number, rarity: string, lore: string, icon: string }
export type Title = { id: string, name: string, pit: number?, style: string }

local RelicConfig = {}

RelicConfig.Relics = {
	{ id = "Relic_P01_1", name = "Lata de Soda Aplastada", pit = 1, rarity = "Comun", lore = "Envase de aluminio deformado de una marca extinta.", icon = "" },
	{ id = "Relic_P01_2", name = "Bota de Minero Vieja", pit = 1, rarity = "Comun", lore = "Calzado de cuero endurecido sin suela utilizable.", icon = "" },
	{ id = "Relic_P01_3", name = "Fósil de Hueso", pit = 1, rarity = "Rara", lore = "Fragmento fosilizado de fémur de origen indeterminado.", icon = "" },
	{ id = "Relic_P01_4", name = "Peluche de Osito Polvoriento", pit = 1, rarity = "Mitica", lore = "Juguete antiguo cubierto de hollín sorprendentemente intacto.", icon = "" },
	{ id = "Relic_P02_1", name = "Geoda Hueca", pit = 2, rarity = "Comun", lore = "Formación esférica de roca rellena de microcristales de cuarzo.", icon = "" },
	{ id = "Relic_P02_2", name = "Linterna Rota", pit = 2, rarity = "Comun", lore = "Antigua carcasa de latón con el lente de cuarzo destrozado.", icon = "" },
	{ id = "Relic_P02_3", name = "Reloj de Bolsillo Detenido", pit = 2, rarity = "Rara", lore = "Maquinaria de precisión detenida a las 04:17.", icon = "" },
	{ id = "Relic_P02_4", name = "Corona de Cristal", pit = 2, rarity = "Mitica", lore = "Diadema tallada en una pieza sólida de cuarzo puro sin fracturas.", icon = "" },
	{ id = "Relic_P03_1", name = "Moneda Doblada", pit = 3, rarity = "Comun", lore = "Disco de oro antiguo acuñado a golpe de martillo.", icon = "" },
	{ id = "Relic_P03_2", name = "Cuchara de Plata", pit = 3, rarity = "Comun", lore = "Cubierto aristocrático grabado con un escudo nobiliario.", icon = "" },
	{ id = "Relic_P03_3", name = "Brújula Dorada", pit = 3, rarity = "Rara", lore = "Instrumento de navegación cuya aguja apunta invariablemente hacia abajo.", icon = "" },
	{ id = "Relic_P03_4", name = "Corona del Rey Midas", pit = 3, rarity = "Mitica", lore = "Aro ceremonial recubierto de una película aurífera molecularmente perfecta.", icon = "" },
	{ id = "Relic_P04_1", name = "Taza de Café Chamuscada", pit = 4, rarity = "Comun", lore = "Cerámica ultra-resistente con la leyenda corporativa fundida.", icon = "" },
	{ id = "Relic_P04_2", name = "Casco Derretido", pit = 4, rarity = "Comun", lore = "Protección de polímero fundido deformada por temperaturas extremas.", icon = "" },
	{ id = "Relic_P04_3", name = "Huevo de Salamandra Fósil", pit = 4, rarity = "Rara", lore = "Estructura ovoide petrificada rodeada de escamas de basalto.", icon = "" },
	{ id = "Relic_P04_4", name = "Corazón de Obsidiana", pit = 4, rarity = "Mitica", lore = "Piedra vítrea volcánica que vibra sutilmente al tacto.", icon = "" },
	{ id = "Relic_P05_1", name = "Cubito de Hielo Eterno", pit = 5, rarity = "Comun", lore = "Cristal de agua pesada que no experimenta sublimación a temperatura ambiente.", icon = "" },
	{ id = "Relic_P05_2", name = "Bufanda Congelada", pit = 5, rarity = "Comun", lore = "Tejido de lana petrificado por una capa de permafrost milenario.", icon = "" },
	{ id = "Relic_P05_3", name = "Amonites Criogénico", pit = 5, rarity = "Rara", lore = "Molusco extinto conservado milimétricamente en hielo traslúcido.", icon = "" },
	{ id = "Relic_P05_4", name = "Pingüino de Cristal", pit = 5, rarity = "Mitica", lore = "Figurilla geométrica estilizada tallada en zafiro glacial puro.", icon = "" },
	{ id = "Relic_P06_1", name = "Silbato de Arcilla", pit = 6, rarity = "Comun", lore = "Instrumento soplador zoomorfo con grabados serpentinos.", icon = "" },
	{ id = "Relic_P06_2", name = "Punta de Lanza de Sílex", pit = 6, rarity = "Comun", lore = "Arma arcaica amarrada con fibras vegetales petrificadas.", icon = "" },
	{ id = "Relic_P06_3", name = "Máscara de Jade Fraccionada", pit = 6, rarity = "Rara", lore = "Rostro fúnebre compuesto por teselas verdes pulidas.", icon = "" },
	{ id = "Relic_P06_4", name = "Códice Dorado", pit = 6, rarity = "Mitica", lore = "Láminas delgadas de metal con ideogramas que relatan el inicio de la excavación.", icon = "" },
	{ id = "Relic_P07_1", name = "Placa de Identificación Quemada", pit = 7, rarity = "Comun", lore = "Insignia de aleación de titanio con código de empleado ilegible.", icon = "" },
	{ id = "Relic_P07_2", name = "Dosímetro Averiado", pit = 7, rarity = "Comun", lore = "Contador Geiger analógico con la aguja bloqueada en el valor máximo.", icon = "" },
	{ id = "Relic_P07_3", name = "Vial de Isótopo Estabilizado", pit = 7, rarity = "Rara", lore = "Frasco blindado de plomo con un núcleo de brillo verde tenue.", icon = "" },
	{ id = "Relic_P07_4", name = "Célula Energética Experimental", pit = 7, rarity = "Mitica", lore = "Matriz cilíndrica de contención sellada que genera zumbidos armónicos.", icon = "" },
	{ id = "Relic_P08_1", name = "Vidrio Desvitrificado", pit = 8, rarity = "Comun", lore = "Fragmento vítreo opacado por radiación de taquiones.", icon = "" },
	{ id = "Relic_P08_2", name = "Engranaje Invertido", pit = 8, rarity = "Comun", lore = "Mecanismo mecánico cuyos dientes giran en contradicción óptica.", icon = "" },
	{ id = "Relic_P08_3", name = "Reloj de Arena de Sombra", pit = 8, rarity = "Rara", lore = "Ampolla de cristal donde la arena negra fluye hacia arriba.", icon = "" },
	{ id = "Relic_P08_4", name = "Dodecaedro Silente", pit = 8, rarity = "Mitica", lore = "Poliedro regular que neutraliza todo sonido en un radio de medio metro.", icon = "" },
	{ id = "Relic_P09_1", name = "Lente de Fusión", pit = 9, rarity = "Comun", lore = "Cristal biconvexo que refracta la luz ambiental concentrándola al rojo vivo.", icon = "" },
	{ id = "Relic_P09_2", name = "Yunque en Miniatura", pit = 9, rarity = "Comun", lore = "Modelo ceremonial de forja fundido en aleación de topacio.", icon = "" },
	{ id = "Relic_P09_3", name = "Prisma de Helios", pit = 9, rarity = "Rara", lore = "Monolito que descompone cualquier haz lumínico en destellos dorados puros.", icon = "" },
	{ id = "Relic_P09_4", name = "Pluma de Fénix Ígnea", pit = 9, rarity = "Mitica", lore = "Filamento cristalino flexible que emana un gradiente constante de calor.", icon = "" },
	{ id = "Relic_P10_1", name = "Polvo de Nebulosa Enfrascado", pit = 10, rarity = "Comun", lore = "Frasquito que contiene micropartículas bioluminiscentes en suspensión.", icon = "" },
	{ id = "Relic_P10_2", name = "Trozo de Satélite Olvidado", pit = 10, rarity = "Comun", lore = "Placa de aleación dorada con marcas de impactos de micrometeoritos.", icon = "" },
	{ id = "Relic_P10_3", name = "Mapa Estelar Tridimensional", pit = 10, rarity = "Rara", lore = "Proyección holográfica estática que describe galaxias remotas.", icon = "" },
	{ id = "Relic_P10_4", name = "Micro-Singularidad Embotellada", pit = 10, rarity = "Mitica", lore = "Esfera transparente que dobla el espacio óptico a su alrededor.", icon = "" },
} :: { Relic }

local function style(pit: number): string
	return if pit <= 4 then "Bronce" elseif pit <= 8 then "Gelido" else "Dorado"
end

RelicConfig.Titles = {} :: { Title }
table.insert(RelicConfig.Titles, { id = "Title_P01", name = "Chatarrero", pit = 1, style = style(1) })
table.insert(RelicConfig.Titles, { id = "Title_P02", name = "Cazagemas", pit = 2, style = style(2) })
table.insert(RelicConfig.Titles, { id = "Title_P03", name = "Buscador de Oro", pit = 3, style = style(3) })
table.insert(RelicConfig.Titles, { id = "Title_P04", name = "Ignífugo", pit = 4, style = style(4) })
table.insert(RelicConfig.Titles, { id = "Title_P05", name = "Rompehielos", pit = 5, style = style(5) })
table.insert(RelicConfig.Titles, { id = "Title_P06", name = "Arqueólogo", pit = 6, style = style(6) })
table.insert(RelicConfig.Titles, { id = "Title_P07", name = "Radiactivo", pit = 7, style = style(7) })
table.insert(RelicConfig.Titles, { id = "Title_P08", name = "Caminante del Vacío", pit = 8, style = style(8) })
table.insert(RelicConfig.Titles, { id = "Title_P09", name = "Forjador Estelar", pit = 9, style = style(9) })
table.insert(RelicConfig.Titles, { id = "Title_P10", name = "Maestro Cósmico", pit = 10, style = style(10) })
table.insert(RelicConfig.Titles, { id = "Title_Legend", name = "Leyenda del Subsuelo", pit = nil, style = "Leyenda" })

-- Íconos hechos en Figma (assets/ui/reliquias), subidos por la usuaria; ids comprobados por nombre.
local ICONS: { [string]: number } = {
	Relic_P01_1 = 117617478764766, Relic_P01_2 = 122499582124041, Relic_P01_3 = 102895459711369, Relic_P01_4 = 84581734043820,
	Relic_P02_1 = 81728553881910, Relic_P02_2 = 107703505062726, Relic_P02_3 = 120485807225895, Relic_P02_4 = 94566789977020,
	Relic_P03_1 = 75346046054549, Relic_P03_2 = 131623410461544, Relic_P03_3 = 127423130394200, Relic_P03_4 = 114034679287966,
	Relic_P04_1 = 125219587211292, Relic_P04_2 = 107185874651107, Relic_P04_3 = 111283908611147, Relic_P04_4 = 131234681506496,
	Relic_P05_1 = 71182014099610, Relic_P05_2 = 126030519051213, Relic_P05_3 = 128271319187873, Relic_P05_4 = 116889155526089,
	Relic_P06_1 = 82401362378969, Relic_P06_2 = 98660775069774, Relic_P06_3 = 99284757597049, Relic_P06_4 = 121959170730518,
	Relic_P07_1 = 109527166190630, Relic_P07_2 = 84081370438761, Relic_P07_3 = 126196933423652, Relic_P07_4 = 95128581945679,
	Relic_P08_1 = 113395182216512, Relic_P08_2 = 94529289337076, Relic_P08_3 = 111027521532220, Relic_P08_4 = 80221565769329,
	Relic_P09_1 = 76927110928261, Relic_P09_2 = 126644473426020, Relic_P09_3 = 89818357148752, Relic_P09_4 = 128837235243955,
	Relic_P10_1 = 85410124054189, Relic_P10_2 = 94181490852721, Relic_P10_3 = 134185476200959, Relic_P10_4 = 108077072454107,
}

RelicConfig.byId = {} :: { [string]: Relic }
for _, r in RelicConfig.Relics do
	RelicConfig.byId[r.id] = r
	local icon = ICONS[r.id]
	if icon then
		r.icon = "rbxassetid://" .. icon
	end
end

RelicConfig.titleById = {} :: { [string]: Title }
for _, title in RelicConfig.Titles do
	RelicConfig.titleById[title.id] = title
end

local byPit: { [number]: { Relic } } = {}
for _, r in RelicConfig.Relics do
	byPit[r.pit] = byPit[r.pit] or {}
	table.insert(byPit[r.pit], r)
end

-- Las 4 reliquias del pozo en orden (1–2 comunes, 3 rara, 4 mítica); {} si el pozo no tiene.
function RelicConfig.ofPit(pit: number): { Relic }
	return byPit[pit] or {}
end

return RelicConfig
