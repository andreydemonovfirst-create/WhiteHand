-- ============================================================
--  Delta Executor | UNIVERSAL DOMINANCE HUB v2.0
--  44 functions | Draggable Button & Window | Center-Screen Aimbot
--  Auto-load | Keyless | Client-side only
-- ============================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local VirtualUser = game:GetService("VirtualUser")
local Stats = game:GetService("Stats")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

--// ==== GLOBAL STATE ====
local State = {
    -- Combat
    Aimbot = false, AimbotFOV = 150, AimbotPart = "Head", AimbotSmooth = 0.25,
    TriggerBot = false, TriggerDelay = 0.1,
    SilentAim = false, AutoShoot = false,
    -- Visuals
    ESP = false, ESPName = true, ESPHealth = true, ESPDistance = true,
    ESPTracer = false, ESPBox = false, ESPSkeleton = false,
    FullBright = false, NoFog = false, RainbowTrail = false, Invisible = false,
    -- Movement
    Speed = false, SpeedValue = 32,
    Fly = false, FlySpeed = 50,
    Noclip = false, InfiniteJump = false, LowGravity = false,
    JumpPower = false, JumpPowerValue = 75,
    SpinBot = false, AutoBunnyHop = false, WallClimb = false,
    -- Utility
    GodMode = false, AntiAFK = false, AntiFling = false, AntiVoid = false,
    Freeze = false, Giant = false, WalkOnWater = false,
    ClickTP = false, MaxZoom = false, FPSBoost = false,
    NightMode = false, PartyMode = false, BounceMode = false,
}

local Connections = {}
local ESPObjects = {}       -- [Player] = {Highlight, Billboard, Tracer, Box, Skeleton}
local SavedPosition = nil
local FOVCircle = nil
local OriginalGravity = Workspace.Gravity
local OriginalWalkSpeed = 16
local OriginalJumpPower = 50
local FlyBodyVelocity = nil
local FlyBodyGyro = nil

--// ==== UTILITY FUNCTIONS ====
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
    if onScreen and pos.Z > 0 then
        return Vector2.new(pos.X, pos.Y)
    end
    return nil
end

local function getScreenCenter()
    return Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
end

--// ==== ANTI-CHEAT / KICK PROTECTION ====
pcall(function()
    local mt = getrawmetatable(game)
    local oldNamecall = mt.__namecall
    setreadonly(mt, false)
    mt.__namecall = newcclosure(function(self, ...)
        local method = getnamecallmethod()
        if (method == "Kick" or method == "kick") and self == LocalPlayer then
            return nil -- Блокируем кик
        end
        return oldNamecall(self, ...)
    end)
    setreadonly(mt, true)
end)

--// ==== ESP SYSTEM ====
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
    ESPObjects[player] = {
        Highlight = highlight,
        Billboard = billboard,
        NameLabel = nameLabel,
        InfoLabel = infoLabel,
    }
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

--// ==== AIMBOT (CENTER SCREEN) ====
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

--// ==== TRIGGERBOT ====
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

--// ==== INFINITE JUMP ====
local function infJumpLoop()
    if not State.InfiniteJump then return end
    local hum = getHum()
    if not hum then return end
    if hum:GetState() == Enum.HumanoidStateType.Freefall then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end

--// ==== SPEED ====
local function applySpeed()
    local hum = getHum()
    if hum then hum.WalkSpeed = State.Speed and State.SpeedValue or OriginalWalkSpeed end
end

--// ==== FLY ====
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

--// ==== NOCLIP ====
local function noclipLoop()
    if not State.Noclip then return end
    local char = getChar()
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then
            part.CanCollide = false
        end
    end
end

--// ==== GOD MODE ====
local function godModeLoop()
    if not State.GodMode then return end
    local hum = getHum()
    if hum and hum.Health < hum.MaxHealth then
        hum.Health = hum.MaxHealth
    end
end

--// ==== ANTI-AFK ====
local function antiAFKSetup()
    if Connections.AntiAFK then Connections.AntiAFK:Disconnect(); Connections.AntiAFK = nil end
    if State.AntiAFK then
        Connections.AntiAFK = LocalPlayer.Idled:Connect(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end

--// ==== LOW GRAVITY ====
local function applyGravity()
    Workspace.Gravity = State.LowGravity and (OriginalGravity * 0.3) or OriginalGravity
end

--// ==== JUMP POWER ====
local function applyJumpPower()
    local hum = getHum()
    if hum then hum.JumpPower = State.JumpPower and State.JumpPowerValue or OriginalJumpPower end
end

--// ==== SPINBOT ====
local function spinBotLoop()
    if not State.SpinBot then return end
    local hrp = getHRP()
    if hrp then hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(15), 0) end
