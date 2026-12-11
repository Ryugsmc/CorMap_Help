--[[
CANVAS MAPS v0.7 - MAP OBJECT LIBRARY
Manual COR world-map editor with floating bubble + persistent autosave.
Data is stored locally through executor file APIs when available:
  CanvasMaps/COR_Map.json
If file APIs are unavailable, the editor remains usable but data only lasts
for the current script session. Export/Import JSON are provided as fallback.
]]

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
    version = 7,
    title = "COR World Map",
    mapId = "COR-MAP-001",
    nextObjectId = 1,
    objects = {},
    roadNodes = {},
    roadEdges = {},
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
mapData.version = 7
mapData.mapId = mapData.mapId or "COR-MAP-001"
mapData.roadNodes = mapData.roadNodes or {}
mapData.roadEdges = mapData.roadEdges or {}
local maxId = 0
for _, obj in ipairs(mapData.objects) do
    if type(obj) == "table" then
        local n = tonumber(tostring(obj.id or ""):match("(%d+)$"))
        if n and n > maxId then maxId = n end
    end
end
mapData.nextObjectId = math.max(tonumber(mapData.nextObjectId) or 1, maxId + 1)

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
local tools = {"Dirt Road", "Paving", "Asphalt", "Building", "Rice Field", "River", "Bridge", "Landmark", "Erase"}
local toolButtons = {}
for i, toolName in ipairs(tools) do
    local b = button(toolbar, toolName, UDim2.new(1, -16, 0, 27), UDim2.fromOffset(8, 32 + (i-1)*29))
    toolButtons[toolName] = b
    b.MouseButton1Click:Connect(function()
        selectedTool = toolName
        for name, item in pairs(toolButtons) do
            item.BackgroundColor3 = name == selectedTool and Color3.fromRGB(54, 105, 145) or Color3.fromRGB(48, 59, 76)
        end
    end)
end
toolButtons.Road.BackgroundColor3 = Color3.fromRGB(54, 105, 145)

local saveButton = button(toolbar, "SAVE NOW", UDim2.new(1, -16, 0, 28), UDim2.fromOffset(8, 300))
saveButton.BackgroundColor3 = Color3.fromRGB(45, 105, 78)
local loadButton = button(toolbar, "LOAD FILE", UDim2.new(1, -16, 0, 28), UDim2.fromOffset(8, 332))
local exportButton = button(toolbar, "EXPORT JSON", UDim2.new(1, -16, 0, 28), UDim2.fromOffset(8, 364))
local importButton = button(toolbar, "IMPORT JSON", UDim2.new(1, -16, 0, 28), UDim2.fromOffset(8, 396))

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

local status = label(main, "Auto Save: data objek + ID + alamat", UDim2.new(1, -20, 0, 18), UDim2.fromOffset(148, 510), 10)
status.TextColor3 = Color3.fromRGB(165, 190, 175)

local function makeLabel(parent, text, size, pos, color, fontSize)
    local t = Instance.new("TextLabel")
    t.BackgroundTransparency = 1
    t.Text = text
    t.TextColor3 = color or Color3.new(1,1,1)
    t.Font = Enum.Font.GothamBold
    t.TextSize = fontSize or 10
    t.TextScaled = false
    t.Size = size
    t.Position = pos
    t.Parent = parent
    return t
end

