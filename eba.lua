--[[
    LAQAYPROJECT V2 - MOBILE REDESIGN
    Target: Delta Executor (Android)
    Features: Advanced ESP (Team Check), Binds, Full UI, Aimbot, Rage, etc.
]]

if getgenv().LaqayV2Loaded then
    getgenv().LaqayV2Unload()
end
getgenv().LaqayV2Loaded = true

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local Mouse = LocalPlayer:GetMouse()

local Connections = {}
local function Track(c) table.insert(Connections, c) return c end
local function Cleanup()
    for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    Connections = {}
end

-- ============================================================
-- 1. ЕДИНОЕ СОСТОЯНИЕ (STATE)
-- ============================================================
local State = {
    ESP = { Enabled = false, Box = true, Name = true, Health = true, Distance = true, Skeleton = false, Snapline = false, MaxDist = 1500, AllyColor = Color3.fromRGB(0, 150, 255), EnemyColor = Color3.fromRGB(255, 50, 50) },
    Aim = { Enabled = false, FOV = 250, Smooth = 0.3, Part = "Head", ShowFOV = true, Crosshair = true },
    Rage = { Enabled = false, Spin = false, SpinSpeed = 30, AutoJump = false },
    Combat = { HitMarker = true, KillCounter = 0 },
    Move = { WalkSpeed = 16, JumpPower = 50 },
    Radar = { Enabled = false, Size = 150, Scale = 1 },
    Player = { Fly = false, Noclip = false, InfJump = false },
    TP = { SavedPos = nil }
}

-- ============================================================
-- 2. UI УТИЛИТЫ И СОЗДАНИЕ ОКНА
-- ============================================================
local function Create(inst, props)
    local obj = Instance.new(inst)
    for k, v in pairs(props) do obj[k] = v end
    return obj
end

local function Corner(parent, radius)
    return Create("UICorner", { CornerRadius = UDim.new(0, radius), Parent = parent })
end

local function Stroke(parent, color, thickness)
    return Create("UIStroke", { Color = color, Thickness = thickness or 1, Parent = parent })
end

-- Корневой GUI
local ScreenGui = Create("ScreenGui", { Name = "LaqayV2", ResetOnSpawn = false, Parent = pcall(function() return game:GetService("CoreGui") end) and game:GetService("CoreGui") or LocalPlayer:WaitForChild("PlayerGui") })

-- Плавающая кнопка вызова меню (свернутое состояние)
local OpenBtn = Create("TextButton", {
    Size = UDim2.new(0, 60, 0, 60), Position = UDim2.new(0, 20, 0, 100),
    BackgroundColor3 = Color3.fromRGB(10, 10, 10), TextColor3 = Color3.fromRGB(150, 50, 255),
    Text = "LP", Font = Enum.Font.GothamBlack, TextSize = 24, Visible = false, Parent = ScreenGui
})
Corner(OpenBtn, 30)
Stroke(OpenBtn, Color3.fromRGB(150, 50, 255), 2)

-- Главное окно
local MainFrame = Create("Frame", {
    Size = UDim2.new(0, 320, 0, 460), Position = UDim2.new(0.5, -160, 0.5, -230),
    BackgroundColor3 = Color3.fromRGB(5, 5, 5), BorderSizePixel = 0, Parent = ScreenGui, ClipsDescendants = true
})
Corner(MainFrame, 12)
Stroke(MainFrame, Color3.fromRGB(150, 50, 255), 2)

-- Заголовок (для перетаскивания)
local TitleBar = Create("Frame", { Size = UDim2.new(1, 0, 0, 45), BackgroundColor3 = Color3.fromRGB(10, 10, 10), Parent = MainFrame })
Corner(TitleBar, 12)
Create("Frame", { Size = UDim2.new(1, 0, 0, 15), Position = UDim2.new(0, 0, 1, -15), BackgroundColor3 = Color3.fromRGB(10, 10, 10), Parent = TitleBar }) -- скрыть нижние углы

local TitleText = Create("TextLabel", { Size = UDim2.new(1, -90, 1, 0), Position = UDim2.new(0, 15, 0, 0), BackgroundTransparency = 1, Text = "LAQAYPROJECT V2", TextColor3 = Color3.fromRGB(255, 255, 255), Font = Enum.Font.GothamBold, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, Parent = TitleBar })

