--[[
    LAQAYPROJECT V4 - MOBILE ULTIMATE
    ЧАСТЬ 1: Основа, настройки и каркас интерфейса
]]

if getgenv().LaqayV4Loaded then 
    if getgenv().LaqayUnload then getgenv().LaqayUnload() end 
end
getgenv().LaqayV4Loaded = true

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local Connections, Drawings, BindCache, ESPCache = {}, {}, {}, {}

local function Track(conn) 
    table.insert(Connections, conn) 
    return conn 
end

local function Cleanup()
    for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    Connections = {}
    for _, d in ipairs(Drawings) do pcall(function() d:Remove() end) end
    Drawings = {}
end

-- ЕДИНОЕ СОСТОЯНИЕ (ВСЕ НАСТРОЙКИ ТУТ)
local State = {
    Visuals = { 
        ESP = false, Box = true, Name = true, Health = true, Dist = true, 
        Skeleton = false, Snapline = false, MaxDist = 1000 
    },
    Aim = { 
        Enabled = false, Silent = false, FOV = 200, Smooth = 0.3, 
        Part = "Head", ShowFOV = true 
    },
    Movement = { 
        Speed = 16, Jump = 50, Gravity = 196, Fly = false, InfJump = false 
    },
    Combat = { Wallbang = false },
    Radar = { Enabled = false, Size = 150 },
    Player = { Noclip = false }
}

local function IsEnemy(p)
    if p == LocalPlayer then return false end
    if not p.Team or not LocalPlayer.Team then return true end
    return p.Team ~= LocalPlayer.Team
end

local function Create(className, props)
    local inst = Instance.new(className)
    for k, v in pairs(props) do inst[k] = v end
    return inst
end

local function Corner(parent, radius) 
    return Create("UICorner", { CornerRadius = UDim.new(0, radius or 8), Parent = parent }) 
end

local function Stroke(parent, color, thickness) 
    return Create("UIStroke", { Color = color or Color3.fromRGB(50,50,50), Thickness = thickness or 1, Parent = parent }) 
end

local GuiParent = pcall(function() return game:GetService("CoreGui") end) and game:GetService("CoreGui") or LocalPlayer:WaitForChild("PlayerGui")
local ScreenGui = Create("ScreenGui", { Name = "LaqayV4", ResetOnSpawn = false, IgnoreGuiInset = true, Parent = GuiParent })

-- КНОПКА-КРУЖОК (ВСЕГДА НА ЭКРАНЕ, БЕЗ ТЕКСТА)
local FloatingDot = Create("TextButton", { 
    Size = UDim2.new(0, 50, 0, 50), Position = UDim2.new(0, 20, 0, 150), 
    BackgroundColor3 = Color3.fromRGB(150, 50, 255), Text = "", 
    AutoButtonColor = false, Parent = ScreenGui 
})
Corner(FloatingDot, 25)
Stroke(FloatingDot, Color3.fromRGB(255, 255, 255), 2)
Create("ImageLabel", { 
    Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(0.5, -15, 0.5, -15), 
    BackgroundTransparency = 1, Image = "rbxassetid://10734950309", 
    ImageColor3 = Color3.fromRGB(255, 255, 255), Parent = FloatingDot 
})

-- ГЛАВНОЕ ОКНО
local Main = Create("Frame", { 
    Size = UDim2.new(0, 320, 0, 480), Position = UDim2.new(0.5, -160, 0.5, -240), 
    BackgroundColor3 = Color3.fromRGB(10, 10, 10), Visible = false, Parent = ScreenGui 
})
Corner(Main, 16)
Stroke(Main, Color3.fromRGB(150, 50, 255), 2)

-- ШАПКА
local TitleBar = Create("Frame", { Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = Color3.fromRGB(15, 15, 15), Parent = Main })
Corner(TitleBar, 16)
Create("Frame", { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 1, -20), BackgroundColor3 = Color3.fromRGB(15, 15, 15), Parent = TitleBar })

Create("TextLabel", { 
    Size = UDim2.new(1, -60, 1, 0), Position = UDim2.new(0, 15, 0, 0), 
    BackgroundTransparency = 1, Text = "LAQAY V4", TextColor3 = Color3.fromRGB(255, 255, 255), 
    Font = Enum.Font.GothamBlack, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, Parent = TitleBar 
})

