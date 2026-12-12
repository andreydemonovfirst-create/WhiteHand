-- Lua, NetCore.lua, Roblox (Delta executor, Android)
-- Client-side UI + ESP + Aimbot + Silent Aim + Radar
-- Запуск: скопировать в Delta -> Execute. RightShift = окно. Тап по "N" (справа сверху) = окно на мобиле.

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local CoreGui          = game:GetService("CoreGui")
local LocalPlayer      = Players.LocalPlayer
local Camera           = workspace.CurrentCamera

-- ============================== helpers ==============================
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

local function corner(o, r) new("UICorner", {CornerRadius = UDim.new(0, r)}, o) end
local function stroke(o, c, t) new("UIStroke", {Color = c, Thickness = t or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o) end

-- GUI в CoreGui — игра не видит в PlayerGui
local function getGuiParent()
    if gethui then
        local ok, g = pcall(gethui)
        if ok and g then return g end
    end
    if syn and syn.protect_gui then
        local sg = Instance.new("ScreenGui")
        pcall(function() syn.protect_gui(sg) end)
        sg.Parent = CoreGui
        return sg
    end
    return CoreGui
end

local GUI_PARENT = getGuiParent()

-- убрать старую версию при перезапуске
local old = GUI_PARENT:FindFirstChild("NetCore")
if old then old:Destroy() end

-- Drawing (для трейсеров и FOV) — не везде есть, работаем с fallback
local DrawingOK = pcall(function()
    local l = Drawing.new("Line"); l:Remove()
end)

-- ============================== theme ==============================
local Theme = {
    Bg      = Color3.fromRGB(14, 16, 30),
    Bg2     = Color3.fromRGB(24, 27, 46),
    Bg3     = Color3.fromRGB(34, 38, 62),
    Accent  = Color3.fromRGB(0, 200, 255),
    AccentD = Color3.fromRGB(0, 120, 200),
    Text    = Color3.fromRGB(232, 236, 248),
    Sub     = Color3.fromRGB(140, 150, 175),
    Border  = Color3.fromRGB(44, 50, 80),
    Red     = Color3.fromRGB(255, 72, 96),
    Green   = Color3.fromRGB(80, 220, 130),
    Blue    = Color3.fromRGB(60, 140, 255),
}

-- ============================== config ==============================
local Config = {
    ESP     = {Enabled = true, Box = true, Name = true, Health = true, Distance = true, Tracer = true, TeamCheck = true},
    Aimbot  = {Enabled = false, FOV = 140, Smooth = 0.18, TeamCheck = true, Humanize = true},
    Silent  = {Enabled = false, FOV = 160, TeamCheck = true},
    Radar   = {Enabled = true, Range = 220},
    UI      = {ToggleKey = Enum.KeyCode.RightShift},
}

-- ============================== UI ==============================
local ScreenGui = new("ScreenGui", {
    Name = "NetCore", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    IgnoreGuiInset = true, Parent = GUI_PARENT,
})

-- кнопка-открывашка для мобилы
local OpenBtn = new("TextButton", {
    Size = UDim2.new(0, 44, 0, 44),
    Position = UDim2.new(1, -56, 0, 12),
    BackgroundColor3 = Theme.Bg,
    Text = "N", TextColor3 = Theme.Accent, Font = Enum.Font.GothamBold, TextSize = 18,
    Parent = ScreenGui,
})
corner(OpenBtn, 12)
stroke(OpenBtn, Theme.Accent, 1)

local Main = new("Frame", {
    Size = UDim2.new(0, 420, 0, 500),
    Position = UDim2.new(0.5, -210, 0.5, -250),
    BackgroundColor3 = Theme.Bg,
    BorderSizePixel = 0,
    Parent = ScreenGui,
})
corner(Main, 14)
stroke(Main, Theme.Border, 1)

new("UIGradient", {
    Color = ColorSequence.new(Theme.Bg, Theme.Bg2),
    Rotation = 90,
    Parent = Main,
})

-- title bar
local Title = new("Frame", {
    Size = UDim2.new(1, 0, 0, 44),
    BackgroundTransparency = 1,
    Parent = Main,
})
new("Frame", {
    Size = UDim2.new(0, 4, 0, 24),
    Position = UDim2.new(0, 14, 0.5, -12),
    BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
    Parent = Title,
}) .Name = "strip"
corner(Title.strip, 2)

new("TextLabel", {
    Size = UDim2.new(1, -90, 1, 0),
    Position = UDim2.new(0, 28, 0, 0),
    BackgroundTransparency = 1,
    Text = "NETCORE", TextColor3 = Theme.Text,
    Font = Enum.Font.GothamBold, TextSize = 18,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = Title,
})

local CloseBtn = new("TextButton", {
    Size = UDim2.new(0, 28, 0, 28),
    Position = UDim2.new(1, -36, 0.5, -14),
    BackgroundColor3 = Theme.Bg3, Text = "×", TextColor3 = Theme.Text,
    Font = Enum.Font.GothamBold, TextSize = 20,
    Parent = Title,
})
corner(CloseBtn, 8)
CloseBtn.MouseButton1Click:Connect(function() Main.Visible = false end)

-- перетаскивание окна
local dragStart, dragOrigin, dragging = nil, nil, false
Title.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = i.Position
        dragOrigin = Main.Position
    end
end)
UserInputService.InputChanged:Connect(function(i)
    if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - dragStart
        Main.Position = UDim2.new(dragOrigin.X.Scale, dragOrigin.X.Offset + d.X, dragOrigin.Y.Scale, dragOrigin.Y.Offset + d.Y)
    end
end)
UserInputService.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