-- Кнопка свернуть (в плавающую)
local MinBtn = Create("TextButton", { Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(1, -70, 0.5, -15), BackgroundColor3 = Color3.fromRGB(30, 30, 30), Text = "—", TextColor3 = Color3.fromRGB(255, 255, 255), Font = Enum.Font.GothamBold, Parent = TitleBar })
Corner(MinBtn, 6)

-- Кнопка закрыть (Unload)
local CloseBtn = Create("TextButton", { Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(1, -35, 0.5, -15), BackgroundColor3 = Color3.fromRGB(150, 30, 30), Text = "X", TextColor3 = Color3.fromRGB(255, 255, 255), Font = Enum.Font.GothamBold, Parent = TitleBar })
Corner(CloseBtn, 6)

-- Вкладки (верхняя панель)
local TabScroller = Create("ScrollingFrame", { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 0, 45), BackgroundTransparency = 1, ScrollBarThickness = 0, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.X, Parent = MainFrame })
local TabLayout = Create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = TabScroller })
Create("UIPadding", { PaddingLeft = UDim.new(0, 10), Parent = TabScroller })

-- Контент
local ContentFrame = Create("Frame", { Size = UDim2.new(1, 0, 1, -85), Position = UDim2.new(0, 0, 0, 85), BackgroundTransparency = 1, Parent = MainFrame })

-- ============================================================
-- 3. СИСТЕМА КОМПОНЕНТОВ (Слайдеры, Тогглы)
-- ============================================================
local Tabs = {}
local CurrentTab = nil

