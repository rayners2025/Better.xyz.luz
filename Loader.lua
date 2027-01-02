-- better.xyz / ECLIPSE
-- Select "custom" in LuaProt's notification settings.
-- PREVIEW works as a Studio LocalScript and never calls the network.
-- Preview cases: success, fast, offline, compile, runtime, timeout.
local PREVIEW = false
local PREVIEW_CASE = "success"
local MOTION = true

local Config = {
    url = "https://luaprot.net/api/v3/loaders/get/06685540002824945767",
    blur = 0,          -- try 8 for soft focus; costs GPU
    backgroundTransparency = .035,
    timeout = 30,
    slowAfter = 7,
    introLength = 2.6,
    loaderDelay = 1.8, -- hold compile/run until the logo has assembled
    successHold = 1.3,
    errorHold = 5,
    displayOrder = 1000,
    quality = "auto", -- "auto", "high" or "low"
}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local player = assert(Players.LocalPlayer, "Better.xyz needs a client")
local parent = player:WaitForChild("PlayerGui")
local env = (getgenv and getgenv()) or _G
local slot, guiName = "BetterXYZ_OrbitCleanup", "BetterXYZ_Loading"

if type(env[slot]) == "function" then env[slot]() end
local stale = parent:FindFirstChild(guiName)
if stale then stale:Destroy() end

local rgb, px, clock = Color3.fromRGB, UDim2.fromOffset, os.clock
local LOW = Config.quality == "low"
    or (Config.quality == "auto" and Input.TouchEnabled and not Input.MouseEnabled)
if LOW then Config.blur = 0 end

local C = {
    night = rgb(7,3,16), violet = rgb(165,85,255), deep = rgb(106,38,213),
    lilac = rgb(214,180,255), white = rgb(255,255,255), quiet = rgb(158,142,190),
    cyan = rgb(80,230,255), magenta = rgb(255,60,185), warn = rgb(255,105,128),
    track = rgb(52,32,84),
}


local state = {
    started = clock(), step = 0, closed = false, finished = false,
    building = true, connections = {}, previous = env.LP_CUSTOM_LOADER,
}
local callback, shutdown

local function connect(signal, fn)
    table.insert(state.connections, signal:Connect(fn))
end
local function detach()
    if env.LP_CUSTOM_LOADER == callback then env.LP_CUSTOM_LOADER = state.previous end
end
local function create(kind, holder, props)
    local item = Instance.new(kind)
    for k, v in pairs(props) do item[k] = v end
    item.Parent = holder
    return item
end

