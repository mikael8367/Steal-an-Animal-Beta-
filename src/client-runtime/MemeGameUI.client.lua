local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local Workspace = game:GetService('Workspace')
local TweenService = game:GetService('TweenService')
local HttpService = game:GetService('HttpService')
local player = Players.LocalPlayer
if not player then return end
local playerGui = player:WaitForChild('PlayerGui')
local GUI_NAME = 'MemeGameMobileHUD'
local existingGui = playerGui:FindFirstChild(GUI_NAME)
if existingGui then existingGui:Destroy() end

local COLORS = {
 panel = Color3.fromRGB(30, 66, 48), stroke = Color3.fromRGB(12, 20, 19),
 card = Color3.fromRGB(67, 171, 85), accent = Color3.fromRGB(173, 255, 96),
 blue = Color3.fromRGB(53, 145, 232), text = Color3.fromRGB(255, 255, 255),
 muted = Color3.fromRGB(211, 231, 214), selected = Color3.fromRGB(54, 150, 226),
 disabled = Color3.fromRGB(85, 95, 89), warning = Color3.fromRGB(255, 197, 62),
}
local CAPACITY_BY_LEVEL = { [1] = 5, [2] = 7, [3] = 13 }
-- Apenas apresentação; o servidor mantém preços e valida todas as compras.
local BASE_UPGRADE_COST = { [1] = 150, [2] = 450 }
local TREADMILL_COST_BASE, TREADMILL_COST_STEP, MAX_TREADMILL_LEVEL = 20, 25, 8
local NEARBY_RADIUS = 50
local function corner(parent, radius)
 local item = Instance.new('UICorner')
 item.CornerRadius = UDim.new(0, radius)
 item.Parent = parent
end
local function label(parent, name, text, size, position, font, color)
 local item = Instance.new('TextLabel')
 item.Name = name
 item.BackgroundTransparency = 1
 item.BorderSizePixel = 0
 item.Position = position
 item.Size = size
 item.Font = font or Enum.Font.Gotham
 item.Text = text
 item.TextColor3 = color or COLORS.text
 item.TextStrokeColor3 = COLORS.stroke
 item.TextStrokeTransparency = 0.72
 item.TextXAlignment = Enum.TextXAlignment.Left
 item.TextYAlignment = Enum.TextYAlignment.Center
 item.TextWrapped = true
 item.TextScaled = true
 item.Active = false
 item.Selectable = false
 local limit = Instance.new('UITextSizeConstraint')
 limit.MinTextSize = 9
 limit.MaxTextSize = 18
 limit.Parent = item
 item.Parent = parent
 return item
end
local function button(parent, name, text, size, position)
 local item = Instance.new('TextButton')
 item.Name = name
 item.Size = size
 item.Position = position
 item.BackgroundColor3 = COLORS.card
 item.BorderSizePixel = 0
 item.Font = Enum.Font.GothamBold
 item.Text = text
 item.TextColor3 = COLORS.text
 item.TextStrokeColor3 = COLORS.stroke
 item.TextStrokeTransparency = 0.58
 item.TextScaled = true
 item.TextWrapped = true
 item.AutoButtonColor = false
 item.Active = true
 item.Selectable = true
 item.ZIndex = 3
 local limit = Instance.new('UITextSizeConstraint')
 limit.MinTextSize = 10
 limit.MaxTextSize = 17
 limit.Parent = item
 corner(item, 6)
 local outline = Instance.new('UIStroke')
 outline.Color = COLORS.stroke
 outline.Thickness = 2
 outline.Transparency = 0.05
 outline.Parent = item
 item.Parent = parent
 local pressScale = Instance.new('UIScale')
 pressScale.Scale = 1
 pressScale.Parent = item
 item.Activated:Connect(function()
  TweenService:Create(pressScale, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.96 }):Play()
  task.delay(0.08, function()
   if pressScale.Parent then
    TweenService:Create(pressScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
   end
  end)
 end)
 return item
end
local function formatValue(value)
 if typeof(value) == 'number' then
  if value ~= value or math.abs(value) == math.huge then return '—' end
  if value % 1 == 0 then return tostring(math.floor(value)) end
  return string.format('%.1f', value)
 end
 if typeof(value) == 'string' and value ~= '' then return string.sub(value, 1, 12) end
 return 'Aguardando'
end
local function safeNumber(value)
 if type(value) ~= 'number' then return nil end
 local numberValue = value :: number
 if numberValue ~= numberValue or math.abs(numberValue) == math.huge then return nil end
 return numberValue
end

