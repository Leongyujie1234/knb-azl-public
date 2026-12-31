if getgenv and getgenv().__KNBLoaderOff then
    pcall(getgenv().__KNBLoaderOff)
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local plr = Players.LocalPlayer
local playerGui = plr:WaitForChild("PlayerGui", 10)

local KUROKO_ROOT = "Kuroko"
local KUROKO_SCRIPTS = KUROKO_ROOT .. "/scripts"
local KUROKO_ASSETS = KUROKO_ROOT .. "/assets"

local function ensureKurokoFolders()
    if delfolder and isfolder and isfolder(KUROKO_ROOT) then
        pcall(delfolder, KUROKO_ROOT)
    end
    if makefolder then
        for _, dir in ipairs({ KUROKO_ROOT, KUROKO_SCRIPTS, KUROKO_ASSETS }) do
            if not (isfolder and isfolder(dir)) then
                pcall(makefolder, dir)
            end
        end
    end
    if getgenv then
        local g = getgenv()
        g.KUROKO_ROOT = KUROKO_ROOT
        g.KUROKO_SCRIPTS = KUROKO_SCRIPTS
        g.KUROKO_ASSETS = KUROKO_ASSETS
    end
end
ensureKurokoFolders()

local GH_RAW_BASE = "https://raw.githubusercontent.com/Leongyujie1234/knb-azl-public/main/"
local GH_API_BASE = "https://api.github.com/repos/Leongyujie1234/knb-azl-public/contents/"
local syncedScripts = {}
local GH_FILES = {
    { remote = "scripts/akashi.lua", localPath = KUROKO_SCRIPTS .. "/akashi.lua" },
    { remote = "scripts/nash.lua", localPath = KUROKO_SCRIPTS .. "/nash.lua" },
    { remote = "scripts/murasakibara.lua", localPath = KUROKO_SCRIPTS .. "/murasakibara.lua" },
    { remote = "assets/emperor_eye_v3.wav", localPath = KUROKO_ASSETS .. "/emperor_eye_v3.wav" },
    { remote = "assets/TRUE%20emperor%20eye.wav", localPath = KUROKO_ASSETS .. "/TRUE emperor eye.wav" },
    { remote = "assets/akashi_banner_v3.jpg", localPath = KUROKO_ASSETS .. "/akashi_banner_v3.jpg" },
    { remote = "assets/nash_banner_v2.jpg", localPath = KUROKO_ASSETS .. "/nash_banner_v2.jpg" },
    { remote = "assets/murasakibara_banner_v2.jpg", localPath = KUROKO_ASSETS .. "/murasakibara_banner_v2.jpg" },
}

local function fetchRemote(remotePath)
    local req = request or http_request or (syn and syn.request)
    if req then
        local apiUrl = GH_API_BASE .. remotePath .. "?ref=main"
        local ok, res = pcall(req, { Url = apiUrl, Method = "GET", Headers = { Accept = "application/vnd.github.raw" } })
        if ok and type(res) == "table" and res.StatusCode == 200 and type(res.Body) == "string" and #res.Body > 0 then
            return res.Body
        end
    end
    local url = GH_RAW_BASE .. remotePath
    local okGet, body = pcall(function() return game:HttpGet(url) end)
    if okGet and type(body) == "string" and #body > 0 and body ~= "404: Not Found" and not body:match("^%s*404:%s*Not Found") then
        return body
    end
    if req then
        local ok, res = pcall(req, { Url = url, Method = "GET" })
        if ok and type(res) == "table" and res.StatusCode == 200 and type(res.Body) == "string" and #res.Body > 0 then
            return res.Body
        end
    end
    return nil
end

local function syncFromGitHub(forceOverride)
    if not (writefile and isfile) then return end
    local force = (forceOverride == true) or (getgenv and getgenv().KNB_FORCE_SYNC == true)
    for _, f in ipairs(GH_FILES) do
        local isScript = f.remote:sub(1, 8) == "scripts/"
        local okE, ex = pcall(isfile, f.localPath)
        if force or isScript or not (okE and ex) then
            local body = fetchRemote(f.remote)
            if body then
                pcall(writefile, f.localPath, body)
                if isScript then syncedScripts[f.remote] = true end
            end
        end
    end
end
task.spawn(function() syncFromGitHub(false) end)

