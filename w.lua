--[[
    ============================================================
    LAQAYPROJECT V5 - MOBILE ULTIMATE EDITION
    ЧАСТЬ 1: Ядро, настройки, утилиты и каркас интерфейса
    ============================================================
]]

-- Защита от повторной загрузки
if getgenv().LaqayV5Loaded then
    if getgenv().LaqayUnload then
        getgenv().LaqayUnload()
    end
end
getgenv().LaqayV5Loaded = true

-- Подключение сервисов Roblox
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")

-- Локальный игрок и камера
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- Хранилища для соединений и отрисовки (чтобы потом очистить)
local Connections = {}
local Drawings = {}
local ESPCache = {}
local BindCache = {}

-- Функция для запоминания соединений (чтобы при выгрузке их отключить)
local function Track(conn)
    table.insert(Connections, conn)
    return conn
end

-- Функция полной очистки
local function Cleanup()
    for _, conn in ipairs(Connections) do
        pcall(function()
            conn:Disconnect()
        end)
    end
    Connections = {}
    
    for _, draw in ipairs(Drawings) do
        pcall(function()
            draw:Remove()
        end)
    end
    Drawings = {}
end

-- ============================================================
-- НАСТРОЙКИ ПО УМОЛЧАНИЮ (STATE)
-- ============================================================
local State = {
    Visuals = {
        ESPEnabled = false,
        Box = true,
        Name = true,
        Health = true,
        Distance = true,
        Skeleton = false,
        Snaplines = false,
        HeadDot = true,
        MaxDistance = 1000,
        EnemyColor = Color3.fromRGB(255, 50, 50),
        AllyColor = Color3.fromRGB(50, 150, 255),
        ESPThickness = 1
    },
    Aim = {
        Enabled = false,
        Silent = false,
        FOV = 200,
        Smooth = 0.3,
        Part = "Head",
        ShowFOV = true,
        ShowTarget = true
    },
    Rage = {
        Enabled = false,
        Spin = false,
        SpinSpeed = 20,
        AutoJump = false
    },
    Combat = {
        HitMarker = true,
        Log = {}
    },
    Movement = {
        Speed = 16,
        Jump = 50,
        Gravity = 196.2,
        Fly = false,
        InfJump = false
    },
    Player = {
        Noclip = false
    },
    Radar = {
        Enabled = false,
        Size = 150,
        Scale = 1
    }
}

-- Функция проверки на врага (игнорирует союзников)
local function IsEnemy(player)
    if player == LocalPlayer then return false end
    if not player.Team or not LocalPlayer.Team then return true end
    return player.Team ~= LocalPlayer.Team
end

-- ============================================================
-- УТИЛИТЫ ДЛЯ СОЗДАНИЯ UI
-- ============================================================
local function Create(className, props)
    local inst = Instance.new(className)
    for k, v in pairs(props) do
        inst[k] = v
    end
    return inst
end

local function Corner(parent, radius)
    return Create("UICorner", {
        CornerRadius = UDim.new(0, radius or 8),
        Parent = parent
    })
end

local function Stroke(parent, color, thickness)
    return Create("UIStroke", {
        Color = color or Color3.fromRGB(60, 60, 60),
        Thickness = thickness or 1,
        Parent = parent
    })
end

-- Определяем куда пихать GUI (в CoreGui или PlayerGui)
local GuiParent = LocalPlayer:WaitForChild("PlayerGui")
pcall(function()
    GuiParent = CoreGui
end)

-- Создаем главный экран
local ScreenGui = Create("ScreenGui", {
    Name = "LaqayV5",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 999,
    Parent = GuiParent
})

-- ============================================================
-- КНОПКА-КРУЖОК (ВСЕГДА НА ЭКРАНЕ, БЕЗ ТЕКСТА)
-- ============================================================
local FloatingDot = Create("TextButton", {
    Size = UDim2.new(0, 50, 0, 50),
    Position = UDim2.new(0, 30, 0, 150),
    BackgroundColor3 = Color3.fromRGB(150, 50, 255),
    Text = "",
    AutoButtonColor = false,
    Parent = ScreenGui
})
Corner(FloatingDot, 25)
Stroke(FloatingDot, Color3.fromRGB(255, 255, 255), 2)

Create("ImageLabel", {
    Size = UDim2.new(0, 30, 0, 30),
    Position = UDim2.new(0.5, -15, 0.5, -15),
    BackgroundTransparency = 1,
    Image = "rbxassetid://10734950309",
    ImageColor3 = Color3.fromRGB(255, 255, 255),
    Parent = FloatingDot
})

-- ============================================================
-- ГЛАВНОЕ МЕНЮ (ЧЕРНЫЙ ДИЗАЙН)
-- ============================================================
local MainFrame = Create("Frame", {
    Size = UDim2.new(0, 340, 0, 500),
    Position = UDim2.new(0.5, -170, 0.5, -250),
    BackgroundColor3 = Color3.fromRGB(10, 10, 10),
    Visible = false,
    Parent = ScreenGui
})
Corner(MainFrame, 14)
Stroke(MainFrame, Color3.fromRGB(150, 50, 255), 2)

