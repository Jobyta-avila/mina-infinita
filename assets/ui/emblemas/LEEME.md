# Emblemas de Roblox (primeros 5)

Imágenes de 512 × 512 con fondo transparente, hechas con `tools/blender-emblemas.py` y los modelos del juego.
`Vista.png` es solo para verlas juntas: no se sube.

Los 5 se crearon el 2026-12-23 y ya están conectados. Los pasos quedan para los siguientes.

## Crear cada emblema (gratis: hasta 5 al día por juego)

1. Entra a https://create.roblox.com/dashboard/creations con la cuenta dueña del juego.
2. Pasa el mouse sobre la miniatura del juego, pulsa **⋯** y elige **Create Badge**.
3. **Upload Image**: la imagen de la tabla. Copia el nombre y la descripción. Deja **Badge is Enabled** activado.
4. Pulsa **Create Badge** solo si dice que es gratis. Si pide 100 Robux, ya se usaron los 5 del día: espera al siguiente.
5. Repite en este orden, que es el que verán los jugadores.

| Imagen | Nombre | Descripción | Badge ID |
|---|---|---|---|
| `Inicio_Entrar.png` | ¡Comienza la aventura! | Entra a la mina infinita por primera vez. | 2653866401067316 |
| `Inicio_Mina.png` | Hacia las profundidades | Baja a tu primer pozo. | 3530672844945195 |
| `Inicio_Mineral.png` | El primer golpe | Rompe un bloque y saca tu primer mineral. | 4422815112175024 |
| `Inicio_Venta.png` | Mi primera fortuna | Vende tus minerales por primera vez. | 32176857060861 |
| `Inicio_Mejora.png` | ¡Más poder! | Compra tu primera mejora. | 192649880360171 |

## Conectarlos con el juego

Cada emblema tiene un número (Badge ID; está en su enlace y en **Engagement ⟩ Badges**). Va en `badgeId`, en
`src/shared/AchievementConfig.luau`. Mientras sea 0, el jugador gana el emblema dentro del juego y Roblox se lo entrega la
primera vez que entre después de publicar con el número puesto.

En Studio nunca se entregan: hay que probarlo en el juego publicado.
