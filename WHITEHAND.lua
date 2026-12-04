
--[[
    WHITE HAND HUB
    Файл: WHITEHAND.lua
    Часть 1 — основа, переменные и интерфейс

    Учебный проект для собственной Roblox-игры.
    Клиентские изменения не гарантируют серверного эффекта.
]]

--==================================================
-- 1. СЕРВИСЫ ROBLOX
--==================================================

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

--==================================================
-- 2. ОСНОВНЫЕ ПЕРЕМЕННЫЕ
--==================================================

local SpeedValue = 16
local JumpValue = 50
local FlySpeed = 25

local SpeedEnabled = false
local JumpPowerEnabled = false
local FlyEnabled = false
local NoclipEnabled = false
local ESPEnabled = false
local InvisibleEnabled = false
local InfiniteJumpEnabled = false

local SpawnPoint = nil
local VerticalDirection = 0

local Character = nil
local Humanoid = nil
local RootPart = nil

local OriginalCanCollide = {}
local OriginalTransparency = {}

local ESPObjects = {}

local MainOpen = true

--==================================================
-- 3. ПОЛУЧЕНИЕ ПЕРСОНАЖА
--==================================================

local function RefreshCharacter()
    Character = LocalPlayer.Character

    if not Character then
        Humanoid = nil
        RootPart = nil
        return
    end

    Humanoid = Character:FindFirstChildOfClass("Humanoid")
    RootPart = Character:FindFirstChild("HumanoidRootPart")
end

RefreshCharacter()

--==================================================
-- 4. СОБЫТИЕ ВОЗРОЖДЕНИЯ
--==================================================

LocalPlayer.CharacterAdded:Connect(function(NewCharacter)
    Character = NewCharacter

    Humanoid = NewCharacter:WaitForChild("Humanoid")
    RootPart = NewCharacter:WaitForChild("HumanoidRootPart")

    -- Сбрасываем временное направление движения.
    VerticalDirection = 0

    -- Очищаем сохранённые значения старого персонажа.
    table.clear(OriginalCanCollide)
    table.clear(OriginalTransparency)
end)

--==================================================
-- 5. СОЗДАНИЕ GUI
--==================================================

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "WHITE_HAND_HUB"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = PlayerGui

--==================================================
-- 6. ГЛАВНОЕ ОКНО
--==================================================

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 300, 0, 390)
Main.Position = UDim2.new(0.5, -150, 0.5, -195)
Main.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
Main.BorderSizePixel = 0
Main.Visible = true
Main.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 12)
MainCorner.Parent = Main

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(240, 240, 240)
MainStroke.Thickness = 1.2
MainStroke.Parent = Main

--==================================================
-- 7. ЗАГОЛОВОК
--==================================================

local Header = Instance.new("Frame")
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 48)
Header.Position = UDim2.new(0, 0, 0, 0)
Header.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
Header.BorderSizePixel = 0
Header.Parent = Main

local HeaderCorner = Instance.new("UICorner")
HeaderCorner.CornerRadius = UDim.new(0, 12)
HeaderCorner.Parent = Header

local HeaderTitle = Instance.new("TextLabel")
HeaderTitle.Name = "HeaderTitle"
HeaderTitle.Size = UDim2.new(1, -20, 1, 0)
HeaderTitle.Position = UDim2.new(0, 10, 0, 0)
HeaderTitle.BackgroundTransparency = 1
HeaderTitle.Text = "✋ WHITE HAND HUB"
HeaderTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
HeaderTitle.TextSize = 19
HeaderTitle.Font = Enum.Font.GothamBold
HeaderTitle.Parent = Header

--==================================================
-- 8. ПРЕДУПРЕЖДЕНИЕ
--==================================================

local Warning = Instance.new("TextLabel")
Warning.Name = "Warning"
Warning.Size = UDim2.new(1, -20, 0, 38)
Warning.Position = UDim2.new(0, 10, 0, 54)
Warning.BackgroundTransparency = 1
Warning.Text = "WARNING: Только в образовательных целях. Используйте функции ответственно и только в своих проектах"
Warning.TextColor3 = Color3.fromRGB(255, 75, 75)
Warning.TextSize = 10
Warning.Font = Enum.Font.Gotham
Warning.TextWrapped = true
Warning.Parent = Main

--==================================================
-- 9. ПРОКРУЧИВАЕМАЯ ОБЛАСТЬ
--==================================================

local Scroll = Instance.new("ScrollingFrame")
Scroll.Name = "Scroll"
Scroll.Size = UDim2.new(1, -20, 1, -105)
Scroll.Position = UDim2.new(0, 10, 0, 98)
Scroll.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
Scroll.BorderSizePixel = 0
Scroll.ScrollBarThickness = 4
Scroll.ScrollBarImageColor3 = Color3.fromRGB(220, 220, 220)
Scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
Scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
Scroll.Parent = Main

local ScrollCorner = Instance.new("UICorner")
ScrollCorner.CornerRadius = UDim.new(0, 8)
ScrollCorner.Parent = Scroll