-- Шапка меню
local TitleBar = Create("Frame", {
    Size = UDim2.new(1, 0, 0, 50),
    BackgroundColor3 = Color3.fromRGB(18, 18, 18),
    Parent = MainFrame
})
Corner(TitleBar, 14)

-- Костыль чтобы скрыть нижние углы шапки (чтобы они не были круглыми)
Create("Frame", {
    Size = UDim2.new(1, 0, 0, 25),
    Position = UDim2.new(0, 0, 1, -25),
    BackgroundColor3 = Color3.fromRGB(18, 18, 18),
    Parent = TitleBar
})

Create("TextLabel", {
    Size = UDim2.new(1, -60, 1, 0),
    Position = UDim2.new(0, 20, 0, 0),
    BackgroundTransparency = 1,
    Text = "LAQAY V5",
    TextColor3 = Color3.fromRGB(255, 255, 255),
    Font = Enum.Font.GothamBlack,
    TextSize = 20,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = TitleBar
})

-- Кнопка закрытия (Крестик)
local CloseBtn = Create("TextButton", {
    Size = UDim2.new(0, 30, 0, 30),
    Position = UDim2.new(1, -40, 0.5, -15),
    BackgroundColor3 = Color3.fromRGB(200, 40, 40),
    Text = "X",
    TextColor3 = Color3.fromRGB(255, 255, 255),
    Font = Enum.Font.GothamBold,
    Parent = TitleBar
})
Corner(CloseBtn, 6)

-- Контейнер для вкладок (верхняя панель)
local TabBar = Create("Frame", {
    Size = UDim2.new(1, 0, 0, 40),
    Position = UDim2.new(0, 0, 0, 50),
    BackgroundColor3 = Color3.fromRGB(18, 18, 18),
    Parent = MainFrame
})

local TabScroll = Create("ScrollingFrame", {
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundTransparency = 1,
    ScrollBarThickness = 0,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.X,
    Parent = TabBar
})

Create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 5),
    Parent = TabScroll
})

Create("UIPadding", {
    PaddingLeft = UDim.new(0, 10),
    PaddingTop = UDim.new(0, 5),
    Parent = TabScroll
})

-- Контентная область (где будут сами настройки)
local ContentFrame = Create("Frame", {
    Size = UDim2.new(1, 0, 1, -90),
    Position = UDim2.new(0, 0, 0, 90),
    BackgroundTransparency = 1,
    Parent = MainFrame
})

print("[LaqayV5] Часть 1 загружена (UI Каркас).")
-- ============================================================
-- СИСТЕМА ВКЛАДОК (СОЗДАНИЕ И ПЕРЕКЛЮЧЕНИЕ)
-- ============================================================
local Tabs = {}

local function NewTab(name)
    -- Кнопка вкладки в верхней панели
    local btn = Create("TextButton", {
        Size = UDim2.new(0, 75, 1, -10),
        BackgroundColor3 = Color3.fromRGB(30, 30, 30),
        Text = name,
        TextColor3 = Color3.fromRGB(200, 200, 200),
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        Parent = TabScroll
    })
    Corner(btn, 6)
    
    -- Скроллинг для контента этой вкладки
    local scroll = Create("ScrollingFrame", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = Color3.fromRGB(150, 50, 255),
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
        Parent = ContentFrame
    })
    
    Create("UIListLayout", {
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = scroll
    })
    
    -- ВАЖНО: Отступ снизу (PaddingBottom), чтобы меню скроллилось до конца
    Create("UIPadding", {
        PaddingLeft = UDim.new(0, 15),
        PaddingRight = UDim.new(0, 15),
        PaddingTop = UDim.new(0, 15),
        PaddingBottom = UDim.new(0, 100), -- 100 пикселей пустоты в конце
        Parent = scroll
    })
    
    Tabs[name] = { Btn = btn, Scroll = scroll }
    
    -- Логика нажатия на вкладку
    btn.MouseButton1Click:Connect(function()
        for _, t in pairs(Tabs) do
            t.Scroll.Visible = false
            TweenService:Create(t.Btn, TweenInfo.new(0.2), { BackgroundColor3 = Color3.fromRGB(30, 30, 30) }):Play()
            t.Btn.TextColor3 = Color3.fromRGB(200, 200, 200)
        end
        scroll.Visible = true
        TweenService:Create(btn, TweenInfo.new(0.2), { BackgroundColor3 = Color3.fromRGB(150, 50, 255) }):Play()
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    end)
    
    return scroll
end

-- ============================================================
-- КОМПОНЕНТЫ (ТОГГЛЫ, СЛАЙДЕРЫ, КНОПКИ)
-- ============================================================

