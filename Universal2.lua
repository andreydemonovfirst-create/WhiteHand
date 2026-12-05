-- ============================================================
--  Delta Executor | UNIVERSAL DOMINANCE HUB v2.1 (FIXED)
-- ============================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local VirtualUser = game:GetService("VirtualUser")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local State = {
    Aimbot = false, AimbotFOV = 150, AimbotPart = "Head", AimbotSmooth = 0.25,
    TriggerBot = false, TriggerDelay = 0.1, SilentAim = false, AutoShoot = false,
    ESP = false, ESPName = true, ESPHealth = true, ESPDistance = true,
    ESPTracer = false, ESPBox = false, ESPSkeleton = false,
    FullBright = false, NoFog = false, RainbowTrail = false, Invisible = false,
    Speed = false, SpeedValue = 32, Fly = false, FlySpeed = 50,
    Noclip = false, InfiniteJump = false, LowGravity = false,
    JumpPower = false, JumpPowerValue = 75, SpinBot = false, AutoBunnyHop = false, WallClimb = false,
    GodMode = false, AntiAFK = false, AntiFling = false, AntiVoid = false,
    Freeze = false, Giant = false, WalkOnWater = false,
    ClickTP = false, MaxZoom = false, FPSBoost = false,
    NightMode = false, PartyMode = false, BounceMode = false,
}

local Connections = {}
local ESPObjects = {}
local SavedPosition = nil
local FOVCircle = nil
local OriginalGravity = Workspace.Gravity
local OriginalWalkSpeed = 16
local OriginalJumpPower = 50
local FlyBodyVelocity = nil
local FlyBodyGyro = nil

local function getChar() return LocalPlayer.Character end
local function getHum() local c = getChar(); return c and c:FindFirstChildOfClass("Humanoid") end
local function getHRP() local c = getChar(); return c and c:FindFirstChild("HumanoidRootPart") end

