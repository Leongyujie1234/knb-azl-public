-- Murasakibara Atsushi moveset: Move 1 = Titan Block (key 1). F4 = full disable + restore.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CAS = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local plr = Players.LocalPlayer

local ACTION = "MurasakibaraSink"
if getgenv and getgenv().__MurasakibaraOff then pcall(getgenv().__MurasakibaraOff) end

local disabled = false
local conns = {}
local restore = {}

local Packets = require(RS:WaitForChild("packets"))
local usePk = Packets.use or Packets.bytenet_use
local origUseSend = usePk and usePk.send
if origUseSend then
    pcall(function()
        usePk.send = function(payload, ...)
            if not disabled and type(payload) == "table" and payload[1] == "Tspecialer" then
                return
            end
            return origUseSend(payload, ...)
        end
    end)
    table.insert(restore, function()
        pcall(function()
            usePk.send = origUseSend
        end)
    end)
end

local DEBUG = true
local function dbg(...)
    if not DEBUG then return end
    warn("[murasakibara]", ...)
end

local function flat(v)
    return Vector3.new(v.X, 0, v.Z)
end

local TITAN_BLOCK_CD = 0
local TITAN_DURATION = 1.5
local TITAN_RADIUS = 95
local TITAN_MAX_HEIGHT = 120
local TITAN_JUMP_POWER = 105
local TITAN_MAX_VOLLEYS = 2
local TITAN_AUTO_MIN_HEIGHT = 8
local TITAN_AUTO_MIN_SPEED = 18
local REFLEX_CD = 4
local REFLEX_DIST = 42
local REFLEX_DURATION = 0.32
local THOR_CD = 8
local THOR_RANGE = 220
local REO_SERPENT_HEADER_ANIM = "rbxassetid://80758066317923"
local SHIDOU_RUN_ANIM = "rbxassetid://95359966795185"
local INVIS_ANIM_ID = "rbxassetid://106978014114973"

local Lighting = game:GetService("Lighting")

local titanCdEnd = 0
local reflexCdEnd = 0
local thorCdEnd = 0
local reflexActive = false
local thorActive = false
local titanActive = false
local stopActiveTitan = nil

local function hotbar()
    local g = plr:FindFirstChild("PlayerGui")
    local h = g and g:FindFirstChild("Hotbar")
    h = h and h:FindFirstChild("Backpack")
    return h and h:FindFirstChild("Hotbar")
end

local savedUI = {}
local function rememberUI(inst, prop)
    savedUI[inst] = savedUI[inst] or {}
    if savedUI[inst][prop] == nil then
        savedUI[inst][prop] = inst[prop]
    end
end

local PURPLE_TOP = Color3.fromRGB(165, 95, 255)
local PURPLE_BOT = Color3.fromRGB(100, 40, 185)

local function applyMurasakibaraFlow()
    local g = plr:FindFirstChild("PlayerGui")
    local hb = g and g:FindFirstChild("Hotbar")
    local mh = hb and hb:FindFirstChild("MagicHealth")
    if not mh then return end
    local label = mh:FindFirstChild("TextLabel")
    if label and label:IsA("TextLabel") then
        rememberUI(label, "Text")
        label.Text = "Crush them all."
    end
    local awk = mh:FindFirstChild("Awakening")
    if awk and awk:IsA("TextLabel") then
        rememberUI(awk, "Text")
        awk.Text = "ZONE"
    end
    local bar = mh:FindFirstChild("Health")
    if not bar then return end
    local fill = bar:FindFirstChild("Frame")
    if fill then
        local gr = fill:FindFirstChildOfClass("UIGradient")
        if gr then
            if fill:IsA("Frame") and fill.BackgroundTransparency < 1 then
                rememberUI(fill, "BackgroundColor3")
                fill.BackgroundColor3 = Color3.new(1, 1, 1)
            end
            rememberUI(gr, "Color")
            rememberUI(gr, "Rotation")
            gr.Rotation = 90
            gr.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, PURPLE_TOP),
                ColorSequenceKeypoint.new(1, PURPLE_BOT),
            })
        elseif fill:IsA("Frame") and fill.BackgroundTransparency < 1 then
            rememberUI(fill, "BackgroundColor3")
            fill.BackgroundColor3 = PURPLE_TOP
        end
    end
end