-- Переключатель (Toggle)
local function AddToggle(parent, text, defaultState, callback)
    local frame = Create("Frame", {
        Size = UDim2.new(1, 0, 0, 45),
        BackgroundColor3 = Color3.fromRGB(20, 20, 20),
        Parent = parent
    })
    Corner(frame, 8)
    
    Create("TextLabel", {
        Size = UDim2.new(0.7, 0, 1, 0),
        Position = UDim2.new(0, 15, 0, 0),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = Color3.fromRGB(240, 240, 240),
        Font = Enum.Font.Gotham,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = frame
    })
    
    local toggleBtn = Create("TextButton", {
        Size = UDim2.new(0, 55, 0, 28),
        Position = UDim2.new(1, -70, 0.5, -14),
        BackgroundColor3 = defaultState and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(40, 40, 40),
        Text = defaultState and "ВКЛ" or "ВЫКЛ",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        Parent = frame
    })
    Corner(toggleBtn, 14)
    
    local currentState = defaultState
    
    toggleBtn.MouseButton1Click:Connect(function()
        currentState = not currentState
        
        -- Анимация переключения
        local targetColor = currentState and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(40, 40, 40)
        TweenService:Create(toggleBtn, TweenInfo.new(0.2), { BackgroundColor3 = targetColor }):Play()
        
        toggleBtn.Text = currentState and "ВКЛ" or "ВЫКЛ"
        
        if callback then
            callback(currentState)
        end
    end)
end

-- Слайдер (Slider)
local function AddSlider(parent, text, minValue, maxValue, defaultVal, callback)
    local frame = Create("Frame", {
        Size = UDim2.new(1, 0, 0, 60),
        BackgroundColor3 = Color3.fromRGB(20, 20, 20),
        Parent = parent
    })
    Corner(frame, 8)
    
    Create("TextLabel", {
        Size = UDim2.new(0.7, 0, 0, 20),
        Position = UDim2.new(0, 15, 0, 8),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = Color3.fromRGB(240, 240, 240),
        Font = Enum.Font.Gotham,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = frame
    })
    
    local valueLabel = Create("TextLabel", {
        Size = UDim2.new(0, 50, 0, 20),
        Position = UDim2.new(1, -65, 0, 8),
        BackgroundTransparency = 1,
        Text = tostring(defaultVal),
        TextColor3 = Color3.fromRGB(150, 50, 255),
        Font = Enum.Font.GothamBold,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Right,
        Parent = frame
    })
    
    local track = Create("Frame", {
        Size = UDim2.new(1, -30, 0, 6),
        Position = UDim2.new(0, 15, 1, -18),
        BackgroundColor3 = Color3.fromRGB(40, 40, 40),
        Parent = frame
    })
    Corner(track, 3)
    
    local initialPercent = (defaultVal - minValue) / (maxValue - minValue)
    
    local fill = Create("Frame", {
        Size = UDim2.new(initialPercent, 0, 1, 0),
        BackgroundColor3 = Color3.fromRGB(150, 50, 255),
        Parent = track
    })
    Corner(fill, 3)
    
    local knob = Create("Frame", {
        Size = UDim2.new(0, 16, 0, 16),
        Position = UDim2.new(initialPercent, -8, 0.5, -8),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        Parent = track
    })
    Corner(knob, 8)
    
    local dragging = false
    
    local function updateValue(inputX)
        -- Вычисляем позицию в процентах от 0 до 1
        local relativeX = math.clamp((inputX - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        local calculatedValue = math.floor(minValue + (maxValue - minValue) * relativeX)
        
        -- Визуал
        fill.Size = UDim2.new(relativeX, 0, 1, 0)
        knob.Position = UDim2.new(relativeX, -8, 0.5, -8)
        valueLabel.Text = tostring(calculatedValue)
        
        -- Вызов функции
        if callback then
            callback(calculatedValue)
        end
    end
    
    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            updateValue(input.Position.X)
        end
    end)
    
    Track(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
            updateValue(input.Position.X)
        end
    end))
    
    Track(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end))
end

-- Кнопка (Button)
local function AddButton(parent, text, callback)
    local btn = Create("TextButton", {
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundColor3 = Color3.fromRGB(35, 35, 35),
        Text = text,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        Parent = parent
    })
    Corner(btn, 8)
    
    btn.MouseButton1Click:Connect(function()
        if callback then
            callback()
        end
    end)
end

-- ============================================================
-- НАПОЛНЕНИЕ ВКЛАДОК (КОНТЕНТ)
-- ============================================================

-- 1. HOME
local tabHome = NewTab("HOME")
Create("TextLabel", {
    Size = UDim2.new(1, 0, 0, 50),
    BackgroundTransparency = 1,
    Text = "LAQAY PROJECT V5",
    TextColor3 = Color3.fromRGB(150, 50, 255),
    Font = Enum.Font.GothamBlack,
    TextSize = 24,
    Parent = tabHome
})
Create("TextLabel", {
    Size = UDim2.new(1, 0, 0, 20),
    BackgroundTransparency = 1,
    Text = "Mobile Ultimate Edition",
    TextColor3 = Color3.fromRGB(150, 150, 150),
    Font = Enum.Font.Gotham,
    TextSize = 14,
    Parent = tabHome
})

