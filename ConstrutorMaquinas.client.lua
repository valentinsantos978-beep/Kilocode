--[[
================================================================================
 CONSTRUTOR DE MÁQUINAS 2.0  (LocalScript / script do CLIENTE)  -  MOBILE
--------------------------------------------------------------------------------
 COLOCAR EM: StarterPlayer > StarterPlayerScripts  (LocalScript)

 CONTROLES (funcionam no CELULAR e no PC):
   - Menu lateral: toque no modelo que quer construir.
   - Setas 3D (X vermelho, Y verde, Z azul): toque para mover 1 passo.
   - D-pad na tela: mover em qualquer direção.
   - Girar: gira 90°.
   - Confirmar: coloca o modelo no mundo.
   - Cancelar: apaga o fantasma.
   - Arrastar o corpo do fantasma: move no chão (XZ).

 MODELOS: Extrator, Grinder, Depósito (com portas de entrada/saída)
 CANOS: 4, 3, 2 e 1 via (com flanges).
================================================================================
]]

local Players          = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace        = game:GetService("Workspace")

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function getCamera() return Workspace.CurrentCamera end

-- ============================ CORES ==========================================
local GRAY   = Color3.fromRGB(90, 95, 105)
local DARK   = Color3.fromRGB(50, 53, 60)
local YELLOW = Color3.fromRGB(240, 190, 60)
local RED    = Color3.fromRGB(200, 70, 60)
local BLUE   = Color3.fromRGB(70, 120, 200)
local PIPE   = Color3.fromRGB(150, 155, 165)
local STEEL  = Color3.fromRGB(120, 125, 135)

-- ============================ HELPERS ========================================

local function makePart(props)
	local p = Instance.new("Part")
	p.Anchored      = true
	p.CanCollide    = true
	p.Material      = Enum.Material.Metal
	p.TopSurface    = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end

local function add(model, parts, p)
	p.Parent = model
	table.insert(parts, p)
	return p
end

-- Cilindro (eixo ao longo do eixo local X)
local function cyl(model, parts, cf, height, diameter, color, mat)
	return add(model, parts, makePart({
		Name = "Cilindro", Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, diameter, diameter),
		CFrame = cf, Color = color, Material = mat or Enum.Material.Metal,
	}))
end

-- Viga entre dois pontos (CFrame.lookAt)
local function beam(model, parts, a, b, thick, color)
	local dir = b - a
	local len = dir.Magnitude
	if len < 0.05 then return nil end
	-- Evita degeneração quando a viga é vertical (direção paralela ao up)
	local up = Vector3.new(0, 1, 0)
	if math.abs(dir.Unit.Y) > 0.99 then
		up = Vector3.new(0, 0, 1)
	end
	return add(model, parts, makePart({
		Name = "Viga", Size = Vector3.new(thick, thick, len),
		CFrame = CFrame.lookAt(a, b, up) * CFrame.new(0, 0, -len / 2),
		Color = color, Material = Enum.Material.Metal,
	}))
end

-- Engrenagem com dentes gerados por trigonometria (plano XY, eixo Z)
local function gear(model, parts, baseCF, radius, thickness, teeth, color)
	cyl(model, parts, baseCF * CFrame.Angles(0, math.rad(90), 0),
		thickness, radius * 2, color)
	for i = 1, teeth do
		local a = (i / teeth) * math.pi * 2
		local pos = Vector3.new(math.cos(a) * radius, math.sin(a) * radius, 0)
		add(model, parts, makePart({
			Name = "Dente",
			Size = Vector3.new(radius * 0.4, radius * 0.4, thickness),
			CFrame = baseCF * CFrame.new(pos) * CFrame.Angles(0, 0, a),
			Color = color, Material = Enum.Material.Metal,
		}))
	end
end

