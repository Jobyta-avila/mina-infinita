local server = game.ServerScriptService.Server
local Special = require(server.SpecialBlocks)
local Mining = require(server.MiningService)
local State = require(server.PlayerState)
local Pit = require(server.PitService)
local Memory = require(server.PitMemory)
local Vein = require(server.VeinService)
local Config = require(game.ReplicatedStorage.Shared.Config)
local slot = 12

local function fixture(fn)
	local s = State.new(999)
	s.slot, s.pit = slot, 1
	local mem = Memory.forPit(s.memory,1)
	Pit.build(slot,s.userId,1,1,1,mem)
	local folder = workspace.Pits.Slot_12.Blocks.Layer_1
	local ok, err = pcall(function()
		for _,part in folder:GetChildren() do
			if part:GetAttribute("Special") == "Bomb" then
				part:SetAttribute("HP",1)
				fn(s,part,mem,folder)
				return
			end
		end
		error("sin bomba")
	end)
	Pit.clear(slot)
	if not ok then error(err) end
end

return {
	["dos especiales estables por capa y un cristal por pozo"] = function(t)
		for pit=1,10 do
			local crystals = 0
			for layer=1,30 do
				local n = 0
				local copy = Special.layout(857,pit,layer)
				for index,kind in Special.layout(857,pit,layer) do
					t.eq(copy[index],kind)
					t.truthy(index>=1 and index<=36)
					n+=1
					if kind=="Crystal" then crystals+=1 end
				end
				t.eq(n,2)
			end
			t.eq(crystals,1)
		end
	end,
	["la bomba deja memoria, mantiene la veta inicial y suma una vez por bloque"] = function(t)
		fixture(function(s,b,mem,f)
			local r = {hits={}}
			t.eq(Mining.applyHit(s,b,100,r),"Broken")
			t.eq(#r.hits,8)
			t.eq(s.blocksMined,9)
			t.eq(s.fever.count,9)
			t.eq(s.backpack.used,9)
			t.eq(#f:GetChildren(),27)
			t.truthy(Vein.active(slot))
			Pit.build(slot,s.userId,1,1,1,mem)
			local layer = workspace.Pits.Slot_12.Blocks.Layer_1
			t.eq(#layer:GetChildren(),27)
			for _,p in layer:GetChildren() do t.truthy(p:GetAttribute("Special")~="Bomb") end
		end)
	end,
	["la onda x15 y la mochila llena detienen la cadena sin perder mineral"] = function(t)
		fixture(function(s,b,mem,f)
			s.backpack.used=s.backpack.capacity-3
			s.fever={pit=1,count=13,deadline=103}
			local r={hits={}}
			Mining.applyHit(s,b,100,r)
			t.eq(#r.hits,2)
			t.truthy(r.wave)
			t.eq(s.fever.count,16)
			t.truthy(s.fever.paused)
			t.eq(s.backpack.used,s.backpack.capacity)
			t.eq(#f:GetChildren(),33)
		end)
	end,
	["el área excluye dueño distinto, otra capa, especiales y veta"] = function(t)
		fixture(function(s,b)
			local targets=Special.targets(b,"Bomb",8)
			targets[1]:SetAttribute("Owner",0)
			targets[2]:SetAttribute("Layer",2)
			targets[3]:SetAttribute("Special","Gold")
			Vein.spawn(slot,targets[4],100)
			t.eq(#Special.targets(b,"Bomb",8),4)
			Mining.applyHit(s,b,100)
			t.eq(Vein.active(slot),targets[4])
			for i=1,4 do t.truthy(targets[i].Parent) end
		end)
	end,
	["el rayo avanza solo por bloques contiguos sin repetir"] = function(t)
		fixture(function(s,b)
			b:SetAttribute("Special","Bolt")
			local last=b.Position
			local r={hits={}}
			Mining.applyHit(s,b,100,r)
			t.truthy(#r.hits>0 and #r.hits<=Config.Special.ChainLength)
			for _,p in r.hits do
				t.near((last-p).Magnitude,Config.Pit.BlockSize,.01)
				last=p
			end
			t.eq(s.blocksMined,#r.hits+1)
		end)
	end,
	["premios, daño temporal y caducidad"] = function(t)
		fixture(function(s,b,mem,f)
			local r={hits={}}
			Special.reward(s,"Roca","Gold",100,r)
			t.eq(s.money,4)
			t.eq(s.roundEarned,4)
			Special.reward(s,"Roca","Crystal",100,r)
			t.eq(s.crystals,1)
			t.truthy(s.permDirty)
			Special.reward(s,"Roca","Mystery",100,r)
			t.truthy(r.reward=="Gold" or r.reward=="Rainbow")
			b:SetAttribute("Special","Rainbow")
			Mining.applyHit(s,b,100)
			t.eq(s.rainbowUntil,112)
			local parts=f:GetChildren()
			Mining.applyHit(s,parts[1],101)
			Mining.applyHit(s,parts[2],113)
			t.near(parts[1]:GetAttribute("HP"),10-State.power(s)*2,.01)
			t.near(parts[2]:GetAttribute("HP"),10-State.power(s),.01)
		end)
	end,
}