local rendered = {}
local function renderObjects()
    for _, item in ipairs(rendered) do if item and item.Parent then item:Destroy() end end
    table.clear(rendered)
    for _, obj in ipairs(mapData.objects) do
        if type(obj) == "table" and type(obj.x) == "number" and type(obj.y) == "number" then
            local kind = obj.kind or "Landmark"
            local holder = Instance.new("Frame")
            holder.Name = tostring(obj.id or "MapObject")
            holder.BackgroundTransparency = 1
            holder.BorderSizePixel = 0
            holder.Position = UDim2.fromOffset(obj.x, obj.y)
            holder.Size = UDim2.fromOffset(obj.w or 36, obj.h or 28)
            holder.Rotation = obj.rotation or 0
            holder.Parent = grid
            table.insert(rendered, holder)
            local function part(name, pos, size, color, transparency)
                local f = Instance.new("Frame")
                f.Name = name; f.BorderSizePixel = 0; f.Position = pos; f.Size = size
                f.BackgroundColor3 = color; f.BackgroundTransparency = transparency or 0
                f.Parent = holder; return f
            end
            if kind == "Dirt Road" then
                part("DirtSurface", UDim2.fromScale(0,0.22), UDim2.fromScale(1,0.56), Color3.fromRGB(151,111,69))
                part("DirtEdgeTop", UDim2.fromScale(0,0.12), UDim2.fromScale(1,0.10), Color3.fromRGB(190,153,105))
                part("DirtEdgeBottom", UDim2.fromScale(0,0.78), UDim2.fromScale(1,0.10), Color3.fromRGB(190,153,105))
            elseif kind == "Paving" then
                part("PavingBase", UDim2.fromScale(0,0.12), UDim2.fromScale(1,0.76), Color3.fromRGB(133,139,143))
                for x=0,3 do part("PaverJoint", UDim2.new(x/4,0,0.12,0), UDim2.new(0,1,0,holder.AbsoluteSize.Y*0.76), Color3.fromRGB(85,92,98), 0.15) end
            elseif kind == "Asphalt" then
                part("AsphaltBase", UDim2.fromScale(0,0.08), UDim2.fromScale(1,0.84), Color3.fromRGB(48,55,63))
                part("LaneMark", UDim2.fromScale(0.08,0.48), UDim2.fromScale(0.84,0.06), Color3.fromRGB(238,215,120))
            elseif kind == "Building" then
                part("BuildingBody", UDim2.fromScale(0.12,0.25), UDim2.fromScale(0.76,0.68), Color3.fromRGB(190,174,143))
                local roof = part("Roof", UDim2.fromScale(0.04,0.02), UDim2.fromScale(0.92,0.38), Color3.fromRGB(139,65,58))
                roof.Rotation = 0
                part("Door", UDim2.fromScale(0.42,0.62), UDim2.fromScale(0.17,0.31), Color3.fromRGB(74,51,38))
                part("Window", UDim2.fromScale(0.20,0.43), UDim2.fromScale(0.17,0.16), Color3.fromRGB(112,184,205))
                part("Window2", UDim2.fromScale(0.64,0.43), UDim2.fromScale(0.17,0.16), Color3.fromRGB(112,184,205))
            elseif kind == "Rice Field" then
                local base = part("Field", UDim2.fromScale(0,0), UDim2.fromScale(1,1), Color3.fromRGB(91,143,77))
                corner(base, 4)
                for x=1,3 do part("PaddyRow", UDim2.new(x/4,0,0.08,0), UDim2.new(0,2,0.84,0), Color3.fromRGB(177,190,105)) end
                part("WaterChannel", UDim2.fromScale(0,0.82), UDim2.fromScale(1,0.12), Color3.fromRGB(91,166,184))
            elseif kind == "River" then
                part("RiverWater", UDim2.fromScale(0,0.08), UDim2.fromScale(1,0.84), Color3.fromRGB(48,139,190))
                part("RiverShimmer", UDim2.fromScale(0.08,0.25), UDim2.fromScale(0.72,0.07), Color3.fromRGB(160,220,235), 0.15)
            elseif kind == "Bridge" then
                part("BridgeDeck", UDim2.fromScale(0,0.18), UDim2.fromScale(1,0.64), Color3.fromRGB(166,157,139))
                part("BridgeRailTop", UDim2.fromScale(0,0.05), UDim2.fromScale(1,0.10), Color3.fromRGB(75,83,91))
                part("BridgeRailBottom", UDim2.fromScale(0,0.85), UDim2.fromScale(1,0.10), Color3.fromRGB(75,83,91))
                for x=0,4 do part("DeckLine", UDim2.new(x/5,0,0.20,0), UDim2.new(0,1,0,holder.AbsoluteSize.Y*0.60), Color3.fromRGB(115,108,98), 0.25) end
            else
                local marker = part("LandmarkMarker", UDim2.fromScale(0.12,0.12), UDim2.fromScale(0.76,0.76), Color3.fromRGB(232,177,67))
                corner(marker, 20)
                makeLabel(holder, "★", UDim2.fromScale(1,1), UDim2.fromScale(0,0), Color3.fromRGB(60,45,20), 15)
            end
            if obj.name and obj.name ~= "" then
                makeLabel(holder, tostring(obj.name), UDim2.new(1,30,0,14), UDim2.new(0,0,1,0), Color3.fromRGB(245,245,235), 9)
            end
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
    x = math.clamp(math.floor(x), 0, (cfg and cfg.canvasWidth or 1200) - 50)
    y = math.clamp(math.floor(y), 0, (cfg and cfg.canvasHeight or 900) - 50)
    if selectedTool == "Erase" then
        for i = #mapData.objects, 1, -1 do
            local o = mapData.objects[i]
            if math.abs((o.x or 0) - x) < 45 and math.abs((o.y or 0) - y) < 45 then
                table.remove(mapData.objects, i); break
            end
        end
    else
        local dims = {
            ["Dirt Road"]={w=58,h=22}, ["Paving"]={w=58,h=24}, ["Asphalt"]={w=64,h=28},
            Building={w=48,h=44}, ["Rice Field"]={w=76,h=58}, River={w=80,h=24},
            Bridge={w=64,h=34}, Landmark={w=24,h=24}
        }
        local d = dims[selectedTool] or {w=32,h=24}
        local id = "CM-" .. string.format("%06d", tonumber(mapData.nextObjectId) or 1)
        mapData.nextObjectId = (tonumber(mapData.nextObjectId) or 1) + 1
        local obj = {id=id, kind=selectedTool, x=x, y=y, w=d.w, h=d.h, rotation=0,
            name=selectedTool .. " " .. id, address="COR / " .. id,
            mapPosition={x=x,y=y}, entrance={x=x+d.w/2,y=y+d.h}}
        table.insert(mapData.objects, obj)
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