local function applyUI()
    pcall(applyMurasakibaraFlow)
    local hb = hotbar()
    if not hb then return end
    for _, s in ipairs(hb:GetChildren()) do
        if (s.Name == "skill1" or s.Name == "skill2" or s.Name == "skill3" or s.Name == "skill4") and s:IsA("GuiObject") then
            for _, d in ipairs(s:GetDescendants()) do
                if d:IsA("UIStroke") then
                    rememberUI(d, "Enabled")
                    d.Enabled = false
                elseif d.Name == "SelectionObjectClipper" and d:IsA("GuiObject") then
                    rememberUI(d, "Visible")
                    d.Visible = false
                end
            end
        end
        if s.Name == "skill1" and s:IsA("GuiObject") then
            rememberUI(s, "Visible")
            s.Visible = true
            local base = s:FindFirstChild("Base")
            local tn = base and base:FindFirstChild("ToolName")
            local rs = base and base:FindFirstChild("Reuse")
            if tn then
                rememberUI(tn, "Text")
                tn.Text = "Titan Block"
            end
            if rs then
                rememberUI(rs, "Text")
                rememberUI(rs, "Visible")
                rs.Text = "Block"
                rs.Visible = true
            end
        elseif s.Name == "skill2" and s:IsA("GuiObject") then
            rememberUI(s, "Visible")
            s.Visible = true
            local base = s:FindFirstChild("Base")
            local tn = base and base:FindFirstChild("ToolName")
            local rs = base and base:FindFirstChild("Reuse")
            if tn then
                rememberUI(tn, "Text")
                tn.Text = "Fast Reflexes"
            end
            if rs then
                rememberUI(rs, "Text")
                rememberUI(rs, "Visible")
                rs.Text = "Dash"
                rs.Visible = true
            end
        elseif s.Name == "skill3" and s:IsA("GuiObject") then
            rememberUI(s, "Visible")
            s.Visible = true
            local base = s:FindFirstChild("Base")
            local tn = base and base:FindFirstChild("ToolName")
            local rs = base and base:FindFirstChild("Reuse")
            if tn then
                rememberUI(tn, "Text")
                tn.Text = "Thor's Hammer"
            end
            if rs then
                rememberUI(rs, "Text")
                rememberUI(rs, "Visible")
                rs.Text = "Shot"
                rs.Visible = true
            end
        elseif s:IsA("GuiObject") then
            rememberUI(s, "Visible")
            s.Visible = false
            if s:IsA("GuiButton") then
                rememberUI(s, "Active")
                s.Active = false
            end
            local base = s:FindFirstChild("Base")
            if base and base:IsA("GuiButton") then
                rememberUI(base, "Active")
                base.Active = false
            end
        end
    end
end

local function syncCooldownUI()
    local hb = hotbar()
    local s1 = hb and hb:FindFirstChild("skill1")
    local cd = s1 and s1:FindFirstChild("Cooldown")
    if not cd or not cd:IsA("GuiObject") then return end
    rememberUI(cd, "Visible")
    rememberUI(cd, "Size")
    local now = os.clock()
    if TITAN_BLOCK_CD > 0 and now < titanCdEnd then
        local rem = math.clamp((titanCdEnd - now) / TITAN_BLOCK_CD, 0, 1)
        cd.Visible = true
        cd.Size = UDim2.new(1, 0, -rem, 0)
    else
        cd.Visible = false
    end
    local s2 = hb:FindFirstChild("skill2")
    local cd2 = s2 and s2:FindFirstChild("Cooldown")
    if cd2 and cd2:IsA("GuiObject") then
        rememberUI(cd2, "Visible")
        rememberUI(cd2, "Size")
        if REFLEX_CD > 0 and now < reflexCdEnd then
            local rem = math.clamp((reflexCdEnd - now) / REFLEX_CD, 0, 1)
            cd2.Visible = true
            cd2.Size = UDim2.new(1, 0, -rem, 0)
        else
            cd2.Visible = false
        end
    end
    local s3 = hb:FindFirstChild("skill3")
    local cd3 = s3 and s3:FindFirstChild("Cooldown")
    if cd3 and cd3:IsA("GuiObject") then
        rememberUI(cd3, "Visible")
        rememberUI(cd3, "Size")
        if THOR_CD > 0 and now < thorCdEnd then
            local rem = math.clamp((thorCdEnd - now) / THOR_CD, 0, 1)
            cd3.Visible = true
            cd3.Size = UDim2.new(1, 0, -rem, 0)
        else
            cd3.Visible = false
        end
    end
end

local cfPk = Packets.clientCFrame or Packets.bytenet_clientCFrame
local fbPk = Packets.findBall or Packets.bytenet_findBall
local origCfSend = cfPk and cfPk.send
local aimOverrideDir = nil
local aimOverrideCamCF = nil
local aimOverrideUntil = 0
if origCfSend then
    pcall(function()
        cfPk.send = function(payload, ...)
            if not disabled and aimOverrideDir and aimOverrideCamCF and os.clock() < aimOverrideUntil then
                return origCfSend({
                    adjustedDirection = aimOverrideDir,
                    camCFrame = aimOverrideCamCF,
                }, ...)
            end
            return origCfSend(payload, ...)
        end
    end)
    table.insert(restore, function()
        pcall(function()
            cfPk.send = origCfSend
        end)
    end)
end