local gui = Instance.new('ScreenGui')
gui.Name = GUI_NAME
gui.ResetOnSpawn = false
gui.DisplayOrder = 1
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.IgnoreGuiInset = false
gui.Parent = playerGui
local panel = Instance.new('Frame')
panel.Name = 'InfoPanel'
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.new(0.5, 0, 0, 10)
panel.Size = UDim2.new(0.92, 0, 0, 96)
panel.BackgroundColor3 = COLORS.panel
panel.BackgroundTransparency = 0.08
panel.BorderSizePixel = 0
panel.Active = false
panel.Selectable = false
panel.Parent = gui
corner(panel, 16)
local panelStroke = Instance.new('UIStroke')
panelStroke.Color = COLORS.stroke
panelStroke.Thickness = 1.25
panelStroke.Transparency = 0.2
panelStroke.Parent = panel
local padding = Instance.new('UIPadding')
padding.PaddingTop = UDim.new(0, 8)
padding.PaddingBottom = UDim.new(0, 8)
padding.PaddingLeft = UDim.new(0, 12)
padding.PaddingRight = UDim.new(0, 12)
padding.Parent = panel
local title = label(panel, 'Title', 'ROUBE UM MEME', UDim2.new(1, 0, 0, 25), UDim2.new(0, 0, 0, 0), Enum.Font.GothamBold, COLORS.accent)
title.TextXAlignment = Enum.TextXAlignment.Center
local statsRow = Instance.new('Frame')
statsRow.Name = 'Stats'
statsRow.BackgroundTransparency = 1
statsRow.BorderSizePixel = 0
statsRow.Position = UDim2.new(0, 0, 0, 27)
statsRow.Size = UDim2.new(1, 0, 0, 38)
statsRow.Active = false
statsRow.Parent = panel
local statsLayout = Instance.new('UIListLayout')
statsLayout.FillDirection = Enum.FillDirection.Horizontal
statsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
statsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
statsLayout.SortOrder = Enum.SortOrder.LayoutOrder
statsLayout.Padding = UDim.new(0, 7)
statsLayout.Parent = statsRow
local values = {}
for index, definition in ipairs({ { key = 'memes', title = '🧠 MEMES' }, { key = 'level', title = '⚡ ESTEIRA' } }) do
 local card = Instance.new('Frame')
 card.Name = definition.key .. 'Card'
 card.LayoutOrder = index
 card.Size = UDim2.new(0.5, -4, 1, 0)
 card.BackgroundColor3 = index == 1 and Color3.fromRGB(52, 137, 70) or Color3.fromRGB(44, 112, 187)
 card.BorderSizePixel = 0
 card.Active = false
 card.Selectable = false
 card.Parent = statsRow
 corner(card, 9)
 local cardStroke = Instance.new('UIStroke')
 cardStroke.Color = COLORS.stroke
 cardStroke.Thickness = 1.5
 cardStroke.Parent = card
 local heading = label(card, 'Label', definition.title, UDim2.new(1, -8, 0.4, 0), UDim2.new(0, 4, 0, 2), Enum.Font.GothamBold, COLORS.muted)
 heading.TextXAlignment = Enum.TextXAlignment.Center
 local value = label(card, 'Value', 'Aguardando', UDim2.new(1, -8, 0.5, 0), UDim2.new(0, 4, 0.44, 0), Enum.Font.GothamBold, COLORS.text)
 value.TextXAlignment = Enum.TextXAlignment.Center
 values[definition.key] = value
end
local helpHeading = label(panel, 'HelpHeading', 'PEGUE MEMES  •  LEVE À BASE  •  CORRA NA ESTEIRA', UDim2.new(1, 0, 0, 16), UDim2.new(0, 0, 0, 68), Enum.Font.GothamBold, COLORS.accent)
helpHeading.TextXAlignment = Enum.TextXAlignment.Center
local instructions = label(panel, 'Instructions', '', UDim2.new(1, 0, 0, 68), UDim2.new(0, 0, 0, 98), Enum.Font.GothamMedium, COLORS.text)
instructions.Visible = false
instructions.Text = table.concat({ '• Pegue memes pelo mapa e fuja das criaturas.', '• Leve os memes até sua base.', '• Corra na esteira para ganhar velocidade.' }, string.char(10))
instructions.TextXAlignment = Enum.TextXAlignment.Left
instructions.TextYAlignment = Enum.TextYAlignment.Top
instructions.TextScaled = false
instructions.TextSize = 13
local resetLabel = label(panel, 'ResetTimer', 'Reinício da área: aguardando dados', UDim2.new(1, 0, 0, 19), UDim2.new(0, 0, 1, -20), Enum.Font.GothamBold, COLORS.muted)
resetLabel.TextXAlignment = Enum.TextXAlignment.Center
resetLabel.TextScaled = false
resetLabel.TextSize = 11
resetLabel.Parent = gui
resetLabel.AnchorPoint = Vector2.new(0, 1)
resetLabel.Position = UDim2.new(0, 10, 1, -104)
resetLabel.Size = UDim2.new(0, 190, 0, 42)
resetLabel.BackgroundColor3 = COLORS.panel
resetLabel.BackgroundTransparency = 0.08
resetLabel.BorderSizePixel = 0
resetLabel.Text = 'Área: aguardando dados'
resetLabel.TextWrapped = false
resetLabel.TextSize = 10
resetLabel.ZIndex = 2
corner(resetLabel, 12)
local resetStroke = Instance.new('UIStroke')
resetStroke.Color = COLORS.stroke
resetStroke.Thickness = 1
resetStroke.Transparency = 0.25
resetStroke.Parent = resetLabel
local shopToggle = button(gui, 'ShopToggle', '🛒  LOJA', UDim2.new(0, 112, 0, 38), UDim2.new(0, 10, 0, 108))
shopToggle.AnchorPoint = Vector2.new(0, 0)
shopToggle.BackgroundColor3 = Color3.fromRGB(47, 171, 79)
shopToggle.TextSize = 18
local indexToggle = button(gui, 'IndexToggle', '📖  ÍNDICE', UDim2.new(0, 112, 0, 38), UDim2.new(0, 10, 0, 152))
indexToggle.AnchorPoint = Vector2.new(0, 0)
indexToggle.BackgroundColor3 = COLORS.blue
indexToggle.TextSize = 16
local bottomStats = Instance.new('Frame')
bottomStats.Name = 'CoinsAndSpeed'
bottomStats.AnchorPoint = Vector2.new(1, 1)
bottomStats.Position = UDim2.new(1, -12, 1, -104)
bottomStats.Size = UDim2.new(0, 190, 0, 42)
bottomStats.BackgroundColor3 = COLORS.panel
bottomStats.BackgroundTransparency = 0.08
bottomStats.BorderSizePixel = 0
bottomStats.Active = false
bottomStats.Selectable = false
bottomStats.Parent = gui
corner(bottomStats, 12)
local bottomStroke = Instance.new('UIStroke')
bottomStroke.Color = COLORS.stroke
bottomStroke.Thickness = 1
bottomStroke.Transparency = 0.25
bottomStroke.Parent = bottomStats
local coinsValue = label(bottomStats, 'CoinsValue', '🪙 Moedas: …', UDim2.new(0.5, -8, 1, -8), UDim2.new(0, 8, 0, 4), Enum.Font.GothamBold, COLORS.accent)
coinsValue.TextXAlignment = Enum.TextXAlignment.Center
local speedValue = label(bottomStats, 'SpeedValue', '⚡ Vel.: …', UDim2.new(0.5, -8, 1, -8), UDim2.new(0.5, 0, 0, 4), Enum.Font.GothamBold, COLORS.text)
speedValue.TextXAlignment = Enum.TextXAlignment.Center

