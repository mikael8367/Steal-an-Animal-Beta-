-- Builder de segurança do mapa de teste, executado diretamente no Workspace.
-- A trava evita execução duplicada caso o builder também esteja no Workspace.
if workspace:GetAttribute("RoubeMemeTestMapBuilt") then
	return
end
workspace:SetAttribute("RoubeMemeTestMapBuilt", true)

-- Base plana, plataforma central e ponto de spawn para teste.

local function getOrCreatePart(name, className)
	local existing = workspace:FindFirstChild(name)

	if existing then
		if not existing:IsA(className) then
			warn(("[Roube um Meme Remasterizado] O objeto '%s' existe, mas não é %s."):format(name, className))
			return nil
		end
		return existing
	end

	local part = Instance.new(className)
	part.Name = name
	return part
end

-- Base plana do mapa de teste.
local base = getOrCreatePart("TestBase", "Part")
if not base then
	return
end

base.Anchored = true
base.CanCollide = true
base.Size = Vector3.new(200, 1, 200)
base.Position = Vector3.new(0, -0.5, 0)
base.Material = Enum.Material.Grass
base.Color = Color3.fromRGB(91, 154, 76)
base.TopSurface = Enum.SurfaceType.Smooth
base.BottomSurface = Enum.SurfaceType.Smooth
base.Parent = workspace

-- Plataforma elevada no centro da base.
local platform = getOrCreatePart("CentralTestPlatform", "Part")
if not platform then
	return
end

platform.Anchored = true
platform.CanCollide = true
platform.Size = Vector3.new(48, 2, 48)
platform.Position = Vector3.new(0, 1, 0)
platform.Material = Enum.Material.Concrete
platform.Color = Color3.fromRGB(90, 90, 96)
platform.TopSurface = Enum.SurfaceType.Smooth
platform.BottomSurface = Enum.SurfaceType.Smooth
platform.Parent = workspace

-- Ponto de nascimento no centro da plataforma.
local spawn = getOrCreatePart("CentralTestSpawn", "SpawnLocation")
if not spawn then
	return
end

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
spawn.Parent = workspace

print("[Roube um Meme Remasterizado] Base, plataforma central e spawn de teste criados/atualizados.")
