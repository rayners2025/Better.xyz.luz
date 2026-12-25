-- better.xyz  /  AFTERGLOW    -    standalone fullscreen intro
-- Select "custom" in LuaProt's notification settings.
-- PREVIEW works as a Studio LocalScript and never calls the network.
-- Preview cases: success, offline, timeout, compile, runtime, fast.
local PREVIEW = false
local PREVIEW_CASE = "success"
local MOTION = true

local Config = {
    url = "https://luaprot.net/api/v3/loaders/get/06685540002824945767",
    blur = 6, -- set to 0 to disable soft focus
    backgroundTransparency = .22,
    trails = 32,
    timeout = 30,
    slowAfter = 7,
    successHold = 1.4,
    errorHold = 5,
    displayOrder = 1000,
}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = assert(Players.LocalPlayer, "Better.xyz needs a client")
local parent = player:WaitForChild("PlayerGui")
local sharedEnv = (getgenv and getgenv()) or _G
local slot = "BetterXYZ_OrbitCleanup"
local guiName = "BetterXYZ_Loading"

-- The previous version used the same slot. Dispose of its callback first.
if type(sharedEnv[slot]) == "function" then
    sharedEnv[slot]()
end
local stale = parent:FindFirstChild(guiName)
if stale then
    stale:Destroy()
end

local px = UDim2.fromOffset
local vec = Vector2.new
local rgb = Color3.fromRGB
local clock = os.clock
local white = rgb(255,255,255)
local palette = {
    ink = rgb(9,5,15),
    edge = rgb(65,62,78),
    footer = rgb(16,9,27),
    track = rgb(49,47,60),
    type = rgb(241,240,246),
    quiet = rgb(168,165,184),
    lavender = rgb(189,133,255),
    ultraviolet = rgb(143,35,255),
    frost = rgb(222,210,255),
    warning = rgb(255,139,146),
    black = rgb(0,0,0),
}

local state = {
    step = 0,
    started = clock(),
    finished = false,
    closed = false,
    exiting = false,
    slow = false,
    lastTick = -1,
    lastTimeText = "",
    motionTick = nil,
    connections = {},
    previous = sharedEnv.LP_CUSTOM_LOADER,
}

local callback
local shutdown

local function connect(signal, action)
    local link = signal:Connect(action)
    table.insert(state.connections, link)
    return link
end

local function detachCallback()
    if sharedEnv.LP_CUSTOM_LOADER == callback then
        sharedEnv.LP_CUSTOM_LOADER = state.previous
    end
end

local function stopAnimation()
    if state.motionTick then
        state.motionTick:Disconnect()
        state.motionTick = nil
    end
end

local function cleanup()
    if state.closed then
        return
    end
    state.closed = true
    if state.blur then state.blur:Destroy() state.blur=nil end
    if state.image then state.image:Destroy() state.image=nil end
    stopAnimation()
    detachCallback()
    for _,link in ipairs(state.connections) do
        link:Disconnect()
    end
    state.connections = {}
    if sharedEnv[slot] == shutdown then
        sharedEnv[slot] = nil
    end
end

local function later(seconds, action)
    task.delay(seconds, function()
        if not state.closed then
            action()
        end
    end)
end

local function create(kind, holder, fields)
    local item = Instance.new(kind)
    for field,value in pairs(fields) do
        item[field] = value
    end
    item.Parent = holder
    return item
end

local function animate(item, duration, properties, style)
    if state.closed then
        return
    end
    if not MOTION then
        for k,value in pairs(properties) do
            item[k] = value
        end
        return
    end
    local info = TweenInfo.new(
        duration,
        style or Enum.EasingStyle.Quart,
        Enum.EasingDirection.Out
    )
    TweenService:Create(item, info, properties):Play()
end

local function round(item, radius)
    return create("UICorner",item,{
        CornerRadius = UDim.new(0,radius),
    })
end

local function surface(holder, name, x, y, w, h, color, transparency, radius)
    local item = create("Frame",holder,{
        Name = name,
        BorderSizePixel = 0,
        Position = px(x,y),
        Size = px(w,h),
        BackgroundColor3 = color,
        BackgroundTransparency = transparency or 0,
    })
    if radius then
        round(item,radius)
    end
    return item
end

local function layer(holder, name, x, y, w, h)
    return surface(holder,name,x,y,w,h,white,1)
end

local function group(holder, name, x, y, w, h)
    return create("CanvasGroup",holder,{
        Name = name,
        Position = px(x,y),
        Size = px(w,h),
        BorderSizePixel = 0,
        BackgroundTransparency = 1,
    })
end

