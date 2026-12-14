local Server = game:GetService("ServerScriptService").Server
local TitleService = require(Server.TitleService)
local PlayerState = require(Server.PlayerState)

-- Jugador falso: un Folder con un hijo "Character" que tiene cabeza (indexar por nombre da el hijo).
local function fakePlayer(): any
	local p = Instance.new("Folder")
	local character = Instance.new("Model")
	character.Name = "Character"
	local head = Instance.new("Part")
	head.Name = "Head"
	head.Parent = character
	character.Parent = p
	return p
end

return {
	["no se equipa lo que no se tiene"] = function(t)
		local s = PlayerState.new(1)
		for _, bad in { "Title_P03", 5, nil, "X" } :: { any } do
			t.eq(TitleService.equip(s, bad), false)
		end
		t.eq(TitleService.equip(s, nil), false)
		t.eq(s.equippedTitle, "")
	end,
	["se equipa y se quita"] = function(t)
		local s = PlayerState.new(1)
		s.titles.Title_P01 = true
		t.eq(TitleService.equip(s, "Title_P01"), true)
		t.eq(s.equippedTitle, "Title_P01")
		t.eq(s.permDirty, true)
		t.eq(TitleService.equip(s, ""), true)
		t.eq(s.equippedTitle, "")
	end,
	["apply escribe leaderstats y el billboard"] = function(t)
		local s = PlayerState.new(1)
		s.relics = { Relic_P01_1 = true, Relic_P01_2 = true, Relic_P01_3 = true, Relic_P01_4 = true }
		s.titles.Title_P01 = true
		s.equippedTitle = "Title_P01"
		local p = fakePlayer()
		TitleService.apply(p, s)
		t.eq(p.leaderstats["Título"].Value, "[Chatarrero]")
		local gui = p.Character.Head:FindFirstChild("Titulo")
		t.truthy(gui ~= nil, "sin billboard")
		t.eq(gui.StudsOffset, Vector3.new(0, 2.8, 0))
		t.eq(gui:FindFirstChildOfClass("TextLabel").Font, Enum.Font.LuckiestGuy, "letra de títulos")
		t.eq(p:GetAttribute("Title"), "Title_P01")
		t.eq(p:GetAttribute("RelicCount"), 4)
		t.truthy(string.find(p:GetAttribute("Relics"), "Relic_P01_4", 1, true) ~= nil, "lista de reliquias")
		-- Quitar el título borra el billboard y deja el valor vacío.
		s.equippedTitle = ""
		TitleService.apply(p, s)
		t.eq(p.leaderstats["Título"].Value, "")
		t.eq(p.Character.Head:FindFirstChild("Titulo"), nil)
		p:Destroy()
	end,
}
