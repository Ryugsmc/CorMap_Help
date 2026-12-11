local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local DATA_FOLDER = "CanvasMaps"
local DATA_FILE = DATA_FOLDER .. "/COR_Map.json"
local FILE_API = type(writefile) == "function"
    and type(readfile) == "function"
    and type(isfile) == "function"

local function ensureFolder()
    if type(makefolder) == "function" and type(isfolder) == "function" then
        if not isfolder(DATA_FOLDER) then
            pcall(makefolder, DATA_FOLDER)
        end
    end
end

local mapData = {
    version = 5,
    title = "COR World Map",
    objects = {},
    view = { zoom = 1 }
}

local function saveData()
    if not FILE_API then return false, "File API tidak tersedia" end
    ensureFolder()
    local ok, encoded = pcall(function()
        return HttpService:JSONEncode(mapData)
    end)
    if not ok then return false, "Gagal membuat JSON" end
    local written = pcall(writefile, DATA_FILE, encoded)
    return written, written and "Tersimpan: " .. DATA_FILE or "Gagal menulis file"
end

local function loadData()
    if not FILE_API then return false, "File API tidak tersedia" end
    local exists = false
    local okCheck, result = pcall(isfile, DATA_FILE)
    if okCheck then exists = result end
    if not exists then return false, "Belum ada file peta tersimpan" end
    local okRead, raw = pcall(readfile, DATA_FILE)
    if not okRead then return false, "Gagal membaca file peta" end
    local okDecode, decoded = pcall(function()
        return HttpService:JSONDecode(raw)
    end)
    if not okDecode or type(decoded) ~= "table" or type(decoded.objects) ~= "table" then
        return false, "File peta tidak valid"
    end
    mapData = decoded
    return true, "Peta berhasil dimuat"
end

-- Load previous map before building the interface.
loadData()

local old = playerGui:FindFirstChild("CanvasMapsGui")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "CanvasMapsGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.Parent = playerGui

local function corner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 8)
    c.Parent = parent
    return c
end

local function stroke(parent, transparency)
    local s = Instance.new("UIStroke")
    s.Color = Color3.fromRGB(100, 115, 135)
    s.Transparency = transparency or 0.45
    s.Thickness = 1
    s.Parent = parent
end

local function label(parent, text, size, pos, fontSize)
    local t = Instance.new("TextLabel")
    t.BackgroundTransparency = 1
    t.Text = text
    t.TextColor3 = Color3.fromRGB(235, 240, 248)
    t.Font = Enum.Font.Gotham
    t.TextSize = fontSize or 13
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.Size = size
    t.Position = pos
    t.Parent = parent
    return t
end

local function button(parent, text, size, pos)
    local b = Instance.new("TextButton")
    b.Size = size
    b.Position = pos
    b.BackgroundColor3 = Color3.fromRGB(48, 59, 76)
    b.TextColor3 = Color3.fromRGB(240, 244, 250)
    b.Text = text
    b.Font = Enum.Font.GothamMedium
    b.TextSize = 12
    b.AutoButtonColor = true
    b.Parent = parent
    corner(b, 7)
    return b
end

local main = Instance.new("Frame")
main.Name = "Editor"
main.Size = UDim2.fromOffset(820, 520)
main.Position = UDim2.new(0.5, -410, 0.5, -260)
main.BackgroundColor3 = Color3.fromRGB(22, 27, 36)
main.BackgroundTransparency = 0.08
main.Parent = gui
-- Responsive scale: keep the editor compact on mobile/landscape screens.
local mainScale = Instance.new("UIScale")
mainScale.Name = "ResponsiveScale"
mainScale.Scale = 0.78
mainScale.Parent = main
local function updateEditorScale()
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    -- Compact default, with further reduction on small screens.
    local fitX = viewport.X / 1050
    local fitY = viewport.Y / 680
    mainScale.Scale = math.clamp(math.min(0.82, fitX, fitY), 0.55, 0.82)
end
updateEditorScale()
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateEditorScale)
end
corner(main, 12)
stroke(main, 0.2)

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 42)
header.BackgroundColor3 = Color3.fromRGB(31, 39, 52)
header.Parent = main
corner(header, 12)
label(header, "CANVAS MAPS  /  COR WORLD EDITOR", UDim2.new(1, -150, 1, 0), UDim2.fromOffset(14, 0), 14)