local function sendAimPacket(root, aimDir, originPos)
    if not cfPk or not root then return end
    local upVec = math.abs(aimDir.Y) > 0.98 and Vector3.new(0, 0, 1) or Vector3.yAxis
    local eye = (originPos or root.Position) + Vector3.new(0, 1.5, 0)
    local camCf = CFrame.lookAt(eye, eye + aimDir, upVec)
    aimOverrideDir = aimDir
    aimOverrideCamCF = camCf
    aimOverrideUntil = math.max(aimOverrideUntil, os.clock() + 0.25)
    local sender = origCfSend or cfPk.send
    if sender then
        pcall(function()
            sender({
                adjustedDirection = aimDir,
                camCFrame = camCf,
            })
        end)
    end
    local st = root.Parent and root.Parent:FindFirstChild("state")
    if st then
        local cVal = st:FindFirstChild("camCF")
        local hVal = st:FindFirstChild("hrpCF")
        local aVal = st:FindFirstChild("adjustedDirection")
        if cVal and cVal:IsA("CFrameValue") then cVal.Value = camCf end
        if hVal and hVal:IsA("CFrameValue") then hVal.Value = root.CFrame end
        if aVal and aVal:IsA("Vector3Value") then aVal.Value = aimDir end
    end
end

local volleyCleanEnd = 0
local volleyCleanRunning = false
local function clearVolleyStun(char)
    if not char or not char.Parent then return end
    local st = char:FindFirstChild("state")
    if st then
        for _, vn in ipairs({ "stun", "actived", "knockback", "ragdoll" }) do
            local v = st:FindFirstChild(vn)
            if v and v:IsA("BoolValue") and v.Value then
                v.Value = false
            end
        end
    end
    if not thorActive and not blinkBusy then
        char:SetAttribute("cantgetball", false)
    end
    char:SetAttribute("disableRotate", false)
    local pc = char:FindFirstChild("PlayerControl")
    if pc and pc:IsA("BoolValue") and not pc.Value then
        pc.Value = true
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.PlatformStand = false
        if hum.WalkSpeed < 16 then
            hum.WalkSpeed = 30
        end
    end
end

local function fireVolley(powOverride)
    if not usePk or not usePk.send then return end
    pcall(function()
        local buf = buffer.create(1)
        local pow = math.clamp(powOverride or 55, 1, 127)
        buffer.writei8(buf, 0, pow)
        usePk.send({ "volley", false, buf })
    end)
    volleyCleanEnd = os.clock() + 0.6
    clearVolleyStun(plr.Character)
    if not volleyCleanRunning then
        volleyCleanRunning = true
        task.spawn(function()
            while not disabled and os.clock() < volleyCleanEnd do
                clearVolleyStun(plr.Character)
                RunService.Heartbeat:Wait()
            end
            volleyCleanRunning = false
        end)
    end
end

local function getServerBall()
    local cfb = RS:FindFirstChild("CFBall")
    if cfb and cfb:IsA("CFrameValue") then
        local vv = cfb:FindFirstChild("velocity")
        local vel = (vv and vv:IsA("Vector3Value")) and vv.Value or Vector3.zero
        return cfb.Value.Position, vel, true
    end
    for _, ch in ipairs(workspace.Terrain:GetChildren()) do
        if ch.Name == "Ball" and ch:IsA("BasePart") then
            local ok, v = pcall(function() return ch.AssemblyLinearVelocity end)
            return ch.Position, (ok and typeof(v) == "Vector3") and v or Vector3.zero, false
        end
    end
    return nil, nil, false
end

local blinkBusy = false
local blinkCleanupFn = nil