local function CreateTab(name)
    local btn = Create("TextButton", { Size = UDim2.new(0, 70, 1, 0), BackgroundColor3 = Color3.fromRGB(20, 20, 20), TextColor3 = Color3.fromRGB(200, 200, 200), Text = name, Font = Enum.Font.GothamBold, TextSize = 11, Parent = TabScroller })
    Corner(btn, 6)
    
    local scroll = Create("ScrollingFrame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ScrollBarThickness = 2, ScrollBarImageColor3 = Color3.fromRGB(150, 50, 255), CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, Parent = ContentFrame })
    local layout = Create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
    Create("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), Parent = scroll })
    
    Tabs[name] = { Button = btn, Content = scroll }
    
    btn.MouseButton1Click:Connect(function()
        for _, t in pairs(Tabs) do t.Content.Visible = false; t.Button.BackgroundColor3 = Color3.fromRGB(20, 20, 20) end
        scroll.Visible = true
        btn.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
    end)
    return scroll
end

local Components = {}

function Components.Toggle(parent, text, default, callback)
    local f = Create("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.fromRGB(15, 15, 15), Parent = parent })
    Corner(f, 8)
    Create("TextLabel", { Size = UDim2.new(0.7, 0, 1, 0), Position = UDim2.new(0, 10, 0, 0), BackgroundTransparency = 1, Text = text, TextColor3 = Color3.fromRGB(255, 255, 255), Font = Enum.Font.Gotham, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = f })
    
    local b = Create("TextButton", { Size = UDim2.new(0, 50, 0, 26), Position = UDim2.new(1, -60, 0.5, -13), BackgroundColor3 = default and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(40, 40, 40), Text = default and "ON" or "OFF", TextColor3 = Color3.fromRGB(255, 255, 255), Font = Enum.Font.GothamBold, TextSize = 11, Parent = f })
    Corner(b, 13)
    
    local state = default
    b.MouseButton1Click:Connect(function()
        state = not state
        TweenService:Create(b, TweenInfo.new(0.2), { BackgroundColor3 = state and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(40, 40, 40) }):Play()
        b.Text = state and "ON" or "OFF"
        if callback then callback(state) end
    end)
    return f
end

function Components.Slider(parent, text, min, max, default, callback)
    local f = Create("Frame", { Size = UDim2.new(1, 0, 0, 55), BackgroundColor3 = Color3.fromRGB(15, 15, 15), Parent = parent })
    Corner(f, 8)
    Create("TextLabel", { Size = UDim2.new(0.7, 0, 0, 20), Position = UDim2.new(0, 10, 0, 5), BackgroundTransparency = 1, Text = text, TextColor3 = Color3.fromRGB(255, 255, 255), Font = Enum.Font.Gotham, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = f })
    local valLabel = Create("TextLabel", { Size = UDim2.new(0, 40, 0, 20), Position = UDim2.new(1, -50, 0, 5), BackgroundTransparency = 1, Text = tostring(default), TextColor3 = Color3.fromRGB(150, 50, 255), Font = Enum.Font.GothamBold, TextSize = 13, Parent = f })
    
    local track = Create("Frame", { Size = UDim2.new(1, -20, 0, 6), Position = UDim2.new(0, 10, 1, -15), BackgroundColor3 = Color3.fromRGB(40, 40, 40), Parent = f })
    Corner(track, 3)
    local fill = Create("Frame", { Size = UDim2.new((default - min)/(max - min), 0, 1, 0), BackgroundColor3 = Color3.fromRGB(150, 50, 255), Parent = track })
    Corner(fill, 3)
    local knob = Create("Frame", { Size = UDim2.new(0, 14, 0, 14), Position = UDim2.new((default - min)/(max - min), -7, 0.5, -7), BackgroundColor3 = Color3.fromRGB(255, 255, 255), Parent = track })
    Corner(knob, 7)
    
    local dragging = false
    local function update(x)
        local rel = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        local val = math.floor(min + (max - min) * rel)
        fill.Size = UDim2.new(rel, 0, 1, 0)
        knob.Position = UDim2.new(rel, -7, 0.5, -7)
        valLabel.Text = tostring(val)
        if callback then callback(val) end
    end
    
    track.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true; update(i.Position.X) end end)
    Track(UserInputService.InputChanged:Connect(function(i) if dragging and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then update(i.Position.X) end end))
    Track(UserInputService.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end end))
    return f
end

function Components.Button(parent, text, callback)
    local b = Create("TextButton", { Size = UDim2.new(1, 0, 0, 35), BackgroundColor3 = Color3.fromRGB(30, 30, 30), Text = text, TextColor3 = Color3.fromRGB(255, 255, 255), Font = Enum.Font.GothamBold, TextSize = 12, Parent = parent })
    Corner(b, 6)
    b.MouseButton1Click:Connect(function() if callback then callback() end end)
    return b
end

-- ============================================================
-- 4. НАПОЛНЕНИЕ ВКЛАДОК
-- ============================================================
local function IsEnemy(player)
    if player == LocalPlayer then return false end
    if not player.Team or not LocalPlayer.Team then return true end -- Если нет команд, все враги
    return player.Team ~= LocalPlayer.Team
end

-- HOME
local home = CreateTab("HOME")
Components.Button(home, "LaqayProject V2 | Mobile", function() end)
Components.Button(home, "Discord: dsc.gg/laqay", function() end)

-- VISUALS
local vis = CreateTab("VISUALS")
Components.Toggle(vis, "ESP Enabled", false, function(v) State.ESP.Enabled = v end)
Components.Toggle(vis, "Box ESP", true, function(v) State.ESP.Box = v end)
Components.Toggle(vis, "Name ESP", true, function(v) State.ESP.Name = v end)
Components.Toggle(vis, "Health ESP", true, function(v) State.ESP.Health = v end)
Components.Toggle(vis, "Distance ESP", true, function(v) State.ESP.Distance = v end)
Components.Toggle(vis, "Skeleton", false, function(v) State.ESP.Skeleton = v end)
Components.Toggle(vis, "Snaplines", false, function(v) State.ESP.Snapline = v end)
Components.Slider(vis, "Max Distance", 100, 3000, 1500, function(v) State.ESP.MaxDist = v end)

-- AIM
local aim = CreateTab("AIM")
Components.Toggle(aim, "Aimbot (Enemies Only)", false, function(v) State.Aim.Enabled = v end)
Components.Slider(aim, "FOV Radius", 50, 600, 250, function(v) State.Aim.FOV = v end)
Components.Slider(aim, "Smoothness (1-100)", 1, 100, 30, function(v) State.Aim.Smooth = v / 100 end)
Components.Toggle(aim, "Show FOV Circle", true, function(v) State.Aim.ShowFOV = v end)
Components.Toggle(aim, "Show Crosshair", true, function(v) State.Aim.Crosshair = v end)
Components.Button(aim, "Target: HEAD", function() State.Aim.Part = (State.Aim.Part == "Head") and "HumanoidRootPart" or "Head" end)

-- RAGE
local rage = CreateTab("RAGE")
Components.Toggle(rage, "Rage Mode", false, function(v) State.Rage.Enabled = v end)
Components.Toggle(rage, "Spin", false, function(v) State.Rage.Spin = v end)
Components.Slider(rage, "Spin Speed", 10, 100, 30, function(v) State.Rage.SpinSpeed = v end)
Components.Toggle(rage, "Auto Jump", false, function(v) State.Rage.AutoJump = v end)

-- COMBAT
local combat = CreateTab("COMBAT")
Components.Toggle(combat, "Hit Marker", true, function(v) State.Combat.HitMarker = v end)
Components.Button(combat, "Reset Kills", function() State.Combat.KillCounter = 0 end)

-- MOVEMENT
local move = CreateTab("MOVEMENT")
Components.Slider(move, "WalkSpeed", 16, 200, 16, function(v) State.Move.WalkSpeed = v; if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then LocalPlayer.Character.Humanoid.WalkSpeed = v end end)
Components.Slider(move, "JumpPower", 50, 300, 50, function(v) State.Move.JumpPower = v; if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then LocalPlayer.Character.Humanoid.JumpPower = v end end)

-- PLAYER
local plr = CreateTab("PLAYER")
Components.Toggle(plr, "Noclip", false, function(v) State.Player.Noclip = v end)
Components.Toggle(plr, "Infinite Jump", false, function(v) State.Player.InfJump = v end)

-- TELEPORT
local tp = CreateTab("TELEPORT")
Components.Button(tp, "Save Position", function()
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if hrp then State.TP.SavedPos = hrp.CFrame end
end)
Components.Button(tp, "Teleport to Saved", function()
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if hrp and State.TP.SavedPos then hrp.CFrame = State.TP.SavedPos end
end)

-- RADAR
local radarTab = CreateTab("RADAR")
Components.Toggle(radarTab, "Enable Radar", false, function(v) State.Radar.Enabled = v; RadarGui.Visible = v end)
Components.Slider(radarTab, "Radar Size", 100, 250, 150, function(v) State.Radar.Size = v; RadarGui.Size = UDim2.new(0, v, 0, v) end)

-- EXTRA
local extra = CreateTab("EXTRA")
Components.Button(extra, "Rejoin", function() game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer) end)
Components.Button(extra, "Reset Character", function() LocalPlayer.Character:BreakJoints() end)

