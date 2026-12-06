-- Cria uma galinha procedural leve no servidor, sem assets externos.
-- Nao altera um modelo Galinha ja configurado pelo projeto.
local GalinhaProcedural = {}

local MODEL_NAME = "Galinha"
local MODEL_MARKER = "GalinhaFlorestaV2"

local function addPart(model, name, size, position, color, shape, rotation, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Shape = shape or Enum.PartType.Block
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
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
			-- Preserva modelos Galinha ja configurados pelo projeto.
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

	local bodyColor = Color3.fromRGB(229, 221, 202)
	local cream = Color3.fromRGB(245, 239, 222)
	local featherLight = Color3.fromRGB(250, 245, 232)
	local featherShade = Color3.fromRGB(215, 205, 185)
	local warmFeather = Color3.fromRGB(236, 225, 205)
	local combRed = Color3.fromRGB(183, 48, 43)
	local wattleRed = Color3.fromRGB(197, 54, 47)
	local beakGold = Color3.fromRGB(224, 151, 48)
	local beakLight = Color3.fromRGB(242, 180, 64)
	local legOrange = Color3.fromRGB(207, 119, 39)
	local eyeRing = Color3.fromRGB(151, 112, 67)
	local iris = Color3.fromRGB(72, 47, 32)
	local pupil = Color3.fromRGB(20, 17, 15)
	local eyeGlint = Color3.fromRGB(255, 250, 230)

	-- Frente em -Z. O corpo baixo e cheio sustenta peito, pescoco e cauda.
	local body = addPart(model, "Corpo", Vector3.new(1.95, 1.62, 2.55), Vector3.new(0, 1.42, 0.05), bodyColor, Enum.PartType.Ball)
	addPart(model, "Peito", Vector3.new(1.38, 1.35, 1.3), Vector3.new(0, 1.55, -0.63), cream, Enum.PartType.Ball)
	addPart(model, "Barriga", Vector3.new(1.48, 0.72, 1.8), Vector3.new(0, 1.04, 0.12), warmFeather, Enum.PartType.Ball)

	-- Pescoco curto e cheio, sobreposto ao peito para uma silhueta continua.
	addPart(model, "Pescoco", Vector3.new(0.82, 1.42, 0.82), Vector3.new(0, 2.12, -0.72), cream, Enum.PartType.Ball)
	addPart(model, "Cabeca", Vector3.new(1.02, 1.02, 1.02), Vector3.new(0, 2.88, -0.98), featherLight, Enum.PartType.Ball)

	-- Cobertura de pequenas penas sobre o peito e a parte inferior do pescoco.
	for row = 1, 2 do
		local y = row == 1 and 1.78 or 2.02
		local z = row == 1 and -1.03 or -0.91
		for column = -1, 1 do
			local x = column * 0.22
			addPart(model, "PenaPeito" .. row .. "_" .. (column + 2), Vector3.new(0.25, 0.31, 0.2),
				Vector3.new(x, y, z), row == 1 and featherLight or cream, Enum.PartType.Ball,
				CFrame.Angles(math.rad(-12), math.rad(column * 5), math.rad(-column * 4)))
		end
	end

	-- Asas encaixadas no flanco; fileiras curtas de remiges criam relevo de plumagem.
	for _, side in ipairs({-1, 1}) do
		local suffix = side < 0 and "E" or "D"
		addPart(model, "Asa" .. suffix, Vector3.new(0.48, 0.98, 1.55), Vector3.new(side * 0.77, 1.48, 0.12), cream, Enum.PartType.Ball,
			CFrame.Angles(0, math.rad(side * 5), math.rad(side * -4)))

		for featherIndex = 1, 4 do
			local z = 0.56 - (featherIndex - 1) * 0.31
			local y = 1.27 + ((featherIndex % 2) * 0.08)
			addPart(model, "Remige" .. suffix .. featherIndex, Vector3.new(0.2, 0.28, 0.62),
				Vector3.new(side * 0.94, y, z), featherIndex % 2 == 0 and warmFeather or featherLight,
				Enum.PartType.Ball, CFrame.Angles(math.rad(-5), math.rad(side * 7), math.rad(side * -9)))
		end
		for featherIndex = 1, 4 do
			local z = 0.42 - (featherIndex - 1) * 0.29
			local y = 1.63 + ((featherIndex % 2) * 0.04)
			addPart(model, "Coberteira" .. suffix .. featherIndex, Vector3.new(0.19, 0.25, 0.48),
				Vector3.new(side * 0.97, y, z), featherIndex == 2 and featherShade or featherLight,
				Enum.PartType.Ball, CFrame.Angles(math.rad(-4), math.rad(side * 5), math.rad(side * -7)))
		end
	end

	-- Cauda curta em leque, com penas encavaladas e inclinadas para tras.
	for featherIndex = -2, 2 do
		local x = featherIndex * 0.2
		local centerY = 1.98 + (2 - math.abs(featherIndex)) * 0.035
		local centerZ = 1.08 + math.abs(featherIndex) * 0.035
		addPart(model, "PenaCauda" .. (featherIndex + 3), Vector3.new(0.34, 0.82, 0.4),
			Vector3.new(x, centerY, centerZ), featherIndex % 2 == 0 and featherLight or cream,
			Enum.PartType.Ball, CFrame.Angles(math.rad(24), math.rad(featherIndex * 5), math.rad(-featherIndex * 8)))
	end
	addPart(model, "CoberteiraCauda", Vector3.new(0.9, 0.62, 0.68), Vector3.new(0, 1.75, 0.88), bodyColor, Enum.PartType.Ball,
		CFrame.Angles(math.rad(12), 0, 0))

	-- Crista baixa de gomos unidos, integrada ao topo da cabeca.
	addPart(model, "BaseCrista", Vector3.new(0.48, 0.2, 0.3), Vector3.new(0, 3.34, -0.96), combRed, Enum.PartType.Ball)
	for lobe = -1, 1 do
		addPart(model, "GomoCrista" .. (lobe + 2), Vector3.new(0.27, 0.36, 0.25),
			Vector3.new(lobe * 0.2, 3.48 - math.abs(lobe) * 0.035, -0.99), combRed, Enum.PartType.Ball,
			CFrame.Angles(0, 0, math.rad(lobe * -8)))
	end

	-- Bico curto em duas partes arredondadas, com ponta voltada para a frente.
	addPart(model, "BicoSuperior", Vector3.new(0.38, 0.24, 0.38), Vector3.new(0, 2.75, -1.48), beakLight, Enum.PartType.Ball)
	addPart(model, "PontaBico", Vector3.new(0.23, 0.15, 0.31), Vector3.new(0, 2.68, -1.76), beakGold, Enum.PartType.Ball)
	addPart(model, "BicoInferior", Vector3.new(0.26, 0.12, 0.27), Vector3.new(0, 2.59, -1.48), beakGold, Enum.PartType.Ball)

	-- Olhos laterais: aro quente, iris escura, pupila e pequeno reflexo.
	for _, side in ipairs({-1, 1}) do
		local suffix = side < 0 and "E" or "D"
		addPart(model, "AroOlho" .. suffix, Vector3.new(0.12, 0.22, 0.22), Vector3.new(side * 0.47, 2.96, -1.31), eyeRing, Enum.PartType.Ball)
		addPart(model, "Iris" .. suffix, Vector3.new(0.09, 0.15, 0.15), Vector3.new(side * 0.52, 2.96, -1.33), iris, Enum.PartType.Ball)
		addPart(model, "Pupila" .. suffix, Vector3.new(0.055, 0.1, 0.1), Vector3.new(side * 0.56, 2.96, -1.35), pupil, Enum.PartType.Ball)
		addPart(model, "BrilhoOlho" .. suffix, Vector3.new(0.035, 0.045, 0.045), Vector3.new(side * 0.582, 3.005, -1.37), eyeGlint, Enum.PartType.Ball)
	end

	-- Duas barbelas sob o bico, contiguas ao queixo.
	for _, side in ipairs({-1, 1}) do
		addPart(model, side < 0 and "BarbelaE" or "BarbelaD", Vector3.new(0.2, 0.34, 0.18),
			Vector3.new(side * 0.13, 2.42, -1.28), wattleRed, Enum.PartType.Ball,
			CFrame.Angles(0, 0, math.rad(side * 7)))
	end

	-- Pernas, palmas dos pes, tres dedos frontais abertos e um dedo posterior.
	for _, side in ipairs({-1, 1}) do
		local suffix = side < 0 and "E" or "D"
		local footX = side * 0.42
		-- Cylinder usa o eixo X como comprimento: gire as pernas para ficarem verticais.
		addPart(model, "Perna" .. suffix, Vector3.new(0.53, 0.15, 0.15), Vector3.new(footX, 0.41, -0.03), legOrange, Enum.PartType.Cylinder,
			CFrame.Angles(0, 0, math.rad(90)))
		addPart(model, "Pe" .. suffix, Vector3.new(0.28, 0.13, 0.42), Vector3.new(footX, 0.085, -0.19), legOrange, Enum.PartType.Ball)
		for toe = -1, 1 do
			-- Dedos cilindricos apontam para -Z; o angulo abre levemente os tres dedos.
			addPart(model, "Dedo" .. suffix .. (toe + 2), Vector3.new(0.39, 0.085, 0.085),
				Vector3.new(footX + toe * 0.105, 0.065, -0.47), legOrange, Enum.PartType.Cylinder,
				CFrame.Angles(0, math.rad(90 - toe * 13), 0))
		end
		addPart(model, "DedoPosterior" .. suffix, Vector3.new(0.25, 0.08, 0.08), Vector3.new(footX, 0.06, 0.08), legOrange,
			Enum.PartType.Cylinder, CFrame.Angles(0, math.rad(-90), 0))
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