local function replicatedBlinkVolley(char, root, hum, targetPos, aimDir, pow)
    if disabled or blinkBusy or not char or not root or not root.Parent then return end
    blinkBusy = true
    char:SetAttribute("cantgetball", true)

    local saveRootCF = root.CFrame
    local origVel = root.AssemblyLinearVelocity
    local cam = workspace.CurrentCamera
    local saveCamCF = cam and cam.CFrame
    local oldCamType = cam and cam.CameraType
    local aimFlat = flat(aimDir)
    local yaw = aimFlat.Magnitude > 0.05 and math.atan2(-aimFlat.X, -aimFlat.Z) or select(2, saveRootCF:ToOrientation())

    local ping = 0
    pcall(function() ping = plr:GetNetworkPing() end)
    local holdTime = math.clamp(ping + 0.06, 0.06, 0.14)

    local savedTrans = {}
    local savedHl = {}
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") then
            savedTrans[d] = d.LocalTransparencyModifier
            d.LocalTransparencyModifier = 1
        elseif d:IsA("Highlight") then
            savedHl[d] = d.Enabled
            d.Enabled = false
        elseif d:IsA("SelectionBox") then
            savedHl[d] = d.Visible
            d.Visible = false
        end
    end

    local invisTrack = nil
    pcall(function()
        local an = hum and (hum:FindFirstChildOfClass("Animator") or hum)
        if an then
            local a = Instance.new("Animation")
            a.AnimationId = INVIS_ANIM_ID
            local tr = an:LoadAnimation(a)
            tr.Priority = Enum.AnimationPriority.Action4
            tr.Looped = true
            tr:Play(0)
            tr.TimePosition = 0
            tr:AdjustSpeed(0)
            invisTrack = tr
        end
    end)

    local AIM_SET = "MuraAimSet"
    local CAM_LOCK = "MuraCamLock"
    pcall(function() RunService:UnbindFromRenderStep(AIM_SET) end)
    pcall(function() RunService:UnbindFromRenderStep(CAM_LOCK) end)
    aimOverrideDir = aimDir
    aimOverrideUntil = os.clock() + holdTime + 0.30
    sendAimPacket(root, aimDir, targetPos)
    if cam and saveCamCF then
        cam.CameraType = Enum.CameraType.Scriptable
        RunService:BindToRenderStep(AIM_SET, Enum.RenderPriority.Camera.Value - 1, function()
            if cam and aimOverrideCamCF then cam.CFrame = aimOverrideCamCF end
            if root.Parent and aimOverrideDir then
                sendAimPacket(root, aimOverrideDir, root.Position)
            end
        end)
        RunService:BindToRenderStep(CAM_LOCK, Enum.RenderPriority.Last.Value, function()
            if cam and saveCamCF then cam.CFrame = saveCamCF end
        end)
    end

    local cleaned = false
    local function cleanupBlink()
        if cleaned then return end
        cleaned = true
        pcall(function() RunService:UnbindFromRenderStep(AIM_SET) end)
        pcall(function() RunService:UnbindFromRenderStep(CAM_LOCK) end)
        if cam and oldCamType then
            cam.CameraType = oldCamType
            if saveCamCF then cam.CFrame = saveCamCF end
        end
        if root and root.Parent then
            root.CFrame = saveRootCF
            root.AssemblyLinearVelocity = origVel
        end
        if invisTrack then
            pcall(function()
                invisTrack:Stop(0)
                invisTrack:Destroy()
            end)
        end
        for d, v in pairs(savedTrans) do
            if d and d.Parent then d.LocalTransparencyModifier = v end
        end
        for d, v in pairs(savedHl) do
            if d and d.Parent then
                if d:IsA("Highlight") then d.Enabled = v else d.Visible = v end
            end
        end
        if blinkCleanupFn == cleanupBlink then blinkCleanupFn = nil end
        blinkBusy = false
        if char and char.Parent and not thorActive then
            char:SetAttribute("cantgetball", false)
        end
    end
    blinkCleanupFn = cleanupBlink

    local ok, err = pcall(function()
        local holdEnd = os.clock() + holdTime
        while not disabled and root.Parent and os.clock() < holdEnd do
            local bPos, bVel = getServerBall()
            local curTarget = targetPos
            if bPos then
                curTarget = bPos + (bVel or Vector3.zero) * 0.04
            end
            root.CFrame = CFrame.new(curTarget) * CFrame.Angles(0, yaw, 0)
            root.AssemblyLinearVelocity = Vector3.zero
            sendAimPacket(root, aimDir, curTarget)
            RunService.Heartbeat:Wait()
        end

        if disabled or not root.Parent then return end
        sendAimPacket(root, aimDir, root.Position)
        for _ = 1, 6 do
            fireVolley(pow)
        end
        RunService.Heartbeat:Wait()
        if disabled or not root.Parent then return end
        sendAimPacket(root, aimDir, root.Position)
        for _ = 1, 6 do
            fireVolley(pow)
        end
    end)
    if not ok then dbg("replicatedBlinkVolley err:", err) end
    cleanupBlink()
end

local function getLooseBallVel(bPart)
    if not bPart or not bPart.Parent then return nil end
    local ok, v = pcall(function() return bPart.AssemblyLinearVelocity end)
    if ok and typeof(v) == "Vector3" then return v end
    return nil
end

local function findLooseBalls()
    local list = {}
    for _, ch in ipairs(workspace.Terrain:GetChildren()) do
        if ch.Name == "Ball" and ch:IsA("BasePart") then
            table.insert(list, ch)
        end
    end
    return list
end