local minimize = button(header, "_", UDim2.fromOffset(34, 28), UDim2.new(1, -82, 0, 7))
local close = button(header, "×", UDim2.fromOffset(34, 28), UDim2.new(1, -42, 0, 7))
local settingsButton = button(header, "SET", UDim2.fromOffset(42, 28), UDim2.new(1, -132, 0, 7))
close.BackgroundColor3 = Color3.fromRGB(120, 54, 58)

local toolbar = Instance.new("Frame")
toolbar.Position = UDim2.fromOffset(10, 52)
toolbar.Size = UDim2.fromOffset(126, 458)
toolbar.BackgroundColor3 = Color3.fromRGB(29, 36, 48)
toolbar.Parent = main
corner(toolbar, 9)

label(toolbar, "TOOLS", UDim2.new(1, -16, 0, 24), UDim2.fromOffset(9, 7), 11)
local selectedTool = "Road"
local tools = {"Road", "Path", "Building", "Area", "Landmark", "Erase"}
local toolButtons = {}
for i, toolName in ipairs(tools) do
    local b = button(toolbar, toolName, UDim2.new(1, -16, 0, 34), UDim2.fromOffset(8, 34 + (i-1)*40))
    toolButtons[toolName] = b
    b.MouseButton1Click:Connect(function()
        selectedTool = toolName
        for name, item in pairs(toolButtons) do
            item.BackgroundColor3 = name == selectedTool and Color3.fromRGB(54, 105, 145) or Color3.fromRGB(48, 59, 76)
        end
    end)
end
toolButtons.Road.BackgroundColor3 = Color3.fromRGB(54, 105, 145)

local saveButton = button(toolbar, "SAVE NOW", UDim2.new(1, -16, 0, 32), UDim2.fromOffset(8, 290))
saveButton.BackgroundColor3 = Color3.fromRGB(45, 105, 78)
local loadButton = button(toolbar, "LOAD FILE", UDim2.new(1, -16, 0, 32), UDim2.fromOffset(8, 328))
local exportButton = button(toolbar, "EXPORT JSON", UDim2.new(1, -16, 0, 32), UDim2.fromOffset(8, 366))
local importButton = button(toolbar, "IMPORT JSON", UDim2.new(1, -16, 0, 32), UDim2.fromOffset(8, 404))

local canvas = Instance.new("ScrollingFrame")
canvas.Name = "MapCanvas"
canvas.Position = UDim2.fromOffset(146, 52)
canvas.Size = UDim2.fromOffset(664, 458)
canvas.BackgroundColor3 = Color3.fromRGB(17, 24, 31)
canvas.BackgroundTransparency = 0.05
canvas.BorderSizePixel = 0
canvas.ScrollBarThickness = 8
canvas.CanvasSize = UDim2.fromOffset(1200, 900)
canvas.Parent = main
corner(canvas, 9)

local grid = Instance.new("Frame")
grid.Name = "Grid"
grid.Size = UDim2.fromOffset(1200, 900)
grid.BackgroundTransparency = 1
grid.Parent = canvas

for x = 0, 1200, 40 do
    local line = Instance.new("Frame")
    line.BorderSizePixel = 0
    line.BackgroundColor3 = Color3.fromRGB(54, 67, 78)
    line.BackgroundTransparency = 0.68
    line.Size = UDim2.fromOffset(1, 900)
    line.Position = UDim2.fromOffset(x, 0)
    line.Parent = grid
end
for y = 0, 900, 40 do
    local line = Instance.new("Frame")
    line.BorderSizePixel = 0
    line.BackgroundColor3 = Color3.fromRGB(54, 67, 78)
    line.BackgroundTransparency = 0.68
    line.Size = UDim2.fromOffset(1200, 1)
    line.Position = UDim2.fromOffset(0, y)
    line.Parent = grid
end

local status = label(main, "Auto Save: aktif bila file API executor tersedia", UDim2.new(1, -20, 0, 18), UDim2.fromOffset(148, 510), 10)
status.TextColor3 = Color3.fromRGB(165, 190, 175)

local function objectColor(kind)
    local colors = {
        Road = Color3.fromRGB(210, 190, 145),
        Path = Color3.fromRGB(190, 170, 125),
        Building = Color3.fromRGB(105, 165, 210),
        Area = Color3.fromRGB(75, 145, 105),
        Landmark = Color3.fromRGB(220, 175, 75)
    }
    return colors[kind] or Color3.fromRGB(220, 80, 80)
end

