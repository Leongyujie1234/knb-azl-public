-- Always-on Yukimiya Ult/Flow ("Pacifist") shot predictor line (exact EvoHub yukimiya_flow physics).
-- F4 = disable & clean up. Re-executing auto-cleans the previous instance.

if getgenv and getgenv().__YukiPacifistLineOff then
    pcall(getgenv().__YukiPacifistLineOff)
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local plr = Players.LocalPlayer

local CFG = {
    V0 = 493.05,
    Gravity = -264.98,
    DragK = 1.7084,
    FirstBounceRestitution = 0.4809,
    WaveInitYaw = -0.1177,
    WaveAmp = -6.0456,
    WaveOmega = 6.9603,
    WavePhase = 1.6388,
    SpawnYOffset = -1.4,
    SpawnForward = 6.93,
    SpawnRight = 1.08,
    MaxTime = 1.05,
    ElevTable = {
        { -0.850, 0.2056 },
        { -0.700, 0.2050 },
        { -0.550, 0.2052 },
        { -0.450, 0.2053 },
        { -0.350, 0.2032 },
        { -0.250, 0.2058 },
        { -0.200, 0.2038 },
        { -0.150, 0.2042 },
        { -0.100, 0.2044 },
        { -0.050, 0.2071 },
        {  0.000, 0.2058 },
        {  0.050, 0.2049 },
        {  0.100, 0.2552 },
        {  0.160, 0.3079 },
        {  0.240, 0.3909 },
        {  0.340, 0.4139 },
        {  0.460, 0.4144 },
        {  0.600, 0.4134 },
        {  0.760, 0.4131 },
        {  0.920, 0.4124 },
    },
    LineColor = Color3.fromRGB(255, 140, 0),
    SecondaryColor = Color3.fromRGB(255, 220, 90),
    LandingMarkerColor = Color3.fromRGB(255, 180, 40),
    GoalColor = Color3.fromRGB(0, 255, 90),
    TopBinColor = Color3.fromRGB(255, 215, 0),
}

local MAX_POINTS = 50
local LINE_THICKNESS = 0.20
local LINE_TRANSPARENCY = 0.20
local LANDING_SIZE = Vector3.new(2.3, 0.15, 2.3)
local HIDDEN_CF = CFrame.new(0, -500, 0)
local LANDING_ROT = CFrame.Angles(0, 0, math.rad(90))
local GROUND_LEVEL = 0.85
local STEP_DT = 1 / 240
local EXACT_DECAY = math.exp(-CFG.DragK * STEP_DT)

local GOAL_FALLBACK_A = {
    cf = CFrame.new(-536.442, 8.624, 1719.926),
    half = Vector3.new(30, 8, 5),
}
local GOAL_FALLBACK_B = {
    cf = CFrame.new(-536.657, 8.299, 827.583),
    half = Vector3.new(30, 8, 5),
}

local v3_new = Vector3.new
local cf_new = CFrame.new
local cf_lookAt = CFrame.lookAt
local m_abs = math.abs
local m_sin = math.sin
local m_cos = math.cos
local m_sqrt = math.sqrt
local m_exp = math.exp

local disabled = false
local conns = {}
local pointsBuf = table.create(MAX_POINTS)
local partPool = table.create(MAX_POINTS)
local partTrans = table.create(MAX_POINTS, 1)
local baseColors = table.create(MAX_POINTS)
local visibleSegCount = 0
local landingVisible = false
local lastColorState = ""

local model = Instance.new("Model")
model.Name = "YukimiyaPacifistLine"
model.Parent = Workspace.CurrentCamera or Workspace

for i = 1, MAX_POINTS do
    local t = (i - 1) / (MAX_POINTS - 1)
    baseColors[i] = CFG.LineColor:Lerp(CFG.SecondaryColor, t)
    local p = Instance.new("Part")
    p.Name = "Trace_" .. i
    p.Anchored = true
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.CastShadow = false
    p.Material = Enum.Material.Neon
    p.Color = baseColors[i]
    p.Transparency = 1
    p.Size = v3_new(LINE_THICKNESS, LINE_THICKNESS, 1)
    p.CFrame = HIDDEN_CF
    p.Parent = model
    partPool[i] = p
end

local landingMarker = Instance.new("Part")
landingMarker.Name = "LandingMarker"
landingMarker.Anchored = true
landingMarker.CanCollide = false
landingMarker.CanQuery = false
landingMarker.CanTouch = false
landingMarker.CastShadow = false
landingMarker.Material = Enum.Material.Neon
landingMarker.Shape = Enum.PartType.Cylinder
landingMarker.Color = CFG.LandingMarkerColor
landingMarker.Size = LANDING_SIZE
landingMarker.Transparency = 1
landingMarker.CFrame = HIDDEN_CF
landingMarker.Parent = model

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
local barrierPart = nil
local goalA = nil
local goalB = nil
local lastMapCheck = -10