local ScrollPadding = Instance.new("UIPadding")
ScrollPadding.PaddingTop = UDim.new(0, 8)
ScrollPadding.PaddingBottom = UDim.new(0, 8)
ScrollPadding.PaddingLeft = UDim.new(0, 8)
ScrollPadding.PaddingRight = UDim.new(0, 8)
ScrollPadding.Parent = Scroll

local ListLayout = Instance.new("UIListLayout")
ListLayout.Padding = UDim.new(0, 7)
ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
ListLayout.Parent = Scroll

--==================================================
-- 10. ВСПОМОГАТЕЛЬНАЯ ФУНКЦИЯ: LABEL
--==================================================

local function CreateLabel(Text)
    local Label = Instance.new("TextLabel")

    Label.Name = "SectionLabel"
    Label.Size = UDim2.new(1, -4, 0, 30)
    Label.BackgroundTransparency = 1
    Label.Text = Text
    Label.TextColor3 = Color3.fromRGB(255, 255, 255)
    Label.TextSize = 14
    Label.Font = Enum.Font.GothamBold
    Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.Parent = Scroll

    return Label
end

--==================================================
-- 11. ВСПОМОГАТЕЛЬНАЯ ФУНКЦИЯ: BUTTON
--==================================================

local function CreateButton(Text, Callback)
    local Button = Instance.new("TextButton")

    Button.Name = "HubButton"
    Button.Size = UDim2.new(1, -4, 0, 36)
    Button.BackgroundColor3 = Color3.fromRGB(42, 42, 42)
    Button.BorderSizePixel = 0
    Button.Text = Text
    Button.TextColor3 = Color3.fromRGB(255, 255, 255)
    Button.TextSize = 13
    Button.Font = Enum.Font.GothamSemibold
    Button.AutoButtonColor = true
    Button.Parent = Scroll

    local Corner = Instance.new("UICorner")
    Corner.CornerRadius = UDim.new(0, 7)
    Corner.Parent = Button

    Button.Activated:Connect(function()
        if Callback then
            Callback()
        end
    end)

    return Button
end

--==================================================
-- 12. ЗАГОТОВКА ДЛЯ ЧИСЛОВЫХ ПОЛЕЙ
--==================================================

-- В следующих частях здесь появится функция
-- CreateNumberControl: TextBox + отдельный ON/OFF.

--==================================================
-- КОНЕЦ ЧАСТИ 1
-- Следующую часть вставлять НИЖЕ этой строки.
--==================================================

-- [WHITEHAND PART 1 END]

--==================================================
-- WHITE HAND HUB
-- ЧАСТЬ 2 — SPEED, JUMP POWER И FLY SPEED
--==================================================

--==================================================
-- 1. СОЗДАНИЕ ЧИСЛОВОГО ПОЛЯ
--==================================================

local function CreateNumberControl(
    Title,
    DefaultValue,
    Minimum,
    Maximum,
    OnValueChanged
)
    local Container = Instance.new("Frame")
    Container.Name = Title .. "Control"
    Container.Size = UDim2.new(1, -4, 0, 68)
    Container.BackgroundColor3 = Color3.fromRGB(32, 32, 32)
    Container.BorderSizePixel = 0
    Container.Parent = Scroll

    local ContainerCorner = Instance.new("UICorner")
    ContainerCorner.CornerRadius = UDim.new(0, 7)
    ContainerCorner.Parent = Container

    local NameLabel = Instance.new("TextLabel")
    NameLabel.Size = UDim2.new(0.55, -8, 0, 25)
    NameLabel.Position = UDim2.new(0, 9, 0, 5)
    NameLabel.BackgroundTransparency = 1
    NameLabel.Text = Title
    NameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    NameLabel.TextSize = 13
    NameLabel.Font = Enum.Font.GothamBold
    NameLabel.TextXAlignment = Enum.TextXAlignment.Left
    NameLabel.Parent = Container

    local NumberBox = Instance.new("TextBox")
    NumberBox.Size = UDim2.new(0.42, -8, 0, 29)
    NumberBox.Position = UDim2.new(0, 8, 0, 33)
    NumberBox.BackgroundColor3 = Color3.fromRGB(48, 48, 48)
    NumberBox.BorderSizePixel = 0
    NumberBox.Text = tostring(DefaultValue)
    NumberBox.PlaceholderText = "Введите число"
    NumberBox.TextColor3 = Color3.fromRGB(255, 255, 255)
    NumberBox.PlaceholderColor3 = Color3.fromRGB(150, 150, 150)
    NumberBox.TextSize = 13
    NumberBox.Font = Enum.Font.Gotham
    NumberBox.ClearTextOnFocus = false
    NumberBox.Parent = Container

    local BoxCorner = Instance.new("UICorner")
    BoxCorner.CornerRadius = UDim.new(0, 5)
    BoxCorner.Parent = NumberBox

    local ToggleButton = Instance.new("TextButton")
    ToggleButton.Size = UDim2.new(0.43, -8, 0, 29)
    ToggleButton.Position = UDim2.new(0.55, 2, 0, 33)
    ToggleButton.BackgroundColor3 = Color3.fromRGB(65, 65, 65)
    ToggleButton.BorderSizePixel = 0
    ToggleButton.Text = "ON / OFF"
    ToggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    ToggleButton.TextSize = 12
    ToggleButton.Font = Enum.Font.GothamBold
    ToggleButton.Parent = Container

    local ToggleCorner = Instance.new("UICorner")
    ToggleCorner.CornerRadius = UDim.new(0, 5)
    ToggleCorner.Parent = ToggleButton

    local Enabled = false
    local CurrentValue = DefaultValue

    local function UpdateToggle()
        if Enabled then
            ToggleButton.Text = "ON"
            ToggleButton.BackgroundColor3 = Color3.fromRGB(235, 235, 235)
            ToggleButton.TextColor3 = Color3.fromRGB(20, 20, 20)
        else
            ToggleButton.Text = "OFF"
            ToggleButton.BackgroundColor3 = Color3.fromRGB(65, 65, 65)
            ToggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
        end
    end

    local function ApplyNumber()
        local Number = tonumber(NumberBox.Text)

        if not Number then
            NumberBox.Text = tostring(CurrentValue)
            return
        end

        Number = math.clamp(Number, Minimum, Maximum)

        CurrentValue = Number
        NumberBox.Text = tostring(Number)

        if OnValueChanged then
            OnValueChanged(CurrentValue, Enabled)
        end
    end

    NumberBox.FocusLost:Connect(function()
        ApplyNumber()
    end)

    ToggleButton.Activated:Connect(function()
        Enabled = not Enabled

        UpdateToggle()

        if OnValueChanged then
            OnValueChanged(CurrentValue, Enabled)
        end
    end)

    UpdateToggle()

    return {
        GetValue = function()
            return CurrentValue
        end,

        IsEnabled = function()
            return Enabled
        end,

        SetEnabled = function(Value)
            Enabled = Value
            UpdateToggle()

            if OnValueChanged then
                OnValueChanged(CurrentValue, Enabled)
            end
        end
    }
