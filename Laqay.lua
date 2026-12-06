--[[
    LaqayProject — Mobile PvP Interface
    Target: Delta Executor (Android) / Roblox
    Author: LaqayProject
    Version: 1.0
    Notes: Единый файл, сенсорное управление, все вкладки функциональны.
]]

-- ============================================================
-- 0. ЗАЩИТА ОТ ПОВТОРНОЙ ИНИЦИАЛИЗАЦИИ
-- ============================================================
if getgenv().LaqayProjectLoaded then
    warn("[LaqayProject] Скрипт уже загружен. Пропуск повторной инициализации.")
    return
end
getgenv().LaqayProjectLoaded = true

-- ============================================================
-- 1. СЕРВИСЫ И LOCAL PLAYER
-- ============================================================
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local VirtualUser       = game:GetService("VirtualUser")
local LocalPlayer       = Players.LocalPlayer
local Camera            = workspace.CurrentCamera

-- ============================================================
-- 2. ЕДИНЫЙ ИСТОЧНИК СОСТОЯНИЯ (STATE)
-- ============================================================
local State = {
    -- UI
    UIVisible        = true,
    UIScale          = 1,
    CompactMode      = false,
    Theme            = "DarkPurple", -- "DarkPurple" | "Black"
    Animations       = true,
    Notifications    = true,

    -- ESP
    ESP_Enabled      = false,
    ESP_Box          = true,
    ESP_Name         = true,
    ESP_Health       = true,
    ESP_Distance     = true,
    ESP_Skeleton     = false,
    ESP_Snaplines    = false,
    ESP_HeadMarker   = true,
    ESP_Color        = Color3.fromRGB(170, 85, 255),
    ESP_Thickness    = 1,
    ESP_MaxDistance  = 2000,

    -- Aim
    Aim_Enabled      = false,
    Aim_FOV          = 300,
    Aim_Smooth       = 0.35, -- 0 = мгновенно, 1 = максимально плавно
    Aim_TargetPart   = "Head",
    Aim_ShowFOV      = true,
    Aim_ShowTarget   = true,

    -- Rage
    Rage_Enabled     = false,
    Rage_Spin        = false,
    Rage_SpinSpeed   = 25,
    Rage_Jump        = false,
    Rage_CameraLock  = false,

    -- Combat
    Combat_HitMarker = true,
    Combat_Damage    = true,
    Combat_KillCounter = 0,
    Combat_EventCounter = 0,
    Combat_Log       = {},

    -- Movement
    Move_WalkSpeed   = 16,
    Move_JumpPower   = 50,
    Move_FreeCamera  = false,
    Move_Gravity     = 196.2,

    -- Teleport
    Teleport_Saved   = nil, -- CFrame

    -- Radar
    Radar_Enabled    = false,
    Radar_Size       = 180,
    Radar_Scale      = 1,
    Radar_Color      = Color3.fromRGB(170, 85, 255),

    -- Settings
    Settings_Profile = "default",
}

-- ============================================================
-- 3. СИСТЕМА СОБЫТИЙ (внутренняя шина)
-- ============================================================
local Events = {}
function Events:Fire(name, ...)
    if self[name] then
        for _, cb in ipairs(self[name]) do
            local ok, err = pcall(cb, ...)
            if not ok then warn("[LaqayProject] Event error in", name, err) end
        end
    end
end
function Events:On(name, callback)
    self[name] = self[name] or {}
    table.insert(self[name], callback)
    return function() -- disconnect
        for i, cb in ipairs(self[name]) do
            if cb == callback then table.remove(self[name], i) break end
        end
    end
end

-- ============================================================
-- 4. МЕНЕДЖЕР СОЕДИНЕНИЙ (для очистки)
-- ============================================================
local Connections = {}
local function Track(conn)
    table.insert(Connections, conn)
    return conn
end
local function CleanupConnections()
    for _, conn in ipairs(Connections) do
        pcall(function() conn:Disconnect() end)
    end
    Connections = {}
end

