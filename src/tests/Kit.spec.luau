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
}