-- Compact startup panel shown immediately after executing the script.
-- The full editor stays hidden until the user chooses to open it.
main.Visible = false

local launcher = Instance.new("Frame")
launcher.Name = "CanvasMapsLauncher"
launcher.Size = UDim2.fromOffset(200, 200)
launcher.Position = UDim2.new(0, 18, 0.25, 0)
launcher.BackgroundColor3 = Color3.fromRGB(22, 27, 36)
launcher.BackgroundTransparency = 0.06
launcher.Parent = gui
corner(launcher, 12)
stroke(launcher, 0.2)

local launchHeader = Instance.new("Frame")
launchHeader.Size = UDim2.new(1, 0, 0, 38)
launchHeader.BackgroundColor3 = Color3.fromRGB(31, 39, 52)
launchHeader.Parent = launcher
corner(launchHeader, 10)
label(launchHeader, "CANVAS MAPS", UDim2.new(1, -12, 1, 0), UDim2.fromOffset(10, 0), 13)

local launchInfo = label(launcher, "COR WORLD MAP", UDim2.new(1, -20, 0, 22), UDim2.fromOffset(10, 48), 11)
launchInfo.TextColor3 = Color3.fromRGB(170, 190, 210)

local openEditorButton = button(launcher, "BUKA EDITOR", UDim2.new(1, -20, 0, 36), UDim2.fromOffset(10, 78))
openEditorButton.BackgroundColor3 = Color3.fromRGB(45, 105, 145)
local openSettingsButton = button(launcher, "PENGATURAN", UDim2.new(1, -20, 0, 32), UDim2.fromOffset(10, 120))
local launcherMinimizeButton = button(launcher, "SEMBUNYIKAN", UDim2.new(1, -20, 0, 28), UDim2.fromOffset(10, 158))

openEditorButton.MouseButton1Click:Connect(function()
    launcher.Visible = false
    main.Visible = true
end)
openSettingsButton.MouseButton1Click:Connect(function()
    launcher.Visible = false
    main.Visible = true
    settingsPanel.Visible = true
end)
launcherMinimizeButton.MouseButton1Click:Connect(function()
    launcher.Visible = false
    bubble.Visible = true
end)

-- Drag the compact launcher around the screen.
local launchDragging, launchStart, launchOrigin = false, nil, nil
launchHeader.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        launchDragging = true
        launchStart = input.Position
        launchOrigin = launcher.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then launchDragging = false end
        end)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if launchDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - launchStart
        launcher.Position = UDim2.new(launchOrigin.X.Scale, launchOrigin.X.Offset + delta.X, launchOrigin.Y.Scale, launchOrigin.Y.Offset + delta.Y)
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