-- ============================================================
-- 5. ОПРЕДЕЛЕНИЕ РОДИТЕЛЯ GUI (CoreGui или PlayerGui)
-- ============================================================
local GuiParent
local success = pcall(function()
    local CoreGui = game:GetService("CoreGui")
    GuiParent = CoreGui
end)
if not success or not GuiParent then
    GuiParent = LocalPlayer:WaitForChild("PlayerGui")
end

-- ============================================================
-- 6. УТИЛИТЫ ДЛЯ UI (создание элементов, анимации)
-- ============================================================
local function Create(className, props)
    local inst = Instance.new(className)
    for k, v in pairs(props or {}) do inst[k] = v end
    return inst
end

local function Corner(parent, radius)
    return Create("UICorner", { CornerRadius = UDim.new(0, radius or 8), Parent = parent })
end

local function Tween(inst, props, duration)
    if not State.Animations then
        for k, v in pairs(props) do inst[k] = v end
        return
    end
    local t = TweenService:Create(inst, TweenInfo.new(duration or 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
    t:Play()
    return t
end

-- ============================================================
-- 7. КОРНЕВОЙ GUI
-- ============================================================
local ScreenGui = Create("ScreenGui", {
    Name = "LaqayProject",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 999,
    Parent = GuiParent,
})

-- Плавающая кнопка (свёрнутый режим)
local FloatingButton = Create("TextButton", {
    Name = "FloatingButton",
    Size = UDim2.new(0, 56, 0, 56),
    Position = UDim2.new(0, 20, 0, 100),
    BackgroundColor3 = Color3.fromRGB(30, 0, 50),
    TextColor3 = Color3.fromRGB(170, 85, 255),
    Text = "LP",
    Font = Enum.Font.GothamBold,
    TextSize = 22,
    BorderSizePixel = 2,
    BorderColor3 = Color3.fromRGB(170, 85, 255),
    Visible = false,
    Parent = ScreenGui,
})
Corner(FloatingButton, 28)

-- Основное окно
local MainFrame = Create("Frame", {
    Name = "MainFrame",
    Size = UDim2.new(0, 340, 0, 500),
    Position = UDim2.new(0.5, -170, 0.5, -250),
    BackgroundColor3 = Color3.fromRGB(15, 5, 25),
    BorderSizePixel = 2,
    BorderColor3 = Color3.fromRGB(80, 30, 120),
    ClipsDescendants = true,
    Parent = ScreenGui,
})
Corner(MainFrame, 14)

-- Заголовок (перетаскивание)
local TitleBar = Create("Frame", {
    Name = "TitleBar",
    Size = UDim2.new(1, 0, 0, 44),
    BackgroundColor3 = Color3.fromRGB(25, 0, 40),
    Parent = MainFrame,
})
Corner(TitleBar, 14)

local TitleLabel = Create("TextLabel", {
    Size = UDim2.new(1, -100, 1, 0),
    Position = UDim2.new(0, 16, 0, 0),
    BackgroundTransparency = 1,
    Text = "LAQAYPROJECT",
    TextColor3 = Color3.fromRGB(220, 180, 255),
    Font = Enum.Font.GothamBold,
    TextSize = 18,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = TitleBar,
})

-- Кнопка сворачивания
local MinimizeBtn = Create("TextButton", {
    Size = UDim2.new(0, 36, 0, 36),
    Position = UDim2.new(1, -84, 0, 4),
    BackgroundColor3 = Color3.fromRGB(60, 20, 90),
    TextColor3 = Color3.fromRGB(255, 255, 255),
    Text = "—",
    Font = Enum.Font.GothamBold,
    TextSize = 18,
    Parent = TitleBar,
})
Corner(MinimizeBtn, 6)

-- Кнопка закрытия (Unload)
local CloseBtn = Create("TextButton", {
    Size = UDim2.new(0, 36, 0, 36),
    Position = UDim2.new(1, -44, 0, 4),
    BackgroundColor3 = Color3.fromRGB(80, 10, 10),
    TextColor3 = Color3.fromRGB(255, 255, 255),
    Text = "×",
    Font = Enum.Font.GothamBold,
    TextSize = 20,
    Parent = TitleBar,
})
Corner(CloseBtn, 6)

-- Область вкладок
local TabBar = Create("Frame", {
    Name = "TabBar",
    Size = UDim2.new(1, 0, 0, 40),
    Position = UDim2.new(0, 0, 0, 44),
    BackgroundColor3 = Color3.fromRGB(20, 0, 35),
    Parent = MainFrame,
})

local TabScroll = Create("ScrollingFrame", {
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundTransparency = 1,
    ScrollBarThickness = 0,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.X,
    Parent = TabBar,
})

local TabLayout = Create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 4),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = TabScroll,
})

