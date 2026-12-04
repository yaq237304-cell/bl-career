--// Blue Lock Career — Key System Loader (Vampauth)
--// Замени ссылки в CONFIG перед загрузкой на Pastefy / GitHub

local CONFIG = {
    TITLE       = "Blue Lock Career",
    SUBTITLE    = "Key System",
    VERSION     = "v1.0.0",
    LOADER_URL  = "https://vampauth.com/v1/loaders/728d9e40fb9a50552be58d63c1802e59.lua",
    KEY_URL     = "https://vampauth.com/E2BB907B3C264AA4/flow",
    DISCORD_URL = "", -- например: "https://discord.gg/твой_сервер" (или оставь пустым)
    KEY_FILE    = "bl_career_vamp_key.txt",
    BRAND_TEXT  = "BL Career Hub",
}

--// Безопасный слой совместимости (PC + Mobile)
local env = (type(getgenv) == "function" and pcall(getgenv) and getgenv()) or _G

if type(env.__BL_KEY_UI_CLEANUP) == "function" then
    pcall(env.__BL_KEY_UI_CLEANUP)
    env.__BL_KEY_UI_CLEANUP = nil
end

local function safeService(name)
    local svc = game:GetService(name)
    if type(cloneref) == "function" then
        local ok, cloned = pcall(cloneref, svc)
        if ok and cloned then return cloned end
    end
    return svc
end

local Players          = safeService("Players")
local CoreGui          = safeService("CoreGui")
local UserInputService = safeService("UserInputService")
local TweenService     = safeService("TweenService")

local LocalPlayer = Players.LocalPlayer

local function safeReadFile(path)
    if type(isfile) == "function" and type(readfile) == "function" then
        local okExists, exists = pcall(isfile, path)
        if okExists and exists then
            local okRead, data = pcall(readfile, path)
            if okRead and type(data) == "string" then
                return data
            end
        end
    end
    return nil
end

local function safeWriteFile(path, content)
    if type(writefile) == "function" then
        pcall(writefile, path, content)
    end
end

local function safeDeleteFile(path)
    if type(delfile) == "function" and type(isfile) == "function" then
        local okExists, exists = pcall(isfile, path)
        if okExists and exists then
            pcall(delfile, path)
            return
        end
    end
    if type(writefile) == "function" then
        pcall(writefile, path, "")
    end
end

local function safeSetClipboard(text)
    local fn = setclipboard or toclipboard or set_rbx_clipboard
    if type(fn) == "function" then
        local ok = pcall(fn, text)
        return ok
    end
    return false
end

local function safeHttpGet(url)
    local ok, res = pcall(function()
        return game:HttpGet(url)
    end)
    if ok and type(res) == "string" and #res > 0 then
        return true, res
    end
    local req = request or http_request or (http and http.request) or (syn and syn.request)
    if type(req) == "function" then
        local reqOk, resp = pcall(req, { Url = url, Method = "GET" })
        if reqOk and type(resp) == "table" and type(resp.Body) == "string" and #resp.Body > 0 then
            return true, resp.Body
        end
    end
    return false, tostring(res or "HTTP request failed")
end

local function mountGui(gui)
    if type(gethui) == "function" then
        local ok, hui = pcall(gethui)
        if ok and hui then
            gui.Parent = hui
            return
        end
    end
    local okCore = pcall(function()
        gui.Parent = CoreGui
    end)
    if okCore and gui.Parent then
        return
    end
    local pg = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then
        gui.Parent = pg
    end
end

local function trimKey(s)
    if type(s) ~= "string" then return "" end
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

--// Палитра (как в основном меню)
local COLORS = {
    Bg        = Color3.fromRGB(14, 15, 20),
    Header    = Color3.fromRGB(17, 18, 24),
    Card      = Color3.fromRGB(20, 21, 29),
    Stroke    = Color3.fromRGB(35, 37, 51),
    Control   = Color3.fromRGB(28, 30, 40),
    CtrlHover = Color3.fromRGB(36, 39, 52),
    CtrlLine  = Color3.fromRGB(43, 46, 62),
    TextMain  = Color3.fromRGB(243, 244, 246),
    TextSub   = Color3.fromRGB(139, 144, 160),
    TextMuted = Color3.fromRGB(92, 96, 112),
    Pink      = Color3.fromRGB(255, 99, 168),
    Purple    = Color3.fromRGB(157, 130, 255),
    Success   = Color3.fromRGB(74, 222, 128),
    Error     = Color3.fromRGB(248, 113, 113),
    Warn      = Color3.fromRGB(251, 191, 36),
}

