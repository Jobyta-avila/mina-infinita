local Server = game:GetService("ServerScriptService").Server
local Prompts = require(Server.Prompts)

return {
	["el portal y el cofre se activan de cerca"] = function(t)
		t.eq(Prompts.distanceFor("Portal"), 6)
		t.eq(Prompts.distanceFor("TreasureChest"), 6)
		t.eq(Prompts.distanceFor("SellPoint"), 10)
	end,
}
