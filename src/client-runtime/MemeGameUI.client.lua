-- Mobile-friendly informational HUD. Reads game data only; never captures touch input.
local Players = game:GetService('Players')
local Workspace = game:GetService('Workspace')
local player = Players.LocalPlayer
if not player then return end
local playerGui = player:WaitForChild('PlayerGui')
local GUI_NAME = 'MemeGameMobileHUD'
if playerGui:FindFirstChild(GUI_NAME) then return end

local COLORS = { panel = Color3.fromRGB(20, 25, 39), stroke = Color3.fromRGB(83, 111, 159), card = Color3.fromRGB(34, 43, 62), accent = Color3.fromRGB(92, 221, 181), text = Color3.fromRGB(246, 248, 255), muted = Color3.fromRGB(181, 192, 211) }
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
panel.Size = UDim2.new(0.92, 0, 0, 250)
panel.BackgroundColor3 = COLORS.panel
panel.BackgroundTransparency = 0.08
panel.BorderSizePixel = 0
panel.Active = false
panel.Selectable = false
panel.Parent = gui
corner(panel, 16)
local stroke = Instance.new('UIStroke')
stroke.Color = COLORS.stroke
stroke.Thickness = 1.25
stroke.Transparency = 0.2
stroke.Parent = panel
local padding = Instance.new('UIPadding')
padding.PaddingTop = UDim.new(0, 10)
padding.PaddingBottom = UDim.new(0, 10)
padding.PaddingLeft = UDim.new(0, 12)
padding.PaddingRight = UDim.new(0, 12)
padding.Parent = panel
local title = label(panel, 'Title', 'ROUBE UM MEME', UDim2.new(1, 0, 0, 27), UDim2.new(0, 0, 0, 0), Enum.Font.GothamBold, COLORS.accent)
title.TextXAlignment = Enum.TextXAlignment.Center

local row = Instance.new('Frame')
row.Name = 'Stats'
row.BackgroundTransparency = 1
row.BorderSizePixel = 0
row.Position = UDim2.new(0, 0, 0, 34)
row.Size = UDim2.new(1, 0, 0, 51)
row.Active = false
row.Parent = panel
local layout = Instance.new('UIListLayout')
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Center
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 6)
layout.Parent = row
local values = {}
local definitions = { { key = 'coins', title = 'MOEDAS' }, { key = 'speed', title = 'VELOCIDADE' }, { key = 'memes', title = 'MEMES' }, { key = 'level', title = 'ESTEIRA' } }
for index, definition in ipairs(definitions) do
 local card = Instance.new('Frame')
 card.Name = definition.key .. 'Card'
 card.LayoutOrder = index
 card.Size = UDim2.new(0.25, -5, 1, 0)
 card.BackgroundColor3 = COLORS.card
 card.BackgroundTransparency = 0.05
 card.BorderSizePixel = 0
 card.Active = false
 card.Selectable = false
 card.Parent = row
 corner(card, 10)
 local heading = label(card, 'Label', definition.title, UDim2.new(1, -8, 0.38, 0), UDim2.new(0, 4, 0, 3), Enum.Font.GothamBold, COLORS.muted)
 heading.TextXAlignment = Enum.TextXAlignment.Center
 local value = label(card, 'Value', '—', UDim2.new(1, -8, 0.52, 0), UDim2.new(0, 4, 0.42, 0), Enum.Font.GothamBold, COLORS.text)
 value.TextXAlignment = Enum.TextXAlignment.Center
 values[definition.key] = value
end
label(panel, 'HelpHeading', 'COMO JOGAR', UDim2.new(1, 0, 0, 19), UDim2.new(0, 0, 0, 93), Enum.Font.GothamBold, COLORS.accent)
local instructions = label(panel, 'Instructions', '', UDim2.new(1, 0, 0, 105), UDim2.new(0, 0, 0, 115), Enum.Font.GothamMedium, COLORS.text)
instructions.Text = table.concat({ '• Pegue memes pelo mapa e fuja das criaturas.', '• Leve os memes até sua base.', '• Corra na esteira para ganhar velocidade.', '• Use o prompt da esteira para melhorá-la.' }, string.char(10))
instructions.TextXAlignment = Enum.TextXAlignment.Left
instructions.TextYAlignment = Enum.TextYAlignment.Top
instructions.TextScaled = false
instructions.TextSize = 14
local footer = label(panel, 'Footer', 'Painel informativo — toque e prompts continuam livres', UDim2.new(1, 0, 0, 17), UDim2.new(0, 0, 1, -17), Enum.Font.Gotham, COLORS.muted)
footer.TextXAlignment = Enum.TextXAlignment.Center
footer.TextScaled = false
footer.TextSize = 10