local MOVESETS = {
    {
        id = "akashi",
        name = "Akashi",
        quote = "My orders... Are absolute.",
        remote = "scripts/akashi.lua",
        imageRemote = "assets/akashi_banner_v3.jpg",
        imagePath = KUROKO_ASSETS .. "/akashi_banner_v3.jpg",
        color = Color3.fromRGB(220, 42, 58),
        bgColor = Color3.fromRGB(165, 22, 34),
        offGlobal = "__AkashiOff",
        layoutOrder = -10,
        paths = {
            "Kuroko/scripts/akashi.lua",
            "akashi.lua",
            "scripts/akashi.lua",
        },
    },
    {
        id = "nash",
        name = "Nash",
        quote = "Looks like you have the same eyes... Eyes like mine!",
        remote = "scripts/nash.lua",
        imageRemote = "assets/nash_banner_v2.jpg",
        imagePath = KUROKO_ASSETS .. "/nash_banner_v2.jpg",
        color = Color3.fromRGB(234, 184, 44),
        bgColor = Color3.fromRGB(178, 134, 24),
        offGlobal = "__NashOff",
        layoutOrder = -9,
        paths = {
            "Kuroko/scripts/nash.lua",
            "nash.lua",
            "scripts/nash.lua",
        },
    },
    {
        id = "murasakibara",
        name = "Murasakibara",
        quote = "Crush them all.",
        remote = "scripts/murasakibara.lua",
        imageRemote = "assets/murasakibara_banner_v2.jpg",
        imagePath = KUROKO_ASSETS .. "/murasakibara_banner_v2.jpg",
        color = Color3.fromRGB(165, 95, 255),
        bgColor = Color3.fromRGB(100, 40, 185),
        offGlobal = "__MurasakibaraOff",
        layoutOrder = -8,
        paths = {
            "Kuroko/scripts/murasakibara.lua",
            "murasakibara.lua",
            "scripts/murasakibara.lua",
        },
    },
}

local function unloadAll()
    if not getgenv then return end
    local g = getgenv()
    for _, m in ipairs(MOVESETS) do
        local fn = g[m.offGlobal]
        if type(fn) == "function" then
            pcall(fn)
        end
    end
end

local function resolveScriptSource(sel)
    -- Fetch uncached GitHub API copy once per loader run so pushes apply immediately
    if not syncedScripts[sel.remote] then
        local remoteSrc = fetchRemote(sel.remote)
        if remoteSrc then
            syncedScripts[sel.remote] = true
            if writefile then pcall(writefile, sel.paths[1], remoteSrc) end
            return remoteSrc
        end
    end
    -- Use local cached copy for instant 0ms switching after first sync
    if isfile and readfile then
        for _, p in ipairs(sel.paths) do
            local ok, exists = pcall(isfile, p)
            if ok and exists then
                local okR, data = pcall(readfile, p)
                if okR and type(data) == "string" and #data > 0 then
                    return data
                end
            end
        end
    end
    local remoteSrc = fetchRemote(sel.remote)
    if remoteSrc then
        syncedScripts[sel.remote] = true
        if writefile then pcall(writefile, sel.paths[1], remoteSrc) end
        return remoteSrc
    end
    return nil
end

local function resolveStyleAsset(m)
    local getAsset = getcustomasset or getsynasset
    if not getAsset then return nil end
    if isfile and writefile then
        local okE, ex = pcall(isfile, m.imagePath)
        if not (okE and ex) then
            local body = fetchRemote(m.imageRemote)
            if body then
                pcall(writefile, m.imagePath, body)
            end
        end
    end
    local ok, asset = pcall(getAsset, m.imagePath)
    if ok and type(asset) == "string" and #asset > 0 then
        return asset
    end
    return nil
end

local activeId = nil
local busy = false
local chunkCache = {}
local conns = {}
local injectedCards = {}
local cardRefs = {}
local hookedList = nil
local alive = true
local origLobbyStyleText = nil
local toastGui = nil

local function getLobbyStyleLabel()
    if not playerGui then return nil end
    local lobby = playerGui:FindFirstChild("Lobby")
    local info = lobby and lobby:FindFirstChild("Info")
    local lbl = info and info:FindFirstChild("style")
    if lbl and lbl:IsA("TextLabel") then
        return lbl
    end
    return nil
end

local function showStyleToast(msg)
    pcall(function()
        local notif = playerGui and playerGui:FindFirstChild("Notification")
        local frame = notif and notif:FindFirstChild("Frame")
        local base = frame and frame:FindFirstChild("base")
        if not (frame and base) then return end

        local item = base:Clone()
        item.Name = "KNBNotif"
        item.Visible = true
        local lbl = item:FindFirstChildOfClass("TextLabel")
        if lbl then
            lbl.Text = msg
            lbl.TextTransparency = 1
            lbl.TextStrokeTransparency = 1
        end
        item.Parent = frame

        if lbl then
            TweenService:Create(lbl, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                TextTransparency = 0,
                TextStrokeTransparency = 0.25,
            }):Play()
        end

        task.delay(2.0, function()
            if not (item and item.Parent) then return end
            if lbl then
                local tw = TweenService:Create(lbl, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                    TextTransparency = 1,
                    TextStrokeTransparency = 1,
                })
                tw:Play()
                tw.Completed:Wait()
            end
            if item and item.Parent then item:Destroy() end
        end)
    end)
