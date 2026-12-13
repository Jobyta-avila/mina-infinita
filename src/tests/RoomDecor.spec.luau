-- Decoración de la sala del fondo (ver "Diseño técnico - Decoración sala del fondo").
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Server = game:GetService("ServerScriptService").Server
local PitService = require(Server.PitService)
local Config = require(ReplicatedStorage.Shared.Config)
local PitLayout = require(ReplicatedStorage.Shared.PitLayout)
local RoomDecor = require(ReplicatedStorage.Shared.RoomDecor)

local SLOT = 14
local OWNER = 998

local function slotFolder(): Instance
	return workspace.Pits["Slot_" .. SLOT]
end

local function chestFx(): (ParticleEmitter?, PointLight?)
	local base = PitService.chest(SLOT)
	local fx = base and base:FindFirstChild("Destellos", true)
	local light = base and base:FindFirstChild("LuzCofre", true)
	return fx :: ParticleEmitter?, light :: PointLight?
end

return {
	["el Pozo 1 usa la plantilla con marco del portal, en cobre y pátina"] = function(t)
		local def = Config.Pits[1]
		t.eq(def.roomDecor, true)
		t.eq(RoomDecor.templateName(def), "SalaDecor3")
		t.eq(#(def.decorColors or {}), 2)
	end,
	["el Pozo 3 lleva su propia plantilla con tonos cálidos"] = function(t)
		local def = Config.Pits[3]
		t.eq(def.roomDecor, true)
		t.eq(def.decorTemplate, "SalaDecor3")
		t.eq(#(def.decorColors or {}), 2)
		t.eq(RoomDecor.templateName(def), "SalaDecor3")
		t.eq(RoomDecor.templateName(Config.Pits[2]), "SalaDecor")
	end,
	["el Pozo 3 se arma con Decor y el cofre sobre el pedestal"] = function(t)
		PitService.build(SLOT, OWNER, 3, 1, 1)
		local decor = slotFolder():FindFirstChild("Decor")
		local base = PitService.chest(SLOT) :: BasePart
		local bottom = base.Position.Y - base.Size.Y / 2
		PitService.clear(SLOT)
		t.truthy(decor, "no hay Decor")
		t.near(bottom, PitLayout.finishCenter(SLOT, 3).Y + Config.Room.ChestPedestalHeight, 0.01)
	end,
	["el Pozo 2 lleva decoración con dos colores"] = function(t)
		t.eq(Config.Pits[2].roomDecor, true)
		t.eq(#(Config.Pits[2].decorColors or {}), 2)
		t.eq(Config.Pits[4].roomDecor, nil)
	end,
	["el cofre elevado queda a la altura del pedestal"] = function(t)
		local floor = PitLayout.finishCenter(1, 1).Y
		t.near(PitLayout.chestSpot(1, 1, true).Y, floor + Config.Room.ChestPedestalHeight, 0.001)
		t.near(PitLayout.chestSpot(1, 1).Y, floor, 0.001)
		t.near(PitLayout.chestSpot(1, 1, true).Z, PitLayout.chestSpot(1, 1).Z, 0.001)
	end,
	["los cristales alternan los dos colores del pozo"] = function(t)
		local def = Config.Pits[2]
		local colors = def.decorColors :: { Color3 }
		t.eq(RoomDecor.crystalColor(def, 1), colors[1])
		t.eq(RoomDecor.crystalColor(def, 2), colors[2])
		t.eq(RoomDecor.crystalColor(def, 3), colors[1])
		t.eq(RoomDecor.crystalColor(Config.Pits[4], 1), RoomDecor.DEFAULT_CRYSTAL)
	end,
	["el Pozo 2 se arma con Decor, cofre en el pedestal y destellos"] = function(t)
		PitService.build(SLOT, OWNER, 2, 1, 1)
		local decor = slotFolder():FindFirstChild("Decor")
		local base = PitService.chest(SLOT) :: BasePart
		local bottom = base.Position.Y - base.Size.Y / 2
		local fx, light = chestFx()
		local fxOn = fx and fx.Enabled
		local bright = light and light.Brightness
		PitService.markChestOpen(SLOT)
		local fxAfter = fx and fx.Enabled
		local brightAfter = light and light.Brightness
		PitService.clear(SLOT)
		local decorAfterClear = slotFolder():FindFirstChild("Decor")
		t.truthy(decor, "no hay Decor")
		t.near(bottom, PitLayout.finishCenter(SLOT, 2).Y + Config.Room.ChestPedestalHeight, 0.01, "cofre sobre el pedestal")
		t.eq(fxOn, true)
		t.eq(fxAfter, false)
		t.near(bright or 0, 1.2, 0.001)
		t.near(brightAfter or 0, 0.4, 0.001)
		t.eq(decorAfterClear, nil)
	end,
	["el cofre ya reclamado se arma sin destellos"] = function(t)
		PitService.build(SLOT, OWNER, 2, 1, 1, nil, true)
		local fx = chestFx()
		local on = fx and fx.Enabled
		PitService.clear(SLOT)
		t.eq(on, false)
	end,
	["el Pozo 4 no lleva decoración y el cofre queda en el suelo"] = function(t)
		PitService.build(SLOT, OWNER, 4, 1, 1)
		local decor = slotFolder():FindFirstChild("Decor")
		local base = PitService.chest(SLOT) :: BasePart
		local bottom = base.Position.Y - base.Size.Y / 2
		local fx = chestFx()
		PitService.clear(SLOT)
		t.eq(decor, nil)
		t.near(bottom, PitLayout.finishCenter(SLOT, 4).Y, 0.01)
		t.eq(fx, nil)
	end,
	["en la meta, el pedestal va bajo el cofre, el marco bajo el portal, sin cajas ni barriles, y la puerta a la izquierda"] = function(t)
		PitService.build(SLOT, OWNER, 1, 1, 1)
		local decor = slotFolder():FindFirstChild("Decor") :: Instance
		local chestSpot = PitLayout.chestSpot(SLOT, 1, true)
		local portalSpot = PitLayout.portalSpot(SLOT, 1)
		local center = PitLayout.finishCenter(SLOT, 1)
		local function flat(a: Vector3, b: Vector3): number
			return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
		end
		local pedestal, frame, props = nil, nil, {}
		for _, item in decor:GetChildren() do
			if item:IsA("Model") then
				if item.Name == "Sala_ChestPedestal" then
					pedestal = item:GetPivot().Position
				elseif item.Name == "Sala_PortalFrame" then
					frame = item:GetPivot().Position
				elseif item.Name == "Sala_Crate" or item.Name == "Sala_Barrel" or item.Name == "Sala_FloorLantern" or item.Name == "Sala_OldPickaxe" then
					table.insert(props, item:GetPivot().Position)
				end
			end
		end
		local base = PitService.chest(SLOT) :: BasePart
		local facing = base.CFrame.LookVector:Dot(((center - base.Position) * Vector3.new(1, 0, 1)).Unit)
		local door = slotFolder().Parkour.Reinicio.Position
		PitService.clear(SLOT)
		t.truthy(pedestal and flat(pedestal, chestSpot) < 1.5, "el pedestal no está bajo el cofre")
		t.truthy(frame and flat(frame, portalSpot) < 0.5, "el marco no está bajo el portal")
		t.eq(#props, 0, "quedan cajas, barriles, farol o pico viejo")
		-- Se llega desde -Z: la izquierda es +X, enfrente del cofre.
		t.truthy(door.X > center.X + 8, "la puerta no está a la izquierda")
		t.truthy(math.abs(door.Z - center.Z) < 1, "la puerta no está centrada en su borde")
		t.truthy(facing > 0.99, "el cofre no mira al centro")
		t.truthy(flat(door, chestSpot) > 6, "la puerta tapa el cofre")
		t.truthy(flat(door, portalSpot) > 6, "la puerta tapa el portal")
	end,
}
