local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local HttpService=game:GetService("HttpService")
local AntiExploit = require(script.Parent:WaitForChild("AntiExploit"))
-- API do HUD: Coins/Speed, atributos de jogo e MemeInventory; toda mutacao e validada aqui.
local WORLD="MemeGameRuntime"
local BASE_SPEED,MAX_SPEED,MAX_LEVEL=16,60,8
local W,D,R,GATE=38,34,620,12
local BW,BL,RESPAWN=8,12,12
local BASE_CAPACITY={[1]=5,[2]=7,[3]=13}
local BASE_UPGRADE_COST={[1]=150,[2]=450}
local TREADMILL_COST_BASE,TREADMILL_COST_STEP=20,25
local AREA_RESET_SECONDS=300
local ACTION_COOLDOWN=.35
local SHOP_REQUEST_TTL,MAX_SHOP_REQUESTS=45,32
local actionEvent=ReplicatedStorage:FindFirstChild("MemeGameAction")
if actionEvent and not actionEvent:IsA("RemoteEvent") then actionEvent:Destroy() actionEvent=nil end
if not actionEvent then actionEvent=Instance.new("RemoteEvent") actionEvent.Name="MemeGameAction" actionEvent.Parent=ReplicatedStorage end
if Workspace:FindFirstChild(WORLD) then warn("MemeGameRuntime ja existe; mapa nao duplicado.") return end
local world=Instance.new("Folder") world.Name=WORLD world.Parent=Workspace
local plots,states,free={},{},{}
local lastPickupAt = {}
local actionAt,busyGift,recentShopRequests={},{},{}
local resetAt=os.time()+AREA_RESET_SECONDS
local movementGuard = {}
local running=true
local function part(parent,name,size,pos,color,mat,collide,shape)
 local p=Instance.new("Part") p.Name=name p.Size=size p.Position=pos p.Color=color p.Material=mat or Enum.Material.SmoothPlastic
 p.Anchored=true p.CanCollide=collide==true p.CanTouch=false p.CanQuery=true p.TopSurface=Enum.SurfaceType.Smooth p.BottomSurface=Enum.SurfaceType.Smooth
 if shape then p.Shape=shape end p.Parent=parent return p
end
local function label(p,text,color,width)
 -- Etiquetas discretas: legiveis perto, sem ficar atravessando o mapa inteiro.
 local g=Instance.new("BillboardGui")
 g.Name="WorldLabel" g.Adornee=p
 g.Size=UDim2.fromOffset(math.min(width or 170,160),28)
 g.StudsOffset=Vector3.new(0,2.2,0)
 g.AlwaysOnTop=false g.MaxDistance=34 g.LightInfluence=0 g.Parent=p
 local t=Instance.new("TextLabel")
 t.Size=UDim2.fromScale(1,1)
 t.BackgroundColor3=Color3.fromRGB(35,52,31) t.BackgroundTransparency=.42
 t.BorderSizePixel=0 t.Font=Enum.Font.GothamSemibold
 t.Text=text t.TextColor3=color t.TextScaled=false t.TextSize=13 t.TextWrapped=true
 t.TextTruncate=Enum.TextTruncate.AtEnd
 t.TextStrokeColor3=Color3.fromRGB(17,23,16) t.TextStrokeTransparency=.65
 t.Parent=g
 local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,8) c.Parent=t
 return t
end
local function prompt(p,action,object,dist,hold)
 local q=Instance.new("ProximityPrompt") q.ActionText=action q.ObjectText=object q.MaxActivationDistance=dist or 10 q.HoldDuration=hold or .25 q.RequiresLineOfSight=false q.Parent=p return q
end
local function light(p,color,range)
 local l=Instance.new("PointLight") l.Color=color l.Range=range or 12 l.Brightness=1.2 l.Parent=p
end
local function getRoot(p)
 local c=p.Character if not c then return nil end local h=c:FindFirstChildOfClass("Humanoid") local r=c:FindFirstChild("HumanoidRootPart")
 if not h or h.Health<=0 or not r or not r:IsA("BasePart") then return nil end return r
end
local function near(p,target,d)
 local r=getRoot(p) return r~=nil and (r.Position-target.Position).Magnitude<=d+2
end
local function stat(p,n)
 local f=p:FindFirstChild("leaderstats") local v=f and f:FindFirstChild(n) if v and v:IsA("IntValue") then return v end return nil
end
local function oriented(center,dir)
 local forward=Vector3.new(dir.X,0,dir.Z).Unit
 return CFrame.fromMatrix(center,forward,Vector3.yAxis,forward:Cross(Vector3.yAxis))
end
-- Construção visual nova inspirada na referência: grama xadrez, cercas e terra.
local function fence(parent,c,len,horiz)
 local axis=horiz and Vector3.new(1,0,0) or Vector3.new(0,0,1)
 for _,height in ipairs({1.1,2.4}) do
  local size=horiz and Vector3.new(len,.35,.35) or Vector3.new(.35,.35,len)
  part(parent,"FenceRail",size,c+Vector3.new(0,height-3.5,0),Color3.fromRGB(245,245,240),Enum.Material.SmoothPlastic,true)
 end
 local count=math.max(1,math.ceil(len/8))
 for n=0,count do
  local pos=c+axis*(-len/2+len*n/count)-Vector3.new(0,1.45,0)
  part(parent,"FencePost",Vector3.new(.6,4.1,.6),pos,Color3.fromRGB(24,24,24),Enum.Material.SmoothPlastic,true)
 end