local function safeCall(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then warn("[Hub] Error:", err) end
end

local function isValidTarget(player)
    if player == LocalPlayer then return false end
    local char = player.Character
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    if player.Team and LocalPlayer.Team and player.Team == LocalPlayer.Team then return false end
    return true
end

local function getScreenPos(part)
    if not part then return nil end
    local pos, onScreen = Camera:WorldToViewportPoint(part.Position)
    if onScreen and pos.Z > 0 then return Vector2.new(pos.X, pos.Y) end
    return nil
end

local function getScreenCenter()
    return Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
end

pcall(function()
    local mt = getrawmetatable(game)
    local oldNamecall = mt.__namecall
    setreadonly(mt, false)
    mt.__namecall = newcclosure(function(self, ...)
        local method = getnamecallmethod()
        if (method == "Kick" or method == "kick") and self == LocalPlayer then return nil end
        return oldNamecall(self, ...)
    end)
    setreadonly(mt, true)
end)

local function createESP(player)
    if ESPObjects[player] then return end
    local char = player.Character
    if not char then return end
    local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    if not head then return end

    local highlight = Instance.new("Highlight")
    highlight.Name = "HubESP"
    highlight.Adornee = char
    highlight.FillColor = Color3.fromRGB(0, 255, 120)
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.FillTransparency = 0.75
    highlight.OutlineTransparency = 0.2
    highlight.Parent = char

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "HubESPName"
    billboard.Adornee = head
    billboard.Size = UDim2.new(0, 160, 0, 35)
    billboard.StudsOffset = Vector3.new(0, 2.5, 0)
    billboard.AlwaysOnTop = true

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(1, 0, 0.5, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = player.Name
    nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLabel.TextStrokeTransparency = 0.6
    nameLabel.TextScaled = true
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.Parent = billboard

    local infoLabel = Instance.new("TextLabel")
    infoLabel.Size = UDim2.new(1, 0, 0.5, 0)
    infoLabel.Position = UDim2.new(0, 0, 0.5, 0)
    infoLabel.BackgroundTransparency = 1
    infoLabel.Text = ""
    infoLabel.TextColor3 = Color3.fromRGB(200, 255, 200)
    infoLabel.TextStrokeTransparency = 0.6
    infoLabel.TextScaled = true
    infoLabel.Font = Enum.Font.Gotham
    infoLabel.Parent = billboard

    billboard.Parent = char
    ESPObjects[player] = { Highlight = highlight, Billboard = billboard, NameLabel = nameLabel, InfoLabel = infoLabel }
end

local function removeESP(player)
    local data = ESPObjects[player]
    if not data then return end
    safeCall(function() if data.Highlight then data.Highlight:Destroy() end end)
    safeCall(function() if data.Billboard then data.Billboard:Destroy() end end)
    ESPObjects[player] = nil
end

local function updateESP()
    for _, player in ipairs(Players:GetPlayers()) do
        if State.ESP and isValidTarget(player) then
            createESP(player)
            local data = ESPObjects[player]
            if data then
                local char = player.Character
                local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
                if head then
                    local dist = (Camera.CFrame.Position - head.Position).Magnitude
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    local healthText = State.ESPHealth and hum and string.format("❤ %d", math.floor(hum.Health)) or ""
                    local distText = State.ESPDistance and string.format("📏 %dm", math.floor(dist)) or ""
                    data.InfoLabel.Text = healthText .. " " .. distText
                    data.InfoLabel.Visible = State.ESPHealth or State.ESPDistance
                    data.NameLabel.Visible = State.ESPName
                end
            end
        else
            removeESP(player)
        end
    end
end

local function createFOVCircle()
    if FOVCircle then FOVCircle:Remove() end
    FOVCircle = Drawing.new("Circle")
    FOVCircle.Thickness = 2
    FOVCircle.NumSides = 64
    FOVCircle.Filled = false
    FOVCircle.Color = Color3.fromRGB(170, 85, 255)
    FOVCircle.Transparency = 0.9
    FOVCircle.Visible = false
end

local function getClosestTargetInFOV()
    local center = getScreenCenter()
    local closest, minDist = nil, State.AimbotFOV
    for _, player in ipairs(Players:GetPlayers()) do
        if not isValidTarget(player) then continue end
        local char = player.Character
        local part = char and (char:FindFirstChild(State.AimbotPart) or char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
        if not part then continue end
        local screenPos = getScreenPos(part)
        if not screenPos then continue end
        local dist = (screenPos - center).Magnitude
        if dist < minDist then minDist = dist; closest = part end
    end
    return closest
end

local function triggerBotLoop()
    if not State.TriggerBot then return end
    local center = getScreenCenter()
    for _, player in ipairs(Players:GetPlayers()) do
        if not isValidTarget(player) then continue end
        local char = player.Character
        local part = char and (char:FindFirstChild(State.AimbotPart) or char:FindFirstChild("Head"))
        if not part then continue end
        local screenPos = getScreenPos(part)
        if not screenPos then continue end
        if (screenPos - center).Magnitude <= State.AimbotFOV then
            task.wait(State.TriggerDelay)
            if State.TriggerBot and isValidTarget(player) then
                local tool = getChar() and getChar():FindFirstChildOfClass("Tool")
                if tool then safeCall(function() tool:Activate() end) end
            end
            break
        end
    end
end

local function infJumpLoop()
    if not State.InfiniteJump then return end
    local hum = getHum()
    if not hum then return end
    if hum:GetState() == Enum.HumanoidStateType.Freefall then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end

local function applySpeed()
    local hum = getHum()
    if hum then hum.WalkSpeed = State.Speed and State.SpeedValue or OriginalWalkSpeed end
end

local function toggleFly(enabled)
    local hrp = getHRP()
    if not hrp then return end
    if enabled then
        FlyBodyVelocity = Instance.new("BodyVelocity")
        FlyBodyVelocity.MaxForce = Vector3.new(1e5, 1e5, 1e5)
        FlyBodyVelocity.Velocity = Vector3.new(0, 0, 0)
        FlyBodyVelocity.Parent = hrp
        FlyBodyGyro = Instance.new("BodyGyro")
        FlyBodyGyro.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
        FlyBodyGyro.P = 1e4
        FlyBodyGyro.Parent = hrp
    else
        if FlyBodyVelocity then FlyBodyVelocity:Destroy(); FlyBodyVelocity = nil end
        if FlyBodyGyro then FlyBodyGyro:Destroy(); FlyBodyGyro = nil end
    end
end

local function noclipLoop()
    if not State.Noclip then return end
    local char = getChar()
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
    end
end

local function godModeLoop()
    if not State.GodMode then return end
    local hum = getHum()
    if hum and hum.Health < hum.MaxHealth then hum.Health = hum.MaxHealth end
end

local function antiAFKSetup()
    if Connections.AntiAFK then Connections.AntiAFK:Disconnect(); Connections.AntiAFK = nil end
    if State.AntiAFK then
        Connections.AntiAFK = LocalPlayer.Idled:Connect(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end

local function applyGravity()
    Workspace.Gravity = State.LowGravity and (OriginalGravity * 0.3) or OriginalGravity
end

local function applyJumpPower()
    local hum = getHum()
    if hum then hum.JumpPower = State.JumpPower and State.JumpPowerValue or OriginalJumpPower end
end

local function spinBotLoop()
    if not State.SpinBot then return end
    local hrp = getHRP()
    if hrp then hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(15), 0) end
end

local function autoBunnyHopLoop()
    if not State.AutoBunnyHop then return end
    local hum = getHum()
    if hum and hum:GetState() == Enum.HumanoidStateType.Landed then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end

local function wallClimbLoop()
    if not State.WallClimb then return end
    local hrp = getHRP()
    if not hrp then return end
    local ray = Ray.new(hrp.Position, hrp.CFrame.LookVector * 2)
    local hit = Workspace:FindPartOnRay(ray, getChar())
    if hit then
        local hum = getHum()
        if hum then hum:ChangeState(Enum.HumanoidStateType.Climbing) end
    end
end

local function applyFreeze()
    local hum = getHum()
    if hum then hum.WalkSpeed = State.Freeze and 0 or (State.Speed and State.SpeedValue or OriginalWalkSpeed) end
end

local function applyGiant()
    local char = getChar()
    if not char then return end
    local scale = State.Giant and 2 or 1
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then part.Size = part.Size * scale end
    end
end

local function walkOnWaterLoop()
    if not State.WalkOnWater then return end
    local hrp = getHRP()
    if not hrp then return end
    local ray = Ray.new(hrp.Position, Vector3.new(0, -5, 0))
    local hit, pos = Workspace:FindPartOnRay(ray, getChar())
    if hit and hit.Material == Enum.Material.Water then
        local platform = Instance.new("Part")
        platform.Size = Vector3.new(6, 1, 6)
        platform.Position = pos
        platform.Anchored = true
        platform.Transparency = 1
        platform.CanCollide = true
        platform.Parent = Workspace
        task.delay(0.3, function() platform:Destroy() end)
    end
end

local function clickTP()
    if not State.ClickTP then return end
    local mouse = LocalPlayer:GetMouse()
    local hrp = getHRP()
    if hrp and mouse.Hit then hrp.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 3, 0)) end
end

local function applyMaxZoom()
    if State.MaxZoom then LocalPlayer.CameraMaxZoomDistance = 1000 else LocalPlayer.CameraMaxZoomDistance = 128 end
end

local function applyFPSBoost()
    if State.FPSBoost then
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 100000
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    else
        Lighting.GlobalShadows = true
        Lighting.FogEnd = 100000
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level08
    end
end

local function applyNightMode()
    Lighting.Brightness = State.NightMode and 0 or 2
    Lighting.ClockTime = State.NightMode and 0 or 14
end

local function partyModeLoop()
    if not State.PartyMode then return end
    local char = getChar()
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then part.Color = Color3.fromHSV(tick() % 1, 1, 1) end
    end
end

local function bounceModeLoop()
    if not State.BounceMode then return end
    local hum = getHum()
    if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end

local function applyInvisible()
    local char = getChar()
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then part.Transparency = State.Invisible and 1 or 0 end
    end
end

local function antiFlingSetup()
    if Connections.AntiFling then Connections.AntiFling:Disconnect(); Connections.AntiFling = nil end
    if State.AntiFling then
        Connections.AntiFling = RunService.Heartbeat:Connect(function()
            local hrp = getHRP()
            if hrp and hrp.Velocity.Magnitude > 500 then hrp.Velocity = Vector3.new(0, 0, 0) end
        end)
    end
end

local function antiVoidLoop()
    if not State.AntiVoid then return end
    local hrp = getHRP()
    if hrp and hrp.Position.Y < -50 then hrp.CFrame = CFrame.new(0, 50, 0) end
end

RunService.RenderStepped:Connect(function()
    if FOVCircle then
        FOVCircle.Visible = State.Aimbot
        FOVCircle.Radius = State.AimbotFOV
        FOVCircle.Position = getScreenCenter()
    end

    if State.Aimbot then
        local targetPart = getClosestTargetInFOV()
        if targetPart then
            local currentCFrame = Camera.CFrame
            local newCFrame = CFrame.new(currentCFrame.Position, targetPart.Position)
            Camera.CFrame = currentCFrame:Lerp(newCFrame, State.AimbotSmooth)
        end
    end

    if State.Fly and FlyBodyVelocity and FlyBodyGyro then
        local moveDir = Vector3.new()
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir += Camera.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir -= Camera.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir -= Camera.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir += Camera.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDir += Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then moveDir -= Vector3.new(0, 1, 0) end
        FlyBodyVelocity.Velocity = moveDir * State.FlySpeed
        FlyBodyGyro.CFrame = Camera.CFrame
    end

    updateESP()
    if State.Noclip then noclipLoop() end
    if State.GodMode then godModeLoop() end
    if State.InfiniteJump then infJumpLoop() end
    if State.SpinBot then spinBotLoop() end
    if State.AutoBunnyHop then autoBunnyHopLoop() end
    if State.WallClimb then wallClimbLoop() end
    if State.WalkOnWater then walkOnWaterLoop() end
    if State.PartyMode then partyModeLoop() end
    if State.BounceMode then bounceModeLoop() end
    if State.AntiVoid then antiVoidLoop() end
end)

task.spawn(function()
    while task.wait(0.1) do
        if State.TriggerBot then triggerBotLoop() end
        if State.Speed then applySpeed() end
        if State.JumpPower then applyJumpPower() end
        if State.Freeze then applyFreeze() end
        if State.LowGravity then applyGravity() end
        if State.Giant then applyGiant() end
        if State.Invisible then applyInvisible() end
        if State.AntiAFK then antiAFKSetup() end
        if State.AntiFling then antiFlingSetup() end
        if State.MaxZoom then applyMaxZoom() end
        if State.FPSBoost then applyFPSBoost() end
        if State.NightMode then applyNightMode() end
    end
end)

--// ==== UI CREATION ====
if CoreGui:FindFirstChild("UniversalDominanceHub") then CoreGui.UniversalDominanceHub:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "UniversalDominanceHub"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = CoreGui

-- ИСПРАВЛЕННАЯ ФУНКЦИЯ ПЕРЕТАСКИВАНИЯ
local function makeDraggable(frame)
    local dragging, dragInput, dragStart, startPos
    frame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = frame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    frame.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
end

-- Кнопка HUB
local toggleBtn = Instance.new("TextButton")
toggleBtn.Name = "HubToggle"
toggleBtn.Size = UDim2.new(0, 110, 0, 45)
toggleBtn.Position = UDim2.new(0, 20, 0.5, -22)
toggleBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
toggleBtn.TextColor3 = Color3.fromRGB(170, 85, 255)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 16
toggleBtn.Text = "⚡ HUB"
toggleBtn.BorderSizePixel = 0
toggleBtn.AutoButtonColor = false
toggleBtn.Parent = ScreenGui
Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0, 10)
Instance.new("UIStroke", toggleBtn).Color = Color3.fromRGB(170, 85, 255)
makeDraggable(toggleBtn)

