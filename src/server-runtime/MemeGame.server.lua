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
local WIDTH, DEPTH, TILE = 260, 180, 20
local CORRIDOR_WIDTH, CORRIDOR_LENGTH = 220, 140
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
print("[MapaReferenciaVisual] Mapa retangular e corredor largo aberto criados.")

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