local function formatValue(value)
 if typeof(value) == 'number' then
  if value ~= value or math.abs(value) == math.huge then return '—' end
  if value % 1 == 0 then return tostring(math.floor(value)) end
  return string.format('%.1f', value)
 end
 if typeof(value) == 'string' and value ~= '' then return string.sub(value, 1, 12) end
 return '—'
end
local function setStat(key, value)
 local target = values[key]
 if target then target.Text = formatValue(value) end
end
local function refreshAttributes()
 setStat('memes', player:GetAttribute('CollectedMemes'))
 setStat('level', player:GetAttribute('TreadmillLevel'))
end

local folderConnections = {}
local valueConnections = {}
local observedFolder
local function disconnectAll(connections)
 for _, connection in ipairs(connections) do connection:Disconnect() end
 table.clear(connections)
end
local function watchValue(statName, key, folder)
 local old = valueConnections[statName]
 if old then old:Disconnect(); valueConnections[statName] = nil end
 local object = folder and folder:FindFirstChild(statName)
 if object and object:IsA('ValueBase') then
  setStat(key, object.Value)
  valueConnections[statName] = object:GetPropertyChangedSignal('Value'):Connect(function() setStat(key, object.Value) end)
 else
  setStat(key, nil)
 end
end
local function bindLeaderstats(folder)
 disconnectAll(folderConnections)
 disconnectAll(valueConnections)
 observedFolder = folder
 watchValue('Coins', 'coins', folder)
 watchValue('Speed', 'speed', folder)
 if not folder then return end
 table.insert(folderConnections, folder.ChildAdded:Connect(function(child)
  if child.Name == 'Coins' then watchValue('Coins', 'coins', folder) elseif child.Name == 'Speed' then watchValue('Speed', 'speed', folder) end
 end))
 table.insert(folderConnections, folder.ChildRemoved:Connect(function(child)
  if child.Name == 'Coins' then watchValue('Coins', 'coins', folder) elseif child.Name == 'Speed' then watchValue('Speed', 'speed', folder) end
 end))
end
local function refreshLeaderstats()
 local folder = player:FindFirstChild('leaderstats')
 if folder ~= observedFolder then bindLeaderstats(folder) elseif folder then
  watchValue('Coins', 'coins', folder)
  watchValue('Speed', 'speed', folder)
 end
end
player.ChildAdded:Connect(function(child) if child.Name == 'leaderstats' then bindLeaderstats(child) end end)
player.ChildRemoved:Connect(function(child) if child == observedFolder then bindLeaderstats(nil) end end)
player:GetAttributeChangedSignal('CollectedMemes'):Connect(refreshAttributes)
player:GetAttributeChangedSignal('TreadmillLevel'):Connect(refreshAttributes)
player.CharacterAdded:Connect(function()
 task.defer(function() refreshLeaderstats(); refreshAttributes() end)
end)

local function updateLayout()
 local camera = Workspace.CurrentCamera
 if not camera then return end
 local viewport = camera.ViewportSize
 local scale = math.clamp(math.min(viewport.X / 360, viewport.Y / 560), 0.72, 1)
 local scaler = panel:FindFirstChildOfClass('UIScale')
 if not scaler then scaler = Instance.new('UIScale'); scaler.Parent = panel end
 scaler.Scale = scale
 panel.Size = UDim2.new(0.92 / scale, 0, 0, 250)
end
local cameraConnection
local function bindCamera(camera)
 if cameraConnection then cameraConnection:Disconnect(); cameraConnection = nil end
 if camera then cameraConnection = camera:GetPropertyChangedSignal('ViewportSize'):Connect(updateLayout) end
 updateLayout()
end
Workspace:GetPropertyChangedSignal('CurrentCamera'):Connect(function() bindCamera(Workspace.CurrentCamera) end)
bindCamera(Workspace.CurrentCamera)
refreshLeaderstats()
refreshAttributes()
updateLayout()