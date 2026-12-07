--[[
    ============================================================
    LAQAY V7 - MAXIMUM STABLE (NO DRAWING API)
    Часть 1: Ядро, настройки и UI каркас
    ============================================================
]]

if getgenv().LaqayV7Loaded then
    if getgenv().LaqayUnload then getgenv().LaqayUnload() end
end
getgenv().LaqayV7Loaded = true

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local Connections = {}
local ESPCache = {}
local BindCache = {}

local function Track(conn) table.insert(Connections, conn) return conn end
local function Cleanup()
    for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    Connections = {}
    for _, p in pairs(Players:GetPlayers()) do
        if ESPCache[p] then
            pcall(function() ESPCache[p].Highlight:Destroy() end)
            pcall(function() ESPCache[p].Billboard:Destroy() end)
        end
    end
    ESPCache = {}
end

-- НАСТРОЙКИ (STATE)
local State = {
    Visuals = { ESP = false, Box = true, Name = true, Health = true, Dist = true, MaxDist = 1000 },
    Aim = { Enabled = false, Silent = false, FOV = 200, Smooth = 0.3, Part = "Head" },
    Movement = { Speed = 16, Jump = 50, Fly = false, InfJump = false },
    Player = { Noclip = false },
    Radar = { Enabled = false, Size = 150 }
}

local function IsEnemy(p)
    if p == LocalPlayer then return false end
    if not p.Team or not LocalPlayer.Team then return true end
    return p.Team ~= LocalPlayer.Team
end

-- UI УТИЛИТЫ
local function Create(className, props)
    local inst = Instance.new(className)
    for k, v in pairs(props) do inst[k] = v end
    return inst
end

local function Corner(parent, radius)
    return Create("UICorner", { CornerRadius = UDim.new(0, radius or 8), Parent = parent })
end

local function Stroke(parent, color, thickness)
    return Create("UIStroke", { Color = color or Color3.fromRGB(80, 30, 120), Thickness = thickness or 1, Parent = parent })
end

local GuiParent = pcall(function() return game:GetService("CoreGui") end) and game:GetService("CoreGui") or LocalPlayer:WaitForChild("PlayerGui")
local ScreenGui = Create("ScreenGui", { Name = "LaqayV7", ResetOnSpawn = false, Parent = GuiParent })

-- КНОПКА-КРУЖОК (БЕЗ ТЕКСТА, ВСЕГДА НА ЭКРАНЕ)
local FloatingDot = Create("TextButton", {
    Size = UDim2.new(0, 50, 0, 50),
    Position = UDim2.new(0, 20, 0, 150),
    BackgroundColor3 = Color3.fromRGB(150, 50, 255),
    Text = "",
    AutoButtonColor = false,
    Parent = ScreenGui
})
Corner(FloatingDot, 25)
Stroke(FloatingDot, Color3.fromRGB(255, 255, 255), 2)
Create("ImageLabel", {
    Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(0.5, -15, 0.5, -15),
    BackgroundTransparency = 1, Image = "rbxassetid://10734950309",
    ImageColor3 = Color3.fromRGB(255, 255, 255), Parent = FloatingDot
})

-- ГЛАВНОЕ МЕНЮ
local MainFrame = Create("Frame", {
    Size = UDim2.new(0, 320, 0, 480),
    Position = UDim2.new(0.5, -160, 0.5, -240),
    BackgroundColor3 = Color3.fromRGB(10, 10, 10),
    Visible = false, Parent = ScreenGui
})
Corner(MainFrame, 12)
Stroke(MainFrame, Color3.fromRGB(150, 50, 255), 2)

-- ШАПКА
local TitleBar = Create("Frame", { Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = Color3.fromRGB(18, 18, 18), Parent = MainFrame })
Corner(TitleBar, 12)
Create("Frame", { Size = UDim2.new(1, 0, 0, 25), Position = UDim2.new(0, 0, 1, -25), BackgroundColor3 = Color3.fromRGB(18, 18, 18), Parent = TitleBar })
Create("TextLabel", {
    Size = UDim2.new(1, -60, 1, 0), Position = UDim2.new(0, 20, 0, 0),
    BackgroundTransparency = 1, Text = "LAQAY V7", TextColor3 = Color3.fromRGB(255, 255, 255),
    Font = Enum.Font.GothamBlack, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, Parent = TitleBar
})

