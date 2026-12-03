-- Mapa de teste temporário: base plana, plataforma central e spawn.
-- Este arquivo é mapeado como Script dentro de ServerScriptService.

local Players = game:GetService("Players")
local MessagingService = game:GetService("MessagingService")
local TeleportService = game:GetService("TeleportService")

local UPDATE_TOPIC = "roube-meme-live-update"
local updateInProgress = false
local retryCounts = {}

local function teleportPlayers(playerList)
	local validPlayers = {}

	for _, player in ipairs(playerList) do
		if player and player.Parent == Players then
			table.insert(validPlayers, player)
		end
	end

	if #validPlayers == 0 then
		return
	end

	local ok, err = pcall(function()
		-- O Roblox procura outro servidor público para receber os jogadores.
		-- Isso aplica a versão recém-publicada sem exigir que eles saiam manualmente.
		TeleportService:TeleportAsync(game.PlaceId, validPlayers)
	end)

	if not ok then
		warn("[Roube um Meme Remasterizado] Falha ao encaminhar jogadores para a versão nova: " .. tostring(err))
	end
end

local function beginLiveUpdate(version)
	if updateInProgress then
		return
	end

	updateInProgress = true
	print(("[Roube um Meme Remasterizado] Atualização %s recebida; encaminhando jogadores para servidores atualizados.")
		:format(tostring(version)))

	task.delay(2, function()
		teleportPlayers(Players:GetPlayers())
	end)
end

-- Se um jogador entrar no servidor antigo durante a migração, encaminha-o também.
Players.PlayerAdded:Connect(function(player)
	if updateInProgress then
		task.defer(teleportPlayers, { player })
	end
end)

-- Uma falha temporária de teleporte não deve deixar o jogador preso no servidor antigo.
TeleportService.TeleportInitFailed:Connect(function(player, result, errorMessage)
	if not updateInProgress or not player or player.Parent ~= Players then
		return
	end

	local attempts = retryCounts[player] or 0
	if attempts >= 2 then
		warn(("[Roube um Meme Remasterizado] Não foi possível migrar %s após tentativas: %s (%s)")
			:format(player.Name, tostring(result), tostring(errorMessage)))
		return
	end

	retryCounts[player] = attempts + 1
	task.delay(5, function()
		if player.Parent == Players then
			teleportPlayers({ player })
		end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	retryCounts[player] = nil
end)

-- O GitHub Actions publica uma mensagem Open Cloud após publicar o novo place.
local subscribed, subscriptionOrError = pcall(function()
	return MessagingService:SubscribeAsync(UPDATE_TOPIC, function(message)
		local version = tostring(message.Data or "")
		if not version:match("^%d+$") then
			warn("[Roube um Meme Remasterizado] Mensagem de atualização inválida ignorada.")
			return
		end

		beginLiveUpdate(version)
	end)
end)

if subscribed then
	print("[Roube um Meme Remasterizado] Listener de atualização ao vivo conectado.")
else
	warn("[Roube um Meme Remasterizado] Não foi possível assinar o tópico de atualização: " .. tostring(subscriptionOrError))
end

local function getOrCreatePart(name, className)
	local existing = workspace:FindFirstChild(name)

	if existing then
		if not existing:IsA(className) then
			error(("[Roube um Meme Remasterizado] '%s' existe como %s; esperado %s.")
				:format(name, existing.ClassName, className))
		end
		return existing
	end

	local instance = Instance.new(className)
	instance.Name = name
	instance.Parent = workspace
	return instance
end

local base = getOrCreatePart("TestBase", "Part")
base.Anchored = true
base.CanCollide = true
base.Size = Vector3.new(200, 1, 200)
base.Position = Vector3.new(0, -0.5, 0)
base.Material = Enum.Material.Grass
base.Color = Color3.fromRGB(91, 154, 76)
base.TopSurface = Enum.SurfaceType.Smooth
base.BottomSurface = Enum.SurfaceType.Smooth

local platform = getOrCreatePart("CentralTestPlatform", "Part")
platform.Anchored = true
platform.CanCollide = true
platform.Size = Vector3.new(48, 2, 48)
platform.Position = Vector3.new(0, 1, 0)
platform.Material = Enum.Material.Concrete
platform.Color = Color3.fromRGB(90, 90, 96)
platform.TopSurface = Enum.SurfaceType.Smooth
platform.BottomSurface = Enum.SurfaceType.Smooth

local spawn = getOrCreatePart("CentralTestSpawn", "SpawnLocation")
spawn.Anchored = true
spawn.CanCollide = true
spawn.Neutral = true
spawn.AllowTeamChangeOnTouch = false
spawn.Size = Vector3.new(8, 1, 8)
spawn.Position = Vector3.new(0, 2.5, 0)
spawn.Material = Enum.Material.Neon
spawn.Color = Color3.fromRGB(70, 190, 110)
spawn.Transparency = 0.15
spawn.Duration = 0

print("[Roube um Meme Remasterizado] TestBase, CentralTestPlatform e CentralTestSpawn criados.")
