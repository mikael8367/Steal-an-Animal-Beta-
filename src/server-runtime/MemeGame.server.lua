-- Mapa retangular com corredor largo e aberto, sem memes ou cercados.
local Workspace = game:GetService("Workspace")
local MAP_NAME = "MapaReferenciaVisual"
local oldMap = Workspace:FindFirstChild(MAP_NAME)
if oldMap then
    if not oldMap:IsA("Folder") then error("Nome reservado do mapa ocupado; nada foi removido") end
    oldMap:Destroy()
end
local map = Instance.new("Folder")
map.Name = MAP_NAME
map.Parent = Workspace
local function makePart(name, size, position, color, material, collide)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Position = position
    part.Color = color
    part.Material = material or Enum.Material.SmoothPlastic
    part.Anchored = true
    part.CanCollide = collide == true
    part.CanTouch = false
    part.CanQuery = collide == true
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Parent = map
    return part
end
local grassA, grassB = Color3.fromRGB(159,218,88), Color3.fromRGB(171,228,99)
local dirtA, dirtB = Color3.fromRGB(153,92,53), Color3.fromRGB(174,107,63)
local rim = Color3.fromRGB(54,211,43)
local WIDTH, DEPTH, TILE = 300, 480, 20
local CORRIDOR_WIDTH, CORRIDOR_LENGTH = 100, 200
local WALL_HEIGHT, WALL_THICKNESS = 16, 3
-- Piso continuo, na mesma altura e com a mesma textura quadriculada.
makePart("ArenaFoundation", Vector3.new(WIDTH,4,DEPTH), Vector3.new(0,-2,0), dirtA, Enum.Material.Ground, true)
makePart("CorridorFoundation", Vector3.new(CORRIDOR_WIDTH,4,CORRIDOR_LENGTH), Vector3.new(0,-2,DEPTH/2+CORRIDOR_LENGTH/2), dirtA, Enum.Material.Ground, true)
local function floorTiles(xStart, zStart, nx, nz, colorXOffset, colorZOffset)
    for ix=0,nx-1 do
        for iz=0,nz-1 do
            local color = (ix+iz+colorXOffset+colorZOffset)%2 == 0 and grassA or grassB
            makePart("GrassCheckerTile", Vector3.new(TILE,0.14,TILE), Vector3.new(xStart+(ix+0.5)*TILE,0.07,zStart+(iz+0.5)*TILE), color, Enum.Material.SmoothPlastic, false)
        end
    end
end
floorTiles(-WIDTH/2,-DEPTH/2,WIDTH/TILE,DEPTH/TILE,0,0)
floorTiles(-CORRIDOR_WIDTH/2,DEPTH/2,CORRIDOR_WIDTH/TILE,CORRIDOR_LENGTH/TILE,(WIDTH-CORRIDOR_WIDTH)/2/TILE,DEPTH/TILE)
-- Paredes de terra quadriculada; o fim do corredor nao tem parede.
local function wall(horizontal, edge, length, start)
    for segment=0,length/TILE-1 do
        local run=start+(segment+0.5)*TILE
        for row=0,1 do
            local color=(segment+row)%2 == 0 and dirtA or dirtB
            local size=horizontal and Vector3.new(TILE,8,WALL_THICKNESS) or Vector3.new(WALL_THICKNESS,8,TILE)
            local pos=horizontal and Vector3.new(run,(row+0.5)*8,edge) or Vector3.new(edge,(row+0.5)*8,run)
            makePart("CheckerDirtWall",size,pos,color,Enum.Material.SmoothPlastic,true)
        end
    end