local function onTitanBlock()
    if disabled then return end
    if titanActive and stopActiveTitan then
        stopActiveTitan()
    end
    local now = os.clock()
    if now < titanCdEnd then return end

    local char = plr.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not root or not hum or hum.Health <= 0 then return end

    titanCdEnd = now + TITAN_BLOCK_CD
    titanActive = true
    local startedAt = now
    local volleyCooldownUntil = 0
    local volleyCount = 0
    local volleyWatchVel = nil
    local volleyWatchUntil = 0
    local blocked = false

    pcall(function()
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
        local vel = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(vel.X, math.max(vel.Y, TITAN_JUMP_POWER), vel.Z)
    end)
    pcall(function()
        local anim = hum:FindFirstChildOfClass("Animator") or hum
        local a = Instance.new("Animation")
        a.AnimationId = REO_SERPENT_HEADER_ANIM
        local tr = anim:LoadAnimation(a)
        tr.Priority = Enum.AnimationPriority.Action4
        tr:Play(0.05, 1, 1.15)
        task.delay(TITAN_DURATION, function()
            pcall(function() tr:Stop(0.1) end)
            pcall(function() a:Destroy() end)
        end)
    end)
    dbg("Titan Block activated")

    local hbConn, terrainConn, cfConn, fxConn
    local function suppressBlindFX(inst)
        if not titanActive then return end
        if inst:IsA("ColorCorrectionEffect") or inst:IsA("BloomEffect") or inst:IsA("BlurEffect") or inst:IsA("SunRaysEffect") then
            pcall(function() inst.Enabled = false end)
        end
    end
    for _, d in ipairs(Lighting:GetChildren()) do
        if (d:IsA("ColorCorrectionEffect") and d.Brightness > 0.25) or (d:IsA("BloomEffect") and d.Intensity > 1) then
            pcall(function() d.Enabled = false end)
        end
    end
    fxConn = Lighting.ChildAdded:Connect(suppressBlindFX)

    local function stopTitanBlock()
        if not titanActive then return end
        titanActive = false
        if stopActiveTitan == stopTitanBlock then stopActiveTitan = nil end
        if hbConn then hbConn:Disconnect(); hbConn = nil end
        if terrainConn then terrainConn:Disconnect(); terrainConn = nil end
        if cfConn then cfConn:Disconnect(); cfConn = nil end
        if fxConn then fxConn:Disconnect(); fxConn = nil end
    end
    stopActiveTitan = stopTitanBlock

    local function tryBlockBall()
        if disabled or not titanActive or blocked or not root.Parent then return end
        if (char:GetAttribute("cantgetball") and not blinkBusy) or char:GetAttribute("InMarble") then return end

        local bPos, bVel = getServerBall()
        if not bPos then return end
        local t = os.clock()
        local horizDist = flat(bPos - root.Position).Magnitude

        if volleyWatchVel and volleyWatchVel.Magnitude > 8 and t <= volleyWatchUntil and bVel and bVel.Magnitude > 8 and horizDist <= 16 then
            if volleyWatchVel.Unit:Dot(bVel.Unit) < 0.15 or (bVel - volleyWatchVel).Magnitude > 36 then
                blocked = true
                dbg("Titan Block: shot blocked")
                stopTitanBlock()
                return
            end
        end

        local vertDist = math.abs(bPos.Y - root.Position.Y)
        local leadPos = bPos + (bVel or Vector3.zero) * 0.04
        local leadHorizDist = flat(leadPos - root.Position).Magnitude
        if (horizDist > TITAN_RADIUS and leadHorizDist > TITAN_RADIUS) or vertDist > TITAN_MAX_HEIGHT then return end

        if not blinkBusy and (t - volleyCooldownUntil) >= 0.18 then
            volleyCooldownUntil = t
            volleyWatchVel = bVel
            volleyWatchUntil = t + 0.35

            local aimFlat = flat(leadPos - root.Position)
            local fwd = aimFlat.Magnitude > 0.1 and aimFlat.Unit or flat(root.CFrame.LookVector).Unit
            local airDir = Vector3.new(fwd.X, 0.35, fwd.Z).Unit
            local atPeak = hum.FloorMaterial == Enum.Material.Air and math.abs(root.AssemblyLinearVelocity.Y) <= 22
            local vPow = atPeak and 127 or 55
            task.spawn(replicatedBlinkVolley, char, root, hum, leadPos, airDir, vPow)
        end
    end

    cfConn = RS.ChildAdded:Connect(function(ch)
        if ch.Name == "CFBall" and titanActive and not disabled then
            volleyCooldownUntil = 0
            tryBlockBall()
        end
    end)

    terrainConn = workspace.Terrain.ChildAdded:Connect(function(ch)
        if ch.Name == "Ball" and ch:IsA("BasePart") and titanActive and not disabled then
            volleyCooldownUntil = 0
            tryBlockBall()
        end
    end)

    hbConn = RunService.Heartbeat:Connect(function()
        local nowT = os.clock()
        local elapsed = nowT - startedAt
        if disabled or not titanActive or not root.Parent or elapsed >= TITAN_DURATION then
            stopTitanBlock()
            return
        end
        if elapsed >= 0.55 and root.AssemblyLinearVelocity.Y <= 0 and hum.FloorMaterial ~= Enum.Material.Air then
            stopTitanBlock()
            return
        end
        tryBlockBall()
    end)
end

