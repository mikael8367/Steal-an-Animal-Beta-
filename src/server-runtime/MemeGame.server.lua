-- Cenario decorativo inspirado em mapa_referencia.jpg.
-- Este script cria apenas geometria visual/colisivel: nao cria gameplay,
-- personagens, itens, prompts, interface ou SpawnLocation.
-- O SpawnLocation ArenaSpawn existente em Main.server.lua permanece intacto.

local Workspace = game:GetService("Workspace")

local MAP_NAME = "MapaReferenciaVisual"
local oldMap = Workspace:FindFirstChild(MAP_NAME)
if oldMap then
	if not oldMap:IsA("Folder") then
		error(("[%s] Nome reservado ocupado por %s; nada foi removido."):format(MAP_NAME, oldMap.ClassName))
	end
	oldMap:Destroy()
end

local map = Instance.new("Folder")
map.Name = MAP_NAME
map.Parent = Workspace

local function makePart(name, size, position, color, material, canCollide, parent)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = canCollide == true
	part.CanTouch = false
	part.CanQuery = canCollide == true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent or map
	return part
end

local COLORS = {
	grassA = Color3.fromRGB(159, 218, 88),
	grassB = Color3.fromRGB(171, 228, 99),
	dirtA = Color3.fromRGB(153, 92, 53),
	dirtB = Color3.fromRGB(174, 107, 63),
	rim = Color3.fromRGB(54, 211, 43),
	white = Color3.fromRGB(239, 239, 225),
	post = Color3.fromRGB(36, 39, 36),
	yellow = Color3.fromRGB(222, 187, 61),
	pale = Color3.fromRGB(224, 224, 204),
	accent = Color3.fromRGB(133, 86, 50),
}

-- Plataforma elevada ampla com piso quadriculado verde.
local WIDTH, DEPTH, TILE = 240, 180, 20
makePart("ArenaFoundation", Vector3.new(WIDTH, 4, DEPTH), Vector3.new(0, -2, 0), COLORS.dirtA, Enum.Material.Ground, true)
for ix = 0, WIDTH / TILE - 1 do
	for iz = 0, DEPTH / TILE - 1 do
		local color = (ix + iz) % 2 == 0 and COLORS.grassA or COLORS.grassB
		makePart(
			"GrassCheckerTile",
			Vector3.new(TILE, 0.14, TILE),
			Vector3.new(-WIDTH / 2 + (ix + 0.5) * TILE, 0.07, -DEPTH / 2 + (iz + 0.5) * TILE),
			color,
			Enum.Material.SmoothPlastic,
			false
		)
	end
end

-- Muros altos de terra em padrao quadriculado; a borda verde acompanha o topo.
local WALL_HEIGHT, WALL_THICKNESS, BRICK_LENGTH, BRICK_HEIGHT = 16, 3, 20, 8
local function buildWall(horizontal, edge, length, start)
	local count = math.floor(length / BRICK_LENGTH)
	for segment = 0, count - 1 do
		local run = start + (segment + 0.5) * BRICK_LENGTH
		for row = 0, WALL_HEIGHT / BRICK_HEIGHT - 1 do
			local color = (segment + row) % 2 == 0 and COLORS.dirtA or COLORS.dirtB
			local size, position
			if horizontal then
				size = Vector3.new(BRICK_LENGTH, BRICK_HEIGHT, WALL_THICKNESS)
				position = Vector3.new(run, (row + 0.5) * BRICK_HEIGHT, edge)
			else
				size = Vector3.new(WALL_THICKNESS, BRICK_HEIGHT, BRICK_LENGTH)
				position = Vector3.new(edge, (row + 0.5) * BRICK_HEIGHT, run)
			end
			makePart("CheckerDirtWall", size, position, color, Enum.Material.SmoothPlastic, true)
		end
	end
end

