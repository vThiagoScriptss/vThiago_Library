local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")
local ContextActionService = game:GetService("ContextActionService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local vThiagoLibrary = { Debug = false, UIRevision = 3 }

local Theme = {
    Bg = Color3.fromHex("#0c0a0d"),
    Panel = Color3.fromHex("#131015"),
    Element = Color3.fromHex("#19151c"),
    ElementHover = Color3.fromHex("#231d27"),
    Off = Color3.fromHex("#2c2530"),
    Text = Color3.fromHex("#f5f5f7"),
    Sub = Color3.fromHex("#9a95a3"),
    Accent = Color3.fromHex("#f26b21"),
    Gold = Color3.fromHex("#f26b21"),
    Danger = Color3.fromRGB(220, 75, 75),
    Success = Color3.fromHex("#4ade80"),
    Warning = Color3.fromHex("#f59e0b"),
    Info = Color3.fromHex("#f26b21"),
    Border = Color3.fromHex("#3a3240"),
    Muted = Color3.fromHex("#645e6e"),
}

vThiagoLibrary.Themes = {
    RysOrange = {},
    Dark = {
        Bg = Color3.fromHex("#09090b"), Panel = Color3.fromHex("#111114"), Element = Color3.fromHex("#18181c"),
        ElementHover = Color3.fromHex("#222228"), Off = Color3.fromHex("#2c2c34"), Text = Color3.fromHex("#f4f5f7"),
        Sub = Color3.fromHex("#9298a5"), Accent = Color3.fromHex("#f26b21"), Gold = Color3.fromHex("#f26b21"),
        Border = Color3.fromHex("#2e2e36"), Muted = Color3.fromHex("#5b6070"),
    },
    Crimson = {
        Bg = Color3.fromHex("#0b0809"), Panel = Color3.fromHex("#140e10"), Element = Color3.fromHex("#1c1316"),
        ElementHover = Color3.fromHex("#261a1e"), Off = Color3.fromHex("#332227"), Text = Color3.fromHex("#f5f2f3"),
        Sub = Color3.fromHex("#a18f94"), Accent = Color3.fromHex("#dc2626"), Gold = Color3.fromHex("#ef4444"),
        Border = Color3.fromHex("#3d272d"), Muted = Color3.fromHex("#6b585d"),
    },
}

local DefaultTheme = {}
for k, v in pairs(Theme) do
    DefaultTheme[k] = v
end

function vThiagoLibrary:AddTheme(name, t)
    if type(name) == "table" then
        if type(name.Name) == "string" then
            vThiagoLibrary.Themes[name.Name] = {}
        end
        return
    end
    vThiagoLibrary.Themes[name] = t
end

function vThiagoLibrary:SetTheme(name)
    vThiagoLibrary.ThemeName = name
end

function vThiagoLibrary:Notify(n)
    if vThiagoLibrary.LastWindow and not vThiagoLibrary.LastWindow.Destroyed then
        return vThiagoLibrary.LastWindow:Notify(n)
    end
end

local Fonts = {
    Title = Enum.Font.GothamBold,
    Heading = Enum.Font.GothamBold,
    Serif = Enum.Font.GothamBold,
    Label = Enum.Font.GothamBold,
    Body = Enum.Font.Gotham,
    Medium = Enum.Font.GothamMedium,
    Bold = Enum.Font.GothamBold,
    Mono = Enum.Font.Code,
}

vThiagoLibrary.Theme = Theme
vThiagoLibrary.Fonts = Fonts

local AnimTweens = {}
local AnimOn = false
local MotionEnabled, Booting, InstantDepth = true, false, 0

local function CanAnimate()
    return MotionEnabled and not Booting and InstantDepth == 0
end

local ActiveTweens = setmetatable({}, { __mode = "k" })

local function New(class, props, children)
    local o = Instance.new(class)
    local parent
    for k, v in pairs(props or {}) do
        if k == "Parent" then
            parent = v
        else
            o[k] = v
        end
    end
    for _, c in ipairs(children or {}) do
        c.Parent = o
    end
    if parent then
        o.Parent = parent
    end
    return o
end

local function Plain(s)
    return (tostring(s):gsub("<[^>]+>", ""))
end

local function Stop(o)
    local b = ActiveTweens[o]
    if b then
        for _, e in pairs(b) do
            e.tw:Cancel()
        end
        table.clear(b)
    end
end

local function Launch(o, bucket, info, props)
    local tw = TweenService:Create(o, info, props)
    local e = { tw = tw, props = props, info = info }
    for k in pairs(props) do
        bucket[k] = e
    end
    tw.Completed:Connect(function()
        for k in pairs(props) do
            if bucket[k] == e then
                bucket[k] = nil
            end
        end
    end)
    tw:Play()
    return tw
end

local function Tween(o, t, props, style, dir)
    local bucket = ActiveTweens[o]
    if not bucket then
        bucket = {}
        ActiveTweens[o] = bucket
    end
    local rest
    for k in pairs(props) do
        local e = bucket[k]
        if e then
            e.tw:Cancel()
            for pk, pv in pairs(e.props) do
                if bucket[pk] == e then
                    bucket[pk] = nil
                    if props[pk] == nil then
                        rest = rest or {}
                        local g = rest[e]
                        if not g then
                            g = {}
                            rest[e] = g
                        end
                        g[pk] = pv
                    end
                end
            end
        end
    end
    if not t or t <= 0 or not CanAnimate() then
        for k, v in pairs(props) do
            o[k] = v
        end
        if rest then
            for _, g in pairs(rest) do
                for k, v in pairs(g) do
                    o[k] = v
                end
            end
        end
        return nil
    end
    local tw = Launch(o, bucket, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
    if rest then
        for e, g in pairs(rest) do
            Launch(o, bucket, e.info, g)
        end
    end
    return tw
end

local function SlideIn(obj, fades, delay, dx, dur)
    local home = obj.Position
    local bases = {}
    for i, f in ipairs(fades) do
        bases[i] = f[1][f[2]]
        f[1][f[2]] = 1
    end
    local sign = dx < 0 and -1 or 1
    obj.Position = UDim2.new(home.X.Scale + sign, home.X.Offset + dx, home.Y.Scale, home.Y.Offset)
    local state = { done = false, tws = {} }
    state.thread = task.delay(delay, function()
        if state.done then return end
        obj.Position = UDim2.new(home.X.Scale, home.X.Offset + dx, home.Y.Scale, home.Y.Offset)
        local move = TweenService:Create(obj, TweenInfo.new(dur, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = home })
        move.Completed:Connect(function() state.done = true end)
        state.tws[1] = move
        move:Play()
        for i, f in ipairs(fades) do
            local tw = TweenService:Create(f[1], TweenInfo.new(dur * 0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { [f[2]] = bases[i] })
            state.tws[#state.tws + 1] = tw
            tw:Play()
        end
    end)
    return function()
        if state.done then return end
        state.done = true
        pcall(task.cancel, state.thread)
        for _, tw in ipairs(state.tws) do tw:Cancel() end
        obj.Position = home
        for i, f in ipairs(fades) do f[1][f[2]] = bases[i] end
    end
end

local function FitText(label, minSize, scaleFn)
    minSize = minSize or 9
    local base = label.TextSize
    local busy, pending = false, false
    local lastW, lastText
    local function fit()
        if busy then return end
        local w = label.AbsoluteSize.X
        if w <= 0 then return end
        w = w / math.max(scaleFn and scaleFn() or 1, 0.01)
        local text = label.RichText and Plain(label.Text) or label.Text
        if lastText == text and lastW and math.abs(lastW - w) < 1.5 then return end
        lastW, lastText = w, text
        busy = true
        local function width(sz)
            return TextService:GetTextSize(text, sz, label.Font, Vector2.new(10000, 1000)).X
        end
        local size = base
        while size > minSize and width(size) > w do
            size = size - 1
        end
        if label.TextSize ~= size then label.TextSize = size end
        local trunc = width(size) > w and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None
        if label.TextTruncate ~= trunc then label.TextTruncate = trunc end
        busy = false
    end
    local function schedule()
        if pending then return end
        pending = true
        task.defer(function()
            pending = false
            fit()
        end)
    end
    label:GetPropertyChangedSignal("Text"):Connect(schedule)
    label:GetPropertyChangedSignal("AbsoluteSize"):Connect(schedule)
    task.defer(fit)
end

local function Corner(o, r)
    return New("UICorner", { CornerRadius = UDim.new(0, r), Parent = o })
end

local function Stroke(o, tr, th, col)
    return New("UIStroke", {
        Color = col or Theme.Border,
        Transparency = tr or 0.72,
        Thickness = th or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = o,
    })
end

local function FadeImage(img)
    local st = { armed = true, ready = false, tok = 0 }
    img.ImageTransparency = 1
    local function show()
        if st.armed and st.ready and img.Parent then
            Tween(img, 0.45, { ImageTransparency = 0 }, Enum.EasingStyle.Quint)
        end
    end
    function st.watch()
        st.ready = false
        if st.armed then
            Stop(img)
            img.ImageTransparency = 1
        end
        task.spawn(function()
            local waited = 0
            while img.Parent and waited < 10 and not (img.Image ~= "" and img.IsLoaded) do
                waited = waited + 0.1
                task.wait(0.1)
            end
            if not img.Parent then return end
            st.ready = true
            show()
        end)
    end
    function st.reveal(delay)
        st.tok = st.tok + 1
        local my = st.tok
        st.armed = false
        Stop(img)
        img.ImageTransparency = 1
        task.delay((delay or 0) + 0.12, function()
            if st.tok ~= my then return end
            st.armed = true
            show()
        end)
    end
    return st
end

local function Equalizer(parent, h)
    local holder = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(13, h), Parent = parent })
    local bars, tws = {}, {}
    local speeds, peaks = {0.42, 0.56, 0.48}, {1, 0.65, 0.85}
    local running = false
    local eq = { frame = holder }
    function eq.set(on)
        on = on == true and MotionEnabled
        if running == on then return end
        running = on
        if on and #bars == 0 then
            for i = 1, 3 do
                bars[i] = New("Frame", {
                    AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, (i - 1) * 5, 1, 0),
                    Size = UDim2.fromOffset(3, 3), BackgroundColor3 = Theme.Accent,
                    BorderSizePixel = 0, Parent = holder,
                })
                Corner(bars[i], 1)
            end
        end
        for i, bar in ipairs(bars) do
            if tws[i] then tws[i]:Cancel(); tws[i] = nil end
            bar.Size = UDim2.fromOffset(3, 3)
            if on then
                local tw = TweenService:Create(bar,
                    TweenInfo.new(speeds[i], Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, (i - 1) * 0.11),
                    { Size = UDim2.fromOffset(3, math.floor(h * peaks[i])) })
                tws[i] = tw; tw:Play()
            end
        end
    end
    holder.Destroying:Connect(function()
        for _, tw in pairs(tws) do tw:Cancel() end
        table.clear(tws)
    end)
    return eq
end

local function Safe(cb, ...)
    if type(cb) ~= "function" then return end
    local args = table.pack(...)
    task.spawn(function()
        local ok, err = pcall(cb, table.unpack(args, 1, args.n))
        if not ok and vThiagoLibrary.Debug then
            warn("[vThiago] " .. tostring(err))
        end
    end)
end

local function ToKey(v)
    if typeof(v) == "EnumItem" then return v end
    if type(v) == "string" then
        local ok, k = pcall(function() return Enum.KeyCode[v] end)
        if ok and k then return k end
    end
    return Enum.KeyCode.Unknown
end

local function CopyText(text)
    local fn = setclipboard or toclipboard
    if fn then return (pcall(fn, tostring(text))) end
    return false
end

local function Hover(btn, base, over)
    btn.MouseEnter:Connect(function() Tween(btn, 0.12, { BackgroundColor3 = over }) end)
    btn.MouseLeave:Connect(function() Tween(btn, 0.12, { BackgroundColor3 = base }) end)
end

local function HoverEl(target, bg, base, over)
    local st = bg:FindFirstChildOfClass("UIStroke")
    target.MouseEnter:Connect(function()
        Tween(bg, 0.12, { BackgroundColor3 = over })
        if st then Tween(st, 0.14, { Transparency = 0.45 }) end
    end)
    target.MouseLeave:Connect(function()
        Tween(bg, 0.16, { BackgroundColor3 = base })
        if st then Tween(st, 0.18, { Transparency = 0.72 }) end
    end)
end

local function SinkOn()
    ContextActionService:BindActionAtPriority("vThiagoSink", function()
        return Enum.ContextActionResult.Sink
    end, false, Enum.ContextActionPriority.High.Value, Enum.UserInputType.MouseMovement, Enum.UserInputType.Touch)
end

local function SinkOff()
    pcall(function() ContextActionService:UnbindAction("vThiagoSink") end)
end

local IconsLib
do
    local ICONS_CACHE = "vThiagoHub_IconsCache.lua"
    local function tryLoad(code)
        if type(code) ~= "string" or #code == 0 then return nil end
        local fn = loadstring(code)
        if not fn then return nil end
        local ok, res = pcall(fn)
        if ok and type(res) == "table" and type(res.Icon) == "function" then return res end
        return nil
    end
    if isfile and readfile then
        local okF, exists = pcall(isfile, ICONS_CACHE)
        if okF and exists then
            local okR, code = pcall(readfile, ICONS_CACHE)
            if okR then IconsLib = tryLoad(code) end
        end
    end
    if not IconsLib then
        for _, url in ipairs({
            "https://raw.githubusercontent.com/Footagesus/Icons/main/Main-v2.lua",
            "https://raw.githubusercontent.com/Footagesus/Icons/main/Main.lua",
        }) do
            local okG, code = pcall(function() return game:HttpGet(url) end)
            if okG then
                local res = tryLoad(code)
                if res then
                    IconsLib = res
                    if writefile then pcall(writefile, ICONS_CACHE, code) end
                    break
                end
            end
        end
    end
    if IconsLib then
        pcall(function()
            if IconsLib.SetIconsType then IconsLib.SetIconsType("lucide") end
        end)
    end
end

local ImageCache, ImagePending, IconCache = {}, {}, {}

local function Hash(s)
    local h = 5381
    for i = 1, #s do
        h = (h * 33 + s:byte(i)) % 4294967296
    end
    return string.format("%08x", h)
end

local function ImageExt(data)
    if data:sub(1, 4) == "\137PNG" then return "png"
    elseif data:sub(1, 3) == "\255\216\255" then return "jpg"
    elseif data:sub(1, 4) == "RIFF" and data:sub(9, 12) == "WEBP" then return "webp"
    elseif data:sub(1, 3) == "GIF" then return "gif"
    end
    return "png"
end

local function HttpBody(url)
    local req = request or http_request or (syn and syn.request) or (http and http.request)
    if req then
        local ok, res = pcall(req, { Url = url, Method = "GET" })
        if ok and type(res) == "table" and type(res.Body) == "string" and #res.Body > 0 then
            return res.Body
        end
    end
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok and type(body) == "string" and #body > 0 then return body end
    return nil
end

local function FileAsset(path)
    local getAsset = getcustomasset or getsynasset
    if not getAsset then return nil end
    local ok, res = pcall(getAsset, path)
    if ok and type(res) == "string" and res ~= "" then return res end
    return nil
end

local function ResolveImage(src, onReady)
    if type(src) == "number" then return "rbxassetid://" .. tostring(math.floor(src)) end
    if type(src) ~= "string" then return nil, false end
    src = src:match("^%s*(.-)%s*$")
    if src == "" then return nil, false end
    if src:match("^%d+$") then return "rbxassetid://" .. src end
    if src:match("^rbx%a*://") then return src end
    local lower = src:lower()
    if lower:match("^https?://[%w%.%-]*roblox%.com/") then return src end
    if lower:match("^https?://") then
        if ImageCache[src] then return ImageCache[src] end
        if not (writefile and (getcustomasset or getsynasset)) then return nil, false end
        local list = ImagePending[src]
        if list then
            if onReady then table.insert(list, onReady) end
            return nil, true
        end
        list = {}
        if onReady then table.insert(list, onReady) end
        ImagePending[src] = list
        task.spawn(function()
            local asset
            local body = HttpBody(src)
            if body then
                local folder = "vThiagoHub_Images"
                pcall(function()
                    if makefolder and isfolder and not isfolder(folder) then makefolder(folder) end
                end)
                local path = folder .. "/" .. Hash(src) .. "." .. ImageExt(body)
                if pcall(writefile, path, body) then
                    asset = FileAsset(path)
                end
            end
            ImagePending[src] = nil
            if asset then
                ImageCache[src] = asset
                for _, cb in ipairs(list) do pcall(cb, asset) end
            end
        end)
        return nil, true
    end
    if isfile and (src:find("[/\\]") or src:match("%.%a%a%a%a?$")) then
        local okf, exists = pcall(isfile, src)
        if okf and exists then
            local asset = FileAsset(src)
            if asset then return asset end
        end
    end
    return nil, false
end

local function SetImage(img, src)
    local asset, pending = ResolveImage(src, function(res)
        pcall(function() img.Image = res end)
    end)
    if asset then
        img.Image = asset
        return true
    end
    return pending == true
end

vThiagoLibrary.ResolveImage = ResolveImage
function vThiagoLibrary:SetImage(img, src) return SetImage(img, src) end

local AssetCache, AssetPending = ImageCache, ImagePending
local AssetQueue, AssetRunning = {}, 0

local function Thumbnail(id, size)
    return "rbxthumb://type=Asset&id=" .. id .. "&w=" .. size .. "&h=" .. size
end

local function PumpAssets()
    while AssetRunning < 2 and #AssetQueue > 0 do
        local job = table.remove(AssetQueue, 1)
        AssetRunning = AssetRunning + 1
        task.spawn(function()
            local ok, url, resolved = pcall(job.Work)
            AssetRunning = AssetRunning - 1
            job.Done(ok and url or nil, ok and resolved or false)
            PumpAssets()
        end)
    end
end

local function LoadImageId(src, onReady)
    local id = tostring(src or ""):match("^%s*(%d+)%s*$")
    if not id then
        local asset, pending = ResolveImage(src, onReady)
        if asset then onReady(asset) elseif not pending then onReady(src) end
        return
    end
    if AssetCache[id] then onReady(AssetCache[id]); return end
    if AssetPending[id] then
        table.insert(AssetPending[id], onReady)
        return
    end
    AssetPending[id] = { onReady }
    table.insert(AssetQueue, {
        Work = function()
            local direct = "rbxassetid://" .. id
            local provider = game:GetService("ContentProvider")
            local probe = Instance.new("ImageLabel")
            probe.Image = direct
            local success = false
            pcall(function()
                provider:PreloadAsync({ probe }, function(_, status)
                    if status == Enum.AssetFetchStatus.Success then success = true end
                end)
            end)
            success = success or probe.IsLoaded
            probe:Destroy()
            if success then return direct, true end
            local ok, objects = pcall(function() return game:GetObjects(direct) end)
            local texture
            if ok and type(objects) == "table" then
                for _, object in ipairs(objects) do
                    if not texture then
                        if object:IsA("Decal") or object:IsA("Texture") then texture = object.Texture
                        elseif object:IsA("ImageLabel") or object:IsA("ImageButton") then texture = object.Image end
                        if texture == "" then texture = nil end
                    end
                    pcall(function() object:Destroy() end)
                end
            end
            return texture or Thumbnail(id, 420), texture ~= nil
        end,
        Done = function(url, resolved)
            local callbacks = AssetPending[id] or {}
            AssetPending[id] = nil
            url = url or Thumbnail(id, 420)
            if resolved then AssetCache[id] = url end
            for _, callback in ipairs(callbacks) do pcall(callback, url) end
        end,
    })
    PumpAssets()
end
vThiagoLibrary.LoadImageId = LoadImageId

local function ApplyIcon(img, name)
    if type(name) ~= "string" and type(name) ~= "number" then return false end
    if name == "" then return false end
    local asset, pending = ResolveImage(name, function(res)
        pcall(function() img.Image = res end)
    end)
    if asset then
        img.Image = asset
        img.ImageColor3 = Color3.fromRGB(255, 255, 255)
        return true
    end
    if pending then
        img.ImageColor3 = Color3.fromRGB(255, 255, 255)
        return true
    end
    if type(name) ~= "string" or not IconsLib then return false end
    local cached = IconCache[name]
    if cached == nil then
        local function lookup(...)
            local args = table.pack(...)
            local ok, data = pcall(function() return IconsLib.Icon(table.unpack(args, 1, args.n)) end)
            if ok and type(data) == "table" and data[1] then return data end
            return nil
        end
        local data = lookup(name)
        if not data then
            local kind, nm = name:match("^([%w%-_]+):(.+)$")
            if kind then data = lookup(nm, kind) end
        end
        IconCache[name] = data or false
        cached = IconCache[name]
    end
    if cached then
        img.Image = cached[1]
        local d = cached[2]
        if type(d) == "table" and d.ImageRectPosition then
            img.ImageRectOffset = d.ImageRectPosition
            img.ImageRectSize = d.ImageRectSize
        end
        return true
    end
    return false
end

local function DrawBar(parent, w, h, rot)
    return New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(w, h),
        Rotation = rot or 0,
        BackgroundColor3 = Theme.Text,
        BorderSizePixel = 0,
        Parent = parent,
    }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