local ACCENT_GRADIENT = ColorSequence.new({
    ColorSequenceKeypoint.new(0, COLORS.Pink),
    ColorSequenceKeypoint.new(1, COLORS.Purple),
})

local connections = {}
local function track(conn)
    table.insert(connections, conn)
    return conn
end

local function addCorner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = parent
    return c
end

local function addStroke(parent, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color
    s.Thickness = thickness or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = parent
    return s
end

local function addGradient(parent, rotation)
    local g = Instance.new("UIGradient")
    g.Color = ACCENT_GRADIENT
    g.Rotation = rotation or 0
    g.Parent = parent
    return g
end

--// Сборка UI (строго без ImageButton)
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "BL_KeyLoader_UI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.IgnoreGuiInset = true
mountGui(screenGui)

local hasDiscord = type(CONFIG.DISCORD_URL) == "string" and CONFIG.DISCORD_URL ~= ""
local WIN_W = 430
local WIN_H = hasDiscord and 314 or 276

local root = Instance.new("Frame")
root.Name = "MainWindow"
root.Size = UDim2.fromOffset(WIN_W, WIN_H)
root.Position = UDim2.new(0.5, -WIN_W / 2, 0.5, -WIN_H / 2)
root.BackgroundColor3 = COLORS.Bg
root.BorderSizePixel = 0
root.Parent = screenGui
addCorner(root, 12)
addStroke(root, COLORS.Stroke, 1)

local uiScale = Instance.new("UIScale")
uiScale.Scale = 1
uiScale.Parent = root

local function updateScale()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local sx = (vp.X - 24) / WIN_W
    local sy = (vp.Y - 24) / WIN_H
    local s = math.min(1, sx, sy)
    uiScale.Scale = math.clamp(s, 0.55, 1)
end
updateScale()

if workspace.CurrentCamera then
    track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale))
end

-- Шапка
local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, 54)
header.BackgroundColor3 = COLORS.Header
header.BorderSizePixel = 0
header.Parent = root
addCorner(header, 12)

local headerMask = Instance.new("Frame")
headerMask.Size = UDim2.new(1, 0, 0, 12)
headerMask.Position = UDim2.new(0, 0, 1, -12)
headerMask.BackgroundColor3 = COLORS.Header
headerMask.BorderSizePixel = 0
headerMask.Parent = header

local headerLine = Instance.new("Frame")
headerLine.Size = UDim2.new(1, 0, 0, 1)
headerLine.Position = UDim2.new(0, 0, 1, -1)
headerLine.BackgroundColor3 = COLORS.Stroke
headerLine.BorderSizePixel = 0
headerLine.Parent = header

-- Градиентный логотип BL
local badge = Instance.new("Frame")
badge.Size = UDim2.fromOffset(32, 32)
badge.Position = UDim2.fromOffset(14, 11)
badge.BackgroundColor3 = Color3.new(1, 1, 1)
badge.BorderSizePixel = 0
badge.ZIndex = 2
badge.Parent = header
addCorner(badge, 8)
addGradient(badge, 35)

local badgeText = Instance.new("TextLabel")
badgeText.Size = UDim2.fromScale(1, 1)
badgeText.BackgroundTransparency = 1
badgeText.Text = "BL"
badgeText.Font = Enum.Font.GothamBold
badgeText.TextSize = 14
badgeText.TextColor3 = Color3.new(1, 1, 1)
badgeText.ZIndex = 4
badgeText.Parent = badge

local titleLbl = Instance.new("TextLabel")
titleLbl.Size = UDim2.new(1, -110, 0, 18)
titleLbl.Position = UDim2.fromOffset(56, 10)
titleLbl.BackgroundTransparency = 1
titleLbl.Text = CONFIG.TITLE .. "  /  " .. CONFIG.SUBTITLE
titleLbl.Font = Enum.Font.GothamBold
titleLbl.TextSize = 13
titleLbl.TextColor3 = COLORS.TextMain
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.ZIndex = 2
titleLbl.Parent = header

local verLbl = Instance.new("TextLabel")
verLbl.Size = UDim2.new(1, -110, 0, 14)
verLbl.Position = UDim2.fromOffset(56, 29)
verLbl.BackgroundTransparency = 1
verLbl.Text = CONFIG.VERSION .. " · Protected Loader"
verLbl.Font = Enum.Font.Gotham
verLbl.TextSize = 11
verLbl.TextColor3 = COLORS.TextSub
verLbl.TextXAlignment = Enum.TextXAlignment.Left
verLbl.ZIndex = 2
verLbl.Parent = header

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(28, 28)
closeBtn.Position = UDim2.new(1, -40, 0, 13)
closeBtn.BackgroundColor3 = COLORS.Control
closeBtn.BorderSizePixel = 0
closeBtn.AutoButtonColor = false
closeBtn.Text = "X"
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 12
closeBtn.TextColor3 = COLORS.TextSub
closeBtn.ZIndex = 3
closeBtn.Parent = header
addCorner(closeBtn, 7)
addStroke(closeBtn, COLORS.CtrlLine, 1)