local CloseMenuBtn = Create("TextButton", { 
    Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(1, -40, 0.5, -15), 
    BackgroundColor3 = Color3.fromRGB(200, 40, 40), Text = "X", 
    TextColor3 = Color3.fromRGB(255, 255, 255), Font = Enum.Font.GothamBold, Parent = TitleBar 
})
Corner(CloseMenuBtn, 6)

-- ПАНЕЛЬ ВКЛАДОК
local TabBar = Create("Frame", { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 0, 50), BackgroundColor3 = Color3.fromRGB(15, 15, 15), Parent = Main })
local TabScroll = Create("ScrollingFrame", { 
    Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ScrollBarThickness = 0, 
    CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.X, Parent = TabBar 
})
Create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), Parent = TabScroll })
Create("UIPadding", { PaddingLeft = UDim.new(0, 10), Parent = TabScroll })

local Content = Create("Frame", { Size = UDim2.new(1, 0, 1, -90), Position = UDim2.new(0, 0, 0, 90), BackgroundTransparency = 1, Parent = Main })

local Tabs = {}
local function NewTab(name)
    local btn = Create("TextButton", { 
        Size = UDim2.new(0, 70, 1, -8), BackgroundColor3 = Color3.fromRGB(25, 25, 25), 
        Text = name, TextColor3 = Color3.fromRGB(200, 200, 200), 
        Font = Enum.Font.GothamBold, TextSize = 11, Parent = TabScroll 
    })
    Corner(btn, 6)
    local scroll = Create("ScrollingFrame", { 
        Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ScrollBarThickness = 2, 
        ScrollBarImageColor3 = Color3.fromRGB(150, 50, 255), CanvasSize = UDim2.new(0, 0, 0, 0), 
        AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, Parent = Content 
    })
    Create("UIListLayout", { Padding = UDim.new(0, 8), Parent = scroll })
    -- ОТСТУП СНИЗУ, ЧТОБЫ МОЖНО БЫЛО ПРОКРУТИТЬ ДО КОНЦА
    Create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 80), Parent = scroll })
    
    Tabs[name] = { Btn = btn, Scroll = scroll }
    btn.MouseButton1Click:Connect(function()
        for _, t in pairs(Tabs) do 
            t.Scroll.Visible = false
            t.Btn.BackgroundColor3 = Color3.fromRGB(25, 25, 25) 
        end
        scroll.Visible = true
        btn.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
    end)
    return scroll
end
-- ============================================================
-- КОМПОНЕНТЫ (ТОГГЛЫ, СЛАЙДЕРЫ, КНОПКИ)
-- ============================================================