end

local function DrawBox(parent, size, ox, oy)
    local b = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, ox or 0, 0.5, oy or 0),
        Size = UDim2.fromOffset(size, size),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = parent,
    })
    Corner(b, 2)
    New("UIStroke", { Color = Theme.Text, Thickness = 1.4, Parent = b })
    return b
end

local function BuildIcon(holder, kind, px)
    for _, c in ipairs(holder:GetChildren()) do c:Destroy() end
    local names = {
        min = "minus",
        max = "maximize",
        restore = "minimize",
        close = "x",
        chevron = "chevron-down",
        copy = "copy",
        check = "check",
        search = "search",
        globe = "globe",
        languages = "languages",
    }
    local size = px or 15
    local img = New("ImageLabel", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(size, size),
        ImageColor3 = Theme.Sub,
        Parent = holder,
    })
    if ApplyIcon(img, names[kind] or kind) then
        return img
    end
    img:Destroy()
    if kind == "min" then
        DrawBar(holder, 11, 1.8)
    elseif kind == "max" then
        DrawBox(holder, 10)
    elseif kind == "restore" or kind == "copy" then
        DrawBox(holder, 8, 2, -2)
        DrawBox(holder, 8, -2, 2)
    elseif kind == "close" then
        DrawBar(holder, 13, 1.8, 45)
        DrawBar(holder, 13, 1.8, -45)
    elseif kind == "chevron" then
        local a = DrawBar(holder, 7, 1.8, 40)
        a.Position = UDim2.new(0.5, -2.5, 0.5, 0)
        local b = DrawBar(holder, 7, 1.8, -40)
        b.Position = UDim2.new(0.5, 2.5, 0.5, 0)
    elseif kind == "check" then
        local a = DrawBar(holder, 5, 1.8, 45)
        a.Position = UDim2.new(0.5, -3, 0.5, 1.5)
        local b = DrawBar(holder, 9, 1.8, -45)
        b.Position = UDim2.new(0.5, 1.5, 0.5, 0)
    end
end