local function findBallCarrierPos(myChar)
    local chars = workspace:FindFirstChild("characters")
    if chars then
        for _, ch in ipairs(chars:GetChildren()) do
            if ch ~= myChar and ch:FindFirstChild("Ball") then
                local r = ch:FindFirstChild("HumanoidRootPart")
                if r then return r.Position end
            end
        end
    end
    local loose = findLooseBalls()[1]
    return loose and loose.Position or nil
end

local function onFastReflexes()
    if disabled or reflexActive then return end
    local now = os.clock()
    if now < reflexCdEnd then return end
    local char = plr.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not char or not root then return end
    if char:FindFirstChild("Ball") then return end

    local targetPos = findBallCarrierPos(char)
    local dir = targetPos and flat(targetPos - root.Position) or flat(root.CFrame.LookVector)
    if dir.Magnitude < 0.05 then dir = Vector3.new(0, 0, -1) end
    dir = dir.Unit

    reflexCdEnd = now + REFLEX_CD
    reflexActive = true
    local startedAt = now
    local runDur = 0.85
    local hum = char:FindFirstChildOfClass("Humanoid")
    local origSpeed = hum and hum.WalkSpeed or 30
    if hum then hum.WalkSpeed = math.max(origSpeed, 48) end
    pcall(function()
        local anim = hum and (hum:FindFirstChildOfClass("Animator") or hum)
        if anim then
            local a = Instance.new("Animation")
            a.AnimationId = SHIDOU_RUN_ANIM
            local tr = anim:LoadAnimation(a)
            tr.Priority = Enum.AnimationPriority.Action4
            tr:Play(0.05, 1, 1.0)
            task.delay(runDur, function()
                pcall(function() tr:Stop(0.1) end)
                pcall(function() a:Destroy() end)
            end)
        end
    end)
    dbg("Fast Reflexes activated")

    local conn
    conn = RunService.Heartbeat:Connect(function()
        if disabled or not root.Parent or not hum or (os.clock() - startedAt) >= runDur then
            reflexActive = false
            if hum and hum.Parent then hum.WalkSpeed = origSpeed end
            if conn then conn:Disconnect() end
            return
        end
        local tPos = findBallCarrierPos(char) or (root.Position + dir * 20)
        local d = flat(tPos - root.Position)
        d = d.Magnitude > 0.1 and d.Unit or dir
        local prog = math.clamp((os.clock() - startedAt) / runDur, 0, 1)
        local spd = 65 + (145 - 65) * ((1 - prog) ^ 2)
        root.AssemblyLinearVelocity = Vector3.new(d.X * spd, root.AssemblyLinearVelocity.Y, d.Z * spd)
        root.CFrame = CFrame.lookAt(root.Position, root.Position + d)
    end)
end

local cachedGoalPos = nil
local function findEnemyGoalPos(myChar, root)
    if cachedGoalPos then return cachedGoalPos end
    local myTeam = myChar:GetAttribute("Team") or (plr.Team and plr.Team.Name)
    local map = workspace:FindFirstChild("map")
    local aGoal = map and map:FindFirstChild("Agoal")
    local bGoal = map and map:FindFirstChild("Bgoal")
    if aGoal and bGoal and aGoal:IsA("BasePart") and bGoal:IsA("BasePart") then
        cachedGoalPos = (myTeam == "A" or myTeam == "Home") and bGoal.Position or aGoal.Position
        return cachedGoalPos
    end
    local a = Vector3.new(-536.442, 9.074, 1719.926)
    local b = Vector3.new(-536.657, 8.749, 827.583)
    cachedGoalPos = (myTeam == "A" or myTeam == "Home") and b or a
    return cachedGoalPos
end

