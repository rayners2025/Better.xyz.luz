
local PREVIEW = false
local MOTION = true
local TIMEOUT = 30
local URL = "https://luaprot.net/api/v3/loaders/get/06685540002824945767"

local player = assert(game:GetService("Players").LocalPlayer, "Client only")
local parent = player:WaitForChild("PlayerGui")
local ts = game:GetService("TweenService")
local frames = game:GetService("RunService")
local env = (getgenv and getgenv()) or _G
local key = "BetterXYZ_Loading"
local session = "BetterXYZ_OrbitCleanup"
if type(env[session])=="function" then env[session]() end
local old = parent:FindFirstChild(key)
if old then old:Destroy() end

local rgb,px,v = Color3.fromRGB,UDim2.fromOffset,Vector2.new
local white,iris,mute = rgb(251,249,255),rgb(196,159,255),rgb(163,156,190)
local night,base = rgb(12,10,23),rgb(45,39,68)
local function new(kind,holder,p)
    local obj=Instance.new(kind)
    for k,value in pairs(p) do obj[k]=value end
    obj.Parent=holder
    return obj
end
local function tween(obj,time,props)
    if not MOTION then
        for k,value in pairs(props) do obj[k]=value end
        return
    end
    ts:Create(obj,TweenInfo.new(time,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),props):Play()
end
local function round(obj,r)
    new("UICorner",obj,{CornerRadius=UDim.new(0,r)})
end
local function box(holder,x,y,w,h,c,r,alpha)
    local obj=new("Frame",holder,{Position=px(x,y),Size=px(w,h),BackgroundColor3=c,
        BorderSizePixel=0,BackgroundTransparency=alpha or 0})
    if r then round(obj,r) end
    return obj
end
local function gradient(obj,a,b,angle)
    return new("UIGradient",obj,{Color=ColorSequence.new(a,b),Rotation=angle or 0})
end
local function text(holder,s,x,y,w,h,size,color,font,align)
    return new("TextLabel",holder,{BackgroundTransparency=1,Text=s,TextColor3=color,
        Font=font or Enum.Font.GothamMedium,TextSize=size,Size=px(w,h),Position=px(x,y),
        TextXAlignment=align or Enum.TextXAlignment.Center})
