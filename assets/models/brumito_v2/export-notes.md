# Brumito, versión 2: gólem de hielo (2026-12-22)

Versión independiente: la 1 sigue en `assets/models/Brumito.blend` y `assets/models/brumito/`.

- Fuente: `assets/models/Brumito_v2.blend`, hecha con `tools/blender-brumito-v2.py` (toma esqueleto, cara, animaciones y revisiones de `blender-brumito-final.py`).
- `Brumito_v2_Rig.fbx` (22 mallas, 14 huesos, 12 animaciones) y `Brumito_v2_Kit.fbx` (piezas sueltas). Color: `assets/models/PaletaBrumito_v2.png`.
- 6,455 triángulos (la versión 1 tiene 6,018).

## Qué cambia respecto a la 1
- Núcleo: cristal hexagonal tallado dentro de una cavidad oscura; pecho más lleno para que quede incrustado. `Nucleo` y `Proteccion_1..4` siguen siendo objetos aparte.
- Placas de hielo en torso, hombros, antebrazos, puños, pies y cabeza; articulaciones azul profundo en cuello, muñecas y piernas; seis grietas.
- Puños 20 % más grandes. Sin nieve en hombros ni anillos blancos.
- Corona de ocho cristales romos, asimétrica; tres grupos de cristales en la espalda.

## Esqueleto y animaciones
- Mismos huesos, nombres, tiempos e impactos.
- Dos ajustes: las cuatro placas protectoras giran desde el borde de la cavidad (0.3 studs más afuera y 0.6 más adelante), y al saludar vencido el brazo se separa 7 grados más.

## Comprobado en Blender
- El hueso del núcleo sigue a 16 de alto y 9 del centro. El cristal se dibuja 0.45 studs más adentro; la zona de golpe es del juego y no cambia.
- Altura en reposo 38.0 y máxima 39.1 en la ola (techo a 40; la versión 1 llega a 37.4).
- Cansado y golpeado: ninguna pieza toca las plataformas. Las manos no se meten en la cabeza.
- Los FBX se volvieron a leer y coinciden. Las caras miran hacia afuera (importa porque Roblox no dibuja el reverso).

## Falta
Importar en Studio, conectar a la pelea y probar en celular y iPad.

## En Roblox (2026-12-22)

- Modelo `Brumito_v2_Kit`: asset 84139385995912. Textura `PaletaBrumito_v2`: 124341921427042. Aprobados; no volver a subirlos.
- Colocado en `ReplicatedStorage.KitBrumito` (solo existe en el lugar guardado): 22 MeshPart con el nombre sin `Kit_`, frente a +Z, origen en el suelo, ancladas, sin colisión ni consultas, `TextureID` = la paleta, color blanco, `SmoothPlastic`.
- El importador entregó tamaño y pivotes exactos, giradas media vuelta: cada pieza queda en `CFrame.new(articulación) * CFrame.Angles(0, math.pi, 0)` por su pivote.
- Las animaciones no se subieron: `tools/brumito-a-luau.js` las pasa a `src/shared/BrumitoClips.luau` y `BrumitoRig` mueve las piezas.
- La niebla del mundo y las lámparas de la sala lavaban los colores: en la sala no hay niebla y las lámparas están a 0.35.
