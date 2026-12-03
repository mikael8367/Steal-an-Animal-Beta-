-- Mapa de teste temporário: base plana, plataforma central e spawn.
-- Este arquivo é mapeado como Script dentro de ServerScriptService.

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