local CloseBtn = Create("TextButton", {
    Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(1, -40, 0.5, -15),
    BackgroundColor3 = Color3.fromRGB(200, 40, 40), Text = "X",
    TextColor3 = Color3.fromRGB(255, 255, 255), Font = Enum.Font.GothamBold, Parent = TitleBar
})
Corner(CloseBtn, 6)

-- ВКЛАДКИ
local TabBar = Create("Frame", { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 0, 50), BackgroundColor3 = Color3.fromRGB(18, 18, 18), Parent = MainFrame })
local TabScroll = Create("ScrollingFrame", {
    Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ScrollBarThickness = 0,
    CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.X, Parent = TabBar
})
Create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), Parent = TabScroll })
Create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingTop = UDim.new(0, 5), Parent = TabScroll })

local ContentFrame = Create("Frame", { Size = UDim2.new(1, 0, 1, -90), Position = UDim2.new(0, 0, 0, 90), BackgroundTransparency = 1, Parent = MainFrame })

print("[LaqayV7] Часть 1 загружена.")
-- ============================================================
-- СИСТЕМА ВКЛАДОК
-- ============================================================
local Tabs = {}

local function NewTab(name)
    -- Кнопка вкладки в верхней панели
    local btn = Create("TextButton", {
        Size = UDim2.new(0, 70, 1, -10),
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
    
    -- ОТСТУП СНИЗУ (чтобы можно было прокрутить до конца)
    Create("UIPadding", {
        PaddingLeft = UDim.new(0, 15),
        PaddingRight = UDim.new(0, 15),
        PaddingTop = UDim.new(0, 15),
        PaddingBottom = UDim.new(0, 80), -- Свободное место в конце
        Parent = scroll
    })
    
    Tabs[name] = { Btn = btn, Scroll = scroll }
    
    -- Логика переключения вкладок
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
    local frame = Create("Frame", { Size = UDim2.new(1, 0, 0, 45), BackgroundColor3 = Color3.fromRGB(20, 20, 20), Parent = parent })
    Corner(frame, 8)
    
    Create("TextLabel", {
        Size = UDim2.new(0.7, 0, 1, 0), Position = UDim2.new(0, 15, 0, 0),
        BackgroundTransparency = 1, Text = text, TextColor3 = Color3.fromRGB(240, 240, 240),
        Font = Enum.Font.Gotham, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Parent = frame
    })
    
    local toggleBtn = Create("TextButton", {
        Size = UDim2.new(0, 55, 0, 28), Position = UDim2.new(1, -70, 0.5, -14),
        BackgroundColor3 = defaultState and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(40, 40, 40),
        Text = defaultState and "ВКЛ" or "ВЫКЛ", TextColor3 = Color3.fromRGB(255, 255, 255),
        Font = Enum.Font.GothamBold, TextSize = 12, Parent = frame
    })
    Corner(toggleBtn, 14)
    
    local currentState = defaultState
    toggleBtn.MouseButton1Click:Connect(function()
        currentState = not currentState
        local targetColor = currentState and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(40, 40, 40)
        TweenService:Create(toggleBtn, TweenInfo.new(0.2), { BackgroundColor3 = targetColor }):Play()
        toggleBtn.Text = currentState and "ВКЛ" or "ВЫКЛ"
        if callback then callback(currentState) end
    end)
end

-- Слайдер (Slider)
local function AddSlider(parent, text, minValue, maxValue, defaultVal, callback)
    local frame = Create("Frame", { Size = UDim2.new(1, 0, 0, 60), BackgroundColor3 = Color3.fromRGB(20, 20, 20), Parent = parent })
    Corner(frame, 8)
    
    Create("TextLabel", {
        Size = UDim2.new(0.7, 0, 0, 20), Position = UDim2.new(0, 15, 0, 8),
        BackgroundTransparency = 1, Text = text, TextColor3 = Color3.fromRGB(240, 240, 240),
        Font = Enum.Font.Gotham, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Parent = frame
    })
    
    local valueLabel = Create("TextLabel", {
        Size = UDim2.new(0, 50, 0, 20), Position = UDim2.new(1, -65, 0, 8),
        BackgroundTransparency = 1, Text = tostring(defaultVal), TextColor3 = Color3.fromRGB(150, 50, 255),
        Font = Enum.Font.GothamBold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right, Parent = frame
    })
    
    local track = Create("Frame", {
        Size = UDim2.new(1, -30, 0, 6), Position = UDim2.new(0, 15, 1, -18),
        BackgroundColor3 = Color3.fromRGB(40, 40, 40), Parent = frame
    })
    Corner(track, 3)
    
    local initialPercent = (defaultVal - minValue) / (maxValue - minValue)
    
    local fill = Create("Frame", {
        Size = UDim2.new(initialPercent, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(150, 50, 255), Parent = track
    })
    Corner(fill, 3)
    
    local knob = Create("Frame", {
        Size = UDim2.new(0, 16, 0, 16), Position = UDim2.new(initialPercent, -8, 0.5, -8),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255), Parent = track
    })
    Corner(knob, 8)
    
    local dragging = false
    local function updateValue(inputX)
        local relativeX = math.clamp((inputX - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        local calculatedValue = math.floor(minValue + (maxValue - minValue) * relativeX)
        fill.Size = UDim2.new(relativeX, 0, 1, 0)
        knob.Position = UDim2.new(relativeX, -8, 0.5, -8)
        valueLabel.Text = tostring(calculatedValue)
        if callback then callback(calculatedValue) end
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
        Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.fromRGB(35, 35, 35),
        Text = text, TextColor3 = Color3.fromRGB(255, 255, 255), Font = Enum.Font.GothamBold, TextSize = 13, Parent = parent
    })
    Corner(btn, 8)
    btn.MouseButton1Click:Connect(function()
        if callback then callback() end
    end)
end

-- ============================================================
-- НАПОЛНЕНИЕ ВКЛАДОК
-- ============================================================

-- 1. HOME
local tabHome = NewTab("HOME")
Create("TextLabel", { Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1, Text = "LAQAY PROJECT V7", TextColor3 = Color3.fromRGB(150, 50, 255), Font = Enum.Font.GothamBlack, TextSize = 24, Parent = tabHome })
Create("TextLabel", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = "Mobile Maximum Stable", TextColor3 = Color3.fromRGB(150, 150, 150), Font = Enum.Font.Gotham, TextSize = 14, Parent = tabHome })

-- 2. VISUALS
local tabVis = NewTab("VISUALS")
AddToggle(tabVis, "Master ESP", false, function(v) State.Visuals.ESP = v end)
AddToggle(tabVis, "Box (Подсветка)", true, function(v) State.Visuals.Box = v end)
AddToggle(tabVis, "Name (Имена)", true, function(v) State.Visuals.Name = v end)
AddToggle(tabVis, "Health (Здоровье)", true, function(v) State.Visuals.Health = v end)
AddToggle(tabVis, "Distance (Дистанция)", true, function(v) State.Visuals.Dist = v end)
AddSlider(tabVis, "Max Distance", 100, 3000, 1000, function(v) State.Visuals.MaxDist = v end)

-- 3. AIM
local tabAim = NewTab("AIM")
AddToggle(tabAim, "Aimbot (Наводка)", false, function(v) State.Aim.Enabled = v end)
AddToggle(tabAim, "Silent Aim (Пули)", false, function(v) State.Aim.Silent = v end)
AddSlider(tabAim, "FOV Radius", 50, 600, 200, function(v) State.Aim.FOV = v end)
AddSlider(tabAim, "Smoothness", 1, 100, 30, function(v) State.Aim.Smooth = v / 100 end)
AddButton(tabAim, "Target Part: HEAD", function()
    State.Aim.Part = (State.Aim.Part == "Head") and "HumanoidRootPart" or "Head"
end)

-- 4. MOVEMENT
local tabMove = NewTab("MOVEMENT")
AddSlider(tabMove, "WalkSpeed", 16, 200, 16, function(v) State.Movement.Speed = v end)
AddSlider(tabMove, "JumpPower", 50, 300, 50, function(v) State.Movement.Jump = v end)
AddToggle(tabMove, "Fly (WASD/Space)", false, function(v) State.Movement.Fly = v end)
AddToggle(tabMove, "Infinite Jump", false, function(v) State.Movement.InfJump = v end)

-- 5. PLAYER
local tabPlayer = NewTab("PLAYER")
AddToggle(tabPlayer, "Noclip (Сквозь стены)", false, function(v) State.Player.Noclip = v end)

-- 6. RADAR
local tabRadar = NewTab("RADAR")
AddToggle(tabRadar, "Enable Radar", false, function(v) State.Radar.Enabled = v; RadarGui.Visible = v end)
AddSlider(tabRadar, "Radar Size", 100, 300, 150, function(v) State.Radar.Size = v; RadarGui.Size = UDim2.new(0, v, 0, v) end)

-- 7. BINDS
local tabBinds = NewTab("BINDS")
AddButton(tabBinds, "Bind: ESP", function() CreateBind("ESP", "Visuals", "ESP") end)
AddButton(tabBinds, "Bind: Aimbot", function() CreateBind("AIM", "Aim", "Enabled") end)
AddButton(tabBinds, "Bind: Silent Aim", function() CreateBind("SILENT", "Aim", "Silent") end)
AddButton(tabBinds, "Bind: Fly", function() CreateBind("FLY", "Movement", "Fly") end)

-- 8. SETTINGS
local tabSettings = NewTab("SETTINGS")
AddButton(tabSettings, "UNLOAD SCRIPT", function()
    if getgenv().LaqayUnload then getgenv().LaqayUnload() end
end)

-- Включаем HOME по умолчанию
Tabs["HOME"].Btn.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
Tabs["HOME"].Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
Tabs["HOME"].Scroll.Visible = true

print("[LaqayV7] Часть 2 загружена (Вкладки и Компоненты).")
-- ============================================================
-- СОЗДАНИЕ КРУГА FOV (ОТОБРАЖЕНИЕ РАДИУСА АИМБОТА)
-- ============================================================
-- Используем обычный Frame с закругленными углами (UICorner), 
-- чтобы обойтись без Drawing API и не крашить Дельту.
local FOVGui = Create("Frame", {
    Name = "FOVCircle",
    Size = UDim2.new(0, 200, 0, 200), -- Начальный размер
    Position = UDim2.new(0.5, -100, 0.5, -100), -- Центр экрана
    BackgroundTransparency = 1,
    BorderSizePixel = 2,
    BorderColor3 = Color3.fromRGB(150, 50, 255), -- Фиолетовый контур
    Visible = false,
    Parent = ScreenGui
})
Corner(FOVGui, 100) -- Делаем круг (радиус = половина размера)

-- ============================================================
-- ФУНКЦИЯ ПОИСКА БЛИЖАЙШЕГО ВРАГА (ДЛЯ АИМБОТА И SILENT AIM)
-- ============================================================
local function GetClosestEnemy()
    local closestPart = nil
    local shortestDistance = State.Aim.FOV
    local screenCenter = Camera.ViewportSize / 2
    
    -- Перебираем всех игроков на сервере
    for _, player in ipairs(Players:GetPlayers()) do
        -- Жёсткая проверка: это не я, это враг, он жив и у него есть персонаж
        if IsEnemy(player) and player.Character and player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.Health > 0 then
            
            -- Ищем нужную часть (по умолчанию Head)
            local targetPart = player.Character:FindFirstChild(State.Aim.Part)
            
            if targetPart then
                -- Переводим 3D позицию в 2D экранные координаты
                local screenPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
                
                -- Если враг находится в поле зрения камеры
                if onScreen then
                    -- Считаем расстояние от центра экрана до врага
                    local distanceToCenter = (Vector2.new(screenPos.X, screenPos.Y) - screenCenter).Magnitude
                    
                    -- Если враг в пределах круга FOV и ближе всех остальных
                    if distanceToCenter < shortestDistance then
                        shortestDistance = distanceToCenter
                        closestPart = targetPart
                    end
                end
            end
        end
    end
    
    return closestPart
end

-- ============================================================
-- SILENT AIM (ХУК ПУЛЬ - ЗАСТАВЛЯЕТ ПУЛИ ЛЕТЕТЬ В ЦЕЛЬ)
-- ============================================================
local oldIndex
pcall(function()
    oldIndex = hookmetamethod(game, "__index", function(self, key)
        -- Если Silent Aim включен, и игра запрашивает позицию курсора (mouse.Hit)
        if not checkcaller() and self == LocalPlayer:GetMouse() and key == "Hit" and State.Aim.Silent then
            local target = GetClosestEnemy()
            if target then
                -- Возвращаем позицию врага вместо реальной позиции курсора
                return CFrame.new(target.Position)
            end
        end
        return oldIndex(self, key)
    end)
end)

-- ============================================================
-- ЦИКЛ РАБОТЫ АИМБОТА И FOV (ОБНОВЛЯЕТСЯ КАЖДЫЙ КАДР)
-- ============================================================
Track(RunService.RenderStepped:Connect(function()
    if State.Aim.Enabled then
        -- 1. Отрисовка круга FOV
        FOVGui.Visible = true
        FOVGui.Size = UDim2.new(0, State.Aim.FOV * 2, 0, State.Aim.FOV * 2)
        FOVGui.Position = UDim2.new(0.5, -State.Aim.FOV, 0.5, -State.Aim.FOV)
        Corner(FOVGui, State.Aim.FOV) -- Обновляем скругление
        
        -- 2. Наведение камеры (Aimbot)
        local target = GetClosestEnemy()
        if target then
            -- Вычисляем нужный поворот камеры (смотрим на цель)
            local targetCFrame = CFrame.lookAt(Camera.CFrame.Position, target.Position)
            
            -- Плавно поворачиваем камеру (Lerp)
            -- 1 - Smooth: если Smooth = 0.3, то скорость наведения = 0.7
            Camera.CFrame = Camera.CFrame:Lerp(targetCFrame, 1 - State.Aim.Smooth)
        end
    else
        FOVGui.Visible = false
    end
end))

-- ============================================================
-- ОСНОВНОЙ ЦИКЛ ESP (ПОДСВЕТКА HIGHLIGHT + ТЕКСТ BILLBOARD)
-- ============================================================
-- Используем Heartbeat для обновления позиций
Track(RunService.Heartbeat:Connect(function()
    
    -- Перебираем всех игроков
    for _, player in ipairs(Players:GetPlayers()) do
        -- Пропускаем себя
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
            
            local character = player.Character
            local hrp = character.HumanoidRootPart
            local head = character:FindFirstChild("Head") or hrp
            
            -- Считаем дистанцию от камеры до игрока
            local distance = (hrp.Position - Camera.CFrame.Position).Magnitude
            
            -- Если ESP включен и игрок в радиусе видимости
            if State.Visuals.ESP and distance <= State.Visuals.MaxDist then
                
                -- ЕСЛИ ЭЛЕМЕНТОВ ДЛЯ ЭТОГО ИГРОКА ЕЩЕ НЕТ - СОЗДАЕМ ИХ
                if not ESPCache[player] then
                    
                    -- 1. Highlight (Подсветка контура)
                    local highlight = Create("Highlight", {
                        Name = "ESP_Highlight",
                        FillTransparency = 0.7, -- Прозрачная заливка
                        OutlineTransparency = 0, -- Яркий контур
                        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, -- Видно сквозь стены
                        Parent = ScreenGui
                    })
                    
                    -- 2. BillboardGui (Текст над головой)
                    local billboard = Create("BillboardGui", {
                        Name = "ESP_Billboard",
                        Size = UDim2.new(0, 200, 0, 60),
                        StudsOffset = Vector3.new(0, 3, 0), -- Смещение вверх
                        AlwaysOnTop = true,
                        Parent = ScreenGui
                    })
                    
                    -- Текст внутри Billboard
                    local textLabel = Create("TextLabel", {
                        Size = UDim2.new(1, 0, 1, 0),
                        BackgroundTransparency = 1,
                        Font = Enum.Font.GothamBold,
                        TextSize = 13,
                        TextStrokeTransparency = 0, -- Черная обводка текста
                        TextColor3 = Color3.fromRGB(255, 255, 255),
                        Parent = billboard
                    })
                    
                    -- Сохраняем в кэш
                    ESPCache[player] = { 
                        Highlight = highlight, 
                        Billboard = billboard, 
                        TextLabel = textLabel 
                    }
                end
                
                -- ЕСЛИ ЭЛЕМЕНТЫ УЖЕ ЕСТЬ - ОБНОВЛЯЕМ ИХ ДАННЫЕ
                local esp = ESPCache[player]
                
                -- Привязываем к персонажу
                esp.Highlight.Adornee = character
                esp.Billboard.Adornee = head
                
                -- Определяем цвет (Красный для врагов, Синий для своих)
                local espColor = IsEnemy(player) and Color3.fromRGB(255, 50, 50) or Color3.fromRGB(50, 150, 255)
                
                -- Красим Highlight
                esp.Highlight.FillColor = espColor
                esp.Highlight.OutlineColor = espColor
                esp.Highlight.Enabled = State.Visuals.Box
                
                -- Формируем текст
                local textLines = {}
                if State.Visuals.Name then
                    table.insert(textLines, player.Name)
                end
                if State.Visuals.Health and character:FindFirstChild("Humanoid") then
                    local hp = math.floor(character.Humanoid.Health)
                    table.insert(textLines, "HP: " .. hp)
                end
                if State.Visuals.Dist then
                    table.insert(textLines, math.floor(distance) .. "m")
                end
                
                -- Обновляем текст
                esp.TextLabel.Text = table.concat(textLines, " | ")
                esp.TextLabel.TextColor3 = espColor
                esp.TextLabel.Visible = (#textLines > 0)
                esp.Billboard.Enabled = true
                
            else
                -- Если ESP выключен или игрок слишком далеко - скрываем
                if ESPCache[player] then
                    ESPCache[player].Highlight.Enabled = false
                    ESPCache[player].Billboard.Enabled = false
                end
            end
        end
    end
end))

-- ============================================================
-- РАДАР (СОЗДАНИЕ И ОБНОВЛЕНИЕ)
-- ============================================================
local RadarGui = Create("Frame", {
    Name = "Radar",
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

-- Центральная точка (ты)
Create("Frame", {
    Size = UDim2.new(0, 6, 0, 6), Position = UDim2.new(0.5, -3, 0.5, -3),
    BackgroundColor3 = Color3.fromRGB(255, 255, 255), Parent = RadarGui
})

local RadarDots = {}

Track(RunService.Heartbeat:Connect(function()
    if State.Radar.Enabled then
        -- Очищаем старые точки
        for _, dot in pairs(RadarDots) do pcall(function() dot:Destroy() end) end
        RadarDots = {}
        
        local myChar = LocalPlayer.Character
        local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
        
        if myHrp then
            local half = State.Radar.Size / 2
            
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
                    
                    local rel = player.Character.HumanoidRootPart.Position - myHrp.Position
                    local angle = math.atan2(rel.X, rel.Z)
                    local dist = math.min(rel.Magnitude, half - 10)
                    
                    local x = half + math.sin(angle) * dist
                    local y = half - math.cos(angle) * dist
                    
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

print("[LaqayV7] Часть 3 загружена (ESP, Aim, Radar).")
-- ============================================================
-- ДВИЖЕНИЕ (ПРИНУДИТЕЛЬНЫЙ SPEED, JUMP, FLY, NOCLIP)
-- ============================================================
Track(RunService.Heartbeat:Connect(function()
    local char = LocalPlayer.Character
    if char then
        local hum = char:FindFirstChild("Humanoid")
        
        -- Жесткая фиксация скорости и прыжка каждый кадр
        if hum then
            if hum.WalkSpeed ~= State.Movement.Speed then 
                hum.WalkSpeed = State.Movement.Speed 
            end
            if hum.JumpPower ~= State.Movement.Jump then 
                hum.JumpPower = State.Movement.Jump 
            end
            
            -- Fly (Полет на WASD/Space)
            if State.Movement.Fly then
                local hrp = char:FindFirstChild("HumanoidRootPart")
                if hrp then
                    -- Обнуляем физику (гравитацию), чтобы висел в воздухе
                    hrp.Velocity = Vector3.new(0, 0, 0)
                    local moveDir = Vector3.new(0, 0, 0)
                    
                    -- Управление направлением
                    if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir = moveDir + Camera.CFrame.LookVector end
                    if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir = moveDir - Camera.CFrame.LookVector end
                    if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir = moveDir - Camera.CFrame.RightVector end
                    if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir = moveDir + Camera.CFrame.RightVector end
                    
                    -- Вверх/Вниз
                    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDir = moveDir + Vector3.new(0, 1, 0) end
                    if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then moveDir = moveDir - Vector3.new(0, 1, 0) end
                    
                    -- Двигаем персонажа
                    if moveDir.Magnitude > 0 then
                        hrp.CFrame = hrp.CFrame + (moveDir.Unit * 50 * 0.1)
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
-- ПЕРЕТАСКИВАНИЕ ЭЛЕМЕНТОВ (МЕНЮ И КРУЖКА)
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

-- Привязываем перетаскивание (Меню таскаем за шапку, кружок за сам кружок)
MakeDraggable(MainFrame, TitleBar)
MakeDraggable(FloatingDot, FloatingDot)

-- Логика открытия/закрытия меню по нажатию на кружок
FloatingDot.MouseButton1Click:Connect(function()
    MainFrame.Visible = not MainFrame.Visible
end)

-- Закрытие по крестику
CloseBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
end)

-- ============================================================
-- СИСТЕМА БИНДОВ (КНОПКИ НА ЭКРАНЕ)
-- ============================================================
function CreateBind(name, tableName, keyName)
    if BindCache[name] then return end
    
    -- Создаем кнопку (по умолчанию выключена, серый цвет)
    local bindBtn = Create("TextButton", {
        Size = UDim2.new(0, 55, 0, 55),
        Position = UDim2.new(0, 30, 0, 250 + (#BindCache * 65)),
        BackgroundColor3 = Color3.fromRGB(20, 20, 20),
        Text = name,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        Parent = ScreenGui
    })
    Corner(bindBtn, 28)
    Stroke(bindBtn, Color3.fromRGB(150, 50, 255), 1)
    
    BindCache[name] = bindBtn
    MakeDraggable(bindBtn, bindBtn)
    
    -- Логика нажатия на бинд
    bindBtn.MouseButton1Click:Connect(function()
        -- Переключаем состояние в таблице State
        State[tableName][keyName] = not State[tableName][keyName]
        
        -- Меняем цвет (фиолетовый если включено)
        local targetColor = State[tableName][keyName] and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(20, 20, 20)
        TweenService:Create(bindBtn, TweenInfo.new(0.2), { BackgroundColor3 = targetColor }):Play()
    end)
end

-- ============================================================
-- ОЧИСТКА И ВЫГРУЗКА (ЧТОБЫ НЕ ЛАГАЛО)
-- ============================================================
getgenv().LaqayUnload = function()
    -- Отключаем все циклы (Heartbeat, RenderStepped)
    Cleanup()
    
    -- Удаляем весь интерфейс (Меню, кнопки, ESP)
    if ScreenGui then
        ScreenGui:Destroy()
    end
    
    -- Возвращаем хук Silent Aim на место (чтобы игра не сломалась)
    if oldIndex then
        pcall(function()
            hookmetamethod(game, "__index", oldIndex)
        end)
    end
    
    getgenv().LaqayV7Loaded = false
    warn("[LaqayV7] Скрипт успешно выгружен.")
end

-- Открываем вкладку HOME при запуске
Tabs["HOME"].Btn.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
Tabs["HOME"].Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
Tabs["HOME"].Scroll.Visible = true

print("[LaqayV7] Все части собраны. Скрипт успешно запущен!")