local thorStopFn = nil
local function onThorsHammer()
    if disabled then return end
    if thorActive then
        if thorStopFn then thorStopFn() end
        return
    end
    local now = os.clock()
    if now < thorCdEnd then return end
    local char = plr.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not root or not hum then return end
    if not char:FindFirstChild("Ball") then dbg("Thor's Hammer: no ball"); return end

    local goalPos = findEnemyGoalPos(char, root)
    local gDist = flat(root.Position - goalPos).Magnitude
    if gDist > THOR_RANGE then dbg("Thor's Hammer: too far from goal", math.floor(gDist)); return end

    thorCdEnd = now + THOR_CD
    thorActive = true
    local startedAt = now
    local _, startYaw = root.CFrame:ToOrientation()
    local hoverX = root.Position.X
    local hoverZ = root.Position.Z
    local hoverY = root.Position.Y + 14
    local lastBurst = 0
    dbg("Thor's Hammer activated")

    local cam = workspace.CurrentCamera
    local saveCamCF = cam and cam.CFrame
    local oldCamType = cam and cam.CameraType
    local THOR_AIM = "ThorAimSet"
    local THOR_CAM = "ThorCamLock"
    pcall(function() RunService:UnbindFromRenderStep(THOR_AIM) end)
    pcall(function() RunService:UnbindFromRenderStep(THOR_CAM) end)

    aimOverrideDir = Vector3.new(0, 1, 0)
    aimOverrideUntil = now + 1.6
    sendAimPacket(root, Vector3.new(0, 1, 0))

    if cam and saveCamCF then
        cam.CameraType = Enum.CameraType.Scriptable
        RunService:BindToRenderStep(THOR_AIM, Enum.RenderPriority.Camera.Value - 1, function()
            if cam and aimOverrideCamCF then cam.CFrame = aimOverrideCamCF end
            if root.Parent and aimOverrideDir then
                sendAimPacket(root, aimOverrideDir, root.Position)
            end
        end)
        RunService:BindToRenderStep(THOR_CAM, Enum.RenderPriority.Last.Value, function()
            if cam and saveCamCF then cam.CFrame = saveCamCF end
        end)
    end

    pcall(function()
        local vel = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(vel.X, 78, vel.Z)
        if usePk and usePk.send then
            usePk.send({ "kick", 22, false, vector.create(0, 1, 0), "basicShot" })
        end
        char:SetAttribute("cantgetball", true)
    end)

    local conn
    local function stopThor()
        if not thorActive then return end
        thorActive = false
        if thorStopFn == stopThor then thorStopFn = nil end
        if conn then conn:Disconnect(); conn = nil end
        pcall(function() RunService:UnbindFromRenderStep(THOR_AIM) end)
        pcall(function() RunService:UnbindFromRenderStep(THOR_CAM) end)
        if cam and oldCamType then
            cam.CameraType = oldCamType
            if saveCamCF then cam.CFrame = saveCamCF end
        end
        aimOverrideDir = nil
        aimOverrideCamCF = nil
        aimOverrideUntil = 0
        pcall(function()
            if char and char.Parent and not blinkBusy then
                char:SetAttribute("cantgetball", false)
            end
        end)
        pcall(function() if root and root.Parent then root.Anchored = false end end)
    end
    thorStopFn = stopThor

    conn = RunService.Heartbeat:Connect(function()
        if disabled or not thorActive or not root.Parent then
            stopThor()
            return
        end
        local nowT = os.clock()
        local elapsed = nowT - startedAt
        local bPos, bVel = getServerBall()

        if elapsed >= 0.95 then
            if conn then conn:Disconnect(); conn = nil end
            local savedCF = root.CFrame
            local toGoal = flat(goalPos - root.Position)
            local gd = toGoal.Magnitude > 0.1 and toGoal.Unit or flat(root.CFrame.LookVector).Unit
            local goalDir = Vector3.new(gd.X, 0.08, gd.Z).Unit
            local blinkPos = goalPos - gd * 6 + Vector3.new(0, 2, 0)
            local goalYaw = math.atan2(-gd.X, -gd.Z)
            aimOverrideDir = goalDir
            aimOverrideUntil = nowT + 0.30
            root.CFrame = CFrame.new(blinkPos) * CFrame.Angles(0, goalYaw, 0)
            sendAimPacket(root, goalDir, blinkPos)
            for _ = 1, 6 do
                fireVolley(105)
            end
            if usePk and usePk.send then
                pcall(function()
                    usePk.send({ "kick", 100, false, vector.create(goalDir.X, goalDir.Y, goalDir.Z), "basicShot" })
                end)
            end
            RunService.Heartbeat:Wait()
            if root and root.Parent then
                root.CFrame = savedCF
            end
            stopThor()
            return
        end

        local spinAlpha = (elapsed / 0.45) % 1
        local curYaw = startYaw + spinAlpha * math.pi * 2
        local spinDir = Vector3.new(-math.sin(curYaw), 0.05, -math.cos(curYaw)).Unit

        if elapsed >= 0.14 or bPos ~= nil then
            if not root.Anchored then
                root.AssemblyLinearVelocity = Vector3.zero
                root.Anchored = true
            end
            local targetRootPos = bPos
                and Vector3.new(bPos.X, math.max(bPos.Y - 1.8, hoverY - 2), bPos.Z)
                or Vector3.new(hoverX, hoverY, hoverZ)
            root.CFrame = CFrame.new(targetRootPos) * CFrame.Angles(0, curYaw, 0)
        end

        if bPos and (nowT - lastBurst) >= 0.06 then
            lastBurst = nowT
            aimOverrideDir = spinDir
            aimOverrideUntil = nowT + 0.30
            sendAimPacket(root, spinDir, bPos - Vector3.new(0, 1.5, 0))
            fireVolley(1)
            fireVolley(1)
        end
    end)
end

