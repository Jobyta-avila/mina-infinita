# Imágenes de la interfaz

Exportadas del archivo de Figma **"Mina Incremental · Botones"** (https://www.figma.com/design/8HE90oZ9Rylwa3aWhWj22N), página "Botones UI". Cada imagen es un componente de Figma.

Están dibujadas a **2×**: el PNG ya tiene el tamaño final en píxeles (se exportan a escala 1 desde Figma). No llevan texto; Roblox escribe el texto encima.

| Archivo | Uso (`UiStyle` Kind) | Tamaño (px) | `SliceCenter` |
| ------- | -------------------- | ----------- | ------------- |
| `Primary.png` | Botón principal (comprar, viajar) | 128 × 64 | `Rect.new(16, 16, 112, 48)` |
| `Disabled.png` | Botón sin dinero suficiente | 128 × 64 | `Rect.new(16, 16, 112, 48)` |
| `Bought.png` | Mejora ya comprada | 128 × 64 | `Rect.new(16, 16, 112, 48)` |
| `Close.png` | Botón cerrar (la X la pone Roblox) | 64 × 64 | `Rect.new(16, 16, 48, 48)` |
| `RowUnlocked.png` | Fila de pozo desbloqueado | 256 × 64 | `Rect.new(16, 16, 240, 48)` |
| `RowLocked.png` | Fila de pozo con candado | 256 × 64 | `Rect.new(16, 16, 240, 48)` |
| `RowSoon.png` | Fila "Próximamente" | 256 × 64 | `Rect.new(16, 16, 240, 48)` |
| `Candado.png` | Icono de candado (`UiStyle.LockIcon`) | 64 × 64 | — (no es 9-slice) |

## Assets nuevos de la UI (sección "Mina Incremental · UI Fase 1")

Mismo estilo y misma convención: arte a 2×, exportar a **1x** y sin texto. **Todavía no hay PNG de estos assets en la carpeta.** El MCP de Figma llegó al límite de llamadas del plan Starter antes de exportarlos. Hay que exportarlos desde Figma (componente → Export → PNG 1x, ya configurado) con estos nombres:

| Archivo | Uso | Tamaño (px) | `SliceCenter` |
| ------- | --- | ----------- | ------------- |
| `Cooldown.png` | Botón de teletransporte en espera (el "3s" lo escribe Roblox) | 128 × 64 | `Rect.new(16, 16, 112, 48)` |
| `PanelHUD.png` | Fondo de dinero, mochila y capa en el HUD | 128 × 64 | `Rect.new(16, 16, 112, 48)` |
| `PanelHUDAlert.png` | Panel del HUD en alerta (mochila llena) | 128 × 64 | `Rect.new(16, 16, 112, 48)` |
| `BarBg.png` | Fondo hundido de la barra de mochila | 128 × 32 | `Rect.new(12, 12, 116, 20)` |
| `BarFill.png` | Relleno normal de la barra (va dentro del fondo, 3 px de margen) | 64 × 26 | `Rect.new(10, 10, 54, 16)` |
| `BarFillFull.png` | Relleno con la mochila llena | 64 × 26 | `Rect.new(10, 10, 54, 16)` |
| `BannerWarning.png` | Aviso grande ("¡Mochila llena! Ve al Spawn a vender") | 256 × 64 | `Rect.new(16, 16, 240, 48)` |
| `ModalWindow.png` | Fondo de ventana (mejoras, teletransporte) | 128 × 128 | `Rect.new(24, 24, 104, 104)` |

El relleno de la barra no debe quedar más angosto que 20 px de imagen (10 px en pantalla con `SliceScale = 0.5`). Con 0 objetos, mejor ocultarlo.

## Cómo se usan en Roblox

- `ScaleType = Slice` y `SliceCenter` con el `Rect` de la tabla. Los 16 px de cada borde (esquinas redondeadas, bisel, brillo y remaches) no se estiran; solo se estira el centro, que es liso.
- Como están a 2×, conviene `SliceScale = 0.5` para que las esquinas se vean del tamaño pensado (16 px en pantalla).
- `Rect.new(minX, minY, maxX, maxY)`: son las coordenadas en píxeles de la zona central dentro del PNG.

## Volver a exportar

En Figma, seleccionar el componente → **Export → PNG, 1x** (ya está configurado así en cada componente). Guardar con el nombre de la tabla en esta carpeta.