local shop = Instance.new('Frame')
shop.Name = 'ShopPanel'
shop.AnchorPoint = Vector2.new(0.5, 0.5)
shop.Position = UDim2.new(0.5, 0, 0.52, 0)
shop.Size = UDim2.new(0.92, 0, 0, 388)
shop.BackgroundColor3 = COLORS.panel
shop.BackgroundTransparency = 0.03
shop.BorderSizePixel = 0
shop.Active = false
shop.Selectable = false
shop.Visible = false
shop.ZIndex = 2
shop.Parent = gui
corner(shop, 15)
local shopStroke = Instance.new('UIStroke')
shopStroke.Color = COLORS.stroke
shopStroke.Thickness = 1.4
shopStroke.Parent = shop
local shopTitle = label(shop, 'ShopTitle', 'LOJA', UDim2.new(1, -46, 0, 28), UDim2.new(0, 12, 0, 8), Enum.Font.GothamBold, COLORS.accent)
shopTitle.ZIndex = 3
local closeButton = button(shop, 'CloseShop', '✕', UDim2.new(0, 34, 0, 32), UDim2.new(1, -42, 0, 6))
closeButton.ZIndex = 4
local baseInfo = label(shop, 'BaseInfo', 'Base: aguardando dados', UDim2.new(1, -20, 0, 20), UDim2.new(0, 10, 0, 40), Enum.Font.Gotham, COLORS.muted)
baseInfo.ZIndex = 3
local baseUpgrade = button(shop, 'UpgradeBase', 'Melhorar base', UDim2.new(0.48, -5, 0, 40), UDim2.new(0, 10, 0, 64))
local treadmillUpgrade = button(shop, 'UpgradeTreadmill', 'Melhorar esteira', UDim2.new(0.48, -5, 0, 40), UDim2.new(0.52, 0, 0, 64))
baseUpgrade.ZIndex = 3
treadmillUpgrade.ZIndex = 3
local inventoryHeading = label(shop, 'InventoryHeading', 'Memes guardados — selecione um', UDim2.new(1, -18, 0, 19), UDim2.new(0, 10, 0, 112), Enum.Font.GothamBold, COLORS.text)
inventoryHeading.ZIndex = 3
local inventoryList = Instance.new('ScrollingFrame')
inventoryList.Name = 'InventoryList'
inventoryList.Position = UDim2.new(0, 10, 0, 134)
inventoryList.Size = UDim2.new(1, -20, 0, 82)
inventoryList.BackgroundColor3 = COLORS.card
inventoryList.BackgroundTransparency = 0.1
inventoryList.BorderSizePixel = 0
inventoryList.ScrollBarThickness = 5
inventoryList.CanvasSize = UDim2.new(0, 0, 0, 0)
inventoryList.AutomaticCanvasSize = Enum.AutomaticSize.Y
inventoryList.ScrollingDirection = Enum.ScrollingDirection.Y
inventoryList.Active = true
inventoryList.ZIndex = 3
inventoryList.Parent = shop
corner(inventoryList, 8)
local inventoryLayout = Instance.new('UIListLayout')
inventoryLayout.Padding = UDim.new(0, 4)
inventoryLayout.SortOrder = Enum.SortOrder.LayoutOrder
inventoryLayout.Parent = inventoryList
local inventoryPadding = Instance.new('UIPadding')
inventoryPadding.PaddingTop = UDim.new(0, 4)
inventoryPadding.PaddingBottom = UDim.new(0, 4)
inventoryPadding.PaddingLeft = UDim.new(0, 4)
inventoryPadding.PaddingRight = UDim.new(0, 4)
inventoryPadding.Parent = inventoryList
local playersHeading = label(shop, 'PlayersHeading', 'Jogadores próximos (até 50 studs)', UDim2.new(1, -18, 0, 19), UDim2.new(0, 10, 0, 222), Enum.Font.GothamBold, COLORS.text)
playersHeading.ZIndex = 3
local playersList = Instance.new('ScrollingFrame')
playersList.Name = 'NearbyPlayers'
playersList.Position = UDim2.new(0, 10, 0, 244)
playersList.Size = UDim2.new(1, -20, 0, 76)
playersList.BackgroundColor3 = COLORS.card
playersList.BackgroundTransparency = 0.1
playersList.BorderSizePixel = 0
playersList.ScrollBarThickness = 5
playersList.CanvasSize = UDim2.new(0, 0, 0, 0)
playersList.AutomaticCanvasSize = Enum.AutomaticSize.Y
playersList.ScrollingDirection = Enum.ScrollingDirection.Y
playersList.Active = true
playersList.ZIndex = 3
playersList.Parent = shop
corner(playersList, 8)
local playersLayout = Instance.new('UIListLayout')
playersLayout.Padding = UDim.new(0, 4)
playersLayout.SortOrder = Enum.SortOrder.LayoutOrder
playersLayout.Parent = playersList
local playersPadding = Instance.new('UIPadding')
playersPadding.PaddingTop = UDim.new(0, 4)
playersPadding.PaddingBottom = UDim.new(0, 4)
playersPadding.PaddingLeft = UDim.new(0, 4)
playersPadding.PaddingRight = UDim.new(0, 4)
playersPadding.Parent = playersList
local giftButton = button(shop, 'GiftMeme', 'Enviar meme selecionado', UDim2.new(1, -20, 0, 38), UDim2.new(0, 10, 0, 326))
giftButton.BackgroundColor3 = COLORS.selected
giftButton.ZIndex = 3
local statusLabel = label(shop, 'ShopStatus', 'Aguardando dados do servidor…', UDim2.new(1, -20, 0, 18), UDim2.new(0, 10, 0, 366), Enum.Font.Gotham, COLORS.muted)
statusLabel.ZIndex = 3
statusLabel.TextScaled = false
statusLabel.TextSize = 11