local function gradient(item, degrees, colors)
    local keys = {}
    for _,pair in ipairs(colors) do
        table.insert(keys, ColorSequenceKeypoint.new(pair[1],pair[2]))
    end
    return create("UIGradient",item,{
        Color = ColorSequence.new(keys),
        Rotation = degrees,
    })
end

local function fadeEdges(item, degrees, stops)
    local points = {}
    for _,pair in ipairs(stops) do
        table.insert(points,NumberSequenceKeypoint.new(pair[1],pair[2]))
    end
    return create("UIGradient",item,{
        Rotation = degrees,
        Transparency = NumberSequence.new(points),
    })
end

local function label(holder,name,x,y,w,h,size,font,color,alignment)
    return create("TextLabel",holder,{
        Name = name,
        Text = "",
        Size = px(w,h),
        Position = px(x,y),
        BackgroundTransparency = 1,
        Font = font,
        TextSize = size,
        TextColor3 = color,
        TextXAlignment = alignment or Enum.TextXAlignment.Center,
    })
end

local gui = create("ScreenGui",parent,{
    Name = guiName,
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = Config.displayOrder,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

shutdown = function()
    if state.closed then
        return
    end
    cleanup()
    gui:Destroy()
end
sharedEnv[slot] = shutdown
connect(gui.Destroying,cleanup)

local function assemble(orbit)
local screen=surface(gui,"Midnight",0,0,0,0,rgb(4,2,10),Config.backgroundTransparency)
if Config.blur>0 then
    pcall(function()
        local blur=create("BlurEffect",game:GetService("Lighting"),{
            Name="BetterXYZ_SoftFocus",
            Size=math.min(20,Config.blur),
        })
        state.blur=blur
    end)
end
screen.Size = UDim2.fromScale(1,1)
local stageRoot = layer(gui,"Afterglow",0,0,1440,810)
stageRoot.AnchorPoint=vec(.5,.5)
stageRoot.Position=UDim2.fromScale(.5,.5)
local scale=create("UIScale",stageRoot,{Scale=1})
local dim = rgb(168,147,198)
local violet = rgb(169,84,255)
local function glow(name,y,h,color,alpha)
    local f=surface(stageRoot,name,0,y,1440,h,color,alpha)
    fadeEdges(f,90,{{0,1},{.5,0},{1,1}})
    return f
end
glow("Ambient",0,810,rgb(63,14,128),.64)
local edgeGlow=glow("Ultraviolet",313,289,rgb(115,34,220),.78)
glow("Horizon",448,65,rgb(162,91,251),.89)
local vignette=surface(stageRoot,"Vignette",0,0,1440,810,rgb(4,2,10),.56)
fadeEdges(vignette,0,{{0,0},{.22,.9},{.5,1},{.78,.9},{1,0}})

local function clamp(x)
    return math.max(0,math.min(1,x))
end
local function smooth(x)
    x=clamp(x)
    return x*x*(3-2*x)
end
local function ease(x)
    return 1-(1-clamp(x))^4
end
-- Flatten only the curves used by the wordmark. Paths share the same
-- coordinate system as the original Afterglow artwork.
local function trace(path,logo)
    local tokens={}
    local normalized=path:gsub("(%a)"," %1 ")
    for tok in normalized:gmatch("%S+") do
        tokens[#tokens+1]=tonumber(tok) or tok
    end
    local cursor=1
    local polygons={}
    local poly
    local x,y=0,0
    local function read()
        local v=tokens[cursor]
        cursor=cursor+1
        return v
    end
    local function emit(a,b)
        x,y=a,b
        if logo then
            a,b=(a-291)*.46,(b-246)*.46
        else
            a=a+(143-b)*.207
        end
        poly[#poly+1]={a,b}
    end
    for tokenIndex=1,#tokens do
        local cmd=read()
        if not cmd then break end
        if cmd=="M" then
            poly={}
            polygons[#polygons+1]=poly
            emit(read(),read())
        elseif cmd=="L" then
            emit(read(),read())
        elseif cmd=="Q" or cmd=="C" then
            local x0,y0=x,y
            local x1,y1=read(),read()
            local x2,y2=read(),read()
            local x3,y3
            if cmd=="C" then
                x3,y3=read(),read()
            end
            for j=1,24 do
                local t=j/24
                local u=1-t
                if cmd=="Q" then
                    emit(x0*u*u+2*x1*t*u+x2*t*t,
                         y0*u*u+2*y1*t*u+y2*t*t)
                else
                    emit(x0*u^3+3*x1*t*u*u+3*x2*u*t*t+x3*t^3,
                         y0*u^3+3*y1*t*u*u+3*y2*u*t*t+y3*t^3)
                end
            end
        elseif cmd~="Z" then
            error("Invalid internal contour")
        end
    end
    local hits={}
    for _,polygon in ipairs(polygons) do
        local previous=polygon[#polygon]
        for _,point in ipairs(polygon) do
            local a,b=previous,point
            if a[2]>b[2] then a,b=b,a end
            local first=math.ceil(a[2]-.5)
            local last=math.ceil(b[2]-.5)-1
            for row=first,last do
                local bucket=hits[row] or {}
                hits[row]=bucket
                local f=(row+.5-a[2])/(b[2]-a[2])
                bucket[#bucket+1]=a[1]+(b[1]-a[1])*f
            end
            previous=point
        end
    end
    local spans={}
    for row=0,187 do
        local bucket=hits[row]
        if bucket then
            table.sort(bucket)
            for i=1,#bucket-1,2 do
                local first=math.floor(bucket[i]+.5)
                local count=math.floor(bucket[i+1]+.5)-first
                if count>0 then
                    spans[#spans+1]={first,row,count}
                end
            end
        end
    end
    return spans
end

local outlines={
    ["body"]="M 401 246 L 799 246 C 848 246 889 274 888 317 C 888 354 855 388 811 399 C 853 405 882 431 880 470 C 877 528 820 573 725 573 L 353 573 L 489 492 L 729 492 C 747 492 765 482 765 467 C 765 453 751 445 735 445 L 578 445 L 709 362 L 745 362 C 757 362 767 353 767 342 C 767 330 757 322 745 322 L 481 322 L 401 246",
    ["blade"]="M 291 555 L 295 547 L 473 366 C 476 363 479 362 484 362 L 635 362 L 545 417 L 291 555",
    ["b"]="M0 0 L39 0 L39 43 Q52 31 72 31 C105 31 126 55 126 88 C126 123 103 146 73 146 Q50 146 36 131 L36 143 L0 143 Z M38 89 C38 122 87 122 87 89 C87 55 38 55 38 89 Z",
    ["e"]="M120 97 L39 97 Q42 117 66 117 Q82 117 94 105 L116 125 Q98 146 63 146 C23 146 0 122 0 89 C0 56 26 31 62 31 Q125 31 120 97 Z M39 76 L84 76 Q80 59 62 59 Q44 59 39 76 Z",
    ["t"]="M17 5 L56 5 L56 34 L87 34 L87 64 L56 64 L56 98 Q56 117 78 111 L86 109 L86 140 Q74 146 58 146 Q17 146 17 106 L17 64 L0 64 L0 34 L17 34 Z",
    ["r"]="M0 34 L38 34 L38 51 Q51 29 81 32 L81 70 Q39 67 39 99 L39 143 L0 143 Z",
    ["."]="M0 124 C0 95 43 95 43 124 C43 153 0 153 0 124 Z",
    ["x"]="M0 34 L46 34 L66 63 L87 34 L131 34 L89 87 L132 143 L86 143 L65 112 L42 143 L0 143 L42 87 Z",
    ["y"]="M0 34 L43 34 L68 98 L93 34 L134 34 L84 151 Q70 189 29 187 L6 183 L14 151 Q40 160 47 142 Z",
    ["z"]="M4 34 L112 34 L112 59 L57 112 L113 112 L113 143 L0 143 L0 118 L55 65 L4 65 Z",
}
local name="better.xyz"
local masks={}
local function spans(symbol)
    if not masks[symbol] then
        masks[symbol]=trace(outlines[symbol],#symbol>1)
    end
    return masks[symbol]
end

-- A single small texture holds the two logo components and eight glyphs.
-- Each row is filled in native buffer operations without creating UI nodes.
local atlas
local rects={}
local function buildAtlas()
    if not buffer or not Content or not Content.fromObject then return end
    local size=vec(704,592)
    local service=game:GetService("AssetService")
    local image=service:CreateEditableImage({Size=size})
    if not image then return end
    state.image=image
    local data=buffer.create(704*592*4)
    local names={"body","blade","b","e","t","r",".","x","y","z"}
    for i,symbol in ipairs(names) do
        local logo=i<=2
        local x=logo and (i-1)*296+4 or (i-3)%4*176+1
        local y=logo and 3 or 166+math.floor((i-3)/4)*205
        local width=logo and 278 or 174
        local height=logo and 154 or 189
        rects[symbol]={offset=vec(x,y),size=vec(width,height),w=width,h=height}
        for _,row in ipairs(spans(symbol)) do
            local start=row[1]+(logo and 0 or 12)
            local offset=((y+row[2])*704+x+start)*4
            assert(start>=0 and start+row[3]<=width,"Atlas boundary")
            buffer.fill(data,offset,255,row[3]*4)
        end
    end
    image:WritePixelsBuffer(vec(0,0),size,data)
    local content=Content.fromObject(image)
    local probe=create("ImageLabel",nil,{ImageContent=content})
    probe:Destroy()
    atlas=content
end
local atlasOK=pcall(buildAtlas)
if not atlasOK and state.image then
    state.image:Destroy()
    state.image=nil
    atlas=nil
end

local xs={162,295,422,515,607,737,812,862,1000,1140}
local keys={1.15,1.31,1.49,1.62,1.79,1.96,2.28,2.42,2.59,2.76}
local widths={126,121,87,87,121,81,43,132,134,113}
local effects={
    active=Config.trails,
    fps=30,
    nextFrame=0,
    slowTime=0,
    lastRender=nil,
    quality=1,
}
local pool={}
local points={}
local seed=1037
local function random()
    seed=(seed*16807)%2147483647
    return seed/2147483647
end
local particles=layer(stageRoot,"Particles",0,0,1440,810)
particles.ClipsDescendants=true
local function populate()
    local width=gui.AbsoluteSize.X
    local count=math.max(0,math.min(64,math.floor(Config.trails)))
    if width>0 and width<850 then count=math.min(count,18) end
    effects.active=count
    for i=1,count do
        local item=surface(particles,"Trail",0,0,1,1,palette.lavender,1)
        item.AnchorPoint=vec(.5,.5)
        if i%2==0 then
            fadeEdges(item,0,{{0,1},{.74,.26},{1,0}})
        end
        pool[i]=item
        local source=spans(i%2==1 and "body" or "blade")
        local row=source[1+math.floor(random()*#source)]
        local theta=random()*math.pi*2
        local distance=540+random()*550
        points[i]={
            x=row[1]+random()*row[3]-137,
            y=row[2]-75,
            entryX=math.cos(theta)*distance,
            entryY=math.sin(theta)*distance*.77,
            delay=random()*.26,
            phase=(i-1)*2.39996,
            radius=random(),
            depth=random(),
            spin=i%2==1 and -1 or 1,
        }
    end
end
local function setBudget(count,rate)
    effects.active=math.min(#pool,count)
    effects.fps=rate
    for i=effects.active+1,#pool do pool[i].Visible=false end
end
local function adapt(dt)
    if not dt or dt<=0 or dt>1 or effects.quality>=3 then return end
    if dt>.039 then
        effects.slowTime=effects.slowTime+dt
    else
        effects.slowTime=math.max(0,effects.slowTime-dt*.6)
    end
    if effects.slowTime<.32 then return end
    effects.quality=effects.quality+1
    effects.slowTime=0
    if effects.quality==2 then
        setBudget(math.min(14,math.floor(effects.active*.55)),20)
    else
        setBudget(0,15)
    end
end

local function sample(point,t,field)
    local age=t-point.delay
    local gather=clamp(age/.59)
    local inward=(1-gather)^3
    local slope=age>0 and -3*(1-gather)^2/.59 or 0
    local x=point.x+inward*(point.entryX-point.x)
    local y=point.y+inward*(point.entryY-point.y)
    local dx=slope*(point.entryX-point.x)
    local dy=slope*(point.entryY-point.y)
    local lens=1
    if age>.86 then
        local px1,py1,vx,vy,z=field(t,point.phase,point.radius,point.depth,point.spin)
        local q=clamp((age-.86)/.88)
        local u=smooth(q)
        local speed=6*q*(1-q)/.88
        dx=(1-u)*dx+u*vx+speed*(px1-x)
        dy=(1-u)*dy+u*vy+speed*(py1-y)
        x=x+(px1-x)*u
        y=y+(py1-y)*u
        lens=z
    end
    return x+720,y+395,dx,dy,lens
end

local function drawTrails(t)
    if t<effects.nextFrame then return end
    effects.nextFrame=t+1/effects.fps-.001
    local field=orbit
    local fadeIn=smooth(t/.18)
    local fadeOut=1-.74*smooth((t-4.28)/.94)
    local alpha=fadeIn*fadeOut
    if t>.63 then alpha=alpha*(.26+.74*smooth((t-.92)/.44)) end
    for i=1,effects.active do
        local p=points[i]
        local bar=pool[i]
        local x,y,dx,dy,lens=sample(p,t,field)
        local inside=x>-115 and x<1555 and y>-80 and y<890
        if bar.Visible~=inside then bar.Visible=inside end
        if inside then
            local speed=math.sqrt(dx*dx+dy*dy)
            local length=math.min(224,2+speed*.052)
            local intensity=(.42+.53*p.depth)*(.84+.16*math.cos(4*t+p.phase))
            local opacity=clamp(alpha*intensity*lens)
            bar.Position=px(x,y)
            bar.Rotation=math.deg(math.atan2(dy,dx))
            bar.Size=px(length,i%4==1 and 3 or 2)
            bar.BackgroundTransparency=1-opacity
        end
    end
end

local function makeShape(symbol,index)
    local part=layer(stageRoot,"Shape"..index,0,0,1,1)
    part.Visible=false
    local logo=index<1
    local ink
    if atlas then
        local r=rects[symbol]
        ink=create("ImageLabel",part,{
            Name="Artwork",
            BackgroundTransparency=1,
            ImageContent=atlas,
            Position=px(logo and 0 or -12,0),
            ImageRectOffset=r.offset,
            ImageRectSize=r.size,
            Size=px(r.w,r.h),
        })
    elseif logo then
        -- Low-cost fallback when a client cannot allocate an editable image.
        -- One bar per three design pixels, with complete first and last edges.
        for _,row in ipairs(spans(symbol)) do
            if row[2]%3==1 then
                local color=rgb(250-math.floor(row[2]*.2),246-math.floor(row[2]*.35),255)
                surface(part,"Logo",row[1],row[2]-1,row[3],3,color)
            end
        end
    else
        local w=widths[index]
        ink=label(part,"Letter",-43,-32,w+102,204,177,Enum.Font.GothamBlack,white)
        ink.RichText=true
        ink.Text="<i>"..symbol.."</i>"
        if index==7 then ink.TextSize=154 end
    end
    local paint
    if ink then
        local base=logo and rgb(213,182,255) or rgb(215,207,255)
        paint=gradient(ink,68,{{0,white},{.36,white},{1,base}})
    end
    return {part=part,paint=paint,index=index}
end
local emblem=makeShape("body",0)
local blade=makeShape("blade",-1)
local letters={}
for i=1,10 do
    letters[i]=makeShape(name:sub(i,i),i)
end
local function move(shape,x,y,age,direction)
    local item=shape.part
    if age<0 then
        if item.Visible then item.Visible=false end
        shape.done=false
        return
    end
    if shape.done and age>.46 then return end
    if not item.Visible then item.Visible=true end
    local u=clamp(age/.38)
    local travel=(1-u)^4
    local offset=travel*direction*118
    local lift=(shape.index>0 and 42 or -17)*travel
    local recoil=math.sin(u*math.pi)*5*(1-u)
    item.Position=px(math.floor(x+offset+.5),math.floor(y+lift-recoil+.5))
    if shape.index>0 and age>.46 then shape.done=true end
end
local function light(w,h)
    local line=surface(stageRoot,"Light",0,0,w,h,rgb(223,196,255))
    fadeEdges(line,0,{{0,1},{.5,0},{1,1}})
    return line
end
local slash=light(304,2)
local sweep=light(134,1)
local halo=light(240,5)
local function title(t)
    local y=320-172*smooth((t-.87)/.61)
    move(emblem,583,y,t-.48,1)
    move(blade,583,y,t-.55,-1)
    for i,letter in ipairs(letters) do
        move(letter,xs[i],365,t-keys[i],1)
        local shine=(t-3.08-(i-1)*.078)/.36
        if letter.paint and shine>=0 and shine<1 then
            letter.paint.Offset=vec(.68*math.sin(math.pi*shine),0)
            letter.lit=true
        elseif letter.lit then
            letter.paint.Offset=vec(0,0)
            letter.lit=false
        end
    end
    local u=clamp((t-1.08)/2.04)
    local x=106+1237*u
    slash.Visible=u>0 and u<1
    sweep.Visible=slash.Visible
    if slash.Visible then
        slash.Position=px(x-152,491)
        sweep.Position=px(x-67,497)
        slash.BackgroundTransparency=1-.77*math.sin(math.pi*u)
    end
    local glint=clamp((t-.56)/.55)
    halo.Visible=glint>0 and glint<1
    if halo.Visible then
        halo.Position=px(600,395)
        halo.BackgroundTransparency=1-math.sin(glint*math.pi)*.81
    end
end
local function mono(name,x,y,w,h,size,text,color,align)
    local l=label(stageRoot,name,x,y,w,h,size,Enum.Font.Code,color,align)
    l.Text=text
    return l
end
local left=Enum.TextXAlignment.Left
local right=Enum.TextXAlignment.Right
local mode=mono("Mode",72,52,410,34,20,
    PREVIEW and "B  /  PREVIEW" or "B  /  CLIENT",dim,left)
local timer=mono("Time",1070,52,298,34,20,"0.00 s",dim,right)
local status=mono("Message",270,665,900,40,23,"",palette.frost)
local rail=surface(stageRoot,"Track",494,646,452,3,rgb(66,43,98))
rail.ClipsDescendants=true
local pulse=surface(rail,"Pulse",-150,0,150,3,palette.lavender)
fadeEdges(pulse,0,{{0,1},{.93,0},{1,0}})
local fill=surface(rail,"Progress",0,0,0,3,violet)
local caption=mono("Tag",320,573,800,34,19,"",dim)
local captionText="B E T T E R   /   X Y Z"
local function fit()
    local size=gui.AbsoluteSize
    if size.X<=0 or size.Y<=0 then return end
    local ratio=math.min(size.X/1440,size.Y/810)
    scale.Scale=ratio
    local boost=math.min(1.75,math.max(1,.8/ratio))
    status.TextSize=math.floor(23*boost)
    mode.TextSize=math.floor(20*boost)
    timer.TextSize=mode.TextSize
    caption.TextSize=math.floor(19*boost)
end
connect(gui:GetPropertyChangedSignal("AbsoluteSize"),fit)
fit()

-- Fixed Afterglow palette. The intro runs once and closes automatically.
local accent=rgb(169,84,255)
local pale=rgb(235,208,255)
local deep=rgb(91,20,237)
for i=7,10 do
    local paint=letters[i].paint
    if paint then
        paint.Color=ColorSequence.new({
            ColorSequenceKeypoint.new(0,pale),
            ColorSequenceKeypoint.new(.68,accent),
            ColorSequenceKeypoint.new(1,deep),
        })
    end
end
if MOTION then populate() end
for i,bar in ipairs(pool) do
    bar.BackgroundColor3=i%3==1 and pale or accent
end
fill.BackgroundColor3=accent
pulse.BackgroundColor3=pale
slash.BackgroundColor3=pale
edgeGlow.BackgroundColor3=deep

local function dismiss()
    if state.closed or state.exiting then return end
    state.exiting=true
    if state.blur then animate(state.blur,.24,{Size=0}) end
    stopAnimation()
    if MOTION then
        local shutter=surface(gui,"Blackout",0,0,0,0,palette.black,1)
        shutter.Size=UDim2.fromScale(1,1)
        animate(shutter,.32,{BackgroundTransparency=0})
        task.wait(.34)
        if state.closed then return end
        stageRoot.Visible=false
        screen.Visible=false
        animate(shutter,.28,{BackgroundTransparency=1})
        task.wait(.3)
    end
    shutdown()
end
local function logEvent(message)
    if not state.closed and not state.finished then status.Text=message end
end
local function stage(step,message)
    if state.closed or state.finished or step<=state.step then return end
    state.step=step
    state.changed=clock()
    state.slow=false
    logEvent(message)
    if not MOTION then
        pulse.Visible=false
        fill.Size=px((step-1)*150,3)
    end
end
local function heartbeat(dt)
    if state.closed or state.exiting then return end
    local now=clock()
    local elapsed=now-state.started
    local t=elapsed
    if MOTION then adapt(dt) end
    local interval=MOTION and 1/60 or .18
    if now-state.lastTick<interval-.0005 then return end
    state.lastTick=now
    if MOTION and effects.active>0 and t<5.2 then
        drawTrails(t)
    elseif particles.Visible then
        particles.Visible=false
    end
    if not state.lastTitle or state.lastTitle<4.3 then
        local animationTime=MOTION and t or 4.4
        title(animationTime)
        caption.MaxVisibleGraphemes=math.floor(#captionText*clamp((animationTime-2.86)/.6))
        state.lastTitle=animationTime
    end
    if state.finished then return end
    local stamp=math.floor(elapsed*10)
    if stamp~=state.stamp then
        timer.Text=string.format("%.1f s",elapsed)
        state.stamp=stamp
    end
    if MOTION then pulse.Position=px(elapsed%1.3/1.3*602-150,0) end
    if not state.slow and now-state.changed>=Config.slowAfter then
        state.slow=true
        logEvent(state.step==1 and "Waiting for loader" or "Waiting for LuaProt")
    end
end
local function finish(ok,message,seconds)
    if state.closed or state.finished then return end
    state.finished=true
    state.failed=not ok
    detachCallback()
    status.Text=message
    timer.Text=string.format("%.2f s",seconds or clock()-state.started)
    pulse.Visible=false
    if not ok then
        fill.BackgroundColor3=palette.warning
        status.TextColor3=palette.warning
    end
    animate(fill,.38,{Size=px(ok and 452 or 38,3)})
    local remaining=MOTION and math.max(0,3.46-(clock()-state.started)) or 0
    later(remaining+(ok and Config.successHold or Config.errorHold),dismiss)
end
local failures = {
    offline = "Could not download loader",
    compile = "Could not compile loader",
    runtime = "Script stopped unexpectedly",
    timeout = "Authentication timed out",
    silent = "No reply. Check custom mode.",
    client = "Unsupported client",
}

local function fail(reason)
    if state.finished or state.closed then return end
    finish(false,failures[reason] or "Could not start")
end

-- LuaProt custom loader protocol. Numeric 1 and 2 are stage events.
-- Other numeric values are elapsed seconds, including numeric strings.
callback = function(value)
    if state.closed or state.finished then
        return
    end
    if type(value) ~= "number" and type(value) ~= "string" then
        return
    end
    local n = tonumber(value)
    if not n or n ~= n or n < 0 or n == math.huge then
        return
    end
    if value == 1 then
        stage(2,"Checking access")
    elseif value == 2 then
        stage(3,"Connecting to LuaProt")
    else
        finish(true,PREVIEW and "Preview complete" or "Authenticated",n)
    end
end

local function demo()
    if PREVIEW_CASE == "fast" then
        callback(1)
        callback(2)
        callback(.09)
        return
    end
    task.wait(.85)
    if state.closed then
        return
    end
    if PREVIEW_CASE == "offline" or PREVIEW_CASE == "compile" then
        fail(PREVIEW_CASE)
        return
    end
    logEvent("Preview sequence")
    callback(1)
    task.wait(1.24)
    if state.closed then
        return
    end
    callback(2)
    if PREVIEW_CASE == "timeout" then
        task.wait(Config.slowAfter+1.5)
        fail("timeout")
        return
    end
    task.wait(1.35)
    if PREVIEW_CASE == "runtime" then
        fail("runtime")
        return
    end
    callback(3.44)
end

local function timedOut()
    if state.closed or state.finished then
        return
    end
    if state.step == 1 then
        fail("silent")
    else
        fail("timeout")
    end
end

local function launch()
    if type(loadstring) ~= "function" then
        fail("client")
        return
    end
    sharedEnv.LP_CUSTOM_LOADER = callback
    later(Config.timeout,timedOut)
    local downloaded,source = pcall(function()
        return game:HttpGet(Config.url)
    end)
    if state.closed or state.finished then
        return
    end
    if not downloaded or type(source) ~= "string" or source == "" then
        fail("offline")
        return
    end
    logEvent("Loader received")
    local compiled,run = pcall(loadstring,source)
    if not compiled or type(run) ~= "function" then
        fail("compile")
        return
    end
    logEvent("Starting LuaProt")
    local started,err = pcall(run)
    if not started then
        fail("runtime")
        warn("[Better.xyz] "..tostring(err))
    end
end

state.started = clock()
stage(1,PREVIEW and "Preview" or "Starting up")
caption.Text=captionText
heartbeat()
state.motionTick = RunService.RenderStepped:Connect(heartbeat)

if PREVIEW then
    demo()
else
    launch()
end
end


local sin,cos=math.sin,math.cos
-- Afterglow
local function orbit(t, phase, radius, depth, spin)
    local v1, v2, v3, v4, v5, v6, v7, v8, v9, v10, v11, v12, v13, v14, v15, v16, v17, v18, v19, v20, v21, v22, v23, v24, v25, v26, v27, v28, v29, v30, v31, v32, v33, v34
    -- Emitter
    v1 = t * 0.29
    v1 = v1 * spin
    v1 = phase + v1
    v2 = phase * 2.13
    v3 = t * 0.54
    v3 = v2 + v3
    v2 = 340 * radius
    v4 = sin(v3)
    v4 = 46 * v4
    v2 = 495 + v2
    v4 = v2 + v4
    v2 = 137 * depth
    v2 = 172 + v2
    v5 = cos(v1)
    v6 = v4 * v5
    v1 = sin(v1)
    v7 = v2 * v1
    v8 = 96 * v1
    -- Spatial displacement
    v9 = 0.005 * v6
    v10 = 0.008 * v7
    v11 = 0.65 * t
    v10 = v9 + v10
    v11 = v10 + v11
    v10 = 0.007 * v8
    v9 = -0.006 * v6
    v12 = -0.84 * t
    v13 = 2 * depth
    v9 = v10 + v9
    v12 = v9 + v12
    v13 = v12 + v13
    v12 = 0.009 * v7
    v9 = 0.005 * v8
    v10 = 0.4 * t
    v9 = v12 + v9
    v10 = v9 + v10
    v9 = 0.58 * depth
    v9 = 0.42 + v9
    v9 = 5 * v9
    v12 = sin(v11)
    v14 = cos(v13)
    v15 = v12 - v14
    v15 = v9 * v15
    v15 = v6 + v15
    v13 = sin(v13)
    v6 = cos(v10)
    v16 = v13 - v6
    v16 = v9 * v16
    v16 = v7 + v16
    v10 = sin(v10)
    v11 = cos(v11)
    v7 = v10 - v11
    v7 = v9 * v7
    v7 = v8 + v7
    -- Camera pitch, yaw and roll
    v8 = 0.29 * t
    v17 = sin(v8)
    v17 = 0.095 * v17
    v18 = 0.33 * t
    v19 = cos(v18)
    v19 = 0.11 * v19
    v20 = 0.49 * t
    v21 = sin(v20)
    v21 = 0.057 * v21
    v21 = -0.2 + v21
    v22 = cos(v17)
    v23 = v16 * v22
    v17 = sin(v17)
    v24 = v7 * v17
    v24 = v23 - v24
    v23 = v16 * v17
    v25 = v7 * v22
    v25 = v23 + v25
    v23 = cos(v19)
    v26 = v15 * v23
    v19 = sin(v19)
    v27 = v25 * v19
    v27 = v26 - v27
    v26 = v15 * v19
    v28 = v25 * v23
    v28 = v26 + v28
    v26 = cos(v21)
    v29 = v27 * v26
    v21 = sin(v21)
    v30 = v24 * v21
    v30 = v29 - v30
    v29 = v27 * v21
    v31 = v24 * v26
    v31 = v29 + v31
    -- Projection
    v28 = 1560 - v28
    v29 = 1560 / v28
    v32 = v30 * v29
    v33 = v31 * v29
    -- Analytic velocity through the projection
    v3 = cos(v3)
    v3 = v3 * 0.54
    v3 = 46 * v3
    v34 = 0.29 * spin
    v1 = -1 * v1
    v1 = v1 * v34
    v3 = v3 * v5
    v1 = v4 * v1
    v1 = v3 + v1
    v3 = 0.005 * v1
    v34 = v5 * v34
    v2 = v2 * v34
    v5 = 0.008 * v2
    v5 = v3 + v5
    v5 = v5 + 0.65
    v11 = v11 * v5
    v34 = 96 * v34
    v3 = 0.007 * v34
    v4 = -0.006 * v1
    v4 = v3 + v4
    v4 = v4 + -0.84
    v13 = -1 * v13
    v13 = v13 * v4
    v13 = v11 - v13
    v13 = v9 * v13
    v13 = v1 + v13
    v18 = sin(v18)
    v18 = -1 * v18
    v18 = v18 * 0.33
    v18 = 0.11 * v18
    v1 = -1 * v19
    v1 = v1 * v18
    v11 = v13 * v23
    v3 = v15 * v1
    v3 = v11 + v3
    v4 = v14 * v4
    v14 = 0.009 * v2
    v11 = 0.005 * v34
    v11 = v14 + v11
    v11 = v11 + 0.4
    v10 = -1 * v10
    v10 = v10 * v11
    v10 = v4 - v10
    v10 = v9 * v10
    v10 = v2 + v10
    v8 = cos(v8)
    v8 = v8 * 0.29
    v8 = 0.095 * v8
    v2 = v22 * v8
    v4 = v10 * v17
    v14 = v16 * v2
    v14 = v4 + v14
    v11 = v6 * v11
    v12 = -1 * v12
    v5 = v12 * v5
    v5 = v11 - v5
    v5 = v9 * v5
    v5 = v34 + v5
    v34 = -1 * v17
    v8 = v34 * v8
    v34 = v5 * v22
    v9 = v7 * v8
    v9 = v34 + v9
    v9 = v14 + v9
    v18 = v23 * v18
    v14 = v9 * v19
    v34 = v25 * v18
    v34 = v14 + v34
    v34 = v3 - v34
    v20 = cos(v20)
    v20 = v20 * 0.49
    v20 = 0.057 * v20
    v3 = -1 * v21
    v3 = v3 * v20
    v14 = v34 * v26
    v11 = v27 * v3
    v11 = v14 + v11
    v22 = v10 * v22
    v8 = v16 * v8
    v8 = v22 + v8
    v17 = v5 * v17
    v2 = v7 * v2
    v2 = v17 + v2
    v2 = v8 - v2
    v20 = v26 * v20
    v8 = v2 * v21
    v17 = v24 * v20
    v17 = v8 + v17
    v17 = v11 - v17
    v19 = v13 * v19
    v18 = v15 * v18
    v18 = v19 + v18
    v23 = v9 * v23
    v1 = v25 * v1
    v1 = v23 + v1
    v1 = v18 + v1
    v1 = 0 - v1
    v1 = v29 * v1
    v1 = 0 - v1
    v28 = v1 / v28
    v17 = v17 * v29
    v30 = v30 * v28
    v30 = v17 + v30
    v21 = v34 * v21
    v20 = v27 * v20
    v20 = v21 + v20
    v26 = v2 * v26
    v3 = v24 * v3
    v3 = v26 + v3
    v3 = v20 + v3
    v3 = v3 * v29
    v28 = v31 * v28
    v28 = v3 + v28
    return v32, v33, v30, v28, v29
end

assemble(orbit)
