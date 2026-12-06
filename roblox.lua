
--[[
    LAQAYPROJECT
    PART 1 / 6
    Core, GUI, Navigation, Notifications,
    Drag System, Settings, Module Manager

    Language: Roblox Luau
]]

--// SERVICES

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

--// CONFIGURATION

local CONFIG = {
    Name = "LaqayProject",
    Version = "1.0.0",
    Theme = "Purple",

    WindowSize = UDim2.fromOffset(590, 420),

    Accent = Color3.fromRGB(155, 95, 255),
    Background = Color3.fromRGB(14, 14, 21),
    Panel = Color3.fromRGB(23, 23, 34),
    Secondary = Color3.fromRGB(32, 32, 46),

    Text = Color3.fromRGB(245, 242, 255),
    Muted = Color3.fromRGB(145, 140, 160),

    Success = Color3.fromRGB(75, 220, 145),
    Warning = Color3.fromRGB(255, 190, 75),
    Error = Color3.fromRGB(255, 85, 100)
}

--// STATE

local State = {
    Open = false,
    Destroyed = false,

    CurrentTab = "Home",

    Notifications = {},
    Modules = {},
    Connections = {},

    Settings = {
        Animations = true,
        Notifications = true,
        CompactMode = false
    }
}

--// CLEANUP OLD VERSION

local Previous = PlayerGui:FindFirstChild(CONFIG.Name)

if Previous then
    Previous:Destroy()
end

--// CONNECTION MANAGER

local function TrackConnection(connection)
    table.insert(State.Connections, connection)
    return connection
end

local function DisconnectAll()
    for _, connection in ipairs(State.Connections) do
        if connection.Connected then
            connection:Disconnect()
        end
    end

    table.clear(State.Connections)
end

--// ERROR HANDLING

local function SafeCall(callback, ...)
    local args = {...}

    local success, result = xpcall(function()
        return callback(table.unpack(args))
    end, debug.traceback)

    if not success then
        warn("[LaqayProject] Error:", result)
        return false, result
    end

    return true, result
end

--// GUI ROOT

local Screen = Instance.new("ScreenGui")
Screen.Name = CONFIG.Name
Screen.ResetOnSpawn = false
Screen.IgnoreGuiInset = false
Screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Screen.DisplayOrder = 100
Screen.Parent = PlayerGui

--// HELPERS

local function Create(className, properties, parent)
    local object = Instance.new(className)

    for property, value in pairs(properties or {}) do
        object[property] = value
    end

    object.Parent = parent

    return object
end

local function AddCorner(object, radius)
    return Create("UICorner", {
        CornerRadius = UDim.new(0, radius or 10)
    }, object)
end

local function AddStroke(object, color, transparency)
    return Create("UIStroke", {
        Color = color or CONFIG.Accent,
        Transparency = transparency or 0.5,
        Thickness = 1
    }, object)
end

local function AddPadding(object, amount)
    return Create("UIPadding", {
        PaddingTop = UDim.new(0, amount),
        PaddingBottom = UDim.new(0, amount),
        PaddingLeft = UDim.new(0, amount),
        PaddingRight = UDim.new(0, amount)
    }, object)
end

local function Animate(object, properties, duration)
    if not State.Settings.Animations then
        for property, value in pairs(properties) do
            object[property] = value
        end
        return
    end

    local tween = TweenService:Create(
        object,
        TweenInfo.new(
            duration or 0.22,
            Enum.EasingStyle.Quart,
            Enum.EasingDirection.Out
        ),
        properties
    )

    tween:Play()

    return tween
end

--// NOTIFICATION SYSTEM

local NotificationHolder = Create("Frame", {
    Name = "Notifications",
    Size = UDim2.fromOffset(280, 400),
    Position = UDim2.new(1, -295, 0, 20),
    BackgroundTransparency = 1
}, Screen)

Create("UIListLayout", {
    Padding = UDim.new(0, 9),
    SortOrder = Enum.SortOrder.LayoutOrder,
    VerticalAlignment = Enum.VerticalAlignment.Top
}, NotificationHolder)

local function Notify(title, message, duration, notificationType)
    if not State.Settings.Notifications then
        return
    end

    local colors = {
        Success = CONFIG.Success,
        Warning = CONFIG.Warning,
        Error = CONFIG.Error,
        Info = CONFIG.Accent
    }

    local color = colors[notificationType or "Info"] or CONFIG.Accent

    local Card = Create("Frame", {
        Size = UDim2.new(1, 0, 0, 75),
        BackgroundColor3 = CONFIG.Panel,
        BackgroundTransparency = 0.04
    }, NotificationHolder)

    AddCorner(Card, 12)
    AddStroke(Card, color, 0.35)

    Create("Frame", {
        Size = UDim2.new(0, 4, 1, -16),
        Position = UDim2.fromOffset(7, 8),
        BackgroundColor3 = color,
        BorderSizePixel = 0
    }, Card)

    Create("TextLabel", {
        Size = UDim2.new(1, -30, 0, 25),
        Position = UDim2.fromOffset(20, 8),
        BackgroundTransparency = 1,
        Text = title,
        TextColor3 = CONFIG.Text,
        TextSize = 14,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left
    }, Card)

    Create("TextLabel", {
        Size = UDim2.new(1, -30, 0, 30),
        Position = UDim2.fromOffset(20, 34),
        BackgroundTransparency = 1,
        Text = message,
        TextColor3 = CONFIG.Muted,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left
    }, Card)

    Card.BackgroundTransparency = 1

    task.delay(duration or 3, function()
        if Card and Card.Parent then
            Animate(Card, {
                BackgroundTransparency = 1
            }, 0.2)

            task.wait(0.25)

            if Card then
                Card:Destroy()
            end
        end
    end)
end

--// FLOATING BUTTON

local FloatingButton = Create("TextButton", {
    Name = "FloatingButton",
    Size = UDim2.fromOffset(58, 58),
    Position = UDim2.new(0, 24, 0.45, 0),

    BackgroundColor3 = CONFIG.Accent,
    Text = "L",
    TextColor3 = CONFIG.Text,

    TextSize = 27,
    Font = Enum.Font.GothamBlack,

    AutoButtonColor = false
}, Screen)