-- side bar
local Sidebar = new("Frame", {
    Size = UDim2.new(0, 120, 1, -60),
    Position = UDim2.new(0, 8, 0, 52),
    BackgroundColor3 = Theme.Bg2, BorderSizePixel = 0,
    Parent = Main,
})
corner(Sidebar, 10)

local Content = new("Frame", {
    Size = UDim2.new(1, -140, 1, -60),
    Position = UDim2.new(0, 132, 0, 52),
    BackgroundTransparency = 1,
    Parent = Main,
})

local pages = {}
local tabButtons = {}
local currentTab = nil

local function buildTab(name, build)
    local page = new("ScrollingFrame", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = Theme.Accent,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
        Parent = Content,
    })
    new("UIListLayout", {
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = page,
    })
    pages[name] = page
    build(page)
end

local function switchTab(name)
    for n, p in pairs(pages) do p.Visible = (n == name) end
    currentTab = name
    for n, b in pairs(tabButtons) do
        TweenService:Create(b, TweenInfo.new(0.15), {
            BackgroundColor3 = (n == name) and Theme.Accent or Theme.Bg2,
        }):Play()
    end
end

local function addTabButton(name, order)
    local btn = new("TextButton", {
        Size = UDim2.new(1, -16, 0, 36),
        Position = UDim2.new(0, 8, 0, 8 + (order - 1) * 42),
        BackgroundColor3 = Theme.Bg2,
        Text = name, TextColor3 = Theme.Text,
        Font = Enum.Font.GothamSemibold, TextSize = 13,
        Parent = Sidebar,
    })
    corner(btn, 8)
    btn.MouseButton1Click:Connect(function() switchTab(name) end)
    tabButtons[name] = btn
end

-- ---- widgets ----
local function createToggle(parent, label, default, cb)
    local row = new("Frame", {
        Size = UDim2.new(1, -8, 0, 34),
        BackgroundColor3 = Theme.Bg2, BorderSizePixel = 0,
        Parent = parent,
    })
    corner(row, 8)
    new("TextLabel", {
        Size = UDim2.new(1, -70, 1, 0), Position = UDim2.new(0, 10, 0, 0),
        BackgroundTransparency = 1, Text = label, TextColor3 = Theme.Text,
        Font = Enum.Font.Gotham, TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left, Parent = row,
    })
    local track = new("Frame", {
        Size = UDim2.new(0, 40, 0, 20),
        Position = UDim2.new(1, -50, 0.5, -10),
        BackgroundColor3 = default and Theme.Accent or Theme.Bg3,
        BorderSizePixel = 0, Parent = row,
    })
    corner(track, 10)
    local knob = new("Frame", {
        Size = UDim2.new(0, 16, 0, 16),
        Position = default and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8),
        BackgroundColor3 = Theme.Text, BorderSizePixel = 0, Parent = track,
    })
    corner(knob, 8)
    local state = default
    local function apply()
        TweenService:Create(track, TweenInfo.new(0.15), {BackgroundColor3 = state and Theme.Accent or Theme.Bg3}):Play()
        TweenService:Create(knob, TweenInfo.new(0.15), {Position = state and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)}):Play()
    end
    local click = new("TextButton", {
        Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", Parent = row,
    })
    click.MouseButton1Click:Connect(function()
        state = not state
        apply()
        if cb then cb(state) end
    end)
    return row
