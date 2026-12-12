-- Lua, NetCore_v2.lua, Roblox (Delta Android, Drawing-совместимый executor)
-- Полный фикс: Drawing ESP (0 Instance), мобильный аим на кнопке, silent aim
-- через __namecall (FireServer/InvokeServer/Raycast/FindPartOnRay),
-- FOV по центру viewport, радар без AbsoluteSize-бага.

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local LocalPlayer      = Players.LocalPlayer
local Camera           = workspace.CurrentCamera

-- ---------- guards ----------
if not Drawing or not pcall(function() local l = Drawing.new("Line"); l:Remove() end) then
    error("NetCore: этот executor не поддерживает Drawing. Возьми Delta/Wave/Codex с Drawing API.")
end
local HAS_HOOK = pcall(function()
    local mt = getrawmetatable(game)
    local _ = mt.__namecall
end)
if not HAS_HOOK then
    warn("NetCore: hookmetamethod недоступен — silent aim выключен, остальное работает.")
end

-- ---------- theme / config ----------
local T = {
    Bg=Color3.fromRGB(14,16,30), Bg2=Color3.fromRGB(24,27,46), Bg3=Color3.fromRGB(34,38,62),
    Acc=Color3.fromRGB(0,200,255), Text=Color3.fromRGB(232,236,248), Sub=Color3.fromRGB(140,150,175),
    Border=Color3.fromRGB(44,50,80), Red=Color3.fromRGB(255,72,96), Green=Color3.fromRGB(80,220,130),
    Yellow=Color3.fromRGB(255,200,80), Blue=Color3.fromRGB(60,140,255),
}

local Config = {
    ESP     = {Enabled=true, Box=true, Name=true, Health=true, Distance=true, Tracer=true, TeamCheck=false, MaxDist=1500},
    Aimbot  = {FOV=160, Smooth=0.22, Humanize=true, TeamCheck=false},
    Silent  = {Enabled=false, FOV=180, TeamCheck=false},
    Radar   = {Enabled=true, Range=320, TeamCheck=false},
    UI      = {ToggleKey=Enum.KeyCode.RightShift},
}

-- ---------- helpers ----------
local function new(c, p, par)
    local o = Instance.new(c)
    for k, v in pairs(p or {}) do o[k] = v end
    if par then o.Parent = par end
    return o
end
local function corner(o, r) new("UICorner", {CornerRadius=UDim.new(0, r)}, o) end
local function stroke(o, c, t) new("UIStroke", {Color=c, Thickness=t or 1, ApplyStrokeMode=Enum.ApplyStrokeMode.Border}, o) end

local function getGuiParent()
    if gethui then
        local ok, g = pcall(gethui)
        if ok and g then return g end
    end
    if syn and syn.protect_gui then
        local sg = Instance.new("ScreenGui")
        pcall(function() syn.protect_gui(sg) end)
        sg.Parent = game:GetService("CoreGui")
        return sg
    end
    return game:GetService("CoreGui")
end
local GUI_PARENT = getGuiParent()
local old = GUI_PARENT:FindFirstChild("NetCore")
if old then old:Destroy() end

-- ---------- UI (меню оставил, оно тебе зашло) ----------
local ScreenGui = new("ScreenGui", {
    Name="NetCore", ResetOnSpawn=false, ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
    IgnoreGuiInset=true, Parent=GUI_PARENT,
})

local OpenBtn = new("TextButton", {
    Size=UDim2.new(0,44,0,44), Position=UDim2.new(1,-56,0,12),
    BackgroundColor3=T.Bg, Text="N", TextColor3=T.Acc, Font=Enum.Font.GothamBold, TextSize=18,
    Parent=ScreenGui,
})
corner(OpenBtn, 12); stroke(OpenBtn, T.Acc, 1)

local Main = new("Frame", {
    Size=UDim2.new(0,420,0,500), Position=UDim2.new(0.5,-210,0.5,-250),
    BackgroundColor3=T.Bg, BorderSizePixel=0, Parent=ScreenGui,
})
corner(Main, 14); stroke(Main, T.Border, 1)