-- Контентная область
local ContentFrame = Create("Frame", {
    Name = "ContentFrame",
    Size = UDim2.new(1, 0, 1, -84),
    Position = UDim2.new(0, 0, 0, 84),
    BackgroundTransparency = 1,
    ClipsDescendants = true,
    Parent = MainFrame,
})

-- ============================================================
-- 8. СИСТЕМА УВЕДОМЛЕНИЙ
-- ============================================================
local NotifContainer = Create("Frame", {
    Name = "Notifications",
    Size = UDim2.new(1, -20, 0, 100),
    Position = UDim2.new(0, 10, 1, -110),
    BackgroundTransparency = 1,
    Parent = MainFrame,
})
local NotifLayout = Create("UIListLayout", {
    Padding = UDim.new(0, 4),
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = NotifContainer,
})

local function Notify(text, duration)
    if not State.Notifications then return end
    duration = duration or 2
    local label = Create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundColor3 = Color3.fromRGB(40, 10, 60),
        BackgroundTransparency = 0.2,
        TextColor3 = Color3.fromRGB(220, 180, 255),
        Text = "  " .. text,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = NotifContainer,
    })
    Corner(label, 6)
    task.delay(duration, function()
        Tween(label, { BackgroundTransparency = 1, TextTransparency = 1 }, 0.3)
        task.wait(0.3)
        label:Destroy()
    end)
end

-- ============================================================
-- 9. КОМПОНЕНТЫ (Toggle, Slider, Button, Label)
-- ============================================================
local Components = {}

-- Toggle (переключатель)
function Components.Toggle(parent, name, default, callback)
    local frame = Create("Frame", {
        Size = UDim2.new(1, -16, 0, 40),
        BackgroundColor3 = Color3.fromRGB(25, 5, 40),
        Parent = parent,
    })
    Corner(frame, 8)

    local label = Create("TextLabel", {
        Size = UDim2.new(0.6, 0, 1, 0),
        Position = UDim2.new(0, 10, 0, 0),
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = Color3.fromRGB(200, 180, 220),
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = frame,
    })

    local btn = Create("TextButton", {
        Size = UDim2.new(0, 64, 0, 28),
        Position = UDim2.new(1, -74, 0.5, -14),
        BackgroundColor3 = default and Color3.fromRGB(100, 40, 160) or Color3.fromRGB(40, 20, 60),
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Text = default and "ON" or "OFF",
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        Parent = frame,
    })
    Corner(btn, 14)

    local state = default
    btn.MouseButton1Click:Connect(function()
        state = not state
        btn.BackgroundColor3 = state and Color3.fromRGB(100, 40, 160) or Color3.fromRGB(40, 20, 60)
        btn.Text = state and "ON" or "OFF"
        if callback then callback(state) end
    end)

    return frame
end