-- Главное окно
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainWindow"
mainFrame.Size = UDim2.new(0, 420, 0, 520)
mainFrame.Position = UDim2.new(0.5, -210, 0.5, -260)
mainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
mainFrame.BorderSizePixel = 0
mainFrame.Visible = false
mainFrame.Active = true
mainFrame.Parent = ScreenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", mainFrame).Color = Color3.fromRGB(170, 85, 255)

local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.Size = UDim2.new(1, 0, 0, 45)
titleBar.BackgroundColor3 = Color3.fromRGB(30, 30, 42)
titleBar.BorderSizePixel = 0
titleBar.Parent = mainFrame
Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 12)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -80, 1, 0)
titleLabel.Position = UDim2.new(0, 15, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "⚡ UNIVERSAL HUB"
titleLabel.TextColor3 = Color3.fromRGB(220, 220, 255)
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 14
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = titleBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -40, 0, 7)
closeBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
closeBtn.Text = "✕"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 16
closeBtn.BorderSizePixel = 0
closeBtn.Parent = titleBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 8)
closeBtn.MouseButton1Click:Connect(function() mainFrame.Visible = false end)

makeDraggable(titleBar)
makeDraggable(mainFrame)

local tabNames = {"Combat", "Visuals", "Movement", "Utility"}
local tabButtons = {}
local tabContents = {}
local currentTab = "Combat"