local indexPanel = Instance.new('Frame')
indexPanel.Name = 'IndexPanel'
indexPanel.AnchorPoint = Vector2.new(0.5, 0.5)
indexPanel.Position = UDim2.new(0.5, 0, 0.5, 0)
indexPanel.Size = UDim2.new(0, 340, 0, 350)
indexPanel.BackgroundColor3 = COLORS.panel
indexPanel.BackgroundTransparency = 0.02
indexPanel.BorderSizePixel = 0
indexPanel.Visible = false
indexPanel.ZIndex = 2
indexPanel.Parent = gui
corner(indexPanel, 15)
local indexStroke = Instance.new('UIStroke')
indexStroke.Color = COLORS.stroke
indexStroke.Thickness = 2
indexStroke.Parent = indexPanel
local indexTitle = label(indexPanel, 'IndexTitle', '📖  ÍNDICE DE MEMES', UDim2.new(1, -56, 0, 30), UDim2.new(0, 12, 0, 8), Enum.Font.GothamBold, COLORS.accent)
indexTitle.ZIndex = 3
local indexClose = button(indexPanel, 'CloseIndex', '✕', UDim2.new(0, 36, 0, 34), UDim2.new(1, -44, 0, 6))
indexClose.ZIndex = 4
local indexDescription = label(indexPanel, 'IndexDescription', 'Memes guardados no seu inventário', UDim2.new(1, -20, 0, 22), UDim2.new(0, 10, 0, 42), Enum.Font.Gotham, COLORS.muted)
indexDescription.ZIndex = 3
local indexList = Instance.new('ScrollingFrame')
indexList.Name = 'IndexList'
indexList.Position = UDim2.new(0, 10, 0, 70)
indexList.Size = UDim2.new(1, -20, 1, -82)
indexList.BackgroundColor3 = Color3.fromRGB(39, 92, 57)
indexList.BorderSizePixel = 0
indexList.ScrollBarThickness = 5
indexList.CanvasSize = UDim2.new(0, 0, 0, 0)
indexList.AutomaticCanvasSize = Enum.AutomaticSize.Y
indexList.ScrollingDirection = Enum.ScrollingDirection.Y
indexList.Active = true
indexList.ZIndex = 3
indexList.Parent = indexPanel
corner(indexList, 9)
local indexListStroke = Instance.new('UIStroke')
indexListStroke.Color = COLORS.stroke
indexListStroke.Thickness = 1.5
indexListStroke.Parent = indexList
local indexLayout = Instance.new('UIListLayout')
indexLayout.Padding = UDim.new(0, 5)
indexLayout.SortOrder = Enum.SortOrder.LayoutOrder
indexLayout.Parent = indexList
local indexPadding = Instance.new('UIPadding')
indexPadding.PaddingTop = UDim.new(0, 6)
indexPadding.PaddingBottom = UDim.new(0, 6)
indexPadding.PaddingLeft = UDim.new(0, 6)
indexPadding.PaddingRight = UDim.new(0, 6)
indexPadding.Parent = indexList

local selectedItemId
local selectedUserId
local inventoryFolder
local leaderstatsFolder
local actionRemote
local statusText = 'Aguardando dados do servidor…'
local inventoryConnections = {}
local statsConnections = {}
local itemConnections = {}
local observedStats = {}
local pendingRequests, pendingActions = {}, {}
local nearbyByUserId = {}
local nearbySignature
local inventorySignature
local inventoryItems = {}
local function setStatus(message)
 statusText = message
 statusLabel.Text = message
 statusLabel.TextColor3 = COLORS.muted
end
local function disconnectAll(connections)
 for _, connection in ipairs(connections) do connection:Disconnect() end
 table.clear(connections)
end
local function setButtonEnabled(target, enabled)
 target.Active = enabled
 target.Selectable = enabled
 target.AutoButtonColor = false
 target.BackgroundColor3 = enabled and Color3.fromRGB(55, 159, 79) or COLORS.disabled
 target.TextTransparency = enabled and 0 or 0.18
end
local function refreshBaseInfo()
 local level = safeNumber(player:GetAttribute('BaseLevel'))
 local capacity = safeNumber(player:GetAttribute('BaseCapacity'))
 local coinObject = observedStats.Coins
 local coins = coinObject and safeNumber(coinObject.Value) or nil
 if level == nil or capacity == nil then
  baseInfo.Text = 'Base: aguardando dados…'
 else
  baseInfo.Text = string.format('Base nível %s • capacidade %s', formatValue(level), formatValue(capacity))
 end
 if level == nil then
  baseUpgrade.Text = 'Aguardando base…'
  setButtonEnabled(baseUpgrade, false)
 elseif level >= 3 then
  baseUpgrade.Text = 'Base no nível máximo (3)'
  setButtonEnabled(baseUpgrade, false)
 else
  local safeLevel = math.floor(level)
  local nextLevel = safeLevel + 1
  local nextCapacity = CAPACITY_BY_LEVEL[nextLevel]
  local cost = BASE_UPGRADE_COST[safeLevel]
  baseUpgrade.Text = string.format('Base nível %d • %d moedas • %s vagas', nextLevel, cost or 0, tostring(nextCapacity or '—'))
  setButtonEnabled(baseUpgrade, not pendingActions.UpgradeBase and coins ~= nil and cost ~= nil and coins >= cost)
 end
 local treadmillLevel = safeNumber(player:GetAttribute('TreadmillLevel'))
 if treadmillLevel == nil then
  treadmillUpgrade.Text = 'Esteira: aguardando dados'
  setButtonEnabled(treadmillUpgrade, false)
 elseif treadmillLevel >= MAX_TREADMILL_LEVEL then
  treadmillUpgrade.Text = 'Esteira no nível máximo (8)'
  setButtonEnabled(treadmillUpgrade, false)
 else
  local currentLevel = math.floor(treadmillLevel)
  local cost = TREADMILL_COST_BASE + currentLevel * TREADMILL_COST_STEP
  treadmillUpgrade.Text = string.format('Esteira nível %d • %d moedas', currentLevel + 1, cost)
  setButtonEnabled(treadmillUpgrade, not pendingActions.UpgradeTreadmill and coins ~= nil and coins >= cost)
 end
