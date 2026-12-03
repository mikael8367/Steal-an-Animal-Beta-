local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local AntiExploit = require(script.Parent:WaitForChild("AntiExploit"))
-- UI API: leaderstats.Coins e Speed (IntValue); atributos TreadmillLevel (0..8) e CollectedMemes.
-- Nao ha RemoteEvents customizados: a UI observa os atributos/leaderstats e prompts nativos.
-- Validacao de interacao, distancia, moedas, coleta e movimento fica no servidor.
local WORLD="MemeGameRuntime"
local BASE_SPEED,STEP,MAX_LEVEL=16,2,8
local W,D,R,GATE=38,34,126,12
local BW,BL,RESPAWN=8,12,12
if Workspace:FindFirstChild(WORLD) then warn("MemeGameRuntime ja existe; mapa nao duplicado.") return end
local world=Instance.new("Folder") world.Name=WORLD world.Parent=Workspace
local plots,states,free={},{},{}
local lastPickupAt = {}
local movementGuard = {}
local running=true
local function part(parent,name,size,pos,color,mat,collide,shape)
 local p=Instance.new("Part") p.Name=name p.Size=size p.Position=pos p.Color=color p.Material=mat or Enum.Material.SmoothPlastic
 p.Anchored=true p.CanCollide=collide==true p.CanTouch=false p.CanQuery=true p.TopSurface=Enum.SurfaceType.Smooth p.BottomSurface=Enum.SurfaceType.Smooth
 if shape then p.Shape=shape end p.Parent=parent return p
end
local function label(p,text,color,width)
 local g=Instance.new("BillboardGui") g.Name="WorldLabel" g.Adornee=p g.Size=UDim2.fromOffset(width or 200,44) g.StudsOffset=Vector3.new(0,3.2,0) g.AlwaysOnTop=true g.MaxDistance=120 g.Parent=p
 local t=Instance.new("TextLabel") t.Size=UDim2.fromScale(1,1) t.BackgroundColor3=Color3.fromRGB(19,25,39) t.BackgroundTransparency=.15 t.BorderSizePixel=0 t.Font=Enum.Font.GothamBold t.Text=text t.TextColor3=color t.TextScaled=true t.Parent=g
 local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,10) c.Parent=t return t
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
local function path(a,b)
 local d=b-a local mid=(a+b)*.5 local p=part(world,"Walkway",Vector3.new(d.Magnitude,.35,7),mid,Color3.fromRGB(90,103,126),Enum.Material.Slate,false) p.CFrame=CFrame.lookAt(mid,mid+d)
end
local function fence(parent,c,len,horiz,color)
 part(parent,"GardenFence",horiz and Vector3.new(len,7,1) or Vector3.new(1,7,len),c,color,Enum.Material.WoodPlanks,true)
 part(parent,"FenceGlow",horiz and Vector3.new(len,.4,1.25) or Vector3.new(1.25,.4,len),c+Vector3.new(0,3.7,0),Color3.fromRGB(255,224,146),Enum.Material.Neon,false)
end
local function edge(parent,x,z,side,gate,pal)
 local h=side=="north" or side=="south" local len=h and W or D
 local c=side=="north" and Vector3.new(x,3.5,z-D/2) or side=="south" and Vector3.new(x,3.5,z+D/2) or side=="west" and Vector3.new(x-W/2,3.5,z) or Vector3.new(x+W/2,3.5,z)
 if side~=gate then fence(parent,c,len,h,pal.fence) return end
 local seg=(len-GATE)/2 for _,s in ipairs({-1,1}) do local off=s*(GATE/2+seg/2) fence(parent,c+(h and Vector3.new(off,0,0) or Vector3.new(0,0,off)),seg,h,pal.fence) end
