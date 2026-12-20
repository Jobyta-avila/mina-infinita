# Bóveda Áurea del Pozo 3: plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que el parkour del Pozo 3 sea la "Bóveda Áurea". Lleva un recorrido nuevo hecho a mano, un kit de Blender para la caverna y un balcón con arco dorado en la meta.

**Architecture:** es el mismo esquema que la Geoda Encantada del Pozo 2.
- El recorrido está fijo en `ParkourCourses[3]`.
- El tema nuevo `Aurea` en `ParkourService.THEMES` viste la caverna con `ParkourAurea.dress`: niebla y polvo, más las piezas del kit cuando `ParkourFoso.fits` pasa.
- El kit y el balcón viven solo en el place. Se arman con un script generado a partir del JSON que exporta Blender.

**Tech Stack:** Luau estricto (Rojo, pruebas propias en `ServerStorage.Tests`), Blender 5.3 con bpy, Open Cloud para subir el FBX y las texturas, y Node para generar el script de armado.

**Spec:** `../Diseño técnico - Bóveda Áurea del Pozo 3.md` (en el vault, junto a la carpeta `juego`).

## Global Constraints

- **Recorrido:** las 12 islas y la meta de la tabla del diseño, con los números exactos. `handTuned = true`, `roof = 48`, `seed = 1003`.
- **Tiempo mínimo:** `minTime = round2(max(0.9 * ParkourGen.pathLength(course) / WalkSpeed, 0.5))`, la misma fórmula del generador.
- **Colores:**
  - roca (90, 70, 40);
  - plata (200, 205, 215), islas 1–4;
  - oro (230, 185, 60), islas 5–8;
  - platino (225, 230, 240), islas 9–12;
  - ámbar (255, 170, 40) y cobre (205, 85, 30);
  - niebla cerca de (200, 160, 90).
- **Brillo:** sale de la máscara emisiva del SurfaceAppearance, nunca de Neon. No más luces ni emisores de partículas que la Geoda Encantada.
- **Límite del espacio:** ninguna pieza pasa de `HalfWidthX + 16 = 61` en X.
- **Choques:**
  - Las piezas del kit no chocan, no se tocan y no se detectan.
  - Lo que se pisa son las cajas del juego, que quedan invisibles cuando el kit calza.
  - Solo chocan la barrera invisible del inicio y las piezas sólidas del balcón: piso, baranda, escaleras y arco.
- **Nombres:**
  - kit `ServerStorage.KitBovedaAurea`, con piezas `Aur_*`;
  - sala `ServerStorage.Modelos.SalaBoveda`, con piezas `Balcon_*`;
  - respaldo `ServerStorage.Respaldo_Aurea`;
  - texturas `PaletaBoveda`, `MascaraBoveda` y `RugosidadBoveda`. `PaletaAurea` ya existe y es de la entrada del pozo.
- **Pruebas:** nunca correr pruebas en Edit. Se corren solas al dar Play, y el modo prueba no guarda.
- **Edición de scripts:** Rojo no está corriendo. Se edita en el repo, se copia al place con `UpdateSourceAsync` y se compara el hash con el del repo. También se copia a `C:/Users/mirey/rojo-mina`.

## Review Focus

1. **El balcón no debe tapar el portal ni el cofre:** el jugador debe poder caminar desde el borde de la meta hasta los dos. Prueba "se llega al portal y al cofre sin chocar con el balcón", en la tarea 3.
2. **La barrera del inicio no debe quitar piso:** queda detrás del inicio, sin tapar la repisa. Prueba "la barrera queda detrás del inicio, sin quitarle piso", en la tarea 1.
3. **Una caída en el abismo más hondo (ExtraDepth 60) debe devolver al inicio,** con o sin intento en marcha. Prueba "caer al fondo de la bóveda devuelve al inicio", en la tarea 1.
4. **Las piezas del kit deben quedar dentro del espacio del pozo,** en X y bajo la bóveda. Prueba "el kit queda dentro del espacio del pozo", en la tarea 3.
5. **Sin el kit, el parkour debe seguir jugable,** con las cajas a la vista. Prueba "sin el kit: niebla y cajas visibles", en la tarea 1.