local gui = create("ScreenGui", parent, {
    Name = guiName, ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = Config.displayOrder, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

local function cleanup()
    if state.closed then return end
    state.closed = true
    detach()
    for _, link in ipairs(state.connections) do link:Disconnect() end
    if state.blur then state.blur:Destroy() end
    if env[slot] == shutdown then env[slot] = nil end
end
shutdown = function()
    cleanup()
    gui:Destroy()
end
env[slot] = shutdown
connect(gui.Destroying, cleanup)

----------------------------------------------------------------- scene
-- building yields after a few ms so no single frame carries the whole cost
local sliceStart = clock()
local function breathe()
    if state.building and clock() - sliceStart > .004 then
        task.wait()
        sliceStart = clock()
    end
end

local function frame(holder, x, y, w, h, color, alpha, z)
    breathe()
    return create("Frame", holder, {
        Position = px(x, y), Size = px(w, h), BorderSizePixel = 0,
        BackgroundColor3 = color, BackgroundTransparency = alpha or 0, ZIndex = z or 1,
    })
end
local function fade(item, rotation, points)
    local keys = {}
    for _, p in ipairs(points) do
        keys[#keys + 1] = NumberSequenceKeypoint.new(p[1], p[2])
    end
    create("UIGradient", item, {Rotation = rotation, Transparency = NumberSequence.new(keys)})
end
local edges = {{0,1},{.5,0},{1,1}}

local backdrop = frame(gui, 0, 0, 0, 0, C.night, 1)
backdrop.Size = UDim2.fromScale(1, 1)
local stage = frame(gui, 0, 0, 1440, 810, C.night, 1, 2)
stage.AnchorPoint = Vector2.new(.5, .5)
stage.Position = UDim2.fromScale(.5, .5)
local scale = create("UIScale", stage, {})
stage.Visible = false

if Config.blur > 0 then
    pcall(function()
        state.blur = create("BlurEffect", game:GetService("Lighting"), {Size = 0})
    end)
end

local aura = frame(stage, 0, 130, 1440, 520, C.deep, 1)
fade(aura, 90, edges)
aura.Parent=backdrop
aura.Size=UDim2.fromScale(1,.82)
aura.Position=UDim2.fromScale(0,.02)
local beam = frame(stage, 720, 405, 0, 3, C.lilac, 0, 5)
beam.AnchorPoint = Vector2.new(.5, .5)
fade(beam, 0, edges)
local flash = frame(gui, 0, 0, 0, 0, C.lilac, 1, 10)
flash.Size = UDim2.fromScale(1, 1)

local ring = frame(stage, 720, 285, 0, 0, C.night, 1, 3)
ring.AnchorPoint = Vector2.new(.5, .5)
create("UICorner", ring, {CornerRadius = UDim.new(.5, 0)})
local stroke = create("UIStroke", ring, {Color = C.lilac, Thickness = 3, Transparency = 1})

----------------------------------------------------------------- logo mark
local paths = {
    "M 401 246 L 799 246 C 848 246 889 274 888 317 C 888 354 855 388 811 399 C 853 405 882 431 880 470 C 877 528 820 573 725 573 L 353 573 L 489 492 L 729 492 C 747 492 765 482 765 467 C 765 453 751 445 735 445 L 578 445 L 709 362 L 745 362 C 757 362 767 353 767 342 C 767 330 757 322 745 322 L 481 322 L 401 246",
    "M 291 555 L 295 547 L 473 366 C 476 363 479 362 484 362 L 635 362 L 545 417 L 291 555",
}

local function flatten(path, map)
    local polys, poly = {}, nil
    local x, y = 0, 0
    local function point(a, b)
        x, y = a, b
        local mx, my = map(a, b)
        poly[#poly + 1] = {mx, my}
    end
    for cmd, body in path:gmatch("(%a)([^%a]*)") do
        local n = {}
        for v in body:gmatch("%S+") do n[#n + 1] = tonumber(v) end
        if cmd == "M" then
            poly = {}
            polys[#polys + 1] = poly
            point(n[1], n[2])
        elseif cmd == "L" then
            point(n[1], n[2])
        elseif cmd == "Q" or cmd == "C" then
            local x0, y0 = x, y
            for i = 1, 14 do
                local t = i / 14
                local u = 1 - t
                if cmd == "Q" then
                    point(u*u*x0 + 2*u*t*n[1] + t*t*n[3],
                          u*u*y0 + 2*u*t*n[2] + t*t*n[4])
                else
                    point(u^3*x0 + 3*u*u*t*n[1] + 3*u*t*t*n[3] + t^3*n[5],
                          u^3*y0 + 3*u*u*t*n[2] + 3*u*t*t*n[4] + t^3*n[6])
                end
            end
        end
    end
    return polys
end

-- even-odd scanline fill: calls emit(x, y, width) for every span
local function scan(polys, height, step, emit)
    for row = 0, math.ceil(height / step) - 1 do
        local yy, hits = row * step + step / 2, {}
        for _, poly in ipairs(polys) do
            local a = poly[#poly]
            for _, b in ipairs(poly) do
                if (a[2] <= yy and b[2] > yy) or (b[2] <= yy and a[2] > yy) then
                    hits[#hits + 1] = a[1] + (yy - a[2]) / (b[2] - a[2]) * (b[1] - a[1])
                end
                a = b
            end
        end
        table.sort(hits)
        for i = 1, #hits - 1, 2 do
            emit(hits[i], row * step, hits[i + 1] - hits[i], row)
        end
    end
end

local rng = Random.new(1037)
local slices, ROW = {}, LOW and 5 or 4
for index, path in ipairs(paths) do
    local polys = flatten(path, function(a, b) return (a - 291) * .6, (b - 246) * .6 end)
    scan(polys, 197, ROW, function(hx, hy, w, row)
        local x, y = 541 + hx, 187 + hy
        local color = C.white:Lerp(C.violet, math.clamp(hy / 197, 0, 1))
        local item = frame(stage, x, y, w, ROW + .6, color, 1, 4)
        slices[#slices + 1] = {
            item = item, x = x, y = y, color = color,
            side = (row + index) % 2 == 0 and 1 or -1,
            delay = .3 + row * .007 + rng:NextNumber(0, .12),
            reach = rng:NextNumber(380, 780),
        }
    end)
end

----------------------------------------------------------------- wordmark
local glyphs = {
    b = "M0 0 L39 0 L39 43 Q52 31 72 31 C105 31 126 55 126 88 C126 123 103 146 73 146 Q50 146 36 131 L36 143 L0 143 Z M38 89 C38 122 87 122 87 89 C87 55 38 55 38 89 Z",
    e = "M120 97 L39 97 Q42 117 66 117 Q82 117 94 105 L116 125 Q98 146 63 146 C23 146 0 122 0 89 C0 56 26 31 62 31 Q125 31 120 97 Z M39 76 L84 76 Q80 59 62 59 Q44 59 39 76 Z",
    t = "M17 5 L56 5 L56 34 L87 34 L87 64 L56 64 L56 98 Q56 117 78 111 L86 109 L86 140 Q74 146 58 146 Q17 146 17 106 L17 64 L0 64 L0 34 L17 34 Z",
    r = "M0 34 L38 34 L38 51 Q51 29 81 32 L81 70 Q39 67 39 99 L39 143 L0 143 Z",
    ["."] = "M0 124 C0 95 43 95 43 124 C43 153 0 153 0 124 Z",
    x = "M0 34 L46 34 L66 63 L87 34 L131 34 L89 87 L132 143 L86 143 L65 112 L42 143 L0 143 L42 87 Z",
    y = "M0 34 L43 34 L68 98 L93 34 L134 34 L84 151 Q70 189 29 187 L6 183 L14 151 Q40 160 47 142 Z",
    z = "M4 34 L112 34 L112 59 L57 112 L113 112 L113 143 L0 143 L0 118 L55 65 L4 65 Z",
}
local xs = {162,295,422,515,607,737,812,862,1000,1140}
local K = .78

local function build(polys, x, step, top, bottom)
    local group = {holder = frame(stage, x, 425, 1, 1, C.night, 1, 6), items = {}, alpha = 0}
    group.holder.Visible = false
    local open = {}
    scan(polys, 190 * K, step, function(hx, hy, w)
        local color = top:Lerp(bottom, math.clamp(math.floor(hy / 24) * 24 / (146 * K), 0, 1))
        local left, width = math.floor(hx + .5), math.floor(w + .5)
        local key = left .. ":" .. width .. ":" .. math.floor(hy / 24)
        local run = open[key]
        if run and hy - run.bottom < .5 then
            run.bottom = hy + step
            run.item.Size = px(width, run.bottom - run.top + .6)
        else
            local item = frame(group.holder, left, hy, width, step + .6, color, 1)
            open[key] = {item = item, top = hy, bottom = hy + step}
            group.items[#group.items + 1] = item
        end
    end)
    return group
end
local function setAlpha(group, a)
    if group.alpha == a then return end
    group.alpha = a
    group.holder.Visible = a > 0
    for _, item in ipairs(group.items) do item.BackgroundTransparency = 1 - a end
end

local letters = {}
for i = 1, 10 do
    local polys = flatten(glyphs[("better.xyz"):sub(i, i)], function(a, b)
        return (a + (143 - b) * .207) * K, b * K
    end)
    local x = 720 + (xs[i] - 722) * K
    local accent = i > 6
    letters[i] = {
        x = x, delay = 1.05 + i * .065,
        main = build(polys, x, LOW and 5 or 4, accent and C.lilac or C.white, accent and C.deep or C.lilac),
    }
    letters[i].main.holder.ZIndex = 7
end

----------------------------------------------------------------- HUD
local font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
local function text(holder, x, y, w, h, size, color, value)
    return create("TextLabel", holder, {
        Position = px(x, y), Size = px(w, h), BackgroundTransparency = 1,
        FontFace = font, TextSize = size, TextColor3 = color, Text = value,
        TextTransparency = 1, ZIndex = 6,
    })
end

local segments = {}
for i = 1, 3 do
    local x = 492 + (i - 1) * 154
    local rail = frame(stage, x, 614, 148, 4, C.track, 1)
    segments[i] = {rail = rail, fill = frame(rail, 0, 0, 0, 4, C.violet), value = 0}
end
local status = text(stage, 270, 634, 900, 44, 24, C.lilac, "")
local timer = text(stage, 1100, 44, 270, 36, 20, C.quiet, "0.0 s")
local tag = text(stage, 70, 44, 300, 36, 20, C.quiet, PREVIEW and "BETTER  /  XYZ  (preview)" or "BETTER  /  XYZ")
tag.TextXAlignment = Enum.TextXAlignment.Left
timer.TextXAlignment = Enum.TextXAlignment.Right

local function fit()
    local size = gui.AbsoluteSize
    if size.X <= 0 or size.Y <= 0 then return end
    local ratio = math.min(size.X / 1440, size.Y / 810)
    scale.Scale = ratio
    local boost = math.clamp(.75 / ratio, 1, 1.7)
    status.TextSize, timer.TextSize, tag.TextSize = 24 * boost, 20 * boost, 20 * boost
end
connect(gui:GetPropertyChangedSignal("AbsoluteSize"), fit)
fit()

----------------------------------------------------------------- animation
local function clamp(v) return math.clamp(v, 0, 1) end
local function out(v) return 1 - (1 - clamp(v))^4 end
local function back(v)
    v = clamp(v) - 1
    return 1 + 2.7 * v^3 + 1.7 * v^2
end

local IMPACT = 1.15
-- Violet eclipse
local tau = 2 * math.pi
local center = Vector2.new(.5,.5)
local function spark(x,y,w,h,color,z)
    local f = frame(stage,x,y,w,h,color,1,z)
    f.AnchorPoint = center
    return f
end
local function halo(d,color,weight)
    local f = spark(720,285,d,d,C.night,2)
    create("UICorner",f,{CornerRadius=UDim.new(.5,0)})
    return {f,create("UIStroke",f,{Color=color,Thickness=weight,Transparency=1})}
end
local circles = {halo(296,C.violet,2),halo(338,C.lilac,1),halo(370,C.violet,1)}
local stars, comets, ticks, bars = {}, {}, {}, {}
for i=1,LOW and 20 or 74 do
    local r = rng:NextNumber(1.5,5)
    local p = spark(0,0,r,r,i%3==0 and C.white or C.lilac,2)
    p.Rotation = 45
    stars[i]={p,rng:NextNumber(0,1440),rng:NextNumber(0,810),r}
end
for i=1,LOW and 2 or 4 do
    local trail={}
    for j=1,LOW and 4 or 12 do
        local f=spark(0,0,10-j*.65,10-j*.65,j==1 and C.white or C.violet,3)
        create("UICorner",f,{CornerRadius=UDim.new(.5,0)})
        trail[j]=f
    end
    comets[i]=trail
end
for i=1,LOW and 24 or 60 do
    ticks[i]=spark(0,0,i%5==0 and 12 or 4,2,C.lilac,3)
end
for i=1,21 do
    bars[i]=spark(720+(i-11)*9,731,4,4,C.violet,4)
end
local streak=spark(720,585,210,5,C.white,6)
fade(streak,0,edges)
local bloom=spark(720,285,1330,86,C.violet,2)
fade(bloom,0,edges)
local title=text(stage,360,42,720,40,18,C.lilac,"E  C  L  I  P  S  E")
local lastFX=-1
local function eclipse(t,show,burst,leave)
    if LOW and leave==0 and t-lastFX<1/30 then return end
    lastFX=t
    local rise=out((t-.12)/1.1)
    local kick=MOTION and burst>=0 and math.exp(-burst*4) or 0
    local alpha=show*rise
    title.TextTransparency=1-alpha*.85
    title.Position=px(360,42-24*(1-rise))
    bloom.Size=px(1330*rise,2+90*kick)
    bloom.BackgroundTransparency=1-alpha*(.14+.25*kick)
    local scanTime=((t-1.5)%2.5)/2.5
    streak.Position=px(320+800*scanTime,585)
    streak.BackgroundTransparency=1-alpha*out((t-1.5)/.5)*math.sin(math.pi*scanTime)^2
    for i,p in ipairs(stars) do
        local x=p[2]+16*math.sin(t*.55+i)
        local y=(p[3]-t*p[4]*6)%810
        local stretch=1+.2*kick+leave*.5
        p[1].Position=px(720+(x-720)*stretch,285+(y-285)*stretch)
        local dim=clamp((math.abs(x-720)-390)/190)
        p[1].BackgroundTransparency=1-alpha*(.25+.75*dim)*(.42+.36*math.sin(i+t*p[4]*.6))
    end
    for i,c in ipairs(circles) do
        local d=({296,338,370})[i]*(rise+.035*math.sin(t*1.7+i)+kick*.18+leave*.4)
        d=math.max(1,d)
        c[1].Size=px(d,d)
        c[2].Transparency=1-alpha*(.11+.16/i+.28*kick)
    end
    for i,f in ipairs(ticks) do
        local a=i*tau/#ticks+t*.13
        local r=(196+5*math.sin(4*a-t*2)+kick*70)*rise
        f.Position=px(720+r*math.cos(a),285+r*math.sin(a))
        f.Rotation=math.deg(a)
        f.BackgroundTransparency=1-alpha*(.32+.25*math.cos(a*3-t*3))
    end
    for i,trail in ipairs(comets) do
        local dir=i%2==1 and 1 or -1
        for j,f in ipairs(trail) do
            local a=i*2.4+dir*(t*(.72+i*.16)-j*.039)
            local r=(139+i*10+kick*40)*rise
            f.Position=px(720+r*math.cos(a),285+r*math.sin(a))
            f.BackgroundTransparency=1-alpha*(1-(j-1)/#trail)^2
        end
    end
    for i,f in ipairs(bars) do
        local amp=1-math.abs(i-11)/11
        f.Size=px(4,4+amp*(23*math.sin(t*4-i*.41)^2+26*kick))
        f.BackgroundTransparency=1-alpha*out((t-1.45)/.6)*(.35+.6*amp)
    end
end

local function render(dt)
    if state.closed then return end
    local now = clock()
    local real = now - state.started
    local t = MOTION and real or 10
    local leave = state.exitAt and clamp((now - state.exitAt) / .55) or 0
    if leave >= 1 or (state.exitAt and not MOTION) then shutdown() return end
    local gone = leave^3
    local show = out(t / .4) * (1 - leave)

    backdrop.BackgroundTransparency = 1 - (1 - Config.backgroundTransparency) * show
    if state.blur then state.blur.Size = Config.blur * show end
    aura.BackgroundTransparency = 1 - (.30 + .07 * math.sin(t * 2)) * show

    -- beam draws, then thins into an underline
    local settle = out((t - .9) / .6)
    beam.Size = px(1440 * out(t / .5) * (1 - .4 * settle) * (1 - gone), 3)
    beam.Position = px(720, 405 + 180 * settle)

    -- shutter slices lock into the mark
    local sweep = ((t - 1.9) % 2.8) * 700
    for _, s in ipairs(slices) do
        local u = out((t - s.delay) / .55)
        local resting = u >= 1 and leave == 0
        if not (resting and s.resting) then
            s.resting = resting
            local away = (1 - u) * s.reach + gone * s.reach
            s.item.Position = px(s.x + s.side * away, s.y)
            s.item.BackgroundTransparency = 1 - u * (1 - leave)
        end
        local shine = t > 1.9 and clamp(1 - math.abs((s.x - 540) + (s.y - 187) - sweep) / 55) or 0
        if shine ~= s.shine then
            s.shine = shine
            s.item.BackgroundColor3 = s.color:Lerp(C.white, shine)
        end
    end

    -- letters drop with overshoot
    local glitch = 0
    if state.failed then
        local age = now - state.failedAt
        glitch = MOTION and age < .5 and math.sin(age * 90) * 14 * (1 - age * 2) or 0
    end
    for i, l in ipairs(letters) do
        local age = t - l.delay
        local u = clamp(age / .5)
        local y = 425 - 90 * (1 - back(u)) - gone * (90 + i * 14)
        local alpha = clamp(age / .18) * (1 - leave)
        l.main.holder.Position = px(l.x + glitch + (i-5.5)*25*(1-out(u)), y + (MOTION and 3*math.sin(t*2.2-i*.4)*u or 0))
        setAlpha(l.main, alpha)
    end

    -- impact: flash, shockwave, shake
    local burst = state.burstAt and (now - state.burstAt) or (t - IMPACT)
    local hit = MOTION and burst >= 0
    flash.BackgroundTransparency = hit and 1 - .095 * math.max(0, 1 - burst / .22) or 1
    local wave = out(burst / .8)
    ring.Size = px(1100 * wave, 1100 * wave)
    stroke.Transparency = hit and clamp(burst / .8) or 1
    local shake = hit and 3 * math.exp(-burst * 9) or 0
    stage.Position = UDim2.new(.5, math.sin(burst * 80) * shake,
        .5, math.cos(burst * 97) * shake)
    eclipse(t,show,burst,leave)

    -- real loader stages, one segment each
    local hud = clamp((t - 1.4) / .4) * (1 - leave)
    for i, seg in ipairs(segments) do
        local goal = 0
        if state.done or i < state.step then goal = 1
        elseif i == state.step then goal = state.failed and .25 or .35 + .3 * math.sin(t * 3)^2 end
        seg.value = seg.value + (goal - seg.value) * (1 - math.exp(-dt * 10))
        seg.fill.Size = px(148 * seg.value, 4)
        seg.fill.BackgroundColor3 = state.failed and C.warn or (state.done and C.lilac or C.violet)
        seg.rail.BackgroundTransparency = 1 - hud
        seg.fill.BackgroundTransparency = 1 - hud
    end
    status.TextTransparency, timer.TextTransparency, tag.TextTransparency = 1 - hud, 1 - hud, 1 - hud

    if not state.finished then
        timer.Text = string.format("%.1f s", real)
        if state.step > 0 and not state.slow and now - state.changed >= Config.slowAfter then
            state.slow = true
            status.Text = state.step == 1 and "Waiting for loader" or "Waiting for LuaProt"
        end
    end
end

----------------------------------------------------------------- loader logic
local function log(message)
    if not state.closed and not state.finished then status.Text = message end
end
local function advance(step, message)
    if state.closed or state.finished or step <= state.step then return end
    state.step, state.changed, state.slow = step, clock(), false
    log(message)
end
local function dismiss()
    if not state.closed and not state.exitAt then state.exitAt = clock() end
end
local function finish(ok, message, seconds)
    if state.closed or state.finished then return end
    state.finished = true
    detach()
    local wait = MOTION and math.max(0, Config.introLength - (clock() - state.started)) or 0
    task.delay(wait, function()
        if state.closed then return end
        state.done, state.failed = ok, not ok
        status.Text = message
        status.TextColor3 = ok and C.white or C.warn
        timer.Text = string.format("%.2f s", seconds or clock() - state.started)
        if ok then state.burstAt = clock() else state.failedAt = clock() end
        task.delay(ok and Config.successHold or Config.errorHold, dismiss)
    end)
end

connect(Input.InputBegan, function(input)
    local kind = input.UserInputType
    if state.finished and (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch) then
        dismiss()
    end
end)

local failures = {
    offline = "Could not download loader",
    compile = "Could not compile loader",
    runtime = "Script stopped unexpectedly",
    timeout = "Authentication timed out",
    silent = "No reply. Check custom mode.",
    client = "Unsupported client",
}
local function fail(reason) finish(false, failures[reason] or "Could not start") end

-- LuaProt protocol: numeric 1 and 2 are stages; anything else numeric is elapsed seconds.
callback = function(value)
    if state.closed or state.finished then return end
    if type(value) ~= "number" and type(value) ~= "string" then return end
    local n = tonumber(value)
    if not n or n ~= n or n < 0 or n == math.huge then return end
    if value == 1 then advance(2, "Checking access")
    elseif value == 2 then advance(3, "Connecting to LuaProt")
    else finish(true, PREVIEW and "Preview complete" or "Authenticated", n) end
end

local function demo()
    if PREVIEW_CASE == "fast" then callback(1) callback(2) callback(.09) return end
    task.wait(1.6)
    if PREVIEW_CASE == "offline" or PREVIEW_CASE == "compile" then fail(PREVIEW_CASE) return end
    callback(1)
    task.wait(1.2)
    callback(2)
    if PREVIEW_CASE == "timeout" then
        task.wait(Config.slowAfter + 1.5)
        fail("timeout")
        return
    end
    task.wait(1.3)
    if PREVIEW_CASE == "runtime" then fail("runtime") return end
    callback(3.44)
end

local function launch()
    if type(loadstring) ~= "function" then fail("client") return end
    env.LP_CUSTOM_LOADER = callback
    task.delay(Config.timeout, function()
        fail(state.step == 1 and "silent" or "timeout")
    end)
    local downloaded, source = pcall(function() return game:HttpGet(Config.url) end)
    if state.closed or state.finished then return end
    if not downloaded or type(source) ~= "string" or source == "" then fail("offline") return end
    log("Loader received")
    local hold = MOTION and Config.loaderDelay - (clock() - state.started) or 0
    if hold > 0 then task.wait(hold) end
    if state.closed or state.finished then return end
    local compiled, run = pcall(loadstring, source)
    if not compiled or type(run) ~= "function" then fail("compile") return end
    log("Starting LuaProt")
    local ok, err = pcall(run)
    if not ok then
        fail("runtime")
        warn("[Better.xyz] " .. tostring(err))
    end
end

state.building = false
if state.closed then return end
stage.Visible = true
state.started = clock()
advance(1, PREVIEW and "Preview" or "Starting up")
connect(RunService.RenderStepped, render)
render(0)
if PREVIEW then demo() else launch() end
