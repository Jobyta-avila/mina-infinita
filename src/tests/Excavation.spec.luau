local server = game.ServerScriptService.Server
local State = require(server.PlayerState)
local Dig = require(server.Excavation)
local Save = require(server.SaveService)
local Pit = require(server.PitService)
local Mine = require(server.MiningService)
local Special = require(server.SpecialBlocks)
local Goals = require(game.ReplicatedStorage.Shared.QuickGoals)
local function setup()
	local s=State.new(712)
	s.pit=1
	s.saveEnabled=true
	return s
end
local function dig(s,n,buried,special)
	return Dig.mined(s,Vector3.zero,"Roca",buried==true,n,special==true)
end

return {
	["primera misión, progreso previo y apertura sin cobro duplicado"] = function(t)
		local s=setup()
		dig(s,4,false,true)
		t.eq(s.money,0)
		t.eq(dig(s,1).coins,15)
		t.eq(s.quests.step,2)
		local p=dig(s,1,true)
		t.eq(p.completed,2)
		t.eq(s.quests.step,4)
		t.truthy(p.chest==10 or p.chest==16 or p.chest==24)
		t.eq(s.money,s.roundEarned)
		t.eq(dig(s,1,true).chest,nil)
		t.eq(s.quests.opened,1)
	end,
	["venta, mejora y combo cierran la introducción una sola vez"] = function(t)
		local s=setup()
		s.fever={count=12,pit=1,deadline=100}
		dig(s,9,false,true)
		dig(s,1,true)
		Dig.action(s,"sold")
		t.eq(s.quests.step,5)
		t.eq(Dig.action(s,"upgrade").crystals,1)
		t.eq(s.quests.step,Goals.RepeatFrom)
		t.eq(s.quests.mined,0)
		Dig.action(s,"upgrade")
		t.eq(s.crystals,1)
	end,
	["el cuarto cofre añade cristal sin cambiar tier ni cofre del fondo"] = function(t)
		local s=setup()
		for i=1,4 do
			dig(s,s.quests.need)
			t.eq(dig(s,1,true).gem,i==4)
			t.truthy(s.quests.need>=32 and s.quests.need<=48)
		end
		t.eq(s.crystals,1)
		t.eq(s.tier,1)
		t.eq(next(s.chestsClaimed),nil)
	end,
	["perfil anterior, datos inválidos y copia independiente"] = function(t)
		local s=setup()
		t.eq(Save.clean({}).quests.step,1)
		t.eq(Save.clean({quests={charge=-1,step=0}}).quests.charge,0)
		dig(s,5)
		local data=Save.snapshot(s)
		dig(s,1,true)
		t.eq(data.quests.step,2)
		t.eq(data.quests.charge,5)
		t.eq(Save.clean(data).quests.need,5)
	end,
	["sin premios antes de cargar"] = function(t)
		local s=setup()
		s.saveEnabled=false
		t.eq(dig(s,8),nil)
		t.eq(Dig.action(s,"sold"),nil)
		t.eq(s.money,0)
	end,
	["un solo objetivo protegido, con mochila llena no se abre"] = function(t)
		local s=setup()
		s.slot=12
		Pit.build(12,s.userId,1,1,1)
		local ok,err=pcall(function()
			local f=workspace.Pits.Slot_12.Blocks.Layer_1
			local bomb
			for _,p in f:GetChildren() do if p:GetAttribute("Special")=="Bomb" then bomb=p end end
			s.quests.charge=5
			local b=Dig.reveal(s,bomb.Position)
			t.truthy(b and b:HasTag("CofreEnterrado"))
			t.eq(b:GetAttribute("Special"),nil)
			t.eq(Dig.reveal(s,Vector3.zero),b)
			t.eq(table.find(Special.targets(bomb,"Bomb",8),b),nil)
			s.backpack.used=s.backpack.capacity
			t.eq(Mine.applyHit(s,b,100),"BackpackFull")
			t.truthy(b.Parent)
			s.backpack.used=0
			b:SetAttribute("HP",1)
			t.eq(Mine.applyHit(s,b,101),"Broken")
			t.truthy(dig(s,1,true).chest)
			t.eq(Dig.reveal(s,Vector3.zero),nil)
		end)
		Pit.clear(12)
		if not ok then error(err) end
	end,
}