end
local gui=new("ScreenGui",parent,{Name=key,ResetOnSpawn=false,DisplayOrder=1000,
    IgnoreGuiInset=true,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local shade=box(gui,0,0,0,0,rgb(5,3,14),nil,1)
shade.Size=UDim2.fromScale(1,1)
local root=new("Frame",gui,{Size=px(480,268),BackgroundTransparency=1,
    Position=UDim2.fromScale(.5,.5),AnchorPoint=v(.5,.5)})
local scale=new("UIScale",root,{Scale=1})
local function resize()
    local size=gui.AbsoluteSize
    scale.Scale=math.min(1,size.X/516,size.Y/304)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
local card=new("CanvasGroup",root,{Size=px(480,268),Position=px(0,16),
    GroupTransparency=1,BackgroundColor3=night,BorderSizePixel=0})
round(card,22)
local rim=new("UIStroke",card,{Color=iris,Thickness=1,Transparency=.52})
gradient(rim,white,rgb(103,66,189),65)
local sky=box(card,0,0,480,174,white)
gradient(sky,rgb(12,10,25),rgb(48,25,93),78)
-- Soft concentric light, drawn entirely with UI primitives.
for i=12,1,-1 do
    local d=30*i
    box(sky,312-d/2,131-d/2,d,d,rgb(137,73,255),d,.964)
end
local rng=Random.new(84)
local stars={}
for i=1,50 do
    local x,y=rng:NextInteger(7,473),rng:NextInteger(4,169)
    local d=i%4==0 and 2 or 1
    local dot=box(sky,x,y,d,d,white,2,.55)
    if d==2 then table.insert(stars,dot) end
end
local function sparkle(holder,x,y,n)
    local g=box(holder,x,y,1,1,white,nil,1)
    box(g,-n,-.5,2*n,1,iris,1,.22)
    box(g,-.5,-n,1,2*n,white,1,.15)
    box(g,-2,-2,4,4,white).Rotation=45
    return g
end
sparkle(sky,49,63,6)
sparkle(sky,417,128,5)
-- Tilted elliptical path. Each segment follows the tangent of the arc.
local function orbit(t)
    local x,y=211*math.cos(t),47*math.sin(t)
    return 240+.97437*x+.22495*y,88-.22495*x+.97437*y
end
for i=0,79 do
    local a=i*math.pi/40
    local x,y=orbit(a)
    local u,w=orbit(a+math.pi/40)
    local len=math.sqrt((x-u)^2+(y-w)^2)
    local line=box(sky,(x+u-len)/2,(y+w)/2,len+.6,1,iris,nil,.73+.19*math.sin(a*2))
    line.Rotation=math.deg(math.atan2(w-y,u-x))
end
local trail={}
for i=1,10 do
    local d=6-i*.4
    trail[i]=box(sky,0,0,d,d,iris,6,i/11)
end
local comet=sparkle(sky,0,0,8)
local function move(t)
    comet.Position=px(orbit(t))
    for i,dot in ipairs(trail) do dot.Position=px(orbit(t-i*.024)) end
end
move(.45)
local function logo(y,color,alpha)
    local l=text(sky,"",0,y,480,84,62,color,Enum.Font.GothamBlack)
    l.RichText=true
    l.TextTransparency=alpha
    l.Text="<i>Better.xyz</i>"
    return l
end
logo(50,night,.38)
local brand=logo(46,white,0)
gradient(brand,white,rgb(204,178,255),90)
-- Use rich text for the precise colour break across different font metrics.
brand.Text='<i>Better<font color="#CAA3FF">.xyz</font></i>'
local footer=box(card,0,174,480,94,night)
box(footer,0,0,480,1,iris,nil,.78)
local status=text(footer,"Preparing loader",26,14,307,24,16,white,Enum.Font.GothamBold,Enum.TextXAlignment.Left)
local timer=text(footer,"0.00 s",340,14,114,24,15,iris,Enum.Font.Code,Enum.TextXAlignment.Right)
local bars,labels={},{}
for i,title in ipairs({"START","AUTH","CONNECT"}) do
    local x=26+(i-1)*146
    local rail=box(footer,x,48,136,4,base,3)
    bars[i]=box(rail,0,0,0,4,iris,3)
    labels[i]=text(footer,title,x,57,136,20,12,mute,Enum.Font.Code,Enum.TextXAlignment.Left)
end
local previous=env.LP_CUSTOM_LOADER
local callback,connection,shutdown
local closed,done=false,false
local start=os.clock()
local function release()
    if env.LP_CUSTOM_LOADER==callback then env.LP_CUSTOM_LOADER=previous end
end
local function cleanup()
    if closed then return end
    closed=true
    if connection then connection:Disconnect() end
    release()
    if env[session]==shutdown then env[session]=nil end
end
shutdown=function()
    if closed then return end
    cleanup()
    gui:Destroy()
end
env[session]=shutdown
gui.Destroying:Connect(cleanup)
local stage=0
local function show(n,s)
    stage=n
    status.Text=s
    for i=1,3 do
        local active=i==n
        labels[i].TextColor3=active and white or (i<n and iris or mute)
        bars[i].BackgroundColor3=active and white or iris
        tween(bars[i],.36,{Size=px(i<n and 136 or (active and 48 or 0),4)})
    end
end
local function finish(ok,s,seconds)
    if done or closed then return end
    done=true
    release()
    if ok then
        show(4,s)
        timer.Text=string.format("%.2f s",seconds)
    else
        status.Text=s
        timer.Text="ERROR"
        timer.TextColor3=rgb(255,146,176)
        bars[stage].BackgroundColor3=timer.TextColor3
    end
    task.delay(ok and 1.25 or 5,function()
        if closed then return end
        tween(shade,.3,{BackgroundTransparency=1})
        tween(card,.3,{GroupTransparency=1,Position=px(0,-12)})
        task.wait(.32)
        shutdown()
    end)
end
show(1,PREVIEW and "Preview mode" or "Preparing loader")
tween(shade,.45,{BackgroundTransparency=.57})
tween(card,.52,{GroupTransparency=0,Position=px(0,0)})
local last=-1
connection=frames.RenderStepped:Connect(function()
    local elapsed=os.clock()-start
    if elapsed-last<1/30 then return end
    last=elapsed
    if not done then timer.Text=string.format("%.2f s",elapsed) end
    if not MOTION then return end
    move(.45+.88*elapsed)
    for i,dot in ipairs(stars) do
        dot.BackgroundTransparency=.52+.33*math.sin(elapsed*1.9+i*2.4)
    end
end)
callback=function(value)
    if closed or done then return end
    local n=tonumber(value)
    if not n or n~=n or n<0 or n==math.huge then return end
    if value==1 then
        if stage<2 then show(2,"Authenticating") end
    elseif value==2 then
        if stage<3 then show(3,"Connecting to LuaProt") end
    else
        finish(true,PREVIEW and "Preview complete" or "Authenticated",n)
    end
end
if PREVIEW then
    for _,value in ipairs({1,2,3.6}) do
        task.wait(1.2)
        if closed then return end
        callback(value)
    end
    return
end
if type(loadstring)~="function" then
    finish(false,"This client cannot run the loader")
    return
end
env.LP_CUSTOM_LOADER=callback
task.delay(TIMEOUT,function()
    if done or closed then return end
    finish(false,stage==1 and "No response. Check custom mode." or "Authentication timed out")
end)
local ok,source=pcall(function() return game:HttpGet(URL) end)
if closed or done then return end
if not ok or type(source)~="string" or source=="" then
    finish(false,"Could not download the loader")
    return
end
local compiled,run=pcall(loadstring,source)
if not compiled or type(run)~="function" then
    finish(false,"Could not compile the loader")
    return
end
local started,err=pcall(run)
if not started then
    finish(false,"The script stopped unexpectedly")
    warn("[Better.xyz] "..tostring(err))
end

  
