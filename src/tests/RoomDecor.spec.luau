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
	["el Pozo 1 usa la estación de la mina"] = function(t)
		local def = Config.Pits[1]
		t.eq(def.roomDecor, true)
		t.eq(RoomDecor.templateName(def), "SalaMina")
		t.eq(#(def.decorColors or {}), 2)
	end,
	["el Pozo 3 lleva el balcón de la Bóveda Áurea"] = function(t)
		local def = Config.Pits[3]
		t.eq(def.roomDecor, true)
		t.eq(def.decorTemplate, "SalaBoveda")
		t.eq(#(def.decorColors or {}), 2)
		t.eq(RoomDecor.templateName(def), "SalaBoveda")
		t.eq(RoomDecor.templateName(Config.Pits[2]), "SalaSantuario") -- la Geoda Encantada trae su santuario
	end,
	["el Pozo 4 lleva el balcón de la Calzada Volcánica"] = function(t)
		local def = Config.Pits[4]
		t.eq(def.roomDecor, true)
		t.eq(def.decorTemplate, "SalaCalzada")
		t.eq(#(def.decorColors or {}), 2)
		t.eq(RoomDecor.templateName(def), "SalaCalzada")
	end,
	["el Pozo 6 lleva el balcón del Templo Esmeralda"] = function(t)
		local def = Config.Pits[6]
		t.eq(def.roomDecor, true)
		t.eq(def.decorTemplate, "SalaTemplo")
		t.eq(#(def.decorColors or {}), 2)
		t.eq(RoomDecor.templateName(def), "SalaTemplo")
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
		t.eq(Config.Pits[5].roomDecor, nil)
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
		t.eq(RoomDecor.crystalColor(Config.Pits[5], 1), RoomDecor.DEFAULT_CRYSTAL)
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
		t.near(bright or 0, 0.6, 0.001)
		t.near(brightAfter or 0, 0.25, 0.001)
		t.eq(decorAfterClear, nil)
	end,
	["el cofre ya reclamado se arma sin destellos"] = function(t)
		PitService.build(SLOT, OWNER, 2, 1, 1, nil, true)
		local fx = chestFx()
		local on = fx and fx.Enabled
		PitService.clear(SLOT)
		t.eq(on, false)
	end,
	["el Pozo 5 no lleva decoración y el cofre queda en el suelo"] = function(t)
		PitService.build(SLOT, OWNER, 5, 1, 1)
		local decor = slotFolder():FindFirstChild("Decor")
		local base = PitService.chest(SLOT) :: BasePart
		local bottom = base.Position.Y - base.Size.Y / 2
		local fx = chestFx()
		PitService.clear(SLOT)
		t.eq(decor, nil)
		t.near(bottom, PitLayout.finishCenter(SLOT, 5).Y, 0.01)
		t.eq(fx, nil)
	end,
	["la estación del Pozo 1 calza con el cofre y el portal, y nada choca"] = function(t)
		PitService.build(SLOT, OWNER, 1, 1, 1)
		local decor = slotFolder():FindFirstChild("Decor") :: Instance
		local chestSpot = PitLayout.chestSpot(SLOT, 1, true)
		local portalSpot = PitLayout.portalSpot(SLOT, 1)
		local base = PitService.chest(SLOT) :: BasePart
		local bottom = base.Position.Y - base.Size.Y / 2
		local pedestal, ring = decor:FindFirstChild("Mina_Pedestal") :: BasePart?, decor:FindFirstChild("Mina_Aro") :: BasePart?
		local solid = {}
		for _, d in decor:GetDescendants() do
			if d:IsA("BasePart") and (d.CanCollide or d.CanTouch or d.CanQuery or not d.Anchored) then
				table.insert(solid, d.Name)
			end
		end
		PitService.clear(SLOT)
		t.truthy(pedestal and ring, "falta Modelos.SalaMina en el place")
		local under, around = pedestal :: BasePart, ring :: BasePart
		t.truthy(((under.Position - chestSpot) * Vector3.new(1, 0, 1)).Magnitude < 1.5, "la tarima no está bajo el cofre")
		t.near(bottom, under.Position.Y + under.Size.Y / 2, 0.1, "el cofre no apoya en la tarima")
		t.truthy(((around.Position - portalSpot) * Vector3.new(1, 0, 1)).Magnitude < 0.1, "el aro no rodea el portal")
		t.eq(#solid, 0, "chocan: " .. table.concat(solid, ", "))
	end,
	["en la meta, el pedestal va bajo el cofre, el arco sobre el portal, sin cajas ni barriles, y la puerta a la izquierda"] = function(t)
		PitService.build(SLOT, OWNER, 3, 1, 1)
		local decor = slotFolder():FindFirstChild("Decor") :: Instance
		local chestSpot = PitLayout.chestSpot(SLOT, 3, true)
		local portalSpot = PitLayout.portalSpot(SLOT, 3)
		local center = PitLayout.finishCenter(SLOT, 3)
		local function flat(a: Vector3, b: Vector3): number
			return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
		end
		local pedestal, frame, props = nil, nil, {}
		-- el balcón de la Bóveda Áurea (SalaBoveda): Balcon_Pedestal y Balcon_Arco; nada de la sala vieja
		for _, item in decor:GetChildren() do
			if item.Name == "Balcon_Pedestal" then
				pedestal = (item :: BasePart).Position
			elseif item.Name == "Balcon_Arco" then
				frame = (item :: BasePart).Position
			elseif item.Name:sub(1, 5) == "Sala_" then
				table.insert(props, (item :: any):GetPivot().Position)
			end
		end
		local base = PitService.chest(SLOT) :: BasePart
		local facing = base.CFrame.LookVector:Dot(((center - base.Position) * Vector3.new(1, 0, 1)).Unit)
		local door = slotFolder().Parkour.Reinicio.Position
		PitService.clear(SLOT)
		t.truthy(pedestal and flat(pedestal, chestSpot) < 1.5, "el pedestal no está bajo el cofre")
		t.truthy(frame and flat(frame, portalSpot) < 0.5, "el arco no está sobre el portal")
		t.eq(#props, 0, "quedan piezas de la sala vieja")
		-- Se llega desde -Z: la izquierda es +X, enfrente del cofre.
		t.truthy(door.X > center.X + 8, "la puerta no está a la izquierda")
		t.truthy(math.abs(door.Z - center.Z) < 1, "la puerta no está centrada en su borde")
		t.truthy(facing > 0.99, "el cofre no mira al centro")
		t.truthy(flat(door, chestSpot) > 6, "la puerta tapa el cofre")
		t.truthy(flat(door, portalSpot) > 6, "la puerta tapa el portal")
	end,
}
