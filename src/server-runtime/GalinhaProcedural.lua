-- Cria o modelo leve da galinha no servidor, sem assets externos.
-- Nao altera um modelo Galinha ja configurado pelo projeto.
local GalinhaProcedural = {}

local MODEL_NAME = "Galinha"
local MODEL_MARKER = "GalinhaFlorestaV1"

local function addPart(model, name, size, position, color, shape, rotation)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Shape = shape or Enum.PartType.Block
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CFrame = CFrame.new(position) * (rotation or CFrame.new())
	part.Parent = model
	return part
end

function GalinhaProcedural.Ensure(serverStorage)
	assert(serverStorage and serverStorage:IsA("ServerStorage"), "ServerStorage invalido")

	local folder = serverStorage:FindFirstChild("ModelosAnimais")
	if folder and not folder:IsA("Folder") then
		warn("[Galinha] ModelosAnimais existe com outro tipo; nenhum objeto foi substituido.")
		return false
	end
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "ModelosAnimais"
		folder.Parent = serverStorage
	end

	local existing = folder:FindFirstChild(MODEL_NAME)
	if existing then
		if existing:IsA("Model") then
			-- O gerador reconhece Galinha e limita sua aparicao a FLORESTA.
			-- O modelo existente e seus atributos permanecem intactos.
			return true
		end
		warn("[Galinha] Ja existe um objeto chamado Galinha que nao e Model; nada foi sobrescrito.")
		return false
	end

	local model = Instance.new("Model")
	model.Name = MODEL_NAME
	model:SetAttribute("AnimalId", "Galinha")
	model:SetAttribute("Bioma", "FLORESTA")
	model:SetAttribute("RendaPorSegundo", 1)
	model:SetAttribute("ModeloProcedural", MODEL_MARKER)

	local white = Color3.fromRGB(248, 244, 225)
	local feather = Color3.fromRGB(255, 250, 235)
	local red = Color3.fromRGB(220, 55, 49)
	local orange = Color3.fromRGB(240, 139, 42)
	local black = Color3.fromRGB(34, 31, 29)
	local eyeWhite = Color3.fromRGB(255, 255, 255)

	-- Frente voltada para -Z; o corpo oval e a cabeca formam uma silhueta legivel.
	local body = addPart(model, "Corpo", Vector3.new(2.35, 2.05, 2.9), Vector3.new(0, 1.55, 0), white, Enum.PartType.Ball)
	addPart(model, "Peito", Vector3.new(1.75, 1.65, 1.2), Vector3.new(0, 1.7, -0.72), feather, Enum.PartType.Ball)
	addPart(model, "Cabeca", Vector3.new(1.28, 1.35, 1.25), Vector3.new(0, 2.75, -0.92), feather, Enum.PartType.Ball)

	-- Crista de tres gomos, barbela e bico em cunha.
	addPart(model, "CristaCentral", Vector3.new(0.38, 0.55, 0.34), Vector3.new(0, 3.58, -0.94), red, Enum.PartType.Ball)
	addPart(model, "CristaLateralE", Vector3.new(0.32, 0.42, 0.3), Vector3.new(-0.27, 3.51, -0.91), red, Enum.PartType.Ball)
	addPart(model, "CristaLateralD", Vector3.new(0.32, 0.42, 0.3), Vector3.new(0.27, 3.51, -0.91), red, Enum.PartType.Ball)
	addPart(model, "Barbela", Vector3.new(0.38, 0.46, 0.32), Vector3.new(0, 2.02, -1.47), red, Enum.PartType.Ball)
	addPart(model, "Bico", Vector3.new(0.56, 0.42, 0.55), Vector3.new(0, 2.72, -1.62), orange, Enum.PartType.Ball)

	-- Olhos brilhantes nos dois lados da cabeca.
	for _, side in ipairs({-1, 1}) do
		local eyeX = side * 0.47
		addPart(model, side < 0 and "OlhoE" or "OlhoD", Vector3.new(0.19, 0.23, 0.12), Vector3.new(eyeX, 2.87, -1.48), black, Enum.PartType.Ball)
		addPart(model, side < 0 and "BrilhoOlhoE" or "BrilhoOlhoD", Vector3.new(0.07, 0.07, 0.045), Vector3.new(eyeX - 0.025, 2.92, -1.55), eyeWhite, Enum.PartType.Ball)
	end

	-- Asas arredondadas, tres penas na cauda e pernas/pes alaranjados.
	for _, side in ipairs({-1, 1}) do
		addPart(model, side < 0 and "AsaE" or "AsaD", Vector3.new(0.48, 1.05, 1.62), Vector3.new(side * 1.02, 1.72, 0.06), feather, Enum.PartType.Ball,
			CFrame.Angles(0, math.rad(side * 10), math.rad(side * -7)))
		addPart(model, side < 0 and "PernaE" or "PernaD", Vector3.new(0.2, 0.5, 0.2), Vector3.new(side * 0.48, 0.35, -0.05), orange)
		addPart(model, side < 0 and "PeE" or "PeD", Vector3.new(0.78, 0.16, 0.48), Vector3.new(side * 0.48, 0.08, -0.18), orange)
		addPart(model, side < 0 and "DedoE" or "DedoD", Vector3.new(0.18, 0.13, 0.43), Vector3.new(side * 0.48, 0.08, -0.44), orange)
	end
	for featherIndex = -1, 1 do
		addPart(model, "PenaCauda" .. tostring(featherIndex + 2), Vector3.new(0.48, 0.68, 0.55), Vector3.new(featherIndex * 0.38, 2.15, 1.25), white, Enum.PartType.Ball,
			CFrame.Angles(math.rad(-18), math.rad(featherIndex * 12), 0))
	end

	model.PrimaryPart = body
	model.Parent = folder
	print("[Galinha] Modelo procedural registrado em ServerStorage/ModelosAnimais.")
	return true
end

function GalinhaProcedural.IsGenerated(model)
	return model and model:GetAttribute("ModeloProcedural") == MODEL_MARKER
end

return GalinhaProcedural
