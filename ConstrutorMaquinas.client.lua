--[[
================================================================================
 CONSTRUTOR DE MÁQUINAS  (LocalScript / script do CLIENTE)
--------------------------------------------------------------------------------
 Onde colocar:
   StarterPlayer > StarterPlayerScripts  (crie um LocalScript e cole tudo aqui)

 O que ele faz:
   - Cria 3 máquinas: Extrator de Carvão, Grinder e Depósito (cada uma com
     portas de ENTRADA (verde) e SAÍDA (vermelho) de canos).
   - Cria 4 canos: 4 vias (cruz), 3 vias (T), 2 vias (reto) e 1 via.
   - Menu lateral para selecionar qualquer modelo.
   - Colocação com handles nativos (as setas RGB) para mover.
   - R = girar 90°   |   Enter = confirmar   |   Delete/Esc = cancelar
   - Encaixe na grade (1 stud) ao soltar.
   - Ao confirmar um cano, ele gruda na porta de máquina mais próxima.
================================================================================
]]

local Players            = game:GetService("Players")
local UserInputService   = game:GetService("UserInputService")
local Workspace          = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Cores
local GRAY   = Color3.fromRGB(90, 95, 105)
local DARK   = Color3.fromRGB(55, 58, 66)
local YELLOW = Color3.fromRGB(240, 190, 60)
local RED    = Color3.fromRGB(200, 70, 60)
local BLUE   = Color3.fromRGB(70, 120, 200)
local PIPE   = Color3.fromRGB(150, 155, 165)

-- Cria uma Part padrão
local function makePart(props)
	local p = Instance.new("Part")
	p.Anchored    = true
	p.CanCollide  = true
	p.Material    = Enum.Material.Metal
	p.TopSurface  = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end

-- Adiciona uma porta (entrada/saída) de cano
local function addPort(model, parts, cf, kind)
	local isIn  = (kind == "in")
	local color = isIn and Color3.fromRGB(60, 255, 120) or Color3.fromRGB(255, 80, 80)

	local port = Instance.new("Part")
	port.Name       = isIn and "Entrada" or "Saida"
	port.Size       = Vector3.new(0.7, 0.7, 0.7)
	port.CFrame     = cf
	port.Color      = color
	port.Material   = Enum.Material.Neon
	port.Anchored   = true
	port.CanCollide = false
	port.Parent     = model

	local att = Instance.new("Attachment")
	att.Name   = "Conector"
	att.Parent = port

	table.insert(parts, port)
	return port
end

-- ============================ MODELOS =========================================

local function buildExtractor()
	local model = Instance.new("Model")
	model.Name = "ExtratorDeCarvao"
	local parts = {}
	local function add(p) p.Parent = model; table.insert(parts, p); return p end

	local root = add(makePart({
		Name = "Base", Size = Vector3.new(8, 1, 8),
		CFrame = CFrame.new(0, 0.5, 0), Color = GRAY,
	}))
	model.PrimaryPart = root

	add(makePart({ Name = "Corpo", Size = Vector3.new(6, 5, 6),
		CFrame = CFrame.new(0, 3.5, 0), Color = DARK }))
	add(makePart({ Name = "Torre", Size = Vector3.new(2, 6, 2),
		CFrame = CFrame.new(0, 9, 0), Color = YELLOW }))
	add(makePart({ Name = "Broca", Size = Vector3.new(0.8, 4, 0.8),
		CFrame = CFrame.new(0, 6.5, 0), Color = GRAY,
		Material = Enum.Material.DiamondPlate }))

	addPort(model, parts, CFrame.new(-4.4, 3, 0), "in")
	addPort(model, parts, CFrame.new( 4.4, 3, 0), "out")

	return model, parts, root
end