end

local function isCustomStyleText(txt)
    for _, m in ipairs(MOVESETS) do
        if txt == "STYLE: " .. m.id then return true end
    end
    return false
end

local function updateLobbyStyleLabel()
    local lbl = getLobbyStyleLabel()
    if not lbl then return end
    if origLobbyStyleText == nil and not isCustomStyleText(lbl.Text) then
        origLobbyStyleText = lbl.Text
    end
    if activeId then
        lbl.Text = "STYLE: " .. activeId
    elseif origLobbyStyleText ~= nil then
        lbl.Text = origLobbyStyleText
    end
end

local function updateCardVisuals()
    for _, m in ipairs(MOVESETS) do
        local ref = cardRefs[m.id]
        if ref and ref.card and ref.card.Parent then
            local isActive = (activeId == m.id)
            if ref.desc then
                ref.desc.Text = m.quote
            end
            -- Match native Azure Latch cards: outline/color/transparency do NOT change on select
            if ref.stroke then
                ref.stroke.Color = Color3.fromRGB(0, 0, 0)
                ref.stroke.Thickness = 2.4
                ref.stroke.Transparency = 0.54
            end
            if ref.bgImg then
                ref.bgImg.ImageTransparency = 0.28
            end
            if ref.card:IsA("GuiObject") then
                ref.card.BackgroundTransparency = 0.45
            end
        end
    end
    updateLobbyStyleLabel()
end

local function playUISound(name, fallbackId)
    pcall(function()
        local res = ReplicatedStorage:FindFirstChild("Resources")
        local src = res and res:FindFirstChild(name)
        local snd
        if src and src:IsA("Sound") then
            snd = src:Clone()
        elseif fallbackId then
            snd = Instance.new("Sound")
            snd.SoundId = fallbackId
            snd.Volume = 0.5
        end
        if snd then
            snd.Parent = SoundService
            snd:Play()
            task.delay(2, function()
                if snd and snd.Parent then snd:Destroy() end
            end)
        end
    end)
end

local function toggleMoveset(m)
    if busy then return end
    if activeId == m.id then
        unloadAll()
        activeId = nil
        updateCardVisuals()
        showStyleToast("Removed style " .. m.name)
        return
    end
    busy = true
    task.spawn(function()
        local chunk = chunkCache[m.id]
        if not chunk then
            local src = resolveScriptSource(m)
            if not src then
                warn("[KNB] failed to fetch script:", m.id)
                busy = false
                updateCardVisuals()
                return
            end
            -- Decode once via loadstring, cache compiled runner for instant switches
            local compErr
            chunk, compErr = loadstring(src)
            if chunk then
                chunkCache[m.id] = chunk
            else
                warn("[KNB] loadstring failed:", m.id, compErr)
            end
        end
        unloadAll()
        task.wait(0.05)
        if chunk then
            local ok, runErr = pcall(chunk)
            activeId = ok and m.id or nil
            if ok then
                showStyleToast("Changed style to " .. m.name)
            else
                warn("[KNB] runtime error:", m.id, runErr)
            end
        end
        busy = false
        updateCardVisuals()
    end)
end

-- Exact native path verified from live Azure Latch probe:
-- PlayerGui.Menu.Frame.Storage.Styles.StylesS.{isagi|gagamaru|donlorenzo}
local function findStylesContainer()
    if not playerGui then return nil, nil end
    local menu = playerGui:FindFirstChild("Menu")
    local frame = menu and menu:FindFirstChild("Frame")
    local storage = frame and frame:FindFirstChild("Storage")
    local styles = storage and storage:FindFirstChild("Styles")
    local list = styles and styles:FindFirstChild("StylesS")
    if list then
        local tmpl = list:FindFirstChild("gagamaru") or list:FindFirstChild("isagi") or list:FindFirstChild("donlorenzo")
        if tmpl then
            return list, tmpl
        end
    end
    return nil, nil
end

local function findSearchBox(list)
    local parent = list and list.Parent
    if not parent then return nil end
    for _, d in ipairs(parent:GetDescendants()) do
        if d:IsA("TextBox") and (d.PlaceholderText or ""):lower():find("search") then
            return d
        end
    end
    return nil
end