end
local colors={
 {floor=Color3.fromRGB(52,104,76),trim=Color3.fromRGB(68,225,157),fence=Color3.fromRGB(28,105,75),leaf=Color3.fromRGB(78,210,120)},
 {floor=Color3.fromRGB(150,108,54),trim=Color3.fromRGB(255,191,74),fence=Color3.fromRGB(119,75,38),leaf=Color3.fromRGB(255,132,48)},
 {floor=Color3.fromRGB(78,109,154),trim=Color3.fromRGB(110,212,255),fence=Color3.fromRGB(42,74,126),leaf=Color3.fromRGB(131,235,255)},
 {floor=Color3.fromRGB(113,75,135),trim=Color3.fromRGB(220,111,255),fence=Color3.fromRGB(86,48,110),leaf=Color3.fromRGB(237,116,255)},
}
local function makeBase(i,c,out,pal)
 local x,z=c.X,c.Z local m=Instance.new("Model") m.Name="PlayerBase_"..i m:SetAttribute("BaseIndex",i) m.Parent=world
 local floor=part(m,"GardenFloor",Vector3.new(W,1,D),Vector3.new(x,0,z),pal.floor,Enum.Material.Grass,true) m.PrimaryPart=floor
 part(m,"Foundation",Vector3.new(W+2,.6,D+2),Vector3.new(x,-.45,z),pal.trim,Enum.Material.Slate,true)
 local gate=math.abs(out.X)>=math.abs(out.Z) and (out.X>0 and "west" or "east") or (out.Z>0 and "north" or "south")
 for _,s in ipairs({"north","south","west","east"}) do edge(m,x,z,s,gate,pal) end
 local sign=part(m,"BaseSign",Vector3.new(11,1,1),Vector3.new(x,5.5,z-D/2+2),pal.trim,Enum.Material.Neon,false)
 local signText=label(sign,"BASE "..i.."  •  LIVRE",Color3.new(1,1,1),220)
 local spawn=part(m,"BaseSpawn",Vector3.new(6,.35,6),Vector3.new(x,.8,z-8),pal.trim,Enum.Material.Neon,false) spawn.Transparency=.25
 local altar=part(m,"DeliveryAltar",Vector3.new(7,2,7),Vector3.new(x,1.5,z+11),pal.trim,Enum.Material.Neon,true) label(altar,"ENTREGAR MEMES",Color3.new(1,1,1),190)
 local dp=prompt(altar,"Entregar","Altar da sua base",11,.35)
 part(m,"TreadmillPlatform",Vector3.new(BW+2,1,BL+2),Vector3.new(x,1.35,z+3),pal.fence,Enum.Material.Metal,true)
 local belt=part(m,"TreadmillBelt",Vector3.new(BW,.25,BL),Vector3.new(x,1.98,z+3),Color3.fromRGB(32,38,48),Enum.Material.Metal,true)
 for n=-2,2 do part(m,"BeltGlow",Vector3.new(BW-1,.08,.2),Vector3.new(x,2.13,z+3+n*2.2),pal.trim,Enum.Material.Neon,false) end
 label(belt,"CORRA AQUI  •  +2 VELOCIDADE/NIVEL",Color3.new(1,1,1),250)
 local console=part(m,"UpgradeConsole",Vector3.new(3,4,3),Vector3.new(x+12,2.5,z+4),pal.trim,Enum.Material.Neon,true) label(console,"MELHORAR ESTEIRA",Color3.new(1,1,1),180)
 local up=prompt(console,"Melhorar","Esteira",10,.45)
 for n=1,4 do local bush=part(m,"GlowShrub",Vector3.new(3,2,3),Vector3.new(x+(n%2==0 and -14 or 14),1.2,z+(n<=2 and -11 or 13)),pal.leaf,Enum.Material.Grass,false,Enum.PartType.Ball) light(bush,pal.leaf,8) end
 return {index=i,model=m,center=c,spawn=spawn,belt=belt,console=console,altar=altar,dp=dp,up=up,sign=signText}