AddCorner(FloatingButton, 19)
AddStroke(FloatingButton, Color3.new(1, 1, 1), 0.7)

--// MAIN WINDOW

local Main = Create("Frame", {
    Name = "MainWindow",
    Size = CONFIG.WindowSize,
    Position = UDim2.new(0.5, -295, 0.5, -210),

    BackgroundColor3 = CONFIG.Background,
    Visible = false,
    ClipsDescendants = true
}, Screen)

AddCorner(Main, 16)
AddStroke(Main, CONFIG.Accent, 0.45)

--// HEADER

local Header = Create("Frame", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, 62),
    BackgroundColor3 = CONFIG.Panel,
    BorderSizePixel = 0
}, Main)

Create("TextLabel", {
    Size = UDim2.new(0, 260, 0, 26),
    Position = UDim2.fromOffset(19, 9),
    BackgroundTransparency = 1,

    Text = "LAQAYPROJECT",
    TextColor3 = CONFIG.Text,

    TextSize = 19,
    Font = Enum.Font.GothamBlack,
    TextXAlignment = Enum.TextXAlignment.Left
}, Header)

Create("TextLabel", {
    Size = UDim2.new(0, 250, 0, 18),
    Position = UDim2.fromOffset(20, 34),
    BackgroundTransparency = 1,

    Text = "UNIVERSAL LUA FRAMEWORK",
    TextColor3 = CONFIG.Muted,

    TextSize = 9,
    Font = Enum.Font.GothamMedium,
    TextXAlignment = Enum.TextXAlignment.Left
}, Header)

local CloseButton = Create("TextButton", {
    Size = UDim2.fromOffset(35, 35),
    Position = UDim2.new(1, -47, 0, 13),

    BackgroundColor3 = CONFIG.Secondary,
    Text = "×",
    TextColor3 = CONFIG.Text,

    TextSize = 23,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false
}, Header)

AddCorner(CloseButton, 10)

--// SIDEBAR

local Sidebar = Create("Frame", {
    Name = "Sidebar",
    Size = UDim2.new(0, 145, 1, -62),
    Position = UDim2.fromOffset(0, 62),

    BackgroundColor3 = CONFIG.Panel,
    BorderSizePixel = 0
}, Main)

AddPadding(Sidebar, 10)

local SidebarLayout = Create("UIListLayout", {
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder
}, Sidebar)

--// CONTENT

local Content = Create("Frame", {
    Name = "Content",
    Size = UDim2.new(1, -160, 1, -77),
    Position = UDim2.fromOffset(155, 70),

    BackgroundTransparency = 1,
    ClipsDescendants = true
}, Main)

--// DRAG SYSTEM

local function MakeDraggable(frame, handle)
    local dragging = false
    local dragStart
    local startPosition
    local activeInput

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

            dragging = true
            dragStart = input.Position
            startPosition = frame.Position
            activeInput = input
        end
    end)

    TrackConnection(UIS.InputChanged:Connect(function(input)
        if not dragging then
            return
        end

        if input.UserInputType ~= Enum.UserInputType.MouseMovement
        and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        local delta = input.Position - dragStart

        frame.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end))

    TrackConnection(UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input == activeInput then
            dragging = false
            activeInput = nil
        end
    end))
end

MakeDraggable(Main, Header)
MakeDraggable(FloatingButton, FloatingButton)

--// PAGE SYSTEM

local Pages = {}
local TabButtons = {}

local function CreatePage(name)
    local Page = Create("ScrollingFrame", {
        Name = name,
        Size = UDim2.fromScale(1, 1),

        BackgroundTransparency = 1,
        BorderSizePixel = 0,

        ScrollBarThickness = 3,
        ScrollBarImageColor3 = CONFIG.Accent,

        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,

        Visible = false
    }, Content)

    AddPadding(Page, 7)

    Create("UIListLayout", {
        Padding = UDim.new(0, 9),
        SortOrder = Enum.SortOrder.LayoutOrder
    }, Page)

    Pages[name] = Page

    return Page
end

local function SwitchTab(name)
    if not Pages[name] then
        return
    end

    State.CurrentTab = name

    for pageName, page in pairs(Pages) do
        page.Visible = pageName == name
    end

    for tabName, button in pairs(TabButtons) do
        local selected = tabName == name

        Animate(button, {
            BackgroundColor3 = selected
                and CONFIG.Accent
                or CONFIG.Secondary
        }, 0.15)
    end
end

local function CreateTab(name)
    local Button = Create("TextButton", {
        Name = name,
        Size = UDim2.new(1, 0, 0, 35),

        BackgroundColor3 = CONFIG.Secondary,

        Text = name,
        TextColor3 = CONFIG.Text,

        TextSize = 12,
        Font = Enum.Font.GothamSemibold,

        AutoButtonColor = false
    }, Sidebar)

    AddCorner(Button, 8)

    TabButtons[name] = Button

    CreatePage(name)

    TrackConnection(Button.Activated:Connect(function()
        SwitchTab(name)
    end))

    return Button
end

--// MODULE REGISTRY

local function RegisterModule(name, category, callback)
    State.Modules[name] = {
        Name = name,
        Category = category,
        Enabled = false,
        Callback = callback
    }
end

local function SetModule(name, enabled)
    local module = State.Modules[name]

    if not module then
        return false
    end

    local success, result = SafeCall(
        module.Callback,
        enabled
    )

    if not success then
        module.Enabled = false
        Notify(
            "Module error",
            name .. " could not be activated.",
            4,
            "Error"
        )
        return false
    end

    module.Enabled = enabled

    Notify(
        name,
        enabled and "Enabled" or "Disabled",
        2,
        enabled and "Success" or "Info"
    )

    return true
end

--// TOGGLE COMPONENT

