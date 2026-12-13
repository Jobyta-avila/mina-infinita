local Shared = game:GetService("ReplicatedStorage").Shared
local C = require(Shared.Celebrations)
local Config = require(Shared.Config)

return {
	["el prestigio es la celebración grande"] = function(t)
		local s = C.styleFor("Prestiged", 12)
		t.eq(s.size, "big")
		t.eq(s.glow, true)
		t.eq(s.sound, "rbxassetid://9045751375")
	end,
	["el pozo desbloqueado usa el color de su portal"] = function(t)
		t.eq(C.styleFor("PortalUnlocked", 3).color, Config.Pits[3].portalColor)
	end,
	["sin color de portal, el del mineral valioso"] = function(t)
		t.eq(C.styleFor("PortalUnlocked", 2).color, Config.Pits[2].ores[3].color)
	end,
	["el monumento es mediano y con brillo"] = function(t)
		local s = C.styleFor("MonumentDone", 1)
		t.eq(s.size, "medium")
		t.eq(s.glow, true)
	end,
	["el portal encontrado es chico y sin brillo"] = function(t)
		local s = C.styleFor("PortalFound", 2)
		t.eq(s.size, "small")
		t.eq(s.glow, false)
	end,
	["otros avisos o pozos que no existen no celebran"] = function(t)
		t.eq(C.styleFor("Sold", 10), nil)
		t.eq(C.styleFor("PortalUnlocked", 99), nil)
	end,
	["vencer un parkour por primera vez es mediano y con brillo, repetirlo no celebra"] = function(t)
		local s = C.styleFor("ParkourDone", 41230, { first = true }) :: any
		t.eq(s.size, "medium")
		t.eq(s.glow, true)
		t.eq(C.styleFor("ParkourDone", 39000, { first = false }), nil)
		t.eq(C.styleFor("ParkourDone", 39000), nil)
	end,
}