end
local function refreshAttributes()
 values.memes.Text = formatValue(player:GetAttribute('CollectedMemes'))
 values.level.Text = formatValue(player:GetAttribute('TreadmillLevel'))
 refreshBaseInfo()
end

local function clearList(frame)
 for _, child in ipairs(frame:GetChildren()) do
  if child:IsA('GuiObject') and not child:IsA('UIListLayout') and not child:IsA('UIPadding') then
   child:Destroy()
  end
 end
end
local function renderIndex()
 clearList(indexList)
 local owned = {}
 if inventoryFolder and inventoryFolder.Parent == player then
  for _, item in ipairs(inventoryFolder:GetChildren()) do
   if item:IsA('StringValue') then table.insert(owned, item) end
  end
 end
 table.sort(owned, function(a, b) return a.Name < b.Name end)
 indexDescription.Text = string.format('Memes guardados • %d  |  catálogo completo indisponível', #owned)
 if #owned == 0 then
  local empty = label(indexList, 'IndexEmpty', inventoryFolder and 'Ainda não há memes guardados.' or 'Aguardando dados do inventário…', UDim2.new(1, -12, 0, 42), UDim2.new(), Enum.Font.Gotham, COLORS.muted)
  empty.ZIndex = 4
  return
 end
 for position, item in ipairs(owned) do
  local text = tostring(item.Value)
  local income = item:GetAttribute('Income')
  if typeof(income) == 'number' then text ..= '  •  +' .. formatValue(income) .. '/s' end
  local row = label(indexList, 'IndexMeme_' .. tostring(position), '🧠  ' .. text, UDim2.new(1, -8, 0, 42), UDim2.new(), Enum.Font.GothamBold, COLORS.text)
  row.LayoutOrder = position
  row.BackgroundColor3 = position % 2 == 0 and Color3.fromRGB(49, 121, 66) or Color3.fromRGB(59, 139, 76)
  row.BackgroundTransparency = 0
  row.TextXAlignment = Enum.TextXAlignment.Left
  row.TextSize = 14
  row.ZIndex = 4
  corner(row, 7)
  local rowStroke = Instance.new('UIStroke')
  rowStroke.Color = COLORS.stroke
  rowStroke.Thickness = 1
  rowStroke.Parent = row
 end
end
local function renderInventory()
 local children = {}
 if inventoryFolder and inventoryFolder.Parent == player then
  for _, child in ipairs(inventoryFolder:GetChildren()) do
   if child:IsA('StringValue') then table.insert(children, child) end
  end
 end
 table.sort(children, function(a, b) return a.Name < b.Name end)
 local parts = {}
 for _, item in ipairs(children) do
  table.insert(parts, item.Name .. '\0' .. item.Value .. '\0' .. tostring(item:GetAttribute('Income')) .. '\0' .. tostring(item:GetAttribute('ZoneId')))
 end
 local signature = table.concat(parts, '\1')
 if signature == inventorySignature then return end
 inventorySignature = signature
 inventoryItems = children
 clearList(inventoryList)
 local selectedStillExists = false
 for index, item in ipairs(children) do
  local rowText = tostring(item.Value)
  local income = item:GetAttribute('Income')
  local zoneId = item:GetAttribute('ZoneId')
  if typeof(income) == 'number' then rowText ..= ' • +' .. formatValue(income) .. '/s' end
  if zoneId ~= nil and tostring(zoneId) ~= '' then rowText ..= ' • Zona ' .. tostring(zoneId) end
  local row = button(inventoryList, 'Meme_' .. tostring(index), rowText, UDim2.new(1, -4, 0, 34), UDim2.new())
  row.LayoutOrder = index
  row.TextXAlignment = Enum.TextXAlignment.Left
  row.TextSize = 13
  row.ZIndex = 4
  if selectedItemId == item.Name then selectedStillExists = true; row.BackgroundColor3 = COLORS.selected end
  row.Activated:Connect(function()
   selectedItemId = item.Name
   inventorySignature = nil
   renderInventory()
  end)
 end
 if not selectedStillExists then selectedItemId = nil end
 if #children == 0 then
  local empty = label(inventoryList, 'InventoryEmpty', inventoryFolder and 'Nenhum meme guardado.' or 'Aguardando dados dos memes…', UDim2.new(1, -8, 0, 34), UDim2.new(0, 4, 0, 4), Enum.Font.Gotham, COLORS.muted)
  empty.ZIndex = 4
 end
 renderIndex()
end
local function bindInventory(folder)
 disconnectAll(inventoryConnections)
 disconnectAll(itemConnections)
 inventoryFolder = folder
 inventorySignature = nil
 if folder then
  table.insert(inventoryConnections, folder.ChildAdded:Connect(function() inventorySignature = nil; renderInventory() end))
  table.insert(inventoryConnections, folder.ChildRemoved:Connect(function() inventorySignature = nil; renderInventory() end))
  local function watchItem(item)
   if not item:IsA('StringValue') then return end
   table.insert(itemConnections, item:GetPropertyChangedSignal('Value'):Connect(function() inventorySignature = nil; renderInventory() end))
   table.insert(itemConnections, item:GetAttributeChangedSignal('Income'):Connect(function() inventorySignature = nil; renderInventory() end))
   table.insert(itemConnections, item:GetAttributeChangedSignal('ZoneId'):Connect(function() inventorySignature = nil; renderInventory() end))
  end
  for _, item in ipairs(folder:GetChildren()) do watchItem(item) end
  table.insert(inventoryConnections, folder.ChildAdded:Connect(watchItem))
 end
 renderInventory()
end
local function getRoot(targetPlayer)
 local character = targetPlayer.Character
 return character and character:FindFirstChild('HumanoidRootPart') or nil
end
local function refreshNearbyPlayers()
 local root = getRoot(player)
 local candidates = {}
 if root then
  for _, other in ipairs(Players:GetPlayers()) do
   if other ~= player then
    local otherRoot = getRoot(other)
    if otherRoot then
     local distance = (otherRoot.Position - root.Position).Magnitude
     if distance <= NEARBY_RADIUS then table.insert(candidates, { player = other, distance = distance }) end
    end
   end
  end
 end
 table.sort(candidates, function(a, b)
  if a.distance == b.distance then return a.player.UserId < b.player.UserId end
  return a.distance < b.distance
 end)
 local ids = {}
 nearbyByUserId = {}
 for _, entry in ipairs(candidates) do
  table.insert(ids, tostring(entry.player.UserId))
  nearbyByUserId[entry.player.UserId] = entry.player
 end
 local signature = table.concat(ids, ',')
 if signature == nearbySignature then return end
 nearbySignature = signature
 clearList(playersList)
 local selectedStillNearby = false
 for index, entry in ipairs(candidates) do
  local target = entry.player
  local text = target.DisplayName .. ' (@' .. target.Name .. ')'
  local row = button(playersList, 'Player_' .. tostring(target.UserId), text, UDim2.new(1, -4, 0, 34), UDim2.new())
  row.LayoutOrder = index
  row.TextXAlignment = Enum.TextXAlignment.Left
  row.TextSize = 12
  row.ZIndex = 4
  if selectedUserId == target.UserId then selectedStillNearby = true; row.BackgroundColor3 = COLORS.selected end
  row.Activated:Connect(function()
   selectedUserId = target.UserId
   nearbySignature = nil
   refreshNearbyPlayers()
  end)
 end
 if not selectedStillNearby then selectedUserId = nil end
 if #candidates == 0 then
  local empty = label(playersList, 'PlayersEmpty', root and 'Nenhum jogador no alcance.' or 'Aguardando seu personagem…', UDim2.new(1, -8, 0, 34), UDim2.new(0, 4, 0, 4), Enum.Font.Gotham, COLORS.muted)
  empty.ZIndex = 4
 end
end
local function bindLeaderstats(folder)
 disconnectAll(statsConnections)
 leaderstatsFolder = folder
 observedStats = {}
 local function refreshCoins()
  local object = observedStats.Coins
  coinsValue.Text = '🪙 ' .. formatValue(object and object.Value)
  refreshBaseInfo()
 end
 local function refreshSpeed()
  local object = observedStats.Speed
  speedValue.Text = '⚡ ' .. formatValue(object and object.Value)
 end
 local function watchValue(name, changed)
  local object = folder and folder:FindFirstChild(name)
  if object and object:IsA('ValueBase') then
   observedStats[name] = object
   table.insert(statsConnections, object:GetPropertyChangedSignal('Value'):Connect(changed))
  end
 end
 watchValue('Coins', refreshCoins)
 watchValue('Speed', refreshSpeed)
 refreshCoins()
 refreshSpeed()
 if folder then
  table.insert(statsConnections, folder.ChildAdded:Connect(function(child)
   if child.Name == 'Coins' or child.Name == 'Speed' then bindLeaderstats(folder) end
  end))
  table.insert(statsConnections, folder.ChildRemoved:Connect(function(child)
   if child.Name == 'Coins' or child.Name == 'Speed' then bindLeaderstats(folder) end
  end))
 end
end
local function refreshLeaderstats()
 local folder = player:FindFirstChild('leaderstats')
 if folder ~= leaderstatsFolder then bindLeaderstats(folder) end
end

local remoteConnection
local function bindRemote()
 local candidate = ReplicatedStorage:FindFirstChild('MemeGameAction')
 local nextRemote = candidate and candidate:IsA('RemoteEvent') and candidate or nil
 if nextRemote ~= actionRemote then
  if remoteConnection then remoteConnection:Disconnect(); remoteConnection = nil end
  actionRemote = nextRemote
  if actionRemote then
   remoteConnection = actionRemote.OnClientEvent:Connect(function(messageType, action, requestId, success, message)
    if messageType ~= 'ShopResult' or typeof(action) ~= 'string' or typeof(requestId) ~= 'string' then return end
    if pendingRequests[requestId] ~= action then return end
    pendingRequests[requestId] = nil
    pendingActions[action] = nil
    setStatus(typeof(message) == 'string' and message or (success and 'Compra concluída.' or 'Pedido recusado pelo servidor.'))
    refreshBaseInfo()
    refreshLeaderstats()
    if action == 'Gift' and success then
     selectedItemId = nil
     inventorySignature = nil
     renderInventory()
    end
    if action == 'Gift' then setButtonEnabled(giftButton, true) end
   end)
  end
 end
 if not actionRemote and shop.Visible then setStatus('Aguardando remote do servidor…') end
end
local function requestAction(action, ...)
 bindRemote()
 if not actionRemote then
  setStatus('Servidor ainda não disponível; pedido não enviado.')
  return false
 end
 if pendingActions[action] then
  setStatus('Este pedido ainda está sendo confirmado.')
  return false
 end
 local requestId = HttpService:GenerateGUID(false)
 local arguments = table.pack(...)
 arguments.n += 1
 arguments[arguments.n] = requestId
 pendingRequests[requestId] = action
 pendingActions[action] = requestId
 if action == 'Gift' then setButtonEnabled(giftButton, false) else refreshBaseInfo() end
 local ok, err = pcall(function()
  actionRemote:FireServer(action, table.unpack(arguments, 1, arguments.n))
 end)
 if not ok then
  pendingRequests[requestId] = nil
  pendingActions[action] = nil
  if action == 'Gift' then setButtonEnabled(giftButton, true) else refreshBaseInfo() end
  setStatus('Não foi possível enviar o pedido. Tente novamente.')
  warn('[MemeGameUI] FireServer falhou:', err)
  return false
 end
 setStatus('Pedido enviado; aguardando confirmação do servidor…')
 return true
end
local shopScale
local indexScale
local indexBaseScale = 1
local shopBaseScale = 1
local shopOpen = false
local indexOpen = false
local function setShopOpen(open)
 if not shopScale then shopScale = Instance.new('UIScale'); shopScale.Parent = shop; shopScale.Scale = shopBaseScale end
 shopOpen = open
 if open then
  shop.Visible = true
  shopScale.Scale = shopBaseScale * 0.94
  TweenService:Create(shopScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = shopBaseScale }):Play()
 else
  TweenService:Create(shopScale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = shopBaseScale * 0.94 }):Play()
  task.delay(0.17, function()
   if not shopOpen then
    shop.Visible = false
    shopScale.Scale = shopBaseScale
   end
  end)
 end