function vThiagoLibrary:CreateWindow(cfg)
    cfg = cfg or {}
    table.clear(AnimTweens)
    MotionEnabled = cfg.Transitions ~= false and (cfg.Animations ~= false or cfg.Transitions == true)
    AnimOn = cfg.Animations == true and MotionEnabled
    Booting = true

    do
        local t = cfg.Theme
        if type(t) == "string" then
            t = vThiagoLibrary.Themes[t]
        end
        for k, v in pairs(DefaultTheme) do
            Theme[k] = v
        end
        for k, v in pairs(t or {}) do
            Theme[k] = v
        end
        if typeof(cfg.Color) == "Color3" then
            Theme.Accent = cfg.Color
            Theme.Gold = cfg.Color
        end
    end

    for k, v in pairs(cfg.Fonts or {}) do
        Fonts[k] = v
    end

    local TopCfg = cfg.Topbar or {}
    local TopH = TopCfg.Height or 48
    local ER = cfg.ElementsRadius or 8
    local TitleText = cfg.Title or "vThiagoHub"
    local VersionText = cfg.Version or "v1.0"
    local AuthorText = cfg.Author
    if AuthorText == nil then
        AuthorText = ""
    end
    if AuthorText == false then
        AuthorText = ""
    end

    local BackgroundSrc = cfg.Background or "https://raw.githubusercontent.com/nexvyrr/funds-/main/interfaz.jpg"
    local BackgroundTr = cfg.BackgroundImageTransparency or 0.35
    local DefaultSize = cfg.Size or UDim2.fromOffset(660, 440)
    local MinSize = cfg.MinSize or Vector2.new(540, 340)
    local MaxSize = cfg.MaxSize or Vector2.new(880, 580)
    local AutoScale = cfg.AutoScale ~= false
    local ToggleKey = cfg.ToggleKey or Enum.KeyCode.RightShift
    local NotifyPos = cfg.NotifyPosition or "BottomRight"

    local Window = {
        Tabs = {},
        Conns = {},
        Hidden = false,
        Maximized = false,
        Destroyed = false,
        NotificationsEnabled = cfg.Notifications ~= false,
        _cb = { Open = {}, Close = {}, Destroy = {} },
        _toggles = {},
        _dd = {},
        _booting = true,
        _deferOpen = cfg.DeferOpen == true,
        _lazyTabs = cfg.LazyTabs == true,
        _searchQuery = "",
    }

    function Window:SetNotifications(enabled)
        Window.NotificationsEnabled = enabled ~= false
    end

    pcall(function()
        for _, p in ipairs({ CoreGui, LocalPlayer:FindFirstChild("PlayerGui") }) do
            local old = p and p:FindFirstChild("VTHIAGOHUB_UI")
            if old then old:Destroy() end
        end
        if gethui then
            local old = gethui():FindFirstChild("VTHIAGOHUB_UI")
            if old then old:Destroy() end
        end
    end)

    local Gui = New("ScreenGui", {
        Name = "VTHIAGOHUB_UI",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        DisplayOrder = 999,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    local okParent = pcall(function()
        Gui.Parent = (gethui and gethui()) or CoreGui
    end)
    if not okParent or not Gui.Parent then
        Gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
    end
    Window.Gui = Gui
    vThiagoLibrary.LastWindow = Window

    local function Conn(signal, fn)
        local c = signal:Connect(fn)
        table.insert(Window.Conns, c)
        return c
    end

    local function Fire(k)
        for _, cb in ipairs(Window._cb[k]) do Safe(cb) end
    end

    local function SetAnims(on)
        for _, tw in ipairs(AnimTweens) do
            if on then tw:Play() else tw:Pause() end
        end
    end

    local function BindDrag(handle, canStart, onStart, onMove, onEnd)
        local dragging = false
        local startPos
        handle.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                if canStart and not canStart() then return end
                dragging = true
                startPos = input.Position
                SinkOn()
                if onStart then onStart(input.Position) end
                local c
                c = input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then
                        dragging = false
                        SinkOff()
                        c:Disconnect()
                        if onEnd then onEnd() end
                    end
                end)
            end
        end)
        Conn(UserInputService.InputChanged, function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                onMove(input.Position - startPos, input.Position)
            end
        end)
    end

    local Root = New("Frame", {
        Name = "vThiagoRoot",
        Visible = not Window._deferOpen,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = DefaultSize,
        BackgroundTransparency = 1,
        Parent = Gui,
    })
    local UIS = New("UIScale", { Scale = 1, Parent = Root })

    local function Fit()
        if not AutoScale or Window.Maximized or Window.Destroyed then return end
        local vp = Gui.AbsoluteSize
        if vp.X <= 0 or vp.Y <= 0 then return end
        local w, h = Root.Size.X.Offset, Root.Size.Y.Offset
        UIS.Scale = math.clamp(math.min((vp.X - 18) / math.max(w, 1), (vp.Y - 64) / math.max(h, 1)), 0.45, 1)
    end
    Conn(Gui:GetPropertyChangedSignal("AbsoluteSize"), Fit)
    task.defer(Fit)

    local function FitLabel(l, m)
        FitText(l, m, function() return UIS.Scale end)
    end

    local SHADOW, PILL = 0.52, 0.85
    local Shadow = New("ImageLabel", {
        Name = "vThiagoShadow",
        BackgroundTransparency = 1,
        Image = "rbxassetid://6014261993",
        ImageColor3 = Color3.new(0, 0, 0),
        ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 3),
        Size = UDim2.new(1, 28, 1, 28),
        ZIndex = 0,
        Parent = Root,
    })

    local Main = New("CanvasGroup", {
        Name = "vThiagoMain",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Theme.Bg,
        BorderSizePixel = 0,
        GroupTransparency = 1,
        Active = true,
        ZIndex = 1,
        Parent = Root,
    })
    Corner(Main, cfg.Radius or 12)

    local MainStroke = New("UIStroke", {
        Color = Theme.Border,
        Thickness = 1.2,
        Transparency = 0.35,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = Main,
    })

    local BgImage = New("ImageLabel", {
        Name = "vThiagoBackground",
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Image = "",
        ImageTransparency = BackgroundTr,
        ScaleType = Enum.ScaleType.Crop,
        ZIndex = 0,
        Visible = false,
        Parent = Main,
    })

    local BgOverlay = New("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Theme.Bg,
        BackgroundTransparency = 0.25,
        BorderSizePixel = 0,
        ZIndex = 0,
        Parent = Main,
    }, {
        New("UIGradient", {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.25),
                NumberSequenceKeypoint.new(0.5, 0.45),
                NumberSequenceKeypoint.new(1, 0.15),
            }),
        })
    })

    local backgroundSource, backgroundToken = nil, 0
    function Window:SetBackgroundTransparency(tr)
        BgImage.ImageTransparency = tr
    end
    function Window:SetBackground(src, tr)
        if Window.Destroyed then return end
        if tr ~= nil then self:SetBackgroundTransparency(tr) end
        local id = tostring(src or ""):match("^%s*(%d+)%s*$")
        local key = id or src
        if backgroundSource == key then return end
        backgroundSource = key
        backgroundToken = backgroundToken + 1
        local token = backgroundToken
        if not src or src == "" then
            BgImage.Visible = false
            BgImage.Image = ""
            return
        end
        local function apply(asset)
            if Window.Destroyed or token ~= backgroundToken or not BgImage.Parent then return end
            if type(asset) ~= "string" or asset == "" then return end
            if BgImage.Image ~= asset then BgImage.Image = asset end
            BgImage.Visible = true
        end
        if id then
            if AssetCache[id] then apply(AssetCache[id])
            else
                apply(Thumbnail(id, 420))
                LoadImageId(id, apply)
            end
        else
            local asset, pending = ResolveImage(src, apply)
            if asset then apply(asset) elseif not pending then backgroundSource = nil end
        end
    end
    Window:SetBackground(BackgroundSrc)

    -- Drag bar abajo
    local Bar = New("TextButton", {
        Name = "vThiagoDragBar",
        Text = "",
        AutoButtonColor = false,
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 1, 5),
        Size = UDim2.fromOffset(140, 22),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = Root,
    })
    local Pill = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(76, 4),
        BackgroundColor3 = Theme.Text,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = Bar,
    })
    Corner(Pill, 2)
    Bar.MouseEnter:Connect(function() if not Window.Hidden then Tween(Pill, 0.12, { BackgroundTransparency = 0.55 }) end end)
    Bar.MouseLeave:Connect(function() if not Window.Hidden then Tween(Pill, 0.16, { BackgroundTransparency = PILL }) end end)

    -- Topbar estilo RysHub
    local Top = New("Frame", {
        Name = "vThiagoTop",
        Size = UDim2.new(1, 0, 0, TopH),
        BackgroundColor3 = Theme.Bg,
        BackgroundTransparency = 0.25,
        BorderSizePixel = 0,
        Active = true,
        ZIndex = 4,
        Parent = Main,
    })
    New("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.fromScale(0, 1),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = Theme.Border,
        BackgroundTransparency = 0.45,
        BorderSizePixel = 0,
        ZIndex = 5,
        Parent = Top,
    })

    -- Sin avatar/logo de perfil en la esquina superior izquierda.

    local TitleRow = New("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(14, 7),
        Size = UDim2.new(0.45, 0, 0, 18),
        ZIndex = 5,
        Parent = Top,
    })
    New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = TitleRow,
    })

    local TitleLabel = New("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        Text = TitleText,
        RichText = true,
        Font = Fonts.Title,
        TextSize = 14,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 0,
        ZIndex = 5,
        Parent = TitleRow,
    })

    -- Badge naranja de versión (ej: v1.0)
    local VerBadge = New("Frame", {
        Size = UDim2.fromOffset(0, 16),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Visible = VersionText ~= nil and VersionText ~= "",
        LayoutOrder = 1,
        ZIndex = 5,
        Parent = TitleRow,
    })
    Corner(VerBadge, 4)
    New("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5), Parent = VerBadge })
    local VerLabel = New("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        Text = tostring(VersionText),
        Font = Fonts.Bold,
        TextSize = 10,
        TextColor3 = Color3.new(1, 1, 1),
        ZIndex = 6,
        Parent = VerBadge,
    })

    -- Se elimina la descripción secundaria del Hub.

    -- Pill central de estado (ej: "41 online" con punto verde)
    local StatusPill = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.fromOffset(88, 22),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = Theme.Panel,
        BackgroundTransparency = 0.25,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 5,
        Parent = Top,
    })
    Corner(StatusPill, 11)
    Stroke(StatusPill, 0.55, 1)
    New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = StatusPill })

    local StatusRow = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        ZIndex = 6,
        Parent = StatusPill,
    })
    New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 6),
        Parent = StatusRow,
    })
    local OnlineDot = New("Frame", {
        Size = UDim2.fromOffset(6, 6),
        BackgroundColor3 = Color3.fromHex("#4ade80"),
        BorderSizePixel = 0,
        ZIndex = 6,
        Parent = StatusRow,
    })
    Corner(OnlineDot, 3)

    local OnlineLabel = New("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        Text = cfg.OnlineText or (#Players:GetPlayers() .. " online"),
        Font = Fonts.Medium,
        TextSize = 11,
        TextColor3 = Theme.Text,
        ZIndex = 6,
        Parent = StatusRow,
    })

    function Window:SetOnlineText(txt)
        OnlineLabel.Text = tostring(txt or "")
        StatusPill.Visible = false
    end

    -- Controles derechos de la Topbar (Selector de idioma + botones ventana)
    local RightTop = New("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(200, 28),
        BackgroundTransparency = 1,
        ZIndex = 5,
        Parent = Top,
    })
    New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = RightTop,
    })

    -- Selector de Idioma compacto estilo RysHub
    local languages = cfg.Languages or { "Español", "English", "Português" }
    local curLang = cfg.DefaultLanguage or languages[1] or "Español"
    local LangBtn = New("TextButton", {
        Text = "",
        AutoButtonColor = false,
        Size = UDim2.fromOffset(92, 24),
        BackgroundColor3 = Theme.Panel,
        BackgroundTransparency = 0.2,
        BorderSizePixel = 0,
        Visible = cfg.ShowLanguage ~= false,
        LayoutOrder = 1,
        ZIndex = 6,
        Parent = RightTop,
    })
    Corner(LangBtn, 6)
    Stroke(LangBtn, 0.55, 1)

    local langIc = New("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 7, 0.5, 0),
        Size = UDim2.fromOffset(12, 12),
        BackgroundTransparency = 1,
        ZIndex = 7,
        Parent = LangBtn,
    })
    BuildIcon(langIc, "languages", 12)

    local langTxt = New("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(23, 0),
        Size = UDim2.new(1, -38, 1, 0),
        Text = curLang,
        Font = Fonts.Medium,
        TextSize = 11,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 7,
        Parent = LangBtn,
    })

    local langChev = New("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -6, 0.5, 0),
        Size = UDim2.fromOffset(10, 10),
        BackgroundTransparency = 1,
        ZIndex = 7,
        Parent = LangBtn,
    })
    BuildIcon(langChev, "chevron", 10)

    local LangMenu = New("Frame", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -74, 0, TopH + 2),
        Size = UDim2.fromOffset(104, 0),
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Visible = false,
        ZIndex = 60,
        Parent = Main,
    })
    Corner(LangMenu, 7)
    Stroke(LangMenu, 0.45, 1)
    New("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), Parent = LangMenu })
    New("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = LangMenu })

    local langOpen = false
    local function toggleLangMenu(force)
        if force ~= nil then langOpen = force else langOpen = not langOpen end
        if langOpen then
            LangMenu.Visible = true
            local targetH = #languages * 24 + (#languages - 1) * 2 + 8
            Tween(LangMenu, 0.16, { Size = UDim2.fromOffset(104, targetH) })
            Tween(langChev, 0.16, { Rotation = 180 })
        else
            Tween(LangMenu, 0.14, { Size = UDim2.fromOffset(104, 0) })
            Tween(langChev, 0.14, { Rotation = 0 })
            task.delay(0.15, function()
                if not langOpen then LangMenu.Visible = false end
            end)
        end
    end

    for i, lg in ipairs(languages) do
        local opt = New("TextButton", {
            Text = tostring(lg),
            AutoButtonColor = false,
            Size = UDim2.new(1, 0, 0, 22),
            BackgroundColor3 = Theme.ElementHover,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Font = Fonts.Medium,
            TextSize = 11,
            TextColor3 = lg == curLang and Theme.Accent or Theme.Text,
            LayoutOrder = i,
            ZIndex = 61,
            Parent = LangMenu,
        })
        Corner(opt, 5)
        opt.MouseEnter:Connect(function() Tween(opt, 0.1, { BackgroundTransparency = 0.2 }) end)
        opt.MouseLeave:Connect(function() Tween(opt, 0.1, { BackgroundTransparency = 1 }) end)
        opt.MouseButton1Click:Connect(function()
            Window:SetLanguage(lg)
            toggleLangMenu(false)
            Safe(cfg.OnLanguageChange, lg)
        end)
    end

    -- Traducciones: cfg.Translations = { ["Texto original"] = { ["Español"]="...", English="...", ["Português"]="..." } }
    local TranslationTable = cfg.Translations or {}
    local OriginalText = setmetatable({}, { __mode = "k" })

    local BuiltinTranslations = {
        ["Search"] = { ["Español"] = "Buscar", ["Português"] = "Pesquisar" },
        ["Settings"] = { ["Español"] = "Ajustes", ["Português"] = "Configurações" },
        ["General"] = { ["Español"] = "General", ["Português"] = "Geral" },
        ["Combat"] = { ["Español"] = "Combate", ["Português"] = "Combate" },
        ["Hub"] = { ["Español"] = "Hub", ["Português"] = "Hub" },
        ["Close"] = { ["Español"] = "Cerrar", ["Português"] = "Fechar" },
        ["Open"] = { ["Español"] = "Abrir", ["Português"] = "Abrir" },
        ["Enabled"] = { ["Español"] = "Activado", ["Português"] = "Ativado" },
        ["Disabled"] = { ["Español"] = "Desactivado", ["Português"] = "Desativado" },
        ["Select"] = { ["Español"] = "Seleccionar", ["Português"] = "Selecionar" },
        ["Language"] = { ["Español"] = "Idioma", ["Português"] = "Idioma" },
    }

    local function TranslateText(source, language)
        local entry = TranslationTable[source] or BuiltinTranslations[source]
        if type(entry) == "string" then return entry end
        if type(entry) == "table" then
            return entry[language] or entry[language == "Português" and "Portuguese" or language]
                or entry[language == "Español" and "Spanish" or language]
                or source
        end
        return source
    end

    local function RegisterText(obj)
        if not (obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox")) then return end
        if OriginalText[obj] == nil then OriginalText[obj] = obj.Text end
        obj.Text = TranslateText(OriginalText[obj], curLang)
    end

    for _, obj in ipairs(Main:GetDescendants()) do RegisterText(obj) end
    Main.DescendantAdded:Connect(function(obj)
        task.defer(function()
            if obj.Parent then RegisterText(obj) end
        end)
    end)

    function Window:SetLanguage(language)
        if language ~= "Español" and language ~= "English" and language ~= "Português" then return false end
        curLang = language
        langTxt.Text = language
        for _, obj in ipairs(Main:GetDescendants()) do
            if OriginalText[obj] ~= nil and obj.Parent then
                obj.Text = TranslateText(OriginalText[obj], curLang)
            end
        end
        for _, ch in ipairs(LangMenu:GetChildren()) do
            if ch:IsA("TextButton") then
                ch.TextColor3 = ch.Text == curLang and Theme.Accent or Theme.Text
            end
        end
        return true
    end

    LangBtn.MouseEnter:Connect(function() Tween(LangBtn, 0.12, { BackgroundColor3 = Theme.ElementHover }) end)
    LangBtn.MouseLeave:Connect(function() Tween(LangBtn, 0.12, { BackgroundColor3 = Theme.Panel }) end)
    LangBtn.MouseButton1Click:Connect(function() toggleLangMenu() end)

    local function CtrlButton(order, kind, hoverColor, hoverTr)
        local b = New("TextButton", {
            Text = "",
            AutoButtonColor = false,
            Size = UDim2.fromOffset(24, 24),
            BackgroundColor3 = Theme.Text,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            LayoutOrder = order,
            ZIndex = 6,
            Parent = RightTop,
        })
        Corner(b, 6)
        local holder = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = b })
        BuildIcon(holder, kind, 13)
        b.MouseEnter:Connect(function()
            b.BackgroundColor3 = hoverColor or Theme.Text
            Tween(b, 0.12, { BackgroundTransparency = hoverTr or 0.85 })
        end)
        b.MouseLeave:Connect(function()
            Tween(b, 0.12, { BackgroundTransparency = 1 })
        end)
        return b, holder
    end

    local BtnMin = CtrlButton(2, "min")
    local BtnClose = CtrlButton(3, "close", Theme.Danger, 0.65)

    local tagCount = 1
    function Window:Tag(c)
        c = type(c) == "string" and { Title = c } or c or {}
        local col = c.Color or Theme.Accent
        tagCount = tagCount + 1
        local chip = New("Frame", {
            Size = UDim2.fromOffset(0, 16),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = col,
            BackgroundTransparency = 0.15,
            BorderSizePixel = 0,
            LayoutOrder = tagCount,
            ZIndex = 5,
            Parent = TitleRow,
        })
        Corner(chip, 4)
        New("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5), Parent = chip })
        local l = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(0, 0, 1, 0),
            AutomaticSize = Enum.AutomaticSize.X,
            Text = c.Title or "TAG",
            Font = Fonts.Bold,
            TextSize = 10,
            TextColor3 = Color3.new(1, 1, 1),
            ZIndex = 6,
            Parent = chip,
        })
        local obj = {}
        function obj:SetTitle(t) l.Text = tostring(t or "") end
        function obj:SetColor(cc) chip.BackgroundColor3 = cc end
        function obj:Destroy() chip:Destroy() end
        return obj
    end

    function Window:SetTitle(t) TitleLabel.Text = t or "" end
    function Window:SetVersion(v)
        VerLabel.Text = tostring(v or "")
        VerBadge.Visible = VerLabel.Text ~= ""
    end
    function Window:SetAuthor(t) end -- Descripción secundaria desactivada.

    -- Cuerpo principal: Sidebar izquierda + Contenido derecha
    local SIDEBAR = cfg.SideBarWidth or 178
    local Body = New("Frame", {
        Position = UDim2.fromOffset(0, TopH),
        Size = UDim2.new(1, 0, 1, -TopH),
        BackgroundTransparency = 1,
        ZIndex = 2,
        Parent = Main,
    })

    local SidebarPanel = New("Frame", {
        Name = "vThiagoSidebar",
        Size = UDim2.new(0, SIDEBAR, 1, 0),
        BackgroundColor3 = Theme.Bg,
        BackgroundTransparency = 0.25,
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = Body,
    })

    -- Barra de búsqueda fija arriba de la sidebar (como "Search..." en RysHub)
    local SearchWrap = New("Frame", {
        Size = UDim2.new(1, 0, 0, 42),
        BackgroundTransparency = 1,
        ZIndex = 3,
        Parent = SidebarPanel,
    })
    local SearchBoxFrame = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(1, -16, 0, 28),
        BackgroundColor3 = Theme.Panel,
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = SearchWrap,
    })
    Corner(SearchBoxFrame, 7)
    local searchStroke = Stroke(SearchBoxFrame, 0.55, 1)

    local searchIc = New("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 9, 0.5, 0),
        Size = UDim2.fromOffset(13, 13),
        BackgroundTransparency = 1,
        ZIndex = 4,
        Parent = SearchBoxFrame,
    })
    BuildIcon(searchIc, "search", 13)

    local SearchInput = New("TextBox", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(28, 0),
        Size = UDim2.new(1, -34, 1, 0),
        Text = "",
        PlaceholderText = cfg.SearchPlaceholder or "Search...",
        PlaceholderColor3 = Theme.Muted,
        Font = Fonts.Body,
        TextSize = 12,
        TextColor3 = Theme.Text,
        ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 4,
        Parent = SearchBoxFrame,
    })

    SearchInput.Focused:Connect(function()
        Tween(searchStroke, 0.15, { Color = Theme.Accent, Transparency = 0.2 })
    end)
    SearchInput.FocusLost:Connect(function()
        Tween(searchStroke, 0.15, { Color = Theme.Border, Transparency = 0.55 })
    end)

    local TabList = New("ScrollingFrame", {
        Position = UDim2.fromOffset(0, 42),
        Size = UDim2.new(1, 0, 1, -42),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = Theme.Border,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ZIndex = 3,
        Parent = SidebarPanel,
    })
    New("UIPadding", {
        PaddingTop = UDim.new(0, 2),
        PaddingBottom = UDim.new(0, 14),
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8),
        Parent = TabList,
    })
    New("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = TabList })

    -- Línea divisoria vertical
    New("Frame", {
        Position = UDim2.fromOffset(SIDEBAR, 0),
        Size = UDim2.new(0, 1, 1, 0),
        BackgroundColor3 = Theme.Border,
        BackgroundTransparency = 0.45,
        BorderSizePixel = 0,
        ZIndex = 4,
        Parent = Body,
    })

    local Pages = New("Frame", {
        Position = UDim2.fromOffset(SIDEBAR + 1, 0),
        Size = UDim2.new(1, -(SIDEBAR + 1), 1, 0),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        ZIndex = 2,
        Parent = Body,
    })

    -- Filtrado en tiempo real de tabs y elementos
    local function applySearchFilter(q)
        q = string.lower((q or ""):match("^%s*(.-)%s*$"))
        Window._searchQuery = q
        for _, tab in ipairs(Window.Tabs) do
            local tabMatches = q == "" or string.find(string.lower(tab._titleText or ""), q, 1, true) ~= nil
            local anySlotMatch = false
            for _, sl in ipairs(tab._slots) do
                if sl.searchText then
                    local hit = q == "" or tabMatches or string.find(sl.searchText, q, 1, true) ~= nil
                    sl.slot.Visible = hit
                    if hit then anySlotMatch = true end
                end
            end
            if tab._btn then
                tab._btn.Visible = (q == "" or tabMatches or anySlotMatch)
            end
        end
    end

    SearchInput:GetPropertyChangedSignal("Text"):Connect(function()
        applySearchFilter(SearchInput.Text)
    end)

    -- Resize Grip
    local Grip = New("TextButton", {
        Name = "vThiagoResize",
        Text = "",
        AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.fromScale(1, 1),
        Size = UDim2.fromOffset(26, 26),
        BackgroundTransparency = 1,
        ZIndex = 20,
        Parent = Main,
    })
    local GripClip = New("Frame", {
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -3, 1, -3),
        Size = UDim2.fromOffset(11, 11),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        ZIndex = 20,
        Parent = Grip,
    })
    local GripArc = New("Frame", {
        Position = UDim2.fromOffset(-9, -9),
        Size = UDim2.fromOffset(18, 18),
        BackgroundTransparency = 1,
        ZIndex = 20,
        Parent = GripClip,
    })
    Corner(GripArc, 9)
    local GripStroke = New("UIStroke", {
        Color = Theme.Sub,
        Thickness = 1.4,
        Transparency = 0.65,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = GripArc,
    })

    local busy = false
    do
        local startSize, startPos
        BindDrag(Grip, function()
            return not Window.Maximized and not Window.Hidden and not busy
        end, function()
            startSize = Vector2.new(Root.Size.X.Offset, Root.Size.Y.Offset)
            startPos = Root.Position
            Tween(GripStroke, 0.12, { Transparency = 0.2 })
        end, function(d)
            local vp = Gui.AbsoluteSize
            local sc = UIS.Scale
            local w = math.clamp(startSize.X + d.X / sc, MinSize.X, math.max(MinSize.X, math.min(MaxSize.X, (vp.X - 20) / sc)))
            local h = math.clamp(startSize.Y + d.Y / sc, MinSize.Y, math.max(MinSize.Y, math.min(MaxSize.Y, (vp.Y - 70) / sc)))
            Root.Size = UDim2.fromOffset(w, h)
            Root.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + (w - startSize.X) * sc / 2,
                startPos.Y.Scale,
                startPos.Y.Offset + (h - startSize.Y) * sc / 2
            )
        end, function()
            Tween(GripStroke, 0.16, { Transparency = 0.65 })
        end)
    end

    -- Arrastrar ventana desde Topbar o DragBar
    do
        local startPos
        local function onStart()
            startPos = Root.Position
            Tween(Pill, 0.12, { BackgroundTransparency = 0.4 })
        end
        local function onMove(d)
            local vp = Gui.AbsoluteSize
            local sz = Root.AbsoluteSize
            local cx = startPos.X.Scale * vp.X + startPos.X.Offset + d.X
            local cy = startPos.Y.Scale * vp.Y + startPos.Y.Offset + d.Y
            local loX = 80 - sz.X / 2
            local hiX = math.max(loX, vp.X - 80 + sz.X / 2)
            local loY = sz.Y / 2 + 4
            local hiY = math.max(loY, vp.Y - 120 + sz.Y / 2)
            local fx = math.clamp(cx, loX, hiX)
            local fy = math.clamp(cy, loY, hiY)
            Root.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + d.X + (fx - cx),
                startPos.Y.Scale,
                startPos.Y.Offset + d.Y + (fy - cy)
            )
        end
        local function onEnd()
            Tween(Pill, 0.18, { BackgroundTransparency = PILL })
        end
        local function can()
            return not Window.Maximized and not Window.Hidden and not busy
        end
        BindDrag(Top, can, onStart, onMove, onEnd)
        BindDrag(Bar, can, onStart, onMove, onEnd)
    end

    -- Botón flotante para restaurar en móvil
    local FLOAT_W = cfg.FloatWidth or 146
    local FLOAT_H = cfg.FloatHeight or 36
    local Float = New("CanvasGroup", {
        Name = "vThiagoFloat",
        Active = true,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0, 88),
        Size = UDim2.fromOffset(0, 0),
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
        GroupTransparency = 1,
        Visible = false,
        ZIndex = 5,
        Parent = Gui,
    })
    Corner(Float, FLOAT_H)
    local floatStroke = Stroke(Float, 0.2, 1.3, Theme.Accent)

    local floatBadge = New("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 8, 0.5, 0),
        Size = UDim2.fromOffset(22, 22),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = Float,
    })
    Corner(floatBadge, 6)
    New("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Text = cfg.LogoText or TitleText:sub(1, 1):upper(),
        Font = Fonts.Bold,
        TextSize = 13,
        TextColor3 = Color3.new(1, 1, 1),
        ZIndex = 4,
        Parent = floatBadge,
    })

    local floatLabel = New("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(36, 0),
        Size = UDim2.new(1, -60, 1, 0),
        Text = cfg.FloatText or TitleText,
        Font = Fonts.Bold,
        TextSize = 12,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 3,
        Parent = Float,
    })

    local chevFloat = New("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(12, 12),
        BackgroundTransparency = 1,
        Rotation = -90,
        ZIndex = 3,
        Parent = Float,
    })
    BuildIcon(chevFloat, "chevron", 12)

    function Window:SetFloatText(text)
        if not Window.Destroyed then floatLabel.Text = tostring(text or "") end
    end

    local transitionId = 0
    local function beginTransition(maxTime)
        transitionId = transitionId + 1
        local id = transitionId
        busy = true
        task.delay(maxTime, function()
            if transitionId == id then busy = false end
        end)
        return id
    end
    local function endTransition(id)
        if transitionId == id then busy = false end
    end

    local FLOAT_SMALL = UDim2.fromOffset(FLOAT_W * 0.65, FLOAT_H * 0.65)
    local function ShowFloat()
        Float.Visible = true
        Float.Size = FLOAT_SMALL
        Float.GroupTransparency = 1
        Tween(Float, 0.28, { Size = UDim2.fromOffset(FLOAT_W, FLOAT_H), GroupTransparency = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    end
    local function HideFloat()
        Tween(Float, 0.2, { Size = FLOAT_SMALL, GroupTransparency = 1 }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
        task.delay(0.21, function()
            if Window.Hidden then Float.Visible = false end
        end)
    end

    do
        local moved, startPos = false, nil
        BindDrag(Float, function() return not busy end, function()
            moved = false
            startPos = Float.Position
        end, function(d)
            if d.Magnitude > 6 then moved = true end
            if moved then
                local vp = Gui.AbsoluteSize
                local cx = startPos.X.Scale * vp.X + startPos.X.Offset + d.X
                local cy = startPos.Y.Scale * vp.Y + startPos.Y.Offset + d.Y
                local fx = math.clamp(cx, 30, vp.X - 30)
                local fy = math.clamp(cy, 30, vp.Y - 30)
                Float.Position = UDim2.new(
                    startPos.X.Scale,
                    startPos.X.Offset + d.X + (fx - cx),
                    startPos.Y.Scale,
                    startPos.Y.Offset + d.Y + (fy - cy)
                )
            end
        end, function()
            if not moved then Window:Restore() end
        end)
    end

    local restPos, fadeBase
    local fadeBusy, fadeTok = false, 0

    local function CloseDropdowns()
        for _, d in ipairs(Window._dd) do
            if d:IsOpen() then d:Close(true) end
        end
        if langOpen then toggleLangMenu(false) end
    end

    local function StopFade()
        Stop(Root); Stop(Main); Stop(Shadow); Stop(Pill)
    end

    local function FadeIn(t)
        fadeTok = fadeTok + 1
        local tok = fadeTok
        local base = restPos or Root.Position
        fadeBase = base
        StopFade()
        Root.Position = UDim2.new(base.X.Scale, base.X.Offset, base.Y.Scale, base.Y.Offset + 16)
        Tween(Root, t, { Position = base }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        Tween(Main, t * 0.85, { GroupTransparency = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
        Tween(Shadow, t, { ImageTransparency = SHADOW }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
        Tween(Pill, t, { BackgroundTransparency = PILL })
        fadeBusy = true
        task.delay(t + 0.03, function()
            if tok ~= fadeTok or Window.Destroyed then return end
            fadeBusy = false
            Main.GroupTransparency = 0
            Shadow.ImageTransparency = SHADOW
            Root.Position = base
        end)
    end

    local function FadeOut(t)
        fadeTok = fadeTok + 1
        restPos = fadeBusy and fadeBase or Root.Position
        fadeBusy = false
        StopFade()
        Tween(Root, t, { Position = UDim2.new(restPos.X.Scale, restPos.X.Offset, restPos.Y.Scale, restPos.Y.Offset + 14) }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
        Tween(Main, t, { GroupTransparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
        Tween(Shadow, t, { ImageTransparency = 1 }, Enum.EasingStyle.Sine)
        Tween(Pill, t * 0.6, { BackgroundTransparency = 1 })
    end

    function Window:Minimize()
        if Window.Hidden or Window.Destroyed or busy then return end
        local id = beginTransition(1.0)
        Window.Hidden = true
        CloseDropdowns()
        Fire("Close")
        for _, t in ipairs(Window.Tabs) do if t._Visibility then pcall(t._Visibility, t) end end
        FadeOut(0.18)
        task.delay(0.2, function()
            if transitionId ~= id or Window.Destroyed then return end
            StopFade()
            Main.GroupTransparency = 1
            Shadow.ImageTransparency = 1
            Pill.BackgroundTransparency = 1
            if restPos then Root.Position = restPos end
            SetAnims(false)
            Root.Visible = false
            ShowFloat()
            task.delay(0.3, function() endTransition(id) end)
        end)
    end

    function Window:Restore()
        if not Window.Hidden or Window.Destroyed or busy then return end
        local id = beginTransition(1.2)
        HideFloat()
        task.delay(0.21, function()
            if transitionId ~= id or Window.Destroyed then return end
            Window.Hidden = false
            Root.Visible = true
            SetAnims(true)
            Fire("Open")
            for _, t in ipairs(Window.Tabs) do if t._Visibility then pcall(t._Visibility, t) end end
            FadeIn(0.35)
            task.delay(0.4, function() endTransition(id) end)
        end)
    end

    Conn(UserInputService.InputBegan, function(input, gp)
        if not gp and ToggleKey and input.KeyCode == ToggleKey then
            if Window.Hidden then Window:Restore() else Window:Minimize() end
        end
    end)

    function Window:Destroy()
        if Window.Destroyed then return end
        Window.Destroyed = true
        for _, t in ipairs(Window._toggles) do
            pcall(function() if t:Get() then t:Set(false) end end)
        end
        Fire("Destroy")
        SinkOff()
        for _, c in ipairs(Window.Conns) do pcall(function() c:Disconnect() end) end
        table.clear(Window.Conns)
        for _, tw in ipairs(AnimTweens) do pcall(function() tw:Cancel() end) end
        table.clear(AnimTweens)
        pcall(function() Gui:Destroy() end)
        if vThiagoLibrary.LastWindow == Window then vThiagoLibrary.LastWindow = nil end
        for k, v in pairs(DefaultTheme) do Theme[k] = v end
    end

    -- Diálogo de confirmación
    local Overlay = New("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Active = true,
        Visible = false,
        ZIndex = 100,
        Parent = Main,
    })
    local currentDialog
    local function CloseDialog()
        if not currentDialog then return end
        local d = currentDialog
        currentDialog = nil
        Overlay.Active = false
        Tween(Overlay, 0.1, { BackgroundTransparency = 1 })
        Tween(d, 0.1, { GroupTransparency = 1, Position = UDim2.new(0.5, 0, 0.5, 6) })
        task.delay(0.11, function()
            d:Destroy()
            if not currentDialog then Overlay.Visible = false end
        end)
    end

    function Window:Dialog(c)
        c = c or {}
        if currentDialog then CloseDialog() end
        Overlay.Visible = true
        Overlay.Active = true
        Tween(Overlay, 0.14, { BackgroundTransparency = 0.55 })
        local D = New("CanvasGroup", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 10),
            Size = UDim2.new(0, 280, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = Theme.Panel,
            BorderSizePixel = 0,
            GroupTransparency = 1,
            ZIndex = 101,
            Parent = Overlay,
        })
        Corner(D, 10)
        Stroke(D, 0.5)
        New("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), Parent = D })
        New("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = D })
        New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = c.Title or "",
            RichText = true,
            Font = Fonts.Heading,
            TextSize = 14,
            TextColor3 = Theme.Text,
            TextWrapped = true,
            LayoutOrder = 1,
            ZIndex = 102,
            Parent = D,
        })
        if c.Content and c.Content ~= "" then
            New("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = c.Content,
                RichText = true,
                Font = Fonts.Body,
                TextSize = 12,
                TextColor3 = Theme.Sub,
                TextWrapped = true,
                LayoutOrder = 2,
                ZIndex = 102,
                Parent = D,
            })
        end
        local btns = c.Buttons or { { Title = "OK", Primary = true } }
        local rowF = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = 3, ZIndex = 102, Parent = D })
        New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = rowF })
        local n = #btns
        for i, b in ipairs(btns) do
            local base = b.Primary and Theme.Accent or Theme.Element
            local over = b.Primary and Theme.Accent:Lerp(Color3.new(1, 1, 1), 0.15) or Theme.ElementHover
            local bt = New("TextButton", {
                Text = b.Title or "OK",
                AutoButtonColor = false,
                Size = UDim2.new(1 / n, -(8 * (n - 1)) / n, 1, 0),
                BackgroundColor3 = base,
                BorderSizePixel = 0,
                Font = Fonts.Bold,
                TextSize = 13,
                TextColor3 = b.Primary and Color3.new(1, 1, 1) or Theme.Text,
                LayoutOrder = i,
                ZIndex = 102,
                Parent = rowF,
            })
            Corner(bt, 7)
            Hover(bt, base, over)
            bt.MouseButton1Click:Connect(function()
                CloseDialog()
                Safe(b.Callback)
            end)
        end
        currentDialog = D
        Tween(D, 0.18, { GroupTransparency = 0, Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Quint)
    end

    BtnClose.MouseButton1Click:Connect(function()
        Window:Dialog({
            Title = "¿Cerrar interfaz?",
            Buttons = {
                { Title = "No" },
                { Title = "Sí", Primary = true, Callback = function() Window:Destroy() end },
            },
        })
    end)
    BtnMin.MouseButton1Click:Connect(function() Window:Minimize() end)

    -- Notificaciones
    local NP = string.lower(NotifyPos)
    local isBottom = NP:find("bottom") ~= nil
    local isRight = NP:find("right") ~= nil
    local isLeft = NP:find("left") ~= nil
    local isCenter = not isRight and not isLeft
    local NW = 230
    local edgeY = isBottom and (UserInputService.TouchEnabled and 88 or 20) or 62
    local NotifyHolder = New("Frame", {
        Name = "vThiagoNotifications",
        AnchorPoint = Vector2.new(isRight and 1 or (isLeft and 0 or 0.5), isBottom and 1 or 0),
        Position = UDim2.new(
            isRight and 1 or (isLeft and 0 or 0.5),
            isRight and -14 or (isLeft and 14 or 0),
            isBottom and 1 or 0,
            isBottom and -edgeY or edgeY
        ),
        Size = UDim2.new(0, NW, 1, -(edgeY + 20)),
        BackgroundTransparency = 1,
        ZIndex = 50,
        Parent = Gui,
    })
    New("UIListLayout", {
        VerticalAlignment = isBottom and Enum.VerticalAlignment.Bottom or Enum.VerticalAlignment.Top,
        HorizontalAlignment = isRight and Enum.HorizontalAlignment.Right or (isLeft and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Center),
        Padding = UDim.new(0, 0),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = NotifyHolder,
    })

    local notifyOrder = 0
    local activeToasts = {}
    local typeInfo = {
        info = { color = Theme.Info, icons = { "info" } },
        success = { color = Theme.Success, icons = { "check", "circle-check" } },
        warning = { color = Theme.Warning, icons = { "triangle-alert", "alert-triangle" } },
        error = { color = Theme.Danger, icons = { "circle-x", "x-circle", "x" } },
    }
    local function slideOffset()
        if isCenter then return UDim2.new(0, 0, 0, isBottom and 28 or -28) end
        return UDim2.new(isRight and 0.4 or -0.4, 0, 0, 0)
    end

    function Window:Notify(n)
        if not Window.NotificationsEnabled then return { Close = function() end } end
        n = type(n) == "string" and { Title = n } or n or {}
        local info = typeInfo[string.lower(tostring(n.Type or ""))]
        local accent = n.Color or (info and info.color) or Theme.Accent
        local dur = n.Duration or 4
        local titleText = n.Title or TitleText
        local contentText = n.Content or ""
        local TW = NW - 42 - 24
        local tH = TextService:GetTextSize(Plain(titleText), 12, Fonts.Bold, Vector2.new(TW, 1000)).Y
        local cH = contentText ~= "" and TextService:GetTextSize(Plain(contentText), 11, Fonts.Body, Vector2.new(TW, 1000)).Y or 0
        local H = math.max(40, 10 + tH + (cH > 0 and (3 + cH) or 0) + 12)
        notifyOrder = notifyOrder + 1
        local wrap = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, H + 6), LayoutOrder = notifyOrder, Parent = NotifyHolder })
        local card = New("CanvasGroup", {
            Position = slideOffset(),
            Size = UDim2.new(1, 0, 0, H),
            BackgroundColor3 = Theme.Panel,
            BorderSizePixel = 0,
            GroupTransparency = 1,
            Parent = wrap,
        })
        Corner(card, 9)
        Stroke(card, 0.55)
        New("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(40, 9),
            Size = UDim2.fromOffset(TW, tH),
            Text = titleText,
            RichText = true,
            Font = Fonts.Bold,
            TextSize = 12,
            TextColor3 = Theme.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextWrapped = true,
            ZIndex = 2,
            Parent = card,
        })
        if cH > 0 then
            New("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(40, 9 + tH + 3),
                Size = UDim2.fromOffset(TW, cH),
                Text = contentText,
                RichText = true,
                Font = Fonts.Body,
                TextSize = 11,
                TextColor3 = Theme.Sub,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Top,
                TextWrapped = true,
                ZIndex = 2,
                Parent = card,
            })
        end
        local chip = New("Frame", {
            Position = UDim2.fromOffset(10, math.floor((H - 22) / 2)),
            Size = UDim2.fromOffset(22, 22),
            BackgroundColor3 = accent,
            BackgroundTransparency = 0.82,
            BorderSizePixel = 0,
            ZIndex = 2,
            Parent = card,
        })
        Corner(chip, 6)
        local img = New("ImageLabel", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(13, 13),
            ImageColor3 = accent,
            ZIndex = 3,
            Parent = chip,
        })
        local names = {}
        if n.Icon then table.insert(names, n.Icon) end
        for _, nm in ipairs(info and info.icons or { "bell" }) do table.insert(names, nm) end
        local okIcon = false
        for _, nm in ipairs(names) do
            if ApplyIcon(img, nm) then okIcon = true; break end
        end
        if not okIcon then
            img:Destroy()
            New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(6, 6),
                BackgroundColor3 = accent,
                BorderSizePixel = 0,
                ZIndex = 3,
                Parent = chip,
            }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
        end
        local closing = false
        local obj = {}
        local function Close()
            if closing then return end
            closing = true
            for i, t in ipairs(activeToasts) do if t == obj then table.remove(activeToasts, i); break end end
            Tween(card, 0.2, { GroupTransparency = 1, Position = slideOffset() })
            task.delay(0.21, function()
                if not wrap.Parent then return end
                Tween(wrap, 0.16, { Size = UDim2.new(1, 0, 0, 0) })
                task.delay(0.17, function() wrap:Destroy() end)
            end)
        end
        obj.Close = Close
        table.insert(activeToasts, obj)
        if #activeToasts > 4 then activeToasts[1].Close() end
        Tween(card, 0.26, { GroupTransparency = 0, Position = UDim2.new(0, 0, 0, 0) }, Enum.EasingStyle.Quint)
        task.delay(dur, Close)
        return obj
    end

    local tabOrder = 0
    local function NextOrder()
        tabOrder = tabOrder + 1
        return tabOrder
    end

    local function SelectTab(tab)
        if Window.Destroyed then return end
        for _, t in ipairs(Window.Tabs) do
            if t ~= tab then t:_Deselect() end
        end
        tab:_Select()
    end

    local GLASS = cfg.GlassTransparency or 0.22
    local NoteRefs = setmetatable({}, { __mode = "k" })

    local function NoteBox(parent, titleText, text, color, order)
        local box = New("Frame", {
            Name = "vThiagoNote",
            BackgroundColor3 = Theme.Bg,
            BackgroundTransparency = 0.35,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = order or 1,
            Visible = (text ~= nil and text ~= "") or (titleText ~= nil and titleText ~= ""),
            Parent = parent,
        })
        Corner(box, 6)
        Stroke(box, 0.75)
        New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 8, 0.5, 0),
            Size = UDim2.new(0, 2, 1, -12),
            BackgroundColor3 = color or Theme.Accent,
            BorderSizePixel = 0,
            Parent = box,
        }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
        local content = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = box })
        New("UIPadding", { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 10), Parent = content })
        New("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = content })
        local tl = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = titleText or "",
            RichText = true,
            Visible = titleText ~= nil and titleText ~= "",
            Font = Fonts.Medium,
            TextSize = 13,
            TextColor3 = Theme.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            LayoutOrder = 1,
            Parent = content,
        })
        local label = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = text or "",
            RichText = true,
            Visible = text ~= nil and text ~= "",
            Font = Fonts.Body,
            TextSize = 11,
            TextColor3 = Theme.Sub,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            LayoutOrder = 2,
            Parent = content,
        })
        return box, tl, label
    end

    -- Base compacta estilo RysHub para cada tarjeta de opción
    local function ElementBase(tab, cfg, rightW, class, noLead)
        tab._order = tab._order + 1
        local slot = New("Frame", {
            Name = "vThiagoSlot",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = tab._order,
            Parent = tab.Page,
        })
        slot:SetAttribute("NexSlot", true)

        local f = New(class or "Frame", {
            Name = cfg.Title or "Element",
            BackgroundColor3 = Theme.Element,
            BackgroundTransparency = cfg.Glass ~= false and GLASS or 0,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Parent = slot,
        })
        if class == "TextButton" then
            f.Text = ""
            f.AutoButtonColor = false
        end
        Corner(f, ER)
        local fstroke = Stroke(f, 0.72, 1)

        New("UIPadding", {
            PaddingTop = UDim.new(0, 9),
            PaddingBottom = UDim.new(0, 9),
            PaddingLeft = UDim.new(0, 12),
            PaddingRight = UDim.new(0, 12),
            Parent = f,
        })
        New("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder, Parent = f })

        local row = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 1,
            Parent = f,
        })
        New("UISizeConstraint", { MinSize = Vector2.new(0, 20), Parent = row })

        local lead = 0
        if cfg.Icon and not noLead then
            local li = New("ImageLabel", {
                BackgroundTransparency = 1,
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.fromOffset(17, 17),
                ImageColor3 = Theme.Text,
                Parent = row,
            })
            if ApplyIcon(li, cfg.Icon) then
                lead = 25
            else
                li:Destroy()
            end
        end

        local holder = New("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(lead, 0),
            Size = UDim2.new(1, -(lead + (rightW > 0 and rightW + 8 or 0)), 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Parent = row,
        })
        New("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = holder })

        local title = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = cfg.Title or "",
            RichText = true,
            Visible = (cfg.Title ~= nil and cfg.Title ~= ""),
            Font = Fonts.Medium,
            TextSize = 13,
            TextColor3 = Theme.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            LayoutOrder = 1,
            Parent = holder,
        })

        local desc = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = cfg.Desc or "",
            RichText = true,
            Visible = (cfg.Desc ~= nil and cfg.Desc ~= ""),
            Font = Fonts.Body,
            TextSize = 11,
            TextColor3 = Theme.Sub,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            LayoutOrder = 2,
            Parent = holder,
        })

        if cfg.Note ~= nil and cfg.Note ~= "" then
            local box, _, label = NoteBox(f, nil, tostring(cfg.Note), cfg.NoteColor, 50)
            NoteRefs[f] = { box = box, label = label }
        end

        local searchStr = string.lower(Plain((cfg.Title or "") .. " " .. (cfg.Desc or "")))
        table.insert(tab._slots, { slot = slot, inner = f, stroke = fstroke, title = title, desc = desc, searchText = searchStr })
        return f, title, desc, row, f, f
    end

    local function Finish(obj, wrap, title, desc, cfg)
        function obj:SetTitle(t)
            title.Text = t or ""
            title.Visible = (t or "") ~= ""
        end
        function obj:SetDesc(t)
            desc.Text = t or ""
            desc.Visible = (t or "") ~= ""
        end
        function obj:SetNote(t)
            t = t or ""
            local n = NoteRefs[wrap]
            if not n then
                if t == "" then return end
                local box, _, label = NoteBox(wrap, nil, t, nil, 50)
                n = { box = box, label = label }
                NoteRefs[wrap] = n
            end
            n.label.Text = t
            n.label.Visible = t ~= ""
            n.box.Visible = t ~= ""
        end
        local host = (wrap.Parent and wrap.Parent:GetAttribute("NexSlot")) and wrap.Parent or wrap
        function obj:SetVisible(v) host.Visible = v and true or false end
        local saved, savedTr
        function obj:Lock(v)
            if v == nil then v = true end
            if v then
                if saved then return end
                saved = {}
                local function grab(d)
                    if d:IsA("GuiButton") then saved[d] = d.Active; d.Active = false
                    elseif d:IsA("TextBox") then saved[d] = d.TextEditable; d.TextEditable = false end
                end
                grab(wrap)
                for _, d in ipairs(wrap:GetDescendants()) do grab(d) end
                savedTr = wrap.BackgroundTransparency
                Tween(wrap, 0.16, { BackgroundTransparency = math.min(savedTr + 0.3, 0.9) })
                title.TextTransparency = 0.5
                desc.TextTransparency = 0.5
            elseif saved then
                for d, val in pairs(saved) do
                    if d.Parent then
                        if d:IsA("TextBox") then d.TextEditable = val else d.Active = val end
                    end
                end
                saved = nil
                Tween(wrap, 0.16, { BackgroundTransparency = savedTr or GLASS })
                title.TextTransparency = 0
                desc.TextTransparency = 0
            end
        end
        function obj:Unlock() obj:Lock(false) end
        function obj:Destroy() host:Destroy() end
        if cfg and cfg.Locked then obj:Lock(true) end
        return obj
    end

    local function AreaPicker(area, strips, scroller, onChange)
        local hitF = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = area })
        New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = hitF })
        local dragging = false
        local startY, y0
        local function xr(px)
            return math.clamp((px - area.AbsolutePosition.X) / math.max(area.AbsoluteSize.X, 1), 0, 1)
        end
        for i = 1, strips do
            local b = New("TextButton", {
                Text = "",
                AutoButtonColor = false,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 1 / strips, 0),
                LayoutOrder = i,
                ZIndex = 5,
                Parent = hitF,
            })
            b.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    dragging = true
                    startY = input.Position.Y
                    y0 = (i - 0.5) / strips
                    scroller.ScrollingEnabled = false
                    SinkOn()
                    onChange(xr(input.Position.X), y0)
                    local c
                    c = input.Changed:Connect(function()
                        if input.UserInputState == Enum.UserInputState.End then
                            dragging = false
                            scroller.ScrollingEnabled = true
                            SinkOff()
                            c:Disconnect()
                        end
                    end)
                end
            end)
        end
        Conn(UserInputService.InputChanged, function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                local y = math.clamp(y0 + (input.Position.Y - startY) / math.max(area.AbsoluteSize.Y, 1), 0, 1)
                onChange(xr(input.Position.X), y)
            end
        end)
    end

    local AttachElements
    AttachElements = function(Tab)
        -- Encabezado de sección en mayúsculas grisáceo (ej: HITBOX, LOOK, PLAYER)
        function Tab:Section(cfg)
            cfg = type(cfg) == "string" and { Title = cfg } or cfg or {}
            self._order = self._order + 1
            local h = New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 20),
                LayoutOrder = self._order,
                Parent = self.Page,
            })
            table.insert(self._slots, { slot = h })
            New("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 2), Parent = h })
            local l = New("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Text = string.upper(cfg.Title or ""),
                RichText = true,
                Font = Fonts.Heading,
                TextSize = 11,
                TextColor3 = Theme.Sub,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = h,
            })
            return {
                SetTitle = function(_, t) l.Text = string.upper(t or "") end,
                Destroy = function() h:Destroy() end,
            }
        end

        function Tab:Divider()
            self._order = self._order + 1
            local h = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 8), LayoutOrder = self._order, Parent = self.Page })
            New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.fromScale(0, 0.5),
                Size = UDim2.new(1, 0, 0, 1),
                BackgroundColor3 = Theme.Border,
                BackgroundTransparency = 0.65,
                BorderSizePixel = 0,
                Parent = h,
            })
            return { Destroy = function() h:Destroy() end }
        end

        function Tab:Space(h)
            self._order = self._order + 1
            local d = New("Frame", { Size = UDim2.new(1, 0, 0, h or 6), BackgroundTransparency = 1, LayoutOrder = self._order, Parent = self.Page })
            return { Destroy = function() d:Destroy() end }
        end

        function Tab:Label(cfg)
            cfg = type(cfg) == "string" and { Title = cfg } or cfg or {}
            local hasVal = cfg.Value ~= nil
            local f, title, desc, row, bg, wrap = ElementBase(self, cfg, hasVal and 110 or 0)
            local val
            if hasVal then
                val = New("TextLabel", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, 0, 0.5, 0),
                    Size = UDim2.fromOffset(110, 18),
                    BackgroundTransparency = 1,
                    Text = tostring(cfg.Value),
                    Font = Fonts.Medium,
                    TextSize = 12,
                    TextColor3 = cfg.Color or Theme.Sub,
                    TextXAlignment = Enum.TextXAlignment.Right,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    Parent = row,
                })
            end
            local obj = {}
            function obj:Set(v) if val then val.Text = tostring(v) end end
            function obj:Get() return val and val.Text end
            function obj:SetColor(c) if val then val.TextColor3 = c end end
            return Finish(obj, wrap, title, desc, cfg)
        end

        function Tab:Note(cfg)
            cfg = type(cfg) == "string" and { Text = cfg } or cfg or {}
            self._order = self._order + 1
            local slot = New("Frame", {
                Name = "vThiagoSlot",
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                LayoutOrder = self._order,
                Parent = self.Page,
            })
            slot:SetAttribute("NexSlot", true)
            local box, tl, label = NoteBox(slot, cfg.Title, cfg.Text or cfg.Desc or cfg.Content, cfg.Color, 1)
            box.Visible = true
            table.insert(self._slots, { slot = slot, inner = box, title = tl, desc = label })
            local obj = {}
            function obj:SetText(t)
                label.Text = t or ""
                label.Visible = (t or "") ~= ""
            end
            return Finish(obj, box, tl, label, cfg)
        end

        function Tab:Paragraph(cfg)
            cfg = cfg or {}
            if (cfg.Title == nil or cfg.Title == "") and not cfg.Buttons and cfg.Desc ~= nil and cfg.Desc ~= "" then
                return Tab.Note(self, { Text = cfg.Desc, Color = cfg.Color, Locked = cfg.Locked })
            end
            local f, title, desc, _, _, wrap = ElementBase(self, cfg, 0)
            if cfg.Buttons then
                local rowB = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 2, Parent = f })
                New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = rowB })
                for i, b in ipairs(cfg.Buttons) do
                    local bt = New("TextButton", {
                        Text = b.Title or "Botón",
                        AutoButtonColor = false,
                        Size = UDim2.new(0, 0, 1, 0),
                        AutomaticSize = Enum.AutomaticSize.X,
                        BackgroundColor3 = Theme.Panel,
                        BorderSizePixel = 0,
                        Font = Fonts.Medium,
                        TextSize = 12,
                        TextColor3 = Theme.Text,
                        LayoutOrder = i,
                        Parent = rowB,
                    })
                    Corner(bt, 6)
                    Stroke(bt, 0.65)
                    New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = bt })
                    Hover(bt, Theme.Panel, Theme.ElementHover)
                    bt.MouseButton1Click:Connect(function() Safe(b.Callback) end)
                end
            end
            return Finish({}, wrap, title, desc, cfg)
        end

        function Tab:Button(cfg)
            cfg = cfg or {}
            local primary = cfg.Variant == "Primary"
            local f, title, desc, row, bg, wrap = ElementBase(self, cfg, (cfg.Icon and 22 or 0) + (cfg.Key ~= nil and 66 or 0), "TextButton", true)
            local base, over, press = Theme.Element, Theme.ElementHover, Theme.Off
            if primary then
                base, over, press = Theme.Accent, Theme.Accent:Lerp(Color3.new(1, 1, 1), 0.14), Theme.Accent:Lerp(Color3.new(0, 0, 0), 0.15)
                bg.BackgroundColor3 = base
                bg.BackgroundTransparency = 0
                title.TextColor3 = Color3.new(1, 1, 1)
                desc.TextColor3 = Color3.fromRGB(235, 235, 240)
            end
            if cfg.Icon then
                local ic = New("ImageLabel", {
                    BackgroundTransparency = 1,
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, 0, 0.5, 0),
                    Size = UDim2.fromOffset(15, 15),
                    ImageColor3 = cfg.IconColor or (primary and Color3.new(1, 1, 1) or Theme.Sub),
                    Parent = row,
                })
                if not ApplyIcon(ic, cfg.Icon) then ic:Destroy() end
            end
            HoverEl(f, bg, base, over)
            local function trigger()
                bg.BackgroundColor3 = press
                Tween(bg, 0.2, { BackgroundColor3 = over })
                Safe(cfg.Callback)
            end
            f.MouseButton1Click:Connect(trigger)
            if cfg.Key ~= nil then
                local key = ToKey(cfg.Key)
                local listening = false
                local kb = New("TextButton", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, cfg.Icon and -24 or 0, 0.5, 0),
                    Size = UDim2.fromOffset(58, 22),
                    AutoButtonColor = false,
                    BackgroundColor3 = Theme.Panel,
                    BorderSizePixel = 0,
                    Font = Fonts.Medium,
                    TextSize = 11,
                    TextColor3 = Theme.Text,
                    Text = "",
                    Parent = row,
                })
                Corner(kb, 5)
                Stroke(kb, 0.6)
                FitLabel(kb, 9)
                local function kref()
                    kb.Text = listening and "..." or (key == Enum.KeyCode.Unknown and "None" or key.Name)
                end
                kref()
                kb.MouseButton1Click:Connect(function() listening = true; kref() end)
                Conn(UserInputService.InputBegan, function(input, gp)
                    if listening then
                        if input.UserInputType == Enum.UserInputType.Keyboard then
                            key = (input.KeyCode == Enum.KeyCode.Escape) and Enum.KeyCode.Unknown or input.KeyCode
                            listening = false
                            kref()
                        end
                        return
                    end
                    if not gp and key ~= Enum.KeyCode.Unknown and input.KeyCode == key then trigger() end
                end)
            end
            return Finish({}, wrap, title, desc, cfg)
        end

        -- Toggle estilo RysHub (con cajita opcional de keybind/icono al lado y switch naranja con bolita blanca)
        function Tab:Toggle(cfg)
            cfg = cfg or {}
            local hasKeyBox = cfg.Key ~= nil or cfg.ShowKeyBox ~= false
            local rightSpace = hasKeyBox and 68 or 38
            local f, title, desc, row, bg, wrap = ElementBase(self, cfg, rightSpace, "TextButton")
            local fstroke = bg:FindFirstChildOfClass("UIStroke")
            local state = (cfg.Value == true) or (cfg.Default == true)
            local obj = {}
            local pressed, hov = false, false
            local Q, B = Enum.EasingStyle.Quint, Enum.EasingStyle.Back

            local TW, TH, KR = 36, 18, 12
            local track = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, 0, 0.5, 0),
                Size = UDim2.fromOffset(TW, TH),
                BackgroundColor3 = Theme.Off,
                BorderSizePixel = 0,
                Parent = row,
            })
            Corner(track, 9)
            local tst = Stroke(track, 0.65, 1)

            local knob = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 3, 0.5, 0),
                Size = UDim2.fromOffset(KR, KR),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                Parent = track,
            })
            Corner(knob, 6)

            local function render(anim)
                local t = anim and 0.22 or 0
                local w = pressed and 15 or KR
                Tween(track, t, { BackgroundColor3 = state and Theme.Accent or Theme.Off }, Q)
                Tween(tst, t, { Color = state and Theme.Accent or Theme.Border, Transparency = state and 0.2 or 0.65 }, Q)
                Tween(knob, anim and (pressed and 0.1 or 0.28) or 0, {
                    Size = UDim2.fromOffset(w, KR),
                    Position = state and UDim2.new(0, TW - 3 - w, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
                }, pressed and Q or B)

                -- Tinte naranja sutil en la tarjeta cuando el toggle está activado (igual que Show Hitbox en la foto)
                Tween(bg, t, {
                    BackgroundColor3 = state and Theme.Accent:Lerp(Theme.Element, 0.84) or (hov and Theme.ElementHover or Theme.Element),
                }, Q)
                if fstroke then
                    Tween(fstroke, t, {
                        Color = state and Theme.Accent or Theme.Border,
                        Transparency = state and 0.45 or 0.72,
                    }, Q)
                end
            end

            -- Cajita cuadrada de keybind a la izquierda del switch
            if hasKeyBox then
                local key = ToKey(cfg.Key)
                local listening = false
                local kb = New("TextButton", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -(TW + 6), 0.5, 0),
                    Size = UDim2.fromOffset(22, 18),
                    AutoButtonColor = false,
                    BackgroundColor3 = Theme.Panel,
                    BorderSizePixel = 0,
                    Font = Fonts.Medium,
                    TextSize = 10,
                    TextColor3 = Theme.Sub,
                    Text = "",
                    Parent = row,
                })
                Corner(kb, 4)
                Stroke(kb, 0.6, 1)
                FitLabel(kb, 8)

                local bindDot = New("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    Size = UDim2.fromOffset(4, 4),
                    BackgroundColor3 = Theme.Sub,
                    BorderSizePixel = 0,
                    Parent = kb,
                })
                Corner(bindDot, 2)

                local function kref()
                    if listening then
                        bindDot.Visible = false
                        kb.Text = "..."
                        kb.Size = UDim2.fromOffset(32, 18)
                    elseif key == Enum.KeyCode.Unknown then
                        bindDot.Visible = true
                        kb.Text = ""
                        kb.Size = UDim2.fromOffset(22, 18)
                    else
                        bindDot.Visible = false
                        kb.Text = key.Name
                        kb.Size = UDim2.fromOffset(math.max(24, #key.Name * 7 + 8), 18)
                    end
                end
                kref()

                kb.MouseButton1Click:Connect(function()
                    listening = true
                    kref()
                end)

                Conn(UserInputService.InputBegan, function(input, gp)
                    if listening then
                        if input.UserInputType == Enum.UserInputType.Keyboard then
                            key = (input.KeyCode == Enum.KeyCode.Escape) and Enum.KeyCode.Unknown or input.KeyCode
                            listening = false
                            kref()
                        end
                        return
                    end
                    if not gp and key ~= Enum.KeyCode.Unknown and input.KeyCode == key then
                        obj:Set(not state)
                    end
                end)
            end

            f.MouseButton1Down:Connect(function() pressed = true; render(true) end)
            local function release() if pressed then pressed = false; render(true) end end
            f.MouseButton1Up:Connect(release)
            f.MouseLeave:Connect(function() hov = false; release() end)
            f.MouseEnter:Connect(function()
                hov = true
                if not state then Tween(bg, 0.12, { BackgroundColor3 = Theme.ElementHover }) end
            end)

            render(false)

            function obj:Set(v, silent)
                local nv = v and true or false
                state = nv
                render(CanAnimate())
                if not silent then Safe(cfg.Callback, state) end
            end
            function obj:Get() return state end

            f.MouseButton1Click:Connect(function() obj:Set(not state) end)
            if state then Safe(cfg.Callback, state) end
            table.insert(Window._toggles, obj)
            return Finish(obj, wrap, title, desc, cfg)
        end

        -- Slider estilo RysHub: título izquierda, cajita numérica derecha, barra naranja completa abajo
        function Tab:Slider(cfg)
            cfg = cfg or {}
            local vt = type(cfg.Value) == "table" and cfg.Value or {}
            local min, max, step = vt.Min or cfg.Min or 0, vt.Max or cfg.Max or 100, cfg.Step or 1
            local suffix = cfg.Suffix or ""
            local value = math.clamp(vt.Default or (type(cfg.Value) == "number" and cfg.Value) or cfg.Default or min, min, max)

            local f, title, desc, row, bg, wrap = ElementBase(self, cfg, 52)

            local valBox = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, 0, 0.5, 0),
                Size = UDim2.fromOffset(44, 20),
                BackgroundColor3 = Theme.Panel,
                BorderSizePixel = 0,
                Parent = row,
            })
            Corner(valBox, 5)
            Stroke(valBox, 0.55, 1)

            local valInput = New("TextBox", {
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Font = Fonts.Bold,
                TextSize = 11,
                TextColor3 = Theme.Text,
                Text = "",
                ClearTextOnFocus = false,
                Parent = valBox,
            })

            local hit = New("TextButton", {
                Text = "",
                AutoButtonColor = false,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 14),
                LayoutOrder = 2,
                Parent = f,
            })

            local track = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.fromScale(0, 0.5),
                Size = UDim2.new(1, 0, 0, 4),
                BackgroundColor3 = Theme.Off,
                BorderSizePixel = 0,
                Parent = hit,
            })
            Corner(track, 2)

            local fill = New("Frame", {
                Size = UDim2.fromScale(0, 1),
                BackgroundColor3 = Theme.Accent,
                BorderSizePixel = 0,
                Parent = track,
            })
            Corner(fill, 2)

            local knob = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0, 0.5),
                Size = UDim2.fromOffset(10, 10),
                BackgroundColor3 = Theme.Accent,
                BorderSizePixel = 0,
                ZIndex = 3,
                Parent = track,
            })
            Corner(knob, 5)

            local obj = {}
            local function fmt(v)
                return tostring(math.floor(v * 100 + 0.5) / 100) .. suffix
            end

            local function render()
                local r = (max == min) and 0 or (value - min) / (max - min)
                fill.Size = UDim2.fromScale(r, 1)
                knob.Position = UDim2.fromScale(r, 0.5)
                valInput.Text = fmt(value)
            end

            local function setValue(v, silent)
                v = math.floor((v - min) / step + 0.5) * step + min
                v = math.clamp(v, min, max)
                local changed = v ~= value
                value = v
                render()
                if changed and not silent then Safe(cfg.Callback, value) end
            end

            render()

            valInput.FocusLost:Connect(function()
                local num = tonumber((valInput.Text:gsub("[^%d%.%-]", "")))
                if num then setValue(num) else render() end
            end)

            local function fromX(x)
                local r = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
                setValue(min + r * (max - min))
            end

            HoverEl(f, bg, Theme.Element, Theme.ElementHover)
            local scroller = self.Scroller
            local dragging = false

            hit.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    dragging = true
                    scroller.ScrollingEnabled = false
                    Tween(knob, 0.12, { Size = UDim2.fromOffset(13, 13) }, Enum.EasingStyle.Back)
                    SinkOn()
                    fromX(input.Position.X)
                    local c
                    c = input.Changed:Connect(function()
                        if input.UserInputState == Enum.UserInputState.End then
                            dragging = false
                            scroller.ScrollingEnabled = true
                            Tween(knob, 0.15, { Size = UDim2.fromOffset(10, 10) })
                            SinkOff()
                            c:Disconnect()
                        end
                    end)
                end
            end)

            Conn(UserInputService.InputChanged, function(input)
                if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                    fromX(input.Position.X)
                end
            end)

            function obj:Set(v, silent) setValue(v, silent) end
            function obj:Get() return value end
            function obj:SetMin(v) min = v; setValue(value, true) end
            function obj:SetMax(v) max = v; setValue(value, true) end
            return Finish(obj, wrap, title, desc, cfg)
        end

        function Tab:Input(cfg)
            cfg = cfg or {}
            local multi = cfg.Multiline == true or cfg.Type == "Textarea"
            local f, title, desc, row, bg, wrap = ElementBase(self, cfg, multi and 0 or 120)
            local box = New("TextBox", {
                BackgroundColor3 = Theme.Panel,
                BorderSizePixel = 0,
                Text = cfg.Value or cfg.Default or "",
                PlaceholderText = cfg.Placeholder or "...",
                PlaceholderColor3 = Theme.Muted,
                Font = Fonts.Body,
                TextSize = 12,
                TextColor3 = Theme.Text,
                ClearTextOnFocus = false,
                TextXAlignment = Enum.TextXAlignment.Left,
            })
            if multi then
                box.Size = UDim2.new(1, 0, 0, cfg.Height or 64)
                box.MultiLine = true
                box.TextWrapped = true
                box.TextYAlignment = Enum.TextYAlignment.Top
                box.LayoutOrder = 2
                box.Parent = f
                New("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = box })
            else
                box.AnchorPoint = Vector2.new(1, 0.5)
                box.Position = UDim2.new(1, 0, 0.5, 0)
                box.Size = UDim2.fromOffset(120, 22)
                box.TextTruncate = Enum.TextTruncate.AtEnd
                box.Parent = row
                New("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7), Parent = box })
            end
            Corner(box, 6)
            local st = Stroke(box, 0.6)
            box.Focused:Connect(function() Tween(st, 0.12, { Color = Theme.Accent, Transparency = 0.25 }) end)
            box.FocusLost:Connect(function(enter)
                if cfg.Numeric then box.Text = box.Text:gsub("[^%d%.%-]", "") end
                Tween(st, 0.16, { Color = Theme.Border, Transparency = 0.6 })
                Safe(cfg.Callback, box.Text, enter)
            end)
            HoverEl(f, bg, Theme.Element, Theme.ElementHover)
            local obj = {}
            function obj:Set(t) box.Text = t end
            function obj:Get() return box.Text end
            return Finish(obj, wrap, title, desc, cfg)
        end

        function Tab:Keybind(cfg)
            cfg = cfg or {}
            local f, title, desc, row, bg, wrap = ElementBase(self, cfg, 76)
            local key = ToKey(cfg.Value or cfg.Default)
            local listening = false
            local btn = New("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, 0, 0.5, 0),
                Size = UDim2.fromOffset(76, 22),
                AutoButtonColor = false,
                BackgroundColor3 = Theme.Panel,
                BorderSizePixel = 0,
                Font = Fonts.Medium,
                TextSize = 11,
                TextColor3 = Theme.Text,
                Text = "",
                Parent = row,
            })
            Corner(btn, 6)
            local st = Stroke(btn, 0.6)
            FitLabel(btn, 9)
            local function refresh()
                btn.Text = listening and "..." or (key == Enum.KeyCode.Unknown and "None" or key.Name)
                Tween(st, 0.12, { Color = listening and Theme.Accent or Theme.Border, Transparency = listening and 0.2 or 0.6 })
            end
            refresh()
            HoverEl(f, bg, Theme.Element, Theme.ElementHover)
            btn.MouseButton1Click:Connect(function()
                if cfg.CanChange == false then return end
                listening = true
                refresh()
            end)
            Conn(UserInputService.InputBegan, function(input, gp)
                if listening then
                    if input.UserInputType == Enum.UserInputType.Keyboard then
                        key = (input.KeyCode == Enum.KeyCode.Escape) and Enum.KeyCode.Unknown or input.KeyCode
                        listening = false
                        refresh()
                        Safe(cfg.OnChange, key)
                    end
                    return
                end
                if not gp and key ~= Enum.KeyCode.Unknown and input.KeyCode == key then Safe(cfg.Callback, key) end
            end)
            local obj = {}
            function obj:Set(k) key = k; refresh() end
            function obj:Get() return key end
            return Finish(obj, wrap, title, desc, cfg)
        end

        function Tab:Dropdown(cfg)
            cfg = cfg or {}
            local values = cfg.Values or {}
            local multi = cfg.Multi == true
            local selected = {}
            local function setDefault(d)
                selected = {}
                if type(d) == "table" then
                    for _, v in ipairs(d) do selected[v] = true end
                elseif d ~= nil then
                    selected[d] = true
                end
            end
            setDefault(cfg.Value ~= nil and cfg.Value or cfg.Default)
            local searchable = cfg.SearchBarEnabled
            if searchable == nil then searchable = cfg.Searchable end
            if searchable == nil then searchable = #values > 8 end

            local MAXH, ROW, GAP = 160, 26, 3
            local f, title, desc, row, bg, wrap = ElementBase(self, cfg, 140)
            local rowStroke = bg:FindFirstChildOfClass("UIStroke")
            local fl = f:FindFirstChildOfClass("UIListLayout")
            local basePad = fl and fl.Padding or UDim.new(0, 7)

            local hit = New("TextButton", {
                Text = "",
                AutoButtonColor = false,
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 3,
                Parent = row,
            })

            local valBox = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, 0, 0.5, 0),
                Size = UDim2.fromOffset(132, 22),
                BackgroundColor3 = Theme.Panel,
                BorderSizePixel = 0,
                Parent = row,
            })
            Corner(valBox, 6)
            Stroke(valBox, 0.6)

            local valLabel = New("TextLabel", {
                Position = UDim2.fromOffset(8, 0),
                Size = UDim2.new(1, -24, 1, 0),
                BackgroundTransparency = 1,
                Font = Fonts.Body,
                TextSize = 11,
                TextColor3 = Theme.Sub,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Parent = valBox,
            })

            local chev = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -6, 0.5, 0),
                Size = UDim2.fromOffset(12, 12),
                BackgroundTransparency = 1,
                Parent = valBox,
            })
            BuildIcon(chev, "chevron", 11)

            local drop = New("Frame", {
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 0, 0),
                ClipsDescendants = true,
                Visible = false,
                LayoutOrder = 2,
                Parent = f,
            })

            local search = New("TextBox", {
                BackgroundColor3 = Theme.Panel,
                BorderSizePixel = 0,
                Position = UDim2.fromOffset(0, 6),
                Size = UDim2.new(1, 0, 0, 26),
                Text = "",
                PlaceholderText = "Buscar...",
                PlaceholderColor3 = Theme.Muted,
                Font = Fonts.Body,
                TextSize = 12,
                TextColor3 = Theme.Text,
                ClearTextOnFocus = false,
                TextXAlignment = Enum.TextXAlignment.Left,
                Visible = false,
                Parent = drop,
            })
            Corner(search, 6)
            Stroke(search, 0.65)
            New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = search })

            local list = New("ScrollingFrame", {
                Position = UDim2.fromOffset(0, 6),
                Size = UDim2.new(1, 0, 0, 0),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ScrollBarThickness = 2,
                ScrollBarImageColor3 = Theme.Accent,
                CanvasSize = UDim2.new(),
                ClipsDescendants = true,
                Parent = drop,
            })
            New("UIListLayout", { Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

            local empty = New("TextLabel", {
                Size = UDim2.new(1, -4, 0, ROW),
                BackgroundTransparency = 1,
                Text = "Sin resultados",
                Font = Fonts.Body,
                TextSize = 12,
                TextColor3 = Theme.Muted,
                Visible = false,
                LayoutOrder = 0,
                Parent = list,
            })

            local obj = {}
            local open, tok, query = false, 0, ""
            local cache, shown = {}, {}

            local function noteGap()
                local n = NoteRefs[f]
                return (n and n.box.Visible) and 6 or 0
            end
            local function listY() return searchable == true and 38 or 6 end
            local function totalH(h) return noteGap() + listY() + h end

            local function listValues()
                local out = {}
                for _, v in ipairs(values) do
                    if selected[v] then out[#out + 1] = v end
                end
                return out
            end

            local function updateLabel()
                local l = listValues()
                valLabel.Text = #l == 0 and (cfg.Placeholder or "Seleccionar") or table.concat(l, ", ")
                valLabel.TextColor3 = #l == 0 and Theme.Sub or Theme.Text
            end

            local function fire()
                if multi then Safe(cfg.Callback, listValues()) else Safe(cfg.Callback, listValues()[1]) end
            end

            local function styleRow(r, instant)
                local on = selected[r.v] == true
                Tween(r.btn, instant and 0 or 0.14, { BackgroundColor3 = on and Theme.ElementHover or Theme.Panel })
                Tween(r.dot, instant and 0 or 0.16, { BackgroundTransparency = on and 0 or 1 })
                r.lab.TextColor3 = on and Theme.Accent or Theme.Sub
                r.lab.Font = on and Fonts.Medium or Fonts.Body
            end

            local function createRow(v)
                local btn = New("TextButton", {
                    Text = "",
                    AutoButtonColor = false,
                    Size = UDim2.new(1, -4, 0, ROW),
                    BackgroundColor3 = Theme.Panel,
                    BorderSizePixel = 0,
                    Visible = false,
                    Parent = list,
                })
                Corner(btn, 6)
                local lab = New("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(10, 0),
                    Size = UDim2.new(1, -28, 1, 0),
                    Font = Fonts.Body,
                    TextSize = 12,
                    TextColor3 = Theme.Sub,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    Text = tostring(v),
                    Parent = btn,
                })
                local dot = New("Frame", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -10, 0.5, 0),
                    Size = UDim2.fromOffset(6, 6),
                    BackgroundColor3 = Theme.Accent,
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Parent = btn,
                })
                Corner(dot, 3)
                local r = { v = v, btn = btn, lab = lab, dot = dot }
                btn.MouseEnter:Connect(function()
                    if not selected[v] then Tween(btn, 0.1, { BackgroundColor3 = Theme.ElementHover }) end
                end)
                btn.MouseLeave:Connect(function()
                    Tween(btn, 0.14, { BackgroundColor3 = selected[v] and Theme.ElementHover or Theme.Panel })
                end)
                btn.Activated:Connect(function()
                    if not open then return end
                    if multi then
                        selected[v] = not selected[v] or nil
                    elseif cfg.AllowNone and selected[v] then
                        selected = {}
                    else
                        selected = { [v] = true }
                    end
                    updateLabel()
                    for _, rr in pairs(cache) do styleRow(rr) end
                    fire()
                    if not multi then obj:Close() end
                end)
                return r
            end

            local function syncRows()
                local keep = {}
                for _, v in ipairs(values) do
                    keep[v] = true
                    if not cache[v] then cache[v] = createRow(v) end
                end
                for v, r in pairs(cache) do
                    if not keep[v] then r.btn:Destroy(); cache[v] = nil end
                end
            end

            local function refilter()
                table.clear(shown)
                local n, seen = 0, {}
                for _, v in ipairs(values) do
                    local r = cache[v]
                    if r and not seen[v] then
                        seen[v] = true
                        if query == "" or string.find(string.lower(tostring(v)), query, 1, true) then
                            n = n + 1
                            r.btn.LayoutOrder = n
                            r.btn.Visible = true
                            shown[n] = r
                        else
                            r.btn.Visible = false
                        end
                    end
                end
                empty.Visible = n == 0
                local content = n == 0 and ROW or n * (ROW + GAP) - GAP
                list.CanvasSize = UDim2.fromOffset(0, content)
                return math.min(content, MAXH)
            end

            local function resize(h, t)
                Tween(list, t, { Size = UDim2.new(1, 0, 0, h) }, Enum.EasingStyle.Quint)
                Tween(drop, t, { Size = UDim2.new(1, 0, 0, totalH(h)) }, Enum.EasingStyle.Quint)
            end

            function obj:IsOpen() return open end
            function obj:Open()
                if open or Window.Destroyed then return end
                for _, d in ipairs(Window._dd) do if d ~= obj and d:IsOpen() then d:Close(true) end end
                syncRows()
                for _, r in pairs(cache) do styleRow(r, true) end
                search.Text = ""
                query = ""
                open = true
                tok = tok + 1
                local h = refilter()
                list.CanvasPosition = Vector2.new(0, 0)
                search.Visible = searchable == true
                list.Position = UDim2.fromOffset(0, listY())
                list.Size = UDim2.new(1, 0, 0, h)
                if fl then fl.Padding = UDim.new(0, 0) end
                if not drop.Visible then
                    Stop(drop)
                    drop.Size = UDim2.new(1, 0, 0, noteGap())
                    drop.Visible = true
                end
                Tween(drop, 0.24, { Size = UDim2.new(1, 0, 0, totalH(h)) }, Enum.EasingStyle.Quint)
                Tween(chev, 0.18, { Rotation = 180 })
                if rowStroke then Tween(rowStroke, 0.12, { Color = Theme.Accent, Transparency = 0.45 }) end
            end

            function obj:Close(instant)
                if not open then return end
                open = false
                tok = tok + 1
                local my = tok
                search.Text = ""
                query = ""
                local quick = instant or not CanAnimate()
                Tween(chev, quick and 0 or 0.18, { Rotation = 0 })
                if rowStroke then Tween(rowStroke, quick and 0 or 0.12, { Color = Theme.Border, Transparency = 0.72 }) end
                local function finish()
                    drop.Visible = false
                    search.Visible = false
                    if fl then fl.Padding = basePad end
                end
                if quick then
                    Stop(drop); Stop(list)
                    drop.Size = UDim2.new(1, 0, 0, noteGap())
                    finish()
                else
                    Tween(drop, 0.22, { Size = UDim2.new(1, 0, 0, noteGap()) }, Enum.EasingStyle.Quint)
                    task.delay(0.24, function()
                        if tok == my and not open then finish() end
                    end)
                end
            end

            function obj:Toggle() if open then self:Close() else self:Open() end end
            function obj:Set(v, silent)
                setDefault(v)
                updateLabel()
                for _, r in pairs(cache) do styleRow(r) end
                if not silent then fire() end
            end
            function obj:Get()
                if multi then return listValues() end
                return listValues()[1]
            end
            function obj:Refresh(newValues, keep)
                values = newValues or {}
                if not keep then selected = {} end
                updateLabel()
                if open then
                    syncRows()
                    for _, r in pairs(cache) do styleRow(r, true) end
                    resize(refilter(), 0.16)
                end
            end

            search:GetPropertyChangedSignal("Text"):Connect(function()
                if not open then return end
                query = string.lower(search.Text)
                local h = refilter()
                list.CanvasPosition = Vector2.new(0, 0)
                resize(h, 0.14)
            end)

            HoverEl(hit, bg, Theme.Element, Theme.ElementHover)
            hit.MouseButton1Click:Connect(function() obj:Toggle() end)
            updateLabel()
            table.insert(Window._dd, obj)
            return Finish(obj, wrap, title, desc, cfg)
        end

        -- ColorPicker estilo RysHub: botón rectangular con el color a la derecha (ej: Hitbox Color rojo)
        function Tab:ColorPicker(cfg)
            cfg = cfg or {}
            local color = cfg.Default or Color3.fromRGB(235, 35, 35)
            local h, s, v = color:ToHSV()
            local f, title, desc, row, bg, wrap = ElementBase(self, cfg, 48, "TextButton")

            local swatch = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, 0, 0.5, 0),
                Size = UDim2.fromOffset(42, 20),
                BackgroundColor3 = color,
                BorderSizePixel = 0,
                Parent = row,
            })
            Corner(swatch, 6)
            Stroke(swatch, 0.45, 1)

            local PH = 110
            local panel = New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 0),
                ClipsDescendants = true,
                Visible = false,
                Active = true,
                LayoutOrder = 2,
                Parent = f,
            })
            local sv = New("Frame", {
                Size = UDim2.new(1, -28, 0, PH),
                BackgroundColor3 = Color3.fromHSV(h, 1, 1),
                BorderSizePixel = 0,
                Parent = panel,
            })
            Corner(sv, 7)
            New("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                Parent = sv,
            }, {
                New("UICorner", { CornerRadius = UDim.new(0, 7) }),
                New("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }),
            })
            New("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.new(0, 0, 0),
                BorderSizePixel = 0,
                Parent = sv,
            }, {
                New("UICorner", { CornerRadius = UDim.new(0, 7) }),
                New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }) }),
            })
            local svCursor = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.fromOffset(10, 10),
                BackgroundTransparency = 1,
                ZIndex = 4,
                Parent = sv,
            }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }), New("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1.8 }) })

            local hue = New("Frame", {
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.fromScale(1, 0),
                Size = UDim2.fromOffset(18, PH),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                Parent = panel,
            }, {
                New("UICorner", { CornerRadius = UDim.new(0, 5) }),
                New("UIGradient", {
                    Rotation = 90,
                    Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
                        ColorSequenceKeypoint.new(1 / 6, Color3.fromHSV(1 / 6, 1, 1)),
                        ColorSequenceKeypoint.new(2 / 6, Color3.fromHSV(2 / 6, 1, 1)),
                        ColorSequenceKeypoint.new(3 / 6, Color3.fromHSV(3 / 6, 1, 1)),
                        ColorSequenceKeypoint.new(4 / 6, Color3.fromHSV(4 / 6, 1, 1)),
                        ColorSequenceKeypoint.new(5 / 6, Color3.fromHSV(5 / 6, 1, 1)),
                        ColorSequenceKeypoint.new(1, Color3.fromHSV(0, 1, 1)),
                    }),
                }),
            })
            local hueCursor = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.new(1, 4, 0, 4),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                ZIndex = 4,
                Parent = hue,
            }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })

            local hex = New("TextBox", {
                Position = UDim2.fromOffset(0, PH + 8),
                Size = UDim2.fromOffset(96, 24),
                BackgroundColor3 = Theme.Panel,
                BorderSizePixel = 0,
                Font = Fonts.Mono,
                TextSize = 12,
                TextColor3 = Theme.Text,
                ClearTextOnFocus = false,
                Parent = panel,
            })
            Corner(hex, 6)
            Stroke(hex, 0.6)

            local obj = {}
            local function tohex(c)
                return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
            end
            local function apply(silent)
                color = Color3.fromHSV(h, s, v)
                swatch.BackgroundColor3 = color
                sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
                svCursor.Position = UDim2.fromScale(s, 1 - v)
                hueCursor.Position = UDim2.fromScale(0.5, h)
                hex.Text = tohex(color)
                if not silent then Safe(cfg.Callback, color) end
            end
            apply(true)

            AreaPicker(sv, 24, self.Scroller, function(x, y) s = x; v = 1 - y; apply() end)
            AreaPicker(hue, 24, self.Scroller, function(_, y) h = math.clamp(y, 0, 0.999); apply() end)
            hex.FocusLost:Connect(function()
                local r, g, b = hex.Text:match("^#?(%x%x)(%x%x)(%x%x)$")
                if r then
                    color = Color3.fromRGB(tonumber(r, 16), tonumber(g, 16), tonumber(b, 16))
                    h, s, v = color:ToHSV()
                    apply()
                else
                    hex.Text = tohex(color)
                end
            end)

            local open = false
            HoverEl(f, bg, Theme.Element, Theme.ElementHover)
            f.MouseButton1Click:Connect(function()
                open = not open
                if open then
                    panel.Visible = true
                    Tween(panel, 0.2, { Size = UDim2.new(1, 0, 0, PH + 34) })
                else
                    Tween(panel, 0.16, { Size = UDim2.new(1, 0, 0, 0) })
                    task.delay(0.17, function() if not open then panel.Visible = false end end)
                end
            end)

            function obj:Set(c, silent) color = c; h, s, v = c:ToHSV(); apply(silent) end
            function obj:Get() return color end
            return Finish(obj, wrap, title, desc, cfg)
        end
        Tab.Colorpicker = Tab.ColorPicker

        function Tab:Group(cfg)
            cfg = type(cfg) == "string" and { Title = cfg } or cfg or {}
            self._order = self._order + 1
            self._groupCount = (self._groupCount or 0) + 1
            local opened = (cfg.Opened ~= nil and cfg.Opened == true) or (cfg.Opened == nil and self._groupCount == 1)
            local wrap = New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                LayoutOrder = self._order,
                Parent = self.Page,
            })
            table.insert(self._slots, { slot = wrap })
            New("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = wrap })
            local head = New("TextButton", {
                Text = "",
                AutoButtonColor = false,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 36),
                LayoutOrder = 1,
                Parent = wrap,
            })
            local hbg = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Element, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 0, Parent = head })
            Corner(hbg, ER)
            Stroke(hbg, 0.72)

            local gl = New("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(12, 0),
                Size = UDim2.new(1, -38, 1, 0),
                Text = cfg.Title or "Grupo",
                Font = Fonts.Medium,
                TextSize = 13,
                TextColor3 = Theme.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = head,
            })
            local chevH = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -10, 0.5, 0),
                Size = UDim2.fromOffset(14, 14),
                BackgroundTransparency = 1,
                Rotation = opened and 0 or -90,
                Parent = head,
            })
            BuildIcon(chevH, "chevron", 12)
            HoverEl(head, hbg, Theme.Element, Theme.ElementHover)

            local content = New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                LayoutOrder = 2,
                Visible = opened,
                Parent = wrap,
            })
            New("UIPadding", { PaddingLeft = UDim.new(0, 8), Parent = content })
            local layout = New("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = content })
            local G = { _order = 0, Page = content, Scroller = self.Scroller, _slots = self._slots }
            AttachElements(G)

            local busyG = false
            local function setOpen(o)
                if busyG or o == opened then return end
                busyG = true
                opened = o
                Tween(chevH, 0.18, { Rotation = o and 0 or -90 })
                if o then
                    content.AutomaticSize = Enum.AutomaticSize.None
                    content.Size = UDim2.new(1, 0, 0, 0)
                    content.ClipsDescendants = true
                    content.Visible = true
                    task.wait()
                    Tween(content, 0.2, { Size = UDim2.new(1, 0, 0, layout.AbsoluteContentSize.Y) })
                    task.delay(0.22, function()
                        content.AutomaticSize = Enum.AutomaticSize.Y
                        content.Size = UDim2.new(1, 0, 0, 0)
                        content.ClipsDescendants = false
                        busyG = false
                    end)
                else
                    local hgt = content.AbsoluteSize.Y
                    content.AutomaticSize = Enum.AutomaticSize.None
                    content.Size = UDim2.new(1, 0, 0, hgt)
                    content.ClipsDescendants = true
                    Tween(content, 0.18, { Size = UDim2.new(1, 0, 0, 0) })
                    task.delay(0.19, function() content.Visible = false; busyG = false end)
                end
            end
            head.MouseButton1Click:Connect(function() setOpen(not opened) end)
            G.Open = function() setOpen(true) end
            G.Close = function() setOpen(false) end
            G.Destroy = function() wrap:Destroy() end
            G.SetTitle = function(_, t) gl.Text = t end
            return G
        end
        Tab.Category = Tab.Group
    end

    -- Pestañas de la sidebar estilo RysHub (icono + nombre + pill contadora derecha + barra naranja activa)
    local function CreateTab(cfg, parent, nextOrder)
        cfg = type(cfg) == "string" and { Title = cfg } or cfg or {}
        local Tab = {
            _order = 0,
            Selected = false,
            Locked = cfg.Locked == true,
            _slots = {},
            _visibleCallbacks = {},
            _rc = {},
            _groupCount = 0,
            _titleText = cfg.Title or "Tab",
        }

        local btn = New("TextButton", {
            Name = cfg.Title or "Tab",
            Text = "",
            AutoButtonColor = false,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 32),
            LayoutOrder = (nextOrder or NextOrder)(),
            Parent = parent or TabList,
        })
        Tab._btn = btn

        local TabBg = New("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Theme.Accent,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 1,
            Parent = btn,
        })
        Corner(TabBg, 7)

        local tabStroke = Stroke(TabBg, 1, 1, Theme.Accent)

        -- Barra vertical naranja a la izquierda cuando está seleccionada
        local activeBar = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(3, 18),
            BackgroundColor3 = Theme.Accent,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 3,
            Parent = btn,
        })
        Corner(activeBar, 2)

        local hasIcon = false
        local iconImg
        if cfg.Icon then
            iconImg = New("ImageLabel", {
                BackgroundTransparency = 1,
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 10, 0.5, 0),
                Size = UDim2.fromOffset(15, 15),
                ImageColor3 = Theme.Sub,
                ZIndex = 2,
                Parent = btn,
            })
            if ApplyIcon(iconImg, cfg.Icon) then
                hasIcon = true
            else
                iconImg:Destroy()
                iconImg = nil
            end
        end

        -- Badge / pill contadora a la derecha (como el 2, 1, 4 en la imagen)
        local badgeVal = cfg.Badge or cfg.Count
        local badgeFrame, badgeLabel
        if badgeVal ~= nil then
            badgeFrame = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -8, 0.5, 0),
                Size = UDim2.fromOffset(18, 18),
                BackgroundColor3 = Theme.Off,
                BorderSizePixel = 0,
                ZIndex = 2,
                Parent = btn,
            })
            Corner(badgeFrame, 9)
            badgeLabel = New("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Text = tostring(badgeVal),
                Font = Fonts.Bold,
                TextSize = 10,
                TextColor3 = Theme.Sub,
                ZIndex = 3,
                Parent = badgeFrame,
            })
        end

        local labelX = hasIcon and 32 or 12
        local rightMargin = badgeFrame and 32 or 10
        local label = New("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.new(0, labelX, 0, 0),
            Size = UDim2.new(1, -(labelX + rightMargin), 1, 0),
            Text = cfg.Title or "Tab",
            Font = Fonts.Medium,
            TextSize = 13,
            TextColor3 = Theme.Sub,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 2,
            Parent = btn,
        })
        FitLabel(label, 10)

        local Page = New("ScrollingFrame", {
            Name = cfg.Title or "Page",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = Theme.Accent,
            ScrollBarImageTransparency = 0.5,
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Visible = false,
            Parent = Pages,
        })
        New("UIPadding", {
            PaddingTop = UDim.new(0, 10),
            PaddingBottom = UDim.new(0, 22),
            PaddingLeft = UDim.new(0, 12),
            PaddingRight = UDim.new(0, 12),
            Parent = Page,
        })
        New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = Page })

        Tab.Page = Page
        Tab.Scroller = Page

        function Tab:SetBadge(v)
            if badgeLabel then
                badgeLabel.Text = tostring(v or "")
                badgeFrame.Visible = badgeLabel.Text ~= ""
            end
        end

        function Tab:IsVisible() return self.Selected and not Window.Hidden and not Window._booting and not Window.Destroyed end
        function Tab:_Visibility()
            for _, callback in ipairs(self._visibleCallbacks) do pcall(callback, self:IsVisible()) end
        end

        function Tab:_Select()
            if self.Selected then return end
            self.Selected = true
            Tween(TabBg, 0.16, { BackgroundTransparency = 0.82 })
            Tween(tabStroke, 0.16, { Transparency = 0.45 })
            Tween(activeBar, 0.16, { BackgroundTransparency = 0 })
            Tween(label, 0.14, { TextColor3 = Theme.Accent })
            if iconImg then Tween(iconImg, 0.14, { ImageColor3 = Theme.Accent }) end
            if badgeFrame then
                Tween(badgeFrame, 0.14, { BackgroundColor3 = Theme.Accent })
                Tween(badgeLabel, 0.14, { TextColor3 = Color3.new(1, 1, 1) })
            end
            Page.Visible = true
            if self._Visibility then self:_Visibility() end
        end

        function Tab:_Deselect()
            if not self.Selected then return end
            self.Selected = false
            for _, d in ipairs(Window._dd) do d:Close(true) end
            Tween(TabBg, 0.14, { BackgroundTransparency = 1 })
            Tween(tabStroke, 0.14, { Transparency = 1 })
            Tween(activeBar, 0.14, { BackgroundTransparency = 1 })
            Tween(label, 0.14, { TextColor3 = Theme.Sub })
            if iconImg then Tween(iconImg, 0.14, { ImageColor3 = Theme.Sub }) end
            if badgeFrame then
                Tween(badgeFrame, 0.14, { BackgroundColor3 = Theme.Off })
                Tween(badgeLabel, 0.14, { TextColor3 = Theme.Sub })
            end
            Page.Visible = false
            if self._Visibility then self:_Visibility() end
        end

        function Tab:Select() SelectTab(self) end
        function Tab:SetTitle(t) label.Text = t; Tab._titleText = t end
        function Tab:Lock() Tab.Locked = true; Tween(label, 0.15, { TextTransparency = 0.55 }) end
        function Tab:Unlock() Tab.Locked = false; Tween(label, 0.15, { TextTransparency = 0 }) end
        function Tab:Destroy()
            for i, t in ipairs(Window.Tabs) do
                if t == Tab then table.remove(Window.Tabs, i); break end
            end
            btn:Destroy()
            Page:Destroy()
        end

        btn.MouseEnter:Connect(function()
            if not Tab.Selected then
                Tween(TabBg, 0.12, { BackgroundTransparency = 0.93 })
                Tween(label, 0.12, { TextColor3 = Theme.Text })
            end
        end)
        btn.MouseLeave:Connect(function()
            if not Tab.Selected then
                Tween(TabBg, 0.15, { BackgroundTransparency = 1 })
                Tween(label, 0.12, { TextColor3 = Theme.Sub })
            end
        end)

        btn.MouseButton1Click:Connect(function()
            if not Tab.Locked then SelectTab(Tab) end
        end)

        AttachElements(Tab)
        if Tab.Locked then Tab:Lock() end
        table.insert(Window.Tabs, Tab)
        if #Window.Tabs == 1 and not cfg.DeferSelect and not Window._deferOpen then
            task.defer(function() SelectTab(Tab) end)
        end
        return Tab
    end

    -- Agregar pestañas conserva automáticamente el diseño actual:
    -- local tab = Window:Tab({ Title = "Mi categoría", Icon = "settings" })
    -- tab:Button({ Title = "Mi opción", Callback = function() end })
    -- Para categorías plegables: local section = Window:Section("GENERAL")
    -- section:Tab({ Title = "Otra categoría" })
    function Window:GetLanguage() return curLang end
    function Window:Tab(cfg) return CreateTab(cfg) end
    function Window:SelectTab(t)
        if type(t) == "number" then t = Window.Tabs[t] end
        if t then SelectTab(t) end
    end
    function Window:Open() Window:Restore() end
    function Window:Close() Window:Minimize() end
    function Window:Toggle() if Window.Hidden then Window:Restore() else Window:Minimize() end end
    function Window:SetToggleKey(k) ToggleKey = k end
    function Window:SetSize(u) Root.Size = u; Fit() end
    function Window:OnOpen(cb) table.insert(Window._cb.Open, cb) end
    function Window:OnClose(cb) table.insert(Window._cb.Close, cb) end
    function Window:OnDestroy(cb) table.insert(Window._cb.Destroy, cb) end

    -- Categorías colapsables de la sidebar (ej: COMBAT, GENERAL, HUB con flechita v)
    function Window:Section(cfg)
        cfg = type(cfg) == "string" and { Title = cfg } or cfg or {}
        local opened = cfg.Opened ~= false
        local Section = {}
        local secOrder = 0
        local function nextTab()
            secOrder = secOrder + 1
            return secOrder
        end

        local wrap = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = NextOrder(),
            Parent = TabList,
        })
        New("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = wrap })

        local head = New("TextButton", {
            Text = "",
            AutoButtonColor = false,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 24),
            LayoutOrder = 1,
            Parent = wrap,
        })

        local label = New("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 4, 0, 0),
            Size = UDim2.new(1, -24, 1, 0),
            Text = string.upper(cfg.Title or "SECTION"),
            Font = Fonts.Heading,
            TextSize = 10,
            TextColor3 = Theme.Sub,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 2,
            Parent = head,
        })
        FitLabel(label, 8)

        local chev = New("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -6, 0.5, 0),
            Size = UDim2.fromOffset(12, 12),
            BackgroundTransparency = 1,
            Rotation = opened and 0 or -90,
            Parent = head,
        })
        BuildIcon(chev, "chevron", 11)

        head.MouseEnter:Connect(function() Tween(label, 0.12, { TextColor3 = Theme.Text }) end)
        head.MouseLeave:Connect(function() Tween(label, 0.15, { TextColor3 = Theme.Sub }) end)

        local content = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 2,
            Visible = opened,
            Parent = wrap,
        })
        local layout = New("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = content })

        local busySec = false
        local function setOpen(o)
            if busySec or o == opened then return end
            busySec = true
            opened = o
            Tween(chev, 0.18, { Rotation = o and 0 or -90 })
            if o then
                content.AutomaticSize = Enum.AutomaticSize.None
                content.Size = UDim2.new(1, 0, 0, 0)
                content.ClipsDescendants = true
                content.Visible = true
                task.wait()
                Tween(content, 0.2, { Size = UDim2.new(1, 0, 0, layout.AbsoluteContentSize.Y) }, Enum.EasingStyle.Quint)
                task.delay(0.22, function()
                    content.AutomaticSize = Enum.AutomaticSize.Y
                    content.Size = UDim2.new(1, 0, 0, 0)
                    content.ClipsDescendants = false
                    busySec = false
                end)
            else
                local hgt = content.AbsoluteSize.Y / math.max(UIS.Scale, 0.01)
                content.AutomaticSize = Enum.AutomaticSize.None
                content.Size = UDim2.new(1, 0, 0, hgt)
                content.ClipsDescendants = true
                Tween(content, 0.18, { Size = UDim2.new(1, 0, 0, 0) }, Enum.EasingStyle.Quint)
                task.delay(0.2, function() content.Visible = false; busySec = false end)
            end
        end

        head.MouseButton1Click:Connect(function() setOpen(not opened) end)

        function Section:Tab(c) return CreateTab(c, content, nextTab) end
        function Section:Open() setOpen(true) end
        function Section:Close() setOpen(false) end
        function Section:Toggle() setOpen(not opened) end
        function Section:IsOpen() return opened end
        function Section:SetTitle(t) label.Text = string.upper(t or "") end
        function Section:Destroy() wrap:Destroy() end
        return Section
    end

    function Window:FinishInitialization(tab)
        if Window.Destroyed or not Window._booting then return end
        if tab then Window:SelectTab(tab) elseif Window.Tabs[1] then Window:SelectTab(Window.Tabs[1]) end
        Window._booting = false
        Booting = false
        Root.Visible = not Window.Hidden
        if not Window.Hidden then FadeIn(MotionEnabled and 0.35 or 0) end
        for _, t in ipairs(Window.Tabs) do if t._Visibility then t:_Visibility() end end
    end

    if not Window._deferOpen then
        task.defer(function() Window:FinishInitialization() end)
    end
    return Window
end

return vThiagoLibrary
