-- Garante que a entrada e cada respawn usem a base atribuida pelo servidor.
-- MemeGame.server.lua marca BaseSpawn.OwnerUserId ao reservar a base; este
-- script atua separadamente para evitar interferir no runtime de jogo existente.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local WORLD_NAME = "MemeGameRuntime"
local BASE_COUNT = 8
local MAX_WAIT_SECONDS = 45
local POLL_INTERVAL = 0.15
local SPAWN_LOCATION_NAME = "OwnedBaseRespawn"

local characterConnections = {}

local LOBBY_SPAWN_NAME = "UnassignedLobbyRespawn"
local LOBBY_SPAWN_POSITION = Vector3.new(0, 0.5, 0)

local function configureLobbySpawn(spawn)
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.CFrame = CFrame.new(LOBBY_SPAWN_POSITION)
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.CanTouch = false
	spawn.CanQuery = false
	spawn.Transparency = 1
	spawn.Neutral = true
	spawn.AllowTeamChangeOnTouch = false
	spawn.Duration = 0
	return spawn
end

-- Crie o destino seguro antes de conectar jogadores ou iniciar qualquer espera.
local lobbySpawn = Workspace:FindFirstChild(LOBBY_SPAWN_NAME)
if lobbySpawn and lobbySpawn:IsA("SpawnLocation") then
	configureLobbySpawn(lobbySpawn)
else
	if lobbySpawn then
		warn("[BaseSpawn] UnassignedLobbyRespawn existe, mas nao e SpawnLocation; criando spawn separado.")
	end
	lobbySpawn = configureLobbySpawn(Instance.new("SpawnLocation"))
	lobbySpawn.Name = LOBBY_SPAWN_NAME
	lobbySpawn.Parent = Workspace
end

local function findOwnedBaseSpawnNow(player)
	local world = Workspace:FindFirstChild(WORLD_NAME)
	if not world then
		return nil
	end

	for index = 1, BASE_COUNT do
		local base = world:FindFirstChild("PlayerBase_" .. index)
		local spawnPart = base and base:FindFirstChild("BaseSpawn")
		if spawnPart
			and spawnPart:IsA("BasePart")
			and spawnPart:GetAttribute("OwnerUserId") == player.UserId then
			return spawnPart
		end
	end

	return nil
end

local function findOwnedBaseSpawn(player)
	local deadline = os.clock() + MAX_WAIT_SECONDS

	while os.clock() < deadline do
		if player.Parent ~= Players then
			return nil
		end

		local spawnPart = findOwnedBaseSpawnNow(player)
		if spawnPart then
			return spawnPart
		end

		task.wait(POLL_INTERVAL)
	end

	return nil
end

local function getOrCreateRespawnLocation(baseSpawn)
	local base = baseSpawn.Parent
	if not base or not base:IsDescendantOf(Workspace) then
		return nil
	end

	local existing = base:FindFirstChild(SPAWN_LOCATION_NAME)
	if existing then
		if not existing:IsA("SpawnLocation") then
			warn("[BaseSpawn] OwnedBaseRespawn existe, mas nao e SpawnLocation.")
			return nil
		end
		existing.Size = baseSpawn.Size
		existing.CFrame = baseSpawn.CFrame
		existing.Anchored = true
		existing.CanCollide = false
		existing.CanTouch = false
		existing.CanQuery = false
		existing.Transparency = 1
		existing.Neutral = true
		existing.AllowTeamChangeOnTouch = false
		existing.Duration = 0
		return existing
	end

	local respawn = Instance.new("SpawnLocation")
	respawn.Name = SPAWN_LOCATION_NAME
	respawn.Size = baseSpawn.Size
	respawn.CFrame = baseSpawn.CFrame
	respawn.Anchored = true
	respawn.CanCollide = false
	respawn.CanTouch = false
	respawn.CanQuery = false
	respawn.Transparency = 1
	respawn.Neutral = true
	respawn.AllowTeamChangeOnTouch = false
	respawn.Duration = 0
	respawn.Parent = baseSpawn.Parent
	return respawn
end

local function placeCharacterAtOwnedBase(player, character)
	task.spawn(function()
		local humanoid = character:WaitForChild("Humanoid", 10)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if not humanoid or not root then
			warn("[BaseSpawn] Personagem sem Humanoid/root para " .. player.Name)
			return
		end

		-- Protege tambem personagens ja existentes quando este script inicia tarde.
		if player.RespawnLocation == lobbySpawn and not findOwnedBaseSpawnNow(player)
			and player.Parent == Players and player.Character == character then
			local lobbyTarget = lobbySpawn.Position + Vector3.new(0, 3.2, 0)
			character:PivotTo(CFrame.new(lobbyTarget))
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end

		local baseSpawn = findOwnedBaseSpawn(player)
		if not baseSpawn or player.Parent ~= Players or player.Character ~= character then
			if player.Parent == Players and player.Character == character then
				warn("[BaseSpawn] Base propria nao encontrada para " .. player.Name)
			end
			return
		end

		local respawnLocation = getOrCreateRespawnLocation(baseSpawn)
		if not respawnLocation or player.Parent ~= Players or player.Character ~= character then
			return
		end

		player.RespawnLocation = respawnLocation

		-- O spawn visual fica dentro da base; elevar o pivô preserva a altura
		-- já usada pelo runtime principal sobre o piso da base.
		local target = baseSpawn.Position + Vector3.new(0, 3.2, 0)
		if (root.Position - target).Magnitude > 5 then
			character:PivotTo(CFrame.new(target))
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end
	end)
end

local function watchPlayer(player)
	if characterConnections[player] then
		return
	end

	-- Detecta uma base ja reservada sem esperar. Quem ainda nao tem base recebe
	-- o lobby imediatamente, impedindo fallback para outro SpawnLocation neutro.
	local alreadyOwnedSpawn = findOwnedBaseSpawnNow(player)
	if alreadyOwnedSpawn then
		local ownedRespawn = getOrCreateRespawnLocation(alreadyOwnedSpawn)
		if ownedRespawn then
			player.RespawnLocation = ownedRespawn
		else
			player.RespawnLocation = lobbySpawn
		end
	else
		player.RespawnLocation = lobbySpawn
	end

	characterConnections[player] = player.CharacterAdded:Connect(function(character)
		placeCharacterAtOwnedBase(player, character)
	end)

	if player.Character then
		placeCharacterAtOwnedBase(player, player.Character)
	end
end

Players.PlayerAdded:Connect(watchPlayer)
Players.PlayerRemoving:Connect(function(player)
	local connection = characterConnections[player]
	if connection then
		connection:Disconnect()
		characterConnections[player] = nil
	end
end)

for _, player in ipairs(Players:GetPlayers()) do
	watchPlayer(player)
end