end
local function setIndexOpen(open)
 if not indexScale then indexScale = Instance.new('UIScale'); indexScale.Parent = indexPanel; indexScale.Scale = indexBaseScale end
 indexOpen = open
 if open then
  indexPanel.Visible = true
  indexScale.Scale = indexBaseScale * 0.94
  TweenService:Create(indexScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = indexBaseScale }):Play()
 else
  TweenService:Create(indexScale, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = indexBaseScale * 0.94 }):Play()
  task.delay(0.15, function() if not indexOpen then indexPanel.Visible = false; indexScale.Scale = indexBaseScale end end)
 end
end
shopToggle.Activated:Connect(function()
 setIndexOpen(false)
 setShopOpen(not shopOpen)
 if shopOpen then
  bindRemote()
  inventorySignature = nil
  nearbySignature = nil
  renderInventory()
  refreshNearbyPlayers()
  if not actionRemote then setStatus('Aguardando dados/servidor…') else setStatus(statusText) end
 end
end)
closeButton.Activated:Connect(function() setShopOpen(false) end)
indexToggle.Activated:Connect(function()
 setShopOpen(false)
 setIndexOpen(not indexOpen)
 if indexOpen then renderIndex() end
end)
indexClose.Activated:Connect(function() setIndexOpen(false) end)
baseUpgrade.Activated:Connect(function()
 local level = safeNumber(player:GetAttribute('BaseLevel'))
 if level == nil then setStatus('Dados da base ainda não chegaram.'); return end
 if level >= 3 then setStatus('Sua base já está no nível máximo.'); return end
 requestAction('UpgradeBase')
end)
treadmillUpgrade.Activated:Connect(function()
 if safeNumber(player:GetAttribute('TreadmillLevel')) == nil then setStatus('Dados da esteira ainda não chegaram.'); return end
 requestAction('UpgradeTreadmill')
end)
giftButton.Activated:Connect(function()
 nearbySignature = nil
 refreshNearbyPlayers()
 inventorySignature = nil
 renderInventory()
 if not selectedItemId or not selectedUserId then
  setStatus('Selecione um meme e um jogador próximo.')
  return
 end
 local stillOwned = false
 for _, item in ipairs(inventoryItems) do
  if item.Name == selectedItemId then stillOwned = true; break end
 end
 local recipient = nearbyByUserId[selectedUserId]
 if not stillOwned or not recipient then
  setStatus('Seleção desatualizada; escolha novamente.')
  return
 end
 requestAction('Gift', selectedUserId, selectedItemId)
end)
player.ChildAdded:Connect(function(child)
 if child.Name == 'leaderstats' then bindLeaderstats(child) end
 if child.Name == 'MemeInventory' then bindInventory(child) end
end)
player.ChildRemoved:Connect(function(child)
 if child == leaderstatsFolder then bindLeaderstats(nil) end
 if child == inventoryFolder then bindInventory(nil) end
end)
Players.PlayerAdded:Connect(function() nearbySignature = nil; refreshNearbyPlayers() end)
Players.PlayerRemoving:Connect(function(leaving)
 if leaving.UserId == selectedUserId then selectedUserId = nil end
 nearbySignature = nil
 task.defer(refreshNearbyPlayers)
end)
for _, attributeName in ipairs({ 'CollectedMemes', 'TreadmillLevel', 'BaseLevel', 'BaseCapacity', 'AreaResetAt' }) do
 player:GetAttributeChangedSignal(attributeName):Connect(function()
  refreshAttributes()
 end)
