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
local function sendAimPacket(root, aimDir)
    if not cfPk or not cfPk.send or not root then return end
    local upVec = math.abs(aimDir.Y) > 0.98 and Vector3.new(0, 0, 1) or Vector3.yAxis
    local camCf = CFrame.lookAt(root.Position + Vector3.new(0, 1.5, 0), root.Position + Vector3.new(0, 1.5, 0) + aimDir, upVec)
    pcall(function()
        cfPk.send({
            adjustedDirection = aimDir,
            camCFrame = camCf,
        })
    end)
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
    char:SetAttribute("cantgetball", false)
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

local desyncRestoreCF = nil
local desyncRoot = nil
table.insert(conns, RunService.RenderStepped:Connect(function()
    if desyncRestoreCF and desyncRoot and desyncRoot.Parent then
        desyncRoot.CFrame = desyncRestoreCF
    end
    desyncRestoreCF = nil
    desyncRoot = nil
end))

local function desyncVolleyAt(root, targetPos, dir, pow, useFindBall)
    if not root or not root.Parent then return end
    local realCF = desyncRestoreCF or root.CFrame
    desyncRestoreCF = realCF
    desyncRoot = root
    local aimFlat = flat(dir)
    local yaw = aimFlat.Magnitude > 0.05 and math.atan2(-aimFlat.X, -aimFlat.Z) or select(2, realCF:ToOrientation())
    root.CFrame = CFrame.new(targetPos) * CFrame.Angles(0, yaw, 0)
    if cfPk and cfPk.send then
        local fakeEye = targetPos + Vector3.new(0, 1.5, 0)
        pcall(function()
            cfPk.send({
                adjustedDirection = dir,
                camCFrame = CFrame.lookAt(fakeEye, fakeEye + dir),
            })
        end)
    end
    if useFindBall and fbPk and fbPk.send then
        pcall(function() fbPk.send() end)
    end
    fireVolley(pow)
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

    local hbConn, terrainConn, fxConn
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
        if fxConn then fxConn:Disconnect(); fxConn = nil end
    end
    stopActiveTitan = stopTitanBlock

    local function tryBlockBall(bPart)
        if disabled or not titanActive or blocked or not root.Parent then return end
        if not bPart or not bPart.Parent then return end
        if char:GetAttribute("cantgetball") or char:GetAttribute("InMarble") then return end

        local bPos = bPart.Position
        local bVel = getLooseBallVel(bPart)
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

        if (t - volleyCooldownUntil) >= 0.08 then
            volleyCooldownUntil = t
            volleyWatchVel = bVel
            volleyWatchUntil = t + 0.25

            local aimFlat = flat(leadPos - root.Position)
            local fwd = aimFlat.Magnitude > 0.1 and aimFlat.Unit or flat(root.CFrame.LookVector).Unit
            local airDir = Vector3.new(fwd.X, 0.35, fwd.Z).Unit
            local atPeak = hum.FloorMaterial == Enum.Material.Air and math.abs(root.AssemblyLinearVelocity.Y) <= 22
            local vPow = atPeak and 127 or 55
            desyncVolleyAt(root, leadPos, airDir, vPow, true)
            volleyCooldownUntil = t + 0.08
        end
    end

    terrainConn = workspace.Terrain.ChildAdded:Connect(function(ch)
        if ch.Name == "Ball" and ch:IsA("BasePart") and titanActive and not disabled then
            volleyCooldownUntil = 0
            tryBlockBall(ch)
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
        for _, bPart in ipairs(findLooseBalls()) do
            tryBlockBall(bPart)
        end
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
    local lastFlick = 0
    dbg("Thor's Hammer activated")

    pcall(function()
        local vel = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(vel.X, 85, vel.Z)
        if usePk and usePk.send then
            usePk.send({ "kick", 14, false, vector.create(0, 1, 0), "basicShot" })
        end
    end)

    local conn
    local function stopThor()
        if not thorActive then return end
        thorActive = false
        if thorStopFn == stopThor then thorStopFn = nil end
        if conn then conn:Disconnect(); conn = nil end
        pcall(function() if root and root.Parent then root.Anchored = false end end)
    end
    thorStopFn = stopThor

    conn = RunService.Heartbeat:Connect(function()
        if disabled or not thorActive or not root.Parent then
            stopThor()
            return
        end
        local elapsed = os.clock() - startedAt
        if elapsed >= 0.85 then
            stopThor()
            return
        end
        if elapsed >= 0.20 and not root.Anchored then
            root.AssemblyLinearVelocity = Vector3.zero
            root.Anchored = true
        end
        local spinAlpha = math.clamp(elapsed / 0.45, 0, 1)
        root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, startYaw + spinAlpha * math.pi * 2, 0)
        if (os.clock() - lastFlick) >= 0.03 then
            lastFlick = os.clock()
            local b = findLooseBalls()[1]
            if b then
                local aim = flat(b.Position - root.Position)
                local dir = aim.Magnitude > 0.1 and aim.Unit or flat(root.CFrame.LookVector).Unit
                desyncVolleyAt(root, b.Position, dir, 1, false)
            end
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
    if desyncRestoreCF and desyncRoot and desyncRoot.Parent then
        pcall(function() desyncRoot.CFrame = desyncRestoreCF end)
    end
    desyncRestoreCF = nil
    desyncRoot = nil
    if thorStopFn then thorStopFn() end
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
            for _, bPart in ipairs(findLooseBalls()) do
                local bPos = bPart.Position
                local dy = bPos.Y - root.Position.Y
                if dy >= TITAN_AUTO_MIN_HEIGHT and dy <= TITAN_MAX_HEIGHT and flat(bPos - root.Position).Magnitude <= TITAN_RADIUS then
                    local bVel = getLooseBallVel(bPart)
                    if bVel and bVel.Magnitude >= TITAN_AUTO_MIN_SPEED then
                        onTitanBlock()
                        break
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