end
wall(true,-DEPTH/2+WALL_THICKNESS/2,WIDTH,-WIDTH/2)
wall(false,-WIDTH/2+WALL_THICKNESS/2,DEPTH,-DEPTH/2)
wall(false,WIDTH/2-WALL_THICKNESS/2,DEPTH,-DEPTH/2)
local shoulder=(WIDTH-CORRIDOR_WIDTH)/2
wall(true,DEPTH/2-WALL_THICKNESS/2,shoulder,-WIDTH/2)
wall(true,DEPTH/2-WALL_THICKNESS/2,shoulder,CORRIDOR_WIDTH/2)
wall(false,-CORRIDOR_WIDTH/2+WALL_THICKNESS/2,CORRIDOR_LENGTH,DEPTH/2)
wall(false,CORRIDOR_WIDTH/2-WALL_THICKNESS/2,CORRIDOR_LENGTH,DEPTH/2)
local function edge(size,pos) makePart("BrightGreenPerimeterRim",size,pos,rim,Enum.Material.SmoothPlastic,true) end
local y=16.5
edge(Vector3.new(WIDTH+8,1,8),Vector3.new(0,y,-DEPTH/2))
edge(Vector3.new(8,1,DEPTH),Vector3.new(-WIDTH/2,y,0))
edge(Vector3.new(8,1,DEPTH),Vector3.new(WIDTH/2,y,0))
edge(Vector3.new(shoulder,1,8),Vector3.new(-WIDTH/2+shoulder/2,y,DEPTH/2))
edge(Vector3.new(shoulder,1,8),Vector3.new(WIDTH/2-shoulder/2,y,DEPTH/2))
edge(Vector3.new(8,1,CORRIDOR_LENGTH),Vector3.new(-CORRIDOR_WIDTH/2,y,DEPTH/2+CORRIDOR_LENGTH/2))
edge(Vector3.new(8,1,CORRIDOR_LENGTH),Vector3.new(CORRIDOR_WIDTH/2,y,DEPTH/2+CORRIDOR_LENGTH/2))
-- Seis bases com dono, cercado e duas fileiras de tres vagas.
-- Os animais serao produzidos depois. Para a futura integracao, o jogador
-- equipa uma Tool provida pelo servidor com atributo AnimalId; o modelo
-- correspondente deve existir em ServerStorage/ModelosAnimais.
local ServerStorage = game:GetService("ServerStorage")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local bases = {}
local playerBases = {}
local function animalMessage(player, message)
    local gui = player:FindFirstChildOfClass("PlayerGui")
    if not gui then return end
    local screen = Instance.new("ScreenGui")
    screen.Name = "AvisoVagaAnimal"
    screen.ResetOnSpawn = false
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.8, 0, 0, 44)
    label.Position = UDim2.new(0.1, 0, 0.8, 0)
    label.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
    label.BackgroundTransparency = 0.2
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextScaled = true
    label.Text = message
    label.Parent = screen
    screen.Parent = gui
    Debris:AddItem(screen, 3)
end
local function setupAnimalSlot(slot, baseNumber, slotNumber)
    slot:SetAttribute("BaseNumero", baseNumber)
    slot:SetAttribute("VagaNumero", slotNumber)
    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Colocar animal"
    prompt.ObjectText = "Vaga " .. slotNumber
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = 12
    prompt.RequiresLineOfSight = false
    prompt.Parent = slot
    local slotState = { occupied = false, prompt = prompt, model = nil }
    table.insert(bases[baseNumber].slots, slotState)
    prompt.Triggered:Connect(function(player)
        if bases[baseNumber].owner ~= player then
            animalMessage(player, "Esta vaga pertence ao dono da base.")
            return
        end
        if slotState.occupied then return end
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not root or not humanoid or humanoid.Health <= 0 or (root.Position - slot.Position).Magnitude > 14 then return end
        local tool = character:FindFirstChildOfClass("Tool")
        local animalId = tool and tool:GetAttribute("AnimalId")
        if type(animalId) ~= "string" or not animalId:match("^[%w_-]+$") then
            animalMessage(player, "Equipe um animal para colocar nesta vaga.")
            return
        end
        local folder = ServerStorage:FindFirstChild("ModelosAnimais")
        local template = folder and folder:IsA("Folder") and folder:FindFirstChild(animalId)
        if not template or not template:IsA("Model") or not template.Archivable then
            animalMessage(player, "Este animal ainda nao esta disponivel.")
            return
        end
        slotState.occupied = true
        local model
        local ok, err = pcall(function()
            model = template:Clone()
            assert(model, "Modelo nao pode ser clonado")
            local hasPart = false
            for _, item in ipairs(model:GetDescendants()) do
                if item:IsA("BasePart") then
                    hasPart = true
                    item.Anchored = true
                    item.CanCollide = false
                    item.CanTouch = false
                elseif item:IsA("LuaSourceContainer") or item:IsA("ProximityPrompt") then
                    item:Destroy()
                end
            end
            assert(hasPart, "Modelo nao tem partes")
            local box, size = model:GetBoundingBox()
            assert(size.X <= 22 and size.Z <= 22 and size.Y <= 25, "Modelo maior que a vaga")
            model.Name = "AnimalNaBase"
            model:SetAttribute("DonoUserId", player.UserId)
            model:SetAttribute("AnimalId", animalId)
            model:PivotTo(model:GetPivot() + Vector3.new(slot.Position.X - box.Position.X, slot.Position.Y + slot.Size.Y / 2 + size.Y / 2 - box.Position.Y, slot.Position.Z - box.Position.Z))
            model.Parent = map
        end)
        if not ok then
            if model then model:Destroy() end
            slotState.occupied = false
            warn("[VagaAnimal] Nao foi possivel colocar o animal: " .. tostring(err))
            animalMessage(player, "Nao foi possivel colocar esse animal.")
            return
        end
        slotState.model = model
        prompt.Enabled = false
        tool:Destroy()
        animalMessage(player, "Animal colocado na vaga!")
    end)