end

local function createSlider(parent, label, min, max, default, cb)
    local row = new("Frame", {
        Size = UDim2.new(1, -8, 0, 48),
        BackgroundColor3 = Theme.Bg2, BorderSizePixel = 0, Parent = parent,
    })
    corner(row, 8)
    new("TextLabel", {
        Size = UDim2.new(0.6, 0, 0, 20), Position = UDim2.new(0, 10, 0, 4),
        BackgroundTransparency = 1, Text = label, TextColor3 = Theme.Text,
        Font = Enum.Font.Gotham, TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left, Parent = row,
    })
    local valLabel = new("TextLabel", {
        Size = UDim2.new(0.35, 0, 0, 20), Position = UDim2.new(0.65, -10, 0, 4),
        BackgroundTransparency = 1, Text = tostring(default), TextColor3 = Theme.Accent,
        Font = Enum.Font.GothamBold, TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Right, Parent = row,
    })
    local track = new("Frame", {
        Size = UDim2.new(1, -20, 0, 8), Position = UDim2.new(0, 10, 1, -16),
        BackgroundColor3 = Theme.Bg3, BorderSizePixel = 0, Parent = row,
    })
    corner(track, 4)
    local fill = new("Frame", {
        Size = UDim2.new((default - min) / (max - min), 0, 1, 0),
        BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, Parent = track,
    })
    corner(fill, 4)
    local knob = new("Frame", {
        Size = UDim2.new(0, 14, 0, 14),
        Position = UDim2.new((default - min) / (max - min), -7, 0.5, -7),
        BackgroundColor3 = Theme.Text, BorderSizePixel = 0, Parent = track,
    })
    corner(knob, 7)
    local value = default
    local dragging = false
    local function update(x)
        local abs = track.AbsolutePosition.X
        local w = track.AbsoluteSize.X
        local t = math.clamp((x - abs) / w, 0, 1)
        value = math.floor(min + (max - min) * t + 0.5)
        fill.Size = UDim2.new(t, 0, 1, 0)
        knob.Position = UDim2.new(t, -7, 0.5, -7)
        valLabel.Text = tostring(value)
        if cb then cb(value) end
    end
    track.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            update(i.Position.X)
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            update(i.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    return row
end

-- ---- build tabs ----
buildTab("Visual", function(page)
    createToggle(page, "ESP", Config.ESP.Enabled, function(v) Config.ESP.Enabled = v end)
    createToggle(page, "Box", Config.ESP.Box, function(v) Config.ESP.Box = v end)
    createToggle(page, "Name", Config.ESP.Name, function(v) Config.ESP.Name = v end)
    createToggle(page, "Health", Config.ESP.Health, function(v) Config.ESP.Health = v end)
    createToggle(page, "Distance", Config.ESP.Distance, function(v) Config.ESP.Distance = v end)
    createToggle(page, "Tracer", Config.ESP.Tracer, function(v) Config.ESP.Tracer = v end)
    createToggle(page, "Team check", Config.ESP.TeamCheck, function(v) Config.ESP.TeamCheck = v end)
end)

buildTab("Combat", function(page)
    createToggle(page, "Aimbot", Config.Aimbot.Enabled, function(v) Config.Aimbot.Enabled = v end)
    createSlider(page, "Aimbot FOV", 20, 500, Config.Aimbot.FOV, function(v) Config.Aimbot.FOV = v end)
    createSlider(page, "Smooth", 5, 100, math.floor(Config.Aimbot.Smooth * 100), function(v) Config.Aimbot.Smooth = v / 100 end)
    createToggle(page, "Humanize", Config.Aimbot.Humanize, function(v) Config.Aimbot.Humanize = v end)
    createToggle(page, "Aimbot team check", Config.Aimbot.TeamCheck, function(v) Config.Aimbot.TeamCheck = v end)
    createToggle(page, "Silent Aim", Config.Silent.Enabled, function(v) Config.Silent.Enabled = v end)
    createSlider(page, "Silent FOV", 20, 500, Config.Silent.FOV, function(v) Config.Silent.FOV = v end)
    createToggle(page, "Silent team check", Config.Silent.TeamCheck, function(v) Config.Silent.TeamCheck = v end)
end)

buildTab("Misc", function(page)
    createToggle(page, "Radar", Config.Radar.Enabled, function(v) Config.Radar.Enabled = v end)
    createSlider(page, "Radar range", 80, 500, Config.Radar.Range, function(v) Config.Radar.Range = v end)
    local info = new("TextLabel", {
        Size = UDim2.new(1, -8, 0, 60), BackgroundColor3 = Theme.Bg2,
        Text = "NetCore · client-side\nsilent aim работает только\nесли игра шлёт мышь в Remote",
        TextColor3 = Theme.Sub, Font = Enum.Font.Gotham, TextSize = 11,
        TextWrapped = true, Parent = page,
    })
    corner(info, 8)
end)

addTabButton("Visual", 1)
addTabButton("Combat", 2)
addTabButton("Misc",   3)
switchTab("Visual")

OpenBtn.MouseButton1Click:Connect(function() Main.Visible = not Main.Visible end)
UserInputService.InputBegan:Connect(function(i, gpe)
    if not gpe and i.KeyCode == Config.UI.ToggleKey then Main.Visible = not Main.Visible end
end)

-- ============================== ESP ==============================
local ESP_MAP = {} -- [player] = { billboard=, box=, name=, health=, healthBg=, dist=, tracer= }

local function getHRP(player)
    local ch = player.Character
    if not ch then return nil end
    return ch:FindFirstChild("HumanoidRootPart"), ch:FindFirstChildOfClass("Humanoid"), ch:FindFirstChild("Head")
end

local function removeESP(player)
    local e = ESP_MAP[player]
    if e then
        if e.billboard then e.billboard:Destroy() end
        if e.tracer then e.tracer:Remove() end
    end
    ESP_MAP[player] = nil
end

local function createESP(player)
    if player == LocalPlayer or ESP_MAP[player] then return end
    local billboard = new("BillboardGui", {
        Name = "NetCore_ESP", AlwaysOnTop = true, ResetOnSpawn = false,
        Size = UDim2.new(0, 70, 0, 90), StudsOffsetWorldSpace = Vector3.new(0, 0, 0),
        MaxDistance = 1500, LightInfluence = 0, Parent = ScreenGui, Adornee = nil,
        ClipsDescendants = false,
    })
    local box = new("Frame", {
        Size = UDim2.new(1, 0, 0.7, 0), Position = UDim2.new(0, 0, 0.3, 0),
        BackgroundTransparency = 1, Parent = billboard,
    })
    stroke(box, Theme.Accent, 1)
    corner(box, 2)

    local nameLbl = new("TextLabel", {
        Size = UDim2.new(1, 0, 0.18, 0), Position = UDim2.new(0, 0, 0.08, 0),
        BackgroundTransparency = 1, Text = player.Name, TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBold, TextSize = 11, TextStrokeTransparency = 0.4,
        TextStrokeColor3 = Color3.new(0, 0, 0), Parent = billboard,
    })
    local distLbl = new("TextLabel", {
        Size = UDim2.new(1, 0, 0.14, 0), Position = UDim2.new(0, 0, 0.8, 0),
        BackgroundTransparency = 1, Text = "", TextColor3 = Theme.Sub,
        Font = Enum.Font.Gotham, TextSize = 10, TextStrokeTransparency = 0.5,
        TextStrokeColor3 = Color3.new(0, 0, 0), Parent = billboard,
    })
    local healthBg = new("Frame", {
        Size = UDim2.new(0, 3, 0.7, 0), Position = UDim2.new(0, -6, 0.3, 0),
        BackgroundColor3 = Color3.fromRGB(40, 40, 40), BorderSizePixel = 0, Parent = billboard,
    })
    corner(healthBg, 1)
    local health = new("Frame", {
        Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new(0, 0, 0, 0),
        BackgroundColor3 = Theme.Green, BorderSizePixel = 0, Parent = healthBg,
    })
    corner(health, 1)
    new("Frame", {
        Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
        BorderSizePixel = 0, Parent = healthBg,
    }) .Name = "pad"

    local tracer
    if DrawingOK and Config.ESP.Tracer then
        tracer = Drawing.new("Line")
        tracer.Thickness = 1
        tracer.Color = Theme.Accent
        tracer.Transparency = 1
        tracer.Visible = false
        tracer.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
        tracer.To = Vector2.new(0, 0)
    end

    ESP_MAP[player] = {
        billboard = billboard, box = box, name = nameLbl, dist = distLbl,
        health = health, healthBg = healthBg, tracer = tracer,
    }
end

Players.PlayerAdded:Connect(createESP)
Players.PlayerRemoving:Connect(removeESP)
for _, p in pairs(Players:GetPlayers()) do createESP(p) end

local function updateESP()
    local vp = Camera.ViewportSize
    for player, e in pairs(ESP_MAP) do
        local hrp, hum, head = getHRP(player)
        local visible = Config.ESP.Enabled and hrp and hum and hum.Health > 0
        if not visible then
            e.billboard.Enabled = false
            if e.tracer then e.tracer.Visible = false end
        else
            local myChar = LocalPlayer.Character
            local myTeam = LocalPlayer.Team
            local hide = Config.ESP.TeamCheck and myTeam and player.Team == myTeam
            if hide then
                e.billboard.Enabled = false
                if e.tracer then e.tracer.Visible = false end
            else
                e.billboard.Enabled = true
                e.billboard.Adornee = hrp
                e.box.Visible = Config.ESP.Box
                e.name.Visible = Config.ESP.Name
                e.dist.Visible = Config.ESP.Distance
                e.healthBg.Visible = Config.ESP.Health
                local dist = 0
                if myChar and myChar:FindFirstChild("HumanoidRootPart") then
                    dist = math.floor((hrp.Position - myChar.HumanoidRootPart.Position).Magnitude)
                end
                e.dist.Text = dist .. "m"
                local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                e.health.Size = UDim2.new(1, 0, frac, 0)
                e.health.Position = UDim2.new(0, 0, 1 - frac, 0)
                e.health.BackgroundColor3 = frac > 0.6 and Theme.Green or frac > 0.3 and Color3.fromRGB(255, 200, 80) or Theme.Red

                if e.tracer then
                    if Config.ESP.Tracer and Config.ESP.Enabled then
                        local sp, onScreen = Camera:WorldToViewportPoint(hrp.Position)
                        if onScreen and sp.Z > 0 then
                            e.tracer.Visible = true
                            e.tracer.To = Vector2.new(sp.X, sp.Y)
                            e.tracer.From = Vector2.new(vp.X / 2, vp.Y)
                        else
                            e.tracer.Visible = false
                        end
                    else
                        e.tracer.Visible = false
                    end
                end
            end
        end
    end
end

-- ============================== Aim target ==============================
local function pickTarget(fov, teamCheck)
    local best, bestD = nil, fov
    local mouse = UserInputService:GetMouseLocation()
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            local hrp, hum, head = getHRP(p)
            if hrp and hum and hum.Health > 0 then
                local skip = teamCheck and LocalPlayer.Team and p.Team == LocalPlayer.Team
                if not skip then
                    local target = head or hrp
                    local sp, onScreen = Camera:WorldToViewportPoint(target.Position)
                    if onScreen and sp.Z > 0 then
                        local d = (Vector2.new(sp.X, sp.Y) - mouse).Magnitude
                        if d < bestD then best, bestD = p, d end
                    end
                end
            end
        end
    end
    return best
end

local function aimPosOf(p)
    if not p or not p.Character then return nil end
    local head = p.Character:FindFirstChild("Head")
    local hrp = p.Character:FindFirstChild("HumanoidRootPart")
    return (head or hrp) and (head or hrp).Position or nil
end

-- ============================== Aimbot ==============================
local aimNoise = 0
RunService.RenderStepped:Connect(function(dt)
    if not (Config.Aimbot.Enabled and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)) then return end
    local target = pickTarget(Config.Aimbot.FOV, Config.Aimbot.TeamCheck)
    local ap = aimPosOf(target)
    if not ap then return end
    if Config.Aimbot.Humanize then
        aimNoise = aimNoise + dt * 7
        ap = ap + Vector3.new(math.sin(aimNoise) * 0.05, math.cos(aimNoise * 1.3) * 0.04, math.sin(aimNoise * 0.7) * 0.05)
    end
    local cur = Camera.CFrame
    local goal = CFrame.lookAt(cur.Position, ap)
    Camera.CFrame = cur:Lerp(goal, Config.Aimbot.Smooth)
end)