-- 2. VISUALS (ESP)
local tabVis = NewTab("VISUALS")
AddToggle(tabVis, "Master ESP", false, function(v) State.Visuals.ESPEnabled = v end)
AddToggle(tabVis, "Box ESP (Квадраты)", true, function(v) State.Visuals.Box = v end)
AddToggle(tabVis, "Name ESP (Имена)", true, function(v) State.Visuals.Name = v end)
AddToggle(tabVis, "Health ESP (Здоровье)", true, function(v) State.Visuals.Health = v end)
AddToggle(tabVis, "Distance ESP (Дистанция)", true, function(v) State.Visuals.Distance = v end)
AddToggle(tabVis, "Skeleton (Скелет)", false, function(v) State.Visuals.Skeleton = v end)
AddToggle(tabVis, "Snaplines (Линии)", false, function(v) State.Visuals.Snaplines = v end)
AddSlider(tabVis, "Max Distance (Дистанция)", 100, 3000, 1000, function(v) State.Visuals.MaxDistance = v end)
AddSlider(tabVis, "Thickness (Толщина)", 1, 5, 1, function(v) State.Visuals.ESPThickness = v end)

-- 3. AIM
local tabAim = NewTab("AIM")
AddToggle(tabAim, "Aimbot (Наводка)", false, function(v) State.Aim.Enabled = v end)
AddToggle(tabAim, "Silent Aim (Пули в цель)", false, function(v) State.Aim.Silent = v end)
AddToggle(tabAim, "Show FOV (Показывать круг)", true, function(v) State.Aim.ShowFOV = v end)
AddToggle(tabAim, "Show Target (Показывать цель)", true, function(v) State.Aim.ShowTarget = v end)
AddSlider(tabAim, "FOV Radius", 50, 600, 200, function(v) State.Aim.FOV = v end)
AddSlider(tabAim, "Smoothness (Плавность)", 1, 100, 30, function(v) State.Aim.Smooth = v / 100 end)
AddButton(tabAim, "Target Part: HEAD", function()
    State.Aim.Part = (State.Aim.Part == "Head") and "HumanoidRootPart" or "Head"
end)

-- 4. RAGE
local tabRage = NewTab("RAGE")
AddToggle(tabRage, "Rage Mode", false, function(v) State.Rage.Enabled = v end)
AddToggle(tabRage, "Auto Spin (Вращение)", false, function(v) State.Rage.Spin = v end)
AddToggle(tabRage, "Auto Jump (Прыжки)", false, function(v) State.Rage.AutoJump = v end)
AddSlider(tabRage, "Spin Speed (Скорость)", 10, 100, 20, function(v) State.Rage.SpinSpeed = v end)

-- 5. COMBAT
local tabCombat = NewTab("COMBAT")
AddToggle(tabCombat, "Hit Marker (Маркер попадания)", true, function(v) State.Combat.HitMarker = v end)
AddButton(tabCombat, "Clear Log (Очистить лог)", function()
    State.Combat.Log = {}
end)

-- 6. MOVEMENT
local tabMove = NewTab("MOVEMENT")
AddSlider(tabMove, "WalkSpeed", 16, 200, 16, function(v) State.Movement.Speed = v end)
AddSlider(tabMove, "JumpPower", 50, 300, 50, function(v) State.Movement.Jump = v end)
AddSlider(tabMove, "Gravity (Гравитация)", 0, 300, 196, function(v) 
    State.Movement.Gravity = v
    workspace.Gravity = v
end)
AddToggle(tabMove, "Fly (Полет WASD)", false, function(v) State.Movement.Fly = v end)
AddToggle(tabMove, "Infinite Jump (Беск. прыжок)", false, function(v) State.Movement.InfJump = v end)

-- 7. PLAYER
local tabPlayer = NewTab("PLAYER")
AddToggle(tabPlayer, "Noclip (Сквозь стены)", false, function(v) State.Player.Noclip = v end)

-- 8. TELEPORT (Упрощенный)
local tabTp = NewTab("TELEPORT")
local savedPosition = nil
AddButton(tabTp, "Save Position (Сохранить)", function()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        savedPosition = hrp.CFrame
    end
end)
AddButton(tabTp, "Teleport (Телепорт)", function()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp and savedPosition then
        hrp.CFrame = savedPosition
    end
end)

-- 9. RADAR
local tabRadar = NewTab("RADAR")
AddToggle(tabRadar, "Enable Radar", false, function(v) 
    State.Radar.Enabled = v
    RadarGui.Visible = v
end)
AddSlider(tabRadar, "Radar Size (Размер)", 100, 300, 150, function(v) 
    State.Radar.Size = v
    RadarGui.Size = UDim2.new(0, v, 0, v)
end)

-- 10. BINDS
local tabBinds = NewTab("BINDS")
AddButton(tabBinds, "Bind: ESP", function()
    CreateBind("ESP", "Visuals", "ESPEnabled")
end)
AddButton(tabBinds, "Bind: Aimbot", function()
    CreateBind("AIM", "Aim", "Enabled")
end)
AddButton(tabBinds, "Bind: Silent Aim", function()
    CreateBind("SILENT", "Aim", "Silent")
end)
AddButton(tabBinds, "Bind: Fly", function()
    CreateBind("FLY", "Movement", "Fly")
end)
AddButton(tabBinds, "Bind: Noclip", function()
    CreateBind("NOCLIP", "Player", "Noclip")
end)

-- 11. SETTINGS
local tabSettings = NewTab("SETTINGS")
AddButton(tabSettings, "UNLOAD SCRIPT", function()
    if getgenv().LaqayUnload then
        getgenv().LaqayUnload()
    end
end)