local function ensureMap(now)
    if (now - lastMapCheck) < 2.0 then return end
    lastMapCheck = now
    local map = Workspace:FindFirstChild("map")
    if not map then return end
    if not barrierPart or not barrierPart.Parent then
        local bar = map:FindFirstChild("barriar")
        if bar then
            barrierPart = bar
            rayParams.FilterDescendantsInstances = { bar }
        end
    end
    local ga = map:FindFirstChild("Agoal")
    if ga and ga:IsA("BasePart") then
        goalA = {
            cf = ga.CFrame * cf_new(0, -0.45, 0),
            half = v3_new(ga.Size.X * 0.5 - 2.05, ga.Size.Y * 0.5 - 1.3, ga.Size.Z * 0.5),
        }
    end
    local gb = map:FindFirstChild("Bgoal")
    if gb and gb:IsA("BasePart") then
        goalB = {
            cf = gb.CFrame * cf_new(0, -0.45, 0),
            half = v3_new(gb.Size.X * 0.5 - 2.05, gb.Size.Y * 0.5 - 1.3, gb.Size.Z * 0.5),
        }
    end
end

local function sampleElevation(rawCamY)
    local tbl = CFG.ElevTable
    local n = #tbl
    if rawCamY <= tbl[1][1] then return tbl[1][2] end
    if rawCamY >= tbl[n][1] then return tbl[n][2] end
    for i = 1, n - 1 do
        local a, b = tbl[i], tbl[i + 1]
        if rawCamY >= a[1] and rawCamY <= b[1] then
            local t = (b[1] > a[1]) and ((rawCamY - a[1]) / (b[1] - a[1])) or 0
            return a[2] + (b[2] - a[2]) * t
        end
    end
    return tbl[1][2]
end

local function resolveDirection(hrp)
    local cam = Workspace.CurrentCamera
    local setting = plr:FindFirstChild("setting")
    local camAim = setting and setting:FindFirstChild("camAim")
    local isCamAim = (camAim == nil) or (camAim.Value == true)
    local look
    if isCamAim and cam then
        local _, camYaw = cam.CFrame:ToEulerAnglesYXZ()
        look = CFrame.fromEulerAnglesYXZ(0, camYaw, 0).LookVector
    else
        look = hrp.CFrame.LookVector
    end
    local rawCamY = cam and cam.CFrame.LookVector.Y or 0.05
    local y = sampleElevation(rawCamY)
    local mag = m_sqrt(look.X * look.X + y * y + look.Z * look.Z)
    return v3_new(look.X / mag, y / mag, look.Z / mag)
end

local function getOrigin(hrp, dir, forwardOverride)
    local hMag = m_sqrt(dir.X * dir.X + dir.Z * dir.Z)
    if hMag < 1e-4 then hMag = 1 end
    local fx, fz = dir.X / hMag, dir.Z / hMag
    local fwd = forwardOverride or CFG.SpawnForward
    local side = forwardOverride and 0 or CFG.SpawnRight
    return v3_new(
        hrp.Position.X + fx * fwd - fz * side,
        hrp.Position.Y + CFG.SpawnYOffset,
        hrp.Position.Z + fz * fwd + fx * side
    )
end

local function segmentHitsGoal(p1, p2, goalData)
    local l1 = goalData.cf:PointToObjectSpace(p1)
    local l2 = goalData.cf:PointToObjectSpace(p2)
    local h = goalData.half
    local dx, dy, dz = l2.X - l1.X, l2.Y - l1.Y, l2.Z - l1.Z
    local tmin, tmax = 0, 1

    if m_abs(dx) < 1e-6 then
        if l1.X < -h.X or l1.X > h.X then return nil, false end
    else
        local t1, t2 = (-h.X - l1.X) / dx, (h.X - l1.X) / dx
        if t1 > t2 then t1, t2 = t2, t1 end
        if t1 > tmin then tmin = t1 end
        if t2 < tmax then tmax = t2 end
        if tmin > tmax then return nil, false end
    end

    if m_abs(dy) < 1e-6 then
        if l1.Y < -h.Y or l1.Y > h.Y then return nil, false end
    else
        local t1, t2 = (-h.Y - l1.Y) / dy, (h.Y - l1.Y) / dy
        if t1 > t2 then t1, t2 = t2, t1 end
        if t1 > tmin then tmin = t1 end
        if t2 < tmax then tmax = t2 end
        if tmin > tmax then return nil, false end
    end

    if m_abs(dz) < 1e-6 then
        if l1.Z < -h.Z or l1.Z > h.Z then return nil, false end
    else
        local t1, t2 = (-h.Z - l1.Z) / dz, (h.Z - l1.Z) / dz
        if t1 > t2 then t1, t2 = t2, t1 end
        if t1 > tmin then tmin = t1 end
        if t2 < tmax then tmax = t2 end
        if tmin > tmax then return nil, false end
    end

    local lx = l1.X + dx * tmin
    local ly = l1.Y + dy * tmin
    local isTopBin = (ly >= h.Y * 0.60) or (ly >= h.Y * 0.35 and m_abs(lx) >= h.X * 0.35)
    return p1:Lerp(p2, tmin), isTopBin