buildWall(true, -DEPTH / 2 + WALL_THICKNESS / 2, WIDTH, -WIDTH / 2)
buildWall(true, DEPTH / 2 - WALL_THICKNESS / 2, WIDTH, -WIDTH / 2)
buildWall(false, -WIDTH / 2 + WALL_THICKNESS / 2, DEPTH, -DEPTH / 2)
buildWall(false, WIDTH / 2 - WALL_THICKNESS / 2, DEPTH, -DEPTH / 2)
local RIM_WIDTH = 8
local RIM_Y = WALL_HEIGHT + 0.5
makePart("BrightGreenPerimeterRim", Vector3.new(WIDTH + RIM_WIDTH, 1, RIM_WIDTH), Vector3.new(0, RIM_Y, -DEPTH / 2), COLORS.rim, Enum.Material.SmoothPlastic, true)
makePart("BrightGreenPerimeterRim", Vector3.new(WIDTH + RIM_WIDTH, 1, RIM_WIDTH), Vector3.new(0, RIM_Y, DEPTH / 2), COLORS.rim, Enum.Material.SmoothPlastic, true)
makePart("BrightGreenPerimeterRim", Vector3.new(RIM_WIDTH, 1, DEPTH - RIM_WIDTH), Vector3.new(-WIDTH / 2, RIM_Y, 0), COLORS.rim, Enum.Material.SmoothPlastic, true)
makePart("BrightGreenPerimeterRim", Vector3.new(RIM_WIDTH, 1, DEPTH - RIM_WIDTH), Vector3.new(WIDTH / 2, RIM_Y, 0), COLORS.rim, Enum.Material.SmoothPlastic, true)

-- Cercados vazios, em posicoes e cores que repetem a composicao da foto.
local function buildFence(name, centerX, centerZ, width, depth, railColor)
	local railHeight = { 1.1, 2.45 }
	local postHeight = 3.3
	local postSpacing = 9
	local postSize = 0.65
	local railThickness = 0.34
	local yBase = 0.18

	local function side(horizontal, fixed, start, length)
		local count = math.ceil(length / postSpacing)
		local actualSpacing = length / count
		for index = 0, count do
			local along = start - length / 2 + index * actualSpacing
			local pos = horizontal and Vector3.new(along, yBase + postHeight / 2, fixed)
				or Vector3.new(fixed, yBase + postHeight / 2, along)
			makePart(name .. "Post", Vector3.new(postSize, postHeight, postSize), pos, COLORS.post, Enum.Material.SmoothPlastic, true)
		end
		for _, height in ipairs(railHeight) do
			local size = horizontal and Vector3.new(length, railThickness, railThickness)
				or Vector3.new(railThickness, railThickness, length)
			local pos = horizontal and Vector3.new(start, yBase + height, fixed)
				or Vector3.new(fixed, yBase + height, start)
			makePart(name .. "Rail", size, pos, railColor, Enum.Material.SmoothPlastic, true)
		end
	end

	side(true, centerZ - depth / 2, centerX, width)
	side(true, centerZ + depth / 2, centerX, width)
	side(false, centerX - width / 2, centerZ, depth)
	side(false, centerX + width / 2, centerZ, depth)
end

-- Cercado branco maior na parte dianteira; o spawn existente em (0, 0, 0)
-- fica fora dele e continua sendo o unico ponto de spawn do mapa.
buildFence("WhitePen", -8, 38, 106, 48, COLORS.white)

-- Cercado amarelo no fundo-direita, com um retangulo claro vazio no interior.
buildFence("YellowPen", 45, -43, 78, 42, COLORS.yellow)
makePart("PaleEmptyRectangle", Vector3.new(62, 0.16, 11), Vector3.new(45, 0.17, -43), COLORS.pale, Enum.Material.SmoothPlastic, true)

-- Pequeno cercado terroso no fundo-esquerda, tambem sem conteudo.
buildFence("EarthPen", -54, -43, 44, 24, COLORS.accent)

print("[MapaReferenciaVisual] Cenario decorativo criado; spawn existente preservado.")


-- Detector de movimento separado do gameplay.
-- Requer AntiExploit como ModuleScript irmão, com a API Flag(player, reason).
local Players = game:GetService("Players")
local AntiExploit = require(script.Parent:WaitForChild("AntiExploit"))

local BASE_SPEED = 16
local SAMPLE_INTERVAL = 0.2
local RESPAWN_GRACE_SECONDS = 5

local movementGuard = {}
local characterConnections = {}

local function getCharacterParts(player)
	local character = player.Character
	if not character then return nil, nil, nil end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return character, nil, humanoid
	end
	return character, root, humanoid
end

local function newGuard(character, position, now)
	return {
		character = character,
		position = position,
		sampledAt = now,
		graceUntil = now + RESPAWN_GRACE_SECONDS,
		strikes = 0,
		airborneSince = nil,
		airStartY = nil,
		upwardTime = 0,
		hoverTime = 0,
	}
end

