-- file: LaQaY_Safe.lua
-- target: Roblox + Delta (Android / Poco X7)
-- soft client + safe recon, minimal detection footprint

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local Workspace         = game:GetService("Workspace")
local CoreGui           = game:GetService("CoreGui")

local LP     = Players.LocalPlayer
local Mouse  = LP:GetMouse()
local Camera = Workspace.CurrentCamera

-- ===================== CONFIG (безопасные дефолты) =====================
local CFG = {
    SpeedEnabled  = false,
    SpeedValue    = 28,          -- не ставь 100+, сервер часто режет
    FlyEnabled    = false,
    FlySpeed      = 42,          -- мягкий

    AimbotEnabled = false,
    SilentAim     = false,
    AimFOV        = 110,         -- маленький FOV
    AimSmooth     = 0.09,        -- сильный smooth
    AimKey        = Enum.UserInputType.MouseButton2, -- только при зажатии ПКМ
    TeamCheck     = true,

    ESPEnabled    = true,
    ESPName       = true,
    ESPDistance   = true,
    ESPColor      = Color3.fromRGB(0, 255, 110),

    LogCalls      = true,        -- только лог, никаких вызовов
}

-- ===================== STATE =====================
local State = {
    MainOpen   = false,
    Flying     = false,
    BodyVel    = nil,
    BodyGyro   = nil,
    Highlights = {},
    Billboards = {},
    Found = {
        money = {}, tools = {}, remotes = {}, admin = {}, npcs = {}, calls = {}
    },
    LastScan   = 0,
}