local rendered = {}
local function renderObjects()
    for _, item in ipairs(rendered) do
        if item and item.Parent then item:Destroy() end
    end
    table.clear(rendered)
    for _, obj in ipairs(mapData.objects) do
        if type(obj) == "table" and type(obj.x) == "number" and type(obj.y) == "number" then
            local f = Instance.new("Frame")
            f.BorderSizePixel = 0
            f.BackgroundColor3 = objectColor(obj.kind)
            f.BackgroundTransparency = obj.kind == "Area" and 0.55 or 0.12
            f.Position = UDim2.fromOffset(obj.x, obj.y)
            f.Size = UDim2.fromOffset(obj.w or 28, obj.h or 8)
            f.Rotation = obj.rotation or 0
            f.Parent = grid
            if obj.kind == "Landmark" then corner(f, 20) end
            table.insert(rendered, f)
        end
    end
end
renderObjects()

local saveQueued = false
local function queueAutosave()
    if saveQueued then return end
    saveQueued = true
    task.delay(1.2, function()
        saveQueued = false
        local ok, message = saveData()
        if ok then
            status.Text = "Auto Save: tersimpan ke " .. DATA_FILE
        elseif not FILE_API then
            status.Text = "Auto Save tidak didukung executor ini. Gunakan Export JSON."
        else
            status.Text = "Auto Save gagal: " .. tostring(message)
        end
    end)
end

local drawing = false
local lastPoint = nil
local function addObject(x, y)
    x = math.clamp(math.floor(x), 0, 1190)
    y = math.clamp(math.floor(y), 0, 890)
    if selectedTool == "Erase" then
        for i = #mapData.objects, 1, -1 do
            local o = mapData.objects[i]
            if math.abs(o.x - x) < 35 and math.abs(o.y - y) < 35 then
                table.remove(mapData.objects, i)
                break
            end
        end
    else
        local dims = {
            Road = {w=54,h=9}, Path = {w=38,h=5},
            Building = {w=34,h=28}, Area = {w=90,h=65},
            Landmark = {w=18,h=18}
        }
        local d = dims[selectedTool] or {w=24,h=12}
        table.insert(mapData.objects, {
            kind = selectedTool, x = x, y = y, w = d.w, h = d.h, rotation = 0
        })
    end
    renderObjects()
    queueAutosave()
end

canvas.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        local p = input.Position
        local localX = p.X - canvas.AbsolutePosition.X + canvas.CanvasPosition.X
        local localY = p.Y - canvas.AbsolutePosition.Y + canvas.CanvasPosition.Y
        addObject(localX, localY)
    end
end)

saveButton.MouseButton1Click:Connect(function()
    local ok, message = saveData()
    status.Text = message
end)

loadButton.MouseButton1Click:Connect(function()
    local ok, message = loadData()
    if ok then renderObjects() end
    status.Text = message
end)

local function showTextPopup(titleText, initialText, onSubmit)
    local popup = Instance.new("Frame")
    popup.Size = UDim2.fromOffset(500, 330)
    popup.Position = UDim2.new(0.5, -250, 0.5, -165)
    popup.BackgroundColor3 = Color3.fromRGB(25, 31, 42)
    popup.Parent = gui
    popup.ZIndex = 20
    corner(popup, 10)
    local title = label(popup, titleText, UDim2.new(1, -50, 0, 30), UDim2.fromOffset(12, 4), 13)
    title.ZIndex = 21
    local box = Instance.new("TextBox")
    box.ClearTextOnFocus = false
    box.MultiLine = true
    box.TextWrapped = false
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.TextYAlignment = Enum.TextYAlignment.Top
    box.Text = initialText or ""
    box.Size = UDim2.new(1, -20, 1, -88)
    box.Position = UDim2.fromOffset(10, 38)
    box.BackgroundColor3 = Color3.fromRGB(13, 18, 25)
    box.TextColor3 = Color3.fromRGB(230, 235, 242)
    box.TextSize = 12
    box.Font = Enum.Font.Code
    box.Parent = popup
    box.ZIndex = 21
    local submit = button(popup, "APPLY", UDim2.fromOffset(90, 30), UDim2.new(1, -190, 1, -40))
    submit.ZIndex = 21
    local cancel = button(popup, "CLOSE", UDim2.fromOffset(90, 30), UDim2.new(1, -95, 1, -40))
    cancel.ZIndex = 21
    submit.MouseButton1Click:Connect(function()
        onSubmit(box.Text)
        popup:Destroy()
    end)
    cancel.MouseButton1Click:Connect(function() popup:Destroy() end)
end

exportButton.MouseButton1Click:Connect(function()
    local ok, encoded = pcall(function() return HttpService:JSONEncode(mapData) end)
    if ok then
        showTextPopup("EXPORT JSON - salin teks ini", encoded, function() end)
    else
        status.Text = "Export JSON gagal"
    end
end)