local Title = new("Frame", {Size=UDim2.new(1,0,0,44), BackgroundTransparency=1, Parent=Main})
local strip = new("Frame", {Size=UDim2.new(0,4,0,24), Position=UDim2.new(0,14,0.5,-12), BackgroundColor3=T.Acc, BorderSizePixel=0, Parent=Title})
corner(strip, 2)
new("TextLabel", {
    Size=UDim2.new(1,-90,1,0), Position=UDim2.new(0,28,0,0), BackgroundTransparency=1,
    Text="NETCORE v2", TextColor3=T.Text, Font=Enum.Font.GothamBold, TextSize=18,
    TextXAlignment=Enum.TextXAlignment.Left, Parent=Title,
})
local CloseBtn = new("TextButton", {
    Size=UDim2.new(0,28,0,28), Position=UDim2.new(1,-36,0.5,-14),
    BackgroundColor3=T.Bg3, Text="×", TextColor3=T.Text, Font=Enum.Font.GothamBold, TextSize=20,
    Parent=Title,
})
corner(CloseBtn, 8)
CloseBtn.MouseButton1Click:Connect(function() Main.Visible=false end)

local dragStart, dragOrigin, dragging = nil, nil, false
Title.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
        dragging=true; dragStart=i.Position; dragOrigin=Main.Position
    end
end)
UserInputService.InputChanged:Connect(function(i)
    if dragging and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then
        local d=i.Position-dragStart
        Main.Position=UDim2.new(dragOrigin.X.Scale, dragOrigin.X.Offset+d.X, dragOrigin.Y.Scale, dragOrigin.Y.Offset+d.Y)
    end
end)
UserInputService.InputEnded:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=false end
end)

local Sidebar = new("Frame", {
    Size=UDim2.new(0,120,1,-60), Position=UDim2.new(0,8,0,52),
    BackgroundColor3=T.Bg2, BorderSizePixel=0, Parent=Main,
})
corner(Sidebar, 10)
local Content = new("Frame", {
    Size=UDim2.new(1,-140,1,-60), Position=UDim2.new(0,132,0,52),
    BackgroundTransparency=1, Parent=Main,
})

local pages, tabButtons = {}, {}
local function buildTab(name, build)
    local page = new("ScrollingFrame", {
        Size=UDim2.new(1,0,1,0), BackgroundTransparency=1, BorderSizePixel=0,
        ScrollBarThickness=2, ScrollBarImageColor3=T.Acc,
        CanvasSize=UDim2.new(0,0,0,0), AutomaticCanvasSize=Enum.AutomaticSize.Y,
        Visible=false, Parent=Content,
    })
    new("UIListLayout", {Padding=UDim.new(0,6), SortOrder=Enum.SortOrder.LayoutOrder, Parent=page})
    pages[name]=page; build(page)
end
local function switchTab(name)
    for n,p in pairs(pages) do p.Visible=(n==name) end
    for n,b in pairs(tabButtons) do
        TweenService:Create(b, TweenInfo.new(0.15), {BackgroundColor3=(n==name) and T.Acc or T.Bg2}):Play()
    end
end
local function addTabButton(name, order)
    local btn = new("TextButton", {
        Size=UDim2.new(1,-16,0,36), Position=UDim2.new(0,8,0,8+(order-1)*42),
        BackgroundColor3=T.Bg2, Text=name, TextColor3=T.Text,
        Font=Enum.Font.GothamSemibold, TextSize=13, Parent=Sidebar,
    })
    corner(btn, 8)
    btn.MouseButton1Click:Connect(function() switchTab(name) end)
    tabButtons[name]=btn