-- ============================== Silent Aim ==============================
-- Хук __namecall: перехватываем FireServer/InvokeServer от игры,
-- подменяем Vector2 (экранная мышь) и CFrame (луч стрельбы) на цель.
-- checkcaller() = не трогаем наши собственные вызовы.
local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
    local method = getnamecallmethod()
    if not checkcaller() and Config.Silent.Enabled and (method == "FireServer" or method == "InvokeServer") then
        local args = { ... }
        local target = pickTarget(Config.Silent.FOV, Config.Silent.TeamCheck)
        if target then
            local ap = aimPosOf(target)
            if ap then
                local vp = Camera.ViewportSize
                local sp = Camera:WorldToViewportPoint(ap)
                for i, v in ipairs(args) do
                    local t = typeof(v)
                    if t == "Vector2" and v.X >= 0 and v.Y >= 0 and v.X <= vp.X and v.Y <= vp.Y then
                        args[i] = Vector2.new(sp.X, sp.Y)
                    elseif t == "CFrame" then
                        args[i] = CFrame.lookAt(v.Position, ap)
                    end
                end
            end
        end
        return oldNamecall(self, table.unpack(args))
    end
    return oldNamecall(self, ...)
end)

-- ============================== Radar ==============================
local Radar = new("Frame", {
    Size = UDim2.new(0, 150, 0, 150),
    Position = UDim2.new(1, -166, 1, -166),
    BackgroundColor3 = Theme.Bg, BackgroundTransparency = 0.15,
    BorderSizePixel = 0, Parent = ScreenGui,
})
corner(Radar, 75)
stroke(Radar, Theme.Border, 1)
new("UICorner", {CornerRadius = UDim.new(1, 0)}, Radar)