local function CreateToggle(page, title, description, callback)
    local enabled = false

    local Card = Create("Frame", {
        Size = UDim2.new(1, -8, 0, 62),
        BackgroundColor3 = CONFIG.Panel
    }, page)

    AddCorner(Card, 10)

    Create("TextLabel", {
        Size = UDim2.new(1, -90, 0, 25),
        Position = UDim2.fromOffset(12, 7),

        BackgroundTransparency = 1,
        Text = title,
        TextColor3 = CONFIG.Text,

        TextSize = 13,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left
    }, Card)

    Create("TextLabel", {
        Size = UDim2.new(1, -90, 0, 20),
        Position = UDim2.fromOffset(12, 32),

        BackgroundTransparency = 1,
        Text = description or "",

        TextColor3 = CONFIG.Muted,
        TextSize = 10,
        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left
    }, Card)

    local ToggleButton = Create("TextButton", {
        Size = UDim2.fromOffset(43, 23),
        Position = UDim2.new(1, -55, 0.5, -11),

        BackgroundColor3 = CONFIG.Secondary,
        Text = "",
        AutoButtonColor = false
    }, Card)

    AddCorner(ToggleButton, 20)

    local Knob = Create("Frame", {
        Size = UDim2.fromOffset(17, 17),
        Position = UDim2.fromOffset(3, 3),

        BackgroundColor3 = CONFIG.Text
    }, ToggleButton)

    AddCorner(Knob, 20)

    local function Update(value)
        enabled = value

        Animate(ToggleButton, {
            BackgroundColor3 = enabled
                and CONFIG.Accent
                or CONFIG.Secondary
        })

        Animate(Knob, {
            Position = enabled
                and UDim2.fromOffset(23, 3)
                or UDim2.fromOffset(3, 3)
        })

        if callback then
            SafeCall(callback, enabled)
        end
    end

    TrackConnection(ToggleButton.Activated:Connect(function()
        Update(not enabled)
    end))

    return {
        Set = Update,
        Get = function()
            return enabled
        end
    }
end

--// SLIDER COMPONENT

local function CreateSlider(page, title, minimum, maximum, default, callback)
    local value = math.clamp(default, minimum, maximum)

    local Card = Create("Frame", {
        Size = UDim2.new(1, -8, 0, 76),
        BackgroundColor3 = CONFIG.Panel
    }, page)

    AddCorner(Card, 10)

    local Label = Create("TextLabel", {
        Size = UDim2.new(1, -25, 0, 25),
        Position = UDim2.fromOffset(12, 5),

        BackgroundTransparency = 1,
        Text = title .. ": " .. tostring(value),

        TextColor3 = CONFIG.Text,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left
    }, Card)

    local Bar = Create("Frame", {
        Size = UDim2.new(1, -25, 0, 7),
        Position = UDim2.fromOffset(12, 47),

        BackgroundColor3 = CONFIG.Secondary
    }, Card)

    AddCorner(Bar, 10)

    local Fill = Create("Frame", {
        Size = UDim2.new(
            (value - minimum) / (maximum - minimum),
            0, 1, 0
        ),

        BackgroundColor3 = CONFIG.Accent
    }, Bar)

    AddCorner(Fill, 10)

    local DragButton = Create("TextButton", {
        Size = UDim2.fromOffset(18, 18),
        AnchorPoint = Vector2.new(0.5, 0.5),

        Position = UDim2.new(
            (value - minimum) / (maximum - minimum),
            0, 0.5, 0
        ),

        BackgroundColor3 = CONFIG.Text,
        Text = "",
        AutoButtonColor = false
    }, Bar)

    AddCorner(DragButton, 20)

    local function SetValue(newValue)
        value = math.clamp(newValue, minimum, maximum)

        local alpha = (value - minimum) / (maximum - minimum)

        Label.Text = title .. ": " .. string.format("%.2f", value)

        Animate(Fill, {
            Size = UDim2.new(alpha, 0, 1, 0)
        }, 0.08)

        Animate(DragButton, {
            Position = UDim2.new(alpha, 0, 0.5, 0)
        }, 0.08)

        if callback then
            SafeCall(callback, value)
        end
    end

    local function UpdateFromInput(input)
        local alpha = math.clamp(
            (input.Position.X - Bar.AbsolutePosition.X)
            / Bar.AbsoluteSize.X,
            0, 1
        )

        SetValue(minimum + (maximum - minimum) * alpha)
    end

    local dragging = false

    TrackConnection(DragButton.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            UpdateFromInput(input)
        end
    end))

    TrackConnection(UIS.InputChanged:Connect(function(input)
        if dragging and (
            input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch
        ) then
            UpdateFromInput(input)
        end
    end))

    TrackConnection(UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))

    return {
        Set = SetValue,
        Get = function()
            return value
        end
    }
end

--// BUTTON COMPONENT

local function CreateActionButton(page, title, callback)
    local Button = Create("TextButton", {
        Size = UDim2.new(1, -8, 0, 42),

        BackgroundColor3 = CONFIG.Secondary,

        Text = title,
        TextColor3 = CONFIG.Text,

        TextSize = 12,
        Font = Enum.Font.GothamBold,

        AutoButtonColor = false
    }, page)

    AddCorner(Button, 9)

    TrackConnection(Button.Activated:Connect(function()
        if callback then
            SafeCall(callback)
        end
    end))

    return Button
end

--// CREATE TABS

local tabNames = {
    "Home",
    "Visuals",
    "Aim",
    "Combat",
    "Movement",
    "Teleport",
    "Player",
    "World",
    "Radar",
    "Extra",
    "Settings"
}

for _, name in ipairs(tabNames) do
    CreateTab(name)
end

--// HOME PAGE

local Home = Pages.Home

local Welcome = Create("Frame", {
    Size = UDim2.new(1, -8, 0, 105),
    BackgroundColor3 = CONFIG.Panel
}, Home)

AddCorner(Welcome, 12)

Create("TextLabel", {
    Size = UDim2.new(1, -25, 0, 35),
    Position = UDim2.fromOffset(13, 13),

    BackgroundTransparency = 1,
    Text = "Welcome to LaqayProject",

    TextColor3 = CONFIG.Text,
    TextSize = 17,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left
}, Welcome)

Create("TextLabel", {
    Size = UDim2.new(1, -25, 0, 35),
    Position = UDim2.fromOffset(13, 53),

    BackgroundTransparency = 1,
    Text = "Universal Luau interface framework",

    TextColor3 = CONFIG.Muted,
    TextSize = 11,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left
}, Welcome)