end
local function createToggle(parent, label, default, cb)
    local row = new("Frame", {Size=UDim2.new(1,-8,0,34), BackgroundColor3=T.Bg2, BorderSizePixel=0, Parent=parent})
    corner(row, 8)
    new("TextLabel", {
        Size=UDim2.new(1,-70,1,0), Position=UDim2.new(0,10,0,0), BackgroundTransparency=1,
        Text=label, TextColor3=T.Text, Font=Enum.Font.Gotham, TextSize=13,
        TextXAlignment=Enum.TextXAlignment.Left, Parent=row,
    })
    local track = new("Frame", {
        Size=UDim2.new(0,40,0,20), Position=UDim2.new(1,-50,0.5,-10),
        BackgroundColor3=default and T.Acc or T.Bg3, BorderSizePixel=0, Parent=row,
    })
    corner(track,10)
    local knob = new("Frame", {
        Size=UDim2.new(0,16,0,16),
        Position=default and UDim2.new(1,-18,0.5,-8) or UDim2.new(0,2,0.5,-8),
        BackgroundColor3=T.Text, BorderSizePixel=0, Parent=track,
    })
    corner(knob,8)
    local state=default
    local function apply()
        TweenService:Create(track, TweenInfo.new(0.15), {BackgroundColor3=state and T.Acc or T.Bg3}):Play()
        TweenService:Create(knob, TweenInfo.new(0.15), {Position=state and UDim2.new(1,-18,0.5,-8) or UDim2.new(0,2,0.5,-8)}):Play()
    end
    local click = new("TextButton", {Size=UDim2.new(1,0,1,0), BackgroundTransparency=1, Text="", Parent=row})
    click.MouseButton1Click:Connect(function()
        state=not state; apply(); if cb then cb(state) end
    end)
end
local function createSlider(parent, label, min, max, default, cb)
    local row = new("Frame", {Size=UDim2.new(1,-8,0,48), BackgroundColor3=T.Bg2, BorderSizePixel=0, Parent=parent})
    corner(row,8)
    new("TextLabel", {
        Size=UDim2.new(0.6,0,0,20), Position=UDim2.new(0,10,0,4), BackgroundTransparency=1,
        Text=label, TextColor3=T.Text, Font=Enum.Font.Gotham, TextSize=13,
        TextXAlignment=Enum.TextXAlignment.Left, Parent=row,
    })
    local valLabel = new("TextLabel", {
        Size=UDim2.new(0.35,0,0,20), Position=UDim2.new(0.65,-10,0,4), BackgroundTransparency=1,
        Text=tostring(default), TextColor3=T.Acc, Font=Enum.Font.GothamBold, TextSize=13,
        TextXAlignment=Enum.TextXAlignment.Right, Parent=row,
    })
    local track = new("Frame", {
        Size=UDim2.new(1,-20,0,8), Position=UDim2.new(0,10,1,-16),
        BackgroundColor3=T.Bg3, BorderSizePixel=0, Parent=row,
    })
    corner(track,4)
    local fill = new("Frame", {
        Size=UDim2.new((default-min)/(max-min),0,1,0),
        BackgroundColor3=T.Acc, BorderSizePixel=0, Parent=track,
    })
    corner(fill,4)
    local knob = new("Frame", {
        Size=UDim2.new(0,14,0,14),
        Position=UDim2.new((default-min)/(max-min),-7,0.5,-7),
        BackgroundColor3=T.Text, BorderSizePixel=0, Parent=track,
    })
    corner(knob,7)
    local value=default; local drag=false
    local function upd(x)
        local abs=track.AbsolutePosition.X; local w=track.AbsoluteSize.X
        if w<=0 then return end
        local t=math.clamp((x-abs)/w,0,1)
        value=math.floor(min+(max-min)*t+0.5)
        fill.Size=UDim2.new(t,0,1,0); knob.Position=UDim2.new(t,-7,0.5,-7); valLabel.Text=tostring(value)
        if cb then cb(value) end
    end
    track.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then drag=true; upd(i.Position.X) end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if drag and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then upd(i.Position.X) end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then drag=false end
    end)
end