local function buildGrinder()
	local model = Instance.new("Model")
	model.Name = "Grinder"
	local parts = {}
	local function add(p) p.Parent = model; table.insert(parts, p); return p end

	local root = add(makePart({
		Name = "Base", Size = Vector3.new(8, 1, 6),
		CFrame = CFrame.new(0, 0.5, 0), Color = GRAY,
	}))
	model.PrimaryPart = root

	add(makePart({ Name = "Corpo", Size = Vector3.new(6, 4, 4),
		CFrame = CFrame.new(0, 3, 0), Color = RED }))
	add(makePart({ Name = "Triturador", Size = Vector3.new(4, 2, 4),
		CFrame = CFrame.new(0, 5.5, 0), Color = GRAY,
		Material = Enum.Material.DiamondPlate }))
	add(makePart({ Name = "Funil", Size = Vector3.new(5, 1, 5),
		CFrame = CFrame.new(0, 7, 0), Color = DARK }))

	addPort(model, parts, CFrame.new(-4.4, 2.5, 0), "in")
	addPort(model, parts, CFrame.new( 4.4, 2.5, 0), "out")

	return model, parts, root
end

local function buildDeposit()
	local model = Instance.new("Model")
	model.Name = "Deposito"
	local parts = {}
	local function add(p) p.Parent = model; table.insert(parts, p); return p end

	local root = add(makePart({
		Name = "Base", Size = Vector3.new(10, 1, 10),
		CFrame = CFrame.new(0, 0.5, 0), Color = GRAY,
	}))
	model.PrimaryPart = root

	-- Silo cilíndrico vertical
	add(makePart({
		Name = "Silo", Size = Vector3.new(10, 6, 6),
		CFrame = CFrame.new(0, 6, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = BLUE,
	}))
	add(makePart({ Name = "Tampa", Size = Vector3.new(6, 0.6, 6),
		CFrame = CFrame.new(0, 11.2, 0), Color = DARK }))

	addPort(model, parts, CFrame.new(-5.4, 3, 0), "in")
	addPort(model, parts, CFrame.new( 5.4, 3, 0), "out")

	return model, parts, root
end

-- Cano genérico a partir das direções dos braços
local function buildPipe(arms)
	local model = Instance.new("Model")
	model.Name = "Cano" .. #arms
	local parts = {}
	local function add(p) p.Parent = model; table.insert(parts, p); return p end

	local hub = add(makePart({
		Name = "Hub", Size = Vector3.new(1.4, 1.4, 1.4),
		CFrame = CFrame.new(), Color = PIPE,
	}))
	model.PrimaryPart = hub

	for i, dir in ipairs(arms) do
		local len = 4
		local center = dir * (len / 2)
		local size
		if dir.X ~= 0 then
			size = Vector3.new(len, 0.9, 0.9)
		elseif dir.Z ~= 0 then
			size = Vector3.new(0.9, 0.9, len)
		else
			size = Vector3.new(0.9, len, 0.9)
		end
		add(makePart({ Name = "Tubo", Size = size,
			CFrame = CFrame.new(center), Color = PIPE }))

		addPort(model, parts, CFrame.new(dir * (len + 0.4)),
			(i == 1) and "in" or "out")
	end

	return model, parts, hub
end

local Xp = Vector3.new( 1, 0, 0)
local Xn = Vector3.new(-1, 0, 0)
local Zp = Vector3.new( 0, 0,  1)
local Zn = Vector3.new( 0, 0, -1)

-- Lista de construtores exibida no menu
local BUILDERS = {
	{ id = "extrator", name = "Extrator de Carvão", isPipe = false, build = buildExtractor },
	{ id = "grinder",  name = "Grinder",           isPipe = false, build = buildGrinder  },
	{ id = "deposito", name = "Depósito",          isPipe = false, build = buildDeposit  },
	{ id = "cano4",    name = "Cano 4 vias",       isPipe = true,
		build = function() return buildPipe({ Xp, Xn, Zp, Zn }) end },
	{ id = "cano3",    name = "Cano 3 vias",       isPipe = true,
		build = function() return buildPipe({ Xp, Xn, Zp }) end },
	{ id = "cano2",    name = "Cano 2 vias",       isPipe = true,
		build = function() return buildPipe({ Xp, Xn }) end },
	{ id = "cano1",    name = "Cano 1 via",        isPipe = true,
		build = function() return buildPipe({ Xp }) end },
}

-- ============================ INTERFACE ======================================

local gui = Instance.new("ScreenGui")
gui.Name = "ConstrutorMaquinas"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local menu = Instance.new("Frame")
menu.Name = "Menu"
menu.Size = UDim2.new(0, 230, 1, 0)
menu.Position = UDim2.new(0, 0, 0, 0)
menu.BackgroundColor3 = Color3.fromRGB(28, 30, 36)
menu.BorderSizePixel = 0
menu.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 44)
title.BackgroundTransparency = 1
title.Text = "Construtor de Máquinas"
title.TextColor3 = Color3.fromRGB(240, 240, 245)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.Parent = menu