end

local function findGoalHit(pointsCount, myTeam)
    local ga = goalA or GOAL_FALLBACK_A
    local gb = goalB or GOAL_FALLBACK_B
    local checkA = (myTeam ~= "A")
    local checkB = (myTeam ~= "B")
    for i = 1, pointsCount - 1 do
        local p1, p2 = pointsBuf[i], pointsBuf[i + 1]
        if checkA then
            local hitA, topA = segmentHitsGoal(p1, p2, ga)
            if hitA then return i, hitA, topA end
        end
        if checkB then
            local hitB, topB = segmentHitsGoal(p1, p2, gb)
            if hitB then return i, hitB, topB end
        end
    end
    return nil, nil, false
end

local function applyColorState(state)
    if state == lastColorState then return end
    lastColorState = state
    if state == "goal" or state == "topbin" then
        local col = (state == "topbin") and CFG.TopBinColor or CFG.GoalColor
        for i = 1, MAX_POINTS do
            partPool[i].Color = col
        end
        landingMarker.Color = col
    else
        for i = 1, MAX_POINTS do
            partPool[i].Color = baseColors[i]
        end
        landingMarker.Color = CFG.LandingMarkerColor
    end
end

local function hideAll()
    for i = 1, visibleSegCount do
        if partTrans[i] ~= 1 then
            local part = partPool[i]
            part.Transparency = 1
            part.CFrame = HIDDEN_CF
            partTrans[i] = 1
        end
    end
    visibleSegCount = 0
    if landingVisible then
        landingMarker.Transparency = 1
        landingMarker.CFrame = HIDDEN_CF
        landingVisible = false
    end
end

local function simulate(startPos, dir)
    local vel = dir * CFG.V0
    local ca0, sa0 = m_cos(CFG.WaveInitYaw), m_sin(CFG.WaveInitYaw)
    local vx = vel.X * ca0 - vel.Z * sa0
    local vy = vel.Y
    local vz = vel.X * sa0 + vel.Z * ca0

    local px, py, pz = startPos.X, startPos.Y, startPos.Z
    local pointsCount = 1
    pointsBuf[1] = startPos

    local curTime = 0
    local bounceLimit = 5
    local firstBounce = true
    local hasBarrier = barrierPart ~= nil
    local totalSteps = math.max(1, math.ceil(CFG.MaxTime / STEP_DT))
    local recordStride = math.max(1, math.ceil(totalSteps / (MAX_POINTS - 1)))
    local stepIdx = 0
    local isWave = true

    while curTime < CFG.MaxTime do
        local rem = CFG.MaxTime - curTime
        local dt = rem < STEP_DT and rem or STEP_DT
        if dt <= 0 then break end
        curTime = curTime + dt
        stepIdx = stepIdx + 1

        local dec = (dt == STEP_DT) and EXACT_DECAY or m_exp(-CFG.DragK * dt)
        vx = vx * dec
        vy = vy * dec + CFG.Gravity * dt
        vz = vz * dec

        local hvx, hvy, hvz = vx, vy, vz
        local bouncedBarrier = false

        if hasBarrier and (hvx ~= 0 or hvz ~= 0) then
            local hit = Workspace:Raycast(v3_new(px, py, pz), v3_new(hvx * dt, hvy * dt, hvz * dt), rayParams)
            if hit then
                local norm = hit.Normal
                local dot = hvx * norm.X + hvz * norm.Z
                if dot < 0 then
                    hvx = hvx - 2 * dot * norm.X
                    hvz = hvz - 2 * dot * norm.Z
                    px = hit.Position.X + norm.X * 0.1
                    py = hit.Position.Y
                    pz = hit.Position.Z + norm.Z * 0.1
                    bouncedBarrier = true
                    if isWave then
                        hvx = hvx * 0.5
                        hvz = hvz * 0.5
                        isWave = false
                    end
                end
            end
        end

        if isWave and (hvx * hvx + hvz * hvz) > 0.01 and py > 0.9 then
            local ang = CFG.WaveAmp * m_sin(curTime * CFG.WaveOmega + CFG.WavePhase) * dt
            local ca, sa = m_cos(ang), m_sin(ang)
            hvx, hvz = hvx * ca - hvz * sa, hvx * sa + hvz * ca
        end

        if not bouncedBarrier then
            px = px + hvx * dt
            py = py + hvy * dt
            pz = pz + hvz * dt
        end

        if py <= GROUND_LEVEL then
            py = GROUND_LEVEL
            if m_abs(hvy) > 0.1 and bounceLimit > 0 then
                bounceLimit = bounceLimit - 1
                local rest = firstBounce and CFG.FirstBounceRestitution or 0.7
                firstBounce = false
                hvy = -hvy * rest
            else
                hvy = 0
            end
            if (hvx * hvx + hvz * hvz) < 0.01 then
                hvx, hvz = 0, 0
            end
        end

        vx, vy, vz = hvx, hvy, hvz

        local velMagSq = vx * vx + vy * vy + vz * vz
        local stopped = (velMagSq < 0.01 and py < 1.85)
        if (stepIdx % recordStride == 0) or curTime >= CFG.MaxTime or stopped then
            pointsCount = pointsCount + 1
            pointsBuf[pointsCount] = v3_new(px, py, pz)
        end
        if pointsCount >= MAX_POINTS or stopped then
            break
        end
    end

    return pointsCount