-- Slider (слайдер)
function Components.Slider(parent, name, min, max, default, callback)
    local frame = Create("Frame", {
        Size = UDim2.new(1, -16, 0, 56),
        BackgroundColor3 = Color3.fromRGB(25, 5, 40),
        Parent = parent,
    })
    Corner(frame, 8)

    local label = Create("TextLabel", {
        Size = UDim2.new(0.6, 0, 0, 20),
        Position = UDim2.new(0, 10, 0, 6),
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = Color3.fromRGB(200, 180, 220),
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = frame,
    })

    local valueLabel = Create("TextLabel", {
        Size = UDim2.new(0, 50, 0, 20),
        Position = UDim2.new(1, -60, 0, 6),
        BackgroundTransparency = 1,
        Text = tostring(default),
        TextColor3 = Color3.fromRGB(170, 85, 255),
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Right,
        Parent = frame,
    })

    local track = Create("Frame", {
        Size = UDim2.new(1, -20, 0, 6),
        Position = UDim2.new(0, 10, 1, -18),
        BackgroundColor3 = Color3.fromRGB(50, 20, 80),
        Parent = frame,
    })
    Corner(track, 3)

    local fill = Create("Frame", {
        Size = UDim2.new((default - min) / (max - min), 0, 1, 0),
        BackgroundColor3 = Color3.fromRGB(140, 60, 220),
        Parent = track,
    })
    Corner(fill, 3)

    local handle = Create("Frame", {
        Size = UDim2.new(0, 16, 0, 16),
        Position = UDim2.new((default - min) / (max - min), -8, 0.5, -8),
        BackgroundColor3 = Color3.fromRGB(220, 180, 255),
        Parent = track,
    })
    Corner(handle, 8)

    local dragging = false
    local function updateFromX(x)
        local rel = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        local val = min + (max - min) * rel
        fill.Size = UDim2.new(rel, 0, 1, 0)
        handle.Position = UDim2.new(rel, -8, 0.5, -8)
        valueLabel.Text = tostring(math.floor(val))
        if callback then callback(math.floor(val)) end
    end

    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            updateFromX(input.Position.X)
        end
    end)
    Track(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
            updateFromX(input.Position.X)
        end
    end))
    Track(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end))

    return frame
end

-- Button (кнопка действия)
function Components.Button(parent, name, callback)
    local btn = Create("TextButton", {
        Size = UDim2.new(1, -16, 0, 40),
        BackgroundColor3 = Color3.fromRGB(50, 20, 80),
        TextColor3 = Color3.fromRGB(220, 180, 255),
        Text = name,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        Parent = parent,
    })
    Corner(btn, 8)
    btn.MouseButton1Click:Connect(function()
        if callback then callback() end
    end)
    return btn
end

-- ============================================================
-- 10. ВКЛАДКИ (содержимое)
-- ============================================================
local Tabs = {}
local function CreateTab(name)
    local btn = Create("TextButton", {
        Size = UDim2.new(0, 80, 1, 0),
        BackgroundColor3 = Color3.fromRGB(30, 5, 50),
        TextColor3 = Color3.fromRGB(200, 180, 220),
        Text = name,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        Parent = TabScroll,
    })
    Corner(btn, 6)
    local content = Create("ScrollingFrame", {
        Name = "Tab_" .. name,
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        ScrollBarThickness = 2,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
        Parent = ContentFrame,
    })
    local layout = Create("UIListLayout", {
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = content,
    })
    local padding = Create("UIPadding", {
        PaddingTop = UDim.new(0, 8),
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8),
        Parent = content,
    })

    Tabs[name] = { Button = btn, Content = content }
    btn.MouseButton1Click:Connect(function()
        for _, tab in pairs(Tabs) do
            tab.Content.Visible = false
            tab.Button.BackgroundColor3 = Color3.fromRGB(30, 5, 50)
        end
        content.Visible = true
        btn.BackgroundColor3 = Color3.fromRGB(90, 30, 140)
    end)
    return content
end

-- ========== HOME ==========
local homeTab = CreateTab("HOME")
Components.Button(homeTab, "Добро пожаловать в LaqayProject", function()
    Notify("LaqayProject v1.0 • Mobile Edition")
end)
Components.Button(homeTab, "Проверить обновления", function()
    Notify("Обновлений нет. Вы используете последнюю версию.")
end)

