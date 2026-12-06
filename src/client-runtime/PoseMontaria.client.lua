-- Pose visual da montaria em cada cliente; o movimento continua no Humanoid.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local cached = {}
local angles = {
    lefthip = 72, righthip = 72,
    leftknee = -72, rightknee = -72,
    leftshoulder = 18, rightshoulder = 18,
}
local function collect(character)
    local joints = {}
    for _, item in ipairs(character:GetDescendants()) do
        if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
            local name = string.lower(string.gsub(item.Name, "[%s_%-]", ""))
            local degrees = angles[name]
            if degrees then
                local rotation = CFrame.Angles(math.rad(degrees), 0, 0)
                if item:IsA("Motor6D") and (name == "lefthip" or name == "righthip") then
                    local baseRotation = item.C0.Rotation
                    rotation = baseRotation:Inverse() * rotation * baseRotation
                end
                table.insert(joints, {joint = item, pose = rotation})
            end
        end
    end
    return joints
end
RunService.PreSimulation:Connect(function()
    local active = {}
    for _, player in ipairs(Players:GetPlayers()) do
        local character = player.Character
        if character and character:GetAttribute("MontadoEmAnimal") then
            active[character] = true
            if not cached[character] then cached[character] = collect(character) end
            for _, entry in ipairs(cached[character]) do
                if entry.joint.Parent then entry.joint.Transform = entry.pose end
            end
        end
    end
    for character, joints in pairs(cached) do
        if not active[character] then
            for _, entry in ipairs(joints) do
                if entry.joint.Parent then entry.joint.Transform = CFrame.new() end
            end
            cached[character] = nil
        end
    end
end)