local function AddToggle(p, text, def, cb)
    local f = Create("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.fromRGB(20, 20, 20), Parent = p })
    Corner(f, 8)
    Create("TextLabel", { 
        Size = UDim2.new(0.7, 0, 1, 0), Position = UDim2.new(0, 10, 0, 0), 
        BackgroundTransparency = 1, Text = text, TextColor3 = Color3.fromRGB(255, 255, 255), 
        Font = Enum.Font.Gotham, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = f 
    })
    local b = Create("TextButton", { 
        Size = UDim2.new(0, 50, 0, 26), Position = UDim2.new(1, -60, 0.5, -13), 
        BackgroundColor3 = def and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(40, 40, 40), 
        Text = def and "ON" or "OFF", TextColor3 = Color3.fromRGB(255, 255, 255), 
        Font = Enum.Font.GothamBold, TextSize = 11, Parent = f 
    })
    Corner(b, 13)
    
    local st = def
    b.MouseButton1Click:Connect(function()
        st = not st
        TweenService:Create(b, TweenInfo.new(0.2), { BackgroundColor3 = st and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(40, 40, 40) }):Play()
        b.Text = st and "ON" or "OFF"
        if cb then cb(st) end
    end)
end

local function AddSlider(p, text, min, max, def, cb)
    local f = Create("Frame", { Size = UDim2.new(1, 0, 0, 55), BackgroundColor3 = Color3.fromRGB(20, 20, 20), Parent = p })
    Corner(f, 8)
    Create("TextLabel", { 
        Size = UDim2.new(0.7, 0, 0, 20), Position = UDim2.new(0, 10, 0, 5), 
        BackgroundTransparency = 1, Text = text, TextColor3 = Color3.fromRGB(255, 255, 255), 
        Font = Enum.Font.Gotham, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = f 
    })
    local vl = Create("TextLabel", { 
        Size = UDim2.new(0, 40, 0, 20), Position = UDim2.new(1, -50, 0, 5), 
        BackgroundTransparency = 1, Text = tostring(def), TextColor3 = Color3.fromRGB(150, 50, 255), 
        Font = Enum.Font.GothamBold, TextSize = 13, Parent = f 
    })
    
    local tr = Create("Frame", { Size = UDim2.new(1, -20, 0, 6), Position = UDim2.new(0, 10, 1, -15), BackgroundColor3 = Color3.fromRGB(40, 40, 40), Parent = f })
    Corner(tr, 3)
    local fl = Create("Frame", { Size = UDim2.new((def-min)/(max-min), 0, 1, 0), BackgroundColor3 = Color3.fromRGB(150, 50, 255), Parent = tr })
    Corner(fl, 3)
    local kn = Create("Frame", { Size = UDim2.new(0, 14, 0, 14), Position = UDim2.new((def-min)/(max-min), -7, 0.5, -7), BackgroundColor3 = Color3.fromRGB(255, 255, 255), Parent = tr })
    Corner(kn, 7)
    
    local dr = false
    local function up(x)
        local rel = math.clamp((x - tr.AbsolutePosition.X) / tr.AbsoluteSize.X, 0, 1)
        local val = math.floor(min + (max - min) * rel)
        fl.Size = UDim2.new(rel, 0, 1, 0)
        kn.Position = UDim2.new(rel, -7, 0.5, -7)
        vl.Text = tostring(val)
        if cb then cb(val) end
    end
    
    tr.InputBegan:Connect(function(i) 
        if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then 
            dr = true; up(i.Position.X) 
        end 
    end)
    Track(UserInputService.InputChanged:Connect(function(i) 
        if dr and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then 
            up(i.Position.X) 
        end 
    end))
    Track(UserInputService.InputEnded:Connect(function(i) 
        if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then 
            dr = false 
        end 
    end))
end

local function AddBtn(p, text, cb)
    local b = Create("TextButton", { 
        Size = UDim2.new(1, 0, 0, 35), BackgroundColor3 = Color3.fromRGB(35, 35, 35), 
        Text = text, TextColor3 = Color3.fromRGB(255, 255, 255), 
        Font = Enum.Font.GothamBold, TextSize = 12, Parent = p 
    })
    Corner(b, 6)
    b.MouseButton1Click:Connect(function() if cb then cb() end end)
end

-- ============================================================
-- НАПОЛНЕНИЕ ВКЛАДОК
-- ============================================================

local tHome = NewTab("HOME")
Create("TextLabel", { 
    Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, 
    Text = "LAQAY PROJECT V4", TextColor3 = Color3.fromRGB(150, 50, 255), 
    Font = Enum.Font.GothamBlack, TextSize = 22, Parent = tHome 
})
Create("TextLabel", { 
    Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, 
    Text = "Mobile Ultimate Edition", TextColor3 = Color3.fromRGB(200, 200, 200), 
    Font = Enum.Font.Gotham, TextSize = 12, Parent = tHome 
})

local tVis = NewTab("VISUALS")
AddToggle(tVis, "ESP Enabled", false, function(v) State.Visuals.ESP = v end)
AddToggle(tVis, "Box", true, function(v) State.Visuals.Box = v end)
AddToggle(tVis, "Name", true, function(v) State.Visuals.Name = v end)
AddToggle(tVis, "Health", true, function(v) State.Visuals.Health = v end)
AddToggle(tVis, "Distance", true, function(v) State.Visuals.Dist = v end)
AddToggle(tVis, "Skeleton", false, function(v) State.Visuals.Skeleton = v end)
AddToggle(tVis, "Snaplines", false, function(v) State.Visuals.Snapline = v end)
AddSlider(tVis, "Max Distance", 100, 3000, 1000, function(v) State.Visuals.MaxDist = v end)

local tAim = NewTab("AIM")
AddToggle(tAim, "Aimbot (Camera)", false, function(v) State.Aim.Enabled = v end)
AddToggle(tAim, "Silent Aim (Bullets)", false, function(v) State.Aim.Silent = v end)
AddToggle(tAim, "Wallbang", false, function(v) State.Combat.Wallbang = v end)
AddSlider(tAim, "FOV Radius", 50, 600, 200, function(v) State.Aim.FOV = v end)
AddSlider(tAim, "Smoothness", 1, 100, 30, function(v) State.Aim.Smooth = v / 100 end)
AddBtn(tAim, "Target: HEAD", function() State.Aim.Part = (State.Aim.Part == "Head") and "HumanoidRootPart" or "Head" end)

local tMove = NewTab("MOVEMENT")
AddSlider(tMove, "WalkSpeed", 16, 200, 16, function(v) State.Movement.Speed = v end)
AddSlider(tMove, "JumpPower", 50, 300, 50, function(v) State.Movement.Jump = v end)
AddSlider(tMove, "Gravity", 0, 300, 196, function(v) 
    State.Movement.Gravity = v
    workspace.Gravity = v 
end)
AddToggle(tMove, "Fly", false, function(v) State.Movement.Fly = v end)
AddToggle(tMove, "Infinite Jump", false, function(v) State.Movement.InfJump = v end)

local tPlayer = NewTab("PLAYER")
AddToggle(tPlayer, "Noclip", false, function(v) State.Player.Noclip = v end)

local tRadar = NewTab("RADAR")
AddToggle(tRadar, "Enable Radar", false, function(v) 
    State.Radar.Enabled = v
    RadarGui.Visible = v 
end)
AddSlider(tRadar, "Size", 100, 250, 150, function(v) 
    State.Radar.Size = v
    RadarGui.Size = UDim2.new(0, v, 0, v) 
end)

local tBinds = NewTab("BINDS")
AddBtn(tBinds, "Bind: ESP", function() CreateBind("ESP", "Visuals", "ESP") end)
AddBtn(tBinds, "Bind: Aimbot", function() CreateBind("AIM", "Aim", "Enabled") end)
AddBtn(tBinds, "Bind: Silent", function() CreateBind("SILENT", "Aim", "Silent") end)
AddBtn(tBinds, "Bind: Fly", function() CreateBind("FLY", "Movement", "Fly") end)
AddBtn(tBinds, "Bind: Noclip", function() CreateBind("NOCLIP", "Player", "Noclip") end)

local tSet = NewTab("SETTINGS")
AddBtn(tSet, "UNLOAD SCRIPT", function() 
    if getgenv().LaqayUnload then getgenv().LaqayUnload() end 
end)

-- ============================================================
-- РАДАР (ВИЗУАЛЬНАЯ ЧАСТЬ)
-- ============================================================
local RadarGui = Create("Frame", { 
    Size = UDim2.new(0, 150, 0, 150), Position = UDim2.new(1, -170, 0, 100), 
    BackgroundColor3 = Color3.fromRGB(0,0,0), BackgroundTransparency = 0.5, 
    Visible = false, Parent = ScreenGui 
})
Corner(RadarGui, 75)
Stroke(RadarGui, Color3.fromRGB(150, 50, 255), 2)

-- Центральная точка (ты)
Create("Frame", { 
    Size = UDim2.new(0, 6, 0, 6), Position = UDim2.new(0.5, -3, 0.5, -3), 
    BackgroundColor3 = Color3.fromRGB(255, 255, 255), Parent = RadarGui 
})

local RadarDots = {}
-- ============================================================
-- DRAWING API (ОТРИСОВКА ESP)
-- ============================================================

local function NewDraw(class, props)
    local ok, obj = pcall(function() return Drawing.new(class) end)
    if not ok or not obj then return nil end
    for k, v in pairs(props) do pcall(function() obj[k] = v end) end
    table.insert(Drawings, obj)
    return obj
end

-- Круг FOV
local FOV = NewDraw("Circle", { Thickness = 1, Color = Color3.fromRGB(150, 50, 255), Filled = false, Visible = false })

-- ============================================================
-- АИМБОТ И SILENT AIM
-- ============================================================

-- Поиск ближайшего врага в радиусе FOV
local function GetTarget()
    local closest, shortest = nil, State.Aim.FOV
    local center = Camera.ViewportSize / 2
    
    for _, p in ipairs(Players:GetPlayers()) do
        -- Проверка: не я, враг, живой, есть персонаж
        if IsEnemy(p) and p.Character and p.Character:FindFirstChild("Humanoid") and p.Character.Humanoid.Health > 0 then
            local part = p.Character:FindFirstChild(State.Aim.Part)
            if part then
                local sp, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen then
                    local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                    if d < shortest then 
                        shortest = d
                        closest = part 
                    end
                end
            end
        end
    end
    return closest
end

-- Silent Aim (Хук пуль)
-- Заставляет игру думать, что твой курсор находится прямо на враге
local oldIndex
pcall(function()
    oldIndex = hookmetamethod(game, "__index", function(self, key)
        if not checkcaller() and self == LocalPlayer:GetMouse() and key == "Hit" and State.Aim.Silent then
            local t = GetTarget()
            if t then 
                return CFrame.new(t.Position) 
            end
        end
        return oldIndex(self, key)
    end)
end)

-- Цикл работы Аимбота и отрисовки FOV
Track(RunService.RenderStepped:Connect(function()
    if State.Aim.Enabled then
        -- Отрисовка круга
        if State.Aim.ShowFOV and FOV then 
            FOV.Visible = true
            FOV.Position = Camera.ViewportSize / 2
            FOV.Radius = State.Aim.FOV 
        elseif FOV then 
            FOV.Visible = false 
        end
        
        -- Наведение камеры (Aimbot)
        local target = GetTarget()
        if target then
            local cf = CFrame.lookAt(Camera.CFrame.Position, target.Position)
            Camera.CFrame = Camera.CFrame:Lerp(cf, 1 - State.Aim.Smooth)
        end
    else
        if FOV then FOV.Visible = false end
    end
end))

-- ============================================================
-- ОСНОВНОЙ ЦИКЛ ESP (КВАДРАТЫ, СКЕЛЕТ, ИМЕНА)
-- ============================================================
Track(RunService.Heartbeat:Connect(function()
    if State.Visuals.ESP then
        for _, p in ipairs(Players:GetPlayers()) do
            -- Пропускаем себя и мертвых
            if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                local dist = (p.Character.HumanoidRootPart.Position - Camera.CFrame.Position).Magnitude
                
                if dist <= State.Visuals.MaxDist then
                    -- Создаем элементы ESP, если их еще нет
                    if not ESPCache[p] then
                        ESPCache[p] = { 
                            Box = NewDraw("Square", { Thickness = 1, Filled = false }), 
                            Name = NewDraw("Text", { Center = true, Outline = true, Size = 14, Font = 2 }), 
                            HP = NewDraw("Text", { Center = true, Outline = true, Size = 12, Font = 2 }), 
                            Dist = NewDraw("Text", { Center = true, Outline = true, Size = 12, Font = 2 }), 
                            Snap = NewDraw("Line", { Thickness = 1 }), 
                            Skel = {} 
                        }
                        -- Создаем 5 линий для скелета (голова-торс, руки, ноги)
                        for i = 1, 5 do 
                            ESPCache[p].Skel[i] = NewDraw("Line", { Thickness = 1 }) 
                        end
                    end
                    
                    local c = ESPCache[p]
                    local hrp = p.Character.HumanoidRootPart
                    local head = p.Character:FindFirstChild("Head") or hrp
                    local pos, onScreen = Camera:WorldToViewportPoint(hrp.Position)
                    
                    if onScreen then
                        -- Определение цвета (Красный для врагов, Синий для союзников)
                        local color = IsEnemy(p) and Color3.fromRGB(255, 50, 50) or Color3.fromRGB(50, 150, 255)
                        
                        -- 1. Бокс
                        if State.Visuals.Box and c.Box then
                            c.Box.Visible = true
                            c.Box.Color = color
                            
                            -- Математика для правильного размера бокса
                            local top = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
                            local bot = Camera:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3, 0))
                            local h = math.abs(top.Y - bot.Y)
                            local w = h * 0.6 -- Пропорции ширины к высоте
                            
                            c.Box.Size = Vector2.new(w, h)
                            c.Box.Position = Vector2.new(top.X - w/2, top.Y)
                        else 
                            c.Box.Visible = false 
                        end
                        
                        -- 2. Имя
                        if State.Visuals.Name and c.Name then 
                            c.Name.Visible = true
                            c.Name.Color = color
                            c.Name.Text = p.Name
                            c.Name.Position = Vector2.new(pos.X, pos.Y - 35) 
                        else 
                            c.Name.Visible = false 
                        end
                        
                        -- 3. Здоровье
                        if State.Visuals.Health and c.HP then 
                            local hum = p.Character:FindFirstChild("Humanoid")
                            if hum then 
                                c.HP.Visible = true
                                c.HP.Color = color
                                c.HP.Text = "HP: " .. math.floor(hum.Health)
                                c.HP.Position = Vector2.new(pos.X, pos.Y + 25) 
                            else 
                                c.HP.Visible = false 
                            end 
                        elseif c.HP then 
                            c.HP.Visible = false 
                        end
                        
                        -- 4. Дистанция
                        if State.Visuals.Dist and c.Dist then 
                            c.Dist.Visible = true
                            c.Dist.Color = color
                            c.Dist.Text = math.floor(dist).."m"
                            c.Dist.Position = Vector2.new(pos.X, pos.Y + 40) 
                        else 
                            c.Dist.Visible = false 
                        end
                        
                        -- 5. Линии от низа экрана (Snaplines)
                        if State.Visuals.Snapline and c.Snap then 
                            c.Snap.Visible = true
                            c.Snap.Color = color
                            c.Snap.From = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y)
                            c.Snap.To = Vector2.new(pos.X, pos.Y) 
                        else 
                            c.Snap.Visible = false 
                        end
                        
                        -- 6. Скелет
                        if State.Visuals.Skeleton then
                            local function drawBone(p1, p2, id)
                                if p1 and p2 and c.Skel[id] then
                                    local v1, o1 = Camera:WorldToViewportPoint(p1.Position)
                                    local v2, o2 = Camera:WorldToViewportPoint(p2.Position)
                                    if o1 and o2 then 
                                        c.Skel[id].Visible = true
                                        c.Skel[id].From = Vector2.new(v1.X, v1.Y)
                                        c.Skel[id].To = Vector2.new(v2.X, v2.Y)
                                        c.Skel[id].Color = color 
                                    else 
                                        c.Skel[id].Visible = false 
                                    end
                                end
                            end
                            
                            local ch = p.Character
                            local torso = ch:FindFirstChild("Torso") or ch:FindFirstChild("UpperTorso")
                            
                            -- Соединяем кости (работает и для R6, и для R15)
                            drawBone(ch:FindFirstChild("Head"), torso, 1)
                            drawBone(torso, ch:FindFirstChild("Left Arm") or ch:FindFirstChild("LeftUpperArm"), 2)
                            drawBone(torso, ch:FindFirstChild("Right Arm") or ch:FindFirstChild("RightUpperArm"), 3)
                            drawBone(torso, ch:FindFirstChild("Left Leg") or ch:FindFirstChild("LeftUpperLeg"), 4)
                            drawBone(torso, ch:FindFirstChild("Right Leg") or ch:FindFirstChild("RightUpperLeg"), 5)
                        else 
                            for _, l in pairs(c.Skel) do l.Visible = false end 
                        end
                    else
                        -- Если игрок ушел за экран, выключаем отрисовку
                        for _, d in pairs(c) do 
                            if d and d.Visible ~= nil then d.Visible = false end 
                        end
                        for _, l in pairs(c.Skel) do l.Visible = false end
                    end
                end
            end
        end
    else
        -- Если ESP выключен глобально, прячем все
        for _, c in pairs(ESPCache) do 
            for _, d in pairs(c) do 
                if d and d.Visible ~= nil then d.Visible = false end 
            end 
        end
    end
        end
