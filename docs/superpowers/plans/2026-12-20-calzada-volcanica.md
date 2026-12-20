# Calzada Volcánica del Pozo 4: plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Cambiar el parkour del Pozo 4 por la Calzada Volcánica: columnas de basalto sobre un lago de lava, dos balsas que se mueven y un balcón con arco de lava al fondo.

**Architecture:** El esquema es el mismo de la Bóveda Áurea (Pozo 3):
- un recorrido hecho a mano en `ParkourCourses`;
- un tema nuevo `Calzada` en `ParkourService`, con su módulo `ParkourCalzada`;
- un kit de Blender importado por Open Cloud y armado con `build-calzada`;
- un balcón como `decorTemplate`.

Lo nuevo frente al Pozo 3:
- una profundidad de caída propia del recorrido (`killDepth`), para que la lava devuelva al inicio;
- piezas del kit que siguen a las balsas que se mueven.

**Tech Stack:** Luau en Roblox Studio (MCP, ScriptEditorService); Blender 5.3 con bpy; Node para los scripts de armado; Open Cloud Assets API.

**Spec:** `../Diseño técnico - Calzada Volcánica del Pozo 4.md` (en el vault, junto a la carpeta `juego`).

## Global Constraints
- Las reglas del parkour no cambian: tiempo, caídas, atajo, cofre y portal funcionan igual.
- **Recorrido:** debe ser exactamente la tabla del diseño, con `minTime = 4.04`, `handTuned = true` y `roof = 48`. Tiene que pasar `ParkourGen.validate`.
- **Lava y caída:** la superficie de la lava va a y = -22, relativa al origen del recorrido. La caída cuenta a y = -23 (`killDepth = 7`, solo en este recorrido). Los demás recorridos siguen con `P.KillDepth` (30). No puede haber piso donde quedarse parado sobre la línea de caída.
- **Kit:** ninguna pieza choca, se toca ni se detecta, salvo la barrera del inicio y las piezas del balcón que se pisan (baranda, escalera, arco y pedestal).
- **Brillo y luces:**
  - el brillo sale de la textura (máscara emisiva); no se usa `Enum.Material.Neon`;
  - luces de la caverna: entre 6 y 10, sin sombras, con color cercano a (255,170,110), alcance ≤ 16 y brillo ≤ 1; en el balcón, de 1 a 3;
  - como máximo 4 emisores de partículas en la caverna.