local list = Instance.new("ScrollingFrame")
list.Name = "Lista"
list.Size = UDim2.new(1, -12, 1, -44 - 150)
list.Position = UDim2.new(0, 6, 0, 48)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 4
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = menu

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local function makeButton(text, parent)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -4, 0, 36)
	b.BackgroundColor3 = Color3.fromRGB(55, 58, 68)
	b.TextColor3 = Color3.fromRGB(235, 235, 240)
	b.Font = Enum.Font.Gotham
	b.TextSize = 15
	b.Text = text
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = b
	return b
end

local confirmBtn = makeButton("Confirmar (Enter)", menu)
confirmBtn.Size = UDim2.new(1, -16, 0, 40)
confirmBtn.Position = UDim2.new(0, 8, 1, -92)
confirmBtn.BackgroundColor3 = Color3.fromRGB(50, 160, 90)
confirmBtn.Visible = false

local cancelBtn = makeButton("Cancelar (Esc)", menu)
cancelBtn.Size = UDim2.new(1, -16, 0, 40)
cancelBtn.Position = UDim2.new(0, 8, 1, -46)
cancelBtn.BackgroundColor3 = Color3.fromRGB(160, 70, 70)
cancelBtn.Visible = false

local hint = Instance.new("TextLabel")
hint.Size = UDim2.new(1, -16, 0, 36)
hint.Position = UDim2.new(0, 8, 1, -136)
hint.BackgroundTransparency = 1
hint.Text = "R = girar  •  Arraste as setas"
hint.TextColor3 = Color3.fromRGB(170, 175, 185)
hint.Font = Enum.Font.Gotham
hint.TextSize = 12
hint.TextWrapped = true
hint.Visible = false
hint.Parent = menu

-- ============================ LÓGICA =========================================

local currentGhost = nil
local selectedBtn  = nil

local function axisForFace(face)
	if face == Enum.NormalId.Right or face == Enum.NormalId.Left then
		return Vector3.new(1, 0, 0)
	elseif face == Enum.NormalId.Top or face == Enum.NormalId.Bottom then
		return Vector3.new(0, 1, 0)
	else
		return Vector3.new(0, 0, 1)
	end
end

local function applyGhost(g)
	for i, p in ipairs(g.parts) do
		p.CFrame = g.G * g.p0[i]
	end
end

local function snapGhost(g)
	local pos = (g.G * g.p0[1]).Position
	local snapped = Vector3.new(
		math.floor(pos.X + 0.5),
		pos.Y,
		math.floor(pos.Z + 0.5)
	)
	g.G = CFrame.new(snapped - pos) * g.G
	applyGhost(g)
end

local function rotateGhost(g)
	local c = (g.G * g.p0[1]).Position
	g.G = CFrame.new(c) * CFrame.Angles(0, math.rad(90), 0) * CFrame.new(-c) * g.G
	applyGhost(g)
end

local function clearGhost()
	if currentGhost then
		if currentGhost.model then
			currentGhost.model:Destroy()
		end
		currentGhost = nil
	end
	confirmBtn.Visible = false
	cancelBtn.Visible  = false
	hint.Visible       = false
end

local function spawnPosition()
	local cam = Workspace.CurrentCamera
	if cam then
		local p = cam.CFrame.Position + cam.CFrame.LookVector * 12
		return Vector3.new(p.X, 0.6, p.Z)
	end
	return Vector3.new(0, 0.6, 0)
end