---

### Task 1: Recorrido, tema `Aurea` y respaldo

**Files:**
- Modify: `src/shared/ParkourCourses.luau` (`[3]`)
- Modify: `src/shared/Config.luau`: Pozo 3 con `parkourTheme = "Aurea"`, y una tabla nueva `Config.ParkourAurea`.
- Create: `src/server/ParkourAurea.luau`
- Modify: `src/server/ParkourService.luau` (entrada `Aurea` en THEMES)
- Create: `src/tests/ParkourAurea.spec.luau`
- Place: copiar `ServerStorage.Modelos.SalaDecor3` a `ServerStorage.Respaldo_Aurea.SalaDecor3`.

**Interfaces:**
- Produces:
  - `ParkourAurea.dress(parkour: Instance, origin: Vector3, box: ParkourKit.Box, pieces: {[number]: BasePart}, kit: Instance?)`, con la misma firma que `ParkourEncantada.dress`.
  - `Config.ParkourAurea = { ExtraDepth = 60, Margin = 24, FogHeight = 14, FogMidY = -60, FogColor = Color3.fromRGB(200, 160, 90), CavernColor = Color3.fromRGB(46, 34, 22), FloorColor = Color3.fromRGB(28, 20, 12), MotesLow = -50, MotesHigh = 30, MotesRate = 14, LightScale = 1, StartBrightness = 0.35 }`.
  - El tema: `Aurea = { depth = ExtraDepth, dress = ParkourAurea.dress, kit = "KitBovedaAurea", margin = Margin }`.

- [ ] **Step 1: Escribir las pruebas que fallan** en `ParkourAurea.spec.luau`. Usar `withPit` y `boxes` de `ParkourEncantada.spec`, con el slot 15 y el pozo 3. Las pruebas:
  - `"solo el Pozo 3 usa la Bóveda Áurea"`: `Config.Pits[3].parkourTheme == "Aurea"` y ningún otro pozo lo usa.
  - `"el recorrido sube en zigzag hasta el balcón, bajo la bóveda"`:
    - `handTuned == true` y `roof == 48`;
    - 12 plataformas, que coinciden con la tabla del diseño a 0,01;
    - `ParkourGen.validate` da ok;
    - cada `y` es mayor que la anterior;
    - la meta es `(-4.65, 4, 142.68)`.
  - `"la barrera queda detrás del inicio, sin quitarle piso"`: es la misma de Encantada, solo que el kit viene de `KitBovedaAurea`. Si falta el kit, pasa sin verificar nada; la tarea 3 la vuelve estricta.
  - `"el techo de la caverna sube a la bóveda y las paredes se alejan"`: el techo está en `roof + WALL` y el ancho usa `Margin = 24`.
  - `"sin el kit: niebla y cajas visibles"`: se arma con el kit renombrado temporalmente. Las cajas quedan con `Transparency < 1` y existe la niebla `NieblaHonda`.
  - `"caer al fondo de la bóveda devuelve al inicio"`: con `ParkourRun.sample` y una posición en `floorTop + 3` de la caverna armada, el evento es `"Lost"` en fase Ready y `"Fell"` en Running.
- [ ] **Step 2: Correr en Play y ver que fallan.** El tema no existe y el recorrido es el viejo, así que se espera `TEST FAIL ParkourAurea.spec ...`.
- [ ] **Step 3: Implementar.**
  - Copiar el recorrido de la tabla, con `minTime` calculado con la fórmula de arriba.
  - Agregar `Config.ParkourAurea` y la entrada en THEMES.
  - `ParkourAurea.dress` es `ParkourEncantada.dress` con:
    - nombres de carpeta y de pieza `BovedaAurea` y `Aur_*`;
    - el holder de luces en `Aur_Vigas`;
    - polvo dorado en lugar de motas violeta.

  `decorTemplate` sigue siendo `"SalaDecor3"` hasta la tarea 3.
