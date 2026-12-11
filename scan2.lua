-- LaQaY Full v2 | Delta + Android (Poco X7)
-- soft movement + clean UI + safe scan

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local CoreGui           = game:GetService("CoreGui")
local Workspace         = game:GetService("Workspace")

local LP     = Players.LocalPlayer
local Mouse  = LP:GetMouse()
local Camera = Workspace.CurrentCamera

-- ===================== CONFIG =====================
local CFG = {
    SpeedEnabled = false,
    SpeedValue   = 28,

    FlyEnabled   = false,
    FlySpeed     = 45,

    ESPEnabled   = true,
    ESPName      = true,
    ESPDist      = true,
    ESPColor     = Color3.fromRGB(0, 255, 130),

    TeamCheck    = true,
    Aimbot       = false,
    AimSmooth    = 0.12,
    AimFOV       = 120,
    AimKey       = Enum.UserInputType.MouseButton2,
}

-- ===================== STATE =====================
local State = {
    Gui        = nil,
    MainOpen   = false,
    Flying     = false,
    BV         = nil,
    BG         = nil,
    Highlights = {},
    Billboards = {},
    LastScan   = 0,
    Found      = {admin = {}, money = {}, remotes = 0},
}

-- ===================== UTILS =====================
local function log(...)
    local t = {}
    for i = 1, select("#", ...) do
        t[#t+1] = tostring(select(i, ...))
    end
    local msg = table.concat(t, " ")
    print("[LaQaY] " .. msg)
    if State.ConsoleLabel then
        State.ConsoleLabel.Text = State.ConsoleLabel.Text .. "\n" .. msg
        if State.ConsoleScroll then
            State.ConsoleScroll.CanvasPosition = Vector2.new(0, 99999)
        end
    end
end

local function isAlive(char)
    if not char then return false end
    local h = char:FindFirstChildOfClass("Humanoid")
    return h and h.Health > 0
end

local function getHRP(char)
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function isEnemy(plr)
    if not CFG.TeamCheck then return true end
    if not LP.Team or not plr.Team then return true end
    return plr.Team \~= LP.Team
end

local function setclip(str)
    if setclipboard then
        setclipboard(str)
        log("copied to clipboard")
    elseif toclipboard then
        toclipboard(str)
        log("copied")
    else
        log("clipboard not supported")
    end
end

-- ===================== MOVEMENT =====================
local function applySpeed()
    local char = LP.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.WalkSpeed = CFG.SpeedEnabled and CFG.SpeedValue or 16
    end
end

local function stopFly()
    State.Flying = false
    if State.BV then pcall(function() State.BV:Destroy() end) end
    if State.BG then pcall(function() State.BG:Destroy() end) end
    State.BV, State.BG = nil, nil
    local char = LP.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.PlatformStand = false
        end
    end
end

local function startFly()
    local char = LP.Character
    if not char then return end
    local hrp = getHRP(char)
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return end

    stopFly()
    State.Flying = true
    hum.PlatformStand = true

    local bg = Instance.new("BodyGyro")
    bg.Name = "LQ_BG"
    bg.P = 9e3
    bg.MaxTorque = Vector3.new(9e4, 9e4, 9e4)
    bg.CFrame = hrp.CFrame
    bg.Parent = hrp
    State.BG = bg

    local bv = Instance.new("BodyVelocity")
    bv.Name = "LQ_BV"
    bv.MaxForce = Vector3.new(5e4, 5e4, 5e4)
    bv.Velocity = Vector3.zero
    bv.Parent = hrp
    State.BV = bv

    local conn
    conn = RunService.Heartbeat:Connect(function(dt)
        if not State.Flying or not CFG.FlyEnabled or not hrp or not hrp.Parent then
            conn:Disconnect()
            return
        end

        local camCF = Camera.CFrame
        local dir = Vector3.zero

        -- поддержка и клавиатуры, и мобильного (если есть)
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + camCF.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - camCF.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - camCF.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + camCF.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.yAxis end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
            dir = dir - Vector3.yAxis
        end

        if dir.Magnitude > 0.1 then
            dir = dir.Unit * CFG.FlySpeed
        else
            dir = Vector3.zero
        end

        -- плавное ускорение
        State.BV.Velocity = State.BV.Velocity:Lerp(dir, math.clamp(dt * 8, 0, 1))
        State.BG.CFrame = CFrame.new(hrp.Position, hrp.Position + camCF.LookVector)
    end)
end

-- ===================== ESP (аккуратный) =====================
local function clearESP()
    for _, h in pairs(State.Highlights) do
        pcall(function() h:Destroy() end)
    end
    for _, b in pairs(State.Billboards) do
        pcall(function() b:Destroy() end)
    end
    State.Highlights = {}
    State.Billboards = {}
end

local function createESP(plr)
    if not CFG.ESPEnabled or plr == LP then return end
    local char = plr.Character
    if not isAlive(char) then return end
    if State.Highlights[char] then return end

    -- Highlight (в Blox Strike иногда палят, но пока оставляем + Billboard)
    local hl = Instance.new("Highlight")
    hl.Name = "LQ_HL"
    hl.Adornee = char
    hl.FillColor = CFG.ESPColor
    hl.OutlineColor = Color3.fromRGB(255, 255, 255)
    hl.FillTransparency = 0.65
    hl.OutlineTransparency = 0.25
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Parent = char
    State.Highlights[char] = hl

    if CFG.ESPName or CFG.ESPDist then
        local hrp = getHRP(char)
        if hrp then
            local bb = Instance.new("BillboardGui")
            bb.Name = "LQ_BB"
            bb.Size = UDim2.new(0, 140, 0, 36)
            bb.StudsOffset = Vector3.new(0, 3.1, 0)
            bb.AlwaysOnTop = true
            bb.Adornee = hrp
            bb.Parent = hrp

            local txt = Instance.new("TextLabel")
            txt.Size = UDim2.new(1, 0, 1, 0)
            txt.BackgroundTransparency = 1
            txt.TextColor3 = CFG.ESPColor
            txt.TextStrokeTransparency = 0.4
            txt.Font = Enum.Font.GothamBold
            txt.TextSize = 13
            txt.Text = plr.Name
            txt.Parent = bb
            State.Billboards[char] = bb

            task.spawn(function()
                while bb.Parent and CFG.ESPEnabled do
                    local my = getHRP(LP.Character)
                    if my and hrp.Parent then
                        local d = math.floor((my.Position - hrp.Position).Magnitude)
                        local name = CFG.ESPName and plr.Name or ""
                        local dist = CFG.ESPDist and ("  [" .. d .. "]") or ""
                        txt.Text = name .. dist
                    end
                    task.wait(0.18)
                end
            end)
        end
    end
end

local function refreshESP()
    clearESP()
    if not CFG.ESPEnabled then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        createESP(plr)
    end
end

-- ===================== AIMBOT (мягкий) =====================
local function getClosest()
    local best, dist = nil, CFG.AimFOV
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr \~= LP and isEnemy(plr) and isAlive(plr.Character) then
            local hrp = getHRP(plr.Character)
            if hrp then
                local pos, vis = Camera:WorldToViewportPoint(hrp.Position)
                if vis then
                    local d = (Vector2.new(pos.X, pos.Y) - Vector2.new(Mouse.X, Mouse.Y)).Magnitude
                    if d < dist then
                        dist = d
                        best = plr
                    end
                end
            end
        end
    end
    return best
end

local function doAimbot()
    if not CFG.Aimbot then return end
    if not UserInputService:IsMouseButtonPressed(CFG.AimKey) then return end
    local t = getClosest()
    if not t then return end
    local hrp = getHRP(t.Character)
    if not hrp then return end
    local goal = CFrame.new(Camera.CFrame.Position, hrp.Position)
    Camera.CFrame = Camera.CFrame:Lerp(goal, CFG.AimSmooth)
end

-- ===================== SCAN =====================
local ADMIN_WORDS = {"admin","ban","kick","give","cmd","command","god","kill","tp","teleport","cash","money","spawn","rank","execute","backdoor"}

local function scanAll()
    State.Found.admin = {}
    State.Found.money = {}
    State.Found.remotes = 0

    local function checkName(n)
        n = n:lower()
        for _, w in ipairs(ADMIN_WORDS) do
            if n:find(w, 1, true) then return w end
        end
        return nil
    end

    for _, v in ipairs(ReplicatedStorage:GetDescendants()) do
        if v:IsA("RemoteEvent") or v:IsA("RemoteFunction") or v:IsA("UnreliableRemoteEvent") then
            State.Found.remotes = State.Found.remotes + 1
            local pat = checkName(v.Name)
            if pat then
                table.insert(State.Found.admin, {path = v:GetFullName(), pattern = pat})
            end
        end
    end

    for _, v in ipairs(Workspace:GetDescendants()) do
        if v:IsA("NumberValue") or v:IsA("IntValue") then
            local n = v.Name:lower()
            if n:find("cash") or n:find("money") or n:find("coin") or n:find("gold") or n:find("credit") then
                table.insert(State.Found.money, {path = v:GetFullName(), value = v.Value})
            end
        end
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        local ls = plr:FindFirstChild("leaderstats")
        if ls then
            for _, v in ipairs(ls:GetChildren()) do
                if v:IsA("NumberValue") or v:IsA("IntValue") then
                    table.insert(State.Found.money, {path = v:GetFullName(), value = v.Value})
                end
            end
        end
    end
end

-- ===================== UI =====================
local function corner(obj, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 8)
    c.Parent = obj
end

local function stroke(obj, col, th)
    local s = Instance.new("UIStroke")
    s.Color = col or Color3.fromRGB(80, 80, 90)
    s.Thickness = th or 1
    s.Transparency = 0.3
    s.Parent = obj
end

local function makeDrag(f)
    f.Active = true
    f.Draggable = true
end

local function createToggle(parent, text, y, default, callback)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -24, 0, 32)
    frame.Position = UDim2.new(0, 12, 0, y)
    frame.BackgroundColor3 = Color3.fromRGB(32, 34, 40)
    frame.BackgroundTransparency = 0.15
    frame.Parent = parent
    corner(frame, 7)

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -70, 1, 0)
    label.Position = UDim2.new(0, 12, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.fromRGB(220, 220, 225)
    label.Font = Enum.Font.Gotham
    label.TextSize = 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = frame

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 52, 0, 24)
    btn.Position = UDim2.new(1, -60, 0.5, -12)
    btn.BackgroundColor3 = default and Color3.fromRGB(0, 170, 90) or Color3.fromRGB(55, 58, 65)
    btn.Text = default and "ON" or "OFF"
    btn.TextColor3 = Color3.new(1,1,1)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.Parent = frame
    corner(btn, 6)

    local state = default
    btn.MouseButton1Click:Connect(function()
        state = not state
        btn.BackgroundColor3 = state and Color3.fromRGB(0, 170, 90) or Color3.fromRGB(55, 58, 65)
        btn.Text = state and "ON" or "OFF"
        callback(state)
    end)