end
local function edge(parent,x,z,side,gate)
 local h=side=="north" or side=="south" local len=h and W or D
 local c=side=="north" and Vector3.new(x,3.5,z-D/2) or side=="south" and Vector3.new(x,3.5,z+D/2) or side=="west" and Vector3.new(x-W/2,3.5,z) or Vector3.new(x+W/2,3.5,z)
 if side~=gate then fence(parent,c,len,h) return end
 local seg=(len-GATE)/2
 for _,sign in ipairs({-1,1}) do
  local off=sign*(GATE/2+seg/2)
  fence(parent,c+(h and Vector3.new(off,0,0) or Vector3.new(0,0,off)),seg,h)
 end
end
local function makeBase(i,c,out)
 local x,z=c.X,c.Z local m=Instance.new("Model") m.Name="PlayerBase_"..i m:SetAttribute("BaseIndex",i) m.Parent=world
 local floor=part(m,"GardenFloor",Vector3.new(W,1,D),Vector3.new(x,0,z),Color3.fromRGB(176,233,102),Enum.Material.SmoothPlastic,true) m.PrimaryPart=floor
 -- Quadriculado leve por cima do piso, apenas decorativo e sem colisão.
 for col=0,3 do for row=0,3 do
  local tint=(col+row)%2==0 and Color3.fromRGB(184,239,116) or Color3.fromRGB(168,229,98)
  local tile=part(m,"BaseGrassTile",Vector3.new(W/4,.04,D/4),Vector3.new(x-W/2+(col+.5)*W/4,.53,z-D/2+(row+.5)*D/4),tint,Enum.Material.SmoothPlastic,false)
  tile.CanQuery=false
 end end
 local gate=out.Z>0 and "north" or "south"
 for _,side in ipairs({"north","south","west","east"}) do edge(m,x,z,side,gate) end
 -- Entrada com arco e placa voltada para o corredor central.
 local gateDir=-out.Z
 local gateZ=z+gateDir*(D/2)
 for _,side in ipairs({-1,1}) do
  local post=part(m,"GateColumn",Vector3.new(.85,5,.85),Vector3.new(x+side*(GATE/2+.3),3,gateZ),Color3.fromRGB(27,27,27),Enum.Material.SmoothPlastic,false)
  post.CanQuery=false
  local cap=part(m,"GateCap",Vector3.new(1.2,.3,1.2),Vector3.new(x+side*(GATE/2+.3),5.65,gateZ),Color3.fromRGB(247,247,240),Enum.Material.SmoothPlastic,false)
  cap.CanQuery=false
 end
 local header=part(m,"GateHeader",Vector3.new(GATE+1.5,.45,.8),Vector3.new(x,5.7,gateZ),Color3.fromRGB(245,245,240),Enum.Material.SmoothPlastic,false) header.CanQuery=false
 part(m,"EntryStep",Vector3.new(10,.6,2),Vector3.new(x,.05,gateZ+gateDir),Color3.fromRGB(224,224,212),Enum.Material.SmoothPlastic,true)
 local sign=part(m,"BaseSign",Vector3.new(11,1,.8),Vector3.new(x,6.25,gateZ),Color3.fromRGB(70,174,35),Enum.Material.SmoothPlastic,false)
 local signText=label(sign,"BASE "..i.."  •  LIVRE",Color3.new(1,1,1),220)
 local spawn=part(m,"BaseSpawn",Vector3.new(6,.35,6),Vector3.new(x,.8,z-8),Color3.fromRGB(110,223,52),Enum.Material.SmoothPlastic,false) spawn.Transparency=.25
 local altar=part(m,"DeliveryAltar",Vector3.new(7,2,7),Vector3.new(x,1.5,z+11),Color3.fromRGB(235,231,211),Enum.Material.SmoothPlastic,true) label(altar,"GUARDAR MEMES • GERAM MOEDAS",Color3.new(1,1,1),235)
 local dp=prompt(altar,"Entregar","Sua base",11,.35)
 -- Esteira no espaço ao lado direito da base, acessível pelo corredor.
 local treadX=x+26
 local treadZ=z
 part(m,"TreadmillPlatform",Vector3.new(BW+2,1,BL+2),Vector3.new(treadX,1.35,treadZ),Color3.fromRGB(55,55,55),Enum.Material.Metal,true)
 local belt=part(m,"TreadmillBelt",Vector3.new(BW,.25,BL),Vector3.new(treadX,1.98,treadZ),Color3.fromRGB(32,32,32),Enum.Material.Metal,true)
 for n=-2,2 do local stripe=part(m,"BeltStripe",Vector3.new(BW-1,.08,.2),Vector3.new(treadX,2.13,treadZ+n*2.2),Color3.fromRGB(230,230,230),Enum.Material.SmoothPlastic,false) stripe.CanQuery=false end
 -- Degrau fora da área de corrida para subir sem obstruir o equipamento.
 part(m,"TreadmillStep",Vector3.new(8,1.2,2),Vector3.new(treadX,.1,treadZ+gateDir*8),Color3.fromRGB(190,190,185),Enum.Material.SmoothPlastic,true)
 label(belt,"CORRA AQUI • GANHE VELOCIDADE PERMANENTE",Color3.new(1,1,1),260)
 local console=part(m,"UpgradeConsole",Vector3.new(3,4,3),Vector3.new(treadX,2.5,treadZ+gateDir*11.5),Color3.fromRGB(59,194,40),Enum.Material.SmoothPlastic,true) label(console,"MELHORAR ESTEIRA",Color3.new(1,1,1),180)
 local up=prompt(console,"Treinar / melhorar","Esteira",10,.45)
 local baseConsole=part(m,"BaseUpgradeConsole",Vector3.new(3,4,3),Vector3.new(x-12,2.5,z+4),Color3.fromRGB(255,185,52),Enum.Material.SmoothPlastic,true) label(baseConsole,"MELHORAR BASE",Color3.new(1,1,1),180)
 local baseUp=prompt(baseConsole,"Melhorar","Capacidade da base",10,.45)
 return {index=i,model=m,center=c,spawn=spawn,belt=belt,console=console,baseConsole=baseConsole,altar=altar,dp=dp,up=up,baseUp=baseUp,sign=signText}