end
player.CharacterAdded:Connect(function()
 task.defer(function() refreshLeaderstats(); nearbySignature = nil; refreshNearbyPlayers(); refreshAttributes() end)
end)
ReplicatedStorage.ChildAdded:Connect(function(child)
 if child.Name == 'MemeGameAction' then bindRemote() end
end)
local function updateResetTimer()
 local resetAt = safeNumber(player:GetAttribute('AreaResetAt'))
 if resetAt == nil then
  resetLabel.Text = 'Área: aguardando dados'
  resetLabel.TextColor3 = COLORS.muted
  return
 end
 local remaining = math.max(0, math.ceil(resetAt - os.time()))
 local minutes = math.floor(remaining / 60)
 local seconds = remaining % 60
 if remaining == 0 then
  resetLabel.Text = 'Área: aguardando atualização'
  resetLabel.TextColor3 = COLORS.warning
 elseif remaining <= 30 then
  resetLabel.Text = string.format('AVISO: reinício em %02d:%02d', minutes, seconds)
  resetLabel.TextColor3 = COLORS.warning
 else
  resetLabel.Text = string.format('Área reinicia em %02d:%02d', minutes, seconds)
  resetLabel.TextColor3 = COLORS.muted
 end
end
local function updateLayout()
 local camera = Workspace.CurrentCamera
 if not camera then return end
 local viewport = camera.ViewportSize
 if viewport.X <= 0 or viewport.Y <= 0 then return end
 local shopFactor = math.clamp(math.min(1, (viewport.Y * 0.68) / 388, viewport.X / 350), 0.55, 1)
 shopBaseScale = shopFactor
 if not shopScale then shopScale = Instance.new('UIScale'); shopScale.Parent = shop end
 shopScale.Scale = shopFactor
 shop.Size = UDim2.new(math.min(0.92, 430 / viewport.X) / shopFactor, 0, 0, 388)
 shop.Position = UDim2.new(0.5, 0, viewport.Y < 620 and 0.40 or 0.48, 0)
 local indexFactor = math.clamp(math.min(1, (viewport.Y * 0.72) / 350, viewport.X / 340), 0.58, 1)
 indexScale = indexPanel:FindFirstChildOfClass('UIScale')
 if not indexScale then indexScale = Instance.new('UIScale'); indexScale.Parent = indexPanel end
 indexBaseScale = indexFactor
 indexScale.Scale = indexFactor
 indexPanel.Size = UDim2.new(0, 340, 0, 350)
 local hudHeight = math.clamp(viewport.Y * 0.12, 88, 102)
 local hudWidth = math.min(0.92, 520 / viewport.X, (viewport.X - 18) / viewport.X)
 panel.Size = UDim2.new(hudWidth, 0, 0, hudHeight)
 local toggleWidth = math.clamp(viewport.X * 0.30, 96, 118)
 shopToggle.Size = UDim2.new(0, toggleWidth, 0, 36)
 indexToggle.Size = shopToggle.Size
 shopToggle.Position = UDim2.new(0, 10, 0, hudHeight + 12)
 indexToggle.Position = UDim2.new(0, 10, 0, hudHeight + 54)
 local bottomOffset = math.clamp(viewport.Y * 0.29, 165, 230)
 bottomStats.Position = UDim2.new(1, -10, 1, -bottomOffset)
 resetLabel.Position = UDim2.new(0, 10, 1, -bottomOffset)
 local cardWidth = math.clamp((viewport.X - 28) / 2, 80, 174)
 local cardHeight = viewport.X < 370 and 38 or 42
 bottomStats.Size = UDim2.new(0, cardWidth, 0, cardHeight)
 resetLabel.Size = UDim2.new(0, cardWidth, 0, cardHeight)