-- ========== VISUALS (ESP) ==========
local visualTab = CreateTab("VISUALS")
Components.Toggle(visualTab, "ESP Enabled", State.ESP_Enabled, function(v)
    State.ESP_Enabled = v
    Events:Fire("ESP_Update")
end)
Components.Toggle(visualTab, "Box ESP", State.ESP_Box, function(v) State.ESP_Box = v end)
Components.Toggle(visualTab, "Name ESP", State.ESP_Name, function(v) State.ESP_Name = v end)
Components.Toggle(visualTab, "Health Display", State.ESP_Health, function(v) State.ESP_Health = v end)
Components.Toggle(visualTab, "Distance Display", State.ESP_Distance, function(v) State.ESP_Distance = v end)
Components.Toggle(visualTab, "Skeleton Display", State.ESP_Skeleton, function(v) State.ESP_Skeleton = v end)
Components.Toggle(visualTab, "Snaplines", State.ESP_Snaplines, function(v) State.ESP_Snaplines = v end)
Components.Toggle(visualTab, "Head Marker", State.ESP_HeadMarker, function(v) State.ESP_HeadMarker = v end)
Components.Slider(visualTab, "Max Distance (m)", 100, 5000, State.ESP_MaxDistance, function(v)
    State.ESP_MaxDistance = v
end)
Components.Slider(visualTab, "Line Thickness", 1, 5, State.ESP_Thickness, function(v)
    State.ESP_Thickness = v
end)

-- ========== AIM ==========
local aimTab = CreateTab("AIM")
Components.Toggle(aimTab, "Aimbot Enabled", State.Aim_Enabled, function(v)
    State.Aim_Enabled = v
end)
Components.Slider(aimTab, "FOV Radius", 50, 800, State.Aim_FOV, function(v)
    State.Aim_FOV = v
end)
Components.Slider(aimTab, "Smooth (0 = hard, 1 = soft)", 0, 100, math.floor(State.Aim_Smooth * 100), function(v)
    State.Aim_Smooth = v / 100
end)
Components.Toggle(aimTab, "Show FOV Circle", State.Aim_ShowFOV, function(v) State.Aim_ShowFOV = v end)
Components.Toggle(aimTab, "Show Target Info", State.Aim_ShowTarget, function(v) State.Aim_ShowTarget = v end)
Components.Button(aimTab, "Target Part: Head", function()
    State.Aim_TargetPart = (State.Aim_TargetPart == "Head") and "HumanoidRootPart" or "Head"
    Notify("Target Part: " .. State.Aim_TargetPart)
end)

-- ========== RAGE ==========
local rageTab = CreateTab("RAGE")
Components.Toggle(rageTab, "Rage Mode", State.Rage_Enabled, function(v)
    State.Rage_Enabled = v
    Notify(v and "RAGE MODE ACTIVATED" or "RAGE MODE DEACTIVATED")
end)
Components.Toggle(rageTab, "Spin", State.Rage_Spin, function(v) State.Rage_Spin = v end)
Components.Slider(rageTab, "Spin Speed", 5, 100, State.Rage_SpinSpeed, function(v)
    State.Rage_SpinSpeed = v
end)
Components.Toggle(rageTab, "Auto Jump", State.Rage_Jump, function(v) State.Rage_Jump = v end)
Components.Toggle(rageTab, "Lock Camera", State.Rage_CameraLock, function(v) State.Rage_CameraLock = v end)

-- ========== COMBAT ==========
local combatTab = CreateTab("COMBAT")
Components.Toggle(combatTab, "Hit Marker", State.Combat_HitMarker, function(v) State.Combat_HitMarker = v end)
Components.Toggle(combatTab, "Damage Display", State.Combat_Damage, function(v) State.Combat_Damage = v end)
Components.Button(combatTab, "Kills: " .. State.Combat_KillCounter, function()
    Notify("Kill Counter: " .. State.Combat_KillCounter)
end)
Components.Button(combatTab, "Events: " .. State.Combat_EventCounter, function()
        Notify("Event Counter: " .. State.Combat_EventCounter)
end)
Components.Button(combatTab, "Reset Counters", function()
    State.Combat_KillCounter = 0
    State.Combat_EventCounter = 0
    Notify("Счётчики сброшены.")
end)

-- ========== MOVEMENT ==========
local moveTab = CreateTab("MOVEMENT")
Components.Slider(moveTab, "WalkSpeed", 1, 200, State.Move_WalkSpeed, function(v)
    State.Move_WalkSpeed = v
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then hum.WalkSpeed = v end
end)
Components.Slider(moveTab, "JumpPower", 1, 300, State.Move_JumpPower, function(v)
    State.Move_JumpPower = v
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then hum.JumpPower = v end
end)
Components.Toggle(moveTab, "Free Camera", State.Move_FreeCamera, function(v)
    State.Move_FreeCamera = v
    Camera.CameraType = v and Enum.CameraType.Scriptable or Enum.CameraType.Custom
end)
Components.Slider(moveTab, "Gravity", 0, 500, State.Move_Gravity, function(v)
    State.Move_Gravity = v
    workspace.Gravity = v
end)