end

local function update()
    if disabled then return end
    local char = plr.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then
        hideAll()
        return
    end

    if model.Parent ~= (Workspace.CurrentCamera or Workspace) then
        model.Parent = Workspace.CurrentCamera or Workspace
    end

    ensureMap(os.clock())
    local dir = resolveDirection(hrp)
    local startPos = getOrigin(hrp, dir)
    local pointsCount = simulate(startPos, dir)
    pointsBuf[1] = getOrigin(hrp, dir, 1.8)

    if pointsCount < 2 then
        hideAll()
        return
    end

    local myTeam = plr.Team and plr.Team.Name
    if myTeam ~= "A" and myTeam ~= "B" then
        local st = char:FindFirstChild("state")
        local tv = st and st:FindFirstChild("team")
        myTeam = (tv and (tv.Value == "A" or tv.Value == "B")) and tv.Value or nil
    end

    local hitIdx, hitPos, isTopBin = findGoalHit(pointsCount, myTeam)
    if hitIdx and hitPos then
        pointsBuf[hitIdx + 1] = hitPos
        pointsCount = hitIdx + 1
        applyColorState(isTopBin and "topbin" or "goal")
    else
        applyColorState("normal")
    end

    local segCount = pointsCount - 1
    for i = 1, segCount do
        local p1, p2 = pointsBuf[i], pointsBuf[i + 1]
        local dx, dy, dz = p2.X - p1.X, p2.Y - p1.Y, p2.Z - p1.Z
        local dist = m_sqrt(dx * dx + dy * dy + dz * dz)
        local part = partPool[i]
        if dist > 0.02 then
            part.Size = v3_new(LINE_THICKNESS, LINE_THICKNESS, dist)
            part.CFrame = cf_lookAt((p1 + p2) * 0.5, p2)
            if partTrans[i] ~= LINE_TRANSPARENCY then
                part.Transparency = LINE_TRANSPARENCY
                partTrans[i] = LINE_TRANSPARENCY
            end
        elseif partTrans[i] ~= 1 then
            part.Transparency = 1
            partTrans[i] = 1
        end
    end

    for i = segCount + 1, visibleSegCount do
        if partTrans[i] ~= 1 then
            local part = partPool[i]
            part.Transparency = 1
            part.CFrame = HIDDEN_CF
            partTrans[i] = 1
        end
    end
    visibleSegCount = segCount

    local endPos = pointsBuf[pointsCount]
    if endPos then
        landingMarker.CFrame = cf_new(endPos.X, math.max(0.95, endPos.Y), endPos.Z) * LANDING_ROT
        if not landingVisible then
            landingMarker.Transparency = 0.2
            landingVisible = true
        end
    end
end

local function disable()
    if disabled then return end
    disabled = true
    for _, c in ipairs(conns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(conns)
    if model and model.Parent then
        pcall(function() model:Destroy() end)
    end
    if getgenv and getgenv().__YukiPacifistLineOff == disable then
        getgenv().__YukiPacifistLineOff = nil
    end
end

if getgenv then
    getgenv().__YukiPacifistLineOff = disable
end

table.insert(conns, RunService.RenderStepped:Connect(update))
table.insert(conns, UserInputService.InputBegan:Connect(function(input, gp)
    if not gp and input.KeyCode == Enum.KeyCode.F4 then
        disable()
    end
end))
