local Server = game.ServerScriptService.Server
local State = require(Server.PlayerState)
local Save = require(Server.SaveService)
local Cosmetics = require(Server.CosmeticService)
local Rescue = require(Server.MoleRescue)
local Pit = require(Server.PitService)
local Mining = require(Server.MiningService)
local Special = require(Server.SpecialBlocks)
local Mole = require(game.ReplicatedStorage.Shared.MoleProgress)
local function data(raw)
	local store = {value=raw}
	function store:UpdateAsync(key,fn)
		local new = fn(self.value)
		if new then self.value=new end
		return self.value
	end
	return store
end
local function load(store)
	local s=State.new(712)
	assert(Save.loadInto(store,s,function() end))
	s.pit=1
	return s
end
local function mine(s,n,marked)
	return Rescue.mined(s,Vector3.zero,marked==true,n)
end
return {
	["perfil anterior incluso vacío conserva el topo sin repetir misión"] = function(t)
		for _,raw in {{},{blocksMined=700},{equippedPet=Mole.Id},{equippedPet="Pet_IceFox"}} do
			local s=load(data(raw))
			t.eq(Cosmetics.owned(s)[Mole.Id],true)
			t.eq(mine(s,10,true),false)
			t.eq(s.equippedPet,raw.equippedPet or "")
			t.eq(Save.snapshot(s).moleProgress,Mole.Done)
		end
	end,
	["partida nueva sin acceso anticipado ni avance por explosión tras el aviso"] = function(t)
		local store=data()
		local s=load(store)
		t.eq(s.moleProgress,0)
		t.eq(store.value.moleProgress,0)
		t.eq(Cosmetics.equip(s,"Pet",Mole.Id),false)
		mine(s,9)
		mine(s,6)
		mine(s,9)
		t.eq(s.moleProgress,10)
		t.eq(Cosmetics.owned(s)[Mole.Id],nil)
	end,
	["guardar a mitad, reanudar y no reequipar después de quitarla"] = function(t)
		local store=data()
		local s=load(store)
		mine(s,10)
		for i=1,2 do mine(s,1,true) end
		t.truthy(Save.save(store,s,nil,true))
		s=load(store)
		t.eq(s.moleProgress,12)
		t.eq(mine(s,1,true),false)
		t.eq(mine(s,1,true),true)
		t.eq(Cosmetics.worn(s).Pet,Mole.Id)
		t.eq(Cosmetics.equip(s,"Pet",""),true)
		t.truthy(Save.save(store,s,nil,true))
		s=load(store)
		t.eq(Cosmetics.owned(s)[Mole.Id],true)
		t.eq(mine(s,1,true),false)
		t.eq(s.equippedPet,"")
	end,
	["con otra mascota conserva la selección"] = function(t)
		local s=load(data())
		s.equippedPet="Pet_IceFox"
		mine(s,10)
		for i=1,4 do mine(s,1,true) end
		t.eq(s.equippedPet,"Pet_IceFox")
		t.eq(Cosmetics.owned(s)[Mole.Id],true)
	end,
	["cuatro rocas únicas excluyen cofre, veta, especiales y no bloquean al vender"] = function(t)
		local s=load(data())
		s.slot=12
		Pit.build(12,s.userId,1,1,1)
		local ok,err=pcall(function()
			local f=workspace.Pits.Slot_12.Blocks.Layer_1
			local bomb
			for _,p in f:GetChildren() do if p:GetAttribute("Special")=="Bomb" then bomb=p end end
			local near=Special.targets(bomb,"Bomb",8)
			near[1]:SetAttribute("Buried",true)
			near[2]:SetAttribute("VeinEnds",100)
			Rescue.mined(s,bomb.Position,false,10)
			Rescue.mark(s,bomb.Position)
			local marked={}
			for _,p in f:GetChildren() do
				if p:GetAttribute("MoleRock") then
					t.truthy(p:HasTag("RescateTopo"))
					t.truthy(not p:GetAttribute("Buried") and not p:GetAttribute("Special") and not p:GetAttribute("VeinEnds"))
					t.eq(table.find(Special.targets(bomb,"Bomb",8),p),nil)
					table.insert(marked,p)
				end
			end
			t.eq(#marked,4)
			s.backpack.used=s.backpack.capacity
			t.eq(Mining.applyHit(s,marked[1],100),"BackpackFull")
			t.eq(s.moleProgress,10)
			s.backpack.used=0
			for i,p in marked do
				local pos=p.Position
				p:SetAttribute("HP",1)
				t.eq(Mining.applyHit(s,p,100+i),"Broken")
				t.eq(Rescue.mined(s,pos,true,1),i==4)
			end
			t.eq(s.equippedPet,Mole.Id)
		end)
		Pit.clear(12)
		if not ok then error(err) end
	end,
}