local selfDot = new("Frame", {
    Size = UDim2.new(0, 6, 0, 6), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundColor3 = Theme.Blue,
    BorderSizePixel = 0, Parent = Radar,
})
corner(selfDot, 3)

local radarDots = {}

local function clearDots()
    for _, d in pairs(radarDots) do d:Destroy() end
    radarDots = {}
end

local function updateRadar()
    if not Config.Radar.Enabled then
        Radar.Visible = false
        return
    end
    Radar.Visible = true
    clearDots()
    local myChar = LocalPlayer.Character
    local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myHRP then return end
    local myPos = myHRP.Position
    local look = Camera.CFrame.LookVector
    local fwd = Vector2.new(look.X, look.Z)
    if fwd.Magnitude < 0.01 then return end
    fwd = fwd.Unit
    local right = Vector2.new(-fwd.Y, fwd.X)
    local range = Config.Radar.Range
    local radius = Radar.AbsoluteSize.X / 2 - 6
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            local hrp, hum = getHRP(p)
            if hrp and hum and hum.Health > 0 then
                local skip = Config.ESP.TeamCheck and LocalPlayer.Team and p.Team == LocalPlayer.Team
                if not skip then
                    local rel = hrp.Position - myPos
                    local rx = rel.X * right.X + rel.Z * right.Y
                    local ry = rel.X * fwd.X + rel.Z * fwd.Y
                    local dm = math.sqrt(rx * rx + ry * ry)
                    if dm <= range then
                        local px = rx / range * radius
                        local py = -ry / range * radius
                        local dot = new("Frame", {
                            Size = UDim2.new(0, 5, 0, 5), AnchorPoint = Vector2.new(0.5, 0.5),
                            Position = UDim2.new(0.5, px, 0.5, py),
                            BackgroundColor3 = Theme.Red, BorderSizePixel = 0, Parent = Radar,
                        })
                        corner(dot, 3)
                        table.insert(radarDots, dot)
                    end
                end
            end
        end
    end
end

-- FOV кружок аимбота (Drawing)
local fovCircle
if DrawingOK then
    fovCircle = Drawing.new("Circle")
    fovCircle.Thickness = 1
    fovCircle.Color = Theme.Accent
    fovCircle.Filled = false
    fovCircle.Transparency = 0.8
    fovCircle.Visible = false
end

-- ============================== Main loop ==============================
local acc = 0
RunService.RenderStepped:Connect(function(dt)
    acc = acc + dt
    updateESP()
    if acc >= 0.05 then
        acc = 0
        updateRadar()
        if fovCircle then
            local showAim = Config.Aimbot.Enabled
            local showSilent = Config.Silent.Enabled
            if showAim or showSilent then
                local m = UserInputService:GetMouseLocation()
                fovCircle.Position = Vector2.new(m.X, m.Y)
                fovCircle.Radius = showSilent and Config.Silent.FOV or Config.Aimbot.FOV
                fovCircle.Visible = true
            else
                fovCircle.Visible = false
            end
        end
    end
end)

-- чистим при выходе
LocalPlayer.CharacterRemoving:Connect(function() -- nothing
end)