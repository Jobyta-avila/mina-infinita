local UiStyle = require(game:GetService("ReplicatedStorage").Shared.UiStyle)

-- Ejecuta f con los ids de imagen vacíos (modo respaldo) o con el id dado, y los restaura.
local function withImage(kind: string, id: string, f: () -> ())
	local saved = UiStyle.Images[kind]
	UiStyle.Images[kind] = { id = id, slice = saved.slice }
	local ok, err = pcall(f)
	UiStyle.Images[kind] = saved
	assert(ok, err)
end

return {
	["todos los tipos tienen imagen con id y slice"] = function(t)
		for kind, img in UiStyle.Images do
			t.truthy(img.id:match("^rbxassetid://%d+$") ~= nil)
			t.truthy(UiStyle.Fallback[kind] ~= nil)
		end
		t.eq(UiStyle.LockIcon:match("^rbxassetid://%d+$") ~= nil, true)
		t.eq(UiStyle.CrystalIcon:match("^rbxassetid://%d+$") ~= nil, true)
	end,
	["sin imagen el botón usa el color de respaldo"] = function(t)
		withImage("Primary", "", function()
			local b = UiStyle.button("Primary", "Comprar")
			t.truthy(b:IsA("ImageButton")); t.eq(b.Image, ""); t.truthy(b.BackgroundTransparency < 1)
			t.eq(b.BackgroundColor3, UiStyle.Fallback.Primary); t.eq(b.Texto.Text, "Comprar")
			t.truthy(b:FindFirstChildOfClass("UICorner") ~= nil)
			t.eq(b.ScaleType, Enum.ScaleType.Stretch)
		end)
	end,
	["el botón de prestigio sin imagen es morado"] = function(t)
		withImage("Prestige", "", function()
			t.eq(UiStyle.button("Prestige", "Prestigiar").BackgroundColor3, Color3.fromRGB(140, 70, 200))
		end)
	end,
	["el botón max sin imagen es ámbar"] = function(t)
		withImage("Max", "", function()
			t.eq(UiStyle.button("Max", "Max ×3").BackgroundColor3, Color3.fromRGB(200, 140, 40))
		end)
	end,
	["con imagen el botón usa la imagen estirada"] = function(t)
		withImage("Primary", "rbxassetid://1", function()
			local b = UiStyle.button("Primary", "Comprar")
			t.eq(b.Image, "rbxassetid://1"); t.eq(b.ScaleType, Enum.ScaleType.Slice)
			t.eq(b.SliceCenter, UiStyle.Images.Primary.slice); t.eq(b.SliceScale, 0.5)
			t.eq(b.BackgroundTransparency, 1); t.eq(b.Texto.Text, "Comprar")
			t.eq(b:FindFirstChildOfClass("UICorner"), nil)
		end)
	end,
	["cambiar de estado y de texto"] = function(t)
		local b = UiStyle.button("Primary", "Comprar $10")
		UiStyle.setKind(b, "Disabled"); UiStyle.setText(b, "Máximo")
		t.eq(b.Image, UiStyle.Images.Disabled.id); t.eq(b.Texto.Text, "Máximo")
	end,
	["setKind a modo imagen quita la esquina y pone slice"] = function(t)
		local b
		withImage("Disabled", "", function()
			b = UiStyle.button("Disabled", "x")
			t.truthy(b:FindFirstChildOfClass("UICorner") ~= nil)
		end)
		UiStyle.setKind(b, "Primary")
		t.eq(b.Image, UiStyle.Images.Primary.id); t.eq(b.ScaleType, Enum.ScaleType.Slice)
		t.eq(b.SliceCenter, UiStyle.Images.Primary.slice); t.eq(b.SliceScale, 0.5)
		t.eq(b.BackgroundTransparency, 1); t.eq(b:FindFirstChildOfClass("UICorner"), nil)
	end,
	["cambios repetidos de imagen a respaldo y de vuelta"] = function(t)
		local b = UiStyle.button("Primary", "x")
		withImage("Disabled", "", function()
			for _ = 1, 3 do
				UiStyle.setKind(b, "Disabled")
				t.eq(b.Image, ""); t.eq(b.ScaleType, Enum.ScaleType.Stretch); t.eq(b.SliceScale, 1)
				t.eq(b.SliceCenter, Rect.new(0, 0, 0, 0)); t.eq(b.BackgroundColor3, UiStyle.Fallback.Disabled)
				t.eq(b.BackgroundTransparency, 0)
				local corners = 0
				for _, c in b:GetChildren() do
					if c:IsA("UICorner") then corners += 1 end
				end
				t.eq(corners, 1)
				UiStyle.setKind(b, "Primary")
				t.eq(b.ScaleType, Enum.ScaleType.Slice); t.eq(b.SliceScale, 0.5)
				t.eq(b:FindFirstChildOfClass("UICorner"), nil)
			end
		end)
	end,
	["image crea un panel con imagen y setKind lo cambia"] = function(t)
		local p = UiStyle.image("PanelHUD")
		t.truthy(p:IsA("ImageLabel")); t.eq(p.Image, UiStyle.Images.PanelHUD.id)
		UiStyle.setKind(p, "PanelHUDAlert")
		t.eq(p.Image, UiStyle.Images.PanelHUDAlert.id); t.eq(p.ScaleType, Enum.ScaleType.Slice)
	end,
	["candado con imagen usa Fit"] = function(t)
		local icon = UiStyle.lockIcon()
		t.truthy(icon:IsA("ImageLabel")); t.eq((icon :: ImageLabel).Image, UiStyle.LockIcon)
		t.eq((icon :: ImageLabel).ScaleType, Enum.ScaleType.Fit)
	end,
	["candado de respaldo"] = function(t)
		local saved = UiStyle.LockIcon
		UiStyle.LockIcon = ""
		local icon = UiStyle.lockIcon()
		UiStyle.LockIcon = saved
		t.truthy(icon:IsA("TextLabel")); t.eq((icon :: TextLabel).Text, "🔒")
	end,
	["el estilo del título sale de su pozo"] = function(t)
		t.eq(UiStyle.titleStyle("Title_P04"), "Bronce")
		t.eq(UiStyle.titleStyle("Title_P05"), "Gelido")
		t.eq(UiStyle.titleStyle("Title_P10"), "Dorado")
		t.eq(UiStyle.titleStyle("Title_Legend"), "Leyenda")
		t.eq(UiStyle.titleStyle("Nada"), nil)
	end,
	["la lista de reliquias del atributo se lee bien"] = function(t)
		local two = UiStyle.parseRelics("Relic_P01_1,Relic_P01_2")
		local n = 0
		for _ in two do
			n += 1
		end
		t.eq(n, 2)
		t.eq(two.Relic_P01_2, true)
		t.eq(next(UiStyle.parseRelics("")), nil)
		t.eq(next(UiStyle.parseRelics(nil)), nil)
		t.eq(next(UiStyle.parseRelics("Falsa,,Relic_P99_1")), nil)
	end,
	["el pulso va de 0 a 1 y se repite cada periodo"] = function(t)
		for i = 0, 40 do
			local v = UiStyle.pulse(i / 10, 2)
			t.truthy(v >= -1e-6 and v <= 1 + 1e-6, "pulso fuera de rango: " .. v)
		end
		t.near(UiStyle.pulse(0, 2), 0, 1e-6, "no arranca en 0")
		t.near(UiStyle.pulse(1, 2), 1, 1e-6, "a medio ciclo no está arriba")
		t.near(UiStyle.pulse(2.7, 2), UiStyle.pulse(0.7, 2), 1e-6, "no se repite")
	end,
	["los títulos usan Luckiest Guy con contorno y lo demás sigue en Fredoka One"] = function(t)
		local l = Instance.new("TextLabel")
		UiStyle.title(l, 3)
		local stroke = l:FindFirstChildOfClass("UIStroke")
		local font = l.Font
		local thickness = stroke and stroke.Thickness
		l:Destroy()
		t.eq(font, Enum.Font.LuckiestGuy)
		t.eq(thickness, 3)
		t.eq(UiStyle.Font, Enum.Font.FredokaOne)
	end,
	["los carteles flotantes de un lugar pasan a la letra de títulos"] = function(t)
		local place = Instance.new("Folder")
		local stand = Instance.new("Part")
		stand.Parent = place
		local sign = Instance.new("BillboardGui")
		sign.Parent = stand
		local label = Instance.new("TextLabel")
		label.Font = Enum.Font.GothamBlack
		label.Parent = sign
		local screen = Instance.new("SurfaceGui")
		screen.Parent = stand
		local row = Instance.new("TextLabel")
		row.Font = Enum.Font.FredokaOne
		row.Parent = screen
		UiStyle.titleSigns(place)
		local signFont, rowFont = label.Font, row.Font
		place:Destroy()
		t.eq(signFont, Enum.Font.LuckiestGuy)
		t.eq(rowFont, Enum.Font.FredokaOne, "las pantallas no son carteles")
	end,
}
