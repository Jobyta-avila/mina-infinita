local Server = game:GetService("ServerScriptService").Server
local CollectionService = game:GetService("CollectionService")
local PortalService = require(Server.PortalService)
local PitService = require(Server.PitService)
local MiningService = require(Server.MiningService)
local PlayerState = require(Server.PlayerState)

local SLOT = 12
local OWNER = 999

local function fakePortal(owner, to)
	local p = Instance.new("Part")
	p:SetAttribute("Owner", owner)
	p:SetAttribute("PortalTo", to)
	return p
end

return {
	["el texto del portal según el desbloqueo"] = function(t)
		local s = PlayerState.new(OWNER)
		t.eq(PortalService.promptText(s, 2), "Abrir portal ($2,500)")
		s.unlockedPit = 2
		t.eq(PortalService.promptText(s, 2), "Ir a la Caverna Cristalina")
	end,
	["pagar el portal desbloquea el Pozo 2 una sola vez"] = function(t)
		local s = PlayerState.new(OWNER)
		s.money = 3000
		local portal = fakePortal(OWNER, 2)
		t.eq(PortalService.use(s, portal), "Unlocked")
		t.eq(s.money, 500)
		t.eq(s.unlockedPit, 2)
		t.eq(PortalService.use(s, portal), "Open")
		t.eq(s.money, 500)
	end,
	["sin dinero el portal no se abre"] = function(t)
		local s = PlayerState.new(OWNER)
		s.money = 2499
		t.eq(PortalService.use(s, fakePortal(OWNER, 2)), "NotEnoughMoney")
		t.eq(s.unlockedPit, 1)
		t.eq(s.money, 2499)
	end,
	["el portal de otro o uno raro se rechaza"] = function(t)
		local s = PlayerState.new(OWNER)
		s.money = 1e9
		t.eq(PortalService.use(s, fakePortal(123, 2)), "Rejected")
		t.eq(PortalService.use(s, fakePortal(OWNER, 3)), "Rejected")
		t.eq(PortalService.use(s, fakePortal(OWNER, "2")), "Rejected")
		t.eq(PortalService.use(s, Instance.new("Folder")), "Rejected")
		t.eq(PortalService.use(s, nil), "Rejected")
		t.eq(s.unlockedPit, 1)
		t.eq(s.money, 1e9)
	end,
	["romper la capa 30 del Pozo 1 abre el portal"] = function(t)
		PitService.build(SLOT, OWNER, 1, 30)
		local s = PlayerState.new(OWNER)
		s.slot = SLOT
		s.pit = 1
		local block = workspace.Pits["Slot_" .. SLOT].Blocks.Layer_30:FindFirstChildWhichIsA("BasePart")
		block:SetAttribute("HP", 1)
		local before = PitService.portal(SLOT)
		local result = MiningService.applyHit(s, block, 100)
		local portal = PitService.portal(SLOT)
		local text, tagged = portal and portal:GetAttribute("ActionText"), portal and CollectionService:HasTag(portal, "Portal")
		PitService.clear(SLOT)
		t.eq(before, nil)
		t.eq(result, "Broken")
		t.truthy(portal, "no apareció el portal")
		t.eq(text, "Abrir portal ($2,500)")
		t.eq(tagged, true)
		t.eq(PitService.portal(SLOT), nil, "el portal sigue tras limpiar")
	end,
	["al fondo del Pozo 2 no hay portal"] = function(t)
		PitService.build(SLOT, OWNER, 2, 30)
		local s = PlayerState.new(OWNER)
		s.slot = SLOT
		s.pit = 2
		s.tier = 2
		local block = workspace.Pits["Slot_" .. SLOT].Blocks.Layer_30:FindFirstChildWhichIsA("BasePart")
		block:SetAttribute("HP", 1)
		MiningService.applyHit(s, block, 100)
		local portal = PitService.portal(SLOT)
		PitService.clear(SLOT)
		t.eq(portal, nil)
	end,
}