-- Porta de cano (entrada/saída)
local function addPort(model, parts, cf, kind)
	local isIn  = (kind == "in")
	local color = isIn and Color3.fromRGB(60, 255, 120) or Color3.fromRGB(255, 80, 80)
	local port = add(model, parts, makePart({
		Name = isIn and "Entrada" or "Saida",
		Size = Vector3.new(0.8, 0.8, 0.8), CFrame = cf,
		Color = color, Material = Enum.Material.Neon, CanCollide = false,
	}))
	local att = Instance.new("Attachment")
	att.Name = "Conector"
	att.Parent = port
	return port
end

-- ============================ MODELOS =========================================

local function buildExtractor()
	local model = Instance.new("Model")
	model.Name = "ExtratorDeCarvao"
	local parts = {}

	local root = add(model, parts, makePart({
		Name = "Base", Size = Vector3.new(10, 1, 10),
		CFrame = CFrame.new(0, 0.5, 0), Color = GRAY,
	}))
	model.PrimaryPart = root

	add(model, parts, makePart({ Name = "Corpo", Size = Vector3.new(6, 5, 6),
		CFrame = CFrame.new(0, 3.5, 0), Color = DARK }))

	-- Treliça da torre (4 pernas + cruzetas)
	local h, c = 8, 1.6
	local corners = {
		Vector3.new( c, 0,  c), Vector3.new(-c, 0,  c),
		Vector3.new( c, 0, -c), Vector3.new(-c, 0, -c),
	}
	for _, p in ipairs(corners) do
		beam(model, parts, Vector3.new(p.X, 6, p.Z), Vector3.new(p.X, 6 + h, p.Z), 0.35, YELLOW)
	end
	for level = 0, 3 do
		local y = 6 + level * (h / 3)
		beam(model, parts, Vector3.new( c, y,  c), Vector3.new(-c, y,  c), 0.25, STEEL)
		beam(model, parts, Vector3.new( c, y, -c), Vector3.new(-c, y, -c), 0.25, STEEL)
		beam(model, parts, Vector3.new( c, y,  c), Vector3.new( c, y, -c), 0.25, STEEL)
		beam(model, parts, Vector3.new(-c, y,  c), Vector3.new(-c, y, -c), 0.25, STEEL)
	end

	-- Broca
	cyl(model, parts, CFrame.new(0, 5.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
		4, 1.2, STEEL, Enum.Material.DiamondPlate)
	add(model, parts, makePart({ Name = "Ponta", Size = Vector3.new(1.2, 1.2, 1.2),
		CFrame = CFrame.new(0, 3.2, 0), Color = STEEL,
		Material = Enum.Material.DiamondPlate }))

	-- Engrenagem lateral
	gear(model, parts, CFrame.new(3.2, 4, 0), 1.4, 0.6, 12, YELLOW)

	addPort(model, parts, CFrame.new(-5.4, 3, 0), "in")
	addPort(model, parts, CFrame.new( 5.4, 3, 0), "out")

	return model, parts, root
end

local function buildGrinder()
	local model = Instance.new("Model")
	model.Name = "Grinder"
	local parts = {}

	local root = add(model, parts, makePart({
		Name = "Base", Size = Vector3.new(9, 1, 7),
		CFrame = CFrame.new(0, 0.5, 0), Color = GRAY,
	}))
	model.PrimaryPart = root

	add(model, parts, makePart({ Name = "Corpo", Size = Vector3.new(6, 4, 4),
		CFrame = CFrame.new(0, 3, 0), Color = RED }))

	-- Funil (paredes inclinadas)
	local topY, botY, topR, botR = 7.5, 5.2, 3, 1.2
	local top = {
		Vector3.new( topR, topY,  topR), Vector3.new(-topR, topY,  topR),
		Vector3.new( topR, topY, -topR), Vector3.new(-topR, topY, -topR),
	}
	local bot = {
		Vector3.new( botR, botY,  botR), Vector3.new(-botR, botY,  botR),
		Vector3.new( botR, botY, -botR), Vector3.new(-botR, botY, -botR),
	}
	for i = 1, 4 do
		beam(model, parts, top[i], bot[i], 0.3, DARK)
		local n = (i % 4) + 1
		beam(model, parts, top[i], top[n], 0.3, DARK)
	end

	-- Engrenagens de trituração
	gear(model, parts, CFrame.new(-1.4, 4.6, 0), 1.3, 0.8, 14, STEEL)
	gear(model, parts, CFrame.new( 1.4, 4.6, 0), 1.3, 0.8, 14, STEEL)

	-- Esteira
	beam(model, parts, Vector3.new(-4, 1.2, 2.6), Vector3.new(4, 1.2, 2.6), 0.5, DARK)
	cyl(model, parts, CFrame.new(-4, 1.2, 2.6) * CFrame.Angles(0, 0, math.rad(90)), 0.8, 1, STEEL)
	cyl(model, parts, CFrame.new( 4, 1.2, 2.6) * CFrame.Angles(0, 0, math.rad(90)), 0.8, 1, STEEL)

	addPort(model, parts, CFrame.new(-4.9, 2.5, 0), "in")
	addPort(model, parts, CFrame.new( 4.9, 2.5, 0), "out")

	return model, parts, root
end

local function buildDeposit()
	local model = Instance.new("Model")
	model.Name = "Deposito"
	local parts = {}

	local root = add(model, parts, makePart({
		Name = "Base", Size = Vector3.new(11, 1, 11),
		CFrame = CFrame.new(0, 0.5, 0), Color = GRAY,
	}))
	model.PrimaryPart = root

	-- Silo
	cyl(model, parts, CFrame.new(0, 6, 0) * CFrame.Angles(0, 0, math.rad(90)),
		10, 7, BLUE)
	-- Domo
	add(model, parts, makePart({ Name = "Domo", Shape = Enum.PartType.Ball,
		Size = Vector3.new(7, 7, 7), CFrame = CFrame.new(0, 11, 0),
		Color = STEEL }))

	-- Escada
	local lx, lz = 4.2, 0
	beam(model, parts, Vector3.new(lx - 0.6, 1, lz), Vector3.new(lx - 0.6, 11, lz), 0.2, YELLOW)
	beam(model, parts, Vector3.new(lx + 0.6, 1, lz), Vector3.new(lx + 0.6, 11, lz), 0.2, YELLOW)
	for i = 1, 10 do
		local y = 1 + i
		beam(model, parts, Vector3.new(lx - 0.6, y, lz), Vector3.new(lx + 0.6, y, lz), 0.15, YELLOW)
	end

	addPort(model, parts, CFrame.new(-5.9, 3, 0), "in")
	addPort(model, parts, CFrame.new( 5.9, 3, 0), "out")

	return model, parts, root
end

-- Cano com flanges
local function buildPipe(arms)
	local model = Instance.new("Model")
	model.Name = "Cano" .. #arms
	local parts = {}

	local hub = add(model, parts, makePart({
		Name = "Hub", Size = Vector3.new(1.6, 1.6, 1.6),
		CFrame = CFrame.new(), Color = PIPE,
	}))
	model.PrimaryPart = hub

	for i, dir in ipairs(arms) do
		local len = 4
		local center = dir * (len / 2)
		local size
		if dir.X ~= 0 then
			size = Vector3.new(len, 1, 1)
		elseif dir.Z ~= 0 then
			size = Vector3.new(1, 1, len)
		else
			size = Vector3.new(1, len, 1)
		end
		add(model, parts, makePart({ Name = "Tubo", Size = size,
			CFrame = CFrame.new(center), Color = PIPE }))

		-- flange (disco) na ponta, com o eixo alinhado ao braço
		local flangeCF = CFrame.new(dir * len)
		if dir.Z ~= 0 then
			flangeCF = flangeCF * CFrame.Angles(0, math.rad(90), 0)
		elseif dir.Y ~= 0 then
			flangeCF = flangeCF * CFrame.Angles(0, 0, math.rad(90))
		end
		cyl(model, parts, flangeCF, 0.4, 1.8, STEEL)

		addPort(model, parts, CFrame.new(dir * (len + 0.5)),
			(i == 1) and "in" or "out")
	end

	return model, parts, hub
end

local Xp = Vector3.new( 1, 0, 0)
local Xn = Vector3.new(-1, 0, 0)
local Zp = Vector3.new( 0, 0,  1)
local Zn = Vector3.new( 0, 0, -1)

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

local function makeButton(text, size, pos, color, parent)
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color or Color3.fromRGB(55, 58, 68)
	b.TextColor3 = Color3.fromRGB(245, 245, 250)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 15
	b.Text = text
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.Parent = parent or gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = b
	return b
end

-- Menu lateral
local menu = Instance.new("Frame")
menu.Name = "Menu"
menu.Size = UDim2.new(0, 210, 1, -180)
menu.Position = UDim2.new(0, 0, 0, 0)
menu.BackgroundColor3 = Color3.fromRGB(28, 30, 36)
menu.BorderSizePixel = 0
menu.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 40)
title.BackgroundTransparency = 1
title.Text = "Máquinas"
title.TextColor3 = Color3.fromRGB(240, 240, 245)
title.Font = Enum.Font.GothamBold
title.TextSize = 17
title.Parent = menu

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -10, 1, -46)
list.Position = UDim2.new(0, 5, 0, 44)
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

