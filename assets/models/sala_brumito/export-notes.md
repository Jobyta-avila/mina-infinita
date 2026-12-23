# Sala de hielo de Brumito (2026-12-22)

- Fuente: `assets/models/SalaBrumito.blend`, hecha con `tools/blender-sala-brumito-final.py` a partir de la propuesta aprobada (`blender-sala-brumito.py`).
- `SalaBrumito_Kit.fbx`: 12 piezas, 3,588 triángulos. Color: `assets/models/PaletaSalaBrumito.png`.

## En Roblox
- Modelo `SalaBrumito_Kit`: asset 112926593572307. Textura `PaletaSalaBrumito`: 79598533403710. Aprobados; no volver a subirlos.
- Colocado en `ServerStorage.KitSalaBrumito` (solo existe en el lugar guardado): 12 MeshPart con el nombre sin `Kit_`, ancladas, sin colisión ni consultas, `TextureID` = la paleta, blancas, `SmoothPlastic`. `Anillo` y `Cristal_Luz` van sin textura: `BossRoom` las pone en Neon.
- Entraron con medidas y orígenes exactos y giradas media vuelta, que es justo lo que necesita la sala (repisa hacia -Z): se colocan con su pivote en el centro del suelo y sin girar.
- `src/server/BossRoom.luau` viste la sala (21 piezas) y cada plataforma. Las cajas de `BossArena` no cambian de tamaño ni de sitio. Sin el kit queda la sala sencilla.

## Falta
Probar en celular y iPad.