-- Включаем вкладку HOME по умолчанию
Tabs["HOME"].Btn.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
Tabs["HOME"].Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
Tabs["HOME"].Scroll.Visible = true

print("[LaqayV5] Часть 2 загружена (Вкладки и Компоненты).")
-- ============================================================
-- ФУНКЦИИ DRAWING API (ДЛЯ ESP И FOV)
-- ============================================================

-- Безопасное создание объекта Drawing (чтобы скрипт не крашился на некоторых девайсах)
local function NewDraw(class, props)
    local success, obj = pcall(function()
        return Drawing.new(class)
    end)
    
    if not success or not obj then 
        return nil 
    end
    
    for k, v in pairs(props) do 
        pcall(function() 
            obj[k] = v 
        end) 
    end
    
    table.insert(Drawings, obj)
    return obj
end

-- Создаем Круг FOV
local FOVCircle = NewDraw("Circle", {
    Thickness = 1,
    Color = Color3.fromRGB(150, 50, 255),
    Filled = false,
    Visible = false
})

-- Создаем текст для отображения текущей цели
local TargetDisplay = NewDraw("Text", {
    Center = true,
    Outline = true,
    Size = 14,
    Font = 2,
    Color = Color3.fromRGB(255, 255, 255),
    Visible = false
})

-- ============================================================
-- ЛОГИКА АИМБОТА И SILENT AIM
-- ============================================================

-- Функция поиска ближайшего врага
local function GetTarget()
    local closestPart = nil
    local shortestDistance = State.Aim.FOV
    local screenCenter = Camera.ViewportSize / 2
    
    -- Перебираем всех игроков на сервере
    for _, player in ipairs(Players:GetPlayers()) do
        -- Проверяем: это враг? Он жив? У него есть персонаж?
        if IsEnemy(player) and player.Character and player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.Health > 0 then
            
            -- Ищем нужную часть тела (Head или HumanoidRootPart)
            local part = player.Character:FindFirstChild(State.Aim.Part)
            
            if part then
                -- Переводим 3D координаты в 2D экранные
                local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
                
                if onScreen then
                    -- Считаем расстояние от центра экрана до игрока
                    local distanceToCenter = (Vector2.new(screenPos.X, screenPos.Y) - screenCenter).Magnitude
                    
                    -- Если он ближе всех остальных целей и находится внутри круга FOV
                    if distanceToCenter < shortestDistance then
                        shortestDistance = distanceToCenter
                        closestPart = part
                    end
                end
            end
        end
    end
    
    return closestPart
end

-- Хук Silent Aim (заставляет пули лететь в цель)
local oldIndex
pcall(function()
    oldIndex = hookmetamethod(game, "__index", function(self, key)
        -- Если Silent Aim включен, и игра запрашивает позицию курсора (mouse.Hit)
        if not checkcaller() and self == LocalPlayer:GetMouse() and key == "Hit" and State.Aim.Silent then
            local target = GetTarget()
            if target then
                -- Подменяем реальную позицию курсора на позицию врага
                return CFrame.new(target.Position)
            end
        end
        return oldIndex(self, key)
    end)
end)

-- Цикл работы Аимбота (обновляется каждый кадр)
Track(RunService.RenderStepped:Connect(function()
    if State.Aim.Enabled then
        
        -- 1. Отрисовка круга FOV
        if State.Aim.ShowFOV and FOVCircle then
            FOVCircle.Visible = true
            FOVCircle.Position = Camera.ViewportSize / 2
            FOVCircle.Radius = State.Aim.FOV
        elseif FOVCircle then
            FOVCircle.Visible = false
        end
        
        -- 2. Наведение камеры (Aimbot)
        local target = GetTarget()
        
        if target then
            -- Плавно поворачиваем камеру к цели
            local targetCFrame = CFrame.lookAt(Camera.CFrame.Position, target.Position)
            Camera.CFrame = Camera.CFrame:Lerp(targetCFrame, 1 - State.Aim.Smooth)
            
            -- 3. Отображение информации о цели
            if State.Aim.ShowTarget and TargetDisplay then
                TargetDisplay.Visible = true
                TargetDisplay.Text = "TARGET: " .. target.Parent.Name
                
                local screenPos = Camera:WorldToViewportPoint(target.Position)
                TargetDisplay.Position = Vector2.new(screenPos.X, screenPos.Y - 30)
            elseif TargetDisplay then
                TargetDisplay.Visible = false
            end
        else
            if TargetDisplay then
                TargetDisplay.Visible = false
            end
        end
    else
        if FOVCircle then FOVCircle.Visible = false end
        if TargetDisplay then TargetDisplay.Visible = false end
    end
end))

-- ============================================================
-- ОСНОВНОЙ ЦИКЛ ESP (ОТРИСОВКА КВАДРАТОВ, СКЕЛЕТА И ТЕКСТА)
-- ============================================================