end

--==================================================
-- 2. SPEED
--==================================================

local SpeedControl = CreateNumberControl(
    "WALK SPEED",
    SpeedValue,
    0,
    250,
    function(Value, Enabled)
        SpeedValue = Value
        SpeedEnabled = Enabled

        if Humanoid then
            if Enabled then
                Humanoid.WalkSpeed = SpeedValue
            else
                Humanoid.WalkSpeed = 16
            end
        end
    end
)

--==================================================
-- 3. JUMP POWER
--==================================================

local JumpControl = CreateNumberControl(
    "JUMP POWER",
    JumpValue,
    0,
    300,
    function(Value, Enabled)
        JumpValue = Value
        JumpPowerEnabled = Enabled

        if Humanoid then
            Humanoid.UseJumpPower = true

            if Enabled then
                Humanoid.JumpPower = JumpValue
            else
                Humanoid.JumpPower = 50
            end
        end
    end
)

--==================================================
-- 4. FLY SPEED
--==================================================

local FlySpeedControl = CreateNumberControl(
    "FLY SPEED",
    FlySpeed,
    1,
    200,
    function(Value)
        FlySpeed = Value
    end
)

--==================================================
-- 5. ЗАГОЛОВОК СЛЕДУЮЩЕГО РАЗДЕЛА
--==================================================

CreateLabel("MOVEMENT SETTINGS")

--==================================================
-- КОНЕЦ ЧАСТИ 2
-- Следующую часть вставлять НИЖЕ этой строки.
--==================================================

-- [WHITEHAND PART 2 END]

--==================================================
-- WHITE HAND HUB
-- ЧАСТЬ 3 — ПЛАВАЮЩАЯ ЛАДОНЬ И DRAG
--==================================================

--==================================================
-- 1. УНИВЕРСАЛЬНОЕ ПЕРЕТАСКИВАНИЕ
--==================================================

local function MakeDraggable(Object, OnTap)
    local Dragging = false
    local DragInput = nil
    local DragStart = nil
    local StartPosition = nil
    local Moved = false

    local MoveThreshold = 8

    Object.InputBegan:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1
        or Input.UserInputType == Enum.UserInputType.Touch then

            Dragging = true
            Moved = false
            DragInput = Input
            DragStart = Input.Position
            StartPosition = Object.Position

            local EndConnection

            EndConnection = Input.Changed:Connect(function()
                if Input.UserInputState == Enum.UserInputState.End then
                    Dragging = false

                    if EndConnection then
                        EndConnection:Disconnect()
                    end

                    if not Moved and OnTap then
                        OnTap()
                    end
                end
            end)
        end
    end)

    Object.InputChanged:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseMovement
        or Input.UserInputType == Enum.UserInputType.Touch then
            DragInput = Input
        end
    end)

    UserInputService.InputChanged:Connect(function(Input)
        if Dragging and Input == DragInput then
            local Delta = Input.Position - DragStart

            if Delta.Magnitude > MoveThreshold then
                Moved = true
            end

            Object.Position = UDim2.new(
                StartPosition.X.Scale,
                StartPosition.X.Offset + Delta.X,
                StartPosition.Y.Scale,
                StartPosition.Y.Offset + Delta.Y
            )
        end
    end)
end

--==================================================
-- 2. ПЛАВАЮЩАЯ КНОПКА ЛАДОНИ
--==================================================

