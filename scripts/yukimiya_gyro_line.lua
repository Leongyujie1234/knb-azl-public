-- Always-on Yukimiya normal Gyro Shot + Sword Screw variant lineup predictor (exact EvoHub physics).
-- F4 = disable & clean up. Re-executing auto-cleans the previous instance.

if getgenv and getgenv().__YukiGyroLineOff then
    pcall(getgenv().__YukiGyroLineOff)
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local plr = Players.LocalPlayer

local CFG = {
    V0 = 483.42,
    Gravity = -323.89,
    DragK = 1.9253,
    InitialCurve = 0.2414,
    BoxInitialCurve = 0.2570,
    CurveAccelAbs = 573.6274,
    CurveTimeSec = 0.6424,
    SpawnYOffset = 1.18,
    SpawnForward = 1.8,
    SpawnRight = 0.9029,
    MaxTime = 2.6,
    TailCut = 0.20,
    Box = { Side = 130, Depth = 108, Gravity = 1.94 },
    ElevTable = {
        { -0.850, 0.1405 },
        {  0.050, 0.1405 },
        {  0.125, 0.1405 },
        {  0.141, 0.1405 },
        {  0.156, 0.1443 },
        {  0.201, 0.1896 },
        {  0.216, 0.2024 },
        {  0.231, 0.2193 },
        {  0.306, 0.2882 },
        {  0.367, 0.3410 },
        {  0.427, 0.3913 },
        {  0.503, 0.4486 },
        {  0.578, 0.5004 },
        {  0.638, 0.5394 },
        {  0.699, 0.5739 },
        {  0.759, 0.6060 },
        {  0.819, 0.6340 },
        {  0.834, 0.6453 },
        {  0.849, 0.6538 },
        {  0.865, 0.6593 },
        {  0.880, 0.6676 },
        {  0.895, 0.6727 },
        {  0.910, 0.6820 },
        {  0.925, 0.6827 },
        {  0.940, 0.6930 },
    },
    BrickColor = Color3.fromRGB(25, 55, 165),
    GoalColor = Color3.fromRGB(0, 255, 90),
    TopBinColor = Color3.fromRGB(255, 215, 0),
    ScrewMissColor = Color3.fromRGB(0, 235, 255),
    ScrewGoalColor = Color3.fromRGB(0, 255, 110),
    ScrewBounceColor = Color3.fromRGB(255, 60, 220),
}

local MAX_POINTS = 50
local MAX_SCREW_POINTS = 101
local LINE_THICKNESS = 0.20
local LINE_TRANSPARENCY = 0.20
local LANDING_SIZE = Vector3.new(2.3, 0.15, 2.3)
local HIDDEN_CF = CFrame.new(0, -500, 0)
local LANDING_ROT = CFrame.Angles(0, 0, math.rad(90))
local GROUND_LEVEL = 0.85
local STEP_DT = 1 / 240
local EXACT_DECAY = math.exp(-CFG.DragK * STEP_DT)

