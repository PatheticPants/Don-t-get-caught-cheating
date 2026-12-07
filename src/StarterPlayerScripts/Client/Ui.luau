--!nonstrict
-- Small helpers and the shared look of every interface in the game: cream paper, dark ink, bold colours.
local Ui = {}

Ui.Ink = Color3.fromHex("1E1F24")
Ui.Paper = Color3.fromHex("FBF8EE")
Ui.PaperDark = Color3.fromHex("E9E3D0")
Ui.Red = Color3.fromHex("D9483F")
Ui.Yellow = Color3.fromHex("F2C230")
Ui.Green = Color3.fromHex("3FA66B")
Ui.Blue = Color3.fromHex("3F7FD9")
Ui.Grey = Color3.fromHex("8C939C")
Ui.Graphite = Color3.fromHex("3A3D45")

Ui.Title = Enum.Font.FredokaOne
Ui.Bold = Enum.Font.GothamBold
Ui.Body = Enum.Font.GothamMedium
Ui.Hand = Enum.Font.PatrickHand

function Ui.new(class: string, props, children)
	local o = Instance.new(class)
	for k, v in props do
		if k ~= "Parent" then o[k] = v end
	end
	for _, c in children or {} do
		c.Parent = o
	end
	if props.Parent then o.Parent = props.Parent end
	return o
end

function Ui.corner(radius: number, scale: boolean?)
	return Ui.new("UICorner", { CornerRadius = if scale then UDim.new(radius, 0) else UDim.new(0, radius) })
end

function Ui.stroke(thickness: number, color: Color3?, transparency: number?)
	return Ui.new("UIStroke", { Thickness = thickness, Color = color or Ui.Ink, Transparency = transparency or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

function Ui.textStroke(thickness: number, color: Color3?)
	return Ui.new("UIStroke", { Thickness = thickness, Color = color or Ui.Ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual })
end

function Ui.label(props, children)
	local base = {
		BackgroundTransparency = 1, Font = Ui.Bold, TextColor3 = Ui.Ink, TextSize = 20, Text = "",
		TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
	}
	for k, v in props do base[k] = v end
	return Ui.new("TextLabel", base, children)
end

function Ui.button(props, children)
	local base = {
		BackgroundColor3 = Ui.Paper, Font = Ui.Bold, TextColor3 = Ui.Ink, TextSize = 20, Text = "",
		AutoButtonColor = true, BorderSizePixel = 0,
	}
	for k, v in props do base[k] = v end
	return Ui.new("TextButton", base, children)
end

function Ui.frame(props, children)
	local base = { BackgroundColor3 = Ui.Paper, BorderSizePixel = 0 }
	for k, v in props do base[k] = v end
	return Ui.new("Frame", base, children)
end

-- a SurfaceGui on the top face of a flat part (a sheet of paper, a phone screen)
function Ui.surface(part: BasePart, name: string, pixelsPerStud: number, parent: Instance)
	return Ui.new("SurfaceGui", {
		Name = name, Adornee = part, Face = Enum.NormalId.Top, ResetOnSpawn = false,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = pixelsPerStud,
		LightInfluence = 0, Brightness = 1, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = parent,
	})
end

function Ui.clock(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

return Ui