- **Global:** no se toca `Lighting` ni los demás pozos; todos los efectos viven en la carpeta del parkour.
- **Límite del espacio:** cada pieza cumple `|X| + medida/2 ≤ 61`. La parte de arriba de las piezas no pasa de `roof + 2`.
- **Kit de Blender:** como máximo 90 000 triángulos en total.
- **Paleta:** la roca es basalto gris oscuro, no naranja ni café. Los tramos son basalto (1-5), obsidiana (7-10) y magma (12-14). Las balsas son las plataformas 6 y 11.
- **Errores que ella ya rechazó en el Pozo 3:** cristales flotantes, vetas que parecen rayos, cadenas sueltas, paredes vacías, vigas delgadas, portal chico y vacío, y todo teñido de un color.
- **Rama:** `calzada-volcanica-pozo4`. Los commits terminan con `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- **Pruebas:** corren solas al dar Play, nunca en Edit. Se espera `TESTS FAILED 2/…`, con solo las 2 fallas de PlatformRoom que ya existían.

## Review Focus
1. **Lava:** caer en la lava con el cronómetro corriendo, o sin haberlo empezado, debe devolver al inicio y nunca dejar al jugador parado en el fondo. Si el cronómetro corría, debe salir `Fell`.
2. **Balsas:** las piezas del kit de cada balsa siguen a su caja durante todo el vaivén, sin quedarse atrás, sin chocar y sin empujar al jugador.
3. **Recorridos de los demás pozos:** sin `killDepth`, siguen cayendo exactamente a la misma altura que antes.
4. **Balcón:** desde la última columna se llega al portal y al cofre sin que la baranda, la escalera o el arco bloqueen.
5. **Tapas de las columnas:** cubren las 4 esquinas de su caja, para que nadie pise el aire viendo una columna, ni la columna parezca más grande que lo que se pisa.

Las pruebas están en las tareas 1 y 3: la 1 con `killDepth` y la caída en lava, la 3 con las balsas, el balcón y las tapas.

---

### Task 1: Recorrido, `killDepth` y tema `Calzada`

**Files:**
- Modify: `src/shared/ParkourGen.luau` (tipo `Course`: `killDepth: number?`)
- Modify: `src/shared/ParkourCourses.luau` (`[4]`)
- Modify: `src/server/ParkourRun.luau` (`killY`)
- Modify: `src/server/ParkourService.luau` (tema `Calzada`; `killY` y piso)
- Modify: `src/shared/Config.luau` (`Config.ParkourCalzada`; Pozo 4 `parkourTheme = "Calzada"`)
- Create: `src/server/ParkourCalzada.luau`
- Create: `src/tests/ParkourCalzada.spec.luau`

**Interfaces:**
- Produces: `ParkourGen.killDepthOf(course: Course): number`, que devuelve `course.killDepth or P.KillDepth`. Se usa en `ParkourRun.sample` y en el piso de `ParkourService.build`.
- Produces: `ParkourCalzada.dress(...)`, con la misma firma que `ParkourAurea.dress`, y la entrada de tema `Calzada = { depth, dress, kit = "KitCalzadaVolcanica", margin }`.
- Produces: `Config.ParkourCalzada`, con `ExtraDepth`, `Margin`, `LavaY = -22`, `LavaColor`, `EmberRate` y `LightScale`.

- [ ] **Step 1: Escribir las pruebas que fallan** en `ParkourCalzada.spec.luau`. Se basan en `ParkourAurea.spec`, con el slot 15 y el pozo 4:
  - "solo el Pozo 4 usa la Calzada Volcánica"
  - "el recorrido es el de la tabla: 14 plataformas, balsas en 6 y 11, killDepth 7, pasa validate"
  - "sin killDepth, los demás recorridos caen a 30 bajo el inicio": compara `ParkourGen.killDepthOf` para los pozos 1, 2, 3 y 5.
  - "caer en la lava devuelve al inicio, con o sin intento": `ParkourRun.sample` en y = -23,5 da `Fell` si corría y respawn si no.
  - "no hay piso que choque sobre la línea de caída": raycast hacia abajo desde cada plataforma; lo único que choca por encima de y = -23 son las cajas.
  - "la barrera queda detrás del inicio, sin quitarle piso"
  - "sin el kit: lava y cajas visibles"
- [ ] **Step 2: Correr en Play y ver que fallan.** Se espera `TEST FAIL ParkourCalzada.spec ...`.
- [ ] **Step 3: Implementar.**
  - `ParkourCalzada` copia el esquema de `ParkourAurea`, con dos cambios:
    - en vez de niebla, pone una losa de lava sin colisión y una tapa visible a `LavaY`, y debajo un volumen opaco hasta el piso;
    - las partículas son brasas que suben.
  - Ajustar `floorTop` de `ParkourService` a `killDepthOf`.
- [ ] **Step 4: Copiar al place y al espejo de Rojo, y comparar hashes.**
- [ ] **Step 5: Correr en Play.** Se espera `TESTS FAILED 2/…`. Si `ParkourCourses.spec` compara con el generador, `handTuned` excluye al Pozo 4.
- [ ] **Step 6: Commit:** `Parkour del Pozo 4: recorrido a mano, killDepth y tema Calzada (sin kit todavía)`.

### Task 2: Kit en Blender e imágenes para aprobar

**Files:**
- Create: `tools/blender-calzada-volcanica.py`, que reutiliza `blender-boveda-aurea.py` y `blender-geoda-encantada.py` como módulos.
- Create: `assets/models/Calzada_Kit.fbx`, `Calzada_Lugares.json`, `PaletaCalzada.png`, `MascaraCalzada.png`, `RugosidadCalzada.png`, `MetalCalzada.png`, `Calzada_previa_{inicio,medio,balcon,general}.png`

**Interfaces:**
- Produces: piezas con nombres `Cal_Inicio`, `Cal_P1`…`Cal_P14` (las balsas son `Cal_P6` y `Cal_P11`), `Cal_Meta`, `Cal_Lago`, `Cal_Pared*`, `Cal_Marco*`, `Cal_Columnas*`, y en el balcón `Balcon_Piso`, `Balcon_Baranda`, `Balcon_Escalera`, `Balcon_Arco`, `Balcon_Lava`, `Balcon_Cascadas`, `Balcon_Pedestal` y `Balcon_Adornos`. Las luces van en `Calzada_Lugares.json`.

- [ ] **Step 1:** escribir el script y correrlo con `blender -b --python tools/blender-calzada-volcanica.py -- assets/models render export`. Debe imprimir:
  - el total de triángulos, como máximo 90 000;
  - que todas las piezas cumplen `|centro.x| + medida.x/2 ≤ 61`;
  - que cada tapa de columna cubre las esquinas de su caja.
- [ ] **Step 2:** sacar 4 vistas (inicio, medio, balcón y general) con las luces locales y el mundo neutro. Mandárselas a ella. **Ella aprueba antes de seguir.**
- [ ] **Step 3: Commit:** `Calzada Volcánica: kit de Blender e imágenes aprobadas`.

### Task 3: Importar, armar kit y balcón, sala de la meta

**Files:**
- Create: `tools/build-calzada.js` → `tools/build-calzada.luau`
- Modify: `src/shared/Config.luau` (Pozo 4: `roomDecor = true`, `decorTemplate = "SalaCalzada"`)
- Modify: `src/server/PitService.luau` (`openPortal`: enciende `Balcon_Lava` si existe)
- Modify: `src/server/ParkourCalzada.luau` (piezas de balsa pegadas a su caja)
- Modify: `src/tests/ParkourCalzada.spec.luau`, `src/tests/RoomDecor.spec.luau`

- [ ] **Step 1: Escribir las pruebas que fallan**, basadas en las de `ParkourAurea.spec`, con `Cal_*` y `Balcon_*`:
  - el place tiene `KitCalzadaVolcanica` y calza con el recorrido;
  - las piezas están en su lugar y las cajas, invisibles, siguen chocando;
  - nada del kit choca, se toca ni se detecta, y solo la barrera del inicio choca;
  - el kit queda dentro del espacio del pozo;
  - pocas luces y partículas, sin neón, y los efectos quedan dentro de la sala;
  - el balcón: arco sobre el portal, pedestal del cofre, y baranda y escalera que chocan;
  - se llega al portal y al cofre sin chocar con el balcón;
  - la lava del arco se enciende solo cuando se abre el portal.

  Pruebas nuevas:
  - "las balsas del kit siguen a su caja": en Play, a lo largo de un periodo, la distancia en el plano entre `Cal_P6` y `P6` se mantiene menor que 0,1.
  - "las tapas cubren las esquinas de su caja"
  - `RoomDecor.spec`: "el Pozo 4 lleva el balcón de la Calzada Volcánica".
- [ ] **Step 2:** correr en Play. Las pruebas nuevas deben fallar porque todavía no hay kit.
- [ ] **Step 3:** importar y armar el kit.
  - Subir el FBX y las 4 texturas por Open Cloud.
  - Traer el modelo con `insert_asset` como `KitCalzadaVolcanica_Importado`.
  - Correr `node tools/build-calzada.js <ids>` y luego `build-calzada.luau` en Edit. Debe imprimir `N piezas en KitCalzadaVolcanica, M en SalaCalzada`.
  - Poner `CollisionFidelity` después de meter las piezas al place.
  - Pegar cada balsa a su caja con un `WeldConstraint` y `Massless`.
  - Copiar los scripts al place y comparar hashes.
- [ ] **Step 4:** correr en Play. Se espera `TESTS FAILED 2/…`.
- [ ] **Step 5: Commit:** `Calzada Volcánica: kit y balcón en el place, la meta del Pozo 4 usa SalaCalzada`.

### Task 4: Verificación en juego y cierre

- [ ] **Step 1:** en Play, mandar un bot del servidor con WalkSpeed 16 y JumpHeight 7,2 a hacer los 15 saltos. En las balsas salta cuando la balsa está en el centro de su vaivén. Debe terminar con `Started`, `Finished`. Después, otro bot que se deja caer a la lava debe registrar `Fell` y volver al inicio.
- [ ] **Step 2:** sacar capturas en Play del inicio, del medio y del balcón (con Studio restaurado, sin minimizar). Si la roca se ve naranja, ajustar las luces y anotar la decisión. Mandárselas a ella.
- [ ] **Step 3:** actualizar el diseño técnico (estado, ids de asset, pruebas) y la memoria. Commit.
- [ ] **Step 4:** ella prueba en Studio y en el iPad, guarda, publica y guarda el `.rbxl`. Después se une la rama a `main` con la etiqueta de la fecha y se sube a GitHub.