local FloatingHand = Instance.new("TextButton")
FloatingHand.Name = "FloatingHand"
FloatingHand.Size = UDim2.new(0, 55, 0, 55)
FloatingHand.Position = UDim2.new(0, 20, 0.5, -27)
FloatingHand.BackgroundColor3 = Color3.fromRGB(245, 245, 245)
FloatingHand.BorderSizePixel = 0
FloatingHand.Text = "✋"
FloatingHand.TextColor3 = Color3.fromRGB(20, 20, 20)
FloatingHand.TextSize = 29
FloatingHand.Font = Enum.Font.GothamBold
FloatingHand.Parent = ScreenGui
FloatingHand.ZIndex = 10

local HandCorner = Instance.new("UICorner")
HandCorner.CornerRadius = UDim.new(1, 0)
HandCorner.Parent = FloatingHand

local HandStroke = Instance.new("UIStroke")
HandStroke.Color = Color3.fromRGB(255, 255, 255)
HandStroke.Thickness = 2
HandStroke.Parent = FloatingHand

-- Нажатие открывает или закрывает меню.
-- Перетаскивание не вызывает переключение.

MakeDraggable(FloatingHand, function()
    MainOpen = not MainOpen
    Main.Visible = MainOpen
end)

--==================================================
-- 3. ПЕРЕТАСКИВАНИЕ ГЛАВНОГО ОКНА
--==================================================

do
    local Dragging = false
    local DragStart = nil
    local StartPosition = nil
    local ActiveInput = nil

    Header.InputBegan:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1
        or Input.UserInputType == Enum.UserInputType.Touch then

            Dragging = true
            DragStart = Input.Position
            StartPosition = Main.Position
            ActiveInput = Input
        end
    end)

    Header.InputChanged:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseMovement
        or Input.UserInputType == Enum.UserInputType.Touch then
            ActiveInput = Input
        end
    end)

    UserInputService.InputChanged:Connect(function(Input)
        if Dragging and Input == ActiveInput then
            local Delta = Input.Position - DragStart

            Main.Position = UDim2.new(
                StartPosition.X.Scale,
                StartPosition.X.Offset + Delta.X,
                StartPosition.Y.Scale,
                StartPosition.Y.Offset + Delta.Y
            )
        end
    end)

    UserInputService.InputEnded:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1
        or Input.UserInputType == Enum.UserInputType.Touch then
            if Dragging then
                Dragging = false
                ActiveInput = nil
            end
        end
    end)
end

--==================================================
-- КОНЕЦ ЧАСТИ 3
--==================================================

--==================================================
-- WHITE HAND HUB
-- ЧАСТЬ 4 — FLY CREATIVE MODE
--==================================================

--==================================================
-- 1. СОСТОЯНИЕ ПОЛЁТА
--==================================================

local FlyConnection = nil
local FlyVelocity = nil
local FlyGyro = nil

local FlyUpButton = nil
local FlyDownButton = nil

local FlyUpHeld = false
local FlyDownHeld = false

local FlyAttachment = nil
local FlyLinearVelocity = nil
local FlyAlignOrientation = nil

--==================================================
-- 2. СОЗДАНИЕ КРУГЛОЙ КНОПКИ
--==================================================

local function CreateFlyButton(Text, Position)
    local Button = Instance.new("TextButton")

    Button.Name = "Fly" .. Text
    Button.Size = UDim2.new(0, 58, 0, 58)
    Button.Position = Position
    Button.BackgroundColor3 = Color3.fromRGB(245, 245, 245)
    Button.BorderSizePixel = 0
    Button.Text = Text
    Button.TextColor3 = Color3.fromRGB(20, 20, 20)
    Button.TextSize = 22
    Button.Font = Enum.Font.GothamBold
    Button.Visible = false
    Button.Parent = ScreenGui
    Button.ZIndex = 10

    local Corner = Instance.new("UICorner")
    Corner.CornerRadius = UDim.new(1, 0)
    Corner.Parent = Button

    local Stroke = Instance.new("UIStroke")
    Stroke.Color = Color3.fromRGB(255, 255, 255)
    Stroke.Thickness = 1.5
    Stroke.Parent = Button

    return Button
end

--==================================================
-- 3. СОЗДАНИЕ КНОПОК ВВЕРХ И ВНИЗ
--==================================================

FlyUpButton = CreateFlyButton(
    "▲",
    UDim2.new(1, -85, 0.55, -65)
)

FlyDownButton = CreateFlyButton(
    "▼",
    UDim2.new(1, -85, 0.55, 5)
)

--==================================================
-- 4. УДЕРЖАНИЕ КНОПКИ
--==================================================

local function ConnectHoldButton(Button, Direction)
    Button.InputBegan:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.Touch
        or Input.UserInputType == Enum.UserInputType.MouseButton1 then

            if Direction == 1 then
                FlyUpHeld = true
            else
                FlyDownHeld = true
            end
        end
    end)

    Button.InputEnded:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.Touch
        or Input.UserInputType == Enum.UserInputType.MouseButton1 then

            if Direction == 1 then
                FlyUpHeld = false
            else
                FlyDownHeld = false
            end
        end
    end)
end

ConnectHoldButton(FlyUpButton, 1)
ConnectHoldButton(FlyDownButton, -1)

--==================================================
-- 5. НАПРАВЛЕНИЕ ПОЛЁТА
--==================================================

