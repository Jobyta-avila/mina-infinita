# Brumito: ficha del modelo (2026-12-22)

- Fuente editable: `assets/models/Brumito.blend`. Se rehace entero con `tools/blender-brumito-final.py`; los movimientos están en `tools/brumito-anims.json`.
- `Brumito_Rig.fbx`: 22 mallas, esqueleto de 14 huesos y 12 animaciones a 30 cuadros por segundo.
- `Brumito_Kit.fbx`: las mismas 22 mallas sueltas, cada una con su origen en la articulación.
- Color: una sola textura, `assets/models/PaletaBrumito.png`. Al importar en Studio hay que subirla aparte, porque el importador aclara los colores.
- 6,018 triángulos en total; de las 9 piezas de cara solo se ven 2 o 3 a la vez.
- 1 unidad = 1 stud. Origen: centro del suelo de la arena. En Blender mira a -Y; en Roblox debe quedar mirando a +Z, como ya lo usa la pelea (por confirmar al importar).

## Piezas
Torso, Cabeza, Brazo_D/I, Mano_D/I, Pierna_D/I, Nucleo, Proteccion_1..4 (independientes).
Cara: Ojos_Abiertos, Parpados, Ojos_Cerrados, Ojos_Golpe, Ojos_Felices, Boca_Sonrisa, Boca_Bostezo, Boca_O, Boca_Feliz.
Las expresiones se hacen mostrando y ocultando estas piezas; el FBX no guarda ese cambio, lo hará el juego con la lista "cara" de cada animación.

## Animaciones
| Nombre | Segundos | Repite | Impacto |
|---|---|---|---|
| Reposo | 3.0 | sí | |
| Dormido | 4.0 | sí | |
| Despertar | 2.0 | | |
| Golpe | 2.2 | | 1.4 |
| Lluvia | 2.4 | | 1.6 |
| Ola | 2.7 | | 1.8 |
| Cansarse | 1.0 | | |
| Cansado | 3.2 | sí | |
| GolpeNucleo | 0.4 | | |
| Recuperar | 0.8 | | |
| Sacudida | 2.0 | | |
| Vencido | 3.4 | | |

El impacto coincide con `BossConfig.warnSeconds`. Los movimientos son solo dibujo: el servidor decide cuándo hay golpe.

## Comprobado en Blender
- Altura máxima 37.4 (techo a 40); nada baja del suelo.
- Cansado y al recibir golpes en el núcleo: ninguna pieza toca las plataformas de las tres fases y el núcleo se mueve menos de 0.4 studs.
- Las manos no se meten en la cabeza en ninguna animación.
- Los dos FBX se volvieron a leer: mismas mallas, triángulos, tamaño y posición del núcleo.

## Falta
Importarlo en Roblox Studio (escala, orientación, colores), conectarlo a la pelea y probarlo en celular y iPad.