local GOAL_FALLBACK_A = {
    cf = CFrame.new(-536.44, 8.62, 1719.93),
    half = Vector3.new(22.90, 7.52, 11.72),
}
local GOAL_FALLBACK_B = {
    cf = CFrame.new(-536.66, 8.30, 827.58),
    half = Vector3.new(22.75, 8.03, 11.57),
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
local screwPoints = table.create(MAX_SCREW_POINTS)
local screwPool = table.create(MAX_SCREW_POINTS - 1)
local screwTrans = table.create(MAX_SCREW_POINTS - 1, 1)
local visibleSegCount = 0
local screwVisibleCount = 0
local screwMarkersVisible = false
local screwLastColor = nil
local landingVisible = false
local lastColorState = ""

local model = Instance.new("Model")
model.Name = "YukimiyaGyroLine"
model.Parent = Workspace.CurrentCamera or Workspace

for i = 1, MAX_POINTS do
    local p = Instance.new("Part")
    p.Name = "Trace_" .. i
    p.Anchored = true
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.CastShadow = false
    p.Material = Enum.Material.Neon
    p.Color = CFG.BrickColor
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
landingMarker.Color = CFG.BrickColor
landingMarker.Size = LANDING_SIZE
landingMarker.Transparency = 1
landingMarker.CFrame = HIDDEN_CF
landingMarker.Parent = model

for i = 1, MAX_SCREW_POINTS - 1 do
    local p = Instance.new("Part")
    p.Name = "ScrewTrace_" .. i
    p.Anchored = true
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.CastShadow = false
    p.Material = Enum.Material.Neon
    p.Color = CFG.ScrewMissColor
    p.Transparency = 1
    p.Size = v3_new(LINE_THICKNESS, LINE_THICKNESS, 1)
    p.CFrame = HIDDEN_CF
    p.Parent = model
    screwPool[i] = p
end

local screwBounceMarker = Instance.new("Part")
screwBounceMarker.Name = "ScrewBounceMarker"
screwBounceMarker.Anchored = true
screwBounceMarker.CanCollide = false
screwBounceMarker.CanQuery = false
screwBounceMarker.CanTouch = false
screwBounceMarker.CastShadow = false
screwBounceMarker.Material = Enum.Material.Neon
screwBounceMarker.Shape = Enum.PartType.Cylinder
screwBounceMarker.Color = CFG.ScrewBounceColor
screwBounceMarker.Size = v3_new(0.25, 6.5, 6.5)
screwBounceMarker.Transparency = 1
screwBounceMarker.CFrame = HIDDEN_CF
screwBounceMarker.Parent = model

local screwEndMarker = Instance.new("Part")
screwEndMarker.Name = "ScrewEndMarker"
screwEndMarker.Anchored = true
screwEndMarker.CanCollide = false
screwEndMarker.CanQuery = false
screwEndMarker.CanTouch = false
screwEndMarker.CastShadow = false
screwEndMarker.Material = Enum.Material.Neon
screwEndMarker.Shape = Enum.PartType.Cylinder
screwEndMarker.Color = CFG.ScrewMissColor
screwEndMarker.Size = v3_new(0.3, 4.5, 4.5)
screwEndMarker.Transparency = 1
screwEndMarker.CFrame = HIDDEN_CF
screwEndMarker.Parent = model

local screwBeacon = Instance.new("Part")
screwBeacon.Name = "ScrewBeacon"
screwBeacon.Anchored = true
screwBeacon.CanCollide = false
screwBeacon.CanQuery = false
screwBeacon.CanTouch = false
screwBeacon.CastShadow = false
screwBeacon.Material = Enum.Material.Neon
screwBeacon.Shape = Enum.PartType.Cylinder
screwBeacon.Color = CFG.ScrewMissColor
screwBeacon.Size = v3_new(18, 0.7, 0.7)
screwBeacon.Transparency = 1
screwBeacon.CFrame = HIDDEN_CF
screwBeacon.Parent = model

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

local function getOrigin(hrp, dir)
    local hMag = m_sqrt(dir.X * dir.X + dir.Z * dir.Z)
    if hMag < 1e-4 then hMag = 1 end
    local fx, fz = dir.X / hMag, dir.Z / hMag
    return v3_new(
        hrp.Position.X + fx * CFG.SpawnForward - fz * CFG.SpawnRight,
        hrp.Position.Y + CFG.SpawnYOffset,
        hrp.Position.Z + fz * CFG.SpawnForward + fx * CFG.SpawnRight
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

local function findGoalHit(buf, pointsCount, myTeam)
    local ga = goalA or GOAL_FALLBACK_A
    local gb = goalB or GOAL_FALLBACK_B
    local checkA = (myTeam ~= "A")
    local checkB = (myTeam ~= "B")
    for i = 1, pointsCount - 1 do
        local p1, p2 = buf[i], buf[i + 1]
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
    local col = (state == "topbin") and CFG.TopBinColor
        or ((state == "goal") and CFG.GoalColor or CFG.BrickColor)
    for i = 1, MAX_POINTS do
        partPool[i].Color = col
    end
    landingMarker.Color = col
end

local function hideScrew()
    for i = 1, screwVisibleCount do
        if screwTrans[i] ~= 1 then
            local part = screwPool[i]
            part.Transparency = 1
            part.CFrame = HIDDEN_CF
            screwTrans[i] = 1
        end
    end
    screwVisibleCount = 0
    if screwMarkersVisible then
        screwBounceMarker.Transparency = 1
        screwBounceMarker.CFrame = HIDDEN_CF
        screwEndMarker.Transparency = 1
        screwEndMarker.CFrame = HIDDEN_CF
        screwBeacon.Transparency = 1
        screwBeacon.CFrame = HIDDEN_CF
        screwMarkersVisible = false
    end
end

local function hideAll()
    hideScrew()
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

local function simulateSwordScrew(startPos, vx1, vz1)
    local px, py, pz = startPos.X, startPos.Y, startPos.Z
    local ang = math.atan2(vx1, vz1) + 0.2047
    local hspd = 167.4142
    local vy = -87.5242
    local dt = 0.015
    local phase = 2
    local t3 = 0
    local bounced3 = false
    local count = 1
    screwPoints[1] = startPos
    local bouncePos = nil

    for _ = 1, MAX_SCREW_POINTS - 1 do
        if phase == 2 then
            ang = ang - 1.8406 * dt
            hspd = hspd * m_exp(-0.3753 * dt)
            local svx = m_sin(ang) * hspd
            local svz = m_cos(ang) * hspd
            vy = vy - 282.1877 * dt
            px = px + svx * dt
            py = py + vy * dt
            pz = pz + svz * dt
            if py <= GROUND_LEVEL then
                py = GROUND_LEVEL
                bouncePos = v3_new(px, 0.9, pz)
                ang = ang - 0.0539
                hspd = 279.4039
                vy = 121.6868
                phase = 3
                t3 = 0
                bounced3 = false
            end
        else
            t3 = t3 + dt
            if not bounced3 and t3 <= 0.3153 then
                ang = ang - 1.041 * dt
            end
            hspd = hspd * m_exp(-0.5034 * dt)
            local svx = m_sin(ang) * hspd
            local svz = m_cos(ang) * hspd
            vy = vy - 596.0724 * dt
            px = px + svx * dt
            py = py + vy * dt
            pz = pz + svz * dt
            if py <= GROUND_LEVEL then
                py = GROUND_LEVEL
                bounced3 = true
                if vy < -5 then
                    vy = -vy * 0.4523
                    hspd = hspd * 0.82
                else
                    vy = 0
                    hspd = hspd * 0.90
                end
            end
        end
        count = count + 1
        screwPoints[count] = v3_new(px, py, pz)
        if phase == 3 and bounced3 and hspd < 15 then
            break
        end
    end
    return count, bouncePos
end

local function renderScrewLine(startPos, vx1, vz1, myTeam)
    local ptsCount, bouncePos = simulateSwordScrew(startPos, vx1, vz1)
    if ptsCount < 2 then
        hideScrew()
        return
    end
    local isGoal = false
    if myTeam then
        local hitIdx, hitPos = findGoalHit(screwPoints, ptsCount, myTeam)
        if hitIdx and hitPos then
            isGoal = true
            screwPoints[hitIdx + 1] = hitPos
            ptsCount = hitIdx + 1
        end
    end
    local col = isGoal and CFG.ScrewGoalColor or CFG.ScrewMissColor
    if screwLastColor ~= col then
        screwLastColor = col
        for i = 1, #screwPool do
            screwPool[i].Color = col
        end
    end
    local thick = math.max(LINE_THICKNESS * 2.2, 0.55)
    local segCount = math.min(ptsCount - 1, #screwPool)
    for i = 1, segCount do
        local p1, p2 = screwPoints[i], screwPoints[i + 1]
        local dx, dy, dz = p2.X - p1.X, p2.Y - p1.Y, p2.Z - p1.Z
        local dist = m_sqrt(dx * dx + dy * dy + dz * dz)
        local part = screwPool[i]
        if dist > 0.02 then
            part.Size = v3_new(thick, thick, dist)
            part.CFrame = cf_lookAt((p1 + p2) * 0.5, p2)
            if screwTrans[i] ~= 0 then
                part.Transparency = 0
                screwTrans[i] = 0
            end
        elseif screwTrans[i] ~= 1 then
            part.Transparency = 1
            screwTrans[i] = 1
        end
    end
    for i = segCount + 1, screwVisibleCount do
        if screwTrans[i] ~= 1 then
            local part = screwPool[i]
            part.Transparency = 1
            part.CFrame = HIDDEN_CF
            screwTrans[i] = 1
        end
    end
    screwVisibleCount = segCount

    if bouncePos then
        screwBounceMarker.CFrame = cf_new(bouncePos) * LANDING_ROT
        screwBounceMarker.Transparency = 0.1
    else
        screwBounceMarker.Transparency = 1
        screwBounceMarker.CFrame = HIDDEN_CF
    end

    local endPos = screwPoints[ptsCount]
    if endPos then
        screwEndMarker.Color = col
        screwEndMarker.CFrame = cf_new(endPos.X, 0.95, endPos.Z) * LANDING_ROT
        screwEndMarker.Transparency = 0.08
        screwBeacon.Color = col
        screwBeacon.CFrame = cf_new(endPos.X, 9.5, endPos.Z) * LANDING_ROT
        screwBeacon.Transparency = 0.35
    end
    screwMarkersVisible = true
end

local function simulateGyro(startPos, dir, hrpPos, myTeam, dropDelay)
    local startCF = cf_lookAt(startPos, startPos + dir)
    local rightVec = -startCF.RightVector

    local grav = CFG.Gravity
    local initCurve = CFG.InitialCurve
    if myTeam then
        local goal = (myTeam == "B") and (goalA or GOAL_FALLBACK_A) or (goalB or GOAL_FALLBACK_B)
        local at = goal.cf:PointToObjectSpace(hrpPos)
        if m_abs(at.X) < CFG.Box.Side and m_abs(at.Z) < CFG.Box.Depth then
            grav = CFG.Gravity * CFG.Box.Gravity
            initCurve = CFG.BoxInitialCurve
        end
    end

    local vel = dir * CFG.V0
    vel = vel + rightVec * (vel.Magnitude * initCurve)

    local px, py, pz = startPos.X, startPos.Y, startPos.Z
    local vx, vy, vz = vel.X, vel.Y, vel.Z
    local pointsCount = 1
    pointsBuf[1] = startPos

    local curTime = 0
    local bounceLimit = 5
    local isCurve = true
    local hasBarrier = barrierPart ~= nil
    local totalSteps = math.max(1, math.ceil(CFG.MaxTime / STEP_DT))
    local recordStride = math.max(1, math.ceil(totalSteps / (MAX_POINTS - 1)))
    local stepIdx = 0

    local dropPos, dropVx, dropVz = nil, nil, nil
    local dropCaptured = false

    while curTime < CFG.MaxTime do
        local rem = CFG.MaxTime - curTime
        local dt = rem < STEP_DT and rem or STEP_DT
        if dt <= 0 then break end
        curTime = curTime + dt
        stepIdx = stepIdx + 1

        local dec = (dt == STEP_DT) and EXACT_DECAY or m_exp(-CFG.DragK * dt)
        vx = vx * dec
        vy = vy * dec + grav * dt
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
                    if isCurve then
                        hvx = hvx * 0.5
                        hvz = hvz * 0.5
                        isCurve = false
                    end
                end
            end
        end

        if isCurve and curTime <= CFG.CurveTimeSec then
            local offsetMag = CFG.CurveAccelAbs * dt
            hvx = hvx - rightVec.X * offsetMag
            hvz = hvz - rightVec.Z * offsetMag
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
                hvy = -hvy * 0.7
            else
                hvy = 0
            end
            if (hvx * hvx + hvz * hvz) < 0.01 then
                hvx, hvz = 0, 0
            end
        end

        vx, vy, vz = hvx, hvy, hvz

        if not dropCaptured and curTime >= dropDelay then
            dropCaptured = true
            dropPos = v3_new(px, py, pz)
            dropVx = vx
            dropVz = vz
        end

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

    return pointsCount, dropPos, dropVx, dropVz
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
    local myTeam = plr.Team and plr.Team.Name
    if myTeam ~= "A" and myTeam ~= "B" then
        local st = char:FindFirstChild("state")
        local tv = st and st:FindFirstChild("team")
        myTeam = (tv and (tv.Value == "A" or tv.Value == "B")) and tv.Value or nil
    end

    local dir = resolveDirection(hrp)
    local startPos = getOrigin(hrp, dir)
    local dropDelay = _G._EvoYukiDropDelay or 0.55
    local pointsCount, dropPos, dropVx, dropVz = simulateGyro(startPos, dir, hrp.Position, myTeam, dropDelay)

    if dropPos and dropPos.Y >= 14.5 then
        renderScrewLine(dropPos, dropVx, dropVz, myTeam)
    else
        hideScrew()
    end

    if pointsCount < 2 then
        hideAll()
        return
    end

    local hitIdx, hitPos, isTopBin = findGoalHit(pointsBuf, pointsCount, myTeam)
    if hitIdx and hitPos then
        pointsBuf[hitIdx + 1] = hitPos
        pointsCount = hitIdx + 1
        applyColorState(isTopBin and "topbin" or "goal")
    else
        applyColorState("normal")
        local tailCut = CFG.TailCut
        local totalDist = 0
        for i = 1, pointsCount - 1 do
            totalDist = totalDist + (pointsBuf[i + 1] - pointsBuf[i]).Magnitude
        end
        local maxDist = totalDist * (1 - tailCut)
        local acc = 0
        for i = 1, pointsCount - 1 do
            local p1, p2 = pointsBuf[i], pointsBuf[i + 1]
            local segLen = (p2 - p1).Magnitude
            if acc + segLen >= maxDist then
                local frac = segLen > 0.001 and ((maxDist - acc) / segLen) or 0
                pointsBuf[i + 1] = p1:Lerp(p2, frac)
                pointsCount = i + 1
                break
            end
            acc = acc + segLen
        end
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
    if getgenv and getgenv().__YukiGyroLineOff == disable then
        getgenv().__YukiGyroLineOff = nil
    end
end

if getgenv then
    getgenv().__YukiGyroLineOff = disable
end

table.insert(conns, RunService.RenderStepped:Connect(update))
table.insert(conns, UserInputService.InputBegan:Connect(function(input, gp)
    if not gp and input.KeyCode == Enum.KeyCode.F4 then
        disable()
    end
end))