end
local BASE_WIDTH, BASE_LENGTH = 82, 110
local BASE_SIDE_OFFSET = 92
local BASE_POSITIONS_Z = {-150, 0, 150}
local baseColor = Color3.fromRGB(200, 174, 126)
local slotColor = Color3.fromRGB(235, 220, 172)
local borderColor = Color3.fromRGB(119, 88, 52)
local function makeAnimalBase(number, x, z)
    local base = makePart("BaseAnimal" .. number, Vector3.new(BASE_WIDTH, 0.45, BASE_LENGTH), Vector3.new(x, 0.34, z), baseColor, Enum.Material.WoodPlanks, true)
    local state = { part = base, slots = {}, owner = nil }
    bases[number] = state
    -- Duas fileiras: tres vagas lado a lado na parte de cima e tres embaixo.
    for rowIndex = 1, 2 do
        for columnIndex = 1, 3 do
            local slotNumber = (rowIndex - 1) * 3 + columnIndex
            local slot = makePart("VagaAnimalBase" .. number .. "_" .. slotNumber, Vector3.new(22, 0.08, 22), Vector3.new(x + (columnIndex - 2) * 24, 0.605, z + (rowIndex == 1 and -27 or 27)), slotColor, Enum.Material.SmoothPlastic, false)
            setupAnimalSlot(slot, number, slotNumber)
        end
    end
    -- Cercado fisico com abertura de 20 studs voltada para as esteiras.
    local inside = x < 0 and 1 or -1
    local fenceHeight, fenceThickness = 4, 1.5
    local fenceY = 0.565 + fenceHeight / 2
    local function fence(size, position)
        return makePart("CercadoBaseAnimal", size, position, borderColor, Enum.Material.WoodPlanks, true)
    end
    for _, side in ipairs({-1, 1}) do
        fence(Vector3.new(BASE_WIDTH, fenceHeight, fenceThickness), Vector3.new(x, fenceY, z + side * BASE_LENGTH / 2))
    end
    fence(Vector3.new(fenceThickness, fenceHeight, BASE_LENGTH), Vector3.new(x - inside * BASE_WIDTH / 2, fenceY, z))
    local segmentLength = (BASE_LENGTH - 20) / 2
    for _, side in ipairs({-1, 1}) do
        fence(Vector3.new(fenceThickness, fenceHeight, segmentLength), Vector3.new(x + inside * BASE_WIDTH / 2, fenceY, z + side * (10 + segmentLength / 2)))
    end
    local sign = Instance.new("BillboardGui")
    sign.Name = "IdentificacaoBase"
    sign.Adornee = base
    sign.Size = UDim2.fromOffset(220, 54)
    sign.StudsOffsetWorldSpace = Vector3.new(0, 9, 0)
    sign.AlwaysOnTop = false
    sign.MaxDistance = 180
    sign.Enabled = false
    sign.Parent = base
    local portrait = Instance.new("ImageLabel")
    portrait.Name = "FotoJogador"
    portrait.Size = UDim2.fromOffset(50, 50)
    portrait.BackgroundTransparency = 1
    portrait.Parent = sign
    local label = Instance.new("TextLabel")
    label.Name = "NomeJogador"
    label.Position = UDim2.fromOffset(56, 0)
    label.Size = UDim2.new(1, -56, 1, 0)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.Text = ""
    label.TextScaled = true
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextStrokeTransparency = 0.2
    label.Parent = sign
    state.sign, state.label, state.portrait = sign, label, portrait
