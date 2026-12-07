-- Mapa retangular com corredor largo e aberto, sem memes ou cercados.
local Workspace = game:GetService("Workspace")
local InsertService = game:GetService("InsertService")
local MAP_NAME = "MapaReferenciaVisual"
local REPLACEMENT_ASSET_ID = 104867315504872
local REPLACEABLE_VISUAL_ATTRIBUTE = "ReplaceableMapVisual"
local oldMap = Workspace:FindFirstChild(MAP_NAME)
if oldMap then
    if not oldMap:IsA("Folder") then error("Nome reservado do mapa ocupado; nada foi removido") end
    oldMap:Destroy()
end
local map = Instance.new("Folder")
map.Name = MAP_NAME
map.Parent = Workspace
local function markReplaceableVisual(instance)
    instance:SetAttribute(REPLACEABLE_VISUAL_ATTRIBUTE, true)
    return instance
end
local function makePart(name, size, position, color, material, collide)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Position = position
    part.Color = color
    part.Material = material or Enum.Material.SmoothPlastic
    part.Anchored = true
    part.CanCollide = collide == true
    part.CanTouch = false
    part.CanQuery = collide == true
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Parent = map
    return part
end
local grassA, grassB = Color3.fromRGB(159,218,88), Color3.fromRGB(171,228,99)
local dirtA, dirtB = Color3.fromRGB(153,92,53), Color3.fromRGB(174,107,63)
local rim = Color3.fromRGB(54,211,43)
local WIDTH, DEPTH, TILE = 300, 480, 20
-- Sete biomas em sequencia, com comprimentos crescentes e largura constante.
local BIOME_LENGTHS = {160, 180, 200, 220, 240, 260, 280}
local CORRIDOR_WIDTH = 140
local CORRIDOR_LENGTH = 0
for _, length in ipairs(BIOME_LENGTHS) do
    CORRIDOR_LENGTH = CORRIDOR_LENGTH + length
end
local WALL_HEIGHT, WALL_THICKNESS = 16, 3
-- Piso continuo, na mesma altura e com a mesma textura quadriculada.
makePart("ArenaFoundation", Vector3.new(WIDTH,4,DEPTH), Vector3.new(0,-2,0), dirtA, Enum.Material.Ground, true)
makePart("CorridorFoundation", Vector3.new(CORRIDOR_WIDTH,4,CORRIDOR_LENGTH), Vector3.new(0,-2,DEPTH/2+CORRIDOR_LENGTH/2), dirtA, Enum.Material.Ground, true)
local function floorTiles(xStart, zStart, nx, nz, colorXOffset, colorZOffset)
    for ix=0,nx-1 do
        for iz=0,nz-1 do
            local color = (ix+iz+colorXOffset+colorZOffset)%2 == 0 and grassA or grassB
            makePart("GrassCheckerTile", Vector3.new(TILE,0.14,TILE), Vector3.new(xStart+(ix+0.5)*TILE,0.07,zStart+(iz+0.5)*TILE), color, Enum.Material.SmoothPlastic, false)
        end
    end
end
floorTiles(-WIDTH/2,-DEPTH/2,WIDTH/TILE,DEPTH/TILE,0,0)
-- Uma faixa continua com sete regioes tematicas, apenas decorativas.
local biomes = {
    {name="FLORESTA", a=Color3.fromRGB(103,180,79), b=Color3.fromRGB(126,199,93), accent=Color3.fromRGB(50,125,59), kind="tree"},
    {name="LAGO", a=Color3.fromRGB(94,177,194), b=Color3.fromRGB(126,199,205), accent=Color3.fromRGB(58,135,165), kind="lake"},
    {name="DESERTO", a=Color3.fromRGB(226,192,122), b=Color3.fromRGB(239,208,143), accent=Color3.fromRGB(190,133,71), kind="cactus"},
    {name="SELVA", a=Color3.fromRGB(70,152,79), b=Color3.fromRGB(89,175,91), accent=Color3.fromRGB(35,105,67), kind="tree"},
    {name="NEVE", a=Color3.fromRGB(214,237,239), b=Color3.fromRGB(236,246,245), accent=Color3.fromRGB(112,183,206), kind="ice"},
    {name="VULCAO", a=Color3.fromRGB(95,78,76), b=Color3.fromRGB(120,89,79), accent=Color3.fromRGB(226,93,45), kind="rock"},
    {name="ABISMO", a=Color3.fromRGB(66,55,116), b=Color3.fromRGB(91,71,145), accent=Color3.fromRGB(86,205,218), kind="crystal"},
}
-- Os inicios sao acumulados; cada faixa preenche exatamente seu comprimento.
local biomeCursor = DEPTH/2
for index, biome in ipairs(biomes) do
    biome.length = BIOME_LENGTHS[index]
    biome.startZ = biomeCursor
    biomeCursor = biomeCursor + biome.length
    local startZ = biome.startZ
    for ix=0,CORRIDOR_WIDTH/TILE-1 do
        for iz=0,biome.length/TILE-1 do
            local color = (ix+iz)%2 == 0 and biome.a or biome.b
            makePart("GrassCheckerTile", Vector3.new(TILE,0.14,TILE), Vector3.new(-CORRIDOR_WIDTH/2+(ix+0.5)*TILE,0.07,startZ+(iz+0.5)*TILE), color, Enum.Material.SmoothPlastic, false)
        end
    end
end
-- Paredes de terra quadriculada; o fim do corredor nao tem parede.
local function wall(horizontal, edge, length, start, clipStart, clipEnd)
    clipStart, clipEnd = clipStart or 0, clipEnd or 0
    for segment=0,length/TILE-1 do
        local first=math.max(start+segment*TILE, start+clipStart)
        local last=math.min(start+(segment+1)*TILE, start+length-clipEnd)
        local run=(first+last)/2
        local segmentLength=last-first
        for row=0,1 do
            local color=(segment+row)%2 == 0 and dirtA or dirtB
            local size=horizontal and Vector3.new(segmentLength,8,WALL_THICKNESS) or Vector3.new(WALL_THICKNESS,8,segmentLength)
            local pos=horizontal and Vector3.new(run,(row+0.5)*8,edge) or Vector3.new(edge,(row+0.5)*8,run)
            makePart("CheckerDirtWall",size,pos,color,Enum.Material.SmoothPlastic,true)
        end
    end
end
wall(true,-DEPTH/2+WALL_THICKNESS/2,WIDTH,-WIDTH/2)
-- Laterais encaixadas entre as paredes, sem pecas sobrepostas nos cantos.
wall(false,-WIDTH/2+WALL_THICKNESS/2,DEPTH,-DEPTH/2,WALL_THICKNESS,WALL_THICKNESS)
wall(false,WIDTH/2-WALL_THICKNESS/2,DEPTH,-DEPTH/2,WALL_THICKNESS,WALL_THICKNESS)
local shoulder=(WIDTH-CORRIDOR_WIDTH)/2
wall(true,DEPTH/2-WALL_THICKNESS/2,shoulder,-WIDTH/2)
wall(true,DEPTH/2-WALL_THICKNESS/2,shoulder,CORRIDOR_WIDTH/2)
wall(false,-CORRIDOR_WIDTH/2+WALL_THICKNESS/2,CORRIDOR_LENGTH,DEPTH/2)
wall(false,CORRIDOR_WIDTH/2-WALL_THICKNESS/2,CORRIDOR_LENGTH,DEPTH/2)
-- Completa os dois cantos internos onde o corredor encontra a arena.
for _, side in ipairs({-1,1}) do
    for row=0,1 do
        local color=row == 0 and dirtA or dirtB
        makePart("CheckerDirtWall",Vector3.new(WALL_THICKNESS,8,WALL_THICKNESS),Vector3.new(side*(CORRIDOR_WIDTH/2-WALL_THICKNESS/2),(row+0.5)*8,DEPTH/2-WALL_THICKNESS/2),color,Enum.Material.SmoothPlastic,true)
    end
end
local function edge(size,pos) makePart("BrightGreenPerimeterRim",size,pos,rim,Enum.Material.SmoothPlastic,true) end
local y=16.5
edge(Vector3.new(WIDTH+8,1,8),Vector3.new(0,y,-DEPTH/2))
edge(Vector3.new(8,1,DEPTH-8),Vector3.new(-WIDTH/2,y,0))
edge(Vector3.new(8,1,DEPTH-8),Vector3.new(WIDTH/2,y,0))
edge(Vector3.new(shoulder,1,8),Vector3.new(-WIDTH/2+shoulder/2-4,y,DEPTH/2))
edge(Vector3.new(shoulder,1,8),Vector3.new(WIDTH/2-shoulder/2+4,y,DEPTH/2))
edge(Vector3.new(8,1,CORRIDOR_LENGTH+4),Vector3.new(-CORRIDOR_WIDTH/2,y,DEPTH/2+CORRIDOR_LENGTH/2-2))
edge(Vector3.new(8,1,CORRIDOR_LENGTH+4),Vector3.new(CORRIDOR_WIDTH/2,y,DEPTH/2+CORRIDOR_LENGTH/2-2))

-- Caminho visual da zona segura: livre de colisao e fora das esteiras.
local pathColor = Color3.fromRGB(242, 227, 166)
for _, side in ipairs({-1, 1}) do
    markReplaceableVisual(makePart("FaixaZonaSegura", Vector3.new(1, 0.04, DEPTH-20), Vector3.new(side*28, 0.17, 0), pathColor, Enum.Material.SmoothPlastic, false))
end
local function biomeSign(text, z, color)
    -- A placa fica acima do arco para que ele nao atravesse as letras.
    local board = markReplaceableVisual(makePart("PlacaBioma", Vector3.new(34, 6, 0.6), Vector3.new(0, 22.25, z), color, Enum.Material.SmoothPlastic, false))
    for _, face in ipairs({Enum.NormalId.Front, Enum.NormalId.Back}) do
        local surface = Instance.new("SurfaceGui")
        surface.Name = "NomeBioma"
        surface.Face = face
        surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
        surface.PixelsPerStud = 18
        surface.LightInfluence = 0
        surface.Parent = board
        local label = Instance.new("TextLabel")
        label.Size = UDim2.fromScale(0.92, 0.78)
        label.Position = UDim2.fromScale(0.04, 0.11)
        label.BackgroundTransparency = 1
        label.Text = text
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.TextStrokeColor3 = Color3.fromRGB(35, 35, 35)
        label.TextStrokeTransparency = 0.2
        label.TextScaled = true
        label.Font = Enum.Font.GothamBold
        label.Parent = surface
    end
end
local function decoration(name, size, position, color, material)
    return markReplaceableVisual(makePart(name, size, position, color, material or Enum.Material.SmoothPlastic, false))
end
-- Cenas laterais tematicas, todas sem colisao e fora do corredor central.
-- A quantidade de conjuntos acompanha o comprimento de cada bioma.
local function shapedDecoration(name, size, position, color, material, shape)
    local part = decoration(name, size, position, color, material)
    if shape then part.Shape = shape end
    return part
end
local function scenePart(name, size, x, y, z, color, material, shape)
    return shapedDecoration(name, size, Vector3.new(x, y, z), color, material, shape)
