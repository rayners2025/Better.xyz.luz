-- better.xyz / AFTERGLOW v2 - standalone fullscreen intro (Roblox, Luau)
-- Select "custom" in LuaProt's notification settings.
-- PREVIEW works as a Studio LocalScript and never calls the network.
-- Preview cases: success, fast, offline, compile, runtime, timeout.
local PREVIEW = false
local PREVIEW_CASE = "success"
local MOTION = true

local Config = {
    url = "https://luaprot.net/api/v3/loaders/get/06685540002824945767",
    blur = 14,
    backgroundTransparency = .16,
    timeout = 30,
    slowAfter = 7,
    introLength = 2.6,
    successHold = 1.3,
    errorHold = 5,
    displayOrder = 1000,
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
local C = {
    night = rgb(7,3,16), violet = rgb(155,70,255), deep = rgb(88,22,230),
    lilac = rgb(214,180,255), white = rgb(255,255,255), quiet = rgb(158,142,190),
    cyan = rgb(80,230,255), magenta = rgb(255,60,185), warn = rgb(255,105,128),
    track = rgb(52,32,84),
}

local state = {
    started = clock(), step = 0, closed = false, finished = false,
    connections = {}, previous = env.LP_CUSTOM_LOADER,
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
local function frame(holder, x, y, w, h, color, alpha, z)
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

if Config.blur > 0 then
    pcall(function()
        state.blur = create("BlurEffect", game:GetService("Lighting"), {Size = 0})
    end)
end

local aura = frame(stage, 0, 130, 1440, 520, C.deep, 1)
fade(aura, 90, edges)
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

local function flatten(path)
    local nums, poly = {}, {}
    local x, y = 0, 0
    local function point(a, b)
        x, y = a, b
        poly[#poly + 1] = {(a - 291) * .6, (b - 246) * .6}
    end
    for cmd, body in path:gmatch("(%a)([^%a]*)") do
        nums = {}
        for n in body:gmatch("%S+") do nums[#nums + 1] = tonumber(n) end
        if cmd == "C" then
            local x0, y0 = x, y
            for i = 1, 16 do
                local t = i / 16
                local u = 1 - t
                point(u^3*x0 + 3*u*u*t*nums[1] + 3*u*t*t*nums[3] + t^3*nums[5],
                      u^3*y0 + 3*u*u*t*nums[2] + 3*u*t*t*nums[4] + t^3*nums[6])
            end
        else
            point(nums[1], nums[2])
        end
    end
    return poly
end

local rng = Random.new(1037)
local slices, ROW = {}, 3
for index, path in ipairs(paths) do
    local poly = flatten(path)
    for row = 0, math.floor(197 / ROW) do
        local yy, hits = row * ROW + ROW / 2, {}
        local a = poly[#poly]
        for _, b in ipairs(poly) do
            if (a[2] <= yy and b[2] > yy) or (b[2] <= yy and a[2] > yy) then
                hits[#hits + 1] = a[1] + (yy - a[2]) / (b[2] - a[2]) * (b[1] - a[1])
            end
            a = b
        end
        table.sort(hits)
        for i = 1, #hits - 1, 2 do
            local x, y = 541 + hits[i], 187 + row * ROW
            local color = C.white:Lerp(C.violet, math.clamp(row * ROW / 197, 0, 1))
            local item = frame(stage, x, y, hits[i+1] - hits[i], ROW + .6, color, 1, 4)
            slices[#slices + 1] = {
                item = item, x = x, y = y, color = color,
                side = (row + index) % 2 == 0 and 1 or -1,
                delay = .3 + row * .007 + rng:NextNumber(0, .12),
                reach = rng:NextNumber(380, 780),
            }
        end
    end
end

----------------------------------------------------------------- wordmark
local font = Font.new("rbxasset://fonts/families/Montserrat.json",
    Enum.FontWeight.Heavy, Enum.FontStyle.Italic)
local function text(holder, x, y, w, h, size, color, value, z)
    return create("TextLabel", holder, {
        Position = px(x, y), Size = px(w, h), BackgroundTransparency = 1,
        FontFace = font, TextSize = size, TextColor3 = color, Text = value,
        TextTransparency = 1, ZIndex = z or 6,
    })
end

local letters = {}
local widths = {74,64,48,48,64,48,32,70,68,62}
local cursor = 720 - 578 / 2
for i, w in ipairs(widths) do
    local char = ("better.xyz"):sub(i, i)
    local function make(color, z)
        return text(stage, cursor - 20, 410, w + 40, 130, 108, color, char, z)
    end
    letters[i] = {
        x = cursor - 20, delay = 1.05 + i * .065,
        cyan = make(C.cyan, 6), magenta = make(C.magenta, 6),
        main = make(i > 6 and C.lilac or C.white, 7),
    }
    cursor = cursor + w
end

----------------------------------------------------------------- HUD
local segments = {}
for i = 1, 3 do
    local x = 492 + (i - 1) * 154
    local rail = frame(stage, x, 590, 148, 4, C.track, 1)
    segments[i] = {rail = rail, fill = frame(rail, 0, 0, 0, 4, C.violet), value = 0}
end
local status = text(stage, 270, 612, 900, 44, 24, C.lilac, "")
local timer = text(stage, 1100, 44, 270, 36, 20, C.quiet, "0.0 s")
local tag = text(stage, 70, 44, 300, 36, 20, C.quiet, PREVIEW and "Preview" or "better.xyz")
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

----------------------------------------------------------------- particles
local embers, sparks = {}, {}
if MOTION then
    for i = 1, 36 do
        local size = rng:NextNumber(2, 5)
        local item = frame(stage, 0, 0, size, size, C.lilac, 1, 2)
        create("UICorner", item, {CornerRadius = UDim.new(.5, 0)})
        embers[i] = {item = item, x = rng:NextNumber(0, 1440), y = rng:NextNumber(0, 860),
            speed = rng:NextNumber(20, 90), phase = rng:NextNumber(0, 6.28)}
    end
    for i = 1, 56 do
        local item = frame(stage, 0, 0, 1, 2, i % 3 == 0 and C.white or C.violet, 1, 3)
        item.AnchorPoint = Vector2.new(.5, .5)
        sparks[i] = {item = item, angle = rng:NextNumber(0, 6.28), speed = rng:NextNumber(500, 1800)}
    end
end

----------------------------------------------------------------- animation
local function clamp(v) return math.clamp(v, 0, 1) end
local function out(v) return 1 - (1 - clamp(v))^4 end
local function back(v)
    v = clamp(v) - 1
    return 1 + 2.7 * v^3 + 1.7 * v^2
end

local IMPACT = 1.15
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
    aura.BackgroundTransparency = 1 - (.25 + .05 * math.sin(real * 2)) * show

    -- beam draws, then thins into an underline
    local settle = out((t - .9) / .6)
    beam.Size = px(1440 * out(t / .5) * (1 - .52 * settle) * (1 - gone), 3)
    beam.Position = px(720, 405 + 150 * settle)

    -- shutter slices lock into the mark
    local sweep = ((t - 1.9) % 2.8) * 700
    for _, s in ipairs(slices) do
        local u = out((t - s.delay) / .55)
        local away = (1 - u) * s.reach + gone * s.reach
        s.item.Position = px(s.x + s.side * away, s.y)
        s.item.BackgroundTransparency = 1 - u * (1 - leave)
        local shine = t > 1.9 and clamp(1 - math.abs((s.x - 540) + (s.y - 187) - sweep) / 55) or 0
        s.item.BackgroundColor3 = s.color:Lerp(C.white, shine)
    end

    -- letters drop with overshoot and colour split
    local glitch = 0
    if state.failed then
        local age = now - state.failedAt
        glitch = age < .5 and math.sin(age * 90) * 14 * (1 - age * 2) or 0
    end
    for i, l in ipairs(letters) do
        local age = t - l.delay
        local u = clamp(age / .5)
        local y = 410 - 90 * (1 - back(u)) - gone * (90 + i * 14)
        local split = 16 * (1 - out(age / .7)) + math.abs(glitch)
        local alpha = clamp(age / .18) * (1 - leave)
        l.main.Position = px(l.x + glitch, y)
        l.main.TextTransparency = 1 - alpha
        l.cyan.Position = px(l.x - split, y)
        l.magenta.Position = px(l.x + split, y)
        local ghost = split > .3 and 1 - alpha * .65 or 1
        l.cyan.TextTransparency, l.magenta.TextTransparency = ghost, ghost
    end

    -- impact: flash, shockwave, shake, sparks
    local burst = state.burstAt and (now - state.burstAt) or (t - IMPACT)
    local hit = MOTION and burst >= 0
    flash.BackgroundTransparency = hit and 1 - .28 * math.max(0, 1 - burst / .22) or 1
    local wave = out(burst / .8)
    ring.Size = px(1100 * wave, 1100 * wave)
    stroke.Transparency = hit and clamp(burst / .8) or 1
    local shake = hit and 14 * math.exp(-burst * 9) or 0
    stage.Position = UDim2.new(.5, math.sin(burst * 80) * shake, .5, math.cos(burst * 97) * shake)
    for _, p in ipairs(sparks) do
        local travel = p.speed * (1 - math.exp(-math.max(0, burst) * 3.2)) / 3.2
        local speed = p.speed * math.exp(-math.max(0, burst) * 3.2)
        p.item.Position = px(720 + math.cos(p.angle) * travel,
            285 + math.sin(p.angle) * travel * .65 + 90 * burst * burst)
        p.item.Rotation = math.deg(math.atan2(math.sin(p.angle) * .65, math.cos(p.angle)))
        p.item.Size = px(3 + speed * .045, 2)
        p.item.BackgroundTransparency = hit and clamp(burst / 1.1 + leave) or 1
    end
    for _, e in ipairs(embers) do
        e.item.Position = px(e.x + math.sin(real + e.phase) * 24, (e.y - real * e.speed) % 860 - 20)
        e.item.BackgroundTransparency = 1 - (.35 + .25 * math.sin(real * 3 + e.phase)) * show
    end

    -- real loader stages, one segment each
    local hud = clamp((t - 1.4) / .4) * (1 - leave)
    for i, seg in ipairs(segments) do
        local goal = 0
        if state.done or i < state.step then goal = 1
        elseif i == state.step then goal = state.failed and .25 or .35 + .3 * math.sin(real * 3)^2 end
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
    local compiled, run = pcall(loadstring, source)
    if not compiled or type(run) ~= "function" then fail("compile") return end
    log("Starting LuaProt")
    local ok, err = pcall(run)
    if not ok then
        fail("runtime")
        warn("[Better.xyz] " .. tostring(err))
    end
end

advance(1, PREVIEW and "Preview" or "Starting up")
connect(RunService.RenderStepped, render)
render(0)
if PREVIEW then demo() else launch() end
