-- Interface administrativa e avisos globais.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("AdminGlobalAnnouncement")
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
	panel.Size = UDim2.new(0, 300, 0, 210)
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