-- SETTINGS (Тут бинды)
local set = CreateTab("SETTINGS")
Components.Button(set, "Unload Script", function() getgenv().LaqayV2Unload() end)

-- ============================================================
-- 5. СИСТЕМА БИНДОВ (HOTKEYS)
-- ============================================================
local BindGui = Create("Frame", { Size = UDim2.new(0, 200, 0, 50), Position = UDim2.new(0.5, -100, 1, -70), BackgroundTransparency = 1, Parent = ScreenGui })
local BindLayout = Create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), Parent = BindGui })

local function AddBind(text, stateKey, toggleVar)
    local btn = Create("TextButton", { Size = UDim2.new(0, 60, 0, 40), BackgroundColor3 = Color3.fromRGB(20, 20, 20), TextColor3 = Color3.fromRGB(255, 255, 255), Text = text, Font = Enum.Font.GothamBold, TextSize = 10, Parent = BindGui })
    Corner(btn, 8)
    Stroke(btn, Color3.fromRGB(150, 50, 255), 1)
    
    -- Делаем кнопку перетаскиваемой
    local dragging, dragStart, startPos
    btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos = btn.Position
        end
    end)
    Track(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = input.Position - dragStart
            btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
    Track(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end))
    
    btn.MouseButton1Click:Connect(function()
        State[stateKey][toggleVar] = not State[stateKey][toggleVar]
        btn.BackgroundColor3 = State[stateKey][toggleVar] and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(20, 20, 20)
    end)
end

