-- Ponto de entrada do servidor.
-- Base plana temporária para validar a integração Rojo + GitHub Actions.

local BASE_NAME = "TestBase"

local base = workspace:FindFirstChild(BASE_NAME)

if base and not base:IsA("BasePart") then
	warn("[Roube um Meme Remasterizado] Já existe um objeto chamado TestBase que não é uma peça. A base de teste não foi criada.")
	return
end

if not base then
	base = Instance.new("Part")
	base.Name = BASE_NAME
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

print("[Roube um Meme Remasterizado] Base plana de teste criada/atualizada com sucesso.")