buildTab("Visual", function(p)
    createToggle(p, "ESP", Config.ESP.Enabled, function(v) Config.ESP.Enabled=v end)
    createToggle(p, "Box", Config.ESP.Box, function(v) Config.ESP.Box=v end)
    createToggle(p, "Name", Config.ESP.Name, function(v) Config.ESP.Name=v end)
    createToggle(p, "Health", Config.ESP.Health, function(v) Config.ESP.Health=v end)
    createToggle(p, "Distance", Config.ESP.Distance, function(v) Config.ESP.Distance=v end)
    createToggle(p, "Tracer", Config.ESP.Tracer, function(v) Config.ESP.Tracer=v end)
    createToggle(p, "Team check", Config.ESP.TeamCheck, function(v) Config.ESP.TeamCheck=v end)
    createSlider(p, "Max dist", 300, 3000, Config.ESP.MaxDist, function(v) Config.ESP.MaxDist=v end)
end)
buildTab("Combat", function(p)
    createSlider(p, "Aim FOV", 40, 500, Config.Aimbot.FOV, function(v) Config.Aimbot.FOV=v end)
    createSlider(p, "Aim smooth", 5, 100, math.floor(Config.Aimbot.Smooth*100), function(v) Config.Aimbot.Smooth=v/100 end)
    createToggle(p, "Humanize", Config.Aimbot.Humanize, function(v) Config.Aimbot.Humanize=v end)
    createToggle(p, "Aim team check", Config.Aimbot.TeamCheck, function(v) Config.Aimbot.TeamCheck=v end)
    createToggle(p, "Silent aim", Config.Silent.Enabled, function(v) Config.Silent.Enabled=v end)
    createSlider(p, "Silent FOV", 40, 500, Config.Silent.FOV, function(v) Config.Silent.FOV=v end)
    createToggle(p, "Silent team check", Config.Silent.TeamCheck, function(v) Config.Silent.TeamCheck=v end)
end)
buildTab("Misc", function(p)
    createToggle(p, "Radar", Config.Radar.Enabled, function(v) Config.Radar.Enabled=v end)
    createSlider(p, "Radar range", 100, 800, Config.Radar.Range, function(v) Config.Radar.Range=v end)
    local info = new("TextLabel", {
        Size=UDim2.new(1,-8,0,64), BackgroundColor3=T.Bg2,
        Text="NetCore v2 · Drawing ESP\nаим: держи кнопку AIM справа\nsilent: только если игра шлёт цель в Remote",
        TextColor3=T.Sub, Font=Enum.Font.Gotham, TextSize=11, TextWrapped=true, Parent=p,
    })
    corner(info,8)
end)
addTabButton("Visual",1); addTabButton("Combat",2); addTabButton("Misc",3)
switchTab("Visual")

OpenBtn.MouseButton1Click:Connect(function() Main.Visible = not Main.Visible end)
UserInputService.InputBegan:Connect(function(i, gpe)
    if not gpe and i.KeyCode == Config.UI.ToggleKey then Main.Visible = not Main.Visible end
end)

-- ---------- кнопка AIM (hold-to-aim, мобильный вариант ПКМ) ----------
local AimBtn = new("TextButton", {
    Size=UDim2.new(0,64,0,64), Position=UDim2.new(1,-84,1,-260),
    BackgroundColor3=T.Bg2, BackgroundTransparency=0.2,
    Text="AIM", TextColor3=T.Acc, Font=Enum.Font.GothamBold, TextSize=14,
    Parent=ScreenGui, AutoButtonColor=false,
})
corner(AimBtn, 32); stroke(AimBtn, T.Acc, 1)

local aimHeld = false
AimBtn.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then
        aimHeld=true
        TweenService:Create(AimBtn, TweenInfo.new(0.1), {BackgroundColor3=T.Acc, TextColor3=T.Bg}):Play()
    end
end)
AimBtn.InputEnded:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then
        aimHeld=false
        TweenService:Create(AimBtn, TweenInfo.new(0.1), {BackgroundColor3=T.Bg2, TextColor3=T.Acc}):Play()
    end
end)

-- перетаскивание AIM-кнопки
do
    local ds, do_, drg = nil, nil, false
    AimBtn.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch then
            drg=true; ds=i.Position; do_=AimBtn.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if drg and i.UserInputType==Enum.UserInputType.Touch then
            local d=i.Position-ds
            if d.Magnitude>6 then
                AimBtn.Position=UDim2.new(do_.X.Scale, do_.X.Offset+d.X, do_.Y.Scale, do_.Y.Offset+d.Y)
            end
        end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch then drg=false end
    end)