local function GetFlyDirection()
    if not Humanoid then
        return Vector3.zero
    end

    local MoveDirection = Humanoid.MoveDirection

    local Vertical = 0

    if FlyUpHeld then
        Vertical = 1
    elseif FlyDownHeld then
        Vertical = -1
    end

    -- Управление вертикалью с клавиатуры.
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
        Vertical = 1
    elseif UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
        Vertical = -1
    end

    return Vector3.new(
        MoveDirection.X,
        Vertical,
        MoveDirection.Z
    )
end

--==================================================
-- 6. ОСТАНОВКА ПОЛЁТА
--==================================================

local function StopFly()
    FlyEnabled = false

    if FlyConnection then
        FlyConnection:Disconnect()
        FlyConnection = nil
    end

    if FlyLinearVelocity then
        FlyLinearVelocity:Destroy()
        FlyLinearVelocity = nil
    end

    if FlyAlignOrientation then
        FlyAlignOrientation:Destroy()
        FlyAlignOrientation = nil
    end

    if FlyAttachment then
        FlyAttachment:Destroy()
        FlyAttachment = nil
    end

    FlyUpHeld = false
    FlyDownHeld = false

    FlyUpButton.Visible = false
    FlyDownButton.Visible = false
end

--==================================================
-- 7. ЗАПУСК ПОЛЁТА
--==================================================

local function StartFly()
    if not Character or not Humanoid or not RootPart then
        return
    end

    StopFly()

    FlyEnabled = true

    FlyUpButton.Visible = true
    FlyDownButton.Visible = true

    -- Создаём Attachment для физического управления.
    FlyAttachment = Instance.new("Attachment")
    FlyAttachment.Name = "WhiteHandFlyAttachment"
    FlyAttachment.Parent = RootPart

    -- Управление скоростью.
    FlyLinearVelocity = Instance.new("LinearVelocity")
    FlyLinearVelocity.Name = "WhiteHandFlyVelocity"
    FlyLinearVelocity.Attachment0 = FlyAttachment
    FlyLinearVelocity.RelativeTo = Enum.ActuatorRelativeTo.World
    FlyLinearVelocity.VelocityConstraintMode =
        Enum.VelocityConstraintMode.Vector
    FlyLinearVelocity.MaxForce = math.huge
    FlyLinearVelocity.VectorVelocity = Vector3.zero
    FlyLinearVelocity.Parent = RootPart

    -- Стабилизация ориентации.
    FlyAlignOrientation = Instance.new("AlignOrientation")
    FlyAlignOrientation.Name = "WhiteHandFlyOrientation"
    FlyAlignOrientation.Attachment0 = FlyAttachment
    FlyAlignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
    FlyAlignOrientation.MaxTorque = math.huge
    FlyAlignOrientation.Responsiveness = 15
    FlyAlignOrientation.Parent = RootPart

    -- Отключаем стандартное управление Humanoid.
    Humanoid.PlatformStand = true

    FlyConnection = RunService.Heartbeat:Connect(function()
        if not FlyEnabled or not RootPart or not Humanoid then
            StopFly()
            return
        end

        local Direction = GetFlyDirection()

        -- Не нормализуем нулевое направление.
        if Direction.Magnitude > 1 then
            Direction = Direction.Unit
        end

        FlyLinearVelocity.VectorVelocity = Direction * FlySpeed

        -- Поворачиваем персонажа по направлению камеры.
        local Camera = workspace.CurrentCamera

        if Camera then
            local Look = Camera.CFrame.LookVector
            local FlatLook = Vector3.new(Look.X, 0, Look.Z)

            if FlatLook.Magnitude > 0.01 then
                FlyAlignOrientation.CFrame =
                    CFrame.lookAt(Vector3.zero, FlatLook.Unit)
            end
        end
    end)
end

--==================================================
-- 8. КНОПКА ВКЛЮЧЕНИЯ FLY В МЕНЮ
--==================================================

local FlyMenuButton

FlyMenuButton = CreateButton("FLY: OFF", function()
    if FlyEnabled then
        StopFly()
        FlyMenuButton.Text = "FLY: OFF"

        if Humanoid then
            Humanoid.PlatformStand = false
        end
    else
        StartFly()

        if FlyEnabled then
            FlyMenuButton.Text = "FLY: ON"
        end
    end
end)

--==================================================
-- 9. ВОССТАНОВЛЕНИЕ ПРИ ВОЗРОЖДЕНИИ
--==================================================

LocalPlayer.CharacterAdded:Connect(function()
    if FlyEnabled then
        StopFly()
    end

    if FlyMenuButton then
        FlyMenuButton.Text = "FLY: OFF"
    end
end)

--==================================================
-- КОНЕЦ ЧАСТИ 4
--==================================================

--==================================================
-- WHITE HAND HUB
-- ЧАСТЬ 5 — TELEPORT И NOCLIP
--==================================================

--==================================================
-- 1. СОЗДАНИЕ ПЛАВАЮЩИХ КНОПОК TELEPORT
--==================================================