end
for row, z in ipairs(BASE_POSITIONS_Z) do
    makeAnimalBase(row, -BASE_SIDE_OFFSET, z)
    makeAnimalBase(row + 3, BASE_SIDE_OFFSET, z)
end

-- Uma base livre por jogador; excedentes aguardam ate uma base ficar livre.
local function assignBase(player)
    if playerBases[player] or player.Parent ~= Players then return end
    for number = 1, 6 do
        local state = bases[number]
        if not state.owner then
            state.owner = player
            playerBases[player] = state
            state.part:SetAttribute("DonoUserId", player.UserId)
            state.label.Text = "@" .. player.Name
            state.portrait.Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150"
            state.sign.Enabled = true
            return
        end
    end
end
Players.PlayerAdded:Connect(assignBase)
Players.PlayerRemoving:Connect(function(player)
    local state = playerBases[player]
    if state then
        state.owner = nil
        playerBases[player] = nil
        state.sign.Enabled = false
        state.label.Text = ""
        state.portrait.Image = ""
        state.part:SetAttribute("DonoUserId", nil)
        -- Ainda nao ha persistencia de pets; limpa os modelos temporarios.
        for _, slotState in ipairs(state.slots) do
            if slotState.model then slotState.model:Destroy() end
            slotState.model = nil
            slotState.occupied = false
            slotState.prompt.Enabled = true
        end
        for _, waiting in ipairs(Players:GetPlayers()) do
            if waiting ~= player then assignBase(waiting) end
        end
    end
end)
for _, player in ipairs(Players:GetPlayers()) do assignBase(player) end

-- Duas esteiras mais compactas entre o fundo e a entrada do corredor.
-- A superficie ancorada transporta por atrito; as setas sao animadas no cliente.
local BELT_WIDTH, BELT_LENGTH, BELT_SPEED = 12, 380, 18
local BELT_OFFSET = 14
local beltColor = Color3.fromRGB(53, 61, 68)
local arrowColor = Color3.fromRGB(250, 215, 75)
local function arrowStroke(x1, z1, x2, z2, direction)
    local dx, dz = x2 - x1, z2 - z1
    local length = math.sqrt(dx * dx + dz * dz)
    local stroke = makePart("SetaEsteira", Vector3.new(1.2, 0.08, length), Vector3.new((x1 + x2) / 2, 0.84, (z1 + z2) / 2), arrowColor, Enum.Material.SmoothPlastic, false)
    stroke.CFrame = CFrame.new((x1 + x2) / 2, 0.84, (z1 + z2) / 2) * CFrame.Angles(0, math.atan2(dx, dz), 0)
    stroke:SetAttribute("VelocidadeEsteira", BELT_SPEED)
    stroke:SetAttribute("DirecaoEsteira", direction)
end
local function makeBelt(name, x, direction)
    local belt = makePart(name, Vector3.new(BELT_WIDTH, 0.6, BELT_LENGTH), Vector3.new(x, 0.47, 0), beltColor, Enum.Material.Metal, true)
    belt.CustomPhysicalProperties = PhysicalProperties.new(0.7, 1, 0, 100, 1)
    belt.AssemblyLinearVelocity = Vector3.new(0, 0, direction * BELT_SPEED)
    for z = -160, 120, 40 do
        local startZ = z + (direction < 0 and 40 or 0)
        arrowStroke(x - 4, startZ - direction * 4, x, startZ + direction * 4, direction)
        arrowStroke(x + 4, startZ - direction * 4, x, startZ + direction * 4, direction)
    end
end
makeBelt("EsteiraParaOFundo", -BELT_OFFSET, -1)
makeBelt("EsteiraParaOCorredor", BELT_OFFSET, 1)
print("[MapaReferenciaVisual] Mapa, seis bases e duas esteiras criados.")

-- Detector de movimento separado do gameplay.
-- Requer AntiExploit como ModuleScript irmão, com a API Flag(player, reason).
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