end

-- ---------- target selection ----------
local function getRoot(p)
    local ch = p.Character
    if not ch then return nil end
    local hum = ch:FindFirstChildOfClass("Humanoid")
    local root = ch:FindFirstChild("HumanoidRootPart")
        or (hum and hum.RootPart)
        or ch.PrimaryPart
    return root, hum, ch, ch:FindFirstChild("Head")
end

local function isTeammate(p)
    return LocalPlayer.Team and p.Team and p.Team == LocalPlayer.Team
end

-- экранный центр — единственный «mouse» на мобиле
local function screenCenter()
    local vp = Camera.ViewportSize
    return Vector2.new(vp.X/2, vp.Y/2), vp
end

local function pickTarget(fov, teamCheck)
    local center, vp = screenCenter()
    local best, bestD = nil, fov
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            local root, hum, ch, head = getRoot(p)
            if root and hum and hum.Health > 0 then
                if not (teamCheck and isTeammate(p)) then
                    local target = head or root
                    local sp, onScreen = Camera:WorldToViewportPoint(target.Position)
                    if onScreen and sp.Z > 0 then
                        local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                        if d < bestD then best, bestD = p, d end
                    end
                end
            end
        end
    end
    return best
end

local function aimPointOf(p)
    if not p or not p.Character then return nil end
    local head = p.Character:FindFirstChild("Head")
    local root = p.Character:FindFirstChild("HumanoidRootPart")
    local t = head or root
    return t and t.Position
end

-- ---------- ESP на Drawing ----------
local esp = {} -- [player] = {box,name,dist,hpBg,hp,tracer}

local function createESP(p)
    if p == LocalPlayer or esp[p] then return end
    local e = {}
    e.box = Drawing.new("Square"); e.box.Thickness=1; e.box.Filled=false
    e.box.Color=T.Acc; e.box.Transparency=1; e.box.Visible=false

    e.name = Drawing.new("Text"); e.name.Size=14; e.name.Center=true; e.name.Outline=true
    e.name.Color=T.Text; e.name.Visible=false

    e.dist = Drawing.new("Text"); e.dist.Size=12; e.dist.Center=true; e.dist.Outline=true
    e.dist.Color=T.Sub; e.dist.Visible=false

    e.hpBg = Drawing.new("Square"); e.hpBg.Filled=true; e.hpBg.Color=Color3.fromRGB(30,30,30)
    e.hpBg.Transparency=0.55; e.hpBg.Visible=false

    e.hp = Drawing.new("Square"); e.hp.Filled=true; e.hp.Color=T.Green
    e.hp.Transparency=1; e.hp.Visible=false

    e.tracer = Drawing.new("Line"); e.tracer.Thickness=1; e.tracer.Color=T.Acc
    e.tracer.Transparency=1; e.tracer.Visible=false

    esp[p] = e
end
local function removeESP(p)
    local e = esp[p]
    if not e then return end
    for _, o in pairs(e) do pcall(function() o:Remove() end) end
    esp[p] = nil
end

Players.PlayerAdded:Connect(function(p)
    p.CharacterAdded:Connect(function()
        task.wait(0.2)
        createESP(p)
    end)
    createESP(p)
end)
Players.PlayerRemoving:Connect(removeESP)
for _, p in pairs(Players:GetPlayers()) do createESP(p) end