end
-- Uma ilha retangular compacta dá contorno legível ao mapa e mantém as 14 áreas
-- de coleta e as 8 bases existentes dentro dos limites do terreno.
local ARENA_MIN_X,ARENA_MIN_Z=-600,-600
local ARENA_WIDTH,ARENA_DEPTH,ARENA_GRID=1200,1400,50
local ARENA_MAX_X,ARENA_MAX_Z=ARENA_MIN_X+ARENA_WIDTH,ARENA_MIN_Z+ARENA_DEPTH
local ARENA_CENTER_Z=ARENA_MIN_Z+ARENA_DEPTH/2
part(world,"IslandFoundation",Vector3.new(ARENA_WIDTH,10,ARENA_DEPTH),Vector3.new(0,-5.5,ARENA_CENTER_Z),Color3.fromRGB(163,105,58),Enum.Material.SmoothPlastic,true)
for gx=0,ARENA_WIDTH/ARENA_GRID-1 do for gz=0,ARENA_DEPTH/ARENA_GRID-1 do
 local color=(gx+gz)%2==0 and Color3.fromRGB(183,237,105) or Color3.fromRGB(170,228,91)
 part(world,"GrassSquare",Vector3.new(ARENA_GRID,.08,ARENA_GRID),Vector3.new(ARENA_MIN_X+(gx+.5)*ARENA_GRID,-.46,ARENA_MIN_Z+(gz+.5)*ARENA_GRID),color,Enum.Material.SmoothPlastic,false)
end end

-- Muralha de terra quadriculada no perímetro, com uma borda verde contínua.
-- Os segmentos são gerados apenas pelo runtime deste projeto; não se limpa Workspace.
local function perimeterWall(horizontal,edgeCoord,startCoord,length,name)
 local segmentLength=32
 local count=math.ceil(length/segmentLength)
 for index=0,count-1 do
  local alongLength=math.min(segmentLength,length-index*segmentLength)
  local along=startCoord+index*segmentLength+alongLength/2
  for row=0,1 do
   local color=(index+row)%2==0 and Color3.fromRGB(171,105,58) or Color3.fromRGB(151,88,49)
   local size=horizontal and Vector3.new(alongLength,12,2.5) or Vector3.new(2.5,12,alongLength)
   local position=horizontal and Vector3.new(along,-.5+6+row*12,edgeCoord) or Vector3.new(edgeCoord,-.5+6+row*12,along)
   part(world,name,size,position,color,Enum.Material.SmoothPlastic,true)
  end
 end
end
perimeterWall(true,ARENA_MIN_Z,ARENA_MIN_X,ARENA_WIDTH,"ArenaDirtWall")
perimeterWall(true,ARENA_MAX_Z,ARENA_MIN_X,ARENA_WIDTH,"ArenaDirtWall")
perimeterWall(false,ARENA_MIN_X,ARENA_MIN_Z,ARENA_DEPTH,"ArenaDirtWall")
perimeterWall(false,ARENA_MAX_X,ARENA_MIN_Z,ARENA_DEPTH,"ArenaDirtWall")
local rimColor=Color3.fromRGB(43,255,35)
part(world,"ArenaGreenRim",Vector3.new(ARENA_WIDTH+12,1,12),Vector3.new(0,24,ARENA_MIN_Z),rimColor,Enum.Material.SmoothPlastic,true)
part(world,"ArenaGreenRim",Vector3.new(ARENA_WIDTH+12,1,12),Vector3.new(0,24,ARENA_MAX_Z),rimColor,Enum.Material.SmoothPlastic,true)
part(world,"ArenaGreenRim",Vector3.new(12,1,ARENA_DEPTH+12),Vector3.new(ARENA_MIN_X,24,ARENA_CENTER_Z),rimColor,Enum.Material.SmoothPlastic,true)
part(world,"ArenaGreenRim",Vector3.new(12,1,ARENA_DEPTH+12),Vector3.new(ARENA_MAX_X,24,ARENA_CENTER_Z),rimColor,Enum.Material.SmoothPlastic,true)

-- Paredes quadriculadas internas: segmentos inteiros são omitidos ao redor de cada área;
-- a folga cobre a largura da parede mais o raio do campo, mantendo as rotas abertas.
for _,side in ipairs({-1,1}) do
 -- Estende as paredes ate depois das bases (z 575 e 625), sem bloquear os portoes.
 for section=0,11 do
  local z=-400+section*100
  local clear=true
  for zone=1,15 do
   local ring=math.floor((zone-1)/5)+1 local slot=(zone-1)%5
   local angle=math.rad(slot*72+(ring-1)*18) local radius=ring==1 and 195 or ring==2 and 330 or 465
   local zx,zz=math.cos(angle)*radius,math.sin(angle)*radius
   -- Campo: 38x38; parede: 3x100. Margens 22x70 garantem folga em ambos os eixos.
   if math.abs(zx-side*130)<22 and math.abs(zz-z)<70 then clear=false break end
  end
  if clear then
   for brick=0,4 do
    local brickZ=z-40+brick*20
    for row=0,2 do
     local color=(section+brick+row)%2==0 and Color3.fromRGB(171,105,58) or Color3.fromRGB(151,88,49)
     part(world,"DirtSquare",Vector3.new(3,9,20),Vector3.new(side*130,4.5+row*9,brickZ),color,Enum.Material.SmoothPlastic,true)
    end
    local topColor=brick%2==0 and Color3.fromRGB(43,255,35) or Color3.fromRGB(66,240,42)
    part(world,"GrassWallTop",Vector3.new(4,1,20),Vector3.new(side*130,27.5,brickZ),topColor,Enum.Material.SmoothPlastic,true)
   end
  end
 end