Track(RunService.Heartbeat:Connect(function()
    if State.Visuals.ESPEnabled then
        
        for _, player in ipairs(Players:GetPlayers()) do
            -- Пропускаем себя и мертвых
            if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
                
                local character = player.Character
                local hrp = character.HumanoidRootPart
                local head = character:FindFirstChild("Head") or hrp
                
                -- Считаем дистанцию от камеры до игрока
                local distance = (hrp.Position - Camera.CFrame.Position).Magnitude
                
                if distance <= State.Visuals.MaxDistance then
                    
                    -- Если элементов ESP для этого игрока еще нет — создаем их
                    if not ESPCache[player] then
                        ESPCache[player] = {
                            Box = NewDraw("Square", { Thickness = 1, Filled = false }),
                            Name = NewDraw("Text", { Center = true, Outline = true, Size = 14, Font = 2 }),
                            HP = NewDraw("Text", { Center = true, Outline = true, Size = 12, Font = 2 }),
                            Dist = NewDraw("Text", { Center = true, Outline = true, Size = 12, Font = 2 }),
                            Snap = NewDraw("Line", { Thickness = 1 }),
                            HeadDot = NewDraw("Circle", { Thickness = 2, Filled = true }),
                            Skel = {} -- Таблица для линий скелета
                        }
                        
                        -- Создаем 6 линий для скелета
                        for i = 1, 6 do
                            ESPCache[player].Skel[i] = NewDraw("Line", { Thickness = 1 })
                        end
                    end
                    
                    local cache = ESPCache[player]
                    
                    -- Проецируем 3D позицию на экран
                    local screenPos, onScreen = Camera:WorldToViewportPoint(hrp.Position)
                    
                    if onScreen then
                        -- Цвет: Красный для врагов, Синий для союзников
                        local espColor = IsEnemy(player) and State.Visuals.EnemyColor or State.Visuals.AllyColor
                        
                        -- 1. КВАДРАТ (Box ESP)
                        if State.Visuals.Box and cache.Box then
                            cache.Box.Visible = true
                            cache.Box.Color = espColor
                            cache.Box.Thickness = State.Visuals.ESPThickness
                            
                            -- Математика размера квадрата
                            local topPos = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
                            local bottomPos = Camera:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3, 0))
                            
                            local height = math.abs(topPos.Y - bottomPos.Y)
                            local width = height * 0.6 -- Пропорция ширины
                            
                            cache.Box.Size = Vector2.new(width, height)
                            cache.Box.Position = Vector2.new(topPos.X - width/2, topPos.Y)
                        elseif cache.Box then
                            cache.Box.Visible = false
                        end
                        
                        -- 2. ИМЯ (Name ESP)
                        if State.Visuals.Name and cache.Name then
                            cache.Name.Visible = true
                            cache.Name.Color = espColor
                            cache.Name.Text = player.Name
                            cache.Name.Position = Vector2.new(screenPos.X, screenPos.Y - 40)
                        elseif cache.Name then
                            cache.Name.Visible = false
                        end
                        
                        -- 3. ЗДОРОВЬЕ (Health ESP)
                        if State.Visuals.Health and cache.HP then
                            local humanoid = character:FindFirstChild("Humanoid")
                            if humanoid then
                                cache.HP.Visible = true
                                cache.HP.Color = espColor
                                cache.HP.Text = "HP: " .. math.floor(humanoid.Health)
                                cache.HP.Position = Vector2.new(screenPos.X, screenPos.Y + 25)
                            else
                                cache.HP.Visible = false
                            end
                        elseif cache.HP then
                            cache.HP.Visible = false
                        end
                        
                        -- 4. ДИСТАНЦИЯ (Distance ESP)
                        if State.Visuals.Distance and cache.Dist then
                            cache.Dist.Visible = true
                            cache.Dist.Color = espColor
                            cache.Dist.Text = math.floor(distance) .. "m"
                            cache.Dist.Position = Vector2.new(screenPos.X, screenPos.Y + 40)
                        elseif cache.Dist then
                            cache.Dist.Visible = false
                        end
                        
                        -- 5. ЛИНИИ ОТ ЦЕНТРА ЭКРАНА (Snaplines)
                        if State.Visuals.Snaplines and cache.Snap then
                            cache.Snap.Visible = true
                            cache.Snap.Color = espColor
                            cache.Snap.Thickness = State.Visuals.ESPThickness
                            cache.Snap.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
                            cache.Snap.To = Vector2.new(screenPos.X, screenPos.Y)
                        elseif cache.Snap then
                            cache.Snap.Visible = false
                        end
                        
                        -- 6. ТОЧКА НА ГОЛОВЕ (Head Dot)
                        if State.Visuals.HeadDot and cache.HeadDot then
                            local headPos, headOnScreen = Camera:WorldToViewportPoint(head.Position)
                            if headOnScreen then
                                cache.HeadDot.Visible = true
                                cache.HeadDot.Color = espColor
                                cache.HeadDot.Radius = 4
                                cache.HeadDot.Position = Vector2.new(headPos.X, headPos.Y)
                            else
                                cache.HeadDot.Visible = false
                            end
                        elseif cache.HeadDot then
                            cache.HeadDot.Visible = false
                        end
                        
                        -- 7. СКЕЛЕТ (Skeleton ESP)
                        if State.Visuals.Skeleton then
                            -- Функция для соединения двух костей линией
                            local function drawBone(part1, part2, index)
                                if part1 and part2 and cache.Skel[index] then
                                    local pos1, on1 = Camera:WorldToViewportPoint(part1.Position)
                                    local pos2, on2 = Camera:WorldToViewportPoint(part2.Position)
                                    
                                    if on1 and on2 then
                                        cache.Skel[index].Visible = true
                                        cache.Skel[index].From = Vector2.new(pos1.X, pos1.Y)
                                        cache.Skel[index].To = Vector2.new(pos2.X, pos2.Y)
                                        cache.Skel[index].Color = espColor
                                        cache.Skel[index].Thickness = State.Visuals.ESPThickness
                                    else
                                        cache.Skel[index].Visible = false
                                    end
                                end
                            end
                            
                            -- Ищем кости (поддержка R6 и R15)
                            local torso = character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso")
                            local leftArm = character:FindFirstChild("Left Arm") or character:FindFirstChild("LeftUpperArm")
                            local rightArm = character:FindFirstChild("Right Arm") or character:FindFirstChild("RightUpperArm")
                            local leftLeg = character:FindFirstChild("Left Leg") or character:FindFirstChild("LeftUpperLeg")
                            local rightLeg = character:FindFirstChild("Right Leg") or character:FindFirstChild("RightUpperLeg")
                            
                            -- Рисуем скелет
                            drawBone(head, torso, 1)
                            drawBone(torso, leftArm, 2)
                            drawBone(torso, rightArm, 3)
                            drawBone(torso, leftLeg, 4)
                            drawBone(torso, rightLeg, 5)
                            -- Можно добавить стопы, если нужно (6-я линия)
                            cache.Skel[6].Visible = false
                        else
                            for _, line in pairs(cache.Skel) do
                                line.Visible = false
                            end
                        end
                        
                    else
                        -- Если игрок за экраном, скрываем всё, что связано с ним
                        for _, drawObj in pairs(cache) do
                            if drawObj and drawObj.Visible ~= nil then
                                drawObj.Visible = false
                            end
                        end
                        for _, line in pairs(cache.Skel) do
                            line.Visible = false
                        end
                    end
                end
            end
        end
    else
        -- Если ESP выключен, прячем абсолютно всё
        for _, cache in pairs(ESPCache) do
            for _, drawObj in pairs(cache) do
                if drawObj and drawObj.Visible ~= nil then
                    drawObj.Visible = false
                end
            end
            for _, line in pairs(cache.Skel) do
                line.Visible = false
            end
        end
    end
                end
        end
    end