importButton.MouseButton1Click:Connect(function()
    showTextPopup("IMPORT JSON - tempel data peta", "", function(raw)
        local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
        if ok and type(decoded) == "table" and type(decoded.objects) == "table" then
            mapData = decoded
            renderObjects()
            queueAutosave()
            status.Text = "JSON berhasil diimpor"
        else
            status.Text = "JSON tidak valid"
        end
    end)
end)


-- SETTINGS PAGE
local settingsPanel = Instance.new("Frame")
settingsPanel.Name = "SettingsPage"
settingsPanel.Size = UDim2.fromOffset(330, 365)
settingsPanel.Position = UDim2.new(0.5, -165, 0.5, -182)
settingsPanel.BackgroundColor3 = Color3.fromRGB(25, 32, 43)
settingsPanel.Visible = false
settingsPanel.ZIndex = 30
settingsPanel.Parent = main
corner(settingsPanel, 10)
stroke(settingsPanel, 0.2)

local settingsTitle = label(settingsPanel, "CANVAS MAPS SETTINGS", UDim2.new(1, -50, 0, 30), UDim2.fromOffset(12, 4), 13)
settingsTitle.ZIndex = 31
local settingsClose = button(settingsPanel, "×", UDim2.fromOffset(30, 26), UDim2.new(1, -38, 0, 5))
settingsClose.ZIndex = 31
settingsClose.MouseButton1Click:Connect(function()
    settingsPanel.Visible = false
end)

mapData.settings = mapData.settings or {}
local cfg = mapData.settings
cfg.editorWidth = tonumber(cfg.editorWidth) or 820
cfg.editorHeight = tonumber(cfg.editorHeight) or 520
cfg.canvasWidth = tonumber(cfg.canvasWidth) or 1200
cfg.canvasHeight = tonumber(cfg.canvasHeight) or 900
cfg.transparency = tonumber(cfg.transparency) or 0.08
cfg.scale = tonumber(cfg.scale) or 1

local settingsRows = {
    {key="editorWidth", title="Lebar jendela", min=560, max=1100, step=40, unit=" px"},
    {key="editorHeight", title="Tinggi jendela", min=380, max=760, step=30, unit=" px"},
    {key="canvasWidth", title="Lebar area peta", min=600, max=2400, step=100, unit=" px"},
    {key="canvasHeight", title="Panjang area peta", min=500, max=2000, step=100, unit=" px"},
    {key="transparency", title="Transparansi", min=0, max=0.7, step=0.05, unit=""},
    {key="scale", title="Skala UI", min=0.6, max=1.3, step=0.05, unit="x"}
}

local function rebuildGrid()
    for _, child in ipairs(grid:GetChildren()) do
        if child.Name == "SettingsGridLine" then child:Destroy() end
    end
    for x = 0, cfg.canvasWidth, 40 do
        local line = Instance.new("Frame")
        line.Name = "SettingsGridLine"
        line.BorderSizePixel = 0
        line.BackgroundColor3 = Color3.fromRGB(54, 67, 78)
        line.BackgroundTransparency = 0.68
        line.Size = UDim2.fromOffset(1, cfg.canvasHeight)
        line.Position = UDim2.fromOffset(x, 0)
        line.Parent = grid
    end
    for y = 0, cfg.canvasHeight, 40 do
        local line = Instance.new("Frame")
        line.Name = "SettingsGridLine"
        line.BorderSizePixel = 0
        line.BackgroundColor3 = Color3.fromRGB(54, 67, 78)
        line.BackgroundTransparency = 0.68
        line.Size = UDim2.fromOffset(cfg.canvasWidth, 1)
        line.Position = UDim2.fromOffset(0, y)
        line.Parent = grid
    end
    canvas.CanvasSize = UDim2.fromOffset(cfg.canvasWidth, cfg.canvasHeight)
    grid.Size = UDim2.fromOffset(cfg.canvasWidth, cfg.canvasHeight)
end

local function applySettings()
    main.Size = UDim2.fromOffset(cfg.editorWidth, cfg.editorHeight)
    main.BackgroundTransparency = cfg.transparency
    canvas.BackgroundTransparency = math.clamp(cfg.transparency + 0.05, 0, 0.85)
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local autoFit = math.min(0.82, viewport.X / 1050, viewport.Y / 680)
    mainScale.Scale = math.clamp(autoFit * cfg.scale, 0.45, 1.15)
    rebuildGrid()
    queueAutosave()