end
part(world,"MemeIsland",Vector3.new(340,2,340),Vector3.new(0,-1.5,0),Color3.fromRGB(55,121,81),Enum.Material.Grass,true)
part(world,"CentralPlaza",Vector3.new(30,.7,30),Vector3.new(0,0,0),Color3.fromRGB(41,48,68),Enum.Material.Slate,true)
part(world,"PlazaGlow",Vector3.new(22,.25,22),Vector3.new(0,.5,0),Color3.fromRGB(89,226,255),Enum.Material.Neon,false)
local beacon=part(world,"MemeBeacon",Vector3.new(5,13,5),Vector3.new(0,7,0),Color3.fromRGB(244,103,255),Enum.Material.Neon,true) light(beacon,Color3.fromRGB(117,221,255),32) label(beacon,"ROUBE UM MEME  •  CORRA E ENTREGUE!",Color3.new(1,1,1),330)
for _,a in ipairs({0,math.pi/2,math.pi,math.pi*1.5}) do path(Vector3.new(math.cos(a)*14,.45,math.sin(a)*14),Vector3.new(math.cos(a)*57,.45,math.sin(a)*57)) end
for i,deg in ipairs({22.5,67.5,112.5,157.5,202.5,247.5,292.5,337.5}) do local a=math.rad(deg) local out=Vector3.new(math.cos(a),0,math.sin(a)) local c=out*R plots[i]=makeBase(i,c,out,colors[(i-1)%#colors+1]) free[#free+1]=i path(Vector3.new(0,.45,0),Vector3.new(c.X*.82,.45,c.Z*.82)) end
local specs={
 {id="PixelGrove",title="BOSQUE PIXEL",x=-41,z=0,color=Color3.fromRGB(91,242,148),ground=Color3.fromRGB(38,103,72),monster="Gosma Glitch",loot={{"Gato de Pixel",8},{"Sapo Neon",10},{"Capivara Bit",12},{"Cogumelo Meme",15},{"Folha Rara",20}}},
 {id="SandyArcade",title="DUNAS ARCADE",x=41,z=0,color=Color3.fromRGB(255,205,91),ground=Color3.fromRGB(145,103,50),monster="Escorpiao de Bits",loot={{"Pao Cosmico",8},{"Cacto LOL",10},{"Duna Dourada",12},{"Oculos Pixel",15},{"Coroa de Areia",20}}},
 {id="CloudCircuit",title="CIRCUITO DAS NUVENS",x=0,z=-41,color=Color3.fromRGB(111,213,255),ground=Color3.fromRGB(57,101,144),monster="Nuvem Bugada",loot={{"Peixe Voador",8},{"Nuvem LOL",10},{"Cometa Azul",12},{"Raio de Meme",15},{"Estrela Rara",20}}},
 {id="GlitchGarden",title="JARDIM GLITCH",x=0,z=41,color=Color3.fromRGB(231,129,255),ground=Color3.fromRGB(103,59,123),monster="Coelho Corrompido",loot={{"Morango Bugado",8},{"Gato Violeta",10},{"Rosa Digital",12},{"Doce Glitch",15},{"Joia Meme",20}}},
}
local zones={}
local function makeMonster(z,name)
 local m=Instance.new("Model") m.Name=name m.Parent=world local o=z.center+Vector3.new(0,2.2,0)
 local r=part(m,"HumanoidRootPart",Vector3.new(2.8,2.8,2.8),o,z.color,Enum.Material.Neon,false,Enum.PartType.Ball) r.CanQuery=false m.PrimaryPart=r
 part(m,"MascotFace",Vector3.new(2.4,1.8,2.3),o+Vector3.new(0,1.5,0),z.color,Enum.Material.SmoothPlastic,false,Enum.PartType.Ball)
 for _,s in ipairs({-1,1}) do part(m,"MemeEye",Vector3.new(.35,.42,.18),o+Vector3.new(s*.55,1.7,-1.05),Color3.fromRGB(25,29,43),Enum.Material.SmoothPlastic,false,Enum.PartType.Ball) part(m,"MemeHorn",Vector3.new(.5,1.5,.5),o+Vector3.new(s*.8,2.7,0),Color3.fromRGB(255,225,133),Enum.Material.Neon,false) end
 label(r,name.."  •  CUIDADO!",Color3.new(1,1,1),190) return m
end
for _,s in ipairs(specs) do
 local c=Vector3.new(s.x,0,s.z) local field=part(world,s.id.."Field",Vector3.new(34,.6,34),Vector3.new(s.x,.25,s.z),s.ground,Enum.Material.Slate,true) field:SetAttribute("ZoneId",s.id)
 local border=part(world,s.id.."Border",Vector3.new(29,.22,29),Vector3.new(s.x,.67,s.z),s.color,Enum.Material.Neon,false) label(border,s.title,Color3.new(1,1,1),225)
 for n=1,4 do local dx=n%2==0 and -14 or 14 local dz=n<=2 and -14 or 14 local lamp=part(world,s.id.."Lantern",Vector3.new(1.4,5,1.4),Vector3.new(s.x+dx,2.8,s.z+dz),s.color,Enum.Material.Neon,false) light(lamp,s.color,11) end
 local z={id=s.id,center=c,color=s.color,loot=s.loot} z.monster=makeMonster(z,s.monster) zones[#zones+1]=z
 for n,off in ipairs({Vector3.new(-9,0,-9),Vector3.new(9,0,-9),Vector3.new(0,0,0),Vector3.new(-9,0,9),Vector3.new(9,0,9)}) do
  local loot=s.loot[n] local item=part(world,s.id.."MemePickup",Vector3.new(2.7,2.7,2.7),c+off+Vector3.new(0,2.6,0),s.color,Enum.Material.Neon,false,Enum.PartType.Ball)
  item:SetAttribute("ZoneId",s.id) item:SetAttribute("CoinValue",loot[2]) light(item,s.color,9) label(item,loot[1].."  •  "..loot[2].." moedas",Color3.new(1,1,1),210)
  local q=prompt(item,"Coletar meme",loot[1],9,.2)
  q.Triggered:Connect(function(p)
   local st=states[p]
   if not st or not item.Parent or not q.Enabled or not near(p,item,9) then return end
   local now = os.clock()
   if lastPickupAt[p] and now - lastPickupAt[p] < 0.2 then return end
   lastPickupAt[p] = now
   q.Enabled=false
   item.Transparency=1
   st.count=st.count+1
   st.value=st.value+loot[2]
   st.zone=s.id
   p:SetAttribute("CollectedMemes",st.count)
   task.delay(RESPAWN,function() if running and item.Parent then item.Transparency=0 q.Enabled=true end end)
  end)
 end
end
local function makeStats(p)
 local f=Instance.new("Folder") f.Name="leaderstats" f.Parent=p
 for _,n in ipairs({"Coins","Speed"}) do local v=Instance.new("IntValue") v.Name=n v.Value=n=="Speed" and BASE_SPEED or 0 v.Parent=f end
end
local function remove(p)
 local st=states[p]
 if st then
  for _,c in ipairs(st.connections) do c:Disconnect() end
  st.plot.spawn:SetAttribute("OwnerUserId",0)
  st.plot.sign.Text="BASE "..st.plot.index.."  •  LIVRE"
  free[#free+1]=st.plot.index
  states[p]=nil
 end
 lastPickupAt[p]=nil
 movementGuard[p]=nil
end
local function setup(p)
 if states[p] then return end if #free==0 then warn("Servidor cheio: as 8 bases estao ocupadas; sem base para "..p.Name) return end
 local i=table.remove(free,1) local plot=plots[i] local st={plot=plot,level=0,count=0,value=0,zone=nil,connections={}} states[p]=st
 makeStats(p) p:SetAttribute("TreadmillLevel",0) p:SetAttribute("CollectedMemes",0) plot.spawn:SetAttribute("OwnerUserId",p.UserId) plot.sign.Text="BASE "..i.."  •  "..p.DisplayName
 local function bind(sig,fn) st.connections[#st.connections+1]=sig:Connect(fn) end
 bind(plot.dp.Triggered,function(who) if who~=p or states[p]~=st or not near(p,plot.altar,11) or st.count==0 then return end local c=stat(p,"Coins") if not c then return end c.Value=c.Value+st.value st.count=0 st.value=0 st.zone=nil p:SetAttribute("CollectedMemes",0) end)
 bind(plot.up.Triggered,function(who) if who~=p or states[p]~=st or not near(p,plot.console,10) or st.level>=MAX_LEVEL then return end local c=stat(p,"Coins") if not c then return end local cost=20+st.level*25 if c.Value<cost then return end c.Value=c.Value-cost st.level=st.level+1 p:SetAttribute("TreadmillLevel",st.level) local v=stat(p,"Speed") if v then v.Value=BASE_SPEED+st.level*STEP end plot.up.ObjectText=st.level==MAX_LEVEL and "Nivel maximo" or "Esteira • proximo nivel "..(20+st.level*25).." moedas" end)
 local function spawnCharacter(char) task.spawn(function() local h=char:WaitForChild("Humanoid",8) local r=char:WaitForChild("HumanoidRootPart",8) if not h or not r or states[p]~=st or not plot.model.Parent then return end h.WalkSpeed=BASE_SPEED+st.level*STEP h.JumpPower=50 char:PivotTo(CFrame.new(plot.center.X,4,plot.center.Z-8))
  movementGuard[p]={position=r.Position, sampledAt=os.clock(), graceUntil=os.clock()+5, strikes=0, airborneSince=nil, airStartY=nil, upwardTime=0, hoverTime=0}
 end) end
 st.connections[#st.connections+1]=p.CharacterAdded:Connect(spawnCharacter) if p.Character then spawnCharacter(p.Character) end
end
for _,p in ipairs(Players:GetPlayers()) do setup(p) end
local added=Players.PlayerAdded:Connect(setup) local removing=Players.PlayerRemoving:Connect(remove)
task.spawn(function()
 while running do
  for p,st in pairs(states) do
   local r=getRoot(p)
   local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
   if r and h then
    local expectedSpeed=BASE_SPEED+st.level*STEP
    if math.abs(h.WalkSpeed-expectedSpeed)>0.1 then
     h.WalkSpeed=expectedSpeed
    end

    local now=os.clock()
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
for _,z in ipairs(zones) do task.spawn(function() local m=z.monster local idle=0 while running and m.Parent do local target,best=nil,math.huge for p,st in pairs(states) do if st.count>0 and st.zone==z.id then local r=getRoot(p) if r then local d=(r.Position-m:GetPivot().Position).Magnitude if d<best then best,target=d,r end end end end
 local here=m:GetPivot().Position if target then local dest=Vector3.new(target.Position.X,here.Y,target.Position.Z) local delta=dest-here local dist=delta.Magnitude if dist>3 then m:PivotTo(CFrame.lookAt(here+delta.Unit*math.min(dist-2,2.2),dest)) end else idle=idle+.25 if idle>1.5 then m:PivotTo(CFrame.new(z.center+Vector3.new(0,2.2,0))) idle=0 end end task.wait(.25) end end) end
local function cleanup() if not running then return end running=false added:Disconnect() removing:Disconnect() for p in pairs(states) do remove(p) end if world.Parent then world:Destroy() end end
game:BindToClose(cleanup)
