-- Animacao local das setas: nao altera a fisica ou a seguranca do servidor.
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local ESPACAMENTO = 40
local seenArrows = setmetatable({}, { __mode = "k" })
local seenMaps = setmetatable({}, { __mode = "k" })

local function watchArrow(part)
    if part.Name ~= "SetaEsteira" or not part:IsA("BasePart") or seenArrows[part] then return end
    seenArrows[part] = true
    local directionConnection, speedConnection, destroyConnection
    local function startIfReady()
        local direction = part:GetAttribute("DirecaoEsteira")
        local speed = part:GetAttribute("VelocidadeEsteira")
        if (direction ~= 1 and direction ~= -1) or type(speed) ~= "number" or speed <= 0 then return end
        if directionConnection then directionConnection:Disconnect() end
        if speedConnection then speedConnection:Disconnect() end
        if destroyConnection then destroyConnection:Disconnect() end
        local tween = TweenService:Create(part, TweenInfo.new(ESPACAMENTO / speed, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, false), {
            CFrame = part.CFrame + Vector3.new(0, 0, direction * ESPACAMENTO)
        })
        tween:Play()
    end
    directionConnection = part:GetAttributeChangedSignal("DirecaoEsteira"):Connect(startIfReady)
    speedConnection = part:GetAttributeChangedSignal("VelocidadeEsteira"):Connect(startIfReady)
    destroyConnection = part.Destroying:Connect(function()
        directionConnection:Disconnect()
        speedConnection:Disconnect()
        destroyConnection:Disconnect()
    end)
    startIfReady()
end

local function watchMap(map)
    if map.Name ~= "MapaReferenciaVisual" or not map:IsA("Folder") or seenMaps[map] then return end
    seenMaps[map] = true
    map.ChildAdded:Connect(watchArrow)
    for _, part in ipairs(map:GetChildren()) do watchArrow(part) end
end
Workspace.ChildAdded:Connect(watchMap)
for _, map in ipairs(Workspace:GetChildren()) do watchMap(map) end