Components.Button(set, "Bind: Aimbot", function() AddBind("AIM", "Aim", "Enabled") end)
Components.Button(set, "Bind: ESP", function() AddBind("ESP", "ESP", "Enabled") end)
Components.Button(set, "Bind: Rage", function() AddBind("RAGE", "Rage", "Enabled") end)

-- ============================================================
-- 6. ПЕРЕТАСКИВАНИЕ ОКНА
-- ============================================================
local dragging, dragInput, dragStart, startPos
TitleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true; dragStart = input.Position; startPos = MainFrame.Position
        input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false end end)
    end
end)
Track(UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end))

MinBtn.MouseButton1Click:Connect(function() MainFrame.Visible = false; OpenBtn.Visible = true end)
OpenBtn.MouseButton1Click:Connect(function() MainFrame.Visible = true; OpenBtn.Visible = false end)

-- ============================================================
-- 7. ФУНКЦИИ ИГРЫ (DRAWING API ДЛЯ ESP, AIMBOT)
-- ============================================================
local Drawings = {}
local function CreateDrawing(class, props)
    local ok, obj = pcall(function() return Drawing.new(class) end)
    if not ok then return nil end
    for k, v in pairs(props) do obj[k] = v end
    table.insert(Drawings, obj)
    return obj
end

local ESPCache = {}

local function CleanupDrawings()
    for _, obj in ipairs(Drawings) do pcall(function() obj:Remove() end) end
    Drawings = {}
    ESPCache = {}
end

-- FOV Circle & Crosshair
local FOVCircle = CreateDrawing("Circle", { Thickness = 1, Color = Color3.fromRGB(150, 50, 255), Filled = false, Visible = false })
local CrosshairH = CreateDrawing("Line", { Thickness = 1, Color = Color3.fromRGB(255, 255, 255), Visible = false })
local CrosshairV = CreateDrawing("Line", { Thickness = 1, Color = Color3.fromRGB(255, 255, 255), Visible = false })

-- Radar UI
local RadarGui = Create("Frame", { Size = UDim2.new(0, 150, 0, 150), Position = UDim2.new(1, -170, 0, 100), BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = 0.4, BorderSizePixel = 0, Visible = false, Parent = ScreenGui })
Corner(RadarGui, 75)
Stroke(RadarGui, Color3.fromRGB(150, 50, 255), 2)
-- Центральный маркер радара (ты)
Create("Frame", { Size = UDim2.new(0, 6, 0, 6), Position = UDim2.new(0.5, -3, 0.5, -3), BackgroundColor3 = Color3.fromRGB(255, 255, 255), Parent = RadarGui })
local RadarDots = {}

-- ============================================================
-- 7. ФУНКЦИИ ИГРЫ (DRAWING API, ESP, AIMBOT)
-- ============================================================
local Drawings = {}
local function CreateDrawing(class, props)
    local ok, obj = pcall(function() return Drawing.new(class) end)
    if not ok or not obj then return nil end
    for k, v in pairs(props) do 
        pcall(function() obj[k] = v end) 
    end
    table.insert(Drawings, obj)
    return obj
end

local ESPCache = {}

-- FOV Circle & Crosshair
local FOVCircle = CreateDrawing("Circle", { Thickness = 1, Color = Color3.fromRGB(150, 50, 255), Filled = false, Visible = false })
local CrosshairH = CreateDrawing("Line", { Thickness = 1, Color = Color3.fromRGB(255, 255, 255), Visible = false })
local CrosshairV = CreateDrawing("Line", { Thickness = 1, Color = Color3.fromRGB(255, 255, 255), Visible = false })

-- Получение цели (ТОЛЬКО ВРАГИ)
local function GetTarget()
    local closest = nil
    local shortest = State.Aim.FOV
    local center = Camera.ViewportSize / 2
    
    for _, p in ipairs(Players:GetPlayers()) do
        if IsEnemy(p) and p.Character and p.Character:FindFirstChild("Humanoid") and p.Character.Humanoid.Health > 0 then
            local part = p.Character:FindFirstChild(State.Aim.Part)
            if part then
                local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen then
                    local dist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                    if dist < shortest then
                        shortest = dist
                        closest = part
                    end
                end
            end
        end
    end
    return closest
end