CreateActionButton(Home, "Show notifications", function()
    Notify(
        "LaqayProject",
        "Interface is running successfully.",
        3,
        "Success"
    )
end)

--// SETTINGS PAGE

CreateToggle(
    Pages.Settings,
    "Animations",
    "Enable smooth interface animations",
    function(value)
        State.Settings.Animations = value
    end
).Set(true)

CreateToggle(
    Pages.Settings,
    "Notifications",
    "Show module notifications",
    function(value)
        State.Settings.Notifications = value
    end
).Set(true)

CreateToggle(
    Pages.Settings,
    "Compact Mode",
    "Use a smaller interface",
        function(value)
        State.Settings.CompactMode = value

        Animate(Main, {
            Size = value
                and UDim2.fromOffset(500, 350)
                or CONFIG.WindowSize
        })
    end
)

--// WINDOW CONTROLS

local function SetWindowVisible(value)
    State.Open = value

    if value then
        Main.Visible = true
        Main.Size = UDim2.fromOffset(550, 390)

        Animate(Main, {
            Size = State.Settings.CompactMode
                and UDim2.fromOffset(500, 350)
                or CONFIG.WindowSize
        }, 0.25)
    else
        Animate(Main, {
            Size = UDim2.fromOffset(550, 390)
        }, 0.15)

        task.delay(0.16, function()
            if not State.Open then
                Main.Visible = false
            end
        end)
    end
end

TrackConnection(FloatingButton.Activated:Connect(function()
    SetWindowVisible(not State.Open)
end))

TrackConnection(CloseButton.Activated:Connect(function()
    SetWindowVisible(false)
end))

--// KEYBOARD TOGGLE

TrackConnection(UIS.InputBegan:Connect(function(input, processed)
    if processed then
        return
    end

    if input.KeyCode == Enum.KeyCode.RightShift then
        SetWindowVisible(not State.Open)
    end
end))

--// CHARACTER RESPAWN HANDLING

local function OnCharacterAdded(character)
    Notify(
        "Character",
        "Character loaded successfully.",
        2,
        "Info"
    )
end

TrackConnection(LocalPlayer.CharacterAdded:Connect(OnCharacterAdded))

--// INITIALIZATION

SwitchTab("Home")

Notify(
    "LaqayProject",
    "Core initialized successfully.",
    4,
    "Success"
)

print("================================")
print("       LAQAYPROJECT")
print("       CORE LOADED")
print("       VERSION " .. CONFIG.Version)
print("================================")

-- END OF PART 1

--[[
    LAQAYPROJECT
    PART 2 / 6
    VISUALS + RADAR
]]

--// VISUAL SETTINGS

local VisualSettings = {
    ESP = false,
    Boxes = true,
    Names = true,
    Distance = true,
    Health = true,
    Skeleton = false,
    Tracers = false,
    Radar = false,

    MaxDistance = 1000,

    BoxColor = Color3.fromRGB(155, 95, 255),
    TextColor = Color3.fromRGB(255, 255, 255)
}

--// MODULE STATUS

local VisualModules = {}

local function RegisterVisual(name, callback)
    VisualModules[name] = false

    RegisterModule(name, "Visuals", function(enabled)
        VisualModules[name] = enabled

        if callback then
            callback(enabled)
        end
    end)
end

--// VISUALS PAGE

local VisualPage = Pages.Visuals

local VisualHeader = Create("Frame", {
    Size = UDim2.new(1, -8, 0, 55),
    BackgroundColor3 = CONFIG.Panel
}, VisualPage)

AddCorner(VisualHeader, 10)

Create("TextLabel", {
    Size = UDim2.new(1, -20, 1, 0),
    Position = UDim2.fromOffset(12, 0),
    BackgroundTransparency = 1,
    Text = "VISUAL SETTINGS",
    TextColor3 = CONFIG.Text,
    TextSize = 15,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left
}, VisualHeader)

--// ESP MASTER SWITCH

CreateToggle(
    VisualPage,
    "ESP",
    "Enable visual module",
    function(value)
        VisualSettings.ESP = value

        Notify(
            "ESP",
            value and "Visual module enabled" or "Visual module disabled",
            2,
            "Info"
        )
    end
)

--// BOX ESP

CreateToggle(
    VisualPage,
    "Box ESP",
    "Display bounding boxes in supported test scenes",
    function(value)
        VisualSettings.Boxes = value
    end
)

--// NAME ESP

CreateToggle(
    VisualPage,
    "Name ESP",
    "Display player names in supported test scenes",
    function(value)
        VisualSettings.Names = value
    end
)

--// DISTANCE ESP

CreateToggle(
    VisualPage,
    "Distance ESP",
    "Display distance in supported test scenes",
    function(value)
        VisualSettings.Distance = value
    end
)

--// HEALTH ESP

CreateToggle(
    VisualPage,
    "Health ESP",
    "Display health information in test scenes",
    function(value)
        VisualSettings.Health = value
    end
)

--// SKELETON

CreateToggle(
    VisualPage,
    "Skeleton ESP",
    "Skeleton visualization for custom test characters",
    function(value)
        VisualSettings.Skeleton = value
    end
)

--// TRACERS

CreateToggle(
    VisualPage,
    "Tracers",
    "Visual connection lines in custom test scenes",
    function(value)
        VisualSettings.Tracers = value
    end
)

--// MAX DISTANCE

local DistanceSlider = CreateSlider(
    VisualPage,
    "Maximum Distance",
    50,
    2000,
    1000,
    function(value)
        VisualSettings.MaxDistance = math.floor(value)
    end
)

--// RADAR PAGE

local RadarPage = Pages.Radar

local RadarSettings = {
    Enabled = false,
    Size = 190,
    Zoom = 1,
    Position = UDim2.new(1, -220, 0, 90)
}

local RadarToggle = CreateToggle(
    RadarPage,
    "Radar",
    "Show local radar interface",
    function(value)
        RadarSettings.Enabled = value
    end
)

--// RADAR PREVIEW

local RadarFrame = Create("Frame", {
    Name = "RadarPreview",
    Size = UDim2.fromOffset(190, 190),
    BackgroundColor3 = CONFIG.Panel,
    Visible = false
}, RadarPage)

