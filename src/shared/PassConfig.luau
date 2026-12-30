--!strict
-- Pases de juego que no son skins (las skins van en CosmeticConfig).
-- gamePassId = 0 mientras el pase no exista en Roblox: ni se consulta ni se ofrece.
-- `price` es el precio de lista; el botón muestra el que Roblox le cobra a cada jugador.

export type Pass = { id: string, name: string, price: number, gamePassId: number }

local PassConfig = {}

PassConfig.VentaExpress = { id = "VentaExpress", name = "Venta Express", price = 149, gamePassId = 2135043116 } :: Pass

PassConfig.list = { PassConfig.VentaExpress } :: { Pass }

return PassConfig
