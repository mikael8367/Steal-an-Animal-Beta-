-- Interface administrativa e avisos globais.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("AdminGlobalAnnouncement")
local moderationRemote = ReplicatedStorage:WaitForChild("AdminModeration")
local ADMIN_USERNAMES = {
	["mais9999250"] = true,
	["alerandrosilva1"] = true,
}
local isAdmin = ADMIN_USERNAMES[string.lower(player.Name)] == true

local gui = Instance.new("ScreenGui")
gui.Name = "RoubeMemeAdminGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 50
gui.Parent = player:WaitForChild("PlayerGui")

local function addCorner(object, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
end

local function addStroke(object, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = 0.15
	stroke.Parent = object
end

-- Aviso global: centralizado, na região superior da tela.
local announcement = Instance.new("Frame")
announcement.Name = "GlobalAnnouncement"
announcement.AnchorPoint = Vector2.new(0.5, 0)
announcement.Position = UDim2.new(0.5, 0, 0, -130)
announcement.Size = UDim2.new(0.86, 0, 0, 92)
announcement.BackgroundColor3 = Color3.fromRGB(24, 25, 34)
announcement.BackgroundTransparency = 0.08
announcement.Visible = false
announcement.Parent = gui
addCorner(announcement, 14)
addStroke(announcement, Color3.fromRGB(255, 205, 70), 2)

local announcementTitle = Instance.new("TextLabel")
announcementTitle.BackgroundTransparency = 1
announcementTitle.Position = UDim2.new(0, 14, 0, 8)
announcementTitle.Size = UDim2.new(1, -28, 0, 24)
announcementTitle.Font = Enum.Font.GothamBold
announcementTitle.Text = "AVISO GLOBAL"
announcementTitle.TextColor3 = Color3.fromRGB(255, 211, 91)
announcementTitle.TextSize = 17
announcementTitle.Parent = announcement

local announcementText = Instance.new("TextLabel")
announcementText.BackgroundTransparency = 1
announcementText.Position = UDim2.new(0, 14, 0, 34)
announcementText.Size = UDim2.new(1, -28, 1, -40)
announcementText.Font = Enum.Font.GothamMedium
announcementText.Text = ""
announcementText.TextColor3 = Color3.fromRGB(255, 255, 255)
announcementText.TextSize = 16
announcementText.TextWrapped = true
announcementText.Parent = announcement

local announcementSequence = 0
local statusLabel = nil
local function showAnnouncement(message, sender)
	announcementSequence += 1
	local sequence = announcementSequence
	announcementTitle.Text = "AVISO GLOBAL • " .. tostring(sender or "Administração")
	announcementText.Text = tostring(message)
	announcement.Visible = true
	announcement.Position = UDim2.new(0.5, 0, 0, -130)
	TweenService:Create(announcement, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0, 18)
	}):Play()
	task.delay(7, function()
		if sequence ~= announcementSequence then return end
		local tween = TweenService:Create(announcement, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(0.5, 0, 0, -130)
		})
		tween:Play()
		tween.Completed:Wait()
		if sequence == announcementSequence then announcement.Visible = false end
	end)
end

remote.OnClientEvent:Connect(function(message, senderOrStatus, detail)
	if message then
		showAnnouncement(message, senderOrStatus)
	elseif isAdmin and detail and statusLabel then
		statusLabel.Text = detail
		statusLabel.TextColor3 = senderOrStatus == "SUCESSO" and Color3.fromRGB(100, 230, 140) or Color3.fromRGB(255, 120, 120)
	end
end)