end

--// ==== AUTO BUNNY HOP ====
local function autoBunnyHopLoop()
    if not State.AutoBunnyHop then return end
    local hum = getHum()
    if hum and hum:GetState() == Enum.HumanoidStateType.Landed then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end

--// ==== WALL CLIMB ====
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

--// ==== FREEZE ====
local function applyFreeze()
    local hum = getHum()
    if hum then hum.WalkSpeed = State.Freeze and 0 or (State.Speed and State.SpeedValue or OriginalWalkSpeed) end
end

--// ==== GIANT ====
local function applyGiant()
    local char = getChar()
    if not char then return end
    local scale = State.Giant and 2 or 1
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
            part.Size = part.Size * scale
        end
    end
end

--// ==== WALK ON WATER ====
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

--// ==== CLICK TELEPORT ====
local function clickTP()
    if not State.ClickTP then return end
    local mouse = LocalPlayer:GetMouse()
    local hrp = getHRP()
    if hrp and mouse.Hit then
        hrp.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 3, 0))
    end
end

--// ==== MAX ZOOM ====
local function applyMaxZoom()
    if State.MaxZoom then
        LocalPlayer.CameraMaxZoomDistance = 1000
    else
        LocalPlayer.CameraMaxZoomDistance = 128
    end
end

--// ==== FPS BOOST ====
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

--// ==== NIGHT MODE ====
local function applyNightMode()
    Lighting.Brightness = State.NightMode and 0 or 2
    Lighting.ClockTime = State.NightMode and 0 or 14
end

--// ==== PARTY MODE ====
local function partyModeLoop()
    if not State.PartyMode then return end
    local char = getChar()
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            part.Color = Color3.fromHSV(tick() % 1, 1, 1)
        end
    end
end

--// ==== BOUNCE MODE ====
local function bounceModeLoop()
    if not State.BounceMode then return end
    local hrp = getHRP()
    if hrp then
        local hum = getHum()
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end

--// ==== INVISIBLE ====
local function applyInvisible()
    local char = getChar()
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            part.Transparency = State.Invisible and 1 or 0
        end
    end
end

--// ==== ANTI-FLING ====
local function antiFlingSetup()
    if Connections.AntiFling then Connections.AntiFling:Disconnect(); Connections.AntiFling = nil end
    if State.AntiFling then
        Connections.AntiFling = RunService.Heartbeat:Connect(function()
            local hrp = getHRP()
            if hrp and hrp.Velocity.Magnitude > 500 then
                hrp.Velocity = Vector3.new(0, 0, 0)
            end
        end)
    end
end

--// ==== ANTI-VOID ====
local function antiVoidLoop()
    if not State.AntiVoid then return end
    local hrp = getHRP()
    if hrp and hrp.Position.Y < -50 then
        hrp.CFrame = CFrame.new(0, 50, 0)
    end
end

--// ==== MAIN UPDATE LOOP ====
RunService.RenderStepped:Connect(function()
    -- FOV Circle (center screen)
    if FOVCircle then
        FOVCircle.Visible = State.Aimbot
        FOVCircle.Radius = State.AimbotFOV
        FOVCircle.Position = getScreenCenter()
    end

    -- Aimbot
    if State.Aimbot then
        local targetPart = getClosestTargetInFOV()
        if targetPart then
            local targetPos = targetPart.Position
            local currentCFrame = Camera.CFrame
            local newCFrame = CFrame.new(currentCFrame.Position, targetPos)
            Camera.CFrame = currentCFrame:Lerp(newCFrame, State.AimbotSmooth)
        end
    end

    -- Fly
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

    -- ESP
    updateESP()

    -- Other loops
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

-- Background tasks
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

--// ==== UI CREATION (CUSTOM, DRAGGABLE) ====
-- Cleanup old GUI
if CoreGui:FindFirstChild("UniversalDominanceHub") then
    CoreGui.UniversalDominanceHub:Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "UniversalDominanceHub"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = CoreGui

-- ==== DRAG FUNCTION ====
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