end

local function createBox(parent, placeholder, y, default, callback)
    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -24, 0, 30)
    box.Position = UDim2.new(0, 12, 0, y)
    box.BackgroundColor3 = Color3.fromRGB(28, 30, 36)
    box.BackgroundTransparency = 0.1
    box.Text = tostring(default)
    box.PlaceholderText = placeholder
    box.TextColor3 = Color3.fromRGB(230, 230, 235)
    box.PlaceholderColor3 = Color3.fromRGB(120, 120, 130)
    box.Font = Enum.Font.Gotham
    box.TextSize = 13
    box.ClearTextOnFocus = false
    box.Parent = parent
    corner(box, 7)
    stroke(box, Color3.fromRGB(60, 60, 70), 1)

    box.FocusLost:Connect(function()
        local n = tonumber(box.Text)
        if n then
            callback(n)
        end
    end)
    return box
end

local function buildUI()
    if State.Gui then pcall(function() State.Gui:Destroy() end) end

    local gui = Instance.new("ScreenGui")
    gui.Name = "LaQaY_v2"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    pcall(function() gui.Parent = CoreGui end)
    if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end
    State.Gui = gui

    -- Logo button
    local logo = Instance.new("TextButton")
    logo.Size = UDim2.new(0, 100, 0, 34)
    logo.Position = UDim2.new(0, 14, 0, 14)
    logo.BackgroundColor3 = Color3.fromRGB(22, 24, 28)
    logo.BackgroundTransparency = 0.15
    logo.Text = "LaQaY"
    logo.TextColor3 = Color3.fromRGB(0, 255, 140)
    logo.Font = Enum.Font.GothamBold
    logo.TextSize = 16
    logo.Parent = gui
    corner(logo, 9)
    stroke(logo, Color3.fromRGB(0, 180, 100), 1.2)
    makeDrag(logo)

    -- Main Frame
    local main = Instance.new("Frame")
    main.Size = UDim2.new(0, 300, 0, 420)
    main.Position = UDim2.new(0, 14, 0, 56)
    main.BackgroundColor3 = Color3.fromRGB(18, 20, 24)
    main.BackgroundTransparency = 0.12
    main.Visible = false
    main.Parent = gui
    corner(main, 12)
    stroke(main, Color3.fromRGB(55, 55, 65), 1)
    makeDrag(main)

    local top = Instance.new("Frame")
    top.Size = UDim2.new(1, 0, 0, 38)
    top.BackgroundColor3 = Color3.fromRGB(26, 28, 34)
    top.BackgroundTransparency = 0.1
    top.Parent = main
    corner(top, 12)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -20, 1, 0)
    title.Position = UDim2.new(0, 14, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "LaQaY  ·  Client"
    title.TextColor3 = Color3.fromRGB(0, 255, 140)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 15
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = top

    local y = 52
    createToggle(main, "Speed", y, false, function(v)
        CFG.SpeedEnabled = v
        applySpeed()
    end)
    y = y + 38

    createBox(main, "Speed value (20-40)", y, CFG.SpeedValue, function(n)
        if n >= 16 and n <= 80 then
            CFG.SpeedValue = math.floor(n)
            if CFG.SpeedEnabled then applySpeed() end
            log("Speed set to " .. CFG.SpeedValue)
        end
    end)
    y = y + 38

    createToggle(main, "Fly", y, false, function(v)
        CFG.FlyEnabled = v
        if v then startFly() else stopFly() end
    end)
    y = y + 38

    createBox(main, "Fly speed (30-60)", y, CFG.FlySpeed, function(n)
        if n >= 15 and n <= 100 then
            CFG.FlySpeed = math.floor(n)
            log("FlySpeed set to " .. CFG.FlySpeed)
        end
    end)
    y = y + 38

    createToggle(main, "ESP", y, true, function(v)
        CFG.ESPEnabled = v
        refreshESP()
    end)
    y = y + 38

    createToggle(main, "Aimbot (hold RMB)", y, false, function(v)
        CFG.Aimbot = v
    end)
    y = y + 38

    createToggle(main, "Team Check", y, true, function(v)
        CFG.TeamCheck = v
    end)
    y = y + 48

    -- Scan button
    local scanBtn = Instance.new("TextButton")
    scanBtn.Size = UDim2.new(1, -24, 0, 36)
    scanBtn.Position = UDim2.new(0, 12, 0, y)
    scanBtn.BackgroundColor3 = Color3.fromRGB(0, 120, 190)
    scanBtn.BackgroundTransparency = 0.1
    scanBtn.Text = "SAFE SCAN"
    scanBtn.TextColor3 = Color3.new(1,1,1)
    scanBtn.Font = Enum.Font.GothamBold
    scanBtn.TextSize = 14
    scanBtn.Parent = main
    corner(scanBtn, 8)

    -- Console window
    local console = Instance.new("Frame")
    console.Size = UDim2.new(0, 360, 0, 240)
    console.Position = UDim2.new(0, 330, 0, 56)
    console.BackgroundColor3 = Color3.fromRGB(16, 18, 22)
    console.BackgroundTransparency = 0.1
    console.Visible = false
    console.Parent = gui
    corner(console, 11)
    stroke(console, Color3.fromRGB(50, 50, 60))
    makeDrag(console)
    State.ConsoleFrame = console

    local cTop = Instance.new("Frame")
    cTop.Size = UDim2.new(1, 0, 0, 32)
    cTop.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
    cTop.Parent = console
    corner(cTop, 11)

    local cTitle = Instance.new("TextLabel")
    cTitle.Size = UDim2.new(1, -80, 1, 0)
    cTitle.Position = UDim2.new(0, 12, 0, 0)
    cTitle.BackgroundTransparency = 1
    cTitle.Text = "Console"
    cTitle.TextColor3 = Color3.fromRGB(0, 255, 140)
    cTitle.Font = Enum.Font.GothamBold
    cTitle.TextSize = 14
    cTitle.TextXAlignment = Enum.TextXAlignment.Left
    cTitle.Parent = cTop

    local copyBtn = Instance.new("TextButton")
    copyBtn.Size = UDim2.new(0, 70, 0, 24)
    copyBtn.Position = UDim2.new(1, -78, 0.5, -12)
    copyBtn.BackgroundColor3 = Color3.fromRGB(0, 100, 70)
    copyBtn.Text = "Copy"
    copyBtn.TextColor3 = Color3.new(1,1,1)
    copyBtn.Font = Enum.Font.Gotham
    copyBtn.TextSize = 12
    copyBtn.Parent = cTop
    corner(copyBtn, 6)

    local cScroll = Instance.new("ScrollingFrame")
    cScroll.Size = UDim2.new(1, -12, 1, -42)
    cScroll.Position = UDim2.new(0, 6, 0, 36)
    cScroll.BackgroundTransparency = 1
    cScroll.ScrollBarThickness = 3
    cScroll.CanvasSize = UDim2.new(0, 0, 0, 800)
    cScroll.Parent = console
    State.ConsoleScroll = cScroll

    local cLabel = Instance.new("TextLabel")
    cLabel.Size = UDim2.new(1, -6, 0, 1600)
    cLabel.BackgroundTransparency = 1
    cLabel.TextColor3 = Color3.fromRGB(190, 205, 190)
    cLabel.Font = Enum.Font.Code
    cLabel.TextSize = 12
    cLabel.TextXAlignment = Enum.TextXAlignment.Left
    cLabel.TextYAlignment = Enum.TextYAlignment.Top
    cLabel.TextWrapped = true
    cLabel.Text = "[LaQaY] ready"
    cLabel.Parent = cScroll
    State.ConsoleLabel = cLabel

    copyBtn.MouseButton1Click:Connect(function()
        setclip(cLabel.Text)
    end)

    -- Finds window
    local finds = Instance.new("Frame")
    finds.Size = UDim2.new(0, 340, 0, 280)
    finds.Position = UDim2.new(0, 330, 0, 310)
    finds.BackgroundColor3 = Color3.fromRGB(16, 18, 22)
    finds.BackgroundTransparency = 0.1
    finds.Visible = false
    finds.Parent = gui
    corner(finds, 11)
    stroke(finds, Color3.fromRGB(50, 50, 60))
    makeDrag(finds)
    State.FindsFrame = finds

    local fTop = Instance.new("Frame")
    fTop.Size = UDim2.new(1, 0, 0, 32)
    fTop.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
    fTop.Parent = finds
    corner(fTop, 11)

    local fTitle = Instance.new("TextLabel")
    fTitle.Size = UDim2.new(1, -12, 1, 0)
    fTitle.Position = UDim2.new(0, 12, 0, 0)
    fTitle.BackgroundTransparency = 1
    fTitle.Text = "Finds"
    fTitle.TextColor3 = Color3.fromRGB(0, 255, 140)
    fTitle.Font = Enum.Font.GothamBold
    fTitle.TextSize = 14
    fTitle.TextXAlignment = Enum.TextXAlignment.Left
    fTitle.Parent = fTop

    local fScroll = Instance.new("ScrollingFrame")
    fScroll.Size = UDim2.new(1, -12, 1, -42)
    fScroll.Position = UDim2.new(0, 6, 0, 36)
    fScroll.BackgroundTransparency = 1
    fScroll.ScrollBarThickness = 3
    fScroll.CanvasSize = UDim2.new(0, 0, 0, 700)
    fScroll.Parent = finds

    local fLabel = Instance.new("TextLabel")
    fLabel.Size = UDim2.new(1, -6, 0, 1400)
    fLabel.BackgroundTransparency = 1
    fLabel.TextColor3 = Color3.fromRGB(200, 200, 210)
    fLabel.Font = Enum.Font.Code
    fLabel.TextSize = 12
    fLabel.TextXAlignment = Enum.TextXAlignment.Left
    fLabel.TextYAlignment = Enum.TextYAlignment.Top
    fLabel.TextWrapped = true
    fLabel.Text = "Нажми SAFE SCAN"
    fLabel.Parent = fScroll
    State.FindsLabel = fLabel

    -- Scan logic
    scanBtn.MouseButton1Click:Connect(function()
        if tick() - State.LastScan < 3.5 then
            log("cooldown 3.5s")
            return
        end
        State.LastScan = tick()
        log("=== SAFE SCAN START ===")
        scanAll()

        local lines = {}
        lines[#lines+1] = "=== ADMIN / SUS REMOTES ==="
        for i, a in ipairs(State.Found.admin) do
            if i > 18 then break end
            lines[#lines+1] = string.format("[%s] %s", a.pattern, a.path)
        end
        lines[#lines+1] = ""
        lines[#lines+1] = "=== MONEY VALUES ==="
        for i, m in ipairs(State.Found.money) do
            if i > 12 then break end
            lines[#lines+1] = m.path .. " = " .. tostring(m.value)
        end
        lines[#lines+1] = ""
        lines[#lines+1] = "Total remotes: " .. State.Found.remotes
        lines[#lines+1] = "Admin candidates: " .. #State.Found.admin
        lines[#lines+1] = "Money values: " .. #State.Found.money

        fLabel.Text = table.concat(lines, "\n")
        console.Visible = true
        finds.Visible = true
        log("=== SCAN DONE ===")
    end)

    logo.MouseButton1Click:Connect(function()
        State.MainOpen = not State.MainOpen
        main.Visible = State.MainOpen
        if not State.MainOpen then
            console.Visible = false
            finds.Visible = false
        end
    end)
end

-- ===================== LOOPS =====================
RunService.RenderStepped:Connect(function()
    if CFG.Aimbot then
        doAimbot()
    end
end)

Players.PlayerAdded:Connect(function(plr)
    plr.CharacterAdded:Connect(function()
        task.wait(1.1)
        if CFG.ESPEnabled then createESP(plr) end
    end)
end)

LP.CharacterAdded:Connect(function()
    task.wait(1.3)
    if CFG.SpeedEnabled then applySpeed() end
    if CFG.FlyEnabled then startFly() end
    if CFG.ESPEnabled then refreshESP() end
end)

-- boot
buildUI()
if CFG.ESPEnabled then
    task.defer(refreshESP)
end
log("LaQaY v2 loaded")