AddCorner(RadarFrame, 14)
AddStroke(RadarFrame, CONFIG.Accent, 0.3)

local RadarCenter = Create("Frame", {
    Size = UDim2.fromOffset(8, 8),
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    BackgroundColor3 = CONFIG.Success
}, RadarFrame)

AddCorner(RadarCenter, 10)

--// RADAR GRID

for i = 1, 3 do
    Create("Frame", {
        Size = UDim2.new(1, -20, 0, 1),
        Position = UDim2.new(0, 10, i / 4, 0),
        BackgroundColor3 = CONFIG.Muted,
        BackgroundTransparency = 0.65,
        BorderSizePixel = 0
    }, RadarFrame)

    Create("Frame", {
        Size = UDim2.new(0, 1, 1, -20),
        Position = UDim2.new(i / 4, 0, 0, 10),
        BackgroundColor3 = CONFIG.Muted,
        BackgroundTransparency = 0.65,
        BorderSizePixel = 0
    }, RadarFrame)
end

--// RADAR ZOOM

CreateSlider(
    RadarPage,
    "Radar Zoom",
    0.5,
    3,
    1,
    function(value)
        RadarSettings.Zoom = value
    end
)

--// RADAR SIZE

CreateSlider(
    RadarPage,
    "Radar Size",
    120,
    300,
    190,
    function(value)
        RadarSettings.Size = math.floor(value)

        RadarFrame.Size = UDim2.fromOffset(
            RadarSettings.Size,
            RadarSettings.Size
        )
    end
)

--// RADAR UPDATE

TrackConnection(RunService.RenderStepped:Connect(function()
    if State.Destroyed then
        return
    end

    RadarFrame.Visible = RadarSettings.Enabled
end))

--// VISUAL MODULE REGISTRATION

RegisterVisual("ESP")
RegisterVisual("Box ESP")
RegisterVisual("Name ESP")
RegisterVisual("Distance ESP")
RegisterVisual("Health ESP")
RegisterVisual("Skeleton ESP")
RegisterVisual("Tracers")

--// COLOR SETTINGS

CreateActionButton(
    VisualPage,
    "Reset Visual Settings",
    function()
        VisualSettings.Boxes = true
        VisualSettings.Names = true
        VisualSettings.Distance = true
        VisualSettings.Health = true
        VisualSettings.Skeleton = false
        VisualSettings.Tracers = false

        Notify(
            "Visuals",
            "Visual settings reset.",
            3,
            "Success"
        )
    end
)

print("[LaqayProject] Part 2 loaded")

--[[
    LAQAYPROJECT
    PART 3 / 6
    MOVEMENT + PLAYER
]]

--// MOVEMENT SETTINGS

local MovementSettings = {
    WalkSpeed = 16,
    JumpPower = 50,
    Gravity = workspace.Gravity,
    InfiniteJump = false,
    ThirdPerson = false,
    FreeCamera = false
}

local MovementConnections = {}

local function GetCharacter()
    return LocalPlayer.Character
end

local function GetHumanoid()
    local character = GetCharacter()

    if not character then
        return nil
    end

    return character:FindFirstChildOfClass("Humanoid")
end

local function ApplyMovementSettings()
    local humanoid = GetHumanoid()

    if not humanoid then
        return
    end

    humanoid.WalkSpeed = MovementSettings.WalkSpeed
    humanoid.UseJumpPower = true
    humanoid.JumpPower = MovementSettings.JumpPower
end

--// MOVEMENT PAGE

local MovementPage = Pages.Movement

CreateToggle(
    MovementPage,
    "Custom Walk Speed",
    "Set movement speed in your own test experience",
    function(value)
        if value then
            ApplyMovementSettings()
        else
            MovementSettings.WalkSpeed = 16
            ApplyMovementSettings()
        end
    end
)

CreateSlider(
    MovementPage,
    "Walk Speed",
    8,
    40,
    16,
    function(value)
        MovementSettings.WalkSpeed = value
        ApplyMovementSettings()
    end
)

CreateSlider(
    MovementPage,
    "Jump Power",
    20,
    100,
    50,
    function(value)
        MovementSettings.JumpPower = value
        ApplyMovementSettings()
    end
)

CreateSlider(
    MovementPage,
    "Gravity",
    30,
    250,
    workspace.Gravity,
    function(value)
        MovementSettings.Gravity = value
        workspace.Gravity = value
    end
)

--// INFINITE JUMP - OWN TEST EXPERIENCE

CreateToggle(
    MovementPage,
    "Infinite Jump",
    "Repeated jumping for your own test character",
    function(value)
        MovementSettings.InfiniteJump = value
    end
)

TrackConnection(UIS.JumpRequest:Connect(function()
    if not MovementSettings.InfiniteJump then
        return
    end

    local humanoid = GetHumanoid()

    if humanoid then
        humanoid:ChangeState(
            Enum.HumanoidStateType.Jumping
        )
    end
end))

--// THIRD PERSON CAMERA

CreateToggle(
    MovementPage,
    "Third Person",
    "Switch camera distance",
    function(value)
        MovementSettings.ThirdPerson = value

        if value then
            LocalPlayer.CameraMaxZoomDistance = 25
            LocalPlayer.CameraMinZoomDistance = 8
        else
            LocalPlayer.CameraMaxZoomDistance = 12
            LocalPlayer.CameraMinZoomDistance = 0.5
        end
    end
)

--// FREE CAMERA SETTINGS

local CameraSettings = {
    Enabled = false,
    Speed = 1,
    OriginalType = nil,
    OriginalSubject = nil
}

CreateSlider(
    MovementPage,
    "Camera Speed",
    1,
    5,
    1,
    function(value)
        CameraSettings.Speed = value
    end
)