end))

-- ============================================================
-- РАДАР (СОЗДАНИЕ И ЛОГИКА)
-- ============================================================

-- Создаем сам круг радара
local RadarGui = Create("Frame", {
    Size = UDim2.new(0, 150, 0, 150),
    Position = UDim2.new(1, -170, 0, 100),
    BackgroundColor3 = Color3.fromRGB(0, 0, 0),
    BackgroundTransparency = 0.5,
    BorderSizePixel = 0,
    Visible = false,
    Parent = ScreenGui
})
Corner(RadarGui, 75)
Stroke(RadarGui, Color3.fromRGB(150, 50, 255), 2)

-- Центральная точка радара (ты)
Create("Frame", {
    Size = UDim2.new(0, 6, 0, 6),
    Position = UDim2.new(0.5, -3, 0.5, -3),
    BackgroundColor3 = Color3.fromRGB(255, 255, 255),
    Parent = RadarGui
})

local RadarDots = {}

-- Цикл обновления точек на радаре
Track(RunService.Heartbeat:Connect(function()
    if State.Radar.Enabled then
        -- Удаляем старые точки, чтобы создать новые
        for _, dot in pairs(RadarDots) do
            pcall(function() dot:Destroy() end)
        end
        RadarDots = {}
        
        local myChar = LocalPlayer.Character
        local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
        
        if myHrp then
            local half = State.Radar.Size / 2
            
            -- Перебираем всех игроков
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
                    
                    -- Вычисляем позицию относительно нас
                    local rel = player.Character.HumanoidRootPart.Position - myHrp.Position
                    local angle = math.atan2(rel.X, rel.Z)
                    local dist = math.min(rel.Magnitude * State.Radar.Scale, half - 10)
                    
                    -- Вычисляем координаты X и Y для точек на радаре
                    local x = half + math.sin(angle) * dist
                    local y = half - math.cos(angle) * dist
                    
                    -- Цвет точки: Красный для врагов, Синий для союзников
                    local dotColor = IsEnemy(player) and Color3.fromRGB(255, 50, 50) or Color3.fromRGB(50, 150, 255)
                    
                    local dot = Create("Frame", {
                        Size = UDim2.new(0, 6, 0, 6),
                        Position = UDim2.new(0, x - 3, 0, y - 3),
                        BackgroundColor3 = dotColor,
                        Parent = RadarGui
                    })
                    Corner(dot, 3)
                    table.insert(RadarDots, dot)
                end
            end
        end
    end
end))