if isAdmin then
	local openButton = Instance.new("TextButton")
	openButton.Name = "AdminOpenButton"
	openButton.AnchorPoint = Vector2.new(1, 0)
	openButton.Position = UDim2.new(1, -14, 0, 14)
	openButton.Size = UDim2.new(0, 112, 0, 40)
	openButton.BackgroundColor3 = Color3.fromRGB(35, 39, 55)
	openButton.Text = "ADMIN"
	openButton.TextColor3 = Color3.fromRGB(255, 215, 100)
	openButton.TextSize = 15
	openButton.Font = Enum.Font.GothamBold
	openButton.Parent = gui
	addCorner(openButton, 10)
	addStroke(openButton, Color3.fromRGB(255, 205, 70), 1.5)

	local panel = Instance.new("Frame")
	panel.Name = "AdminPanel"
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Position = UDim2.new(1, -14, 0, 62)
	panel.Size = UDim2.new(0, 310, 0, 500)
	panel.ClipsDescendants = true
	panel.BackgroundColor3 = Color3.fromRGB(25, 27, 38)
	panel.Visible = false
	panel.Parent = gui
	addCorner(panel, 12)
	addStroke(panel, Color3.fromRGB(255, 205, 70), 1.5)

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.new(0, 14, 0, 10)
	title.Size = UDim2.new(1, -56, 0, 28)
	title.Font = Enum.Font.GothamBold
	title.Text = "PAINEL ADMINISTRATIVO"
	title.TextColor3 = Color3.fromRGB(255, 215, 100)
	title.TextSize = 15
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = panel

	local closeButton = Instance.new("TextButton")
	closeButton.Position = UDim2.new(1, -38, 0, 8)
	closeButton.Size = UDim2.new(0, 28, 0, 28)
	closeButton.BackgroundColor3 = Color3.fromRGB(55, 58, 72)
	closeButton.Text = "X"
	closeButton.TextColor3 = Color3.new(1, 1, 1)
	closeButton.Font = Enum.Font.GothamBold
	closeButton.TextSize = 14
	closeButton.Parent = panel
	addCorner(closeButton, 8)

	local hint = Instance.new("TextLabel")
	hint.BackgroundTransparency = 1
	hint.Position = UDim2.new(0, 14, 0, 46)
	hint.Size = UDim2.new(1, -28, 0, 22)
	hint.Font = Enum.Font.Gotham
	hint.Text = "Comando: mensagem global"
	hint.TextColor3 = Color3.fromRGB(205, 208, 220)
	hint.TextSize = 12
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.Parent = panel

	local messageBox = Instance.new("TextBox")
	messageBox.Name = "GlobalMessageInput"
	messageBox.Position = UDim2.new(0, 14, 0, 76)
	messageBox.Size = UDim2.new(1, -28, 0, 66)
	messageBox.BackgroundColor3 = Color3.fromRGB(39, 42, 56)
	messageBox.PlaceholderText = "Digite a mensagem para todos..."
	messageBox.PlaceholderColor3 = Color3.fromRGB(155, 160, 176)
	messageBox.Text = ""
	messageBox.ClearTextOnFocus = false
	messageBox.MultiLine = true
	messageBox.TextWrapped = true
	messageBox.TextXAlignment = Enum.TextXAlignment.Left
	messageBox.TextYAlignment = Enum.TextYAlignment.Top
	messageBox.Font = Enum.Font.Gotham
	messageBox.TextColor3 = Color3.new(1, 1, 1)
	messageBox.TextSize = 14
	messageBox.Parent = panel
	addCorner(messageBox, 8)

	local sendButton = Instance.new("TextButton")
	sendButton.Position = UDim2.new(0, 14, 0, 151)
	sendButton.Size = UDim2.new(1, -28, 0, 36)
	sendButton.BackgroundColor3 = Color3.fromRGB(54, 145, 91)
	sendButton.Text = "ENVIAR PARA TODOS"
	sendButton.TextColor3 = Color3.new(1, 1, 1)
	sendButton.Font = Enum.Font.GothamBold
	sendButton.TextSize = 13
	sendButton.Parent = panel
	addCorner(sendButton, 8)

	statusLabel = Instance.new("TextLabel")
	statusLabel.BackgroundTransparency = 1
	statusLabel.Position = UDim2.new(0, 14, 0, 188)
	statusLabel.Size = UDim2.new(1, -28, 0, 16)
	statusLabel.Font = Enum.Font.Gotham
	statusLabel.Text = "Somente administradores autorizados."
	statusLabel.TextColor3 = Color3.fromRGB(180, 185, 200)
	statusLabel.TextSize = 10
	statusLabel.TextXAlignment = Enum.TextXAlignment.Left
	statusLabel.Parent = panel


	-- Ferramentas de moderação: a interface só envia pedidos; o servidor decide e executa.
	local moderationTitle = Instance.new("TextLabel")
	moderationTitle.BackgroundTransparency = 1
	moderationTitle.Position = UDim2.new(0, 14, 0, 218)
	moderationTitle.Size = UDim2.new(1, -28, 0, 24)
	moderationTitle.Font = Enum.Font.GothamBold
	moderationTitle.Text = "MODERAÇÃO DE JOGADORES"
	moderationTitle.TextColor3 = Color3.fromRGB(255, 215, 100)
	moderationTitle.TextSize = 13
	moderationTitle.TextXAlignment = Enum.TextXAlignment.Left
	moderationTitle.Parent = panel

	local selectedTarget = nil
	local targetButton = Instance.new("TextButton")
	targetButton.Name = "ModerationTarget"
	targetButton.Position = UDim2.new(0, 14, 0, 246)
	targetButton.Size = UDim2.new(1, -28, 0, 34)
	targetButton.BackgroundColor3 = Color3.fromRGB(39, 42, 56)
	targetButton.Text = "SELECIONAR JOGADOR"
	targetButton.TextColor3 = Color3.new(1, 1, 1)
	targetButton.Font = Enum.Font.GothamBold
	targetButton.TextSize = 12
	targetButton.Parent = panel
	addCorner(targetButton, 8)

	local reasonBox = Instance.new("TextBox")
	reasonBox.Name = "ModerationReason"
	reasonBox.Position = UDim2.new(0, 14, 0, 288)
	reasonBox.Size = UDim2.new(1, -28, 0, 38)
	reasonBox.BackgroundColor3 = Color3.fromRGB(39, 42, 56)
	reasonBox.PlaceholderText = "Motivo da punição"
	reasonBox.PlaceholderColor3 = Color3.fromRGB(155, 160, 176)
	reasonBox.Text = ""
	reasonBox.ClearTextOnFocus = false
	reasonBox.Font = Enum.Font.Gotham
	reasonBox.TextColor3 = Color3.new(1, 1, 1)
	reasonBox.TextSize = 13
	reasonBox.Parent = panel
	addCorner(reasonBox, 8)

	local durationSeconds = 86400
	local durationButton = Instance.new("TextButton")
	durationButton.Name = "BanDuration"
	durationButton.Position = UDim2.new(0, 14, 0, 334)
	durationButton.Size = UDim2.new(1, -28, 0, 30)
	durationButton.BackgroundColor3 = Color3.fromRGB(55, 58, 72)
	durationButton.Text = "DURAÇÃO DO BAN: 1 DIA"
	durationButton.TextColor3 = Color3.new(1, 1, 1)
	durationButton.Font = Enum.Font.GothamBold
	durationButton.TextSize = 11
	durationButton.Parent = panel
	addCorner(durationButton, 8)

	local durationOptions = {
		{ value = 3600, label = "1 HORA" },
		{ value = 86400, label = "1 DIA" },
		{ value = 604800, label = "7 DIAS" },
		{ value = -1, label = "PERMANENTE" },
	}
	local durationIndex = 2
	durationButton.Activated:Connect(function()
		durationIndex = durationIndex % #durationOptions + 1
		local option = durationOptions[durationIndex]
		durationSeconds = option.value
		durationButton.Text = "DURAÇÃO DO BAN: " .. option.label
	end)

	local actionRow = Instance.new("Frame")
	actionRow.BackgroundTransparency = 1
	actionRow.Position = UDim2.new(0, 14, 0, 372)
	actionRow.Size = UDim2.new(1, -28, 0, 36)
	actionRow.Parent = panel

	local kickButton = Instance.new("TextButton")
	kickButton.Name = "KickPlayer"
	kickButton.Size = UDim2.new(0.48, 0, 1, 0)
	kickButton.BackgroundColor3 = Color3.fromRGB(190, 112, 48)
	kickButton.Text = "EXPULSAR"
	kickButton.TextColor3 = Color3.new(1, 1, 1)
	kickButton.Font = Enum.Font.GothamBold
	kickButton.TextSize = 12
	kickButton.Parent = actionRow
	addCorner(kickButton, 8)

	local banButton = Instance.new("TextButton")
	banButton.Name = "BanPlayer"
	banButton.AnchorPoint = Vector2.new(1, 0)
	banButton.Position = UDim2.new(1, 0, 0, 0)
	banButton.Size = UDim2.new(0.48, 0, 1, 0)
	banButton.BackgroundColor3 = Color3.fromRGB(170, 55, 65)
	banButton.Text = "BANIR"
	banButton.TextColor3 = Color3.new(1, 1, 1)
	banButton.Font = Enum.Font.GothamBold
	banButton.TextSize = 12
	banButton.Parent = actionRow
	addCorner(banButton, 8)

	local unbanUserIdBox = Instance.new("TextBox")
	unbanUserIdBox.Name = "UnbanUserId"
	unbanUserIdBox.Position = UDim2.new(0, 14, 0, 416)
	unbanUserIdBox.Size = UDim2.new(1, -28, 0, 32)
	unbanUserIdBox.BackgroundColor3 = Color3.fromRGB(39, 42, 56)
	unbanUserIdBox.PlaceholderText = "UserId do jogador para desbanir"
	unbanUserIdBox.PlaceholderColor3 = Color3.fromRGB(155, 160, 176)
	unbanUserIdBox.Text = ""
	unbanUserIdBox.ClearTextOnFocus = false
	unbanUserIdBox.Font = Enum.Font.Gotham
	unbanUserIdBox.TextColor3 = Color3.new(1, 1, 1)
	unbanUserIdBox.TextSize = 13
	unbanUserIdBox.Parent = panel
	addCorner(unbanUserIdBox, 8)

	local unbanButton = Instance.new("TextButton")
	unbanButton.Name = "UnbanPlayer"
	unbanButton.Position = UDim2.new(0, 14, 0, 454)
	unbanButton.Size = UDim2.new(1, -28, 0, 32)
	unbanButton.BackgroundColor3 = Color3.fromRGB(54, 125, 155)
	unbanButton.Text = "DESBANIR POR USERID"
	unbanButton.TextColor3 = Color3.new(1, 1, 1)
	unbanButton.Font = Enum.Font.GothamBold
	unbanButton.TextSize = 12
	unbanButton.Parent = panel
	addCorner(unbanButton, 8)

	local function availableTargets()
		local list = {}
		for _, candidate in ipairs(Players:GetPlayers()) do
			if candidate ~= player and not ADMIN_USERNAMES[string.lower(candidate.Name)] then
				table.insert(list, candidate)
			end
		end
		table.sort(list, function(a, b) return string.lower(a.Name) < string.lower(b.Name) end)
		return list
	end

	local function refreshTargetSelection()
		local list = availableTargets()
		if #list == 0 then
			selectedTarget = nil
			targetButton.Text = "NENHUM JOGADOR DISPONÍVEL"
			return
		end
		local stillPresent = false
		for _, candidate in ipairs(list) do
			if selectedTarget and candidate.UserId == selectedTarget.UserId then
				stillPresent = true
				break
			end
		end
		if not stillPresent then selectedTarget = list[1] end
		targetButton.Text = "JOGADOR: " .. selectedTarget.Name .. "  •  TOQUE PARA TROCAR"
	end

	targetButton.Activated:Connect(function()
		local list = availableTargets()
		if #list == 0 then
			refreshTargetSelection()
			return
		end
		local currentIndex = 0
		for index, candidate in ipairs(list) do
			if selectedTarget and candidate.UserId == selectedTarget.UserId then currentIndex = index break end
		end
		selectedTarget = list[currentIndex % #list + 1]
		refreshTargetSelection()
	end)

	local moderationBusy = false
	local function sendModeration(action)
		if moderationBusy then return end
		local targetUserId
		if action == "unban" then
			targetUserId = tonumber(unbanUserIdBox.Text)
			if not targetUserId or targetUserId <= 0 or targetUserId % 1 ~= 0 then
				statusLabel.Text = "Digite um UserId numérico válido."
				statusLabel.TextColor3 = Color3.fromRGB(255, 120, 120)
				return
			end
		else
			refreshTargetSelection()
			if not selectedTarget then
				statusLabel.Text = "Não há jogador para selecionar."
				statusLabel.TextColor3 = Color3.fromRGB(255, 120, 120)
				return
			end
			targetUserId = selectedTarget.UserId
		end
		moderationBusy = true
		kickButton.Active = false
		banButton.Active = false
		unbanButton.Active = false
		statusLabel.Text = action == "kick" and "Enviando expulsão..." or (action == "ban" and "Aplicando banimento..." or "Solicitando desbanimento...")
		moderationRemote:FireServer(action, targetUserId, reasonBox.Text, durationSeconds)
		task.delay(2.5, function()
			moderationBusy = false
			kickButton.Active = true
			banButton.Active = true
			unbanButton.Active = true
		end)
	end
	kickButton.Activated:Connect(function() sendModeration("kick") end)
	banButton.Activated:Connect(function() sendModeration("ban") end)
	unbanButton.Activated:Connect(function() sendModeration("unban") end)

	Players.PlayerAdded:Connect(refreshTargetSelection)
	Players.PlayerRemoving:Connect(function(leaving)
		if selectedTarget and selectedTarget.UserId == leaving.UserId then
			selectedTarget = nil
		end
		refreshTargetSelection()
	end)
	refreshTargetSelection()

	moderationRemote.OnClientEvent:Connect(function(success, message)
		if typeof(message) == "string" then
			statusLabel.Text = message
			statusLabel.TextColor3 = success and Color3.fromRGB(100, 230, 140) or Color3.fromRGB(255, 120, 120)
		end
	end)

	local busy = false
	local function sendGlobal()
		if busy then return end
		local message = string.gsub(messageBox.Text, "^%s*(.-)%s*$", "%1")
		if #message == 0 then
			statusLabel.Text = "Digite uma mensagem primeiro."
			statusLabel.TextColor3 = Color3.fromRGB(255, 120, 120)
			return
		end
		if #message > 180 then
			statusLabel.Text = "Limite: 180 caracteres."
			statusLabel.TextColor3 = Color3.fromRGB(255, 120, 120)
			return
		end
		busy = true
		sendButton.Text = "ENVIANDO..."
		remote:FireServer(message)
		messageBox.Text = ""
		task.delay(1, function()
			busy = false
			sendButton.Text = "ENVIAR PARA TODOS"
		end)
	end

	sendButton.Activated:Connect(sendGlobal)
	messageBox.FocusLost:Connect(function(enterPressed)
		if enterPressed then sendGlobal() end
	end)
	openButton.Activated:Connect(function()
		panel.Visible = not panel.Visible
	end)
	closeButton.Activated:Connect(function()
		panel.Visible = false
	end)
end

print("[Roube um Meme Remasterizado] Interface do cliente carregada.")
