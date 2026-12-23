# Sala de hielo de Brumito, versión 2 (2026-12-22) — por aprobar, sin subir

La versión 1 sigue intacta en `SalaBrumito.blend` y `sala_brumito/`, y es la que está en Studio.

- Fuente: `assets/models/SalaBrumito_v2.blend`, hecha con `tools/blender-sala-brumito-v2.py`. FBX: `SalaBrumito_v2_Kit.fbx`. Color: `assets/models/PaletaSalaBrumito_v2.png`.
- 22 piezas, 8,660 triángulos (la versión 1: 12 piezas, 3,588). Ya colocada, la sala suma 8,042 sin contar témpanos.
- Piezas: Arena, Anillo (igual al de la 1), Pared_1..4, Techo_1..4, Racimos_1..4 (translúcidos), Arco, Marco, Repisa, Lateral, Fondo, Plataforma_Fija, _Movil y _Final.

## Medidas revisadas en Blender
- Relieve del suelo hacia abajo (0.75 studs); lo más alto sobresale 0.02. Se pisa a la misma altura.
- Por donde camina el jugador nada entra a menos de 38 studs del centro, salvo los cristales junto a la repisa (37.2).
- Las estalactitas bajan hasta 21 y quedan fuera de los témpanos. Sin huecos por caras al revés.

## Para ponerla en Studio
- `Suelo` pasa a invisible, sin cambiar su choque, y lleva debajo un disco oscuro opaco a -0.6: es el fondo de los surcos y frena la cámara.
- Las cajas `Pared` siguen chocando igual, tapadas por la roca.
- Quitar los cristales de Neon y sus luces. Agregar una luz suave frente al núcleo y otra detrás del arco.
- Sombra redonda bajo cada témpano, soldada a él.
