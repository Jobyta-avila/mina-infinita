--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Remotes)

return {
	["uno más uno es dos"] = function(t)
		t.eq(1 + 1, 2)
	end,
	["existen los remotes del prestigio"] = function(t)
		t.truthy(Remotes.get("Prestige"):IsA("RemoteEvent"))
		t.truthy(Remotes.get("BuyPerk"):IsA("RemoteEvent"))
	end,
}