local function bindPlayer(player)
	if characterConnections[player] then return end
	characterConnections[player] = player.CharacterAdded:Connect(function(character)
		-- Aguarda os componentes padrão do personagem e ignora spawns superados.
		task.spawn(function()
			local humanoid = character:WaitForChild("Humanoid", 8)
			local root = character:WaitForChild("HumanoidRootPart", 8)
			if not humanoid or not root or player.Parent ~= Players or player.Character ~= character then
				return
			end
			local now = os.clock()
			movementGuard[player] = newGuard(character, root.Position, now)
		end)
	end)
	if player.Character then
		local character = player.Character
		task.spawn(function()
			local humanoid = character:WaitForChild("Humanoid", 8)
			local root = character:WaitForChild("HumanoidRootPart", 8)
			if humanoid and root and player.Parent == Players and player.Character == character then
				movementGuard[player] = newGuard(character, root.Position, os.clock())
			end
		end)
	end
end

for _, player in ipairs(Players:GetPlayers()) do
	bindPlayer(player)
end
Players.PlayerAdded:Connect(bindPlayer)
Players.PlayerRemoving:Connect(function(player)
	movementGuard[player] = nil
	local connection = characterConnections[player]
	if connection then
		connection:Disconnect()
		characterConnections[player] = nil
	end
end)

while true do
	for _, player in ipairs(Players:GetPlayers()) do
		local character, root, humanoid = getCharacterParts(player)
		if root and humanoid then
			-- Sem upgrades de gameplay: a velocidade legítima padrão é fixa.
			local expectedSpeed = BASE_SPEED
			if math.abs(humanoid.WalkSpeed - expectedSpeed) > 0.1 then
				humanoid.WalkSpeed = expectedSpeed
			end

			local now = os.clock()
			local guard = movementGuard[player]
			if not guard or guard.character ~= character then
				movementGuard[player] = newGuard(character, root.Position, now)
			elseif now >= guard.graceUntil then
				local elapsed = now - guard.sampledAt
				-- Intervalos longos são descartados para evitar acusações após pausas/lag.
				if elapsed >= 0.1 and elapsed <= 1.5 then
					local delta = root.Position - guard.position
					local horizontalDistance = Vector3.new(delta.X, 0, delta.Z).Magnitude
					local horizontalSpeed = horizontalDistance / elapsed
					local verticalSpeed = root.AssemblyLinearVelocity.Y

					-- Mantém os limites originais: tolerância de aceleração e salto vertical.
					local teleportDistanceLimit = expectedSpeed * elapsed * 2 + 8
					local impossibleTeleport = delta.Magnitude > 100
						or horizontalDistance > teleportDistanceLimit
						or math.abs(delta.Y) > 30

					-- Voo é avaliado ao longo do tempo; pulo e queda comuns não bastam.
					local airborne = humanoid.FloorMaterial == Enum.Material.Air
					local impossibleFlight = false
					if airborne then
						if not guard.airborneSince then
							guard.airborneSince = now
							guard.airStartY = root.Position.Y
							guard.upwardTime = 0
							guard.hoverTime = 0
						end
						local airDuration = now - guard.airborneSince
						local rise = root.Position.Y - (guard.airStartY or root.Position.Y)
						if verticalSpeed > 10 then
							guard.upwardTime = (guard.upwardTime or 0) + elapsed
						else
							guard.upwardTime = math.max(0, (guard.upwardTime or 0) - elapsed * 0.5)
						end
						if airDuration > 3.5 and rise > 12 and math.abs(verticalSpeed) < 2.5 then
							guard.hoverTime = (guard.hoverTime or 0) + elapsed
						else
							guard.hoverTime = math.max(0, (guard.hoverTime or 0) - elapsed)
						end
						impossibleFlight = (rise > 20 and airDuration > 2.5)
							or (guard.upwardTime or 0) > 1.4
							or (guard.hoverTime or 0) > 2.5
					else
						guard.airborneSince = nil
						guard.airStartY = nil
						guard.upwardTime = 0
						guard.hoverTime = 0
					end

					if horizontalSpeed > 75 or impossibleTeleport or impossibleFlight then
						guard.strikes = guard.strikes + 1
						if guard.strikes >= 3 then
							guard.strikes = 0
						local reason = impossibleTeleport and "Teleporte não autorizado detectado"
							or impossibleFlight and "Voo ou subida aérea impossível detectada"
							or "Velocidade horizontal impossível detectada"
							AntiExploit.Flag(player, reason)
						end
				else
						guard.strikes = math.max(0, guard.strikes - 1)
				end
				end
				guard.position = root.Position
				guard.sampledAt = now
			else
				-- Durante a janela de graça, só atualiza a referência; não registra strikes.
				guard.position = root.Position
				guard.sampledAt = now
			end
		elseif character and movementGuard[player] and movementGuard[player].character ~= character then
			movementGuard[player] = nil
		end
	end
	task.wait(SAMPLE_INTERVAL)
end