local function updateESP()
    local _, vp = screenCenter()
    for p, e in pairs(esp) do
        local root, hum, ch, head = getRoot(p)
        local ok = Config.ESP.Enabled and root and hum and hum.Health > 0
            and not (Config.ESP.TeamCheck and isTeammate(p))
        if ok then
            local topW = (head and head.Position or root.Position) + Vector3.new(0, 0.6, 0)
            local botW = root.Position - Vector3.new(0, 2.8, 0)
            local topS, topOn = Camera:WorldToViewportPoint(topW)
            local botS, botOn = Camera:WorldToViewportPoint(botW)
            local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            local dist = myRoot and math.floor((root.Position - myRoot.Position).Magnitude) or 0
            if (topOn or botOn) and dist <= Config.ESP.MaxDist then
                local x1, y1 = topS.X, topS.Y
                local x2, y2 = botS.X, botS.Y
                local h = math.abs(y2 - y1)
                local w = h * 0.55
                local bx, by = x1 - w/2, math.min(y1, y2)
                if Config.ESP.Box then
                    e.box.Position = Vector2.new(bx, by)
                    e.box.Size = Vector2.new(w, h)
                    e.box.Visible = true
                else
                    e.box.Visible = false
                end
                if Config.ESP.Name then
                    e.name.Text = p.Name
                    e.name.Position = Vector2.new(x1, by - 16)
                    e.name.Visible = true
                else
                    e.name.Visible = false
                end
                if Config.ESP.Distance then
                    e.dist.Text = dist .. "m"
                    e.dist.Position = Vector2.new(x1, by + h + 2)
                    e.dist.Visible = true
                else
                    e.dist.Visible = false
                end
                if Config.ESP.Health then
                    local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                    e.hpBg.Position = Vector2.new(bx - 7, by)
                    e.hpBg.Size = Vector2.new(3, h)
                    e.hpBg.Visible = true
                    e.hp.Position = Vector2.new(bx - 7, by + h*(1-frac))
                    e.hp.Size = Vector2.new(3, h*frac)
                    e.hp.Color = frac > 0.6 and T.Green or frac > 0.3 and T.Yellow or T.Red
                    e.hp.Visible = true
                else
                    e.hpBg.Visible = false; e.hp.Visible = false
                end
                if Config.ESP.Tracer then
                    e.tracer.From = Vector2.new(vp.X/2, vp.Y)
                    e.tracer.To = Vector2.new(x1, by)
                    e.tracer.Visible = true
                else
                    e.tracer.Visible = false
                end
            else
                e.box.Visible=false; e.name.Visible=false; e.dist.Visible=false
                e.hpBg.Visible=false; e.hp.Visible=false; e.tracer.Visible=false
            end
        else
            e.box.Visible=false; e.name.Visible=false; e.dist.Visible=false
            e.hpBg.Visible=false; e.hp.Visible=false; e.tracer.Visible=false
        end
    end
end

-- ---------- aimbot ----------
local noise = 0
RunService.RenderStepped:Connect(function(dt)
    if not aimHeld then return end
    local target = pickTarget(Config.Aimbot.FOV, Config.Aimbot.TeamCheck)
    local ap = aimPointOf(target)
    if not ap then return end
    if Config.Aimbot.Humanize then
        noise = noise + dt * 7
        ap = ap + Vector3.new(math.sin(noise)*0.05, math.cos(noise*1.3)*0.04, math.sin(noise*0.7)*0.05)
    end
    local cur = Camera.CFrame
    local goal = CFrame.lookAt(cur.Position, ap)
    Camera.CFrame = cur:Lerp(goal, Config.Aimbot.Smooth)
end)

-- ---------- silent aim ----------
if HAS_HOOK then
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
        local method = getnamecallmethod()
        local args = { ... }
        if not checkcaller() and Config.Silent.Enabled
            and (method=="FireServer" or method=="InvokeServer" or method=="Raycast" or method=="FindPartOnRay") then
            local target = pickTarget(Config.Silent.FOV, Config.Silent.TeamCheck)
            local ap = aimPointOf(target)
            if ap then
                local vp = Camera.ViewportSize
                local sp = Camera:WorldToViewportPoint(ap)
                for i, v in ipairs(args) do
                    local t = typeof(v)
                    if t == "CFrame" then
                        args[i] = CFrame.lookAt(v.Position, ap)
                    elseif t == "Vector2" then
                        if v.X >= 0 and v.Y >= 0 and v.X <= vp.X and v.Y <= vp.Y then
                            args[i] = Vector2.new(sp.X, sp.Y)
                        end
                    elseif t == "Vector3" then
                        local mag = v.Magnitude
                        if mag > 0.5 and mag < 2 then      -- unit-direction arg
                            args[i] = (ap - (args[i-1] or v)).Unit
                        elseif mag > 1000 and mag < 100000 then -- world pos arg
                            args[i] = ap
                        end
                    elseif t == "Ray" then
                        local dir = (ap - v.Origin).Unit * v.Direction.Magnitude
                        args[i] = Ray.new(v.Origin, dir)
                    end
                end
            end
            return oldNamecall(self, table.unpack(args))
        end
        return oldNamecall(self, ...)
    end)