- [ ] **Step 4: Copiar al place y al espejo de Rojo, y comparar hashes.** Hacer el respaldo de `SalaDecor3` en `Respaldo_Aurea`.
- [ ] **Step 5: Correr en Play.** Se espera `TESTS FAILED 2/…`, con solo las 2 fallas de PlatformRoom de antes. La prueba de `ParkourCourses` / `ParkourGen` del Pozo 3, si compara con el generador, se ajusta como en el Pozo 2: `handTuned` la excluye.
- [ ] **Step 6: Commit** en la rama `boveda-aurea-pozo3`: `Parkour del Pozo 3: recorrido a mano y tema Aurea (sin kit todavía)`.

### Task 2: Kit en Blender e imágenes para aprobar

**Files:**
- Create: `tools/blender-boveda-aurea.py`, basado en `tools/blender-geoda-encantada.py`. Lee el recorrido de `ParkourCourses.luau` con la misma función `course()`.
- Output: en `assets/models/`, `Boveda_Kit.fbx`, `Boveda_Lugares.json`, `PaletaBoveda.png`, `MascaraBoveda.png`, `RugosidadBoveda.png` y las vistas `Boveda_previa_inicio.png`, `Boveda_previa_medio.png` y `Boveda_previa_balcon.png`.

**Interfaces:**
- Produces: `Boveda_Lugares.json` con `{ piezas: {nombre: {centro, medida}}, cajas: {Aur_Inicio, Aur_P1..Aur_P12, Aur_Meta: [x, y, z, lado]}, luces: [[x, h, z, [r, g, b], alcance, brillo]] }`, en el mismo formato que `Encantada_Lugares.json`.
  - Las piezas `Aur_*` van respecto del origen del recorrido. Las `Balcon_*` van respecto del centro de la meta.
- **Piezas `Aur_*`:**
  - `Aur_Inicio`;
  - `Aur_InicioMuro`, el muro de roca detrás del inicio;
  - `Aur_P1` a `Aur_P12`: islas de roca facetada con grietas del tramo que les toca y una cadena colgando debajo;
  - `Aur_Meta`;
  - `Aur_Columnas`: soportes de las islas 3, 6, 9 y 12, que bajan hasta la niebla;
  - `Aur_Cadenas`, entre islas vecinas;
  - `Aur_Vigas`: vigas con bandas de latón, faroles y braseros;
  - `Aur_FondoTesoro`: piedras puntiagudas, lingotes y cristales de oro;
  - `Aur_Pared_01` a `Aur_Pared_10`, con vetas de plata y oro;
  - `Aur_Boveda_1` a `Aur_Boveda_3`;
  - `Aur_Chimenea`.
- **Piezas `Balcon_*`:** `Balcon_Piso`, `Balcon_Baranda`, `Balcon_Escaleras`, `Balcon_Arco` (con cristales de platino, enmarca el portal), `Balcon_Pedestal` (del cofre) y `Balcon_Braseros`.

- [ ] **Step 1:** escribir el script y correrlo en Blender: `blender -b --python tools/blender-boveda-aurea.py -- assets/models render export`. Se espera que imprima `BOV total <= 20000` triángulos, todas las piezas con `|centro.x| + medida.x/2 <= 61`, y `colores <= 128`.
- [ ] **Step 2:** sacar 3 vistas desde la cámara del jugador (inicio, mitad del recorrido y balcón) con la luz de los faroles. Mandárselas a ella. **Ella aprueba antes de seguir.**
- [ ] **Step 3: Commit** del script y los archivos de `assets/models`: `Bóveda Áurea: kit de Blender e imágenes aprobadas`.

