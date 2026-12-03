local UiStyle = require(game:GetService("ReplicatedStorage").Shared.UiStyle)

return {
	["sin imagen el botón usa el color de respaldo"] = function(t)
		local b = UiStyle.button("Primary", "Comprar")
		t.truthy(b:IsA("ImageButton")); t.eq(b.Image, ""); t.truthy(b.BackgroundTransparency < 1)
		t.eq(b.BackgroundColor3, UiStyle.Fallback.Primary); t.eq(b.Texto.Text, "Comprar")
	end,
	["con imagen el botón usa la imagen estirada"] = function(t)
		local saved = UiStyle.Images.Primary
		UiStyle.Images.Primary = { id = "rbxassetid://1", slice = Rect.new(16, 16, 48, 48) }
		local b = UiStyle.button("Primary", "Comprar")
		UiStyle.Images.Primary = saved
		t.eq(b.Image, "rbxassetid://1"); t.eq(b.ScaleType, Enum.ScaleType.Slice)
		t.eq(b.SliceCenter, Rect.new(16, 16, 48, 48)); t.eq(b.BackgroundTransparency, 1); t.eq(b.Texto.Text, "Comprar")
	end,
	["cambiar de estado y de texto"] = function(t)
		local b = UiStyle.button("Primary", "Comprar $10")
		UiStyle.setKind(b, "Disabled"); UiStyle.setText(b, "Máximo")
		t.eq(b.BackgroundColor3, UiStyle.Fallback.Disabled); t.eq(b.Texto.Text, "Máximo")
	end,
	["candado de respaldo"] = function(t)
		local icon = UiStyle.lockIcon()
		t.truthy(icon:IsA("TextLabel")); t.eq((icon :: TextLabel).Text, "🔒")
	end,
}
