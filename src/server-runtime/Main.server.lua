-- Servidor principal: mapa de teste, migração de versão e painel administrativo.
local Players = game:GetService("Players")
local MessagingService = game:GetService("MessagingService")
local TeleportService = game:GetService("TeleportService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local UPDATE_TOPIC = "roube-meme-live-update"
local ANNOUNCEMENT_TOPIC = "roube-meme-global-announcement"
local ADMIN_USERNAMES = {
	["mais9999250"] = true,
	["alerandrosilva1"] = true,
}
local MAX_MESSAGE_LENGTH = 180
local ANNOUNCEMENT_COOLDOWN = 10
local lastAnnouncementAt = {}
local lastRemoteCallAt = {}
local lastUnauthorizedLogAt = {}
local unauthorizedAttempts = {}
local REMOTE_CALL_INTERVAL = 0.25
local UNAUTHORIZED_LOG_INTERVAL = 30
local UNAUTHORIZED_ATTEMPTS_TO_CONFIRM = 3
local UNAUTHORIZED_WINDOW_SECONDS = 15
local updateInProgress = false
local AntiExploit = require(script.Parent:WaitForChild("AntiExploit"))

local function isAdmin(player)
	return AntiExploit.IsAdmin(player)
end

local function recordConfirmedViolation(player, reason)
	return AntiExploit.Flag(player, reason)
end

local function registerUnauthorizedRemoteAttempt(player)
	local now = os.clock()
	local state = unauthorizedAttempts[player]
	if not state or now - state.startedAt > UNAUTHORIZED_WINDOW_SECONDS then
		state = { startedAt = now, count = 0 }
		unauthorizedAttempts[player] = state
	end
	state.count += 1

	if state.count >= UNAUTHORIZED_ATTEMPTS_TO_CONFIRM then
		unauthorizedAttempts[player] = nil
		recordConfirmedViolation(player, "Tentativas repetidas de usar o RemoteEvent administrativo sem permissão")
	end
end
local retryCounts = {}

local announcementRemote = ReplicatedStorage:FindFirstChild("AdminGlobalAnnouncement")
if announcementRemote and not announcementRemote:IsA("RemoteEvent") then
	error("[Admin] AdminGlobalAnnouncement existe, mas não é RemoteEvent.")
end
if not announcementRemote then
	announcementRemote = Instance.new("RemoteEvent")
	announcementRemote.Name = "AdminGlobalAnnouncement"
	announcementRemote.Parent = ReplicatedStorage
end

local function displayAnnouncement(message, senderName)
	announcementRemote:FireAllClients(message, senderName)
end

local function subscribeToAnnouncements()
	local ok, result = pcall(function()
		return MessagingService:SubscribeAsync(ANNOUNCEMENT_TOPIC, function(packet)
			local data = packet.Data
			if typeof(data) ~= "table" then return end
			local message = data.message
			local sender = data.sender
			if typeof(message) ~= "string" or #message == 0 or #message > MAX_MESSAGE_LENGTH then return end
			if typeof(sender) ~= "string" then sender = "Administração" end
			displayAnnouncement(message, sender)
		end)
	end)
	if ok then
		print("[Admin] Recebimento de avisos globais conectado.")
	else
		warn("[Admin] Falha ao assinar avisos globais: " .. tostring(result))
	end
end
subscribeToAnnouncements()

announcementRemote.OnServerEvent:Connect(function(player, rawMessage)
	-- RemoteEvents podem ser chamados diretamente por clientes modificados.
	-- A autorização é sempre verificada no servidor, nunca confiando na interface.
	if not player or player.Parent ~= Players then return end

	local now = os.clock()
	local previousCall = lastRemoteCallAt[player]
	if previousCall and now - previousCall < REMOTE_CALL_INTERVAL then
		return
	end
	lastRemoteCallAt[player] = now

	if not isAdmin(player) then
		local previousLog = lastUnauthorizedLogAt[player]
		if not previousLog or now - previousLog >= UNAUTHORIZED_LOG_INTERVAL then
			lastUnauthorizedLogAt[player] = now
			warn("[AntiExploit] Tentativa não autorizada bloqueada: " .. player.Name .. " (UserId " .. tostring(player.UserId) .. ")")
		end
		registerUnauthorizedRemoteAttempt(player)
		return
	end
	if typeof(rawMessage) ~= "string" then return end
	local message = string.gsub(rawMessage, "^%s*(.-)%s*$", "%1")
	if #message == 0 or #message > MAX_MESSAGE_LENGTH then
		announcementRemote:FireClient(player, nil, "ERRO", "A mensagem deve ter entre 1 e 180 caracteres.")
		return
	end

	local now = os.clock()
	if lastAnnouncementAt[player] and now - lastAnnouncementAt[player] < ANNOUNCEMENT_COOLDOWN then
		announcementRemote:FireClient(player, nil, "ERRO", "Aguarde alguns segundos antes de enviar outro aviso.")
		return
	end
	lastAnnouncementAt[player] = now

	-- Toda mensagem enviada por jogador é filtrada antes de ser exibida publicamente.
	local filterOk, filteredOrError = pcall(function()
		local filterResult = TextService:FilterStringAsync(message, player.UserId)
		return filterResult:GetNonChatStringForBroadcastAsync()
	end)
	if not filterOk then
		warn("[Admin] Não foi possível filtrar o aviso: " .. tostring(filteredOrError))
		announcementRemote:FireClient(player, nil, "ERRO", "Não foi possível validar a mensagem. Tente novamente.")
		return
	end

	local filteredMessage = filteredOrError
	if typeof(filteredMessage) ~= "string" or #filteredMessage == 0 then
		announcementRemote:FireClient(player, nil, "ERRO", "A mensagem não passou pela validação.")
		return
	end

	local payload = {
		message = string.sub(filteredMessage, 1, MAX_MESSAGE_LENGTH),
		sender = player.Name,
	}
	local publishOk, publishError = pcall(function()
		MessagingService:PublishAsync(ANNOUNCEMENT_TOPIC, payload)
	end)
	if not publishOk then
		warn("[Admin] Falha ao enviar aviso global: " .. tostring(publishError))
		announcementRemote:FireClient(player, nil, "ERRO", "Falha ao enviar para os servidores. Verifique o MessagingService.")
		return
	end
	announcementRemote:FireClient(player, nil, "SUCESSO", "Mensagem global enviada.")
end)


-- Moderação manual pelo painel: autorização, alvo e parâmetros são validados no servidor.
local moderationRemote = ReplicatedStorage:FindFirstChild("AdminModeration")
if moderationRemote and not moderationRemote:IsA("RemoteEvent") then
	error("[Admin] AdminModeration existe, mas não é RemoteEvent.")
end
if not moderationRemote then
	moderationRemote = Instance.new("RemoteEvent")
	moderationRemote.Name = "AdminModeration"
	moderationRemote.Parent = ReplicatedStorage
end

local moderationLastCall = {}
local moderationRequestLastAt = {}
local MODERATION_COOLDOWN = 2
local MODERATION_REQUEST_INTERVAL = 0.35
local ALLOWED_BAN_DURATIONS = {
	[3600] = true,
	[86400] = true,
	[604800] = true,
	[-1] = true,
}

moderationRemote.OnServerEvent:Connect(function(admin, action, targetUserId, rawReason, duration)
	if not admin or admin.Parent ~= Players then
		return
	end

	-- Limite de entrada independente do cooldown da ação: protege contra spam de RemoteEvent.
	local requestNow = os.clock()
	local previousRequest = moderationRequestLastAt[admin]
	if previousRequest and requestNow - previousRequest < MODERATION_REQUEST_INTERVAL then
		return
	end
	moderationRequestLastAt[admin] = requestNow

	if not isAdmin(admin) then
		if admin and admin.Parent == Players then
			registerUnauthorizedRemoteAttempt(admin)
		end
		return
	end

	local now = os.clock()
	if moderationLastCall[admin] and now - moderationLastCall[admin] < MODERATION_COOLDOWN then
		moderationRemote:FireClient(admin, false, "Aguarde antes de executar outra ação.")
		return
	end
	moderationLastCall[admin] = now

	if action ~= "kick" and action ~= "ban" and action ~= "unban" then
		moderationRemote:FireClient(admin, false, "Ação de moderação inválida.")
		return
	end
	if typeof(targetUserId) ~= "number" or targetUserId <= 0 or targetUserId % 1 ~= 0 then
		moderationRemote:FireClient(admin, false, "UserId inválido. Informe um número positivo.")
		return
	end

	-- Desbanimento aceita jogadores offline e sempre vale para toda a experiência.
	if action == "unban" then
		local unbanOk, unbanError = pcall(function()
			Players:UnbanAsync({
				UserIds = { targetUserId },
				ApplyToUniverse = true,
			})
		end)
		if not unbanOk then
			warn(("[Admin] UnbanAsync falhou para UserId %d: %s"):format(targetUserId, tostring(unbanError)))
			moderationRemote:FireClient(admin, false, "O Roblox não concluiu o desbanimento. Confira BanningEnabled e tente novamente.")
			return
		end
		warn(("[Admin] %s desbaniu UserId %d da experiência."):format(admin.Name, targetUserId))
		moderationRemote:FireClient(admin, true, "Desbanimento solicitado para UserId " .. tostring(targetUserId) .. ".")
		return
	end

	local target = Players:GetPlayerByUserId(targetUserId)
	if not target then
		moderationRemote:FireClient(admin, false, "Esse jogador não está mais no servidor.")
		return
	end
	if target == admin or AntiExploit.IsProtectedAdmin(target) then
		moderationRemote:FireClient(admin, false, "Você não pode punir esse administrador.")
		return
	end

	if typeof(rawReason) ~= "string" then rawReason = "" end
	local reason = string.sub(string.gsub(rawReason, "^%s*(.-)%s*$", "%1"), 1, 120)
	if #reason == 0 then reason = "Quebra das regras do jogo" end

	local filterOk, filteredOrError = pcall(function()
		local result = TextService:FilterStringAsync(reason, admin.UserId)
		return result:GetNonChatStringForBroadcastAsync()
	end)
	if not filterOk or typeof(filteredOrError) ~= "string" or #filteredOrError == 0 then
		moderationRemote:FireClient(admin, false, "Não foi possível validar o motivo. Tente novamente.")
		warn("[Admin] Filtro de motivo falhou: " .. tostring(filteredOrError))
		return
	end
	local filteredReason = string.sub(filteredOrError, 1, 120)

	if action == "kick" then
		local ok, err = pcall(function()
			target:Kick("Você foi expulso da experiência. Motivo: " .. filteredReason)
		end)
		if not ok then
			warn("[Admin] Falha ao expulsar " .. target.Name .. ": " .. tostring(err))
			moderationRemote:FireClient(admin, false, "Não foi possível expulsar o jogador.")
			return
		end
		warn(("[Admin] %s expulsou %s (%d). Motivo: %s"):format(admin.Name, target.Name, target.UserId, filteredReason))
		moderationRemote:FireClient(admin, true, "Jogador expulso: " .. target.Name)
		return
	end

	if typeof(duration) ~= "number" or not ALLOWED_BAN_DURATIONS[duration] then
		moderationRemote:FireClient(admin, false, "Duração de banimento inválida.")
		return
	end

	local banOk, banError = pcall(function()
		Players:BanAsync({
			UserIds = { target.UserId },
			Duration = duration,
			DisplayReason = "Banimento administrativo: " .. filteredReason,
			PrivateReason = ("Painel administrativo | Admin: %s (%d) | Motivo: %s"):format(admin.Name, admin.UserId, filteredReason),
			ExcludeAltAccounts = false,
			ApplyToUniverse = true,
		})
	end)
	if not banOk then
		warn("[Admin] BanAsync falhou para " .. target.Name .. ": " .. tostring(banError))
		moderationRemote:FireClient(admin, false, "O Roblox recusou o banimento. Confira BanningEnabled.")
		return
	end

	warn(("[Admin] %s baniu %s (%d) por %s segundos. Motivo: %s"):format(admin.Name, target.Name, target.UserId, tostring(duration), filteredReason))
	moderationRemote:FireClient(admin, true, "Banimento aplicado: " .. target.Name)
end)

Players.PlayerRemoving:Connect(function(player)
	lastAnnouncementAt[player] = nil
	moderationLastCall[player] = nil
	moderationRequestLastAt[player] = nil
	lastRemoteCallAt[player] = nil
	lastUnauthorizedLogAt[player] = nil
	unauthorizedAttempts[player] = nil
	retryCounts[player] = nil
end)

local function teleportPlayers(playerList)
	local validPlayers = {}
	for _, player in ipairs(playerList) do
		if player and player.Parent == Players then
			table.insert(validPlayers, player)
		end
	end
	if #validPlayers == 0 then return end
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, validPlayers)
	end)
	if not ok then
		warn("[Roube um Meme Remasterizado] Falha ao encaminhar jogadores: " .. tostring(err))
	end
