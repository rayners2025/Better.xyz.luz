-- better.xyz / AFTERGLOW v6 - standalone fullscreen intro (Roblox, Luau)
-- Select "custom" in LuaProt's notification settings.
-- PREVIEW works as a Studio LocalScript and never calls the network.
-- Preview cases: success, fast, offline, compile, runtime, timeout.
local PREVIEW = false
local PREVIEW_CASE = "success"
local MOTION = true

local Config = {
    url = "https://luaprot.net/api/v3/loaders/get/06685540002824945767",
    blur = 0,          -- try 8 for soft focus; costs GPU
    backgroundTransparency = .16,
    timeout = 30,
    slowAfter = 7,
    introLength = 2.6,
    loaderDelay = 1.8, -- hold compile/run until the logo has assembled
    successHold = 1.3,
    errorHold = 5,
    displayOrder = 1000,
    quality = "auto", -- "auto", "high" or "low"
    fxRate = 30,      -- updates per second for background effects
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
    night = rgb(7,3,16), violet = rgb(155,70,255), deep = rgb(88,22,230),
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
local tiltX, tiltY = 0, 0
----------------------------------------------------------------- FX PACK
-- Every effect is isolated: setup(layer) returns update(ctx).
-- If one errors it is hidden and warned about, and the intro carries on.
-- Turn any of them off here.
local EFFECTS = {
    -- the curated look
    nebula = true, rays = true, starfield = true, grid = true, portal = true,
    orbits = false, ticks = true, visualizer = false, bootlog = true,
    brackets = true, comets = false, lightning = true, debris = true,
    confetti = true, fireworks = true, glitch = true, cursor = true,
    ripples = true, vignette = true, snow = os.date("*t").month == 12,
    -- heavy or busy: off unless you want them
    aurora = false, hexfield = false, helix = false, rain = false,
    radar = false, scanlines = false,
}

local FX = (function()
    local TAU = math.pi * 2
    local active = {}

    ------------------------------------------------------------- helpers
    -- cache in Lua and step in 2% increments to avoid needless property writes
    local written = setmetatable({}, {__mode = "k"})
    local function set(item, opacity)
        local goal = 1 - math.floor(math.clamp(opacity, 0, 1) * 50 + .5) / 50
        if written[item] ~= goal then
            written[item] = goal
            item.BackgroundTransparency = goal
        end
    end
    local function box(holder, w, h, color, z)
        local item = frame(holder, 0, 0, w, h, color, 1, z)
        item.AnchorPoint = Vector2.new(.5, .5)
        return item
    end
    local function dot(holder, size, color, z)
        local item = box(holder, size, size, color, z)
        create("UICorner", item, {CornerRadius = UDim.new(.5, 0)})
        return item
    end
    local function place(item, x, y)
        item.Position = px(x, y)
    end
    -- stretch a frame between two points
    local function line(item, x1, y1, x2, y2, thick)
        local dx, dy = x2 - x1, y2 - y1
        item.Position = px((x1 + x2) / 2, (y1 + y2) / 2)
        item.Size = px(math.sqrt(dx * dx + dy * dy), thick)
        item.Rotation = math.deg(math.atan2(dy, dx))
    end
    local function outline(holder, w, h, color, thick, round)
        local item = box(holder, w, h, color)
        local stroke = create("UIStroke", item, {Color = color, Thickness = thick, Transparency = 1})
        if round then create("UICorner", item, {CornerRadius = UDim.new(round, 0)}) end
        return item, stroke
    end
    local function random(a, b) return rng:NextNumber(a, b) end
    local function pick(list) return list[rng:NextInteger(1, #list)] end
    local palette = {C.white, C.lilac, C.violet, C.cyan, C.magenta}

    -- order matters: the first entries are the first to go on slow machines
    local function register(name, z, setup)
        if not EFFECTS[name] then return end
        local holder = frame(stage, 0, 0, 1440, 810, C.night, 1, z)
        local ok, update = pcall(setup, holder)
        if ok and update then
            active[#active + 1] = {name = name, holder = holder, update = update}
        else
            holder:Destroy()
            if not ok then
                warn("[Better.xyz] effect setup failed: " .. name .. " " .. tostring(update))
            end
        end
    end

    ------------------------------------------------------------- rain
    -- falling code columns down both edges
    register("rain", 1, function(holder)
        local charset = {"0", "1", "x", "y", "z", "<", ">", "/", "+", "=", "#", "*"}
        local columns = {}
        for c = 1, 10 do
            local left = c <= 5
            local x = left and (20 + c * 38) or (1190 + (c - 5) * 38)
            local column = {x = x, speed = random(90, 240), offset = random(0, 1200), cells = {}, swap = 0}
            for i = 1, 9 do
                local cell = text(holder, x, 0, 24, 24, 18, i == 1 and C.white or C.violet, pick(charset))
                column.cells[i] = cell
            end
            columns[c] = column
        end
        return function(ctx)
            for _, col in ipairs(columns) do
                local head = (ctx.real * col.speed + col.offset) % 1100 - 100
                col.swap = col.swap + ctx.dt
                if col.swap > .09 then
                    col.swap = 0
                    col.cells[rng:NextInteger(1, #col.cells)].Text = pick(charset)
                end
                for i, cell in ipairs(col.cells) do
                    cell.Position = px(col.x, head - (i - 1) * 24)
                    cell.TextTransparency = 1 - (1 - (i - 1) / #col.cells) * .4 * ctx.show
                end
            end
        end
    end)

    ------------------------------------------------------------- aurora
    -- three slow ribbons built from vertical bands
    register("aurora", 1, function(holder)
        local ribbons = {}
        local tints = {C.deep, C.violet, C.cyan}
        for r = 1, 3 do
            local bands = {}
            for i = 1, 30 do
                local band = box(holder, 52, 130, tints[r])
                create("UIGradient", band, {
                    Rotation = 90,
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1),
                        NumberSequenceKeypoint.new(.35, 0),
                        NumberSequenceKeypoint.new(1, 1),
                    }),
                })
                bands[i] = band
            end
            ribbons[r] = bands
        end
        return function(ctx)
            for r, bands in ipairs(ribbons) do
                for i, band in ipairs(bands) do
                    local wave = math.sin(i * .28 + ctx.real * (.5 + r * .17) + r * 2)
                    local ripple = math.sin(i * .71 - ctx.real * 1.3)
                    place(band, i * 48 - 24, 90 + r * 38 + wave * 46 + ripple * 12)
                    set(band, (.07 + .04 * ripple) * ctx.show)
                end
            end
        end
    end)

    ------------------------------------------------------------- nebula
    -- soft clouds made of stacked translucent discs
    register("nebula", 1, function(holder)
        local clouds = {}
        local spots = {
            {260, 230, C.deep}, {1180, 250, C.violet}, {420, 640, C.magenta},
            {1040, 610, C.deep}, {720, 300, C.violet},
        }
        for i, spot in ipairs(spots) do
            local discs = {}
            for d = 1, 4 do
                discs[d] = dot(holder, 90 + d * 75, spot[3])
            end
            clouds[i] = {x = spot[1], y = spot[2], discs = discs, phase = i * 1.7}
        end
        return function(ctx)
            for _, cloud in ipairs(clouds) do
                local x = cloud.x + math.sin(ctx.real * .21 + cloud.phase) * 40 - ctx.tiltX * 30
                local y = cloud.y + math.cos(ctx.real * .17 + cloud.phase) * 26 - ctx.tiltY * 20
                local breathe = 1 + .2 * math.sin(ctx.real * .9 + cloud.phase)
                for _, disc in ipairs(cloud.discs) do
                    place(disc, x, y)
                    set(disc, .022 * breathe * ctx.show)
                end
            end
        end
    end)

    ------------------------------------------------------------- god rays
    register("rays", 2, function(holder)
        local rays = {}
        for i = 1, 14 do
            local ray = box(holder, 1100, i % 2 == 0 and 16 or 34, i % 3 == 0 and C.lilac or C.violet)
            fade(ray, 0, edges)
            place(ray, 720, 285)
            rays[i] = ray
        end
        return function(ctx)
            local boom = ctx.hit and math.exp(-ctx.burst * 1.8) or 0
            for i, ray in ipairs(rays) do
                ray.Rotation = i * (180 / #rays) + ctx.real * (i % 2 == 0 and 7 or -5)
                local pulse = .5 + .5 * math.sin(ctx.real * 1.6 + i)
                set(ray, (.035 * pulse + .22 * boom) * ctx.show)
            end
        end
    end)

    ------------------------------------------------------------- starfield
    -- stars fly out of the centre, fast on entry, then cruising
    register("starfield", 2, function(holder)
        local stars = {}
        for i = 1, LOW and 24 or 48 do
            stars[i] = {
                item = box(holder, 2, 2, i % 7 == 0 and C.cyan or C.white),
                angle = random(0, TAU), depth = random(0, 1), pace = random(.6, 1.4),
            }
        end
        return function(ctx)
            local warp = 1 + 7 * math.exp(-math.max(0, ctx.t) * 1.8)
            if ctx.hit then warp = warp + 4 * math.exp(-ctx.burst * 4) end
            for _, star in ipairs(stars) do
                star.depth = (star.depth + ctx.dt * .09 * star.pace * warp) % 1
                local d = star.depth
                local radius = 30 + d * d * 900
                place(star.item,
                    720 + math.cos(star.angle) * radius - ctx.tiltX * d * 60,
                    380 + math.sin(star.angle) * radius * .62 - ctx.tiltY * d * 40)
                star.item.Size = px(1 + d * 3 * warp, 1 + d * 1.5)
                star.item.Rotation = math.deg(math.atan2(math.sin(star.angle) * .62, math.cos(star.angle)))
                set(star.item, d * .8 * ctx.show)
            end
        end
    end)

    ------------------------------------------------------------- floor grid
    register("grid", 2, function(holder)
        local horizon, floor = 660, 830
        local rows, cols = {}, {}
        for i = 1, 10 do rows[i] = box(holder, 1440, 2, C.violet) end
        for i = 1, 25 do cols[i] = box(holder, 1, 1, C.deep) end
        local edge = box(holder, 1440, 2, C.lilac)
        fade(edge, 0, edges)
        place(edge, 720, horizon)
        return function(ctx)
            local rise = out((ctx.t - .2) / 1.2) * ctx.show
            for i, row in ipairs(rows) do
                local z = ((i / #rows) + ctx.real * .16) % 1
                place(row, 720, horizon + (floor - horizon) * z * z)
                set(row, z * .55 * rise)
            end
            for i, col in ipairs(cols) do
                local spread = i - 13
                line(col, 720 + spread * 34 - ctx.tiltX * 40, horizon,
                    720 + spread * 190 - ctx.tiltX * 160, floor, 2)
                set(col, (.5 - math.abs(spread) * .025) * rise)
            end
            set(edge, .7 * rise)
        end
    end)

    ------------------------------------------------------------- hex field
    -- a shockwave lights up cells as it passes
    register("hexfield", 2, function(holder)
        local cells = {}
        for row = 0, 7 do
            for col = 0, 14 do
                local x = 40 + col * 100 + (row % 2) * 50
                local y = 50 + row * 90
                local item, stroke = outline(holder, 34, 34, C.violet, 1.5, .25)
                item.Rotation = 45
                place(item, x, y)
                local dx, dy = x - 720, y - 285
                cells[#cells + 1] = {stroke = stroke, distance = math.sqrt(dx * dx + dy * dy), seed = random(0, TAU)}
            end
        end
        return function(ctx)
            local front = ctx.hit and ctx.burst * 900 or -1000
            for _, cell in ipairs(cells) do
                local near = math.max(0, 1 - math.abs(cell.distance - front) / 110)
                local idle = math.max(0, math.sin(ctx.real * .8 + cell.seed) - .93) * 3
                cell.stroke.Transparency = 1 - math.min(1, near * .8 + idle * .7) * ctx.show
            end
        end
    end)

    ------------------------------------------------------------- portal
    -- counter rotating frames behind the mark
    register("portal", 3, function(holder)
        local shapes = {}
        for i = 1, 6 do
            local size = 190 + i * 34
            local item, stroke = outline(holder, size, size, i % 2 == 0 and C.violet or C.deep, 2, .08)
            place(item, 720, 285)
            shapes[i] = {item = item, stroke = stroke, size = size}
        end
        return function(ctx)
            local open = back((ctx.t - .7) / .9)
            for i, shape in ipairs(shapes) do
                local dir = i % 2 == 0 and 1 or -1
                shape.item.Rotation = ctx.real * dir * (26 - i * 2.5) + i * 15
                local size = shape.size * math.max(0, open) * (1 + ctx.leave * 1.6)
                shape.item.Size = px(size, size)
                shape.stroke.Transparency = 1 - (.34 - i * .04) * ctx.show
            end
        end
    end)

    ------------------------------------------------------------- orbits
    -- three tilted ellipses with satellites and trails
    register("orbits", 5, function(holder)
        local rings = {
            {rx = 330, ry = 74, tilt = -.28, speed = 1.3, color = C.cyan},
            {rx = 360, ry = 92, tilt = .34, speed = -.95, color = C.magenta},
            {rx = 410, ry = 56, tilt = .04, speed = .7, color = C.lilac},
        }
        for _, ring in ipairs(rings) do
            ring.path, ring.tail = {}, {}
            for i = 1, 48 do ring.path[i] = dot(holder, 2, ring.color) end
            for i = 1, 14 do ring.tail[i] = dot(holder, math.max(2, 11 - i * .7), ring.color) end
        end
        local function at(ring, angle, grow)
            local x, y = math.cos(angle) * ring.rx * grow, math.sin(angle) * ring.ry * grow
            local c, s = math.cos(ring.tilt), math.sin(ring.tilt)
            return 720 + x * c - y * s, 285 + x * s + y * c
        end
        return function(ctx)
            local grow = out((ctx.t - 1.1) / 1) + ctx.leave
            for n, ring in ipairs(rings) do
                for i, speck in ipairs(ring.path) do
                    place(speck, at(ring, i / #ring.path * TAU, grow))
                    set(speck, .16 * ctx.show * clamp(grow))
                end
                local head = ctx.real * ring.speed + n * 2
                for i, speck in ipairs(ring.tail) do
                    local angle = head - (i - 1) * .055 * (ring.speed > 0 and 1 or -1)
                    place(speck, at(ring, angle, grow))
                    set(speck, (1 - i / #ring.tail) * ctx.show * clamp(grow))
                end
            end
        end
    end)

    ------------------------------------------------------------- tick dial
    -- fills with the real loader stage, turns red on failure
    register("ticks", 3, function(holder)
        local ticks = {}
        for i = 1, 72 do
            local angle = i / 72 * TAU - math.pi / 2
            local tick = box(holder, i % 6 == 0 and 16 or 9, 2, C.violet)
            tick.Rotation = math.deg(angle)
            ticks[i] = {item = tick, angle = angle}
        end
        local level = 0
        return function(ctx)
            local goal = state.done and 1 or state.step / 4
            level = level + (goal - level) * (1 - math.exp(-ctx.dt * 4))
            local spin = math.floor(ctx.real * 45) % 72
            for i, tick in ipairs(ticks) do
                local radius = 232 + 40 * ctx.leave
                place(tick.item, 720 + math.cos(tick.angle) * radius, 285 + math.sin(tick.angle) * radius)
                local lit = i / 72 <= level
                local chase = math.max(0, 1 - ((spin - i) % 72) / 12)
                tick.item.BackgroundColor3 = state.failed and C.warn or (lit and C.lilac or C.violet)
                local reveal = clamp((ctx.t - 1.2) * 72 - i)
                set(tick.item, ((lit and .75 or .14) + chase * .5) * reveal * ctx.show)
            end
        end
    end)

    ------------------------------------------------------------- helix
    register("helix", 3, function(holder)
        local strands = {}
        for side = 1, 2 do
            local x = side == 1 and 250 or 1190
            local nodes = {}
            for i = 1, 20 do
                nodes[i] = {
                    a = dot(holder, 8, C.cyan), b = dot(holder, 8, C.magenta),
                    rung = box(holder, 1, 1, C.violet),
                }
            end
            strands[side] = {x = x, nodes = nodes}
        end
        return function(ctx)
            local reveal = clamp((ctx.t - 1.3) / .8) * ctx.show
            for side, strand in ipairs(strands) do
                for i, node in ipairs(strand.nodes) do
                    local angle = ctx.real * 2 + i * .42 + side
                    local sway, depth = math.sin(angle) * 44, math.cos(angle)
                    local y = 170 + i * 23
                    place(node.a, strand.x + sway, y)
                    place(node.b, strand.x - sway, y)
                    line(node.rung, strand.x - sway, y, strand.x + sway, y, 1)
                    set(node.a, (.45 + .35 * depth) * reveal)
                    set(node.b, (.45 - .35 * depth) * reveal)
                    set(node.rung, .18 * reveal)
                end
            end
        end
    end)

    ------------------------------------------------------------- visualizer
    register("visualizer", 3, function(holder)
        local bars = {}
        for i = 1, 40 do
            local bar = frame(holder, 80 + (i - 1) * 32.4, 808, 18, 2, C.violet, 1)
            bar.AnchorPoint = Vector2.new(0, 1)
            bars[i] = {item = bar, level = 0}
        end
        return function(ctx)
            local kick = ctx.hit and math.exp(-ctx.burst * 3) or 0
            local beat = math.max(0, math.sin(ctx.real * TAU * 2)) ^ 6
            for i, bar in ipairs(bars) do
                local noise = math.noise(i * .19, ctx.real * 2.2, 0) + .5
                local goal = 4 + noise * 46 + beat * 14 * math.sin(i * .3) ^ 2
                    + kick * 90 * math.sin(i / 40 * math.pi)
                bar.level = bar.level + (goal - bar.level) * (1 - math.exp(-ctx.dt * 16))
                bar.item.Size = px(18, bar.level)
                bar.item.BackgroundColor3 = C.deep:Lerp(C.lilac, math.clamp(bar.level / 90, 0, 1))
                set(bar.item, .5 * ctx.show)
            end
        end
    end)

    ------------------------------------------------------------- radar
    register("radar", 8, function(holder)
        local cx, cy = 1320, 680
        local rings = {}
        for i = 1, 3 do
            local item, stroke = outline(holder, i * 56, i * 56, C.violet, 1.5, .5)
            place(item, cx, cy)
            rings[i] = stroke
        end
        local sweep = {}
        for i = 1, 12 do sweep[i] = box(holder, 1, 1, C.cyan) end
        local blips = {}
        for i = 1, 6 do
            blips[i] = {item = dot(holder, 7, C.white), angle = random(0, TAU), radius = random(18, 76)}
        end
        return function(ctx)
            local reveal = clamp((ctx.t - 1.5) / .5) * ctx.show
            for _, stroke in ipairs(rings) do stroke.Transparency = 1 - .4 * reveal end
            local head = (ctx.real * 2.4) % TAU
            for i, ray in ipairs(sweep) do
                local angle = head - i * .06
                line(ray, cx, cy, cx + math.cos(angle) * 84, cy + math.sin(angle) * 84, 2)
                set(ray, (1 - i / 12) * .7 * reveal)
            end
            for _, blip in ipairs(blips) do
                place(blip.item, cx + math.cos(blip.angle) * blip.radius, cy + math.sin(blip.angle) * blip.radius)
                local age = (head - blip.angle) % TAU
                set(blip.item, math.max(0, 1 - age / 3) * reveal)
            end
        end
    end)

    ------------------------------------------------------------- boot log
    -- types out the real status messages with timestamps
    register("bootlog", 8, function(holder)
        local lines, queue = {}, {}
        for i = 1, 5 do
            local item = text(holder, 70, 640 + i * 24, 520, 22, 16, C.quiet, "")
            item.TextXAlignment = Enum.TextXAlignment.Left
            lines[i] = item
        end
        local seen, typed = "", 0
        return function(ctx)
            if status.Text ~= seen and status.Text ~= "" then
                seen, typed = status.Text, 0
                queue[#queue + 1] = string.format("[%05.2f]  %s", ctx.real, seen)
                if #queue > 5 then table.remove(queue, 1) end
            end
            typed = typed + ctx.dt * 60
            for i, item in ipairs(lines) do
                local value = queue[i] or ""
                if i == #queue then
                    local cursor = math.floor(ctx.real * 3) % 2 == 0 and "_" or ""
                    value = value:sub(1, math.floor(typed)) .. cursor
                end
                item.Text = value
                item.TextTransparency = 1 - (.25 + .75 * i / math.max(1, #queue)) * .8 * ctx.show
            end
        end
    end)

    ------------------------------------------------------------- brackets
    -- corner brackets that snap inward and lock on
    register("brackets", 8, function(holder)
        local corners = {}
        for _, sx in ipairs({-1, 1}) do
            for _, sy in ipairs({-1, 1}) do
                corners[#corners + 1] = {
                    sx = sx, sy = sy,
                    h = box(holder, 54, 3, C.lilac), v = box(holder, 3, 54, C.lilac),
                }
            end
        end
        return function(ctx)
            local lock = back((ctx.t - 1) / .7)
            local breathe = math.sin(ctx.real * 2.4) * 4
            local kick = ctx.hit and 40 * math.exp(-ctx.burst * 6) or 0
            local w = 500 + (1 - lock) * 260 + breathe + kick + ctx.leave * 300
            local h = 232 + (1 - lock) * 180 + breathe + kick + ctx.leave * 180
            local alpha = clamp((ctx.t - 1) / .3) * ctx.show
            for _, c in ipairs(corners) do
                local x, y = 720 + c.sx * w, 370 + c.sy * h
                place(c.h, x - c.sx * 27, y)
                place(c.v, x, y - c.sy * 27)
                c.h.BackgroundColor3 = state.failed and C.warn or C.lilac
                c.v.BackgroundColor3 = c.h.BackgroundColor3
                set(c.h, .7 * alpha)
                set(c.v, .7 * alpha)
            end
        end
    end)

    ------------------------------------------------------------- comets
    register("comets", 3, function(holder)
        local comets = {}
        local function launchComet(comet, now)
            comet.born = now + random(0, 2.5)
            comet.x, comet.y = random(-100, 900), random(-60, 220)
            comet.vx, comet.vy = random(600, 1100), random(180, 420)
            comet.life = random(.7, 1.3)
        end
        for i = 1, 4 do
            local streak = box(holder, 190, 2, C.lilac)
            create("UIGradient", streak, {Transparency = NumberSequence.new(1, 0)})
            comets[i] = {streak = streak, head = dot(holder, 6, C.white)}
            launchComet(comets[i], i * .6)
        end
        return function(ctx)
            for _, comet in ipairs(comets) do
                local age = ctx.real - comet.born
                if age > comet.life then launchComet(comet, ctx.real) continue end
                if age < 0 then
                    set(comet.head, 0)
                    set(comet.streak, 0)
                    continue
                end
                local x, y = comet.x + comet.vx * age, comet.y + comet.vy * age
                local length = math.sqrt(comet.vx ^ 2 + comet.vy ^ 2)
                line(comet.streak, x - comet.vx / length * 190, y - comet.vy / length * 190, x, y, 2)
                place(comet.head, x, y)
                local alpha = math.sin(age / comet.life * math.pi) * ctx.show
                set(comet.head, alpha)
                set(comet.streak, alpha * .7)
            end
        end
    end)

    ------------------------------------------------------------- lightning
    -- jagged bolts at impact and on failure
    register("lightning", 9, function(holder)
        local bolts = {}
        for b = 1, 5 do
            local parts = {}
            for i = 1, 14 do parts[i] = box(holder, 1, 1, i % 2 == 0 and C.white or C.cyan) end
            bolts[b] = {parts = parts, points = {}}
        end
        local timer_, lastMoment = 0, nil
        local function forge(bolt, x2, y2)
            local x1, y1 = 720, 285
            local points = {}
            for i = 0, #bolt.parts do
                local f = i / #bolt.parts
                local jitter = math.sin(f * math.pi) * 60
                points[i] = {
                    x1 + (x2 - x1) * f + random(-jitter, jitter),
                    y1 + (y2 - y1) * f + random(-jitter, jitter),
                }
            end
            bolt.points = points
        end
        return function(ctx)
            local moment = state.failedAt or state.burstAt
            local age = moment and (ctx.now - moment) or ctx.burst
            local live = age >= 0 and age < .55
            holder.Visible = live
            if not live then return end
            timer_ = timer_ + ctx.dt
            if live and (timer_ > .05 or moment ~= lastMoment or not bolts[1].points[0]) then
                timer_, lastMoment = 0, moment
                for b, bolt in ipairs(bolts) do
                    local angle = b / #bolts * TAU + random(-.4, .4)
                    forge(bolt, 720 + math.cos(angle) * random(380, 700), 285 + math.sin(angle) * random(200, 420))
                end
            end
            for _, bolt in ipairs(bolts) do
                for i, part in ipairs(bolt.parts) do
                    local a, b = bolt.points[i - 1], bolt.points[i]
                    if live and a and b then
                        line(part, a[1], a[2], b[1], b[2], math.max(1, 4 - i * .22))
                        part.BackgroundColor3 = state.failed and C.warn or (i % 2 == 0 and C.white or C.cyan)
                        set(part, (1 - age / .55) * ctx.show)
                    else
                        set(part, 0)
                    end
                end
            end
        end
    end)

    ------------------------------------------------------------- debris
    -- chunks blasted out at impact that bounce on the floor
    register("debris", 9, function(holder)
        local chunks = {}
        for i = 1, LOW and 12 or 24 do
            local size = random(5, 14)
            chunks[i] = {item = box(holder, size, size, pick(palette)), size = size}
        end
        local function reset()
            for _, c in ipairs(chunks) do
                c.x, c.y = 720 + random(-130, 130), 285 + random(-60, 60)
                c.vx, c.vy = random(-620, 620), random(-760, 80)
                c.spin, c.rot, c.life = random(-600, 600), random(0, 360), 0
            end
        end
        local fired = false
        return function(ctx)
            if ctx.hit and not fired then
                fired = true
                reset()
            end
            holder.Visible = fired and ctx.burst < 3
            if not holder.Visible then return end
            for _, c in ipairs(chunks) do
                c.life = c.life + ctx.dt
                c.vy = c.vy + 1400 * ctx.dt
                c.x, c.y = c.x + c.vx * ctx.dt, c.y + c.vy * ctx.dt
                if c.y > 790 and c.vy > 0 then
                    c.y, c.vy, c.vx, c.spin = 790, -c.vy * .45, c.vx * .7, c.spin * .5
                end
                c.rot = c.rot + c.spin * ctx.dt
                place(c.item, c.x, c.y)
                c.item.Rotation = c.rot
                set(c.item, clamp(2.2 - c.life) * ctx.show)
            end
        end
    end)

    ------------------------------------------------------------- confetti
    register("confetti", 9, function(holder)
        local pieces = {}
        for i = 1, LOW and 24 or 44 do
            pieces[i] = {
                item = box(holder, 10, 6, pick(palette)),
                side = i % 2 == 0 and 1 or -1,
                vx = random(180, 720), vy = random(-900, -420),
                spin = random(-500, 500), flip = random(6, 16),
            }
        end
        return function(ctx)
            local age = state.done and state.burstAt and (ctx.now - state.burstAt) or -1
            holder.Visible = age >= 0 and age < 2.2
            if not holder.Visible then return end
            for _, p in ipairs(pieces) do
                if age < 0 then
                    set(p.item, 0)
                    continue
                end
                local drag = (1 - math.exp(-age * 1.7)) / 1.7
                local x = (p.side == 1 and -10 or 1450) + p.side * p.vx * drag
                local y = 760 + p.vy * drag + 260 * age * age
                place(p.item, x, y)
                p.item.Rotation = p.spin * age
                p.item.Size = px(10, math.max(1, math.abs(math.sin(age * p.flip)) * 7))
                set(p.item, clamp(2 - age) * ctx.show)
            end
        end
    end)

    ------------------------------------------------------------- fireworks
    -- launches on success, or press F for more
    register("fireworks", 9, function(holder)
        local shells, nextShell = {}, 1
        for i = 1, 3 do
            local sparks_ = {}
            for s = 1, 20 do sparks_[s] = box(holder, 8, 3, C.white) end
            shells[i] = {sparks = sparks_, born = -100, x = 0, y = 0}
        end
        local function fire(x, y, delay)
            local shell = shells[nextShell]
            nextShell = nextShell % #shells + 1
            shell.x, shell.y, shell.born = x, y, clock() + (delay or 0)
            local color = pick(palette)
            for _, spark in ipairs(shell.sparks) do spark.BackgroundColor3 = color end
        end
        local celebrated = false
        connect(Input.InputBegan, function(input, processed)
            if not processed and input.KeyCode == Enum.KeyCode.F then
                fire(random(250, 1190), random(100, 420))
            end
        end)
        return function(ctx)
            if state.done and not celebrated then
                celebrated = true
                for i = 1, 3 do fire(random(220, 1220), random(90, 340), i * .16) end
            end
            local busy = false
            for _, shell in ipairs(shells) do
                if ctx.now - shell.born < 1.3 then busy = true end
            end
            holder.Visible = busy
            if not busy then return end
            for _, shell in ipairs(shells) do
                local age = ctx.now - shell.born
                for s, spark in ipairs(shell.sparks) do
                    if age < 0 or age > 1.2 then
                        set(spark, 0)
                        continue
                    end
                    local angle = s / #shell.sparks * TAU
                    local reach = (s % 2 == 0 and 210 or 140) * (1 - math.exp(-age * 4))
                    place(spark, shell.x + math.cos(angle) * reach, shell.y + math.sin(angle) * reach + 90 * age * age)
                    spark.Rotation = math.deg(angle)
                    spark.Size = px(3 + 20 * math.exp(-age * 4), 3)
                    set(spark, (1 - age / 1.2) * ctx.show)
                end
            end
        end
    end)

    ------------------------------------------------------------- glitch
    -- torn slabs across the screen when something fails
    register("glitch", 10, function(holder)
        local slabs = {}
        for i = 1, 16 do
            slabs[i] = box(holder, 100, 8, i % 3 == 0 and C.cyan or (i % 3 == 1 and C.magenta or C.warn))
        end
        local tick = 0
        return function(ctx)
            local age = state.failedAt and (ctx.now - state.failedAt) or -1
            local burstOn = age >= 0 and (age < .6 or (age % 1.7) < .12)
            holder.Visible = burstOn
            if not burstOn then return end
            tick = tick + ctx.dt
            if burstOn and tick > .06 then
                tick = 0
                for _, slab in ipairs(slabs) do
                    slab.Size = px(random(60, 640), random(2, 22))
                    place(slab, random(0, 1440), random(120, 660))
                end
            end
            for _, slab in ipairs(slabs) do
                set(slab, burstOn and .35 * ctx.show or 0)
            end
        end
    end)

    ------------------------------------------------------------- snow
    -- only registers in December
    register("snow", 9, function(holder)
        local flakes = {}
        for i = 1, LOW and 18 or 36 do
            local size = random(2, 7)
            flakes[i] = {
                item = dot(holder, size, C.white), size = size,
                x = random(0, 1440), y = random(0, 830), phase = random(0, TAU),
            }
        end
        return function(ctx)
            for _, f in ipairs(flakes) do
                local y = (f.y + ctx.real * (14 + f.size * 11)) % 830 - 10
                local x = f.x + math.sin(ctx.real * .9 + f.phase) * (10 + f.size * 4) - ctx.tiltX * f.size * 9
                place(f.item, x, y)
                set(f.item, (.2 + f.size * .08) * ctx.show)
            end
        end
    end)

    ------------------------------------------------------------- cursor trail
    register("cursor", 10, function(holder)
        if not Input.MouseEnabled then return nil end
        local trail = {}
        for i = 1, 18 do
            trail[i] = {item = dot(holder, 16 - i * .7, i < 5 and C.white or C.violet), x = 720, y = 405}
        end
        return function(ctx)
            local x, y = ctx.mouseX, ctx.mouseY
            for i, node in ipairs(trail) do
                local follow = 1 - math.exp(-ctx.dt * (38 - i * 1.4))
                node.x = node.x + (x - node.x) * follow
                node.y = node.y + (y - node.y) * follow
                x, y = node.x, node.y
                place(node.item, x, y)
                set(node.item, (1 - i / 19) * .7 * ctx.show)
            end
        end
    end)

    ------------------------------------------------------------- click ripples
    register("ripples", 10, function(holder)
        local pool, index, pending = {}, 1, 0
        for i = 1, 6 do
            local item, stroke = outline(holder, 1, 1, C.lilac, 3, .5)
            pool[i] = {item = item, stroke = stroke, born = -10}
        end
        connect(Input.InputBegan, function(input)
            local kind = input.UserInputType
            if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
                pending = pending + 1
            end
        end)
        return function(ctx)
            if pending > 0 then
                pending = 0
                local ripple = pool[index]
                index = index % #pool + 1
                ripple.born = ctx.now
                place(ripple.item, ctx.mouseX, ctx.mouseY)
            end
            for _, ripple in ipairs(pool) do
                local age = (ctx.now - ripple.born) / .6
                local size = 260 * out(age)
                ripple.item.Size = px(size, size)
                ripple.stroke.Transparency = age < 1 and 1 - (1 - age) * ctx.show or 1
            end
        end
    end)

    ------------------------------------------------------------- scanlines
    register("scanlines", 11, function(holder)
        local lines = {}
        for i = 1, 90 do
            lines[i] = frame(holder, 0, (i - 1) * 9, 1440, 2, Color3.new(0, 0, 0), 1)
        end
        local roll = frame(holder, 0, 0, 1440, 90, C.lilac, 1)
        fade(roll, 90, edges)
        return function(ctx)
            for _, item in ipairs(lines) do set(item, .14 * ctx.show) end
            roll.Position = px(0, (ctx.real * 210) % 1100 - 140)
            set(roll, .045 * ctx.show)
        end
    end)

    ------------------------------------------------------------- vignette
    register("vignette", 3, function(holder)
        local sides = {
            {0, 0, 420, 810, 0, 0}, {1020, 0, 420, 810, 0, 1},
            {0, 0, 1440, 200, 90, 0}, {0, 610, 1440, 200, 90, 1},
        }
        local panels = {}
        for i, s in ipairs(sides) do
            local panel = frame(holder, s[1], s[2], s[3], s[4], Color3.new(0, 0, 0), 1)
            local a, b = s[6], 1 - s[6]
            create("UIGradient", panel, {Rotation = s[5], Transparency = NumberSequence.new(a, b)})
            panels[i] = panel
        end
        return function(ctx)
            for _, panel in ipairs(panels) do set(panel, .6 * ctx.show) end
        end
    end)

    ------------------------------------------------------------- runtime
    -- if frames run long, drop effects one at a time until they recover
    local FAST = {cursor = true, debris = true, confetti = true, lightning = true}
    local pending = 0
    local slow, shed = 0, {
        "scanlines", "rain", "hexfield", "aurora", "snow", "starfield",
        "helix", "visualizer", "orbits", "debris", "confetti",
    }
    local function drop()
        while #shed > 0 do
            local name = table.remove(shed, 1)
            for i, effect in ipairs(active) do
                if effect.name == name then
                    effect.holder:Destroy()
                    table.remove(active, i)
                    return
                end
            end
        end
    end

    return function(ctx)
        if ctx.dt > .033 and ctx.real > .5 then
            slow = slow + ctx.dt
        else
            slow = math.max(0, slow - ctx.dt * .5)
        end
        if slow > .45 then
            slow = 0
            drop()
        end
        local frameTime = ctx.dt
        pending = pending + frameTime
        local tickNow = pending >= 1 / Config.fxRate - .002
        local elapsed = math.min(pending, .1)
        if tickNow then pending = 0 end
        for i = #active, 1, -1 do
            local effect = active[i]
            if not (tickNow or FAST[effect.name]) then continue end
            ctx.dt = FAST[effect.name] and frameTime or elapsed
            local ok, err = pcall(effect.update, ctx)
            if not ok then
                warn("[Better.xyz] effect disabled: " .. effect.name .. " " .. tostring(err))
                effect.holder:Destroy()
                table.remove(active, i)
            end
        end
    end
end)()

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
        glitch = age < .5 and math.sin(age * 90) * 14 * (1 - age * 2) or 0
    end
    for i, l in ipairs(letters) do
        local age = t - l.delay
        local u = clamp(age / .5)
        local y = 425 - 90 * (1 - back(u)) - gone * (90 + i * 14)
        local alpha = clamp(age / .18) * (1 - leave)
        l.main.holder.Position = px(l.x + glitch, y)
        setAlpha(l.main, alpha)
    end

    -- impact: flash, shockwave, shake, sparks
    local burst = state.burstAt and (now - state.burstAt) or (t - IMPACT)
    local hit = MOTION and burst >= 0
    flash.BackgroundTransparency = hit and 1 - .28 * math.max(0, 1 - burst / .22) or 1
    local wave = out(burst / .8)
    ring.Size = px(1100 * wave, 1100 * wave)
    stroke.Transparency = hit and clamp(burst / .8) or 1
    local shake = hit and 14 * math.exp(-burst * 9) or 0
    if MOTION and Input.MouseEnabled then
        local size, mouse = gui.AbsoluteSize, Input:GetMouseLocation()
        local follow = 1 - math.exp(-dt * 5)
        tiltX = tiltX + (math.clamp(mouse.X / math.max(1, size.X) - .5, -.5, .5) - tiltX) * follow
        tiltY = tiltY + (math.clamp(mouse.Y / math.max(1, size.Y) - .5, -.5, .5) - tiltY) * follow
    end
    stage.Position = UDim2.new(.5, math.sin(burst * 80) * shake - tiltX * 18,
        .5, math.cos(burst * 97) * shake - tiltY * 12)
    local sparking = hit and burst < 1.5
    for _, p in ipairs(sparking and sparks or {}) do
        local travel = p.speed * (1 - math.exp(-math.max(0, burst) * 3.2)) / 3.2
        local speed = p.speed * math.exp(-math.max(0, burst) * 3.2)
        p.item.Position = px(720 + math.cos(p.angle) * travel,
            285 + math.sin(p.angle) * travel * .65 + 90 * burst * burst)
        p.item.Rotation = math.deg(math.atan2(math.sin(p.angle) * .65, math.cos(p.angle)))
        p.item.Size = px(3 + speed * .045, 2)
        p.item.BackgroundTransparency = clamp(burst / 1.1 + leave)
    end
    for _, e in ipairs(embers) do
        e.item.Position = px(e.x + math.sin(real + e.phase) * 24 + tiltX * e.speed,
            (e.y - real * e.speed) % 860 - 20 + tiltY * e.speed * .6)
        e.item.BackgroundTransparency = 1 - (.35 + .25 * math.sin(real * 3 + e.phase)) * show
    end

    if MOTION then
        local mouse, size = Input:GetMouseLocation(), gui.AbsoluteSize
        FX({
            t = t, real = real, now = now, dt = math.min(dt, .1), burst = burst, hit = hit,
            leave = leave, show = show, tiltX = tiltX, tiltY = tiltY,
            mouseX = (mouse.X - size.X / 2) / scale.Scale + 720,
            mouseY = (mouse.Y - size.Y / 2) / scale.Scale + 405,
        })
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