-- ============================================================
-- ДВИЖЕНИЕ (ПРИНУДИТЕЛЬНЫЙ SPEED, FLY, NOCLIP)
-- ============================================================
Track(RunService.Heartbeat:Connect(function()
    local char = LocalPlayer.Character
    if char then
        local hum = char:FindFirstChild("Humanoid")
        if hum then
            -- Жесткая фиксация скорости и прыжка (если игра сбросит - вернем обратно)
            if hum.WalkSpeed ~= State.Movement.Speed then 
                hum.WalkSpeed = State.Movement.Speed 
            end
            if hum.JumpPower ~= State.Movement.Jump then 
                hum.JumpPower = State.Movement.Jump 
            end
            
            -- Fly (Полет)
            if State.Movement.Fly then
                local hrp = char:FindFirstChild("HumanoidRootPart")
                if hrp then
                    hrp.Velocity = Vector3.new(0, 0, 0) -- Отключаем гравитацию
                    local moveDirection = Vector3.new(0, 0, 0)
                    
                    -- Управление (WASD / Стрелки)
                    if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDirection = moveDirection + Camera.CFrame.LookVector end
                    if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDirection = moveDirection - Camera.CFrame.LookVector end
                    if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDirection = moveDirection - Camera.CFrame.RightVector end
                    if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDirection = moveDirection + Camera.CFrame.RightVector end
                    
                    -- Вверх / Вниз (Space / LeftShift)
                    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDirection = moveDirection + Vector3.new(0, 1, 0) end
                    if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then moveDirection = moveDirection - Vector3.new(0, 1, 0) end
                    
                    if moveDirection.Magnitude > 0 then
                        -- Двигаем персонажа в нужную сторону
                        hrp.CFrame = hrp.CFrame + (moveDirection.Unit * 50 * 0.1)
                    end
                end
            end
        end
        
        -- Noclip (Проход сквозь стены)
        if State.Player.Noclip then
            for _, v in pairs(char:GetDescendants()) do
                if v:IsA("BasePart") and v.CanCollide then
                    v.CanCollide = false
                end
            end
        end
    end
end))

-- Infinite Jump (Бесконечный прыжок)
Track(UserInputService.JumpRequest:Connect(function()
    if State.Movement.InfJump then
        local char = LocalPlayer.Character
        if char and char:FindFirstChild("Humanoid") then
            char.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end
end))

-- ============================================================
-- ПЕРЕТАСКИВАНИЕ ЭЛЕМЕНТОВ (МЕНЮ И КНОПОК)
-- ============================================================
local function MakeDraggable(frame, handle)
    local dragging = false
    local dragStart = nil
    local startPos = nil
    
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos = frame.Position
        end
    end)
    
    Track(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
    
    Track(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end))
end

-- Привязываем перетаскивание к меню (за шапку) и к кружку
MakeDraggable(MainFrame, TitleBar)
MakeDraggable(FloatingDot, FloatingDot)

-- Открытие/Закрытие меню по нажатию на кружок
FloatingDot.MouseButton1Click:Connect(function()
    MainFrame.Visible = not MainFrame.Visible
end)

-- Закрытие меню по крестику
CloseBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
end)

-- ============================================================
-- СОЗДАНИЕ БИНДОВ (ПЛАВАЮЩИЕ КНОПКИ)
-- ============================================================
function CreateBind(name, tableName, keyName)
    if BindCache[name] then return end
    
    -- Создаем кнопку бинда
    local bindBtn = Create("TextButton", {
        Size = UDim2.new(0, 60, 0, 60),
        Position = UDim2.new(0, 30, 0, 250 + (#BindCache * 70)),
        BackgroundColor3 = Color3.fromRGB(20, 20, 20),
        Text = name,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        Parent = ScreenGui
    })
    Corner(bindBtn, 30)
    Stroke(bindBtn, Color3.fromRGB(150, 50, 255), 1)
    
    BindCache[name] = bindBtn
    MakeDraggable(bindBtn, bindBtn)
    
    -- Логика переключения
    bindBtn.MouseButton1Click:Connect(function()
        State[tableName][keyName] = not State[tableName][keyName]
        
        -- Меняем цвет (фиолетовый если включено)
        local targetColor = State[tableName][keyName] and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(20, 20, 20)
        TweenService:Create(bindBtn, TweenInfo.new(0.2), { BackgroundColor3 = targetColor }):Play()
    end)
end

-- ============================================================
-- ВЫГРУЗКА СКРИПТА (ОЧИСТКА)
-- ============================================================
getgenv().LaqayUnload = function()
    -- Отключаем все соединения (циклы)
    Cleanup()
    
    -- Удаляем GUI
    if ScreenGui then
        ScreenGui:Destroy()
    end
    
    -- Возвращаем хук на место (чтобы Silent Aim перестал работать)
    if oldIndex then
        pcall(function()
            hookmetamethod(game, "__index", oldIndex)
        end)
    end
    
    getgenv().LaqayV5Loaded = false
    warn("[LaqayV5] Скрипт успешно выгружен.")
end

-- Включаем вкладку HOME при запуске
Tabs["HOME"].Btn.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
Tabs["HOME"].Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
Tabs["HOME"].Scroll.Visible = true

print("[LaqayV5] Все части загружены. Скрипт готов к работе.")