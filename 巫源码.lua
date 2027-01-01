-- 巫 script 2.8.3 by wu（压缩版，改功能请用未压缩版）
local a=game:GetService("Players")
local b=game:GetService("RunService")
local c=game:GetService("UserInputService")
local d=game:GetService("TweenService")
local e=game:GetService("HttpService")
local f=game:GetService("Lighting")
local g=a.LocalPlayer
local h=workspace
local i=(getgenv and getgenv())or _G
if type(i.__WU_UI)=="table"and i.__WU_UI.Destroy then pcall(i.__WU_UI.Destroy)end
i.__WU_UI=nil
local j=Color3.fromRGB
local k={
Name="巫 script",Version="2.8.3",UIVersion="OasisUI",Author="wu",
QQ="3600136747",Contact="3600136747",Roblox="GOTUXT",
Key="by wu",
Whitelist={Enabled=true,UserIds={},Names={"AK91_JB","9191ccd","GOTUXT","magegg207","jojoak98kj"}},
Files={Key="WuScript_SavedKey.txt",ForceKey="WuScript_ForceKeyEntry.txt",Watch="WuScript_WatchPlayers.txt",Logo="welcome_banner.png"},
Sfx={on="sfx_on.wav",off="sfx_off.wav",click="sfx_click.wav",open="sfx_open.wav"},
LibUrl="https://raw.githubusercontent.com/Mold53/OasisUI/main/dist/OasisUI.lua",
IntroAnim={
Enabled=true,
Title="巫 script",
Subtitle="by wu · v2.8.3",
SoundId="rbxassetid://1845405968",
SoundStart=0,
SoundDuration=6.0,
SoundVolume=4.0,
BlurSize=24,
MinDuration=1.15,
},
ProjectStatus={
g_bug="discontinued",
g_phone="discontinued",
g_kaiju="untested",
g_dontstop="untested",
g_power="untested",
},
Folder="WuScript",
Font=Enum.Font.GothamMedium,FontBold=Enum.Font.GothamBold,
UI={text=13},
Perf={interval=0.5,light=2},
Categories={"基础功能","移动功能","视觉","趣味功能","战斗","自动化","实用工具","服务器","独立项目","游戏脚本","其他功能"},
Icons={["趣味功能"]="heart",["基础功能"]="user",["移动功能"]="move",["视觉"]="eye",["战斗"]="crosshair",["自动化"]="bot",["实用工具"]="wrench",["服务器"]="server",["独立项目"]="box",["游戏脚本"]="gamepad-2",["其他功能"]="layers"},
Notify={dur={info=3,success=2.5,warn=4,error=6}},
Status={ok=j(92,184,128),warn=j(242,184,72),err=j(244,96,96),dim=j(150,156,170)},
}
local function new(l,m,n)
local o=Instance.new(l)
if m then for p,q in pairs(m)do o[p]=q end end
if n then o.Parent=n end
return o
end
local l={}
l.__index=l
function l.new()return setmetatable({items={}},l)end
function l:Give(m)
if m~=nil then self.items[#self.items+1]=m end
return m
end
function l:Clean()
local m=self.items
self.items={}
for n=#m,1,-1 do
local o=m[n]
if type(o)=="function"then
pcall(o)
elseif type(o)=="table"and o.Clean then
pcall(o.Clean,o)
elseif type(o)=="thread"then
pcall(task.cancel,o)
elseif o~=nil then
if not pcall(function()o:Disconnect()end)then pcall(function()o:Destroy()end)end
end
end
end
local function deepcopy(m)
if type(m)~="table"then return m end
local n={}
for o,p in pairs(m)do n[o]=deepcopy(p)end
return n
end
local function clamp(m,n,o)return math.max(n,math.min(o,m))end
local function trim(m)return(tostring(m or""):gsub("^%s+",""):gsub("%s+$",""))end
local function readf(m)
local n,o=pcall(function()if isfile and isfile(m)then return readfile(m)end return nil end)
return n and type(o)=="string"and o or nil
end
local function writef(m,n)
return pcall(function()if not writefile then error("执行器不支持 writefile")end writefile(m,n)end)
end
local function copyText(m)
local n=pcall(function()
if setclipboard then setclipboard(m)elseif toclipboard then toclipboard(m)else error("no clipboard")end
end)
return n
end
local function charOf()return g and g.Character end
local function humOf()local m=charOf()return m and m:FindFirstChildOfClass("Humanoid")end
local function rootOf()local m=charOf()return m and m:FindFirstChild("HumanoidRootPart")end
do
local m=k.Whitelist
local function allowed()
if not m.Enabled then return true end
if not g then return false end
for n,o in ipairs(m.UserIds)do if tonumber(o)==g.UserId then return true end end
local n,o=string.lower(tostring(g.Name)),string.lower(tostring(g.DisplayName or""))
for p,q in ipairs(m.Names)do
local r=string.lower(tostring(q))
if r==n or r==o then return true end
end
return false
end
if m.Enabled and(#m.UserIds+#m.Names)>0 and not allowed()then
copyText(k.Contact)
pcall(function()
g:Kick("错误代码：277\n你不在白名单内，无法使用此脚本。\n作者联系方式已复制："..k.Contact)
end)
return
end
end
local m={alive=true}
local n,o,p,q,r,s
local function corner(t,u)return new("UICorner",{CornerRadius=UDim.new(0,u or 4)},t)end
o={data={features={},lightRender=false}}
do
local t="WuScript_Prefs.json"
local u,w=pcall(function()return e:JSONDecode(readf(t))end)
local x=(u and type(w)=="table")and w or{}
x.features=type(x.features)=="table"and x.features or{}
x.ui=type(x.ui)=="table"and x.ui or{}
o.data.features,o.ui=x.features,x.ui
local y=false
function o.save()
if y then return end
y=true
task.delay(0.8,function()
y=false
pcall(function()writef(t,e:JSONEncode(x))end)
end)
end
function o.keep(z,A,B)
if z.Category=="战斗"or z.id:match("^fling")or z.id:match("^plr_")or z.id:match("^ext_")then return end
local C=o.data.features[z.id]
if type(C)~="table"then C={}o.data.features[z.id]=C end
C.config=type(C.config)=="table"and C.config or{}
C.config[A]=B
o.save()
end
end
q={last=nil,dead=false}
function q.push(t,u,w,x)
if q.dead then return end
w=(w=="success"or w=="warn"or w=="error")and w or"info"
if x and x.silent then return end
t,u=tostring(t or""),tostring(u or"")
local y,z=t.."|"..u.."|"..w,os.clock()
if q.last and q.last.key==y and z-q.last.t<2 then return end
q.last={key=y,t=z}
if not n then warn("[巫 script] "..t.."："..u)return end
local A,B=pcall(function()n:Notify({Title=t,Text=u,Type=w,Duration=k.Notify.dur[w]})end)
if not A then warn("[巫 script] 通知失败："..tostring(B))end
end
p={}
m.ios=true
function p.ease(t,u,w,x)
if not m.ios then
for y,z in pairs(u)do t[y]=z end
return nil
end
local y=d:Create(t,TweenInfo.new(w or 0.3,x or Enum.EasingStyle.Quint,Enum.EasingDirection.Out),u)
y:Play()
return y
end
function p.Confirm(t,u,w,x)
x=x or{}
if not n then return end
local y,z=pcall(function()
n:Dialog({Title=t,Text=u,Buttons={{Text="取消"},{Text=x.yes or"确定",Primary=true,Callback=function()w()end}}})
end)
if not y then warn("[巫 script] 确认框失败："..tostring(z))end
end
function p.guiParent()
local t,u=pcall(function()return gethui and gethui()end)
if t and u then return u end
return game:GetService("CoreGui")
end
function p.ensureRoot()
if p.root and p.root.Parent then return p.root end
local t=new("ScreenGui",{Name="WuScriptHUD",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=50})
pcall(function()if syn and syn.protect_gui then syn.protect_gui(t)end end)
t.Parent=p.guiParent()
p.gui=t
p.root=new("Frame",{BackgroundTransparency=1,BorderSizePixel=0,Size=UDim2.fromScale(1,1)},t)
return p.root
end
s={fps=0,ping=nil,frames=0,acc=0,subs={},conn=nil}
function s.subscribe(t)
s.subs[t]=true
s.start()
return function()
s.subs[t]=nil
if next(s.subs)==nil then s.stop()end
end
end
function s.start()
if s.conn then return end
s.frames,s.acc=0,0
s.conn=b.Heartbeat:Connect(function(t)
s.frames+=1
s.acc+=t
local u=o.data.lightRender and k.Perf.light or k.Perf.interval
if s.acc>=u then
s.fps=s.frames/s.acc
s.frames,s.acc=0,0
local w,x=pcall(function()return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()end)
s.ping=w and tonumber(x)or nil
for y in pairs(s.subs)do pcall(y)end
end
end)
end
function s.stop()
if s.conn then s.conn:Disconnect()s.conn=nil end
end
function s.destroy()
s.subs={}
s.stop()
end
r={list={},byId={},subs={},regSubs={},booting=true}
local t={}
t.__index=t
local function adapt(u)
return{
id=u.Id or u.Name,name=u.Name,desc=u.Description,category=u.Category,kind=u.Kind,quick=u.Quick,keep=u.Keep,
config=u.Config,settings=u.Settings,
init=u.Init and function(w)u:Init(w)end or nil,
enable=function(w)if u.Enable then u:Enable(w)end u.Enabled=true end,
disable=function(w)if u.Disable then u:Disable(w)end u.Enabled=false end,
destroy=function(w)if u.Destroy then u:Destroy(w)end end,
onConfig=u.OnConfig and function(w,x,y)u:OnConfig(x,y,w)end or nil,
}
end
function r.register(u)
if type(u)=="table"and u.Name and not u.name then u=adapt(u)end
assert(type(u)=="table"and u.id and u.name,"功能需要 id 和 name")
local w=r.byId[u.id]
if w then return w end
local x=setmetatable({
id=u.id,Name=u.name,Description=u.desc or"",Category=u.category or"其他功能",
Enabled=false,def=u,kind=u.kind or"toggle",Config=deepcopy(u.config or{}),
maid=l.new(),listeners={},
},t)
local y=o.data and o.data.features and o.data.features[u.id]
if type(y)=="table"and type(y.config)=="table"then
for z,A in pairs(y.config)do
if x.Config[z]~=nil and type(x.Config[z])==type(A)then x.Config[z]=A end
end
end
r.list[#r.list+1]=x
r.byId[u.id]=x
for z in pairs(r.regSubs)do pcall(z,x)end
if not r.booting then q.push("已添加功能",x.Name,"info")end
return x
end
function t:Watch(u)
self.listeners[u]=true
return function()self.listeners[u]=nil end
end
function t:emit()
for u in pairs(self.listeners)do pcall(u,self)end
for u in pairs(r.subs)do pcall(u,self)end
end
function t:SetConfig(u,w)
if self.def.onSet then
local x,y=pcall(self.def.onSet,self,u,w)
if not x then q.push(self.Name,"设置失败："..tostring(y),"error")return end
if y then return end
end
self.Config[u]=w
o.keep(self,u,w)
if self.def.onConfig and(self.Enabled or self.def.alwaysOnConfig)then
local x,y=pcall(self.def.onConfig,self,u,w)
if not x then q.push(self.Name,"设置应用失败："..tostring(y),"error")end
end
end
function t:Enable(u)
if self.Enabled then return true end
if self.busy then return false end
self.busy=true
local w,x=true,nil
if self.def.init and not self.inited then
w,x=pcall(self.def.init,self)
if w then self.inited=true end
end
if w and self.def.enable then w,x=pcall(self.def.enable,self)end
self.busy=false
if not w then
pcall(function()self.maid:Clean()end)
if self.def.disable then pcall(self.def.disable,self)end
self.Enabled=false
q.push(self.Name,"启用失败："..tostring(x),"error")
self:emit()
return false,x
end
self.Enabled=true
if not u and not self.def.quiet then q.push(self.Name,self.kind=="action"and"已执行"or"已开启","success")end
self:emit()
return true
end
function t:Disable(u)
if not self.Enabled then return true end
local w,x=true,nil
pcall(function()self.maid:Clean()end)
if self.def.disable then w,x=pcall(self.def.disable,self)end
self.Enabled=false
if not w then
q.push(self.Name,"关闭时出错："..tostring(x),"error")
elseif not u then
q.push(self.Name,"已关闭","info")
end
self:emit()
return w
end
function t:Toggle(u)
if u==nil then u=not self.Enabled end
if u then return self:Enable()else return self:Disable()end
end
function t:Destroy()
if self.Enabled then self:Disable(true)end
if self.def.destroy then pcall(self.def.destroy,self)end
pcall(function()self.maid:Clean()end)
for u,w in ipairs(r.list)do if w==self then table.remove(r.list,u)break end end
r.byId[self.id]=nil
self.destroyed=true
self:emit()
end
r.initDone,r.initBusy,r.initFail=false,false,{}
function r.initAll()
if r.initDone then return false,"已初始化，不会重复初始化"end
r.initBusy=true
local u,w,x=0,0,{}
for y,z in ipairs(r.list)do
if z.def.init and not z.inited then
local A,B=pcall(z.def.init,z)
if A then z.inited=true u+=1 else x[#x+1]=z.Name.."（"..tostring(B).."）"end
else
w+=1
end
end
r.initBusy,r.initDone,r.initFail=false,true,x
return true,{ok=u,plain=w,fail=x,total=#r.list}
end
function r.status()
if r.initBusy then return"初始化中","warn"end
if#r.initFail>0 then return"部分模块不可用","err"end
if r.initDone then return"已初始化","ok"end
return"未初始化","dim"
end
function r.disableAll(u)
local w=0
for x,y in ipairs(r.list)do
if y.Enabled and y.kind=="toggle"and not y.def.keep then
y:Disable(u)
w+=1
end
end
return w
end
function r.serialize()
local u={}
for w,x in ipairs(r.list)do
local y=next(x.Config)~=nil
if y or x.Enabled then
u[x.id]={enabled=x.Enabled and x.kind=="toggle"and not x.def.noRestore or false,config=deepcopy(x.Config)}
end
end
return u
end
function r.restoreEnabled()
local u=o.data.features or{}
for w,x in ipairs(r.list)do
local y=u[x.id]
if y and y.enabled==true and x.kind=="toggle"and not x.def.noRestore then x:Enable(true)end
end
end
function r.destroyAll()
for u=#r.list,1,-1 do
local w=r.list[u]
if w.Enabled and not w.def.keep then w:Disable(true)end
if w.def.destroy then pcall(w.def.destroy,w)end
pcall(function()w.maid:Clean()end)
end
r.list,r.byId,r.subs,r.regSubs={},{},{},{}
end
function r.byCategory()
local u,w={},{}
for x,y in ipairs(k.Categories)do u[y]={}w[#w+1]=y end
for x,y in ipairs(r.list)do
if not u[y.Category]then u[y.Category]={}w[#w+1]=y.Category end
table.insert(u[y.Category],y)
end
return u,w
end
local u={}
do
local w=60
local x,y=900,420
local z={
ParticleEmitter=true,Beam=true,Trail=true,Fire=true,Smoke=true,Sparkles=true,
Highlight=true,BillboardGui=true,SurfaceGui=true,Decal=true,Texture=true,
PointLight=true,SpotLight=true,SurfaceLight=true,
}
local A,B,C=nil,{},0
local D,E,F,G={},{},{},{}
local H,I={},{}
local J,K=0,0
local L,M
local function anchorOf(N)
if N:IsA("BillboardGui")or N:IsA("SurfaceGui")then
local O=N.Adornee
if O and(O:IsA("BasePart")or O:IsA("Attachment")or O:IsA("Model"))then return O end
elseif N:IsA("Highlight")then
local O=N.Adornee
if O then
if O:IsA("BasePart")or O:IsA("Attachment")then return O end
if O:IsA("Model")then return O.PrimaryPart or O:FindFirstChildWhichIsA("BasePart")or O end
end
elseif N:IsA("Decal")or N:IsA("Texture")then
local O=N.Parent
if O and O:IsA("BasePart")then return O end
end
local O=N.Parent
while O and O~=h do
if O:IsA("BasePart")or O:IsA("Attachment")then return O end
O=O.Parent
end
return nil
end
local function register(N)
if N:IsA("BasePart")then
if E[N]or N.ClassName=="Terrain"then return end
D[#D+1]=N
E[N]=#D
elseif z[N.ClassName]then
if G[N]or string.sub(N.Name,1,2)=="Wu"then return end
local O=anchorOf(N)
if not O then return end
F[#F+1]={c=N,a=O}
G[N]=#F
end
end
local function isWorldGui(N)
return N:IsA("BillboardGui")or N:IsA("SurfaceGui")or N:IsA("Highlight")
end
local function restorePart(N)
local O=H[N]
if O==nil then return end
H[N]=nil
pcall(function()N.LocalTransparencyModifier=O end)
end
local function restoreEffect(N)
local O=I[N]
if O==nil then return end
I[N]=nil
pcall(function()
if N:IsA("Decal")or N:IsA("Texture")then N.Transparency=O else N.Enabled=true end
end)
end
local function restoreEffects()
for N in pairs(I)do restoreEffect(N)end
end
local function unregister(N)
restorePart(N)
restoreEffect(N)
local O=E[N]
if O then
local P=D[#D]
D[O],E[P]=P,O
D[#D],E[N]=nil,nil
end
O=G[N]
if O then
local P=F[#F]
F[O],G[P.c]=P,O
F[#F],G[N]=nil,nil
end
end
local function frustum()
local N=h.CurrentCamera
if not N then return nil end
local O,P=N.CFrame,N.ViewportSize
local Q=math.tan(math.rad(N.FieldOfView)*0.5)*1.08
return{
pos=O.Position,look=O.LookVector,right=O.RightVector,up=O.UpVector,
tanV=Q,tanH=Q*P.X/math.max(P.Y,1),
maxDist=tonumber(A.dist)or math.huge,
}
end
local function shouldHide(N,O,P,Q,R,S)
local T,U,V=N-R.pos.X,O-R.pos.Y,P-R.pos.Z
local W=T*T+U*U+V*V
if S and A.frustum and W>w*w then
local X=T*R.look.X+U*R.look.Y+V*R.look.Z
if X<-Q-1 then return true end
if X>0 then
local Y=T*R.right.X+U*R.right.Y+V*R.right.Z
local Z=T*R.up.X+U*R.up.Y+V*R.up.Z
if math.abs(Y)>X*R.tanH+Q or math.abs(Z)>X*R.tanV+Q then return true end
end
end
local X=R.maxDist+Q
return W>X*X
end
local function processPart(N,O,P,Q)
if not N.Parent then return end
if N.Transparency>=0.99 then restorePart(N)return end
if(P and N:IsDescendantOf(P))or(Q and N:IsDescendantOf(Q))then return end
local R,S=H[N],N.LocalTransparencyModifier
if R==nil and S>0.01 then return end
local T=N.Position
if shouldHide(T.X,T.Y,T.Z,N.Size.Magnitude*0.5,O,false)then
if R==nil then H[N]=S end
N.LocalTransparencyModifier=1
elseif R~=nil then
restorePart(N)
end
end
local function effectPosRadius(N)
local O=N.a
if not O or not O.Parent then
O=anchorOf(N.c)
N.a=O
end
if not O or not O.Parent then return nil end
if O:IsA("BasePart")then
local P=O.Position
return P.X,P.Y,P.Z,O.Size.Magnitude*0.5+(N.c:IsA("Highlight")and 18 or 7),O
elseif O:IsA("Attachment")then
local P,Q=O.Parent,3
if P and P:IsA("BasePart")then Q=P.Size.Magnitude*0.5 end
local R=O.WorldPosition
return R.X,R.Y,R.Z,Q+9,P
elseif O:IsA("Model")then
local P=O:GetPivot().Position
return P.X,P.Y,P.Z,24,O
end
return nil
end
local function processEffect(N,O,P)
local Q=N.c
if not Q.Parent then return end
local R,S,T,U,V=effectPosRadius(N)
if not R then return end
if P and V and(V==P or V:IsDescendantOf(P))then return end
local W=I[Q]
if Q:IsA("Decal")or Q:IsA("Texture")then
local X=Q.Transparency
if W==nil and X>=0.99 then return end
if shouldHide(R,S,T,U,O,true)then
if W==nil then I[Q]=X end
Q.Transparency=1
elseif W~=nil then
restoreEffect(Q)
end
else
if W==nil and not Q.Enabled then return end
if shouldHide(R,S,T,U,O,true)then
if W==nil then I[Q]=true end
Q.Enabled=false
elseif W~=nil then
restoreEffect(Q)
end
end
end
local function frame()
local N=frustum()
if not N then return end
local O,P=g.Character,h.CurrentCamera
local Q=#D
for R=1,math.min(x,Q)do
J=J%Q+1
processPart(D[J],N,O,P)
end
Q=#F
if A.effects then
for R=1,math.min(y,Q)do
K=K%Q+1
processEffect(F[K],N,O)
end
end
end
local function userSettings()
local N
pcall(function()N=UserSettings():GetService("UserGameSettings")end)
return N
end
local function setQuality(N)
if N==(L~=nil)then return end
if N then
local O={}
pcall(function()O.level=settings().Rendering.QualityLevel end)
pcall(function()settings().Rendering.QualityLevel=Enum.QualityLevel.Level01 end)
pcall(function()O.saved=userSettings().SavedQualityLevel end)
pcall(function()userSettings().SavedQualityLevel=Enum.SavedQualitySetting.QualityLevel1 end)
pcall(function()O.shadows=f.GlobalShadows;f.GlobalShadows=false end)
L=O
else
local O=L
L=nil
if O.level~=nil then pcall(function()settings().Rendering.QualityLevel=O.level end)end
if O.saved~=nil then pcall(function()userSettings().SavedQualityLevel=O.saved end)end
if O.shadows~=nil then pcall(function()f.GlobalShadows=O.shadows end)end
end
end
local function setUncap(N)
if N==(M~=nil)then return end
if N then
local O={}
pcall(function()O.cap=getfpscap()end)
pcall(function()local P=settings().Rendering;O.vsync=P.VSync;P.VSync=false end)
pcall(function()local P=settings().Rendering;O.limit=P.FrameRateCap;P.FrameRateCap=240 end)
pcall(function()setfpscap(240)end)
pcall(function()setfflag("DFIntTaskSchedulerTargetFps","240")end)
M=O
else
local O=M
M=nil
if O.vsync~=nil then pcall(function()settings().Rendering.VSync=O.vsync end)end
if O.limit~=nil then pcall(function()settings().Rendering.FrameRateCap=O.limit end)end
local P=r.byId.fpscap
local Q=P and P.Enabled and P.Config.cap or O.cap or 60
pcall(function()setfpscap(Q)end)
pcall(function()setfflag("DFIntTaskSchedulerTargetFps",tostring(Q))end)
end
end
function u.sync()
if not A then return end
setQuality(A.quality==true)
setUncap(A.uncap==true)
if not A.effects then restoreEffects()end
end
function u.on(N)
if A then return end
A=N
C=C+1
local O=C
local P=(getgenv and getgenv())or _G
if type(P.__WU_PERF_PATCH)=="table"and P.__WU_PERF_PATCH.cleanup then pcall(P.__WU_PERF_PATCH.cleanup)end
local function added(Q)
task.defer(function()
if C==O and Q.Parent then pcall(register,Q)end
end)
end
local Q=g:FindFirstChildOfClass("PlayerGui")
B={
h.DescendantAdded:Connect(added),
h.DescendantRemoving:Connect(unregister),
b.Heartbeat:Connect(frame),
}
if Q then
table.insert(B,Q.DescendantAdded:Connect(function(R)if isWorldGui(R)then added(R)end end))
table.insert(B,Q.DescendantRemoving:Connect(unregister))
end
task.spawn(function()
local function scan(R,S)
for T,U in ipairs(R:GetDescendants())do
if C~=O then return end
if not S or S(U)then pcall(register,U)end
if T%1000==0 then task.wait()end
end
end
scan(h)
if Q then scan(Q,isWorldGui)end
end)
u.sync()
end
function u.off()
if not A then return end
C=C+1
for N,O in ipairs(B)do pcall(function()O:Disconnect()end)end
B={}
for N in pairs(H)do restorePart(N)end
restoreEffects()
setQuality(false)
setUncap(false)
D,E,F,G,J,K={},{},{},{},0,0
A=nil
end
end
local function onChar(w,x)
w.maid:Give(g.CharacterAdded:Connect(function(y)task.wait(0.15)pcall(x,y)end))
if charOf()then pcall(x,charOf())end
end
local function reg(w)return r.register(w)end
do
reg({
id="walkspeed",name="行走速度",category="基础功能",quick=true,
config={speed=50},
settings={{type="slider",key="speed",text="速度",min=16,max=250,step=1}},
enable=function(w)
w.orig=nil
local function apply()
local x=humOf()
if not x then return end
if w.orig==nil then w.orig=x.WalkSpeed end
if x.WalkSpeed~=w.Config.speed then x.WalkSpeed=w.Config.speed end
end
onChar(w,function(x)
w.orig=nil
apply()
local y=x:FindFirstChildOfClass("Humanoid")or x:WaitForChild("Humanoid",3)
if y then w.maid:Give(y:GetPropertyChangedSignal("WalkSpeed"):Connect(apply))end
end)
end,
disable=function(w)local x=humOf()if x and w.orig then x.WalkSpeed=w.orig end end,
onConfig=function(w)local x=humOf()if x then x.WalkSpeed=w.Config.speed end end,
})
reg({
id="jumppower",name="跳跃高度",category="基础功能",
config={power=100},
settings={{type="slider",key="power",text="跳跃力",min=50,max=300,step=1}},
enable=function(w)
local function apply()
local x=humOf()
if not x then return end
if w.orig==nil then w.orig={x.UseJumpPower,x.JumpPower}end
x.UseJumpPower=true
if x.JumpPower~=w.Config.power then x.JumpPower=w.Config.power end
end
w.orig=nil
onChar(w,function(x)
w.orig=nil
apply()
local y=x:FindFirstChildOfClass("Humanoid")or x:WaitForChild("Humanoid",3)
if y then w.maid:Give(y:GetPropertyChangedSignal("JumpPower"):Connect(apply))end
end)
end,
disable=function(w)
local x=humOf()
if x and w.orig then x.UseJumpPower=w.orig[1]x.JumpPower=w.orig[2]end
end,
onConfig=function(w)local x=humOf()if x then x.UseJumpPower=true x.JumpPower=w.Config.power end end,
})
reg({
id="gravity",name="重力",category="基础功能",
config={gravity=100},
settings={{type="slider",key="gravity",text="重力",min=0,max=500,step=1}},
enable=function(w)
w.orig=h.Gravity
h.Gravity=w.Config.gravity
w.maid:Give(h:GetPropertyChangedSignal("Gravity"):Connect(function()
if h.Gravity~=w.Config.gravity then h.Gravity=w.Config.gravity end
end))
end,
disable=function(w)if w.orig then h.Gravity=w.orig end end,
onConfig=function(w)h.Gravity=w.Config.gravity end,
})
reg({
id="fov",name="视野 FOV",category="基础功能",
config={fov=90},
settings={{type="slider",key="fov",text="FOV",min=30,max=120,step=1}},
enable=function(w)
local x=h.CurrentCamera
w.orig=x and x.FieldOfView
b:BindToRenderStep("WuScript_FOVLock",Enum.RenderPriority.Last.Value,function()
local y=h.CurrentCamera
if y and y.FieldOfView~=w.Config.fov then y.FieldOfView=w.Config.fov end
end)
end,
disable=function(w)
pcall(function()b:UnbindFromRenderStep("WuScript_FOVLock")end)
local x=h.CurrentCamera
if x and w.orig then x.FieldOfView=w.orig end
end,
})
reg({
id="zoom",name="最大缩放",category="基础功能",
config={zoom=500},
settings={{type="slider",key="zoom",text="距离",min=20,max=5000,step=10}},
enable=function(w)w.orig=g.CameraMaxZoomDistance g.CameraMaxZoomDistance=w.Config.zoom end,
disable=function(w)if w.orig then g.CameraMaxZoomDistance=w.orig end end,
onConfig=function(w)g.CameraMaxZoomDistance=w.Config.zoom end,
})
reg({
id="stretch",name="俄罗斯比例",category="基础功能",
config={y=0.67},
settings={{type="slider",key="y",text="纵向比例",min=0.4,max=1,step=0.01}},
enable=function(w)
b:BindToRenderStep("WuScript_Stretch",Enum.RenderPriority.Camera.Value+1,function()
local x=h.CurrentCamera
if x then x.CFrame=x.CFrame*CFrame.new(0,0,0,1,0,0,0,w.Config.y,0,0,0,1)end
end)
end,
disable=function()pcall(function()b:UnbindFromRenderStep("WuScript_Stretch")end)end,
})
reg({
id="resetprops",quiet=true,name="恢复默认属性",category="基础功能",kind="action",actionText="恢复",
enable=function()
local w=0
for x,y in ipairs({"walkspeed","jumppower","gravity","fov","zoom","stretch","physspeed","multispeed","highjump"})do
local z=r.byId[y]
if z and z.Enabled then z:Disable(true)w+=1 end
end
q.push("恢复默认属性",w>0 and("已还原 "..w.." 项")or"没有需要还原的项目","info",{silent=true})
end,
})
end
do
reg({
id="physspeed",name="物理加速",category="移动功能",
config={speed=100},
settings={{type="slider",key="speed",text="加速速度",min=16,max=520,step=1}},
enable=function(w)
w.maid:Give(b.Heartbeat:Connect(function()
local x,y=rootOf(),humOf()
if not x or not y or y.Health<=0 then return end
local z=y.MoveDirection
local A=x.AssemblyLinearVelocity
if z.Magnitude>0 then
x.AssemblyLinearVelocity=Vector3.new(z.X*w.Config.speed,A.Y,z.Z*w.Config.speed)
else
x.AssemblyLinearVelocity=Vector3.new(A.X*0.1,A.Y,A.Z*0.1)
end
end))
end,
})
reg({
id="multispeed",name="多模式速度",desc="展开选择各种 Roblox 速度实现方式",category="移动功能",quick=true,
config={
mode="WalkSpeed（属性改速）",
speed=60,
accel=50,
stepScale=1.0,
stopDamp=true,
autoGround=false,
},
settings={
{
type="choice",
key="mode",
text="速度类型",
options={
"WalkSpeed（属性改速）",
"CFrame（帧位移）",
"TranslateBy（模型平移）",
"AssemblyLinearVelocity（线速度）",
"LinearVelocity（物理约束）",
"VectorForce（持续推力）",
"ApplyImpulse（冲量推进）",
"AlignPosition（平滑对齐）",
"TweenService（补间位移）",
"BodyVelocity（兼容旧版）",
"Humanoid:Move（方向驱动）",
"VehicleSeat（载具加速）",
"Gravity+Jump（低重力连跳）",
"AnimSpeed（动作倍速）",
},
},
{type="slider",key="speed",text="目标速度",min=16,max=500,step=1},
{type="slider",key="accel",text="加速度 / 推力",min=10,max=200,step=5},
{type="slider",key="stepScale",text="步长倍率",min=0.2,max=3.0,step=0.1,suffix=" 倍"},
{type="toggle",key="stopDamp",text="松键急停",default=true},
{type="toggle",key="autoGround",text="仅地面生效",default=false},
{
type="button",
text="瞬时冲刺",
onClick=function(w)
local x,y=rootOf(),humOf()
if not x or not y or y.Health<=0 then
q.push("多模式速度","角色未就绪","warn")
return
end
local z=h.CurrentCamera
local A=y.MoveDirection
if A.Magnitude<0.05 and z then
local B=z.CFrame.LookVector
A=Vector3.new(B.X,0,B.Z)
end
if A.Magnitude<0.05 then A=x.CFrame.LookVector end
A=A.Unit
local B=math.max(40,w.Config.speed*1.4)
local C=pcall(function()
x:ApplyImpulse(A*(x.AssemblyMass*B))
end)
if not C then
pcall(function()
x.CFrame=x.CFrame+A*(6*(w.Config.stepScale or 1))
end)
end
end,
},
{
type="button",
text="检测当前兼容性",
onClick=function()
local w=rootOf()
local x={}
local function chk(y,z)
local A=pcall(z)
x[#x+1]=y..":"..(A and"✓"or"✗")
end
chk("LV",function()local y=Instance.new("LinearVelocity");y:Destroy()end)
chk("VF",function()local y=Instance.new("VectorForce");y:Destroy()end)
chk("AP",function()local y=Instance.new("AlignPosition");y:Destroy()end)
chk("BV",function()local y=Instance.new("BodyVelocity");y:Destroy()end)
chk("Imp",function()if not w then error("no root")end;w:ApplyImpulse(Vector3.zero)end)
chk("ALV",function()if not w then error("no root")end;local y=w.AssemblyLinearVelocity end)
chk("Tw",function()if not d then error("no tw")end end)
chk("VS",function()local y=Instance.new("VehicleSeat");y:Destroy()end)
q.push("速度兼容性",table.concat(x,"  "),"info",{duration=6})
end,
},
},
enable=function(w)
w._ms={
att=nil,
lv=nil,
vf=nil,
ap=nil,
bv=nil,
tween=nil,
origWS=nil,
origGrav=nil,
seat=nil,
origSeat=nil,
lastMode=nil,
warned={},
tweenT=0,
lastRoot=nil,
}
local x=w._ms
local function warnOnce(y,z)
if x.warned[y]then return end
x.warned[y]=true
q.push("多模式速度",z,"warn")
end
local function destroyInst(y)
local z=x[y]
if z then
pcall(function()z:Destroy()end)
x[y]=nil
end
end
local function cancelTween()
if x.tween then
pcall(function()x.tween:Cancel()end)
x.tween=nil
end
end
local function restoreProps()
local y=humOf()
if x.origWS~=nil and y then
pcall(function()y.WalkSpeed=x.origWS end)
x.origWS=nil
end
if x.origGrav~=nil then
pcall(function()h.Gravity=x.origGrav end)
x.origGrav=nil
end
if x.seat and x.origSeat then
pcall(function()
if x.seat.Parent then
x.seat.MaxSpeed=x.origSeat[1]
x.seat.Torque=x.origSeat[2]
end
end)
x.seat=nil
x.origSeat=nil
end
local z=y and y:FindFirstChildOfClass("Animator")
if z then
pcall(function()
for A,B in ipairs(z:GetPlayingAnimationTracks())do
if B:GetAttribute("WuOrigSpeed")~=nil then
B:AdjustSpeed(B:GetAttribute("WuOrigSpeed"))
B:SetAttribute("WuOrigSpeed",nil)
end
end
end)
end
end
local function cleanupMode(y)
cancelTween()
destroyInst("lv")
destroyInst("vf")
destroyInst("ap")
destroyInst("bv")
destroyInst("att")
if not y then restoreProps()end
end
local function ensureAtt(y)
if x.att and x.att.Parent==y then return x.att end
destroyInst("att")
local z,A=pcall(function()
return new("Attachment",{Name="WuMS_Att"},y)
end)
if z and A then
x.att=A
return A
end
return nil
end
w._msCleanup=cleanupMode
w.maid:Give(function()
cleanupMode(false)
end)
w.maid:Give(b.Heartbeat:Connect(function(y)
local z,A,B=charOf(),rootOf(),humOf()
if not z or not A or not B or B.Health<=0 then return end
local C=tostring(w.Config.mode or"WalkSpeed（属性改速）")
if x.lastRoot~=A then
cleanupMode(false)
x.lastRoot=A
end
if x.lastMode~=C then
cleanupMode(false)
x.lastMode=C
end
local D=clamp(tonumber(w.Config.speed)or 60,16,500)
local E=clamp(tonumber(w.Config.accel)or 50,10,200)
local F=clamp(tonumber(w.Config.stepScale)or 1.0,0.2,3.0)
local G=w.Config.stopDamp~=false
local H=B.MoveDirection
local I=H.Magnitude>0.05
local J=I and H.Unit or Vector3.zero
if w.Config.autoGround and B.FloorMaterial==Enum.Material.Air and not C:find("VehicleSeat")and not C:find("Gravity")and not C:find("AnimSpeed")then
return
end
if C:find("^WalkSpeed")then
if x.origWS==nil then x.origWS=B.WalkSpeed end
if B.WalkSpeed~=D then B.WalkSpeed=D end
elseif C:find("^CFrame")then
if I then
A.CFrame=A.CFrame+J*(D*y*F)
elseif G then
local K=A.AssemblyLinearVelocity
A.AssemblyLinearVelocity=Vector3.new(K.X*0.2,K.Y,K.Z*0.2)
end
elseif C:find("^TranslateBy")then
if I then
local K=pcall(function()
z:TranslateBy(J*(D*y*F))
end)
if not K then warnOnce("tb","当前环境不支持 TranslateBy")end
end
elseif C:find("^AssemblyLinearVelocity")then
local K=A.AssemblyLinearVelocity
if I then
A.AssemblyLinearVelocity=Vector3.new(J.X*D,K.Y,J.Z*D)
elseif G then
A.AssemblyLinearVelocity=Vector3.new(K.X*0.15,K.Y,K.Z*0.15)
end
elseif C:find("^LinearVelocity")then
local K=ensureAtt(A)
if not K then warnOnce("att","创建 Attachment 失败")return end
if not x.lv or x.lv.Parent~=A then
destroyInst("lv")
local L,M=pcall(function()
local L=Instance.new("LinearVelocity")
L.Name="WuMS_LV"
L.Attachment0=K
L.RelativeTo=Enum.ActuatorRelativeTo.World
pcall(function()
L.ForceLimitMode=Enum.ForceLimitMode.PerAxis
L.MaxAxesForce=Vector3.new(1e5*(E/50),0,1e5*(E/50))
end)
L.VectorVelocity=Vector3.zero
L.Parent=A
return L
end)
if L and M then x.lv=M else warnOnce("lv","当前环境不支持 LinearVelocity")return end
end
local L=math.max(5000,A.AssemblyMass*E*40)
pcall(function()
x.lv.MaxAxesForce=Vector3.new(L,0,L)
end)
if I then
x.lv.Enabled=true
x.lv.VectorVelocity=Vector3.new(J.X*D,0,J.Z*D)
else
x.lv.VectorVelocity=Vector3.zero
x.lv.Enabled=G
end
elseif C:find("^VectorForce")then
local K=ensureAtt(A)
if not K then warnOnce("att","创建 Attachment 失败")return end
if not x.vf or x.vf.Parent~=A then
destroyInst("vf")
local L,M=pcall(function()
local L=Instance.new("VectorForce")
L.Name="WuMS_VF"
L.Attachment0=K
L.RelativeTo=Enum.ActuatorRelativeTo.World
L.ApplyAtCenterOfMass=true
L.Force=Vector3.zero
L.Parent=A
return L
end)
if L and M then x.vf=M else warnOnce("vf","当前环境不支持 VectorForce")return end
end
local L=A.AssemblyLinearVelocity
local M=Vector3.new(L.X,0,L.Z)
if I and M.Magnitude<D then
local N=math.max(0,D-M.Magnitude)
x.vf.Force=J*(A.AssemblyMass*math.min(E*6,N*14))
elseif not I and G and M.Magnitude>1 then
x.vf.Force=-M.Unit*(A.AssemblyMass*E*4)
else
x.vf.Force=Vector3.zero
end
elseif C:find("^ApplyImpulse")then
local K=A.AssemblyLinearVelocity
local L=Vector3.new(K.X,0,K.Z)
if I then
local M=J*D
local N=M-L
local O=E*y*8
if N.Magnitude>O then N=N.Unit*O end
local P=pcall(function()
A:ApplyImpulse(N*A.AssemblyMass)
end)
if not P then warnOnce("imp","当前环境不支持 ApplyImpulse")end
elseif G and L.Magnitude>1 then
pcall(function()
A:ApplyImpulse((-L*0.4)*A.AssemblyMass)
end)
end
elseif C:find("^AlignPosition")then
local K=ensureAtt(A)
if not K then warnOnce("att","创建 Attachment 失败")return end
if not x.ap or x.ap.Parent~=A then
destroyInst("ap")
local L,M=pcall(function()
local L=Instance.new("AlignPosition")
L.Name="WuMS_AP"
L.Mode=Enum.PositionAlignmentMode.OneAttachment
L.Attachment0=K
L.ApplyAtCenterOfMass=true
L.MaxForce=1e6
L.Responsiveness=40
L.MaxVelocity=D
L.Parent=A
return L
end)
if L and M then x.ap=M else warnOnce("ap","当前环境不支持 AlignPosition")return end
end
x.ap.MaxVelocity=D
x.ap.Responsiveness=clamp(E,10,200)
if I then
x.ap.Enabled=true
x.ap.Position=A.Position+J*math.max(2,D*y*3*F)
else
x.ap.Enabled=false
end
elseif C:find("^TweenService")then
if I then
x.tweenT+=y
if x.tweenT>=0.06 then
x.tweenT=0
cancelTween()
local K=D*0.08*F
local L=A.CFrame+J*K
local M,N=pcall(function()
return d:Create(A,TweenInfo.new(0.08,Enum.EasingStyle.Linear),{CFrame=L})
end)
if M and N then
x.tween=N
N:Play()
else
warnOnce("tw","当前环境不支持 TweenService")
end
end
else
cancelTween()
end
elseif C:find("^BodyVelocity")then
if not x.bv or x.bv.Parent~=A then
destroyInst("bv")
local K,L=pcall(function()
local K=Instance.new("BodyVelocity")
K.Name="WuMS_BV"
K.MaxForce=Vector3.new(1e5,0,1e5)
K.P=5000
K.Velocity=Vector3.zero
K.Parent=A
return K
end)
if K and L then x.bv=L else warnOnce("bv","当前环境不支持 BodyVelocity")return end
end
local K=math.max(5000,A.AssemblyMass*E*40)
x.bv.MaxForce=Vector3.new(K,0,K)
if I then
x.bv.Velocity=Vector3.new(J.X*D,0,J.Z*D)
elseif G then
x.bv.Velocity=Vector3.zero
else
x.bv.MaxForce=Vector3.zero
end
elseif C:find("^Humanoid:Move")then
if x.origWS==nil then x.origWS=B.WalkSpeed end
if B.WalkSpeed~=D then B.WalkSpeed=D end
if I then
pcall(function()B:Move(J*F,false)end)
end
elseif C:find("^VehicleSeat")then
local K=B.SeatPart
if K and K:IsA("VehicleSeat")then
if x.seat~=K then
if x.seat and x.origSeat and x.seat.Parent then
pcall(function()
x.seat.MaxSpeed=x.origSeat[1]
x.seat.Torque=x.origSeat[2]
end)
end
x.seat=K
x.origSeat={K.MaxSpeed,K.Torque}
end
pcall(function()
K.MaxSpeed=D
K.Torque=math.max(x.origSeat[2]or 10,E)
end)
end
elseif C:find("^Gravity%+Jump")then
if x.origGrav==nil then x.origGrav=h.Gravity end
if x.origWS==nil then x.origWS=B.WalkSpeed end
local K=clamp(196.2/math.max(1,F*1.4),30,196.2)
if math.abs(h.Gravity-K)>0.5 then h.Gravity=K end
if B.WalkSpeed~=D then B.WalkSpeed=D end
elseif C:find("^AnimSpeed")then
local K=B:FindFirstChildOfClass("Animator")
if K then
local L=clamp(F*(D/16)*0.5,0.2,5.0)
pcall(function()
for M,N in ipairs(K:GetPlayingAnimationTracks())do
if N:GetAttribute("WuOrigSpeed")==nil then
N:SetAttribute("WuOrigSpeed",N.Speed)
end
N:AdjustSpeed(L)
end
end)
end
end
end))
end,
disable=function(w)
if w._msCleanup then w._msCleanup(false)end
end,
onConfig=function(w,x)
if x=="mode"and w._msCleanup then
w._msCleanup(false)
if w._ms then w._ms.warned={}end
end
end,
})
reg({
id="highjump",name="高跳",category="移动功能",
config={power=100},
settings={{type="slider",key="power",text="力度",min=50,max=500,step=1}},
enable=function(w)
local x
onChar(w,function(y)
if x then x:Disconnect()end
local z=y:FindFirstChildOfClass("Humanoid")or y:WaitForChild("Humanoid",3)
if not z then return end
x=z.Jumping:Connect(function(A)
if not A then return end
local B=y:FindFirstChild("HumanoidRootPart")
if B then B.AssemblyLinearVelocity=Vector3.new(B.AssemblyLinearVelocity.X,w.Config.power,B.AssemblyLinearVelocity.Z)end
end)
w.maid:Give(x)
end)
end,
})
reg({
id="infjump",name="无限跳",category="移动功能",quick=true,
enable=function(w)
w.maid:Give(c.JumpRequest:Connect(function()
local x=humOf()
if x then x:ChangeState(Enum.HumanoidStateType.Jumping)end
end))
end,
})
reg({
id="noclip",name="穿墙",category="移动功能",quick=true,
enable=function(w)
local x,y={},{}
local function collect(z)
x={}
for A,B in ipairs(z:GetDescendants())do if B:IsA("BasePart")then x[#x+1]=B end end
end
onChar(w,function(z)
collect(z)
w.maid:Give(z.DescendantAdded:Connect(function(A)if A:IsA("BasePart")then x[#x+1]=A end end))
end)
w.maid:Give(b.Stepped:Connect(function()
for z=#x,1,-1 do
local A=x[z]
if A.Parent then
if A.CanCollide then y[A]=true A.CanCollide=false end
else
table.remove(x,z)
end
end
end))
w._changed=y
end,
disable=function(w)
for x in pairs(w._changed or{})do pcall(function()x.CanCollide=true end)end
w._changed=nil
end,
})
reg({
id="fly",name="飞行",category="移动功能",quick=true,
config={speed=60},
settings={{type="slider",key="speed",text="飞行速度",min=10,max=200,step=5}},
enable=function(w)
w.maid:Give(b.Heartbeat:Connect(function()
local x,y,z=rootOf(),humOf(),h.CurrentCamera
if not x or not y or not z or y.Health<=0 then return end
y.PlatformStand=true
local A=y.MoveDirection
if A.Magnitude>0 then
local B=z.CFrame.LookVector
local C=Vector3.new(B.X,0,B.Z)
if C.Magnitude>0.01 then
A=A+Vector3.new(0,B.Y*math.max(A:Dot(C.Unit),0),0)
end
end
if y.Jump or c:IsKeyDown(Enum.KeyCode.Space)then A+=Vector3.new(0,1,0)end
if c:IsKeyDown(Enum.KeyCode.LeftControl)then A-=Vector3.new(0,1,0)end
x.AssemblyLinearVelocity=A.Magnitude>0 and A.Unit*w.Config.speed or Vector3.zero
end))
end,
disable=function()
local w,x=humOf(),rootOf()
if w then w.PlatformStand=false end
if x then x.AssemblyLinearVelocity=Vector3.zero end
end,
})
reg({
id="wallhop",name="巫墙跳",category="移动功能",
config={flick=0.45,angle=50,auto=false,downforce=false,dfmult=0.45},
settings={
{type="slider",key="flick",text="弹跳速度",min=0.1,max=0.8,step=0.05},
{type="slider",key="angle",text="弹跳角度",min=0,max=180,step=5,suffix="°"},
{type="toggle",key="auto",text="贴墙自动跳"},
{type="toggle",key="downforce",text="下压力"},
{type="slider",key="dfmult",text="下压力倍数",min=0,max=1,step=0.05},
},
enable=function(w)
local x=RaycastParams.new()
x.FilterType=Enum.RaycastFilterType.Exclude
local y=true
local function wall()
local z,A=charOf(),rootOf()
if not z or not A then return nil end
x.FilterDescendantsInstances={z}
local B,C=nil,3.5
for D=0,7 do
local E=(A.CFrame*CFrame.Angles(0,math.rad(D*45),0)).LookVector
local F=h:Raycast(A.Position,E*2.5,x)
if F and F.Instance and F.Distance<C then
local G=F.Instance:FindFirstAncestorOfClass("Model")
if not(G and G:FindFirstChildOfClass("Humanoid"))then C,B=F.Distance,F end
end
end
return B
end
local function hop(z)
if not y or not z then return end
local A,B,C=humOf(),rootOf(),h.CurrentCamera
if not A or not B or not C or A:GetState()==Enum.HumanoidStateType.Dead then return end
y=false
local D=z.Normal
local E=Vector3.new(D.X,0,D.Z)
E=E.Magnitude>0.1 and E.Unit or(-B.CFrame.LookVector*Vector3.new(1,0,1)).Unit
local F=Vector3.new(C.CFrame.LookVector.X,0,C.CFrame.LookVector.Z)
F=F.Magnitude>0.1 and F.Unit or E
local G=math.rad(w.Config.angle)
local H=math.acos(clamp(E:Dot(F),-1,1))
local I=-math.sign(E:Cross(F).Y)
local J=I~=0 and math.min(H,G)or 0
local K=CFrame.Angles(0,J*I,0)*E
B.CFrame=CFrame.lookAt(B.Position,B.Position+K)
task.delay(w.Config.flick*0.05,function()
if not w.Enabled then y=true return end
local L,M=humOf(),rootOf()
if L and L:GetState()~=Enum.HumanoidStateType.Dead then
L:ChangeState(Enum.HumanoidStateType.Jumping)
if w.Config.downforce and M then
task.defer(function()
local N=M.AssemblyLinearVelocity
if N.Y>0 then M.AssemblyLinearVelocity=Vector3.new(N.X,N.Y*w.Config.dfmult,N.Z)end
end)
end
end
end)
task.delay(0.15,function()y=true end)
end
w.maid:Give(c.JumpRequest:Connect(function()hop(wall())end))
local z=0
w.maid:Give(b.Heartbeat:Connect(function(A)
if not w.Config.auto then return end
z+=A
if z<0.05 then return end
z=0
hop(wall())
end))
end,
})
end
do
local function lightBackup(w,x)
w._bak={}
for y,z in ipairs(x)do w._bak[z]=f[z]end
end
local function lightRestore(w)
for x,y in pairs(w._bak or{})do pcall(function()f[x]=y end)end
w._bak=nil
end
reg({
id="fullbright",name="全亮",category="视觉",quick=true,
enable=function(w)
local x=r.byId.daytime
if x and x.Enabled then x:Disable(true)end
local y={"Brightness","ClockTime","FogEnd","GlobalShadows","OutdoorAmbient"}
lightBackup(w,y)
local function apply()
f.Brightness=2 f.ClockTime=14 f.FogEnd=100000
f.GlobalShadows=false f.OutdoorAmbient=Color3.fromRGB(128,128,128)
end
apply()
w.maid:Give(f.Changed:Connect(function(z)
if z=="Brightness"or z=="ClockTime"or z=="GlobalShadows"then apply()end
end))
end,
disable=lightRestore,
})
reg({
id="nofog",name="无雾",category="视觉",
enable=function(w)lightBackup(w,{"FogEnd"})f.FogEnd=1000000 end,
disable=lightRestore,
})
reg({
id="nightvision",name="夜视",category="视觉",
enable=function(w)lightBackup(w,{"Ambient"})f.Ambient=Color3.new(1,1,1)end,
disable=lightRestore,
})
reg({
id="cleareffects",quiet=true,name="清除画面特效",category="视觉",kind="action",actionText="清除",
enable=function()
local w=0
for x,y in ipairs(f:GetChildren())do
if string.sub(y.Name,1,2)~="Wu"and(y:IsA("BlurEffect")or y:IsA("BloomEffect")or y:IsA("ColorCorrectionEffect")or y:IsA("SunRaysEffect")or y:IsA("DepthOfFieldEffect"))then
y:Destroy()
w+=1
end
end
q.push("清除画面特效","已清除 "..w.." 个","info",{silent=true})
end,
})
reg({
id="fpscap",name="FPS 上限",category="视觉",
config={cap=60},
settings={{type="slider",key="cap",text="上限",min=30,max=240,step=5}},
init=function()if type(setfpscap)~="function"then error("执行器不支持 setfpscap")end end,
enable=function(w)setfpscap(w.Config.cap)end,
disable=function()if type(setfpscap)=="function"then setfpscap(60)end end,
onConfig=function(w)setfpscap(w.Config.cap)end,
})
reg({
id="fpsboost",name="帧率优化",category="视觉",quick=true,
config={frustum=true,effects=true,quality=true,uncap=true,dist="350"},
settings={
{type="toggle",key="frustum",text="特效/界面视野外裁剪"},
{type="toggle",key="effects",text="特效/动态UI降载"},
{type="toggle",key="quality",text="画质与阴影降低"},
{type="toggle",key="uncap",text="解除帧率上限/垂直同步"},
{type="choice",key="dist",text="渲染视距（格）",options={"120","200","350","500","800","1200","2000","无限"}},
},
enable=function(w)u.on(w.Config)end,
disable=function()u.off()end,
onConfig=function()u.sync()end,
})
local function hud(w,x,y)
local z=new("TextLabel",{
Name="WuHUD_"..w.id,BorderSizePixel=0,Size=UDim2.fromOffset(x,22),Position=UDim2.new(1,y,0,8),AnchorPoint=Vector2.new(1,0),
Font=k.FontBold,TextSize=k.UI.text,ZIndex=500,Text="",BackgroundColor3=Color3.fromRGB(20,22,28),
BackgroundTransparency=0.3,TextColor3=Color3.fromRGB(238,240,246),
},p.ensureRoot())
corner(z,3)
if m.ios then
z.BackgroundTransparency,z.TextTransparency=1,1
p.ease(z,{BackgroundTransparency=0.3,TextTransparency=0},0.3)
end
w.maid:Give(z)
return z
end
reg({
id="fpshud",name="帧率与 Ping 显示",category="视觉",
enable=function(w)
local x=hud(w,150,-8)
w.maid:Give(s.subscribe(function()
x.Text=string.format("FPS %.0f%s",s.fps,s.ping and string.format("  Ping %.0fms",s.ping)or"")
end))
end,
})
reg({
id="clock",name="显示时间",category="视觉",
enable=function(w)
local x=hud(w,90,-168)
w.maid:Give(task.spawn(function()
while x.Parent do
x.Text=os.date("%H:%M:%S")
task.wait(1)
end
end))
end,
})
end
do
reg({
id="antiafk",name="反挂机",category="自动化",quick=true,
enable=function(w)
local x=game:GetService("VirtualUser")
w.maid:Give(g.Idled:Connect(function()
pcall(function()x:CaptureController()x:ClickButton2(Vector2.new())end)
end))
end,
})
reg({
id="autointeract",name="自动互动",category="自动化",
config={range=40},
settings={{type="slider",key="range",text="范围",min=5,max=300,step=5,suffix=" 格"}},
init=function()if type(fireproximityprompt)~="function"then error("执行器不支持 fireproximityprompt")end end,
enable=function(w)
local x={}
for y,z in ipairs(h:GetDescendants())do if z:IsA("ProximityPrompt")then x[z]=true end end
w.maid:Give(h.DescendantAdded:Connect(function(y)if y:IsA("ProximityPrompt")then x[y]=true end end))
w.maid:Give(task.spawn(function()
while w.Enabled or w.busy do
local y=rootOf()
if y then
for z in pairs(x)do
if not z.Parent then
x[z]=nil
elseif z.Enabled then
local A=z.Parent
local B=A:IsA("BasePart")and A.Position or(A:IsA("Attachment")and A.WorldPosition)
if B and(B-y.Position).Magnitude<=w.Config.range then pcall(fireproximityprompt,z)end
end
end
end
task.wait(0.25)
end
end))
end,
})
reg({
id="fastinteract",name="快速互动",category="自动化",
enable=function(w)
local x=game:GetService("ProximityPromptService")
w.maid:Give(x.PromptButtonHoldBegan:Connect(function(y)y.HoldDuration=0 end))
end,
})
reg({
id="clicktp",name="点击传送工具",category="实用工具",
enable=function(w)
local x=g:GetMouse()
local function give()
local y=g:FindFirstChildOfClass("Backpack")
if not y or y:FindFirstChild("[巫] 传送工具")then return end
local z=new("Tool",{Name="[巫] 传送工具",RequiresHandle=false,CanBeDropped=false})
z.Activated:Connect(function()
local A=rootOf()
if A then A.CFrame=CFrame.new(x.Hit.Position+Vector3.new(0,3,0))end
end)
z.Parent=y
w.maid:Give(z)
end
give()
w.maid:Give(g.CharacterAdded:Connect(function()task.wait(0.5)give()end))
end,
})
reg({
id="joinleave",name="玩家进出提示",category="实用工具",
enable=function(w)
w.maid:Give(a.PlayerAdded:Connect(function(x)q.push("玩家进入",x.DisplayName.."（@"..x.Name.."）","info")end))
w.maid:Give(a.PlayerRemoving:Connect(function(x)q.push("玩家离开",x.DisplayName.."（@"..x.Name.."）","info")end))
end,
})
reg({
id="chat",name="发送聊天",category="实用工具",kind="action",actionText="发送",
config={text="你好",count=1},
settings={
{type="input",key="text",text="内容",placeholder="输入内容"},
{type="input",key="count",text="次数 1~20",placeholder="1"},
},
enable=function(w)
local x=tostring(w.Config.text or"")
if x==""then error("内容为空")end
local y=clamp(math.floor(tonumber(w.Config.count)or 1),1,20)
local function say()
local z=game:GetService("ReplicatedStorage"):FindFirstChild("DefaultChatSystemChatEvents")
local A=z and z:FindFirstChild("SayMessageRequest")
if A then A:FireServer(x,"All")return true end
local B=game:GetService("TextChatService")
local C=B:FindFirstChild("TextChannels")and B.TextChannels:FindFirstChild("RBXGeneral")
if not C then error("聊天频道不可用")end
C:SendAsync(x)
return true
end
say()
if y>1 then
task.spawn(function()
for z=2,y do
task.wait(1)
if not pcall(say)then break end
end
end)
end
end,
})
local w={names={}}
local function loadWatch()
w.names={}
local x=readf(k.Files.Watch)
if not x then return end
for y in string.gmatch(x,"[^\r\n]+")do
local z=string.lower(trim(y))
if z~=""and not table.find(w.names,z)then w.names[#w.names+1]=z end
end
end
local function saveWatch()return writef(k.Files.Watch,table.concat(w.names,"\n"))end
local function leave(x)
q.push("自动离开",x,"warn")
task.delay(0.3,function()pcall(function()game:Shutdown()end)end)
end
loadWatch()
reg({
id="watchplayers",name="指定玩家进入时离开",category="自动化",
config={name=""},
settings={
{type="input",key="name",text="添加玩家名",placeholder="输入后回车保存"},
{type="button",text="查看名单",onClick=function()
q.push("监控名单",#w.names>0 and table.concat(w.names,"、")or"名单为空","info")
end},
{type="button",text="清空名单",onClick=function()w.names={}saveWatch()q.push("监控名单","已清空","info")end},
},
onSet=function(x,y,z)
if y~="name"then return false end
local A=string.lower(trim(z))
if A==""then return true end
if table.find(w.names,A)then q.push("监控名单","已在名单中","warn")return true end
w.names[#w.names+1]=A
local B=saveWatch()
q.push("监控名单","已添加 "..A.."（共 "..#w.names.." 人）"..(B and""or"，但保存失败"),B and"success"or"warn")
return true
end,
enable=function(x)
if#w.names==0 then error("名单为空，请先在设置里添加玩家名")end
local function chk(y)
if y~=g and table.find(w.names,string.lower(y.Name))then leave(y.Name.." 在服务器中，正在离开")end
end
for y,z in ipairs(a:GetPlayers())do chk(z)end
x.maid:Give(a.PlayerAdded:Connect(chk))
end,
})
reg({
id="countleave",name="人数达标时离开",category="自动化",
config={limit=10},
settings={{type="slider",key="limit",text="人数上限",min=1,max=50,step=1}},
enable=function(x)
local function chk()
local y=#a:GetPlayers()
if y>=x.Config.limit then leave("当前人数 "..y.." ≥ "..x.Config.limit.."，正在离开")end
end
local y=#a:GetPlayers()
if y>=x.Config.limit then
p.Confirm("人数达标时离开","当前已有 "..y.." 人，达到上限 "..x.Config.limit.."。现在就离开吗？（取消则下次有人进来时离开）",
function()if x.Enabled then chk()end end,{yes="离开"})
end
x.maid:Give(a.PlayerAdded:Connect(function()task.wait(0.15)chk()end))
end,
})
end
do
local function copy(w,x)
local y=copyText(x)
q.push(w,y and("已复制："..x)or("执行器不支持剪贴板："..x),y and"success"or"warn",{silent=false})
end
reg({
id="srvinfo",quiet=true,name="服务器信息",category="服务器",kind="action",actionText="查看",
enable=function()
local w="未知"
pcall(function()w=identifyexecutor()or"未知"end)
q.push("服务器信息",string.format("用户名 %s ｜ 注入器 %s ｜ GameId %s ｜ PlaceId %s ｜ 人数 %d",g.Name,tostring(w),tostring(game.GameId),tostring(game.PlaceId),#a:GetPlayers()),"info")
end,
})
reg({id="copyjob",quiet=true,name="复制 JobId",category="服务器",kind="action",actionText="复制",enable=function()copy("JobId",tostring(game.JobId))end})
reg({id="copyplace",quiet=true,name="复制 PlaceId",category="服务器",kind="action",actionText="复制",enable=function()copy("PlaceId",tostring(game.PlaceId))end})
reg({
id="rejoin",quiet=true,name="重新加入服务器",category="服务器",kind="action",actionText="加入",
enable=function()
p.Confirm("重新加入","将重新加入当前服务器。",function()
local w,x=pcall(function()game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId,game.JobId,g)end)
if not w then q.push("重新加入",tostring(x),"error")end
end)
end,
})
reg({
id="leave",quiet=true,name="离开服务器",category="服务器",kind="action",actionText="离开",
enable=function()
p.Confirm("离开服务器","将直接关闭游戏。",function()pcall(function()game:Shutdown()end)end,{danger=true,yes="离开"})
end,
})
reg({
id="tpplace",name="传送到 PlaceId",category="服务器",kind="action",actionText="传送",
config={placeId=""},
settings={{type="input",key="placeId",text="PlaceId",placeholder="数字"}},
enable=function(w)
local x=tonumber((tostring(w.Config.placeId):gsub("%s+","")))
if not x or x<=0 then error("请先填写有效的 PlaceId")end
game:GetService("TeleportService"):Teleport(x,g)
end,
})
end
do
local function hudPill(w,x,y,z)
local A=new("TextLabel",{
Name="WuHUD_"..w.id,BorderSizePixel=0,Size=UDim2.fromOffset(x,22),Position=y,AnchorPoint=z or Vector2.new(0,0),
BackgroundColor3=j(20,22,28),BackgroundTransparency=0.3,TextColor3=j(238,240,246),
Font=k.FontBold,TextSize=k.UI.text,Text="",ZIndex=500,
},p.ensureRoot())
corner(A,6)
w.maid:Give(A)
return A
end
local function hudButton(w,x,y,z,A)
local B=new("TextButton",{
Name="WuHUD_"..w.id,BorderSizePixel=0,Size=UDim2.fromOffset(y,z),Position=A,
BackgroundColor3=j(20,22,28),BackgroundTransparency=0.3,TextColor3=j(238,240,246),
Font=k.FontBold,TextSize=14,Text=x,ZIndex=500,AutoButtonColor=true,
},p.ensureRoot())
corner(B,10)
new("UIStroke",{Color=Color3.new(1,1,1),Transparency=0.72,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},B)
w.maid:Give(B)
return B
end
local w={
["跳舞 1"]={R15=507771019,R6=182435998},
["跳舞 2"]={R15=507776043,R6=182436842},
["跳舞 3"]={R15=507777268,R6=182436935},
["挥手"]={R15=507770239,R6=128777973},
["指向"]={R15=507770453,R6=128853357},
["欢呼"]={R15=507770677,R6=129423030},
["大笑"]={R15=507770818,R6=129423131},
}
local function stopTrack(x)
local y=x.track
x.track=nil
if y then
pcall(function()y:Stop(0.2)end)
pcall(function()y:Destroy()end)
end
end
local function playEmote(x,y)
local z=y or charOf()
local A=z and(z:FindFirstChildOfClass("Humanoid")or z:WaitForChild("Humanoid",3))
if not A then error("角色还没加载好",0)end
local B
if x.Config.anim=="自定义"then
B=tonumber((tostring(x.Config.custom):match("%d+")))
if not B then error("请先填写自定义动画 ID",0)end
else
local C=w[x.Config.anim]or w["跳舞 1"]
B=(A.RigType==Enum.HumanoidRigType.R6)and C.R6 or C.R15
end
stopTrack(x)
local C=A:FindFirstChildOfClass("Animator")or A
local D=new("Animation",{AnimationId="rbxassetid://"..tostring(B)})
local E=C:LoadAnimation(D)
E.Priority=Enum.AnimationPriority.Action
E.Looped=true
E:Play(0.2)
E:AdjustSpeed(x.Config.speed)
x.track=E
end
reg({
id="emote",name="表情动作",category="趣味功能",desc="循环播放舞蹈或表情动作",
config={anim="跳舞 1",speed=1,custom=""},
settings={
{type="choice",key="anim",text="动作",options={"跳舞 1","跳舞 2","跳舞 3","挥手","指向","欢呼","大笑","自定义"}},
{type="slider",key="speed",text="播放速度",min=0.2,max=3,step=0.1,suffix=" 倍"},
{type="input",key="custom",text="自定义动画 ID",placeholder="数字"},
},
enable=function(x)
playEmote(x)
x.maid:Give(g.CharacterAdded:Connect(function(y)
task.wait(0.6)
if x.Enabled then pcall(playEmote,x,y)end
end))
end,
disable=stopTrack,
onConfig=function(x,y)
if y=="speed"then
if x.track then x.track:AdjustSpeed(x.Config.speed)end
else
playEmote(x)
end
end,
})
reg({
id="sit",quiet=true,name="坐下 / 起立",category="趣味功能",kind="action",actionText="切换",
enable=function()
local x=humOf()
if not x then error("角色还没加载好",0)end
x.Sit=not x.Sit
end,
})
local function rainbow()
local x={}
for y=0,6 do x[#x+1]=ColorSequenceKeypoint.new(y/6,Color3.fromHSV((y/6)%1,0.75,1))end
return ColorSequence.new(x)
end
reg({
id="trail",name="彩虹拖尾",category="趣味功能",desc="走动时身后带彩色尾迹（仅自己可见）",
config={life=0.8,width=2},
settings={
{type="slider",key="life",text="持续时间",min=0.2,max=3,step=0.1,suffix=" 秒"},
{type="slider",key="width",text="宽度",min=0.5,max=4,step=0.5},
},
enable=function(x)
local y={}
local function clear()
for z,A in ipairs(y)do pcall(function()A:Destroy()end)end
y={}
end
local function build()
clear()
local z=rootOf()
if not z then return end
local A=new("Attachment",{Name="WuTrailTop",Position=Vector3.new(0,x.Config.width/2,0)},z)
local B=new("Attachment",{Name="WuTrailBottom",Position=Vector3.new(0,-x.Config.width/2,0)},z)
local C=new("Trail",{
Name="WuTrail",Attachment0=A,Attachment1=B,Lifetime=x.Config.life,Color=rainbow(),
Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.1),NumberSequenceKeypoint.new(1,1)}),
LightEmission=0.6,FaceCamera=true,
},z)
y={C,A,B}
end
x.rebuild=build
x.maid:Give(clear)
onChar(x,function(z)
z:WaitForChild("HumanoidRootPart",3)
build()
end)
end,
disable=function(x)x.rebuild=nil end,
onConfig=function(x)if x.rebuild then x.rebuild()end end,
})
local x={
["蓝"]=j(80,160,255),["紫"]=j(170,110,255),["金"]=j(255,200,70),
["红"]=j(255,80,90),["绿"]=j(90,230,140),["白"]=j(255,255,255),
}
reg({
id="aura",name="角色光效",category="趣味功能",desc="给自己加描边和光晕（仅自己可见）",
config={color="彩虹",range=12},
settings={
{type="choice",key="color",text="颜色",options={"彩虹","蓝","紫","金","红","绿","白"}},
{type="slider",key="range",text="光照范围",min=4,max=40,step=1},
},
enable=function(y)
local z,A
local function clear()
if z then pcall(function()z:Destroy()end)z=nil end
if A then pcall(function()A:Destroy()end)A=nil end
end
local function paint()
local B=x[y.Config.color]or Color3.fromHSV((os.clock()*0.15)%1,0.7,1)
if z then z.Color=B z.Range=y.Config.range end
if A then A.OutlineColor=B end
end
local function build()
clear()
local B,C=charOf(),rootOf()
if not B or not C then return end
z=new("PointLight",{Name="WuAuraLight",Brightness=2},C)
A=new("Highlight",{Name="WuAuraOutline",Adornee=B,FillTransparency=1,OutlineTransparency=0.15,DepthMode=Enum.HighlightDepthMode.Occluded},B)
paint()
end
y.paint=paint
y.maid:Give(clear)
onChar(y,function(B)
B:WaitForChild("HumanoidRootPart",3)
build()
end)
local B=0
y.maid:Give(b.Heartbeat:Connect(function(C)
B+=C
if B<0.08 or y.Config.color~="彩虹"then return end
B=0
paint()
end))
end,
disable=function(y)y.paint=nil end,
onConfig=function(y)if y.paint then y.paint()end end,
})
local y={
["暖色"]={tint=j(255,226,196),sat=0.1,con=0.05,bri=0},
["冷色"]={tint=j(204,224,255),sat=0.05,con=0.05,bri=0},
["黑白"]={tint=j(255,255,255),sat=-1,con=0.1,bri=0},
["复古"]={tint=j(240,216,174),sat=-0.35,con=0.08,bri=0},
["电影"]={tint=j(224,236,236),sat=-0.15,con=0.2,bri=-0.02},
["鲜艳"]={tint=j(255,255,255),sat=0.45,con=0.1,bri=0},
}
reg({
id="filter",name="画面滤镜",category="趣味功能",desc="给画面换个色调（仅自己可见）",
config={style="暖色",strength=100},
settings={
{type="choice",key="style",text="风格",options={"暖色","冷色","黑白","复古","电影","鲜艳"}},
{type="slider",key="strength",text="强度",min=10,max=100,step=5,suffix="%"},
},
enable=function(z)
local A=new("ColorCorrectionEffect",{Name="WuFilter"},f)
z.maid:Give(A)
local function apply()
local B=y[z.Config.style]or y["暖色"]
local C=z.Config.strength/100
A.TintColor=Color3.new(1,1,1):Lerp(B.tint,C)
A.Saturation=B.sat*C
A.Contrast=B.con*C
A.Brightness=B.bri*C
end
z.apply=apply
apply()
end,
disable=function(z)z.apply=nil end,
onConfig=function(z)if z.apply then z.apply()end end,
})
reg({
id="daytime",name="时间调节",category="趣味功能",desc="锁定白天、黄昏或夜晚（仅自己可见）",
config={hour=17.5},
settings={{type="slider",key="hour",text="几点",min=0,max=23.5,step=0.5}},
enable=function(z)
local A=r.byId.fullbright
if A and A.Enabled then
A:Disable(true)
q.push("时间调节","已先关闭「全亮」，避免互相冲突","info")
end
z.orig=f.ClockTime
local function apply()
if math.abs((f.ClockTime or 0)-z.Config.hour)>0.01 then f.ClockTime=z.Config.hour end
end
apply()
z.maid:Give(b.Heartbeat:Connect(apply))
end,
disable=function(z)if z.orig then f.ClockTime=z.orig end end,
})
reg({
id="music",name="本地音乐",category="趣味功能",desc="按音频 ID 播放（仅自己能听到）",
config={id="",volume=0.5,loop=true},
settings={
{type="input",key="id",text="音频 ID",placeholder="数字"},
{type="slider",key="volume",text="音量",min=0,max=2,step=0.1},
{type="toggle",key="loop",text="循环播放"},
},
enable=function(z)
local A=tostring(z.Config.id):match("%d+")
if not A then error("请先在设置里填写音频 ID",0)end
local B=new("Sound",{Name="WuMusic",SoundId="rbxassetid://"..A,Volume=z.Config.volume,Looped=z.Config.loop},game:GetService("SoundService"))
z.snd=B
z.maid:Give(B)
z.maid:Give(B.Ended:Connect(function()if not z.Config.loop then z:Disable(true)end end))
B:Play()
z.maid:Give(task.delay(6,function()
if z.snd==B and not B.IsLoaded then q.push("本地音乐","这个音频加载不出来（可能是私有音频）","warn")end
end))
end,
disable=function(z)z.snd=nil end,
onConfig=function(z,A)
local B=z.snd
if not B then return end
if A=="volume"then
B.Volume=z.Config.volume
elseif A=="loop"then
B.Looped=z.Config.loop
elseif A=="id"then
local C=tostring(z.Config.id):match("%d+")
if not C then error("音频 ID 无效",0)end
B:Stop()
B.SoundId="rbxassetid://"..C
B:Play()
end
end,
})
reg({
id="keyhud",name="按键与点击显示",category="趣味功能",desc="屏幕左上显示方向键、跳跃和每秒点击数",
enable=function(z)
local A=new("Frame",{Name="WuHUD_keyhud",BackgroundTransparency=1,BorderSizePixel=0,Size=UDim2.fromOffset(100,110),Position=UDim2.new(0,10,0,64)},p.ensureRoot())
z.maid:Give(A)
local function cell(B,C,D,E,F)
local G=new("TextLabel",{
Text=B,Position=UDim2.fromOffset(C,D),Size=UDim2.fromOffset(E,F),BorderSizePixel=0,
BackgroundColor3=j(20,22,28),BackgroundTransparency=0.35,TextColor3=j(238,240,246),
Font=k.FontBold,TextSize=13,ZIndex=500,
},A)
corner(G,6)
return G
end
local B={
W=cell("W",34,0,32,32),A=cell("A",0,34,32,32),S=cell("S",34,34,32,32),D=cell("D",68,34,32,32),
J=cell("跳",0,68,100,18),
}
local C=cell("CPS 0",0,90,100,18)
local D={}
local function set(E,F)
if D[E]==F then return end
D[E]=F
B[E].BackgroundColor3=F and j(90,160,255)or j(20,22,28)
B[E].BackgroundTransparency=F and 0.05 or 0.35
end
local E,F={},0
z.maid:Give(c.InputBegan:Connect(function(G)
local H=G.UserInputType
if H==Enum.UserInputType.MouseButton1 or H==Enum.UserInputType.Touch then E[#E+1]=os.clock()end
end))
z.maid:Give(b.Heartbeat:Connect(function()
local G,H=humOf(),h.CurrentCamera
local I,J=0,0
if G and H then
local K,L,M=G.MoveDirection,H.CFrame.LookVector,H.CFrame.RightVector
local N=Vector3.new(L.X,0,L.Z)
local O=Vector3.new(M.X,0,M.Z)
if K and K.Magnitude>0.1 and N.Magnitude>0.01 and O.Magnitude>0.01 then
I=K:Dot(N.Unit)
J=K:Dot(O.Unit)
end
end
set("W",c:IsKeyDown(Enum.KeyCode.W)or I>0.38)
set("S",c:IsKeyDown(Enum.KeyCode.S)or I<-0.38)
set("D",c:IsKeyDown(Enum.KeyCode.D)or J>0.38)
set("A",c:IsKeyDown(Enum.KeyCode.A)or J<-0.38)
set("J",c:IsKeyDown(Enum.KeyCode.Space)or(G~=nil and G.Jump==true))
local K=os.clock()
while E[1]and K-E[1]>1 do table.remove(E,1)end
if F~=#E then
F=#E
C.Text="CPS "..F
end
end))
end,
})
reg({
id="shiftlock",name="手机 Shift Lock",category="移动功能",desc="跳跃键上方多一个按钮，点一下角色跟着镜头转",
config={offset=1.75},
settings={{type="slider",key="offset",text="镜头右移",min=0,max=3,step=0.25}},
enable=function(z)
local A=false
local B=hudButton(z,"锁定",52,40,UDim2.new(1,-96,1,-168))
local function release()
local C=humOf()
if C then C.AutoRotate=true C.CameraOffset=Vector3.new(0,0,0)end
end
z.maid:Give(B.Activated:Connect(function()
A=not A
B.Text=A and"解锁"or"锁定"
B.BackgroundColor3=A and j(90,160,255)or j(20,22,28)
if not A then release()end
end))
b:BindToRenderStep("WuScript_ShiftLock",Enum.RenderPriority.Camera.Value+2,function()
if not A then return end
local C,D,E=humOf(),rootOf(),h.CurrentCamera
if not C or not D or not E or C.Health<=0 or C.Sit then return end
C.AutoRotate=false
C.CameraOffset=Vector3.new(z.Config.offset,0,0)
local F=E.CFrame.LookVector
local G=Vector3.new(F.X,0,F.Z)
if G.Magnitude>0.05 then D.CFrame=CFrame.lookAt(D.Position,D.Position+G.Unit)end
end)
z.maid:Give(function()
pcall(function()b:UnbindFromRenderStep("WuScript_ShiftLock")end)
release()
end)
end,
})
reg({
id="antivoid",name="防虚空",category="移动功能",desc="掉出地图时拉回上一个落脚点",
config={drop=250},
settings={{type="slider",key="drop",text="下落多少格拉回",min=150,max=1000,step=25}},
enable=function(z)
local A,B,C=nil,nil,0
z.maid:Give(g.CharacterAdded:Connect(function()A,B=nil,nil end))
z.maid:Give(b.Heartbeat:Connect(function(D)
C+=D
if C<0.1 then return end
C=0
local E,F=rootOf(),humOf()
if not E or not F or F.Health<=0 then A,B=nil,nil return end
local G,H=E.Position,E.AssemblyLinearVelocity
if B and(G-B).Magnitude>120 and math.abs(H.Y)<150 then A=nil end
B=G
local I=r.byId.fly
if I and I.Enabled then A=nil return end
if F.FloorMaterial~=Enum.Material.Air and math.abs(H.Y)<2 then A=E.CFrame return end
if A and(G.Y<A.Position.Y-z.Config.drop or G.Y<(h.FallenPartsDestroyHeight or-500)+60)then
E.AssemblyLinearVelocity=Vector3.zero
E.CFrame=A+Vector3.new(0,4,0)
B=A.Position
q.push("防虚空","已拉回上一个落脚点","info")
end
end))
end,
})
reg({
id="coords",name="坐标与速度显示",category="实用工具",desc="屏幕顶部显示坐标和移动速度",
settings={{type="button",text="复制当前坐标",onClick=function()
local z=rootOf()
if not z then q.push("复制坐标","角色还没加载好","warn")return end
local A=string.format("%.0f, %.0f, %.0f",z.Position.X,z.Position.Y,z.Position.Z)
q.push("复制坐标",copyText(A)and("已复制："..A)or A,"success")
end}},
enable=function(z)
local A=hudPill(z,250,UDim2.new(0.5,0,0,8),Vector2.new(0.5,0))
local B=0.1
z.maid:Give(b.Heartbeat:Connect(function(C)
B+=C
if B<0.1 then return end
B=0
local D=rootOf()
if not D then A.Text="—"return end
local E,F=D.Position,D.AssemblyLinearVelocity
A.Text=string.format("X %.0f  Y %.0f  Z %.0f · %.0f 格/秒",E.X,E.Y,E.Z,Vector3.new(F.X,0,F.Z).Magnitude)
end))
end,
})
local z="WuScript_Waypoints.json"
local A
local function wpList()
if not A then
A={}
local B=readf(z)
if B then
local C,D=pcall(function()return e:JSONDecode(B)end)
if C and type(D)=="table"then A=D end
end
end
local B=tostring(game.PlaceId)
if type(A[B])~="table"then A[B]={}end
return A[B]
end
local function wpNames()
local B={}
for C,D in ipairs(wpList())do B[#B+1]=D.n end
return B
end
local function wpFind(B)
for C,D in ipairs(wpList())do
if D.n==B then return C,D end
end
return nil,nil
end
local function wpSave()
return(writef(z,e:JSONEncode(A or{})))
end
local function wpRefresh(B,C)
local D=B.dd and B.dd.pick
if not D then return end
pcall(function()
local E=wpNames()
if#E==0 then E={"（无）"}end
D:Refresh(E,true)
if C then D:Set(C,true)end
end)
end
reg({
id="waypoint",name="传送到路径点",category="实用工具",kind="action",actionText="传送",desc="按游戏分别保存常用位置",
config={name="",pick=""},
settings={
{type="input",key="name",text="名称",placeholder="留空自动编号"},
{type="button",text="保存当前位置",onClick=function(B)
local C=rootOf()
if not C then q.push("路径点","角色还没加载好","warn")return end
local D=wpList()
local E=trim(B.Config.name)
if E==""then
local F=#D+1
while wpFind("点 "..F)do F+=1 end
E="点 "..F
end
local F=C.Position
local G,H=wpFind(E)
if H then
H.x,H.y,H.z=F.X,F.Y,F.Z
else
D[#D+1]={n=E,x=F.X,y=F.Y,z=F.Z}
end
local I=wpSave()
wpRefresh(B,E)
B.Config.pick=E
q.push("路径点",(H and"已更新 "or"已保存 ")..E..(I and""or"（写入文件失败，重进会丢）"),I and"success"or"warn")
end},
{type="dropdown",key="pick",text="选择路径点",values=wpNames},
{type="button",text="删除选中",onClick=function(B)
local C,D=wpFind(B.Config.pick)
if not C then q.push("路径点","请先选择一个路径点","warn")return end
table.remove(wpList(),C)
wpSave()
B.Config.pick=""
wpRefresh(B)
q.push("路径点","已删除 "..D.n,"info")
end},
},
enable=function(B)
local C,D=wpFind(B.Config.pick)
D=D or wpList()[1]
if not D then error("还没有保存路径点",0)end
local E=rootOf()
if not E then error("角色还没加载好",0)end
E.AssemblyLinearVelocity=Vector3.zero
E.CFrame=CFrame.new(D.x,D.y+1,D.z)
end,
})
reg({
id="freecam",name="自由视角",category="实用工具",desc="镜头脱离角色自由飞行，适合截图录像",
config={speed=50},
settings={{type="slider",key="speed",text="移动速度",min=5,max=300,step=5}},
enable=function(B)
local C=h.CurrentCamera
if not C then error("没有摄像机",0)end
local D=rootOf()
local E,F=C.CameraType,(D~=nil and D.Anchored==true)
local G=C.CFrame.Position
local H=C.CFrame.LookVector
local I,J=math.atan2(-H.X,-H.Z),math.asin(clamp(H.Y,-1,1))
local K
pcall(function()
K=require(g:FindFirstChild("PlayerScripts"):FindFirstChild("PlayerModule")):GetControls()
end)
local L,M,N=false,false,nil
local O=hudButton(B,"▲",46,40,UDim2.new(1,-90,1,-216))
local P=hudButton(B,"▼",46,40,UDim2.new(1,-90,1,-122))
local function press(Q)return Q.UserInputType==Enum.UserInputType.Touch or Q.UserInputType==Enum.UserInputType.MouseButton1 end
B.maid:Give(O.InputBegan:Connect(function(Q)if press(Q)then L=true end end))
B.maid:Give(O.InputEnded:Connect(function(Q)if press(Q)then L=false end end))
B.maid:Give(P.InputBegan:Connect(function(Q)if press(Q)then M=true end end))
B.maid:Give(P.InputEnded:Connect(function(Q)if press(Q)then M=false end end))
local Q={}
B.maid:Give(c.InputBegan:Connect(function(R,S)
if R.UserInputType~=Enum.UserInputType.Touch then return end
local T=h.CurrentCamera
local U,V=T and T.ViewportSize,R.Position
if S or(U and V and V.X<U.X*0.4 and V.Y>U.Y*0.4)then Q[R]=true end
end))
B.maid:Give(c.InputEnded:Connect(function(R)Q[R]=nil end))
B.maid:Give(c.InputChanged:Connect(function(R,S)
if S or Q[R]then return end
local T,U=0,0
if R.UserInputType==Enum.UserInputType.Touch then
T,U=R.Delta.X,R.Delta.Y
elseif R.UserInputType==Enum.UserInputType.MouseMovement then
local V=R.Position
if N and c:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)then T,U=V.X-N.X,V.Y-N.Y end
N=V
end
I-=T*0.006
J=clamp(J-U*0.006,-1.45,1.45)
end))
local function moveInput()
if K then
local R,S=pcall(function()return K:GetMoveVector()end)
if R and S then return S end
end
local R=(c:IsKeyDown(Enum.KeyCode.D)and 1 or 0)-(c:IsKeyDown(Enum.KeyCode.A)and 1 or 0)
local S=(c:IsKeyDown(Enum.KeyCode.S)and 1 or 0)-(c:IsKeyDown(Enum.KeyCode.W)and 1 or 0)
if R==0 and S==0 then
local T=humOf()
local U=T and T.MoveDirection
if U and U.Magnitude>0.1 then
R=U:Dot(Vector3.new(math.cos(I),0,-math.sin(I)))
S=-U:Dot(Vector3.new(-math.sin(I),0,-math.cos(I)))
end
end
return Vector3.new(R,0,S)
end
if D then D.Anchored=true end
C.CameraType=Enum.CameraType.Scriptable
b:BindToRenderStep("WuScript_Freecam",Enum.RenderPriority.Camera.Value+3,function(R)
local S=h.CurrentCamera
if not S then return end
if S.CameraType~=Enum.CameraType.Scriptable then S.CameraType=Enum.CameraType.Scriptable end
local T=CFrame.fromEulerAnglesYXZ(J,I,0)
local U=T:VectorToWorldSpace(moveInput())
if L or c:IsKeyDown(Enum.KeyCode.E)then U+=Vector3.new(0,1,0)end
if M or c:IsKeyDown(Enum.KeyCode.Q)then U-=Vector3.new(0,1,0)end
G+=U*(B.Config.speed*math.min(R or 0.016,0.1))
S.CFrame=CFrame.new(G)*T
end)
B.maid:Give(g.CharacterAdded:Connect(function(R)
task.wait(0.3)
if not B.Enabled then return end
D=R:WaitForChild("HumanoidRootPart",3)
F=false
if D then D.Anchored=true end
end))
B.maid:Give(function()
pcall(function()b:UnbindFromRenderStep("WuScript_Freecam")end)
if D and D.Parent then D.Anchored=F end
local R=h.CurrentCamera
if R then
R.CameraType=E
local S=humOf()
if S then R.CameraSubject=S end
end
end)
end,
})
reg({
id="cleanview",name="纯净画面",category="实用工具",desc="隐藏游戏界面方便截图录屏（右上角可退出）",
enable=function(B)
local C=g:FindFirstChildOfClass("PlayerGui")
local D={}
local function hide(E)
if not E:IsA("ScreenGui")then return end
if E.Name=="TouchGui"or string.sub(E.Name,1,2)=="Wu"then return end
if E.Enabled then
D[E]=true
E.Enabled=false
end
end
if C then
for E,F in ipairs(C:GetChildren())do pcall(hide,F)end
B.maid:Give(C.ChildAdded:Connect(function(E)
task.defer(function()if B.Enabled then pcall(hide,E)end end)
end))
end
local E,F=game:GetService("StarterGui"),{}
for G,H in ipairs({"PlayerList","Health","Backpack","Chat","EmotesMenu"})do
pcall(function()
local I=Enum.CoreGuiType[H]
if E:GetCoreGuiEnabled(I)then
F[I]=true
E:SetCoreGuiEnabled(I,false)
end
end)
end
local G=hudButton(B,"退出纯净画面",120,28,UDim2.new(1,-130,0,64))
G.BackgroundTransparency=0.55
B.maid:Give(G.Activated:Connect(function()B:Disable()end))
B.maid:Give(function()
for H in pairs(D)do pcall(function()H.Enabled=true end)end
for H in pairs(F)do pcall(function()E:SetCoreGuiEnabled(H,true)end)end
end)
end,
})
reg({
id="restremind",name="休息提醒",category="实用工具",desc="每隔一段时间提醒你歇一会",
config={minutes=30},
settings={{type="slider",key="minutes",text="间隔（分钟）",min=5,max=120,step=5}},
enable=function(B)
B.maid:Give(task.spawn(function()
local C,D=0,0
while true do
task.wait(5)
D+=5
if D>=B.Config.minutes*60 then
C+=D
D=0
q.push("休息提醒","已经玩了约 "..math.floor(C/60).." 分钟，起来活动一下吧","info")
end
end
end))
end,
})
local B=false
local function hop(C,D)
if B then return end
B=true
task.spawn(function()
local E,F=pcall(function()
local E="https://games.roblox.com/v1/games/"..tostring(game.PlaceId).."/servers/Public?sortOrder="
..(D and"Asc"or"Desc").."&excludeFullGames=true&limit=100"
local F=e:JSONDecode(game:HttpGet(E))
if type(F)~="table"or type(F.data)~="table"then error("拿不到服务器列表（可能请求太频繁）",0)end
local G={}
for H,I in ipairs(F.data)do
if I.id~=game.JobId and type(I.playing)=="number"and I.playing<(I.maxPlayers or math.huge)then G[#G+1]=I end
end
if#G==0 then error("没有找到其他可加入的服务器",0)end
local H
if D then
table.sort(G,function(I,J)return I.playing<J.playing end)
for I,J in ipairs(G)do
if J.playing>0 then H=J break end
end
H=H or G[1]
else
H=G[math.random(1,#G)]
end
q.push(C,"正在前往（"..H.playing.."/"..tostring(H.maxPlayers).." 人）","info")
game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId,H.id,g)
end)
B=false
if not E then q.push(C,"失败："..tostring(F),"error")end
end)
end
reg({
id="serverhop",quiet=true,name="换一个服务器",category="服务器",kind="action",actionText="切换",
enable=function()
p.Confirm("换一个服务器","将离开当前服务器，随机加入另一个。",function()hop("换一个服务器",false)end)
end,
})
reg({
id="serversmall",quiet=true,name="进入人少的服务器",category="服务器",kind="action",actionText="切换",
enable=function()
p.Confirm("进入人少的服务器","将离开当前服务器，加入人数最少的一个。",function()hop("进入人少的服务器",true)end)
end,
})
end
do
pcall(function()
getgenv().WuSilentAimEngineLoaded=false
do
local aa,ab=pcall(function()
_G.SilentAim=false
_G.FOV=150
_G.VisibleCheck=true
_G.TeamCheck=true
_G.TeamCheckForNPCs=false
_G.DeadCheck=true
_G.Prediction=0.165
_G.UpdateRate=0.01
_G.TargetMode="NPCs"
_G.AimPart="Head"
_G.ShowTarget=true
_G.HitChance=100
_G.BulletTP=false
_G.ShowTargetName=true
_G.ShowTargetType=true
_G.ShowTargetHP=true
_G.ShowTargetDistance=true
_G.ShowHitChance=true
_G.HighlightTarget=false
_G.HighlightNPCColor=Color3.fromRGB(255,50,50)
_G.HighlightPlayerColor=Color3.fromRGB(50,150,255)
_G.DebugNPCs=false
_G.AggressiveNPCDetection=false
_G.TargetPriority="Distance"
_G.StickyAim=true
_G.FOVColor=Color3.fromRGB(0,255,0)
_G.FriendCheck=true
_G.AdonisBypass=true
_G.EnableDistanceLimit=true
_G.MaxAimDistance=500
getgenv().ESP_Config={
Enabled=false,
ShowPlayers=true,
ShowNPCs=false,
TeamCheck=true,
DeadCheck=true,
MaxDistance=2500,
NameTextSize=14,
DistanceTextSize=12,
InventoryTextSize=10,
ItemTextSize=11,
HPBarWidth=60,
HPBarHeight=6,
BoxThickness=1,
Opacity=85,
ShowCorners=true,
ShowArrow=true,
Gradient=true,
ItemOffsetY=-98,
NameOffsetY=-80,
DistanceOffsetY=-64,
HPBarOffsetY=62,
InventoryOffsetY=98,
ShowBox=true,
ShowHighlight=true,
ShowLine=true,
ShowStick=true,
ShowName=true,
ShowDistance=true,
ShowHPBar=true,
ShowHPText=true,
ShowEquippedItem=true,
ShowInventory=false,
UseTeamColor=true,
EnemyColor=Color3.fromRGB(0,229,255),
AllyColor=Color3.fromRGB(80,255,80),
LineColor=Color3.fromRGB(255,255,0),
StickColor=Color3.fromRGB(255,255,255)
}
local function BypassAdonis()
if not _G.AdonisBypass then return end
local w=false
for x,y in pairs(game:GetDescendants())do
if y.Name=="Adonis"or y.Name=="AntiCheat"then
w=true
break
end
end
if not w then
local x={
"Adonis_Remote",
"Adonis_AntiCheat",
"Adonis_Check",
"Adonis_Validate",
"Adonis_Log",
"Adonis_Event"
}
for y,z in pairs(x)do
local A=game:GetService("ReplicatedStorage"):FindFirstChild(z)
if A then
w=true
break
end
end
end
if w then
print("[Universal Pro] Adonis Anti-Cheat detectado! Aplicando bypass...")
local function HijackToolCheck(x)
return function(y,...)
if string.find(tostring(y),"Tool")or string.find(tostring(y),"Weapon")then
return true
end
return x(y,...)
end
end
local function HijackVelocityCheck(x)
return function(y,...)
local z={...}
if z[1]and typeof(z[1])=="Vector3"then
if z[1].Magnitude>50 then
z[1]=z[1].Unit*50
end
end
return x(y,unpack(z))
end
end
for x,y in pairs(remotes)do
local z=game:GetService("ReplicatedStorage"):FindFirstChild(y)
if z and z:IsA("RemoteEvent")then
z.OnServerEvent:Connect(function(A,...)
return
end)
end
end
local x=getrawmetatable(game)
local y=x.__namecall
setreadonly(x,false)
x.__namecall=newcclosure(function(z,...)
local A=getnamecallmethod()
if A=="FireServer"or A=="InvokeServer"then
local B=string.lower(tostring(z))
if string.find(B,"adonis")or string.find(B,"anticheat")then
return nil
end
end
return y(z,...)
end)
setreadonly(x,true)
task.spawn(function()
while task.wait(0.5)do
pcall(function()
if getgenv and getgenv().Adonis then
getgenv().Adonis.Detected=false
end
local z=game:GetService("LogService")
local A=z:GetLogHistory()
for B,C in pairs(A)do
if string.find(C.message,"Universal Pro")or string.find(C.message,"Silent Aim")then
C.message=""
end
end
end)
end
end)
print("[Universal Pro] ✅ Bypass do Adonis aplicado com sucesso!")
end
end
task.spawn(function()
task.wait(2)
BypassAdonis()
end)
local w=game:GetService("Players")
local x=game:GetService("RunService")
local y=game:GetService("UserInputService")
local z=game:GetService("TweenService")
local A=game:GetService("HttpService")
local B=game:GetService("ReplicatedStorage")
local C=game:GetService("CollectionService")
local D=workspace.CurrentCamera
local E=w.LocalPlayer
local F=E:GetMouse()
local G=Drawing.new("Circle")
G.Color=_G.FOVColor
G.Thickness=2
G.Visible=false
G.Radius=_G.FOV
G.Transparency=0.7
G.Filled=false
local H=Drawing.new("Text")
H.Visible=false
H.Color=Color3.fromRGB(255,255,255)
H.Size=18
H.Font=2
H.Outline=true
H.OutlineColor=Color3.fromRGB(0,0,0)
H.Text=""
local I=nil
local J=nil
local K=nil
local L=nil
local M=false
local N={}
local O={}
local P=0
local Q=2
local R=nil
local S=nil
local T={}
local function IsDead(U)
if not U then return true end
local V=U:FindFirstChildOfClass("Humanoid")
if not V then return true end
if V.Health<=0 then return true end
if V:GetState()==Enum.HumanoidStateType.Dead then return true end
local W=U:FindFirstChild("BodyEffects")
if W and W:FindFirstChild("K.O")and W["K.O"].Value==true then return true end
local X=U:FindFirstChild("K.O")or U:FindFirstChild("KO")
if X and(X:IsA("BoolValue")or X:IsA("IntValue"))and(X.Value==true or X.Value>0)then return true end
return false
end
local function IsFriend(U)
if not U then return false end
if not E or not E:IsA("Player")then return false end
local V,W=pcall(function()
return E:IsFriendsWith(U.UserId)
end)
if V and W then
return true
end
local X,Y=pcall(function()
return E.FriendSystem:IsFriend(U)
end)
if X and Y then
return true
end
return false
end
local function CreateHighlight(U)
if not U or not U:IsA("Model")then return nil end
if I then I:Destroy();I=nil end
if J then J:Disconnect();J=nil end
local V=Instance.new("Highlight")
V.Name="SilentAimHighlight"
V.Adornee=U
V.FillColor=Color3.fromRGB(255,50,50)
V.FillTransparency=0.7
V.OutlineColor=Color3.fromRGB(255,255,255)
V.OutlineTransparency=0
V.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
V.Parent=game:GetService("CoreGui")
J=U.Destroying:Connect(function()
if V then V:Destroy();I=nil end
end)
return V
end
local function UpdateHighlight()
if not _G.HighlightTarget then
if I then I:Destroy();I=nil end
if J then J:Disconnect();J=nil end
return
end
if K then
if not I or I.Adornee~=K then I=CreateHighlight(K)end
if I then
local U=false
for V,W in pairs(O)do
if W.Model==K then U=true;break end
end
if U then I.FillColor=_G.HighlightPlayerColor
else I.FillColor=_G.HighlightNPCColor end
if _G.HitChance>=80 then
local V=math.sin(tick()*3)*0.2+0.8
I.FillTransparency=0.7+(0.2*(1-V))
else
I.FillTransparency=0.7
end
end
else
if I then I:Destroy();I=nil end
if J then J:Disconnect();J=nil end
end
end
local function CleanupUIOnly()
if G then G.Visible=false end
if H then H.Visible=false;H.Text=""end
if I then I:Destroy();I=nil end
if J then J:Disconnect();J=nil end
K=nil;L=nil;M=false;N={};O={}
end
local U={
"NPC","Npc","npc","Enemy","enemy","Enemies","enemies",
"Hostile","hostile","Bad","bad","BadGuy","badguy","Foe","foe","Opponent","opponent",
"Bot","bot","Bots","bots","Mob","mob","Mobs","mobs","Monster","monster","Monsters","monsters",
"Zombie","zombie","Zombies","zombies","Creature","creature","Animal","animal","Beast","beast",
"Villain","villain","Villian","villian","Boss","boss","MiniBoss","miniboss",
"Guard","guard","Guardian","guardian","Soldier","soldier","Warrior","warrior","Fighter","fighter",
"Target","target","Dummy","dummy","Dummies","dummies","Practice","practice","Training","training",
"Skeleton","skeleton","Orc","orc","Goblin","goblin","Troll","troll","Ogre","ogre",
"Demon","demon","Devil","devil","Ghost","ghost","Spirit","spirit","Vampire","vampire","Werewolf","werewolf",
"Dragon","dragon","Wyvern","wyvern","Gang","gang","Thug","thug","Bandit","bandit","Raider","raider",
"Pirate","pirate","Corsair","corsair","Agent","agent","Assassin","assassin",
"Mercenary","mercenary","Hunter","hunter","Robot","robot","Drone","drone",
"Android","android","Cyborg","cyborg","Automaton","automaton","Servant","servant","Minion","minion",
"Slave","slave","Pawn","pawn","AI","ai","A.I.","Char","char","Character","character",
"Model","model","Event","event","Special","special","Holiday","holiday","Seasonal","seasonal"
}
local function DebugNPCDetection(V,W)
if not _G.DebugNPCs then return end
print("[NPC DEBUG] Detectado:",V.Name,"| Razão:",W)
end
local function IsPlayer(V)
if not V or not V:IsA("Model")then return false end
if V==E.Character then return true end
local W=w:GetPlayerFromCharacter(V)
return W~=nil
end
local function IsNPC(V)
if not V or not V:IsA("Model")then return false end
if IsPlayer(V)then return false end
local W=V:FindFirstChildOfClass("Humanoid")
local X=V:FindFirstChild("Head")
local Y=V:FindFirstChild("HumanoidRootPart")
if not W or not X or not Y then return false end
if _G.AggressiveNPCDetection then
DebugNPCDetection(V,"Modo Agressivo - Estrutura de Humanoid")
return true
end
local Z=V.Name:lower()
for _,aa in pairs(U)do
if Z:find(aa:lower(),1,true)then DebugNPCDetection(V,"Tag no nome: "..aa);return true end
end
local aa={"NPCs","Enemies","Bots","Mobs","Targets","Enemy","Hostile","Monsters","Zombies","Creatures","Characters","Spawns","EnemySpawns","NPCSpawns","Bosses","Minions"}
for _,ab in pairs(aa)do
local ac=workspace:FindFirstChild(ab)
if ac and V:IsDescendantOf(ac)then DebugNPCDetection(V,"Na pasta: "..ab);return true end
end
local ab={"NPC","IsNPC","IsEnemy","Hostile","Enemy","IsBot","IsMob","IsMonster","Team","Faction"}
for ac,_ in pairs(ab)do
local ad=V:FindFirstChild(_)
if ad then
if ad:IsA("BoolValue")and(_=="NPC"or _=="IsNPC"or _=="IsEnemy"or _=="Hostile")and ad.Value==true then
DebugNPCDetection(V,"BoolValue: ".._.." = true");return true
elseif ad:IsA("StringValue")then
local ae=ad.Value:lower()
if ae=="enemy"or ae=="hostile"or ae=="npc"or ae=="bot"or ae=="monster"or ae=="mob"then
DebugNPCDetection(V,"StringValue: ".._.." = "..ad.Value);return true
end
elseif ad:IsA("IntValue")and _=="Team"then
DebugNPCDetection(V,"Team Value: "..ad.Value);return true
end
end
end
local ac=false
for ad,ae in pairs(V:GetChildren())do
local _=ae.Name:lower()
if ae:IsA("Script")or ae:IsA("LocalScript")then
if _:find("ai")or _:find("behavior")or _:find("path")or _:find("attack")or _:find("patrol")or _:find("combat")then
ac=true;break
end
end
end
local ad=C:GetTags(V)
for ae,_ in pairs(ad)do
local af=_:lower()
for ag,ah in pairs(U)do
if af:find(ah:lower(),1,true)then DebugNPCDetection(V,"CollectionService Tag: ".._);return true end
end
end
local ae={"Attack","Damage","Aggro","Patrol","Spawn","Respawn","AI","BehaviorTree"}
for af,ag in pairs(ae)do
if V:FindFirstChild(ag)or V:FindFirstChild(ag.."Script")then ac=true;break end
end
if ac then DebugNPCDetection(V,"Comportamento de IA detectado");return true end
local af={"^npc_","^enemy_","^bot_","^mob_","_npc$","_enemy$","_bot$"}
for ag,ah in pairs(af)do
if string.match(Z,ah)then DebugNPCDetection(V,"Padrão no nome: "..ah);return true end
end
DebugNPCDetection(V,"Estrutura de humanoid não-player (Genérico)")
return true
end
local function FindNPCsInWorkspaceRecursive(aa)
local ab={}
for ac,ad in pairs(aa:GetChildren())do
if ad:IsA("Model")and IsNPC(ad)then table.insert(ab,ad)end
if not ad:IsA("BasePart")and not ad:IsA("Decal")and not ad:IsA("Texture")then
local ae=FindNPCsInWorkspaceRecursive(ad)
for af,ag in pairs(ae)do table.insert(ab,ag)end
end
end
return ab
end
local function IsEnemyPlayer(aa)
if not _G.TeamCheck then return true end
if not aa or not E.Team or not aa.Team then return true end
if _G.FriendCheck and IsFriend(aa)then
return false
end
return E.Team~=aa.Team
end
local function IsEnemyNPC(aa)
if not _G.TeamCheckForNPCs then return true end
local ab=aa:FindFirstChild("Team")
if ab and ab:IsA("StringValue")then
local ac=ab.Value
local ad=E.Team and E.Team.Name or""
if ac and ad and ac~=ad then return true end
end
local ac=aa:FindFirstChild("IsEnemy")
if ac and ac:IsA("BoolValue")and ac.Value==true then return true end
return true
end
local function GetTargetPart(aa)
if _G.AimPart=="Head"then return aa:FindFirstChild("Head")
elseif _G.AimPart=="Torso"then return aa:FindFirstChild("UpperTorso")or aa:FindFirstChild("Torso")or aa:FindFirstChild("HumanoidRootPart")
elseif _G.AimPart=="Random"then
local ab={aa:FindFirstChild("Head"),aa:FindFirstChild("UpperTorso"),aa:FindFirstChild("Torso"),aa:FindFirstChild("HumanoidRootPart")}
for ac,ad in pairs(ab)do if ad then return ad end end
elseif _G.AimPart=="Both"then
local ab=aa:FindFirstChild("Head")
local ac=aa:FindFirstChild("UpperTorso")or aa:FindFirstChild("Torso")or aa:FindFirstChild("HumanoidRootPart")
if ab and ac then return tick()%1>0.5 and ab or ac elseif ab then return ab elseif ac then return ac end
end
return aa:FindFirstChild("HumanoidRootPart")or aa:FindFirstChild("Head")
end
local function UpdateCaches()
local aa=tick()
if aa-P<Q then return end
P=aa
local ab={}
local ac={}
local ad={}
local ae=workspace:GetChildren()
for af,ag in pairs(ae)do
if ag:IsA("Model")and ag~=E.Character then table.insert(ad,ag)end
end
local af={"NPCs","Enemies","Bots","Mobs","Targets","Characters","Spawns","Monsters","Zombies","Enemy","Hostile","Bosses","Minions","Creatures"}
for ag,ah in pairs(af)do
local V=workspace:FindFirstChild(ah)
if V then
local W=FindNPCsInWorkspaceRecursive(V)
for X,Y in pairs(W)do table.insert(ad,Y)end
end
end
if _G.AggressiveNPCDetection then
local ag=0
local ah=workspace:GetDescendants()
for V,W in pairs(ah)do
if W:IsA("Model")and W~=E.Character then
table.insert(ad,W)
ag=ag+1
if ag%150==0 then task.wait()end
end
end
end
local ag=0
for ah,V in pairs(ad)do
ag=ag+1
if ag%200==0 then task.wait()end
local W=V:FindFirstChild("HumanoidRootPart")
local X=V:FindFirstChildOfClass("Humanoid")
if W and X then
if not(_G.DeadCheck and IsDead(V))then
if IsPlayer(V)then
ac[V]={Model=V,HRP=W,Humanoid=X,Player=w:GetPlayerFromCharacter(V),IsNPC=false}
elseif IsNPC(V)then
ab[V]={Model=V,HRP=W,Humanoid=X,IsNPC=true}
end
end
end
end
for ah,V in pairs(w:GetPlayers())do
if V~=E and V.Character then
local W=V.Character
local X=W:FindFirstChild("HumanoidRootPart")
local Y=W:FindFirstChildOfClass("Humanoid")
if X and Y then
if not(_G.DeadCheck and IsDead(W))then
ac[W]={Model=W,HRP=X,Humanoid=Y,Player=V,IsNPC=false}
end
end
end
end
N=ab
O=ac
end
local function ValidateCurrentTarget()
if not K or not L then return false end
local aa=K:FindFirstChildOfClass("Humanoid")
local ab=K:FindFirstChild("HumanoidRootPart")
if not aa or not ab then return false end
if _G.DeadCheck and IsDead(K)then return false end
if _G.EnableDistanceLimit and E.Character and E.Character:FindFirstChild("HumanoidRootPart")then
local ac=E.Character.HumanoidRootPart.Position
local ad=L.Position
local ae=(ad-ac).Magnitude
if ae>_G.MaxAimDistance then
return false
end
end
local ac=Vector2.new(D.ViewportSize.X/2,D.ViewportSize.Y/2)
local ad=L.Position
local ae,af=D:WorldToViewportPoint(ad)
if not af then return false end
local ag=Vector2.new(ae.X,ae.Y)
local ah=(ag-ac).Magnitude
if ah>_G.FOV then return false end
if _G.VisibleCheck then
local V=RaycastParams.new()
V.FilterDescendantsInstances={E.Character,D}
V.FilterType=Enum.RaycastFilterType.Blacklist
V.IgnoreWater=true
local W=D.CFrame.Position
local X=(ad-W).Unit*(ad-W).Magnitude
local Y=workspace:Raycast(W,X,V)
if Y then
local Z=Y.Instance
if not Z:IsDescendantOf(K)then return false end
end
end
return true
end
local function GetTarget()
if not E.Character then
M=false;L=nil;return nil
end
UpdateCaches()
if _G.StickyAim and K then
if ValidateCurrentTarget()then M=true;return K else K=nil;L=nil end
end
local aa=math.huge
local ab=nil
local ac=nil
local ad=Vector2.new(D.ViewportSize.X/2,D.ViewportSize.Y/2)
local ae=E.Character
local af=ae:FindFirstChild("HumanoidRootPart")
M=false;L=nil
if not af then return nil end
local function ProcessTarget(ag,ah)
local V=ag.HRP
local W=ag.Humanoid
if V and W then
if _G.DeadCheck and IsDead(ag.Model)then return end
if ah then if not IsEnemyPlayer(ag.Player)then return end else if not IsEnemyNPC(ag.Model)then return end end
if _G.EnableDistanceLimit then
local X=(V.Position-af.Position).Magnitude
if X>_G.MaxAimDistance then
return
end
end
local X=GetTargetPart(ag.Model)
if not X then X=V end
local Y=X.Position
if V.Velocity.Magnitude>1 and _G.Prediction>0 then Y=Y+(V.Velocity*_G.Prediction)end
local Z,_=D:WorldToViewportPoint(Y)
if _ then
local ai=Vector2.new(Z.X,Z.Y)
local aj=(ai-ad).Magnitude
if aj<=_G.FOV then
local ak=true
if _G.VisibleCheck then
local al=RaycastParams.new()
al.FilterDescendantsInstances={ae,D}
al.FilterType=Enum.RaycastFilterType.Blacklist
al.IgnoreWater=true
local am=D.CFrame.Position
local an=(Y-am).Unit*(Y-am).Magnitude
local ao=workspace:Raycast(am,an,al)
if ao then
local ap=ao.Instance
if not ap:IsDescendantOf(ag.Model)then ak=false end
end
end
M=true
if ak or not _G.VisibleCheck then
local al=0
if _G.TargetPriority=="Crosshair"then al=aj
elseif _G.TargetPriority=="Distance"then al=(Y-af.Position).Magnitude
elseif _G.TargetPriority=="LowestHP"then al=W.Health
else al=aj end
if al<aa then
aa=al
ab=X
ac=ag.Model
end
end
end
end
end
end
if _G.TargetMode=="NPCs"or _G.TargetMode=="Both"then for ag,ah in pairs(N)do ProcessTarget(ah,false)end end
if _G.TargetMode=="Players"or _G.TargetMode=="Both"then for ag,ah in pairs(O)do ProcessTarget(ah,true)end end
L=ab
return ac
end
local function ShouldHit()
if _G.HitChance>=100 then return true end
if _G.HitChance<=0 then return false end
local aa=math.random(1,100)
return aa<=_G.HitChance
end
local function CalculateHitChanceDisplay()
if not K or not L then return 0 end
local aa=_G.HitChance
local ab=1.0
local ac=1.0
if E.Character and E.Character:FindFirstChild("HumanoidRootPart")then
local ad=E.Character.HumanoidRootPart.Position
local ae=L.Position
local af=(ae-ad).Magnitude
if af<50 then ab=1.1 elseif af>200 then ab=0.8 end
end
if _G.FOV<100 then ac=1.15 elseif _G.FOV>250 then ac=0.9 end
local ad=aa*ab*ac
local ae=math.random(-5,5)
return math.floor(math.clamp(ad+ae,1,100))
end
local function UpdateTargetInfo()
if not _G.ShowTarget or not H or not _G.SilentAim then
H.Visible=false;H.Text="";return
end
local aa=_G.ShowHitChance and _G.HitChance>0
if K and L then
local ab,ac=D:WorldToViewportPoint(L.Position)
if ac then
H.Visible=true
H.Position=Vector2.new(ab.X,ab.Y+20)
local ad={}
if _G.ShowTargetName then
local ae=K.Name
local af="NPC"
for ag,ah in pairs(O)do
if ah.Model==K then af="Player";ae=ah.Player.Name;break end
end
if _G.ShowTargetType then table.insert(ad,string.format("[%s] %s",af,ae))
else table.insert(ad,ae)end
end
if _G.ShowTargetHP then
local ae=K:FindFirstChildOfClass("Humanoid")
if ae then table.insert(ad,string.format("HP: %.0f/%.0f",ae.Health,ae.MaxHealth))end
end
if _G.ShowTargetDistance and E.Character and E.Character:FindFirstChild("HumanoidRootPart")then
local ae=E.Character.HumanoidRootPart.Position
local af=string.format("%.1f",(L.Position-ae).Magnitude)
table.insert(ad,string.format("Dist: %s studs",af))
end
if aa then table.insert(ad,string.format("Chance: %d%%",CalculateHitChanceDisplay()))end
if#ad>0 then H.Text=table.concat(ad,"\n")else H.Text="Alvo travado"end
else
H.Visible=false;H.Text=""
end
else
H.Visible=false;H.Text=""
end
end
do
local function __wuEspNew()
if getgenv and type(getgenv().__WU_ESP_CLEANUP)=="function"then pcall(getgenv().__WU_ESP_CLEANUP)end
if getgenv then
local aa=getgenv().__WU_CAL
if aa then pcall(function()aa:Destroy()end)getgenv().__WU_CAL=nil end
end
pcall(function()x:UnbindFromRenderStep("WuCal")end)
local aa=(tonumber((getgenv and getgenv().__WU_ESP_GEN)or 0)or 0)+1
if getgenv then getgenv().__WU_ESP_GEN=aa end
local function espAlive()return(not getgenv)or getgenv().__WU_ESP_GEN==aa end
local function espCfg()
local ab=getgenv and getgenv().ESP_Config
if type(ab)~="table"then ab={}end
return ab
end
local ab={updates=0,active=0,scenes=0,boxes=0,created=0,errs=0,err=nil}
if getgenv then getgenv().__WU_ESP_DEBUG=ab end
local function esv(ac,ad,ae)
if ac and ac[ad]~=ae then pcall(function()ac[ad]=ae end)end
end
local function evis(ac,ad)
if ac and ac.Visible~=ad then pcall(function()ac.Visible=ad end)end
end
local function u2(ac,ad)return UDim2.fromOffset(ac,ad)end
local function mkFrame(ac)
local ad=Instance.new("Frame")
ad.BorderSizePixel=0
ad.BackgroundTransparency=1
ad.Active=false
ad.Parent=ac
return ad
end
local function mkText(ac,ad)
local ae=Instance.new("TextLabel")
ae.BackgroundTransparency=1
ae.BorderSizePixel=0
ae.AnchorPoint=Vector2.new(0.5,0.5)
ae.Text=""
ae.RichText=false
ae.TextWrapped=false
ae.Font=ad or Enum.Font.GothamBold
ae.TextStrokeColor3=Color3.new(0,0,0)
ae.TextStrokeTransparency=0
ae.Visible=false
ae.Parent=ac
return ae
end
local function espTool(ac)
local ad=ac:FindFirstChildOfClass("Tool")
return ad and ad.Name or nil
end
local function espInvText(ac)
if not ac then return nil end
local ad={}
local ae=ac:FindFirstChild("Backpack")
if ae then
for af,ag in ipairs(ae:GetChildren())do
if ag:IsA("Tool")then ad[#ad+1]=ag.Name end
if#ad>=8 then break end
end
end
if#ad==0 then return nil end
return table.concat(ad,", ")
end
local function espTeamColor(ac)
if not ac then return nil end
local ad=ac.TeamColor
local ae=ad and ad.Color
if ae then return ae end
if ac.Team then return ac.Team.Color end
return nil
end
local function espIsAlly(ac)
if not ac or ac==E then return true end
if E.Team and ac.Team then return E.Team==ac.Team end
return false
end
local ac
do
local ad,ae=pcall(function()return gethui and gethui()end)
if ad and ae then ac=ae else ac=game:GetService("CoreGui")end
end
local ad=Instance.new("ScreenGui")
ad.Name="WuScript_ESP"
ad.IgnoreGuiInset=true
ad.ResetOnSpawn=false
ad.DisplayOrder=5
ad.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
ad.Parent=ac
pcall(function()if syn and syn.protect_gui then syn.protect_gui(ad)end end)
local function espMakeScene()
local ae={cur={x=0,y=0,w=0,h=0,a=0},corners={},objs={}}
local function reg(af)ae.objs[#ae.objs+1]=af return af end
ae.boxShadow=reg(mkFrame(ad))
local af=Instance.new("UIStroke")
af.Color=Color3.new(0,0,0)
af.Thickness=3
af.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
af.Parent=ae.boxShadow
ae.boxShadowStroke=af
ae.boxShadow.Visible=false
ae.box=reg(mkFrame(ad))
local ag=Instance.new("UIStroke")
ag.Color=Color3.new(1,1,1)
ag.Thickness=1
ag.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
ag.Parent=ae.box
ae.boxStroke=ag
ae.box.Visible=false
for ah=1,8 do
local ai=reg(mkFrame(ad))
ai.Visible=false
ae.corners[ah]=ai
end
ae.line=reg(mkFrame(ad));ae.line.AnchorPoint=Vector2.new(0.5,0.5);ae.line.Visible=false
ae.stick=reg(mkFrame(ad));ae.stick.Visible=false
ae.hpBack=reg(mkFrame(ad));ae.hpBack.BackgroundColor3=Color3.fromRGB(15,18,25);ae.hpBack.Visible=false
pcall(function()local ah=Instance.new("UICorner");ah.CornerRadius=UDim.new(0,2);ah.Parent=ae.hpBack end)
ae.hpFill=reg(mkFrame(ad));ae.hpFill.Visible=false
pcall(function()local ah=Instance.new("UICorner");ah.CornerRadius=UDim.new(0,2);ah.Parent=ae.hpFill end)
ae.name=reg(mkText(ad,Enum.Font.GothamBold))
ae.dist=reg(mkText(ad,Enum.Font.GothamMedium))
ae.tool=reg(mkText(ad,Enum.Font.GothamMedium))
ae.hpText=reg(mkText(ad,Enum.Font.GothamBold))
ae.inv=reg(mkText(ad,Enum.Font.GothamMedium))
ae.arrow=reg(mkText(ad,Enum.Font.GothamBold))
ae.arrow.Text="▲"
ae.arrow.Size=u2(22,22)
ae.arrow.TextSize=18
ae.arrow.Visible=false
local ah=Instance.new("Highlight")
ah.Name="WuEspHighlight"
ah.Enabled=false
ah.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
ah.FillColor=Color3.fromRGB(0,229,255)
ah.OutlineColor=Color3.new(1,1,1)
ah.FillTransparency=0.72
ah.OutlineTransparency=0.08
ah.Parent=workspace
ae.hl=ah
return ae
end
local function espDestroy(ae)
if not ae then return end
if ae.hl then pcall(function()ae.hl:Destroy()end)ae.hl=nil end
for af,ag in ipairs(ae.objs)do pcall(function()ag:Destroy()end)end
end
local function espHideBox(ae)
for af=1,8 do evis(ae.corners[af],false)end
evis(ae.box,false);evis(ae.boxShadow,false);evis(ae.line,false);evis(ae.stick,false)
evis(ae.hpBack,false);evis(ae.hpFill,false)
evis(ae.name,false);evis(ae.dist,false);evis(ae.tool,false);evis(ae.hpText,false);evis(ae.inv,false)
end
local function espHideAll(ae)
espHideBox(ae)
evis(ae.arrow,false)
if ae.hl then esv(ae.hl,"Enabled",false)end
ae.shown=false
ae.cur.a=0
end
local ae={}
local af={}
local ag={"HumanoidRootPart","RootPart","Root","Torso","UpperTorso","LowerTorso","Head"}
local ah={head=true,skull=true,face=true,jaw=true,hair=true,brow=true,cranium=true}
local ai={torso=true,body=true,chest=true,waist=true,hip=true,hips=true,pelvis=true,ribcage=true,spine=true,belly=true,stomach=true}
local aj={arm=true,arms=true,hand=true,hands=true,forearm=true,forearms=true,sleeve=true,sleeves=true,
leg=true,legs=true,foot=true,feet=true,thigh=true,thighs=true,calf=true,calves=true,shoulder=true,shoulders=true,
elbow=true,elbows=true,knee=true,knees=true,wrist=true,wrists=true,finger=true,fingers=true}
local ak={"monster","enemy","npc","boss","mob","creature","ghost","demon","zombie",
"stalker","crawler","teke","silbon","silbón","hachishakusa","whistler","banshee","revenant","mimic","predator"}
local function espNpcTokens(al)
local am=tostring(al or"")
am=am:gsub("(%l)(%u)","%1 %2"):gsub("(%a)(%d)","%1 %2"):gsub("(%d)(%a)","%1 %2")
local an={}
for ao in string.gmatch(am,"[A-Za-z0-9]+")do an[#an+1]=string.lower(ao)end
return an
end
local function espNpcSingular(al)
if#al>4 and al:sub(-1)=="s"then return al:sub(1,-2)end
if#al>4 and al:sub(-2)=="es"then return al:sub(1,-3)end
return al
end
local function espModelPart(al)
if not al then return nil end
if al:IsA("BasePart")then return al end
if al:IsA("Model")then
local am=al.PrimaryPart
if am and am:IsA("BasePart")then return am end
return al:FindFirstChildWhichIsA("BasePart",true)
end
return nil
end
local function espFindRootPart(al)
for am,an in ipairs(ag)do
local ao=espModelPart(al:FindFirstChild(an))
if ao then return ao end
end
local am=al.PrimaryPart
if am and am:IsA("BasePart")then return am end
for an,ao in ipairs(al:GetDescendants())do
if ao:IsA("BasePart")then return ao end
end
return nil
end
local function espLooksCustomRig(al)
local am=al.Parent
local an=false
local ao=0
while am and am~=workspace and am~=game and ao<10 do
if am:IsA("Model")then return false end
local ap=string.lower(tostring(am.Name or""))
if ap:find("npc",1,true)or ap:find("enem",1,true)or ap:find("monster",1,true)or ap:find("mob",1,true)
or ap:find("boss",1,true)or ap:find("creature",1,true)or ap:find("hostile",1,true)then
an=true
end
am=am.Parent
ao+=1
end
local ap={false,false,false}
local V=0
for W,X in ipairs(al:GetChildren())do
if X:IsA("BasePart")or X:IsA("Model")then
for Y,Z in ipairs(espNpcTokens(X.Name))do
local _=espNpcSingular(Z)
if ah[Z]or ah[_]then ap[1]=true V+=1
elseif ai[Z]or ai[_]then ap[2]=true V+=1
elseif aj[Z]or aj[_]then ap[3]=true V+=1 end
end
end
end
local W=0
for X,Y in ipairs(ap)do if Y then W+=1 end end
local X=W>=2 and V>=3
local Y=false
local Z=string.lower(tostring(al.Name or""))
for _,aq in ipairs(ak)do
if Z:find(aq,1,true)then Y=true break end
end
if not X and not Y then return false end
if not X and not an and al.Parent~=workspace then return false end
local aq,_,ar=pcall(function()return al:GetBoundingBox()end)
if not aq or not ar then return false end
local as=math.max(ar.X,ar.Y,ar.Z)
if as<1.2 or as>45 then return false end
local au=0
for av,aw in ipairs(al:GetDescendants())do
if aw:IsA("BasePart")then
au+=1
if au>=40 then break end
end
end
if X and au>=4 then return true end
if Y and au>=12 then return true end
return false
end
local al={state=true,stateid=true,aistate=true,anim=true,animation=true,ai=true,behavior=true,behaviour=true,
patrol=true,chase=true,attack=true,aggro=true,alert=true,target=true,mood=true,phase=true,stun=true,stunned=true,
maw=true,mouthopen=true,peek=true,peekcframe=true,travel=true,busy=true,roar=true,hostile=true,threat=true,
mode=true,action=true,moving=true,speed=true,pace=true}
local function espVisualSibling(am)
local an=am.Parent
if not an then return nil end
local ao=string.lower(tostring(am.Name or""))
if ao==""then return nil end
local ap={}
ap[ao.."visual"]=true
ap[ao.."_visual"]=true
ap[ao.."model"]=true
ap[ao.."rig"]=true
local aq=nil
for ar,as in ipairs(an:GetChildren())do
if as~=am and(as:IsA("Model")or as:IsA("Folder"))then
local au=string.lower(tostring(as.Name or""))
if ap[au]then return as end
if au:sub(1,#ao)==ao and(au:find("visual",1,true)or au:find("mesh",1,true)or au:find("rig",1,true))then
aq=as
end
end
end
return aq
end
local function espLooksAiRig(am)
local an=am.Parent
local ao=an==workspace
if not ao and an and an:IsA("Folder")then
local ap=string.lower(tostring(an.Name or""))
if ap:find("npc",1,true)or ap:find("enem",1,true)or ap:find("monster",1,true)or ap:find("mob",1,true)
or ap:find("boss",1,true)or ap:find("creature",1,true)or ap:find("ai",1,true)then
ao=true
end
end
if not ao then return false,nil end
local ap=0
for aq in pairs(am:GetAttributes())do
local ar=string.lower(tostring(aq))
if al[ar]or ar:find("state",1,true)or ar:find("anim",1,true)then ap+=1 end
end
if ap<2 then return false,nil end
local aq=0
for ar,as in ipairs(am:GetDescendants())do
if as:IsA("BasePart")then
aq+=1
if aq>8 then return false,nil end
elseif as:IsA("Humanoid")or as:IsA("AnimationController")then
return false,nil
end
end
if aq==0 then return false,nil end
local ar=espFindRootPart(am)
if not ar then return false,nil end
local as,au,av=pcall(function()return am:GetBoundingBox()end)
if not as or not av then return false,nil end
if math.max(av.X,av.Y,av.Z)>60 then return false,nil end
local aw=espVisualSibling(am)
local V=string.lower(tostring(ar.Name or""))
local W=(V=="root"or V=="rootpart"or V=="hitbox"or V=="body"or V=="core"
or V=="origin"or V=="center"or V=="humanoidrootpart"or V=="head"or V=="torso")
if not aw and not W then return false,nil end
return true,aw
end
local function espIsPlayerModel(am)
local an=am
local ao=0
while an and an~=workspace and ao<8 do
if an:IsA("Model")and w:GetPlayerFromCharacter(an)then return true end
if E and an==E.Character then return true end
an=an.Parent
ao=ao+1
end
return false
end
local function espNpcInfo(am)
if not am or not am:IsA("Model")or not am.Parent then return nil end
if am:IsA("Accessory")then return nil end
if espIsPlayerModel(am)then return nil end
local an=am.Parent
local ao=0
while an and an~=workspace and ao<12 do
if an:IsA("Model")then
if an:FindFirstChildOfClass("Humanoid")or an:FindFirstChildOfClass("AnimationController")then return nil end
end
an=an.Parent
ao=ao+1
end
local ap=am:FindFirstChildOfClass("Humanoid")
local aq=am:FindFirstChildOfClass("AnimationController")
local ar=false
pcall(function()
local as=game:GetService("CollectionService")
ar=as:HasTag(am,"NPC")or as:HasTag(am,"Enemy")or as:HasTag(am,"Monster")or as:HasTag(am,"Mob")or as:HasTag(am,"Boss")
end)
local as,au,av=false,false,nil
if not ap and not aq and not ar then
if espLooksCustomRig(am)then
as=true
else
local aw,V=espLooksAiRig(am)
if not aw then return nil end
as=true
au=true
av=V
end
end
local aw=espFindRootPart(am)
if not aw then return nil end
if ap then
local V=ap.Health
if V~=V then return nil end
local W,X=pcall(function()return ap:GetState()end)
if W and X==Enum.HumanoidStateType.Dead then return nil end
if V<=0 and(not W or X~=Enum.HumanoidStateType.Physics)then return nil end
elseif aq then
local V=0
for W,X in ipairs(am:GetDescendants())do
if X:IsA("BasePart")then
V=V+1
if V>=2 then break end
end
end
if V<2 and not ar then return nil end
end
local V=am:GetAttribute("DisplayName")or am:GetAttribute("Name")or am.Name
return{char=am,hum=ap,ac=aq,custom=as,aiRoot=au,aiVisual=av,root=aw,name=tostring(V),isNpc=true}
end
local function espUpdateScene(am,an,ao,ap,aq,ar)
local as,au=an.root,an.hum
if not as or not as.Parent then espHideAll(am)return end
local av=as.Position
local aw=(av-aq).Magnitude
local V=math.max(tonumber(ar.MaxDistance)or 2500,1)
if aw>V or(au and not au.Parent)or(ar.DeadCheck~=false and au and IsDead(an.char))then
espHideAll(am)
return
end
local W=an.plr and espIsAlly(an.plr)or false
if ar.TeamCheck and W then
espHideAll(am)
return
end
local X=ar.EnemyColor or Color3.fromRGB(0,229,255)
if W then
X=ar.AllyColor or Color3.fromRGB(80,255,80)
elseif ar.UseTeamColor and an.plr then
local Y=espTeamColor(an.plr)
if Y then X=Y end
end
local Y=math.clamp((tonumber(ar.Opacity)or 85)/100,0.2,1)
local Z=X
if ar.Gradient~=false then
Z=X:Lerp(Color3.fromRGB(167,139,250),math.clamp(aw/V,0,1))
end
local _=math.clamp((V-aw)/math.max(V*0.18,1),0,1)
local ax=am.hl
if ax then
local ay=ar.ShowHighlight~=false
if ax.Adornee~=an.char then pcall(function()ax.Adornee=an.char end)end
esv(ax,"Enabled",ay)
if ay then
esv(ax,"FillColor",Z)
esv(ax,"OutlineColor",Z:Lerp(Color3.new(1,1,1),0.18))
esv(ax,"FillTransparency",math.clamp(1-_*Y*0.38,0,1))
esv(ax,"OutlineTransparency",math.clamp(1-_*Y*0.96,0,1))
end
end
local ay=(ar.Gradient~=false)and Z or(ar.LineColor or Z)
local az=espModelPart(an.char:FindFirstChild("Head"))
local aA=(au and tonumber(au.HipHeight))or 2
local aB=az and(az.Position+Vector3.new(0,0.62,0))or(av+Vector3.new(0,2.3,0))
local aC=av-Vector3.new(0,math.max(2.6,aA+0.9),0)
local aD=ao:WorldToViewportPoint(aB)
local aE=ao:WorldToViewportPoint(aC)
local aF=aD.Z>0.1 and aE.Z>0.1
local aG,aH,aI,aJ,aK=0,0,0,0,0
if aF then
aH=math.min(aD.Y,aE.Y)
aI=math.max(aD.Y,aE.Y)
aJ=aI-aH
local aL=as.CFrame.RightVector
local aM=ao:WorldToViewportPoint(av-aL*1.05)
local aN=ao:WorldToViewportPoint(av+aL*1.05)
aK=math.abs(aN.X-aM.X)
if aK<aJ*0.3 then aK=aJ*0.5 end
if aK>aJ*1.3 then aK=aJ*1.1 end
aG=(aD.X+aE.X)*0.5
aF=aJ>5
end
if an.isNpc then
local aL,aM,aN=pcall(function()
local aL,aM=an.char:GetBoundingBox()
return aL,aM
end)
if aL and aM and aN and aN.X>0 and aN.Y>0 and aN.Z>0 then
local aO,aP,aQ=aN.X*0.5,aN.Y*0.5,aN.Z*0.5
local aR,aS,aT,aU=math.huge,math.huge,-math.huge,-math.huge
local aV=true
for aW,aX in ipairs({-1,1})do
for aY,aZ in ipairs({-1,1})do
for a_,a0 in ipairs({-1,1})do
local a1=aM*Vector3.new(aO*aX,aP*aZ,aQ*a0)
local a2=ao:WorldToViewportPoint(a1)
if a2.Z>0.1 then
if a2.X<aR then aR=a2.X end
if a2.X>aT then aT=a2.X end
if a2.Y<aS then aS=a2.Y end
if a2.Y>aU then aU=a2.Y end
else
aV=false
end
end
end
end
if aV and aT>aR and aU>aS then
local aW,aX=aT-aR,aU-aS
if aX>5 then
aG=(aR+aT)*0.5
aK=aW
aH,aI=aS,aU
aJ=aX
aF=true
end
end
end
end
if aF then
aF=(aG+aK/2>-40)and(aG-aK/2<ap.X+40)and(aH<ap.Y+40)and(aI>-40)
end
if aF then
local aL=am.cur
aL.x,aL.y,aL.w,aL.h=aG-aK/2,aH,aK,aJ
aL.a=_
am.shown=true
local aM=aL.a*Y
local aN,aO,aP,aQ=aL.x,aL.y,aL.w,aL.h
local aR,aS=aN+aP,aO+aQ
local aT=math.clamp(math.floor(tonumber(ar.BoxThickness)or 1),1,4)
local aU=ar.ShowBox~=false
evis(am.box,aU)
evis(am.boxShadow,aU)
if aU then
esv(am.box,"Position",u2(aN,aO))
esv(am.box,"Size",u2(aP,aQ))
esv(am.boxStroke,"Color",Z)
esv(am.boxStroke,"Thickness",aT)
esv(am.boxStroke,"Transparency",1-aM*0.5)
esv(am.boxShadow,"Position",u2(aN,aO))
esv(am.boxShadow,"Size",u2(aP,aQ))
esv(am.boxShadowStroke,"Thickness",aT+2)
esv(am.boxShadowStroke,"Transparency",1-aM*0.30)
end
local aV=math.clamp(math.min(aP,aQ)*0.26,6,18)
local aW=aT+1
local aX=ar.ShowCorners~=false
for aY=1,8 do
local aZ=am.corners[aY]
evis(aZ,aX)
if aX then
local a_,a0,a1,a2
if aY==1 then a_,a0,a1,a2=aN,aO,aV,aW
elseif aY==2 then a_,a0,a1,a2=aN,aO,aW,aV
elseif aY==3 then a_,a0,a1,a2=aR-aV,aO,aV,aW
elseif aY==4 then a_,a0,a1,a2=aR-aW,aO,aW,aV
elseif aY==5 then a_,a0,a1,a2=aN,aS-aW,aV,aW
elseif aY==6 then a_,a0,a1,a2=aN,aS-aV,aW,aV
elseif aY==7 then a_,a0,a1,a2=aR-aV,aS-aW,aV,aW
else a_,a0,a1,a2=aR-aW,aS-aV,aW,aV end
esv(aZ,"Position",u2(a_,a0))
esv(aZ,"Size",u2(a1,a2))
esv(aZ,"BackgroundColor3",Z)
esv(aZ,"BackgroundTransparency",1-aM*0.96)
end
end
local aY=ar.ShowStick~=false
evis(am.stick,aY)
if aY then
esv(am.stick,"Position",u2(aN+aP/2,aO))
esv(am.stick,"Size",u2(1,aQ))
esv(am.stick,"BackgroundColor3",ar.StickColor or Color3.new(1,1,1))
esv(am.stick,"BackgroundTransparency",1-aM*0.42)
end
local aZ=ar.ShowLine~=false
evis(am.line,aZ)
if aZ then
local a_,a0=ap.X/2,ap.Y
local a1,a2=aN+aP/2,aS
local a3,a4=a1-a_,a2-a0
local a5=math.sqrt(a3*a3+a4*a4)
local a6=(a5>0.01)and math.deg(math.atan2(a4,a3))or 0
esv(am.line,"Position",u2((a_+a1)/2,(a0+a2)/2))
esv(am.line,"Size",u2(a5,1))
esv(am.line,"Rotation",a6)
esv(am.line,"BackgroundColor3",ay)
esv(am.line,"BackgroundTransparency",1-aM*0.35)
end
local a_,a0=1,nil
if au then
local a1,a2=au.Health,au.MaxHealth
if a1==math.huge then
a_=1
a0="∞"
elseif a2==math.huge then
a_=(a1>0)and 1 or 0
else
a_=math.clamp(a1/math.max(a2,1),0,1)
end
if not a0 then a0=tostring(math.max(0,math.floor(a1+0.5)))end
end
local a1=Color3.fromHSV(0.33*a_,0.78,1)
local a2=ar.ShowHPBar~=false and au~=nil
evis(am.hpBack,a2);evis(am.hpFill,a2)
if a2 then
local a3=aN-8
esv(am.hpBack,"Position",u2(a3,aO))
esv(am.hpBack,"Size",u2(4,aQ))
esv(am.hpBack,"BackgroundTransparency",1-aM*0.55)
local a4=math.max(aQ*a_,1)
esv(am.hpFill,"Position",u2(a3,aO+aQ-a4))
esv(am.hpFill,"Size",u2(4,a4))
esv(am.hpFill,"BackgroundColor3",a1)
esv(am.hpFill,"BackgroundTransparency",1-aM)
end
local a3=math.clamp(math.floor(tonumber(ar.NameTextSize)or 14),10,26)
local a4=math.clamp(math.floor(tonumber(ar.DistanceTextSize)or 12),10,24)
local a5=math.clamp(math.floor(tonumber(ar.ItemTextSize)or 11),10,22)
local a6=math.clamp(math.floor(tonumber(ar.InventoryTextSize)or 10),9,18)
local a7=ar.ShowHPText~=false and au~=nil
evis(am.hpText,a7)
if a7 then
esv(am.hpText,"Position",u2(aN-8,aO-11))
esv(am.hpText,"Size",u2(48,14))
esv(am.hpText,"TextSize",10)
esv(am.hpText,"Text",a0 or"")
esv(am.hpText,"TextColor3",a1)
esv(am.hpText,"TextTransparency",1-aM)
esv(am.hpText,"TextStrokeTransparency",1-aM*0.85)
end
local a8=ar.ShowName~=false
evis(am.name,a8)
if a8 then
esv(am.name,"Position",u2(aN+aP/2,aO-6-a3/2))
esv(am.name,"Size",u2(260,a3+6))
esv(am.name,"TextSize",a3)
esv(am.name,"Text",an.name)
esv(am.name,"TextColor3",Color3.new(1,1,1):Lerp(Z,0.25))
esv(am.name,"TextTransparency",1-aM)
esv(am.name,"TextStrokeTransparency",1-aM*0.85)
end
local a9=(not an.isNpc)and ar.ShowEquippedItem~=false and espTool(an.char)or nil
local ba=(not an.isNpc)and ar.ShowInventory and espInvText(an.plr)or nil
local bb=ar.ShowDistance~=false
local bc=aS+5
local bd=bc+a4/2
if bb then bc=bc+a4+3 end
local be=bc+a5/2
if a9 then bc=bc+a5+2 end
local bf=bc+a6/2
evis(am.dist,bb)
if bb then
esv(am.dist,"Position",u2(aN+aP/2,bd))
esv(am.dist,"Size",u2(120,a4+4))
esv(am.dist,"TextSize",a4)
esv(am.dist,"Text",string.format("%dm",math.floor(aw+0.5)))
esv(am.dist,"TextColor3",Color3.fromRGB(220,226,240))
esv(am.dist,"TextTransparency",1-aM*0.92)
esv(am.dist,"TextStrokeTransparency",1-aM*0.8)
end
evis(am.tool,a9~=nil)
if a9 then
esv(am.tool,"Position",u2(aN+aP/2,be))
esv(am.tool,"Size",u2(220,a5+4))
esv(am.tool,"TextSize",a5)
esv(am.tool,"Text","["..a9.."]")
esv(am.tool,"TextColor3",Z)
esv(am.tool,"TextTransparency",1-aM*0.88)
esv(am.tool,"TextStrokeTransparency",1-aM*0.8)
end
evis(am.inv,ba~=nil)
if ba then
esv(am.inv,"Position",u2(aN+aP/2,bf))
esv(am.inv,"Size",u2(260,a6+4))
esv(am.inv,"TextSize",a6)
esv(am.inv,"Text",ba)
esv(am.inv,"TextColor3",Color3.fromRGB(200,200,255))
esv(am.inv,"TextTransparency",1-aM*0.88)
esv(am.inv,"TextStrokeTransparency",1-aM*0.8)
end
evis(am.arrow,false)
else
espHideBox(am)
local aL=ar.ShowArrow~=false
evis(am.arrow,aL)
if aL then
local aM=ao:WorldToViewportPoint(av)
local aN=Vector2.new(aM.X-ap.X/2,aM.Y-ap.Y/2)
if aM.Z<0 then aN=-aN end
if aN.Magnitude<0.001 then aN=Vector2.new(0,1)end
local aO=aN.Unit
local aP=(ap.X/2-28)/math.max(math.abs(aO.X),1e-4)
local aQ=(ap.Y/2-28)/math.max(math.abs(aO.Y),1e-4)
local aR=math.min(aP,aQ)
local aS,aT=ap.X/2+aO.X*aR,ap.Y/2+aO.Y*aR
esv(am.arrow,"Position",u2(aS,aT))
esv(am.arrow,"Rotation",math.deg(math.atan2(aO.Y,aO.X))+90)
esv(am.arrow,"TextColor3",Z)
esv(am.arrow,"TextTransparency",1-Y*0.9)
esv(am.arrow,"TextStrokeTransparency",1-Y*0.45)
end
end
end
local am=false
local function espStop()
if am then return end
am=true
pcall(function()x:UnbindFromRenderStep("WuScript_ESP_Engine")end)
for an,ao in pairs(ae)do espDestroy(ao)end
ae={}
pcall(function()ad:Destroy()end)
end
x:BindToRenderStep("WuScript_ESP_Engine",Enum.RenderPriority.Camera.Value+2,function(an)
if not espAlive()then
espStop()
return
end
local ao=espCfg()
if not ao.Enabled then
if next(ae)then
for ap,aq in pairs(ae)do espDestroy(aq)end
ae={}
end
ab.scenes=0;ab.boxes=0
return
end
ab.updates=ab.updates+1
local ap=workspace.CurrentCamera
if not ap then return end
local aq=ap.ViewportSize
local ar=ap.CFrame.Position
local as={}
if ao.ShowPlayers~=false then
for au,av in ipairs(w:GetPlayers())do
if av~=E then
local aw=av.Character
if aw then
local ax=aw:FindFirstChildOfClass("Humanoid")
local ay=aw:FindFirstChild("HumanoidRootPart")
if ax and ay and(ao.DeadCheck==false or not IsDead(aw))then
as[aw]={char=aw,hum=ax,root=ay,name=av.DisplayName,plr=av,isNpc=false}
end
end
end
end
end
if ao.ShowNPCs then
for au,av in ipairs(af)do
local aw=av.char
if aw and aw.Parent and not espIsPlayerModel(aw)then
local ax=av.hum
if ax and not ax.Parent then ax=nil end
local ay=av.ac
if ay and not ay.Parent then ay=nil end
if not ax then ax=aw:FindFirstChildOfClass("Humanoid")end
if not ax and not ay then ay=aw:FindFirstChildOfClass("AnimationController")end
local az=av.root
if not az or not az.Parent then az=espFindRootPart(aw)end
av.hum,av.ac,av.root=ax,ay,az
if az and(ax or ay or av.custom)and(ao.DeadCheck==false or not ax or not IsDead(aw))then
local aA=aw:GetAttribute("DisplayName")or av.name or aw.Name
as[aw]={char=aw,hum=ax,root=az,name=tostring(aA),plr=nil,isNpc=true}
end
end
end
end
for au,av in pairs(ae)do
if not as[au]then
espDestroy(av)
ae[au]=nil
end
end
for au,av in pairs(as)do
local aw=ae[au]
if not aw then
local ax,ay=pcall(espMakeScene)
if ax and ay then aw=ay;ae[au]=aw;ab.created=ab.created+1 else ab.errs=ab.errs+1;ab.err='make:'..tostring(ay)end
end
if aw then
local ax,ay=pcall(espUpdateScene,aw,av,ap,aq,ar,ao)
if not ax then ab.errs=ab.errs+1;ab.err=tostring(ay);espHideAll(aw)end
end
end
local au,av,aw=0,0,0
for ax in pairs(as)do au=au+1 end
for ax,ay in pairs(ae)do
av=av+1
if ay.box and ay.box.Visible then aw=aw+1 end
end
ab.active=au;ab.scenes=av;ab.boxes=aw
end)
task.spawn(function()
local an=30
local ao,ap,aq,ar={},{},{},0
local function wanted()
local as=espCfg()
return espAlive()and as.Enabled and as.ShowNPCs
end
local function scan()
local as,au={},{}
local av=workspace:GetDescendants()
local aw=os.clock()
for ax,ay in ipairs(av)do
if os.clock()-aw>0.002 then
task.wait()
if not wanted()then return nil end
aw=os.clock()
end
if ay:IsA("Model")then
local az=aq[ay]
if az and az>os.clock()then
au[ay]=az
else
local aA,aB=pcall(espNpcInfo,ay)
if aA and aB then
as[#as+1]=aB
if#as>=120 then break end
else
au[ay]=os.clock()+6
end
end
end
end
aq=au
return as
end
local function nearest()
local as=workspace.CurrentCamera
if not as then return ao end
local au,av=as.CFrame.Position,tonumber(espCfg().MaxDistance)or 2500
local aw={}
for ax,ay in ipairs(ao)do
if ay.char.Parent then
local az=ay.root
if not(az and az.Parent)then
az=espFindRootPart(ay.char)
ay.root=az
end
local aA=az and(az.Position-au).Magnitude
if aA and aA<=av then
aw[#aw+1]={rec=ay,key=ap[ay.char]and aA*0.85 or aA}
end
end
end
table.sort(aw,function(ax,ay)return ax.key<ay.key end)
local ax,ay={},{}
for az=1,math.min(#aw,an)do
ax[az]=aw[az].rec
ay[ax[az].char]=true
end
ap=ay
return ax
end
while espAlive()do
if wanted()then
if os.clock()>=ar then
local as,au=pcall(scan)
if as and au then ao=au end
ar=os.clock()+3
end
if wanted()then pcall(function()af=nearest()end)end
task.wait(0.5)
else
ao,ap,aq,ar={},{},{},0
if#af>0 then af={}end
task.wait(1)
end
end
end)
if getgenv then
getgenv().__WU_ESP_CLEANUP=function()
espStop()
if getgenv().__WU_ESP_GEN==aa then getgenv().__WU_ESP_GEN=aa+1 end
end
end
end
__wuEspNew()
end
local function applyBulletTeleport(aa,ab)
if not _G.BulletTP or not ab then
return aa
end
return(ab.CFrame*CFrame.new(0,0,1)).p
end
if not R then
R=hookmetamethod(game,"__namecall",function(aa,...)
if not _G.SilentAim or not L or not K then return R(aa,...)end
local ab=getnamecallmethod()
local ac={...}
if(ab=="FireServer"or ab=="InvokeServer")and typeof(aa)=="Instance"then
local ad=aa.Name:lower()
if string.find(ad,"fire")or string.find(ad,"hit")or string.find(ad,"attack")or string.find(ad,"damage")then
if not ShouldHit()then return R(aa,...)end
local ae={}
local af=false
for ag,ah in pairs(ac)do
if typeof(ah)=="Vector3"then
if _G.BulletTP then
ae[ag]=applyBulletTeleport(ah,L)
else
ae[ag]=L.Position
end
af=true
elseif typeof(ah)=="CFrame"then
if _G.BulletTP then
local ai=ah.Position
ae[ag]=CFrame.new(applyBulletTeleport(ai,L))
else
ae[ag]=CFrame.new(L.Position)
end
af=true
elseif typeof(ah)=="Ray"then
local ai=ah.Origin
if _G.BulletTP then
local aj=applyBulletTeleport(ai,L)
ae[ag]=Ray.new(aj,(L.Position-aj).Unit*1000)
else
ae[ag]=Ray.new(ai,(L.Position-ai).Unit*1000)
end
af=true
else
ae[ag]=ah
end
end
if af then return R(aa,unpack(ae))end
end
end
if ab=="Raycast"and aa==workspace then
local ad=ac[1]
local ae=ac[2]
if ad and L then
if not ShouldHit()then return R(aa,...)end
local af=ad
if _G.BulletTP then
af=applyBulletTeleport(ad,L)
end
local ag=(L.Position-af).Unit*ae.Magnitude
return R(aa,af,ag,ac[3],ac[4])
end
end
return R(aa,...)
end)
end
if not S then
S=hookmetamethod(game,"__index",function(aa,ab)
if aa==F and _G.SilentAim and L then
local ac=string.lower(ab)
if ac=="hit"then
if not ShouldHit()then return S(aa,ab)end
if _G.BulletTP then
return CFrame.new(applyBulletTeleport(aa.Origin,L))
end
return CFrame.new(L.Position)
elseif ac=="target"then return L end
end
return S(aa,ab)
end)
end
task.spawn(function()
while true do
task.wait(_G.UpdateRate)
if _G.SilentAim then K=GetTarget()else K=nil;M=false;L=nil end
end
end)
x.RenderStepped:Connect(function()
G.Visible=_G.SilentAim
if _G.SilentAim then
local aa=Vector2.new(D.ViewportSize.X/2,D.ViewportSize.Y/2)
G.Position=aa
G.Radius=_G.FOV
G.Color=_G.FOVColor
if K then
local ab=false
for ac,ad in pairs(O)do
if ad.Model==K then ab=true;break end
end
if ab then G.Color=Color3.fromRGB(0,150,255)else G.Color=Color3.fromRGB(0,255,0)end
else
if M then G.Color=Color3.fromRGB(255,255,0)else G.Color=Color3.fromRGB(255,50,0)end
end
else
G.Visible=false
end
UpdateTargetInfo()
UpdateHighlight()
end)
game:GetService("Players").PlayerRemoving:Connect(function(aa)
if aa==E then CleanupUIOnly()end
end)
end)
getgenv().WuSilentAimEngineLoaded=aa
if aa then
else
warn("[巫 script] 静默自瞄引擎加载失败:",ab)
end
end
end)
pcall(function()
local aa={
Enabled=false,
FOV=180,
AimSpeed=25,
AimPart="Head",
TeamCheck=true,
Sticky=true,
ShowFOV=true,
CurrentTarget=nil,
}
getgenv().WuNexusAim=aa
local ab=game:GetService("Players")
local ac=game:GetService("UserInputService")
local ad=game:GetService("RunService")
local ae=ab.LocalPlayer
local af,ag
pcall(function()
local ah=(gethui and gethui())or game:GetService("CoreGui")
local ai=ah:FindFirstChild("WuNexusFOV")
if ai then ai:Destroy()end
af=Instance.new("ScreenGui")
af.Name="WuNexusFOV"
af.ResetOnSpawn=false
af.IgnoreGuiInset=true
af.DisplayOrder=50
af.Parent=ah
ag=Instance.new("Frame")
ag.AnchorPoint=Vector2.new(0.5,0.5)
ag.BackgroundTransparency=1
ag.Visible=false
ag.ZIndex=10
ag.Parent=af
Instance.new("UICorner",ag).CornerRadius=UDim.new(1,0)
local aj=Instance.new("UIStroke")
aj.Color=Color3.fromRGB(180,65,255)
aj.Thickness=2
aj.Parent=ag
end)
local ah={"Head","UpperTorso","Torso","HumanoidRootPart"}
local function IsEnemy(ai)
if ai==ae then return false end
if aa.TeamCheck and ae.Team~=nil and ai.Team~=nil and ae.Team==ai.Team then
return false
end
return true
end
local function GetAimPart(ai)
if not ai then return nil end
return ai:FindFirstChild(aa.AimPart)
or ai:FindFirstChild("Head")
or ai:FindFirstChild("HumanoidRootPart")
end
local function FindTarget()
local ai=workspace.CurrentCamera
if not ai then return nil end
local aj=ac:GetMouseLocation()
local ak,al=nil,aa.FOV
for am,an in ipairs(ab:GetPlayers())do
if IsEnemy(an)then
local ao=an.Character
local ap=ao and ao:FindFirstChildOfClass("Humanoid")
local aq=GetAimPart(ao)
if ap and ap.Health>0 and aq then
local ar,as=ai:WorldToViewportPoint(aq.Position)
if as and ar.Z>0 then
local au=(Vector2.new(ar.X,ar.Y)-Vector2.new(aj.X,aj.Y)).Magnitude
if au<al then
al=au
ak=aq
end
end
end
end
end
return ak
end
if getgenv().WuNexusAimConn then
pcall(function()getgenv().WuNexusAimConn:Disconnect()end)
end
getgenv().WuNexusAimConn=ad.RenderStepped:Connect(function(ai)
local aj=workspace.CurrentCamera
if not aj then return end
local ak=ac:GetMouseLocation()
if ag then
ag.Position=UDim2.fromOffset(ak.X,ak.Y)
local al=aa.FOV*2
ag.Size=UDim2.fromOffset(al,al)
ag.Visible=aa.Enabled and aa.ShowFOV
end
if not aa.Enabled then
aa.CurrentTarget=nil
return
end
if not aa.Sticky or not aa.CurrentTarget or not aa.CurrentTarget.Parent then
aa.CurrentTarget=FindTarget()
end
local al=aa.CurrentTarget
if not al then return end
local am=al.Parent
local an=ab:GetPlayerFromCharacter(am)
if not an or not IsEnemy(an)then
aa.CurrentTarget=nil
return
end
local ao=am:FindFirstChildOfClass("Humanoid")
if not ao or ao.Health<=0 then
aa.CurrentTarget=nil
return
end
local ap,aq=aj:WorldToViewportPoint(al.Position)
if not aq then
aa.CurrentTarget=nil
return
end
local ar=ac:GetMouseLocation()
local as=(Vector2.new(ap.X,ap.Y)-Vector2.new(ar.X,ar.Y)).Magnitude
if as>aa.FOV then
aa.CurrentTarget=FindTarget()
return
end
local au=CFrame.lookAt(aj.CFrame.Position,al.Position)
local av=1-math.exp(-(aa.AimSpeed or 25)*ai)
aj.CFrame=aj.CFrame:Lerp(au,av)
end)
end)
local aa,ab,ac=false,nil,workspace.FallenPartsDestroyHeight
pcall(function()
function GetPlayer(ad)
ad=ad:lower()
if ad=="all"or ad=="others"then
aa=true
return
elseif ad=="random"then
local ae=game:GetService("Players"):GetPlayers()
local af=game.Players.LocalPlayer
if table.find(ae,af)then table.remove(ae,table.find(ae,af))end
return ae[math.random(#ae)]
elseif ad~="random"and ad~="all"and ad~="others"then
for ae,af in next,game:GetService("Players"):GetPlayers()do
if af~=game.Players.LocalPlayer then
if af.Name:lower():match("^"..ad)then
return af
elseif af.DisplayName:lower():match("^"..ad)then
return af
end
end
end
else
return
end
end
function SkidFling(ad)
local ae=game.Players.LocalPlayer
local af=ae.Character
local ag=af and af:FindFirstChildOfClass("Humanoid")
local ah=ag and ag.RootPart
if not af or not ag or not ah then return end
local ai=ad.Character
if not ai then return end
local aj=ai:FindFirstChildOfClass("Humanoid")
local ak=aj and aj.RootPart
local al=ai:FindFirstChild("Head")
local am=ai:FindFirstChildOfClass("Accessory")
local an=am and am:FindFirstChild("Handle")
if not ai:FindFirstChildWhichIsA("BasePart")then return end
ab=ah.CFrame
if ah.Velocity.Magnitude<50 then
ab=ah.CFrame
end
if aj and aj.Sit and not aa then
return
end
if al then
workspace.CurrentCamera.CameraSubject=al
elseif not al and an then
workspace.CurrentCamera.CameraSubject=an
elseif aj and ak then
workspace.CurrentCamera.CameraSubject=aj
end
local ao=function(ao,ap,aq)
ah.CFrame=CFrame.new(ao.Position)*ap*aq
af:SetPrimaryPartCFrame(CFrame.new(ao.Position)*ap*aq)
ah.Velocity=Vector3.new(9e7,9e7*10,9e7)
ah.RotVelocity=Vector3.new(9e8,9e8,9e8)
end
local ap=function(ap)
local aq=2
local ar=tick()
local as=0
repeat
if ah and aj then
if ap.Velocity.Magnitude<50 then
as=as+100
ao(ap,CFrame.new(0,1.5,0)+aj.MoveDirection*ap.Velocity.Magnitude/1.25,CFrame.Angles(math.rad(as),0,0))
task.wait()
ao(ap,CFrame.new(0,-1.5,0)+aj.MoveDirection*ap.Velocity.Magnitude/1.25,CFrame.Angles(math.rad(as),0,0))
task.wait()
ao(ap,CFrame.new(2.25,1.5,-2.25)+aj.MoveDirection*ap.Velocity.Magnitude/1.25,CFrame.Angles(math.rad(as),0,0))
task.wait()
ao(ap,CFrame.new(-2.25,-1.5,2.25)+aj.MoveDirection*ap.Velocity.Magnitude/1.25,CFrame.Angles(math.rad(as),0,0))
task.wait()
ao(ap,CFrame.new(0,1.5,0)+aj.MoveDirection,CFrame.Angles(math.rad(as),0,0))
task.wait()
ao(ap,CFrame.new(0,-1.5,0)+aj.MoveDirection,CFrame.Angles(math.rad(as),0,0))
task.wait()
else
ao(ap,CFrame.new(0,1.5,aj.WalkSpeed),CFrame.Angles(math.rad(90),0,0))
task.wait()
ao(ap,CFrame.new(0,-1.5,-aj.WalkSpeed),CFrame.Angles(0,0,0))
task.wait()
ao(ap,CFrame.new(0,1.5,aj.WalkSpeed),CFrame.Angles(math.rad(90),0,0))
task.wait()
ao(ap,CFrame.new(0,1.5,ak.Velocity.Magnitude/1.25),CFrame.Angles(math.rad(90),0,0))
task.wait()
ao(ap,CFrame.new(0,-1.5,-ak.Velocity.Magnitude/1.25),CFrame.Angles(0,0,0))
task.wait()
ao(ap,CFrame.new(0,1.5,ak.Velocity.Magnitude/1.25),CFrame.Angles(math.rad(90),0,0))
task.wait()
ao(ap,CFrame.new(0,-1.5,0),CFrame.Angles(math.rad(90),0,0))
task.wait()
ao(ap,CFrame.new(0,-1.5,0),CFrame.Angles(0,0,0))
task.wait()
ao(ap,CFrame.new(0,-1.5,0),CFrame.Angles(math.rad(-90),0,0))
task.wait()
ao(ap,CFrame.new(0,-1.5,0),CFrame.Angles(0,0,0))
task.wait()
end
else
break
end
until ap.Velocity.Magnitude>500 or ap.Parent~=ad.Character or ad.Parent~=game:GetService("Players")or ad.Character~=ai or aj.Sit or ag.Health<=0 or tick()>ar+aq
end
workspace.FallenPartsDestroyHeight=0/0
local aq=Instance.new("BodyVelocity")
aq.Name="EpixVel"
aq.Parent=ah
aq.Velocity=Vector3.new(9e8,9e8,9e8)
aq.MaxForce=Vector3.new(1/0,1/0,1/0)
ag:SetStateEnabled(Enum.HumanoidStateType.Seated,false)
if ak and al then
if(ak.CFrame.p-al.CFrame.p).Magnitude>5 then
ap(al)
else
ap(ak)
end
elseif ak and not al then
ap(ak)
elseif not ak and al then
ap(al)
elseif not ak and not al and am and an then
ap(an)
else
return
end
aq:Destroy()
ag:SetStateEnabled(Enum.HumanoidStateType.Seated,true)
workspace.CurrentCamera.CameraSubject=ag
repeat
ah.CFrame=ab*CFrame.new(0,0.5,0)
af:SetPrimaryPartCFrame(ab*CFrame.new(0,0.5,0))
ag:ChangeState(Enum.HumanoidStateType.GettingUp)
for ar,as in next,af:GetChildren()do
if as:IsA("BasePart")then
as.Velocity,as.RotVelocity=Vector3.new(),Vector3.new()
end
end
task.wait()
until(ah.Position-ab.p).Magnitude<25
workspace.FallenPartsDestroyHeight=ac
end
getgenv().WuSkidFling=SkidFling
getgenv().WuGetPlayer=GetPlayer
end)
local function gset(ad,ae)_G[ad]=ae end
local function esp(ad,ae)
local af=getgenv().ESP_Config
if type(af)=="table"then af[ad]=ae end
if m and m.espPreviewRefresh then pcall(m.espPreviewRefresh)end
end
local ad=""
local function playerNames()
local ae={}
for af,ag in ipairs(a:GetPlayers())do if ag~=g then ae[#ae+1]=ag.Name end end
table.sort(ae);return ae
end
local function playerOptions()
local ae={"（无）"}
for af,ag in ipairs(playerNames())do ae[#ae+1]=ag end
return ae
end
local function findP(ae)
ae=tostring(ae or"")
if ae==""then return nil end
for af,ag in ipairs(a:GetPlayers())do
if ag.Name==ae or ag.DisplayName==ae then return ag end
end
return a:FindFirstChild(ae)
end
reg({
id="silentaim",name="静默自瞄",category="战斗",
enable=function()gset("SilentAim",true)end,
disable=function()gset("SilentAim",false)end,
config={FOV=150,Prediction=0.165,HitChance=100,Priority="Distance",TargetMode="NPCs",AimPart="Head",Sticky=true,WallCheck=true,MaxDist=500,DistLimit=true},
settings={
{key="FOV",type="slider",text="FOV",min=50,max=300,default=150},
{key="Prediction",type="slider",text="预判",min=0,max=0.5,default=0.165,rounding=2},
{key="HitChance",type="slider",text="命中率",min=0,max=100,default=100},
{key="Priority",type="dropdown",text="优先模式",values={"Crosshair","Distance","LowestHP"},default="Distance"},
{key="TargetMode",type="dropdown",text="目标类型",values={"NPCs","Players","Both"},default="NPCs"},
{key="AimPart",type="dropdown",text="瞄准部位",values={"Head","Torso","Both","Random"},default="Head"},
{key="Sticky",type="toggle",text="粘性瞄准",default=true},
{key="WallCheck",type="toggle",text="墙壁检测",default=true},
{key="DistLimit",type="toggle",text="距离限制",default=true},
{key="MaxDist",type="slider",text="最大瞄准距离",min=50,max=2000,default=500},
},
onConfig=function(ae,af,ag)
if af=="FOV"then gset("FOV",ag)
elseif af=="Prediction"then gset("Prediction",ag)
elseif af=="HitChance"then gset("HitChance",ag)
elseif af=="Priority"then gset("TargetPriority",ag)
elseif af=="TargetMode"then gset("TargetMode",ag)
elseif af=="AimPart"then gset("AimPart",ag)
elseif af=="Sticky"then gset("StickyAim",ag)
elseif af=="WallCheck"then gset("VisibleCheck",ag)
elseif af=="DistLimit"then gset("EnableDistanceLimit",ag)
elseif af=="MaxDist"then gset("MaxAimDistance",ag)
end
end,
})
reg({id="sa_highlight",name="目标高亮",category="战斗",
enable=function()gset("HighlightTarget",true)end,
disable=function()gset("HighlightTarget",false)end})
reg({id="sa_showinfo",name="显示目标信息",category="战斗",
enable=function()gset("ShowTarget",true)end,
disable=function()gset("ShowTarget",false)end})
reg({
id="camaim",name="镜头自瞄",category="战斗",
enable=function()local ae=getgenv().WuNexusAim;if ae then ae.Enabled=true end end,
disable=function()local ae=getgenv().WuNexusAim;if ae then ae.Enabled=false;ae.CurrentTarget=nil end end,
config={FOV=180,Speed=25,AimPart="Head",Sticky=true,ShowFOV=true,TeamCheck=true},
settings={
{key="FOV",type="slider",text="镜头 FOV",min=30,max=600,default=180},
{key="Speed",type="slider",text="瞄准速度",min=1,max=100,default=25},
{key="AimPart",type="dropdown",text="瞄准部位",values={"Head","UpperTorso","Torso","HumanoidRootPart"},default="Head"},
{key="Sticky",type="toggle",text="粘性锁定",default=true},
{key="ShowFOV",type="toggle",text="显示 FOV 圈",default=true},
{key="TeamCheck",type="toggle",text="队友检测",default=true},
},
onConfig=function(ae,af,ag)
local ah=getgenv().WuNexusAim;if not ah then return end
if af=="FOV"then ah.FOV=ag
elseif af=="Speed"then ah.AimSpeed=ag
elseif af=="AimPart"then ah.AimPart=ag
elseif af=="Sticky"then ah.Sticky=ag
elseif af=="ShowFOV"then ah.ShowFOV=ag
elseif af=="TeamCheck"then ah.TeamCheck=ag end
end,
})
reg({id="ext_silent",name="外部静默自瞄",category="战斗",kind="action",actionText="加载",once=true,
enable=function()loadstring(game:HttpGet("https://raw.githubusercontent.com/hm5650/HBSS/refs/heads/main/HBSS.lua"))()end})
reg({id="ext_npcaim",name="外部NPC瞄准",category="战斗",kind="action",actionText="加载",once=true,
enable=function()loadstring(game:HttpGet("https://raw.githubusercontent.com/freedom-gun/V3/main/Script.lua"))()end})
reg({
id="esp_main",name="启用透视",desc="精美 ESP：边角框 / 血条 / 屏外箭头 / 距离渐变",category="视觉",alwaysOnConfig=true,
enable=function(ae)
esp("Enabled",true)
for af,ag in pairs(ae.Config)do esp(af,ag)end
end,
disable=function()esp("Enabled",false)end,
config={
MaxDistance=2500,ShowPlayers=true,ShowNPCs=false,TeamCheck=true,ShowHighlight=true,
},
settings={
{key="MaxDistance",type="slider",text="最大显示距离",min=100,max=5000,default=2500},
{key="ShowPlayers",type="toggle",text="显示玩家",default=true},
{key="ShowNPCs",type="toggle",text="显示 NPC",default=false},
{key="TeamCheck",type="toggle",text="队友检测",default=true},
{key="ShowHighlight",type="toggle",text="模型高亮",default=true},
},
onConfig=function(ae,af,ag)
esp(af,ag)
if m and m.espPreviewRefresh then pcall(m.espPreviewRefresh)end
end,
})
do
local function __wuAntiKickModule()
local ae=getgenv and getgenv().__WU_ANTIKICK
if type(ae)=="table"and type(ae.cleanup)=="function"then pcall(ae.cleanup)end
local af={
enabled=false,hooked=false,mode="none",kickHooked=false,
blocked=0,kicks=0,destroys=0,shutdowns=0,teleports=0,
notices=0,errors=0,afkNudges=0,
antiAfk=false,blockTeleport=false,
lastError=nil,lastNotice=nil,lastKick=nil,
log={},hookError=nil,
}
if getgenv then getgenv().__WU_ANTIKICK=af end
local function alive()
return af.enabled and(not getgenv or getgenv().__WU_ANTIKICK==af)
end
local function addLog(ag,ah)
af.log[#af.log+1]={t=os.date("%H:%M:%S"),kind=ag,text=tostring(ah or""):sub(1,240)}
while#af.log>20 do table.remove(af.log,1)end
end
local ag={}
local function notify(ah,ai,aj)
local ak,al=ah.."|"..ai,os.clock()
if ag[ak]and al-ag[ak]<2 then return end
ag[ak]=al
pcall(q.push,ah,ai,aj or"info")
end
local function hasAny(ah,ai)
for aj,ak in ipairs(ai)do
if string.find(ah,ak,1,true)then return true end
end
return false
end
local function classify(ah)
local ai=string.lower(tostring(ah or""))
if hasAny(ai,{"exploit","anti-cheat","anticheat","cheat","inject","hack"})then return"反作弊"end
if hasAny(ai,{"ban hammer","banned","ban","suspend"})then return"封禁"end
if hasAny(ai,{"vote","kicked by","removed by","admin"})then return"投票/管理"end
if hasAny(ai,{"afk","inactiv","idle"})then return"挂机"end
if hasAny(ai,{"connection","disconnect","lost","timeout","network"})then return"连接中断"end
if hasAny(ai,{"kick","removed"})then return"踢出"end
return"服务器提示"
end
local function recordNotice(ah,ai)
ah=tostring(ah or"")
if ah==""then return end
local aj=classify(ah)
af.notices=af.notices+1
af.lastNotice={text=ah:sub(1,300),kind=aj,source=ai or"unknown",time=os.date("%H:%M:%S")}
addLog("notice","["..ai.."/"..aj.."] "..ah:sub(1,200))
task.defer(notify,"anti kick","捕获"..aj.."提示："..ah:sub(1,80),"warn")
end
local function recordError(ah)
ah=tostring(ah or"")
if ah==""or(af.lastError and af.lastError.text==ah)then return end
local ai=classify(ah)
af.errors=af.errors+1
af.lastError={text=ah:sub(1,300),kind=ai,time=os.date("%H:%M:%S")}
addLog("error","["..ai.."] "..ah:sub(1,200))
task.defer(notify,"anti kick","服务器断线/踢出提示："..ah:sub(1,80),"warn")
end
local function scanError()
if not alive()then return end
local ah,ai=pcall(function()return game:GetService("GuiService"):GetErrorMessage()end)
if ah and type(ai)=="string"and ai~=""then recordError(ai)end
end
local function removeHook()
local ah,ai,aj=af.hookMt,af.hookOld,af.hookWrapper
if ah and aj and ah.__namecall==aj then
pcall(function()
local ak=nil
if type(isreadonly)=="function"then
local al,am=pcall(isreadonly,ah)
if al then ak=am end
end
if type(setreadonly)=="function"then pcall(setreadonly,ah,false)end
ah.__namecall=ai
if ak~=nil and type(setreadonly)=="function"then pcall(setreadonly,ah,ak)end
end)
end
af.hookMt,af.hookOld,af.hookWrapper=nil,nil,nil
af.hooked=af.kickHooked or false
af.mode=af.kickHooked and"kickfunc"or"none"
end
af.cleanup=function()
af.enabled=false
if af.conn then pcall(function()af.conn:Disconnect()end)af.conn=nil end
removeHook()
end
local function installHook()
if af.hooked then return end
local ah,ai=pcall(function()
assert(type(getrawmetatable)=="function","缺少 getrawmetatable")
assert(type(newcclosure)=="function","缺少 newcclosure")
assert(type(getnamecallmethod)=="function","缺少 getnamecallmethod")
local ah=getrawmetatable(game)
local ai=ah.__namecall
assert(type(ai)=="function","无法读取 __namecall")
local aj=nil
if type(isreadonly)=="function"then
local ak,al=pcall(isreadonly,ah)
if ak then aj=al end
end
if type(setreadonly)=="function"then pcall(setreadonly,ah,false)end
local ak=newcclosure(function(ak,...)
if alive()then
local al=getnamecallmethod()
if al=="Kick"and ak==g then
af.kicks=af.kicks+1
af.blocked=af.blocked+1
local am=...
af.lastKick={time=os.date("%H:%M:%S"),message=tostring(am or"")}
addLog("block","拦截本地 Kick："..tostring(am or""))
task.defer(notify,"anti kick","已拦截本地 Kick 调用","success")
return nil
elseif al=="Destroy"and(ak==g or(g.Character and ak==g.Character))then
af.destroys=af.destroys+1
af.blocked=af.blocked+1
addLog("block",ak==g and"拦截本地 Player:Destroy"or"拦截本地 Character:Destroy")
task.defer(notify,"anti kick","已拦截本地 Destroy 调用","success")
return nil
elseif al=="Shutdown"and ak==game then
af.shutdowns=af.shutdowns+1
af.blocked=af.blocked+1
addLog("block","拦截 game:Shutdown")
task.defer(notify,"anti kick","已拦截 game:Shutdown","success")
return nil
elseif al=="DisplaySystemMessage"then
local am=...
if type(am)=="string"and am~=""then
local an=string.lower(am)
if hasAny(an,{"kick","ban","exploit","anti","removed","suspend","connection","disconnect","afk","inactiv"})then
recordNotice(am,"system")
end
end
elseif af.blockTeleport and(al=="Teleport"or al=="TeleportAsync"or al=="TeleportToPlaceInstance"or al=="TeleportToPrivateServer"or al=="TeleportPartyAsync")then
local am,an=pcall(function()return game:GetService("TeleportService")end)
if am and ak==an then
af.teleports=af.teleports+1
af.blocked=af.blocked+1
addLog("block","拦截本地传送："..al)
task.defer(notify,"anti kick","已拦截本地传送："..al,"success")
return nil
end
end
end
return ai(ak,...)
end)
ah.__namecall=ak
if aj~=nil and type(setreadonly)=="function"then pcall(setreadonly,ah,aj)end
af.hookMt,af.hookOld,af.hookWrapper=ah,ai,ak
af.hooked=true
af.mode="namecall"
end)
if not ah then
af.hookError=tostring(ai)
addLog("warn","namecall 钩子安装失败："..tostring(ai))
if not af.kickHooked then
pcall(function()
if type(hookfunction)=="function"and type(g.Kick)=="function"then
local aj=g.Kick
hookfunction(g.Kick,newcclosure(function(ak,...)
if ak==g and alive()then
af.kicks=af.kicks+1
af.blocked=af.blocked+1
local al=...
af.lastKick={time=os.date("%H:%M:%S"),message=tostring(al or"")}
addLog("block","拦截本地 Kick："..tostring(al or""))
task.defer(notify,"anti kick","已拦截本地 Kick 调用","success")
return nil
end
return aj(ak,...)
end))
af.kickHooked=true
af.hooked=true
af.mode="kickfunc"
end
end)
end
end
end
reg({
id="antikick",
name="anti kick（通用防踢）",
category="自动化",
desc="通用防护：自动拦截本地 Kick / Shutdown / Destroy，监听断线与系统提示；可选防挂机、本地传送拦截。自动适配执行器能力。",
config={antiAfk=false,blockTeleport=false},
settings={
{key="antiAfk",type="toggle",text="自动防挂机（45 秒轻跳）",default=false},
{key="blockTeleport",type="toggle",text="拦截本地传送",default=false},
},
onConfig=function(ah,ai,aj)
if ai=="antiAfk"then af.antiAfk=aj==true end
if ai=="blockTeleport"then af.blockTeleport=aj==true end
end,
enable=function(ah)
af.enabled=true
af.antiAfk=ah.Config.antiAfk==true
af.blockTeleport=ah.Config.blockTeleport==true
installHook()
local ai=game:GetService("GuiService")
local aj=ai.ErrorMessageChanged:Connect(function()task.defer(scanError)end)
af.conn=aj
ah.maid:Give(aj)
ah.maid:Give(task.spawn(function()
scanError()
while alive()do
task.wait(1.5)
scanError()
end
end))
ah.maid:Give(task.spawn(function()
while alive()do
task.wait(45)
if alive()and af.antiAfk then
local ak=g.Character
local al=ak and ak:FindFirstChildOfClass("Humanoid")
if al and al.Health>0 then
pcall(function()al.Jump=true end)
af.afkNudges=af.afkNudges+1
end
end
end
end))
task.defer(function()
if af.hooked then
notify("anti kick","已启用：本地 Kick/Shutdown/Destroy 防护 + 断线提示监听","success")
else
notify("anti kick","已启用监听（当前执行器不支持本地拦截）","warn")
end
end)
end,
disable=function()
af.cleanup()
end,
})
end
__wuAntiKickModule()
end
do
local function __wuItemEspModule()
local ae=game:GetService("Players")
local af=game:GetService("RunService")
local ag=game:GetService("CollectionService")
local ah=game:GetService("LocalizationService")
local ai=ae.LocalPlayer
local aj=getgenv and getgenv().__WU_ITEMESP
if type(aj)=="table"and type(aj.cleanup)=="function"then pcall(aj.cleanup)end
local ak={
enabled=false,gen=0,cleanup=nil,
config={
MaxDistance=1000,Strict=true,ShowHints=true,ShowPrompts=true,
ShowHighlight=true,ShowNames=true,ShowDistance=true,ShowSearch=true,
},
candidates={},candidateCount=0,lastScanMs=0,lastError=nil,
taskKeywords={},taskGuiSamples={},scanned=0,
taskPhrases={},taskConceptDisplay={},taskProgress=nil,
lang="en",langText=nil,
}
if getgenv then getgenv().__WU_ITEMESP=ak end
local function lower(al)return string.lower(tostring(al or""))end
local function trim(al)return(tostring(al or""):gsub("^%s+",""):gsub("%s+$",""))end
local function clip(al,am)al=tostring(al or"")if#al>am then return al:sub(1,am).."…"end return al end
local function tokens(al)
local am=tostring(al or"")
am=am:gsub("(%l)(%u)","%1 %2")
am=am:gsub("(%a)(%d)","%1 %2")
am=am:gsub("(%d)(%a)","%1 %2")
local an,ao={},{}
for ap in string.gmatch(am,"[A-Za-z0-9]+")do
local aq=string.lower(ap)
if not ao[aq]then ao[aq]=true an[#an+1]=aq end
end
return an
end
local function singular(al)
if#al>4 and al:sub(-1)=="s"then return al:sub(1,-2)end
if#al>4 and al:sub(-2)=="es"then return al:sub(1,-3)end
return al
end
local al={
key=true,keycard=true,crowbar=true,flashlight=true,battery=true,fuse=true,candle=true,
barrel=true,slide=true,trigger=true,bullets=true,ammo=true,magazine=true,scope=true,suppressor=true,
artifact=true,relic=true,crystal=true,gem=true,gemstone=true,orb=true,amulet=true,talisman=true,
charm=true,ofuda=true,omamori=true,
evidence=true,clue=true,medkit=true,syringe=true,bandage=true,defibrillator=true,lantern=true,
valve=true,wrench=true,screwdriver=true,pliers=true,cog=true,cogwheel=true,tape=true,cassette=true,
vhs=true,recorder=true,radio=true,transmitter=true,walkietalkie=true,gunpart=true,
}
local am={
note=true,page=true,letter=true,diary=true,journal=true,photo=true,picture=true,card=true,
bottle=true,gas=true,fuel=true,oil=true,match=true,lighter=true,coin=true,token=true,
gear=true,piece=true,doll=true,statue=true,idol=true,package=true,parcel=true,bag=true,
backpack=true,weapon=true,knife=true,pistol=true,gun=true,
}
local an={part=true,parts=true,model=true,meshpart=true,wedge=true,cornerwedge=true,
union=true,block=true,default=true,unnamed=true,prop=true,object=true,thing=true,item=true,items=true,
handle=true,screw=true,screws=true,panel=true,panels=true,frame=true,hinge=true,door=true,doors=true,
wall=true,walls=true,floor=true,roof=true,stair=true,stairs=true,window=true,glass=true,button=true,
buttons=true,switch=true,light=true,lights=true,lamp=true,sign=true,label=true,decoration=true,
debris=true,rubble=true,triggerzone=true,zone=true,region=true,marker=true,spawner=true,spawn=true,
wire=true,cable=true,pipe=true,vent=true,grate=true,fence=true,railing=true,edge=true,trim=true,
collider=true,hitbox=true,blocker=true,invisible=true}
local ao={handle=true,screw=true,screws=true,panel=true,panels=true,frame=true,
hinge=true,door=true,doors=true,wall=true,walls=true,floor=true,roof=true,stair=true,stairs=true,
building=true,map=true,room=true,rooms=true,corridor=true,hallway=true,hallways=true,bench=true,
craftingbench=true,workbench=true,desk=true,drawer=true,drawers=true,dresser=true,wardrobe=true,
closet=true,cabinet=true,shelf=true,shelves=true,counter=true,table=true,chair=true,bed=true,
sofa=true,couch=true,elevator=true,stairwell=true,ceiling=true,light=true,lamp=true,sign=true,
display=true,preview=true,icon=true,dummy=true,monster=true,npc=true,player=true,character=true,
peg=true,pegs=true,pin=true,pins=true,holder=true,holders=true,bracket=true,brackets=true,
mount=true,mounts=true,stand=true,stands=true,support=true,supports=true,knob=true,knobs=true,
climbblocker=true,blocker=true,radiator=true,faucet=true,sink=true,toilet=true,shower=true,
bathtub=true,plumbing=true,pipe=true,pipes=true,keyboard=true,slot=true,slots=true,keyhole=true,
keyslot=true,reception=true,lobby=true,entrance=true,windows=true,curtain=true,curtains=true,
mirror=true,phone=true,oven=true,stove=true,fridge=true,television=true,monitor=true,computer=true,
vent=true,grate=true,aircon=true,ac=true,fan=true}
local ap={"钥匙卡","钥匙","撬棍","手电筒","电池","保险丝","蜡烛","火柴","打火机","线索","证据",
"录像带","录音机","相机","药包","绷带","注射器","药瓶","汽油","燃料","阀门","扳手","螺丝刀","锤子","钳子",
"齿轮","神器","遗物","水晶","宝石","宝珠","护符","硬币","枪管","滑套","握把","扳机","子弹","弹药","弹匣",
"瞄准镜","枪托","提灯","零件","符纸","紙符","符紙","护身符","護身符","平安符","御守","御札","符咒","お札","부적"}
local aq={["符纸"]=true,["紙符"]=true,["符紙"]=true,["护身符"]=true,["護身符"]=true,
["平安符"]=true,["御守"]=true,["御札"]=true,["符咒"]=true,["お札"]=true,["부적"]=true}
local ar={
["the"]=true,["a"]=true,["an"]=true,["to"]=true,["and"]=true,["of"]=true,["in"]=true,["on"]=true,["at"]=true,
["for"]=true,["with"]=true,["your"]=true,["you"]=true,["is"]=true,["are"]=true,["it"]=true,["this"]=true,
["find"]=true,["get"]=true,["collect"]=true,["bring"]=true,["open"]=true,["search"]=true,["take"]=true,
["grab"]=true,["use"]=true,["escape"]=true,["before"]=true,["from"]=true,["into"]=true,["out"]=true,
["all"]=true,["then"]=true,["that"]=true,["there"]=true,["somewhere"]=true,["one"]=true,["two"]=true,
}
local as={hint=true,glow=true,glowing=true,item=true,target=true,pickup=true,collect=true,
collectible=true,quest=true,clue=true,objective=true,evidence=true,outline=true,marker=true,highlight=true,part=true}
local au={carrying=true,carried=true,equipped=true,equip=true,aura=true,npc=true,player=true,
team=true,friend=true,ally=true,character=true,respawn=true,spawn=true,damage=true,hit=true,attack=true,
cooldown=true,invincible=true,protected=true,shield=true,script=true,esp=true,
door=true,doors=true,gate=true,gates=true,wall=true,walls=true,window=true,windows=true,
floor=true,ceiling=true,roof=true,building=true,elevator=true,stair=true,stairs=true,
room=true,rooms=true,corridor=true,hallway=true,hallways=true}
local av={door=true,doors=true,gate=true,gates=true,wall=true,walls=true,window=true,
windows=true,floor=true,ceiling=true,roof=true,building=true,elevator=true,stair=true,stairs=true,
hallway=true,hallways=true,corridor=true,corridors=true,room=true,rooms=true,map=true}
local aw={drawer=true,dresser=true,searchable=true,chest=true,cabinet=true,locker=true,
container=true,crate=true,box=true,desk=true,wardrobe=true,fridge=true,shelf=true,safe=true,closet=true,
nightstand=true,cache=true}
local ax={item=true,items=true,pickup=true,pickups=true,collectible=true,collectables=true,
collectable=true,collectibles=true,questitem=true,questitems=true,keyitem=true,keyitems=true,
objective=true,objectives=true,targetitem=true,targetitems=true,interactableitem=true,loot=true,
lootitem=true,evidence=true,clue=true,gunpart=true,gunparts=true}
local ay={"Item","Pickup","Collectible","Collectable","QuestItem","KeyItem","Objective",
"TargetItem","InteractableItem","Loot","LootItem","Evidence","Clue","GunPart","GunParts"}
local az={notgrabbable=true,protected=true,gofanprotected=true,climbblocker=true}
local aA={item=true,itemname=true,itemid=true,itemtype=true,pickup=true,pickupable=true,
collectible=true,collectable=true,questitem=true,objective=true,targetitem=true,isitem=true,
interactableitem=true,keyitem=true,ispickup=true,itemkey=true}
local aB={"pick up","pickup","take","grab","collect","claim","obtain","acquire","retrieve","steal","loot"}
local aC={"拾取","捡起","拿取","收集","获取","取得","拿走"}
local aD={open=true,close=true,hide=true,search=true,use=true,lock=true,locked=true,unlock=true,
enter=true,exit=true,sit=true,sleep=true,talk=true,read=true,buy=true,sell=true,accept=true,knock=true,ring=true}
local aE={items=true,item=true,collectibles=true,collectables=true,pickups=true,pickup=true,
questitems=true,keyitems=true,objectives=true,evidence=true,clues=true,loot=true,artifacts=true}
local aF={loot=true,drawerloot=true,drawer=true,drawers=true,junk=true,scrap=true,
random=true,randomloot=true,commons=true,filler=true}
local aG={key=true,keycard=true,gunpart=true,evidence=true,clue=true,artifact=true}
local aH={door=true,doors=true,gate=true,gates=true,board=true,boards=true,bulletin=true,
pinboard=true,shelf=true,shelves=true,bookshelf=true,bookcase=true,book=true,books=true,
readable=true,readablebooks=true,boiler=true,sketch=true,sketches=true,window=true,windows=true,
wall=true,walls=true,stair=true,stairs=true,elevator=true,railing=true,sign=true,signboard=true,
painting=true,paintings=true,poster=true,posters=true,frame=true,frames=true,corkboard=true,
corkboards=true,chandelier=true,chandeliers=true}
local aI={rivet=true,rivets=true,rim=true,rims=true,boss=true,recess=true,recesses=true,
enamel=true,perforation=true,perforations=true,knurled=true,brass=true,celluloid=true,fillet=true,
screw=true,screws=true,bolt=true,bolts=true,washer=true,washers=true,hinge=true,hinges=true,
molding=true,moulding=true,trim=true,groove=true,grooves=true,bevel=true,bevels=true,flange=true,flanges=true}
local aJ={barrel=true,note=true,page=true,tape=true,cassette=true,gear=true,cog=true,
cogwheel=true,valve=true,wrench=true,screwdriver=true,pliers=true,lantern=true,candle=true,
radio=true,transmitter=true,recorder=true,bottle=true,gas=true,fuel=true,oil=true,match=true,
lighter=true,coin=true,token=true,statue=true,doll=true,photo=true,picture=true,card=true,
orb=true,gem=true,crystal=true,gemstone=true,amulet=true,idol=true,talisman=true}
local aK={climbblockers=true,camera=true,terrain=true,__wuitemesp=true}
local aL=Color3.fromRGB(255,198,72)
local aM=Color3.fromRGB(96,255,178)
local aN=Color3.fromRGB(0,229,255)
local aO=Color3.fromRGB(255,128,64)
local aP={"search","rummage","searchable","buscar","procurar","rebuscar","registrar","vasculhar",
"fouiller","chercher","durchsuchen","suchen","cercare","cerca","ricerca","cercar","perquisire",
"cari","geledah","ara","przeszukaj","zoeken","hledat","etsi","kutat","keres"}
local aQ={"搜索","搜尋","搜寻","翻找","搜查","查找","調べる","探す","探る","あさる",
"뒤지기","뒤져","찾기","수색","ค้นหา","ค้น","tìm kiếm","tìm","lục","karıştır",
"поиск","искать","обыскать","بحث","فتش","ابحث"}
local function isSearchAction(aR)
local aS=lower(trim(aR))
if aS==""then return false end
if aS:find("^search%f[%W]")or aS:find("^searching")or aS:find("^searchable")or aS:find("^searchtab")or aS:find("^rummage")then return true end
local aT=" "..aS:gsub("[^%w%s%-_]"," ").." "
for aU,aV in ipairs(aP)do
if aS==aV or aT:find(" "..aV.." ",1,true)then return true end
end
for aU,aV in ipairs(aQ)do
if aS:find(lower(aV),1,true)then return true end
end
return false
end
local function isSearchThing(aR)
if isSearchAction(aR)then return true end
local aS=lower(tostring(aR or""))
if aS:find("search",1,true)or aS:find("rummage",1,true)then
for aT,aU in ipairs(tokens(aR))do
local aV=singular(aU)
if aU=="search"or aV=="search"or aU=="searchtab"or aU=="searchable"or aV=="searchable"
or aU=="searchmarker"or aU=="searchmark"or aU=="searchhint"or aU=="rummage"or aV=="rummage"then
return true
end
end
end
return false
end
local aR={drawer=true,dresser=true,searchable=true,chest=true,cabinet=true,locker=true,
crate=true,box=true,safe=true,wardrobe=true,fridge=true,nightstand=true,container=true,shelf=true,
cache=true,closet=true,desk=true,case=true,bag=true,container2=true}
local aS={
["á"]="a",["à"]="a",["â"]="a",["ä"]="a",["ã"]="a",["å"]="a",["ā"]="a",["ă"]="a",["ą"]="a",
["é"]="e",["è"]="e",["ê"]="e",["ë"]="e",["ē"]="e",["ė"]="e",["ę"]="e",["ě"]="e",
["í"]="i",["ì"]="i",["î"]="i",["ï"]="i",["ī"]="i",["į"]="i",["ı"]="i",
["ó"]="o",["ò"]="o",["ô"]="o",["ö"]="o",["õ"]="o",["ō"]="o",["ő"]="o",["ø"]="o",["ơ"]="o",
["ú"]="u",["ù"]="u",["û"]="u",["ü"]="u",["ū"]="u",["ů"]="u",["ű"]="u",["ư"]="u",
["ñ"]="n",["ń"]="n",["ň"]="n",["ç"]="c",["ć"]="c",["č"]="c",["ş"]="s",["ś"]="s",["š"]="s",["ß"]="ss",
["ý"]="y",["ÿ"]="y",["ž"]="z",["ź"]="z",["ż"]="z",["ł"]="l",["đ"]="d",["ğ"]="g",["ř"]="r",["ť"]="t",["ď"]="d",
}
local function fold(aT)
aT=string.lower(tostring(aT or""))
aT=aT:gsub("[\128-\255][\128-\255]",function(aU)return aS[aU]or aU end)
aT=aT:gsub("%s+"," ")
return aT
end
local function normTokens(aT)
local aU,aV={},{}
local aW,aX=pcall(function()
local aW=tostring(aT or"")
aW=aW:gsub("(%l)(%u)","%1 %2"):gsub("(%a)(%d)","%1 %2"):gsub("(%d)(%a)","%1 %2")
return aW
end)
aX=aW and aX or tostring(aT or"")
for aY,aZ in ipairs({aX,tostring(aT or"")})do
local a_=fold(aZ)
for a0 in string.gmatch(a_,"[a-z0-9]+")do
if not aV[a0]then aV[a0]=true aU[#aU+1]=a0 end
end
end
return aU
end
local function containsNormPhrase(aT,aU)
if not aU or aU==""then return false end
if aU:find("[^%z\1-\127]")then
return fold(aT):find(aU,1,true)~=nil
end
local aV=normTokens(aT)
local aW={}
for aX in string.gmatch(aU,"[a-z0-9]+")do aW[#aW+1]=aX end
if#aW==0 then return false end
if#aW==1 then
local aX=aW[1]
for aY,aZ in ipairs(aV)do
if aZ==aX or singular(aZ)==aX or singular(aX)==aZ then return true end
end
return false
end
for aX=1,#aV-#aW+1 do
local aY=true
for aZ=1,#aW do
local a_=aV[aX+aZ-1]
if not(a_==aW[aZ]or singular(a_)==aW[aZ]or singular(aW[aZ])==a_)then aY=false break end
end
if aY then return true end
end
return false
end
local aT={
barrel="barrel|枪管|槍管|銃身|バレル|총열|배럴|cañón|canon|cañon|cano|canon de arma|lauf|ствол|canna|ลำกล้อง|nòng súng|laras|namlu|lufa|ماسورة",
slide="slide|滑套|套筒|スライド|슬라이드|corredera|corrediça|ferrolho|glissière|glissiere|schlitten|затвор|carrello|สไลด์|khóa nòng|selongsong|sürgü|zamek|مزلاج",
grip="grip|握把|グリップ|그립|empuñadura|agarre|empunhadura|cabo|poignée|poignee|griff|рукоятка|impugnatura|ด้าม|tay cầm|gagang|kabza|chwyt|مقبض",
trigger="trigger|扳机|扳機|トリガー|引き金|방아쇠|트리거|gatillo|gatilho|gâchette|gachette|abzug|спусковой крючок|grilletto|ไก|คอไก|cò súng|pelatuk|tetik|spust|زناد",
bullets="bullets|bullet|ammo|子弹|子彈|弹药|彈藥|弾|弾薬|バレット|총알|탄약|balas|bala|munición|municion|municiones|munição|municao|munições|balles|balle|munitions|kugeln|kugel|munition|пули|пуля|патроны|патрон|proiettili|proiettile|munizioni|กระสุน|đạn|peluru|amunisi|mermi|kule|amunicja|رصاص|ذخيرة",
gunpart="gunpart|gun part|gun parts|枪支部件|槍支部件|枪械部件|部件|零件|銃の部品|部品|총 부품|부품|piezas del arma|pieza del arma|piezas|componentes|peças da arma|pecas da arma|peças|pièces d'arme|pieces d'arme|pièces|waffenteile|waffe teile|teile|части оружия|детали оружия|детали|pezzi dell'arma|pezzi|ชิ้นส่วนปืน|ชิ้นส่วน|bộ phận súng|bagian senjata|silah parçaları|parçalar|części broni|czesci broni|części|أجزاء السلاح|أجزاء",
key="key|keys|钥匙|鑰匙|鍵|カギ|かぎ|열쇠|llave|chave|clé|cle|schlüssel|schlussel|ключ|chiave|กุญแจ|chìa khóa|kunci|anahtar|klucz|مفتاح",
keycard="keycard|key card|门卡|門卡|钥匙卡|鑰匙卡|キーカード|키카드|tarjeta de acceso|tarjeta llave|cartão de acesso|cartao de acesso|carte d'accès|carte d'acces|schlüsselkarte|schlusselkarte|ключ-карта|tessera|การ์ดคีย์|thẻ từ|kartu akses|anahtar kart|karta magnetyczna|بطاقة مفتاح",
crowbar="crowbar|撬棍|铁撬|バール|쇠지렛대|palanca|pé de cabra|pe de cabra|pied-de-biche|brecheisen|лом|piede di porco|ชะแลง|xà beng|linggis|levye|łom|lom|عتلة",
flashlight="flashlight|torch|手电筒|手電筒|懐中電灯|손전등|linterna|lanterna|lampe torche|taschenlampe|фонарик|torcia|ไฟฉาย|đèn pin|den pin|senter|el feneri|latarka|مصباح",
battery="battery|batteries|电池|電池|バッテリー|배터리|batería|bateria|pila|pilha|batterie|pile|батарея|батарейка|batteria|แบตเตอรี่|pin|baterai|pil|bateria|بطارية",
fuse="fuse|保险丝|保險絲|ヒューズ|퓨즈|fusible|fusível|fusivel|sicherung|предохранитель|fusibile|ฟิวส์|cầu chì|cau chi|sekring|sigorta|bezpiecznik|فتيل",
clue="clue|clues|hint|线索|線索|提示|手がかり|ヒント|단서|힌트|pista|indicio|indício|indice|hinweis|улика|подсказка|indizio|เบาะแส|manh mối|manh moi|petunjuk|ipucu|wskazówka|wskazowka|دليل",
evidence="evidence|证据|證據|証拠|증거|prueba|evidencia|prova|evidência|evidencia|preuve|beweis|доказательство|улика|prova|หลักฐาน|bằng chứng|bang chung|bukti|kanıt|kanit|dowód|dowod|دليل",
note="note|notes|笔记|筆記|纸条|紙條|メモ|노트|nota|notas|bilhete|notiz|записка|заметка|biglietto|โน้ต|ghi chú|catatan|not|ملاحظة",
page="page|pages|书页|書頁|页|頁|ページ|페이지|página|pagina|pagina|page|seite|страница|pagina|หน้า|trang|halaman|sayfa|strona|صفحة",
medkit="medkit|med kit|first aid|急救包|医疗包|醫療包|救急箱|구급상자|botiquín|botiquin|kit de primeros auxilios|kit médico|trousse de secours|erste hilfe|аптечка|pronto soccorso|ชุดปฐมพยาบาล|bộ sơ cứu|kotak p3k|ilk yardım çantası|apteczka|حقيبة إسعاف",
valve="valve|阀门|閥門|バルブ|밸브|válvula|valvula|válvula|vanne|ventil|клапан|valvola|วาล์ว|van|katup|valf|zawór|zawor|صمام",
wrench="wrench|spanner|扳手|スパナ|렌치|llave inglesa|chave inglesa|clé à molette|schraubenschlüssel|гаечный ключ|chiave inglese|ประแจ|cờ lê|kunci inggris|anahtar|klucz nastawny|مفتاح ربط",
gear="gear|cog|齿轮|齒輪|歯車|기어|engranaje|engrenagem|engrenage|zahnrad|шестерёнка|ingranaggio|เฟือง|bánh răng|gir|dişli|koło zębate|ترس",
tape="tape|cassette|录像带|錄影帶|磁带|磁帶|テープ|테이프|cinta|fita|bande|kassette|лента|nastro|เทป|băng|pita|kaset|kaseta|شريط",
artifact="artifact|artefact|artifact|神器|遗物|遺物|アーティファクト|유물|artefacto|artefato|artefact|artefakt|артефакт|artefatto|สิ่งประดิษฐ์|cổ vật|artefak|eser|artefakt|قطعة أثرية",
gem="gem|gemstone|crystal|宝石|寶石|水晶|宝石|結晶|보석|gema|cristal|pedra preciosa|gemme|kristall|gemme|самоцвет|кристалл|gemma|cristallo|อัญมณี|คริสตัล|đá quý|permata|mücevher|kristal|gem|kryształ|جوهرة",
doll="doll|玩偶|人偶|ドール|인형|muñeca|boneca|poupée|puppe|кукла|bambola|ตุ๊กตา|búp bê|boneka|oyuncak bebek|lalka|دمية",
charm="charm|charms|paper charm|paper charms|papercharm|ofuda|omamori|talisman|talismans|amulet|amulets|符纸|紙符|符紙|护身符|護身符|平安符|御守|御札|お札|おふだ|부적|amuleto|amuletos|amuleto de papel|talismã|talisma|talismán|fetiche|amulette|amulette en papier|amulettes|papieramulett|ruh talismanı|талисман|оберег|амулет|talismano|amuleto di carta|เครื่องราง|ยันต์|bùa|bùa giấy|jimat|tılsım|muska|talizman|talar|تميمة|تمائم|طلسم",
}
local function utf8FirstKey(aU)
local aV=aU:byte(1)
if not aV then return""end
if aV>=240 then return aU:sub(1,4)end
if aV>=224 then return aU:sub(1,3)end
if aV>=192 then return aU:sub(1,2)end
return aU:sub(1,1)
end
local aU,aV,aW={},{},{}
for aX,aY in pairs(aT)do
for aZ in string.gmatch(aY,"[^|]+")do
local a_=fold(string.gsub(aZ,"^%s+",""):gsub("%s+$",""))
if a_~=""then
if a_:find("[^%z\1-\127]")then
local a0=utf8FirstKey(a_)
if not aW[a0]then aW[a0]={}end
local a1=aW[a0]
a1[#a1+1]={a_,aX}
else
local a0={}
for a1 in string.gmatch(a_,"[a-z0-9]+")do a0[#a0+1]=a1 end
if#a0==1 then aU[a0[1]]=aX
elseif#a0==2 then aV[a0[1].." "..a0[2]]=aX
elseif#a0==3 then aV[a0[1].." "..a0[2].." "..a0[3]]=aX end
end
end
end
end
local function conceptOfText(aX)
local aY=tostring(aX or"")
local aZ=string.lower(aY)
for a_ in string.gmatch(aZ,"[a-z0-9]+")do
local a0=aU[a_]
if a0 then return a0 end
end
local a_=nil
if aY:find("[\128-\255]")then
a_=fold(aY)
for a0 in string.gmatch(a_,"[a-z0-9]+")do
local a1=aU[a0]
if a1 then return a1 end
end
end
if aY:find("[A-Z_]")or aY:find("%d")then
local a0=tokens(aY)
for a1,a2 in ipairs(a0)do
local a3=aU[a2]
if a3 then return a3 end
end
for a1=1,#a0-1 do
local a2=aV[a0[a1].." "..a0[a1+1]]
if a2 then return a2 end
end
for a1=1,#a0-2 do
local a2=aV[a0[a1].." "..a0[a1+1].." "..a0[a1+2]]
if a2 then return a2 end
end
end
if aY:find(" ")then
local a0={}
for a1 in string.gmatch(aZ,"[a-z0-9]+")do a0[#a0+1]=a1 end
for a1=1,#a0-1 do
local a2=aV[a0[a1].." "..a0[a1+1]]
if a2 then return a2 end
end
for a1=1,#a0-2 do
local a2=aV[a0[a1].." "..a0[a1+1].." "..a0[a1+2]]
if a2 then return a2 end
end
end
if a_ then
local a0,a1=1,#a_
while a0<=a1 do
local a2=a_:byte(a0)
local a3=(a2 and a2>=240)and 4 or(a2 and a2>=224)and 3 or(a2 and a2>=192)and 2 or 1
local a4=a_:sub(a0,a0+a3-1)
local a5=aW[a4]
if a5 then
for a6=1,#a5 do
local a7=a5[a6]
if a_:find(a7[1],a0,true)then return a7[2]end
end
end
a0+=a3
end
end
return nil
end
do
local function memo(aX)
local aY,aZ={},0
return function(a_)
a_=tostring(a_ or"")
local a0=aY[a_]
if a0==nil then
if aZ>=4000 then aY,aZ={},0 end
a0=aX(a_)or false
aY[a_]=a0
aZ+=1
end
return a0 or nil
end
end
tokens,isSearchThing,conceptOfText=memo(tokens),memo(isSearchThing),memo(conceptOfText)
end
local aX={
en={clue="Clue",target="Target",item="Item",prompt="Pickup",search="寻找点"},
zh={clue="目标线索",target="任务目标",item="物品",prompt="可拾取",search="寻找点"},
ja={clue="手がかり",target="ターゲット",item="アイテム",prompt="拾得",search="検索"},
ko={clue="단서",target="목표",item="아이템",prompt="줍기",search="검색"},
es={clue="Pista",target="Objetivo",item="Objeto",prompt="Recoger",search="Buscar"},
pt={clue="Pista",target="Alvo",item="Item",prompt="Coletar",search="Buscar"},
fr={clue="Indice",target="Cible",item="Objet",prompt="Ramasser",search="Fouiller"},
de={clue="Hinweis",target="Ziel",item="Gegenstand",prompt="Aufheben",search="Durchsuchen"},
ru={clue="Подсказка",target="Цель",item="Предмет",prompt="Подобрать",search="Поиск"},
th={clue="เบาะแส",target="เป้าหมาย",item="ไอเทม",prompt="เก็บ",search="ค้นหา"},
vi={clue="Manh mối",target="Mục tiêu",item="Vật phẩm",prompt="Nhặt",search="Tìm kiếm"},
id={clue="Petunjuk",target="Target",item="Item",prompt="Ambil",search="Cari"},
tr={clue="İpucu",target="Hedef",item="Eşya",prompt="Al",search="Ara"},
pl={clue="Wskazówka",target="Cel",item="Przedmiot",prompt="Podnieś",search="Przeszukaj"},
ar={clue="دليل",target="هدف",item="عنصر",prompt="التقاط",search="بحث"},
}
local aY={
en={" find "," open "," bring "," shoot "," get "," front desk "," workbench "," gun parts "," code "," room "},
es={" el "," la "," los "," las "," para "," buscar "," encuentra "," abre "," arma "," piezas "," llave "," puerta "," habitación "},
pt={" o "," a "," os "," as "," para "," procurar "," encontre "," abra "," arma "," peças "," chave "," porta "," quarto "},
fr={" le "," la "," les "," pour "," trouver "," ouvrir "," arme "," pièces "," clé "," porte "," chambre "},
de={" der "," die "," das "," den "," finden "," öffne "," waffe "," teile "," schlüssel "," tür "," zimmer "},
it={" il "," lo "," gli "," per "," trovare "," apri "," arma "," pezzi "," chiave "," porta "," stanza "},
id={" yang "," dan "," untuk "," cari "," temukan "," buka "," senjata "," bagian "," kunci "," kamar "},
tr={" ve "," için "," bul "," aç "," silah "," parça "," anahtar "," oda "},
pl={" znajdź "," otwórz "," broń "," części "," klucz "," pokój "},
}
local aZ={find=true,open=true,bring=true,craft=true,shoot=true,get=true,check=true,before=true,
the=true,them=true,to=true,at=true,["in"]=true,on=true,of=true,a=true,an=true,written=true,code=true,
out=true,gofan=true,finds=true,your=true,you=true,escape=true,use=true,search=true,take=true,
need=true,needed=true,locate=true,collect=true}
local a_={"找到","寻找","尋找","打开","打開","带到","帶到","制作","製作","射击","射擊","前往","逃脱","逃離","收集","拿取","获取","獲取","使用","检查","檢查"}
local function logLower(a0)return string.lower(tostring(a0 or""))end
local function detectLanguage(a0)
local a1=table.concat(a0," ")
local a2=string.lower(a1)
if a1:find("[\208-\209]")then return"ru"end
if a1:find("\224\184")or a1:find("\224\185")then return"th"end
if a1:find("[\234-\237]")then return"ko"end
if a1:find("\227[\129-\130]")then return"ja"end
if a1:find("[\228-\233]")then return"zh"end
if a1:find("[\216-\219]")then return"ar"end
for a3,a4 in ipairs({"đ","ơ","ư","ạ","ả","ấ","ầ","ẩ","ẫ","ậ","ắ","ằ","ẳ","ẵ","ặ","ẹ","ẻ","ẽ","ế","ề","ể","ễ","ệ","ỉ","ị","ọ","ỏ","ố","ồ","ổ","ỗ","ộ","ớ","ờ","ở","ỡ","ợ","ụ","ủ","ứ","ừ","ử","ữ","ự","ỳ","ỵ","ỷ","ỹ"})do
if a2:find(a4,1,true)then return"vi"end
end
local a3=fold(a1)
local a4=" "..a3:gsub("[^%w%s]"," ").." "
local a5,a6=nil,0
for a7,a8 in ipairs({"en","es","pt","fr","de","it","id","tr","pl"})do
local a9=0
for ba,bb in ipairs(aY[a8]or{})do
if a4:find(bb,1,true)then a9+=1 end
end
if a9>a6 then a6=a9;a5=a8 end
end
if a5 then return a5 end
local a7,a8=pcall(function()return ah.RobloxLocaleId end)
if a7 and a8 then
local a9=string.lower(tostring(a8)):sub(1,2)
if aX[a9]then return a9 end
end
return"en"
end
local function isChipLike(a0)
local a1=trim(a0)
if a1==""or#a1>36 then return false end
if a1:find("✓",1,true)or a1:find("✔",1,true)then return false end
if a1:match("^[%d%s/%:%.,%-]+$")then return false end
local a2=fold(a1)
local a3={}
for a4 in string.gmatch(a2,"[a-z0-9]+")do a3[#a3+1]=a4 end
if#a3>4 then return false end
for a4,a5 in ipairs(a3)do
if aZ[a5]or ar[a5]then return false end
end
for a4,a5 in ipairs(a_)do if a1:find(a5,1,true)then return false end end
return true
end
local a0={candidates={},byRoot={},seenTag={}}
local a1=ak.taskKeywords
local a2=ak.taskGuiSamples
local function readTaskGui()
for a3 in pairs(a1)do a1[a3]=nil end
for a3=#a2,1,-1 do a2[a3]=nil end
local a3,a4={},{}
local a5={}
ak.taskPhrases=a3
ak.taskConceptDisplay=a5
ak.taskProgress=nil
local a6={}
local a7=ai and ai:FindFirstChild("PlayerGui")
if not a7 then
ak.lang=detectLanguage(a6)
ak.langText=aX[ak.lang]or aX.en
return
end
local function isShownInTree(a8)
local a9=a8
while a9 and a9~=a7 do
if a9:IsA("GuiObject")and a9.Visible==false then return false end
if a9:IsA("LayerCollector")and a9.Enabled==false then return false end
a9=a9.Parent
end
return true
end
local a8=0
for a9,ba in ipairs(a7:GetDescendants())do
if ba:IsA("TextLabel")or ba:IsA("TextButton")or ba:IsA("TextBox")then
local bb=trim(ba.Text)
if bb~=""and isShownInTree(ba)then
local bc=lower(ba:GetFullName())
local bd=bc:find("task",1,true)or bc:find("quest",1,true)or bc:find("objective",1,true)or bc:find("mission",1,true)or bc:find("todo",1,true)or bc:find("goal",1,true)
if bd then
if#a6<80 then a6[#a6+1]=clip(bb,100)end
if#a2<10 then a2[#a2+1]=clip(bb,56)end
local be=bb:match("^%s*(%d+%s*/%s*%d+)%s*$")
if be and not ak.taskProgress then ak.taskProgress=be:gsub("%s+","")end
for bf in string.gmatch(bb,"[A-Za-z][A-Za-z0-9]+")do
local w=string.lower(bf)
local x=singular(w)
if#w>=3 and not ar[w]and not ar[x]and w~="finds"and w~="gofan"then
a1[w]=true
a1[x]=true
end
end
if isChipLike(bb)then
local bf=fold(bb)
if bf~=""and not a4[bf]then
a4[bf]=true
local w=conceptOfText(bb)
a3[#a3+1]={display=bb,norm=bf,concept=w}
if w then
local x=a5[w]
if not x or#bb<#x then a5[w]=bb end
end
end
end
a8+=1
if a8>1500 then break end
end
end
end
end
ak.lang=detectLanguage(a6)
ak.langText=aX[ak.lang]or aX.en
end
local function isNoiseAncestor(a3,a4)
local a5=a3
while a5 and a5~=workspace and a5~=game do
local a6=lower(a5.Name)
if aK[a6]and not(a4 and a6=="camera")then return true end
if a5:IsA("Model")and(a5:FindFirstChildOfClass("Humanoid")or a5:FindFirstChildOfClass("AnimationController"))then return true end
local a7,a8=pcall(ag.GetTags,ag,a5)
if a7 and type(a8)=="table"then
for a9,ba in ipairs(a8)do if az[lower(ba)]then return true end end
end
a5=a5.Parent
end
if ai and ai.Character and a3:IsDescendantOf(ai.Character)then return true end
return false
end
local function getRoot(a3)
if a3:IsA("Model")or a3:IsA("Tool")then return a3 end
local a4=a3.Parent
local a5=0
while a4 and a4~=workspace and a4~=game and a5<3 do
if a4:IsA("Tool")then return a4 end
if a4:IsA("Model")then
if a4:FindFirstChildOfClass("Humanoid")or a4:FindFirstChildOfClass("AnimationController")then return a3 end
return a4
end
a4=a4.Parent
a5+=1
end
return a3
end
local function containerRootOf(a3)
if not a3 then return nil end
local a4=a3
local a5=nil
for a6=1,5 do
local a7=a4.Parent
if not a7 or a7==workspace or a7==game then break end
local a8=lower(a7.Name)
if a8=="camera"or a8=="terrain"then break end
if a7:IsA("Model")then
a5=a7
a4=a7
elseif a7:IsA("Folder")then
a4=a7
else
break
end
end
if a5 then return a5 end
if a3:IsA("Model")or a3:IsA("BasePart")then return a3 end
return a3.Parent
end
local function getBounds(a3)
local a4,a5,a6=pcall(function()
if a3:IsA("BasePart")then
return a3.CFrame,a3.Size
elseif a3:IsA("Model")then
return a3:GetBoundingBox()
end
return nil,nil
end)
if a4 and a5 and a6 then return a5,a6 end
return nil,nil
end
local function addCandidate(a3,a4,a5,a6,a7,a8)
if not a3 or a3==workspace or a3==game then return end
if isNoiseAncestor(a3,a7=="search")then return end
local a9=getRoot(a3)
local ba,bb=pcall(ag.GetTags,ag,a9)
if ba and type(bb)=="table"then
for bc,bd in ipairs(bb)do if az[lower(bd)]then return end end
end
local bc,bd=getBounds(a9)
if not bc or not bd then return end
local be=math.max(bd.X,bd.Y,bd.Z)
if be>60 or be<0.12 then return end
local bf=a0.byRoot[a9]
if bf then
if a4>bf.score then bf.score=a4 bf.label=a5 bf.kind=a7 end
bf.reasons[a6]=true
if a8 then
if a8.task then bf.task=true end
if a8.concept then bf.concept=a8.concept end
if a8.display then bf.display=a8.display end
end
return
end
local w={
root=a9,score=a4,label=a5,kind=a7,
reasons={[a6]=true},
rootPath=a9:GetFullName(),
size=bd,pos=bc.Position,
task=a8 and a8.task or false,
concept=a8 and a8.concept or nil,
display=a8 and a8.display or nil,
}
a0.byRoot[a9]=w
a0.candidates[#a0.candidates+1]=w
end
local function hasVisiblePart(a3)
if a3:IsA("BasePart")then return a3.Transparency<0.98 end
for a4,a5 in ipairs(a3:GetDescendants())do
if a5:IsA("BasePart")and a5.Transparency<0.98 then return true end
end
return false
end
local function isCraftFixture(a3)
local a4=a3.Parent
local a5=0
while a4 and a4~=workspace and a4~=game and a5<6 do
local a6=lower(a4.Name)
if a6:find("craftingbench",1,true)or a6:find("workbench",1,true)or a6:find("weaponbench",1,true)or a6:find("gunparticons",1,true)or a6:find("itemicons",1,true)then
return true
end
if a4:IsA("Model")then
local a7=a4:GetAttributes()
if a7.PartCount~=nil or a7.Has_Barrel~=nil or a7.Has_Slide~=nil or a7.Has_Grip~=nil or a7.Has_Trigger~=nil or a7.Has_Bullets~=nil then
return true
end
end
a4=a4.Parent
a5+=1
end
return false
end
local a3={van=true,truck=true,vehicle=true,bus=true,ambulance=true,wagon=true,tractor=true,
forklift=true,trailer=true,caravan=true,boat=true,ship=true,train=true,tram=true,carriage=true,
car=true,motorhome=true,suv=true,van=true}
local a4={"last ride","south road","road service","service van","food truck"}
local function isVehicleFixture(a5)
local a6=a5.Parent
local a7=0
while a6 and a6~=workspace and a6~=game and a7<6 do
local a8=lower(a6.Name)
for a9,ba in ipairs(a4)do if a8:find(ba,1,true)then return true end end
for a9,ba in ipairs(tokens(a6.Name))do
local bb=singular(ba)
if a3[ba]or a3[bb]then return true end
end
if a6:IsA("Model")then
local a9,ba=pcall(function()return a6:FindFirstChildWhichIsA("VehicleSeat",true)end)
if a9 and ba then return true end
end
a6=a6.Parent
a7+=1
end
return false
end
local function classifyRoot(a5)
local a6,a7=false,false
local a8=lower(a5.Name)
for a9,ba in ipairs(tokens(a5.Name))do
local bb=singular(ba)
if aR[ba]or aR[bb]then a6=true end
if ao[ba]or ao[bb]then a7=true end
end
if a8:find("drawer",1,true)or a8:find("dresser",1,true)or a8:find("chest",1,true)or a8:find("cabinet",1,true)or a8:find("locker",1,true)or a8:find("crate",1,true)or a8:find("nightstand",1,true)or a8:find("wardrobe",1,true)then
a6=true
end
if a8:find("craftingbench",1,true)or a8:find("workbench",1,true)then
a7=true
a6=false
end
return a6,a7
end
local function taskInfoForName(a5,a6)
local a7=a6 and ak.taskConceptDisplay[a6]or nil
local a8=ak.taskPhrases or{}
for a9=1,#a8 do
local ba=a8[a9]
if ba.norm and containsNormPhrase(a5,ba.norm)then
return ba.display,ba.concept or a6
end
end
if a7 then return a7,a6 end
return nil,a6
end
local function nearFixtureInfo(a5)
local a6=a5.Parent
local a7=0
while a6 and a6~=workspace and a6~=game and a7<3 do
local a8=lower(a6.Name)
local a9,ba,bb=false,false,false
for bc,bd in ipairs(tokens(a6.Name))do
local be=singular(bd)
if aR[bd]or aR[be]then a9=true end
if aH[bd]or aH[be]then ba=true end
if bd=="door"or bd=="doors"or be=="door"or bd=="gate"or bd=="gates"then bb=true end
end
if a8:find("door",1,true)or a8:find("gate",1,true)then bb=true ba=true end
if a9 then return false,false end
if ba then return true,bb end
a6=a6.Parent
a7+=1
end
return false,false
end
local function isDetailFixture(a5)
local a6=a5.Parent
if not a6 or not a6:IsA("Model")then return false end
local a7=0
for a8,a9 in ipairs(a6:GetChildren())do
if a9~=a5 and a9:IsA("BasePart")and#a9:GetChildren()==0 then
for ba,bb in ipairs(tokens(a9.Name))do
if aI[bb]or aI[singular(bb)]then
a7+=1
break
end
end
if a7>=2 then return true end
end
end
return false
end
local function checkNameCandidate(a5)
local a6=tostring(a5.Name or"")
local a7=tokens(a6)
local a8=string.lower(a6)
if an[a8]or an[singular(a8)]then return end
local a9=conceptOfText(a6)
local ba=false
local bb,bc=false,false
local bd,be=nil,nil
for bf,w in ipairs(a7)do
local x=singular(w)
if ao[w]or ao[x]then ba=true end
if w=="gun"or w=="pistol"or w=="rifle"or w=="weapon"then bb=true end
if w=="part"or w=="parts"or x=="part"or w=="piece"then bc=true end
if al[w]or al[x]then bd=bd or w end
if am[w]or am[x]then be=be or w end
end
if not bd and bb and bc then bd="gunpart"end
local bf=ba and(a8:find("handle",1,true)or a8:find("screw",1,true)or a8:find("panel",1,true)or a8:find("craftingbench",1,true)or a8:find("workbench",1,true)or a8:find("keyboard",1,true)or a8:find("keyslot",1,true)or a8:find("keyhole",1,true)or a8:find("peg",1,true)or a8:find("pin",1,true)or a8:find("holder",1,true)or a8:find("bracket",1,true)or a8:find("mount",1,true)or a8:find("knob",1,true))
if bf then
bd=nil
be=nil
a9=nil
end
if a9 then bd=bd or a9 end
local w=nil
if a6:find("[\128-\255]")and not a9 then
for x,y in ipairs(ap)do if a6:find(y,1,true)then w=y break end end
if w then bd=bd or w end
end
if not(bd or be or w)then return end
if isCraftFixture(a5)then return end
if(a9=="charm"or bd=="charm"or(w and aq[w]))and isVehicleFixture(a5)then return end
local x=getRoot(a5)
local y=false
if x~=a5 then
local z,A=classifyRoot(x)
if A and not z then
bd=nil be=nil w=nil a9=nil
return
end
if z then y=true end
end
if not(bd or be or w)then return end
local z,A=getBounds(x)
if not A then return end
if math.max(A.X,A.Y,A.Z)>10 then return end
if not hasVisiblePart(x)then return end
local B=nil
local C=nil
local D=a5.Parent
local E=0
while D and D~=workspace and D~=game and E<5 do
local F=lower(D.Name)
for G,H in ipairs(tokens(D.Name))do
local I=singular(H)
if aE[H]or aE[I]then B=B or D.Name end
if aF[H]or aF[I]then C=C or D.Name end
end
if F:find("loot",1,true)or F:find("drawer",1,true)then C=C or D.Name end
D=D.Parent
E+=1
end
local F,G=taskInfoForName(a6,a9)
local H=F~=nil
if not H then
for I,J in ipairs(a7)do
if a1[J]or a1[singular(J)]then H=true break end
end
end
if w and a1[w]then H=true end
if isDetailFixture(a5)and not(H or B or y)then return end
local I=a9 or w or bd
if I and(aJ[I]or aJ[singular(I)])and not(H or B or y)then
return
end
local J,K=nearFixtureInfo(a5)
if K then return end
if J and not H then return end
if C and not H and not aG[a9 or""]and ak.config.Strict~=false then return end
local L=ak.langText or aX.en
if bd or w then
local M=58
local N="名称:"..(w or bd)
if hasVisiblePart(a5)then M+=10 N..="+可见"end
if H then M+=15 N..="+任务词"end
if y then M+=10 N..="+容器内"end
if B then M+=20 N..="+物品目录"end
local O=clip(a5.Name,36)
if F then
O=F
elseif x~=a5 and x.Name~=""and not x.Name:match("^Part")and not x.Name:match("^Model")and not x.Name:match("^MeshPart")then
for P,Q in ipairs(tokens(x.Name))do
if al[Q]or am[Q]then O=clip(x.Name,36)break end
end
end
local P=(H and(L.target.." · ")or(L.item.." · "))..O
addCandidate(a5,math.min(M,100),P,N,"name",{task=H,concept=G or a9,display=F})
elseif be and(H or(ak.config.Strict==false and(B or y)))then
local M=50
local N="名称:"..be
if hasVisiblePart(a5)then M+=10 N..="+可见"end
if H then M+=15 N..="+任务词"end
if y then M+=10 N..="+容器内"end
if B then M+=20 N..="+物品目录"end
local O=F or clip(a5.Name,36)
local P=(H and(L.target.." · ")or(L.item.." · "))..O
addCandidate(a5,math.min(M,100),P,N,"name",{task=H,concept=G or a9,display=F})
end
end
local function scanOnce(a5)
a0.candidates={}
a0.byRoot={}
a0.seenTag={}
readTaskGui()
local a6=0
local a7=workspace:GetDescendants()
local a8=os.clock()
for a9=1,#a7 do
local ba=a7[a9]
a6+=1
local bb=ba.ClassName
if bb=="Highlight"then
if ba.Enabled then
local bc=ba.Adornee or ba.Parent
if bc and(bc:IsA("BasePart")or bc:IsA("Model")or bc:IsA("Tool"))and not isNoiseAncestor(bc)and not isNoiseAncestor(ba)then
local bd=tokens(ba.Name)
local be,bf=false,nil
local w=false
for x,y in ipairs(bd)do
local z=singular(y)
if au[y]or au[z]then w=true end
if as[y]or as[z]then be=true bf=y end
end
local x=false
for y,z in ipairs(tokens(bc.Name))do
local A=singular(z)
if av[z]or av[A]then x=true break end
end
if be and not w and not x then
local y,z=70,"高亮线索:"..clip(ba.Name,24)
local A=false
for B,C in ipairs(tokens(bc.Name))do
local D=singular(C)
if aw[C]or aw[D]then A=true end
end
local B,C=pcall(ag.GetTags,ag,bc)
if B and type(C)=="table"then
for D,E in ipairs(C)do
local F=lower(E)
if aw[F]or F=="searchable"or F=="drawer"then A=true end
end
end
if A then y+=15 z..="+容器"end
local D=false
for E,F in ipairs(bd)do
local G=singular(F)
if a1[F]or a1[G]or((F=="part"or G=="part")and(a1.part or a1.parts or a1.gun))then
D=true
break
end
end
if D then y+=10 z..="+任务词"end
local E=ak.langText or aX.en
local F=conceptOfText(ba.Name)
if not F then F=conceptOfText(bc.Name)end
if not(F=="charm"and isVehicleFixture(bc))then
local G=F and ak.taskConceptDisplay[F]or nil
local H=G or(F and clip(bc.Name,24))or nil
local I
if G then
I=E.target.." · "..G.." · "..clip(ba.Name,20)
y+=5
elseif F then
I=E.item.." · "..H.." · "..clip(ba.Name,20)
y+=5
else
I=E.clue.." · "..clip(ba.Name,24)
end
addCandidate(bc,math.min(y,100),I,z,"hint",{task=G~=nil,concept=F,display=H})
end
end
end
end
elseif bb=="ProximityPrompt"then
if ba.Enabled then
local bc=lower(ba.ActionText)
local bd=tokens(ba.ActionText)
local be=false
for bf,w in ipairs(bd)do if aD[w]then be=true end end
local bf=false
for w,x in ipairs(aB)do
if bc==x or bc:find("^"..x:gsub(" ","%%s+").."%f[%A]")then bf=true break end
end
if not bf then
for w,x in ipairs(aC)do
if bc:find(x,1,true)then bf=true break end
end
end
if bf and not be then
local w=ba.Parent
if w and(w:IsA("BasePart")or w:IsA("Model")or w:IsA("Attachment"))then
local x=w
if x:IsA("Attachment")and x.Parent then x=x.Parent end
local y,z=70,"拾取提示:"..clip(ba.ActionText,18)
local A=conceptOfText(ba.ObjectText.." "..w.Name)
for B,C in ipairs(tokens(ba.ObjectText))do
if al[C]or al[singular(C)]or am[C]or am[singular(C)]then y+=10 z..="+物品名"break end
end
if A then y+=10 z..="+概念"end
for B,C in ipairs(tokens(w.Name))do
if a1[C]or a1[singular(C)]then y+=10 z..="+任务词"break end
end
local B=A and ak.taskConceptDisplay[A]or nil
if B then y+=10 z..="+任务词"end
local C=ak.langText or aX.en
local D=B or(ba.ObjectText~=""and clip(ba.ObjectText,32)or(w.Name~=""and clip(w.Name,32)or"?"))
addCandidate(x,math.min(y,100),C.prompt.." · "..D,z,"prompt",{task=B~=nil,concept=A,display=B})
end
end
if isSearchAction(ba.ActionText)then
local w=containerRootOf(ba.Parent)
if w then
local x=ak.langText or aX.en
addCandidate(w,60,x.search.." · "..clip(w.Name,30),"搜索提示:"..clip(ba.ActionText,16),"search")
end
end
end
elseif bb=="Tool"then
if ba:IsDescendantOf(workspace)and not(ai and ai.Character and ba:IsDescendantOf(ai.Character))then
local bc,bd=82,"Tool可拾取"
local be=conceptOfText(ba.Name)
local bf=be and ak.taskConceptDisplay[be]or nil
for w,x in ipairs(tokens(ba.Name))do
if a1[x]or a1[singular(x)]then bc+=10 bd..="+任务词"break end
end
if bf then bc+=10 bd..="+任务词"end
local w=ak.langText or aX.en
addCandidate(ba,math.min(bc,100),(bf and(w.target.." · "..bf)or(w.item.." · "..clip(ba.Name,36))),bd,"tool",{task=bf~=nil,concept=be,display=bf})
end
elseif bb=="Model"or ba:IsA("BasePart")then
if bb=="Model"then
local bc=ba:GetAttributes()
for bd,be in pairs(bc)do
if aA[lower(bd)]and be~=nil and be~=false and be~=""then
local bf=conceptOfText(ba.Name)
local w=bf and ak.taskConceptDisplay[bf]or nil
local x=ak.langText or aX.en
addCandidate(ba,90,x.target.." · "..(w or clip(ba.Name,36)),"属性:"..clip(bd,18),"attr",{task=true,concept=bf,display=w})
break
end
end
for bd,be in pairs(bc)do
local bf=lower(bd)
if(bf:find("search",1,true)or bf:find("rummage",1,true))and be~=nil and be~=false and be~=""then
local w=ak.langText or aX.en
addCandidate(ba,60,w.search.." · "..clip(ba.Name,30),"属性:"..clip(bd,16),"search")
break
end
end
end
if isSearchThing(ba.Name)then
local bc=containerRootOf(ba)
if bc then
local bd=ak.langText or aX.en
addCandidate(bc,60,bd.search.." · "..clip(bc.Name,30),"搜索标记:"..clip(ba.Name,16),"search")
end
end
checkNameCandidate(ba)
end
if a9%24==0 and os.clock()-a8>0.002 then
task.wait()
if not ak.enabled or ak.gen~=a5 then return nil end
a8=os.clock()
end
end
for a9,ba in ipairs(ay)do
for bb,bc in ipairs({ba,string.lower(ba)})do
local bd,be=pcall(ag.GetTagged,ag,bc)
if bd and type(be)=="table"then
for bf,w in ipairs(be)do
if not a0.seenTag[w]and w:IsDescendantOf(workspace)and(w:IsA("BasePart")or w:IsA("Model")or w:IsA("Tool"))then
a0.seenTag[w]=true
local x,y=86,"标签:"..clip(bc,20)
local z=conceptOfText(w.Name)
local A=z and ak.taskConceptDisplay[z]or nil
for B,C in ipairs(tokens(w.Name))do
if a1[C]or a1[singular(C)]then x+=10 y..="+任务词"break end
end
if A then x+=10 y..="+任务词"end
local B=ak.langText or aX.en
addCandidate(w,math.min(x,100),(A and(B.target.." · "..A)or(B.item.." · "..clip(w.Name,36))),y,"tag",{task=A~=nil,concept=z,display=A})
end
end
end
end
end
for a9,ba in ipairs({"Searchable","SearchContainer","SearchableContainer","Search","SearchTab","Rummage","Rummageable"})do
for bb,bc in ipairs({ba,string.lower(ba)})do
local bd,be=pcall(ag.GetTagged,ag,bc)
if bd and type(be)=="table"then
for bf,w in ipairs(be)do
if w:IsDescendantOf(workspace)and(w:IsA("BasePart")or w:IsA("Model"))then
local x=containerRootOf(w)
if x then
local y=ak.langText or aX.en
addCandidate(x,60,y.search.." · "..clip(x.Name,30),"标签:"..clip(bc,20),"search")
end
end
end
end
end
end
ak.scanned=a6
local a9={}
for ba,bb in ipairs(a0.candidates)do
if bb.score>=45 then a9[#a9+1]=bb end
end
table.sort(a9,function(ba,bb)return ba.score>bb.score end)
return a9
end
local a5
do
local a6,a7=pcall(function()return gethui and gethui()end)
if a6 and a7 then a5=a7 else a5=game:GetService("CoreGui")end
end
local function u2(a6,a7)return UDim2.fromOffset(a6,a7)end
local function evis(a6,a7)
if a6 and a6.Visible~=a7 then pcall(function()a6.Visible=a7 end)end
end
local function setp(a6,a7,a8)a6[a7]=a8 end
local function esv(a6,a7,a8)
if a6 then pcall(setp,a6,a7,a8)end
end
local function mkFrame(a6,a7)
local a8=Instance.new("Frame")
a8.BorderSizePixel=0
a8.BackgroundTransparency=a7 and 0 or 1
a8.Active=false
a8.Parent=a6
return a8
end
local function mkText(a6,a7)
local a8=Instance.new("TextLabel")
a8.BackgroundTransparency=1
a8.BorderSizePixel=0
a8.AnchorPoint=Vector2.new(0.5,0.5)
a8.Text=""
a8.RichText=false
a8.TextWrapped=false
a8.Font=a7 or Enum.Font.GothamBold
a8.TextStrokeColor3=Color3.new(0,0,0)
a8.TextStrokeTransparency=0
a8.Visible=false
a8.Parent=a6
return a8
end
local a6,a7,a8,a9=nil,nil,{},"WuScript_ItemESP_Engine"
local function makeScene()
local ba={cur={},objs={}}
local function reg(bb)ba.objs[#ba.objs+1]=bb return bb end
ba.shadow=reg(mkFrame(a6))
local bb=Instance.new("UIStroke")
bb.Color=Color3.new(0,0,0)
bb.Thickness=3
bb.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
bb.Parent=ba.shadow
ba.shadowStroke=bb
ba.fill=reg(mkFrame(a6,true))
ba.fill.BackgroundColor3=aN
ba.fill.BackgroundTransparency=0.93
ba.box=reg(mkFrame(a6))
local bc=Instance.new("UIStroke")
bc.Color=aN
bc.Thickness=1
bc.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
bc.Parent=ba.box
ba.boxStroke=bc
ba.corners={}
for bd=1,8 do
local be=reg(mkFrame(a6,true))
ba.corners[bd]=be
end
ba.name=reg(mkText(a6,Enum.Font.GothamBold))
ba.dist=reg(mkText(a6,Enum.Font.GothamMedium))
ba.arrow=reg(mkText(a6,Enum.Font.GothamBold))
ba.arrow.Text="▲"
ba.arrow.Size=u2(26,26)
ba.arrow.TextSize=20
ba.hl=Instance.new("Highlight")
ba.hl.Name="WuItemESPGlow"
ba.hl.Enabled=false
ba.hl.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
ba.hl.Parent=a7
ba.hideAll=function()
evis(ba.box,false);evis(ba.shadow,false);evis(ba.fill,false)
for bd=1,8 do evis(ba.corners[bd],false)end
evis(ba.name,false);evis(ba.dist,false);evis(ba.arrow,false)
if ba.hl and ba.hl.Enabled then pcall(function()ba.hl.Enabled=false end)end
ba.root=nil
end
ba.destroy=function()
for bd,be in ipairs(ba.objs)do pcall(function()be:Destroy()end)end
if ba.hl then pcall(function()ba.hl:Destroy()end)end
end
ba.hideAll()
return ba
end
local function ensureGui()
if a6 and a6.Parent then return end
a6=Instance.new("ScreenGui")
a6.Name="WuScript_ItemESP"
a6.IgnoreGuiInset=true
a6.ResetOnSpawn=false
a6.DisplayOrder=6
a6.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
a6.Parent=a5
pcall(function()if syn and syn.protect_gui then syn.protect_gui(a6)end end)
a7=workspace:FindFirstChild("__WuItemESP")
if not a7 then
a7=Instance.new("Folder")
a7.Name="__WuItemESP"
a7.Parent=workspace
end
a8={}
end
local function getActiveList(ba)
local bb=ak.config
local bc=bb.Strict~=false
local bd=bc and 65 or 45
local be,bf={},{}
for w,x in ipairs(ak.candidates)do
local y=x.kind
if y=="hint"and bb.ShowHints==false then
elseif y=="prompt"and bb.ShowPrompts==false then
elseif y=="search"then
if bb.ShowSearch~=false and x.score>=50 then
bf[#bf+1]=x
end
elseif x.score>=bd then
be[#be+1]=x
end
end
if ba then
table.sort(bf,function(w,x)
if not w.pos or not x.pos then return w.score>x.score end
return(w.pos-ba).Magnitude<(x.pos-ba).Magnitude
end)
end
local w={}
for x,y in ipairs(be)do w[#w+1]=y end
for x,y in ipairs(bf)do w[#w+1]=y end
return w
end
local function colorFor(ba)
if ba=="hint"then return aL end
if ba=="prompt"then return aM end
if ba=="search"then return aO end
return aN
end
local function updateScene(ba,bb,bc,bd,be,bf,w)
local x=bb.root
if not x or not x.Parent or not x:IsDescendantOf(workspace)then
ba.hideAll()
return
end
local y,z=getBounds(x)
if not y or not z then ba.hideAll()return end
local A=y.Position
local B=(A-be).Magnitude
local C=math.max(tonumber(bf.MaxDistance)or 1000,50)
if B>C then ba.hideAll()return end
local D=colorFor(bb.kind)
local E=math.clamp((C-B)/math.max(C*0.18,1),0,1)
local F=0.95
local G,H,I=z.X*0.5,z.Y*0.5,z.Z*0.5
local J,K,L,M=math.huge,math.huge,-math.huge,-math.huge
local N=0
for O,P in ipairs({-1,1})do
for Q,R in ipairs({-1,1})do
for S,T in ipairs({-1,1})do
local U=y*Vector3.new(G*P,H*R,I*T)
local V=bc:WorldToViewportPoint(U)
if V.Z>0.1 then
N+=1
if V.X<J then J=V.X end
if V.X>L then L=V.X end
if V.Y<K then K=V.Y end
if V.Y>M then M=V.Y end
end
end
end
end
local O=N>0 and L>J and M>K
if O then
local P,Q=L-J+6,M-K+6
J-=3;K-=3
if P<10 then local R=(J+L)*0.5 J=R-5 P=10 end
if Q<10 then local R=(K+M)*0.5 K=R-5 Q=10 end
local R,S=J,K
local T,U=R+P,S+Q
if T<-50 or R>bd.X+50 or U<-50 or S>bd.Y+50 then
O=false
end
if O then
ba.root=x
local V=math.clamp(0.25+E*0.75,0,1)*F
if ba.hl then
local W=bf.ShowHighlight~=false and(x:IsA("BasePart")or x:IsA("Model"))
if W then
pcall(function()
ba.hl.Adornee=x
ba.hl.FillColor=D
ba.hl.OutlineColor=D:Lerp(Color3.new(1,1,1),0.22)
ba.hl.FillTransparency=math.clamp(1-E*0.32,0,1)
ba.hl.OutlineTransparency=math.clamp(1-E*0.95,0,1)
ba.hl.Enabled=true
end)
elseif ba.hl.Enabled then
esv(ba.hl,"Enabled",false)
end
end
evis(ba.fill,true)
esv(ba.fill,"Position",u2(R,S))
esv(ba.fill,"Size",u2(P,Q))
esv(ba.fill,"BackgroundColor3",D)
esv(ba.fill,"BackgroundTransparency",1-V*0.11)
evis(ba.box,true);evis(ba.shadow,true)
esv(ba.box,"Position",u2(R,S))
esv(ba.box,"Size",u2(P,Q))
esv(ba.boxStroke,"Color",D)
esv(ba.boxStroke,"Thickness",1)
esv(ba.boxStroke,"Transparency",1-V*0.55)
esv(ba.shadow,"Position",u2(R,S))
esv(ba.shadow,"Size",u2(P,Q))
esv(ba.shadowStroke,"Thickness",3)
esv(ba.shadowStroke,"Transparency",1-V*0.25)
local W=math.clamp(math.min(P,Q)*0.24,5,16)
for X=1,8 do
local Y=ba.corners[X]
evis(Y,true)
local Z,_,bg,bh
if X==1 then Z,_,bg,bh=R,S,W,2
elseif X==2 then Z,_,bg,bh=R,S,2,W
elseif X==3 then Z,_,bg,bh=T-W,S,W,2
elseif X==4 then Z,_,bg,bh=T-2,S,2,W
elseif X==5 then Z,_,bg,bh=R,U-2,W,2
elseif X==6 then Z,_,bg,bh=R,U-W,2,W
elseif X==7 then Z,_,bg,bh=T-W,U-2,W,2
else Z,_,bg,bh=T-2,U-W,2,W end
esv(Y,"Position",u2(Z,_))
esv(Y,"Size",u2(bg,bh))
esv(Y,"BackgroundColor3",D)
esv(Y,"BackgroundTransparency",1-V*0.96)
end
local bg=bf.ShowNames~=false
evis(ba.name,bg)
if bg then
esv(ba.name,"Position",u2(R+P*0.5,S-11))
esv(ba.name,"Size",u2(280,18))
esv(ba.name,"TextSize",14)
esv(ba.name,"Text",bb.label)
esv(ba.name,"TextColor3",Color3.new(1,1,1):Lerp(D,0.35))
esv(ba.name,"TextTransparency",1-V)
esv(ba.name,"TextStrokeTransparency",1-V*0.82)
end
local bh=bf.ShowDistance~=false
evis(ba.dist,bh)
if bh then
esv(ba.dist,"Position",u2(R+P*0.5,U+10))
esv(ba.dist,"Size",u2(140,16))
esv(ba.dist,"TextSize",12)
esv(ba.dist,"Text",bb.kind=="search"and string.format("%dm",math.floor(B+0.5))or string.format("%dm · %d%%",math.floor(B+0.5),bb.score))
esv(ba.dist,"TextColor3",Color3.fromRGB(225,231,244))
esv(ba.dist,"TextTransparency",1-V*0.92)
esv(ba.dist,"TextStrokeTransparency",1-V*0.78)
end
evis(ba.arrow,false)
return
end
end
if w==false then ba.hideAll()return end
evis(ba.box,false);evis(ba.shadow,false);evis(ba.fill,false);evis(ba.name,false)
for bg=1,8 do evis(ba.corners[bg],false)end
if ba.hl and ba.hl.Enabled then esv(ba.hl,"Enabled",false)end
ba.root=x
local bg=bc:WorldToViewportPoint(A)
local bh=Vector2.new(bg.X-bd.X/2,bg.Y-bd.Y/2)
if bg.Z<0 then bh=-bh end
if bh.Magnitude<0.001 then bh=Vector2.new(0,1)end
local P=bh.Unit
local Q=(bd.X/2-30)/math.max(math.abs(P.X),1e-4)
local R=(bd.Y/2-30)/math.max(math.abs(P.Y),1e-4)
local S=math.min(Q,R)
local T,U=bd.X/2+P.X*S,bd.Y/2+P.Y*S
evis(ba.arrow,true)
esv(ba.arrow,"Position",u2(T,U))
esv(ba.arrow,"Rotation",math.deg(math.atan2(P.Y,P.X))+90)
esv(ba.arrow,"TextColor3",D)
esv(ba.arrow,"TextTransparency",1-math.clamp(0.45+E*0.5,0,1))
esv(ba.arrow,"TextStrokeTransparency",0.35)
evis(ba.dist,bf.ShowDistance~=false)
if bf.ShowDistance~=false then
esv(ba.dist,"Position",u2(T,U+18))
esv(ba.dist,"Size",u2(140,16))
esv(ba.dist,"TextSize",11)
esv(ba.dist,"Text",string.format("%dm",math.floor(B+0.5)))
esv(ba.dist,"TextColor3",Color3.fromRGB(235,238,248))
esv(ba.dist,"TextTransparency",0.25)
esv(ba.dist,"TextStrokeTransparency",0.4)
end
end
local function renderAll()
local ba=workspace.CurrentCamera
if not ba then return end
local bb=ba.ViewportSize
local bc=ba.CFrame.Position
local bd=ak.config
local be=os.clock()
if ak.listSrc~=ak.candidates or be-(ak.listAt or 0)>0.25 then
ak.list,ak.listSrc,ak.listAt=getActiveList(bc),ak.candidates,be
end
local bf=ak.list
local bg=0
local bh=false
for w=1,#bf do
if bg>=24 then break end
local x=bf[w]
bg+=1
local y=a8[bg]
if not y then y=makeScene()a8[bg]=y end
local z=true
if x.kind=="search"then
if bh then z=false else bh=true end
end
updateScene(y,x,ba,bb,bc,bd,z)
end
for w=bg+1,#a8 do
a8[w].hideAll()
end
ak.shown=bg
end
local function cleanup()
local ba=ak
ba.enabled=false
ba.gen=ba.gen+1
if ba.cleanup==cleanup then ba.cleanup=nil end
pcall(function()af:UnbindFromRenderStep(a9)end)
for bb,bc in ipairs(a8 or{})do
local bd,be=pcall(bc.destroy)
if not bd then ba.lastError=tostring(be)end
end
a8={}
if a6 then pcall(function()a6:Destroy()end)a6=nil end
if a7 then pcall(function()a7:Destroy()end)a7=nil end
ba.candidates={}
ba.candidateCount=0
ba.shown=0
ba.list,ba.listSrc=nil,nil
end
ak.cleanup=cleanup
local function start()
if ak.enabled then cleanup()end
local ba=getgenv and getgenv().__WU_SEARCH_ESP
if type(ba)=="table"and type(ba.stop)=="function"then pcall(ba.stop)end
ak.enabled=true
ak.gen=ak.gen+1
local bb=ak.gen
ak.candidates={}
ak.candidateCount=0
ak.lastError=nil
ensureGui()
af:BindToRenderStep(a9,Enum.RenderPriority.Camera.Value+3,function()
if not ak.enabled or ak.gen~=bb then return end
local bc,bd=pcall(renderAll)
if not bc then ak.lastError=tostring(bd)end
end)
task.spawn(function()
while ak.enabled and ak.gen==bb do
local bc=os.clock()
local bd,be=pcall(scanOnce,bb)
if not bd then
ak.lastError=tostring(be)
elseif be and ak.enabled and ak.gen==bb then
ak.candidates=be
ak.candidateCount=#be
elseif not ak.enabled or ak.gen~=bb then
break
end
ak.lastScanMs=math.floor((os.clock()-bc)*1000+0.5)
task.wait(3)
end
end)
end
ak.start=start
ak.stop=cleanup
return ak
end
local ae=__wuItemEspModule()
reg({
id="item_esp",name="目标物品透视",category="视觉",
desc="通用目标物品 ESP：任务物品 / 高亮线索 / 拾取提示 / 可搜索柜子与篮子 / 柜内翻出符纸；自动适配语言与多地图过滤，默认严格模式不乱标",
config={
MaxDistance=1000,Strict=true,ShowSearch=true,
},
settings={
{key="MaxDistance",type="slider",text="最大显示距离",min=100,max=5000,step=50,default=1000},
{key="Strict",type="toggle",text="严格模式（不乱标）",default=true},
{key="ShowSearch",type="toggle",text="显示可搜索容器",default=true},
},
enable=function(af)
for ag,ah in pairs(af.Config or{})do if ae.config[ag]~=nil then ae.config[ag]=ah end end
ae.start()
end,
onConfig=function(af,ag,ah)
if ae.config[ag]~=nil then ae.config[ag]=ah end
end,
disable=function()ae.stop()end,
})
end
reg({
id="plr_target",name="目标玩家",category="实用工具",kind="action",actionText="刷新名单",quiet=true,
config={Target="（无）"},
settings={{key="Target",type="dropdown",text="选择玩家",values=playerOptions,default="（无）"}},
onConfig=function(ae,af,ag)if af=="Target"then local ah=tostring(ag or"");ad=(ah=="（无）")and""or ah end end,
enable=function()q.push("玩家",#playerNames().." 人："..table.concat(playerNames(),", "):sub(1,80),"info")end,
})
reg({id="fling_one",name="甩飞选中",category="实用工具",kind="action",actionText="甩飞",
enable=function()
local ae=findP(ad);if not ae then error("未选玩家")end
local af=getgenv().WuSkidFling;if type(af)~="function"then error("甩飞未就绪")end
af(ae)
end})
reg({id="fling_all",name="甩飞全部",category="实用工具",kind="action",actionText="甩飞全部",
enable=function()
local ae=getgenv().WuSkidFling;if type(ae)~="function"then error("甩飞未就绪")end
for af,ag in ipairs(a:GetPlayers())do if ag~=g then pcall(ae,ag)end end
end})
reg({id="spectate",name="观战玩家",category="实用工具",kind="action",actionText="观战",
enable=function()
local ae=findP(ad);local af=ae and ae.Character and ae.Character:FindFirstChildOfClass("Humanoid")
if not af then error("无效目标")end
workspace.CurrentCamera.CameraSubject=af
end})
reg({id="unspectate",name="取消观战",category="实用工具",kind="action",actionText="回自己",
enable=function()
local ae=g.Character and g.Character:FindFirstChildOfClass("Humanoid")
if ae then workspace.CurrentCamera.CameraSubject=ae end
end})
reg({id="goto_plr",name="传送到玩家",category="实用工具",kind="action",actionText="传送",
enable=function()
local ae=findP(ad);local af,ag=rootOf(),ae and ae.Character and ae.Character:FindFirstChild("HumanoidRootPart")
if not(af and ag)then error("无效目标")end
af.CFrame=ag.CFrame*CFrame.new(0,0,3)
end})
reg({id="bring_plr",name="拉玩家过来",category="实用工具",kind="action",actionText="拉过来",
enable=function()
local ae=findP(ad);local af,ag=rootOf(),ae and ae.Character and ae.Character:FindFirstChild("HumanoidRootPart")
if not(af and ag)then error("无效目标")end
pcall(function()ag.CFrame=af.CFrame*CFrame.new(0,0,-3)end)
end})
reg({id="loop_tp",name="循环传送",category="实用工具",
enable=function(ae)
ae.maid:Give(b.Heartbeat:Connect(function()
local af=findP(ad);local ag,ah=rootOf(),af and af.Character and af.Character:FindFirstChild("HumanoidRootPart")
if ag and ah then ag.CFrame=ah.CFrame*CFrame.new(0,0,3)end
end))
end,
disable=function(ae)ae.maid:Clean()end})
local ae={
{"F3X建造工具","https://rawscripts.net/raw/Universal-Script-F3X-Building-Tools-14358"},
{"FE变身中心","https://you.whimper.xyz/UFE.lua"},
{"动画中心","https://raw.githubusercontent.com/Bac0nHck/Scripts/refs/heads/main/Animation%20Changer"},
{"死亡笔记","https://raw.githubusercontent.com/dingding123hhh/tt/main/%E6%AD%BB%E4%BA%A1%E7%AC%94%E8%AE%B0"},
{"虚拟键盘1","https://gist.githubusercontent.com/RedZenXYZ/4d80bfd70ee2700dd7288dd8343b1d5c/raw"},
{"虚拟键盘2","https://raw.githubusercontent.com/Xxtan31/Ata/main/deltakeyboard.txt"},
{"Hitbox扩展器","https://pastefy.app/ItfO0tdg/raw"},
{"假卡顿","https://raw.githubusercontent.com/GhostPlayer352/Test4/main/FakeLag"},
{"爬墙","https://pastebin.com/raw/zXk4Rq2r"},
{"物体起飞","https://raw.githubusercontent.com/BOOSBS/ajduoxc/refs/heads/main/flypart"},
{"刷道具","https://pastebin.com/raw/wT1aKD4B"},
{"翻译脚本","https://raw.githubusercontent.com/JsYb666/Item/refs/heads/main/Translate"},
{"聊天画图","https://raw.githubusercontent.com/ocfi/Draw-To-Chat-Obfuscated/main/main.lua"},
{"隐身","https://pastebin.com/raw/3Rnd9rHf"},
{"飞车","https://pastebin.com/raw/gNqZiexm"},
}
for af,ag in ipairs(ae)do
reg({
id="exttool_"..af,name=ag[1],category="实用工具",kind="action",actionText="加载",once=true,
enable=function()
local ah=game:HttpGet(ag[2])
assert(type(ah)=="string"and#ah>40,"下载失败")
local ai,aj=loadstring(ah);assert(ai,aj);ai()
end,
})
end
local af={
{"1. tsb脚本","https://raw.githubusercontent.com/ATrainz/Phantasm/refs/heads/main/Games/TSB.lua"},
{"2. 内脏与黑火药4.1","https://raw.githubusercontent.com/wzhxll/Invincible-Willow-Leaf/refs/heads/main/Skin%20HUB%204.1.lua"},
{"3. doors最佳剧本","https://raw.githubusercontent.com/bocaj111004/Abysall/refs/heads/main/Loader.luau"},
{"4. 被遗弃","https://raw.githubusercontent.com/zxcursedsocute/Forsaken-Script/refs/heads/main/lua"},
{"5. 动物医院","https://api.jnkie.com/api/v1/luascripts/public/41ab9a9e551bf53a0d4f1b9a9ee06c3f3a63270cf961c9d25e9ec6de1e941809/download"},
{"6. 储存猎人:开发世界","https://api.jnkie.com/api/v1/luascripts/public/41ab9a9e551bf53a0d4f1b9a9ee06c3f3a63270cf961c9d25e9ec6de1e941809/download"},
{"7. 彩虹朋友","https://wilonity.xyz/script-hub.lua"},
{"8. 暴力区","https://api.jnkie.com/api/v1/luascripts/public/41ab9a9e551bf53a0d4f1b9a9ee06c3f3a63270cf961c9d25e9ec6de1e941809/download"},
{"9. 竞争对手","https://raw.githubusercontent.com/imshrak/rivals/refs/heads/main/main"},
{"10. 狙击竞技场","https://raw.githubusercontent.com/imshrak/sniperarena/main/menu"},
{"11. 出售柠檬","https://raw.githubusercontent.com/tempvoxels-web/Sell-Lemons/refs/heads/main/unobfus-sell-lemons-v1.lua"},
{"12. 养鸡场","https://pastefy.app/qBmAubwR/raw"},
{"13. the mimic","https://wilonity.xyz/script-hub.lua"},
{"14. 已追捕","https://raw.githubusercontent.com/ATGFAIL/ATGHub/main/Dark-Deception-Hunted.lua"},
{"15. 一键点击","https://raw.githubusercontent.com/ishakkakosik/FluxX/refs/heads/main/FluxX.lua"},
{"16. 驾驶帝国","https://raw.githubusercontent.com/Kenniel123/Axonic-Driving-Empire/refs/heads/main/Axonic%20Driving%20Empire"},
{"17. 刀战竞技场","https://pastefy.app/iizD2kA3/raw"},
{"18. 军火库","https://trace-host.vercel.app/trace.lua"},
{"19. 进击泰坦革命","https://raw.githubusercontent.com/TITANIC-HUB/THUB/main/Loader.lua"},
{"20. 吃播游戏","https://api.jnkie.com/api/v1/luascripts/public/41ab9a9e551bf53a0d4f1b9a9ee06c3f3a63270cf961c9d25e9ec6de1e941809/download"},
{"22. +1速度逃离键盘","https://pastebin.com/raw/JML4K8L8"},
{"23. 学乱","https://api.jnkie.com/api/v1/luascripts/public/41ab9a9e551bf53a0d4f1b9a9ee06c3f3a63270cf961c9d25e9ec6de1e941809/download"},
{"24. nico的下一个机器人","https://gist.githubusercontent.com/olivernodex/e77feda9ee5cafac0a0a26d63ecbad5e/raw/NicosMenu.lua"},
{"25. 方块侏罗纪自动刷","https://obfuscatorhub.onrender.com/api/8ea6z3xd"},
{"26. 破坏者谜团","https://cdn.cdnpastebin.com/api/paste/XejZw89q/raw"},
{"27. 墨水游戏","https://wilonity.xyz/script-hub.lua"},
{"28. blox fruit","https://raw.githubusercontent.com/Kenniel123/BloxFruits/refs/heads/main/BloxFruits"},
{"29. 监狱人生强力剧本","https://raw.githubusercontent.com/idkazul/b/main/script.lua"},
{"30. 柔术战场","https://raw.githubusercontent.com/elopz-dev/Elopez/refs/heads/main/leakd_obfuscated.lua%20(2).txt"},
{"31. 成长斗兽鸡","https://raw.githubusercontent.com/joustingmatch/Ouroboros/main/loader.lua"},
{"32. 挖掘和清洗","https://raw.githubusercontent.com/joustingmatch/Ouroboros/main/loader.lua"},
{"33. 刀波球","https://raw.githubusercontent.com/joshhhie/rise/refs/heads/main/loader.lua"},
{"34. 圣地亚哥角色扮演","https://raw.githubusercontent.com/Floysy/Roblox-scripts/refs/heads/main/SanDiegoBorderRP.lua"},
{"35. 贪婪的种植者","https://raw.githubusercontent.com/joustingmatch/Ouroboros/main/loader.lua"},
{"36. 在山上采矿","https://raw.githubusercontent.com/joustingmatch/Ouroboros/main/loader.lua"},
{"37. 蓝锁：竞争对手","https://wilonity.xyz/script-hub.lua"},
{"38. 实用篮球","https://gist.githubusercontent.com/Lua-Hemisphere/fce3025e29f51cae9285dbffa436199c/raw/gistfile1.txt"},
{"39. the rake","https://raw.githubusercontent.com/unrexl/Scripts/refs/heads/main/TheRakev2"},
{"40. 森林中的 99 夜","https://raw.githubusercontent.com/caomod2077/Script/refs/heads/main/FoxnameHub.lua"},
{"41. Blox Strike","https://api.jnkie.com/api/v1/luascripts/public/604034a335c161140a71b2aba35d61e3df97b9f3721c2a7e01e99d015222f069/download"},
{"43. 一次尘土飞扬的旅行","https://raw.githubusercontent.com/xelorascripts/aDustyTrip/main/script.lua"},
{"44. 独自在家","https://rawscripts.net/raw/Home-Alone-HORROR-WIP-gui-v1-27061"},
{"45. 刀战","https://raw.githubusercontent.com/AAPVdev/scripts/refs/heads/main/UI_LimbExtender.lua"},
{"46. 偷走一颗蛋","https://raw.githubusercontent.com/joustingmatch/Ouroboros/main/loader.lua"},
{"48. 怪物跑者","https://raw.githubusercontent.com/Bac0nHck/Scripts/refs/heads/main/MonsterRunners.lua"},
{"49. 兵工厂","https://raw.githubusercontent.com/MyxRojav/MYXHUB/refs/heads/main/myxarsenal.lua"},
{"50. 合并核弹","https://raw.githubusercontent.com/genduuu/Merge-A-Nuke/refs/heads/main/obfuscated_firebutton_mergenuke.lua"},
{"51. +1龙卷风逃脱","https://raw.githubusercontent.com/joustingmatch/Ouroboros/main/loader.lua"},
{"52. 钓鱼","https://api.jnkie.com/api/v1/luascripts/public/4fa5547b587b1f3110ad121fd9650a8256ed00c0c73ae49ecf07d2130a206125/download"},
{"57. 狂野西部","https://gitlab.com/soluna-development/api/-/raw/main/src/scripts/The-Wild-West.lua"},
}
for ag,ah in ipairs(af)do
reg({
id="hub_"..ag,name=ah[1],category="游戏脚本",kind="action",actionText="加载",once=true,
enable=function()
local ai=game:HttpGet(ah[2])
assert(type(ai)=="string"and#ai>40,"下载失败")
assert(not ai:find("<!DOCTYPE html>",1,true),"下载失败")
local aj,ak=loadstring(ai);assert(aj,ak);aj()
end,
})
end
end
do
local aa="https://raw.githubusercontent.com/Minions488/--script/refs/heads/main/"
local function inPlace(...)
for ab,ac in ipairs({...})do if game.PlaceId==ac then return true end end
return false
end
local function game_(ab)
local ac="__WU_LOADED_"..ab.id
local ad=reg({
id=ab.id,name=ab.name,desc=ab.desc or"独立项目脚本",category="独立项目",
kind="action",actionText="加载",once=true,keep=true,noRestore=true,quiet=ab.quiet,match=ab.match,
enable=function(ad)
if ab.running and ab.running()then
i[ac]=true
error("运行中")
end
if i[ac]then error("已加载")end
local ae=game:HttpGet(ab.url)
assert(type(ae)=="string"and#ae>100,"下载失败")
assert(not ae:find("<!DOCTYPE html>",1,true),"下载失败")
local af,ag=loadstring(ae)
assert(af,ag or"Lua 编译失败")
i[ac]=true
local ah,ai=pcall(af)
if not ah then i[ac]=nil error(ai,0)end
end,
})
if i[ac]or(ab.running and ab.running())then ad.Enabled=true end
return ad
end
game_({id="g_kaiju",name="Kaiju Alpha",url=aa.."%E5%B7%AB%20ka%20%E6%BA%90%E7%A0%81.txt",match=function()return inPlace(127403135954624,139769003880269)end})
game_({id="g_phone",name="造一部手机",url=aa.."%E9%80%A0%E4%B8%80%E9%83%A8%E6%89%8B%E6%9C%BA%E6%BA%90%E7%A0%81.lua",
match=function()return inPlace(101914705206759)or(g:FindFirstChild("PlayerGui")and g.PlayerGui:FindFirstChild("PhoneTycoonGui")~=nil)end})
game_({id="g_ragdoll",name="破坏布娃娃获得力量",url=aa.."%E7%A0%B4%E5%9D%8F%E4%B8%80%E4%B8%AA%E5%B8%83%E5%A8%83%E5%A8%83%E4%BB%A5%E8%8E%B7%E5%BE%97%E5%8A%9B%E9%87%8F%E6%BA%90%E7%A0%81.lua",
match=function()return inPlace(136950293103590)end})
game_({id="g_bug",name="虫子进化",url=aa.."%E8%99%AB%E5%AD%90%E8%BF%9B%E5%8C%96%E6%BA%90%E7%A0%81.lua",
match=function()
if inPlace(70650894743738)then return true end
local ab=game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
return ab~=nil and ab:FindFirstChild("Attack")~=nil and h:FindFirstChild("Bugs")~=nil
end})
game_({id="g_power",name="力量随机生成",url=aa.."%E5%8A%9B%E9%87%8F%E9%9A%8F%E6%9C%BA%E7%94%9F%E6%88%90%E9%83%A8%E5%88%86%E6%BA%90%E7%A0%81.lua",
match=function()
if inPlace(128683354289764)then return true end
local ab,ac=g:FindFirstChild("PlayerGui"),game:GetService("ReplicatedStorage")
if ab and ab:FindFirstChild("LobbyFramesPlayerGui")then return true end
local ad=ac:FindFirstChild("Shared")
if ad and ad:FindFirstChild("DataService")then return true end
local ae=ac:FindFirstChild("Events")
local af=ae and ae:FindFirstChild("RemoteEvents")
return af~=nil and af:FindFirstChild("RollRequest")~=nil
end})
game_({id="g_fish",name="钓鱼大师",url=aa.."%E9%92%93%E9%B1%BC%E5%A4%A7%E5%B8%88%E6%BA%90%E7%A0%81.lua",
running=function()
local ab=i.__FISH_OBSIDIAN
return i.__FISH_MASTER~=nil and type(ab)=="table"and not ab.Unloaded
end,
match=function()
if inPlace(99925503388128)then return true end
local ab=game:GetService("ReplicatedStorage")
local ac,ad=ab:FindFirstChild("Controllers"),ab:FindFirstChild("Inputs")
return ac~=nil and ac:FindFirstChild("FishingController")~=nil and ad~=nil and ad:FindFirstChild("FishingContext")~=nil
end})
game_({id="g_dontstop",name="不要停下",url=aa.."%E4%B8%8D%E8%A6%81%E5%81%9C%E4%B8%8B%E6%BA%90%E7%A0%81.lua",
match=function()return m.dontStopMatched==true end})
local ab="7808634635c97749ac190a41e1b9caf3"
local function httpReq()
if typeof(request)=="function"then return request end
if typeof(http_request)=="function"then return http_request end
if syn and typeof(syn.request)=="function"then return syn.request end
return nil
end
local function extract(ac,ad,ae)
if ae>8 or type(ac)~="table"then return end
for af,ag in pairs(ac)do
local ah=tostring(af):lower()
local ai=tonumber(ag)
if ai and ai>0 and(ah:find("placeid")or ah=="gameid"or ah:find("universeid"))then ad[ah]=ai
elseif type(ag)=="table"then extract(ag,ad,ae+1)end
end
end
function m.resolveDontStop()
local ac=httpReq()
if not ac then return nil,"执行器没有 request 函数"end
local ad={
Url="https://apis.roblox.com/sharelinks/v1/resolve-link",Method="POST",
Headers={["Content-Type"]="application/json",Accept="application/json",Origin="https://www.roblox.com",Referer="https://www.roblox.com/"},
Body=e:JSONEncode({linkId=ab,linkType="ExperienceDetails"}),
}
local ae,af=pcall(ac,ad)
if not ae or type(af)~="table"then return nil,tostring(af)end
local ag=tonumber(af.StatusCode or af.Status)or 0
if ag==403 then
local ah
for ai,aj in pairs(af.Headers or af.headers or{})do if tostring(ai):lower()=="x-csrf-token"then ah=tostring(aj)end end
if ah then
ad.Headers["X-CSRF-TOKEN"]=ah
ae,af=pcall(ac,ad)
if not ae or type(af)~="table"then return nil,tostring(af)end
ag=tonumber(af.StatusCode or af.Status)or 0
end
end
if ag<200 or ag>=300 then return nil,"HTTP "..ag end
local ah,ai=pcall(function()return e:JSONDecode(af.Body or af.body or"")end)
if not ah then return nil,"返回内容不是有效 JSON"end
local aj={}
extract(ai,aj,0)
local ak,al=aj.placeid or aj.rootplaceid,aj.universeid or aj.gameid
if not ak and not al then return nil,"响应里没有 PlaceId/UniverseId"end
return(ak and game.PlaceId==ak)or(al and game.GameId==al)or false
end
end
r.booting=false
local aa=nil
m.blurSrc={gate=false,ui=false}
m.ios=true
m.glassBlurOn=false
m.glassBlurSize=5
m.glassRimOn=true
m.glassSweepOn=true
m.glassTextCrisp=false
m.animOn=true
m.uiKeys={"glassBlurOn","glassBlurSize","glassRimOn","glassSweepOn","glassTextCrisp","textScale","boldOn","sfxOn","sfxVolume","animOn"}
function m.keep()
for ab,ac in ipairs(m.uiKeys)do o.ui[ac]=m[ac]end
o.save()
end
function m.isShown(ab)
while ab do
if ab:IsA("ScreenGui")then return ab.Enabled end
if ab:IsA("GuiObject")and not ab.Visible then return false end
ab=ab.Parent
end
return false
end
m.loops={}
function m.loopAnim(ab,ac,...)
local ad=m.loops[ab]
if ad then for ae,af in ipairs(ad.tweens)do pcall(function()af:Cancel()end)end end
m.loops[ab]={obj=ac,tweens={...},on=false,gone=0}
if m._loopRunning then return end
m._loopRunning=true
task.spawn(function()
while m.alive do
for ae,af in pairs(m.loops)do
if not af.obj.Parent then
af.gone+=1
if af.gone>12 then
for ag,ah in ipairs(af.tweens)do pcall(function()ah:Cancel()end)end
m.loops[ae]=nil
end
else
af.gone=0
local ag=m.animOn~=false and m.isShown(af.obj)
if ag~=af.on then
af.on=ag
for ah,ai in ipairs(af.tweens)do pcall(function()if ag then ai:Play()else ai:Pause()end end)end
end
end
end
task.wait(0.25)
end
for ae,af in pairs(m.loops)do for ag,ah in ipairs(af.tweens)do pcall(function()ah:Cancel()end)end end
m.loops={}
m._loopRunning=false
end)
end
m._colCount=1
function m.adaptiveCount()
local ab=m.window
local ac=(ab and ab.Root)or m.oasisPanel
if not ac then return 1 end
local ad=ac.Size.X.Offset
if not ad or ad<=0 then ad=ac.AbsoluteSize.X end
return(ad>=600)and 1 or 2
end
function m.applyPageColumns(ab,ac)
local ad=ab and ab.Page
if not ad or not ad.Columns or not ad.Columns[1]or not ad.Columns[2]then return end
local ae=ad.Views or{}
local af=ac..":"..#ae
if ab.WuCols==af then return end
ab.WuCols=af
local ag=ad.Columns
local ah={}
for ai,aj in ipairs(ab.Modules or{})do ah[aj]=ai end
local ai={}
for aj,ak in ipairs(ae)do ai[#ai+1]=ak end
table.sort(ai,function(aj,ak)return(ah[aj.Module]or 9999)<(ah[ak.Module]or 9999)end)
local aj={0,0}
for ak,al in ipairs(ai)do
local am=1
if ac==2 then
local an=al.Module
am=aj[2]<aj[1]and 2 or 1
aj[am]+=60+((an.Expanded and an.Children)and#an.Children*34 or 0)
end
al.Column=am
al.Card.Parent=ag[am]
al.Card.LayoutOrder=ak
end
ag[1].Position=UDim2.new()
if ac==1 then
ag[1].Size=UDim2.fromScale(1,1)
ag[2].Visible=false
else
ag[1].Size=UDim2.new(0.5,-5,1,0)
ag[2].Size=UDim2.new(0.5,-5,1,0)
ag[2].Position=UDim2.new(0.5,5,0,0)
ag[2].Visible=true
end
end
function m.adaptiveColumns(ab)
local ac=m.window
if not ac then return end
local ad=m.adaptiveCount()
if not ab and m._colCount==ad then return end
m._colCount=ad
for ae,af in ipairs(ac.Tabs or{})do
if af.WuAdaptive then pcall(m.applyPageColumns,af,ad)end
end
end
m.langs={
{id="zh",name="中文"},
{id="en",name="English"},
{id="th",name="ไทย"},
{id="vi",name="Tiếng Việt"},
{id="ja",name="日本語"},
{id="ko",name="한국어"},
{id="wy",name="文言文"},
}
m.lang="zh"
m.langItems={}
m.langDict={}
m.langDict={}
m.langDict["en"]={
["趣味功能"]="Fun",
["欢迎"]="Welcome",
["基础功能"]="Basic",
["移动功能"]="Movement",
["视觉"]="Visuals",
["战斗"]="Combat",
["自动化"]="Automation",
["实用工具"]="Utilities",
["服务器"]="Server",
["独立项目"]="Standalone",
["游戏脚本"]="Game Scripts",
["其他功能"]="Others",
["关于"]="About",
["我的"]="Profile",
["欢迎来到 巫 script"]="Welcome to 巫 script",
["关于 巫 script"]="About 巫 script",
["功能一览"]="Features",
["使用提示"]="Tips",
["更新说明"]="Changelog",
["2.7.5 更新"]="2.7.5 Update",
["联系方式"]="Contact",
["作者"]="Author",
["Roblox 账号"]="Roblox account",
["复制 QQ"]="Copy QQ",
["复制 Roblox 账号"]="Copy Roblox",
["复制全部"]="Copy all",
["3D 形象"]="3D Avatar",
["当前查看"]="Viewing",
["状态"]="Status",
["正在玩"]="Playing",
["加入游戏"]="Join game",
["看主页"]="Profile",
["复制名字"]="Copy name",
["查看我的形象"]="View my avatar",
["我的资料"]="My profile",
["显示名称"]="Display name",
["用户名"]="Username",
["账号年龄"]="Account age",
["好友数量"]="Friends",
["当前游戏"]="Current game",
["复制资料"]="Copy profile",
["刷新"]="Refresh",
["好友"]="Friends",
["好友列表"]="Friend list",
["暂无好友数据"]="No friends yet",
["刷新好友"]="Refresh friends",
["控制"]="Control",
["未初始化"]="Not started",
["一键启动"]="Start all",
["停止功能"]="Stop all",
["液态玻璃增强"]="Liquid Glass",
["信息"]="Info",
["快捷键"]="Hotkey",
["复制联系方式"]="Copy contact",
["账号"]="Account",
["重置卡密"]="Reset key",
["卸载脚本"]="Unload script",
["更多界面动画"]="More animations",
["背景图"]="Background",
["字号缩放"]="Text scale",
["加粗字体"]="Bold text",
["音效音量"]="SFX volume",
["像素字体"]="Pixel font",
["@about"]="Welcome to 巫 script — an all-in-one Roblox toolkit built on OasisUI. 9 themes, adjustable font, transparency, radius and animation speed; every module is off by default and can be enabled when needed.",
["@features"]="70+ features across 11 categories: Basic, Movement, Visuals, Fun, Combat, Automation, Utilities, Server, Standalone, Game Scripts and Others. Modules with settings expand extra options.",
["@tips"]="Tap the slim white bar on the left edge to open the UI, press \"-\" to collapse it back; RightShift also toggles. In Settings you can switch 9 themes and fonts (including the pixel font) and tune transparency, radius and animation speed; your layout is saved automatically in the WuScript folder.",
["@update"]="2.7.5: Added the universal Anti-Kick module: blocks local Kick / Shutdown / Destroy calls, captures disconnect reasons and system notices, with optional AFK nudges and client teleport blocking; auto-adapts to executor capabilities.",
}
m.langDict["th"]={
["趣味功能"]="สนุก",
["欢迎"]="ยินดีต้อนรับ",
["基础功能"]="พื้นฐาน",
["移动功能"]="การเคลื่อนที่",
["视觉"]="ภาพ",
["战斗"]="การต่อสู้",
["自动化"]="อัตโนมัติ",
["实用工具"]="เครื่องมือ",
["服务器"]="เซิร์ฟเวอร์",
["独立项目"]="โมดูลแยก",
["游戏脚本"]="สคริปต์เกม",
["其他功能"]="อื่นๆ",
["关于"]="เกี่ยวกับ",
["我的"]="ของฉัน",
["欢迎来到 巫 script"]="ยินดีต้อนรับสู่ 巫 script",
["关于 巫 script"]="เกี่ยวกับ 巫 script",
["功能一览"]="ฟีเจอร์",
["使用提示"]="คำแนะนำ",
["更新说明"]="บันทึกการอัปเดต",
["2.7.5 更新"]="อัปเดต 2.7.5",
["联系方式"]="ติดต่อ",
["作者"]="ผู้พัฒนา",
["Roblox 账号"]="บัญชี Roblox",
["复制 QQ"]="คัดลอก QQ",
["复制 Roblox 账号"]="คัดลอก Roblox",
["复制全部"]="คัดลอกทั้งหมด",
["3D 形象"]="ร่าง 3D",
["当前查看"]="กำลังดู",
["状态"]="สถานะ",
["正在玩"]="กำลังเล่น",
["加入游戏"]="เข้าร่วมเกม",
["看主页"]="โปรไฟล์",
["复制名字"]="คัดลอกชื่อ",
["查看我的形象"]="ดูร่างของฉัน",
["我的资料"]="ข้อมูลของฉัน",
["显示名称"]="ชื่อที่แสดง",
["用户名"]="ชื่อผู้ใช้",
["账号年龄"]="อายุบัญชี",
["好友数量"]="จำนวนเพื่อน",
["当前游戏"]="เกมปัจจุบัน",
["复制资料"]="คัดลอกข้อมูล",
["刷新"]="รีเฟรช",
["好友"]="เพื่อน",
["好友列表"]="รายชื่อเพื่อน",
["暂无好友数据"]="ยังไม่มีเพื่อน",
["刷新好友"]="รีเฟรชเพื่อน",
["控制"]="ควบคุม",
["未初始化"]="ยังไม่เริ่ม",
["一键启动"]="เริ่มทั้งหมด",
["停止功能"]="หยุดทั้งหมด",
["液态玻璃增强"]="Liquid Glass",
["信息"]="ข้อมูล",
["快捷键"]="ปุ่มลัด",
["复制联系方式"]="คัดลอกช่องทางติดต่อ",
["账号"]="บัญชี",
["重置卡密"]="รีเซ็ตคีย์",
["卸载脚本"]="ถอนสคริปต์",
["更多界面动画"]="แอนิเมชันเพิ่มเติม",
["背景图"]="ภาพพื้นหลัง",
["字号缩放"]="ขนาดตัวอักษร",
["加粗字体"]="ตัวหนา",
["音效音量"]="ระดับเสียง",
["像素字体"]="ฟอนต์พิกเซล",
["@about"]="ยินดีต้อนรับสู่ 巫 script — เครื่องมือ Roblox แบบครบวงจรที่สร้างบน OasisUI มี 9 ธีม ปรับฟอนต์ ความโปร่งใส มุมโค้ง และความเร็วแอนิเมชันได้ ทุกโมดูลปิดไว้โดยค่าเริ่มต้น เปิดเมื่อต้องการ",
["@features"]="ฟีเจอร์ 70+ รายการใน 11 หมวด โมดูลที่มีการตั้งค่าสามารถกางออกเพื่อปรับได้",
["@tips"]="แตะแถบสีขาวด้านซ้ายเพื่อเปิด UI กด \"-\" เพื่อย่อกลับเป็นแถบ (RightShift ก็ใช้ได้) ในหน้าตั้งค่าสามารถสลับ 9 ธีมและฟอนต์ (รวมฟอนต์พิกเซล) ปรับความโปร่งใส มุมโค้ง และความเร็วแอนิเมชัน การตั้งค่าจะบันทึกอัตโนมัติในโฟลเดอร์ WuScript",
["@update"]="2.7.5: ESP เพิ่มไฮไลต์โมเดล (Highlight ตาม轮廓และไล่สีตามระยะ) ปรับ NPC ESP ให้ตรวจจับทั่วไปและจัดกล่องตาม bounding box จริง รองรับเลือด ∞ (แตะเพื่อเปิด UI กด \"-\" เพื่อย่อกลับ) แอนิเมชันเข้าหน้าต่างไวกว่าและมีชีวิตชีวา แก้ความเร็วแอนิเมชันธีมที่ช้าเกินไป",
}
m.langDict["vi"]={
["趣味功能"]="Giải trí",
["欢迎"]="Chào mừng",
["基础功能"]="Cơ bản",
["移动功能"]="Di chuyển",
["视觉"]="Hình ảnh",
["战斗"]="Chiến đấu",
["自动化"]="Tự động",
["实用工具"]="Tiện ích",
["服务器"]="Máy chủ",
["独立项目"]="Dự án riêng",
["游戏脚本"]="Script game",
["其他功能"]="Khác",
["关于"]="Giới thiệu",
["我的"]="Của tôi",
["欢迎来到 巫 script"]="Chào mừng đến 巫 script",
["关于 巫 script"]="Giới thiệu 巫 script",
["功能一览"]="Tính năng",
["使用提示"]="Hướng dẫn",
["更新说明"]="Cập nhật",
["2.7.5 更新"]="Cập nhật 2.7.5",
["联系方式"]="Liên hệ",
["作者"]="Tác giả",
["Roblox 账号"]="Tài khoản Roblox",
["复制 QQ"]="Sao chép QQ",
["复制 Roblox 账号"]="Sao chép Roblox",
["复制全部"]="Sao chép tất cả",
["3D 形象"]="Hình ảnh 3D",
["当前查看"]="Đang xem",
["状态"]="Trạng thái",
["正在玩"]="Đang chơi",
["加入游戏"]="Vào game",
["看主页"]="Trang cá nhân",
["复制名字"]="Sao chép tên",
["查看我的形象"]="Xem hình ảnh của tôi",
["我的资料"]="Thông tin của tôi",
["显示名称"]="Tên hiển thị",
["用户名"]="Tên đăng nhập",
["账号年龄"]="Tuổi tài khoản",
["好友数量"]="Số bạn bè",
["当前游戏"]="Game hiện tại",
["复制资料"]="Sao chép thông tin",
["刷新"]="Làm mới",
["好友"]="Bạn bè",
["好友列表"]="Danh sách bạn bè",
["暂无好友数据"]="Chưa có bạn bè",
["刷新好友"]="Làm mới bạn bè",
["控制"]="Điều khiển",
["未初始化"]="Chưa khởi động",
["一键启动"]="Bật tất cả",
["停止功能"]="Tắt tất cả",
["液态玻璃增强"]="Liquid Glass",
["信息"]="Thông tin",
["快捷键"]="Phím tắt",
["复制联系方式"]="Sao chép liên hệ",
["账号"]="Tài khoản",
["重置卡密"]="Đặt lại mã",
["卸载脚本"]="Gỡ script",
["更多界面动画"]="Thêm hiệu ứng",
["背景图"]="Ảnh nền",
["字号缩放"]="Cỡ chữ",
["加粗字体"]="Chữ đậm",
["音效音量"]="Âm lượng",
["像素字体"]="Phông pixel",
["@about"]="Chào mừng đến 巫 script — bộ công cụ Roblox tất cả trong một dựa trên OasisUI. 9 chủ đề, tùy chỉnh phông chữ, độ trong suốt, bo góc và tốc độ hoạt ảnh; mọi mô-đun mặc định tắt, bật khi cần.",
["@features"]="70+ tính năng trong 11 nhóm; mô-đun có cài đặt có thể mở ra để tinh chỉnh.",
["@tips"]="Chạm thanh trắng mảnh bên trái để mở UI, nhấn \"-\" để thu về thanh (RightShift cũng được). Trong Cài đặt có thể đổi 9 chủ đề và phông chữ (gồm phông pixel), chỉnh độ trong suốt, bo góc và tốc độ hoạt ảnh; cấu hình tự lưu vào thư mục WuScript.",
["@update"]="2.7.5: ESP thêm highlight theo mô hình (Highlight bám viền, đổi màu theo khoảng cách); NPC ESP viết lại nhận diện tổng quát và căn theo bounding box thật, hiển thị HP ∞ (chạm để mở UI, nhấn \"-\" để thu lại); hiệu ứng vào giao diện nhanh và sinh động hơn; sửa tốc độ hoạt ảnh theme quá chậm.",
}
m.langDict["ja"]={
["趣味功能"]="お楽しみ",
["欢迎"]="ホーム",
["基础功能"]="基本機能",
["移动功能"]="移動",
["视觉"]="視覚",
["战斗"]="戦闘",
["自动化"]="自動化",
["实用工具"]="ツール",
["服务器"]="サーバー",
["独立项目"]="独立項目",
["游戏脚本"]="ゲームスクリプト",
["其他功能"]="その他",
["关于"]="概要",
["我的"]="マイページ",
["欢迎来到 巫 script"]="巫 script へようこそ",
["关于 巫 script"]="巫 script について",
["功能一览"]="機能一覧",
["使用提示"]="使い方",
["更新说明"]="更新履歴",
["2.7.5 更新"]="2.7.5 更新",
["联系方式"]="お問い合わせ",
["作者"]="作者",
["Roblox 账号"]="Roblox アカウント",
["复制 QQ"]="QQ をコピー",
["复制 Roblox 账号"]="Roblox をコピー",
["复制全部"]="すべてコピー",
["3D 形象"]="3D アバター",
["当前查看"]="表示中",
["状态"]="状態",
["正在玩"]="プレイ中",
["加入游戏"]="ゲームに参加",
["看主页"]="プロフィール",
["复制名字"]="名前をコピー",
["查看我的形象"]="自分のアバターを見る",
["我的资料"]="マイプロフィール",
["显示名称"]="表示名",
["用户名"]="ユーザー名",
["账号年龄"]="アカウント年齢",
["好友数量"]="フレンド数",
["当前游戏"]="現在のゲーム",
["复制资料"]="プロフィールをコピー",
["刷新"]="更新",
["好友"]="フレンド",
["好友列表"]="フレンドリスト",
["暂无好友数据"]="フレンドがいません",
["刷新好友"]="フレンドを更新",
["控制"]="コントロール",
["未初始化"]="未初期化",
["一键启动"]="すべて開始",
["停止功能"]="すべて停止",
["液态玻璃增强"]="Liquid Glass",
["信息"]="情報",
["快捷键"]="ショートカット",
["复制联系方式"]="連絡先をコピー",
["账号"]="アカウント",
["重置卡密"]="キーをリセット",
["卸载脚本"]="スクリプトを終了",
["更多界面动画"]="アニメーション追加",
["背景图"]="背景画像",
["字号缩放"]="文字サイズ",
["加粗字体"]="太字",
["音效音量"]="効果音の音量",
["像素字体"]="ピクセルフォント",
["@about"]="巫 script へようこそ — OasisUI をベースにした Roblox のオールインワンツールです。9 種類のテーマ、フォント・透明度・角丸・アニメーション速度を調整可能。すべてのモジュールは初期状態でオフ、必要な時にオンにできます。",
["@features"]="11 カテゴリ・70 以上の機能を搭載。設定のあるモジュールは展開して調整できます。",
["@tips"]="左端の細い白いバーをタップで UI 展開、\"-\" でバーに収納（RightShift も切替可）。設定で 9 テーマとフォント（ピクセルフォント含む）を切替、透明度・角丸・アニメーション速度を調整できます。設定は WuScript フォルダに自動保存されます。",
["@update"]="2.7.5: ESP にモデルハイライト追加（Highlight がモデル輪郭に追従、距離でグラデーション）。NPC ESP を汎用検出に刷新し、実バウンディングボックスで整列、∞ HP 表示に対応（タップで UI 展開、\"-\" でバーに収納）。より軽快で弾むような登場アニメーションに改善。テーマのアニメーション速度が遅すぎる問題を修正。",
}
m.langDict["ko"]={
["趣味功能"]="재미",
["欢迎"]="환영",
["基础功能"]="기본 기능",
["移动功能"]="이동",
["视觉"]="시각",
["战斗"]="전투",
["自动化"]="자동화",
["实用工具"]="유틸리티",
["服务器"]="서버",
["独立项目"]="독립 프로젝트",
["游戏脚本"]="게임 스크립트",
["其他功能"]="기타",
["关于"]="정보",
["我的"]="내 정보",
["欢迎来到 巫 script"]="巫 script에 오신 것을 환영합니다",
["关于 巫 script"]="巫 script 소개",
["功能一览"]="기능 목록",
["使用提示"]="사용 팁",
["更新说明"]="업데이트 내역",
["2.7.5 更新"]="2.7.5 업데이트",
["联系方式"]="연락처",
["作者"]="제작자",
["Roblox 账号"]="Roblox 계정",
["复制 QQ"]="QQ 복사",
["复制 Roblox 账号"]="Roblox 복사",
["复制全部"]="전체 복사",
["3D 形象"]="3D 아바타",
["当前查看"]="현재 보기",
["状态"]="상태",
["正在玩"]="플레이 중",
["加入游戏"]="게임 참가",
["看主页"]="프로필",
["复制名字"]="이름 복사",
["查看我的形象"]="내 아바타 보기",
["我的资料"]="내 정보",
["显示名称"]="표시 이름",
["用户名"]="사용자 이름",
["账号年龄"]="계정 나이",
["好友数量"]="친구 수",
["当前游戏"]="현재 게임",
["复制资料"]="정보 복사",
["刷新"]="새로고침",
["好友"]="친구",
["好友列表"]="친구 목록",
["暂无好友数据"]="친구가 없습니다",
["刷新好友"]="친구 새로고침",
["控制"]="제어",
["未初始化"]="초기화 안 됨",
["一键启动"]="모두 시작",
["停止功能"]="모두 중지",
["液态玻璃增强"]="Liquid Glass",
["信息"]="정보",
["快捷键"]="단축키",
["复制联系方式"]="연락처 복사",
["账号"]="계정",
["重置卡密"]="키 초기화",
["卸载脚本"]="스크립트 제거",
["更多界面动画"]="애니메이션 추가",
["背景图"]="배경 이미지",
["字号缩放"]="글자 크기",
["加粗字体"]="굵게",
["音效音量"]="효과음 볼륨",
["像素字体"]="픽셀 폰트",
["@about"]="巫 script에 오신 것을 환영합니다 — OasisUI 기반의 Roblox 올인원 도구입니다. 9가지 테마, 글꼴·투명도·모서리·애니메이션 속도 조절 가능; 모든 모듈은 기본적으로 꺼져 있으며 필요할 때 켜면 됩니다.",
["@features"]="11개 카테고리 70개 이상 기능. 설정이 있는 모듈은 펼쳐서 조정할 수 있습니다.",
["@tips"]="왼쪽 얇은 흰색 바를 탭해 UI를 열고 \"-\" 로 접으세요(RightShift도 가능). 설정에서 9가지 테마와 글꼴(픽셀 글꼴 포함)을 바꾸고 투명도·모서리·애니메이션 속도를 조절할 수 있으며, 설정은 WuScript 폴더에 자동 저장됩니다.",
["@update"]="2.7.5: ESP 모델 하이라이트 추가(Highlight가 모델 윤곽을 따라가며 거리 그라데이션). NPC ESP를 범용 감지로 재작성하고 실제 바운딩 박스로 정렬, 무한 HP ∞ 표시 지원(탭하면 UI 확장, \"-\" 로 바에 접기). 더 빠르고 생동감 있는 등장 애니메이션. 테마 애니메이션 속도가 너무 느리던 문제 수정.",
}
m.langDict["wy"]={
["趣味功能"]="戲樂",
["欢迎"]="迎",
["基础功能"]="基本",
["移动功能"]="行動",
["视觉"]="觀視",
["战斗"]="戰",
["自动化"]="自動",
["实用工具"]="器用",
["服务器"]="伺服",
["独立项目"]="獨立",
["游戏脚本"]="遊本",
["其他功能"]="雜項",
["关于"]="關於",
["我的"]="吾身",
["欢迎来到 巫 script"]="歡迎至 巫 script",
["关于 巫 script"]="論 巫 script",
["功能一览"]="功能總覽",
["使用提示"]="使用要訣",
["更新说明"]="更新記",
["2.7.5 更新"]="2.7.5 更新",
["联系方式"]="聯絡",
["作者"]="作者",
["Roblox 账号"]="Roblox 帳號",
["复制 QQ"]="複製 QQ",
["复制 Roblox 账号"]="複製 Roblox",
["复制全部"]="盡複製",
["3D 形象"]="三維形像",
["当前查看"]="今觀",
["状态"]="狀態",
["正在玩"]="今遊",
["加入游戏"]="入其戲",
["看主页"]="閱其主頁",
["复制名字"]="複製其名",
["查看我的形象"]="觀吾形像",
["我的资料"]="吾之資料",
["显示名称"]="顯示名",
["用户名"]="用戶名",
["账号年龄"]="帳齡",
["好友数量"]="友數",
["当前游戏"]="今遊之戲",
["复制资料"]="複製資料",
["刷新"]="更之",
["好友"]="友朋",
["好友列表"]="友朋錄",
["暂无好友数据"]="未有友朋",
["刷新好友"]="更新友朋",
["控制"]="操縱",
["未初始化"]="未始",
["一键启动"]="一鍵皆啟",
["停止功能"]="皆止",
["液态玻璃增强"]="琉璃之效",
["信息"]="訊息",
["快捷键"]="快捷鍵",
["复制联系方式"]="複製聯絡",
["账号"]="帳號",
["重置卡密"]="重置密鑰",
["卸载脚本"]="卸載腳本",
["更多界面动画"]="增動畫",
["背景图"]="背景圖",
["字号缩放"]="字之大小",
["加粗字体"]="粗體",
["音效音量"]="音之大小",
["像素字体"]="像素字體",
["@about"]="歡迎使用 巫 script，乃 Roblox 一體之器也。其面基於 OasisUI，備九套主題，字體、通透、圓角、動速皆可自調；諸功能模組皆默閉，需時而啟，安危可握。",
["@features"]="腳本內置七十餘功能，分十一類；帶設置者展其可調之參。",
["@tips"]="點左側白條展開界面，按「−」收歸白條（RightShift 亦可）。設置中可易九套主題與字體（含像素字），調通透、圓角、動速；配置自存於 WuScript 之冊。",
["@update"]="2.7.5 更新：展時窗口自左側長條平滑形變而開，收時緩緩縮歸長條；長條隨主題之色而稍透，去其灰邊。",
}
m.langDict["zh"]={
["@about"]="欢迎使用 巫 script —— 一款面向 Roblox 的一体化辅助工具。界面基于 OasisUI 打造，支持 9 套主题以及字体、透明度、圆角、动画速度自由调节；所有功能模块默认关闭、按需开启，安全可控。",
["@features"]="脚本内置 70+ 个功能，覆盖 11 大分类：基础功能、移动功能、视觉、趣味功能、战斗、自动化、实用工具、服务器、独立项目、游戏脚本与其他功能。带设置项的功能可展开调节参数。",
["@tips"]="点击左侧白色长条展开界面，按窗口「-」键收回白条（RightShift 也可切换）。设置页可切换 9 套主题和字体（含像素字体），调整透明度、圆角与动画速度；配置自动保存到 WuScript 目录。",
["@update"]="2.8.3 更新：欢迎页「更新说明」新增「查看详细日志」按钮，可滚动查看历代版本更新日志；更早版本统一标注为「版本 Vx.x.x 为测试版，无更新日志」。保留 2.8.2 寻找点标签、2.8.1 AI 根模型 NPC 识别等全部功能。",
}
for ab,ac in pairs({en="Fullscreen",th="เต็มจอ",vi="Toàn màn hình",ja="全画面",ko="전체 화면",wy="全屏"})do
if m.langDict[ab]then m.langDict[ab]["全屏查看"]=ac end
end
if m.langDict["zh"]then m.langDict["zh"]["全屏查看"]="全屏查看"end
m.settingsDict={}
m.settingsDict["en"]={
}
m.settingsDict["th"]={
["Settings"]="การตั้งค่า",
["Search features"]="ค้นหาฟีเจอร์",
["Favorites"]="รายการโปรด",
["Appearance"]="รูปลักษณ์",
["Preset"]="ธีมที่ตั้งไว้",
["Colours"]="สี",
["Window transparency"]="ความโปร่งใสหน้าต่าง",
["Card transparency"]="ความโปร่งใสการ์ด",
["Field transparency"]="ความโปร่งใสช่อง",
["Corner radius"]="รัศมีมุมโค้ง",
["Font"]="ฟอนต์",
["Screen fit"]="พอดีหน้าจอ",
["Scale"]="ขนาด",
["Animation speed"]="ความเร็วแอนิเมชัน",
["Background gradient"]="ไล่สีพื้นหลัง",
["Animated title"]="หัวข้อเคลื่อนไหว",
["Background blur"]="เบลอพื้นหลัง",
["Compact sidebar"]="แถบข้างกะทัดรัด",
["Card descriptions"]="คำอธิบายการ์ด",
["Behaviour"]="พฤติกรรม",
["Tooltips"]="คำใบ้",
["Configs"]="การตั้งค่า",
["Config name"]="ชื่อการตั้งค่า",
["Save"]="บันทึก",
["Load"]="โหลด",
["Saved configs"]="การตั้งค่าที่บันทึก",
["Delete"]="ลบ",
["Autoload"]="โหลดอัตโนมัติ",
["Auto save"]="บันทึกอัตโนมัติ",
["Clear"]="ล้าง",
["Export"]="ส่งออก",
["Import"]="นำเข้า",
["Reset"]="รีเซ็ต",
["Theme"]="ธีม",
["Themes"]="ธีม",
["Layout"]="เลย์เอาต์",
["Menu"]="เมนู",
["Notifications"]="การแจ้งเตือน",
["Watermark"]="ลายน้ำ",
["Keybind list"]="รายการปุ่มลัด",
["Confirm"]="ยืนยัน",
["Cancel"]="ยกเลิก",
["Close"]="ปิด",
["On"]="เปิด",
["Off"]="ปิด",
["Profile"]="โปรไฟล์",
["Keep"]="คงไว้",
}
m.settingsDict["vi"]={
["Settings"]="Cài đặt",
["Search features"]="Tìm tính năng",
["Favorites"]="Yêu thích",
["Appearance"]="Giao diện",
["Preset"]="Bộ màu",
["Colours"]="Màu sắc",
["Window transparency"]="Độ trong suốt cửa sổ",
["Card transparency"]="Độ trong suốt thẻ",
["Field transparency"]="Độ trong suốt ô nhập",
["Corner radius"]="Bo góc",
["Font"]="Phông chữ",
["Screen fit"]="Vừa màn hình",
["Scale"]="Tỷ lệ",
["Animation speed"]="Tốc độ hoạt ảnh",
["Background gradient"]="Gradient nền",
["Animated title"]="Tiêu đề động",
["Background blur"]="Làm mờ nền",
["Compact sidebar"]="Thanh bên gọn",
["Card descriptions"]="Mô tả thẻ",
["Behaviour"]="Hành vi",
["Tooltips"]="Chú thích",
["Configs"]="Cấu hình",
["Config name"]="Tên cấu hình",
["Save"]="Lưu",
["Load"]="Tải",
["Saved configs"]="Cấu hình đã lưu",
["Delete"]="Xóa",
["Autoload"]="Tự động tải",
["Auto save"]="Tự động lưu",
["Clear"]="Xóa hết",
["Export"]="Xuất",
["Import"]="Nhập",
["Reset"]="Đặt lại",
["Theme"]="Chủ đề",
["Themes"]="Chủ đề",
["Layout"]="Bố cục",
["Menu"]="Menu",
["Notifications"]="Thông báo",
["Watermark"]="Dấu chìm",
["Keybind list"]="Danh sách phím tắt",
["Confirm"]="Xác nhận",
["Cancel"]="Hủy",
["Close"]="Đóng",
["On"]="Bật",
["Off"]="Tắt",
["Profile"]="Trang cá nhân",
["Keep"]="Giữ",
}
m.settingsDict["ja"]={
["Settings"]="設定",
["Search features"]="機能を検索",
["Favorites"]="お気に入り",
["Appearance"]="外観",
["Preset"]="プリセット",
["Colours"]="配色",
["Window transparency"]="ウィンドウの透明度",
["Card transparency"]="カードの透明度",
["Field transparency"]="入力欄の透明度",
["Corner radius"]="角の丸み",
["Font"]="フォント",
["Screen fit"]="画面に合わせる",
["Scale"]="拡大率",
["Animation speed"]="アニメーション速度",
["Background gradient"]="背景グラデーション",
["Animated title"]="タイトルの動き",
["Background blur"]="背景ブラー",
["Compact sidebar"]="サイドバーを小さく",
["Card descriptions"]="カードの説明",
["Behaviour"]="動作",
["Tooltips"]="ツールチップ",
["Configs"]="設定ファイル",
["Config name"]="設定名",
["Save"]="保存",
["Load"]="読み込み",
["Saved configs"]="保存済み設定",
["Delete"]="削除",
["Autoload"]="自動読み込み",
["Auto save"]="自動保存",
["Clear"]="クリア",
["Export"]="エクスポート",
["Import"]="インポート",
["Reset"]="リセット",
["Theme"]="テーマ",
["Themes"]="テーマ",
["Layout"]="レイアウト",
["Menu"]="メニュー",
["Notifications"]="通知",
["Watermark"]="ウォーターマーク",
["Keybind list"]="キー一覧",
["Confirm"]="確認",
["Cancel"]="キャンセル",
["Close"]="閉じる",
["On"]="オン",
["Off"]="オフ",
["Profile"]="プロフィール",
["Keep"]="保持",
}
m.settingsDict["ko"]={
["Settings"]="설정",
["Search features"]="기능 검색",
["Favorites"]="즐겨찾기",
["Appearance"]="외관",
["Preset"]="프리셋",
["Colours"]="색상",
["Window transparency"]="창 투명도",
["Card transparency"]="카드 투명도",
["Field transparency"]="입력란 투명도",
["Corner radius"]="모서리 반경",
["Font"]="글꼴",
["Screen fit"]="화면 맞춤",
["Scale"]="배율",
["Animation speed"]="애니메이션 속도",
["Background gradient"]="배경 그라디언트",
["Animated title"]="제목 애니메이션",
["Background blur"]="배경 흐림",
["Compact sidebar"]="사이드바 축소",
["Card descriptions"]="카드 설명",
["Behaviour"]="동작",
["Tooltips"]="툴팁",
["Configs"]="설정 파일",
["Config name"]="설정 이름",
["Save"]="저장",
["Load"]="불러오기",
["Saved configs"]="저장된 설정",
["Delete"]="삭제",
["Autoload"]="자동 불러오기",
["Auto save"]="자동 저장",
["Clear"]="지우기",
["Export"]="내보내기",
["Import"]="가져오기",
["Reset"]="초기화",
["Theme"]="테마",
["Themes"]="테마",
["Layout"]="레이아웃",
["Menu"]="메뉴",
["Notifications"]="알림",
["Watermark"]="워터마크",
["Keybind list"]="단축키 목록",
["Confirm"]="확인",
["Cancel"]="취소",
["Close"]="닫기",
["On"]="켜기",
["Off"]="끄기",
["Profile"]="프로필",
["Keep"]="유지",
}
m.settingsDict["wy"]={
["Settings"]="設置",
["Search features"]="搜功能",
["Favorites"]="所好",
["Appearance"]="外觀",
["Preset"]="預設",
["Colours"]="配色",
["Window transparency"]="窗之通透",
["Card transparency"]="卡之通透",
["Field transparency"]="欄之通透",
["Corner radius"]="圓角",
["Font"]="字體",
["Screen fit"]="適屏",
["Scale"]="縮放",
["Animation speed"]="動速",
["Background gradient"]="背景漸變",
["Animated title"]="動題",
["Background blur"]="背景模糊",
["Compact sidebar"]="窄欄",
["Card descriptions"]="卡之述",
["Behaviour"]="行為",
["Tooltips"]="提示",
["Configs"]="配置",
["Config name"]="配置名",
["Save"]="存",
["Load"]="載",
["Saved configs"]="已存配置",
["Delete"]="刪",
["Autoload"]="自載",
["Auto save"]="自存",
["Clear"]="清",
["Export"]="匯出",
["Import"]="匯入",
["Reset"]="重置",
["Theme"]="主題",
["Themes"]="主題",
["Layout"]="佈局",
["Menu"]="選單",
["Notifications"]="通知",
["Watermark"]="水印",
["Keybind list"]="快捷鍵錄",
["Confirm"]="確認",
["Cancel"]="取消",
["Close"]="閉",
["On"]="開",
["Off"]="關",
["Profile"]="個人資料",
["Keep"]="持",
}
m.oasisI18nByLang={}
m.featDict={}
m.featDict["en"]={
["表情动作"]="Emotes",
["坐下 / 起立"]="Sit / Stand",
["彩虹拖尾"]="Rainbow Trail",
["角色光效"]="Character Glow",
["画面滤镜"]="Screen Filter",
["时间调节"]="Time of Day",
["本地音乐"]="Local Music",
["按键与点击显示"]="Keys & CPS Display",
["手机 Shift Lock"]="Mobile Shift Lock",
["防虚空"]="Anti-Void",
["坐标与速度显示"]="Position & Speed",
["传送到路径点"]="Teleport to Waypoint",
["自由视角"]="Freecam",
["纯净画面"]="Clean Screen",
["休息提醒"]="Break Reminder",
["换一个服务器"]="Server Hop",
["进入人少的服务器"]="Join Small Server",
["行走速度"]="Walk Speed",
["跳跃高度"]="Jump Height",
["重力"]="Gravity",
["视野 FOV"]="FOV",
["最大缩放"]="Max Zoom",
["俄罗斯比例"]="Russia Stretch",
["恢复默认属性"]="Reset Defaults",
["物理加速"]="Physics Speed",
["高跳"]="High Jump",
["无限跳"]="Infinite Jump",
["穿墙"]="Noclip",
["飞行"]="Fly",
["巫墙跳"]="Wu Wall Hop",
["全亮"]="Fullbright",
["无雾"]="No Fog",
["夜视"]="Night Vision",
["清除画面特效"]="Clear Effects",
["FPS 上限"]="FPS Cap",
["帧率优化"]="FPS Boost",
["帧率与 Ping 显示"]="FPS & Ping Display",
["显示时间"]="Clock",
["反挂机"]="Anti-AFK",
["自动互动"]="Auto Interact",
["快速互动"]="Fast Interact",
["指定玩家进入时离开"]="Leave on Player Join",
["人数达标时离开"]="Leave at Player Count",
["点击传送工具"]="Click Teleport",
["玩家进出提示"]="Join/Leave Alerts",
["发送聊天"]="Send Chat",
["目标玩家"]="Target Player",
["甩飞选中"]="Fling Selected",
["甩飞全部"]="Fling All",
["观战玩家"]="Spectate Player",
["取消观战"]="Stop Spectating",
["传送到玩家"]="Teleport to Player",
["拉玩家过来"]="Bring Player",
["循环传送"]="Loop Teleport",
["F3X建造工具"]="F3X Builder",
["FE变身中心"]="FE Morph Center",
["动画中心"]="Animation Center",
["死亡笔记"]="Death Note",
["虚拟键盘1"]="Virtual Keyboard 1",
["虚拟键盘2"]="Virtual Keyboard 2",
["Hitbox扩展器"]="Hitbox Expander",
["假卡顿"]="Fake Lag",
["爬墙"]="Wall Climb",
["物体起飞"]="Launch Objects",
["刷道具"]="Item Spawner",
["翻译脚本"]="Script Translator",
["聊天画图"]="Chat Draw",
["隐身"]="Invisible",
["飞车"]="Flying Car",
["服务器信息"]="Server Info",
["复制 JobId"]="Copy JobId",
["复制 PlaceId"]="Copy PlaceId",
["重新加入服务器"]="Rejoin Server",
["离开服务器"]="Leave Server",
["传送到 PlaceId"]="Teleport to PlaceId",
["静默自瞄"]="Silent Aim",
["目标高亮"]="Highlight Target",
["显示目标信息"]="Target Info",
["镜头自瞄"]="Camera Aim",
["外部静默自瞄"]="External Silent Aim",
["外部NPC瞄准"]="External NPC Aim",
["启用透视"]="Enable ESP",
["显示装备"]="Show Gear",
["骨骼透视"]="Skeleton ESP",
["造一部手机"]="Build a Phone",
["破坏布娃娃获得力量"]="Ragdoll Power",
["虫子进化"]="Bug Evolution",
["力量随机生成"]="Random Power",
["钓鱼大师"]="Fishing Master",
["不要停下"]="Don't Stop",
}
m.featDict["th"]={
["表情动作"]="ท่าทางและเต้น",
["坐下 / 起立"]="นั่ง / ยืน",
["彩虹拖尾"]="หางสีรุ้ง",
["角色光效"]="ออร่าตัวละคร",
["画面滤镜"]="ฟิลเตอร์ภาพ",
["时间调节"]="ปรับเวลาในเกม",
["本地音乐"]="เพลงส่วนตัว",
["按键与点击显示"]="แสดงปุ่มและ CPS",
["手机 Shift Lock"]="Shift Lock มือถือ",
["防虚空"]="กันตกแมพ",
["坐标与速度显示"]="พิกัดและความเร็ว",
["传送到路径点"]="วาร์ปไปจุดบันทึก",
["自由视角"]="กล้องอิสระ",
["纯净画面"]="ซ่อนหน้าจอเกม",
["休息提醒"]="เตือนให้พัก",
["换一个服务器"]="ย้ายเซิร์ฟเวอร์",
["进入人少的服务器"]="เข้าเซิร์ฟคนน้อย",
["行走速度"]="ความเร็วเดิน",
["跳跃高度"]="ความสูงกระโดด",
["重力"]="แรงโน้มถ่วง",
["视野 FOV"]="มุมมอง FOV",
["最大缩放"]="ซูมสูงสุด",
["俄罗斯比例"]="สัดส่วนรัสเซีย",
["恢复默认属性"]="คืนค่าเริ่มต้น",
["物理加速"]="เร่งฟิสิกส์",
["高跳"]="กระโดดสูง",
["无限跳"]="กระโดดไม่จำกัด",
["穿墙"]="ทะลุกำแพง",
["飞行"]="บิน",
["巫墙跳"]="กระโดดติดผนัง",
["全亮"]="สว่างเต็มที่",
["无雾"]="ไม่มีหมอก",
["夜视"]="มองเห็นในที่มืด",
["清除画面特效"]="ล้างเอฟเฟกต์",
["FPS 上限"]="จำกัด FPS",
["帧率优化"]="เพิ่ม FPS",
["帧率与 Ping 显示"]="แสดง FPS และ Ping",
["显示时间"]="แสดงเวลา",
["反挂机"]="กัน AFK",
["自动互动"]="โต้ตอบอัตโนมัติ",
["快速互动"]="โต้ตอบเร็ว",
["指定玩家进入时离开"]="ออกเมื่อผู้เล่นที่กำหนดเข้า",
["人数达标时离开"]="ออกเมื่อจำนวนถึง",
["点击传送工具"]="คลิกเพื่อวาร์ป",
["玩家进出提示"]="แจ้งเตือนเข้า-ออก",
["发送聊天"]="ส่งแชท",
["目标玩家"]="ผู้เล่นเป้าหมาย",
["甩飞选中"]="ขว้างที่เลือก",
["甩飞全部"]="ขว้างทั้งหมด",
["观战玩家"]="ดูผู้เล่น",
["取消观战"]="หยุดดู",
["传送到玩家"]="วาร์ปไปหาผู้เล่น",
["拉玩家过来"]="ดึงผู้เล่นมา",
["循环传送"]="วาร์ปวนซ้ำ",
["F3X建造工具"]="เครื่องมือสร้าง F3X",
["FE变身中心"]="ศูนย์แปลงร่าง FE",
["动画中心"]="ศูนย์แอนิเมชัน",
["死亡笔记"]="สมุดมรณะ",
["虚拟键盘1"]="คีย์บอร์ดเสมือน 1",
["虚拟键盘2"]="คีย์บอร์ดเสมือน 2",
["Hitbox扩展器"]="ขยายฮิตบ็อกซ์",
["假卡顿"]="แลคหลอก",
["爬墙"]="ปีนผนัง",
["物体起飞"]="ปล่อยวัตถุพุ่ง",
["刷道具"]="เสกไอเทม",
["翻译脚本"]="แปลสคริปต์",
["聊天画图"]="วาดผ่านแชท",
["隐身"]="ล่องหน",
["飞车"]="รถบิน",
["服务器信息"]="ข้อมูลเซิร์ฟเวอร์",
["复制 JobId"]="คัดลอก JobId",
["复制 PlaceId"]="คัดลอก PlaceId",
["重新加入服务器"]="กลับเข้าเซิร์ฟเวอร์",
["离开服务器"]="ออกจากเซิร์ฟเวอร์",
["传送到 PlaceId"]="วาร์ปไป PlaceId",
["静默自瞄"]="เล็งอัตโนมัติเงียบ",
["目标高亮"]="ไฮไลต์เป้าหมาย",
["显示目标信息"]="ข้อมูลเป้าหมาย",
["镜头自瞄"]="กล้องเล็งอัตโนมัติ",
["外部静默自瞄"]="เล็งเงียบภายนอก",
["外部NPC瞄准"]="เล็ง NPC ภายนอก",
["启用透视"]="เปิด ESP",
["显示装备"]="แสดงอุปกรณ์",
["骨骼透视"]="ESP โครงกระดูก",
["造一部手机"]="สร้างโทรศัพท์",
["破坏布娃娃获得力量"]="พลังทำลายแร็กดอลล์",
["虫子进化"]="วิวัฒนาการแมลง",
["力量随机生成"]="พลังสุ่ม",
["钓鱼大师"]="เซียนตกปลา",
["不要停下"]="อย่าหยุด",
}
m.featDict["vi"]={
["表情动作"]="Biểu cảm & nhảy",
["坐下 / 起立"]="Ngồi / Đứng",
["彩虹拖尾"]="Vệt cầu vồng",
["角色光效"]="Hào quang nhân vật",
["画面滤镜"]="Bộ lọc hình ảnh",
["时间调节"]="Chỉnh thời gian",
["本地音乐"]="Nhạc riêng",
["按键与点击显示"]="Hiển thị phím & CPS",
["手机 Shift Lock"]="Shift Lock di động",
["防虚空"]="Chống rơi vực",
["坐标与速度显示"]="Tọa độ & tốc độ",
["传送到路径点"]="Dịch chuyển tới điểm lưu",
["自由视角"]="Camera tự do",
["纯净画面"]="Màn hình sạch",
["休息提醒"]="Nhắc nghỉ ngơi",
["换一个服务器"]="Đổi máy chủ",
["进入人少的服务器"]="Vào máy chủ ít người",
["行走速度"]="Tốc độ đi",
["跳跃高度"]="Độ cao nhảy",
["重力"]="Trọng lực",
["视野 FOV"]="FOV",
["最大缩放"]="Thu phóng tối đa",
["俄罗斯比例"]="Tỉ lệ Nga",
["恢复默认属性"]="Khôi phục mặc định",
["物理加速"]="Tăng tốc vật lý",
["高跳"]="Nhảy cao",
["无限跳"]="Nhảy vô hạn",
["穿墙"]="Xuyên tường",
["飞行"]="Bay",
["巫墙跳"]="Nhảy tường",
["全亮"]="Sáng toàn bộ",
["无雾"]="Không sương",
["夜视"]="Nhìn đêm",
["清除画面特效"]="Xóa hiệu ứng",
["FPS 上限"]="Giới hạn FPS",
["帧率优化"]="Tăng FPS",
["帧率与 Ping 显示"]="Hiển thị FPS & Ping",
["显示时间"]="Hiển thị giờ",
["反挂机"]="Chống AFK",
["自动互动"]="Tương tác tự động",
["快速互动"]="Tương tác nhanh",
["指定玩家进入时离开"]="Rời khi người chơi vào",
["人数达标时离开"]="Rời khi đủ người",
["点击传送工具"]="Dịch chuyển bằng nhấp",
["玩家进出提示"]="Báo vào/rời",
["发送聊天"]="Gửi chat",
["目标玩家"]="Người chơi mục tiêu",
["甩飞选中"]="Ném người được chọn",
["甩飞全部"]="Ném tất cả",
["观战玩家"]="Xem người chơi",
["取消观战"]="Ngừng xem",
["传送到玩家"]="Dịch chuyển tới người chơi",
["拉玩家过来"]="Kéo người chơi tới",
["循环传送"]="Dịch chuyển lặp",
["F3X建造工具"]="Công cụ xây F3X",
["FE变身中心"]="Trung tâm biến hình FE",
["动画中心"]="Trung tâm hoạt ảnh",
["死亡笔记"]="Sổ tử thần",
["虚拟键盘1"]="Bàn phím ảo 1",
["虚拟键盘2"]="Bàn phím ảo 2",
["Hitbox扩展器"]="Mở rộng Hitbox",
["假卡顿"]="Giả lag",
["爬墙"]="Leo tường",
["物体起飞"]="Phóng vật thể",
["刷道具"]="Tạo vật phẩm",
["翻译脚本"]="Dịch script",
["聊天画图"]="Vẽ qua chat",
["隐身"]="Tàng hình",
["飞车"]="Xe bay",
["服务器信息"]="Thông tin máy chủ",
["复制 JobId"]="Sao chép JobId",
["复制 PlaceId"]="Sao chép PlaceId",
["重新加入服务器"]="Vào lại máy chủ",
["离开服务器"]="Rời máy chủ",
["传送到 PlaceId"]="Dịch chuyển tới PlaceId",
["静默自瞄"]="Ngắm ngầm",
["目标高亮"]="Đánh dấu mục tiêu",
["显示目标信息"]="Thông tin mục tiêu",
["镜头自瞄"]="Ngắm camera",
["外部静默自瞄"]="Ngắm ngầm ngoài",
["外部NPC瞄准"]="Ngắm NPC ngoài",
["启用透视"]="Bật ESP",
["显示装备"]="Hiện trang bị",
["骨骼透视"]="ESP xương",
["造一部手机"]="Chế tạo điện thoại",
["破坏布娃娃获得力量"]="Sức mạnh phá ragdoll",
["虫子进化"]="Tiến hóa côn trùng",
["力量随机生成"]="Sức mạnh ngẫu nhiên",
["钓鱼大师"]="Bậc thầy câu cá",
["不要停下"]="Đừng dừng lại",
}
m.featDict["ja"]={
["表情动作"]="エモート",
["坐下 / 起立"]="座る / 立つ",
["彩虹拖尾"]="虹色トレイル",
["角色光效"]="キャラの光",
["画面滤镜"]="画面フィルター",
["时间调节"]="時刻の調整",
["本地音乐"]="ローカル音楽",
["按键与点击显示"]="キー・CPS 表示",
["手机 Shift Lock"]="モバイル Shift Lock",
["防虚空"]="落下防止",
["坐标与速度显示"]="座標と速度",
["传送到路径点"]="地点へテレポート",
["自由视角"]="フリーカメラ",
["纯净画面"]="画面すっきり",
["休息提醒"]="休憩リマインダー",
["换一个服务器"]="サーバー移動",
["进入人少的服务器"]="少人数サーバーへ",
["行走速度"]="歩行速度",
["跳跃高度"]="ジャンプ力",
["重力"]="重力",
["视野 FOV"]="視野 FOV",
["最大缩放"]="最大ズーム",
["俄罗斯比例"]="ロシア比率",
["恢复默认属性"]="既定値に戻す",
["物理加速"]="物理加速",
["高跳"]="高ジャンプ",
["无限跳"]="無限ジャンプ",
["穿墙"]="壁抜け",
["飞行"]="飛行",
["巫墙跳"]="壁ジャンプ",
["全亮"]="フルブライト",
["无雾"]="霧なし",
["夜视"]="暗視",
["清除画面特效"]="エフェクト除去",
["FPS 上限"]="FPS 上限",
["帧率优化"]="FPS 最適化",
["帧率与 Ping 显示"]="FPS・Ping 表示",
["显示时间"]="時刻表示",
["反挂机"]="AFK 対策",
["自动互动"]="自動インタラクト",
["快速互动"]="高速インタラクト",
["指定玩家进入时离开"]="指定プレイヤー参加で退出",
["人数达标时离开"]="人数到達で退出",
["点击传送工具"]="クリックテレポート",
["玩家进出提示"]="参加/退出通知",
["发送聊天"]="チャット送信",
["目标玩家"]="対象プレイヤー",
["甩飞选中"]="選択を吹き飛ばす",
["甩飞全部"]="全員吹き飛ばす",
["观战玩家"]="観戦",
["取消观战"]="観戦終了",
["传送到玩家"]="プレイヤーへテレポート",
["拉玩家过来"]="プレイヤーを呼ぶ",
["循环传送"]="連続テレポート",
["F3X建造工具"]="F3X 建築ツール",
["FE变身中心"]="FE 変身センター",
["动画中心"]="アニメーションセンター",
["死亡笔记"]="デスノート",
["虚拟键盘1"]="仮想キーボード 1",
["虚拟键盘2"]="仮想キーボード 2",
["Hitbox扩展器"]="ヒットボックス拡張",
["假卡顿"]="擬似ラグ",
["爬墙"]="壁登り",
["物体起飞"]="物体打ち上げ",
["刷道具"]="アイテム生成",
["翻译脚本"]="スクリプト翻訳",
["聊天画图"]="チャットお絵描き",
["隐身"]="透明化",
["飞车"]="空飛ぶ車",
["服务器信息"]="サーバー情報",
["复制 JobId"]="JobId をコピー",
["复制 PlaceId"]="PlaceId をコピー",
["重新加入服务器"]="サーバー再参加",
["离开服务器"]="サーバー退出",
["传送到 PlaceId"]="PlaceId へテレポート",
["静默自瞄"]="サイレントエイム",
["目标高亮"]="対象ハイライト",
["显示目标信息"]="対象情報表示",
["镜头自瞄"]="カメラエイム",
["外部静默自瞄"]="外部サイレントエイム",
["外部NPC瞄准"]="外部 NPC エイム",
["启用透视"]="ESP 有効",
["显示装备"]="装備表示",
["骨骼透视"]="スケルトン ESP",
["造一部手机"]="スマホを作る",
["破坏布娃娃获得力量"]="ラグドール破壊で力",
["虫子进化"]="虫の進化",
["力量随机生成"]="ランダムな力",
["钓鱼大师"]="釣りマスター",
["不要停下"]="止まるな",
}
m.featDict["ko"]={
["表情动作"]="감정표현",
["坐下 / 起立"]="앉기 / 일어서기",
["彩虹拖尾"]="무지개 잔상",
["角色光效"]="캐릭터 광채",
["画面滤镜"]="화면 필터",
["时间调节"]="시간 조절",
["本地音乐"]="나만의 음악",
["按键与点击显示"]="키·CPS 표시",
["手机 Shift Lock"]="모바일 Shift Lock",
["防虚空"]="낙사 방지",
["坐标与速度显示"]="좌표·속도 표시",
["传送到路径点"]="지점으로 순간이동",
["自由视角"]="자유 시점",
["纯净画面"]="깔끔한 화면",
["休息提醒"]="휴식 알림",
["换一个服务器"]="서버 변경",
["进入人少的服务器"]="인원 적은 서버",
["行走速度"]="이동 속도",
["跳跃高度"]="점프 높이",
["重力"]="중력",
["视野 FOV"]="시야 FOV",
["最大缩放"]="최대 줌",
["俄罗斯比例"]="러시아 비율",
["恢复默认属性"]="기본값 복원",
["物理加速"]="물리 가속",
["高跳"]="높이 점프",
["无限跳"]="무한 점프",
["穿墙"]="벽 통과",
["飞行"]="비행",
["巫墙跳"]="벽 점프",
["全亮"]="전체 밝기",
["无雾"]="안개 제거",
["夜视"]="야간 투시",
["清除画面特效"]="효과 제거",
["FPS 上限"]="FPS 제한",
["帧率优化"]="FPS 부스트",
["帧率与 Ping 显示"]="FPS·핑 표시",
["显示时间"]="시간 표시",
["反挂机"]="AFK 방지",
["自动互动"]="자동 상호작용",
["快速互动"]="빠른 상호작용",
["指定玩家进入时离开"]="지정 플레이어 입장 시 퇴장",
["人数达标时离开"]="인원 도달 시 퇴장",
["点击传送工具"]="클릭 순간이동",
["玩家进出提示"]="입장/퇴장 알림",
["发送聊天"]="채팅 보내기",
["目标玩家"]="대상 플레이어",
["甩飞选中"]="선택 대상 날리기",
["甩飞全部"]="전체 날리기",
["观战玩家"]="관전",
["取消观战"]="관전 종료",
["传送到玩家"]="플레이어에게 순간이동",
["拉玩家过来"]="플레이어 끌어오기",
["循环传送"]="반복 순간이동",
["F3X建造工具"]="F3X 건설 도구",
["FE变身中心"]="FE 변신 센터",
["动画中心"]="애니메이션 센터",
["死亡笔记"]="데스노트",
["虚拟键盘1"]="가상 키보드 1",
["虚拟键盘2"]="가상 키보드 2",
["Hitbox扩展器"]="히트박스 확장",
["假卡顿"]="가짜 렉",
["爬墙"]="벽 타기",
["物体起飞"]="물체 발사",
["刷道具"]="아이템 생성",
["翻译脚本"]="스크립트 번역",
["聊天画图"]="채팅 그림",
["隐身"]="투명화",
["飞车"]="비행 자동차",
["服务器信息"]="서버 정보",
["复制 JobId"]="JobId 복사",
["复制 PlaceId"]="PlaceId 복사",
["重新加入服务器"]="서버 재접속",
["离开服务器"]="서버 나가기",
["传送到 PlaceId"]="PlaceId로 순간이동",
["静默自瞄"]="사일런트 에임",
["目标高亮"]="대상 하이라이트",
["显示目标信息"]="대상 정보 표시",
["镜头自瞄"]="카메라 에임",
["外部静默自瞄"]="외부 사일런트 에임",
["外部NPC瞄准"]="외부 NPC 에임",
["启用透视"]="ESP 활성화",
["显示装备"]="장비 표시",
["骨骼透视"]="골격 ESP",
["造一部手机"]="휴대폰 만들기",
["破坏布娃娃获得力量"]="래그돌 파괴로 힘",
["虫子进化"]="벌레 진화",
["力量随机生成"]="랜덤 힘",
["钓鱼大师"]="낚시 마스터",
["不要停下"]="멈추지 마",
}
m.featDict["wy"]={
["表情动作"]="舞姿表情",
["坐下 / 起立"]="坐起",
["彩虹拖尾"]="虹尾",
["角色光效"]="身放光華",
["画面滤镜"]="畫面濾色",
["时间调节"]="改天時",
["本地音乐"]="獨享之樂",
["按键与点击显示"]="顯按鍵與連點",
["手机 Shift Lock"]="手機鎖向",
["防虚空"]="免墜虛空",
["坐标与速度显示"]="顯方位與速",
["传送到路径点"]="瞬至舊地",
["自由视角"]="神遊視角",
["纯净画面"]="淨屏",
["休息提醒"]="勸歇",
["换一个服务器"]="易伺服",
["进入人少的服务器"]="入人稀之伺服",
["行走速度"]="行速",
["跳跃高度"]="躍高",
["重力"]="重力",
["视野 FOV"]="視野",
["最大缩放"]="至大縮",
["俄罗斯比例"]="俄羅斯比例",
["恢复默认属性"]="復預設",
["物理加速"]="物理加速",
["高跳"]="高躍",
["无限跳"]="無限躍",
["穿墙"]="穿牆",
["飞行"]="飛",
["巫墙跳"]="壁躍",
["全亮"]="全亮",
["无雾"]="無霧",
["夜视"]="夜視",
["清除画面特效"]="清特效",
["FPS 上限"]="FPS 上限",
["帧率优化"]="提幀",
["帧率与 Ping 显示"]="顯幀與延遲",
["显示时间"]="顯時",
["反挂机"]="防掛機",
["自动互动"]="自互",
["快速互动"]="速互",
["指定玩家进入时离开"]="彼入則離",
["人数达标时离开"]="人足則離",
["点击传送工具"]="點擊傳送",
["玩家进出提示"]="出入之告",
["发送聊天"]="傳訊",
["目标玩家"]="所向玩家",
["甩飞选中"]="擲所選",
["甩飞全部"]="擲盡",
["观战玩家"]="觀戰",
["取消观战"]="止觀",
["传送到玩家"]="傳至玩家",
["拉玩家过来"]="引玩家來",
["循环传送"]="循環傳送",
["F3X建造工具"]="F3X 造物",
["FE变身中心"]="FE 變身",
["动画中心"]="動畫中心",
["死亡笔记"]="死簿",
["虚拟键盘1"]="虛鍵一",
["虚拟键盘2"]="虛鍵二",
["Hitbox扩展器"]="擴判定",
["假卡顿"]="假頓",
["爬墙"]="攀牆",
["物体起飞"]="物起",
["刷道具"]="刷物",
["翻译脚本"]="譯本",
["聊天画图"]="聊天作畫",
["隐身"]="隱身",
["飞车"]="飛車",
["服务器信息"]="伺服之訊",
["复制 JobId"]="複製 JobId",
["复制 PlaceId"]="複製 PlaceId",
["重新加入服务器"]="重入伺服",
["离开服务器"]="離伺服",
["传送到 PlaceId"]="傳至 PlaceId",
["静默自瞄"]="默瞄",
["目标高亮"]="明目標",
["显示目标信息"]="顯目標訊",
["镜头自瞄"]="鏡瞄",
["外部静默自瞄"]="外默瞄",
["外部NPC瞄准"]="外瞄 NPC",
["启用透视"]="啟透視",
["显示装备"]="顯裝備",
["骨骼透视"]="骨骼透視",
["造一部手机"]="造手機",
["破坏布娃娃获得力量"]="破偶得能",
["虫子进化"]="蟲進化",
["力量随机生成"]="力隨機生",
["钓鱼大师"]="釣魚大師",
["不要停下"]="勿停",
}
function m.langName()
for ab,ac in ipairs(m.langs)do
if ac.id==m.lang then return ac.name end
end
return"中文"
end
function m.tr(ab)
if not ab then return ab end
local ac=m.langDict and m.langDict[m.lang]
if ac and ac[ab]~=nil then return ac[ab]end
local ad=m.featDict and m.featDict[m.lang]
if ad and ad[ab]~=nil then return ad[ab]end
return ab
end
function m.langReg(ab,ac)
if not ac then return end
pcall(ac,m.tr(ab))
m.langItems[#m.langItems+1]={key=ab,set=ac}
end
function m.applyLanguage(ab)
local ac=false
for ad,ae in ipairs(m.langs)do
if ae.id==ab then ac=true break end
end
if not ac then ab="zh"end
m.lang=ab
pcall(function()
if writefile then
if makefolder and isfolder and not isfolder(k.Folder)then makefolder(k.Folder)end
writefile(k.Folder.."/lang.txt",ab)
end
end)
for ad,ae in ipairs(m.langItems)do
pcall(ae.set,m.tr(ae.key))
end
m.rebuildOasisI18n()
task.delay(0.05,function()
if m.alive then pcall(m.fixLabelWidths)end
end)
if m.langButtonLabel then pcall(function()m.langButtonLabel.Text=m.langName()end)end
pcall(m.refreshLangButtonStyle)
end
function m.setupPixelFont()
local ab=aa and aa.Theme
if not ab or m._pixelFontReady then return end
m._pixelFontReady=true
if type(ab.Fonts)=="table"then
local ac=false
for ad,ae in ipairs(ab.Fonts)do if ae[1]=="Pixel"then ac=true end end
if not ac then table.insert(ab.Fonts,{"Pixel","像素字体"})end
end
if type(ab.Font)=="function"and not m._pixelFontPatched then
m._pixelFontPatched=true
local ac=ab.Font
ab.Font=function(ad,ae)
local af=ac(ad,ae)
return function(ag)
if tostring(ag.Font)=="Pixel"then
local ah,ai=pcall(function()return Font.fromEnum(Enum.Font.Arcade)end)
if ah and ai then return ai end
end
return af(ag)
end
end
end
end
m.sfxOn=true
m.sfxVolume=0.24
m.sfxId="rbxassetid://6895079853"
m.sfxCache={}
local function sfxAsset(ab)
local ac=m.sfxCache[ab]
if ac~=nil then return ac or nil end
local ad=k.Sfx and k.Sfx[ab]
if ad and isfile and(getcustomasset or getsynasset)then
local ae=k.Folder.."/"..ad
local af,ag=pcall(isfile,ae)
if af and ag then
local ah=getcustomasset or getsynasset
local ai,aj=pcall(ah,ae)
if ai and type(aj)=="string"and aj~=""then
m.sfxCache[ab]=aj
return aj
end
end
end
m.sfxCache[ab]=false
return nil
end
m._lastSfxTime=0
m._tabSfxStep=0
m._tabPitches={0.96,1.04,1.12,1.20,1.08}
m.sfxPalette={
click={id="rbxassetid://1111494243",vol=0.85,speed=0.98,decay=1.2,high=-3,mid=0,low=-4,wet=-5},
tab={id="rbxassetid://6895079853",vol=1.05,speed=1.08,decay=1.9,high=-2,mid=0,low=-4,wet=-4},
on={id="rbxassetid://6895079853",vol=1.15,speed=1.18,decay=1.9,high=-2,mid=0,low=-4,wet=-4,harmony=1.48,hDelay=0.06,hVol=0.65},
off={id="rbxassetid://6895079853",vol=1.00,speed=0.84,decay=1.6,high=-3,mid=0,low=-3,wet=-4},
open={id="rbxassetid://9126084874",vol=1.20,speed=0.90,decay=2.2,high=-3,mid=0,low=-4,wet=-3},
ballOpen={id="rbxassetid://9126084874",vol=1.35,speed=1.0,decay=1.8,high=-1,mid=0,low=-2,wet=-6},
ballClose={id="rbxassetid://6895079853",vol=1.10,speed=1.02,decay=2.1,high=-3,mid=0,low=-4,wet=-4,harmony=0.78,hDelay=0.07,hVol=0.65},
success={id="rbxassetid://6895079853",vol=1.20,speed=1.00,decay=2.5,high=-2,mid=0,low=-4,wet=-3,harmony=1.25,hDelay=0.06,hVol=0.70},
}
local function spawnTone(ab,ac,ad,ae,af)
pcall(function()
local ag=game:GetService("SoundService")
local ah=Instance.new("Sound")
ah.Name="WuSfx"
ah.SoundId=ab
ah.Volume=clamp(ac or m.sfxVolume or 0.24,0,1.0)
ah.PlaybackSpeed=ad or 1
ah.RollOffMaxDistance=100
ah.Parent=ag
if ae then
local ai=af or{}
local aj=Instance.new("EqualizerSoundEffect")
aj.HighGain=ai.high or-3
aj.MidGain=ai.mid or 0
aj.LowGain=ai.low or-4
aj.Parent=ah
local ak=Instance.new("ReverbSoundEffect")
ak.DecayTime=ai.decay or 1.8
ak.Density=0.62
ak.Diffusion=0.88
ak.DryLevel=0
ak.WetLevel=ai.wet or-5
ak.Parent=ah
end
ah:Play()
ah.Ended:Connect(function()pcall(function()ah:Destroy()end)end)
task.delay(3.0,function()if ah and ah.Parent then pcall(function()ah:Destroy()end)end end)
end)
end
local function playRaw(ab,ac,ad,ae,af)
if not m.sfxOn or(m.sfxVolume or 0)<=0 then return end
if not ab or ab==""then return end
local ag=os.clock()
if ag-(m._lastSfxTime or 0)<0.055 then return end
m._lastSfxTime=ag
spawnTone(ab,ac,ad,ae,af)
if af and af.harmony then
local ah=af.hDelay or 0.065
local ai=(ac or 0.1)*(af.hVol or 0.45)
task.delay(ah,function()
if m.alive and m.sfxOn then
spawnTone(ab,ai,af.harmony,ae,af)
end
end)
end
end
function m.playSfx(ab)
ab=ab or"click"
local ac=m.sfxVolume or 0.14
local ad=(ab=="click"or ab=="ballOpen")and nil or sfxAsset(ab)
local ae=(m.sfxPalette and m.sfxPalette[ab])or(m.sfxPalette and m.sfxPalette.click)
local af=ad==nil
local ag=ad or(ae and ae.id)or m.sfxId
local ah=(ae and ae.speed)or 1.0
if ab=="tab"then
m._tabSfxStep=(m._tabSfxStep or 0)%#m._tabPitches+1
ah=m._tabPitches[m._tabSfxStep]
end
local ai=(ae and ae.vol)or 0.42
playRaw(ag,ac*ai,ah,af,ae)
end
function m.bindGlobalUiSfx(ab)
if not ab or ab:GetAttribute("WuGlobalSfxBound")then return end
ab:SetAttribute("WuGlobalSfxBound",true)
local function isSidebarBtn(ac)
local ad=m.oasisPanel
if ad and ad.Parent then
local ae=ac.AbsolutePosition.X-ad.AbsolutePosition.X
if ae>=-8 and ae<=165 and ac.AbsoluteSize.Y>=24 and ac.AbsoluteSize.Y<=60 then
return true
end
end
local ae=string.lower(ac.Name or"")
if ae:find("tab")or ae:find("nav")or ae:find("side")then return true end
return false
end
local function hook(ac)
if not(ac:IsA("TextButton")or ac:IsA("ImageButton"))then return end
if ac:GetAttribute("WuSfxHooked")then return end
ac:SetAttribute("WuSfxHooked",true)
ac.Activated:Connect(function()
if not m.alive or not m.sfxOn then return end
local ad=isSidebarBtn(ac)
task.delay(0.02,function()if m.alive then m.playSfx(ad and"tab"or"click")end end)
if ad then
task.delay(0.15,function()if m.alive then local ae=m.oasisGui or m.findOasisGui()pcall(m.enhanceExpandChevrons,ae)pcall(m.fixSectionBorders,ae)end end)
end
end)
end
for ac,ad in ipairs(ab:GetDescendants())do
pcall(hook,ad)
end
ab.DescendantAdded:Connect(function(ac)
task.defer(function()pcall(hook,ac)end)
end)
task.spawn(function()
local ac={}
for ad,ae in ipairs({"rbxassetid://1111494243","rbxassetid://9126084874","rbxassetid://6895079853"})do
local af=Instance.new("Sound")
af.SoundId=ae
table.insert(ac,af)
end
pcall(function()game:GetService("ContentProvider"):PreloadAsync(ac)end)
for ad,ae in ipairs(ac)do pcall(function()ae:Destroy()end)end
end)
end
local function playToggleSfx(ab)
m.playSfx(ab and"on"or"off")
end
local function playClickSfx()
m.playSfx("click")
end
local function playOpenSfx()
m.playSfx("open")
end
local function getBlur(ab)
local ac=f:FindFirstChild("WuScriptGateBlur")
if not ac and ab then
ac=new("BlurEffect",{Name="WuScriptGateBlur",Size=0,Enabled=false},f)
end
return ac
end
function m.refreshBlur()
local ab=(m.blurSrc.gate==true)or(m.glassBlurOn and m.blurSrc.ui==true)
local ac=(m.blurSrc.gate==true)and 8 or(m.glassBlurSize or 5)
local ad=getBlur(ab)
if not ad then return end
if ab then
ad.Enabled=true
d:Create(ad,TweenInfo.new(0.55,Enum.EasingStyle.Sine,Enum.EasingDirection.Out),{Size=ac}):Play()
else
d:Create(ad,TweenInfo.new(0.4,Enum.EasingStyle.Sine,Enum.EasingDirection.Out),{Size=0}):Play()
task.delay(0.45,function()
if not((m.blurSrc.gate==true)or(m.glassBlurOn and m.blurSrc.ui==true))and ad and ad.Parent then
ad.Enabled=false
end
end)
end
end
m.oasisI18n={
["Settings"]="设置",
["Search features"]="搜索功能",
["Search..."]="搜索...",
["Favorites"]="收藏",
["Appearance"]="外观",
["Preset"]="预设主题",
["Colours"]="配色",
["Colors"]="配色",
["Window transparency"]="窗口透明度",
["Card transparency"]="卡片透明度",
["Field transparency"]="输入框透明度",
["Corner radius"]="圆角半径",
["Font"]="字体",
["Screen fit"]="屏幕适配",
["Scale"]="缩放比例",
["Animation speed"]="动画速度",
["Background gradient"]="背景渐变",
["Animated title"]="动态标题",
["Background blur"]="背景模糊",
["Compact sidebar"]="紧凑侧边栏",
["Card descriptions"]="卡片描述",
["Behaviour"]="行为",
["Behavior"]="行为",
["Tooltips"]="悬停提示",
["Configs"]="配置管理",
["Config name"]="配置名称",
["Save"]="保存",
["Load"]="加载",
["Saved configs"]="已保存配置",
["No configs yet"]="暂无配置",
["Rename"]="重命名",
["Delete"]="删除",
["Autoload"]="自动加载",
["Auto load"]="自动加载",
["Auto save"]="自动保存",
["Set autoload"]="设为自动加载",
["Clear"]="清除",
["Export"]="导出",
["Import"]="导入",
["Reset"]="重置",
["none"]="无",
["default"]="默认",
["Sapphire"]="蓝宝石",
["Obsidian"]="黑曜石",
["Midnight"]="午夜蓝",
["Ocean"]="深海",
["Emerald"]="翡翠",
["Amber"]="琥珀",
["Crimson"]="绯红",
["Rose"]="玫瑰",
["Paper"]="纸白",
["Theme"]="主题",
["Themes"]="主题",
["Layout"]="布局",
["Menu"]="菜单",
["Overlays"]="悬浮层",
["Watermark"]="水印",
["Keybind list"]="快捷键列表",
["Keybinds"]="快捷键",
["Reset to preset"]="恢复预设",
["Create theme"]="新建主题",
["New theme"]="新主题",
["Confirm"]="确认",
["Click again to confirm"]="再次点击确认",
["Cancel"]="取消",
["Close"]="关闭",
["On"]="开",
["Off"]="关",
["Accent"]="强调色",
["Accent 2"]="强调色 2",
["Background"]="背景",
["Background 2"]="背景 2",
["Cards"]="卡片",
["Fields"]="输入框",
["Outline"]="描边",
["Text"]="文字",
["Secondary text"]="次要文字",
["Fit to screen"]="适配屏幕",
["Interface scale"]="界面缩放",
["Effects"]="特效",
["Gradient angle"]="渐变角度",
["Window"]="窗口",
["Screen"]="屏幕",
["Blur strength"]="模糊强度",
["Expand modules when enabled"]="开启后自动展开模块",
["Theme name"]="主题名称",
["Saved themes"]="已保存主题",
["No saved themes"]="暂无已保存主题",
["Presets"]="预设主题",
["Added"]="添加顺序",["All"]="全部",["Allow controller buttons"]="允许手柄按键",["Allow mouse buttons"]="允许鼠标按键",
["Always"]="始终",["Binding keys"]="按键绑定",["BottomRight"]="右下角",["Brackets"]="方括号",["Center"]="居中",
["Clear favorites"]="清空收藏",["Click outside while binding"]="绑定时点击外部",["Combo keys"]="组合键数",["Config loaded"]="配置已加载",
["Custom text"]="自定义文本",["Display name"]="显示名称",["Duration"]="持续时间",["Escape while binding"]="绑定时按 Esc",
["Feature on / off"]="功能 开 / 关",["Frame rate"]="帧率",["Full"]="完整",["Group by mode"]="按模式分组",["Hidden"]="已隐藏",
["Hide avatar"]="隐藏头像",["Hide while the menu is open"]="菜单打开时隐藏",["Include menu key"]="包含菜单键",["Keep"]="保持",
["Key style"]="按键样式",["Keybind list options"]="快捷键列表选项",["Menu key"]="菜单键",["Mode text"]="模式文字",["None"]="无",
["Notifications"]="通知",["On screen"]="屏幕悬浮",["Pill"]="胶囊",["Ping"]="延迟",["Plain"]="纯文本",["Position"]="位置",
["Profile"]="个人资料",["Profile card"]="资料卡",["Reset layout"]="重置布局",["Reset position"]="重置位置",["Short"]="简短",
["Show"]="显示",["Shown after the title"]="显示在标题后",["Size"]="尺寸",["Sort by"]="排序方式",["Streamer mode"]="主播模式",
["Time"]="时间",["Title"]="标题",["Title bar"]="标题栏",["Transparency"]="透明度",["Unload"]="卸载",
["Watermark options"]="水印选项",["Width"]="宽度",["Nothing here yet."]="这里还没有内容",["Add to favorites"]="加入收藏",
["Remove from favorites"]="取消收藏",["Notify on / off"]="开关通知",["Mute on / off"]="静音通知",["Drag to rearrange"]="拖动排序",
["Ubuntu"]="乌班图",["Montserrat"]="蒙特塞拉特",["Builder Sans"]="建造黑体",["Nunito"]="努尼托",
["Roboto"]="罗博托",["Source Sans"]="源黑体",["Arimo"]="阿里莫",["Josefin Sans"]="约瑟芬",
["Titillium"]="提图斯",["Oswald"]="奥斯瓦尔德",["Jura"]="朱拉",["Zekton"]="泽克顿",
["Michroma"]="米克罗玛",["Merriweather"]="梅里韦瑟",["Fredoka"]="弗雷多卡",["Roboto Mono"]="等宽罗博托",
}
local function i18nText(ab)
if not(ab:IsA("TextLabel")or ab:IsA("TextButton")or ab:IsA("TextBox"))then return end
local ac=m.oasisI18n
if not ac then return end
local ad=ab.Text
local ae=ab:GetAttribute("WuOrigText")
if ae==nil and type(ad)=="string"and ac[ad]~=nil then
ab:SetAttribute("WuOrigText",ad)
ae=ad
end
if ae~=nil then
local af=ac[ae]or ae
if ab.Text~=af then ab.Text=af end
end
if ab:IsA("TextBox")and type(ab.PlaceholderText)=="string"then
local af=ab:GetAttribute("WuOrigPh")
if af==nil and ac[ab.PlaceholderText]~=nil then
ab:SetAttribute("WuOrigPh",ab.PlaceholderText)
af=ab.PlaceholderText
end
if af~=nil then
local ag=ac[af]or af
if ab.PlaceholderText~=ag then ab.PlaceholderText=ag end
end
end
end
local function hookI18nText(ab)
if ab:GetAttribute("WuI18nHooked")then return end
ab:SetAttribute("WuI18nHooked",true)
if ab:IsA("TextLabel")or ab:IsA("TextButton")or ab:IsA("TextBox")then
ab:GetPropertyChangedSignal("Text"):Connect(function()pcall(i18nText,ab)end)
if ab:IsA("TextBox")then
ab:GetPropertyChangedSignal("PlaceholderText"):Connect(function()pcall(i18nText,ab)end)
end
end
end
function m.i18nOasis(ab)
if not ab then return end
local function tr(ac)
pcall(i18nText,ac)
pcall(hookI18nText,ac)
end
for ac,ad in ipairs(ab:GetDescendants())do pcall(tr,ad)end
if not ab:GetAttribute("WuI18nGui")then
ab:SetAttribute("WuI18nGui",true)
ab.DescendantAdded:Connect(function(ac)
task.defer(function()pcall(tr,ac)end)
end)
end
end
function m.oasisGuis()
local ab={}
local ac={}
local ad,ae=pcall(function()return gethui and gethui()end)
if ad and ae then ac[#ac+1]=ae end
pcall(function()ac[#ac+1]=game:GetService("CoreGui")end)
pcall(function()if g then ac[#ac+1]=g:FindFirstChildOfClass("PlayerGui")end end)
for af,ag in ipairs(ac)do
for ah,ai in ipairs(ag:GetChildren())do
if ai:IsA("ScreenGui")and string.find(string.lower(ai.Name),"wuscriptoasis",1,true)then
table.insert(ab,ai)
end
end
end
return ab
end
function m.i18nAll()
for ab,ac in ipairs(m.oasisGuis())do
pcall(m.i18nOasis,ac)
end
end
m.textScale=1.0
m.boldOn=true
local function isPixelFontObj(ab)
local ac=""
pcall(function()ac=tostring(ab.FontFace.Family)end)
if ac~=""and(string.find(ac,"PressStart2P",1,true)or string.find(ac,"Arcade",1,true))then return true end
local ad,ae=pcall(function()return ab.Font end)
return ad and ae==Enum.Font.Arcade
end
m.isPixelFontObj=isPixelFontObj
local function styleOasisText(ab)
if not(ab:IsA("TextLabel")or ab:IsA("TextButton")or ab:IsA("TextBox"))then return end
if ab:GetAttribute("WuBaseSize")==nil then ab:SetAttribute("WuBaseSize",ab.TextSize)end
local ac=ab:GetAttribute("WuBaseSize")or ab.TextSize
local ad=isPixelFontObj(ab)
local ae=math.max(9,math.floor(ac*(m.textScale or 1.0)+0.5))
if ad and ae<=10 then ae=11 end
ab.TextSize=ae
if ad then
if ab:GetAttribute("WuFakeBold")then ab:SetAttribute("WuFakeBold",nil)end
if ab.TextStrokeTransparency<0.95 then
pcall(function()ab.TextStrokeTransparency=1 end)
end
return
end
if m.boldOn then
local af=""
pcall(function()af=tostring(ab.FontFace.Family)end)
if af~=""then
local ag,ah=pcall(function()return Font.new(af,Enum.FontWeight.Bold,Enum.FontStyle.Normal)end)
if ag and ah then
pcall(function()ab.FontFace=ah end)
else
ab.Font=Enum.Font.GothamBold
end
end
elseif ab:GetAttribute("WuFakeBold")then
ab:SetAttribute("WuFakeBold",nil)
pcall(function()ab.TextStrokeTransparency=1 end)
end
end
function m.unifyWindowBg(ab)
ab=ab or m.oasisPanel
if not ab or not ab.Parent then return end
local ac=aa and aa.Theme and aa.Theme.Current
local ad=(ac and ac.Surface)or Color3.fromRGB(22,28,26)
local ae=(ac and ac.Background)or Color3.fromRGB(10,14,12)
local af,ag=pcall(function()return ab:FindFirstChildOfClass("UIGradient")end)
if af and ag then
pcall(function()
if ag.Rotation~=90 then ag.Rotation=90 end
local ah=ag.Color.Keypoints
if#ah~=2 or ah[1].Value~=ad or ah[2].Value~=ae then
ag.Color=ColorSequence.new({
ColorSequenceKeypoint.new(0,ad),
ColorSequenceKeypoint.new(1,ae),
})
end
end)
end
end
function m.restyleOasis()
if not m.oasisGui then return end
local ab=aa and aa.Theme
for ac,ad in ipairs(m.oasisGui:GetDescendants())do
pcall(styleOasisText,ad)
if not m.boldOn and ab and ab.Refresh then pcall(ab.Refresh,ad)end
end
pcall(m.unifyWindowBg,m.oasisPanel)
pcall(m.fixLabelWidths)
end
function m.setTextScale(ab)
m.textScale=clamp((tonumber(ab)or 100)/100,0.85,1.5)
m.keep()
m.restyleOasis()
end
function m.setBold(ab)
m.boldOn=ab and true or false
m.keep()
m.restyleOasis()
end
m.lightBg=false
m.bgChoice="关闭"
function m.themeToken(ab)
local ac=aa and aa.Theme
if ac and ac.Current and ac.Current[ab]~=nil then return ac.Current[ab]end
return nil
end
function m.ink(ab,ac)
if m.lightBg then return Color3.fromRGB(16,18,26)end
if type(ab)=="table"and ab[ac]~=nil then return ab[ac]end
return m.themeToken(ac)or Color3.new(1,1,1)
end
function m.dimInk(ab,ac)
if m.lightBg then return Color3.fromRGB(64,68,82)end
if type(ab)=="table"and ab[ac]~=nil then return ab[ac]end
return m.themeToken(ac)or Color3.fromRGB(150,156,170)
end
function m.refreshThemeNow()
local ab=aa and aa.Theme
if ab and ab.Apply then pcall(ab.Apply)end
end
local ab="https://raw.githubusercontent.com/Minions488/--script/main/"
m.bgSets={
["早晨"]={vis=55,remote="%E5%B7%AB%E6%BA%90%E7%A0%81%E8%83%8C%E6%99%AF%E5%9B%BE%E6%97%A9%E6%99%A8.png",file="bg_morning.png"},
["黄昏"]={vis=65,remote="%E5%B7%AB%E6%BA%90%E7%A0%81%E8%83%8C%E6%99%AF%E5%9B%BE%E9%BB%84%E6%98%8F.jpg",file="bg_dusk.jpg"},
["午夜"]={vis=70,remote="%E5%B7%AB%E6%BA%90%E7%A0%81%E8%83%8C%E6%99%AF%E5%9B%BE%E5%8D%88%E5%A4%9C.png",file="bg_night.png"},
}
m.bgChoices={"关闭","自动（按时间）","早晨","黄昏","午夜"}
function m.bgAuto()
local ac=tonumber(os.date("%H"))or 12
if ac>=5 and ac<17 then return"早晨"elseif ac>=17 and ac<20 then return"黄昏"end
return"午夜"
end
function m.applyBg(ac)
local ad=m.oasisPanel
if not ad or not m.alive then return end
ac=ac or"关闭"
m.bgChoice=ac
local ae=(ac=="自动（按时间）")and m.bgAuto()or ac
m.lightBg=(ae=="早晨"or ae=="黄昏")
m.refreshThemeNow()
m.bgToken=(m.bgToken or 0)+1
local af=m.bgToken
local ag=ad:FindFirstChild("WuBgImage")
if ac=="关闭"then
if ag then ag.Visible=false end
return
end
if not(isfile and writefile and(getcustomasset or getsynasset))then
q.push("背景图","当前环境不支持本地图片","warn")
return
end
local ah=m.bgSets[ac]or m.bgSets[m.bgAuto()]
task.spawn(function()
local ai=k.Folder.."/"..ah.file
local aj=pcall(function()
if makefolder and isfolder and not isfolder(k.Folder)then makefolder(k.Folder)end
local aj=isfile(ai)and#readfile(ai)>2000
if not aj then writefile(ai,game:HttpGet(ab..ah.remote))end
end)
if not aj or not isfile(ai)or af~=m.bgToken or not m.alive then return end
local ak=getcustomasset or getsynasset
local al,am=pcall(ak,ai)
if not al or not am then return end
if not ag then
ag=new("ImageLabel",{
Name="WuBgImage",
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.fromScale(0.5,0.5),
Size=UDim2.fromScale(1.0,1.0),
BackgroundTransparency=1,
ScaleType=Enum.ScaleType.Crop,
ImageTransparency=0.65,
ZIndex=0,
},ad)
local an=ad:FindFirstChildOfClass("UICorner")
if an then corner(ag,an.CornerRadius.Offset)end
end
ag.Image=am
ag.Visible=true
ag.Size=UDim2.fromScale(1.0,1.0)
m.loopAnim("bgzoom",ag,
d:Create(ag,TweenInfo.new(16,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Size=UDim2.fromScale(1.08,1.08)}))
end)
end
function m.roundOasis(ac,ad)
if not ac then return end
local function bump(ae)
if not ae or not ae:IsA("UICorner")then return end
local af=ae.Parent
if not af or not af:IsA("GuiObject")then return end
local ag=ae.CornerRadius.Offset
if ag>=90 then return end
if af==ad then
ae.CornerRadius=UDim.new(0,math.max(ag,26))
elseif af.AbsoluteSize.X>=180 and af.AbsoluteSize.Y>=56 and ag>=6 then
ae.CornerRadius=UDim.new(0,math.max(ag+4,18))
elseif ag>=4 and ag<=12 then
ae.CornerRadius=UDim.new(0,ag+4)
end
end
for ae,af in ipairs(ac:GetDescendants())do pcall(bump,af)end
end
local function applyGlassToCircle(ac)
if not ac or not ac.Parent then return false end
if not(ac:IsA("GuiButton")or ac:IsA("Frame"))then return false end
local ad,ae=ac.AbsoluteSize.X,ac.AbsoluteSize.Y
if ad<28 or ad>96 or math.abs(ad-ae)>6 then return false end
local af=ac:FindFirstChildOfClass("UICorner")
local ag=af and(af.CornerRadius.Scale>=0.45 or af.CornerRadius.Offset>=math.floor(ad*0.4))
if not ag then return false end
local ah=(ac.Parent and ac.Parent:IsA("ScreenGui"))
or(ac.Parent and ac.Parent.Parent and ac.Parent.Parent:IsA("ScreenGui")and ad>=36)
if not ah then return false end
local ai=m.themeToken("Surface")or m.themeToken("Background")or Color3.fromRGB(26,30,44)
local aj=ai:Lerp(Color3.new(1,1,1),0.20)
local ak=0.299*aj.R+0.587*aj.G+0.114*aj.B
if ak<0.14 then aj=aj:Lerp(Color3.new(1,1,1),(0.14-ak)/0.86*0.9)end
ac.BackgroundColor3=aj
ac.BackgroundTransparency=0.45
for al,am in ipairs(ac:GetChildren())do
if am:IsA("ImageLabel")then
pcall(function()am.ImageColor3=m.themeToken("Text")or Color3.fromRGB(235,240,250)end)
end
end
for al,am in ipairs(ac:GetChildren())do
if am:IsA("UIStroke")and am.Name~="WuBallGlassRim"then
am.Enabled=false
end
end
if not ac:FindFirstChild("WuBallGlassRim")then
local al=new("UIStroke",{
Name="WuBallGlassRim",
Color=Color3.new(1,1,1),
Transparency=0.14,
Thickness=1.35,
ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
},ac)
new("UIGradient",{
Rotation=135,
Transparency=NumberSequence.new({
NumberSequenceKeypoint.new(0,0.02),
NumberSequenceKeypoint.new(0.4,0.65),
NumberSequenceKeypoint.new(0.75,0.70),
NumberSequenceKeypoint.new(1,0.12),
}),
},al)
end
local al=ac:FindFirstChild("WuBallGlassSheen")
if not al then
al=new("Frame",{
Name="WuBallGlassSheen",
BackgroundColor3=Color3.new(1,1,1),
BackgroundTransparency=0.78,
BorderSizePixel=0,
Active=false,
ZIndex=ac.ZIndex+1,
},ac)
corner(al,999)
new("UIGradient",{
Rotation=90,
Transparency=NumberSequence.new({
NumberSequenceKeypoint.new(0,0.35),
NumberSequenceKeypoint.new(0.55,0.85),
NumberSequenceKeypoint.new(1,1),
}),
},al)
end
al.Size=UDim2.fromScale(1,1)
al.Position=UDim2.fromScale(0,0)
al.Visible=true
local am=ac:FindFirstChild("WuBallPulse")
if am then pcall(function()am:Destroy()end)end
local an=ac:FindFirstChildOfClass("UIScale")
if an then an.Scale=1 end
local function pulseBall(ao)
if not ao or not ao.Parent then return end
local ap=ao:FindFirstChild("WuBallAbsorbScale")
if not ap then
ap=new("UIScale",{Name="WuBallAbsorbScale",Scale=1},ao)
end
local aq=TweenInfo.new(0.08,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
local ar=TweenInfo.new(0.3,Enum.EasingStyle.Back,Enum.EasingDirection.Out)
ap.Scale=1
local as=d:Create(ap,aq,{Scale=0.86})
as.Completed:Connect(function(au)
if au~=Enum.PlaybackState.Cancelled and ap.Parent then
d:Create(ap,ar,{Scale=1}):Play()
end
end)
as:Play()
local au=ao:FindFirstChild("WuBallGlassRim")
if au then
au.Thickness,au.Transparency=2.4,0
d:Create(au,ar,{Thickness=1.35,Transparency=0.14}):Play()
end
end
local function hookBallBtn(ao)
if not ao or not ao:IsA("GuiButton")then return end
if ao:GetAttribute("WuBallSfxBound")then return end
ao:SetAttribute("WuBallSfxBound",true)
ao:SetAttribute("WuSfxHooked",true)
m.makeFreeDrag(ao,ac,true)
ao.Activated:Connect(function()
if not m.alive then return end
if m._ballLastDragAt and(os.clock()-m._ballLastDragAt)<0.18 then return end
local ap=m.oasisPanel
m.playSfx((ap and ap.Visible)and"ballClose"or"ballOpen")
pulseBall(ac)
end)
end
if ac:IsA("GuiButton")then
hookBallBtn(ac)
else
for ao,ap in ipairs(ac:GetDescendants())do
if ap:IsA("GuiButton")then hookBallBtn(ap)end
end
end
return true
end
function m.styleOasisBall(ac,ad)
if not ac then return end
for ae,af in ipairs(ac:GetDescendants())do
if af~=ad then pcall(applyGlassToCircle,af)end
end
local ae={}
local af,ag=pcall(function()return gethui and gethui()end)
if af and ag then ae[#ae+1]=ag end
pcall(function()ae[#ae+1]=game:GetService("CoreGui")end)
pcall(function()if g then ae[#ae+1]=g:FindFirstChildOfClass("PlayerGui")end end)
for ah,ai in ipairs(ae)do
for aj,ak in ipairs(ai:GetChildren())do
if ak:IsA("ScreenGui")and ak.Name:lower():find("oasis")then
for al,am in ipairs(ak:GetDescendants())do
if am~=ad then pcall(applyGlassToCircle,am)end
end
end
end
end
if not m._ballHooked then
m._ballHooked=true
ac.DescendantAdded:Connect(function(ah)
task.delay(0.15,function()
if m.alive and ah~=m.oasisPanel then pcall(applyGlassToCircle,ah)end
end)
end)
end
end
function m.applyDefaultPreset(ac,ad)
if not ad then return end
local ae=ad:FindFirstChildOfClass("UICorner")
if ae then ae.CornerRadius=UDim.new(0,26)end
end
local function findOasisGui()
local ac={}
local ad,ae=pcall(function()return gethui and gethui()end)
if ad and ae then ac[#ac+1]=ae end
pcall(function()ac[#ac+1]=game:GetService("CoreGui")end)
pcall(function()if g then ac[#ac+1]=g:FindFirstChildOfClass("PlayerGui")end end)
for af,ag in ipairs(ac)do
local ah=ag:FindFirstChild("WuScriptOasisUI")
if ah and ah:IsA("ScreenGui")then return ah end
end
return nil
end
m.findOasisGui=findOasisGui
local function findMainPanel(ac)
if not ac then return nil end
for ad,ae in ipairs(ac:GetDescendants())do
if ae:IsA("Frame")and ae.Name=="Window"then return ae end
end
local ad,ae=nil,0
for af,ag in ipairs(ac:GetDescendants())do
if ag:IsA("Frame")and ag.Visible and ag.AbsoluteSize.X>=320 and ag.AbsoluteSize.Y>=220 then
local ah=ag.Parent and ag.Parent.Name or""
if ah~="Column1"and ah~="Column2"then
local ai=ag.AbsoluteSize.X*ag.AbsoluteSize.Y
if ai>ae then
ad,ae=ag,ai
end
end
end
end
if ad then pcall(function()print(string.format("[巫 script] 主面板 = %s (%s) %dx%d",ad.Name,ad.ClassName,ad.AbsoluteSize.X,ad.AbsoluteSize.Y))end)end
return ad
end
function m.sweepOasis(ac,ad)
if not m.glassSweepOn or not ac or not ac.Parent then return end
if ac.AbsoluteSize and ac.AbsoluteSize.Y>0 and ac.AbsoluteSize.Y<96 then return end
local ae=ac:FindFirstChild("WuGlassSweep")
if ae then ae:Destroy()end
local af=ac:FindFirstChild("WuGlassSweepClip")
if not af then
af=new("Frame",{
Name="WuGlassSweepClip",
Size=UDim2.fromScale(1,1),
BackgroundTransparency=1,
BorderSizePixel=0,
ClipsDescendants=true,
ZIndex=2,
},ac)
local ag=ac:FindFirstChildOfClass("UICorner")
if ag then corner(af,ag.CornerRadius.Offset)end
end
local ag=new("Frame",{
Name="WuGlassSweep",
Size=UDim2.new(0.28,0,1,0),
Position=UDim2.new(-0.35,0,0,0),
BackgroundColor3=Color3.new(1,1,1),
BackgroundTransparency=0.89,
BorderSizePixel=0,
ZIndex=3,
},af)
new("UIGradient",{
Rotation=0,
Transparency=NumberSequence.new({
NumberSequenceKeypoint.new(0,1),
NumberSequenceKeypoint.new(0.5,0.25),
NumberSequenceKeypoint.new(1,1),
}),
},ag)
local ah=d:Create(ag,TweenInfo.new(ad or 2.2,Enum.EasingStyle.Quint,Enum.EasingDirection.InOut),{Position=UDim2.new(1.15,0,0,0)})
ah.Completed:Connect(function()if ag and ag.Parent then ag:Destroy()end end)
task.delay(0.18,function()if ag.Parent then ah:Play()end end)
end
function m.applyTextCrisp(ac)
if not ac or not m.glassTextCrisp then return end
local function crisp(ad)
if ad:IsA("TextLabel")or ad:IsA("TextButton")then
if isPixelFontObj(ad)then return end
if ad.TextStrokeTransparency>0.9 then
ad.TextStrokeColor3=j(10,14,22)
ad.TextStrokeTransparency=0.62
end
end
end
for ad,ae in ipairs(ac:GetDescendants())do pcall(crisp,ae)end
if not m._crispHooked then
m._crispHooked=true
ac.DescendantAdded:Connect(function(ad)
if m.glassTextCrisp then pcall(crisp,ad)end
end)
end
end
function m.enhanceControls(ac)
if not ac then return end
local ad={}
local ae=aa and aa.Util
if ae and ae.IconId then
for af,ag in ipairs({"chevron-down","chevron-up","chevron-right","chevron-left"})do
local ah,ai=pcall(ae.IconId,ag)
if ah and ai then ad[ai]=true end
end
end
local function bumpChevron(af)
local ag=af.Image
if type(ag)~="string"or not ad[ag]then return end
local ah=af.Size.X.Offset
if ah<=0 then ah=af.AbsoluteSize.X end
if ah<=0 then return end
if af:IsA("ImageButton")then
if ah<=20 then af.Size=UDim2.fromOffset(24,24)end
elseif af:IsA("ImageLabel")then
if ah<=18 then af.Size=UDim2.fromOffset(18,18)end
end
end
for af,ag in ipairs(ac:GetDescendants())do pcall(bumpChevron,ag)end
if not m._chevronHooked then
m._chevronHooked=true
ac.DescendantAdded:Connect(function(af)
task.defer(function()if m.alive then pcall(bumpChevron,af)end end)
end)
end
end
function m.enhanceTapTargets(ac)
local ad=m.window
if not ad then return end
for ae,af in ipairs(ad.Tabs or{})do
for ag,ah in ipairs(af.Modules or{})do
local ai=af.Page and af.Page:Find(ah)
local aj=ai and ai.Card
if aj then
local ak=aj:FindFirstChild("Key",true)
if ak then pcall(function()ak:Destroy()end)end
if ah.Toggleable then
local al=aj:FindFirstChild("Header")
local am=al and al:FindFirstChild("Hit")
if am then am.Visible=false end
local an=al and al:FindFirstChild("Switch",true)
if an and an.Parent and an.Parent:IsA("TextButton")then
local ao=an.Parent
ao.Size=UDim2.fromOffset(52,40)
ao.ZIndex=5
an.AnchorPoint=Vector2.new(0.5,0.5)
an.Position=UDim2.fromScale(0.5,0.5)
end
end
end
end
end
end
local function cjkTextWidth(ac,ad,ae)
local af=0
for ag,ah in utf8.codes(ac)do
if ah>255 then
af+=ad*1.08
elseif ae or(ah>=65 and ah<=90)then
af+=ad*(ae and 1.0 or 0.74)
else
af+=ad*0.62
end
end
return math.ceil(af)+3
end
function m.fixLabelWidths(ac)
ac=ac or m.oasisGui
if not ac then return end
local function fix(ad)
if not ad:IsA("TextLabel")then return end
if ad.TextTruncate~=Enum.TextTruncate.AtEnd then return end
local ae=ad.Text
if type(ae)~="string"or#ae==0 then return end
local af=cjkTextWidth(ae,ad.TextSize or 13,m.isPixelFontObj(ad))
local ag=ad:FindFirstChildOfClass("UISizeConstraint")
if ag then
local ah=ag.MinSize.X
local ai=ag.MaxSize.X
local aj=af
if ai and ai>0 then aj=math.min(aj,ai)end
if aj>ah then ag.MinSize=Vector2.new(aj,ag.MinSize.Y)end
elseif ad.AutomaticSize==Enum.AutomaticSize.None and ad.Size.X.Offset>0 and ad.Size.X.Scale==0 then
if af>ad.Size.X.Offset then
ad.Size=UDim2.new(0,math.min(af,190),ad.Size.Y.Scale,ad.Size.Y.Offset)
end
end
end
m._widthHooked=m._widthHooked or setmetatable({},{__mode="k"})
local function watch(ad)
if not ad:IsA("TextLabel")or m._widthHooked[ad]then return end
m._widthHooked[ad]=true
local function again()task.defer(function()if m.alive then pcall(fix,ad)end end)end
for ae,af in ipairs({"Size","Text","TextSize","FontFace"})do
ad:GetPropertyChangedSignal(af):Connect(again)
end
end
for ad,ae in ipairs(ac:GetDescendants())do pcall(watch,ae)pcall(fix,ae)end
if not m._widthWatch then
m._widthWatch=ac.DescendantAdded:Connect(function(ad)
task.defer(function()if m.alive then pcall(watch,ad)pcall(fix,ad)end end)
end)
end
end
do
local ac=setmetatable({},{__mode="k"})
local ad=setmetatable({},{__mode="k"})
local ae=setmetatable({},{__mode="k"})
local function props(af)
local ag={}
if af:IsA("GuiObject")then ag[#ag+1]="BackgroundTransparency"end
if af:IsA("TextLabel")or af:IsA("TextButton")or af:IsA("TextBox")then ag[#ag+1]="TextTransparency"end
if af:IsA("ImageLabel")or af:IsA("ImageButton")then ag[#ag+1]="ImageTransparency"end
if af:IsA("UIStroke")then ag[#ag+1]="Transparency"end
return ag
end
local af=setmetatable({},{__mode="k"})
local function place(ag,ah,ai)
local aj={ag}
for ak,al in ipairs(ai and ag:GetChildren()or ag:GetDescendants())do
if not ai or al:IsA("UIStroke")then aj[#aj+1]=al end
end
local ak,al={},{}
for am,an in ipairs(aj)do
local ao=props(an)
if#ao>0 then
local ap=ac[an]
if not ap then
ap={}
for aq,ar in ipairs(ao)do ap[ar]=an[ar]end
ac[an]=ap
end
ak[an],af[an]=ap,al
for aq in pairs(ap)do an[aq]=1 end
end
end
local am=ag:FindFirstChild("WuPlaceScale")
if not am and not ai and not ag:FindFirstChildOfClass("UIScale")then
am=new("UIScale",{Name="WuPlaceScale"},ag)
end
if am then
local an=ae[am]
if an then pcall(function()an:Cancel()end)end
ae[am]=nil
am.Scale=0.96
end
for an in pairs(ak)do
local ao=ad[an]
if ao then pcall(function()ao:Cancel()end)end
ad[an]=nil
end
task.delay(ah,function()
if am and am.Parent then
local an=d:Create(am,TweenInfo.new(0.45,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Scale=1})
ae[am]=an
an:Play()
end
for an,ao in pairs(ak)do
if af[an]==al then
local ap=d:Create(an,TweenInfo.new(0.3,Enum.EasingStyle.Sine,Enum.EasingDirection.Out),ao)
ad[an]=ap
ap:Play()
end
end
task.delay(0.5,function()
for an in pairs(ak)do
if af[an]==al then ac[an],af[an]=nil,nil end
end
end)
end)
end
local function rowsOf(ag)
local ah={}
local ai=ag:FindFirstChild("Body")
local aj=ai and ai:FindFirstChild("Options")
if aj then
for ak,al in ipairs(aj:GetChildren())do
if al:IsA("GuiObject")and al.Visible then ah[#ah+1]=al end
end
table.sort(ah,function(ak,al)return ak.LayoutOrder<al.LayoutOrder end)
end
return ah
end
function m.playPlace(ag)
if m.animOn==false then return end
for ah,ai in ipairs(rowsOf(ag))do
pcall(place,ai,0.04+math.min(ah-1,14)*0.024)
end
end
function m.playEntrance(ag)
if m.animOn==false or not ag then return end
local ah=0
local function at()ah+=1 return math.min(ah-1,10)*0.024 end
for ai,aj in ipairs(ag:GetChildren())do
if aj:IsA("GuiObject")and aj.Name:sub(1,6)=="Column"and aj.Visible then
local ak={}
for al,am in ipairs(aj:GetChildren())do
if am:IsA("GuiObject")and am.Name=="Module"and am.Visible then ak[#ak+1]=am end
end
table.sort(ak,function(al,am)return al.LayoutOrder<am.LayoutOrder end)
ah=0
for al,am in ipairs(ak)do
if al>8 then break end
local an=at()
pcall(place,am,an,true)
local ao=am:FindFirstChild("Header")
if ao then pcall(place,ao,an)end
local ap=am:FindFirstChild("Body")
if ap and ap.Size.Y.Offset>0 then
for aq,ar in ipairs(rowsOf(am))do pcall(place,ar,at())end
end
end
end
end
end
function m.hookExpand()
local ag=m.window
if not ag then return end
for ah,ai in ipairs(ag.Tabs or{})do
for aj,ak in ipairs(ai.Modules or{})do
if not ak._wuPlace and ak.StateChanged then
ak._wuPlace=true
ak.StateChanged:Connect(function(al)
if al~="Expanded"or not ak.Expanded or not m.alive then return end
local am=ai.Page:Find(ak)
if am then pcall(m.playPlace,am.Card)end
end)
end
end
end
end
end
function m.rebuildOasisI18n()
if not m.oasisI18nZh then m.oasisI18nZh=m.oasisI18n end
local ac=m.oasisI18nZh
local ad={}
if m.lang=="zh"then
for ae,af in pairs(ac)do ad[ae]=af end
else
local ae=m.settingsDict and m.settingsDict[m.lang]
for af in pairs(ac)do
ad[af]=(ae and ae[af])or af
end
end
m.oasisI18n=ad
end
function m.refreshLangButtonStyle()
local ac=m.langButton
if not ac then return end
local ad=m.themeToken("Text")or j(230,234,245)
local ae=m.themeToken("Accent")or j(120,150,255)
pcall(function()
ac.BackgroundTransparency=1
if m.langButtonLabel then
m.langButtonLabel.Text=m.langName()
m.langButtonLabel.TextColor3=ad
end
if m.langButtonIcon then m.langButtonIcon.ImageColor3=ae end
end)
end
do
local ac=setmetatable({},{__mode="k"})
local function tween(ad,ae,af,ag,ah)
d:Create(ad,TweenInfo.new(ae,ag or Enum.EasingStyle.Sine,ah or Enum.EasingDirection.Out),af):Play()
end
local function collect(ad)
local ae={}
local function add(af,ag)
local ah=af[ag]
if ah<1 then ae[#ae+1]={af,ag,ah}end
end
local function visit(af)
if af:IsA("GuiObject")then
add(af,"BackgroundTransparency")
if af:IsA("TextLabel")or af:IsA("TextButton")or af:IsA("TextBox")then
add(af,"TextTransparency")
add(af,"TextStrokeTransparency")
end
if af:IsA("ImageLabel")or af:IsA("ImageButton")then add(af,"ImageTransparency")end
elseif af:IsA("UIStroke")then
add(af,"Transparency")
end
end
visit(ad)
for af,ag in ipairs(ad:GetDescendants())do visit(ag)end
return ae
end
local function popScale(ad)
return ad:FindFirstChild("WuPopScale")or new("UIScale",{Name="WuPopScale"},ad)
end
function m.dialogIn(ad,ae)
local af=collect(ad)
ac[ae]=af
if m.animOn==false then return end
for ag,ah in ipairs(af)do ah[1][ah[2]]=1 end
local ag=popScale(ae)
ag.Scale=0.9
tween(ag,0.5,{Scale=1},Enum.EasingStyle.Back)
for ah,ai in ipairs(af)do tween(ai[1],0.28,{[ai[2]]=ai[3]})end
end
function m.dialogOut(ad,ae,af)
if m.animOn==false then af()return end
tween(popScale(ae),0.2,{Scale=0.95},Enum.EasingStyle.Quad,Enum.EasingDirection.In)
for ag,ah in ipairs(ac[ae]or collect(ad))do
if ah[1].Parent then tween(ah[1],0.2,{[ah[2]]=1},Enum.EasingStyle.Sine,Enum.EasingDirection.In)end
end
task.delay(0.21,af)
end
function m.shake(ad)
if m.animOn==false or ad:GetAttribute("WuShaking")then return end
ad:SetAttribute("WuShaking",true)
local ae=ad.Position
task.spawn(function()
for af,ag in ipairs({-12,10,-7,5,-2,0})do
if not ad.Parent then return end
tween(ad,0.055,{Position=ae+UDim2.fromOffset(ag,0)},Enum.EasingStyle.Sine,Enum.EasingDirection.InOut)
task.wait(0.055)
end
ad:SetAttribute("WuShaking",false)
end)
end
end
function m.openLangDialog()
if m.langGui then pcall(function()m.langGui:Destroy()end)m.langGui=nil end
local ac=new("ScreenGui",{Name="WuLangPicker",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=3100})
pcall(function()if syn and syn.protect_gui then syn.protect_gui(ac)end end)
ac.Parent=p.guiParent()
m.langGui=ac
local ad,ae
local af=false
local function close()
if af then return end
af=true
if m.langGui==ac then m.langGui=nil end
m.dialogOut(ad,ae,function()pcall(function()ac:Destroy()end)end)
end
ad=new("TextButton",{
Size=UDim2.fromScale(1,1),
BackgroundColor3=Color3.new(0,0,0),
BackgroundTransparency=0.45,
BorderSizePixel=0,
Text="",
AutoButtonColor=false,
Parent=ac,
})
ad.MouseButton1Click:Connect(function()playClickSfx()close()end)
local ag=(h.CurrentCamera and h.CurrentCamera.ViewportSize)or Vector2.new(1280,720)
local ah=math.min(300,math.floor(ag.X*0.8))
ae=new("Frame",{
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.fromScale(0.5,0.5),
Size=UDim2.fromOffset(ah,0),
AutomaticSize=Enum.AutomaticSize.Y,
BackgroundColor3=j(20,22,34),
BackgroundTransparency=0.08,
BorderSizePixel=0,
Active=true,
Parent=ac,
})
corner(ae,14)
new("UIStroke",{Color=Color3.new(1,1,1),Transparency=0.78,Thickness=1},ae)
new("UIPadding",{PaddingTop=UDim.new(0,14),PaddingBottom=UDim.new(0,12),PaddingLeft=UDim.new(0,14),PaddingRight=UDim.new(0,14)},ae)
new("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},ae)
local ai=new("TextLabel",{
Size=UDim2.new(1,0,0,22),
BackgroundTransparency=1,
Text="选择语言 / Language",
TextColor3=j(240,242,250),
Font=Enum.Font.GothamBold,
TextSize=14,
TextXAlignment=Enum.TextXAlignment.Left,
LayoutOrder=1,
ZIndex=2,
Parent=ae,
})
for aj,ak in ipairs(m.langs)do
local al=(ak.id==m.lang)
local am=new("TextButton",{
Size=UDim2.new(1,0,0,34),
BackgroundColor3=al and j(120,150,255)or j(255,255,255),
BackgroundTransparency=al and 0.78 or 0.94,
BorderSizePixel=0,
Text="",
AutoButtonColor=false,
LayoutOrder=10+aj,
ZIndex=2,
Parent=ae,
})
corner(am,9)
new("TextLabel",{
BackgroundTransparency=1,
Position=UDim2.fromOffset(12,0),
Size=UDim2.new(1,-40,1,0),
Text=ak.name,
TextColor3=al and j(255,255,255)or j(228,232,242),
Font=al and Enum.Font.GothamBold or Enum.Font.GothamMedium,
TextSize=13,
TextXAlignment=Enum.TextXAlignment.Left,
ZIndex=3,
Parent=am,
})
if al then
new("TextLabel",{
AnchorPoint=Vector2.new(1,0.5),
Position=UDim2.new(1,-12,0.5,0),
Size=UDim2.fromOffset(18,18),
BackgroundTransparency=1,
Text="✓",
TextColor3=j(160,220,255),
Font=Enum.Font.GothamBold,
TextSize=13,
ZIndex=3,
Parent=am,
})
end
am.MouseButton1Click:Connect(function()
playClickSfx()
m.applyLanguage(ak.id)
close()
end)
end
local aj=new("TextButton",{
Size=UDim2.new(1,0,0,30),
BackgroundColor3=j(255,255,255),
BackgroundTransparency=0.9,
BorderSizePixel=0,
Text=m.tr("关闭")or"关闭",
TextColor3=j(230,234,245),
Font=Enum.Font.GothamMedium,
TextSize=12,
AutoButtonColor=false,
LayoutOrder=100,
ZIndex=2,
Parent=ae,
})
corner(aj,8)
aj.MouseButton1Click:Connect(function()playClickSfx()close()end)
m.dialogIn(ad,ae)
end
function m.addLangButton(ac)
if m.langButton and m.langButton.Parent then return end
local ad=m.window
if not ad or not ad.Root then return end
local ae=ad.Root:FindFirstChild("Topbar",true)
if not ae then return end
local af,ag,ah=150,8,16
for ai,aj in ipairs(ae:GetDescendants())do
if aj:IsA("TextLabel")and aj.Text==("v"..k.Version)then
local ak=aj.AbsolutePosition
local al=ae.AbsolutePosition
af=ak.X-al.X
ag=ak.Y-al.Y
ah=aj.AbsoluteSize.Y
break
end
end
local ai=new("TextButton",{
Name="WuLangButton",
Size=UDim2.fromOffset(84,18),
Position=UDim2.fromOffset(math.floor(af),math.floor(ag+ah+3)),
BackgroundTransparency=1,
BorderSizePixel=0,
Text="",
AutoButtonColor=false,
Parent=ae,
})
local aj=nil
pcall(function()aj=aa.Util.IconId("languages")end)
if not aj then pcall(function()aj=aa.Util.IconId("globe")end)end
local ak=new("ImageLabel",{
Name="Icon",
Size=UDim2.fromOffset(11,11),
Position=UDim2.fromOffset(1,3),
BackgroundTransparency=1,
Image=aj or"",
ImageColor3=j(120,150,255),
Parent=ai,
})
local al=new("TextLabel",{
Name="Label",
BackgroundTransparency=1,
Position=UDim2.fromOffset(15,0),
Size=UDim2.new(1,-16,1,0),
Text=m.langName(),
TextColor3=j(230,234,245),
Font=Enum.Font.GothamMedium,
TextSize=10,
TextXAlignment=Enum.TextXAlignment.Left,
Parent=ai,
})
m.langButton=ai
m.langButtonLabel=al
m.langButtonIcon=ak
m.refreshLangButtonStyle()
ai.MouseButton1Click:Connect(function()
playClickSfx()
m.openLangDialog()
end)
end
do
local ac=setmetatable({},{__mode="k"})
local function hook(ad)
local ae=ad.Parent and ad:FindFirstChildOfClass("Frame")
if not ae or ae:GetAttribute("WuJelly")then return end
ae:SetAttribute("WuJelly",true)
local af=ae.Size
ae:GetPropertyChangedSignal("Position"):Connect(function()
if ac[ae]or m.animOn==false or not m.alive then return end
ac[ae]=true
d:Create(ae,TweenInfo.new(0.09,Enum.EasingStyle.Sine,Enum.EasingDirection.Out),{Size=af+UDim2.fromOffset(3,-1)}):Play()
task.delay(0.09,function()
if ae.Parent then
d:Create(ae,TweenInfo.new(0.28,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Size=af}):Play()
end
task.delay(0.2,function()ac[ae]=nil end)
end)
end)
end
function m.hookSwitches(ad)
for ae,af in ipairs(ad:GetDescendants())do
if af.Name=="Switch"and af:IsA("Frame")then hook(af)end
end
ad.DescendantAdded:Connect(function(ae)
if ae.Name=="Switch"and ae:IsA("Frame")then task.defer(hook,ae)end
end)
end
end
function m.setupEntranceAnims(ac)
if not ac or m._entranceHooked then return end
m._entranceHooked=true
m.hookSwitches(ac)
for ad,ae in ipairs(ac:GetDescendants())do
if ae:IsA("Frame")and ae.Name=="Page"then
local af=ae
af:GetPropertyChangedSignal("Visible"):Connect(function()
if af.Visible and m.alive then m.playEntrance(af)end
end)
if af.Visible then m.playEntrance(af)end
end
end
end
function m.enhanceOasis()
task.spawn(function()
local ac
for ad=1,15 do
ac=findOasisGui()
if ac then break end
task.wait(0.1)
end
if not ac or not m.alive then return end
m.oasisGui=ac
pcall(m.applySnappyTheme)
pcall(m.removeOasisBall)
pcall(m.hookMinimize)
pcall(m.hookExpand)
pcall(m.bindGlobalUiSfx,ac)
task.delay(0.2,function()if m.alive then pcall(m.decorateProjectDots)pcall(m.fixSectionBorders,m.oasisGui or findOasisGui())end end)
task.delay(0.22,function()
if not m.alive then return end
local ad=m.oasisPanel
if ad and ad.Parent then
local ae=ad:FindFirstChild("Header")or ad:FindFirstChild("TopBar")or ad:FindFirstChild("Topbar")or ad:FindFirstChild("TitleBar")
m.makeFreeDrag(ae or ad,ad,false)
end
pcall(m.enhanceExpandChevrons,m.oasisGui or findOasisGui())
end)
local ad=findMainPanel(ac)
if not ad then return end
m.oasisPanel=ad
pcall(m.unifyWindowBg,ad)
pcall(m.setupSideBar,ad)
if m.glassRimOn then
local ae=ad:FindFirstChild("WuGlassRim")
if ae then ae:Destroy()end
local af=new("UIStroke",{
Name="WuGlassRim",
Color=Color3.new(1,1,1),
Transparency=0.25,
Thickness=1.25,
ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
},ad)
new("UIGradient",{
Rotation=135,
Transparency=NumberSequence.new({
NumberSequenceKeypoint.new(0,0.05),
NumberSequenceKeypoint.new(0.32,0.72),
NumberSequenceKeypoint.new(0.68,0.78),
NumberSequenceKeypoint.new(1,0.18),
}),
},af)
m.loopAnim("rim",ad,
d:Create(af,TweenInfo.new(2.6,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Transparency=0.46}))
end
local ae=ad:FindFirstChild("WuGlassSheen")
if ae then ae:Destroy()end
local af=new("Frame",{
Name="WuGlassSheen",
Size=UDim2.new(1,0,0,64),
BackgroundColor3=Color3.new(1,1,1),
BackgroundTransparency=0.94,
BorderSizePixel=0,
ZIndex=0,
},ad)
local ag=ad:FindFirstChildOfClass("UICorner")or corner(ad,26)
ag.CornerRadius=UDim.new(0,math.max(ag.CornerRadius.Offset,26))
corner(af,ag.CornerRadius.Offset)
new("UIGradient",{
Rotation=90,
Transparency=NumberSequence.new({
NumberSequenceKeypoint.new(0,0.1),
NumberSequenceKeypoint.new(1,1),
}),
},af)
m.applyDefaultPreset(ac,ad)
m.roundOasis(ac,ad)
m.styleOasisBall(ac,ad)
m.i18nAll()
task.delay(0.8,function()
if not m.alive then return end
m.styleOasisBall(ac,ad)
m.i18nAll()
end)
m.applyTextCrisp(ac)
m.setupEntranceAnims(ac)
local function replay(ah)
if not ah then return end
ah:GetPropertyChangedSignal("Visible"):Connect(function()
if not ah.Visible or not m.alive then return end
task.defer(function()
for ai,aj in ipairs(ac:GetDescendants())do
if aj:IsA("Frame")and aj.Name=="Page"and aj.Visible then m.playEntrance(aj)end
end
end)
end)
end
replay(ad)
replay(m.window and m.window.Content)
pcall(m.enhanceControls,ac)
pcall(m.enhanceTapTargets,ac)
pcall(m.restyleOasis)
task.delay(0.6,function()
if m.alive then
pcall(m.enhanceControls,ac)
pcall(m.restyleOasis)
pcall(m.fixLabelWidths)
end
end)
pcall(m.addLangButton,ac)
pcall(m.adaptiveColumns,true)
task.spawn(function()
while m.alive do
task.wait(1.5)
pcall(m.hookExpand)
pcall(m.unifyWindowBg,ad)
pcall(m.adaptiveColumns,true)
for ah,ai in ipairs(m._dynDD or{})do
pcall(function()
local aj=ai.get()
local ak=table.concat(aj,"|")
if ak~=ai.sig then
ai.sig=ak
ai.el:Refresh(aj,true)
end
end)
end
end
end)
pcall(function()
local function updateSmallState()
local ah=ad.AbsoluteSize.Y
local ai=ah<96
local aj=ad:FindFirstChild("WuGlassSheen")
if aj then aj.Visible=not ai end
local ak=ad:FindFirstChild("WuGlassSweepClip")
if ak then ak.Visible=not ai end
local al=m.window
if al and al.SidebarBottom then al.SidebarBottom.Visible=ah>=150 end
end
updateSmallState()
ad:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateSmallState)
end)
pcall(function()
ad:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
if m.alive then m.adaptiveColumns()end
end)
ad:GetPropertyChangedSignal("Size"):Connect(function()
if m.alive then m.adaptiveColumns()end
end)
end)
if aa and aa.Theme and aa.Theme.Changed and not m._themeHooked then
m._themeHooked=true
aa.Theme.Changed:Connect(function()
task.defer(function()
if not m.alive then return end
pcall(m.i18nAll)
pcall(m.refreshLangButtonStyle)
pcall(m.restyleOasis)
pcall(m.styleOasisBall,m.oasisGui,m.oasisPanel)
pcall(m.fixSectionBorders,m.oasisGui)
end)
end)
end
m.blurSrc.ui=ad.Visible
m.refreshBlur()
ad:GetPropertyChangedSignal("Visible"):Connect(function()
if not m.alive then return end
m.blurSrc.ui=ad.Visible
m.refreshBlur()
if ad.Visible then
playOpenSfx()
m.sweepOasis(ad)
end
m.styleOasisBall(ac,ad)
end)
m.sweepOasis(ad)
end)
end
function m.destroyBlur()
local ac=f:FindFirstChild("WuScriptGateBlur")
if ac then pcall(function()ac:Destroy()end)end
end
function q.push(ac,ad,ae,af)
if q.dead then return end
ae=(ae=="success"or ae=="warn"or ae=="error")and ae or"info"
if af and af.silent then return end
ac,ad=tostring(ac or""),tostring(ad or"")
local ag,ah=ac.."|"..ad.."|"..ae,os.clock()
if q.last and q.last.key==ag and ah-q.last.t<2 then return end
q.last={key=ag,t=ah}
if aa and type(aa.Notify)=="function"then
local ai,aj=pcall(function()
aa:Notify({
Title=ac,
Content=ad,
Type=ae,
Duration=k.Notify.dur[ae]or 3,
})
end)
if ai then return end
warn("[巫 script] OasisUI 通知失败："..tostring(aj))
end
pcall(function()
game:GetService("StarterGui"):SetCore("SendNotification",{Title=ac,Text=ad:sub(1,100),Duration=k.Notify.dur[ae]or 3})
end)
end
function p.Confirm(ac,ad,ae,af)
af=af or{}
if m.window and type(m.window.Dialog)=="function"then
local ag,ah=pcall(function()
m.window:Dialog({
Title=tostring(ac or"确认"),
Content=tostring(ad or""),
Buttons={
{Title="取消",Style="Secondary"},
{Title=af.yes or"确定",Style=af.danger and"Danger"or"Primary",Callback=function()
if type(ae)=="function"then ae()end
end},
},
})
end)
if ag then return end
warn("[巫 script] OasisUI 对话框失败："..tostring(ah))
end
end
local function validKey(ac)
if not ac or ac==""then return false end
local ad=tostring(ac):gsub("%s+",""):lower()
local ae=tostring(k.Key):gsub("%s+",""):lower()
return ad~=""and ad==ae
end
function m.keyGate(ac)
local ad=i.WuForceKeyEntry or readf(k.Files.ForceKey)=="1"
if not ad and validKey(readf(k.Files.Key))then ac()return end
local ae=new("ScreenGui",{Name="WuKeyGate",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=1000})
pcall(function()if syn and syn.protect_gui then syn.protect_gui(ae)end end)
ae.Parent=p.guiParent()
m.gate=ae
local af=new("TextButton",{Text="",AutoButtonColor=false,BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=0.5,BorderSizePixel=0,Size=UDim2.fromScale(1,1),ZIndex=1},ae)
m.blurSrc.gate=true m.refreshBlur()
local ag=new("Frame",{
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.fromScale(0.5,0.5),
Size=UDim2.fromOffset(300,0),
AutomaticSize=Enum.AutomaticSize.Y,
BackgroundColor3=j(16,20,28),
BackgroundTransparency=0.16,
BorderSizePixel=0,
Active=true,
},af)
corner(ag,16)
new("UIStroke",{Color=Color3.new(1,1,1),Transparency=0.72,Thickness=1.2},ag)
new("UIPadding",{PaddingTop=UDim.new(0,20),PaddingBottom=UDim.new(0,18),PaddingLeft=UDim.new(0,20),PaddingRight=UDim.new(0,20)},ag)
new("UIListLayout",{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder},ag)
new("TextLabel",{Size=UDim2.new(1,0,0,22),BackgroundTransparency=1,Text=k.Name.." · OasisUI",TextColor3=j(246,248,255),Font=Enum.Font.GothamBold,TextSize=15,TextXAlignment=Enum.TextXAlignment.Left,LayoutOrder=1},ag)
local ah=new("TextBox",{
Size=UDim2.new(1,0,0,34),
BackgroundColor3=j(255,255,255),
BackgroundTransparency=0.9,
BorderSizePixel=0,
ClearTextOnFocus=false,
Text="",
PlaceholderText="请输入卡密",
PlaceholderColor3=j(150,160,180),
TextColor3=j(246,248,255),
Font=Enum.Font.GothamMedium,
TextSize=13,
TextXAlignment=Enum.TextXAlignment.Left,
LayoutOrder=2,
},ag)
corner(ah,10)
new("UIPadding",{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)},ah)
new("UIStroke",{Color=Color3.new(1,1,1),Transparency=0.78,Thickness=1},ah)
local ai=new("TextLabel",{Size=UDim2.new(1,0,0,16),BackgroundTransparency=1,Text="",TextColor3=k.Status.err,Font=Enum.Font.GothamMedium,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,LayoutOrder=3},ag)
local aj=false
local function try()
if aj then return end
if validKey(ah.Text)then
aj=true
writef(k.Files.Key,trim(ah.Text))
writef(k.Files.ForceKey,"")
m.blurSrc.gate=false
m.refreshBlur()
m.dialogOut(af,ag,function()
ae:Destroy()
m.gate=nil
if m.alive then ac()end
end)
else
ai.Text="卡密错误，请重试"
m.shake(ag)
end
end
local ak=new("Frame",{Size=UDim2.new(1,0,0,32),BackgroundTransparency=1,LayoutOrder=4},ag)
new("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,10)},ak)
local function gbtn(al,am,an)
local ao=new("TextButton",{
Size=UDim2.new(0.5,-5,1,0),
BackgroundColor3=am and j(90,160,255)or j(255,255,255),
BackgroundTransparency=am and 0.1 or 0.88,
BorderSizePixel=0,
Text=al,
TextColor3=am and j(12,16,24)or j(246,248,255),
Font=Enum.Font.GothamBold,
TextSize=13,
AutoButtonColor=true,
},ak)
corner(ao,10)
ao.MouseButton1Click:Connect(an)
end
gbtn("进入",true,try)
gbtn("复制联系",false,function()ai.TextColor3=k.Status.ok ai.Text=copyText(k.Contact)and("已复制："..k.Contact)or k.Contact end)
ah.FocusLost:Connect(function(al)if al then try()end end)
m.dialogIn(af,ag)
end
function m.refreshStatus()
if not m.stat then return end
local ac,ad=r.status()
local ae=k.Status[ad]or k.Status.dim
pcall(function()
if type(m.stat.SetValue)=="function"then
m.stat:SetValue(ac,ae)
elseif type(m.stat.Set)=="function"then
m.stat:Set(ac,ae)
end
end)
end
function m.initAll()
local ac,ad=r.initAll()
if not ac then q.push("一键启动",ad,"info")m.refreshStatus()return end
if#ad.fail==0 then
q.push("一键启动",string.format("初始化完成 %d",ad.total),"success")
else
q.push("一键启动",string.format("部分失败 %d",#ad.fail),"warn")
q.push("不可用的模块",table.concat(ad.fail,"\n"),"warn")
end
m.refreshStatus()
end
function m.stopAll()
local ac=r.disableAll(true)
if ac>0 then q.push("停止功能","已停止 "..ac.." 项功能","success")else q.push("停止功能","没有正在运行的功能","info")end
end
local function ctlId(ac,ad)return"wu_"..ac.id..(ad and("_"..tostring(ad))or"")end
local function setElem(ac,ad)
if not ac then return end
pcall(function()
if type(ac.SetValue)=="function"then
ac:SetValue(ad,true)
elseif type(ac.Set)=="function"then
ac:Set(ad,true)
end
end)
end
local function addSettings(ac,ad)
for ae,af in ipairs(ad.def.settings or{})do
local ag=ctlId(ad,af.key or af.text)
if af.type=="slider"then
local ah=af.step or 1
pcall(function()
ac:Slider({
Title=af.text,
Min=af.min,
Max=af.max,
Default=tonumber(ad.Config[af.key])or af.min,
Step=ah,
Suffix=af.suffix or"",
Flag=ag,
Callback=function(ai)playToggleSfx(ai)ad:SetConfig(af.key,ai)end,
})
end)
elseif af.type=="toggle"then
pcall(function()
ac:Toggle({
Title=af.text,
Default=ad.Config[af.key]==true,
Flag=ag,
Callback=function(ah)playToggleSfx(ah)ad:SetConfig(af.key,ah)end,
})
end)
elseif af.type=="input"then
local ah=type(ad.Config[af.key])=="number"
pcall(function()
ac:Input({
Title=af.text,
Default=tostring(ad.Config[af.key]or""),
Placeholder=af.placeholder or"",
Numeric=ah,
Flag=ag,
Callback=function(ai)
local aj=ai
if ah then
aj=tonumber(ai)
if not aj then q.push(ad.Name,"请输入数字","warn")return end
end
ad:SetConfig(af.key,aj)
end,
})
end)
elseif af.type=="choice"then
pcall(function()
ac:Dropdown({
Title=af.text,
Values=af.options or{},
Default=ad.Config[af.key]or(af.options and af.options[1]),
Flag=ag,
Callback=function(ah)playToggleSfx(ah)ad:SetConfig(af.key,ah)end,
})
end)
elseif af.type=="dropdown"then
local ah=type(af.values)=="function"
local function resolveVals()
local ai
if ah then pcall(function()ai=af.values()end)else ai=af.values or af.options end
ai=type(ai)=="table"and ai or{}
if#ai==0 then ai={"（无）"}end
return ai
end
pcall(function()
local ai=resolveVals()
local aj=ad.Config[af.key]
if aj==nil or aj==""then aj=af.default or ai[1]end
local ak=ac:Dropdown({
Title=af.text,
Values=ai,
Default=aj,
Flag=ag,
Callback=function(ak)playToggleSfx(ak)ad:SetConfig(af.key,ak)end,
})
if ak then ad.dd=ad.dd or{}ad.dd[af.key]=ak end
if ah and ak then
m._dynDD=m._dynDD or{}
table.insert(m._dynDD,{el=ak,get=resolveVals,sig=table.concat(ai,"|")})
end
end)
elseif af.type=="button"then
pcall(function()
ac:Button({
Title=af.text,
Callback=function()playClickSfx()af.onClick(ad)end,
})
end)
end
end
end
local function hasSettings(ac)return ac.def.settings and#ac.def.settings>0 end
function m.addFeatureCard(ac,ad)
local ae=(ad.Description~=""and ad.Description)or nil
if ad.kind=="toggle"then
local af
af=ac:Module({
Title=m.tr(ad.Name),
Description=ae,
Flag=ctlId(ad),
Default=ad.Enabled==true,
Callback=function(ag)
if ag==ad.Enabled then return end
playToggleSfx(ag)
local ah=ad:Toggle(ag)
if ah==false then setElem(af,ad.Enabled)end
end,
})
ad:Watch(function()setElem(af,ad.Enabled)end)
ad.ctl=af
m.langReg(ad.Name,function(ag)pcall(af.SetTitle,af,ag)end)
if ad.id=="esp_main"and m.attachEsp2DPreview then
pcall(m.attachEsp2DPreview,af)
end
if hasSettings(ad)then addSettings(af,ad)end
return af
else
local af=ad.Category=="游戏脚本"
local ag=ac:Section({
Title=m.tr(ad.Name),
Description=ae,
})
if not af then m.langReg(ad.Name,function(ah)pcall(ag.SetTitle,ag,ah)end)end
if hasSettings(ad)then addSettings(ag,ad)end
local ah=af and("加载 "..ad.Name)or m.tr(ad.Name)
pcall(function()
ag:Button({
Title=ah,
Callback=function()
playClickSfx()
if ad.Enabled and ad.def.once then q.push(ad.Name,"已执行过","info")return end
ad.Enabled=false
ad:Enable()
end,
})
end)
return ag
end
end
m.projectStatusMeta={
discontinued={
label="停止维护中",
color=j(20,22,28),
stroke=j(188,196,210),
strokeTrans=0.42,
msg="该项目停止维护中",
},
untested={
label="未经测试",
color=j(245,194,66),
stroke=j(255,228,140),
strokeTrans=0.45,
msg="未经测试可能导致封号等问题",
},
ok={
label="正常使用",
color=j(78,204,130),
stroke=j(150,238,185),
strokeTrans=0.48,
msg="正常使用",
},
}
function m.getProjectStatus(ac)
if not ac or ac.Category~="独立项目"then return nil,nil end
local ad=k.ProjectStatus or{}
local ae=ad[ac.id]or"ok"
local af=m.projectStatusMeta[ae]or m.projectStatusMeta.ok
return ae,af
end
function m.showProjectDialog(ac,ad,ae,af)
if not m.alive then return end
local ag=m.projDlgGui
if ag then pcall(function()ag:Destroy()end)end
local ah=new("ScreenGui",{
Name="WuProjectStatusDlg",
ResetOnSpawn=false,
IgnoreGuiInset=true,
DisplayOrder=9500,
ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
})
pcall(function()if syn and syn.protect_gui then syn.protect_gui(ah)end end)
ah.Parent=p.guiParent()
m.projDlgGui=ah
local ai=m.themeToken("Surface")or m.themeToken("Background")or j(20,24,34)
local aj=m.ink(nil,"Text")
local ak=m.dimInk(nil,"TextMuted")
local al=m.themeToken("Accent")or j(90,160,255)
local am=m.themeToken("Border")or Color3.new(1,1,1)
local an=new("TextButton",{
Text="",
AutoButtonColor=false,
BackgroundColor3=Color3.new(0,0,0),
BackgroundTransparency=0.48,
BorderSizePixel=0,
Size=UDim2.fromScale(1,1),
},ah)
local ao=new("Frame",{
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.fromScale(0.5,0.5),
Size=UDim2.fromOffset(312,0),
AutomaticSize=Enum.AutomaticSize.Y,
BackgroundColor3=ai,
BackgroundTransparency=0.12,
BorderSizePixel=0,
Active=true,
},an)
corner(ao,16)
new("UIStroke",{
Color=am:Lerp(Color3.new(1,1,1),0.35),
Transparency=0.52,
Thickness=1.2,
ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
},ao)
new("UIPadding",{PaddingTop=UDim.new(0,18),PaddingBottom=UDim.new(0,16),PaddingLeft=UDim.new(0,18),PaddingRight=UDim.new(0,18)},ao)
new("UIListLayout",{Padding=UDim.new(0,12),SortOrder=Enum.SortOrder.LayoutOrder},ao)
local ap=new("Frame",{Size=UDim2.new(1,0,0,22),BackgroundTransparency=1,LayoutOrder=1},ao)
local aq=new("Frame",{
AnchorPoint=Vector2.new(0,0.5),
Position=UDim2.new(0,0,0.5,0),
Size=UDim2.fromOffset(10,10),
BackgroundColor3=ae.color,
BorderSizePixel=0,
},ap)
corner(aq,999)
new("UIStroke",{Color=ae.stroke,Transparency=ae.strokeTrans,Thickness=1.2},aq)
new("TextLabel",{
Position=UDim2.new(0,18,0,0),
Size=UDim2.new(1,-18,1,0),
BackgroundTransparency=1,
Text=tostring(ac).." · "..tostring(ae.label),
TextColor3=aj,
Font=Enum.Font.GothamBold,
TextSize=14,
TextXAlignment=Enum.TextXAlignment.Left,
TextTruncate=Enum.TextTruncate.AtEnd,
},ap)
new("TextLabel",{
Size=UDim2.new(1,0,0,0),
AutomaticSize=Enum.AutomaticSize.Y,
BackgroundTransparency=1,
Text=tostring(ae.msg),
TextColor3=ak,
Font=Enum.Font.GothamMedium,
TextSize=13,
TextWrapped=true,
TextXAlignment=Enum.TextXAlignment.Left,
LayoutOrder=2,
},ao)
local ar=false
local function closeDlg(as)
if ar then return end
ar=true
m.dialogOut(an,ao,function()
if ah and ah.Parent then pcall(function()ah:Destroy()end)end
if m.projDlgGui==ah then m.projDlgGui=nil end
if type(as)=="function"then as()end
end)
end
local as=new("Frame",{Size=UDim2.new(1,0,0,34),BackgroundTransparency=1,LayoutOrder=3},ao)
new("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,10),HorizontalAlignment=Enum.HorizontalAlignment.Right},as)
local function makeBtn(au,av,aw,ax)
local ay=new("TextButton",{
Size=UDim2.new(aw,aw<1 and-5 or 0,1,0),
BackgroundColor3=av and al or ai:Lerp(Color3.new(1,1,1),0.14),
BackgroundTransparency=av and 0.1 or 0.28,
BorderSizePixel=0,
Text=au,
TextColor3=av and j(12,16,24)or aj,
Font=Enum.Font.GothamBold,
TextSize=13,
AutoButtonColor=true,
},as)
corner(ay,10)
if not av then
new("UIStroke",{Color=am:Lerp(Color3.new(1,1,1),0.3),Transparency=0.65,Thickness=1},ay)
end
ay.Activated:Connect(function()
playClickSfx()
closeDlg(ax)
end)
end
if ad=="untested"then
makeBtn("取消",false,0.5,nil)
makeBtn("继续",true,0.5,af)
else
makeBtn("取消",false,1,nil)
end
an.Activated:Connect(function()
playClickSfx()
closeDlg(nil)
end)
m.dialogIn(an,ao)
end
function m.decorateProjectDots()
local ac=m.oasisGui or findOasisGui()
if not ac or not m._projectBtnEntries then return end
local ad={}
for ae,af in ipairs(m._projectBtnEntries)do
ad[af.label]=af
if af.btn and af.btn.Title then ad[af.btn.Title]=af end
end
for ae,af in ipairs(ac:GetDescendants())do
if af:IsA("TextLabel")then
local ag=ad[af.Text]
local ah=ag and af.Parent
if ah and ah:IsA("GuiButton")and not ah:FindFirstChild("WuProjectStatusDot")then
local ai=ag.meta
local aj=new("Frame",{
Name="WuProjectStatusDot",
Size=UDim2.fromOffset(10,10),
BackgroundColor3=ai.color,
BorderSizePixel=0,
LayoutOrder=0,
ZIndex=(ah.ZIndex or 1)+4,
},ah)
corner(aj,999)
new("UIStroke",{Color=ai.stroke,Transparency=ai.strokeTrans,Thickness=1.25},aj)
end
end
end
if not m._dotWatch then
pcall(function()
m._dotWatch=ac.DescendantAdded:Connect(function(ae)
if m._dotQueued or not ae:IsA("TextLabel")then return end
if not(ae.Parent and ae.Parent.Name=="Button")then return end
m._dotQueued=true
task.delay(0.15,function()
m._dotQueued=false
if m.alive then pcall(m.decorateProjectDots)end
end)
end)
end)
end
for ae,af in ipairs(ac:GetDescendants())do
if af:IsA("TextLabel")and af.Text=="状态说明"then
local ag=af.Parent
if ag and not ag:FindFirstChild("WuProjectLegendBar")then
for ah,ai in ipairs(ag:GetChildren())do
if ai:IsA("TextLabel")and ai~=af then
ai.Text=""
ai.Visible=false
end
end
local ah=new("Frame",{
Name="WuProjectLegendBar",
AnchorPoint=Vector2.new(1,0.5),
Position=UDim2.new(1,-6,0.5,0),
Size=UDim2.new(0,0,1,0),
AutomaticSize=Enum.AutomaticSize.X,
BackgroundTransparency=1,
ZIndex=(af.ZIndex or 1)+5,
},ag)
new("UIListLayout",{
FillDirection=Enum.FillDirection.Horizontal,
VerticalAlignment=Enum.VerticalAlignment.Center,
Padding=UDim.new(0,12),
},ah)
local ai={
m.projectStatusMeta.ok,
m.projectStatusMeta.untested,
m.projectStatusMeta.discontinued,
}
local aj=m.dimInk(nil,"TextMuted")
for ak,al in ipairs(ai)do
local am=new("Frame",{
Size=UDim2.fromOffset(0,18),
AutomaticSize=Enum.AutomaticSize.X,
BackgroundTransparency=1,
},ah)
new("UIListLayout",{
FillDirection=Enum.FillDirection.Horizontal,
VerticalAlignment=Enum.VerticalAlignment.Center,
Padding=UDim.new(0,5),
},am)
local an=new("Frame",{
Size=UDim2.fromOffset(9,9),
BackgroundColor3=al.color,
BorderSizePixel=0,
LayoutOrder=1,
},am)
corner(an,999)
new("UIStroke",{
Color=al.stroke,
Transparency=al.strokeTrans,
Thickness=1.2,
},an)
new("TextLabel",{
Size=UDim2.fromOffset(0,16),
AutomaticSize=Enum.AutomaticSize.X,
BackgroundTransparency=1,
Text=al.label,
TextColor3=aj,
Font=Enum.Font.GothamMedium,
TextSize=11,
LayoutOrder=2,
},am)
end
end
end
end
end
function m.fixSectionBorders(ac)
ac=ac or m.oasisGui
if not ac or not ac.Parent then return end
local ad=m.oasisPanel
local function isWu(ae)return string.sub(ae,1,2)=="Wu"end
local function soften(ae)
if ae==ad or isWu(ae.Name)then return end
if ae.BorderSizePixel and ae.BorderSizePixel>0 then pcall(function()ae.BorderSizePixel=0 end)end
local af
for ag,ah in ipairs(ae:GetChildren())do
if ah:IsA("UIStroke")and not isWu(ah.Name)then af=ah break end
end
if not af then return end
local ag=ae.AbsoluteSize
if not(ae.Name=="Module"or(ag.X>=220 and ag.Y>=64))then return end
local ah=ae:FindFirstChildOfClass("UICorner")
if not ah then ah=new("UICorner",{CornerRadius=UDim.new(0,16)},ae)end
if ah.CornerRadius.Scale==0 and ah.CornerRadius.Offset<14 then
ah.CornerRadius=UDim.new(0,16)
end
if af.Transparency<0.82 then af.Transparency=0.82 end
end
for ae,af in ipairs(ac:GetDescendants())do
local ag=af.ClassName
if ag=="Frame"or ag=="ScrollingFrame"or ag=="CanvasGroup"then
pcall(soften,af)
end
end
end
function m.removeOasisBall()
local ac=m.window
if ac and ac.Overlays and ac.Overlays.Mobile then
local ad=ac.Overlays.Mobile
pcall(function()ad.Visible=false end)
pcall(function()ad:Destroy()end)
ac.Overlays.Mobile=nil
end
end
function m.applySnappyTheme()
local ac=aa and aa.Theme
if not(ac and ac.Current)then return end
local ad=tonumber(ac.Current.AnimSpeed)or 1
if ad<1 then
if type(ac.Set)=="function"then pcall(ac.Set,{AnimSpeed=1.25,AnimationSpeed=1.25})end
if ac.Current then
if(tonumber(ac.Current.AnimSpeed)or 1)<1 then ac.Current.AnimSpeed=1.25 end
ac.Current.AnimationSpeed=1.25
end
end
end
function m.refreshSideBarColor()
local ac=m.sideBar
if not ac then return end
local ad=aa and aa.Theme and aa.Theme.Current
local ae=ad and(ad.Accent or ad.AccentAlt)or Color3.fromRGB(0,229,255)
if typeof(ae)~="Color3"then ae=Color3.fromRGB(0,229,255)end
ac.accent=ae
if ac.bar then ac.bar.BackgroundColor3=ae end
if ac.glow then ac.glow.BackgroundColor3=ae end
end
local function morphAccent()
local ac=aa and aa.Theme and aa.Theme.Current
local ad=ac and(ac.Accent or ac.AccentAlt)or Color3.fromRGB(0,229,255)
if typeof(ad)~="Color3"then ad=Color3.fromRGB(0,229,255)end
return ad
end
do
local ac,ad=5,112
local function spring(ae,af,ag)
if ae<=0 then return 0 end
local ah=2*math.pi/ag
if af>=1 then return 1-math.exp(-ah*ae)*(1+ah*ae)end
local ai=ah*math.sqrt(1-af*af)
return 1-math.exp(-af*ah*ae)*(math.cos(ai*ae)+af*ah/ai*math.sin(ai*ae))
end
local function mix(ae,af,ag)return ae+(af-ae)*ag end
local function clamp01(ae)return math.clamp(ae,0,1)end
local function barRect()
local ae=m.sideBar
local af=m.window
local ag=af and af.Root and af.Root.Parent
local ah=ag and ag.AbsoluteSize or Vector2.new(800,400)
local ai=ag and ag.AbsolutePosition or Vector2.new(0,0)
if ae and ae.bar and ae.gui and ae.gui.Enabled then
local aj,ak,al=pcall(function()
local aj=ae.bar.AbsoluteSize
local ak=ae.bar.AbsolutePosition+aj*0.5-ai
if ak.X>=0 and ak.X<=90 and ak.Y>=0 and ak.Y<=ah.Y then return ak,aj end
return nil
end)
if aj and ak then return ak,al end
end
local aj=workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or ah
return Vector2.new(4.5-ai.X,ah.Y-aj.Y*0.5-ai.Y),Vector2.new(ac,ad)
end
local function ensureShell()
local ae=m._morph
if ae and ae.gui.Parent and ae.shell.Parent then return ae end
local af=new("ScreenGui",{
Name="WuScriptMorph",
ResetOnSpawn=false,
IgnoreGuiInset=false,
DisplayOrder=1002,
ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
Enabled=false,
})
pcall(function()if syn and syn.protect_gui then syn.protect_gui(af)end end)
af.Parent=p.guiParent()
local ag=new("Frame",{
Name="Shell",
AnchorPoint=Vector2.new(0.5,0.5),
BackgroundColor3=Color3.new(1,1,1),
BorderSizePixel=0,
ClipsDescendants=true,
Visible=false,
Active=false,
},af)
local ah=new("UICorner",{CornerRadius=UDim.new(0,3)},ag)
local ai=new("UIGradient",{Rotation=90},ag)
local aj=new("UIStroke",{
Color=Color3.new(1,1,1),
Thickness=1.25,
Transparency=1,
ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
},ag)
new("UIGradient",{
Rotation=135,
Transparency=NumberSequence.new({
NumberSequenceKeypoint.new(0,0),
NumberSequenceKeypoint.new(0.35,0.7),
NumberSequenceKeypoint.new(0.65,0.75),
NumberSequenceKeypoint.new(1,0.15),
}),
},aj)
local ak=new("TextLabel",{
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.fromScale(0.5,0.5),
Size=UDim2.fromOffset(240,30),
BackgroundTransparency=1,
Text=k.Name,
Font=Enum.Font.GothamBlack,
TextSize=22,
TextColor3=Color3.fromRGB(246,250,255),
TextTransparency=1,
},ag)
ae={gui=af,shell=ag,cr=ah,fill=ai,rim=aj,mark=ak}
m._morph,m._morphGui=ae,af
return ae
end
local function targetRect(ae)
local af=ae.Root
local ag=af.AbsolutePosition.X+af.AbsoluteSize.X*0.5
local ah=af.AbsolutePosition.Y+af.AbsoluteSize.Y*0.5
local ai=af.AbsoluteSize
local aj=24
local ak,al=pcall(function()
local ak=af:FindFirstChildOfClass("UICorner")
if ak then
local al=ak.CornerRadius
if al.Scale>0 then return al.Scale*math.min(ai.X,ai.Y)end
return al.Offset*((ae.UIScale and ae.UIScale.Scale)or 1)
end
return nil
end)
if ak and al and al>0 then aj=al end
return Vector2.new(ag,ah),ai,aj
end
local function rimRest()return m.glassRimOn and 0.45 or 1 end
local function draw(ae,af)
local ag=morphAccent()
local ah=aa and aa.Theme and aa.Theme.Current
local ai=(ah and ah.Surface)or Color3.fromRGB(22,28,26)
local aj=(ah and ah.Background)or Color3.fromRGB(10,14,12)
local ak=clamp01(af.k)
ae.shell.Position=UDim2.fromOffset(af.x,af.y)
ae.shell.Size=UDim2.fromOffset(af.w,af.h)
ae.shell.BackgroundTransparency=af.a
ae.cr.CornerRadius=UDim.new(0,math.max(0,math.min(af.r,af.w/2,af.h/2)))
ae.fill.Color=ColorSequence.new(ag:Lerp(ai,ak),ag:Lerp(aj,ak))
ae.rim.Transparency=clamp01(mix(1,rimRest(),ak)-0.4*math.sin(math.pi*ak))
ae.mark.TextTransparency=1-0.9*ak*clamp01((af.w-220)/240)
m._morphState=af
end
local function stopFlight()
if m._morphConn then m._morphConn:Disconnect()m._morphConn=nil end
end
local function fly(ae,af,ag,ah,ai,aj)
stopFlight()
local ak=os.clock()
m._morphConn=b.RenderStepped:Connect(function()
if m._morphToken~=ai or not m.alive then return end
local al=os.clock()-ak
if al>=ah.time then
stopFlight()
draw(ae,table.clone(ag))
aj()
return
end
local am=spring(al,ah.damp,ah.w)
local an=spring(al-ah.hLag,ah.damp,ah.h)
local ao=spring(al-ah.pLag,ah.damp,ah.p)
local ap=clamp01(am)
draw(ae,{
x=mix(af.x,ag.x,ao),y=mix(af.y,ag.y,ao),
w=mix(af.w,ag.w,am),h=mix(af.h,ag.h,an),
r=mix(af.r,ag.r,ap)+ah.bulge*math.sin(math.pi*ap),
a=mix(af.a,ag.a,ap),k=mix(af.k,ag.k,ap),
})
end)
end
local function addTween(ae,af,ag,ah,ai)
local aj=d:Create(ae,TweenInfo.new(af,ah or Enum.EasingStyle.Sine,ai or Enum.EasingDirection.Out),ag)
m._shellTweens=m._shellTweens or{}
m._shellTweens[#m._shellTweens+1]=aj
aj:Play()
end
local function cancelTweens()
for ae,af in ipairs(m._shellTweens or{})do pcall(function()af:Cancel()end)end
m._shellTweens={}
end
local function stopSlide(ae)
if ae._slideTween then pcall(function()ae._slideTween:Cancel()end)ae._slideTween=nil end
end
function m._morphCancel()
m._morphToken=(m._morphToken or 0)+1
stopFlight()
cancelTweens()
m._morphBusy,m._morphDir=false,nil
if m._morphGui then m._morphGui.Enabled=false end
if m._morph then m._morph.shell.Visible=false end
local ae=m.window
local af=m._geom
if ae and ae.Root and af then
ae.Root.AnchorPoint=af.anchor
if ae.UIScale and af.uiscale then ae.UIScale.Scale=af.uiscale end
end
end
local function begin(ae)
local af=m.window
local ag,ah=af.Root,af.UIScale
if not m._morphBusy or not m._geom then
m._geom={anchor=ag.AnchorPoint,uiscale=ah and ah.Scale or 1}
end
local ai=ensureShell()
local aj=(m._morphBusy and ai.shell.Visible and not ag.Visible)and m._morphState or nil
m._morphToken=(m._morphToken or 0)+1
stopFlight()
cancelTweens()
m._morphBusy,m._morphDir=true,ae
return af,ag,ah,m._geom,ai,aj,m._morphToken
end
local function settle(ae,af)
if m._morphToken~=ae or not m.alive then return end
local ag,ah,ai=m.window,m._morph,m._geom
local aj,ak=ag.Root,ag.UIScale
ah.shell.Visible=false
ah.gui.Enabled=false
m._morphBusy,m._morphDir=false,nil
aj.AnchorPoint=ai.anchor
if ak then ak.Scale=ai.uiscale end
aj.Visible=af and ag.Visible or false
cancelTweens()
end
function m.morphOpen()
local ae=m.window
if not ae or not ae.Root then return end
if m._morphBusy and m._morphDir=="open"then return end
if ae.Visible and not m._morphBusy then return end
local af=m._morphBusy and ae.Root.Visible
local ag,ah=barRect()
local ai,aj,ak,al,am,an,ao=begin("open")
m.playSfx("ballOpen")
m.setSideBarVisible(false,true)
aj.AnchorPoint=al.anchor
if ak then ak.Scale=al.uiscale end
local function reveal()
if m._morphToken~=ao or not m.alive then return end
m._origSetVisible(ai,true)
stopSlide(ai)
aj.AnchorPoint=al.anchor
aj.Visible=true
if ak then ak.Scale=al.uiscale*0.975 end
task.spawn(function()
b.Heartbeat:Wait()
b.Heartbeat:Wait()
if m._morphToken~=ao or not m.alive then return end
addTween(am.shell,0.28,{BackgroundTransparency=1})
addTween(am.rim,0.28,{Transparency=1})
addTween(am.mark,0.16,{TextTransparency=1})
if ak then addTween(ak,0.42,{Scale=al.uiscale},Enum.EasingStyle.Quint)end
task.delay(0.44,settle,ao,true)
end)
end
if af then
m._origSetVisible(ai,true)
stopSlide(ai)
settle(ao,true)
return
end
local ap,aq,ar=targetRect(ai)
local as=an or{x=ag.X,y=ag.Y,w=ah.X,h=ah.Y,r=ah.X/2,a=0.38,k=0}
local au={x=ap.X,y=ap.Y,w=aq.X,h=aq.Y,r=ar,a=math.clamp(aj.BackgroundTransparency,0,0.5),k=1}
aj.Visible=false
am.gui.Enabled=true
am.shell.Visible=true
draw(am,table.clone(as))
fly(am,as,au,{time=0.5,damp=0.86,w=0.4,h=0.43,p=0.38,hLag=0.035,pLag=0,bulge=30},ao,reveal)
end
function m.morphClose()
local ae=m.window
if not ae or not ae.Root then return end
if m._morphBusy and m._morphDir=="close"then return end
if not ae.Visible and not m._morphBusy then return end
local af,ag,ah,ai,aj,ak,al=begin("close")
m.playSfx("ballClose")
m._origSetVisible(af,false)
stopSlide(af)
ag.AnchorPoint=ai.anchor
if ah then ah.Scale=ai.uiscale end
local am,an,ao=targetRect(af)
local ap=barRect()
local aq={x=ap.X,y=ap.Y,w=ac,h=ad,r=ac/2,a=0.38,k=0}
local function land()
if m._morphToken~=al or not m.alive then return end
m.setSideBarVisible(true,true)
m.bounceSideBar()
addTween(aj.shell,0.16,{BackgroundTransparency=1})
addTween(aj.rim,0.16,{Transparency=1})
task.delay(0.18,settle,al,false)
end
local function collapse(ar)
ag.Visible=false
fly(aj,ar,aq,{time=0.52,damp=1,w=0.34,h=0.4,p=0.4,hLag=0.04,pLag=0.05,bulge=22},al,land)
end
aj.gui.Enabled=true
aj.shell.Visible=true
if ak then
collapse(ak)
return
end
local ar={x=am.X,y=am.Y,w=an.X,h=an.Y,r=ao,a=1,k=1}
local as=math.clamp(ag.BackgroundTransparency,0,0.2)
ag.Visible=true
draw(aj,ar)
aj.rim.Transparency=1
aj.mark.TextTransparency=1
addTween(aj.shell,0.16,{BackgroundTransparency=as})
addTween(aj.rim,0.16,{Transparency=rimRest()})
addTween(aj.mark,0.16,{TextTransparency=0.1})
if ah then addTween(ah,0.16,{Scale=ai.uiscale*0.97})end
task.delay(0.17,function()
if m._morphToken~=al or not m.alive then return end
if ah then ah.Scale=ai.uiscale end
ar.a=as
collapse(ar)
end)
end
end
function m.collapseUI()
local ac=m.window
if not ac then return end
if ac.Minimized then
if m._origSetMinimized then pcall(m._origSetMinimized,ac,false)end
ac.Minimized=false
end
if ac.Visible or m._morphBusy then m.morphClose()end
end
function m.expandUI()
local ac=m.window
if not ac then return end
if ac.Minimized then
if m._origSetMinimized then pcall(m._origSetMinimized,ac,false)end
ac.Minimized=false
end
if not ac.Visible then m.morphOpen()end
end
function m.hookMinimize()
local ac=m.window
if not ac or ac._wuMinHooked then return end
ac._wuMinHooked=true
m._origSetMinimized=ac.SetMinimized
ac.SetMinimized=function(ad,ae)
if ae then m.collapseUI()else m.expandUI()end
end
m._origSetVisible=ac.SetVisible
ac.SetVisible=function(ad,ae)
if ae then m.morphOpen()else m.morphClose()end
end
ac.Toggle=function(ad)
local ae=m._morphBusy and m._morphDir=="open"
if ae or(not m._morphBusy and ad.Visible)then m.morphClose()else m.morphOpen()end
end
end
do
local ac,ad=5,112
local function tween(ae,af,ag,ah,ai)
local aj=d:Create(ae,TweenInfo.new(af,ah or Enum.EasingStyle.Quint,ai or Enum.EasingDirection.Out),ag)
aj:Play()
return aj
end
function m.setSideBarVisible(ae,af)
local ag=m.sideBar
if not ag then return end
local ah,ai,aj,ak=ag.gui,ag.hit,ag.bar,ag.glow
if not ah or not ah.Parent then return end
ae=ae and true or false
m._barToken=(m._barToken or 0)+1
local al=m._barToken
if ae then
ag.visible=true
ah.Enabled=true
ai.Visible=true
m.refreshSideBarColor()
if af or m.animOn==false then
ai.Position=UDim2.new(0,-10,0.5,0)
aj.Size=UDim2.fromOffset(ac,ad)
aj.BackgroundTransparency=0.38
ak.BackgroundTransparency=0.9
return
end
ai.Position=UDim2.new(0,-20,0.5,0)
aj.Size=UDim2.fromOffset(ac,10)
aj.BackgroundTransparency=1
ak.BackgroundTransparency=1
tween(ai,0.5,{Position=UDim2.new(0,-10,0.5,0)})
tween(aj,0.55,{Size=UDim2.fromOffset(ac,ad)},Enum.EasingStyle.Back)
tween(aj,0.25,{BackgroundTransparency=0.38},Enum.EasingStyle.Sine)
tween(ak,0.6,{BackgroundTransparency=0.9},Enum.EasingStyle.Sine)
else
ag.visible=false
if af or m.animOn==false or not ah.Enabled then
ah.Enabled=false
return
end
tween(ai,0.22,{Position=UDim2.new(0,-20,0.5,0)},Enum.EasingStyle.Quart,Enum.EasingDirection.In)
tween(aj,0.22,{Size=UDim2.fromOffset(ac,10),BackgroundTransparency=1},Enum.EasingStyle.Quart,Enum.EasingDirection.In)
tween(ak,0.18,{BackgroundTransparency=1},Enum.EasingStyle.Sine,Enum.EasingDirection.In)
task.delay(0.24,function()
if m._barToken==al and not ag.visible then ah.Enabled=false end
end)
end
end
local function shape(ae,af,ag,ah,ai,aj)
local ak=m.sideBar
if not ak or not ak.visible or m._morphBusy or m.animOn==false then return end
tween(ak.bar,ai,{Size=UDim2.fromOffset(ae,af),BackgroundTransparency=ag},aj)
tween(ak.glow,ai,{BackgroundTransparency=ah},aj)
end
function m.bounceSideBar()
local ae=m.sideBar
if not ae or not ae.visible or m.animOn==false then return end
ae.glow.BackgroundTransparency=0.7
tween(ae.glow,0.7,{BackgroundTransparency=0.9},Enum.EasingStyle.Sine)
local af=tween(ae.bar,0.12,{Size=UDim2.fromOffset(7,130)},Enum.EasingStyle.Sine)
af.Completed:Connect(function(ag)
if ag==Enum.PlaybackState.Completed and ae.visible then
tween(ae.bar,0.45,{Size=UDim2.fromOffset(ac,ad)},Enum.EasingStyle.Back)
end
end)
end
function m.syncSideBar(ae)
ae=ae or m.oasisPanel
local af=m.sideBar
if not af or not ae then return end
if m._morphBusy or m._introActive then return end
m.setSideBarVisible(not ae.Visible)
end
function m.setupSideBar(ae)
if not ae then return end
local af=m.sideBarGui
if af and af.Parent then
m.syncSideBar(ae)
return
end
local ag=p.guiParent()
local ah=new("ScreenGui",{
Name="WuScriptSideBar",
ResetOnSpawn=false,
IgnoreGuiInset=true,
DisplayOrder=1002,
ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
Enabled=false,
})
pcall(function()if syn and syn.protect_gui then syn.protect_gui(ah)end end)
ah.Parent=ag
local ai=new("TextButton",{
Name="BarHit",
AnchorPoint=Vector2.new(0,0.5),
Position=UDim2.new(0,-10,0.5,0),
Size=UDim2.fromOffset(38,160),
BackgroundTransparency=1,
BorderSizePixel=0,
Text="",
AutoButtonColor=false,
Selectable=false,
ZIndex=1,
},ah)
ai:SetAttribute("WuSfxHooked",true)
local aj=new("Frame",{
Name="Glow",
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0,15,0.5,0),
Size=UDim2.fromOffset(16,136),
BackgroundColor3=Color3.fromRGB(0,229,255),
BackgroundTransparency=0.9,
BorderSizePixel=0,
ZIndex=1,
},ai)
corner(aj,8)
new("UIGradient",{
Rotation=90,
Transparency=NumberSequence.new({
NumberSequenceKeypoint.new(0,1),
NumberSequenceKeypoint.new(0.25,0.6),
NumberSequenceKeypoint.new(0.5,0),
NumberSequenceKeypoint.new(0.75,0.6),
NumberSequenceKeypoint.new(1,1),
}),
},aj)
local ak=new("Frame",{
Name="Bar",
AnchorPoint=Vector2.new(0,0.5),
Position=UDim2.new(0,12,0.5,0),
Size=UDim2.fromOffset(ac,ad),
BackgroundColor3=Color3.fromRGB(0,229,255),
BackgroundTransparency=0.38,
BorderSizePixel=0,
ZIndex=2,
},ai)
corner(ak,3)
local al=new("UIGradient",{
Rotation=90,
Offset=Vector2.new(0,-0.22),
Transparency=NumberSequence.new({
NumberSequenceKeypoint.new(0,0.65),
NumberSequenceKeypoint.new(0.22,0),
NumberSequenceKeypoint.new(0.78,0),
NumberSequenceKeypoint.new(1,0.65),
}),
},ak)
m.sideBarGui=ah
m.sideBar={gui=ah,hit=ai,bar=ak,glow=aj,visible=false}
m.refreshSideBarColor()
local am=TweenInfo.new(2.4,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true)
m.loopAnim("barHalo",aj,d:Create(aj,am,{Size=UDim2.fromOffset(22,152)}))
m.loopAnim("barFlow",al,d:Create(al,am,{Offset=Vector2.new(0,0.22)}))
local an=aa and aa.Theme
if an and an.Changed then
m._themeConn=an.Changed:Connect(function()
if m.alive then pcall(m.refreshSideBarColor)end
end)
end
local function isPress(ao)
return ao.UserInputType==Enum.UserInputType.MouseButton1 or ao.UserInputType==Enum.UserInputType.Touch
end
ai.InputBegan:Connect(function(ao)
if isPress(ao)then shape(8,128,0.18,0.76,0.16)end
end)
ai.InputEnded:Connect(function(ao)
if isPress(ao)then shape(ac,ad,0.38,0.9,0.4,Enum.EasingStyle.Back)end
end)
ai.MouseEnter:Connect(function()shape(7,120,0.3,0.84,0.25)end)
ai.MouseLeave:Connect(function()shape(ac,ad,0.38,0.9,0.35)end)
ai.Activated:Connect(function()
if not m.alive then return end
local ao=os.clock()
if m._barLastAct and ao-m._barLastAct<0.22 then return end
m._barLastAct=ao
m.expandUI()
if not m._morphBusy then m.syncSideBar(ae)end
end)
m._barVisibleConn=ae:GetPropertyChangedSignal("Visible"):Connect(function()
if m.alive then pcall(m.syncSideBar,ae)end
end)
m.setSideBarVisible(not ae.Visible and not m._introActive,true)
end
end
function m.makeFreeDrag(ac,ad,ae)
if not(ac and ad)then return end
if ac:GetAttribute("WuFreeDragBound")then return end
ac:SetAttribute("WuFreeDragBound",true)
local af,ag=false,false
local ah,ai,aj=nil,nil,nil
local ak,al,am=nil,nil,nil
local function stopTracking()
if ak then pcall(function()ak:Disconnect()end)ak=nil end
if al then pcall(function()al:Disconnect()end)al=nil end
if am then pcall(function()am:Disconnect()end)am=nil end
af=false
aj=nil
end
local function applyPos(an)
ad.Position=an
if not ae and ad==m.oasisPanel then m._panelRestPos=an end
end
ac.InputBegan:Connect(function(an)
if an.UserInputType~=Enum.UserInputType.MouseButton1 and an.UserInputType~=Enum.UserInputType.Touch then return end
stopTracking()
af=true
ag=false
aj=an
ah=an.Position
ai=ad.Position
ak=c.InputChanged:Connect(function(ao)
if not af or not ah or not ai then return end
if ao.UserInputType~=Enum.UserInputType.MouseMovement and ao.UserInputType~=Enum.UserInputType.Touch then return end
if ao.UserInputType==Enum.UserInputType.Touch and aj and ao~=aj then return end
local ap=ao.Position-ah
if ap.Magnitude>4 then ag=true end
applyPos(UDim2.new(
ai.X.Scale,
ai.X.Offset+ap.X,
ai.Y.Scale,
ai.Y.Offset+ap.Y
))
end)
al=c.InputEnded:Connect(function(ao)
if not af then return end
if ao==aj or ao.UserInputType==Enum.UserInputType.MouseButton1 or ao.UserInputType==Enum.UserInputType.Touch then
if ae and ag then
m._ballLastDragAt=os.clock()
elseif not ae and ad==m.oasisPanel then
m._panelRestPos=ad.Position
end
stopTracking()
end
end)
if an.UserInputType==Enum.UserInputType.Touch then
am=an.Changed:Connect(function(ao)
if ao=="UserInputState"and(an.UserInputState==Enum.UserInputState.End or an.UserInputState==Enum.UserInputState.Cancel)then
stopTracking()
end
end)
end
end)
end
function m.enhanceExpandChevrons(ac)
if not ac then return end
local ad=j(232,238,248)
local function brighten(ae)
if not ae then return ad end
local af,ag,ah,ai=pcall(function()return ae:ToHSV()end)
if not af then return ae:Lerp(ad,0.72)end
if ah and ah>0.35 then return ae end
if ai and ai<0.78 then
return ae:Lerp(ad,0.72)
end
return ae:Lerp(ad,0.35)
end
local function tweak(ae)
if not(ae and ae.Parent)then return end
local af=m.window
if af and((af.Sidebar and ae:IsDescendantOf(af.Sidebar))or(af.SidebarBottom and ae:IsDescendantOf(af.SidebarBottom)))then return end
if ae:IsA("ImageLabel")or ae:IsA("ImageButton")then
local ag,ah=ae.AbsoluteSize.X,ae.AbsoluteSize.Y
if ag>=8 and ag<=28 and ah>=8 and ah<=28 and math.abs(ag-ah)<=10 then
if ae.Image==""then return end
if ae.ImageTransparency>0.14 then
ae.ImageTransparency=0.14
end
if ae:GetAttribute("WuTint")~=ae.ImageColor3 then
local ai=brighten(ae.ImageColor3)
ae:SetAttribute("WuTint",ai)
ae.ImageColor3=ai
end
end
elseif ae:IsA("TextLabel")then
local ag=ae.Text
if ag=="v"or ag=="V"or ag=="^"or ag==">"or ag=="▾"or ag=="▸"or ag=="⌄"or ag=="›"or ag=="▼"or ag=="▲"then
if ae.TextTransparency>0.14 then
ae.TextTransparency=0.14
end
ae.TextColor3=brighten(ae.TextColor3)
end
end
end
for ae,af in ipairs(ac:GetDescendants())do
pcall(tweak,af)
end
if not ac:GetAttribute("WuChevWatch")then
ac:SetAttribute("WuChevWatch",true)
ac.DescendantAdded:Connect(function(ae)
task.defer(function()pcall(tweak,ae)end)
end)
end
end
function m.buildCategory(ac,ad)
if#ad==0 then return end
local ae=m.tabs[ac]
if not ae then
ae=m.window:Tab({Title=m.tr(ac),Icon=k.Icons[ac]or"layers",Columns=2})
ae.WuAdaptive=true
m.tabs[ac]=ae
m.langReg(ac,function(af)ae:SetTitle(af)end)
pcall(m.applyPageColumns,ae,m._colCount or 1)
end
local af,ag,ah={},{},{}
for ai,aj in ipairs(ad)do
if hasSettings(aj)then
ah[#ah+1]=aj
elseif aj.kind=="toggle"then
af[#af+1]=aj
else
ag[#ag+1]=aj
end
end
if#af>0 then
local ai=ae:Section({
Title=m.tr(ac),
Description="基础开关",
})
m.langReg(ac,function(aj)ai:SetTitle(aj)end)
for aj,ak in ipairs(af)do
local al
al=ai:Toggle({
Title=m.tr(ak.Name),
Default=ak.Enabled==true,
Flag=ctlId(ak),
Callback=function(am)
if am==ak.Enabled then return end
playToggleSfx(am)
local an=ak:Toggle(am)
if an==false then setElem(al,ak.Enabled)end
end,
})
ak:Watch(function()setElem(al,ak.Enabled)end)
ak.ctl=al
m.langReg(ak.Name,function(am)pcall(al.SetTitle,al,am)end)
end
end
for ai=1,#ag,10 do
local aj=math.min(ai+9,#ag)
local ak=#ag>10 and(" "..ai..(aj>ai and("-"..aj)or""))or""
local al=ae:Section({
Title=m.tr(ac)..((#af>0)and" · 操作"or"")..ak,
Description="点按执行或加载",
})
if#af==0 then
m.langReg(ac,function(am)al:SetTitle(am..ak)end)
end
if ac=="独立项目"and ai==1 then
m._projectBtnEntries=m._projectBtnEntries or{}
pcall(function()
al:Label({Text="状态说明",Value=" "})
end)
end
for am=ai,aj do
local an=ag[am]
local ao=an.Category=="游戏脚本"
local ap=ao and("加载 "..an.Name)or m.tr(an.Name)
local aq,ar=m.getProjectStatus(an)
local as
if aq and ar then
as={id=an.id,label=ap,key=aq,meta=ar}
table.insert(m._projectBtnEntries,as)
end
local function runProject()
if an.Enabled and an.def.once then q.push(an.Name,"已执行过","info")return end
an.Enabled=false
an:Enable()
end
local au=al:Button({
Title=ap,
Callback=function()
playClickSfx()
if aq=="discontinued"then
m.showProjectDialog(ap,aq,ar,nil)
return
elseif aq=="untested"then
m.showProjectDialog(ap,aq,ar,runProject)
return
end
runProject()
end,
})
if as then as.btn=au end
if not ao and au then
m.langReg(an.Name,function(av)pcall(au.SetTitle,au,av)end)
end
end
if ac=="独立项目"then
task.delay(0.25,function()if m.alive then pcall(m.decorateProjectDots)pcall(m.fixSectionBorders,m.oasisGui or findOasisGui())end end)
end
end
for ai,aj in ipairs(ah)do
m.addFeatureCard(ae,aj)
end
end
local ac="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local ad={}
for ae=1,#ac do ad[string.byte(ac,ae)]=ae-1 end
local function b64decode(ae)
local af={}
local ag,ah=1,#ae
while ag<=ah do
local ai,aj,ak,al=ae:byte(ag),ae:byte(ag+1),ae:byte(ag+2),ae:byte(ag+3)
local am,an=ad[ai]or 0,ad[aj]or 0
local ao=ak and ak~=61 and ad[ak]or nil
local ap=al and al~=61 and ad[al]or nil
af[#af+1]=string.char(am*4+math.floor(an/16))
if ao then af[#af+1]=string.char((an%16)*16+math.floor(ao/4))end
if ao and ap then af[#af+1]=string.char((ao%4)*64+ap)end
ag+=4
end
return table.concat(af)
end
m.logoB64=table.concat({
"iVBORw0KGgoAAAANSUhEUgAAA8AAAAFACAMAAABEJ+VYAAACK1BMVEX///8sR1guQVgxOFgxN1cqN00qQ1MpR1UuS1kpTFkyOFkrR1cnNVciKksdJlEUJEUR",
"Ij4WNkYOLkAUG0ERGjoOGzYMJzoLLz8jJlYLMUAcQFApOGMdMVM2RXcyOWYpRGU3VXhJVpVOTo9JY4k0PXRMWoNCS3g2R1xHV2pES2Zia4ZUWnNNY3F0fJWj",
"rcGWo7fM1uc1RGo8U2O6w9XS2uxTZXWMlatQVm5YZ4WRmrBndIq3vtLGy9ZtgJKrtcd5hZqEi6OZn6+jqrmssb6BiZ18h6KzusjJzNS9wctGVHpQXIZLYG4r",
"LGEtPHM5SYpGSoZYXKJYZatmarZob7hpdsV0dslVV5h1fdKEgtqJiOSSjet6gtmDfMoxL2ctRXRuftFoZqZVaqwPGkBth9RXeLU5WIRkhsliXJ9UdplYeaZL",
"cYh1bLVXaJVlhaxriLFYiaaak+aUitdpeKd2p8eGuNlwmsa3qf52d7V0lLyn1/qa2/dFaZiIqNKWzO3Euf+nmeyKyOTq5v/X1f6DxN5nmLbi3f+ZtuRql9hx",
"sstch8GEicSw4PrGyf+4t/6o5fhJdqOorO1moruWmdhWkqpIdpZweq53hLeH1us6ZYqmtOq2yf6Ae7+Hl8qV4vdUhrdsquHF0f6ry/mSp9i40/1mpdhYmbNO",
"gpyiwe5qsuJ3xNhcmMdncJeK5PR2zd8qVXM4c5AyYXxSpbpTrcVSuck+jKFIlKpfe8A7hJpLqLmb1L8UAAAAAXRSTlMAQObYZgAAgABJREFUeNrtvYmDG9Wd",
"70tIt52lVFXtOlUtIqnbxm7vxm4b22AYbJh7zbTjtllsg80as8QJtHuGLA5LZjIZBggTQiYsYbhAQoYwXF4eWZi8yZ/36uy/31lKVVJVtTz3ngR1qaRWS7I+",
"+v7Ob73mGmt94dovTv2ftKanptlix9O+Y3FfecBuVXdBC56dct+l4Ib/u+pc61zH6/IFz9Nr6/gRuMeIaz1d8Fgsft2+wb6nb33py9d+5Zph66vXTgdBx1xh",
"vuhlyePQXPmpDrii79IJ8eOHZVcEjyN9NcoXPObXosg+HnHF3tNxFNOl7hWrJQ7FOf5D3sF4VPnrcdTgYg8e42Ve/++yZsAhW+bxjGttoEsdiGN148yarel1",
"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",
})
function m.ensureLogo()
if not(isfile and writefile and(getcustomasset or getsynasset))then return nil end
local ae=k.Folder.."/"..k.Files.Logo
pcall(function()
if makefolder and isfolder and not isfolder(k.Folder)then makefolder(k.Folder)end
local af=false
pcall(function()af=isfile(ae)and#readfile(ae)>2000 end)
if not af and type(m.logoB64)=="string"and#m.logoB64>100 then
writefile(ae,b64decode(m.logoB64))
end
end)
local af=getcustomasset or getsynasset
local ag,ah=pcall(af,ae)
if ag and type(ah)=="string"and ah~=""then return ah end
return nil
end
local function addCustomElement(ae,af)
local ag={
Def={},Visible=true,Title="",Children={},_mounts={},
Matches=function()return false end,
Shown=function(ag)return ag.Visible~=false end,
Destroy=function()end,
}
function ag:Mount(ah,ai,aj)
local ak,al=pcall(af,ah,ai)
if ak and al then
al.LayoutOrder=aj or 0
if ai then pcall(function()ai:Give(al)end)end
return al
end
if not ak then warn("[巫 script] 自定义元素渲染失败："..tostring(al))end
return nil
end
ae.Children=ae.Children or{}
table.insert(ae.Children,ag)
for ah,ai in ipairs(ae._views or{})do
ag:Mount(ai.Frame,ai.Maid,#ae.Children)
end
return ag
end
local ae={}
ae.__index=ae
local function clampNum(af,ag,ah)return math.max(ag,math.min(ah,af))end
function ae.new(af,ag)
local ah=setmetatable({},ae)
ah.height=ag or 196
ah.yaw=math.rad(24)
ah.pitch=math.rad(-5)
ah.zoom=1
ah.velYaw=0
ah.dragging=false
ah.lastDrag=0
ah.lastPos=nil
ah.touches={}
ah.pinchDist=nil
ah.parts={}
ah.center=Vector3.new(0,0,0)
ah.bboxH=5
ah.loadToken=0
ah.model=nil
local ai=new("Frame",{
Name="WuAvatarViewer",
Size=(ah.height and ah.height>0)and UDim2.new(1,0,0,ah.height)or UDim2.fromScale(1,1),
BackgroundTransparency=1,
BorderSizePixel=0,
ClipsDescendants=true,
},af)
ah.root=ai
local aj=new("ViewportFrame",{
Name="Viewport",
Size=UDim2.fromScale(1,1),
BackgroundTransparency=1,
Ambient=j(205,208,230),
LightColor=j(255,255,255),
LightDirection=Vector3.new(-0.4,-1,-0.6),
},ai)
ah.viewport=aj
local ak=new("Camera",{Name="Cam",FieldOfView=32},aj)
aj.CurrentCamera=ak
ah.cam=ak
local al=new("TextButton",{
Name="Input",
Text="",
BackgroundTransparency=1,
BorderSizePixel=0,
AutoButtonColor=false,
Size=UDim2.fromScale(1,1),
Active=true,
ZIndex=5,
},ai)
ah.overlay=al
new("TextLabel",{
Name="Hint",
Text="拖动旋转 · 双指/滚轮缩放",
Font=Enum.Font.GothamMedium,
TextSize=10,
TextColor3=j(150,156,170),
BackgroundTransparency=1,
AnchorPoint=Vector2.new(0.5,1),
Position=UDim2.new(0.5,0,1,-3),
Size=UDim2.fromOffset(220,14),
},ai)
local function findScroll(am)
local an=am
while an do
if an:IsA("ScrollingFrame")then return an end
an=an.Parent
end
return nil
end
local function lockScroll(am)
local an=ah.scrollFrame
if an and an.Parent then pcall(function()an.ScrollingEnabled=not am end)end
end
al.InputBegan:Connect(function(am)
local an=am.UserInputType
if an==Enum.UserInputType.MouseButton1 or an==Enum.UserInputType.Touch then
ah.dragging=true
ah.velYaw=0
ah.lastPos=am.Position
ah.lastDrag=os.clock()
if not ah.scrollFrame then ah.scrollFrame=findScroll(ai)end
lockScroll(true)
if an==Enum.UserInputType.Touch then ah.touches[am]=am.Position end
end
end)
al.InputChanged:Connect(function(am)
local an=am.UserInputType
if an==Enum.UserInputType.Touch then
ah.touches[am]=am.Position
local ao={}
for ap,aq in pairs(ah.touches)do ao[#ao+1]=aq end
if#ao>=2 then
local ap=(ao[1]-ao[2]).Magnitude
if ah.pinchDist and ah.pinchDist>0 and ap>0 then
ah.zoom=clampNum(ah.zoom*(ap/ah.pinchDist),0.6,2.2)
end
ah.pinchDist=ap
ah.dragging=false
return
end
ah.pinchDist=nil
end
if ah.dragging and ah.lastPos and(an==Enum.UserInputType.MouseMovement or an==Enum.UserInputType.Touch)then
local ao=am.Position
local ap,aq=ao.X-ah.lastPos.X,ao.Y-ah.lastPos.Y
ah.lastPos=ao
ah.yaw=ah.yaw+ap*0.012
ah.pitch=clampNum(ah.pitch+aq*0.008,math.rad(-55),math.rad(55))
ah.velYaw=ap*0.012
ah.lastDrag=os.clock()
end
if an==Enum.UserInputType.MouseWheel then
ah.zoom=clampNum(ah.zoom+am.Position.Z*0.08,0.6,2.2)
end
end)
al.InputEnded:Connect(function(am)
local an=am.UserInputType
if an==Enum.UserInputType.Touch then
ah.touches[am]=nil
ah.pinchDist=nil
end
if an==Enum.UserInputType.MouseButton1 or an==Enum.UserInputType.Touch then
if next(ah.touches)==nil then
ah.dragging=false
lockScroll(false)
end
end
end)
ah.upConn=c.InputEnded:Connect(function(am)
local an=am.UserInputType
if an~=Enum.UserInputType.Touch and an~=Enum.UserInputType.MouseButton1 then return end
if not ah.dragging and not ah.touches[am]then return end
ah.touches[am]=nil
ah.pinchDist=nil
if next(ah.touches)==nil then
ah.dragging=false
lockScroll(false)
end
end)
ah.conn=b.RenderStepped:Connect(function(am)
if not ah.root then return end
if not ah.root.Parent then
ah._orphan=(ah._orphan or 0)+am
if ah._orphan>3 then ah:Destroy()end
return
end
ah._orphan=0
if not m.isShown(ah.viewport)then return end
local an=os.clock()
if not ah.dragging then
if math.abs(ah.velYaw)>0.0006 then
local ao=math.min(am*60,4)
ah.yaw=ah.yaw+ah.velYaw*ao
ah.velYaw=ah.velYaw*0.92^ao
elseif an-ah.lastDrag>1.6 and m.animOn~=false then
ah.yaw=ah.yaw+am*0.5
end
end
ah:apply()
end)
return ah
end
function ae:apply()
if not self.model or#self.parts==0 then return end
local af=self.yaw*1000003+self.pitch*7919+self.zoom*104729+(self.bboxH or 0)
if af==self._key then return end
self._key=af
local ag=CFrame.Angles(0,self.yaw,0)*CFrame.Angles(self.pitch,0,0)
local ah=self.center
for ai,aj in ipairs(self.parts)do
local ak=aj.part
if ak and ak.Parent then
ak.CFrame=ag*(aj.cf-ah)
end
end
local ai=self.bboxH or 5
local aj=(ai*0.58)/math.tan(math.rad(self.cam.FieldOfView*0.5))/self.zoom
aj=clampNum(aj,3,40)
self.cam.CFrame=CFrame.lookAt(Vector3.new(0,0,-aj),Vector3.new(0,0,0))
end
function ae:setUser(af)
af=tonumber(af)
if not af then return end
self.userId=af
self.loadToken=self.loadToken+1
local ag=self.loadToken
task.spawn(function()
local ah,ai=pcall(function()
return a:CreateHumanoidModelFromUserId(af)
end)
if not ah or not ai then
if ah and ai then pcall(function()ai:Destroy()end)end
return
end
if ag~=self.loadToken then pcall(function()ai:Destroy()end)return end
if self.model then pcall(function()self.model:Destroy()end)end
self.parts={}
self.model=ai
ai.Parent=self.viewport
for aj,ak in ipairs(ai:GetDescendants())do
if ak:IsA("Accessory")then
local al=ak:FindFirstChild("Handle")
if al then
for am,an in ipairs(ak:GetDescendants())do
if an:IsA("Weld")and an.Part0==al and an.Part1 then
pcall(function()al.CFrame=an.Part1.CFrame*an.C1*an.C0:Inverse()end)
end
end
end
end
end
for aj,ak in ipairs(ai:GetDescendants())do
if ak:IsA("BasePart")then
ak.Anchored=true
ak.CanCollide=false
table.insert(self.parts,{part=ak,cf=ak.CFrame})
end
end
local aj,ak
local function grow(al)
local am,an=al.CFrame,al.Size
local ao,ap,aq=am.RightVector,am.UpVector,am.LookVector
local ar=(math.abs(ao.X)*an.X+math.abs(ap.X)*an.Y+math.abs(aq.X)*an.Z)*0.5
local as=(math.abs(ao.Y)*an.X+math.abs(ap.Y)*an.Y+math.abs(aq.Y)*an.Z)*0.5
local au=(math.abs(ao.Z)*an.X+math.abs(ap.Z)*an.Y+math.abs(aq.Z)*an.Z)*0.5
local av=Vector3.new(am.X-ar,am.Y-as,am.Z-au)
local aw=Vector3.new(am.X+ar,am.Y+as,am.Z+au)
aj=aj and Vector3.new(math.min(aj.X,av.X),math.min(aj.Y,av.Y),math.min(aj.Z,av.Z))or av
ak=ak and Vector3.new(math.max(ak.X,aw.X),math.max(ak.Y,aw.Y),math.max(ak.Z,aw.Z))or aw
end
for al,am in ipairs(ai:GetChildren())do
if am:IsA("BasePart")and am.Name~="HumanoidRootPart"then pcall(grow,am)end
end
if aj and ak then
self.center=(aj+ak)*0.5
self.bboxH=clampNum(ak.Y-aj.Y,3,9)
local al=math.max(8,self.bboxH*1.6)
for am,an in ipairs(self.parts)do
local ao=an.part
if ao and ao.Parent and(ao.Position-self.center).Magnitude>al then
pcall(function()ao.Transparency=1 end)
end
end
else
local al,am,an=pcall(function()return ai:GetBoundingBox()end)
if al and am and an then
self.center=am.Position
self.bboxH=clampNum(an.Y,3,9)
end
end
self._key=nil
self:apply()
end)
end
function ae:Destroy()
if self.conn then pcall(function()self.conn:Disconnect()end)self.conn=nil end
if self.upConn then pcall(function()self.upConn:Disconnect()end)self.upConn=nil end
if self.model then pcall(function()self.model:Destroy()end)self.model=nil end
end
function m.openAvatarFullscreen()
local af=m.viewing
if not af then return end
if m.fsGui then pcall(function()m.fsGui:Destroy()end)m.fsGui=nil end
if m.langGui then pcall(function()m.langGui:Destroy()end)m.langGui=nil end
local ag=new("ScreenGui",{Name="WuAvatarFullscreen",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=3000})
pcall(function()if syn and syn.protect_gui then syn.protect_gui(ag)end end)
ag.Parent=p.guiParent()
m.fsGui=ag
local ah=new("TextButton",{
Size=UDim2.fromScale(1,1),
BackgroundColor3=Color3.new(0,0,0),
BackgroundTransparency=0.4,
BorderSizePixel=0,
Text="",
AutoButtonColor=false,
Parent=ag,
})
local function close()
pcall(function()ag:Destroy()end)
if m.fsGui==ag then m.fsGui=nil end
end
ah.MouseButton1Click:Connect(close)
local ai=new("Frame",{
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.fromScale(0.5,0.5),
Size=UDim2.new(0.86,0,0.86,0),
BackgroundColor3=j(16,18,28),
BackgroundTransparency=0.1,
BorderSizePixel=0,
Active=true,
Parent=ag,
})
corner(ai,18)
new("UIStroke",{Color=Color3.new(1,1,1),Transparency=0.75,Thickness=1},ai)
new("TextButton",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text="",AutoButtonColor=false,ZIndex=1,Parent=ai})
local aj=ae.new(ai,0)
aj.root.Size=UDim2.fromScale(1,1)
aj.root.ZIndex=2
aj:setUser(af.id)
ag.Destroying:Connect(function()pcall(aj.Destroy,aj)end)
new("TextLabel",{
Position=UDim2.fromOffset(16,12),
Size=UDim2.new(1,-64,0,20),
BackgroundTransparency=1,
Text=tostring(af.display or af.name).." (@"..tostring(af.name)..")",
TextColor3=j(240,242,250),
Font=Enum.Font.GothamBold,
TextSize=14,
TextXAlignment=Enum.TextXAlignment.Left,
ZIndex=10,
Parent=ai,
})
local ak=new("TextButton",{
AnchorPoint=Vector2.new(1,0),
Position=UDim2.new(1,-10,0,10),
Size=UDim2.fromOffset(36,30),
BackgroundColor3=j(255,255,255),
BackgroundTransparency=0.85,
BorderSizePixel=0,
Text="✕",
TextColor3=j(240,242,250),
Font=Enum.Font.GothamBold,
TextSize=16,
AutoButtonColor=true,
ZIndex=10,
Parent=ai,
})
corner(ak,8)
ak.MouseButton1Click:Connect(function()
playClickSfx()
close()
end)
end
local function buildWelcomeLogo(af)
local ag=new("Frame",{
Name="WuWelcomeLogo",
Size=UDim2.new(1,0,0,172),
BackgroundTransparency=1,
ClipsDescendants=true,
},af)
local ah=new("ImageLabel",{
Name="Banner",
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),
Size=UDim2.new(1,-4,1,-12),
BackgroundTransparency=1,
Image=m.ensureLogo()or"",
ScaleType=Enum.ScaleType.Crop,
ZIndex=2,
},ag)
corner(ah,12)
local ai=new("Frame",{
Name="Shine",
Size=UDim2.new(0.22,0,1,0),
Position=UDim2.new(-0.3,0,0,0),
BackgroundColor3=Color3.new(1,1,1),
BackgroundTransparency=0.86,
BorderSizePixel=0,
ZIndex=3,
},ag)
new("UIGradient",{
Rotation=0,
Transparency=NumberSequence.new({
NumberSequenceKeypoint.new(0,1),
NumberSequenceKeypoint.new(0.5,0.3),
NumberSequenceKeypoint.new(1,1),
}),
},ai)
local aj,ak=Enum.EasingStyle.Sine,Enum.EasingDirection.InOut
ah.Position=UDim2.new(0.5,0,0.5,-3)
ah.Rotation=-0.35
ai.Position=UDim2.new(-0.3,0,0,0)
m.loopAnim("logo",ag,
d:Create(ah,TweenInfo.new(2.2,aj,ak,-1,true),{Position=UDim2.new(0.5,0,0.5,3)}),
d:Create(ah,TweenInfo.new(3.1,aj,ak,-1,true),{Rotation=0.35}),
d:Create(ai,TweenInfo.new(2.4,aj,ak,-1,false,1.4),{Position=UDim2.new(1.2,0,0,0)}))
return ag
end
m.changelog={
{v="v2.8.3",text="欢迎页「更新说明」新增「查看详细日志」按钮，可滚动查看历代版本更新日志；更早版本统一标注为测试版无更新日志。"},
{v="v2.8.2",text="物品透视里可搜索容器的 Search 标签改为「寻找点」（英文环境同样显示为寻找点）。"},
{v="v2.8.1",text="NPC 透视新增 AI 根模型识别：支持无 Humanoid 的顶置 Model + 状态/动画属性（State/Anim/Busy/Travel/Maw 等）+ 单 Root 部件 + 蒙皮骨骼视觉模型（如 S.S. WILLIE 的 Mickey），按 Root 包围盒正常出框显示，不误标船体与家具。"},
{v="v2.8.0",text="NPC 透视支持自定义骨架怪物：无 Humanoid / AnimationController 的模型（如 Teke Teke 等分段模型）按头/躯干/四肢解剖命名 + 独立放置 + 紧凑尺寸识别，兼容 Head/Torso 子模型作为根与包围盒投影，不误标地图建筑与家具。"},
{v="v2.7.9",text="目标物品透视新增通用可搜索容器透视（search tab 标记 / Search·Rummage 提示 / 标签属性，自动贴合 Press·Cabinet 等柜子与篮子）与符纸 / Charm 多语言识别（柜内翻出或红框掉落即显示，自动排除货车装饰）；精简视觉页：启用透视只保留距离 / 玩家 / NPC / 队友检测 / 模型高亮，目标物品透视只保留距离 / 严格模式 / 可搜索容器，其余细节固定默认，移除重复的显示装备与骨骼透视开关。"},
{v="v2.7.8",text="目标物品透视多地图适配：过滤门框 / 门卡读卡器 / 证据板 / 书架 / 家具装饰与场景词条；修复隐藏副本、挂件小部件与战利品抽屉误标，默认严格模式只保留真正可拾取目标。"},
{v="v2.7.7",text="目标物品透视增强：读取任务栏物品词条与进度，自动识别游戏语言并本地化标签 / 名称（多语言概念词库 + 动态任务词匹配），修复抽屉 / 容器内物品识别，排除合成台、已收集部件与结构装饰误标。"},
{v="v2.7.6",text="新增目标物品透视：通用目标物品 ESP（任务文本辅助 / 高亮线索 / 拾取提示 / 标签属性 / 严格词边界，默认严格不乱标）。"},
{v="v2.7.5",text="新增 anti kick（通用防踢）：自动拦截本地 Kick / Shutdown / Destroy，监听断线原因与系统提示；可选防挂机、本地传送拦截；自动适配执行器能力。"},
{v="v2.7.4",text="ESP 新增模型高亮（Highlight 贴合模型轮廓，跟随距离渐变与开关）；NPC 透视重写为通用识别（Humanoid / AnimationController / 标签，Root 自适应）并用模型真实包围盒对齐；支持无限血量显示 ∞。"},
{v="v2.7.3",text="版本 v2.7.3 为测试版，无更新日志。"},
{v="v2.7.2",text="版本 v2.7.2 为测试版，无更新日志。"},
{v="v2.7.1",text="版本 v2.7.1 为测试版，无更新日志。"},
{v="v2.7.0",text="新增趣味功能分类与一批辅助功能；修复状态小球、启动弹窗、画面模糊等问题。"},
{v="v2.6.3",text="欢迎页置顶并默认打开（上文字 → 中 Logo → 下更新说明与联系方式）；主题完全跟随 OasisUI；9 个主题名汉化；字体下拉修复；独立开窗音 / 开关音 / 点击音；新增「我的」页签（3D 形象 / 我的资料 / 好友）。"},
{v="v2.6.2",text="版本 v2.6.2 为测试版，无更新日志。"},
{v="更早版本",text="版本 Vx.x.x 为测试版，无更新日志。"},
}
function m.openChangelog()
if m.changelogGui then pcall(function()m.changelogGui:Destroy()end)m.changelogGui=nil end
local af=new("ScreenGui",{Name="WuChangelog",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=3100})
pcall(function()if syn and syn.protect_gui then syn.protect_gui(af)end end)
af.Parent=p.guiParent()
m.changelogGui=af
local ag,ah
local ai=false
local function close()
if ai then return end
ai=true
if m.changelogGui==af then m.changelogGui=nil end
m.dialogOut(ag,ah,function()pcall(function()af:Destroy()end)end)
end
ag=new("TextButton",{
Size=UDim2.fromScale(1,1),
BackgroundColor3=Color3.new(0,0,0),
BackgroundTransparency=0.45,
BorderSizePixel=0,
Text="",
AutoButtonColor=false,
Parent=af,
})
ag.MouseButton1Click:Connect(function()playClickSfx()close()end)
local aj=(h.CurrentCamera and h.CurrentCamera.ViewportSize)or Vector2.new(1280,720)
local ak=math.min(360,math.floor(aj.X*0.88))
local al=math.min(480,math.floor(aj.Y*0.8))
ah=new("Frame",{
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.fromScale(0.5,0.5),
Size=UDim2.fromOffset(ak,al),
BackgroundColor3=j(20,22,34),
BackgroundTransparency=0.06,
BorderSizePixel=0,
Active=true,
Parent=af,
})
corner(ah,14)
new("UIStroke",{Color=Color3.new(1,1,1),Transparency=0.78,Thickness=1},ah)
new("UIPadding",{PaddingTop=UDim.new(0,14),PaddingBottom=UDim.new(0,12),PaddingLeft=UDim.new(0,14),PaddingRight=UDim.new(0,14)},ah)
new("TextLabel",{
Size=UDim2.new(1,-30,0,22),
Position=UDim2.new(0,0,0,0),
BackgroundTransparency=1,
Text=m.tr("版本更新日志"),
TextColor3=j(240,242,250),
Font=Enum.Font.GothamBold,
TextSize=14,
TextXAlignment=Enum.TextXAlignment.Left,
Parent=ah,
})
local am=new("TextButton",{
Size=UDim2.fromOffset(26,26),
Position=UDim2.new(1,-26,0,-2),
BackgroundTransparency=1,
Text="×",
TextColor3=j(200,206,224),
Font=Enum.Font.GothamBold,
TextSize=18,
AutoButtonColor=false,
Parent=ah,
})
am.MouseButton1Click:Connect(function()playClickSfx()close()end)
local an=math.max(120,al-28-26-38)
local ao=new("ScrollingFrame",{
Position=UDim2.new(0,0,0,28),
Size=UDim2.new(1,0,0,an),
BackgroundTransparency=1,
BorderSizePixel=0,
CanvasSize=UDim2.new(0,0,0,0),
AutomaticCanvasSize=Enum.AutomaticSize.Y,
ScrollBarThickness=4,
ScrollBarImageColor3=j(150,160,200),
ScrollBarImageTransparency=0.35,
ClipsDescendants=true,
Active=true,
Parent=ah,
})
new("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder},ao)
new("UIPadding",{PaddingLeft=UDim.new(0,2),PaddingRight=UDim.new(0,6),PaddingBottom=UDim.new(0,8)},ao)
for ap,aq in ipairs(m.changelog)do
local ar=new("Frame",{
Size=UDim2.new(1,0,0,0),
AutomaticSize=Enum.AutomaticSize.Y,
BackgroundColor3=j(255,255,255),
BackgroundTransparency=0.94,
BorderSizePixel=0,
LayoutOrder=ap,
Parent=ao,
})
corner(ar,8)
new("UIPadding",{PaddingTop=UDim.new(0,8),PaddingBottom=UDim.new(0,8),PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)},ar)
new("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},ar)
new("TextLabel",{
Size=UDim2.new(1,0,0,0),
AutomaticSize=Enum.AutomaticSize.Y,
BackgroundTransparency=1,
Text=aq.v,
TextColor3=j(150,180,255),
Font=Enum.Font.GothamBold,
TextSize=13,
TextXAlignment=Enum.TextXAlignment.Left,
LayoutOrder=1,
Parent=ar,
})
new("TextLabel",{
Size=UDim2.new(1,0,0,0),
AutomaticSize=Enum.AutomaticSize.Y,
BackgroundTransparency=1,
Text=aq.text,
TextColor3=j(220,226,240),
Font=Enum.Font.GothamMedium,
TextSize=12,
TextWrapped=true,
TextXAlignment=Enum.TextXAlignment.Left,
TextYAlignment=Enum.TextYAlignment.Top,
LayoutOrder=2,
Parent=ar,
})
end
local ap=new("TextButton",{
Position=UDim2.new(0,0,1,-34),
Size=UDim2.new(1,0,0,28),
BackgroundColor3=j(120,150,255),
BackgroundTransparency=0.75,
BorderSizePixel=0,
Text=m.tr("关闭"),
TextColor3=j(240,242,250),
Font=Enum.Font.GothamBold,
TextSize=13,
AutoButtonColor=false,
Parent=ah,
})
corner(ap,8)
ap.MouseButton1Click:Connect(function()playClickSfx()close()end)
m.dialogIn(ag,ah)
end
m.welcomeText={
about="欢迎使用 巫 script —— 一款面向 Roblox 的一体化辅助工具。界面基于 OasisUI 打造，支持 9 套主题以及字体、透明度、圆角、动画速度自由调节；所有功能模块默认关闭、按需开启，安全可控。\n本版由 wu 维护，持续修复问题并打磨细节。如果你在使用过程中遇到问题，或者有想要的新功能、新建议，欢迎随时通过下方的联系方式找到作者。",
features="脚本内置 70+ 个功能，覆盖 11 大分类：基础功能、移动功能、视觉、趣味功能、战斗、自动化、实用工具、服务器、独立项目、游戏脚本与其他功能。带设置项的功能可展开调节参数。",
tips="按 RightShift 可以随时显示或隐藏主窗口，也可以点击屏幕上的悬浮球打开界面。设置页里可以一键切换 9 套主题——蓝宝石、黑曜石、午夜蓝、深海、翡翠、琥珀、绯红、玫瑰、纸白，还能选择 Nunito 等字体，调整窗口透明度、圆角与动画速度。\n界面配置会自动保存到 WuScript 目录，下次启动自动恢复；「关于」页可以一键启动或停止全部功能、重置卡密与卸载脚本。首次使用需要输入卡密，验证通过后会自动记住，无需重复输入。",
update="2.8.3 更新：欢迎页「更新说明」新增「查看详细日志」按钮，可滚动查看历代版本更新日志；更早版本统一标注为「版本 Vx.x.x 为测试版，无更新日志」。保留 2.8.2 寻找点标签、2.8.1 AI 根模型 NPC 识别等全部功能。",
}
function m.buildWelcome(af)
local ag=af:Tab({Title=m.tr("欢迎"),Icon="sparkles",Id="Welcome",Columns=1})
m.tabs["Welcome"]=ag
m.langReg("欢迎",function(ah)ag:SetTitle(ah)end)
local ah=ag:Section({Title=m.tr("欢迎来到 巫 script"),Icon="sparkles"})
m.langReg("欢迎来到 巫 script",function(ai)ah:SetTitle(ai)end)
local function para(ai,aj,ak)
local al=ai:Paragraph({Title=m.tr(aj),Content=m.tr(ak)})
m.langReg(aj,function(am)al:SetTitle(am)end)
m.langReg(ak,function(am)al:SetContent(am)end)
return al
end
para(ah,"关于 巫 script","@about")
para(ah,"功能一览","@features")
para(ah,"使用提示","@tips")
local ai=ag:Section({Title="巫 script",Icon="star"})
addCustomElement(ai,buildWelcomeLogo)
local aj=ag:Section({Title=m.tr("更新说明"),Icon="scroll-text"})
m.langReg("更新说明",function(ak)aj:SetTitle(ak)end)
para(aj,"2.8.3 更新","@update")
aj:Button({Title=m.tr("查看详细日志"),Icon="scroll-text",Callback=function()
playClickSfx()
m.openChangelog()
end})
local ak=ag:Section({Title=m.tr("联系方式"),Icon="message-circle"})
m.langReg("联系方式",function(al)ak:SetTitle(al)end)
local al=ak:Label({Text=m.tr("作者"),Value=k.Author})
m.langReg("作者",function(am)pcall(al.SetTitle,al,am)end)
ak:Label({Text="QQ",Value=k.QQ})
local am=ak:Label({Text=m.tr("Roblox 账号"),Value=k.Roblox})
m.langReg("Roblox 账号",function(an)pcall(am.SetTitle,am,an)end)
local an=ak:ButtonRow({
{Title=m.tr("复制 QQ"),Style="Primary",Callback=function()
playClickSfx()
local an=copyText(k.QQ)
q.push("联系方式",an and("已复制 QQ："..k.QQ)or("QQ："..k.QQ),"success")
end},
{Title=m.tr("复制 Roblox 账号"),Callback=function()
playClickSfx()
local an=copyText(k.Roblox)
q.push("联系方式",an and("已复制 Roblox 账号："..k.Roblox)or("Roblox 账号："..k.Roblox),"success")
end},
{Title=m.tr("复制全部"),Callback=function()
playClickSfx()
local an="作者："..k.Author.."\nQQ："..k.QQ.."\nRoblox："..k.Roblox
local ao=copyText(an)
q.push("联系方式",ao and"已复制全部联系方式"or an,"success")
end},
})
if an and an.SetButtonTitle then
m.langReg("复制 QQ",function(ao)pcall(an.SetButtonTitle,an,1,ao)end)
m.langReg("复制 Roblox 账号",function(ao)pcall(an.SetButtonTitle,an,2,ao)end)
m.langReg("复制全部",function(ao)pcall(an.SetButtonTitle,an,3,ao)end)
end
return ag
end
m.friendPresence={}
m.friendInfo={}
m.gameCache={}
m.viewing=nil
local function findGlobalFn(af)
local ag=nil
pcall(function()if getgenv then ag=getgenv()[af]end end)
if type(ag)~="function"then pcall(function()ag=rawget(getfenv(),af)end)end
if type(ag)~="function"then pcall(function()ag=_G[af]end)end
return ag
end
local function httpJson(af,ag,ah)
local ai=ah and e:JSONEncode(ah)or nil
local aj,ak=pcall(function()
return e:RequestAsync({
Url=ag,
Method=af,
Headers={["Content-Type"]="application/json"},
Body=ai,
})
end)
if aj and type(ak)=="table"and ak.Success and type(ak.Body)=="string"then
local al,am=pcall(function()return e:JSONDecode(ak.Body)end)
if al then return am end
end
local al=findGlobalFn("request")or findGlobalFn("http_request")or findGlobalFn("request_async")
if type(al)=="function"then
local am,an=pcall(al,{Url=ag,Method=af,Headers={["Content-Type"]="application/json"},Body=ai})
if am and type(an)=="table"and type(an.Body)=="string"then
local ao,ap=pcall(function()return e:JSONDecode(an.Body)end)
if ao then return ap end
end
end
return nil
end
local function presenceText(af)
if not af then return""end
if af.online==false then return"离线"end
local ag=tonumber(af.locationType)or 0
if ag==1 or ag==4 then return"游戏中"end
if ag==3 or ag==6 then return"Studio"end
if ag==0 or ag==2 or ag==5 then return"在线"end
return"在线"
end
function m.fetchPresence(af)
local ag={}
local ah=false
local ai,aj=pcall(function()
return g:GetFriendsOnlineAsync(200)
end)
if ai and type(aj)=="table"then
ah=true
for ak,al in ipairs(aj)do
local am=tostring(al.VisitorId or al.UserId or"")
if am~=""then
ag[am]={
online=al.IsOnline~=false,
locationType=tonumber(al.LocationType)or 0,
lastLocation=tostring(al.LastLocation or""),
placeId=tonumber(al.PlaceId),
gameId=al.GameId and tostring(al.GameId)or nil,
}
end
end
end
if ah then
for ak,al in ipairs(af or{})do
local am=tostring(al)
if not ag[am]then ag[am]={online=false,locationType=0,lastLocation=""}end
end
return ag
end
local ak={}
for al,am in ipairs(af or{})do
local an=tonumber(am)
if an then ak[#ak+1]=an end
end
local al=1
while al<=#ak do
local am={}
for an=al,math.min(al+99,#ak)do am[#am+1]=ak[an]end
local an=httpJson("POST","https://presence.roblox.com/v1/presence/users",{userIds=am})
if type(an)=="table"and type(an.userPresences)=="table"then
for ao,ap in ipairs(an.userPresences)do
local aq=tonumber(ap.userPresenceType)or 0
ag[tostring(ap.userId)]={
online=aq>0,
locationType=(aq==2)and 4 or(aq==3 and 3 or 2),
lastLocation=tostring(ap.lastLocation or""),
placeId=tonumber(ap.placeId),
gameId=ap.gameId and tostring(ap.gameId)or nil,
}
end
end
al=al+100
end
return ag
end
function m.gameName(af)
af=tonumber(af)
if not af then return nil end
if m.gameCache[af]then return m.gameCache[af]end
local ag,ah=pcall(function()return game:GetService("MarketplaceService"):GetProductInfo(af)end)
if ag and type(ah)=="table"and ah.Name then
m.gameCache[af]=tostring(ah.Name)
return m.gameCache[af]
end
return nil
end
function m.updateViewInfo()
local af=m.viewing
if not af or not g then return end
if m.mineName then pcall(m.mineName.SetValue,m.mineName,tostring(af.display or af.name).." (@"..tostring(af.name)..")")end
if af.isSelf then
if m.viewStatus then pcall(m.viewStatus.SetValue,m.viewStatus,"在线")end
if m.viewGame then pcall(m.viewGame.SetValue,m.viewGame,"加载中…")end
task.spawn(function()
local ag=m.gameName(game.PlaceId)
if m.viewing==af and m.viewGame then
pcall(m.viewGame.SetValue,m.viewGame,ag or("PlaceId "..tostring(game.PlaceId)))
end
end)
return
end
local ag=m.friendPresence and m.friendPresence[tostring(af.id)]
if m.viewStatus then pcall(m.viewStatus.SetValue,m.viewStatus,presenceText(ag))end
if m.viewGame then
if ag and ag.online and ag.placeId then
pcall(m.viewGame.SetValue,m.viewGame,"加载中…")
task.spawn(function()
local ah=m.gameName(ag.placeId)
if m.viewing==af and m.viewGame then
pcall(m.viewGame.SetValue,m.viewGame,ah or("PlaceId "..tostring(ag.placeId)))
end
end)
elseif ag and ag.online and ag.lastLocation~=""then
pcall(m.viewGame.SetValue,m.viewGame,tostring(ag.lastLocation))
elseif ag and ag.online then
pcall(m.viewGame.SetValue,m.viewGame,"游戏中（位置未知）")
else
pcall(m.viewGame.SetValue,m.viewGame,"-")
end
end
end
function m.showSelf()
if not g then return end
m.viewing={id=g.UserId,name=g.Name,display=g.DisplayName,isSelf=true}
if m.avatarViewer then
m.avatarViewer:setUser(g.UserId)
else
task.delay(0.4,function()
if m.avatarViewer and m.viewing and m.viewing.isSelf then m.avatarViewer:setUser(g.UserId)end
end)
end
m.updateViewInfo()
end
function m.showFriend(af)
af=tonumber(af)
if not af then return end
local ag=m.friendInfo and m.friendInfo[tostring(af)]
if not ag then return end
m.viewing={id=af,name=ag.Username,display=ag.DisplayName,isSelf=(g and af==g.UserId)or false}
if m.avatarViewer then m.avatarViewer:setUser(af)end
m.updateViewInfo()
end
function m.joinViewing()
local af=m.viewing
if not af then return end
if af.isSelf then q.push("加入游戏","当前查看的是你自己的形象","info")return end
local ag=m.friendPresence and m.friendPresence[tostring(af.id)]
if not ag or not ag.online then
q.push("加入游戏","对方当前不在线","warn")
return
end
if ag.placeId and ag.gameId then
local ah,ai=pcall(function()
game:GetService("TeleportService"):TeleportToPlaceInstance(ag.placeId,ag.gameId,g)
end)
if ah then q.push("加入游戏","正在加入 "..tostring(af.display or af.name).." 的游戏…","success")
else q.push("加入游戏","传送失败："..tostring(ai):sub(1,60),"error")end
return
end
q.push("加入游戏","未获取到对方所在服务器，已打开对方主页","info")
m.openViewingProfile()
end
function m.openViewingProfile()
local af=m.viewing
if not af then return end
local ag="https://www.roblox.com/users/"..tostring(af.id).."/profile"
local ah=pcall(function()
game:GetService("GuiService"):OpenBrowserWindow(ag)
end)
if ah then
q.push("主页","已在浏览器打开主页","success")
return
end
for ai,aj in ipairs({"openurl","openbrowser","open_url","openUrl"})do
local ak=findGlobalFn(aj)
if type(ak)=="function"then
local al=pcall(ak,ag)
if al then
q.push("主页","已在浏览器打开主页","success")
return
end
end
end
copyText(ag)
q.push("主页","已复制主页链接："..ag,"info")
end
function m.copyViewingName()
local af=m.viewing
if not af then return end
local ag=tostring(af.name or"")
local ah=copyText(ag)
q.push("复制名字",ah and("已复制："..ag)or ag,"success")
end
function m.refreshProfile()
if not g then return end
local af=m.mineRows or{}
local function setv(ag,ah)if af[ag]then pcall(af[ag].SetValue,af[ag],tostring(ah))end end
setv("display",g.DisplayName)
setv("name","@"..tostring(g.Name))
setv("uid",g.UserId)
setv("age",tostring(g.AccountAge).." 天")
task.spawn(function()
local ag=m.gameName(game.PlaceId)
setv("game",ag or("PlaceId "..tostring(game.PlaceId)))
end)
end
function m.refreshFriends()
if not g or not m.mineFriends then return end
task.spawn(function()
local af,ag,ah={},0,false
local ai={}
pcall(function()
local aj=a:GetFriendsAsync(g.UserId)
local ak=0
repeat
ak+=1
for al,am in ipairs(aj:GetCurrentPage())do
ag+=1
local an=tostring(am.Id)
ai[an]={Username=am.Username,DisplayName=am.DisplayName}
if#af<60 then
table.insert(af,{
Id=an,
Title=tostring(am.DisplayName or am.Username or"?"),
Subtitle="@"..tostring(am.Username or"?"),
Image="rbxthumb://type=AvatarHeadShot&id="..an.."&w=48&h=48",
Value="",
})
else
ah=true
end
end
if aj.IsFinished then break end
aj:AdvanceToNextPageAsync()
until ak>10
end)
m.friendInfo=ai
if m.mineFriends then pcall(m.mineFriends.SetItems,m.mineFriends,af)end
if m.mineRows and m.mineRows.friends then
pcall(m.mineRows.friends.SetValue,m.mineRows.friends,tostring(ag)..(ah and"+"or""))
end
local aj={}
for ak,al in ipairs(af)do aj[#aj+1]=tonumber(al.Id)end
local ak=m.fetchPresence(aj)
m.friendPresence=ak or{}
for al,am in ipairs(af)do
am.Value=presenceText(m.friendPresence[am.Id])
end
if m.mineFriends then pcall(m.mineFriends.SetItems,m.mineFriends,af)end
if m.viewing and not m.viewing.isSelf then m.updateViewInfo()end
end)
end
function m.copyProfile()
if not g then return end
local af=m.mineRows or{}
local function v(ag)return(af[ag]and af[ag].Value)or"-"end
local ag="【巫 script 资料】\n显示名称："..tostring(g.DisplayName)
.."\n用户名：@"..tostring(g.Name)
.."\nUserId："..tostring(g.UserId)
.."\n账号年龄："..tostring(g.AccountAge).." 天"
.."\n好友数量："..tostring(v("friends"))
.."\n当前游戏："..tostring(v("game"))
local ah=copyText(ag)
q.push("我的资料",ah and"已复制个人资料"or"复制失败",ah and"success"or"warn")
end
function m.buildMine(af)
local ag=af:Tab({Title=m.tr("我的"),Icon="user",Columns=2})
m.tabs["我的"]=ag
m.langReg("我的",function(ah)ag:SetTitle(ah)end)
m.friendPresence={}
m.friendInfo={}
local ah=ag:Section({Title=m.tr("3D 形象"),Icon="box",Side="Left"})
m.langReg("3D 形象",function(ai)ah:SetTitle(ai)end)
addCustomElement(ah,function(ai,aj)
local ak=ae.new(ai,196)
if aj then pcall(function()aj:Give(ak)end)end
m.avatarViewer=ak
if m.viewing then
local al=m.viewing.id
task.defer(function()if m.viewing and m.viewing.id==al then ak:setUser(al)end end)
end
return ak.root
end)
m.mineName=ah:Label({Text=m.tr("当前查看"),Value="-"})
m.langReg("当前查看",function(ai)pcall(m.mineName.SetTitle,m.mineName,ai)end)
m.viewStatus=ah:Label({Text=m.tr("状态"),Value="-"})
m.langReg("状态",function(ai)pcall(m.viewStatus.SetTitle,m.viewStatus,ai)end)
m.viewGame=ah:Label({Text=m.tr("正在玩"),Value="-"})
m.langReg("正在玩",function(ai)pcall(m.viewGame.SetTitle,m.viewGame,ai)end)
local ai=ah:ButtonRow({
{Title=m.tr("加入游戏"),Style="Primary",Callback=function()playClickSfx()m.joinViewing()end},
{Title=m.tr("看主页"),Callback=function()playClickSfx()m.openViewingProfile()end},
{Title=m.tr("复制名字"),Callback=function()playClickSfx()m.copyViewingName()end},
})
if ai and ai.SetButtonTitle then
m.langReg("加入游戏",function(aj)pcall(ai.SetButtonTitle,ai,1,aj)end)
m.langReg("看主页",function(aj)pcall(ai.SetButtonTitle,ai,2,aj)end)
m.langReg("复制名字",function(aj)pcall(ai.SetButtonTitle,ai,3,aj)end)
end
local aj=ah:Button({Title=m.tr("查看我的形象"),Icon="user",Callback=function()playClickSfx()m.showSelf()end})
m.langReg("查看我的形象",function(ak)pcall(aj.SetTitle,aj,ak)end)
local ak=ah:Button({Title=m.tr("全屏查看"),Icon="maximize-2",Callback=function()playClickSfx()m.openAvatarFullscreen()end})
m.langReg("全屏查看",function(al)pcall(ak.SetTitle,ak,al)end)
local al=ag:Section({Title=m.tr("我的资料"),Icon="id-card",Side="Right"})
m.langReg("我的资料",function(am)al:SetTitle(am)end)
m.mineRows={}
local function row(am,an)
local ao=al:Label({Text=m.tr(an),Value="-"})
m.mineRows[am]=ao
m.langReg(an,function(ap)pcall(ao.SetTitle,ao,ap)end)
end
row("display","显示名称")
row("name","用户名")
row("uid","UserId")
row("age","账号年龄")
row("friends","好友数量")
row("game","当前游戏")
local am=al:ButtonRow({
{Title=m.tr("复制资料"),Style="Primary",Callback=function()playClickSfx()m.copyProfile()end},
{Title=m.tr("刷新"),Callback=function()playClickSfx()m.refreshProfile()end},
})
if am and am.SetButtonTitle then
m.langReg("复制资料",function(an)pcall(am.SetButtonTitle,am,1,an)end)
m.langReg("刷新",function(an)pcall(am.SetButtonTitle,am,2,an)end)
end
local an=ag:Section({Title=m.tr("好友"),Icon="users",Side="Right"})
m.langReg("好友",function(ao)an:SetTitle(ao)end)
m.mineFriends=an:List({
Title=m.tr("好友列表"),
Items={},
Height=220,
Empty=m.tr("暂无好友数据"),
Callback=function(ao)
playClickSfx()
if ao and ao.Id then m.showFriend(ao.Id)end
end,
})
m.langReg("好友列表",function(ao)pcall(m.mineFriends.SetTitle,m.mineFriends,ao)end)
local ao=an:Button({Title=m.tr("刷新好友"),Icon="refresh-cw",Callback=function()playClickSfx()m.refreshFriends()end})
m.langReg("刷新好友",function(ap)pcall(ao.SetTitle,ao,ap)end)
m.showSelf()
m.refreshProfile()
m.refreshFriends()
return ag
end
function m.build(af)
local function _report(ag,ah,ai)
if type(af)=="function"then pcall(af,ag,ah,ai)end
task.wait()
end
for ag,ah in ipairs(m.uiKeys)do
if type(o.ui[ah])==type(m[ah])then m[ah]=o.ui[ah]end
end
local ag=readf(k.Folder.."/lang.txt")
if ag then
for ah,ai in ipairs(m.langs)do
if ai.id==ag then m.lang=ag break end
end
end
pcall(m.rebuildOasisI18n)
local ah=aa:CreateWindow({
Title=k.Name,
Subtitle="by "..k.Author,
Icon="sparkles",
Folder=k.Folder,
Size=UDim2.fromOffset(780,520),
MinSize=Vector2.new(460,260),
SidebarWidth=(c.TouchEnabled or((h.CurrentCamera and h.CurrentCamera.ViewportSize.X)or 1280)<960)and 130 or 160,
Theme="Sapphire",
Tags={{Text="v"..k.Version,Color=j(92,184,128)}},
ToggleKey=Enum.KeyCode.RightShift,
Search=true,
Resizable=true,
Draggable=true,
Minimizable=true,
CloseAction="Hide",
Settings=true,
AutoLoad=false,
GuiName="WuScriptOasisUI",
Visible=(not m._introActive),
User={
Name=(g and g.DisplayName)or nil,
Subtitle="我的信息 · @"..tostring(g and g.Name or""),
Callback=function()
if m.tabs and m.tabs["我的"]then
pcall(function()m.window:SelectTab(m.tabs["我的"])end)
end
end,
},
})
m.window,m.tabs=ah,{}
n=aa
if not(ah.State and ah.State.Theme)then
aa.Theme.Set({WindowTransparency=0.90,SurfaceTransparency=0.94,Font="Pixel"})
end
m._colCount=m.adaptiveCount()
if ah.Interface.Descriptions==nil then ah.Interface.Descriptions=false end
local ai,aj=r.byCategory()
local ak={}
for al,am in ipairs(aj)do
local an=ai[am]
if an and#an>0 then table.insert(ak,am)end
end
local al,am=0,(#ak+3)
al+=1
_report(al,am,"正在构建 欢迎页...")
local an,ao=pcall(m.buildWelcome,ah)
if not an then warn("[巫 script] 欢迎页构建失败："..tostring(ao))end
local ap=0
for aq,ar in ipairs(ak)do
local as=ai[ar]
al+=1
_report(al,am,"正在加载 "..tostring(ar).." ("..aq.."/"..#ak..")")
local au,av=pcall(m.buildCategory,ar,as)
if au then
ap+=1
else
warn("[巫 script] 分类「"..tostring(ar).."」构建失败："..tostring(av))
pcall(function()
game:GetService("StarterGui"):SetCore("SendNotification",{Title=k.Name,Text="分类失败："..tostring(ar).." "..tostring(av):sub(1,50),Duration=8})
end)
end
end
if ap==0 then
warn("[巫 script] 警告：Features.list 当前数量为 "..tostring(#r.list))
pcall(function()
game:GetService("StarterGui"):SetCore("SendNotification",{Title=k.Name,Text="未检测到功能分类（总数："..tostring(#r.list).."），请重开游戏再试",Duration=8})
end)
end
al+=1
_report(al,am,"正在构建 关于与设置...")
local aq=ah:Tab({Title=m.tr("关于"),Icon="info",Columns=2})
aq.WuAdaptive=true
m.tabs["关于"]=aq
m.langReg("关于",function(ar)aq:SetTitle(ar)end)
pcall(m.applyPageColumns,aq,m._colCount or 1)
local ar=aq:Section({Title=m.tr("控制"),Description="一键初始化或停止所有功能"})
m.langReg("控制",function(as)ar:SetTitle(as)end)
m.stat=ar:Label({Text=m.tr("状态"),Value=m.tr("未初始化")})
m.langReg("状态",function(as)pcall(m.stat.SetTitle,m.stat,as)end)
ar:ButtonRow({
{Title=m.tr("一键启动"),Style="Primary",Callback=function()playClickSfx()m.initAll()end},
{Title=m.tr("停止功能"),Style="Danger",Callback=function()playClickSfx()m.stopAll()end},
})
m.refreshStatus()
local as=aq:Section({Title=m.tr("液态玻璃增强"),Description="在 OasisUI 上叠加高光边缘、文字锐化与轻模糊"})
m.langReg("液态玻璃增强",function(au)as:SetTitle(au)end)
as:Toggle({Title="轻度背景模糊",Default=m.glassBlurOn,Flag="wu_glass_blur",Callback=function(au)
m.glassBlurOn=au and true or false
m.keep()
m.refreshBlur()
end})
as:Slider({Title="模糊强度",Min=0,Max=14,Default=m.glassBlurSize,Step=1,Flag="wu_glass_blursize",Callback=function(au)
m.glassBlurSize=tonumber(au)or 5
m.keep()
m.refreshBlur()
end})
as:Toggle({Title="高光玻璃边缘",Default=m.glassRimOn,Flag="wu_glass_rim",Callback=function(au)
m.glassRimOn=au and true or false
m.keep()
if m.oasisPanel then
local av=m.oasisPanel:FindFirstChild("WuGlassRim")
if av then av.Enabled=m.glassRimOn end
end
end})
as:Toggle({Title="平直扫光动效",Default=m.glassSweepOn,Flag="wu_glass_sweep",Callback=function(au)
m.glassSweepOn=au and true or false
m.keep()
end})
as:Toggle({Title="亮背景文字描边锐化",Default=m.glassTextCrisp,Flag="wu_glass_crisp",Callback=function(au)
m.glassTextCrisp=au and true or false
m.keep()
if m.oasisGui then
for av,aw in ipairs(m.oasisGui:GetDescendants())do
if aw:IsA("TextLabel")or aw:IsA("TextButton")then
aw.TextStrokeTransparency=(m.glassTextCrisp and not isPixelFontObj(aw))and 0.72 or 1
end
end
end
end})
as:Slider({Title=m.tr("字号缩放"),Min=90,Max=140,Default=math.floor(m.textScale*100+0.5),Step=5,Suffix="%",Flag="wu_textsize",Callback=function(au)m.setTextScale(au)end})
as:Toggle({Title=m.tr("加粗字体"),Default=m.boldOn,Flag="wu_bold",Callback=function(au)m.setBold(au)end})
as:Toggle({Title=m.tr("像素字体"),Description="默认像素字体（PressStart2P）；关闭后改用 Montserrat",Default=not(aa and aa.Theme)or aa.Theme.Current.Font=="Pixel",Flag="wu_pixelfont",Callback=function(au)
if not aa or not aa.Theme then return end
if au then aa.Theme.Set({Font="Pixel"})else aa.Theme.Set({Font="Montserrat"})end
end})
as:Button({Title="重新应用圆角/小球玻璃",Callback=function()
playClickSfx()
m.roundOasis(m.oasisGui,m.oasisPanel)
m.styleOasisBall(m.oasisGui,m.oasisPanel)
m.i18nAll()
end})
as:Toggle({Title="开关空灵音效",Default=m.sfxOn,Flag="wu_sfx_on",Callback=function(au)
m.sfxOn=au and true or false
m.keep()
if m.sfxOn then playToggleSfx(true)end
end})
as:Slider({Title=m.tr("音效音量"),Min=0,Max=80,Default=math.floor(m.sfxVolume*100+0.5),Step=2,Suffix="%",Flag="wu_sfx_vol",Callback=function(au)
m.sfxVolume=(tonumber(au)or 14)/100
m.keep()
end})
as:Button({Title="试听开关音效",Callback=function()playToggleSfx(true)end})
as:Button({Title="试听点击音效",Callback=function()playClickSfx()end})
as:Button({Title="试听开窗音效",Callback=function()playOpenSfx()end})
as:Button({Title="预览扫光",Callback=function()playClickSfx()m.sweepOasis(m.oasisPanel)end})
as:Toggle({Title=m.tr("更多界面动画"),Description="Logo 漂浮扫光、卡片入场、小球呼吸",Default=m.animOn,Flag="wu_anim",Callback=function(au)
m.animOn=au and true or false
m.keep()
end})
local au=aq:Section({Title=m.tr("信息"),Description=k.Name.." "..k.Version})
m.langReg("信息",function(av)au:SetTitle(av)end)
au:Label({Text="UI",Value="OasisUI"})
au:Label({Text="作者",Value=k.Author})
au:Label({Text="QQ",Value=k.QQ})
au:Label({Text="Roblox 账号",Value=k.Roblox})
au:Label({Text=m.tr("快捷键"),Value="RightShift 显示/隐藏"})
au:Button({Title=m.tr("复制联系方式"),Callback=function()
playClickSfx()
q.push("联系",copyText(k.QQ)and("已复制："..k.QQ)or k.QQ,"info")
end})
local av=aq:Section({Title=m.tr("账号"),Description="卡密与卸载管理"})
m.langReg("账号",function(aw)av:SetTitle(aw)end)
av:Button({Title=m.tr("重置卡密"),Confirm="再次点击确认重置",Callback=function()
playClickSfx()
if delfile and isfile and isfile(k.Files.Key)then pcall(delfile,k.Files.Key)else writef(k.Files.Key,"")end
writef(k.Files.ForceKey,"1")
q.push("卡密","已重置","success")
end})
av:Button({Title=m.tr("卸载脚本"),Style="Danger",Confirm="再次点击确认卸载",Callback=function()
playClickSfx()
m.Destroy()
end})
al+=1
_report(al,am,"正在加载 个人资料与好友...")
local aw,ax=pcall(m.buildMine,ah)
if not aw then warn("[巫 script] 我的页构建失败："..tostring(ax))end
if m.tabs["Welcome"]then
pcall(function()ah:SelectTab(m.tabs["Welcome"])end)
end
r.regSubs[function(ay)
if not m.alive or not m.window then return end
local az=m.tabs[ay.Category]
if not az then
az=m.window:Tab({Title=m.tr(ay.Category),Icon=k.Icons[ay.Category]or"layers",Columns=2})
az.WuAdaptive=true
m.tabs[ay.Category]=az
pcall(m.applyPageColumns,az,m._colCount or 1)
end
m.addFeatureCard(az,ay)
end]=true
end
function m.promptProject(af)
local ag=m.getProjectStatus(af)
if ag=="discontinued"then
q.push(af.Name,"检测到本游戏，但专用脚本已停止维护","warn")
return
end
local ah=ag=="untested"and"当前游戏有专用脚本，但它标记为「未经测试」，可能有问题。是否启动？"or"当前游戏有专用脚本，是否启动？"
p.Confirm("检测到「"..af.Name.."」",ah,function()af:Enable()end,{yes="启动"})
end
function m.prompts()
for af,ag in ipairs(r.list)do
if(ag.Category=="独立项目"or ag.Category=="游戏脚本")and ag.def.match and not ag.Enabled and not i["__WU_PROMPT_"..ag.id]then
local ah,ai=pcall(ag.def.match)
if ah and ai then
i["__WU_PROMPT_"..ag.id]=true
m.promptProject(ag)
end
end
end
if not i.__WU_SHARE_CHECKED then
i.__WU_SHARE_CHECKED=true
task.spawn(function()
task.wait(2)
local af
for ag=1,3 do
af=m.resolveDontStop()
if af~=nil then break end
task.wait(2)
end
if not m.alive or af==nil then return end
m.dontStopMatched=af==true
local ag=r.byId.g_dontstop
if af and ag and not ag.Enabled and not i.__WU_PROMPT_g_dontstop then
i.__WU_PROMPT_g_dontstop=true
m.promptProject(ag)
end
end)
end
end
function m.Destroy()
if not m.alive then return end
m.alive=false
q.dead=true
r.destroyAll()
s.destroy()
m.destroyBlur()
if m._barVisibleConn then pcall(function()m._barVisibleConn:Disconnect()end)m._barVisibleConn=nil end
if m._themeConn then pcall(function()m._themeConn:Disconnect()end)m._themeConn=nil end
m._morphCancel()
if m._morphGui then pcall(function()m._morphGui:Destroy()end)m._morphGui=nil end
if m.sideBarGui then pcall(function()m.sideBarGui:Destroy()end)m.sideBarGui=nil end
m.sideBar=nil
if m.gate then pcall(function()m.gate:Destroy()end)m.gate=nil end
m._introActive=false
if m.introGui then pcall(function()m.introGui:Destroy()end)m.introGui=nil end
if m.projDlgGui then pcall(function()m.projDlgGui:Destroy()end)m.projDlgGui=nil end
local af=f:FindFirstChild("WuScriptIntroBlur")if af then pcall(function()af:Destroy()end)end
if m.fsGui then pcall(function()m.fsGui:Destroy()end)m.fsGui=nil end
if m.langGui then pcall(function()m.langGui:Destroy()end)m.langGui=nil end
if p.gui then pcall(function()p.gui:Destroy()end)end
if aa then
pcall(function()
if type(aa.Unload)=="function"then aa:Unload()
elseif m.window and type(m.window.Unload)=="function"then m.window:Unload()
elseif m.window and type(m.window.Destroy)=="function"then m.window:Destroy()end
end)
end
if m.closeEspPreview then pcall(m.closeEspPreview)end
if i.__WU_UI and i.__WU_UI.Destroy==m.Destroy then i.__WU_UI=nil end
end
local function isValidOasisSrc(af)
return type(af)=="string"and#af>100 and not af:match("^%s*<")
end
local function fetchLibWithTimeout(af,ag)
local ah,ai,aj=false,nil,nil
task.spawn(function()
local ak,al=pcall(function()return game:HttpGet(af)end)
if ak then ai=al else aj=tostring(al)end
ah=true
end)
local ak=os.clock()
while not ah and(os.clock()-ak<(ag or 8))and m.alive do
task.wait(0.05)
end
if not ah then return nil,"请求超时"end
if not isValidOasisSrc(ai)then return nil,aj or"下载内容无效"end
return ai,nil
end
function m.loadLib()
local af=(k.Folder or"WuScript").."/oasis_cache.lua"
local function tryRun(ag)
if not isValidOasisSrc(ag)then return false,"源码无效"end
local ah,ai=pcall(function()
local ah,ai=loadstring(ag)
assert(ah,ai)
return ah()
end)
if ah and type(ai)=="table"and type(ai.CreateWindow)=="function"then
aa=ai
n=ai
pcall(m.setupPixelFont)
return true,nil
end
return false,ah and"库返回了无效内容"or tostring(ai)
end
if isValidOasisSrc(i.__WU_OASIS_SRC)then
local ag=tryRun(i.__WU_OASIS_SRC)
if ag then return true end
i.__WU_OASIS_SRC=nil
end
local ag=nil
pcall(function()
if type(readf)=="function"then ag=readf(af)end
end)
if isValidOasisSrc(ag)then
local ah=tryRun(ag)
if ah then
i.__WU_OASIS_SRC=ag
return true
end
end
local ah=nil
for ai=1,2 do
if not m.alive then return false end
local aj,ak=fetchLibWithTimeout(k.LibUrl,8)
if aj then
local al,am=tryRun(aj)
if al then
i.__WU_OASIS_SRC=aj
pcall(function()
if type(writef)=="function"then writef(af,aj)end
end)
return true
end
ah=am
else
ah=ak
end
if ai==1 and m.alive then task.wait(0.4)end
end
local ai=tostring(ah or"未知错误")
warn("[巫 script] OasisUI 加载失败："..ai)
pcall(function()
game:GetService("StarterGui"):SetCore("SendNotification",{Title=k.Name,Text="OasisUI 加载失败："..ai:sub(1,80),Duration=8})
end)
return false
end
do
local af=nil
local ag={isAlly=false,hpPct=75}
local ah={
BoxThickness=1,NameTextSize=14,DistanceTextSize=12,ItemTextSize=11,InventoryTextSize=10,Opacity=85,
ShowBox=true,ShowCorners=true,ShowLine=true,ShowStick=true,ShowArrow=true,Gradient=true,
ShowName=true,ShowDistance=true,ShowHPBar=true,ShowHPText=true,
ShowEquippedItem=true,ShowInventory=false,
}
local function getCfg()
local ai=getgenv and getgenv().ESP_Config
if type(ai)~="table"then
ai={}
if getgenv then getgenv().ESP_Config=ai end
end
return ai
end
local function readFlag(ai)
local aj=r and r.byId and r.byId["esp_main"]
if aj and type(aj.Config)=="table"and aj.Config[ai]~=nil then return aj.Config[ai]end
local ak=getCfg()
if ak[ai]~=nil then return ak[ai]end
return ah[ai]
end
local function isOn(ai)
return readFlag(ai)==true
end
local function setVal(ai,aj)
getCfg()[ai]=aj
local ak=r and r.byId and r.byId["esp_main"]
if ak and type(ak.Config)=="table"then
ak.Config[ai]=aj
if o and o.keep then pcall(o.keep,ak,ai,aj)end
end
if m.espPreviewRefresh then pcall(m.espPreviewRefresh)end
end
local function buildFallbackBacon3D()
local ai=Instance.new("Model")
ai.Name="BaconPreview"
local function mk(aj,ak,al,am)
local an=Instance.new("Part")
an.Name=aj
an.Size=ak
an.CFrame=al
an.Anchored=true
an.CanCollide=false
an.Color=am
an.Material=Enum.Material.SmoothPlastic
an.TopSurface=Enum.SurfaceType.Smooth
an.BottomSurface=Enum.SurfaceType.Smooth
an.Parent=ai
return an
end
local aj,ak,al,am=j(234,184,146),j(48,86,148),j(46,72,54),j(105,64,40)
local an=mk("Torso",Vector3.new(2,2,1),CFrame.new(0,0,0),ak)
mk("Head",Vector3.new(1.2,1.2,1.2),CFrame.new(0,1.6,0),aj)
mk("Left Arm",Vector3.new(1,2,1),CFrame.new(-1.5,0,0),aj)
mk("Right Arm",Vector3.new(1,2,1),CFrame.new(1.5,0,0),aj)
mk("Left Leg",Vector3.new(1,2,1),CFrame.new(-0.5,-2,0),al)
mk("Right Leg",Vector3.new(1,2,1),CFrame.new(0.5,-2,0),al)
mk("HairCap",Vector3.new(1.36,0.44,1.38),CFrame.new(0,2.08,-0.04),am)
mk("HairBack",Vector3.new(1.34,1.1,0.35),CFrame.new(0,1.55,-0.56),am)
mk("HairL",Vector3.new(0.32,0.9,1.2),CFrame.new(-0.62,1.72,-0.05),am)
mk("HairR",Vector3.new(0.32,0.9,1.2),CFrame.new(0.62,1.72,-0.05),am)
mk("HairStrip1",Vector3.new(0.34,0.24,0.68),CFrame.new(-0.22,2.24,0.34)*CFrame.Angles(math.rad(-14),0,math.rad(-10)),am)
mk("HairStrip2",Vector3.new(0.36,0.24,0.70),CFrame.new(0.24,2.24,0.32)*CFrame.Angles(math.rad(-18),0,math.rad(12)),am)
mk("EyeL",Vector3.new(0.14,0.18,0.06),CFrame.new(-0.22,1.66,0.61),j(28,28,28))
mk("EyeR",Vector3.new(0.14,0.18,0.06),CFrame.new(0.22,1.66,0.61),j(28,28,28))
mk("Mouth",Vector3.new(0.42,0.07,0.05),CFrame.new(0,1.36,0.61),j(40,28,22))
mk("ShirtTrim",Vector3.new(2.02,0.28,1.02),CFrame.new(0,0.86,0),j(28,32,38))
ai.PrimaryPart=an
return ai
end
local function loadBacon(ai,aj)
local function snapAccessories(ak)
local al=ak:FindFirstChild("Head")
if not al then return end
for am,an in ipairs(ak:GetChildren())do
if an:IsA("Accessory")then
local ao=an:FindFirstChild("Handle")
if ao and ao:IsA("BasePart")then
local ap=ao:FindFirstChildOfClass("Attachment")
local aq=ap and al:FindFirstChild(ap.Name)
if ap and aq and aq:IsA("Attachment")then
ao.CFrame=al.CFrame*aq.CFrame*ap.CFrame:Inverse()
else
ao.CFrame=al.CFrame*CFrame.new(0,0.25,0)
end
end
end
end
end
local function mount(ak)
if not ak or not ai.Parent then return end
for al,am in ipairs(ak:GetDescendants())do
if am:IsA("Script")or am:IsA("LocalScript")then
am:Destroy()
elseif am:IsA("BasePart")then
am.Anchored=true
am.CanCollide=false
end
end
ak.Parent=ai
local al=ak:FindFirstChild("Torso")or ak:FindFirstChild("UpperTorso")or ak:FindFirstChild("HumanoidRootPart")
if al then
local am=-al.Position
for an,ao in ipairs(ak:GetDescendants())do
if ao:IsA("BasePart")then ao.CFrame=ao.CFrame+am end
end
end
snapAccessories(ak)
local am,an=5.4,aj.FieldOfView or 30
local ao=(am/(2*math.tan(math.rad(an/2))))*1.48
aj.CFrame=CFrame.lookAt(Vector3.new(0,0.12,ao),Vector3.new(0,-0.05,0))
end
mount(buildFallbackBacon3D())
task.spawn(function()
local ak,al=pcall(function()
local ak=Instance.new("HumanoidDescription")
ak.HairAccessory="63690008"
ak.Shirt=144076358
ak.Pants=144076760
ak.HeadColor=j(234,184,146)
ak.LeftArmColor=j(234,184,146)
ak.RightArmColor=j(234,184,146)
ak.TorsoColor=j(99,95,98)
ak.LeftLegColor=j(46,56,72)
ak.RightLegColor=j(46,56,72)
return a:CreateHumanoidModelFromDescription(ak,Enum.HumanoidRigType.R6)
end)
if ak and al and ai.Parent then
local am=al:FindFirstChildOfClass("Accessory")
local an=am and am:FindFirstChild("Handle")
if an and an:IsA("BasePart")then
for ao,ap in ipairs(ai:GetChildren())do
if ap:IsA("Model")then ap:Destroy()end
end
mount(al)
end
end
end)
end
function m.closeEspPreview()
af=nil
end
function m.espPreviewRefresh()
if not af or not af.canvas or not af.canvas.Parent then return end
local ai=getCfg()
local aj=ai.Enabled==true
local ak=ag.isAlly and(ai.AllyColor or j(80,255,80))or(ai.EnemyColor or j(0,229,255))
local al=(readFlag("Gradient")~=false)and ak or(ai.LineColor or j(255,255,0))
local am=clamp((tonumber(readFlag("Opacity"))or 85)/100,0.2,1)
local an=aj and am or 0
local ao=clamp(ag.hpPct,0,100)/100
local ap=clamp(math.floor(tonumber(readFlag("BoxThickness"))or 1),1,4)
local function vis(aq,ar)
if aq then aq.Visible=aj and ar==true end
end
if af.offLabel then af.offLabel.Visible=not aj end
vis(af.vf,true)
vis(af.box,isOn("ShowBox"))
vis(af.boxShadow,isOn("ShowBox"))
if af.boxStroke then
af.boxStroke.Color=ak
af.boxStroke.Thickness=ap
af.boxStroke.Transparency=1-an*0.5
end
if af.boxShadowStroke then
af.boxShadowStroke.Thickness=ap+2
af.boxShadowStroke.Transparency=1-an*0.30
end
local aq=isOn("ShowCorners")
for ar=1,8 do
local as=af.corners and af.corners[ar]
if as then
vis(as,aq)
as.BackgroundColor3=ak
as.BackgroundTransparency=1-an*0.96
end
end
vis(af.stick,isOn("ShowStick"))
af.stick.BackgroundColor3=ai.StickColor or j(255,255,255)
af.stick.BackgroundTransparency=1-an*0.42
vis(af.line,isOn("ShowLine"))
af.line.BackgroundColor3=al
af.line.BackgroundTransparency=1-an*0.35
vis(af.hpBack,isOn("ShowHPBar"))
vis(af.hpFill,isOn("ShowHPBar"))
af.hpBack.BackgroundTransparency=1-an*0.55
af.hpFill.Size=UDim2.new(1,0,ao,0)
af.hpFill.BackgroundColor3=Color3.fromHSV(0.33*ao,0.78,1)
af.hpFill.BackgroundTransparency=1-an
local ar=clamp(math.floor(tonumber(readFlag("NameTextSize"))or 14),10,26)
local as=clamp(math.floor(tonumber(readFlag("DistanceTextSize"))or 12),10,24)
local au=clamp(math.floor(tonumber(readFlag("ItemTextSize"))or 11),10,22)
local av=clamp(math.floor(tonumber(readFlag("InventoryTextSize"))or 10),9,18)
vis(af.hpText,isOn("ShowHPText"))
af.hpText.Text=tostring(math.floor(ag.hpPct+0.5))
af.hpText.TextColor3=Color3.fromHSV(0.33*ao,0.78,1)
af.hpText.TextTransparency=1-an
af.hpText.TextStrokeTransparency=1-an*0.85
vis(af.name,isOn("ShowName"))
af.name.Text=ag.isAlly and"队友"or"敌方"
af.name.TextColor3=Color3.new(1,1,1):Lerp(ak,0.25)
af.name.TextSize=ar
af.name.Size=UDim2.fromOffset(220,ar+6)
af.name.Position=UDim2.new(0.5,0,0.5,-56-6-ar/2)
af.name.TextTransparency=1-an
af.name.TextStrokeTransparency=1-an*0.85
local aw=isOn("ShowDistance")
local ax=isOn("ShowEquippedItem")
local ay=isOn("ShowInventory")
local az=56+5
local aA=az+as/2
if aw then az=az+as+3 end
local aB=az+au/2
if ax then az=az+au+2 end
local aC=az+av/2
vis(af.dist,aw)
af.dist.Text=ag.isAlly and"46m"or"28m"
af.dist.TextSize=as
af.dist.Size=UDim2.fromOffset(120,as+4)
af.dist.Position=UDim2.new(0.5,0,0.5,aA)
af.dist.TextColor3=j(220,226,240)
af.dist.TextTransparency=1-an*0.92
af.dist.TextStrokeTransparency=1-an*0.8
vis(af.item,ax)
af.item.Text=ag.isAlly and"[急救包]"or"[长剑]"
af.item.TextColor3=ak
af.item.TextSize=au
af.item.Size=UDim2.fromOffset(220,au+4)
af.item.Position=UDim2.new(0.5,0,0.5,aB)
af.item.TextTransparency=1-an*0.88
af.item.TextStrokeTransparency=1-an*0.8
vis(af.inv,ay)
af.inv.Text="[长剑] [急救包] [可乐]"
af.inv.TextSize=av
af.inv.Size=UDim2.fromOffset(260,av+4)
af.inv.Position=UDim2.new(0.5,0,0.5,aC)
af.inv.TextColor3=j(200,200,255)
af.inv.TextTransparency=1-an*0.88
af.inv.TextStrokeTransparency=1-an*0.8
if af.statusLbl then
local aD=aj and((ag.isAlly and"队友"or"敌对").." · 血量 "..tostring(ag.hpPct).."%")or"已关闭"
pcall(af.statusLbl.SetValue,af.statusLbl,aD)
end
end
function m.attachEsp2DPreview(ai)
addCustomElement(ai,function(aj,ak)
local al=new("Frame",{
Name="WuESP3DBaconCanvas",
Size=UDim2.new(1,0,0,256),
BackgroundColor3=j(16,20,28),
BackgroundTransparency=0.52,
BorderSizePixel=0,
ClipsDescendants=true,
},aj)
corner(al,10)
new("UIStroke",{Color=j(255,255,255),Transparency=0.9,Thickness=1},al)
new("Frame",{Size=UDim2.new(1,0,0,1),Position=UDim2.fromScale(0,0.5),BackgroundColor3=j(255,255,255),BackgroundTransparency=0.94,BorderSizePixel=0},al)
new("Frame",{Size=UDim2.new(0,1,1,0),Position=UDim2.fromScale(0.5,0),BackgroundColor3=j(255,255,255),BackgroundTransparency=0.94,BorderSizePixel=0},al)
local am=new("TextLabel",{
Size=UDim2.new(1,-16,0,16),Position=UDim2.fromOffset(10,6),
BackgroundTransparency=1,Text="实时预览 · 与游戏内 ESP 样式同步",
TextColor3=j(190,200,218),TextTransparency=0.35,
Font=k.Font,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,
ZIndex=12,
},al)
local an=new("TextLabel",{
Size=UDim2.new(1,-20,0,20),Position=UDim2.fromScale(0.5,0.5),AnchorPoint=Vector2.new(0.5,0.5),
BackgroundTransparency=1,Text="ESP 已关闭 · 打开「启用透视」后显示预览",
TextColor3=j(150,162,182),Font=k.Font,TextSize=12,
ZIndex=15,Visible=false,
},al)
local ao=new("ViewportFrame",{
Name="BaconViewport",
Size=UDim2.fromScale(1,1),
BackgroundTransparency=1,
Ambient=j(215,218,232),
LightColor=j(255,255,255),
LightDirection=Vector3.new(-0.35,-1,0.65),
ZIndex=2,
},al)
local ap=new("Camera",{Name="Cam",FieldOfView=30},ao)
ao.CurrentCamera=ap
loadBacon(ao,ap)
local aq=new("Frame",{
Size=UDim2.fromOffset(1,72),AnchorPoint=Vector2.new(0.5,0),
Position=UDim2.new(0.5,0,0.5,56),BackgroundColor3=j(255,255,0),
BackgroundTransparency=0.15,BorderSizePixel=0,ZIndex=4,
},al)
local ar=new("Frame",{
Size=UDim2.fromOffset(78,112),AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.fromScale(0.5,0.5),BackgroundTransparency=1,ZIndex=5,
},al)
local as=new("UIStroke",{Color=j(0,0,0),Thickness=3,Transparency=0.35},ar)
local au=new("Frame",{
Size=UDim2.fromOffset(78,112),AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.fromScale(0.5,0.5),BackgroundTransparency=1,ZIndex=6,
},al)
local av=new("UIStroke",{Color=j(0,229,255),Thickness=1},au)
local aw=new("Frame",{
Size=UDim2.fromOffset(1,112),AnchorPoint=Vector2.new(0.5,0),
Position=UDim2.new(0.5,0,0.5,-56),BackgroundColor3=j(255,255,255),
BackgroundTransparency=0.42,BorderSizePixel=0,ZIndex=7,
},al)
local ax={}
local ay={
{-39,-56,18,2},{-39,-56,2,18},
{21,-56,18,2},{37,-56,2,18},
{-39,54,18,2},{-39,38,2,18},
{21,54,18,2},{37,38,2,18},
}
for az,aA in ipairs(ay)do
ax[az]=new("Frame",{
AnchorPoint=Vector2.new(0,0),
Position=UDim2.new(0.5,aA[1],0.5,aA[2]),
Size=UDim2.fromOffset(aA[3],aA[4]),
BackgroundColor3=j(0,229,255),
BackgroundTransparency=0,BorderSizePixel=0,ZIndex=8,
},al)
end
local az=new("Frame",{
Size=UDim2.fromOffset(4,112),AnchorPoint=Vector2.new(0,0),
Position=UDim2.new(0.5,-46,0.5,-56),
BackgroundColor3=j(15,18,25),BackgroundTransparency=0.45,
BorderSizePixel=0,ZIndex=8,
},al)
corner(az,2)
local aA=new("Frame",{
Size=UDim2.new(1,0,0.75,0),AnchorPoint=Vector2.new(0,1),
Position=UDim2.new(0,0,1,0),
BackgroundColor3=j(64,191,0),BorderSizePixel=0,ZIndex=9,
},az)
corner(aA,2)
local function mkText(aB)
local aC=new("TextLabel",{
Size=UDim2.fromOffset(220,20),AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.new(0.5,0,0.5,0),BackgroundTransparency=1,
Text="",TextColor3=j(255,255,255),TextStrokeColor3=j(0,0,0),
TextStrokeTransparency=0.25,Font=k.Font,TextSize=12,ZIndex=10,
},al)
for aD,aE in pairs(aB)do aC[aD]=aE end
return aC
end
local aB=mkText({Size=UDim2.fromOffset(48,14),Position=UDim2.new(0.5,-46,0.5,-68),Text="75",TextSize=10,Font=k.FontBold})
local aC=mkText({Text="[长剑]",TextColor3=j(0,229,255),TextSize=11})
local aD=mkText({Text="敌方",TextColor3=j(255,255,255),TextSize=14,Font=k.FontBold})
local aE=mkText({Text="28m",TextColor3=j(220,226,240),TextSize=12})
local aF=mkText({Text="[长剑] [急救包] [可乐]",TextColor3=j(200,200,255),TextSize=10})
af={
canvas=al,vf=ao,hint=am,offLabel=an,
box=au,boxShadow=ar,boxStroke=av,boxShadowStroke=as,
corners=ax,stick=aw,line=aq,
item=aC,name=aD,dist=aE,inv=aF,
hpBack=az,hpFill=aA,hpText=aB,
}
task.defer(m.espPreviewRefresh)
return al
end)
if type(ai.Label)=="function"then
local aj,ak=pcall(function()return ai:Label({Text=m.tr("预览状态"),Value="已关闭"})end)
if aj and ak and af then af.statusLbl=ak end
end
if type(ai.ButtonRow)=="function"then
pcall(function()
ai:ButtonRow({
{Title=m.tr("切换敌友"),Style="Primary",Callback=function()
playClickSfx();ag.isAlly=not ag.isAlly;m.espPreviewRefresh()
end},
{Title=m.tr("模拟血量"),Callback=function()
playClickSfx();ag.hpPct=ag.hpPct>30 and(ag.hpPct-25)or 100;m.espPreviewRefresh()
end},
{Title=m.tr("重置预览"),Callback=function()
playClickSfx();ag.isAlly=false;ag.hpPct=75;m.espPreviewRefresh()
q.push("透视预览","已重置预览状态","info")
end},
})
end)
end
m.espPreviewRefresh()
return ai
end
end
i.__WU_UI={Destroy=m.Destroy,Features=r,Notify=q,Config=k,Main=m}
function m.playIntroAndLoad()
local af=k.IntroAnim or{}
if af.Enabled==false then
m._introActive=false
if not m.loadLib()then m.Destroy()return end
local ag,ah=pcall(m.build)
m.blurSrc.gate=false
pcall(m.refreshBlur)
if not ag then
warn("[巫 script] OasisUI 界面构建失败："..tostring(ah))
return
end
if i.__WU_UI then i.__WU_UI.Lib=aa end
m.enhanceOasis()
pcall(m.playSfx,"success")
q.push(k.Name,"OasisUI + Liquid Glass 已加载","success")
task.delay(1.5,function()if m.alive then m.prompts()end end)
return
end
m._introActive=true
local ag=os.clock()
local ah=tonumber(af.BlurSize)or 24
local ai=tonumber(af.SoundDuration)or 6.0
local aj=tonumber(af.MinDuration)or 1.15
local ak={}
local function suppressOasisGuis()
local al=findOasisGui()
if al and al.Enabled then
al.Enabled=false
ak[al]=true
end
end
local function restoreOasisGuis()
local al=findOasisGui()
if al then
pcall(function()al.Enabled=true end)
end
for am in pairs(ak)do
if am and am.Parent then
pcall(function()am.Enabled=true end)
end
end
if m.sideBar and m.window and not m.window.Visible then
m.setSideBarVisible(true)
task.wait(0.42)
if not m.alive then return end
end
if m.window then
pcall(function()
if type(m.window.SetVisible)=="function"then
m.window:SetVisible(true)
elseif type(m.window.Toggle)=="function"then
if m.oasisPanel and not m.oasisPanel.Visible then
m.window:Toggle()
end
end
end)
end
if m.oasisPanel and m.oasisPanel.Parent and not m._morphBusy then
pcall(function()m.oasisPanel.Visible=true end)
end
end
task.spawn(function()
while m._introActive and m.alive do
pcall(suppressOasisGuis)
task.wait(0.03)
end
end)
local function sweepStaleIntro()
local al={}
pcall(function()al[#al+1]=p.guiParent()end)
pcall(function()if gethui then al[#al+1]=gethui()end end)
pcall(function()al[#al+1]=game:GetService("CoreGui")end)
pcall(function()if g then al[#al+1]=g:FindFirstChildOfClass("PlayerGui")end end)
for am,an in ipairs(al)do
if an then
for ao,ap in ipairs(an:GetChildren())do
if ap.Name=="WuScriptIntro"then pcall(function()ap:Destroy()end)end
end
end
end
for am,an in ipairs(f:GetChildren())do
if an.Name=="WuScriptIntroBlur"then pcall(function()an:Destroy()end)end
end
end
sweepStaleIntro()
local al=f:FindFirstChild("WuScriptIntroBlur")
if al then pcall(function()al:Destroy()end)end
local am=new("BlurEffect",{Name="WuScriptIntroBlur",Size=0,Enabled=true},f)
d:Create(am,TweenInfo.new(0.7,Enum.EasingStyle.Sine,Enum.EasingDirection.Out),{Size=ah}):Play()
local an=m.introGui
if an then pcall(function()an:Destroy()end)end
local ao=new("ScreenGui",{
Name="WuScriptIntro",
ResetOnSpawn=false,
IgnoreGuiInset=true,
DisplayOrder=10000,
ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
})
pcall(function()if syn and syn.protect_gui then syn.protect_gui(ao)end end)
ao.Parent=p.guiParent()
m.introGui=ao
local ap=new("Frame",{
Size=UDim2.fromScale(1,1),
BackgroundColor3=j(8,11,18),
BackgroundTransparency=1,
BorderSizePixel=0,
Active=true,
},ao)
d:Create(ap,TweenInfo.new(0.6,Enum.EasingStyle.Sine,Enum.EasingDirection.Out),{BackgroundTransparency=0.42}):Play()
local aq=(h.CurrentCamera and h.CurrentCamera.ViewportSize)or Vector2.new(1280,720)
local ar=aq.X<700
local as=ar and 40 or 54
local au=new("Frame",{
AnchorPoint=Vector2.new(0.5,0.5),
Position=UDim2.fromScale(0.5,0.5),
Size=UDim2.fromOffset(ar and 300 or 440,148),
BackgroundTransparency=1,
},ap)
local av=new("UIScale",{Scale=0.95},au)
d:Create(av,TweenInfo.new(1.1,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Scale=1}):Play()
local aw=new("TextLabel",{
AnchorPoint=Vector2.new(0.5,0),
Position=UDim2.new(0.5,0,0,0),
Size=UDim2.new(1,0,0,as+10),
BackgroundTransparency=1,
Text=tostring(af.Title or k.Name),
TextColor3=j(246,250,255),
TextTransparency=1,
Font=Enum.Font.GothamBlack,
TextSize=as,
TextXAlignment=Enum.TextXAlignment.Center,
TextStrokeColor3=j(120,170,255),
TextStrokeTransparency=1,
},au)
local ax=new("UIGradient",{
Color=ColorSequence.new({
ColorSequenceKeypoint.new(0,j(215,228,250)),
ColorSequenceKeypoint.new(0.45,j(255,255,255)),
ColorSequenceKeypoint.new(0.55,j(255,255,255)),
ColorSequenceKeypoint.new(1,j(180,206,245)),
}),
Offset=Vector2.new(-0.8,0),
},aw)
local ay=new("Frame",{
AnchorPoint=Vector2.new(0.5,0),
Position=UDim2.new(0.5,0,0,as+14),
Size=UDim2.fromOffset(0,1),
BackgroundColor3=j(210,228,255),
BackgroundTransparency=0.35,
BorderSizePixel=0,
},au)
local az=new("TextLabel",{
AnchorPoint=Vector2.new(0.5,0),
Position=UDim2.new(0.5,0,0,as+24),
Size=UDim2.new(1,0,0,18),
BackgroundTransparency=1,
Text=tostring(af.Subtitle or("by "..k.Author.." · v"..k.Version)),
TextColor3=j(196,210,232),
TextTransparency=1,
Font=Enum.Font.GothamMedium,
TextSize=13,
TextXAlignment=Enum.TextXAlignment.Center,
},au)
local aA=ar and 180 or 220
local aB=new("Frame",{
AnchorPoint=Vector2.new(0.5,0),
Position=UDim2.new(0.5,0,0,as+54),
Size=UDim2.fromOffset(aA,2),
BackgroundColor3=j(255,255,255),
BackgroundTransparency=1,
BorderSizePixel=0,
},au)
corner(aB,2)
local aC=new("Frame",{
Size=UDim2.fromScale(0,1),
BackgroundColor3=j(224,238,255),
BackgroundTransparency=1,
BorderSizePixel=0,
},aB)
corner(aC,2)
local aD=new("TextLabel",{
AnchorPoint=Vector2.new(0.5,0),
Position=UDim2.new(0.5,0,0,as+64),
Size=UDim2.new(1,0,0,16),
BackgroundTransparency=1,
Text="正在初始化...",
TextColor3=j(168,184,208),
TextTransparency=1,
Font=Enum.Font.Gotham,
TextSize=11,
TextXAlignment=Enum.TextXAlignment.Center,
},au)
local aE=false
local function later(aF,aG,aH,aI,aJ,aK)
task.delay(aF,function()
if not aE and aG.Parent then
d:Create(aG,TweenInfo.new(aH,aJ or Enum.EasingStyle.Quint,aK or Enum.EasingDirection.Out),aI):Play()
end
end)
end
local function rise(aF,aG,aH,aI,aJ)
aI.Position=aF.Position
aF.Position=aF.Position+UDim2.fromOffset(0,aH)
later(aG,aF,aJ or 0.7,aI)
end
local aF=new("UIScale",{Scale=1.12},aw)
d:Create(aF,TweenInfo.new(0.95,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Scale=1}):Play()
new("UIGradient",{
Transparency=NumberSequence.new({
NumberSequenceKeypoint.new(0,1),
NumberSequenceKeypoint.new(0.5,0),
NumberSequenceKeypoint.new(1,1),
}),
},ay)
rise(aw,0,14,{TextTransparency=0,TextStrokeTransparency=0.84})
later(0.14,ay,0.8,{Size=UDim2.fromOffset(ar and 130 or 180,1)})
rise(az,0.22,9,{TextTransparency=0.15})
rise(aB,0.3,6,{BackgroundTransparency=0.82})
later(0.3,aC,0.4,{BackgroundTransparency=0.08},Enum.EasingStyle.Sine)
rise(aD,0.36,6,{TextTransparency=0.15})
later(0.45,ax,1.2,{Offset=Vector2.new(0.8,0)},Enum.EasingStyle.Quint,Enum.EasingDirection.InOut)
local aG
if type(af.SoundId)=="string"and af.SoundId~=""then
task.spawn(function()
local aH,aI=pcall(function()
local aH=game:GetService("SoundService")
return new("Sound",{
Name="WuScriptIntroSfx",
SoundId=af.SoundId,
Volume=math.clamp(tonumber(af.SoundVolume)or 3.0,0,10),
Looped=false,
},aH)
end)
if not(aH and aI)then return end
aG=aI
pcall(function()
local aJ=game:GetService("ContentProvider")
aJ:PreloadAsync({aI})
end)
if not aI.IsLoaded then
local aJ=os.clock()
while not aI.IsLoaded and(os.clock()-aJ<2.0)and m.alive and aI.Parent do
task.wait(0.05)
end
end
if not(m.alive and aI.Parent)then
pcall(function()aI:Destroy()end)
return
end
if not aI.IsLoaded then
warn("[巫 script] 开场音效未能加载："..tostring(af.SoundId))
pcall(function()aI:Destroy()end)
return
end
local aJ=math.max(0,tonumber(af.SoundStart)or 0)
if aJ>0 then pcall(function()aI.TimePosition=aJ end)end
pcall(function()aI:Play()end)
local aK=math.min(ai,(aI.TimeLength>0 and math.max(0.2,aI.TimeLength-aJ)or ai))
local aL=math.min(0.8,aK*0.25)
local aM=math.max(0.05,aK-aL)
task.delay(aM,function()
if aI and aI.Parent then
pcall(function()
d:Create(aI,TweenInfo.new(aL,Enum.EasingStyle.Sine,Enum.EasingDirection.Out),{Volume=0}):Play()
end)
end
end)
task.delay(aK+0.05,function()
if aI and aI.Parent then
pcall(function()aI:Stop()aI:Destroy()end)
end
end)
end)
end
local function setProgress(aH,aI)
local aJ=math.clamp(tonumber(aH)or 0,0,1)
if aD and aD.Parent and aI then aD.Text=aI end
if aC and aC.Parent then
d:Create(aC,TweenInfo.new(0.4,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Size=UDim2.fromScale(aJ,1)}):Play()
end
end
local function finishIntro(aH)
local aI=os.clock()-ag
if aI<aj then task.wait(aj-aI)end
aE=true
if ao and ao.Parent then
ap.Active=false
local function leave(aJ,aK,aL)
aL.Position=aJ.Position-UDim2.fromOffset(0,12)
task.delay(aK,function()
if aJ.Parent then
d:Create(aJ,TweenInfo.new(0.32,Enum.EasingStyle.Sine,Enum.EasingDirection.In),aL):Play()
end
end)
end
leave(aD,0,{TextTransparency=1})
leave(aB,0.02,{BackgroundTransparency=1})
leave(az,0.06,{TextTransparency=1})
leave(aw,0.11,{TextTransparency=1,TextStrokeTransparency=1})
d:Create(aC,TweenInfo.new(0.24,Enum.EasingStyle.Sine,Enum.EasingDirection.In),{BackgroundTransparency=1}):Play()
d:Create(ay,TweenInfo.new(0.4,Enum.EasingStyle.Quint,Enum.EasingDirection.InOut),{Size=UDim2.fromOffset(0,1),BackgroundTransparency=1}):Play()
d:Create(av,TweenInfo.new(0.5,Enum.EasingStyle.Sine,Enum.EasingDirection.In),{Scale=1.05}):Play()
task.delay(0.18,function()
if ap.Parent then
d:Create(ap,TweenInfo.new(0.45,Enum.EasingStyle.Sine,Enum.EasingDirection.Out),{BackgroundTransparency=1}):Play()
end
end)
end
if am and am.Parent then
d:Create(am,TweenInfo.new(0.7,Enum.EasingStyle.Sine,Enum.EasingDirection.Out),{Size=0}):Play()
end
task.wait(0.42)
m._introActive=false
if aH and m.alive then
restoreOasisGuis()
end
task.wait(0.2)
if ao and ao.Parent then pcall(function()ao:Destroy()end)end
if m.introGui==ao then m.introGui=nil end
if am and am.Parent then pcall(function()am:Destroy()end)end
end
task.spawn(function()
setProgress(0.06,"正在拉取 OasisUI 框架...")
task.wait()
if not m.alive then finishIntro(false)return end
if not m.loadLib()then
setProgress(1,"OasisUI 加载失败")
task.wait(0.6)
finishIntro(false)
m.Destroy()
return
end
setProgress(0.2,"正在准备主界面...")
task.wait()
if not m.alive then finishIntro(false)return end
local aH,aI=pcall(m.build,function(aH,aI,aJ)
local aK=0.2+0.62*(aH/math.max(aI,1))
setProgress(aK,aJ)
pcall(suppressOasisGuis)
end)
m.blurSrc.gate=false
pcall(m.refreshBlur)
if not aH then
warn("[巫 script] OasisUI 界面构建失败："..tostring(aI))
setProgress(1,"界面构建失败")
pcall(function()
game:GetService("StarterGui"):SetCore("SendNotification",{Title=k.Name,Text="界面构建失败："..tostring(aI):sub(1,90),Duration=10})
end)
task.wait(0.5)
finishIntro(false)
return
end
pcall(suppressOasisGuis)
if i.__WU_UI then i.__WU_UI.Lib=aa end
setProgress(0.86,"正在应用液态玻璃增强...")
m.enhanceOasis()
local aJ=os.clock()
while m.alive and not m.oasisPanel and(os.clock()-aJ<1.5)do
pcall(suppressOasisGuis)
task.wait(0.05)
end
setProgress(0.95,"正在预热界面渲染...")
local aK=game:GetService("RunService")
for aL=1,2 do
pcall(suppressOasisGuis)
local aM=pcall(function()aK.RenderStepped:Wait()end)
if not aM then task.wait(0.03)end
end
if not m.alive then finishIntro(false)return end
setProgress(1,"准备就绪")
finishIntro(true)
if not m.alive then return end
pcall(m.playSfx,"success")
q.push(k.Name,"OasisUI + Liquid Glass 已加载","success")
task.delay(1.2,function()if m.alive then m.prompts()end end)
end)
end
m.keyGate(function()
if not m.alive then return end
m.playIntroAndLoad()
end)
return"WU_OASISUI_READY"