local function CreateTeleportButton(Text, Position)
    local Button = Instance.new("TextButton")

    Button.Name = "Teleport_" .. Text
    Button.Size = UDim2.new(0, 58, 0, 58)
    Button.Position = Position
    Button.BackgroundColor3 = Color3.fromRGB(245, 245, 245)
    Button.BorderSizePixel = 0
    Button.Text = Text
    Button.TextColor3 = Color3.fromRGB(20, 20, 20)
    Button.TextSize = 17
    Button.Font = Enum.Font.GothamBold
    Button.Visible = false
    Button.Parent = ScreenGui
    Button.ZIndex = 10

    local Corner = Instance.new("UICorner")
    Corner.CornerRadius = UDim.new(1, 0)
    Corner.Parent = Button

    local Stroke = Instance.new("UIStroke")
    Stroke.Color = Color3.fromRGB(255, 255, 255)
    Stroke.Thickness = 1.5
    Stroke.Parent = Button

    return Button
end

--==================================================
-- 2. КНОПКИ SET И TP
--==================================================

local SetButton = CreateTeleportButton(
    "SET",
    UDim2.new(0, 20, 0.7, -65)
)

local TeleportButton = CreateTeleportButton(
    "TP",
    UDim2.new(0, 20, 0.7, 5)
)

local TeleportControlsVisible = false

--==================================================
-- 3. ПОКАЗАТЬ ИЛИ СКРЫТЬ КНОПКИ
--==================================================

local function SetTeleportControlsVisible(Value)
    TeleportControlsVisible = Value

    SetButton.Visible = Value
    TeleportButton.Visible = Value
end

--==================================================
-- 4. СОХРАНЕНИЕ ПОЗИЦИИ
--==================================================

SetButton.Activated:Connect(function()
    if not RootPart or not RootPart.Parent then
        return
    end

    SpawnPoint = RootPart.CFrame

    SetButton.Text = "OK"

    task.delay(0.7, function()
        if SetButton and SetButton.Parent then
            SetButton.Text = "SET"
        end
    end)
end)

--==================================================
-- 5. ТЕЛЕПОРТАЦИЯ К СОХРАНЁННОЙ ПОЗИЦИИ
--==================================================

TeleportButton.Activated:Connect(function()
    if not SpawnPoint then
        TeleportButton.Text = "?"

        task.delay(0.7, function()
            if TeleportButton and TeleportButton.Parent then
                TeleportButton.Text = "TP"
            end
        end)

        return
    end

    if not RootPart or not RootPart.Parent then
        return
    end

    RootPart.CFrame = SpawnPoint
end)

--==================================================
-- 6. ПЕРЕТАСКИВАНИЕ КНОПОК
--==================================================

MakeDraggable(SetButton)
MakeDraggable(TeleportButton)

--==================================================
-- 7. КНОПКА TP CONTROLS В МЕНЮ
--==================================================

local TeleportMenuButton

TeleportMenuButton = CreateButton("TP CONTROLS: OFF", function()
    SetTeleportControlsVisible(not TeleportControlsVisible)

    if TeleportControlsVisible then
        TeleportMenuButton.Text = "TP CONTROLS: ON"
    else
        TeleportMenuButton.Text = "TP CONTROLS: OFF"
    end
end)

--==================================================
-- 8. NOCLIP
--==================================================

local NoclipConnection = nil
local NoclipDescendantConnection = nil

local function SaveAndDisableCollision(Part)
    if not Part:IsA("BasePart") then
        return
    end

    if OriginalCanCollide[Part] == nil then
        OriginalCanCollide[Part] = Part.CanCollide
    end

    Part.CanCollide = false
end

local function RestoreCollision()
    for Part, OriginalValue in pairs(OriginalCanCollide) do
        if Part and Part.Parent then
            Part.CanCollide = OriginalValue
        end
    end

    table.clear(OriginalCanCollide)
end

local function StopNoclip()
    NoclipEnabled = false

    if NoclipConnection then
        NoclipConnection:Disconnect()
        NoclipConnection = nil
    end

    if NoclipDescendantConnection then
        NoclipDescendantConnection:Disconnect()
        NoclipDescendantConnection = nil
    end

    RestoreCollision()
end

local function StartNoclip()
    if not Character then
        return
    end

    StopNoclip()

    NoclipEnabled = true

    for _, Object in ipairs(Character:GetDescendants()) do
        SaveAndDisableCollision(Object)
    end

    NoclipDescendantConnection = Character.DescendantAdded:Connect(function(Object)
        if NoclipEnabled then
            SaveAndDisableCollision(Object)
        end
    end)

    NoclipConnection = RunService.Stepped:Connect(function()
        if not NoclipEnabled or not Character then
            return
        end

        for _, Object in ipairs(Character:GetDescendants()) do
            if Object:IsA("BasePart") and Object.CanCollide then
                SaveAndDisableCollision(Object)
            end
        end
    end)
end

--==================================================
-- 9. ПЕРЕКЛЮЧАТЕЛЬ NOCLIP
--==================================================

local NoclipMenuButton

NoclipMenuButton = CreateButton("NOCLIP: OFF", function()
    if NoclipEnabled then
        StopNoclip()
        NoclipMenuButton.Text = "NOCLIP: OFF"
    else
        StartNoclip()
        NoclipMenuButton.Text = "NOCLIP: ON"
    end
end)

