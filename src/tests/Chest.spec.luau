local Server = game:GetService("ServerScriptService").Server
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PitService = require(Server.PitService)
local PitLayout = require(ReplicatedStorage.Shared.PitLayout)
local PitAccent = require(ReplicatedStorage.Shared.PitAccent)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Config = require(ReplicatedStorage.Shared.Config)
local ChestService = require(Server.ChestService)
local PlayerState = require(Server.PlayerState)
local PrestigeService = require(Server.PrestigeService)

local SLOT = 14
local OWNER = 998

-- Pone (o quita, con nil) ServerStorage.Modelos.Prop_Chest mientras corre fn, y lo deja como estaba.
local function withChestTemplate(template, fn)
	local folder = ServerStorage:FindFirstChild("Modelos")
	local created = folder == nil
	if created then
		folder = Instance.new("Folder")
		folder.Name = "Modelos"
		folder.Parent = ServerStorage
	end
	local previous = folder:FindFirstChild("Prop_Chest")
	if previous then
		previous.Parent = nil
	end
	if template then
		template.Name = "Prop_Chest"
		template.Parent = folder
	end
	local ok, err = pcall(fn)
	if template then
		template:Destroy()
	end
	if previous then
		previous.Parent = folder
	end
	if created then
		folder:Destroy()
	end
	if not ok then
		error(err, 0)
	end
end

-- Arma el Pozo 1 y un jugador dentro de él; devuelve el estado, el cofre y una posición a 3 studs.
local function claimSetup()
	PitService.build(SLOT, OWNER, 1, 1, 1)
	local state = PlayerState.new(OWNER)
	state.pit = 1
	state.parkour[1] = 1000 -- ya venció el parkour de ese pozo
	local base = PitService.chest(SLOT) :: BasePart
	return state, base, base.Position + Vector3.new(0, 0, -3)
end

local function lid(): BasePart
	return workspace.Pits["Slot_" .. SLOT].Cofre.Tapa
end