local function applySearchFilter(text)
    local q = (text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    for _, m in ipairs(MOVESETS) do
        local ref = cardRefs[m.id]
        if ref and ref.card and ref.card.Parent then
            local hay = (m.name .. " " .. m.quote):lower()
            ref.card.Visible = (q == "" or hay:find(q, 1, true) ~= nil)
        end
    end
end

local function styleClonedCard(clone, m)
    clone.Name = "KNBStyle_" .. m.id
    clone.Visible = true
    clone.LayoutOrder = m.layoutOrder
    clone.BackgroundColor3 = m.bgColor
    clone.BackgroundTransparency = 0.45

    -- Strip any embedded LocalScripts and disable button auto-highlight
    for _, d in ipairs(clone:GetDescendants()) do
        if d:IsA("LocalScript") then
            d:Destroy()
        elseif d:IsA("GuiButton") then
            d.AutoButtonColor = false
        end
    end

    -- Hide badge/button/disclaimer chrome
    local buttons = clone:FindFirstChild("Buttons")
    if buttons then buttons.Visible = false end
    local newBadge = clone:FindFirstChild("New")
    if newBadge then newBadge.Visible = false end
    local disclaimer = clone:FindFirstChild("Disclaimer")
    if disclaimer then disclaimer.Visible = false end

    -- Replace native banner ImageLabel (exact child name: "ImageLabel")
    local bgImg = clone:FindFirstChild("ImageLabel")
    local customImg = resolveStyleAsset(m)
    if bgImg and bgImg:IsA("ImageLabel") then
        if customImg then
            bgImg.Image = customImg
        end
        bgImg.ScaleType = Enum.ScaleType.Crop
        bgImg.ImageColor3 = m.color
        bgImg.ImageTransparency = 0.28
        bgImg.BackgroundTransparency = 1
    end

    -- Exact native labels: "Main" (title) and "Description" (quote)
    local mainLbl = clone:FindFirstChild("Main")
    if mainLbl and mainLbl:IsA("TextLabel") then
        mainLbl.Text = m.name
    end
    local descLbl = clone:FindFirstChild("Description")
    if descLbl and descLbl:IsA("TextLabel") then
        descLbl.Text = m.quote
    end

    -- Match exact native UIStroke (Color=0,0,0 Thick=2.40 Trans=0.54)
    local st = clone:FindFirstChildOfClass("UIStroke")
    if not st then
        st = Instance.new("UIStroke")
        st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        st.Parent = clone
    end
    st.Color = Color3.fromRGB(0, 0, 0)
    st.Thickness = 2.4
    st.Transparency = 0.54

    -- Click overlay (visual-only toggle, no game style-change remote)
    local lastClick = 0
    local function onPick()
        local now = tick()
        if now - lastClick < 0.25 then return end
        lastClick = now
        playUISound("click", "rbxassetid://95595806327667")
        toggleMoveset(m)
    end

    if clone:IsA("GuiButton") then
        clone.AutoButtonColor = false
        clone.Selectable = false
        table.insert(conns, clone.Activated:Connect(onPick))
    end

    cardRefs[m.id] = {
        card = clone,
        desc = descLbl,
        bgImg = bgImg,
        stroke = st,
    }
end

local function clearInjectedCards()
    for _, c in ipairs(injectedCards) do
        if c and c.Parent then
            pcall(function() c:Destroy() end)
        end
    end
    table.clear(injectedCards)
    table.clear(cardRefs)
end

local function hasAllCards(list)
    if not (list and list.Parent) then return false end
    for _, m in ipairs(MOVESETS) do
        if not list:FindFirstChild("KNBStyle_" .. m.id) then return false end
    end
    return true
end

local function tryInject()
    if not alive then return end
    local list, template = findStylesContainer()
    if not list or not template then return end
    if hookedList == list and hasAllCards(list) then
        return
    end

    clearInjectedCards()
    for _, existing in ipairs(list:GetChildren()) do
        if existing.Name:sub(1, 9) == "KNBStyle_" then
            pcall(function() existing:Destroy() end)
        end
    end

    hookedList = list

    for _, m in ipairs(MOVESETS) do
        local okC, clone = pcall(function() return template:Clone() end)
        if okC and clone then
            styleClonedCard(clone, m)
            clone.Parent = list
            table.insert(injectedCards, clone)
        end
    end

    updateCardVisuals()

    local searchBox = findSearchBox(list)
    if searchBox then
        applySearchFilter(searchBox.Text)
        table.insert(conns, searchBox:GetPropertyChangedSignal("Text"):Connect(function()
            applySearchFilter(searchBox.Text)
        end))
    end
end

tryInject()

task.spawn(function()
    while alive do
        task.wait(1.0)
        if not alive then break end
        if not hasAllCards(hookedList) then
            tryInject()
        end
    end
end)

local function cleanupLoader()
    alive = false
    activeId = nil
    updateLobbyStyleLabel()
    if toastGui and toastGui.Parent then
        pcall(function() toastGui:Destroy() end)
        toastGui = nil
    end
    for _, c in ipairs(conns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(conns)
    clearInjectedCards()
end

if getgenv then
    getgenv().__KNBLoaderOff = cleanupLoader
end

table.insert(conns, UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.F4 then
        unloadAll()
        cleanupLoader()
    end
end))