-- Painel inferior responsivo
local viewportX = getCamera() and getCamera().ViewportSize.X or 800
local panelW = math.max(300, math.min(560, viewportX - 16))

local panel = Instance.new("Frame")
panel.Name = "Painel"
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.Position = UDim2.new(0.5, 0, 1, -8)
panel.Size = UDim2.new(0, panelW, 0, 160)
panel.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
panel.BorderSizePixel = 0
panel.Parent = gui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = panel

-- ============================ LÓGICA (declarações) ===========================

local currentGhost = nil
local selectedBtn  = nil
local gridSize     = 1
local confirmBtn, cancelBtn, rotateBtn

local function updateGizmo(g)
	if not g.gizmo then return end
	local base = (g.G * g.p0[1]).Position
	for _, e in ipairs(g.gizmoParts) do
		e.p.CFrame = CFrame.new(base + e.off) * e.rot
	end
end

local function applyGhost(g)
	for i, p in ipairs(g.parts) do
		p.CFrame = g.G * g.p0[i]
	end
	updateGizmo(g)
end

local function moveStep(axis)
	local g = currentGhost
	if not g then return end
	local v
	if axis == "X+" then v = Vector3.new( gridSize, 0, 0)
	elseif axis == "X-" then v = Vector3.new(-gridSize, 0, 0)
	elseif axis == "Y+" then v = Vector3.new(0,  gridSize, 0)
	elseif axis == "Y-" then v = Vector3.new(0, -gridSize, 0)
	elseif axis == "Z+" then v = Vector3.new(0, 0,  gridSize)
	else v = Vector3.new(0, 0, -gridSize) end
	g.G = CFrame.new(v) * g.G
	applyGhost(g)
