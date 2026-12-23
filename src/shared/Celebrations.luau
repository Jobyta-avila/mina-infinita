--!strict
-- Cómo se celebra cada momento grande que avisa el servidor (Notify): color, tamaño, brillo y sonido.
-- Lógica pura; el efecto lo dibuja CelebrationEffects en el cliente.

local Config = require(script.Parent.Config)

export type Size = "small" | "medium" | "big"
export type Style = { color: Color3, size: Size, glow: boolean, sound: string, speed: number }

local Celebrations = {}

-- Biblioteca APM Music (licenciada por Roblox para cualquier juego).
local FANFARE = "rbxassetid://9045751375" -- 1812 Overture (sting b)
local JINGLE = "rbxassetid://1841391669" -- Wipsy La La Sting 3
local CHIME = "rbxassetid://8807960350" -- el del cofre

local CRYSTAL = Color3.fromRGB(200, 150, 255)
local GOLD = Color3.fromRGB(255, 210, 80)

-- Color de un pozo: el de su portal o, si no tiene, el de su mineral más valioso.
local function pitColor(pit: any): Color3?
	local def = if typeof(pit) == "number" then Config.Pits[pit] else nil
	if not def then
		return nil
	end
	if def.portalColor then
		return def.portalColor
	end
	local last = def.ores[#def.ores]
	return if last then last.color else nil
end

-- extra: el tercer valor del aviso (en ParkourDone, { first, best, bestMs }).
function Celebrations.styleFor(code: string, amount: any, extra: any?): Style?
	if code == "ParkourDone" then
		-- Solo la primera vez: abre el atajo. Repetirlo ya avisa con el tiempo.
		if typeof(extra) == "table" and extra.first == true then
			return { color = GOLD, size = "medium", glow = true, sound = JINGLE, speed = 1 }
		end
		return nil
	elseif code == "BossDone" then
		if typeof(extra) == "table" and extra.first == true then
			return { color = Color3.fromRGB(90, 200, 255), size = "big", glow = true, sound = FANFARE, speed = 1 }
		end
		return nil
	elseif code == "Prestiged" then
		return { color = CRYSTAL, size = "big", glow = true, sound = FANFARE, speed = 1 }
	elseif code == "MonumentDone" then
		return { color = GOLD, size = "medium", glow = true, sound = JINGLE, speed = 1 }
	elseif code == "PortalUnlocked" or code == "PortalFound" then
		local color = pitColor(amount)
		if not color then
			return nil
		end
		if code == "PortalUnlocked" then
			return { color = color, size = "medium", glow = true, sound = JINGLE, speed = 1 }
		end
		return { color = color, size = "small", glow = false, sound = CHIME, speed = 1.35 }
	end
	return nil
end

return Celebrations