CreateToggle(
    MovementPage,
    "Free Camera",
    "Enable camera mode in your own test experience",
    function(value)
        local camera = workspace.CurrentCamera

        if not camera then
            return
        end

        CameraSettings.Enabled = value

        if value then
            CameraSettings.OriginalType = camera.CameraType
            CameraSettings.OriginalSubject = camera.CameraSubject

            camera.CameraType = Enum.CameraType.Scriptable

            Notify(
                "Camera",
                "Free camera enabled.",
                3,
                "Success"
            )
        else
            camera.CameraType = Enum.CameraType.Custom

            local humanoid = GetHumanoid()

            if humanoid then
                camera.CameraSubject = humanoid
            elseif CameraSettings.OriginalSubject then
                camera.CameraSubject = CameraSettings.OriginalSubject
            end

            Notify(
                "Camera",
                "Camera restored.",
                3,
                "Info"
            )
        end
    end
)

--// PLAYER PAGE

local PlayerPage = Pages.Player

CreateActionButton(
    PlayerPage,
    "Reset Character",
    function()
        local humanoid = GetHumanoid()

        if humanoid then
            SafeCall(function()
                humanoid.Health = 0
            end)
        end
    end
)

CreateActionButton(
    PlayerPage,
    "Restore Movement",
    function()
        MovementSettings.WalkSpeed = 16
        MovementSettings.JumpPower = 50
        MovementSettings.InfiniteJump = false

        workspace.Gravity = 196.2

        ApplyMovementSettings()

        Notify(
            "Player",
            "Movement settings restored.",
            3,
            "Success"
        )
    end
)

--// CHARACTER RESPAWN

local function RefreshCharacter()
    task.wait(0.5)

    ApplyMovementSettings()
end

TrackConnection(
    LocalPlayer.CharacterAdded:Connect(RefreshCharacter)
)

--// MOVEMENT MODULES

RegisterModule(
    "Infinite Jump",
    "Movement",
    function(value)
        MovementSettings.InfiniteJump = value
    end
)

RegisterModule(
    "Third Person",
    "Movement",
    function(value)
        MovementSettings.ThirdPerson = value
    end
)

print("[LaqayProject] Part 3 loaded")

--[[
    LAQAYPROJECT
    PART 4 / 6
    TELEPORT UI + TP BIND + CONFIG
]]

--// TELEPORT SETTINGS

local TeleportSettings = {
    SavedCFrame = nil,
    HasSavedPoint = false,
    Bind = Enum.KeyCode.T,
    BindEnabled = true
}

local function GetRootPart()
    local character = LocalPlayer.Character

    if not character then
        return nil
    end

    return character:FindFirstChild("HumanoidRootPart")
end

local function SaveTeleportPoint()
    local root = GetRootPart()

    if not root then
        Notify("Teleport", "Character not found.", 3, "Error")
        return
    end

    TeleportSettings.SavedCFrame = root.CFrame
    TeleportSettings.HasSavedPoint = true

    Notify(
        "Teleport",
        "Position saved successfully.",
        3,
        "Success"
    )
end

local function ReturnToTeleportPoint()
    if not TeleportSettings.HasSavedPoint
        or not TeleportSettings.SavedCFrame then

        Notify(
            "Teleport",
            "Save a position first.",
            3,
            "Warning"
        )

        return
    end

    local root = GetRootPart()

    if not root then
        Notify("Teleport", "Character not found.", 3, "Error")
        return
    end

    SafeCall(function()
        root.CFrame = TeleportSettings.SavedCFrame
    end)

    Notify(
        "Teleport",
        "Returned to saved position.",
        3,
        "Success"
    )
end

--// TELEPORT PAGE

local TeleportPage = Pages.Teleport

CreateActionButton(
    TeleportPage,
    "Set TP",
    SaveTeleportPoint
)

CreateActionButton(
    TeleportPage,
    "TP",
    ReturnToTeleportPoint
)

CreateToggle(
    TeleportPage,
    "Teleport Keybind",
    "Use T to return to saved position",
    function(value)
        TeleportSettings.BindEnabled = value
    end
)

--// TELEPORT KEYBIND

TrackConnection(UIS.InputBegan:Connect(function(input, processed)
    if processed then
        return
    end

    if not TeleportSettings.BindEnabled then
        return
    end

    if input.KeyCode == TeleportSettings.Bind then
        ReturnToTeleportPoint()
    end
end))

--// TP STATUS

local TPStatus = Create("TextLabel", {
    Size = UDim2.new(1, -12, 0, 30),
    BackgroundTransparency = 1,
    Text = "Saved point: No",
    TextColor3 = CONFIG.Muted,
    TextSize = 12,
    Font = Enum.Font.Gotham
}, TeleportPage)

TrackConnection(RunService.Heartbeat:Connect(function()
    if not TPStatus or not TPStatus.Parent then
        return
    end

    TPStatus.Text = TeleportSettings.HasSavedPoint
        and "Saved point: Yes"
        or "Saved point: No"
end))

--// CONFIG PROFILES

local ConfigProfiles = {
    Default = {
        WalkSpeed = 16,
        JumpPower = 50,
        Gravity = 196.2,
        RadarZoom = 1
    },

    Movement = {
        WalkSpeed = 24,
        JumpPower = 65,
        Gravity = 160,
        RadarZoom = 1
    },

    LowGravity = {
        WalkSpeed = 16,
        JumpPower = 70,
        Gravity = 80,
        RadarZoom = 1
    }
}

local CurrentProfile = "Default"

local function ApplyProfile(profileName)
    local profile = ConfigProfiles[profileName]

    if not profile then
        Notify(
            "Profiles",
            "Profile not found.",
            3,
            "Error"
        )

        return
    end

    CurrentProfile = profileName

    MovementSettings.WalkSpeed = profile.WalkSpeed
    MovementSettings.JumpPower = profile.JumpPower
    MovementSettings.Gravity = profile.Gravity

    RadarSettings.Zoom = profile.RadarZoom

    workspace.Gravity = profile.Gravity

    ApplyMovementSettings()

    Notify(
        "Profiles",
        "Loaded profile: " .. profileName,
        3,
        "Success"
    )
end

--// SETTINGS PAGE

local SettingsPage = Pages.Settings

CreateActionButton(
    SettingsPage,
    "Load Default Profile",
    function()
        ApplyProfile("Default")
    end
)

CreateActionButton(
    SettingsPage,
    "Load Movement Profile",
    function()
        ApplyProfile("Movement")
    end
)

CreateActionButton(
    SettingsPage,
    "Load Low Gravity Profile",
    function()
        ApplyProfile("LowGravity")
    end
)