end

for i, row in ipairs(settingsRows) do
    local y = 42 + (i - 1) * 49
    local title = label(settingsPanel, row.title, UDim2.fromOffset(132, 28), UDim2.fromOffset(12, y), 11)
    title.ZIndex = 31
    local value = label(settingsPanel, "", UDim2.fromOffset(82, 28), UDim2.fromOffset(145, y), 10)
    value.ZIndex = 31
    local minus = button(settingsPanel, "−", UDim2.fromOffset(28, 27), UDim2.fromOffset(238, y))
    local plus = button(settingsPanel, "+", UDim2.fromOffset(28, 27), UDim2.fromOffset(276, y))
    minus.ZIndex, plus.ZIndex = 31, 31

    local function refresh()
        local v = cfg[row.key]
        if row.key == "transparency" then
            value.Text = string.format("%d%%", math.floor(v * 100 + 0.5))
        else
            value.Text = tostring(v) .. row.unit
        end
    end
    refresh()

    minus.MouseButton1Click:Connect(function()
        cfg[row.key] = math.max(row.min, math.floor((cfg[row.key] - row.step) * 100 + 0.5) / 100)
        refresh()
        applySettings()
    end)
    plus.MouseButton1Click:Connect(function()
        cfg[row.key] = math.min(row.max, math.floor((cfg[row.key] + row.step) * 100 + 0.5) / 100)
        refresh()
        applySettings()
    end)
end

local resetSettings = button(settingsPanel, "RESET PENGATURAN", UDim2.fromOffset(150, 28), UDim2.fromOffset(12, 336))
resetSettings.ZIndex = 31
resetSettings.MouseButton1Click:Connect(function()
    cfg.editorWidth, cfg.editorHeight = 820, 520
    cfg.canvasWidth, cfg.canvasHeight = 1200, 900
    cfg.transparency, cfg.scale = 0.08, 1
    for i, row in ipairs(settingsRows) do
        local valueLabel = settingsPanel:GetChildren()
        -- Refresh the displayed values by locating the row's value label.
        for _, obj in ipairs(valueLabel) do
            if obj:IsA("TextLabel") and obj.Position.Y.Offset == 42 + (i - 1) * 49
                and obj.Position.X.Offset == 145 then
                if row.key == "transparency" then
                    obj.Text = "8%"
                else
                    obj.Text = tostring(cfg[row.key]) .. row.unit
                end
            end
        end
    end
    applySettings()
end)

settingsButton.MouseButton1Click:Connect(function()
    settingsPanel.Visible = not settingsPanel.Visible
end)

-- Draggable editor window.
local dragging, dragStart, startPos = false, nil, nil
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

-- Floating bubble remains on screen while the editor is minimized.
local bubble = Instance.new("TextButton")
bubble.Name = "CanvasMapsBubble"
bubble.Size = UDim2.fromOffset(48, 48)
bubble.Position = UDim2.new(0, 24, 0.55, 0)
bubble.BackgroundColor3 = Color3.fromRGB(40, 105, 145)
bubble.Text = "CM"
bubble.TextColor3 = Color3.new(1, 1, 1)
bubble.Font = Enum.Font.GothamBold
bubble.TextSize = 14
bubble.Visible = false
bubble.Parent = gui
corner(bubble, 24)
stroke(bubble, 0.1)

local bubbleDrag, bubbleStart, bubblePos, moved = false, nil, nil, false
bubble.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        bubbleDrag = true
        moved = false
        bubbleStart = input.Position
        bubblePos = bubble.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                bubbleDrag = false
                if not moved then
                    main.Visible = true
                    bubble.Visible = false
                end
            end
        end)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if bubbleDrag and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - bubbleStart
        if math.abs(delta.X) + math.abs(delta.Y) > 6 then moved = true end
        bubble.Position = UDim2.new(bubblePos.X.Scale, bubblePos.X.Offset + delta.X, bubblePos.Y.Scale, bubblePos.Y.Offset + delta.Y)
    end
end)

minimize.MouseButton1Click:Connect(function()
    main.Visible = false
    bubble.Visible = true
end)
close.MouseButton1Click:Connect(function()
    -- Save before closing; the bubble can reopen the editor.
    saveData()
    main.Visible = false
    bubble.Visible = true
end)

if FILE_API then
    status.Text = "Auto Save aktif: " .. DATA_FILE
else
    status.Text = "File API tidak tersedia: gunakan Export JSON agar data tidak hilang"
end
