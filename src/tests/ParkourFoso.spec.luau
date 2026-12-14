-- Foso del parkour del Pozo 1 (ver "Diseño técnico - Foso del parkour del Pozo 1").
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local PitLayout = require(Shared.PitLayout)
local PitService = require(ServerScriptService.Server.PitService)

local SLOT = 15
local P = Config.Parkour

local function parkourOf(): Instance?
	local root = workspace:FindFirstChild("Pits")
	local folder = root and root:FindFirstChild("Slot_" .. SLOT)
	return folder and folder:FindFirstChild("Parkour")
end

-- Arma el Pozo `pit` en el espacio de prueba, corre fn(parkour) y borra el espacio.
local function withPit(pit: number, fn: (Instance) -> ())
	PitService.clear(SLOT)
	PitService.build(SLOT, 1, pit, 1, 1, nil)
	local ok, err = pcall(fn, parkourOf() :: Instance)
	PitService.clear(SLOT)
	if not ok then
		error(err, 0)
	end
end

local function floorTop(parkour: Instance): number
	local floor = parkour:FindFirstChild("SueloCaida", true) :: BasePart
	return floor.Position.Y + floor.Size.Y / 2
end

return {
	["solo el Pozo 1 tiene el tema Foso"] = function(t)
		t.eq(Config.Pits[1].parkourTheme, "Foso")
		t.eq(Config.Pits[2].parkourTheme, nil)
	end,
	["el foso del Pozo 1 baja 60 más y el del Pozo 2 queda igual"] = function(t)
		local base = PitLayout.courseOrigin(SLOT).Y - P.StartDrop - P.KillDepth - 4
		withPit(1, function(parkour)
			t.near(floorTop(parkour), base - 60, 0.01, "Pozo 1")
		end)
		withPit(2, function(parkour)
			t.near(floorTop(parkour), base, 0.01, "Pozo 2")
		end)
	end,
}