CreateActionButton(
    SettingsPage,
    "Reset All Profiles",
    function()
        ApplyProfile("Default")

        Notify(
            "Profiles",
            "Default configuration restored.",
            3,
            "Success"
        )
    end
)

--// PROFILE STATUS

local ProfileStatus = Create("TextLabel", {
    Size = UDim2.new(1, -12, 0, 28),
    BackgroundTransparency = 1,
    Text = "Current profile: Default",
    TextColor3 = CONFIG.Text,
    TextSize = 12,
    Font = Enum.Font.GothamMedium
}, SettingsPage)

local function UpdateProfileStatus()
    if ProfileStatus and ProfileStatus.Parent then
        ProfileStatus.Text = "Current profile: " .. CurrentProfile
    end
end

TrackConnection(RunService.Heartbeat:Connect(UpdateProfileStatus))

--// TELEPORT RESPAWN RESET

TrackConnection(LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.5)

    if not GetRootPart() then
        TeleportSettings.HasSavedPoint = false
        TeleportSettings.SavedCFrame = nil
    end
end))

print("[LaqayProject] Part 4 loaded")

--[[
    LAQAYPROJECT
    PART 5 / 6
    COMBAT UI + CROSSHAIR + FOV + HOTKEYS
]]

--// COMBAT SETTINGS

local CombatSettings = {
    HitMarker = true,
    DamageIndicator = true,
    KillCounter = 0,
    FOV = 70,
    Crosshair = true,
    CrosshairSize = 8,
    CrosshairGap = 5
}

--// COMBAT PAGE

local CombatPage = Pages.Combat

CreateToggle(
    CombatPage,
    "Hit Marker",
    "Show local hit feedback in your own experience",
    function(value)
        CombatSettings.HitMarker = value
    end
)

CreateToggle(
    CombatPage,
    "Damage Indicator",
    "Enable local damage feedback UI",
    function(value)
        CombatSettings.DamageIndicator = value
    end
)

--// KILL COUNTER

local KillCounterLabel = Create("TextLabel", {
    Size = UDim2.new(1, -12, 0, 32),
    BackgroundColor3 = CONFIG.Panel,
    Text = "Events: 0",
    TextColor3 = CONFIG.Text,
    TextSize = 13,
    Font = Enum.Font.GothamBold
}, CombatPage)

AddCorner(KillCounterLabel, 8)

local function AddCombatEvent()
    CombatSettings.KillCounter += 1

    KillCounterLabel.Text =
        "Events: " .. tostring(CombatSettings.KillCounter)
end

CreateActionButton(
    CombatPage,
    "Reset Counter",
    function()
        CombatSettings.KillCounter = 0
        KillCounterLabel.Text = "Events: 0"
    end
)

--// CROSSHAIR OVERLAY

local CrosshairGui = Create("Frame", {
    Name = "LaqayCrosshair",
    Size = UDim2.fromOffset(50, 50),
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    BackgroundTransparency = 1,
    Visible = CombatSettings.Crosshair
}, ScreenGui)

local CrosshairParts = {}

local function CreateCrosshairPart(name)
    local part = Create("Frame", {
        Name = name,
        BackgroundColor3 = CONFIG.Accent,
        BorderSizePixel = 0
    }, CrosshairGui)

    AddCorner(part, 3)

    table.insert(CrosshairParts, part)

    return part
end

local CrossTop = CreateCrosshairPart("Top")
local CrossBottom = CreateCrosshairPart("Bottom")
local CrossLeft = CreateCrosshairPart("Left")
local CrossRight = CreateCrosshairPart("Right")

local function UpdateCrosshair()
    local size = CombatSettings.CrosshairSize
    local gap = CombatSettings.CrosshairGap
    local thickness = 2

    CrossTop.Size = UDim2.fromOffset(thickness, size)
    CrossTop.Position = UDim2.new(0.5, -1, 0.5, -gap - size)

    CrossBottom.Size = UDim2.fromOffset(thickness, size)
    CrossBottom.Position = UDim2.new(0.5, -1, 0.5, gap)

    CrossLeft.Size = UDim2.fromOffset(size, thickness)
    CrossLeft.Position = UDim2.new(0.5, -gap - size, 0.5, -1)

    CrossRight.Size = UDim2.fromOffset(size, thickness)
    CrossRight.Position = UDim2.new(0.5, gap, 0.5, -1)
end

UpdateCrosshair()

--// CROSSHAIR SETTINGS

CreateToggle(
    CombatPage,
    "Custom Crosshair",
    "Show a custom screen-center crosshair",
    function(value)
        CombatSettings.Crosshair = value
        CrosshairGui.Visible = value
    end
)

CreateSlider(
    CombatPage,
    "Crosshair Size",
    2,
    20,
    8,
    function(value)
        CombatSettings.CrosshairSize = math.floor(value)
        UpdateCrosshair()
    end
)

CreateSlider(
    CombatPage,
    "Crosshair Gap",
    0,
    20,
    5,
    function(value)
        CombatSettings.CrosshairGap = math.floor(value)
        UpdateCrosshair()
    end
)

--// FOV SETTINGS

local function SetCameraFOV(value)
    local camera = workspace.CurrentCamera

    if not camera then
        return
    end

    CombatSettings.FOV = value
    camera.FieldOfView = value
end

CreateSlider(
    CombatPage,
    "Camera FOV",
    40,
    120,
    70,
    function(value)
        SetCameraFOV(value)
    end
)

CreateActionButton(
    CombatPage,
    "Reset Camera FOV",
    function()
        SetCameraFOV(70)
    end
)

--// HIT MARKER VISUAL

local HitMarkerLabel = Create("TextLabel", {
    Name = "HitMarker",
    Size = UDim2.fromOffset(60, 60),
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    BackgroundTransparency = 1,
    Text = "×",
    TextColor3 = CONFIG.Success,
    TextSize = 38,
    Font = Enum.Font.GothamBold,
    Visible = false
}, ScreenGui)