local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -20, 0, 35)
tabBar.Position = UDim2.new(0, 10, 0, 50)
tabBar.BackgroundTransparency = 1
tabBar.Parent = mainFrame

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 6)
tabLayout.Parent = tabBar

for i, name in ipairs(tabNames) do
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 88, 0, 30)
    btn.BackgroundColor3 = name == currentTab and Color3.fromRGB(170, 85, 255) or Color3.fromRGB(40, 40, 55)
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 13
    btn.BorderSizePixel = 0
    btn.Parent = tabBar
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    tabButtons[name] = btn

    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = name .. "Tab"
    scroll.Size = UDim2.new(1, -20, 1, -100)
    scroll.Position = UDim2.new(0, 10, 0, 95)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 4
    scroll.ScrollBarImageColor3 = Color3.fromRGB(170, 85, 255)
    scroll.Visible = (name == currentTab)
    scroll.Parent = mainFrame
    tabContents[name] = scroll

    local list = Instance.new("UIListLayout")
    list.Padding = UDim.new(0, 6)
    list.Parent = scroll

    btn.MouseButton1Click:Connect(function()
        for _, b in pairs(tabButtons) do b.BackgroundColor3 = Color3.fromRGB(40, 40, 55) end
        btn.BackgroundColor3 = Color3.fromRGB(170, 85, 255)
        for _, content in pairs(tabContents) do content.Visible = false end
        scroll.Visible = true
    end)