--==================================================
-- 10. ОБРАБОТКА ВОЗРОЖДЕНИЯ
--==================================================

LocalPlayer.CharacterAdded:Connect(function()
    if NoclipEnabled then
        StopNoclip()
    end

    if NoclipMenuButton then
        NoclipMenuButton.Text = "NOCLIP: OFF"
    end
end)

--==================================================
-- КОНЕЦ ЧАСТИ 5
--==================================================

-- [WHITEHAND PART 5 END]

--==================================================
-- WHITE HAND HUB
-- ЧАСТЬ 6 — ESP
--==================================================

--==================================================
-- 1. СОЗДАНИЕ ESP ДЛЯ ИГРОКА
--==================================================

local function RemoveESP(Player)
    local Highlight = ESPObjects[Player]

    if Highlight then
        Highlight:Destroy()
        ESPObjects[Player] = nil
    end
end

local function CreateESP(Player)
    if Player == LocalPlayer then
        return
    end

    if not ESPEnabled then
        return
    end

    local TargetCharacter = Player.Character

    if not TargetCharacter then
        return
    end

    RemoveESP(Player)

    local Highlight = Instance.new("Highlight")
    Highlight.Name = "WhiteHandESP"
    Highlight.Adornee = TargetCharacter
    Highlight.FillColor = Color3.fromRGB(255, 0, 0)
    Highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    Highlight.FillTransparency = 0.5
    Highlight.OutlineTransparency = 0
    Highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    Highlight.Parent = TargetCharacter

    ESPObjects[Player] = Highlight
end

--==================================================
-- 2. ОБНОВЛЕНИЕ ESP ДЛЯ ВСЕХ ИГРОКОВ
--==================================================

local function UpdateAllESP()
    for _, Player in ipairs(Players:GetPlayers()) do
        if Player ~= LocalPlayer then
            if ESPEnabled then
                CreateESP(Player)
            else
                RemoveESP(Player)
            end
        end
    end
end

--==================================================
-- 3. ПОДКЛЮЧЕНИЕ СОБЫТИЙ ИГРОКОВ
--==================================================

local function SetupESPPlayer(Player)
    if Player == LocalPlayer then
        return
    end

    Player.CharacterAdded:Connect(function()
        task.wait(0.5)

        if ESPEnabled then
            CreateESP(Player)
        end
    end)

    Player.CharacterRemoving:Connect(function()
        RemoveESP(Player)
    end)

    if ESPEnabled then
        CreateESP(Player)
    end
end

for _, Player in ipairs(Players:GetPlayers()) do
    SetupESPPlayer(Player)
end

Players.PlayerAdded:Connect(function(Player)
    SetupESPPlayer(Player)
end)

Players.PlayerRemoving:Connect(function(Player)
    RemoveESP(Player)
end)

--==================================================
-- 4. КНОПКА ESP
--==================================================

local ESPMenuButton

ESPMenuButton = CreateButton("ESP: OFF", function()
    ESPEnabled = not ESPEnabled

    if ESPEnabled then
        ESPMenuButton.Text = "ESP: ON"
    else
        ESPMenuButton.Text = "ESP: OFF"
    end

    UpdateAllESP()
end)

--==================================================
-- КОНЕЦ ЧАСТИ 6
--==================================================

-- [WHITEHAND PART 6 END]

--==================================================
-- WHITE HAND HUB
-- ЧАСТЬ 7 — INVISIBLE, INFINITE JUMP И RESPAWN
--==================================================

--==================================================
-- 1. INVISIBLE — ЛОКАЛЬНАЯ НЕВИДИМОСТЬ
--==================================================

local InvisibleConnection = nil
local InvisibleDescendantConnection = nil

-- Сохраняем исходную прозрачность каждой части.
-- Восстанавливаем её при выключении Invisible.

local function SaveAndHidePart(Object)
    if not Object:IsA("BasePart") then
        return
    end

    if OriginalTransparency[Object] == nil then
        OriginalTransparency[Object] =
            Object.LocalTransparencyModifier
    end

    Object.LocalTransparencyModifier = 1
end

--==================================================
-- 2. ВОССТАНОВЛЕНИЕ ПРОЗРАЧНОСТИ
--==================================================

local function RestoreTransparency()
    for Object, OriginalValue in pairs(OriginalTransparency) do
        if Object and Object.Parent then
            Object.LocalTransparencyModifier = OriginalValue
        end
    end

    table.clear(OriginalTransparency)
end

--==================================================
-- 3. ОСТАНОВКА INVISIBLE
--==================================================

local function StopInvisible()
    InvisibleEnabled = false

    RunService:UnbindFromRenderStep(
        "WhiteHandInvisible"
    )

    if InvisibleDescendantConnection then
        InvisibleDescendantConnection:Disconnect()
        InvisibleDescendantConnection = nil
    end

    RestoreTransparency()
end

--==================================================
-- 4. ЗАПУСК INVISIBLE
--==================================================