end
-- Corredor central gramado em quadrados menores, sem afetar colisões.
for col=0,11 do for row=0,1 do
 local tint=(col+row)%2==0 and Color3.fromRGB(108,224,45) or Color3.fromRGB(81,205,33)
 local tile=part(world,"WalkwayGrassTile",Vector3.new(20,.04,8),Vector3.new(-110+col*20,-.36,596+row*8),tint,Enum.Material.SmoothPlastic,false)
 tile.CanQuery=false
end end
-- Oito terrenos em duas filas, com portões voltados para o corredor entre eles.
for i=1,8 do
 local row=i<=4 and -1 or 1 local column=(i-1)%4
 local c=Vector3.new((column-1.5)*52,0,600+row*25)
 plots[i]=makeBase(i,c,Vector3.new(0,0,row)) free[#free+1]=i
end
local areaSeeds={
 {"PixelGrove","Bosque Pixel","Gosma Glitch",Color3.fromRGB(91,242,148),Color3.fromRGB(38,103,72)},
 {"SandyArcade","Dunas Arcade","Escorpiao de Bits",Color3.fromRGB(255,205,91),Color3.fromRGB(145,103,50)},
 {"CloudCircuit","Circuito das Nuvens","Nuvem Bugada",Color3.fromRGB(111,213,255),Color3.fromRGB(57,101,144)},
 {"GlitchGarden","Jardim Glitch","Coelho Corrompido",Color3.fromRGB(231,129,255),Color3.fromRGB(103,59,123)},
 {"MagmaMeme","Vulcao Meme","Lagarto de Lava",Color3.fromRGB(255,107,78),Color3.fromRGB(132,55,45)},
 {"AquaArcade","Recife Arcade","Tubarão Pixel",Color3.fromRGB(56,218,222),Color3.fromRGB(35,101,125)},
 {"FrostByte","Geleira Byte","Yeti de Dados",Color3.fromRGB(170,229,255),Color3.fromRGB(71,116,153)},
 {"CandyCloud","Nuvem Doce","Urso Chiclete",Color3.fromRGB(255,149,195),Color3.fromRGB(157,76,126)},
 {"JungleJams","Selva dos Memes","Macaco Glitch",Color3.fromRGB(138,232,83),Color3.fromRGB(54,112,57)},
 {"MoonMeme","Cratera Lunar","Alien Meme",Color3.fromRGB(199,183,255),Color3.fromRGB(87,80,133)},
 {"NeonMetro","Metro Neon","Rato Eletrico",Color3.fromRGB(255,77,195),Color3.fromRGB(88,49,111)},
 {"ToyTown","Cidade de Brinquedo","Robo Brinquedo",Color3.fromRGB(255,160,72),Color3.fromRGB(142,83,49)},
 {"SkyFarm","Fazenda Celeste","Galinha Voadora",Color3.fromRGB(174,255,130),Color3.fromRGB(92,133,73)},
 {"VoltaicVault","Cofre Voltaico","Golem de Bits",Color3.fromRGB(255,228,77),Color3.fromRGB(126,116,52)},
 {"DreamRealm","Reino dos Sonhos","Guardiao do Sono",Color3.fromRGB(175,146,255),Color3.fromRGB(75,67,129)},
}
local memeWords={"Gato Pixel","Sapo Neon","Capivara Meme","Cogumelo LOL","Coroa Rara"}
local memeIncomes={1,2,3,4,6}
local zones={}
local inventoryFolder,updateCounts,createMemeItem
local function makeMonster(z,name)
 local m=Instance.new("Model") m.Name=name m.Parent=world
 local o=z.center+Vector3.new(0,2.2,0)
 local r=part(m,"HumanoidRootPart",Vector3.new(2.8,2.8,2.8),o,z.color,Enum.Material.Neon,false,Enum.PartType.Ball) r.CanQuery=false m.PrimaryPart=r
 part(m,"MascotFace",Vector3.new(2.4,1.8,2.3),o+Vector3.new(0,1.5,0),z.color,Enum.Material.SmoothPlastic,false,Enum.PartType.Ball)
 for _,side in ipairs({-1,1}) do part(m,"MemeEye",Vector3.new(.35,.42,.18),o+Vector3.new(side*.55,1.7,-1.05),Color3.fromRGB(25,29,43),Enum.Material.SmoothPlastic,false,Enum.PartType.Ball) end
 label(r,name.." • PERSEGUE LADRÕES",Color3.new(1,1,1),220) return m
end
for i,seed in ipairs(areaSeeds) do
 local ring=math.floor((i-1)/5)+1 local slot=(i-1)%5
 local angle=math.rad(slot*72+(ring-1)*18) local radius=ring==1 and 195 or ring==2 and 330 or 465
 local x,zx=math.cos(angle)*radius,math.sin(angle)*radius
 local id,title,beast,color,ground=seed[1],seed[2],seed[3],seed[4],seed[5]
 local center=Vector3.new(x,0,zx)
 local field=part(world,id.."Field",Vector3.new(38,.6,38),Vector3.new(x,.25,zx),ground,Enum.Material.Slate,true) field:SetAttribute("ZoneId",id)
 local border=part(world,id.."Border",Vector3.new(34,.22,34),Vector3.new(x,.67,zx),color,Enum.Material.Neon,false) label(border,title.." • 5 MEMES",Color3.new(1,1,1),250)
 for n=1,4 do local dx=n%2==0 and -16 or 16 local dz=n<=2 and -16 or 16 local lamp=part(world,id.."Lantern",Vector3.new(1.4,5,1.4),Vector3.new(x+dx,2.8,zx+dz),color,Enum.Material.Neon,false) light(lamp,color,11) end
 local zone={id=id,title=title,center=center,color=color,loot={},pickups={}} zone.monster=makeMonster(zone,beast) zones[#zones+1]=zone
 for n,offset in ipairs({Vector3.new(-10,0,-10),Vector3.new(10,0,-10),Vector3.new(0,0,0),Vector3.new(-10,0,10),Vector3.new(10,0,10)}) do
  local name=title.." "..memeWords[n] local income=memeIncomes[n]+(i-1)*.4
  zone.loot[n]={name=name,income=income}
  local item=part(world,id.."MemePickup",Vector3.new(2.7,2.7,2.7),center+offset+Vector3.new(0,2.6,0),color,Enum.Material.Neon,false,Enum.PartType.Ball)
  item:SetAttribute("ZoneId",id) item:SetAttribute("Income",income) light(item,color,9) label(item,name.." • +"..string.format("%.1f",income).."/s",Color3.new(1,1,1),230)
  local q=prompt(item,"Coletar meme",name,9,.2)
  zone.pickups[n]={part=item,prompt=q,name=name,income=income}
  q.Triggered:Connect(function(p)
   local st=states[p]
   if not st or not item.Parent or not q.Enabled or not near(p,item,9) or not createMemeItem then return end
   local now=os.clock() if lastPickupAt[p] and now-lastPickupAt[p]<.2 then return end lastPickupAt[p]=now
   q.Enabled=false item.Transparency=1
   createMemeItem(p,name,income,id,false)
   task.delay(RESPAWN,function() if running and item.Parent then item.Transparency=0 q.Enabled=true end end)
  end)
 end
end
local function makeStats(p)
 local f=p:FindFirstChild("leaderstats") or Instance.new("Folder") f.Name="leaderstats" f.Parent=p
 for _,n in ipairs({"Coins","Speed"}) do
  local v=f:FindFirstChild(n) or Instance.new("IntValue") v.Name=n
  if n=="Speed" and v.Value<BASE_SPEED then v.Value=BASE_SPEED end
  v.Parent=f
 end
 local inv=p:FindFirstChild("MemeInventory") or Instance.new("Folder") inv.Name="MemeInventory" inv.Parent=p
end
inventoryFolder=function(p) return p:FindFirstChild("MemeInventory") end
updateCounts=function(p)
 local inv=inventoryFolder(p) local carried,stored=0,0
 if inv then for _,v in ipairs(inv:GetChildren()) do if v:IsA("StringValue") then if v:GetAttribute("Stored")==true then stored=stored+1 else carried=carried+1 end end end end
 p:SetAttribute("CollectedMemes",carried) p:SetAttribute("StoredMemes",stored)
 local st=states[p] if st then st.count=carried st.stored=stored end
end
createMemeItem=function(p,name,income,zoneId,stored)
 local inv=inventoryFolder(p) if not inv then return nil end
 local item=Instance.new("StringValue") item.Name=HttpService:GenerateGUID(false) item.Value=name
 item:SetAttribute("Income",income) item:SetAttribute("ZoneId",zoneId) item:SetAttribute("Stored",stored==true) item.Parent=inv
 updateCounts(p) return item
end
local function storedCount(p)
 local n=0 local inv=inventoryFolder(p)
 if inv then for _,v in ipairs(inv:GetChildren()) do if v:IsA("StringValue") and v:GetAttribute("Stored")==true then n=n+1 end end end
 return n
end
local function carryCount(p)
 local n=0 local inv=inventoryFolder(p)
 if inv then for _,v in ipairs(inv:GetChildren()) do if v:IsA("StringValue") and v:GetAttribute("Stored")~=true then n=n+1 end end end
 return n
end
local function storeCarried(p)
 local inv=inventoryFolder(p) local cap=p:GetAttribute("BaseCapacity") or 5
 if not inv then return 0 end
 local slots=math.max(0,cap-storedCount(p)) local stored=0
 for _,v in ipairs(inv:GetChildren()) do
  if slots<=0 then break end
  if v:IsA("StringValue") and v:GetAttribute("Stored")~=true then v:SetAttribute("Stored",true) slots=slots-1 stored=stored+1 end
 end
 updateCounts(p) return stored
end
local function remove(p)
 local st=states[p]
 if st then
  for _,c in ipairs(st.connections) do c:Disconnect() end
  st.plot.spawn:SetAttribute("OwnerUserId",0) st.plot.sign.Text="BASE "..st.plot.index.."  •  LIVRE"
  free[#free+1]=st.plot.index states[p]=nil
 end
 lastPickupAt[p]=nil movementGuard[p]=nil actionAt[p]=nil busyGift[p.UserId]=nil recentShopRequests[p]=nil
end
local function canUseOwnBase(p,st,partToUse,distance)
 return st and states[p]==st and partToUse and partToUse.Parent and near(p,partToUse,distance)
end
local function treadmillUpgradeCost(level)
 return TREADMILL_COST_BASE+level*TREADMILL_COST_STEP
end
local function upgradeTreadmill(p)
 local st=states[p]
 if not canUseOwnBase(p,st,st and st.plot.console,10) then return false,"Aproxime-se da sua esteira na própria base." end
 if not st.level or st.level>=MAX_LEVEL then return false,"Sua esteira já está no nível máximo." end
 local coins,speed=stat(p,"Coins"),stat(p,"Speed")
 if not coins or not speed then return false,"Os dados de moedas/velocidade ainda não estão disponíveis." end
 local cost=treadmillUpgradeCost(st.level)
 if coins.Value<cost then return false,string.format("Moedas insuficientes: %d de %d necessárias.",coins.Value,cost) end
 coins.Value=coins.Value-cost
 st.level=st.level+1
 p:SetAttribute("TreadmillLevel",st.level)
 speed.Value=math.min(MAX_SPEED,speed.Value+2)
 st.plot.up.ObjectText=st.level>=MAX_LEVEL and "Nivel maximo" or "Esteira • proximo nivel "..treadmillUpgradeCost(st.level).." moedas"
 return true,string.format("Esteira nível %d comprada por %d moedas.",st.level,cost)
end
local function upgradeBase(p)
 local st=states[p]
 if not canUseOwnBase(p,st,st and st.plot.baseConsole,10) then return false,"Aproxime-se da sua base para melhorá-la." end
 local level=p:GetAttribute("BaseLevel")
 if typeof(level)~="number" or level%1~=0 or not BASE_UPGRADE_COST[level] then return false,"Sua base já está no nível máximo." end
 local coins=stat(p,"Coins")
 if not coins then return false,"Os dados de moedas ainda não estão disponíveis." end
 local cost=BASE_UPGRADE_COST[level]
 if coins.Value<cost then return false,string.format("Moedas insuficientes: %d de %d necessárias.",coins.Value,cost) end
 local nextLevel=level+1
 if not BASE_CAPACITY[nextLevel] then return false,"Melhoria de base indisponível." end
 coins.Value=coins.Value-cost
 p:SetAttribute("BaseLevel",nextLevel)
 p:SetAttribute("BaseCapacity",BASE_CAPACITY[nextLevel])
 st.plot.baseUp.ObjectText=nextLevel>=3 and "Capacidade maxima" or "Base • proximo nivel "..BASE_UPGRADE_COST[nextLevel].." moedas"
 return true,string.format("Base nível %d comprada por %d moedas; capacidade %d.",nextLevel,cost,BASE_CAPACITY[nextLevel])
end
local function deliver(p,st)
 if not canUseOwnBase(p,st,st.plot.altar,11) then return end
 storeCarried(p)
end
local function setup(p)
 if states[p] then return end if #free==0 then warn("Servidor cheio: as 8 bases estao ocupadas; sem base para "..p.Name) return end
 local i=table.remove(free,1) local plot=plots[i]
 local st={plot=plot,level=1,count=0,stored=0,connections={},incomeRemainder=0,lastTraining=os.clock()}
 states[p]=st makeStats(p)
 p:SetAttribute("TreadmillLevel",1) p:SetAttribute("CollectedMemes",0) p:SetAttribute("BaseLevel",1)
 p:SetAttribute("BaseCapacity",BASE_CAPACITY[1]) p:SetAttribute("StoredMemes",0) p:SetAttribute("AreaResetAt",resetAt)
 plot.spawn:SetAttribute("OwnerUserId",p.UserId) plot.sign.Text="BASE "..i.."  •  "..p.DisplayName
 plot.up.ObjectText="Esteira • "..(20+25).." moedas" plot.baseUp.ObjectText="Base • 150 moedas"
 local function bind(sig,fn) st.connections[#st.connections+1]=sig:Connect(fn) end
  local function promptAllowed(who)
   if who~=p then return false end
   local now=os.clock() if actionAt[p] and now-actionAt[p]<ACTION_COOLDOWN then return false end
   actionAt[p]=now return true
  end
 bind(plot.dp.Triggered,function(who) if promptAllowed(who) then deliver(p,st) end end)
 bind(plot.up.Triggered,function(who) if promptAllowed(who) then upgradeTreadmill(p) end end)
 bind(plot.baseUp.Triggered,function(who) if promptAllowed(who) then upgradeBase(p) end end)
 local function spawnCharacter(char)
  task.spawn(function()
   local h=char:WaitForChild("Humanoid",8) local r=char:WaitForChild("HumanoidRootPart",8)
   if not h or not r or states[p]~=st or not plot.model.Parent then return end
   local speed=stat(p,"Speed") h.WalkSpeed=speed and speed.Value or BASE_SPEED h.JumpPower=50
   char:PivotTo(CFrame.new(plot.center.X,4,plot.center.Z-8))
   movementGuard[p]={position=r.Position,sampledAt=os.clock(),graceUntil=os.clock()+5,strikes=0,airborneSince=nil,airStartY=nil,upwardTime=0,hoverTime=0}
  end)
 end
 st.connections[#st.connections+1]=p.CharacterAdded:Connect(spawnCharacter) if p.Character then spawnCharacter(p.Character) end
end
local function sendShopResult(p,action,requestId,success,message)
 if p and p.Parent==Players then
  actionEvent:FireClient(p,"ShopResult",action,requestId or "",success==true,tostring(message or ""))
 end
end
local function rememberShopResult(p,requestId,action,success,message,now)
 if not requestId or requestId=="" then return end
 local cache=recentShopRequests[p]
 if not cache then cache={} recentShopRequests[p]=cache end
 local count,oldestId,oldestAt=0,nil,math.huge
 for cachedId,entry in pairs(cache) do
  if now-entry.at>SHOP_REQUEST_TTL then cache[cachedId]=nil
  else
   count=count+1
   if entry.at<oldestAt then oldestId,oldestAt=cachedId,entry.at end
  end
 end
 if count>=MAX_SHOP_REQUESTS and oldestId then cache[oldestId]=nil end
 cache[requestId]={at=now,action=action,success=success==true,message=tostring(message or "")}
end
actionEvent.OnServerEvent:Connect(function(p,action,arg1,arg2,arg3)
 if typeof(action)~="string" or not states[p] then return end
 if action~="UpgradeBase" and action~="UpgradeTreadmill" and action~="Gift" then return end
 local requestId
 if action=="Gift" then requestId=arg3 else requestId=arg1 end
 if requestId~=nil and (typeof(requestId)~="string" or #requestId<1 or #requestId>64) then
  sendShopResult(p,action,"",false,"Identificador de pedido inválido.")
  return
 end
 local now=os.clock()
 if requestId then
  local cache=recentShopRequests[p]
  local previous=cache and cache[requestId]
  if previous and now-previous.at<=SHOP_REQUEST_TTL then
   if previous.action==action then
    sendShopResult(p,action,requestId,previous.success,previous.message)
   else
    sendShopResult(p,action,requestId,false,"Pedido duplicado incompatível.")
   end
   return
  elseif previous then
   cache[requestId]=nil
  end
 end
 local success,message=false,"Pedido não concluído. Tente novamente."
 if actionAt[p] and now-actionAt[p]<ACTION_COOLDOWN then
  message="Aguarde um instante antes de fazer outra ação."
 else
  actionAt[p]=now
  if action=="UpgradeBase" then
   success,message=upgradeBase(p)
  elseif action=="UpgradeTreadmill" then
   success,message=upgradeTreadmill(p)
  else
   local userId=tonumber(arg1) local itemId=arg2
   if not userId or userId<=0 or userId>=9007199254740992 or userId%1~=0 or typeof(itemId)~="string" or #itemId>64 then
    message="Jogador ou meme inválido."
   else
    local target=Players:GetPlayerByUserId(userId)
    if not target or target==p or not states[target] then
     message="Esse jogador não está disponível para receber o meme."
    elseif busyGift[p.UserId] or busyGift[target.UserId] then
     message="Uma transferência entre esses jogadores já está em andamento."
    else
     local fromRoot,toRoot=getRoot(p),getRoot(target)
     if not fromRoot or not toRoot or (fromRoot.Position-toRoot.Position).Magnitude>12 then
      message="Aproxime-se do jogador para enviar o meme."
     else
      local inv=inventoryFolder(p) local item=inv and inv:FindFirstChild(itemId)
      local cap=target:GetAttribute("BaseCapacity") or BASE_CAPACITY[1]
      if not item or not item:IsA("StringValue") then
       message="Esse meme não está mais no seu inventário."
      elseif storedCount(target)>=cap then
       message="A base do jogador está sem espaço."
      elseif not inventoryFolder(target) then
       message="Inventário do jogador indisponível."
      else
       busyGift[p.UserId]=true busyGift[target.UserId]=true
       local name,income,zoneId=item.Value,tonumber(item:GetAttribute("Income")) or 1,tostring(item:GetAttribute("ZoneId") or "Gift")
       local received=createMemeItem(target,name,income,zoneId,true)
       if received then
        item:Destroy()
        updateCounts(p) updateCounts(target)
        success=true message="Meme enviado com sucesso."
       else
        message="Não foi possível concluir a transferência."
       end
       busyGift[p.UserId]=nil busyGift[target.UserId]=nil
      end
     end
    end
   end
  end
 end
 rememberShopResult(p,requestId,action,success,message,now)
 sendShopResult(p,action,requestId,success,message)
end)
for _,p in ipairs(Players:GetPlayers()) do setup(p) end
local added=Players.PlayerAdded:Connect(setup) local removing=Players.PlayerRemoving:Connect(remove)
task.spawn(function()
 while running do
  for p,st in pairs(states) do
   local r=getRoot(p)
   local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
   if r and h then
    local speedStat=stat(p,"Speed") local expectedSpeed=speedStat and speedStat.Value or BASE_SPEED
    if math.abs(h.WalkSpeed-expectedSpeed)>0.1 then h.WalkSpeed=expectedSpeed end
    local now=os.clock() local belt=st.plot.belt
    local onBelt=math.abs(r.Position.X-belt.Position.X)<=BW/2 and math.abs(r.Position.Z-belt.Position.Z)<=BL/2
     and r.Position.Y>belt.Position.Y and r.Position.Y<belt.Position.Y+6
    if onBelt and h.MoveDirection.Magnitude>.15 and now-st.lastTraining>=3 then
     if speedStat and speedStat.Value<MAX_SPEED then speedStat.Value=math.min(MAX_SPEED,speedStat.Value+st.level) end
     st.lastTraining=now
    end
    local guard=movementGuard[p]
    if not guard then
     movementGuard[p]={position=r.Position,sampledAt=now,graceUntil=now+5,strikes=0,airborneSince=nil,airStartY=nil,upwardTime=0,hoverTime=0}
    elseif now>=guard.graceUntil then
     local elapsed=now-guard.sampledAt
     if elapsed>=0.1 and elapsed<=1.5 then
      local delta=r.Position-guard.position
      local horizontalDistance=Vector3.new(delta.X,0,delta.Z).Magnitude
      local horizontalSpeed=horizontalDistance/elapsed
      local verticalSpeed=r.AssemblyLinearVelocity.Y
      -- Detecta deslocamentos instantâneos incompatíveis com a velocidade
      -- máxima legítima da melhoria atual, além de saltos grandes de posição.
      local teleportDistanceLimit=expectedSpeed*elapsed*2+8
      local impossibleTeleport=delta.Magnitude>100
       or horizontalDistance>teleportDistanceLimit
       or math.abs(delta.Y)>30

      -- Detecta voo sustentado sem confundir um pulo ou uma queda normal.
      local airborne=h.FloorMaterial==Enum.Material.Air
      local impossibleFlight=false
      if airborne then
       if not guard.airborneSince then
        guard.airborneSince=now
        guard.airStartY=r.Position.Y
        guard.upwardTime=0
        guard.hoverTime=0
       end
       local airDuration=now-guard.airborneSince
       local rise=r.Position.Y-(guard.airStartY or r.Position.Y)
       if verticalSpeed>10 then
        guard.upwardTime=(guard.upwardTime or 0)+elapsed
       else
        guard.upwardTime=math.max(0,(guard.upwardTime or 0)-elapsed*.5)
       end
       if airDuration>3.5 and rise>12 and math.abs(verticalSpeed)<2.5 then
        guard.hoverTime=(guard.hoverTime or 0)+elapsed
       else
        guard.hoverTime=math.max(0,(guard.hoverTime or 0)-elapsed)
       end
       impossibleFlight=(rise>20 and airDuration>2.5)
        or (guard.upwardTime or 0)>1.4
        or (guard.hoverTime or 0)>2.5
      else
       guard.airborneSince=nil
       guard.airStartY=nil
       guard.upwardTime=0
       guard.hoverTime=0
      end

      if horizontalSpeed>75 or impossibleTeleport or impossibleFlight then
       guard.strikes=guard.strikes+1
       if guard.strikes>=3 then
        guard.strikes=0
        local reason=impossibleTeleport and "Teleporte não autorizado detectado"
         or impossibleFlight and "Voo ou subida aérea impossível detectada"
         or "Velocidade horizontal impossível detectada"
        AntiExploit.Flag(p, reason)
       end
      else
       guard.strikes=math.max(0,guard.strikes-1)
      end
     end
     guard.position=r.Position
     guard.sampledAt=now
    else
     guard.position=r.Position
     guard.sampledAt=now
    end
   end
  end
  task.wait(.2)
 end
end)
for _,z in ipairs(zones) do task.spawn(function()
 local m=z.monster local idle=0 local caughtAt={}
 while running and m.Parent do
  local targetPlayer,targetRoot,best=nil,nil,math.huge
  for p,st in pairs(states) do
   local inv=inventoryFolder(p) local carriesThisZone=false
   if inv then for _,item in ipairs(inv:GetChildren()) do
    if item:IsA("StringValue") and item:GetAttribute("Stored")~=true and item:GetAttribute("ZoneId")==z.id then carriesThisZone=true break end
   end end
   if carriesThisZone then local r=getRoot(p) if r then local d=(r.Position-m:GetPivot().Position).Magnitude if d<best then best,targetPlayer,targetRoot=d,p,r end end end
  end
  local here=m:GetPivot().Position
  if targetRoot and targetPlayer then
   local dest=Vector3.new(targetRoot.Position.X,here.Y,targetRoot.Position.Z) local delta=dest-here local dist=delta.Magnitude
   if dist>3 then m:PivotTo(CFrame.lookAt(here+delta.Unit*math.min(dist-2,2.8),dest)) end
   if dist<=5 and (not caughtAt[targetPlayer] or os.clock()-caughtAt[targetPlayer]>2) then
    caughtAt[targetPlayer]=os.clock()
    local hum=targetPlayer.Character and targetPlayer.Character:FindFirstChildOfClass("Humanoid") if hum then hum:TakeDamage(35) end
    local inv=inventoryFolder(targetPlayer)
    if inv then for _,item in ipairs(inv:GetChildren()) do
     if item:IsA("StringValue") and item:GetAttribute("Stored")~=true and item:GetAttribute("ZoneId")==z.id then item:Destroy() break end
    end end
    updateCounts(targetPlayer)
    for _,pick in ipairs(z.pickups) do pick.part.Transparency=0 pick.prompt.Enabled=true end
   end
  else
   idle=idle+.25 if idle>1.5 then m:PivotTo(CFrame.new(z.center+Vector3.new(0,2.2,0))) idle=0 end
  end
  task.wait(.25)
 end
end) end
-- Stored memes pay their configured per-second income; fractional earnings are retained.
task.spawn(function()
 while running do
  for p,st in pairs(states) do
   local inv=inventoryFolder(p) local coins=stat(p,"Coins") local accrued=0
   if inv and coins then
    for _,item in ipairs(inv:GetChildren()) do if item:IsA("StringValue") and item:GetAttribute("Stored")==true then accrued=accrued+(tonumber(item:GetAttribute("Income")) or 0) end end
    st.incomeRemainder=st.incomeRemainder+accrued
    local whole=math.floor(st.incomeRemainder) if whole>0 then coins.Value=coins.Value+whole st.incomeRemainder=st.incomeRemainder-whole end
    end
   end
  task.wait(1)
 end
end)
-- A cada cinco minutos devolve somente quem estiver em uma das áreas; excedentes continuam carregados.
task.spawn(function()
 while running do
  local now=os.time()
  if now>=resetAt then
   for _,p in ipairs(Players:GetPlayers()) do p:SetAttribute("AreaResetAt",now+AREA_RESET_SECONDS) end
   for p,st in pairs(states) do
    local root=getRoot(p)
    if root then
     local inZone=false for _,z in ipairs(zones) do if (root.Position-z.center).Magnitude<=48 then inZone=true break end end
     if inZone then
      storeCarried(p)
      p.Character:PivotTo(CFrame.new(st.plot.spawn.Position+Vector3.new(0,4,0)))
      movementGuard[p]={position=st.plot.spawn.Position+Vector3.new(0,4,0),sampledAt=os.clock(),graceUntil=os.clock()+5,strikes=0,airborneSince=nil,airStartY=nil,upwardTime=0,hoverTime=0}
     end
    end
   end
   for _,z in ipairs(zones) do for _,pick in ipairs(z.pickups) do pick.part.Transparency=0 pick.prompt.Enabled=true end end
   resetAt=now+AREA_RESET_SECONDS
  end
  task.wait(1)
 end
end)
local function cleanup() if not running then return end running=false added:Disconnect() removing:Disconnect() for p in pairs(states) do remove(p) end if world.Parent then world:Destroy() end end
game:BindToClose(cleanup)
