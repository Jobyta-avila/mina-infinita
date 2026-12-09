local Shared = game:GetService("ReplicatedStorage").Shared
local Soundscape = require(Shared.Soundscape)

return {
	["el spawn y los pozos tienen músicas distintas"] = function(t)
		t.truthy(Soundscape.musicFor(0) ~= Soundscape.musicFor(1), "misma música en spawn y pozo")
	end,
	["todos los pozos comparten la música de trabajo"] = function(t)
		t.eq(Soundscape.musicFor(1), Soundscape.musicFor(7))
		t.eq(Soundscape.musicFor(1), Soundscape.musicFor(10))
	end,
	["el spawn no tiene ambiente"] = function(t)
		t.eq(Soundscape.ambienceFor(0), nil)
	end,
	["cada pozo tiene su ambiente"] = function(t)
		for pit = 1, 10 do
			local a = Soundscape.ambienceFor(pit)
			t.truthy(a ~= nil and string.sub(a.id, 1, 13) == "rbxassetid://", "pozo sin ambiente: " .. pit)
		end
		t.truthy(Soundscape.ambienceFor(1).id ~= Soundscape.ambienceFor(4).id, "mina y volcán suenan igual")
	end,
	["un pozo que no existe no tiene ambiente"] = function(t)
		t.eq(Soundscape.ambienceFor(99), nil)
	end,
}