-- Центральная карточка
local card = Instance.new("Frame")
card.Name = "Card"
card.Size = UDim2.new(1, -28, 1, -96)
card.Position = UDim2.fromOffset(14, 66)
card.BackgroundColor3 = COLORS.Card
card.BorderSizePixel = 0
card.Parent = root
addCorner(card, 10)
addStroke(card, COLORS.Stroke, 1)

local cardPad = Instance.new("UIPadding")
cardPad.PaddingTop = UDim.new(0, 14)
cardPad.PaddingBottom = UDim.new(0, 14)
cardPad.PaddingLeft = UDim.new(0, 14)
cardPad.PaddingRight = UDim.new(0, 14)
cardPad.Parent = card

local cardLayout = Instance.new("UIListLayout")
cardLayout.Padding = UDim.new(0, 10)
cardLayout.SortOrder = Enum.SortOrder.LayoutOrder
cardLayout.Parent = card

local descLbl = Instance.new("TextLabel")
descLbl.LayoutOrder = 1
descLbl.Size = UDim2.new(1, 0, 0, 30)
descLbl.BackgroundTransparency = 1
descLbl.Text = "Press Get Key to copy the key link, complete the checkpoints in your browser, then paste your key below."
descLbl.Font = Enum.Font.Gotham
descLbl.TextSize = 11
descLbl.TextColor3 = COLORS.TextSub
descLbl.TextWrapped = true
descLbl.TextXAlignment = Enum.TextXAlignment.Left
descLbl.TextYAlignment = Enum.TextYAlignment.Top
descLbl.Parent = card

-- Поле ввода ключа
local inputFrame = Instance.new("Frame")
inputFrame.LayoutOrder = 2
inputFrame.Size = UDim2.new(1, 0, 0, 38)
inputFrame.BackgroundColor3 = COLORS.Control
inputFrame.BorderSizePixel = 0
inputFrame.Parent = card
addCorner(inputFrame, 8)
local inputStroke = addStroke(inputFrame, COLORS.CtrlLine, 1)

local keyBox = Instance.new("TextBox")
keyBox.Size = UDim2.new(1, -20, 1, 0)
keyBox.Position = UDim2.fromOffset(10, 0)
keyBox.BackgroundTransparency = 1
keyBox.ClearTextOnFocus = false
keyBox.PlaceholderText = "Paste your key here..."
keyBox.PlaceholderColor3 = COLORS.TextMuted
keyBox.Text = ""
keyBox.Font = Enum.Font.GothamMedium
keyBox.TextSize = 12
keyBox.TextColor3 = COLORS.TextMain
keyBox.TextXAlignment = Enum.TextXAlignment.Left
keyBox.ClipsDescendants = true
keyBox.Parent = inputFrame

track(keyBox.Focused:Connect(function()
    inputStroke.Color = COLORS.Purple
end))
track(keyBox.FocusLost:Connect(function()
    inputStroke.Color = COLORS.CtrlLine
end))

-- Ряд кнопок: Verify & Load (градиент) + Get Key
local btnRow = Instance.new("Frame")
btnRow.LayoutOrder = 3
btnRow.Size = UDim2.new(1, 0, 0, 36)
btnRow.BackgroundTransparency = 1
btnRow.Parent = card

local verifyBtn = Instance.new("TextButton")
verifyBtn.Size = UDim2.new(0.56, -5, 1, 0)
verifyBtn.Position = UDim2.fromScale(0, 0)
verifyBtn.BackgroundColor3 = Color3.new(1, 1, 1)
verifyBtn.BorderSizePixel = 0
verifyBtn.AutoButtonColor = false
verifyBtn.Text = ""
verifyBtn.ZIndex = 2
verifyBtn.Parent = btnRow
addCorner(verifyBtn, 8)
addGradient(verifyBtn, 0)

-- Отдельный TextLabel поверх градиента, чтобы текст не пропадал
local verifyLbl = Instance.new("TextLabel")
verifyLbl.Size = UDim2.fromScale(1, 1)
verifyLbl.BackgroundTransparency = 1
verifyLbl.Text = "Verify & Load"
verifyLbl.Font = Enum.Font.GothamBold
verifyLbl.TextSize = 12
verifyLbl.TextColor3 = Color3.new(1, 1, 1)
verifyLbl.ZIndex = 5
verifyLbl.Parent = verifyBtn