return {
	["el Pozo 1 se arma con su cofre cerrado"] = function(t)
		withChestTemplate(nil, function()
			PitService.build(SLOT, OWNER, 1, 1, 1)
			local base = PitService.chest(SLOT)
			t.truthy(base, "no hay cofre")
			local spot = PitLayout.chestSpot(SLOT, 1, true) -- el Pozo 1 lleva decoración: cofre en el pedestal
			local tagged = CollectionService:HasTag(base, "TreasureChest")
			local owner, tier, pit, text = base:GetAttribute("Owner"), base:GetAttribute("ChestTier"), base:GetAttribute("Pit"), base:GetAttribute("ActionText")
			local bottom = base.Position.Y - base.Size.Y / 2
			local dx, dz = base.Position.X - spot.X, base.Position.Z - spot.Z
			PitService.clear(SLOT)
			t.eq(tagged, true)
			t.eq(owner, OWNER)
			t.eq(tier, 2)
			t.eq(pit, 1)
			t.eq(text, "Abrir cofre")
			t.near(bottom, spot.Y, 0.01, "base sobre el pedestal")
			t.near(dx, 0, 0.01)
			t.near(dz, 0, 0.01)
		end)
	end,
	["el Pozo 2 tiene cofre de tier 3"] = function(t)
		PitService.build(SLOT, OWNER, 2, 1, 1)
		local chest = PitService.chest(SLOT)
		local tier = chest and chest:GetAttribute("ChestTier")
		local pit = chest and chest:GetAttribute("Pit")
		PitService.clear(SLOT)
		t.truthy(chest, "no hay cofre")
		t.eq(tier, 3)
		t.eq(pit, 2)
	end,
	["el cofre del Pozo 2 da el tier 3 una vez por ronda"] = function(t)
		PitService.build(SLOT, OWNER, 2, 1, 1)
		local state = PlayerState.new(OWNER)
		state.pit = 2
		state.parkour[2] = 1000 -- ya venció el parkour de ese pozo
		state.tier = 2
		local base = PitService.chest(SLOT) :: BasePart
		local pos = base.Position + Vector3.new(0, 0, -3)
		local ok = ChestService.claim(state, base, pos)
		local tierAfter = state.tier
		state.tier = 2
		local again, why = ChestService.claim(state, base, pos)
		PitService.clear(SLOT)
		t.eq(ok, true)
		t.eq(tierAfter, 3)
		t.eq(again, false)
		t.eq(why, "AlreadyClaimed")
	end,
	["el Pozo 3 tiene cofre de tier 4"] = function(t)
		PitService.build(SLOT, OWNER, 3, 1, 1)
		local chest = PitService.chest(SLOT)
		local tier = chest and chest:GetAttribute("ChestTier")
		local pit = chest and chest:GetAttribute("Pit")
		PitService.clear(SLOT)
		t.truthy(chest, "no hay cofre")
		t.eq(tier, 4)
		t.eq(pit, 3)
	end,
	["el cofre del Pozo 3 da el tier 4 una vez por ronda"] = function(t)
		PitService.build(SLOT, OWNER, 3, 1, 1)
		local state = PlayerState.new(OWNER)
		state.pit = 3
		state.parkour[3] = 1000 -- ya venció el parkour de ese pozo
		state.tier = 3
		local base = PitService.chest(SLOT) :: BasePart
		local pos = base.Position + Vector3.new(0, 0, -3)
		local ok = ChestService.claim(state, base, pos)
		local tierAfter = state.tier
		state.tier = 3
		local again, why = ChestService.claim(state, base, pos)
		PitService.clear(SLOT)
		t.eq(ok, true)
		t.eq(tierAfter, 4)
		t.eq(again, false)
		t.eq(why, "AlreadyClaimed")
	end,
	["el Pozo 4 tiene cofre de tier 5"] = function(t)
		PitService.build(SLOT, OWNER, 4, 1, 1)
		local chest = PitService.chest(SLOT)
		local tier = chest and chest:GetAttribute("ChestTier")
		local pit = chest and chest:GetAttribute("Pit")
		PitService.clear(SLOT)
		t.truthy(chest, "no hay cofre")
		t.eq(tier, 5)
		t.eq(pit, 4)
	end,
	["el cofre del Pozo 4 da el tier 5 una vez por ronda"] = function(t)
		PitService.build(SLOT, OWNER, 4, 1, 1)
		local state = PlayerState.new(OWNER)
		state.pit = 4
		state.parkour[4] = 1000 -- ya venció el parkour de ese pozo
		state.tier = 4
		local base = PitService.chest(SLOT) :: BasePart
		local pos = base.Position + Vector3.new(0, 0, -3)
		local ok = ChestService.claim(state, base, pos)
		local tierAfter = state.tier
		state.tier = 4
		local again, why = ChestService.claim(state, base, pos)
		PitService.clear(SLOT)
		t.eq(ok, true)
		t.eq(tierAfter, 5)
		t.eq(again, false)
		t.eq(why, "AlreadyClaimed")
	end,
	["el Pozo 5 tiene cofre de tier 6"] = function(t)
		PitService.build(SLOT, OWNER, 5, 1, 1)
		local chest = PitService.chest(SLOT)
		local tier = chest and chest:GetAttribute("ChestTier")
		local pit = chest and chest:GetAttribute("Pit")
		PitService.clear(SLOT)
		t.truthy(chest, "no hay cofre")
		t.eq(tier, 6)
		t.eq(pit, 5)
	end,
	["el cofre del Pozo 5 da el tier 6 una vez por ronda"] = function(t)
		PitService.build(SLOT, OWNER, 5, 1, 1)
		local state = PlayerState.new(OWNER)
		state.pit = 5
		state.parkour[5] = 1000 -- ya venció el parkour de ese pozo
		state.tier = 5
		local base = PitService.chest(SLOT) :: BasePart
		local pos = base.Position + Vector3.new(0, 0, -3)
		local ok = ChestService.claim(state, base, pos)
		local tierAfter = state.tier
		state.tier = 5
		local again, why = ChestService.claim(state, base, pos)
		PitService.clear(SLOT)
		t.eq(ok, true)
		t.eq(tierAfter, 6)
		t.eq(again, false)
		t.eq(why, "AlreadyClaimed")
	end,
	["el Pozo 6 tiene cofre de tier 7"] = function(t)
		PitService.build(SLOT, OWNER, 6, 1, 1)
		local chest = PitService.chest(SLOT)
		local tier = chest and chest:GetAttribute("ChestTier")
		local pit = chest and chest:GetAttribute("Pit")
		PitService.clear(SLOT)
		t.truthy(chest, "no hay cofre")
		t.eq(tier, 7)
		t.eq(pit, 6)
	end,
	["el cofre del Pozo 6 da el tier 7 una vez por ronda"] = function(t)
		PitService.build(SLOT, OWNER, 6, 1, 1)
		local state = PlayerState.new(OWNER)
		state.pit = 6
		state.parkour[6] = 1000 -- ya venció el parkour de ese pozo
		state.tier = 6
		local base = PitService.chest(SLOT) :: BasePart
		local pos = base.Position + Vector3.new(0, 0, -3)
		local ok = ChestService.claim(state, base, pos)
		local tierAfter = state.tier
		state.tier = 6
		local again, why = ChestService.claim(state, base, pos)
		PitService.clear(SLOT)
		t.eq(ok, true)
		t.eq(tierAfter, 7)
		t.eq(again, false)
		t.eq(why, "AlreadyClaimed")
	end,
	["el Pozo 7 tiene cofre de tier 8"] = function(t)
		PitService.build(SLOT, OWNER, 7, 1, 1)
		local chest = PitService.chest(SLOT)
		local tier = chest and chest:GetAttribute("ChestTier")
		local pit = chest and chest:GetAttribute("Pit")
		PitService.clear(SLOT)
		t.truthy(chest, "no hay cofre")
		t.eq(tier, 8)
		t.eq(pit, 7)
	end,
	["el cofre del Pozo 7 da el tier 8 una vez por ronda"] = function(t)
		PitService.build(SLOT, OWNER, 7, 1, 1)
		local state = PlayerState.new(OWNER)
		state.pit = 7
		state.parkour[7] = 1000 -- ya venció el parkour de ese pozo
		state.tier = 7
		local base = PitService.chest(SLOT) :: BasePart
		local pos = base.Position + Vector3.new(0, 0, -3)
		local ok = ChestService.claim(state, base, pos)
		local tierAfter = state.tier
		state.tier = 7
		local again, why = ChestService.claim(state, base, pos)
		PitService.clear(SLOT)
		t.eq(ok, true)
		t.eq(tierAfter, 8)
		t.eq(again, false)
		t.eq(why, "AlreadyClaimed")
	end,
	["el Pozo 8 tiene cofre de tier 9"] = function(t)
		PitService.build(SLOT, OWNER, 8, 1, 1)
		local chest = PitService.chest(SLOT)
		local tier = chest and chest:GetAttribute("ChestTier")
		local pit = chest and chest:GetAttribute("Pit")
		PitService.clear(SLOT)
		t.truthy(chest, "no hay cofre")
		t.eq(tier, 9)
		t.eq(pit, 8)
	end,
	["el cofre del Pozo 8 da el tier 9 una vez por ronda"] = function(t)
		PitService.build(SLOT, OWNER, 8, 1, 1)
		local state = PlayerState.new(OWNER)
		state.pit = 8
		state.parkour[8] = 1000 -- ya venció el parkour de ese pozo
		state.tier = 8
		local base = PitService.chest(SLOT) :: BasePart
		local pos = base.Position + Vector3.new(0, 0, -3)
		local ok = ChestService.claim(state, base, pos)
		local tierAfter = state.tier
		state.tier = 8
		local again, why = ChestService.claim(state, base, pos)
		PitService.clear(SLOT)
		t.eq(ok, true)
		t.eq(tierAfter, 9)
		t.eq(again, false)
		t.eq(why, "AlreadyClaimed")
	end,
	["el Pozo 9 tiene cofre de tier 10"] = function(t)
		PitService.build(SLOT, OWNER, 9, 1, 1)
		local chest = PitService.chest(SLOT)
		local tier = chest and chest:GetAttribute("ChestTier")
		local pit = chest and chest:GetAttribute("Pit")
		PitService.clear(SLOT)
		t.truthy(chest, "no hay cofre")
		t.eq(tier, 10)
		t.eq(pit, 9)
	end,
	["el cofre del Pozo 9 da el tier 10 una vez por ronda"] = function(t)
		PitService.build(SLOT, OWNER, 9, 1, 1)
		local state = PlayerState.new(OWNER)
		state.pit = 9
		state.parkour[9] = 1000 -- ya venció el parkour de ese pozo
		state.tier = 9
		local base = PitService.chest(SLOT) :: BasePart
		local pos = base.Position + Vector3.new(0, 0, -3)
		local ok = ChestService.claim(state, base, pos)
		local tierAfter = state.tier
		state.tier = 9
		local again, why = ChestService.claim(state, base, pos)
		PitService.clear(SLOT)
		t.eq(ok, true)
		t.eq(tierAfter, 10)
		t.eq(again, false)
		t.eq(why, "AlreadyClaimed")
	end,
	["el Pozo 10 no tiene cofre"] = function(t)
		PitService.build(SLOT, OWNER, 10, 1, 1)
		local chest = PitService.chest(SLOT)
		PitService.clear(SLOT)
		t.eq(chest, nil)
	end,
	["con tier 4, el cofre del Pozo 1 avisa AlreadyHaveTier y no baja el tier"] = function(t)
		local state, base, pos = claimSetup()
		state.tier = 4
		local ok, why = ChestService.claim(state, base, pos)
		PitService.clear(SLOT)
		t.eq(ok, false)
		t.eq(why, "AlreadyHaveTier")
		t.eq(state.tier, 4)
	end,
	["con tier 3, el cofre del Pozo 1 avisa AlreadyHaveTier y no baja el tier"] = function(t)
		local state, base, pos = claimSetup()
		state.tier = 3
		local ok, why = ChestService.claim(state, base, pos)
		PitService.clear(SLOT)
		t.eq(ok, false)
		t.eq(why, "AlreadyHaveTier")
		t.eq(state.tier, 3)
	end,
	["limpiar el pozo borra el cofre"] = function(t)
		PitService.build(SLOT, OWNER, 1, 1, 1)
		PitService.clear(SLOT)
		t.eq(PitService.chest(SLOT), nil)
	end,
	["abrir el cofre levanta la tapa y cambia el texto"] = function(t)
		withChestTemplate(nil, function()
			PitService.build(SLOT, OWNER, 1, 1, 1)
			local base = PitService.chest(SLOT) :: BasePart
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "Prompt"
			prompt.ActionText = "Abrir cofre"
			prompt.Parent = base
			local before = lid().Position.Y
			PitService.markChestOpen(SLOT)
			local opened = lid().CFrame
			local attr, promptText = base:GetAttribute("ActionText"), prompt.ActionText
			PitService.markChestOpen(SLOT)
			local again = lid().CFrame
			PitService.clear(SLOT)
			t.truthy(opened.Position.Y > before, "la tapa no subió")
			t.eq(attr, "Cofre ya reclamado")
			t.eq(promptText, "Cofre ya reclamado")
			t.truthy(opened:FuzzyEq(again, 0.001), "giró otra vez")
		end)
	end,
	["armado con el cofre reclamado, aparece abierto"] = function(t)
		withChestTemplate(nil, function()
			PitService.build(SLOT, OWNER, 1, 1, 1, nil, true)
			local base = PitService.chest(SLOT) :: BasePart
			local text = base:GetAttribute("ActionText")
			local raised = lid().Position.Y > base.Position.Y + base.Size.Y / 2 + lid().Size.Y / 2 + 0.1
			PitService.clear(SLOT)
			t.eq(text, "Cofre ya reclamado")
			t.truthy(raised, "la tapa sigue cerrada")
		end)
	end,
	["si hay modelo de cofre, se usa"] = function(t)
		local model = Instance.new("Model")
		local base = Instance.new("Part")
		base.Name = "Base"
		base.Size = Vector3.new(4, 2, 3)
		base.Parent = model
		local tapa = Instance.new("Part")
		tapa.Name = "Tapa"
		tapa.Size = Vector3.new(4, 1, 3)
		tapa.Position = Vector3.new(0, 1.5, 0)
		tapa.Parent = model
		model.PrimaryPart = base
		withChestTemplate(model, function()
			PitService.build(SLOT, OWNER, 1, 1, 1)
			local placed = PitService.chest(SLOT) :: BasePart
			local cofre = placed.Parent
			local size = placed.Size
			local hasLid = cofre and cofre:FindFirstChild("Tapa") ~= nil
			local bottom = placed.Position.Y - placed.Size.Y / 2
			local tagged = CollectionService:HasTag(placed, "TreasureChest")
			PitService.clear(SLOT)
			t.eq(size, Vector3.new(4, 2, 3), "no es el modelo")
			t.truthy(hasLid, "falta la tapa")
			t.truthy(tagged)
			t.near(bottom, PitLayout.chestSpot(SLOT, 1, true).Y, 0.01, "base sobre el pedestal")
		end)
	end,
	["la gema toma el color del pozo y el cofre guarda su pico, invisible"] = function(t)
		local models = ServerStorage:FindFirstChild("Modelos")
		local pick = models and models:FindFirstChild("PicoTier2")
		local model = Instance.new("Model")
		for _, name in { "Base", "Tapa", "Gema" } do
			local part = Instance.new("Part")
			part.Name = name
			part.Parent = model
		end
		withChestTemplate(model, function()
			PitService.build(SLOT, OWNER, 1, 1, 1)
			local cofre = (PitService.chest(SLOT) :: BasePart).Parent :: Instance
			local gem = cofre:FindFirstChild("Gema") :: BasePart
			local prize = cofre:FindFirstChild("PicoPremio") :: BasePart?
			local color = gem.Color
			local clear, solid = prize and prize.Transparency, prize and prize.CanCollide
			PitService.clear(SLOT)
			t.eq(color, PitAccent.gem(1))
			t.eq(prize ~= nil, pick ~= nil, "pico guardado")
			if prize then
				t.eq(clear, 1)
				t.eq(solid, false)
			end
		end)
	end,
	["reclamado de entrada, no guarda pico; sin gema, se arma igual"] = function(t)
		withChestTemplate(nil, function()
			PitService.build(SLOT, OWNER, 1, 1, 1, nil, true)
			local cofre = (PitService.chest(SLOT) :: BasePart).Parent :: Instance
			local prize, gem = cofre:FindFirstChild("PicoPremio"), cofre:FindFirstChild("Gema")
			PitService.clear(SLOT)
			t.eq(prize, nil)
			t.eq(gem, nil)
		end)
	end,
	["abrir el cofre da el Pico de hierro"] = function(t)
		local state, base, pos = claimSetup()
		local ok, why = ChestService.claim(state, base, pos)
		PitService.clear(SLOT)
		t.eq(ok, true)
		t.eq(why, nil)
		t.eq(state.tier, 2)
		t.eq(state.chestsClaimed[1], true)
	end,
	["cruzar el portal sin abrir el cofre da su pico y lo deja reclamado"] = function(t)
		local state = PlayerState.new(OWNER)
		t.eq(ChestService.collectAtPortal(state, 1), 2)
		t.eq(state.tier, 2)
		t.eq(state.chestsClaimed[1], true)
		t.eq(ChestService.collectAtPortal(state, 1), nil, "la segunda vez no da nada")
		t.eq(state.tier, 2)
	end,
	["cruzar el portal con el cofre ya abierto no cambia nada"] = function(t)
		local state, base, pos = claimSetup()
		ChestService.claim(state, base, pos)
		local tier = ChestService.collectAtPortal(state, 1)
		PitService.clear(SLOT)
		t.eq(tier, nil)
		t.eq(state.tier, 2)
	end,
	["el portal nunca baja un pico mejor ni gasta ese cofre"] = function(t)
		local state = PlayerState.new(OWNER)
		state.tier = 5
		t.eq(ChestService.collectAtPortal(state, 1), nil)
		t.eq(state.tier, 5)
		t.eq(state.chestsClaimed[1], nil)
	end,
	["en cada pozo con portal, cruzarlo deja el pico que pide el siguiente"] = function(t)
		for pit, def in Config.Pits do
			local to = def.portalTo
			if to and Formulas.pitAvailable(to) then
				local state = PlayerState.new(OWNER)
				state.tier = def.minTier
				ChestService.collectAtPortal(state, pit)
				t.truthy(Formulas.canExtract(state.tier, to), "Pozo " .. to)
			end
		end
	end,
	["un pozo sin cofre no da pico"] = function(t)
		local state = PlayerState.new(OWNER)
		t.eq(ChestService.collectAtPortal(state, 10), nil)
		t.eq(ChestService.collectAtPortal(state, 99), nil)
		t.eq(state.tier, 1)
	end,
	["el cofre se abre una sola vez por ronda"] = function(t)
		local state, base, pos = claimSetup()
		ChestService.claim(state, base, pos)
		state.tier = 1
		local ok, why = ChestService.claim(state, base, pos)
		PitService.clear(SLOT)
		t.eq(ok, false)
		t.eq(why, "AlreadyClaimed")
	end,
	["el cofre de otro jugador se rechaza"] = function(t)
		local state, base, pos = claimSetup()
		state.userId = OWNER + 1
		local ok, why = ChestService.claim(state, base, pos)
		PitService.clear(SLOT)
		t.eq(ok, false)
		t.eq(why, "Rejected")
		t.eq(state.tier, 1)
	end,
	["valores raros se rechazan"] = function(t)
		local state, _, pos = claimSetup()
		local bare = Instance.new("Part")
		local okNil, whyNil = ChestService.claim(state, nil, pos)
		local okStr, whyStr = ChestService.claim(state, "Cofre", pos)
		local okNum, whyNum = ChestService.claim(state, 5, pos)
		local okBare, whyBare = ChestService.claim(state, bare, pos)
		bare:Destroy()
		PitService.clear(SLOT)
		t.eq(okNil, false)
		t.eq(whyNil, "Rejected")
		t.eq(okStr, false)
		t.eq(whyStr, "Rejected")
		t.eq(okNum, false)
		t.eq(whyNum, "Rejected")
		t.eq(okBare, false)
		t.eq(whyBare, "Rejected")
	end,
	["un cofre de otro pozo se rechaza"] = function(t)
		local state, base, pos = claimSetup()
		state.pit = 2
		state.parkour[2] = 1000 -- ya venció el parkour de ese pozo
		local ok, why = ChestService.claim(state, base, pos)
		PitService.clear(SLOT)
		t.eq(ok, false)
		t.eq(why, "Rejected")
	end,
	["desde lejos no se abre"] = function(t)
		local state, base = claimSetup()
		local ok1, why1 = ChestService.claim(state, base, base.Position + Vector3.new(0, 0, -20))
		local ok2, why2 = ChestService.claim(state, base, nil)
		local claimed = state.chestsClaimed[1]
		PitService.clear(SLOT)
		t.eq(ok1, false)
		t.eq(why1, "TooFar")
		t.eq(ok2, false)
		t.eq(why2, "TooFar")
		t.eq(claimed, nil)
	end,
	["con el pico ya en la mano no se gasta el cofre"] = function(t)
		local state, base, pos = claimSetup()
		state.tier = 2
		local ok, why = ChestService.claim(state, base, pos)
		local claimed = state.chestsClaimed[1]
		PitService.clear(SLOT)
		t.eq(ok, false)
		t.eq(why, "AlreadyHaveTier")
		t.eq(claimed, nil)
	end,
	["después de prestigiar se puede abrir otra vez"] = function(t)
		local state, base, pos = claimSetup()
		local first = ChestService.claim(state, base, pos)
		state.slot = SLOT
		state.pit = nil
		state.unlockedPit = 2
		local gained = PrestigeService.prestige(state)
		PitService.build(SLOT, OWNER, 1, 1, 1)
		state.pit = 1
		state.parkour[1] = 1000 -- ya venció el parkour de ese pozo
		local rebuilt = PitService.chest(SLOT) :: BasePart
		local ok, why = ChestService.claim(state, rebuilt, rebuilt.Position + Vector3.new(0, 0, -3))
		PitService.clear(SLOT)
		t.eq(first, true)
		t.truthy(gained ~= nil, "no prestigió")
		t.eq(ok, true)
		t.eq(why, nil)
		t.eq(state.tier, 2)
	end,
	["el cofre pide el parkour"] = function(t)
		PitService.build(SLOT, OWNER, 2, 1, 1)
		local state = PlayerState.new(OWNER)
		state.pit = 2
		state.tier = 2
		local base = PitService.chest(SLOT) :: BasePart
		local ok, why = ChestService.claim(state, base, base.Position + Vector3.new(0, 0, -3))
		PitService.clear(SLOT)
		t.eq(ok, false)
		t.eq(why, "ParkourFirst")
		t.eq(state.tier, 2)
		t.eq(state.chestsClaimed[2], nil)
	end,
}
