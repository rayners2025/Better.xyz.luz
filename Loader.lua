-- Better.xyz | Loader.lua
-- Select "custom" in LuaProt's notification settings.
-- PREVIEW works as a Studio LocalScript and never calls the network.
-- Preview cases: success, offline, timeout, compile, runtime, fast.
local PREVIEW = false
local PREVIEW_CASE = "success"
local MOTION = true

local Config = {
    url = "https://luaprot.net/api/v3/loaders/get/06685540002824945767",
    timeout = 30,
    slowAfter = 7,
    successHold = 2.25,
    errorHold = 5,
    showElapsed = true,
    panelWidth = 760,
    panelHeight = 518,
    margin = 16,
    maxScale = 1,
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

local width = Config.panelWidth
local height = Config.panelHeight
local center = width/2
local root = layer(gui,"Better",0,0,width,height)
root.AnchorPoint = vec(.5,.5)
root.Position = UDim2.fromScale(.5,.5)
local scale = create("UIScale",root,{Scale = 1})

local function resize()
    local view = gui.AbsoluteSize
    if view.X <= 0 or view.Y <= 0 then
        return
    end
    local pad = Config.margin*2
    local fit = math.min(
        Config.maxScale,
        (view.X-pad)/width,
        (view.Y-pad)/height
    )
    scale.Scale = math.max(.1,fit)
end
connect(gui:GetPropertyChangedSignal("AbsoluteSize"),resize)
resize()

-- Keep the game visible around the panel. All shadows are local to the card.
local shadows = {}
for i=1,4 do
    local pad = 2*i
    local shade = surface(
        root,"Shadow", -pad, 6-pad,
        width+pad*2,height+pad*2,
        palette.black,1,18+pad
    )
    table.insert(shadows,shade)
end

local card = group(root,"Card",0,10,width,height)
card.BackgroundTransparency = 0
card.BackgroundColor3 = palette.ink
card.GroupTransparency = 1
round(card,10)
local outline = create("UIStroke",card,{
    Thickness = 1,
    Color = white,
    Transparency = .68,
})
gradient(outline,65,{
    {0,palette.frost},
    {.46,palette.edge},
    {1,palette.lavender},
})

-- Terminal chrome and a separate, clipped code field.
local header = surface(card,"Terminal",0,0,width,48,rgb(17,10,27))
local function mono(parent,name,x,y,w,h,size,color,str,align)
    local line = label(parent,name,x,y,w,h,size,Enum.Font.Code,color,
        align or Enum.TextXAlignment.Left)
    line.Text = str
    return line
end
mono(header,"Prompt",24,0,40,48,23,palette.lavender,">_")
mono(header,"Path",68,0,380,48,18,palette.type,"better.xyz  /  loader.lua")
local mode = mono(header,"Mode",width-220,0,194,48,16,palette.lavender,
    PREVIEW and "[ PREVIEW ]" or "[ STARTING ]",Enum.TextXAlignment.Right)
surface(header,"Rule",0,47,width,1,rgb(79,39,127))

local hero = surface(card,"Display",0,48,width,268,white)
hero.ClipsDescendants = true
gradient(hero,0,{
    {0,rgb(8,4,14)},
    {.26,rgb(18,6,35)},
    {.5,rgb(43,13,78)},
    {.74,rgb(18,6,35)},
    {1,rgb(8,4,14)},
})
local vignette = surface(hero,"Vignette",0,0,width,268,palette.black)
fadeEdges(vignette,90,{
    {0,.16},
    {.4,.99},
    {.74,.55},
    {1,.06},
})

-- Use a private deterministic generator so decorative symbols never
-- change the random state used by a game or the loaded Lua.
local seed = 347
local function randomInt(n)
    seed = (seed*48271)%2147483647
    return math.floor(seed/2147483647*n)
end
local alphabet = "0123456789ABCDEF"
local function symbol()
    local index = randomInt(#alphabet)+1
    return alphabet:sub(index,index)
end
local streams = {}
local function streamAt(x,opacity)
    local count = 5+randomInt(8)
    local data = {}
    for i=1,count do
        data[i] = symbol()
    end
    local h = count*16
    local column = layer(hero,"Hex",x,0,15,h+18)
    local trail = mono(column,"Trail",0,0,15,h,15,
        rgb(163,72,255),table.concat(data,"\n"),Enum.TextXAlignment.Center)
    trail.TextTransparency = opacity
    fadeEdges(trail,90,{{0,1},{1,0}})
    local head = mono(column,"Head",0,h,15,18,16,
        palette.lavender,symbol(),Enum.TextXAlignment.Center)
    head.TextTransparency = opacity*.74
    local item = {
        object = column,
        x = x,
        head = head,
        length = h+18,
        offset = randomInt(268+h),
        speed = 24+randomInt(54),
    }
    column.Position = px(x,item.offset-item.length)
    table.insert(streams,item)
end
for i=0,10 do
    local alpha = .22+randomInt(38)/100+i*.021
    streamAt(9+i*19,alpha)
    streamAt(width-24-i*19,alpha)
end

-- Thin CRT lines sit behind the white mark so its edges stay clear.
for y=0,267,4 do
    surface(hero,"Scanline",0,y,width,1,palette.black,.76)
end
local beam = surface(hero,"Scan",0,0,width,2,rgb(163,81,255),.63)
fadeEdges(beam,0,{{0,1},{.29,.12},{.5,.62},{.71,.12},{1,1}})
local function bracket(x,y,dirX,dirY)
    local dx = dirX<0 and -16 or 0
    local dy = dirY<0 and -16 or 0
    surface(hero,"Horizontal",x+dx,y,17,1,palette.lavender,.28)
    surface(hero,"Vertical",x,y+dy,1,17,palette.lavender,.28)
end
for _,side in ipairs({-1,1}) do
    bracket(center+side*155,19,-side,1)
    bracket(center+side*155,184,-side,-1)
end

local console = surface(card,"Console",0,316,width,126,rgb(8,5,13))
surface(console,"Separator",0,0,width,1,rgb(62,34,92))
local history = {}
local rows = {}
for i=1,4 do
    local y = 10+(i-1)*26
    local stamp = mono(console,"Stamp",23,y,114,26,16,palette.quiet,"")
    local prompt = mono(console,"Prompt",137,y,28,26,19,palette.lavender,"")
    local message = mono(console,"Entry",165,y,width-190,26,18,palette.type,"")
    rows[i] = {stamp=stamp,prompt=prompt,message=message}
end
local function logEvent(message,tint)
    table.insert(history,{
        time = string.format("[%.3fs]",clock()-state.started),
        message = message,
        color = tint or palette.type,
    })
    if #history>4 then
        table.remove(history,1)
    end
    for i,event in ipairs(history) do
        local row = rows[i]
        row.stamp.Text = event.time
        row.prompt.Text = ">"
        row.message.Text = event.message
        row.message.TextColor3 = event.color
        row.message.TextTransparency = i==#history and 0 or .32
    end
end
local lastStream = -1
local lastChange = -1
local function updateTerminal(t)
    if t-lastStream < 1/24 then return end
    lastStream = t
    local swap = t-lastChange>.18
    if swap then lastChange=t end
    for _,item in ipairs(streams) do
        local y = (item.offset+t*item.speed)%(268+item.length)-item.length
        item.object.Position = px(item.x,math.floor(y))
        if swap then item.head.Text = symbol() end
    end
    beam.Position = px(0,math.floor((t*79)%268))
    if #history>0 then
        rows[#history].prompt.Text = t%1<.55 and ">" or "_"
    end
end


local bodyPath = {
    {"M",401,246},
    {"L",799,246},
    {"C",848,246,889,274,888,317},
    {"C",888,354,855,388,811,399},
    {"C",853,405,882,431,880,470},
    {"C",877,528,820,573,725,573},
    {"L",353,573},
    {"L",489,492},
    {"L",729,492},
    {"C",747,492,765,482,765,467},
    {"C",765,453,751,445,735,445},
    {"L",578,445},
    {"L",709,362},
    {"L",745,362},
    {"C",757,362,767,353,767,342},
    {"C",767,330,757,322,745,322},
    {"L",481,322},
    {"L",401,246},
}

local bladePath = {
    {"M",291,555},
    {"L",295,547},
    {"L",473,366},
    {"C",476,363,479,362,484,362},
    {"L",635,362},
    {"L",545,417},
    {"L",291,555},
}

local markWidth = 258
local markHeight = 141
local function cubic(a,b,c,d,t)
    local u = 1-t
    return u*u*u*a + 3*u*u*t*b + 3*u*t*t*c + t*t*t*d
end

local function flatten(path)
    local points = {}
    local function vertex(x,y)
        table.insert(points,{
            x = (x-291)*markWidth/597,
            y = (y-246)*markHeight/327,
        })
    end
    local x,y
    for _,p in ipairs(path) do
        if p[1] == "C" then
            for i=1,20 do
                local t = i/20
                vertex(
                    cubic(x,p[2],p[4],p[6],t),
                    cubic(y,p[3],p[5],p[7],t)
                )
            end
            x,y = p[6],p[7]
        else
            x,y = p[2],p[3]
            vertex(x,y)
        end
    end
    return points
end

-- Scan the curves once. Motion only changes their parent groups.
-- Half-open edges avoid counting a vertex twice at a corner.
local function intersections(points, y)
    local hits = {}
    for i=2,#points do
        local a = points[i-1]
        local b = points[i]
        local up = a.y <= y and b.y > y
        local down = b.y <= y and a.y > y
        if up or down then
            local t = (y-a.y)/(b.y-a.y)
            table.insert(hits, a.x+(b.x-a.x)*t)
        end
    end
    table.sort(hits)
    return hits
end

-- Four subpixel samples retain the sharp ends of both diagonals.
local function sampleRow(points,row)
    local coverage = {}
    for sample=1,4 do
        local hits = intersections(points,row+(sample-.5)/4)
        for k=1,#hits-1,2 do
            local left = hits[k]
            local right = hits[k+1]
            local first = math.max(0,math.floor(left))
            local last = math.min(markWidth-1,math.ceil(right)-1)
            for x=first,last do
                local span = math.min(x+1,right)-math.max(x,left)
                coverage[x] = (coverage[x] or 0)+span*.25
            end
        end
    end
    return coverage
end

-- Merge neighbouring pixels into horizontal runs. Solid interiors need
-- only one Frame per span, with short translucent runs along the edges.
local function rasterize(holder,path)
    local points = flatten(path)
    for y=0,markHeight-1 do
        local samples = sampleRow(points,y)
        local start = 0
        local previous = 0
        for x=0,markWidth do
            local value = math.floor((samples[x] or 0)*8+.5)
            if value ~= previous then
                if previous > 0 then
                    surface(
                        holder,"Ink",start,y,x-start,1,
                        white,1-previous/8
                    )
                end
                start = x
                previous = value
            end
        end
    end
end

local markX = center-markWidth/2
local markY = 79
local mark = group(card,"Monogram",markX,markY,markWidth,markHeight)
local bowl = layer(mark,"Body",0,0,markWidth,markHeight)
local blade = layer(mark,"Blade",0,0,markWidth,markHeight)
rasterize(bowl,bodyPath)
rasterize(blade,bladePath)
local polish = gradient(mark,24,{
    {0,rgb(229,221,255)},
    {.32,rgb(243,240,255)},
    {.5,white},
    {.7,rgb(233,225,255)},
    {1,rgb(206,186,255)},
})

local word = label(
    card,"Wordmark",0,237,width,62,43,
    Enum.Font.GothamBlack,white
)
word.RichText = true
word.Text = '<i>Better<font color="#BC80FF">.xyz</font></i>'

-- Status strip. The track sweeps while the result is unknown.
-- It only fills completely on a real completion message.
local footer = surface(
    card,"Status",0,442,width,height-442,palette.footer
)
local rule = surface(footer,"Divider",0,0,width,1,palette.edge,.48)
fadeEdges(rule,0,{
    {0,.8},
    {.24,0},
    {.76,0},
    {1,.8},
})

local indicator = layer(footer,"Signal",23,19,20,20)
local bars = {}
for i=1,3 do
    local bar = surface(
        indicator,"Slash",4+(i-1)*6,10,3,13,
        palette.lavender,0,1
    )
    bar.AnchorPoint = vec(.5,.5)
    bar.Rotation = 19
    bars[i] = bar
end

local status = label(
    footer,"Message",57,16,width-210,26,19,
    Enum.Font.Code,palette.type,
    Enum.TextXAlignment.Left
)
local timer = label(
    footer,"Time",width-116,16,92,26,18,
    Enum.Font.Code,palette.quiet,
    Enum.TextXAlignment.Right
)

local railWidth = width-48
local rail = surface(
    footer,"Track",24,53,railWidth,4,palette.track,0,2
)
rail.ClipsDescendants = true
local streak = surface(
    rail,"Sweep",-126,0,126,4,white,0,2
)
gradient(streak,0,{
    {0,palette.track},
    {.45,palette.ultraviolet},
    {.65,palette.lavender},
    {.74,palette.frost},
    {1,palette.track},
})

local fill = surface(
    rail,"Confirmed",0,0,0,4,white,0,2
)
gradient(fill,0,{
    {0,palette.ultraviolet},
    {.68,palette.lavender},
    {1,palette.frost},
})

-- Tap the status strip to inspect the current step without exposing
-- tokens, downloaded source, or raw error messages.
local detail = {
    open = false,
    times = {},
    rows = {},
    reason = nil,
}

local guidance = {
    offline = "Check your connection and try again.",
    compile = "Check the loader URL and returned Lua.",
    runtime = "Check the client output for the script error.",
    timeout = "LuaProt did not finish in time.",
    silent = "Set LuaProt notifications to custom.",
    client = "Use preview mode to test the interface.",
}

local panel = surface(
    card,"Details",0,48,width,268,palette.ink
)
panel.Visible = false
local title = label(
    panel,"Header",32,20,width-64,30,22,
    Enum.Font.GothamBold,palette.type,
    Enum.TextXAlignment.Left
)
title.Text = "Better.xyz    /    Event timings"
local hint = label(
    panel,"Hint",32,212,width-64,30,18,
    Enum.Font.GothamMedium,palette.quiet,
    Enum.TextXAlignment.Left
)
local names = {
    "Loader",
    "Access check",
    "LuaProt connection",
}
for index,name in ipairs(names) do
    local y = 67+(index-1)*44
    local line = layer(panel,name,24,y,width-48,28)
    local text = label(
        line,"Step",8,0,250,28,19,
        Enum.Font.GothamMedium,palette.type,
        Enum.TextXAlignment.Left
    )
    text.Text = name
    local stamp = label(
        line,"Result",width-210,0,154,28,18,
        Enum.Font.Code,palette.quiet,
        Enum.TextXAlignment.Right
    )
    detail.rows[index] = stamp
end

local function refreshDetails()
    if not detail.open then
        return
    end
    for index,row in ipairs(detail.rows) do
        local time = detail.times[index]
        if index == state.step and detail.reason then
            row.Text = "Stopped"
            row.TextColor3 = palette.warning
        elseif time then
            row.Text = string.format("%.2f s",time)
            row.TextColor3 = palette.lavender
        elseif index == state.step and not state.finished then
            row.Text = "In progress"
            row.TextColor3 = white
        elseif index < state.step or state.finished then
            row.Text = "No event"
            row.TextColor3 = palette.quiet
        else
            row.Text = "Waiting"
            row.TextColor3 = palette.quiet
        end
    end
    hint.Text = guidance[detail.reason] or "Tap the status below to return."
end

local toggle = create("TextButton",footer,{
    Name = "ToggleDetails",
    Size = UDim2.fromScale(1,1),
    BackgroundTransparency = 1,
    AutoButtonColor = false,
    Text = "",
    Selectable = true,
})
local arrow = layer(toggle,"Chevron",width-36,28,12,6)
for i=1,2 do
    local arm = surface(
        arrow,"Arm",i==1 and 0 or 5,2,8,2,
        palette.quiet,0,1
    )
    arm.Rotation = i==1 and -40 or 40
end
timer.Position = px(width-141,16)
connect(toggle.Activated,function()
    if state.closed or state.exiting then
        return
    end
    detail.open = not detail.open
    panel.Visible = detail.open
    animate(arrow,.16,{
        Rotation = detail.open and 180 or 0,
    })
    refreshDetails()
end)

local function recordStep()
    if state.step > 0 and state.changed then
        detail.times[state.step] = clock()-state.changed
    end
end

local function enter()
    if MOTION then
        bowl.Position = px(28,-4)
        blade.Position = px(-40,23)
        word.TextTransparency = 1
        mark.GroupTransparency = 1
        polish.Offset = vec(-1,0)
    end
    for i,shade in ipairs(shadows) do
        animate(shade,.3,{
            BackgroundTransparency = .86+i*.025,
        })
    end
    animate(card,.32,{
        Position = px(0,0),
        GroupTransparency = 0,
    })
    animate(bowl,.48,{
        Position = px(0,0),
    })
    animate(blade,.56,{
        Position = px(0,0),
    })
    animate(mark,.28,{
        GroupTransparency = 0,
    })
    animate(word,.52,{
        TextTransparency = 0,
    })
    animate(polish,.85,{
        Offset = vec(0,0),
    })
end

local function dismiss()
    if state.closed or state.exiting then
        return
    end
    if detail.open and not state.extended then
        state.extended = true
        later(5,dismiss)
        return
    end
    state.exiting = true
    for _,shade in ipairs(shadows) do
        animate(shade,.2,{
            BackgroundTransparency = 1,
        })
    end
    animate(card,.24,{
        Position = px(0,-8),
        GroupTransparency = 1,
    })
    if MOTION then
        task.wait(.26)
    end
    shutdown()
end

local function settleIcon(ok)
    local function stroke(i,x,y,length,angle)
        animate(bars[i],.25,{
            Position = px(x,y),
            Size = px(3,length),
            Rotation = angle,
            BackgroundTransparency = 0,
            BackgroundColor3 = ok and palette.lavender or palette.warning,
        })
    end
    if ok then
        stroke(1,5.5,12,9,-45)
        stroke(2,13,10,15,43)
    else
        stroke(1,10,10,17,-45)
        stroke(2,10,10,17,45)
    end
    animate(bars[3],.12,{
        BackgroundTransparency = 1,
        Size = px(1,1),
    })
end

local function setTimer(seconds)
    if not Config.showElapsed then
        return
    end
    local formatted = string.format("%.2f s",seconds)
    if formatted ~= state.lastTimeText then
        timer.Text = formatted
        state.lastTimeText = formatted
    end
end

local function stage(step,message)
    if state.closed or state.finished or step <= state.step then
        return
    end
    recordStep()
    state.step = step
    logEvent(message)
    if not PREVIEW then
        mode.Text = ({"[ STARTING ]","[ AUTH ]","[ CONNECTING ]"})[step]
    end
    refreshDetails()
    state.slow = false
    state.changed = clock()
    status.Text = message
    if not MOTION then
        streak.Visible = false
        fill.Size = px(railWidth*(step-1)/3,4)
    end
end

local function finish(ok,message,seconds)
    if state.closed or state.finished then
        return
    end
    recordStep()
    state.finished = true
    logEvent(message,ok and palette.lavender or palette.warning)
    mode.Text = ok and "[ READY ]" or "[ ERROR ]"
    mode.TextColor3 = ok and palette.lavender or palette.warning
    refreshDetails()
    stopAnimation()
    detachCallback()
    settleIcon(ok)
    streak.Visible = false
    status.Text = message
    if ok then
        setTimer(seconds)
        timer.TextColor3 = palette.lavender
        animate(fill,.38,{
            Size = px(railWidth,4),
        })
        animate(polish,.64,{
            Offset = vec(.85,0),
        })
        later(Config.successHold,dismiss)
    else
        timer.Text = "Error"
        timer.TextColor3 = palette.warning
        fill.Visible = false
        animate(rail,.24,{
            BackgroundColor3 = rgb(105,54,69),
        })
        later(Config.errorHold,dismiss)
    end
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
    detail.reason = reason
    finish(false,failures[reason] or "Could not start")
end

local function heartbeat()
    if state.closed or state.finished then
        return
    end
    local now = clock()
    local elapsed = now-state.started
    local interval = MOTION and 1/45 or .2
    if elapsed-state.lastTick < interval then
        return
    end
    state.lastTick = elapsed
    setTimer(elapsed)
    if not state.slow and now-state.changed >= Config.slowAfter then
        state.slow = true
        logEvent("Still waiting for a response",palette.lavender)
        if state.step == 1 then
            status.Text = "Waiting for loader"
        else
            status.Text = "Waiting for LuaProt"
        end
    end
    if not MOTION then
        return
    end
    updateTerminal(elapsed)
    local phase = (elapsed/1.42)%1
    local position = (railWidth+126)*phase-126
    streak.Position = px(math.floor(position+.5),0)
    for i,bar in ipairs(bars) do
        local wave = (.5+.5*math.cos(elapsed*5.5-(i-1)*1.22))^2
        bar.Size = px(3,9+6*wave)
        bar.BackgroundTransparency = .52*(1-wave)
    end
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
    logEvent("Simulating LuaProt",palette.lavender)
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
enter()
heartbeat()
state.motionTick = RunService.RenderStepped:Connect(heartbeat)

if PREVIEW then
    demo()
else
    launch()
end