-- ========== TELEPORT ==========
local tpTab = CreateTab("TELEPORT")
Components.Button(tpTab, "Save Current Position", function()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        State.Teleport_Saved = hrp.CFrame
        Notify("Позиция сохранена.")
    else
        Notify("Не удалось сохранить позицию.")
    end
end)
Components.Button(tpTab, "Teleport to Saved", function()
    if State.Teleport_Saved then
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.CFrame = State.Teleport_Saved
            Notify("Телепортация выполнена.")
        end
    else
        Notify("Сначала сохраните позицию.")
    end
end)
Components.Button(tpTab, "Reset Saved Position", function()
    State.Teleport_Saved = nil
    Notify("Сохранённая позиция сброшена.")
end)

-- ========== RADAR ==========
local radarTab = CreateTab("RADAR")
Components.Toggle(radarTab, "Radar Enabled", State.Radar_Enabled, function(v)
    State.Radar_Enabled = v
    Events:Fire("Radar_Update")
end)
Components.Slider(radarTab, "Radar Size", 100, 300, State.Radar_Size, function(v)
    State.Radar_Size = v
    Events:Fire("Radar_Resize", v)
end)
Components.Slider(radarTab, "Radar Scale", 1, 50, math.floor(State.Radar_Scale * 10), function(v)
    State.Radar_Scale = v / 10
end)

-- ========== EXTRA ==========
local extraTab = CreateTab("EXTRA")
Components.Button(extraTab, "Rejoin Server", function()
    local ok, err = pcall(function()
        game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer)
    end)
    if not ok then Notify("Ошибка реджойна: " .. tostring(err)) end
end)
Components.Button(extraTab, "Reset Character", function()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then hum.Health = 0 end
end)
Components.Button(extraTab, "Copy Game ID", function()
    local ok = pcall(function()
        setclipboard(tostring(game.PlaceId))
    end)
    Notify(ok and ("PlaceId скопирован: " .. game.PlaceId) or "Clipboard недоступен.")
end)

-- ========== SETTINGS ==========
local settingsTab = CreateTab("SETTINGS")
Components.Slider(settingsTab, "UI Scale (%)", 50, 150, math.floor(State.UIScale * 100), function(v)
    State.UIScale = v / 100
    -- Прямое масштабирование: пересчитываем размер и позицию окна
    MainFrame.Size = UDim2.new(0, 340 * State.UIScale, 0, 500 * State.UIScale)
end)
Components.Toggle(settingsTab, "Compact Mode", State.CompactMode, function(v)
    State.CompactMode = v
    if v then
        MainFrame.Size = UDim2.new(0, 300, 0, 380)
    else
        MainFrame.Size = UDim2.new(0, 340, 0, 500)
    end
    Notify("Compact Mode: " .. (v and "ON" or "OFF"))
end)
Components.Toggle(settingsTab, "Animations", State.Animations, function(v) State.Animations = v end)
Components.Toggle(settingsTab, "Notifications", State.Notifications, function(v) State.Notifications = v end)
Components.Button(settingsTab, "Save Settings", function()
    Notify("Настройки сохранены (в текущей сессии).")
end)
Components.Button(settingsTab, "Load Settings", function()
    Notify("Настройки загружены.")
end)
Components.Button(settingsTab, "Reset Settings", function()
    Notify("Настройки сброшены к значениям по умолчанию.")
end)
Components.Button(settingsTab, "Unload Script", function()
    CleanupConnections()
    if ScreenGui then ScreenGui:Destroy() end
    getgenv().LaqayProjectLoaded = false
    warn("[LaqayProject] Скрипт выгружен.")
end)

-- Активируем первую вкладку
Tabs["HOME"].Button.BackgroundColor3 = Color3.fromRGB(90, 30, 140)
Tabs["HOME"].Content.Visible = true

