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

-- Escalonamento persistente: 1ª infração = 1 dia; 2ª = 7 dias; 3ª = permanente.
-- A contagem fica no DataStore e o banimento é aplicado pelo sistema nativo do Roblox.
local DataStoreService = game:GetService("DataStoreService")
local BanHistoryStore = DataStoreService:GetDataStore("RoubeMeme_AntiExploit_BanHistory_v1")
local BAN_DURATIONS = { 86400, 604800, -1 }

local function recordConfirmedViolation(player, reason)
	if not player or player.Parent ~= Players or isAdmin(player) then return end

	local key = "user_" .. tostring(player.UserId)
	local ok, violationCountOrError = pcall(function()
		return BanHistoryStore:UpdateAsync(key, function(previous)
			local record = typeof(previous) == "table" and previous or {}
			local count = math.max(0, math.floor(tonumber(record.count) or 0)) + 1
			return {
				count = count,
				lastReason = string.sub(tostring(reason or "Atividade não autorizada"), 1, 120),
				lastAt = os.time(),
			}
		end)
	end)

	if not ok or typeof(violationCountOrError) ~= "table" then
		warn("[AntiExploit] Não foi possível salvar a infração de " .. player.Name .. ": " .. tostring(violationCountOrError))
		player:Kick("Atividade suspeita detectada. Entre novamente mais tarde.")
		return
	end

	local count = math.max(1, math.floor(tonumber(violationCountOrError.count) or 1))
	local duration = BAN_DURATIONS[math.min(count, #BAN_DURATIONS)]
	local reasonText = count >= 3 and "Banimento permanente: uso confirmado de comandos não autorizados." or
		(count == 2 and "Banimento de 7 dias: reincidência em atividade não autorizada." or
		"Banimento de 1 dia: atividade não autorizada confirmada.")

	local banOk, banError = pcall(function()
		Players:BanAsync({
			UserIds = { player.UserId },
			Duration = duration,
			DisplayReason = reasonText,
			PrivateReason = "AntiExploit | " .. tostring(reason) .. " | infração " .. tostring(count),
			ExcludeAltAccounts = false,
			ApplyToUniverse = true,
		})
	end)

	if not banOk then
		warn("[AntiExploit] BanAsync falhou para " .. player.Name .. ": " .. tostring(banError))
		player:Kick(reasonText)
	end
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

local function isAdmin(player)
	return player ~= nil and ADMIN_USERNAMES[string.lower(player.Name)] == true
end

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

Players.PlayerRemoving:Connect(function(player)
	lastAnnouncementAt[player] = nil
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
