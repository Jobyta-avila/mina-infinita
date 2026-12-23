# Sala de hielo de Brumito, versión 2 (2026-12-22) — aprobada, subida y en Studio

La versión 1 sigue intacta en `SalaBrumito.blend` y `sala_brumito/`, y su kit (`ServerStorage.KitSalaBrumito`) queda guardado en Studio.

- Fuente: `assets/models/SalaBrumito_v2.blend`, hecha con `tools/blender-sala-brumito-v2.py`. FBX: `SalaBrumito_v2_Kit.fbx`. Color: `assets/models/PaletaSalaBrumito_v2.png`.
- 22 piezas, 8,660 triángulos (la versión 1: 12 piezas, 3,588). Ya colocada, la sala suma 8,042 sin contar témpanos.
- Piezas: Arena, Anillo (igual al de la 1), Pared_1..4, Techo_1..4, Racimos_1..4 (translúcidos), Arco, Marco, Repisa, Lateral, Fondo, Plataforma_Fija, _Movil y _Final.

## Medidas revisadas en Blender
- Relieve del suelo hacia abajo (0.75 studs); lo más alto sobresale 0.02. Se pisa a la misma altura.
- Por donde camina el jugador nada entra a menos de 38 studs del centro, salvo los cristales junto a la repisa (37.2).
- Las estalactitas bajan hasta 21 y quedan fuera de los témpanos. Sin huecos por caras al revés.

## En Roblox (no volver a subir)
- Modelo `SalaBrumito_v2_Kit` 95654847386570; imagen `PaletaSalaBrumito_v2` 119405848933667.
- Kit limpio: `ServerStorage.KitSalaBrumito_v2` (22 piezas, solo en el lugar abierto). Racimos con Transparency 0.25; Anillo sin textura, Neon turquesa.
- Fluidez en la computadora, misma cámara (mediana de 5 tomas alternadas): 46.8 fps con el arte y 54.2 sin él. Falta iPad y celular.

## Cómo se integró (`src/server/BossRoom.luau`)
- `Suelo` pasa a invisible, sin cambiar su choque, y lleva debajo un disco oscuro opaco a -0.6: es el fondo de los surcos y frena la cámara.
- Las cajas `Pared` siguen chocando igual, tapadas por la roca.
- Quitar los cristales de Neon y sus luces. Agregar una luz suave frente al núcleo y otra detrás del arco.
- Sombra redonda bajo cada témpano, soldada a él.