local getKeyBtn = Instance.new("TextButton")
getKeyBtn.Size = UDim2.new(0.44, -5, 1, 0)
getKeyBtn.Position = UDim2.new(0.56, 5, 0, 0)
getKeyBtn.BackgroundColor3 = COLORS.Control
getKeyBtn.BorderSizePixel = 0
getKeyBtn.AutoButtonColor = false
getKeyBtn.Text = "Get Key"
getKeyBtn.Font = Enum.Font.GothamBold
getKeyBtn.TextSize = 12
getKeyBtn.TextColor3 = COLORS.TextMain
getKeyBtn.ZIndex = 2
getKeyBtn.Parent = btnRow
addCorner(getKeyBtn, 8)
addStroke(getKeyBtn, COLORS.CtrlLine, 1)

if hasDiscord then
    local discordBtn = Instance.new("TextButton")
    discordBtn.LayoutOrder = 4
    discordBtn.Size = UDim2.new(1, 0, 0, 30)
    discordBtn.BackgroundColor3 = COLORS.Control
    discordBtn.BorderSizePixel = 0
    discordBtn.AutoButtonColor = false
    discordBtn.Text = "Copy Discord Invite"
    discordBtn.Font = Enum.Font.GothamMedium
    discordBtn.TextSize = 11
    discordBtn.TextColor3 = COLORS.TextSub
    discordBtn.Parent = card
    addCorner(discordBtn, 8)
    addStroke(discordBtn, COLORS.CtrlLine, 1)

    track(discordBtn.MouseButton1Click:Connect(function()
        if safeSetClipboard(CONFIG.DISCORD_URL) then
            discordBtn.Text = "Discord link copied!"
            task.delay(1.8, function()
                if discordBtn and discordBtn.Parent then
                    discordBtn.Text = "Copy Discord Invite"
                end
            end)
        end
    end))
end

-- Нижняя строка статуса
local footer = Instance.new("Frame")
footer.Size = UDim2.new(1, -28, 0, 22)
footer.Position = UDim2.new(0, 14, 1, -26)
footer.BackgroundTransparency = 1
footer.Parent = root

local statusLbl = Instance.new("TextLabel")
statusLbl.Size = UDim2.new(0.74, 0, 1, 0)
statusLbl.BackgroundTransparency = 1
statusLbl.Text = "Status: Waiting for key..."
statusLbl.Font = Enum.Font.GothamMedium
statusLbl.TextSize = 11
statusLbl.TextColor3 = COLORS.TextSub
statusLbl.TextXAlignment = Enum.TextXAlignment.Left
statusLbl.TextTruncate = Enum.TextTruncate.AtEnd
statusLbl.Parent = footer

local brandLbl = Instance.new("TextLabel")
brandLbl.Size = UDim2.new(0.26, 0, 1, 0)
brandLbl.Position = UDim2.fromScale(0.74, 0)
brandLbl.BackgroundTransparency = 1
brandLbl.Text = CONFIG.BRAND_TEXT
brandLbl.Font = Enum.Font.GothamMedium
brandLbl.TextSize = 11
brandLbl.TextColor3 = COLORS.TextMuted
brandLbl.TextXAlignment = Enum.TextXAlignment.Right
brandLbl.Parent = footer

local function setStatus(msg, color)
    if statusLbl and statusLbl.Parent then
        statusLbl.Text = "Status: " .. tostring(msg)
        statusLbl.TextColor3 = color or COLORS.TextSub
    end
end

-- Перетаскивание окна (мышь + тач)
local dragging, dragInput, dragStart, startPos = false, nil, nil, nil
track(header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = root.Position
        track(input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end))
    end
end))
track(header.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end))
track(UserInputService.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart
        local sc = math.max(uiScale.Scale, 0.1)
        root.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + (delta.X / sc),
            startPos.Y.Scale, startPos.Y.Offset + (delta.Y / sc)
        )
    end
end))

-- Чистая выгрузка окна ключа
local destroyed = false
local function destroyUI()
    if destroyed then return end
    destroyed = true
    for _, c in ipairs(connections) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(connections)
    if screenGui and screenGui.Parent then
        screenGui:Destroy()
    end
    if env.__BL_KEY_UI_CLEANUP == destroyUI then
        env.__BL_KEY_UI_CLEANUP = nil
    end
