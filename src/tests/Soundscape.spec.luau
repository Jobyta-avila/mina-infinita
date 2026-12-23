local Shared = game:GetService("ReplicatedStorage").Shared
local Soundscape = require(Shared.Soundscape)

return {
	["el spawn y los pozos tienen listas distintas"] = function(t)
		local spawn, mina = Soundscape.playlistFor(0), Soundscape.playlistFor(1)
		t.truthy(spawn ~= mina, "misma lista en spawn y pozo")
		local ids = {}
		for _, track in spawn do
			ids[track.id] = true
		end
		for _, track in mina do
			t.truthy(not ids[track.id], "canción en ambas listas: " .. track.id)
		end
	end,
	["todos los pozos comparten la lista de la mina"] = function(t)
		t.eq(Soundscape.playlistFor(1), Soundscape.playlistFor(7))
		t.eq(Soundscape.playlistFor(1), Soundscape.playlistFor(10))
	end,
	["las listas tienen 4 y 5 canciones APM"] = function(t)
		t.eq(#Soundscape.playlistFor(0), 4, "spawn")
		t.eq(#Soundscape.playlistFor(1), 5, "mina")
		local expected = { [0] = "rbxassetid://9043255712", [1] = "rbxassetid://9042427120" }
		for pit, keep in expected do
			local seen, found = {}, false
			for _, track in Soundscape.playlistFor(pit) do
				t.truthy(string.sub(track.id, 1, 13) == "rbxassetid://", "id raro: " .. track.id)
				t.truthy(not seen[track.id], "repetida: " .. track.id)
				t.truthy(track.volume > 0 and track.volume <= 1, "volumen fuera de rango: " .. track.id)
				seen[track.id] = true
				found = found or track.id == keep
			end
			t.truthy(found, "falta la canción original de la zona " .. pit)
		end
	end,
	["nextTrack nunca repite la anterior"] = function(t)
		local list = Soundscape.playlistFor(1)
		local rng = Random.new(1)
		local seen, count = {}, 0
		local last: string? = nil
		for _ = 1, 200 do
			local track = Soundscape.nextTrack(list, last, rng)
			t.truthy(track.id ~= last, "se repitió " .. track.id)
			if not seen[track.id] then
				seen[track.id] = true
				count += 1
			end
			last = track.id
		end
		t.eq(count, #list, "no salieron todas")
	end,
	["nextTrack sin anterior o con una sola pista"] = function(t)
		local list = Soundscape.playlistFor(0)
		local first = Soundscape.nextTrack(list, nil, Random.new(2))
		t.truthy(table.find(list, first) ~= nil, "pista fuera de la lista")
		local one = { list[1] }
		t.eq(Soundscape.nextTrack(one, list[1].id, Random.new(3)), list[1])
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
	["la pelea del jefe tiene su propia música"] = function(t)
		local fight = Soundscape.Fight
		t.truthy(string.match(fight.id, "^rbxassetid://%d+$") ~= nil, "id raro")
		for _, pit in { 0, 1 } do
			for _, track in Soundscape.playlistFor(pit) do
				t.truthy(track.id ~= fight.id, "ya suena fuera de la pelea")
			end
		end
	end,
	["un pozo que no existe no tiene ambiente"] = function(t)
		t.eq(Soundscape.ambienceFor(99), nil)
	end,
}