-- Отрисовка FOV, Прицела и Работа Аимбота
Track(RunService.RenderStepped:Connect(function()
    -- FOV & Crosshair
    if State.Aim.ShowFOV and State.Aim.Enabled and FOVCircle then
        FOVCircle.Visible = true
        FOVCircle.Position = Camera.ViewportSize / 2
        FOVCircle.Radius = State.Aim.FOV
    elseif FOVCircle then 
        FOVCircle.Visible = false 
    end
    
    if State.Aim.Crosshair and CrosshairH and CrosshairV then
        CrosshairH.Visible = true; CrosshairV.Visible = true
        local c = Camera.ViewportSize / 2
        CrosshairH.From = Vector2.new(c.X - 5, c.Y); CrosshairH.To = Vector2.new(c.X + 5, c.Y)
        CrosshairV.From = Vector2.new(c.X, c.Y - 5); CrosshairV.To = Vector2.new(c.X, c.Y + 5)
    elseif CrosshairH and CrosshairV then 
        CrosshairH.Visible = false; CrosshairV.Visible = false 
    end
    
    -- Aimbot
    if State.Aim.Enabled then
        local target = GetTarget()
        if target then
            local cf = CFrame.lookAt(Camera.CFrame.Position, target.Position)
            Camera.CFrame = Camera.CFrame:Lerp(cf, 1 - State.Aim.Smooth)
        end
    end
end))

-- Отрисовка ESP и Радара
Track(RunService.Heartbeat:Connect(function()
    -- ESP
    if not State.ESP.Enabled then
        for _, v in pairs(ESPCache) do
            for _, d in pairs(v) do if d then d.Visible = false end end
        end
    else
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                local dist = (p.Character.HumanoidRootPart.Position - Camera.CFrame.Position).Magnitude
                
                if dist <= State.ESP.MaxDist then
                    if not ESPCache[p] then
                        ESPCache[p] = {
                            Box = CreateDrawing("Square", { Thickness = 1, Filled = false }),
                            Name = CreateDrawing("Text", { Center = true, Outline = true, Size = 14, Font = 2 }),
                            Health = CreateDrawing("Text", { Center = true, Outline = true, Size = 12, Font = 2 }),
                            Dist = CreateDrawing("Text", { Center = true, Outline = true, Size = 12, Font = 2 }),
                            Snapline = CreateDrawing("Line", { Thickness = 1 }),
                            Head = CreateDrawing("Circle", { Thickness = 2, Filled = true })
                        }
                    end
                    
                    local cache = ESPCache[p]
                    local hrp = p.Character.HumanoidRootPart
                    local head = p.Character:FindFirstChild("Head") or hrp
                    local pos, onScreen = Camera:WorldToViewportPoint(hrp.Position)
                    
                    if onScreen then
                        local color = IsEnemy(p) and State.ESP.EnemyColor or State.ESP.AllyColor
                        local hum = p.Character:FindFirstChild("Humanoid")
                        
                        -- Box
                        if State.ESP.Box and cache.Box then
                            cache.Box.Visible = true
                            cache.Box.Color = color
                            local size = (Camera:WorldToViewportPoint(hrp.Position + Vector3.new(0, 3, 0)) - Camera:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3, 0)))
                            local height = math.abs(size.Y)
                            local width = height / 2
                            cache.Box.Size = Vector2.new(width, height)
                            cache.Box.Position = Vector2.new(pos.X - width/2, pos.Y - height/2)
                        elseif cache.Box then cache.Box.Visible = false end
                        
                        -- Name
                        if State.ESP.Name and cache.Name then 
                            cache.Name.Visible = true; cache.Name.Color = color; cache.Name.Text = p.Name; cache.Name.Position = Vector2.new(pos.X, pos.Y - 25) 
                        elseif cache.Name then cache.Name.Visible = false end
                        
                        -- Health
                        if State.ESP.Health and hum and cache.Health then 
                            cache.Health.Visible = true; cache.Health.Color = color; cache.Health.Text = "HP: " .. math.floor(hum.Health); cache.Health.Position = Vector2.new(pos.X, pos.Y + 20) 
                        elseif cache.Health then cache.Health.Visible = false end
                        
                        -- Distance
                        if State.ESP.Distance and cache.Dist then 
                            cache.Dist.Visible = true; cache.Dist.Color = color; cache.Dist.Text = math.floor(dist) .. "m"; cache.Dist.Position = Vector2.new(pos.X, pos.Y + 35) 
                        elseif cache.Dist then cache.Dist.Visible = false end
                        
                        -- Snapline
                        if State.ESP.Snapline and cache.Snapline then 
                            cache.Snapline.Visible = true; cache.Snapline.Color = color; cache.Snapline.From = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y); cache.Snapline.To = Vector2.new(pos.X, pos.Y) 
                        elseif cache.Snapline then cache.Snapline.Visible = false end
                        
                        -- Head
                        if cache.Head then
                            cache.Head.Visible = true; cache.Head.Color = color; cache.Head.Radius = 4
                            local hpos, hon = Camera:WorldToViewportPoint(head.Position)
                            if hon then cache.Head.Position = Vector2.new(hpos.X, hpos.Y) end
                        end
                        
                    else
                        for _, d in pairs(cache) do if d then d.Visible = false end end
                    end
                elseif ESPCache[p] then
                    for _, d in pairs(ESPCache[p]) do if d then d.Visible = false end end
                end
            end
        end
    end

    -- Radar
    if State.Radar.Enabled then
        for _, dot in pairs(RadarDots) do pcall(function() dot:Destroy() end) end
        RadarDots = {}
        local myHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if myHrp then
            local half = State.Radar.Size / 2
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                    local rel = p.Character.HumanoidRootPart.Position - myHrp.Position
                    local angle = math.atan2(rel.X, rel.Z)
                    local dist = math.min(rel.Magnitude * State.Radar.Scale, half - 10)
                    local x = half + math.sin(angle) * dist
                    local y = half - math.cos(angle) * dist
                    
                    local dot = Create("Frame", { 
                        Size = UDim2.new(0, 6, 0, 6), 
                        Position = UDim2.new(0, x - 3, 0, y - 3), 
                        BackgroundColor3 = IsEnemy(p) and Color3.fromRGB(255,50,50) or Color3.fromRGB(0,150,255), 
                        Parent = RadarGui 
                    })
                    Corner(dot, 3)
                    table.insert(RadarDots, dot)
                end
            end
        end
    end