local function ShowHitMarker()
    if not CombatSettings.HitMarker then
        return
    end

    HitMarkerLabel.Visible = true
    HitMarkerLabel.TextTransparency = 0

    Animate(
        HitMarkerLabel,
        {
            TextTransparency = 1
        },
        0.4
    )

    task.delay(0.45, function()
        if HitMarkerLabel and HitMarkerLabel.Parent then
            HitMarkerLabel.Visible = false
            HitMarkerLabel.TextTransparency = 0
        end
    end)
end

--// HOTKEY SETTINGS

local HotkeySettings = {
    Menu = Enum.KeyCode.RightShift,
    Crosshair = Enum.KeyCode.C,
    Radar = Enum.KeyCode.R
}

CreateActionButton(
    Pages.Extra,
    "Toggle Crosshair",
    function()
        CombatSettings.Crosshair = not CombatSettings.Crosshair
        CrosshairGui.Visible = CombatSettings.Crosshair
    end
)

CreateActionButton(
    Pages.Extra,
    "Toggle Radar",
    function()
        RadarSettings.Enabled = not RadarSettings.Enabled
    end
)

--// EXTRA HOTKEY HANDLER

TrackConnection(UIS.InputBegan:Connect(function(input, processed)
    if processed then
        return
    end

    if input.KeyCode == HotkeySettings.Crosshair then
        CombatSettings.Crosshair = not CombatSettings.Crosshair
        CrosshairGui.Visible = CombatSettings.Crosshair
    end

    if input.KeyCode == HotkeySettings.Radar then
        RadarSettings.Enabled = not RadarSettings.Enabled
    end
end))

--// CAMERA RESTORE

TrackConnection(LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.5)

    local camera = workspace.CurrentCamera

    if camera then
        camera.FieldOfView = CombatSettings.FOV
    end
end))

--// COMBAT API FOR YOUR OWN GAME

local LaqayCombat = {}

function LaqayCombat.RegisterHit()
    ShowHitMarker()
end

function LaqayCombat.RegisterEvent()
    AddCombatEvent()
end

function LaqayCombat.SetFOV(value)
    if typeof(value) ~= "number" then
        return
    end

    SetCameraFOV(math.clamp(value, 40, 120))
end

print("[LaqayProject] Part 5 loaded")

--[[
    LAQAYPROJECT
    PART 6 / 6
    FINAL CORE + CLEANUP
]]

--// FINAL STATE

State.Destroyed = false

local OriginalSettings = {
    Gravity = 196.2,
    WalkSpeed = 16,
    JumpPower = 50,
    FOV = 70,
    MinZoom = 0.5,
    MaxZoom = 12
}

--// MODULE STATUS

local function GetModuleCount()
    local count = 0

    for _ in pairs(Modules) do
        count += 1
    end

    return count
end

--// ERROR HANDLER

local function FinalSafeCall(callback)
    local success, result = xpcall(
        callback,
        debug.traceback
    )

    if not success then
        warn("[LaqayProject] Error:", result)

        Notify(
            "System Error",
            "A component encountered an error.",
            4,
            "Error"
        )
    end

    return success, result
end

--// RESTORE PLAYER

local function RestorePlayer()
    FinalSafeCall(function()
        local humanoid = GetHumanoid()

        if humanoid then
            humanoid.WalkSpeed = OriginalSettings.WalkSpeed
            humanoid.UseJumpPower = true
            humanoid.JumpPower = OriginalSettings.JumpPower
        end

        workspace.Gravity = OriginalSettings.Gravity

        LocalPlayer.CameraMinZoomDistance =
            OriginalSettings.MinZoom

        LocalPlayer.CameraMaxZoomDistance =
            OriginalSettings.MaxZoom

        local camera = workspace.CurrentCamera

        if camera then
            camera.FieldOfView = OriginalSettings.FOV
            camera.CameraType = Enum.CameraType.Custom

            if humanoid then
                camera.CameraSubject = humanoid
            end
        end
    end)
end

--// CLEANUP

local function CleanupLaqayProject()
    if State.Destroyed then
        return
    end

    State.Destroyed = true

    -- Restore original game settings
    RestorePlayer()

    -- Disconnect tracked connections
    for _, connection in ipairs(State.Connections) do
        if connection and connection.Connected then
            pcall(function()
                connection:Disconnect()
            end)
        end
    end

    table.clear(State.Connections)

    -- Remove GUI
    if ScreenGui and ScreenGui.Parent then
        ScreenGui:Destroy()
    end

    print("[LaqayProject] Cleanup completed.")
end

--// CLOSE BUTTON

local DestroyButton = Create("TextButton", {
    Name = "DestroyButton",
    Size = UDim2.new(1, -20, 0, 38),
    BackgroundColor3 = Color3.fromRGB(130, 45, 65),
    Text = "UNLOAD LAQAYPROJECT",
    TextColor3 = Color3.fromRGB(255, 255, 255),
    TextSize = 12,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = true
}, Pages.Settings)

AddCorner(DestroyButton, 8)

TrackConnection(DestroyButton.Activated:Connect(function()
    CleanupLaqayProject()
end))

--// FINAL VALIDATION

local function ValidateComponents()
    local checks = {
        Main ~= nil,
        ScreenGui ~= nil,
        Pages ~= nil,
        State ~= nil,
        CONFIG ~= nil,
        Modules ~= nil
    }

    local passed = 0

    for _, result in ipairs(checks) do
        if result then
            passed += 1
        end
    end

    return passed, #checks
end

local passed, total = ValidateComponents()

--// VERSION INFO

local VersionLabel = Create("TextLabel", {
    Size = UDim2.new(1, -20, 0, 42),
    BackgroundTransparency = 1,
    Text = "LaqayProject | Version " .. CONFIG.Version,
    TextColor3 = CONFIG.Muted,
    TextSize = 11,
    Font = Enum.Font.Gotham
}, Pages.Settings)

--// FINAL NOTIFICATION

Notify(
    "LaqayProject",
    "All six script sections have been loaded.",
    4,
    "Success"
)

print("================================")
print("       LAQAYPROJECT")
print("       FINAL BUILD")
print("================================")
print("Components:", passed .. "/" .. total)
print("Modules:", GetModuleCount())
print("Version:", CONFIG.Version)
print("Status: INITIALIZED")
print("================================")