local thorRangePart = nil
local function updateThorRangeVisual(char, root)
    if disabled or not char or not root then return end
    if not thorRangePart or not thorRangePart.Parent then
        local p = Instance.new("Part")
        p.Name = "ThorHammerRange"
        p.Shape = Enum.PartType.Cylinder
        p.Anchored = true
        p.CanCollide = false
        p.CanQuery = false
        p.CanTouch = false
        p.Material = Enum.Material.Neon
        p.Color = PURPLE_TOP
        p.Transparency = 0.72
        p.Size = Vector3.new(0.4, THOR_RANGE * 2, THOR_RANGE * 2)
        p.Parent = workspace
        thorRangePart = p
        local gp = findEnemyGoalPos(char, root)
        p.CFrame = CFrame.new(gp.X, root.Position.Y - 2.5, gp.Z) * CFrame.Angles(0, 0, math.rad(90))
        dbg("Thor's Hammer goalPos =", gp)
    end
end

local function disable()
    if disabled then return end
    disabled = true
    titanActive = false
    if blinkCleanupFn then blinkCleanupFn() end
    if thorStopFn then thorStopFn() end
    pcall(function() RunService:UnbindFromRenderStep("MuraAimSet") end)
    pcall(function() RunService:UnbindFromRenderStep("MuraCamLock") end)
    pcall(function() RunService:UnbindFromRenderStep("ThorAimSet") end)
    pcall(function() RunService:UnbindFromRenderStep("ThorCamLock") end)
    aimOverrideDir = nil
    aimOverrideCamCF = nil
    aimOverrideUntil = 0
    if thorRangePart and thorRangePart.Parent then
        pcall(function() thorRangePart:Destroy() end)
        thorRangePart = nil
    end
    pcall(function()
        local ch = plr.Character
        local r = ch and ch:FindFirstChild("HumanoidRootPart")
        local h = ch and ch:FindFirstChildOfClass("Humanoid")
        if r then
            r.Anchored = false
            local _, ry = r.CFrame:ToOrientation()
            r.CFrame = CFrame.new(r.Position) * CFrame.Angles(0, ry, 0)
        end
        if ch then ch:SetAttribute("cantgetball", false) end
        if h then h.AutoRotate = true end
    end)
    pcall(function() CAS:UnbindAction(ACTION) end)
    pcall(function() CAS:UnbindAction(ACTION .. "Off") end)
    for _, c in ipairs(conns) do
        pcall(function() c:Disconnect() end)
    end
    for inst, props in pairs(savedUI) do
        if inst and inst.Parent then
            for prop, val in pairs(props) do
                pcall(function() inst[prop] = val end)
            end
        end
    end
    for _, fn in ipairs(restore) do
        pcall(fn)
    end
    if getgenv and getgenv().__MurasakibaraOff == disable then
        getgenv().__MurasakibaraOff = nil
    end
    dbg("disabled")
end

if getgenv then getgenv().__MurasakibaraOff = disable end

applyUI()
table.insert(conns, RunService.Heartbeat:Connect(function()
    if disabled then return end
    pcall(applyUI)
    pcall(syncCooldownUI)
    pcall(function()
        local ch = plr.Character
        local r = ch and ch:FindFirstChild("HumanoidRootPart")
        if ch and r then
            updateThorRangeVisual(ch, r)
        end
    end)
    if not titanActive and not thorActive and os.clock() >= titanCdEnd then
        local char = plr.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if root and not char:GetAttribute("cantgetball") and not char:GetAttribute("InMarble") then
            local bPos, bVel = getServerBall()
            if bPos then
                local dy = bPos.Y - root.Position.Y
                if dy >= TITAN_AUTO_MIN_HEIGHT and dy <= TITAN_MAX_HEIGHT and flat(bPos - root.Position).Magnitude <= TITAN_RADIUS then
                    if bVel and bVel.Magnitude >= TITAN_AUTO_MIN_SPEED then
                        onTitanBlock()
                    end
                end
            end
        end
    end
end))
table.insert(conns, plr.CharacterAdded:Connect(function()
    task.wait(0.25)
    if not disabled then applyUI() end
end))

CAS:BindActionAtPriority(ACTION, function(_, state, input)
    if state == Enum.UserInputState.Begin then
        if input.KeyCode == Enum.KeyCode.One then
            onTitanBlock()
        elseif input.KeyCode == Enum.KeyCode.Two then
            onFastReflexes()
        elseif input.KeyCode == Enum.KeyCode.Three then
            onThorsHammer()
        end
    end
    return Enum.ContextActionResult.Sink
end, false, Enum.ContextActionPriority.High.Value + 100,
    Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.G, Enum.KeyCode.T)

CAS:BindActionAtPriority(ACTION .. "Off", function(_, state, input)
    if state == Enum.UserInputState.Begin and input.KeyCode == Enum.KeyCode.F4 then
        disable()
    end
    return Enum.ContextActionResult.Pass
end, false, Enum.ContextActionPriority.High.Value + 100, Enum.KeyCode.F4)

dbg("Murasakibara loaded (1 = Titan Block, 2 = Fast Reflexes, 3 = Thor's Hammer, F4 = disable)")