end

local function snapGhost(g)
	local pos = (g.G * g.p0[1]).Position
	local snapped = Vector3.new(
		math.floor(pos.X / gridSize + 0.5) * gridSize,
		pos.Y,
		math.floor(pos.Z / gridSize + 0.5) * gridSize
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
		if currentGhost.model then currentGhost.model:Destroy() end
		if currentGhost.gizmo then currentGhost.gizmo:Destroy() end
		currentGhost = nil
	end
	if confirmBtn then confirmBtn.Visible = false end
	if cancelBtn  then cancelBtn.Visible  = false end
	if rotateBtn  then rotateBtn.Visible  = false end
end

local function spawnPosition()
	local cam = getCamera()
	if cam then
		local p = cam.CFrame.Position + cam.CFrame.LookVector * 14
		return Vector3.new(p.X, 0.6, p.Z)
	end
	return Vector3.new(0, 0.6, 0)
end

-- Setas 3D próprias (tocáveis)
local function buildGizmo(g)
	local gizmo = Instance.new("Model")
	gizmo.Name = "Gizmo"
	g.gizmoParts = {}

	local function arrow(axis, dir, color, rot)
		local shaftLen = 3
		local shaft = makePart({
			Name = "GizmoArrow", Size = Vector3.new(0.3, 0.3, shaftLen),
			CFrame = CFrame.new(), Color = color,
			Material = Enum.Material.Neon, CanCollide = false, Transparency = 0.1,
		})
		shaft:SetAttribute("Axis", axis)
		shaft.Parent = gizmo
		table.insert(g.gizmoParts, { p = shaft, off = dir * (shaftLen / 2), rot = rot })

		local tip = makePart({
			Name = "GizmoArrow", Size = Vector3.new(0.9, 0.9, 0.9),
			CFrame = CFrame.new(), Color = color,
			Material = Enum.Material.Neon, CanCollide = false, Transparency = 0.1,
		})
		tip:SetAttribute("Axis", axis)
		tip.Parent = gizmo
		table.insert(g.gizmoParts, { p = tip, off = dir * (shaftLen + 0.4), rot = rot })
	end

	arrow("X+", Vector3.new( 1, 0, 0), Color3.fromRGB(230, 70, 70), CFrame.Angles(0, math.rad(90), 0))
	arrow("Y+", Vector3.new( 0, 1, 0), Color3.fromRGB(70, 210, 90), CFrame.Angles(math.rad(90), 0, 0))
	arrow("Z+", Vector3.new( 0, 0, 1), Color3.fromRGB(80, 130, 230), CFrame.new())

	gizmo.Parent = Workspace
	g.gizmo = gizmo
	updateGizmo(g)
end

local function selectModel(builder)
	clearGhost()

	local model, parts, root = builder.build()
	for _, p in ipairs(parts) do
		p.Anchored     = true
		p.CanCollide   = false
		p.Transparency = 0.55
		p.Material     = Enum.Material.ForceField
		p.CastShadow   = false
	end

	local g = {
		builder = builder, model = model, parts = parts, root = root,
		p0 = {}, G = CFrame.new(), gizmo = nil, gizmoParts = {},
	}
	for i, p in ipairs(parts) do g.p0[i] = p.CFrame end

	local target = spawnPosition()
	g.G = CFrame.new(target - g.p0[1].Position)
	model.Parent = Workspace
	applyGhost(g)
	buildGizmo(g)
	currentGhost = g

	confirmBtn.Visible = true
	cancelBtn.Visible  = true
	rotateBtn.Visible  = true
end

-- Encaixe do cano na porta mais próxima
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
			if dist < 6 and (not best or dist < best.dist) then
				best = { dist = dist, delta = mp.Position - pp.Position }
			end
		end
	end

	if best then
		for _, p in ipairs(model:GetDescendants()) do
			if p:IsA("BasePart") then p.CFrame = p.CFrame + best.delta end
		end
	end
end

local function confirmPlacement()
	local g = currentGhost
	if not g then return end
	clearGhost()

	local model, parts = g.builder.build()
	for i, p in ipairs(parts) do p.CFrame = g.G * g.p0[i] end
	model.Parent = Workspace
	if g.builder.isPipe then snapPipeToPorts(model) end
end

-- ============================ D-PAD ==========================================

local padSize, padGap = 46, 4
local padOX, padOY = 10, 10

local function padBtn(text, col, row, color, axis)
	local b = makeButton(text,
		UDim2.new(0, padSize, 0, padSize),
		UDim2.new(0, padOX + col * (padSize + padGap), 0, padOY + row * (padSize + padGap)),
		color, panel)
	b.Activated:Connect(function() moveStep(axis) end)
	return b
end

padBtn("Y+", 0, 0, Color3.fromRGB(70, 160, 90), "Y+")
padBtn("Z-", 1, 0, Color3.fromRGB(70, 110, 170), "Z-")
padBtn("Y-", 2, 0, Color3.fromRGB(70, 160, 90), "Y-")
padBtn("X-", 0, 1, Color3.fromRGB(180, 70, 70), "X-")
padBtn("X+", 2, 1, Color3.fromRGB(180, 70, 70), "X+")
padBtn("Z+", 1, 2, Color3.fromRGB(70, 110, 170), "Z+")

-- ============================ AÇÕES ==========================================

local actionW = math.min(200, panelW - 168)
local actionX = panelW - actionW - 12

confirmBtn = makeButton("✔ Confirmar", UDim2.new(0, actionW, 0, 44),
	UDim2.new(0, actionX, 0, 12), Color3.fromRGB(50, 170, 90), panel)
cancelBtn = makeButton("✖ Cancelar", UDim2.new(0, actionW, 0, 44),
	UDim2.new(0, actionX, 0, 62), Color3.fromRGB(170, 70, 70), panel)
rotateBtn = makeButton("⟳ Girar 90°", UDim2.new(0, actionW, 0, 44),
	UDim2.new(0, actionX, 0, 112), Color3.fromRGB(70, 110, 170), panel)
confirmBtn.Visible = false
cancelBtn.Visible  = false
rotateBtn.Visible  = false

confirmBtn.Activated:Connect(confirmPlacement)
cancelBtn.Activated:Connect(clearGhost)
rotateBtn.Activated:Connect(function() if currentGhost then rotateGhost(currentGhost) end end)

-- ============================ BOTÕES DO MENU =================================

for index, builder in ipairs(BUILDERS) do
	local b = makeButton(builder.name, UDim2.new(1, -8, 0, 40),
		UDim2.new(0, 4, 0, 0), nil, list)
	b.LayoutOrder = index
	b.Activated:Connect(function()
		if selectedBtn then selectedBtn.BackgroundColor3 = Color3.fromRGB(55, 58, 68) end
		selectedBtn = b
		b.BackgroundColor3 = Color3.fromRGB(70, 110, 170)
		selectModel(builder)
	end)
end

-- ============================ TOQUE / CLIQUE =================================

local dragging = false
local dragOffset = Vector3.zero

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not currentGhost then return end
	if input.UserInputType ~= Enum.UserInputType.Touch
		and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end

	local cam = getCamera()
	if not cam then return end
	local ray = cam:ScreenPointToRay(input.Position.X, input.Position.Y)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { currentGhost.gizmo, currentGhost.model }
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 4000, rp)

	if hit then
		local axis = hit.Instance:GetAttribute("Axis")
		if axis then
			moveStep(axis)
			return
		end
		-- arrastar corpo no plano XZ
		dragging = true
		local planeY = currentGhost.root.Position.Y
		if math.abs(ray.Direction.Y) > 0.0001 then
			local t = (planeY - ray.Origin.Y) / ray.Direction.Y
			local point = ray.Origin + ray.Direction * t
			dragOffset = currentGhost.root.Position - point
		end
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not dragging or not currentGhost then return end
	if input.UserInputType ~= Enum.UserInputType.Touch
		and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end

	local cam = getCamera()
	if not cam then return end
	local ray = cam:ScreenPointToRay(input.Position.X, input.Position.Y)
	local planeY = currentGhost.root.Position.Y
	if math.abs(ray.Direction.Y) > 0.0001 then
		local t = (planeY - ray.Origin.Y) / ray.Direction.Y
		local point = ray.Origin + ray.Direction * t + dragOffset
		local cur = currentGhost.root.Position
		local delta = Vector3.new(point.X - cur.X, 0, point.Z - cur.Z)
		currentGhost.G = CFrame.new(delta) * currentGhost.G
		applyGhost(currentGhost)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch
		or input.UserInputType == Enum.UserInputType.MouseButton1 then
		if dragging then
			dragging = false
			if currentGhost then snapGhost(currentGhost) end
		end
	end
end)

-- ============================ TECLADO (PC) ===================================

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