end
local cameraConnection
local function bindCamera(camera)
 if cameraConnection then cameraConnection:Disconnect(); cameraConnection = nil end
 if camera then cameraConnection = camera:GetPropertyChangedSignal('ViewportSize'):Connect(updateLayout) end
 updateLayout()
end
Workspace:GetPropertyChangedSignal('CurrentCamera'):Connect(function() bindCamera(Workspace.CurrentCamera) end)
bindRemote()
bindLeaderstats(player:FindFirstChild('leaderstats'))
bindInventory(player:FindFirstChild('MemeInventory'))
refreshAttributes()
refreshNearbyPlayers()
bindCamera(Workspace.CurrentCamera)
local function animateHudIn(object, delaySeconds)
 local targetPosition = object.Position
 object.Position = UDim2.new(targetPosition.X.Scale, targetPosition.X.Offset, targetPosition.Y.Scale, targetPosition.Y.Offset + 10)
 local targetBackgroundTransparency = object.BackgroundTransparency
 object.BackgroundTransparency = 1
 local stroke = object:FindFirstChildOfClass('UIStroke')
 local targetStrokeTransparency = stroke and stroke.Transparency or nil
 if stroke then stroke.Transparency = 1 end
 local textObjects = {}
 if object:IsA('TextLabel') or object:IsA('TextButton') then table.insert(textObjects, object) end
 for _, descendant in ipairs(object:GetDescendants()) do
  if descendant:IsA('TextLabel') or descendant:IsA('TextButton') then table.insert(textObjects, descendant) end
 end
 for _, textObject in ipairs(textObjects) do textObject.TextTransparency = 1 end
 task.delay(delaySeconds, function()
  if not object.Parent then return end
  local info = TweenInfo.new(0.34, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
  TweenService:Create(object, info, { Position = targetPosition, BackgroundTransparency = targetBackgroundTransparency }):Play()
  if stroke and targetStrokeTransparency then TweenService:Create(stroke, info, { Transparency = targetStrokeTransparency }):Play() end
  for _, textObject in ipairs(textObjects) do
   if textObject.Parent then TweenService:Create(textObject, info, { TextTransparency = 0 }):Play() end
  end
 end)
end
animateHudIn(panel, 0)
animateHudIn(shopToggle, 0.07)
animateHudIn(indexToggle, 0.11)
animateHudIn(resetLabel, 0.13)
animateHudIn(bottomStats, 0.19)
updateResetTimer()
task.spawn(function()
 while gui.Parent do
  task.wait(1)
  updateResetTimer()
  if shop.Visible then refreshNearbyPlayers() end
 end
end)