-- ===================== UTILS =====================
local function log(...)
    local t = {}
    for i = 1, select("#", ...) do t[#t+1] = tostring(select(i, ...)) end
    local msg = table.concat(t, " ")
    print("[LaQaY] " .. msg)
    if State.ConsoleText then
        State.ConsoleText.Text = State.ConsoleText.Text .. "\n" .. msg
        if State.ConsoleScroll then
            State.ConsoleScroll.CanvasPosition = Vector2.new(0, 99999)
        end
    end
end

local function isAlive(char)
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    return hum and hum.Health > 0
end

local function getHRP(char)
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function isEnemy(plr)
    if not CFG.TeamCheck then return true end
    if not LP.Team or not plr.Team then return true end
    return plr.Team \~= LP.Team
end

local function setclipboard_safe(str)
    if setclipboard then
        setclipboard(str)
        log("copied")
    elseif toclipboard then
        toclipboard(str)
        log("copied")
    else
        log("no clipboard api")
    end
end

-- ===================== SOFT CLIENT =====================
-- Speed (мягкий)
local function applySpeed()
    local char = LP.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.WalkSpeed = CFG.SpeedEnabled and CFG.SpeedValue or 16
    end
end

-- Fly (мягкий BodyVelocity + ограничение)
local function startFly()
    local char = LP.Character
    if not char then return end
    local hrp = getHRP(char)
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return end

    stopFly() -- на всякий

    State.Flying = true
    hum.PlatformStand = true

    local bg = Instance.new("BodyGyro")
    bg.P = 2e4
    bg.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
    bg.CFrame = hrp.CFrame
    bg.Parent = hrp
    State.BodyGyro = bg

    local bv = Instance.new("BodyVelocity")
    bv.Velocity = Vector3.zero
    bv.MaxForce = Vector3.new(4e4, 4e4, 4e4) -- не космический
    bv.Parent = hrp
    State.BodyVel = bv

    local conn
    conn = RunService.Heartbeat:Connect(function(dt)
        if not State.Flying or not CFG.FlyEnabled or not hrp.Parent then
            conn:Disconnect()
            return
        end

        local camCF = Camera.CFrame
        local move = Vector3.zero

        if UserInputService:IsKeyDown(Enum.KeyCode.W) then move = move + camCF.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then move = move - camCF.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then move = move - camCF.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then move = move + camCF.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.yAxis end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then move = move - Vector3.yAxis end

        if move.Magnitude > 0 then
            move = move.Unit * CFG.FlySpeed
        end

        -- лёгкое сглаживание
        State.BodyVel.Velocity = State.BodyVel.Velocity:Lerp(move, 0.25)
        State.BodyGyro.CFrame = camCF
    end)
end

function stopFly()
    State.Flying = false
    if State.BodyGyro then pcall(function() State.BodyGyro:Destroy() end) State.BodyGyro = nil end
    if State.BodyVel  then pcall(function() State.BodyVel:Destroy()  end) State.BodyVel  = nil end
    local char = LP.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then hum.PlatformStand = false end
    end
end

-- Aimbot + Silent (только при зажатии кнопки + smooth)
local function getClosestInFOV()
    local closest, best = nil, CFG.AimFOV
    local myHRP = getHRP(LP.Character)
    if not myHRP then return nil end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr \~= LP and isEnemy(plr) and isAlive(plr.Character) then
            local hrp = getHRP(plr.Character)
            if hrp then
                local screenPos, onScreen = Camera:WorldToViewportPoint(hrp.Position)
                if onScreen then
                    local dist = (Vector2.new(screenPos.X, screenPos.Y) - Vector2.new(Mouse.X, Mouse.Y)).Magnitude
                    if dist < best then
                        best = dist
                        closest = plr
                    end
                end
            end
        end
    end
    return closest
end

local silentHooked = false
local function ensureSilentHook()
    if silentHooked or not CFG.SilentAim then return end
    if not (getrawmetatable and setreadonly and newcclosure) then return end

    local ok, mt = pcall(getrawmetatable, Mouse)
    if not ok or not mt then return end

    local oldIndex = mt.__index
    setreadonly(mt, false)
    mt.__index = newcclosure(function(self, key)
        if CFG.SilentAim and (key == "Hit" or key == "Target") then
            local target = getClosestInFOV()
            if target then
                local hrp = getHRP(target.Character)
                if hrp then
                    return hrp.CFrame
                end
            end
        end
        return oldIndex(self, key)
    end)
    setreadonly(mt, true)
    silentHooked = true
    log("silent hook ok")
end

local function doAimbot()
    if not CFG.AimbotEnabled and not CFG.SilentAim then return end

    -- только когда зажата кнопка
    local held = UserInputService:IsMouseButtonPressed(CFG.AimKey)
    if not held then return end

    local target = getClosestInFOV()
    if not target then return end
    local hrp = getHRP(target.Character)
    if not hrp then return end

    if CFG.AimbotEnabled then
        local cam = Camera
        local goal = CFrame.new(cam.CFrame.Position, hrp.Position)
        cam.CFrame = cam.CFrame:Lerp(goal, CFG.AimSmooth)
    end

    if CFG.SilentAim then
        ensureSilentHook()
    end
end

-- ESP (безопасно)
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

    local hl = Instance.new("Highlight")
    hl.Name = "LQ_HL"
    hl.FillColor = CFG.ESPColor
    hl.OutlineColor = Color3.new(1,1,1)
    hl.FillTransparency = 0.6
    hl.OutlineTransparency = 0.15
    hl.Parent = char
    State.Highlights[char] = hl

    if CFG.ESPName or CFG.ESPDistance then
        local hrp = getHRP(char)
        if hrp then
            local bb = Instance.new("BillboardGui")
            bb.Name = "LQ_BB"
            bb.Size = UDim2.new(0, 130, 0, 36)
            bb.AlwaysOnTop = true
            bb.StudsOffset = Vector3.new(0, 2.8, 0)
            bb.Adornee = hrp
            bb.Parent = hrp

            local txt = Instance.new("TextLabel")
            txt.Size = UDim2.new(1,0,1,0)
            txt.BackgroundTransparency = 1
            txt.TextColor3 = CFG.ESPColor
            txt.TextStrokeTransparency = 0.5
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
                        local n = CFG.ESPName and plr.Name or ""
                        local dist = CFG.ESPDistance and (" ["..d.."]") or ""
                        txt.Text = n .. dist
                    end
                    task.wait(0.2)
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

-- ===================== SAFE RECON =====================
local ADMIN_PATTERNS = {
    "admin","ban","kick","shutdown","cmd","command","execute","give",
    "spawn","tp","teleport","god","godmode","kill","sethealth","setcash",
    "addmoney","removemoney","score","warn","mute","unmute","crash",
    "speed","jump","fly","health","damage","setrank","rank","backdoor","bypass"
}

local function isAdminName(name)
    local n = name:lower()
    for _, p in ipairs(ADMIN_PATTERNS) do
        if n:find(p, 1, true) then return p end
    end
    return nil
end

local function scanWorkspace()
    State.Found.money = {}
    State.Found.tools = {}
    State.Found.npcs  = {}

    for _, v in ipairs(Workspace:GetDescendants()) do
        if v:IsA("NumberValue") or v:IsA("IntValue") then
            local n = v.Name:lower()
            if n:find("cash") or n:find("money") or n:find("coin") or n:find("credit") or n:find("token") or n:find("gold") then
                table.insert(State.Found.money, v)
            end
        elseif v:IsA("Tool") then
            table.insert(State.Found.tools, v)
        elseif v:IsA("Model") then
            local hum = v:FindFirstChildOfClass("Humanoid")
            if hum and not Players:GetPlayerFromCharacter(v) then
                table.insert(State.Found.npcs, v)
            end
        end
        -- лёгкая пауза, чтобы не грузить
        if #State.Found.money % 40 == 0 then task.wait() end
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        local ls = plr:FindFirstChild("leaderstats")
        if ls then
            for _, v in ipairs(ls:GetChildren()) do
                if v:IsA("NumberValue") or v:IsA("IntValue") then
                    table.insert(State.Found.money, v)
                end
            end
        end
    end
    log("WS money=" .. #State.Found.money .. " tools=" .. #State.Found.tools .. " npcs=" .. #State.Found.npcs)
end

local function scanRemotes()
    State.Found.remotes = {}
    State.Found.admin   = {}

    local function scan(container)
        if not container then return end
        for _, v in ipairs(container:GetDescendants()) do
            if v:IsA("RemoteEvent") or v:IsA("RemoteFunction") or v:IsA("UnreliableRemoteEvent") then
                table.insert(State.Found.remotes, {obj = v, path = v:GetFullName()})
                local pat = isAdminName(v.Name)
                if pat then
                    table.insert(State.Found.admin, {obj = v, pattern = pat, path = v:GetFullName()})
                end
            end
        end
    end

    scan(ReplicatedStorage)
    task.wait(0.05)
    scan(Workspace)
    log("RM total=" .. #State.Found.remotes .. " admin=" .. #State.Found.admin)
end

local function setupSpy()
    if not (getrawmetatable and getnamecallmethod and setreadonly and newcclosure) then
        log("SPY not available")
        return
    end
    local ok, mt = pcall(getrawmetatable, game)
    if not ok or not mt then return end

    local old = mt.__namecall
    setreadonly(mt, false)
    mt.__namecall = newcclosure(function(self, ...)
        local method = getnamecallmethod()
        if CFG.LogCalls and (method == "FireServer" or method == "InvokeServer") then
            local args = {...}
            local s = method .. " " .. self:GetFullName() .. " ["
            for i = 1, math.min(#args, 5) do
                s = s .. tostring(args[i]) .. (i < math.min(#args,5) and "," or "")
            end
            s = s .. "]"
            log("CALL " .. s)
            table.insert(State.Found.calls, {remote = self, method = method, args = args})
        end
        return old(self, ...)
    end)
    setreadonly(mt, true)
    log("SPY active (listen only)")
end

-- ===================== UI =====================
local function corner(p, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 8)
    c.Parent = p
end

local function stroke(p, col, th)
    local s = Instance.new("UIStroke")
    s.Color = col or Color3.fromRGB(0, 190, 85)
    s.Thickness = th or 1.3
    s.Parent = p
end

local function makeDrag(f)
    f.Active = true
    f.Draggable = true
end

local function createToggle(parent, text, default, cb, y)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -20, 0, 30)
    btn.Position = UDim2.new(0, 10, 0, y)
    btn.BackgroundColor3 = default and Color3.fromRGB(0, 130, 65) or Color3.fromRGB(38, 40, 48)
    btn.Text = (default and "[ON]  " or "[OFF] ") .. text
    btn.TextColor3 = Color3.new(1,1,1)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 13
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.Parent = parent
    corner(btn, 6)

    local st = default
    btn.MouseButton1Click:Connect(function()
        st = not st
        btn.BackgroundColor3 = st and Color3.fromRGB(0, 130, 65) or Color3.fromRGB(38, 40, 48)
        btn.Text = (st and "[ON]  " or "[OFF] ") .. text
        cb(st)
    end)
end

local function buildUI()
    if State.Gui then pcall(function() State.Gui:Destroy() end) end

    local gui = Instance.new("ScreenGui")
    gui.Name = "LaQaY_Safe"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    pcall(function() gui.Parent = CoreGui end)
    if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end
    State.Gui = gui

    -- LaQaY logo button
    local logo = Instance.new("TextButton")
    logo.Size = UDim2.new(0, 96, 0, 34)
    logo.Position = UDim2.new(0, 12, 0, 12)
    logo.BackgroundColor3 = Color3.fromRGB(14, 16, 20)
    logo.Text = "LaQaY"
    logo.TextColor3 = Color3.fromRGB(0, 255, 120)
    logo.Font = Enum.Font.GothamBold
    logo.TextSize = 16
    logo.Parent = gui
    corner(logo, 8)
    stroke(logo)
    makeDrag(logo)

    -- Main
    local main = Instance.new("Frame")
    main.Size = UDim2.new(0, 310, 0, 470)
    main.Position = UDim2.new(0, 12, 0, 54)
    main.BackgroundColor3 = Color3.fromRGB(16, 18, 22)
    main.Visible = false
    main.Parent = gui
    corner(main, 10)
    stroke(main)
    makeDrag(main)
    State.MainFrame = main

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 34)
    title.BackgroundColor3 = Color3.fromRGB(22, 25, 30)
    title.Text = "  LaQaY  ·  Safe Client"
    title.TextColor3 = Color3.fromRGB(0, 255, 120)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 14
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = main
    corner(title, 10)

    local y = 46
    createToggle(main, "Speed (soft)", CFG.SpeedEnabled, function(v)
        CFG.SpeedEnabled = v
        applySpeed()
    end, y) y = y + 34

    createToggle(main, "Fly (soft)", CFG.FlyEnabled, function(v)
        CFG.FlyEnabled = v
        if v then startFly() else stopFly() end
    end, y) y = y + 34

    createToggle(main, "Aimbot (hold RMB)", CFG.AimbotEnabled, function(v)
        CFG.AimbotEnabled = v
    end, y) y = y + 34

    createToggle(main, "Silent Aim", CFG.SilentAim, function(v)
        CFG.SilentAim = v
        if v then ensureSilentHook() end
    end, y) y = y + 34

    createToggle(main, "ESP", CFG.ESPEnabled, function(v)
        CFG.ESPEnabled = v
        refreshESP()
    end, y) y = y + 34

    createToggle(main, "Team Check", CFG.TeamCheck, function(v)
        CFG.TeamCheck = v
    end, y) y = y + 38

    -- speed box
    local sl = Instance.new("TextLabel")
    sl.Size = UDim2.new(1, -20, 0, 18)
    sl.Position = UDim2.new(0, 10, 0, y)
    sl.BackgroundTransparency = 1
    sl.Text = "Speed value (rec 22-35)"
    sl.TextColor3 = Color3.fromRGB(160,160,160)
    sl.Font = Enum.Font.Gotham
    sl.TextSize = 11
    sl.TextXAlignment = Enum.TextXAlignment.Left
    sl.Parent = main
    y = y + 20

    local sb = Instance.new("TextBox")
    sb.Size = UDim2.new(1, -20, 0, 26)
    sb.Position = UDim2.new(0, 10, 0, y)
    sb.BackgroundColor3 = Color3.fromRGB(30, 32, 38)
    sb.Text = tostring(CFG.SpeedValue)
    sb.TextColor3 = Color3.new(1,1,1)
    sb.Font = Enum.Font.Gotham
    sb.TextSize = 13
    sb.Parent = main
    corner(sb, 6)
    sb.FocusLost:Connect(function()
        local n = tonumber(sb.Text)
        if n and n >= 16 and n <= 80 then
            CFG.SpeedValue = math.floor(n)
            if CFG.SpeedEnabled then applySpeed() end
        end
    end)
    y = y + 34

    -- fly box
    local fl = Instance.new("TextLabel")
    fl.Size = UDim2.new(1, -20, 0, 18)
    fl.Position = UDim2.new(0, 10, 0, y)
    fl.BackgroundTransparency = 1
    fl.Text = "Fly speed (rec 30-50)"
    fl.TextColor3 = Color3.fromRGB(160,160,160)
    fl.Font = Enum.Font.Gotham
    fl.TextSize = 11
    fl.TextXAlignment = Enum.TextXAlignment.Left
    fl.Parent = main
    y = y + 20

    local fb = Instance.new("TextBox")
    fb.Size = UDim2.new(1, -20, 0, 26)
    fb.Position = UDim2.new(0, 10, 0, y)
    fb.BackgroundColor3 = Color3.fromRGB(30, 32, 38)
    fb.Text = tostring(CFG.FlySpeed)
    fb.TextColor3 = Color3.new(1,1,1)
    fb.Font = Enum.Font.Gotham
    fb.TextSize = 13
    fb.Parent = main
    corner(fb, 6)
    fb.FocusLost:Connect(function()
        local n = tonumber(fb.Text)
        if n and n >= 15 and n <= 90 then
            CFG.FlySpeed = math.floor(n)
        end
    end)
    y = y + 40

    -- SCAN
    local scanBtn = Instance.new("TextButton")
    scanBtn.Size = UDim2.new(1, -20, 0, 34)
    scanBtn.Position = UDim2.new(0, 10, 0, y)
    scanBtn.BackgroundColor3 = Color3.fromRGB(0, 110, 180)
    scanBtn.Text = "SAFE SCAN"
    scanBtn.TextColor3 = Color3.new(1,1,1)
    scanBtn.Font = Enum.Font.GothamBold
    scanBtn.TextSize = 14
    scanBtn.Parent = main
    corner(scanBtn, 8)

    -- Console
    local console = Instance.new("Frame")
    console.Size = UDim2.new(0, 360, 0, 250)
    console.Position = UDim2.new(0, 340, 0, 54)
    console.BackgroundColor3 = Color3.fromRGB(12, 14, 18)
    console.Visible = false
    console.Parent = gui
    corner(console, 10)
    stroke(console, Color3.fromRGB(0, 150, 70))
    makeDrag(console)
    State.ConsoleFrame = console

    local ct = Instance.new("TextLabel")
    ct.Size = UDim2.new(1, 0, 0, 28)
    ct.BackgroundColor3 = Color3.fromRGB(18, 22, 26)
    ct.Text = "  Console (copy safe)"
    ct.TextColor3 = Color3.fromRGB(0, 255, 120)
    ct.Font = Enum.Font.GothamBold
    ct.TextSize = 13
    ct.TextXAlignment = Enum.TextXAlignment.Left
    ct.Parent = console
    corner(ct, 10)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -10, 1, -66)
    scroll.Position = UDim2.new(0, 5, 0, 32)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 4
    scroll.CanvasSize = UDim2.new(0, 0, 0, 900)
    scroll.Parent = console
    State.ConsoleScroll = scroll

    local cText = Instance.new("TextLabel")
    cText.Size = UDim2.new(1, -6, 0, 1800)
    cText.BackgroundTransparency = 1
    cText.TextColor3 = Color3.fromRGB(190, 210, 190)
    cText.Font = Enum.Font.Code
    cText.TextSize = 12
    cText.TextXAlignment = Enum.TextXAlignment.Left
    cText.TextYAlignment = Enum.TextYAlignment.Top
    cText.TextWrapped = true
    cText.Text = "[LaQaY] safe mode ready"
    cText.Parent = scroll
    State.ConsoleText = cText

    local copyBtn = Instance.new("TextButton")
    copyBtn.Size = UDim2.new(1, -10, 0, 26)
    copyBtn.Position = UDim2.new(0, 5, 1, -30)
    copyBtn.BackgroundColor3 = Color3.fromRGB(0, 90, 55)
    copyBtn.Text = "Copy Console"
    copyBtn.TextColor3 = Color3.new(1,1,1)
    copyBtn.Font = Enum.Font.Gotham
    copyBtn.TextSize = 12
    copyBtn.Parent = console
    corner(copyBtn, 6)
    copyBtn.MouseButton1Click:Connect(function()
        setclipboard_safe(cText.Text)
    end)

    -- Finds
    local finds = Instance.new("Frame")
    finds.Size = UDim2.new(0, 330, 0, 300)
    finds.Position = UDim2.new(0, 340, 0, 320)
    finds.BackgroundColor3 = Color3.fromRGB(14, 16, 20)
    finds.Visible = false
    finds.Parent = gui
    corner(finds, 10)
    stroke(finds, Color3.fromRGB(0, 130, 60))
    makeDrag(finds)
    State.FindsFrame = finds

    local ft = Instance.new("TextLabel")
    ft.Size = UDim2.new(1, 0, 0, 28)
    ft.BackgroundColor3 = Color3.fromRGB(18, 22, 26)
    ft.Text = "  Finds (read-only)"
    ft.TextColor3 = Color3.fromRGB(0, 255, 120)
    ft.Font = Enum.Font.GothamBold
    ft.TextSize = 13
    ft.TextXAlignment = Enum.TextXAlignment.Left
    ft.Parent = finds
    corner(ft, 10)

    local fScroll = Instance.new("ScrollingFrame")
    fScroll.Size = UDim2.new(1, -10, 1, -36)
    fScroll.Position = UDim2.new(0, 5, 0, 32)
    fScroll.BackgroundTransparency = 1
    fScroll.ScrollBarThickness = 4
    fScroll.CanvasSize = UDim2.new(0, 0, 0, 700)
    fScroll.Parent = finds

    local fText = Instance.new("TextLabel")
    fText.Size = UDim2.new(1, -6, 0, 1400)
    fText.BackgroundTransparency = 1
    fText.TextColor3 = Color3.fromRGB(200, 200, 200)
    fText.Font = Enum.Font.Code
    fText.TextSize = 12
    fText.TextXAlignment = Enum.TextXAlignment.Left
    fText.TextYAlignment = Enum.TextYAlignment.Top
    fText.TextWrapped = true
    fText.Text = "нажми SAFE SCAN"
    fText.Parent = fScroll
    State.FindsText = fText

    -- SCAN logic (только чтение + кулдаун)
    scanBtn.MouseButton1Click:Connect(function()
        if tick() - State.LastScan < 4 then
            log("scan cooldown 4s")
            return
        end
        State.LastScan = tick()
        log("=== SAFE SCAN ===")
        State.Found.money = {}
        State.Found.tools = {}
        State.Found.remotes = {}
        State.Found.admin = {}
        State.Found.npcs = {}

        scanWorkspace()
        task.wait(0.08)
        scanRemotes()

        local lines = {"=== ADMIN CANDIDATES ==="}
        for i, a in ipairs(State.Found.admin) do
            if i > 20 then break end
            lines[#lines+1] = string.format("[%s] %s", a.pattern, a.path)
        end
        lines[#lines+1] = ""
        lines[#lines+1] = "=== MONEY ==="
        for i, v in ipairs(State.Found.money) do
            if i > 12 then break end
            lines[#lines+1] = v:GetFullName() .. " = " .. tostring(v.Value)
        end
        lines[#lines+1] = ""
        lines[#lines+1] = "remotes: " .. #State.Found.remotes
        lines[#lines+1] = "admin: " .. #State.Found.admin

        fText.Text = table.concat(lines, "\n")
        console.Visible = true
        finds.Visible = true
        log("=== SCAN DONE (read-only) ===")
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
    if CFG.AimbotEnabled or CFG.SilentAim then
        doAimbot()
    end
end)

Players.PlayerAdded:Connect(function(plr)
    plr.CharacterAdded:Connect(function()
        task.wait(1)
        if CFG.ESPEnabled then createESP(plr) end
    end)
end)

LP.CharacterAdded:Connect(function()
    task.wait(1.2)
    if CFG.SpeedEnabled then applySpeed() end
    if CFG.FlyEnabled then startFly() end
    if CFG.ESPEnabled then refreshESP() end
end)

-- boot
setupSpy()
buildUI()
if CFG.ESPEnabled then
    task.defer(refreshESP)
end
log("LaQaY Safe loaded | Poco / Delta")