end

-- ---------- radar ----------
local Radar = new("Frame", {
    Size=UDim2.new(0,150,0,150), Position=UDim2.new(1,-166,1,-166),
    BackgroundColor3=T.Bg, BackgroundTransparency=0.15, BorderSizePixel=0, Parent=ScreenGui,
})
corner(Radar, 75); stroke(Radar, T.Border, 1)
new("Frame", {
    Size=UDim2.new(0,6,0,6), AnchorPoint=Vector2.new(0.5,0.5),
    Position=UDim2.new(0.5,0,0.5,0), BackgroundColor3=T.Blue, BorderSizePixel=0, Parent=Radar,
})
local radarDots = {}
local function clearDots()
    for _, d in pairs(radarDots) do d:Destroy() end
    radarDots = {}
end
local RADAR_RADIUS = 68

local function updateRadar()
    if not Config.Radar.Enabled then Radar.Visible=false; return end
    Radar.Visible = true
    clearDots()
    local ch = LocalPlayer.Character
    local myRoot = ch and (ch:FindFirstChild("HumanoidRootPart") or (ch:FindFirstChildOfClass("Humanoid") and ch:FindFirstChildOfClass("Humanoid").RootPart))
    if not myRoot then return end
    local myPos = myRoot.Position
    local look = Camera.CFrame.LookVector
    local fwd = Vector2.new(look.X, look.Z)
    if fwd.Magnitude < 0.05 then
        local cf = myRoot.CFrame
        look = cf.LookVector; fwd = Vector2.new(look.X, look.Z)
        if fwd.Magnitude < 0.05 then return end
    end
    fwd = fwd.Unit
    local right = Vector2.new(-fwd.Y, fwd.X)
    local range = Config.Radar.Range
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            local root, hum = getRoot(p)
            if root and hum and hum.Health > 0 and not (Config.Radar.TeamCheck and isTeammate(p)) then
                local rel = root.Position - myPos
                local rx = rel.X * right.X + rel.Z * right.Y
                local ry = rel.X * fwd.X + rel.Z * fwd.Y
                local dm = math.sqrt(rx*rx + ry*ry)
                if dm <= range then
                    local px = rx / range * RADAR_RADIUS
                    local py = -ry / range * RADAR_RADIUS
                    local dot = new("Frame", {
                        Size=UDim2.new(0,5,0,5), AnchorPoint=Vector2.new(0.5,0.5),
                        Position=UDim2.new(0.5, px, 0.5, py),
                        BackgroundColor3=T.Red, BorderSizePixel=0, Parent=Radar,
                    })
                    corner(dot,3)
                    table.insert(radarDots, dot)
                end
            end
        end
    end
end

-- ---------- FOV circle (Drawing, всегда по центру) ----------
local fovCircle = Drawing.new("Circle")
fovCircle.Thickness = 1; fovCircle.Color = T.Acc; fovCircle.Filled = false
fovCircle.Transparency = 0.85; fovCircle.Visible = false

-- ---------- main loop ----------
local acc = 0
RunService.RenderStepped:Connect(function(dt)
    updateESP()
    acc = acc + dt
    if acc >= 0.05 then
        acc = 0
        updateRadar()
    end
    local c, _ = screenCenter()
    local showFov = aimHeld and Config.Aimbot.FOV or (Config.Silent.Enabled and Config.Silent.FOV)
    if showFov then
        fovCircle.Position = c
        fovCircle.Radius = Config.Silent.Enabled and Config.Silent.FOV or Config.Aimbot.FOV
        fovCircle.Visible = true
    else
        fovCircle.Visible = false
    end
end)