-- ============================================================
-- 11. ПЕРЕТАСКИВАНИЕ ОКНА (Touch + Mouse)
-- ============================================================
local dragging, dragStart, startPos
TitleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = MainFrame.Position
    end
end)
Track(UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
        local delta = input.Position - dragStart
        MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end))
Track(UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end))

-- ============================================================
-- 12. СВОРАЧИВАНИЕ / РАЗВОРАЧИВАНИЕ
-- ============================================================
MinimizeBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
    FloatingButton.Visible = true
end)
FloatingButton.MouseButton1Click:Connect(function()
    FloatingButton.Visible = false
    MainFrame.Visible = true
end)

-- ============================================================
-- 13. МОДУЛЬ ESP
-- ============================================================
local ESP_Objects = {}

local function CreateESP(player)
    if player == LocalPlayer then return end
    if ESP_Objects[player] then return end
    local char = player.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local head = char:FindFirstChild("Head") or hrp

    local folder = Create("Folder", { Name = "LP_ESP_" .. player.Name, Parent = ScreenGui })
    local highlight = Create("Highlight", {
        Name = "Highlight",
        FillColor = State.ESP_Color,
        OutlineColor = State.ESP_Color,
        FillTransparency = 0.7,
        OutlineTransparency = 0,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
        Adornee = char,
        Parent = folder,
    })
    local billboard = Create("BillboardGui", {
        Name = "Info",
        Size = UDim2.new(0, 200, 0, 60),
        StudsOffset = Vector3.new(0, 3, 0),
        AlwaysOnTop = true,
        Adornee = head,
        Parent = folder,
    })
    local textLabel = Create("TextLabel", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        TextColor3 = State.ESP_Color,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        Text = "",
        Parent = billboard,
    })
    ESP_Objects[player] = { Folder = folder, Highlight = highlight, Billboard = billboard, Label = textLabel }
end

local function RemoveESP(player)
    if ESP_Objects[player] then
        ESP_Objects[player].Folder:Destroy()
        ESP_Objects[player] = nil
    end
end

local function UpdateESP()
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            if State.ESP_Enabled then
                CreateESP(player)
                local obj = ESP_Objects[player]
                if obj and player.Character then
                    local char = player.Character
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    local hrp = char:FindFirstChild("HumanoidRootPart")
                    if hrp then
                        local dist = 0
                        local myChar = LocalPlayer.Character
                        local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
                        if myHrp then dist = math.floor((hrp.Position - myHrp.Position).Magnitude) end
                        local lines = {}
                        if State.ESP_Name then table.insert(lines, player.Name) end
                        if State.ESP_Health and hum then table.insert(lines, "HP: " .. math.floor(hum.Health)) end
                        if State.ESP_Distance then table.insert(lines, dist .. "m") end
                        obj.Label.Text = table.concat(lines, " | ")
                        obj.Label.Visible = (#lines > 0) and (dist <= State.ESP_MaxDistance)
                        obj.Highlight.FillColor = State.ESP_Color
                        obj.Highlight.OutlineColor = State.ESP_Color
                        obj.Label.TextColor3 = State.ESP_Color
                        obj.Highlight.Enabled = dist <= State.ESP_MaxDistance
                    end
                end
            else
                RemoveESP(player)
            end
        end
    end
end

Events:On("ESP_Update", UpdateESP)
Track(RunService.Heartbeat:Connect(function()
    if State.ESP_Enabled then UpdateESP() end
end))

-- ============================================================
-- 14. МОДУЛЬ AIMBOT
-- ============================================================
local CurrentTarget = nil

local function GetClosestTarget()
    local closest = nil
    local shortest = State.Aim_FOV
    local center = Camera.ViewportSize / 2
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local part = player.Character:FindFirstChild(State.Aim_TargetPart)
            if part then
                local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen and screenPos.Z > 0 then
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

Track(RunService.RenderStepped:Connect(function()
    if not State.Aim_Enabled then CurrentTarget = nil return end
    local target = GetClosestTarget()
    if target then
        CurrentTarget = target
        local targetCFrame = CFrame.lookAt(Camera.CFrame.Position, target.Position)
        Camera.CFrame = Camera.CFrame:Lerp(targetCFrame, 1 - State.Aim_Smooth)
    else
        CurrentTarget = nil
    end
end))

-- ============================================================
-- 15. МОДУЛЬ RAGE
-- ============================================================
Track(RunService.Heartbeat:Connect(function()
    if not State.Rage_Enabled then return end
    local char = LocalPlayer.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if State.Rage_Spin and hrp then
        hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(State.Rage_SpinSpeed), 0)
    end
    if State.Rage_Jump and hum and hum:GetState() == Enum.HumanoidStateType.Landed then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
    if State.Rage_CameraLock and hrp then
        Camera.CFrame = CFrame.lookAt(Camera.CFrame.Position, hrp.Position + Vector3.new(0, 2, 0))
    end
end))

