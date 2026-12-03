local ServerStorage = game:GetService("ServerStorage")
local Server = game:GetService("ServerScriptService").Server
local Kit = require(Server.Kit)

return {
	["el pico de cada tier"] = function(t)
		local tool = Kit.make(2)
		t.truthy(tool:IsA("Tool"))
		t.eq(tool.Name, "Pico")
		t.eq(tool:GetAttribute("Tier"), 2)
		t.eq(tool.ToolTip, "Pico de hierro")
		t.truthy(tool:FindFirstChild("Handle"))
	end,
	["si hay modelo importado se usa como mango"] = function(t)
		local folder = ServerStorage:FindFirstChild("Modelos")
		local created = folder == nil
		if created then
			folder = Instance.new("Folder")
			folder.Name = "Modelos"
			folder.Parent = ServerStorage
		end
		local previous = folder:FindFirstChild("PicoTier1")
		if previous then
			previous.Parent = nil
		end
		local fake = Instance.new("Part")
		fake.Name = "PicoTier1"
		fake:SetAttribute("Marca", true)
		fake.Parent = folder
		local handle = Kit.make(1):FindFirstChild("Handle")
		fake:Destroy()
		if previous then
			previous.Parent = folder
		end
		if created then
			folder:Destroy()
		end
		t.truthy(handle and handle:GetAttribute("Marca"), "no usó el modelo")
		t.eq(handle.CanCollide, false)
	end,
	["el mango importado queda suelto y con el agarre de su tier"] = function(t)
		local folder = ServerStorage:FindFirstChild("Modelos")
		local created = folder == nil
		if created then
			folder = Instance.new("Folder")
			folder.Name = "Modelos"
			folder.Parent = ServerStorage
		end
		local saved = {}
		for _, tier in { 1, 2 } do
			local old = folder:FindFirstChild("PicoTier" .. tier)
			if old then
				old.Parent = nil
			end
			saved[tier] = old
			local fake = Instance.new("Part")
			fake.Name = "PicoTier" .. tier
			fake.Anchored = true
			fake.Parent = folder
		end
		local tool1 = Kit.make(1)
		local tool2 = Kit.make(2)
		local h1 = tool1:FindFirstChild("Handle")
		local h2 = tool2:FindFirstChild("Handle")
		local original1 = folder:FindFirstChild("PicoTier1")
		local originalAnchored = original1 and original1.Anchored
		local originalIsHandle = original1 == h1
		for _, tier in { 1, 2 } do
			local fake = folder:FindFirstChild("PicoTier" .. tier)
			if fake then
				fake:Destroy()
			end
			if saved[tier] then
				saved[tier].Parent = folder
			end
		end
		if created then
			folder:Destroy()
		end
		t.eq(h1.Anchored, false)
		t.eq(h2.Anchored, false)
		t.eq(h1.CanCollide, false)
		t.eq(h1.Massless, true)
		t.eq(tool1.GripPos, Vector3.new(0, -0.535, 0))
		t.eq(tool2.GripPos, Vector3.new(0, -0.61, 0))
		t.eq(originalIsHandle, false, "no se clonó")
		t.eq(originalAnchored, true, "se tocó el original de ServerStorage")
	end,
}