end))

-- ============================================================
-- ЛОГИКА РАДАРА (КРАСНЫЕ/СИНИЕ ТОЧКИ)
-- ============================================================
Track(RunService.Heartbeat:Connect(function()
    if State.Radar.Enabled then
        -- Очищаем старые точки
        for _, d in pairs(RadarDots) do pcall(function() d:Destroy() end) end
        RadarDots = {}
        
        local myHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if myHrp then
            local half = State.Radar.Size / 2
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                    local rel = p.Character.HumanoidRootPart.Position - myHrp.Position
                    local ang = math.atan2(rel.X, rel.Z)
                    local dst = math.min(rel.Magnitude, half - 10)
                    
                    local dot = Create("Frame", { 
                        Size = UDim2.new(0, 6, 0, 6), 
                        Position = UDim2.new(0, half + math.sin(ang)*dst - 3, 0, half - math.cos(ang)*dst - 3), 
                        BackgroundColor3 = IsEnemy(p) and Color3.fromRGB(255,50,50) or Color3.fromRGB(50,150,255), 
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
-- ДВИЖЕНИЕ (ПРИНУДИТЕЛЬНЫЙ SPEED, JUMP, FLY, NOCLIP)
-- ============================================================
Track(RunService.Heartbeat:Connect(function()
    local char = LocalPlayer.Character
    if char then
        local hum = char:FindFirstChild("Humanoid")
        if hum then
            -- Жесткая фиксация скорости и прыжка (игра не сбросит)
            if hum.WalkSpeed ~= State.Movement.Speed then hum.WalkSpeed = State.Movement.Speed end
            if hum.JumpPower ~= State.Movement.Jump then hum.JumpPower = State.Movement.Jump end
            
            -- Fly (Полет на WASD/Space)
            if State.Movement.Fly then
                local hrp = char:FindFirstChild("HumanoidRootPart")
                if hrp then
                    hrp.Velocity = Vector3.new(0,0,0)
                    local move = Vector3.new(0,0,0)
                    
                    if UserInputService:IsKeyDown(Enum.KeyCode.W) then move = move + Camera.CFrame.LookVector end
                    if UserInputService:IsKeyDown(Enum.KeyCode.S) then move = move - Camera.CFrame.LookVector end
                    if UserInputService:IsKeyDown(Enum.KeyCode.A) then move = move - Camera.CFrame.RightVector end
                    if UserInputService:IsKeyDown(Enum.KeyCode.D) then move = move + Camera.CFrame.RightVector end
                    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.new(0,1,0) end
                    if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then move = move - Vector3.new(0,1,0) end
                    
                    if move.Magnitude > 0 then 
                        hrp.CFrame = hrp.CFrame + (move.Unit * 50 * 0.1) 
                    end
                end
            end
        end
        
        -- Noclip (проход через стены)
        if State.Player.Noclip then 
            for _, v in pairs(char:GetDescendants()) do 
                if v:IsA("BasePart") and v.CanCollide then v.CanCollide = false end 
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
-- ПЕРЕТАСКИВАНИЕ ОКНА И КНОПОК
-- ============================================================
local function MakeDraggable(frame, handle)
    local dragging, startPos, dragStart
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

-- Привязываем перетаскивание
MakeDraggable(Main, TitleBar)
MakeDraggable(FloatingDot, FloatingDot)

-- Кнопка-кружок открывает/закрывает меню
FloatingDot.MouseButton1Click:Connect(function() 
    Main.Visible = not Main.Visible 
end)
CloseMenuBtn.MouseButton1Click:Connect(function() 
    Main.Visible = false 
end)

-- ============================================================
-- СОЗДАНИЕ БИНДОВ (КНОПКИ НА ЭКРАНЕ)
-- ============================================================
function CreateBind(name, tbl, key)
    if BindCache[name] then return end
    local b = Create("TextButton", { 
        Size = UDim2.new(0, 60, 0, 60), 
        Position = UDim2.new(0, 20, 0, 250 + (#BindCache * 70)), 
        BackgroundColor3 = Color3.fromRGB(20,20,20), 
        Text = name, 
        TextColor3 = Color3.fromRGB(255,255,255), 
        Font = Enum.Font.GothamBold, 
        TextSize = 10, 
        Parent = ScreenGui 
    })
    Corner(b, 30)
    Stroke(b, Color3.fromRGB(150, 50, 255), 1)
    BindCache[name] = b
    MakeDraggable(b, b)
    
    b.MouseButton1Click:Connect(function()
        State[tbl][key] = not State[tbl][key]
        TweenService:Create(b, TweenInfo.new(0.2), { BackgroundColor3 = State[tbl][key] and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(20, 20, 20) }):Play()
    end)
end

-- ============================================================
-- ВЫГРУЗКА СКРИПТА (ОЧИСТКА ПАМЯТИ)
-- ============================================================
getgenv().LaqayUnload = function()
    Cleanup()
    if ScreenGui then ScreenGui:Destroy() end
    getgenv().LaqayV4Loaded = false
    if oldIndex then 
        pcall(function() hookmetamethod(game, "__index", oldIndex) end) 
    end
    warn("[LaqayV4] Script Unloaded Successfully.")
end

-- Запуск вкладки HOME по умолчанию
Tabs["HOME"].Btn.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
Tabs["HOME"].Scroll.Visible = true
print("[LaqayV4] Loaded. UI, ESP, Aimbot, Binds, Movement ready.")