end

local function beginLiveUpdate(version)
	if updateInProgress then return end
	updateInProgress = true
	print(("[Roube um Meme Remasterizado] Atualização %s recebida; encaminhando jogadores."):format(tostring(version)))
	task.delay(2, function()
		teleportPlayers(Players:GetPlayers())
	end)
end

Players.PlayerAdded:Connect(function(player)
	if updateInProgress then
		task.defer(teleportPlayers, { player })
	end
end)

TeleportService.TeleportInitFailed:Connect(function(player, result, errorMessage)
	if not updateInProgress or not player or player.Parent ~= Players then return end
	local attempts = retryCounts[player] or 0
	if attempts >= 2 then
		warn(("[Roube um Meme Remasterizado] Falha ao migrar %s: %s (%s)"):format(player.Name, tostring(result), tostring(errorMessage)))
		return
	end
	retryCounts[player] = attempts + 1
	task.delay(5, function()
		if player.Parent == Players then teleportPlayers({ player }) end
	end)
end)

local subscribed, subscriptionOrError = pcall(function()
	return MessagingService:SubscribeAsync(UPDATE_TOPIC, function(message)
		local version = tostring(message.Data or "")
		if version:match("^%d+$") then
			beginLiveUpdate(version)
		else
			warn("[Roube um Meme Remasterizado] Mensagem de atualização inválida ignorada.")
		end
	end)
end)
if subscribed then
	print("[Roube um Meme Remasterizado] Listener de atualização ao vivo conectado.")
else
	warn("[Roube um Meme Remasterizado] Não foi possível assinar atualizações: " .. tostring(subscriptionOrError))
end

local function getOrCreatePart(name, className)
	local existing = workspace:FindFirstChild(name)
	if existing then
		if not existing:IsA(className) then
			error(("[Roube um Meme Remasterizado] '%s' existe como %s; esperado %s."):format(name, existing.ClassName, className))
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

print("[Roube um Meme Remasterizado] Mapa de teste criado; painel administrativo carregado.")