end
env.__BL_KEY_UI_CLEANUP = destroyUI

track(closeBtn.MouseButton1Click:Connect(destroyUI))
track(getKeyBtn.MouseEnter:Connect(function()
    TweenService:Create(getKeyBtn, TweenInfo.new(0.12), { BackgroundColor3 = COLORS.CtrlHover }):Play()
end))
track(getKeyBtn.MouseLeave:Connect(function()
    TweenService:Create(getKeyBtn, TweenInfo.new(0.12), { BackgroundColor3 = COLORS.Control }):Play()
end))

--// Логика проверки ключа и запуска Vampauth
local busy = false

local function verifyAndRun(rawKey, isAutoSaved)
    if busy or destroyed then return end
    local key = trimKey(rawKey)
    if key == "" then
        setStatus("Please enter a key first.", COLORS.Warn)
        return
    end

    busy = true
    verifyLbl.Text = "Verifying..."
    setStatus(isAutoSaved and "Checking saved key..." or "Connecting to Vampauth...", COLORS.Purple)

    task.spawn(function()
        local prevCleanup = env.__BL_QA_CLEANUP

        -- Прокидываем ключ во все возможные глобальные области для Vampauth
        env.script_key = key
        _G.script_key = key
        pcall(function()
            local g = getfenv(0)
            if type(g) == "table" then g.script_key = key end
        end)

        local httpOk, sourceOrErr = safeHttpGet(CONFIG.LOADER_URL)
        if not httpOk then
            busy = false
            if not destroyed then
                verifyLbl.Text = "Verify & Load"
                setStatus("Network error: " .. tostring(sourceOrErr):sub(1, 45), COLORS.Error)
            end
            return
        end

        local loadFn = loadstring or load
        local compiled, compileErr = loadFn(sourceOrErr)
        if type(compiled) ~= "function" then
            busy = false
            if not destroyed then
                verifyLbl.Text = "Verify & Load"
                setStatus("Loader compile error.", COLORS.Error)
            end
            warn("[BL KeyLoader] Compile error:", compileErr)
            return
        end

        -- Гарантируем видимость script_key внутри скомпилированного лоадера
        if type(setfenv) == "function" then
            pcall(function()
                local loaderEnv = setmetatable({ script_key = key }, { __index = env })
                setfenv(compiled, loaderEnv)
            end)
        end

        local runOk, runErr = pcall(compiled)
        if not runOk then
            if isAutoSaved then
                safeDeleteFile(CONFIG.KEY_FILE)
            end
            busy = false
            if not destroyed then
                verifyLbl.Text = "Verify & Load"
                setStatus("Invalid or expired key.", COLORS.Error)
            end
            warn("[BL KeyLoader] Loader rejected key:", runErr)
            return
        end

        -- Ждём до 4 секунд инициализации основного хаба (__BL_QA_CLEANUP)
        local hubLoaded = false
        for _ = 1, 26 do
            if type(env.__BL_QA_CLEANUP) == "function" and env.__BL_QA_CLEANUP ~= prevCleanup then
                hubLoaded = true
                break
            end
            task.wait(0.15)
        end

        if hubLoaded then
            safeWriteFile(CONFIG.KEY_FILE, key)
            setStatus("Key valid! Hub loaded.", COLORS.Success)
            task.wait(0.45)
            destroyUI()
        else
            if isAutoSaved then
                safeDeleteFile(CONFIG.KEY_FILE)
                setStatus("Saved key expired. Get a new key.", COLORS.Warn)
            else
                setStatus("Key rejected or expired. Try Get Key.", COLORS.Error)
            end
            busy = false
            if not destroyed then
                verifyLbl.Text = "Verify & Load"
            end
        end
    end)
end

track(getKeyBtn.MouseButton1Click:Connect(function()
    if safeSetClipboard(CONFIG.KEY_URL) then
        setStatus("Key link copied! Paste it in your browser.", COLORS.Success)
    else
        keyBox.Text = CONFIG.KEY_URL
        setStatus("Clipboard blocked — copy the link from the box.", COLORS.Warn)
    end
end))

track(verifyBtn.MouseButton1Click:Connect(function()
    verifyAndRun(keyBox.Text, false)
end))

track(keyBox.FocusLost:Connect(function(enterPressed)
    if enterPressed then
        verifyAndRun(keyBox.Text, false)
    end
end))

-- Автопроверка ранее сохранённого ключа при запуске
local savedKey = trimKey(safeReadFile(CONFIG.KEY_FILE) or "")
if savedKey ~= "" then
    keyBox.Text = savedKey
    verifyAndRun(savedKey, true)
end