local function selectModel(builder)
	clearGhost()

	local model, parts, root = builder.build()
	for _, p in ipairs(parts) do
		p.Anchored   = true
		p.CanCollide = false
		p.Transparency = 0.55
		p.Material   = Enum.Material.ForceField
		p.CastShadow = false
	end

	local g = {
		builder = builder,
		model   = model,
		parts   = parts,
		root    = root,
		p0      = {},
		G       = CFrame.new(),
		drag    = nil,
	}
	for i, p in ipairs(parts) do
		g.p0[i] = p.CFrame
	end

	-- Posiciona na frente da câmera
	local target = spawnPosition()
	g.G = CFrame.new(target - g.p0[1].Position)
	model.Parent = Workspace

	-- Handles nativos (setas RGB)
	local h = Instance.new("Handles")
	h.Faces = {
		Enum.NormalId.Right,  Enum.NormalId.Left,
		Enum.NormalId.Top,    Enum.NormalId.Bottom,
		Enum.NormalId.Front,  Enum.NormalId.Back,
	}
	h.Color3 = Color3.fromRGB(255, 220, 80)
	h.Adornee = root
	h.Parent = root
	g.handles = h

	h.MouseButton1Down:Connect(function(face)
		g.drag = { face = face, last = 0 }
	end)

	h.MouseDrag:Connect(function(face, distance)
		if not g.drag or g.drag.face ~= face then return end
		local d = distance - g.drag.last
		g.drag.last = distance
		local axis = axisForFace(face)
		g.G = CFrame.new(axis * d) * g.G
		applyGhost(g)
	end)

	h.MouseButton1Up:Connect(function()
		if g.drag then
			g.drag = nil
			snapGhost(g)
		end
	end)

	applyGhost(g)
	currentGhost = g

	confirmBtn.Visible = true
	cancelBtn.Visible  = true
	hint.Visible       = true
end

-- Gruda o cano na porta de máquina mais próxima
local function snapPipeToPorts(model)
	local pipePorts = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and (d.Name == "Entrada" or d.Name == "Saida") then
			table.insert(pipePorts, d)
		end
	end
	if #pipePorts == 0 then return end

	local machinePorts = {}
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("BasePart")
			and (d.Name == "Entrada" or d.Name == "Saida")
			and d:FindFirstChild("Conector")
			and not d:IsDescendantOf(model) then
			table.insert(machinePorts, d)
		end
	end

	local best = nil
	for _, pp in ipairs(pipePorts) do
		for _, mp in ipairs(machinePorts) do
			local dist = (pp.Position - mp.Position).Magnitude
			if dist < 5 and (not best or dist < best.dist) then
				best = { dist = dist, delta = mp.Position - pp.Position }
			end
		end
	end

	if best then
		for _, p in ipairs(model:GetDescendants()) do
			if p:IsA("BasePart") then
				p.CFrame = p.CFrame + best.delta
			end
		end
	end
end

local function confirmPlacement()
	local g = currentGhost
	if not g then return end

	-- Remove o fantasma ANTES de criar o modelo real, para que as portas do
	-- fantasma não sejam confundidas com portas de máquina no encaixe.
	clearGhost()

	local model, parts = g.builder.build()
	for i, p in ipairs(parts) do
		p.CFrame = g.G * g.p0[i]
	end
	model.Parent = Workspace

	if g.builder.isPipe then
		snapPipeToPorts(model)
	end
end

-- ============================ BOTÕES =======================================

for index, builder in ipairs(BUILDERS) do
	local b = makeButton(builder.name, list)
	b.LayoutOrder = index
	b.Activated:Connect(function()
		if selectedBtn then
			selectedBtn.BackgroundColor3 = Color3.fromRGB(55, 58, 68)
		end
		selectedBtn = b
		b.BackgroundColor3 = Color3.fromRGB(70, 110, 170)
		selectModel(builder)
	end)
end

confirmBtn.Activated:Connect(confirmPlacement)
cancelBtn.Activated:Connect(clearGhost)

-- ============================ TECLADO ======================================

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.R then
		if currentGhost then rotateGhost(currentGhost) end
	elseif input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.KeypadEnter then
		if currentGhost then confirmPlacement() end
	elseif input.KeyCode == Enum.KeyCode.Delete or input.KeyCode == Enum.KeyCode.Escape then
		if currentGhost then clearGhost() end
	end
end)