end))

-- Rage, Noclip и другие фишки
Track(RunService.Heartbeat:Connect(function()
    -- Rage Mode
    if State.Rage.Enabled then
        local char = LocalPlayer.Character
        if char and char:FindFirstChild("HumanoidRootPart") and char:FindFirstChild("Humanoid") then
            if State.Rage.Spin then 
                char.HumanoidRootPart.CFrame = char.HumanoidRootPart.CFrame * CFrame.Angles(0, math.rad(State.Rage.SpinSpeed), 0) 
            end
            if State.Rage.AutoJump then 
                if char.Humanoid:GetState() == Enum.HumanoidStateType.Landed then 
                    char.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping) 
                end 
            end
        end
    end

    -- Noclip
    if State.Player.Noclip and LocalPlayer.Character then
        for _, v in pairs(LocalPlayer.Character:GetDescendants()) do
            if v:IsA("BasePart") and v.CanCollide then v.CanCollide = false end
        end
    end
end))

-- Infinite Jump
Track(UserInputService.JumpRequest:Connect(function()
    if State.Player.InfJump and LocalPlayer.Character then
        local hum = LocalPlayer.Character:FindFirstChild("Humanoid")
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end))

-- ============================================================
-- 8. ОЧИСТКА И ЗАВЕРШЕНИЕ
-- ============================================================
getgenv().LaqayV2Unload = function()
    Cleanup()
    for _, obj in ipairs(Drawings) do pcall(function() obj:Remove() end) end
    Drawings = {}
    if ScreenGui then ScreenGui:Destroy() end
    getgenv().LaqayV2Loaded = false
    warn("[LaqayProject] Script Unloaded.")
end

CloseBtn.MouseButton1Click:Connect(function()
    getgenv().LaqayV2Unload()
end)

-- Активация первой вкладки при запуске
Tabs["HOME"].Button.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
Tabs["HOME"].Content.Visible = true

print("[LaqayProject V2] Loaded successfully. Mobile UI ready.")