end
local function decorateBiome(biome, side, z, station)
    local x = side * 50
    local outerX = side * 58
    -- Alterna pequenos elementos de apoio entre estações, sem invadir o eixo do caminho.
    local variation = (station - 1 + (side == 1 and 1 or 0)) % 3 + 1
    if variation == 1 then
    if biome.name == "FLORESTA" then
        -- Tronco cilíndrico encaixado na copa; os dois volumes de folhas se sobrepõem.
        local trunk = scenePart("TroncoFloresta", Vector3.new(9, 3.2, 3.2), x, 4.64, z, Color3.fromRGB(111, 76, 48), Enum.Material.Wood, Enum.PartType.Cylinder)
        trunk.CFrame = CFrame.new(x, 4.64, z) * CFrame.Angles(0, 0, math.rad(90))
        scenePart("CopaBaixaFloresta", Vector3.new(11, 8, 11), x, 8.7, z, Color3.fromRGB(72, 145, 65), nil, Enum.PartType.Ball)
        scenePart("CopaAltaFloresta", Vector3.new(8.5, 7, 8.5), x, 12.7, z, Color3.fromRGB(105, 177, 75), nil, Enum.PartType.Ball)
        scenePart("PedraMusgoFloresta", Vector3.new(8, 4, 6), outerX, 2, z + side * 7, Color3.fromRGB(106, 126, 79), Enum.Material.Slate, Enum.PartType.Ball)
        local mushroomStem = scenePart("CogumeloFloresta", Vector3.new(2.7, 1.5, 1.5), x - side * 7, 1.49, z + 8, Color3.fromRGB(238, 222, 183), Enum.Material.Wood, Enum.PartType.Cylinder)
        mushroomStem.CFrame = CFrame.new(x - side * 7, 1.49, z + 8) * CFrame.Angles(0, 0, math.rad(90))
        scenePart("ChapeuCogumeloFloresta", Vector3.new(4.2, 1.8, 4.2), x - side * 7, 3.45, z + 8, Color3.fromRGB(203, 89, 68), nil, Enum.PartType.Ball)
    elseif biome.name == "LAGO" then
        scenePart("LaminaDaguaLago", Vector3.new(14, 0.12, 25), outerX, 0.16, z, Color3.fromRGB(89, 190, 207), Enum.Material.Glass)
        scenePart("IlhotaLago", Vector3.new(10, 2.4, 9), x, 1.1, z + side * 4, Color3.fromRGB(138, 167, 150), Enum.Material.Slate, Enum.PartType.Ball)
        for reed = 1, 3 do
            local rx = outerX - side * (reed * 2)
            local stemHeight = 4.4 + ((reed % 2) * 0.8)
            local stemY = 0.14 + stemHeight / 2
            local reedStem = scenePart("JuncoLago", Vector3.new(stemHeight, 0.8, 0.8), rx, stemY, z - 5 + reed * 3, Color3.fromRGB(77, 145, 100), Enum.Material.Grass, Enum.PartType.Cylinder)
            reedStem.CFrame = CFrame.new(rx, stemY, z - 5 + reed * 3) * CFrame.Angles(0, 0, math.rad(90))
            local flowerY = 0.14 + stemHeight + 0.5
            scenePart("FlorLago", Vector3.new(2.3, 1.2, 2.3), rx, flowerY, z - 5 + reed * 3, Color3.fromRGB(246, 222, 126), nil, Enum.PartType.Ball)
        end
        scenePart("PedraRedondaLago", Vector3.new(7, 4, 6), x + side * 3, 2, z - 9, Color3.fromRGB(167, 187, 182), Enum.Material.Slate, Enum.PartType.Ball)
    elseif biome.name == "DESERTO" then
        scenePart("DunaDeserto", Vector3.new(12, 2.5, 18), outerX, 1.39, z, Color3.fromRGB(224, 185, 112), Enum.Material.Sand, Enum.PartType.Ball)
        local cactus = scenePart("CactoPrincipalDeserto", Vector3.new(8, 3.2, 3.2), x, 4.14, z, Color3.fromRGB(65, 133, 76), Enum.Material.Grass, Enum.PartType.Cylinder)
        cactus.CFrame = CFrame.new(x, 4.14, z) * CFrame.Angles(0, 0, math.rad(90))
        scenePart("BracoCactoDeserto", Vector3.new(5.2, 2.1, 2.1), x + side * 3.5, 5.8, z + 1, Color3.fromRGB(65, 133, 76), Enum.Material.Grass, Enum.PartType.Cylinder)
        local cactusArmTop = scenePart("BracoVerticalDeserto", Vector3.new(3.4, 2.1, 2.1), x + side * 5.3, 7.25, z + 1, Color3.fromRGB(65, 133, 76), Enum.Material.Grass, Enum.PartType.Cylinder)
        cactusArmTop.CFrame = CFrame.new(x + side * 5.3, 7.25, z + 1) * CFrame.Angles(0, 0, math.rad(90))
        scenePart("RochaDeserto", Vector3.new(6, 3.5, 5), x - side * 8, 1.89, z + 9, Color3.fromRGB(181, 125, 78), Enum.Material.Sandstone, Enum.PartType.Ball)
        scenePart("CristalAmbraDeserto", Vector3.new(2.2, 4, 2.2), outerX, 2.14, z - 9, Color3.fromRGB(255, 201, 107), Enum.Material.Glass)
    elseif biome.name == "SELVA" then
        local jungleTrunk = scenePart("TroncoSelva", Vector3.new(13, 4, 4), x, 6.64, z, Color3.fromRGB(95, 68, 43), Enum.Material.Wood, Enum.PartType.Cylinder)
        jungleTrunk.CFrame = CFrame.new(x, 6.64, z) * CFrame.Angles(0, 0, math.rad(90))
        scenePart("FolhagemSelvaA", Vector3.new(15, 8, 12), x, 13, z, Color3.fromRGB(39, 118, 61), Enum.Material.Grass, Enum.PartType.Ball)
        scenePart("FolhagemSelvaB", Vector3.new(11, 7, 10), x + side * 5, 17, z + 2, Color3.fromRGB(66, 150, 69), Enum.Material.Grass, Enum.PartType.Ball)
        scenePart("LianaSelva", Vector3.new(0.8, 10, 0.8), x - side * 7, 10, z + 5, Color3.fromRGB(71, 135, 68), Enum.Material.Grass)
        scenePart("FolhaGrandeSelva", Vector3.new(8, 1, 5), outerX, 2.2, z - 7, Color3.fromRGB(42, 143, 73), Enum.Material.Grass)
        scenePart("FlorTropicalSelva", Vector3.new(3.2, 3.2, 3.2), x - side * 8, 1.8, z + 10, Color3.fromRGB(238, 103, 120), nil, Enum.PartType.Ball)
    elseif biome.name == "NEVE" then
        scenePart("BancoNeve", Vector3.new(14, 3, 20), outerX, 1.5, z, Color3.fromRGB(235, 246, 247), Enum.Material.Snow, Enum.PartType.Ball)
        local snowTrunk = scenePart("PinheiroNeveTronco", Vector3.new(8, 2.5, 2.5), x, 4.14, z + 2, Color3.fromRGB(100, 79, 61), Enum.Material.Wood, Enum.PartType.Cylinder)
        snowTrunk.CFrame = CFrame.new(x, 4.14, z + 2) * CFrame.Angles(0, 0, math.rad(90))
        scenePart("PinheiroNeveCopa", Vector3.new(10, 11, 10), x, 10, z + 2, Color3.fromRGB(65, 130, 119), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
        scenePart("PontaGeloNeve", Vector3.new(4, 10, 4), x - side * 8, 5, z - 8, Color3.fromRGB(133, 214, 231), Enum.Material.Glass)
        scenePart("CristalNeveSecundario", Vector3.new(3, 7, 3), x - side * 8, 3.5, z - 8, Color3.fromRGB(197, 242, 247), Enum.Material.Ice)
    elseif biome.name == "VULCAO" then
        -- Mini vulcão em três camadas de rocha escura, com cratera luminosa.
        local volcanoX = side * 51
        -- O piso visual termina em y=0.14; centros para a base apoiar e camadas sobrepostas.
        for layer, data in ipairs({{14, 2.14}, {10, 5.64}, {6, 8.64}}) do
            local diameter, centerY = data[1], data[2]
            local rock = scenePart("CamadaMiniVulcao", Vector3.new(4, diameter, diameter), volcanoX, centerY, z, Color3.fromRGB(67 + layer * 4, 55, 54), Enum.Material.Slate, Enum.PartType.Cylinder)
            rock.CFrame = CFrame.new(volcanoX, centerY, z) * CFrame.Angles(0, 0, math.rad(90))
        end
        local crater = scenePart("CrateraMiniVulcao", Vector3.new(0.35, 5, 5), volcanoX, 10.815, z, Color3.fromRGB(255, 113, 35), Enum.Material.Neon, Enum.PartType.Cylinder)
        crater.CFrame = CFrame.new(volcanoX, 10.815, z) * CFrame.Angles(0, 0, math.rad(90))
        -- Três filetes escalonados descem pela encosta; todos são decorativos e sem colisão.
        local flowLayout = {{3.2,10.5,0},{4.7,7.5,-2.2},{6.6,4.5,2.2}}
        for flow, data in ipairs(flowLayout) do
            local flowX = volcanoX + side * data[1]
            local flowY = data[2]
            local flowZ = z + data[3]
            local lava = scenePart("LavaEscorrendoMiniVulcao", Vector3.new(1.4, 0.2, 4.0), flowX, flowY, flowZ, Color3.fromRGB(255, 111 + flow * 18, 34), Enum.Material.Neon)
            lava.CFrame = CFrame.new(flowX, flowY, flowZ) * CFrame.Angles(math.rad(18), 0, math.rad(side * -8))
        end
        scenePart("RochaVulcaoGrande", Vector3.new(12, 8, 11), outerX, 4, z + side * 9, Color3.fromRGB(67, 55, 54), Enum.Material.Slate, Enum.PartType.Ball)
        scenePart("RochaVulcaoPequena", Vector3.new(7, 4, 6), x, 2, z + side * 13, Color3.fromRGB(87, 65, 60), Enum.Material.Slate, Enum.PartType.Ball)
        scenePart("LagoLavaVulcao", Vector3.new(16, 0.16, 7), side * 57, 0.18, z - side * 11, Color3.fromRGB(246, 83, 35), Enum.Material.Neon)
        scenePart("FendaLavaVulcao", Vector3.new(1.2, 0.18, 10), side * 62, 0.2, z + side * 10, Color3.fromRGB(255, 160, 48), Enum.Material.Neon)
        scenePart("BrasaVulcao", Vector3.new(2.5, 2.5, 2.5), side * 43, 5, z - side * 5, Color3.fromRGB(255, 126, 54), Enum.Material.Neon, Enum.PartType.Ball)
    else -- ABISMO
        scenePart("CristalAbismoAlto", Vector3.new(4, 15, 4), x, 7.5, z, Color3.fromRGB(72, 221, 232), Enum.Material.Neon)
        scenePart("CristalAbismoLargo", Vector3.new(4, 10, 4), x - side * 7, 5, z + 7, Color3.fromRGB(106, 130, 242), Enum.Material.Glass)
        scenePart("CristalAbismoCurto", Vector3.new(3, 8, 3), x + side * 7, 4, z - 7, Color3.fromRGB(175, 105, 244), Enum.Material.Neon)
        scenePart("RunasAbismo", Vector3.new(14, 0.14, 14), outerX, 0.2, z, Color3.fromRGB(94, 207, 231), Enum.Material.Neon)
        scenePart("OrbeAbismo", Vector3.new(3.5, 3.5, 3.5), outerX, 4, z, Color3.fromRGB(183, 237, 255), Enum.Material.Neon, Enum.PartType.Ball)
    end

    else
        local x, outer = side * 48, side * 58
        if biome.name == "FLORESTA" then
            if variation == 2 then
                scenePart("TroncoCaidoFloresta",Vector3.new(14,3,3),x,1.5,z,Color3.fromRGB(111,76,48),Enum.Material.Wood,Enum.PartType.Cylinder)
                scenePart("SamambaiaFlorestaA",Vector3.new(7,4,5),side*40,2,z-8,Color3.fromRGB(64,133,70),Enum.Material.Grass,Enum.PartType.Ball)
                scenePart("SamambaiaFlorestaB",Vector3.new(6,3,5),side*59,1.5,z+8,Color3.fromRGB(83,155,75),Enum.Material.Grass,Enum.PartType.Ball)
            else
                local youngTrunk = scenePart("ArvoreJovemFloresta",Vector3.new(7.5,2.5,2.5),side*44,3.89,z+1,Color3.fromRGB(111,76,48),Enum.Material.Wood,Enum.PartType.Cylinder)
                youngTrunk.CFrame = CFrame.new(side*44,3.89,z+1) * CFrame.Angles(0,0,math.rad(90))
                scenePart("CopaJovemFloresta",Vector3.new(8,7,8),side*44,8.6,z+1,Color3.fromRGB(105,177,75),nil,Enum.PartType.Ball)
                scenePart("PedraMusgoFloresta",Vector3.new(9,4,7),side*59,2,z-7,Color3.fromRGB(106,126,79),Enum.Material.Slate,Enum.PartType.Ball)
            end
        elseif biome.name == "LAGO" then
            if variation == 2 then
                scenePart("PocaLagoA",Vector3.new(12,0.12,15),outer,0.16,z-7,Color3.fromRGB(82,177,200),Enum.Material.Glass)
                scenePart("PocaLagoB",Vector3.new(9,0.12,11),side*47,0.16,z+8,Color3.fromRGB(108,201,211),Enum.Material.Glass)
                for n=1,3 do scenePart("PedraPassoLago",Vector3.new(4,1.5,4),side*(43+n*5),0.8,z-8+n*7,Color3.fromRGB(167,187,182),Enum.Material.Slate,Enum.PartType.Ball) end
            else
                scenePart("LagoaLago",Vector3.new(14,0.12,19),outer,0.16,z+1,Color3.fromRGB(79,178,200),Enum.Material.Glass)
                local lilyPad = scenePart("FolhaLirioLago",Vector3.new(0.35,5,5),side*52,0.4,z-6,Color3.fromRGB(80,153,104),Enum.Material.Grass,Enum.PartType.Cylinder)
                lilyPad.CFrame = CFrame.new(side*52,0.4,z-6) * CFrame.Angles(0,0,math.rad(90))
                scenePart("FlorLirioLago",Vector3.new(2.5,1.4,2.5),side*52,1,z-6,Color3.fromRGB(246,177,190),nil,Enum.PartType.Ball)
                scenePart("RochaLago",Vector3.new(8,4,7),side*48,2,z+8,Color3.fromRGB(137,164,161),Enum.Material.Slate,Enum.PartType.Ball)
            end
        elseif biome.name == "DESERTO" then
            if variation == 2 then
                scenePart("DunaDesertoLateral",Vector3.new(12,2.5,16),outer,1.39,z-7,Color3.fromRGB(231,194,121),Enum.Material.Sand,Enum.PartType.Ball)
                -- Pedra em três peças baixas: duas pernas apoiadas e uma verga curta.
                scenePart("ArcoPedraDesertoPilar",Vector3.new(2.3,6.2,2.5),side*43.5,3.24,z+3,Color3.fromRGB(181,125,78),Enum.Material.Sandstone)
                scenePart("ArcoPedraDesertoPilar",Vector3.new(2.3,6.2,2.5),side*48.5,3.24,z+3,Color3.fromRGB(181,125,78),Enum.Material.Sandstone)
                scenePart("ArcoPedraDesertoTopo",Vector3.new(7.3,1.8,2.5),side*46,7.15,z+3,Color3.fromRGB(181,125,78),Enum.Material.Sandstone)
                scenePart("PedraDeserto",Vector3.new(6,3.5,5),side*59,1.89,z+8,Color3.fromRGB(173,112,72),Enum.Material.Sandstone,Enum.PartType.Ball)
            else
                scenePart("DunaDesertoCrescente",Vector3.new(12,2.5,16),outer,1.39,z-3,Color3.fromRGB(239,203,134),Enum.Material.Sand,Enum.PartType.Ball)
                local palmTrunk = scenePart("PalmeiraDesertoTronco",Vector3.new(9,3,3),side*46,4.64,z+5,Color3.fromRGB(124,91,57),Enum.Material.Wood,Enum.PartType.Cylinder)
                palmTrunk.CFrame = CFrame.new(side*46,4.64,z+5) * CFrame.Angles(0,0,math.rad(90))
                scenePart("PalmeiraDesertoCopa",Vector3.new(10,3,10),side*46,9.5,z+5,Color3.fromRGB(81,140,74),Enum.Material.Grass,Enum.PartType.Ball)
                scenePart("FlorDeserto",Vector3.new(3,3,3),side*41,1.5,z+9,Color3.fromRGB(238,173,106),nil,Enum.PartType.Ball)
            end
        elseif biome.name == "SELVA" then
            if variation == 2 then
                scenePart("RaizSelvaA",Vector3.new(13,2,3),x,1,z,Color3.fromRGB(95,68,43),Enum.Material.Wood,Enum.PartType.Cylinder)
                scenePart("RaizSelvaB",Vector3.new(10,1.8,2.5),side*50,0.9,z+5,Color3.fromRGB(110,78,48),Enum.Material.Wood,Enum.PartType.Cylinder)
                scenePart("FolhaGrandeSelva",Vector3.new(9,1,5),side*42,2.2,z-7,Color3.fromRGB(42,143,73),Enum.Material.Grass)
                scenePart("OrquideaSelva",Vector3.new(3.5,3.5,3.5),side*61,1.8,z-8,Color3.fromRGB(178,91,208),nil,Enum.PartType.Ball)
            else
                local junglePalmTrunk = scenePart("PalmeiraSelvaTronco",Vector3.new(12,3,3),side*45,6.14,z+3,Color3.fromRGB(95,68,43),Enum.Material.Wood,Enum.PartType.Cylinder)
                junglePalmTrunk.CFrame = CFrame.new(side*45,6.14,z+3) * CFrame.Angles(0,0,math.rad(90))
                scenePart("PalmeiraSelvaCopa",Vector3.new(14,5,10),side*45,12,z+3,Color3.fromRGB(45,132,65),Enum.Material.Grass,Enum.PartType.Ball)
                scenePart("FolhaSelvaChao",Vector3.new(8,1,5),side*59,1,z-8,Color3.fromRGB(54,154,78),Enum.Material.Grass)
            end
        elseif biome.name == "NEVE" then
            if variation == 2 then
                scenePart("BancoNeveBaixo",Vector3.new(14,2.5,18),outer,1.25,z-6,Color3.fromRGB(235,246,247),Enum.Material.Snow,Enum.PartType.Ball)
                scenePart("BonecoNeveBase",Vector3.new(5,5,5),side*44,2.5,z+4,Color3.fromRGB(247,250,250),Enum.Material.Snow,Enum.PartType.Ball)
                scenePart("BonecoNeveCabeca",Vector3.new(3.5,3.5,3.5),side*44,6.5,z+4,Color3.fromRGB(247,250,250),Enum.Material.Snow,Enum.PartType.Ball)
                scenePart("CristalNeve",Vector3.new(4,8,4),side*61,4,z-8,Color3.fromRGB(133,214,231),Enum.Material.Ice)
            else
                scenePart("BancoNeveArco",Vector3.new(14,3,19),outer,1.5,z+5,Color3.fromRGB(236,246,245),Enum.Material.Snow,Enum.PartType.Ball)
                scenePart("PinheiroBaixoNeve",Vector3.new(8,9,8),side*43,4.5,z-5,Color3.fromRGB(77,137,125),Enum.Material.SmoothPlastic,Enum.PartType.Ball)
                scenePart("PedraGeloNeve",Vector3.new(5,6,5),side*59,3,z-7,Color3.fromRGB(133,214,231),Enum.Material.Ice,Enum.PartType.Ball)
                scenePart("EstalactiteNeve",Vector3.new(3,9,3),side*61,4.5,z+9,Color3.fromRGB(197,242,247),Enum.Material.Glass)
            end
        elseif biome.name == "VULCAO" then
            -- O vulcão com cratera e lava permanece em todas as estações;
            -- os acessórios ao redor é que alternam entre fumarola e escórias.
            local volcanoX = side * 51
            -- O piso visual termina em y=0.14; centros para a base apoiar e camadas sobrepostas.
            for layer, data in ipairs({{14,2.14},{10,5.64},{6,8.64}}) do
                local diameter, centerY = data[1], data[2]
                local rock = scenePart("CamadaMiniVulcao",Vector3.new(4,diameter,diameter),volcanoX,centerY,z,Color3.fromRGB(67+layer*4,55,54),Enum.Material.Slate,Enum.PartType.Cylinder)
                rock.CFrame = CFrame.new(volcanoX,centerY,z) * CFrame.Angles(0,0,math.rad(90))
            end
            local crater = scenePart("CrateraMiniVulcao",Vector3.new(0.35,5,5),volcanoX,10.815,z,Color3.fromRGB(255,113,35),Enum.Material.Neon,Enum.PartType.Cylinder)
            crater.CFrame = CFrame.new(volcanoX,10.815,z) * CFrame.Angles(0,0,math.rad(90))
            local flowLayout = {{3.2,10.5,0},{4.7,7.5,-2.2},{6.6,4.5,2.2}}
            for flow, data in ipairs(flowLayout) do
                local fx, fy, fz = volcanoX+side*data[1], data[2], z+data[3]
                local lava = scenePart("LavaEscorrendoMiniVulcao",Vector3.new(1.4,0.2,4),fx,fy,fz,Color3.fromRGB(255,111+flow*18,34),Enum.Material.Neon)
                lava.CFrame = CFrame.new(fx,fy,fz) * CFrame.Angles(math.rad(18),0,math.rad(side*-8))
            end
            if variation == 2 then
                scenePart("FendaLavaVulcao",Vector3.new(1.2,0.18,10),side*61,0.2,z+10,Color3.fromRGB(255,160,48),Enum.Material.Neon)
                scenePart("FumarolaVulcao",Vector3.new(5,2,5),side*59,1,z+8,Color3.fromRGB(100,89,82),Enum.Material.Slate,Enum.PartType.Cylinder)
                scenePart("BrilhoFumarolaVulcao",Vector3.new(2.5,0.16,2.5),side*59,2.1,z+8,Color3.fromRGB(255,132,39),Enum.Material.Neon)
                scenePart("RochaVulcao",Vector3.new(9,6,8),side*42,3,z-10,Color3.fromRGB(67,55,54),Enum.Material.Slate,Enum.PartType.Ball)
            else
                scenePart("BombasVulcanicas",Vector3.new(4,4,4),side*60,2,z-8,Color3.fromRGB(55,48,47),Enum.Material.Slate,Enum.PartType.Ball)
                scenePart("BrasaChaoVulcao",Vector3.new(2,2,2),side*60,4,z-8,Color3.fromRGB(255,124,39),Enum.Material.Neon,Enum.PartType.Ball)
                scenePart("LagoLavaVulcao",Vector3.new(12,0.16,7),side*58,0.18,z+11,Color3.fromRGB(246,83,35),Enum.Material.Neon)
                scenePart("RochaVulcaoPequena",Vector3.new(8,5,7),side*42,2.5,z+12,Color3.fromRGB(87,65,60),Enum.Material.Slate,Enum.PartType.Ball)
            end
        else
            if variation == 2 then
                scenePart("CristaisAbismoGrupoA",Vector3.new(3,9,3),side*44,4.5,z-5,Color3.fromRGB(175,105,244),Enum.Material.Neon)
                scenePart("CristaisAbismoGrupoB",Vector3.new(4,13,4),side*52,6.5,z+3,Color3.fromRGB(72,221,232),Enum.Material.Glass)
                scenePart("CristalAbismoGrupoC",Vector3.new(3,7,3),side*60,3.5,z+9,Color3.fromRGB(106,130,242),Enum.Material.Neon)
            else
                scenePart("ArcoCristalAbismo",Vector3.new(8,3,3),side*46,6,z-3,Color3.fromRGB(90,201,224),Enum.Material.Glass)
                scenePart("CristalAbismoPilar",Vector3.new(4,12,4),side*59,6,z,Color3.fromRGB(106,130,242),Enum.Material.Neon)
                scenePart("RunaAbismoPequena",Vector3.new(10,0.14,10),side*47,0.2,z+8,Color3.fromRGB(145,113,239),Enum.Material.Neon)
                scenePart("PedraAbismo",Vector3.new(7,4,6),side*61,2,z+9,Color3.fromRGB(75,68,114),Enum.Material.Slate,Enum.PartType.Ball)
            end
        end
    end
    -- Um detalhe complementar diferente em cada estação impede blocos idênticos.
    local accentX = side * 61
    if biome.name == "FLORESTA" then
        if variation == 1 then
            scenePart("SamambaiaFloresta", Vector3.new(5, 3, 4), accentX, 1.5, z - 8, Color3.fromRGB(64, 133, 70), Enum.Material.Grass)
        elseif variation == 2 then
            local stump = scenePart("TocoFloresta", Vector3.new(2.5, 5, 5), accentX, 1.39, z + 8, Color3.fromRGB(124, 84, 52), Enum.Material.Wood, Enum.PartType.Cylinder)
            stump.CFrame = CFrame.new(accentX, 1.39, z + 8) * CFrame.Angles(0,0,math.rad(90))
        else
            scenePart("PedrasFloresta", Vector3.new(5, 2.5, 4), accentX, 1.25, z - 8, Color3.fromRGB(112, 130, 83), Enum.Material.Slate, Enum.PartType.Ball)
        end
    elseif biome.name == "LAGO" then
        if variation == 1 then
            scenePart("ConchaLago", Vector3.new(3, 1.2, 2), accentX, 0.7, z - 8, Color3.fromRGB(246, 220, 184), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
        elseif variation == 2 then
            scenePart("PedraLagoLisa", Vector3.new(5, 2, 4), accentX, 1, z + 8, Color3.fromRGB(160, 190, 187), Enum.Material.Slate, Enum.PartType.Ball)
        else
            local reedHeight = 5.2
            local reedY = 0.14 + reedHeight / 2
            local tallReed = scenePart("JuncoLagoAlto", Vector3.new(reedHeight, 0.7, 0.7), accentX, reedY, z - 8, Color3.fromRGB(77, 145, 100), Enum.Material.Grass, Enum.PartType.Cylinder)
            tallReed.CFrame = CFrame.new(accentX, reedY, z - 8) * CFrame.Angles(0, 0, math.rad(90))
            scenePart("FlorJuncoLago", Vector3.new(2, 1.2, 2), accentX, 5.94, z - 8, Color3.fromRGB(246, 222, 126), nil, Enum.PartType.Ball)
        end
    elseif biome.name == "DESERTO" then
        if variation == 1 then
            scenePart("ArbustoSecoDeserto", Vector3.new(5, 3, 5), accentX, 1.5, z - 8, Color3.fromRGB(162, 127, 77), Enum.Material.Sand, Enum.PartType.Ball)
        elseif variation == 2 then
            scenePart("PedraVermelhaDeserto", Vector3.new(5, 3, 4), accentX, 1.5, z + 8, Color3.fromRGB(173, 112, 72), Enum.Material.Sandstone, Enum.PartType.Ball)
        else
            scenePart("FlorDoDeserto", Vector3.new(2.5, 2.5, 2.5), accentX, 1.3, z - 8, Color3.fromRGB(238, 173, 106), nil, Enum.PartType.Ball)
        end
    elseif biome.name == "SELVA" then
        if variation == 1 then
            scenePart("FolhaChaoSelva", Vector3.new(7, 1.1, 4), accentX, 0.8, z - 8, Color3.fromRGB(45, 139, 70), Enum.Material.Grass)
        elseif variation == 2 then
            scenePart("FlorOrquideaSelva", Vector3.new(3, 3, 3), accentX, 1.5, z + 8, Color3.fromRGB(178, 91, 208), nil, Enum.PartType.Ball)
        else
            scenePart("PedraMusgoSelva", Vector3.new(5, 3, 5), accentX, 1.5, z - 8, Color3.fromRGB(82, 120, 75), Enum.Material.Slate, Enum.PartType.Ball)
        end
    elseif biome.name == "NEVE" then
        if variation == 1 then
            scenePart("PinheiroBaixoNeve", Vector3.new(7, 8, 7), accentX, 4, z - 8, Color3.fromRGB(77, 137, 125), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
        elseif variation == 2 then
            scenePart("BonecoNeveBase", Vector3.new(5, 5, 5), accentX, 2.5, z + 8, Color3.fromRGB(247, 250, 250), Enum.Material.Snow, Enum.PartType.Ball)
            scenePart("BonecoNeveCabeca", Vector3.new(3.5, 3.5, 3.5), accentX, 6.5, z + 8, Color3.fromRGB(247, 250, 250), Enum.Material.Snow, Enum.PartType.Ball)
        else
            scenePart("PedraGeloNeve", Vector3.new(4, 5, 4), accentX, 2.5, z - 8, Color3.fromRGB(133, 214, 231), Enum.Material.Ice, Enum.PartType.Ball)
        end
    elseif biome.name == "VULCAO" then
        if variation == 1 then
            scenePart("FumarolaVulcao", Vector3.new(5, 2, 5), accentX, 1, z - 8, Color3.fromRGB(100, 89, 82), Enum.Material.Slate, Enum.PartType.Cylinder)
            scenePart("BrilhoFumarolaVulcao", Vector3.new(2.5, 0.16, 2.5), accentX, 2.1, z - 8, Color3.fromRGB(255, 132, 39), Enum.Material.Neon)
        elseif variation == 2 then
            scenePart("EscoriaVulcao", Vector3.new(5, 3, 4), accentX, 1.5, z + 8, Color3.fromRGB(65, 54, 52), Enum.Material.Slate, Enum.PartType.Ball)
        else
            scenePart("BombasVulcanicas", Vector3.new(3, 3, 3), accentX, 1.5, z - 8, Color3.fromRGB(55, 48, 47), Enum.Material.Slate, Enum.PartType.Ball)
            scenePart("BrasaChaoVulcao", Vector3.new(1.5, 1.5, 1.5), accentX, 3.5, z - 8, Color3.fromRGB(255, 124, 39), Enum.Material.Neon, Enum.PartType.Ball)
        end
    else -- ABISMO
        if variation == 1 then
            scenePart("ArcoCristalAbismo", Vector3.new(7, 3, 3), accentX, 6, z - 8, Color3.fromRGB(90, 201, 224), Enum.Material.Glass)
        elseif variation == 2 then
            scenePart("OrbesAbismo", Vector3.new(2.5, 2.5, 2.5), accentX, 3, z + 8, Color3.fromRGB(195, 145, 255), Enum.Material.Neon, Enum.PartType.Ball)
        else
            scenePart("RunaAbismoPequena", Vector3.new(6, 0.14, 6), accentX, 0.2, z - 8, Color3.fromRGB(145, 113, 239), Enum.Material.Neon)
        end
    end
end
for _, biome in ipairs(biomes) do
    local startZ = biome.startZ
    -- Marcador discreto no piso, arco elevado e placa legivel em ambos sentidos.
    decoration("DivisoriaBioma", Vector3.new(CORRIDOR_WIDTH-6, 0.12, 2), Vector3.new(0, 0.18, startZ+2), biome.accent)
    decoration("ArcoBioma", Vector3.new(CORRIDOR_WIDTH-6, 1.5, 1.5), Vector3.new(0, 17.5, startZ+3), biome.accent)
    biomeSign(biome.name, startZ+3, biome.accent)
    local stationCount = math.max(3, math.floor((biome.length + 30) / 60))
    for station = 1, stationCount do
        local z = startZ + (station - 0.5) * biome.length / stationCount
        for _, side in ipairs({-1, 1}) do
            decorateBiome(biome, side, z, station)
        end
    end
end
-- Oito bases com dez vagas e coletores individuais. Animais serao criados depois.
-- Os modelos futuros ficam em ServerStorage/ModelosAnimais e definem o atributo
-- numerico inteiro RendaPorSegundo no proprio modelo armazenado no servidor.
local ServerStorage = game:GetService("ServerStorage")
local GalinhaProcedural = require(script.Parent:WaitForChild("GalinhaProcedural"))
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local bases = {}
local playerBases = {}
local safeZone = { minX = -WIDTH/2, maxX = WIDTH/2, minZ = -DEPTH/2, maxZ = DEPTH/2 }
local captureByPlayer = {}
local captureByModel = {}
local biomeAnimalStates = {}
local updateAnimalRegistry
local updateAnimalRegistryForAll
local addBiomeCapturePrompt
local startBiomeCapture
local rollbackCapture
local cancelCapturesForPlayer
local function animalMessage(player, message)
    local gui = player:FindFirstChildOfClass("PlayerGui")
    if not gui then return end
    local screen = Instance.new("ScreenGui")
    screen.Name = "AvisoVagaAnimal"
    screen.ResetOnSpawn = false
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.8, 0, 0, 44)
    label.Position = UDim2.new(0.1, 0, 0.8, 0)
    label.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
    label.BackgroundTransparency = 0.2
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextScaled = true
    label.Text = message
    label.Parent = screen
    screen.Parent = gui
    Debris:AddItem(screen, 3)
end
local function surfaceText(part, face, name, text, textColor)
    local gui = Instance.new("SurfaceGui")
    gui.Name = name
    gui.Face = face
    gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    gui.PixelsPerStud = 24
    gui.LightInfluence = 0
    gui.Parent = part
    local label = Instance.new("TextLabel")
    label.Name = name .. "Texto"
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = textColor
    label.TextStrokeColor3 = Color3.fromRGB(35, 35, 35)
    label.TextStrokeTransparency = 0.35
    label.TextScaled = true
    label.Font = Enum.Font.GothamBold
    label.Parent = gui
    return label, gui
end
local function availableMoney(player)
    local stats = player:FindFirstChild("leaderstats")
    if stats and not stats:IsA("Folder") then return nil end
    if not stats then
        stats = Instance.new("Folder")
        stats.Name = "leaderstats"
        stats.Parent = player
    end
    local money = stats:FindFirstChild("Dinheiro")
    if money and not money:IsA("IntValue") then return nil end
    if not money then
        money = Instance.new("IntValue")
        money.Name = "Dinheiro"
        money.Value = 0
        money.Parent = stats
    end
    return money
end
local function setupAnimalSlot(slot, collector, baseNumber, slotNumber)
    slot:SetAttribute("BaseNumero", baseNumber)
    slot:SetAttribute("VagaNumero", slotNumber)
    collector:SetAttribute("BaseNumero", baseNumber)
    collector:SetAttribute("VagaNumero", slotNumber)
    collector.CanTouch = true
    local amountLabel = surfaceText(collector, Enum.NormalId.Top, "ValorColeta", "$0", Color3.fromRGB(255, 255, 255))
    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Colocar animal"
    prompt.ObjectText = "Vaga " .. slotNumber
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = 9
    prompt.RequiresLineOfSight = false
    prompt.Parent = slot
    local slotState = { occupied = false, prompt = prompt, model = nil, rate = 0, started = 0, label = amountLabel, reservedBy = nil, slot = slot }
    table.insert(bases[baseNumber].slots, slotState)
    local function pending()
        if not slotState.occupied or slotState.rate <= 0 then return 0 end
        return math.floor(math.max(0, os.clock() - slotState.started)) * slotState.rate
    end
    collector.Touched:Connect(function(hit)
        local character = hit and hit:FindFirstAncestorOfClass("Model")
        local player = character and Players:GetPlayerFromCharacter(character)
        if not player or bases[baseNumber].owner ~= player or not slotState.occupied then return end
        local root = character:FindFirstChild("HumanoidRootPart")
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if not root or not humanoid or humanoid.Health <= 0 or (root.Position - collector.Position).Magnitude > 12 then return end
        local amount = pending()
        if amount <= 0 then return end
        local money = availableMoney(player)
        if not money then return end
        local elapsedSeconds = math.floor(math.max(0, os.clock() - slotState.started))
        money.Value = money.Value + amount
        slotState.started = slotState.started + elapsedSeconds
        slotState.label.Text = "$0"
    end)
    prompt.Triggered:Connect(function(player)
        if bases[baseNumber].owner ~= player then
            animalMessage(player, "Esta vaga pertence ao dono da base.")
            return
        end
        if slotState.occupied then return end
        if slotState.reservedBy then
            animalMessage(player, "Esta vaga esta reservada para uma entrega em andamento.")
            return
        end
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not root or not humanoid or humanoid.Health <= 0 or (root.Position - slot.Position).Magnitude > 11 then return end
        local tool = character:FindFirstChildOfClass("Tool")
        local animalId = tool and tool:GetAttribute("AnimalId")
        if type(animalId) ~= "string" or not animalId:match("^[%w_-]+$") then
            animalMessage(player, "Equipe um animal para colocar nesta vaga.")
            return
        end
        local folder = ServerStorage:FindFirstChild("ModelosAnimais")
        local template = folder and folder:IsA("Folder") and folder:FindFirstChild(animalId)
        if not template or not template:IsA("Model") or not template.Archivable then
            animalMessage(player, "Este animal ainda nao esta disponivel.")
            return
        end
        local rate = template:GetAttribute("RendaPorSegundo")
        if type(rate) ~= "number" or rate ~= rate or rate < 0 or rate > 1000000 or rate % 1 ~= 0 then
            animalMessage(player, "Este animal ainda nao tem renda configurada.")
            return
        end
        slotState.occupied = true
        local model
        local ok, err = pcall(function()
            model = template:Clone()
            assert(model, "Modelo nao pode ser clonado")
            local hasPart = false
            for _, item in ipairs(model:GetDescendants()) do
                if item:IsA("BasePart") then
                    hasPart = true
                    item.Anchored = true
                    item.CanCollide = false
                    item.CanTouch = false
                elseif item:IsA("LuaSourceContainer") or item:IsA("ProximityPrompt") then
                    item:Destroy()
                end
            end
            assert(hasPart, "Modelo nao tem partes")
            local box, size = model:GetBoundingBox()
            assert(size.X <= 16 and size.Z <= 18 and size.Y <= 18, "Modelo maior que a vaga")
            model.Name = "AnimalNaBase"
            model:SetAttribute("DonoUserId", player.UserId)
            model:SetAttribute("AnimalId", animalId)
            model:PivotTo(model:GetPivot() + Vector3.new(slot.Position.X - box.Position.X, slot.Position.Y + slot.Size.Y / 2 + size.Y / 2 - box.Position.Y, slot.Position.Z - box.Position.Z))
            model.Parent = map
        end)
        if not ok then
            if model then model:Destroy() end
            slotState.occupied = false
            warn("[VagaAnimal] Nao foi possivel colocar o animal: " .. tostring(err))
            animalMessage(player, "Nao foi possivel colocar esse animal.")
            return
        end
        slotState.model = model
        slotState.rate = rate
        slotState.started = os.clock()
        slotState.label.Text = "$0"
        prompt.Enabled = false
        tool:Destroy()
        animalMessage(player, "Animal colocado na vaga!")
    end)
end
-- Captura no bioma: o animal selvagem existente e montado e entregue na base do jogador.
local function slotHasRoom(slotState)
    return slotState and not slotState.occupied and not slotState.reservedBy and not slotState.model
end

local function findFreeSlot(baseState)
    if not baseState or not baseState.owner then return nil end
    for _, candidate in ipairs(baseState.slots) do
        if slotHasRoom(candidate) then return candidate end
    end
    return nil
end

local function positionAnimalAtSlot(model, slot)
    local box, size = model:GetBoundingBox()
    model:PivotTo(model:GetPivot() + Vector3.new(
        slot.Position.X - box.Position.X,
        slot.Position.Y + slot.Size.Y / 2 + size.Y / 2 - box.Position.Y,
        slot.Position.Z - box.Position.Z
    ))
end

local function clearMount(session)
    if session.mountConnections then
        for _, connection in ipairs(session.mountConnections) do
            if connection then connection:Disconnect() end
        end
        session.mountConnections = nil
    end
    if session.rideConnection then
        session.rideConnection:Disconnect()
        session.rideConnection = nil
    end
    if session.mountLink and session.mountLink.Parent then session.mountLink:Destroy() end
    session.mountLink = nil
    for _, weld in ipairs(session.mountWelds or {}) do
        if weld and weld.Parent then weld:Destroy() end
    end
    session.mountWelds = nil
    for _, saved in ipairs(session.partStates or {}) do
        local part = saved.part
        if part and part.Parent then
            part.Anchored = saved.anchored
            part.CanCollide = saved.canCollide
            part.CanTouch = saved.canTouch
            part.CanQuery = saved.canQuery
            part.Massless = saved.massless
        end
    end
    session.partStates = nil
    if session.character and session.character.Parent then
        session.character:SetAttribute("MontadoEmAnimal", false)
    end
    local humanoid = session.humanoid
    if humanoid and humanoid.Parent and session.autoRotate ~= nil then
        humanoid.AutoRotate = session.autoRotate
    end
    local model = session.model
    if model then
        if session.originalModelScale then
            pcall(function() model:ScaleTo(session.originalModelScale) end)
        end
        model.PrimaryPart = session.previousPrimaryPart
    end
    session.originalModelScale = nil
end

local function releaseCapture(session)
    if not session or not session.active then return false end
    session.active = false
    if captureByPlayer[session.player] == session then captureByPlayer[session.player] = nil end
    if captureByModel[session.model] == session then captureByModel[session.model] = nil end
    clearMount(session)
    return true
end

rollbackCapture = function(session, message)
    if not releaseCapture(session) then return end
    local destinationSlot = session.destinationSlot
    if destinationSlot and destinationSlot.reservedBy == session then
        destinationSlot.reservedBy = nil
        if not destinationSlot.occupied then destinationSlot.label.Text = "$0" end
    end
    local state = session.biomeState
    if state and state.model == session.model then state.capturedBy = nil end
    local model = session.model
    if model and model.Parent then
        local ok, err = pcall(function()
            model.Name = "AnimalNoBioma"
            model:SetAttribute("DonoUserId", nil)
            model:SetAttribute("DonoOriginalUserId", nil)
            model:SetAttribute("AnimalId", session.animalId)
            model:SetAttribute("Bioma", session.biome.name)
            model:SetAttribute("EmTransito", nil)
            model.Parent = map
            model:PivotTo(session.originPivot)
        end)
        if not ok then warn("[CapturaBioma] Nao foi possivel restaurar a posicao do animal: " .. tostring(err)) end
    end
    if session.prompt and session.prompt.Parent then session.prompt.Enabled = true end
    if message and session.player and session.player.Parent == Players then animalMessage(session.player, message) end
    if session.player then task.defer(function() if updateAnimalRegistry then updateAnimalRegistry(session.player) end end) end
end

local function makeRideable(session)
    local model = session.model
    local root = model.PrimaryPart
    if not root or not root:IsA("BasePart") then
        for _, item in ipairs(model:GetDescendants()) do
            if item:IsA("BasePart") then root = item break end
        end
    end
    local character = session.character
    local riderRoot = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = session.humanoid
    assert(root and riderRoot and riderRoot:IsA("BasePart") and humanoid, "Modelo ou personagem sem parte principal")
    session.previousPrimaryPart = model.PrimaryPart
    model.PrimaryPart = root
    session.partStates = {}
    session.mountWelds = {}

    -- A galinha procedural ganha apenas um pequeno aumento visual; ScaleTo usa
    -- o pivot do modelo, e o tamanho original e restaurado ao desmontar.
    if GalinhaProcedural.IsGenerated(model) then
        local scaleOk, originalScale = pcall(function() return model:GetScale() end)
        if scaleOk and type(originalScale) == "number" then
            session.originalModelScale = originalScale
            pcall(function() model:ScaleTo(originalScale * 1.08) end)
        end
    end
    for _, item in ipairs(model:GetDescendants()) do
        if item:IsA("BasePart") then
            table.insert(session.partStates, {
                part = item, anchored = item.Anchored, canCollide = item.CanCollide,
                canTouch = item.CanTouch, canQuery = item.CanQuery, massless = item.Massless,
            })
            item.Anchored = false
            item.CanCollide = false
            item.CanTouch = false
            item.CanQuery = false
            item.Massless = true
            if item ~= root then
                local weld = Instance.new("WeldConstraint")
                weld.Name = "VinculoMontariaBioma"
                weld.Part0 = root
                weld.Part1 = item
                weld.Parent = root
                table.insert(session.mountWelds, weld)
            end
        end
    end

    -- O Humanoid continua andando com o controle padrão, sem usar Seat.
    -- A pose visual é aplicada em cada cliente enquanto o atributo estiver ativo.
    session.autoRotate = humanoid.AutoRotate
    humanoid.AutoRotate = true
    humanoid.Sit = false
    local seatOffset = root.Size.Y * 0.5 + 0.95
    model:PivotTo(riderRoot.CFrame * CFrame.new(0, -seatOffset, 0.45))
    local mountLink = Instance.new("WeldConstraint")
    mountLink.Name = "VinculoJogadorGalinha"
    mountLink.Part0 = root
    mountLink.Part1 = riderRoot
    mountLink.Parent = root
    session.mountLink = mountLink

    -- A mesma assembly usa o network owner do jogador; controles padrao,
    -- inclusive o thumbstick Android, continuam sendo do Humanoid.
    local ownershipOk, networkOwner = pcall(function()
        riderRoot:SetNetworkOwner(session.player)
        return riderRoot:GetNetworkOwner()
    end)
    assert(ownershipOk and networkOwner == session.player, "Nao foi possivel habilitar controles normais da montaria")
    character:SetAttribute("MontadoEmAnimal", true)
end

local function inBiome(position, biome)
    return position.X >= -CORRIDOR_WIDTH/2 and position.X <= CORRIDOR_WIDTH/2
        and position.Z >= biome.startZ and position.Z <= biome.startZ + biome.length
end

local function inSafeZone(position)
    return position.X >= safeZone.minX and position.X <= safeZone.maxX
        and position.Z >= safeZone.minZ and position.Z <= safeZone.maxZ
end

-- Mantem a montaria dentro da arena e do corredor; sair do mapa nao pode prender reservas.
local function inCaptureRoute(position)
    if position.Y < -8 or position.Y > 80 then return false end
    if position.Z < DEPTH / 2 then return inSafeZone(position) end
    return position.Z <= DEPTH / 2 + CORRIDOR_LENGTH
        and math.abs(position.X) <= CORRIDOR_WIDTH / 2
end

addBiomeCapturePrompt = function(model, state)
    local root = model.PrimaryPart
    if not root or not root:IsA("BasePart") then
        for _, item in ipairs(model:GetDescendants()) do
            if item:IsA("BasePart") then root = item break end
        end
    end
    if not root then return end
    local prompt = Instance.new("ProximityPrompt")
    prompt.Name = "PromptMontarAnimalBioma"
    prompt.ActionText = "Montar e capturar"
    prompt.ObjectText = state.animalId
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
    prompt.HoldDuration = 1
    prompt.MaxActivationDistance = 10
    prompt.RequiresLineOfSight = false
    prompt.Parent = root
    state.prompt = prompt
    prompt.Triggered:Connect(function(player) startBiomeCapture(player, model, state, prompt) end)
end

startBiomeCapture = function(player, model, state, prompt)
    if not player or player.Parent ~= Players or not model or model.Parent ~= map then return end
    if captureByPlayer[player] or captureByModel[model] then
        animalMessage(player, "Voce ja esta conduzindo um animal.")
        return
    end
    if not state or state.model ~= model or state.capturedBy or biomeAnimalStates[model] ~= state then
        animalMessage(player, "Este animal nao esta disponivel para captura.")
        return
    end
    local destinationBase = playerBases[player]
    if not destinationBase or destinationBase.owner ~= player then
        animalMessage(player, "Voce precisa de uma base para guardar o animal.")
        return
    end
    local destinationSlot = findFreeSlot(destinationBase)
    if not destinationSlot then
        animalMessage(player, "Sua base precisa ter uma vaga livre antes da captura.")
        return
    end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local animalRoot = model.PrimaryPart
    if not animalRoot then
        for _, item in ipairs(model:GetDescendants()) do if item:IsA("BasePart") then animalRoot = item break end end
    end
    if not root or not humanoid or humanoid.Health <= 0 or not animalRoot
        or (root.Position - animalRoot.Position).Magnitude > 12 or not inBiome(root.Position, state.biome)
        or not inBiome(animalRoot.Position, state.biome) then return end
    local animalId = state.animalId
    if type(animalId) ~= "string" or animalId == "" then return end
    local rate = state.rate or 0
    local session = {
        active = true, player = player, biomeState = state, biome = state.biome,
        destinationBase = destinationBase, destinationSlot = destinationSlot,
        model = model, prompt = prompt, animalId = animalId, rate = rate,
        elapsedSeconds = 0, originPivot = model:GetPivot(), character = character, humanoid = humanoid,
        horizontalSlack = 6, verticalSlack = 8, startedAt = os.clock(),
    }
    -- Reserva-se a vaga antes de qualquer espera; duas capturas nao podem disputar a mesma vaga.
    captureByPlayer[player] = session
    captureByModel[model] = session
    state.capturedBy = session
    destinationSlot.reservedBy = session
    destinationSlot.label.Text = "RESERVADA"
    prompt.Enabled = false
    updateAnimalRegistryForAll()
    model:SetAttribute("EmTransito", true)
    model:SetAttribute("DonoUserId", player.UserId)
    local ok, err = pcall(function() makeRideable(session) end)
    if not ok then
        rollbackCapture(session, "Nao foi possivel montar; o animal voltou ao bioma.")
        warn("[CapturaBioma] Falha ao preparar montaria: " .. tostring(err))
        return
    end
    animalMessage(player, "Leve o animal montado para qualquer ponto da area das bases!")
    session.mountConnections = {}
    table.insert(session.mountConnections, humanoid.Died:Connect(function()
        rollbackCapture(session, "Voce morreu; o animal voltou ao bioma.")
    end))
    table.insert(session.mountConnections, player.CharacterRemoving:Connect(function(removing)
        if removing == character then rollbackCapture(session, "Montaria encerrada; o animal voltou ao bioma.") end
    end))
    session.rideConnection = RunService.Heartbeat:Connect(function(deltaTime)
        if not session.active then return end
        if player.Parent ~= Players or player.Character ~= character or not model.Parent or model.Parent ~= map
            or not session.mountLink or not session.mountLink.Parent then
            rollbackCapture(session, "A montaria foi perdida; o animal voltou ao bioma.")
            return
        end
        if destinationSlot.reservedBy ~= session or destinationSlot.occupied
            or playerBases[player] ~= destinationBase or destinationBase.owner ~= player then
            rollbackCapture(session, "A vaga deixou de estar disponivel; o animal voltou ao bioma.")
            return
        end
        local currentPosition = model:GetPivot().Position
        local previousPosition = session.lastRidePosition or currentPosition
        local stepTime = math.clamp(deltaTime, 0.001, 0.25)
        local movementDelta = currentPosition - previousPosition
        local horizontalDistance = Vector3.new(movementDelta.X, 0, movementDelta.Z).Magnitude
        local verticalDistance = math.abs(movementDelta.Y)
        -- Token buckets deixam pequena tolerancia para replicacao/jump, sem dar
        -- os 6 studs de folga a cada frame que permitiriam acelerar via teleporte.
        local horizontalSlack = math.min(8, session.horizontalSlack + 3 * stepTime)
        local verticalSlack = math.min(10, session.verticalSlack + 4 * stepTime)
        local expectedHorizontal = 24 * stepTime
        local expectedVertical = 70 * stepTime
        if horizontalDistance > expectedHorizontal + horizontalSlack
            or verticalDistance > expectedVertical + verticalSlack then
            rollbackCapture(session, "Movimento invalido detectado; o animal voltou ao bioma.")
            return
        end
        session.horizontalSlack = math.max(0, horizontalSlack - math.max(0, horizontalDistance - expectedHorizontal))
        session.verticalSlack = math.max(0, verticalSlack - math.max(0, verticalDistance - expectedVertical))
        session.lastRidePosition = currentPosition
        local riderRoot = character:FindFirstChild("HumanoidRootPart")
        if not riderRoot or (riderRoot.Position - currentPosition).Magnitude > 8 then
            rollbackCapture(session, "Voce se afastou da montaria; o animal voltou ao bioma.")
            return
        end
        if os.clock() - session.startedAt > 300 then
            rollbackCapture(session, "O prazo da captura terminou; o animal voltou ao bioma.")
            return
        end
        if not inCaptureRoute(currentPosition) or not inCaptureRoute(riderRoot.Position) then
            rollbackCapture(session, "Voce saiu da rota; o animal voltou ao bioma.")
            return
        end
        if inSafeZone(model:GetPivot().Position) and inSafeZone(riderRoot.Position) then
            if destinationSlot.reservedBy ~= session or destinationSlot.occupied or destinationSlot.model then
                rollbackCapture(session, "Nao ha mais vaga livre; o animal voltou ao bioma.")
                return
            end
            local success, deliveryError = pcall(function()
                clearMount(session)
                model.Name = "AnimalNaBase"
                model:SetAttribute("DonoUserId", player.UserId)
                model:SetAttribute("DonoOriginalUserId", nil)
                model:SetAttribute("AnimalId", animalId)
                model:SetAttribute("Bioma", nil)
                model:SetAttribute("EmTransito", nil)
                positionAnimalAtSlot(model, destinationSlot.slot)
                model.Parent = map
            end)
            if not success then
                warn("[CapturaBioma] Entrega falhou: " .. tostring(deliveryError))
                rollbackCapture(session, "Entrega falhou; o animal voltou ao bioma.")
                return
            end
            if releaseCapture(session) then
                if prompt and prompt.Parent then prompt:Destroy() end
                destinationSlot.reservedBy = nil
                destinationSlot.occupied = true
                destinationSlot.model = model
                destinationSlot.rate = rate
                destinationSlot.started = os.clock()
                destinationSlot.label.Text = "$0"
                destinationSlot.prompt.Enabled = false
                biomeAnimalStates[model] = nil
                animalMessage(player, "Animal entregue na sua base!")
                updateAnimalRegistryForAll()
            end
        end
    end)
end

cancelCapturesForPlayer = function(player)
    local session = captureByPlayer[player]
    if session then rollbackCapture(session, "Voce saiu; o animal voltou ao bioma.") end
end

-- Registro e geração usam somente Models realmente presentes em ServerStorage/ModelosAnimais.
local registryStatus = "Procurando modelos de animais..."
local function registryLines()
    local entries = {}
    for _, state in pairs(biomeAnimalStates) do
        local status = state.capturedBy and " (em captura)" or ""
        table.insert(entries, state.animalId .. " — " .. state.biome.name .. status)
    end
    table.sort(entries)
    if #entries == 0 then return registryStatus end
    return table.concat(entries, "\n")
end

updateAnimalRegistry = function(player)
    -- O registro é interno; a janela de diagnóstico não deve cobrir a tela.
    local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
    local screen = playerGui and playerGui:FindFirstChild("RegistroAnimaisBiomas")
    if screen then screen:Destroy() end
end

updateAnimalRegistryForAll = function()
    for _, player in ipairs(Players:GetPlayers()) do updateAnimalRegistry(player) end
end

local function createBiomeAnimals()
    local folder = ServerStorage:FindFirstChild("ModelosAnimais")
    if not folder or not folder:IsA("Folder") then
        registryStatus = "ModelosAnimais nao existe no ServerStorage."
        warn("[CapturaBioma] Sem ServerStorage/ModelosAnimais; nenhum animal foi inventado ou gerado.")
        updateAnimalRegistryForAll()
        return
    end
    local templates = {}
    for _, child in ipairs(folder:GetChildren()) do
        if child:IsA("Model") then table.insert(templates, child) end
    end
    table.sort(templates, function(a, b)
        local aIsGeneratedChicken = GalinhaProcedural.IsGenerated(a)
        local bIsGeneratedChicken = GalinhaProcedural.IsGenerated(b)
        if aIsGeneratedChicken ~= bIsGeneratedChicken then return not aIsGeneratedChicken end
        return a.Name < b.Name
    end)
    if #templates == 0 then
        registryStatus = "Nenhum Model de animal configurado."
        warn("[CapturaBioma] ModelosAnimais esta vazio; nenhum animal foi gerado.")
        updateAnimalRegistryForAll()
        return
    end
    local perBiome = {}
    for _, biome in ipairs(biomes) do perBiome[biome.name] = 0 end
    local generated = 0
    local legacyTemplateIndex = 0
    for _, template in ipairs(templates) do
        local isGeneratedChicken = GalinhaProcedural.IsGenerated(template)
        if not isGeneratedChicken then legacyTemplateIndex = legacyTemplateIndex + 1 end
        local biomeName = template:GetAttribute("Bioma")
        local targetBiomes = {}
        if template.Name == "Galinha" then
            -- Galinha e exclusiva da primeira faixa, mesmo se houver um modelo preexistente.
            targetBiomes[1] = biomes[1]
        elseif biomeName ~= nil then
            if type(biomeName) == "string" then
                for _, biome in ipairs(biomes) do
                    if biome.name == string.upper(biomeName) then table.insert(targetBiomes, biome) end
                end
            end
            if #targetBiomes == 0 then
                warn("[CapturaBioma] Modelo " .. template.Name .. " ignorado: atributo Bioma invalido.")
            end
        else
            -- Ignora so a galinha nova no indice para manter o rodizio dos modelos existentes.
            targetBiomes[1] = biomes[((legacyTemplateIndex - 1) % #biomes) + 1]
        end
        for _, biome in ipairs(targetBiomes) do
            if template.Archivable then
                local model
                local ok, err = pcall(function()
                    model = template:Clone()
                    assert(model, "Modelo nao pode ser clonado")
                    local hasPart = false
                    for _, item in ipairs(model:GetDescendants()) do
                        if item:IsA("BasePart") then
                            hasPart = true
                            item.Anchored = true
                            item.CanCollide = false
                            item.CanTouch = false
                            item.CanQuery = false
                        elseif item:IsA("LuaSourceContainer") or item:IsA("ProximityPrompt") then
                            item:Destroy()
                        end
                    end
                    assert(hasPart, "Modelo nao contem partes")
                    local _, size = model:GetBoundingBox()
                    assert(size.X <= 16 and size.Z <= 18 and size.Y <= 18, "Modelo excede o tamanho de vaga")
                    local rawId = template:GetAttribute("AnimalId")
                    local animalId = template.Name == "Galinha" and "Galinha" or (type(rawId) == "string" and rawId or template.Name)
                    assert(animalId ~= "" and #animalId <= 64, "AnimalId invalido")
                    model.Name = "AnimalNoBioma"
                    model:SetAttribute("AnimalId", animalId)
                    model:SetAttribute("Bioma", biome.name)
                    model:SetAttribute("DonoUserId", nil)
                    model:SetAttribute("DonoOriginalUserId", nil)
                    model:SetAttribute("EmTransito", nil)
                    local rate = template:GetAttribute("RendaPorSegundo")
                    if type(rate) ~= "number" or rate ~= rate or rate < 0 or rate > 1000000 or rate % 1 ~= 0 then
                        rate = animalId == "Galinha" and 1 or 0
                    end
                    model:SetAttribute("RendaPorSegundo", rate)
                    local ordinal = perBiome[biome.name]
                    perBiome[biome.name] = ordinal + 1
                    local x, z
                    if animalId == "Galinha" and biome.name == "FLORESTA" then
                        -- Centro do corredor, longe das decoracoes laterais e acessivel a pe.
                        x = 0
                        z = biome.startZ + biome.length / 2
                    else
                        x = ((ordinal % 5) - 2) * 14
                        local zRange = math.max(1, biome.length - 40)
                        z = biome.startZ + 20 + ((ordinal * 37) % zRange)
                    end
                    local box, bounds = model:GetBoundingBox()
                    model:PivotTo(model:GetPivot() + Vector3.new(x - box.Position.X, 0.14 + bounds.Y/2 - box.Position.Y, z - box.Position.Z))
                    model.Parent = map
                    local state = { model = model, biome = biome, animalId = animalId, rate = rate }
                    biomeAnimalStates[model] = state
                    addBiomeCapturePrompt(model, state)
                    generated = generated + 1
                end)
                if not ok then
                    if model and model.Parent then model:Destroy() end
                    warn("[CapturaBioma] Modelo " .. template.Name .. " nao foi gerado: " .. tostring(err))
                end
            else
                warn("[CapturaBioma] Modelo " .. template.Name .. " ignorado: Archivable desativado.")
            end
        end
    end
    registryStatus = generated > 0 and "Animais disponiveis nos biomas:" or "Nenhum modelo valido para gerar animais."
    print("[CapturaBioma] Animais gerados a partir de modelos configurados: " .. tostring(generated))
    updateAnimalRegistryForAll()
end

-- Frente de 68 studs; cinco vagas em cada lado, como na imagem de referencia.
-- Bases vizinhas continuam separadas por 52 studs na direcao Z.
local BASE_WIDTH, BASE_LENGTH = 90, 68
local BASE_SIDE_OFFSET = 92
local BASE_POSITIONS_Z = {-180, -60, 60, 180}
local baseColor = Color3.fromRGB(139, 142, 158)
local slotColor = Color3.fromRGB(174, 174, 184)
local frameColor = Color3.fromRGB(143, 151, 170)
local roofColor = Color3.fromRGB(166, 170, 182)
local dark = Color3.fromRGB(48, 54, 63)
local green = Color3.fromRGB(55, 230, 77)
local red = Color3.fromRGB(237, 71, 55)
local function makeAnimalBase(number, x, z)
    local base = makePart("BaseAnimal" .. number, Vector3.new(BASE_WIDTH, 0.45, BASE_LENGTH), Vector3.new(x, 0.34, z), baseColor, Enum.Material.SmoothPlastic, true)
    base.TopSurface = Enum.SurfaceType.Studs
    local state = { part = base, slots = {}, owner = nil }
    bases[number] = state
    local inside = x < 0 and 1 or -1
    local rug = makePart("CorredorVermelho", Vector3.new(BASE_WIDTH, 0.08, 15), Vector3.new(x, 0.605, z), red, Enum.Material.SmoothPlastic, false)
    rug.TopSurface = Enum.SurfaceType.Studs
    for _, side in ipairs({-1, 1}) do
        for col = 1, 5 do
            local positionX = x + (col - 3) * 17
            local slotNumber = (side == -1 and 0 or 5) + col
            makePart("MolduraVagaBase" .. number .. "_" .. slotNumber, Vector3.new(16, 0.1, 16), Vector3.new(positionX, 0.62, z + side * 23), dark, Enum.Material.SmoothPlastic, false)
            local slot = makePart("VagaAnimalBase" .. number .. "_" .. slotNumber, Vector3.new(14, 0.08, 14), Vector3.new(positionX, 0.71, z + side * 23), slotColor, Enum.Material.SmoothPlastic, false)
            local collector = makePart("ColetorAnimalBase" .. number .. "_" .. slotNumber, Vector3.new(10, 0.18, 7), Vector3.new(positionX, 0.65, z + side * 11.5), green, Enum.Material.SmoothPlastic, false)
            setupAnimalSlot(slot, collector, number, slotNumber)
        end
    end
    -- Teto plano fechado e pilares claros, como na imagem enviada.
    local roofY = 22
    local roof = makePart("TelhadoBase", Vector3.new(BASE_WIDTH + 4, 1.4, BASE_LENGTH + 4), Vector3.new(x, roofY, z), roofColor, Enum.Material.SmoothPlastic, true)
    roof.TopSurface = Enum.SurfaceType.Studs
    for _, dx in ipairs({-1, 1}) do
        for _, dz in ipairs({-1, 1}) do
            local pillar = makePart("PilarBase", Vector3.new(3, roofY, 3), Vector3.new(x + dx * (BASE_WIDTH/2 - 1.5), roofY/2 + 0.565, z + dz * (BASE_LENGTH/2 - 1.5)), frameColor, Enum.Material.SmoothPlastic, true)
            pillar.FrontSurface = Enum.SurfaceType.Studs
            pillar.BackSurface = Enum.SurfaceType.Studs
        end
    end
    -- As muretas terminam junto aos pilares, sem ficarem dentro deles.
    for _, side in ipairs({-1, 1}) do
        makePart("MuretaLateralBase", Vector3.new(BASE_WIDTH - 6, 3, 2), Vector3.new(x, 2.065, z + side * (BASE_LENGTH/2 - 1)), dark, Enum.Material.SmoothPlastic, true)
    end
    makePart("MuretaFundoBase", Vector3.new(2, 3, BASE_LENGTH - 6), Vector3.new(x - inside * (BASE_WIDTH/2 - 1), 2.065, z), dark, Enum.Material.SmoothPlastic, true)
    -- Molduras vazadas escuras e filetes claros, sem vidro nem colisao.
    local trimColor = Color3.fromRGB(233, 234, 239)
    local lowerRailY, upperRailY = 4.315, 20.55
    local postY, postHeight = 12.4325, 17.735
    for _, side in ipairs({-1, 1}) do
        local wallZ = z + side * (BASE_LENGTH/2 - 1)
        for _, railY in ipairs({lowerRailY, upperRailY}) do
            makePart("TrilhoJanelaLateral", Vector3.new(BASE_WIDTH - 8, 1.5, 2), Vector3.new(x, railY, wallZ), dark, Enum.Material.SmoothPlastic, false)
        end
        for _, endSide in ipairs({-1, 1}) do
            local postX = x + endSide * (BASE_WIDTH/2 - 3.5)
            makePart("LateralJanelaBase", Vector3.new(1, postHeight, 2), Vector3.new(postX, postY, wallZ), dark, Enum.Material.SmoothPlastic, false)
        end
        for _, faceOffset in ipairs({-1.06, 1.06}) do
            local trimZ = wallZ + side * faceOffset
            makePart("FileteJanelaLateral", Vector3.new(BASE_WIDTH - 8, 0.3, 0.12), Vector3.new(x, lowerRailY, trimZ), trimColor, Enum.Material.SmoothPlastic, false)
            for _, endSide in ipairs({-1, 1}) do
                local postX = x + endSide * (BASE_WIDTH/2 - 3.5)
                makePart("FileteVerticalLateral", Vector3.new(1, postHeight, 0.12), Vector3.new(postX, postY, trimZ), trimColor, Enum.Material.SmoothPlastic, false)
            end
        end
    end
    local backX = x - inside * (BASE_WIDTH/2 - 1)
    local backTrimX = x - inside * (BASE_WIDTH/2 - 2.06)
    for _, railY in ipairs({lowerRailY, upperRailY}) do
        makePart("TrilhoJanelaFundo", Vector3.new(2, 1.5, BASE_LENGTH - 8), Vector3.new(backX, railY, z), dark, Enum.Material.SmoothPlastic, false)
    end
    makePart("FileteJanelaFundo", Vector3.new(0.12, 0.3, BASE_LENGTH - 8), Vector3.new(backTrimX, lowerRailY, z), trimColor, Enum.Material.SmoothPlastic, false)
    for _, side in ipairs({-1, 1}) do
        local postZ = z + side * (BASE_LENGTH/2 - 3.5)
        makePart("LateralJanelaFundo", Vector3.new(2, postHeight, 1), Vector3.new(backX, postY, postZ), dark, Enum.Material.SmoothPlastic, false)
        makePart("FileteVerticalFundo", Vector3.new(0.12, postHeight, 1), Vector3.new(backTrimX, postY, postZ), trimColor, Enum.Material.SmoothPlastic, false)
    end
    -- Placa e moldura à frente da borda do teto, sem cobrir o nome ou a foto.
    local roofFront = BASE_WIDTH/2 + 2
    local signFrame = makePart("MolduraPlacaBase", Vector3.new(1.8, 8, 46), Vector3.new(x + inside * (roofFront + 0.9), 22.8, z), Color3.fromRGB(187, 132, 101), Enum.Material.SmoothPlastic, false)
    signFrame.LeftSurface = Enum.SurfaceType.Studs
    signFrame.RightSurface = Enum.SurfaceType.Studs
    local board = makePart("PlacaNomeBase", Vector3.new(1.8, 6.8, 44), Vector3.new(x + inside * (roofFront + 2.0), 22.8, z), Color3.fromRGB(221, 162, 120), Enum.Material.SmoothPlastic, false)
    local face = inside == 1 and Enum.NormalId.Right or Enum.NormalId.Left
    local label, sign = surfaceText(board, face, "IdentificacaoBase", "", Color3.fromRGB(255, 255, 255))
    label.Position = UDim2.new(0.18, 0, 0, 0)
    label.Size = UDim2.new(0.80, 0, 1, 0)
    local portrait = Instance.new("ImageLabel")
    portrait.Name = "FotoJogador"
    portrait.Size = UDim2.new(0.16, 0, 0.85, 0)
    portrait.Position = UDim2.new(0.01, 0, 0.075, 0)
    portrait.BackgroundTransparency = 1
    portrait.Parent = sign
    sign.Enabled = false
    state.sign, state.label, state.portrait = sign, label, portrait
    -- Decoracao sem evento, prompt, script ou deteccao de toque.
    local zoneX = x + inside * (BASE_WIDTH/2 + 7)
    makePart("MolduraZonaExterna", Vector3.new(15, 0.12, 25), Vector3.new(zoneX, 0.19, z), roofColor, Enum.Material.SmoothPlastic, false)
    local zone = makePart("ZonaExternaDecorativa", Vector3.new(14, 0.12, 24), Vector3.new(zoneX, 0.22, z), green, Enum.Material.SmoothPlastic, false)
    surfaceText(zone, Enum.NormalId.Top, "TextoZonaExterna", "COLLECT\nZONE", Color3.fromRGB(255, 255, 255))
end
for row, z in ipairs(BASE_POSITIONS_Z) do
    makeAnimalBase(row, -BASE_SIDE_OFFSET, z)
    makeAnimalBase(row + #BASE_POSITIONS_Z, BASE_SIDE_OFFSET, z)
end
-- A zona segura e toda a arena que contem as bases, nao apenas a faixa da entrada.
-- Limites logicos: X [-150,150], Z [-240,240]; a captura entrega ao entrar em qualquer ponto.
-- Mostra o valor pendente de cada animal no seu proprio quadrado verde.
task.spawn(function()
    while map.Parent do
        task.wait(1)
        for _, state in pairs(bases) do
            for _, slot in ipairs(state.slots) do
                if slot.reservedBy then
                    slot.label.Text = "EM TRANSITO"
                else
                    local amount = slot.occupied and slot.rate * math.floor(math.max(0, os.clock() - slot.started)) or 0
                    slot.label.Text = "$" .. tostring(amount)
                end
            end
        end
    end
end)

-- Uma base livre por jogador; excedentes aguardam ate uma base ficar livre.
local function assignBase(player)
    if playerBases[player] or player.Parent ~= Players then return end
    for number = 1, #BASE_POSITIONS_Z * 2 do
        local state = bases[number]
        if not state.owner then
            state.owner = player
            playerBases[player] = state
            state.part:SetAttribute("DonoUserId", player.UserId)
            state.label.Text = "@" .. player.Name
            state.portrait.Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150"
            state.sign.Enabled = true
            return
        end
    end
end
Players.PlayerAdded:Connect(assignBase)
Players.PlayerRemoving:Connect(function(player)
    if cancelCapturesForPlayer then cancelCapturesForPlayer(player) end
    local state = playerBases[player]
    if state then
        state.owner = nil
        playerBases[player] = nil
        state.sign.Enabled = false
        state.label.Text = ""
        state.portrait.Image = ""
        state.part:SetAttribute("DonoUserId", nil)
        -- Ainda nao ha persistencia de pets; limpa os modelos temporarios.
        for _, slotState in ipairs(state.slots) do
            if slotState.model then slotState.model:Destroy() end
            slotState.model = nil
            slotState.occupied = false
            slotState.rate = 0
            slotState.started = 0
            slotState.label.Text = "$0"
            slotState.prompt.Enabled = true
        end
        for _, waiting in ipairs(Players:GetPlayers()) do
            if waiting ~= player then assignBase(waiting) end
        end
    end
end)
for _, player in ipairs(Players:GetPlayers()) do assignBase(player) end

-- Registra a galinha antes de gerar animais; falha aqui nao interrompe o restante do mapa.
local chickenSetupOk, chickenSetupError = pcall(function()
    return GalinhaProcedural.Ensure(ServerStorage)
end)
if not chickenSetupOk then
    warn("[Galinha] Nao foi possivel registrar o modelo procedural: " .. tostring(chickenSetupError))
end

-- Spawna apenas modelos realmente configurados em ServerStorage e atualiza o registro touch-friendly.
createBiomeAnimals()
Players.PlayerAdded:Connect(function(player)
    task.spawn(function()
        local playerGui = player:WaitForChild("PlayerGui", 8)
        if playerGui and player.Parent == Players then updateAnimalRegistry(player) end
    end)
end)
for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(function()
        local playerGui = player:WaitForChild("PlayerGui", 8)
        if playerGui and player.Parent == Players then updateAnimalRegistry(player) end
    end)
end

-- Duas esteiras mais compactas entre o fundo e a entrada do corredor.
-- A superficie ancorada transporta por atrito; as setas sao animadas no cliente.
local BELT_WIDTH, BELT_LENGTH, BELT_SPEED = 12, 380, 72
local BELT_OFFSET = 14
local beltColor = Color3.fromRGB(53, 61, 68)
local arrowColor = Color3.fromRGB(250, 215, 75)
local function arrowStroke(x1, z1, x2, z2, direction)
    local dx, dz = x2 - x1, z2 - z1
    local length = math.sqrt(dx * dx + dz * dz)
    local stroke = makePart("SetaEsteira", Vector3.new(1.2, 0.08, length), Vector3.new((x1 + x2) / 2, 0.84, (z1 + z2) / 2), arrowColor, Enum.Material.SmoothPlastic, false)
    stroke.CFrame = CFrame.new((x1 + x2) / 2, 0.84, (z1 + z2) / 2) * CFrame.Angles(0, math.atan2(dx, dz), 0)
    stroke:SetAttribute("VelocidadeEsteira", BELT_SPEED)
    stroke:SetAttribute("DirecaoEsteira", direction)
end
local function makeBelt(name, x, direction)
    local belt = makePart(name, Vector3.new(BELT_WIDTH, 0.6, BELT_LENGTH), Vector3.new(x, 0.47, 0), beltColor, Enum.Material.Metal, true)
    belt.CustomPhysicalProperties = PhysicalProperties.new(0.7, 1, 0, 100, 1)
    belt.AssemblyLinearVelocity = Vector3.new(0, 0, direction * BELT_SPEED)
    for z = -160, 120, 40 do
        local startZ = z + (direction < 0 and 40 or 0)
        arrowStroke(x - 4, startZ - direction * 4, x, startZ + direction * 4, direction)
        arrowStroke(x + 4, startZ - direction * 4, x, startZ + direction * 4, direction)
    end
end
makeBelt("EsteiraParaOFundo", -BELT_OFFSET, -1)
makeBelt("EsteiraParaOCorredor", BELT_OFFSET, 1)
print("[MapaReferenciaVisual] Mapa, oito bases e duas esteiras criados.")

-- Calcula a caixa mundial sem reparentar peças: map é Folder, não Model.
local function getWorldBounds(container)
    local minX, minY, minZ = math.huge, math.huge, math.huge
    local maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge
    local count = 0
    for _, part in ipairs(container:GetDescendants()) do
        if part:IsA("BasePart") then
            count += 1
            local half = part.Size * 0.5
            local cf = part.CFrame
            local extentX = math.abs(cf.RightVector.X) * half.X + math.abs(cf.UpVector.X) * half.Y + math.abs(cf.LookVector.X) * half.Z
            local extentY = math.abs(cf.RightVector.Y) * half.X + math.abs(cf.UpVector.Y) * half.Y + math.abs(cf.LookVector.Y) * half.Z
            local extentZ = math.abs(cf.RightVector.Z) * half.X + math.abs(cf.UpVector.Z) * half.Y + math.abs(cf.LookVector.Z) * half.Z
            local pos = part.Position
            minX, maxX = math.min(minX, pos.X - extentX), math.max(maxX, pos.X + extentX)
            minY, maxY = math.min(minY, pos.Y - extentY), math.max(maxY, pos.Y + extentY)
            minZ, maxZ = math.min(minZ, pos.Z - extentZ), math.max(maxZ, pos.Z + extentZ)
        end
    end
    if count == 0 then error("o mapa antigo não contém peças para alinhamento") end
    return CFrame.new((minX + maxX) / 2, (minY + maxY) / 2, (minZ + maxZ) / 2),
        Vector3.new(maxX - minX, maxY - minY, maxZ - minZ)
end

-- Substitui somente a decoração antiga após o asset estar carregado e validado.
-- Piso, paredes de limite, bases, spawns, esteiras e sistemas de gameplay ficam intactos.
local function installReplacementVisual()
    local candidate
    local ok, err = pcall(function()
        candidate = InsertService:LoadAsset(REPLACEMENT_ASSET_ID)
        if not candidate or not candidate:IsA("Model") then
            error("o asset não retornou um Model")
        end

        -- Mantém o modelo fora do DataModel enquanto remove qualquer código embutido.
        candidate.Parent = nil
        local partCount = 0
        for _, item in ipairs(candidate:GetDescendants()) do
            if item:IsA("Script") or item:IsA("LocalScript") or item:IsA("ModuleScript") then
                item:Destroy()
            elseif item:IsA("BasePart") then
                partCount += 1
                item.Anchored = true
                item.CanCollide = false
                item.CanTouch = false
                item.CanQuery = false
                item:SetAttribute(REPLACEABLE_VISUAL_ATTRIBUTE, nil)
            else
                item:SetAttribute(REPLACEABLE_VISUAL_ATTRIBUTE, nil)
            end
        end
        if partCount == 0 or partCount > 5000 then
            error(("quantidade de peças inválida: %d"):format(partCount))
        end

        local _, sourceSize = candidate:GetBoundingBox()
        if sourceSize.X < 0.1 or sourceSize.Z < 0.1 then
            error("o asset não tem dimensões horizontais válidas")
        end
        -- Centraliza o modelo na arena principal, não no corredor alongado.
        local targetFrame = CFrame.new(0, 0, 0)
        local targetSize = Vector3.new(300, 1, 480)
        local scale = math.min(targetSize.X / sourceSize.X, targetSize.Z / sourceSize.Z)
        if scale ~= scale or scale < 0.05 or scale > 20 then
            error(("escala fora do limite seguro: %s"):format(tostring(scale)))
        end
        local initialScale = candidate:GetScale()
        if initialScale <= 0 then error("escala original do asset inválida") end
        candidate:ScaleTo(initialScale * scale)

        local scaledBoxFrame, scaledSize = candidate:GetBoundingBox()
        local pivotToBox = candidate:GetPivot():ToObjectSpace(scaledBoxFrame)
        local floorY = 0.14 -- topo das peças do piso quadriculado existente
        local targetBoxFrame = CFrame.new(
            targetFrame.Position.X,
            floorY + scaledSize.Y / 2,
            targetFrame.Position.Z
        )
        candidate:PivotTo(targetBoxFrame * pivotToBox:Inverse())
        candidate.Name = "MapaVisualAsset104867315504872"
        candidate.Parent = map
        if candidate.Parent ~= map then
            error("o modelo não foi anexado ao contêiner do mapa")
        end

        -- Só agora que o asset está pronto removemos as instâncias explicitamente marcadas.
        local oldVisuals = {}
        for _, item in ipairs(map:GetDescendants()) do
            if item ~= candidate and item:GetAttribute(REPLACEABLE_VISUAL_ATTRIBUTE) == true then
                table.insert(oldVisuals, item)
            end
        end
        for _, item in ipairs(oldVisuals) do
            if item.Parent then item:Destroy() end
        end
        print(("[MapaReferenciaVisual] Asset %d carregado (%.3f×); %d itens decorativos antigos removidos.")
            :format(REPLACEMENT_ASSET_ID, scale, #oldVisuals))
    end)

    if not ok then
        if candidate then
            pcall(function() candidate:Destroy() end)
        end
        warn(("[MapaReferenciaVisual] Asset %d não aplicado; decoração e mapa antigos preservados: %s")
            :format(REPLACEMENT_ASSET_ID, tostring(err)))
    end
end

task.spawn(installReplacementVisual)

-- Detector de movimento separado do gameplay.
-- Requer AntiExploit como ModuleScript irmão, com a API Flag(player, reason).
local AntiExploit = require(script.Parent:WaitForChild("AntiExploit"))

local BASE_SPEED = 16
local SAMPLE_INTERVAL = 0.2
local RESPAWN_GRACE_SECONDS = 5

local movementGuard = {}
local characterConnections = {}

local function getCharacterParts(player)
	local character = player.Character
	if not character then return nil, nil, nil end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return character, nil, humanoid
	end
	return character, root, humanoid
end

local function newGuard(character, position, now)
	return {
		character = character,
		position = position,
		sampledAt = now,
		graceUntil = now + RESPAWN_GRACE_SECONDS,
		strikes = 0,
		airborneSince = nil,
		airStartY = nil,
		upwardTime = 0,
		hoverTime = 0,
	}
end

local function bindPlayer(player)
	if characterConnections[player] then return end
	characterConnections[player] = player.CharacterAdded:Connect(function(character)
		-- Aguarda os componentes padrão do personagem e ignora spawns superados.
		task.spawn(function()
			local humanoid = character:WaitForChild("Humanoid", 8)
			local root = character:WaitForChild("HumanoidRootPart", 8)
			if not humanoid or not root or player.Parent ~= Players or player.Character ~= character then
				return
			end
			local now = os.clock()
			movementGuard[player] = newGuard(character, root.Position, now)
		end)
	end)
	if player.Character then
		local character = player.Character
		task.spawn(function()
			local humanoid = character:WaitForChild("Humanoid", 8)
			local root = character:WaitForChild("HumanoidRootPart", 8)
			if humanoid and root and player.Parent == Players and player.Character == character then
				movementGuard[player] = newGuard(character, root.Position, os.clock())
			end
		end)
	end
end

for _, player in ipairs(Players:GetPlayers()) do
	bindPlayer(player)
end
Players.PlayerAdded:Connect(bindPlayer)
Players.PlayerRemoving:Connect(function(player)
	movementGuard[player] = nil
	local connection = characterConnections[player]
	if connection then
		connection:Disconnect()
		characterConnections[player] = nil
	end
end)

while true do
	for _, player in ipairs(Players:GetPlayers()) do
		local character, root, humanoid = getCharacterParts(player)
		if root and humanoid then
			-- Sem upgrades de gameplay: a velocidade legítima padrão é fixa.
			local expectedSpeed = BASE_SPEED
			if math.abs(humanoid.WalkSpeed - expectedSpeed) > 0.1 then
				humanoid.WalkSpeed = expectedSpeed
			end

			local now = os.clock()
			local guard = movementGuard[player]
			if not guard or guard.character ~= character then
				movementGuard[player] = newGuard(character, root.Position, now)
			elseif now >= guard.graceUntil then
				local elapsed = now - guard.sampledAt
				-- Intervalos longos são descartados para evitar acusações após pausas/lag.
				if elapsed >= 0.1 and elapsed <= 1.5 then
					local delta = root.Position - guard.position
					local horizontalDistance = Vector3.new(delta.X, 0, delta.Z).Magnitude
					local horizontalSpeed = horizontalDistance / elapsed
					local verticalSpeed = root.AssemblyLinearVelocity.Y

					-- Mantém os limites originais: tolerância de aceleração e salto vertical.
					local teleportDistanceLimit = expectedSpeed * elapsed * 2 + 8
					-- Tolerancia apenas perto das esteiras, incluindo entrada e saida.
					local function nearBelt(pos)
						return math.abs(math.abs(pos.X) - BELT_OFFSET) <= BELT_WIDTH / 2 + 4
							and math.abs(pos.Z) <= BELT_LENGTH / 2 + 4
							and pos.Y >= 0 and pos.Y <= 12
					end
					local beltNearby = nearBelt(guard.position) or nearBelt(root.Position)
					local horizontalSpeedLimit, absoluteDistanceLimit = 75, 100
					if beltNearby then
						teleportDistanceLimit = teleportDistanceLimit + BELT_SPEED * elapsed
						horizontalSpeedLimit = math.max(horizontalSpeedLimit, expectedSpeed + BELT_SPEED + 15)
						absoluteDistanceLimit = math.max(absoluteDistanceLimit, teleportDistanceLimit + 10)
					end
					local impossibleTeleport = delta.Magnitude > absoluteDistanceLimit
						or horizontalDistance > teleportDistanceLimit
						or math.abs(delta.Y) > 30

					-- Voo é avaliado ao longo do tempo; pulo e queda comuns não bastam.
					local airborne = humanoid.FloorMaterial == Enum.Material.Air
					local impossibleFlight = false
					if airborne then
						if not guard.airborneSince then
							guard.airborneSince = now
							guard.airStartY = root.Position.Y
							guard.upwardTime = 0
							guard.hoverTime = 0
						end
						local airDuration = now - guard.airborneSince
						local rise = root.Position.Y - (guard.airStartY or root.Position.Y)
						if verticalSpeed > 10 then
							guard.upwardTime = (guard.upwardTime or 0) + elapsed
						else
							guard.upwardTime = math.max(0, (guard.upwardTime or 0) - elapsed * 0.5)
						end
						if airDuration > 3.5 and rise > 12 and math.abs(verticalSpeed) < 2.5 then
							guard.hoverTime = (guard.hoverTime or 0) + elapsed
						else
							guard.hoverTime = math.max(0, (guard.hoverTime or 0) - elapsed)
						end
						impossibleFlight = (rise > 20 and airDuration > 2.5)
							or (guard.upwardTime or 0) > 1.4
							or (guard.hoverTime or 0) > 2.5
					else
						guard.airborneSince = nil
						guard.airStartY = nil
						guard.upwardTime = 0
						guard.hoverTime = 0
					end

					if horizontalSpeed > horizontalSpeedLimit or impossibleTeleport or impossibleFlight then
						guard.strikes = guard.strikes + 1
						if guard.strikes >= 3 then
							guard.strikes = 0
						local reason = impossibleTeleport and "Teleporte não autorizado detectado"
							or impossibleFlight and "Voo ou subida aérea impossível detectada"
							or "Velocidade horizontal impossível detectada"
							AntiExploit.Flag(player, reason)
						end
				else
						guard.strikes = math.max(0, guard.strikes - 1)
				end
				end
				guard.position = root.Position
				guard.sampledAt = now
			else
				-- Durante a janela de graça, só atualiza a referência; não registra strikes.
				guard.position = root.Position
				guard.sampledAt = now
			end
		elseif character and movementGuard[player] and movementGuard[player].character ~= character then
			movementGuard[player] = nil
		end
	end
	task.wait(SAMPLE_INTERVAL)
end
