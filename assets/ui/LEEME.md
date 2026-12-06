# Imágenes de la interfaz

Exportadas del archivo de Figma **"Mina Incremental · Botones"** (https://www.figma.com/design/8HE90oZ9Rylwa3aWhWj22N), páginas "Botones UI" y "UI Fase 1", más la sección "UI Fase 2B" (con el botón Max). Cada imagen es un componente de Figma.

Están dibujadas a **2×**: el PNG ya tiene el tamaño final en píxeles (se exportan a escala 1 desde Figma). No llevan texto; Roblox escribe el texto encima.

Las 21 imágenes ya están en esta carpeta y subidas a Roblox. Los ids viven en `UiStyle.Images` (`src/shared/UiStyle.luau`).

| Archivo | Uso (`UiStyle` Kind) | Tamaño (px) | `SliceCenter` | `rbxassetid` |
| ------- | -------------------- | ----------- | ------------- | ------------ |
| `Primary.png` | Botón principal (comprar, viajar) | 128 × 64 | `Rect.new(16, 16, 112, 48)` | 114715823760011 |
| `Disabled.png` | Botón sin dinero suficiente | 128 × 64 | `Rect.new(16, 16, 112, 48)` | 131805929046004 |
| `Bought.png` | Mejora ya comprada | 128 × 64 | `Rect.new(16, 16, 112, 48)` | 96074354255548 |
| `Cooldown.png` | Botón de teletransporte en espera (el "3s" lo escribe Roblox) | 128 × 64 | `Rect.new(16, 16, 112, 48)` | 126558818060727 |
| `PanelHUD.png` | Fondo de dinero, mochila y capa en el HUD | 128 × 64 | `Rect.new(16, 16, 112, 48)` | 70584425402194 |
| `PanelHUDAlert.png` | Panel del HUD en alerta (mochila llena) | 128 × 64 | `Rect.new(16, 16, 112, 48)` | 103228795197493 |
| `Close.png` | Botón cerrar (la X la pone Roblox) | 64 × 64 | `Rect.new(16, 16, 48, 48)` | 129345998820562 |
| `RowUnlocked.png` | Fila de pozo desbloqueado | 256 × 64 | `Rect.new(16, 16, 240, 48)` | 136853230588138 |
| `RowLocked.png` | Fila de pozo con candado | 256 × 64 | `Rect.new(16, 16, 240, 48)` | 94543452549063 |
| `RowSoon.png` | Fila "Próximamente" | 256 × 64 | `Rect.new(16, 16, 240, 48)` | 129270054523248 |
| `BannerWarning.png` | Aviso grande ("¡Mochila llena! Ve al Spawn a vender") | 256 × 64 | `Rect.new(16, 16, 240, 48)` | 71076281452014 |
| `BarBg.png` | Fondo hundido de la barra de mochila | 128 × 32 | `Rect.new(12, 12, 116, 20)` | 119135925860179 |
| `BarFill.png` | Relleno normal de la barra (va dentro del fondo, 3 px de margen) | 64 × 26 | `Rect.new(10, 10, 54, 16)` | 86479652902611 |
| `BarFillFull.png` | Relleno con la mochila llena | 64 × 26 | `Rect.new(10, 10, 54, 16)` | 135544009650642 |
| `ModalWindow.png` | Fondo de ventana (mejoras, teletransporte) | 128 × 128 | `Rect.new(24, 24, 104, 104)` | 80554264672167 |
| `Candado.png` | Icono de candado (`UiStyle.LockIcon`), fondo transparente | 64 × 64 | — (no es 9-slice, `ScaleType.Fit`) | 100138150763979 |
| `Prestige.png` | Botón "Prestigiar" (morado, Fase 2B) | 128 × 64 | `Rect.new(16, 16, 112, 48)` | 89723055562535 |
| `Tab.png` | Pestaña sin seleccionar del panel de prestigio | 128 × 64 | `Rect.new(16, 16, 112, 48)` | 81099873148987 |
| `TabActive.png` | Pestaña seleccionada | 128 × 64 | `Rect.new(16, 16, 112, 48)` | 95544444474230 |
| `Cristal.png` | Icono de Cristal (`UiStyle.CrystalIcon`), fondo transparente | 64 × 64 | — (no es 9-slice, `ScaleType.Fit`) | 133017891753328 |
| `Max.png` | Botón "Max ×N" del menú de mejoras (ámbar) | 128 × 64 | `Rect.new(16, 16, 112, 48)` | 130310036546112 |

El relleno de la barra no debe quedar más angosto que 20 px de imagen (10 px en pantalla con `SliceScale = 0.5`). Con 0 objetos, mejor ocultarlo.

## Cómo se usan en Roblox

- `ScaleType = Slice` y `SliceCenter` con el `Rect` de la tabla. Los 16 px de cada borde (esquinas redondeadas, bisel, brillo y remaches) no se estiran; solo se estira el centro, que es liso.
- Como están a 2×, conviene `SliceScale = 0.5` para que las esquinas se vean del tamaño pensado (16 px en pantalla).
- `Rect.new(minX, minY, maxX, maxY)`: son las coordenadas en píxeles de la zona central dentro del PNG.

## Volver a exportar

En Figma, seleccionar el componente → **Export → PNG, 1x** (ya está configurado así en cada componente). Guardar con el nombre de la tabla en esta carpeta, subirlo a Roblox y actualizar el id en `UiStyle.Images`.