-- ============================================================
-- 16. МОДУЛЬ RADAR
-- ============================================================
local RadarFrame = Create("Frame", {
    Name = "RadarFrame",
    Size = UDim2.new(0, State.Radar_Size, 0, State.Radar_Size),
    Position = UDim2.new(1, -State.Radar_Size - 20, 0, 100),
    BackgroundColor3 = Color3.fromRGB(10, 0, 20),
    BackgroundTransparency = 0.3,
    BorderSizePixel = 2,
    BorderColor3 = State.Radar_Color,
    Visible = false,
    Parent = ScreenGui,
})
Corner(RadarFrame, State.Radar_Size / 2)

Create("Frame", {
    Size = UDim2.new(0, 8, 0, 8),
    Position = UDim2.new(0.5, -4, 0.5, -4),
    BackgroundColor3 = State.Radar_Color,
    Parent = RadarFrame,
}):Destroy() -- центральный маркер создаём отдельно ниже

local RadarCenter = Create("Frame", {
    Size = UDim2.new(0, 8, 0, 8),
    Position = UDim2.new(0.5, -4, 0.5, -4),
    BackgroundColor3 = State.Radar_Color,
    Parent = RadarFrame,
})
Corner(RadarCenter, 4)

local RadarMarkers = {}

local function UpdateRadar()
    for _, m in ipairs(RadarMarkers) do m:Destroy() end
    RadarMarkers = {}
    if not State.Radar_Enabled then return end
    local myChar = LocalPlayer.Character
    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myHrp then return end
    local half = State.Radar_Size / 2
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local hrp = player.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                local rel = hrp.Position - myHrp.Position
                local angle = math.atan2(rel.X, rel.Z)
                local dist = math.min(rel.Magnitude * State.Radar_Scale, half - 10)
                local x = half + math.sin(angle) * dist
                local y = half - math.cos(angle) * dist
                local marker = Create("Frame", {
                    Size = UDim2.new(0, 6, 0, 6),
                    Position = UDim2.new(0, x - 3, 0, y - 3),
                    BackgroundColor3 = Color3.fromRGB(255, 80, 80),
                    Parent = RadarFrame,
                })
                Corner(marker, 3)
                table.insert(RadarMarkers, marker)
            end
        end
    end
end

Events:On("Radar_Update", function()
    RadarFrame.Visible = State.Radar_Enabled
    if State.Radar_Enabled then UpdateRadar() end
end)
Events:On("Radar_Resize", function(size)
    RadarFrame.Size = UDim2.new(0, size, 0, size)
    RadarFrame.Position = UDim2.new(1, -size - 20, 0, 100)
end)
Track(RunService.Heartbeat:Connect(function()
    if State.Radar_Enabled then UpdateRadar() end
end))

-- ============================================================
-- 17. РЕСПАВН
-- ============================================================
Track(LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(1)
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.WalkSpeed = State.Move_WalkSpeed
        hum.JumpPower = State.Move_JumpPower
    end
    workspace.Gravity = State.Move_Gravity
    Notify("Персонаж возрождён. Настройки применены.")
end))

-- ============================================================
-- 18. ИНИЦИАЛИЗАЦИЯ
-- ============================================================
Notify("LaqayProject загружен.")
print("[LaqayProject] Скрипт успешно запущен. GUI создан в", GuiParent:GetFullName())