local function StartInvisible()
    if not Character then
        return
    end

    StopInvisible()

    InvisibleEnabled = true

    for _, Object in ipairs(Character:GetDescendants()) do
        SaveAndHidePart(Object)
    end

    InvisibleDescendantConnection =
        Character.DescendantAdded:Connect(function(Object)
            if InvisibleEnabled then
                SaveAndHidePart(Object)
            end
        end)

    -- Поддерживаем локальную невидимость после обновления камеры.
    RunService:BindToRenderStep(
        "WhiteHandInvisible",
        Enum.RenderPriority.Camera.Value + 1,
        function()
            if not InvisibleEnabled or not Character then
                return
            end

            for _, Object in ipairs(Character:GetDescendants()) do
                if Object:IsA("BasePart") then
                    if OriginalTransparency[Object] == nil then
                        OriginalTransparency[Object] =
                            Object.LocalTransparencyModifier
                    end

                    Object.LocalTransparencyModifier = 1
                end
            end
        end
    )
end

--==================================================
-- 5. КНОПКА INVISIBLE
--==================================================

local InvisibleMenuButton

InvisibleMenuButton = CreateButton(
    "INVISIBLE: OFF",
    function()
        if InvisibleEnabled then
            StopInvisible()
            InvisibleMenuButton.Text = "INVISIBLE: OFF"
        else
            StartInvisible()

            if InvisibleEnabled then
                InvisibleMenuButton.Text = "INVISIBLE: ON"
            end
        end
    end
)

--==================================================
-- 6. INFINITE JUMP
--==================================================

local InfiniteJumpConnection = nil

local function StopInfiniteJump()
    InfiniteJumpEnabled = false

    if InfiniteJumpConnection then
        InfiniteJumpConnection:Disconnect()
        InfiniteJumpConnection = nil
    end
end

local function StartInfiniteJump()
    StopInfiniteJump()

    InfiniteJumpEnabled = true

    InfiniteJumpConnection =
        UserInputService.JumpRequest:Connect(function()
            if not InfiniteJumpEnabled then
                return
            end

            if Humanoid and Humanoid.Parent then
                Humanoid:ChangeState(
                    Enum.HumanoidStateType.Jumping
                )
            end
        end)
end

--==================================================
-- 7. КНОПКА INFINITE JUMP
--==================================================

local InfiniteJumpMenuButton

InfiniteJumpMenuButton = CreateButton(
    "INFINITE JUMP: OFF",
    function()
        if InfiniteJumpEnabled then
            StopInfiniteJump()
            InfiniteJumpMenuButton.Text = "INFINITE JUMP: OFF"
        else
            StartInfiniteJump()
            InfiniteJumpMenuButton.Text = "INFINITE JUMP: ON"
        end
    end
)

--==================================================
-- 8. ИСПРАВЛЕНИЕ ОСТАНОВКИ FLY
--==================================================

-- Дополняем StopFly восстановлением Humanoid.
-- Это также работает при вызове из кнопки меню.

local PreviousStopFly = StopFly

StopFly = function()
    PreviousStopFly()

    if Humanoid and Humanoid.Parent then
        Humanoid.PlatformStand = false
    end

    FlyUpHeld = false
    FlyDownHeld = false

    if FlyMenuButton then
        FlyMenuButton.Text = "FLY: OFF"
    end
end

--==================================================
-- 9. ОБНОВЛЕНИЕ НАСТРОЕК ПОСЛЕ RESPAWN
--==================================================

local FinalCharacterConnection

FinalCharacterConnection =
    LocalPlayer.CharacterAdded:Connect(function(NewCharacter)

        -- Останавливаем временные режимы старого персонажа.
        if FlyEnabled then
            StopFly()
        end

        if NoclipEnabled then
            StopNoclip()
        end

        if InvisibleEnabled then
            StopInvisible()
        end

        -- Ждём появления нового Humanoid и RootPart.
        Character = NewCharacter

        Humanoid = NewCharacter:WaitForChild("Humanoid")
        RootPart = NewCharacter:WaitForChild("HumanoidRootPart")

        -- Очищаем старые сохранённые значения.
        table.clear(OriginalCanCollide)
        table.clear(OriginalTransparency)

        -- Повторно применяем Speed.
        if SpeedEnabled then
            Humanoid.WalkSpeed = SpeedValue
        else
            Humanoid.WalkSpeed = 16
        end

        -- Повторно применяем Jump Power.
        Humanoid.UseJumpPower = true

        if JumpPowerEnabled then
            Humanoid.JumpPower = JumpValue
        else
            Humanoid.JumpPower = 50
        end

        -- Обновляем ESP для нового персонажа.
        if ESPEnabled then
            task.wait(0.5)
            UpdateAllESP()
        end

        -- Обновляем надписи переключателей.
        if FlyMenuButton then
            FlyMenuButton.Text = "FLY: OFF"
        end

        if NoclipMenuButton then
            NoclipMenuButton.Text = "NOCLIP: OFF"
        end

        if InvisibleMenuButton then
            InvisibleMenuButton.Text = "INVISIBLE: OFF"
        end

    end)

--==================================================
-- 10. ФИНАЛЬНАЯ НАСТРОЙКА ИНТЕРФЕЙСА
--==================================================

Main.Visible = true
FloatingHand.Visible = true

MainOpen = true

--==================================================
-- WHITE HAND HUB
-- КОНЕЦ ЧАСТИ 7
--==================================================

-- [WHITEHAND PART 7 END]