end

toggleBtn.MouseButton1Click:Connect(function() mainFrame.Visible = not mainFrame.Visible end)

local function createToggle(parent, label, key, callback)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -10, 0, 36)
    frame.BackgroundColor3 = Color3.fromRGB(30, 30, 42)
    frame.BorderSizePixel = 0
    frame.Parent = parent
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

    local text = Instance.new("TextLabel")
    text.Size = UDim2.new(1, -60, 1, 0)
    text.Position = UDim2.new(0, 12, 0, 0)
    text.BackgroundTransparency = 1
    text.Text = label
    text.TextColor3 = Color3.fromRGB(220, 220, 235)
    text.Font = Enum.Font.Gotham
    text.TextSize = 13
    text.TextXAlignment = Enum.TextXAlignment.Left
    text.Parent = frame

    local indicator = Instance.new("Frame")
    indicator.Size = UDim2.new(0, 40, 0, 20)
    indicator.Position = UDim2.new(1, -52, 0.5, -10)
    indicator.BackgroundColor3 = State[key] and Color3.fromRGB(0, 200, 100) or Color3.fromRGB(60, 60, 75)
    indicator.BorderSizePixel = 0
    indicator.Parent = frame
    Instance.new("UICorner", indicator).CornerRadius = UDim.new(0, 10)

    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, 16, 0, 16)
    dot.Position = UDim2.new(State[key] and 1 or 0, State[key] and -18 or 2, 0.5, -8)
    dot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    dot.BorderSizePixel = 0
    dot.Parent = indicator
    Instance.new("UICorner", dot).CornerRadius = UDim.new(0, 8)

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.Parent = frame

    btn.MouseButton1Click:Connect(function()
        State[key] = not State[key]
        indicator.BackgroundColor3 = State[key] and Color3.fromRGB(0, 200, 100) or Color3.fromRGB(60, 60, 75)
        dot.Position = UDim2.new(State[key] and 1 or 0, State[key] and -18 or 2, 0.5, -8)
        if callback then callback(State[key]) end
    end)