### Task 3: Importar, armar kit y balcón, cambiar la sala de la meta

**Files:**
- Create: `tools/build-boveda.js`, basado en `tools/build-encantada.js`. Genera `tools/build-boveda.luau`.
- Modify: `src/shared/Config.luau`: Pozo 3 con `decorTemplate = "SalaBoveda"`.
- Modify: `src/tests/RoomDecor.spec.luau` y `src/tests/ParkourAurea.spec.luau` (las pruebas del kit).
- Place: `ServerStorage.KitBovedaAurea` y `ServerStorage.Modelos.SalaBoveda`.

**Interfaces:**
- Consumes: `Boveda_Lugares.json` y los ids de asset que da Open Cloud (ver la nota de memoria "Importar kits por Open Cloud").
- `SOLIDAS` en build-boveda:
  - `Balcon_Piso`: Box;
  - `Balcon_Baranda`: PreciseConvexDecomposition;
  - `Balcon_Escaleras`: Hull;
  - `Balcon_Arco`: PreciseConvexDecomposition;
  - `Balcon_Pedestal`: Box.

- [ ] **Step 1: Escribir las pruebas que fallan** en `ParkourAurea.spec`. Se basan en las de `ParkourEncantada.spec`, con `Aur_*` y `Balcon_*`:
  - `"el kit calza: piezas en su lugar, cajas invisibles que siguen chocando"`;
  - `"nada del kit choca, se toca ni se detecta; solo la barrera del inicio choca"`;
  - `"pocas luces y partículas, sin neón; los efectos quedan dentro de la sala"`: los mismos límites que Encantada;
  - `"el kit queda dentro del espacio del pozo"`: cada pieza en X ≤ 61 y bajo `roof + WALL`;
  - `"el balcón: arco sobre el portal, pedestal del cofre, baranda y escaleras que chocan"`;
  - `"se llega al portal y al cofre sin chocar con el balcón"`;
  - `"el place tiene KitBovedaAurea y calza con el recorrido del Pozo 3"`: no se salta si falta el kit, igual que la de KitVia.

  En RoomDecor.spec, la plantilla del Pozo 3 pasa a ser `"SalaBoveda"`.
- [ ] **Step 2:** correr en Play. Las pruebas nuevas deben fallar porque todavía no hay kit.
- [ ] **Step 3:** subir el FBX y las 3 texturas por Open Cloud y traer el modelo con `insert_asset` como `KitBovedaAurea_Importado`. Correr `node tools/build-boveda.js` y luego `build-boveda.luau` en Edit. Se espera que imprima `N piezas en KitBovedaAurea` y `M piezas en SalaBoveda`. Poner `CollisionFidelity` después de meter las piezas al place. Cambiar el `decorTemplate`, copiar al place y comparar hashes.
- [ ] **Step 4:** correr en Play. Se espera `TESTS FAILED 2/…`, con solo las 2 fallas de PlatformRoom.
- [ ] **Step 5: Commit:** `Bóveda Áurea: kit y balcón en el place, la meta del Pozo 3 usa SalaBoveda`.

### Task 4: Verificación en juego y cierre

- [ ] **Step 1:** en Play, con el modo prueba, mandar un bot del servidor con WalkSpeed 16 y JumpHeight 7,2 a hacer los 13 saltos. Debe terminar con "Finished".
- [ ] **Step 2:** sacar capturas en Play del inicio, del medio y del balcón, con el modelo de la caverna puesto en `ModelStreamingMode.Persistent` solo durante esa sesión. Mandárselas a ella.
- [ ] **Step 3:** actualizar el diseño técnico (estado, ids de asset, pruebas) y la memoria. Commit. Ella prueba en Studio y en el iPad, guarda, publica y guarda el `.rbxl`. Después se une la rama a `main` con la etiqueta de la fecha.