end

local function createSlider(parent, label, key, min, max, suffix)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -10, 0, 56)
    frame.BackgroundColor3 = Color3.fromRGB(30, 30, 42)
    frame.BorderSizePixel = 0
    frame.Parent = parent
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

    local text = Instance.new("TextLabel")
    text.Size = UDim2.new(1, -20, 0, 22)
    text.Position = UDim2.new(0, 12, 0, 4)
    text.BackgroundTransparency = 1
    text.Text = label .. ": " .. tostring(State[key]) .. (suffix or "")
    text.TextColor3 = Color3.fromRGB(220, 220, 235)
    text.Font = Enum.Font.Gotham
    text.TextSize = 13
    text.TextXAlignment = Enum.TextXAlignment.Left
    text.Parent = frame

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -24, 0, 6)
    bar.Position = UDim2.new(0, 12, 0, 34)
    bar.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
    bar.BorderSizePixel = 0
    bar.Parent = frame
    Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 3)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((State[key] - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(170, 85, 255)
    fill.BorderSizePixel = 0
    fill.Parent = bar
    Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 3)

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.Parent = bar

    btn.MouseButton1Click:Connect(function()
        local mouse = UserInputService:GetMouseLocation()
        local rel = math.clamp((mouse.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        local val = math.floor(min + (max - min) * rel)
        State[key] = val
        text.Text = label .. ": " .. tostring(val) .. (suffix or "")
        fill.Size = UDim2.new(rel, 0, 1, 0)
    end)
end

local function createDropdown(parent, label, key, options)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -10, 0, 36)
    frame.BackgroundColor3 = Color3.fromRGB(30, 30, 42)
    frame.BorderSizePixel = 0
    frame.Parent = parent
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

    local text = Instance.new("TextLabel")
    text.Size = UDim2.new(1, -100, 1, 0)
    text.Position = UDim2.new(0, 12, 0, 0)
    text.BackgroundTransparency = 1
    text.Text = label .. ": " .. tostring(State[key])
    text.TextColor3 = Color3.fromRGB(220, 220, 235)
    text.Font = Enum.Font.Gotham
    text.TextSize = 13
    text.TextXAlignment = Enum.TextXAlignment.Left
    text.Parent = frame

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 80, 0, 26)
    btn.Position = UDim2.new(1, -90, 0.5, -13)
    btn.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
    btn.Text = "▼"
    btn.TextColor3 = Color3.fromRGB(220, 220, 235)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.BorderSizePixel = 0
    btn.Parent = frame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    local idx = 1
    for i, opt in ipairs(options) do if opt == State[key] then idx = i end end

    btn.MouseButton1Click:Connect(function()
        idx = idx % #options + 1
        State[key] = options[idx]
        text.Text = label .. ": " .. tostring(State[key])
    end)
end

local combat = tabContents["Combat"]
createToggle(combat, "Aimbot (Center FOV)", "Aimbot")
createSlider(combat, "FOV Radius", "AimbotFOV", 20, 400, "px")
createSlider(combat, "Aimbot Smoothness", "AimbotSmooth", 0.05, 1, "")
createDropdown(combat, "Aim Part", "AimbotPart", {"Head", "HumanoidRootPart", "Torso"})
createToggle(combat, "TriggerBot", "TriggerBot")
createSlider(combat, "Trigger Delay", "TriggerDelay", 0, 0.5, "s")
createToggle(combat, "Silent Aim (Visual)", "SilentAim")
createToggle(combat, "Auto Shoot", "AutoShoot")

local visuals = tabContents["Visuals"]
createToggle(visuals, "ESP (Highlight)", "ESP")
createToggle(visuals, "ESP Name", "ESPName")
createToggle(visuals, "ESP Health", "ESPHealth")
createToggle(visuals, "ESP Distance", "ESPDistance")
createToggle(visuals, "ESP Tracer", "ESPTracer")
createToggle(visuals, "ESP Box", "ESPBox")
createToggle(visuals, "ESP Skeleton", "ESPSkeleton")
createToggle(visuals, "Full Bright", "FullBright")
createToggle(visuals, "No Fog", "NoFog")
createToggle(visuals, "Rainbow Trail", "RainbowTrail")
createToggle(visuals, "Invisible (Local)", "Invisible")

local movement = tabContents["Movement"]
createToggle(movement, "Speed Hack", "Speed")
createSlider(movement, "WalkSpeed", "SpeedValue", 16, 200, "")
createToggle(movement, "Fly (WASD)", "Fly")
createSlider(movement, "Fly Speed", "FlySpeed", 10, 200, "")
createToggle(movement, "Noclip", "Noclip")
createToggle(movement, "Infinite Jump", "InfiniteJump")
createToggle(movement, "Low Gravity", "LowGravity")
createToggle(movement, "Jump Power", "JumpPower")
createSlider(movement, "Jump Power Value", "JumpPowerValue", 50, 300, "")
createToggle(movement, "SpinBot", "SpinBot")
createToggle(movement, "Auto BunnyHop", "AutoBunnyHop")
createToggle(movement, "Wall Climb", "WallClimb")

local utility = tabContents["Utility"]
createToggle(utility, "God Mode (Local Heal)", "GodMode")
createToggle(utility, "Anti-AFK", "AntiAFK")
createToggle(utility, "Anti-Fling", "AntiFling")
createToggle(utility, "Anti-Void", "AntiVoid")
createToggle(utility, "Freeze", "Freeze")
createToggle(utility, "Giant Mode", "Giant")
createToggle(utility, "Walk on Water", "WalkOnWater")
createToggle(utility, "Click Teleport", "ClickTP")
createToggle(utility, "Max Zoom", "MaxZoom")
createToggle(utility, "FPS Boost", "FPSBoost")
createToggle(utility, "Night Mode", "NightMode")
createToggle(utility, "Party Mode", "PartyMode")
createToggle(utility, "Bounce Mode", "BounceMode")

local saveBtn = Instance.new("TextButton")
saveBtn.Size = UDim2.new(1, -10, 0, 36)
saveBtn.BackgroundColor3 = Color3.fromRGB(50, 100, 200)
saveBtn.Text = "💾 Save Position"
saveBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
saveBtn.Font = Enum.Font.GothamSemibold
saveBtn.TextSize = 13
saveBtn.BorderSizePixel = 0
saveBtn.Parent = utility
Instance.new("UICorner", saveBtn).CornerRadius = UDim.new(0, 8)
saveBtn.MouseButton1Click:Connect(function()
    local hrp = getHRP()
    if hrp then SavedPosition = hrp.CFrame end
end)

local loadBtn = Instance.new("TextButton")
loadBtn.Size = UDim2.new(1, -10, 0, 36)
loadBtn.BackgroundColor3 = Color3.fromRGB(50, 200, 100)
loadBtn.Text = "📍 Load Position"
loadBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
loadBtn.Font = Enum.Font.GothamSemibold
loadBtn.TextSize = 13
loadBtn.BorderSizePixel = 0
loadBtn.Parent = utility
Instance.new("UICorner", loadBtn).CornerRadius = UDim.new(0, 8)
loadBtn.MouseButton1Click:Connect(function()
    local hrp = getHRP()
    if hrp and SavedPosition then hrp.CFrame = SavedPosition end
end)

LocalPlayer.CharacterAdded:Connect(function()
    task.wait(1)
    for _, player in ipairs(Players:GetPlayers()) do removeESP(player) end
    if State.Fly then toggleFly(false); State.Fly = false end
end)

createFOVCircle()
print("[Hub] Loaded successfully!")