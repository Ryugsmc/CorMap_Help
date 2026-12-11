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
        if not isfolder(DATA_FOLDER) then pcall(makefolder, DATA_FOLDER) end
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

loadData()
mapData.version = 10
mapData.mapId = mapData.mapId or "COR-MAP-001"
mapData.objects = mapData.objects or {}
mapData.roadNodes = mapData.roadNodes or {}
mapData.roadEdges = mapData.roadEdges or {}
mapData.settings = mapData.settings or {}

local maxId = 0
for _, obj in ipairs(mapData.objects) do
    if type(obj) == "table" then
        local n = tonumber(tostring(obj.id or ""):match("(%d+)$"))
        if n and n > maxId then maxId = n end
    end
end
mapData.nextObjectId = math.max(tonumber(mapData.nextObjectId) or 1, maxId + 1)

-- cfg harus berada di scope sebelum addObject didefinisikan.
local cfg = mapData.settings
cfg.editorWidth = tonumber(cfg.editorWidth) or 820
cfg.editorHeight = tonumber(cfg.editorHeight) or 520
cfg.canvasWidth = tonumber(cfg.canvasWidth) or 1200
cfg.canvasHeight = tonumber(cfg.canvasHeight) or 900
cfg.transparency = tonumber(cfg.transparency) or 0.08
cfg.scale = tonumber(cfg.scale) or 1


-- Katalog bangunan. Data ini disimpan pada objek agar siap dipakai sistem peta berikutnya.
local BUILDING_TYPES = {
    ["Rumah kecil"] = {category="Permukiman", w=38, h=34, body=Color3.fromRGB(196,180,145), roof=Color3.fromRGB(145,70,62)},
    ["Rumah sedang"] = {category="Permukiman", w=48, h=40, body=Color3.fromRGB(205,190,155), roof=Color3.fromRGB(150,76,65)},
    ["Rumah besar"] = {category="Permukiman", w=58, h=48, body=Color3.fromRGB(213,199,166), roof=Color3.fromRGB(135,65,58)},
    ["Rumah bertingkat"] = {category="Permukiman", w=52, h=58, body=Color3.fromRGB(190,194,198), roof=Color3.fromRGB(75,91,110)},
    ["Kompleks perumahan"] = {category="Permukiman", w=76, h=58, body=Color3.fromRGB(192,184,160), roof=Color3.fromRGB(120,75,68)},

    ["Toko kecil"] = {category="Pertokoan", w=42, h=38, body=Color3.fromRGB(190,195,178), roof=Color3.fromRGB(60,116,145)},
    ["Toko sedang"] = {category="Pertokoan", w=52, h=44, body=Color3.fromRGB(196,200,185), roof=Color3.fromRGB(55,105,140)},
    ["Toko besar"] = {category="Pertokoan", w=66, h=52, body=Color3.fromRGB(205,205,190), roof=Color3.fromRGB(55,95,130)},
    ["Ruko"] = {category="Pertokoan", w=42, h=56, body=Color3.fromRGB(190,190,184), roof=Color3.fromRGB(70,95,125)},
    ["Minimarket"] = {category="Pertokoan", w=58, h=46, body=Color3.fromRGB(205,210,195), roof=Color3.fromRGB(55,130,95)},
    ["Pasar"] = {category="Pertokoan", w=76, h=58, body=Color3.fromRGB(190,190,170), roof=Color3.fromRGB(170,120,65)},

    ["Sekolah"] = {category="Fasilitas umum", w=72, h=58, body=Color3.fromRGB(215,195,145), roof=Color3.fromRGB(155,70,60)},
    ["Rumah sakit"] = {category="Fasilitas umum", w=76, h=62, body=Color3.fromRGB(220,225,225), roof=Color3.fromRGB(175,65,70)},
    ["Puskesmas / klinik"] = {category="Fasilitas umum", w=58, h=48, body=Color3.fromRGB(215,225,215), roof=Color3.fromRGB(65,135,100)},
    ["Kantor"] = {category="Fasilitas umum", w=62, h=54, body=Color3.fromRGB(185,195,205), roof=Color3.fromRGB(70,90,115)},
    ["Balai desa"] = {category="Fasilitas umum", w=62, h=50, body=Color3.fromRGB(205,190,155), roof=Color3.fromRGB(135,75,60)},
    ["Kantor polisi"] = {category="Fasilitas umum", w=58, h=48, body=Color3.fromRGB(185,200,215), roof=Color3.fromRGB(45,75,125)},
    ["Pemadam kebakaran"] = {category="Fasilitas umum", w=62, h=48, body=Color3.fromRGB(205,185,175), roof=Color3.fromRGB(165,55,45)},

    ["Restoran"] = {category="Komersial", w=54, h=46, body=Color3.fromRGB(210,185,150), roof=Color3.fromRGB(155,85,55)},
    ["Kafe"] = {category="Komersial", w=44, h=42, body=Color3.fromRGB(195,175,150), roof=Color3.fromRGB(105,75,60)},
    ["Hotel"] = {category="Komersial", w=66, h=72, body=Color3.fromRGB(190,200,210), roof=Color3.fromRGB(65,85,115)},
    ["Mal"] = {category="Komersial", w=82, h=64, body=Color3.fromRGB(190,205,210), roof=Color3.fromRGB(70,115,145)},
    ["Bengkel"] = {category="Komersial", w=58, h=44, body=Color3.fromRGB(175,180,180), roof=Color3.fromRGB(95,105,110)},
    ["SPBU"] = {category="Komersial", w=72, h=54, body=Color3.fromRGB(205,205,190), roof=Color3.fromRGB(55,125,100)},

    ["Gudang"] = {category="Industri", w=74, h=58, body=Color3.fromRGB(165,175,180), roof=Color3.fromRGB(85,100,110)},
    ["Pabrik"] = {category="Industri", w=86, h=68, body=Color3.fromRGB(160,170,175), roof=Color3.fromRGB(90,100,105)},
    ["Kawasan industri"] = {category="Industri", w=96, h=76, body=Color3.fromRGB(155,165,170), roof=Color3.fromRGB(75,90,100)},

    ["Tempat ibadah"] = {category="Bangunan khusus", w=62, h=58, body=Color3.fromRGB(220,215,190), roof=Color3.fromRGB(85,125,105)},
    ["Terminal"] = {category="Bangunan khusus", w=82, h=58, body=Color3.fromRGB(185,195,200), roof=Color3.fromRGB(70,100,125)},
    ["Stasiun"] = {category="Bangunan khusus", w=76, h=52, body=Color3.fromRGB(195,195,180), roof=Color3.fromRGB(95,90,80)},
    ["Pelabuhan"] = {category="Bangunan khusus", w=86, h=60, body=Color3.fromRGB(165,185,195), roof=Color3.fromRGB(65,105,125)},
    ["Menara"] = {category="Bangunan khusus", w=30, h=76, body=Color3.fromRGB(175,185,190), roof=Color3.fromRGB(90,105,115)},
    ["Gedung olahraga"] = {category="Bangunan khusus", w=82, h=62, body=Color3.fromRGB(190,195,205), roof=Color3.fromRGB(80,105,145)}
}

local buildingCategories = {
    "Permukiman", "Pertokoan", "Fasilitas umum",
    "Komersial", "Industri", "Bangunan khusus"
}
local selectedBuildingType = "Rumah kecil"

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
    return s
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

local function makeLabel(parent, text, size, pos, color, fontSize)
    local t = Instance.new("TextLabel")
    t.BackgroundTransparency = 1
    t.Text = text
    t.TextColor3 = color or Color3.new(1, 1, 1)
    t.Font = Enum.Font.GothamBold
    t.TextSize = fontSize or 10
    t.TextScaled = false
    t.Size = size
    t.Position = pos
    t.Parent = parent
    return t
end

local main = Instance.new("Frame")
main.Name = "Editor"
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Size = UDim2.fromOffset(cfg.editorWidth, cfg.editorHeight)
main.Position = UDim2.fromScale(0.5, 0.5)
main.BackgroundColor3 = Color3.fromRGB(22, 27, 36)
main.BackgroundTransparency = cfg.transparency
main.Visible = false
main.Parent = gui

local mainScale = Instance.new("UIScale")
mainScale.Name = "ResponsiveScale"
mainScale.Scale = 0.78
mainScale.Parent = main

local function updateEditorScale()
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local fitX = viewport.X / (cfg.editorWidth + 40)
    local fitY = viewport.Y / (cfg.editorHeight + 40)
    local autoFit = math.min(0.82, fitX, fitY)
    mainScale.Scale = math.clamp(autoFit * cfg.scale, 0.45, 1.15)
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

local selectedTool = "Dirt Road"
local buildingPanel = nil
local tools = {"Select / Move", "Dirt Road", "Paving", "Asphalt", "Building", "Rice Field", "River", "Bridge", "Landmark", "Erase"}
local toolButtons = {}
for i, toolName in ipairs(tools) do
    local b = button(toolbar, toolName, UDim2.new(1, -16, 0, 25), UDim2.fromOffset(8, 32 + (i - 1) * 26))
    toolButtons[toolName] = b
    b.MouseButton1Click:Connect(function()
        if toolName == "Building" then
            if buildingPanel then buildingPanel.Visible = not buildingPanel.Visible end
            return
        end
        selectedTool = toolName
        if buildingPanel then buildingPanel.Visible = false end
        for name, item in pairs(toolButtons) do
            item.BackgroundColor3 = name == selectedTool
                and Color3.fromRGB(54, 105, 145)
                or Color3.fromRGB(48, 59, 76)
        end
    end)
end
toolButtons[selectedTool].BackgroundColor3 = Color3.fromRGB(54, 105, 145)

local saveButton = button(toolbar, "SAVE NOW", UDim2.new(1, -16, 0, 28), UDim2.fromOffset(8, 300))
saveButton.BackgroundColor3 = Color3.fromRGB(45, 105, 78)
local loadButton = button(toolbar, "LOAD FILE", UDim2.new(1, -16, 0, 28), UDim2.fromOffset(8, 332))
local exportButton = button(toolbar, "EXPORT JSON", UDim2.new(1, -16, 0, 28), UDim2.fromOffset(8, 364))
local importButton = button(toolbar, "IMPORT JSON", UDim2.new(1, -16, 0, 28), UDim2.fromOffset(8, 396))
local resetMapButton = button(toolbar, "RESET MAP", UDim2.new(1, -16, 0, 28), UDim2.fromOffset(8, 428))
resetMapButton.BackgroundColor3 = Color3.fromRGB(125, 62, 62)

local canvas = Instance.new("ScrollingFrame")
canvas.Name = "MapCanvas"
canvas.Position = UDim2.fromOffset(146, 52)
canvas.Size = UDim2.fromOffset(664, 458)
canvas.BackgroundColor3 = Color3.fromRGB(17, 24, 31)
canvas.BackgroundTransparency = math.clamp(cfg.transparency + 0.05, 0, 0.85)
canvas.BorderSizePixel = 0
canvas.ScrollBarThickness = 8
canvas.CanvasSize = UDim2.fromOffset(cfg.canvasWidth, cfg.canvasHeight)
canvas.Parent = main
corner(canvas, 9)


-- Panel katalog bangunan, dibuat di atas area peta dan dapat digulir di layar kecil.
buildingPanel = Instance.new("Frame")
buildingPanel.Name = "BuildingCatalogue"
buildingPanel.Size = UDim2.fromOffset(244, 390)
buildingPanel.Position = UDim2.new(1, -254, 0, 60)
buildingPanel.BackgroundColor3 = Color3.fromRGB(25, 32, 43)
buildingPanel.Visible = false
buildingPanel.ZIndex = 15
buildingPanel.Parent = main
corner(buildingPanel, 10)
stroke(buildingPanel, 0.2)

local catalogueTitle = label(buildingPanel, "KATALOG BANGUNAN", UDim2.new(1, -42, 0, 28), UDim2.fromOffset(10, 4), 12)
catalogueTitle.ZIndex = 16
local catalogueClose = button(buildingPanel, "×", UDim2.fromOffset(28, 25), UDim2.new(1, -34, 0, 5))
catalogueClose.ZIndex = 16
catalogueClose.MouseButton1Click:Connect(function()
    buildingPanel.Visible = false
end)

local catalogueHint = label(buildingPanel, "Pilih jenis, lalu ketuk lokasi pada peta.", UDim2.new(1, -16, 0, 28), UDim2.fromOffset(9, 31), 9)
catalogueHint.TextColor3 = Color3.fromRGB(170, 190, 210)
catalogueHint.ZIndex = 16

local catalogueSearch = Instance.new("TextBox")
catalogueSearch.Name = "SearchBuilding"
catalogueSearch.Size = UDim2.new(1, -18, 0, 28)
catalogueSearch.Position = UDim2.fromOffset(9, 62)
catalogueSearch.BackgroundColor3 = Color3.fromRGB(15, 21, 29)
catalogueSearch.TextColor3 = Color3.fromRGB(235, 240, 248)
catalogueSearch.PlaceholderColor3 = Color3.fromRGB(145, 155, 170)
catalogueSearch.PlaceholderText = "Cari jenis bangunan..."
catalogueSearch.Text = ""
catalogueSearch.ClearTextOnFocus = false
catalogueSearch.Font = Enum.Font.Gotham
catalogueSearch.TextSize = 11
catalogueSearch.Parent = buildingPanel
catalogueSearch.ZIndex = 16
corner(catalogueSearch, 6)

local catalogueList = Instance.new("ScrollingFrame")
catalogueList.Name = "BuildingTypeList"
catalogueList.Position = UDim2.fromOffset(8, 98)
catalogueList.Size = UDim2.new(1, -16, 1, -106)
catalogueList.BackgroundColor3 = Color3.fromRGB(18, 24, 33)
catalogueList.BorderSizePixel = 0
catalogueList.ScrollBarThickness = 5
catalogueList.CanvasSize = UDim2.fromOffset(0, 0)
catalogueList.Parent = buildingPanel
catalogueList.ZIndex = 16
corner(catalogueList, 7)

local catalogueLayout = Instance.new("UIListLayout")
catalogueLayout.Padding = UDim.new(0, 3)
catalogueLayout.SortOrder = Enum.SortOrder.LayoutOrder
catalogueLayout.Parent = catalogueList

local function rebuildBuildingCatalogue(filterText)
    for _, child in ipairs(catalogueList:GetChildren()) do
        if child:IsA("GuiObject") and child ~= catalogueLayout then child:Destroy() end
    end
    local query = string.lower(filterText or "")
    local order = 0
    for _, categoryName in ipairs(buildingCategories) do
        local matching = {}
        for subtype, definition in pairs(BUILDING_TYPES) do
            if definition.category == categoryName and (query == "" or string.find(string.lower(subtype), query, 1, true)) then
                table.insert(matching, subtype)
            end
        end
        table.sort(matching)
        if #matching > 0 then
            order += 1
            local heading = label(catalogueList, string.upper(categoryName), UDim2.new(1, -8, 0, 23), UDim2.fromOffset(5, 0), 10)
            heading.TextColor3 = Color3.fromRGB(110, 180, 215)
            heading.LayoutOrder = order
            heading.ZIndex = 17
            for _, subtype in ipairs(matching) do
                order += 1
                local itemButton = button(catalogueList, subtype, UDim2.new(1, -8, 0, 27), UDim2.fromOffset(4, 0))
                itemButton.TextXAlignment = Enum.TextXAlignment.Left
                itemButton.Text = "  " .. subtype
                itemButton.TextSize = 10
                itemButton.LayoutOrder = order
                itemButton.ZIndex = 17
                if subtype == selectedBuildingType then
                    itemButton.BackgroundColor3 = Color3.fromRGB(54, 105, 145)
                end
                itemButton.MouseButton1Click:Connect(function()
                    selectedBuildingType = subtype
                    selectedTool = "Building"
                    for name, toolButton in pairs(toolButtons) do
                        toolButton.BackgroundColor3 = name == "Building"
                            and Color3.fromRGB(54, 105, 145)
                            or Color3.fromRGB(48, 59, 76)
                    end
                    catalogueHint.Text = "Dipilih: " .. subtype .. " | Ketuk peta untuk menempatkan."
                    rebuildBuildingCatalogue(catalogueSearch.Text)
                end)
            end
        end
    end
    task.defer(function()
        catalogueList.CanvasSize = UDim2.fromOffset(0, catalogueLayout.AbsoluteContentSize.Y + 8)
    end)
end

catalogueSearch:GetPropertyChangedSignal("Text"):Connect(function()
    rebuildBuildingCatalogue(catalogueSearch.Text)
end)
rebuildBuildingCatalogue("")

local grid = Instance.new("Frame")
grid.Name = "Grid"
grid.Size = UDim2.fromOffset(cfg.canvasWidth, cfg.canvasHeight)
grid.BackgroundTransparency = 1
grid.Parent = canvas

local function buildGrid()
    for _, child in ipairs(grid:GetChildren()) do
        if child.Name == "GridLine" or child.Name == "SettingsGridLine" then
            child:Destroy()
        end
    end
    for x = 0, cfg.canvasWidth, 40 do
        local line = Instance.new("Frame")
        line.Name = "GridLine"
        line.BorderSizePixel = 0
        line.BackgroundColor3 = Color3.fromRGB(54, 67, 78)
        line.BackgroundTransparency = 0.68
        line.Size = UDim2.fromOffset(1, cfg.canvasHeight)
        line.Position = UDim2.fromOffset(x, 0)
        line.Parent = grid
    end
    for y = 0, cfg.canvasHeight, 40 do
        local line = Instance.new("Frame")
        line.Name = "GridLine"
        line.BorderSizePixel = 0
        line.BackgroundColor3 = Color3.fromRGB(54, 67, 78)
        line.BackgroundTransparency = 0.68
        line.Size = UDim2.fromOffset(cfg.canvasWidth, 1)
        line.Position = UDim2.fromOffset(0, y)
        line.Parent = grid
    end
    grid.Size = UDim2.fromOffset(cfg.canvasWidth, cfg.canvasHeight)
    canvas.CanvasSize = UDim2.fromOffset(cfg.canvasWidth, cfg.canvasHeight)
end
buildGrid()

local status = label(main, "Auto Save: data objek + ID + alamat", UDim2.new(1, -20, 0, 18), UDim2.fromOffset(148, 510), 10)
status.TextColor3 = Color3.fromRGB(165, 190, 175)

local rendered = {}
local selectedObjectId = nil
local moveMode = "Buttons"
local moveStep = 8
local renderObjects
local queueAutosave
local showTextPopup
local updateMoveSelection

local function findObjectAt(x, y)
    for i = #mapData.objects, 1, -1 do
        local obj = mapData.objects[i]
        local w, h = tonumber(obj.w) or 36, tonumber(obj.h) or 28
        if x >= (obj.x or 0) - 6 and x <= (obj.x or 0) + w + 6
            and y >= (obj.y or 0) - 6 and y <= (obj.y or 0) + h + 6 then
            return obj
        end
    end
    return nil
end

local function selectObject(obj)
    selectedObjectId = obj and obj.id or nil
    if updateMoveSelection then updateMoveSelection() end
    if renderObjects then renderObjects() end
end

local function moveSelected(dx, dy)
    if not selectedObjectId then
        status.Text = "Pilih objek terlebih dahulu dengan tool Select / Move"
        return
    end
    for _, obj in ipairs(mapData.objects) do
        if obj.id == selectedObjectId then
            local oldX, oldY = tonumber(obj.x) or 0, tonumber(obj.y) or 0
            local newX = math.clamp(oldX + dx, 0, math.max(0, cfg.canvasWidth - (tonumber(obj.w) or 36)))
            local newY = math.clamp(oldY + dy, 0, math.max(0, cfg.canvasHeight - (tonumber(obj.h) or 28)))
            local actualDX, actualDY = newX - oldX, newY - oldY
            obj.x, obj.y = newX, newY
            if type(obj.mapPosition) == "table" then
                obj.mapPosition.x = newX
                obj.mapPosition.y = newY
            else
                obj.mapPosition = {x = newX, y = newY}
            end
            if type(obj.entrance) == "table" then
                obj.entrance.x = (tonumber(obj.entrance.x) or oldX) + actualDX
                obj.entrance.y = (tonumber(obj.entrance.y) or oldY) + actualDY
            end
            renderObjects()
            queueAutosave()
            status.Text = "Objek " .. tostring(obj.id) .. " dipindahkan"
            return
        end
    end
    selectedObjectId = nil
    if updateMoveSelection then updateMoveSelection() end
    renderObjects()
end

renderObjects = function()
    for _, item in ipairs(rendered) do
        if item and item.Parent then item:Destroy() end
    end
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
            if obj.id == selectedObjectId then
                local selection = Instance.new("UIStroke")
                selection.Name = "SelectedOutline"
                selection.Color = Color3.fromRGB(75, 190, 255)
                selection.Thickness = 3
                selection.Transparency = 0
                selection.Parent = holder
            end

            local function part(name, pos, size, color, transparency)
                local f = Instance.new("Frame")
                f.Name = name
                f.BorderSizePixel = 0
                f.Position = pos
                f.Size = size
                f.BackgroundColor3 = color
                f.BackgroundTransparency = transparency or 0
                f.Parent = holder
                return f
            end

            if kind == "Dirt Road" then
                part("DirtSurface", UDim2.fromScale(0, 0.22), UDim2.fromScale(1, 0.56), Color3.fromRGB(151, 111, 69))
                part("DirtEdgeTop", UDim2.fromScale(0, 0.12), UDim2.fromScale(1, 0.10), Color3.fromRGB(190, 153, 105))
                part("DirtEdgeBottom", UDim2.fromScale(0, 0.78), UDim2.fromScale(1, 0.10), Color3.fromRGB(190, 153, 105))
            elseif kind == "Paving" then
                part("PavingBase", UDim2.fromScale(0, 0.12), UDim2.fromScale(1, 0.76), Color3.fromRGB(133, 139, 143))
                for x = 0, 3 do
                    part("PaverJoint", UDim2.new(x / 4, 0, 0.12, 0), UDim2.new(0, 1, 0, (obj.h or 24) * 0.76), Color3.fromRGB(85, 92, 98), 0.15)
                end
            elseif kind == "Asphalt" then
                part("AsphaltBase", UDim2.fromScale(0, 0.08), UDim2.fromScale(1, 0.84), Color3.fromRGB(48, 55, 63))
                part("LaneMark", UDim2.fromScale(0.08, 0.48), UDim2.fromScale(0.84, 0.06), Color3.fromRGB(238, 215, 120))
            elseif kind == "Building" then
                local buildingInfo = BUILDING_TYPES[obj.subtype or ""] or {
                    body = Color3.fromRGB(190, 174, 143),
                    roof = Color3.fromRGB(139, 65, 58)
                }
                part("BuildingBody", UDim2.fromScale(0.12, 0.25), UDim2.fromScale(0.76, 0.68), buildingInfo.body)
                part("Roof", UDim2.fromScale(0.04, 0.02), UDim2.fromScale(0.92, 0.38), buildingInfo.roof)
                part("Door", UDim2.fromScale(0.42, 0.62), UDim2.fromScale(0.17, 0.31), Color3.fromRGB(74, 51, 38))
                part("Window", UDim2.fromScale(0.20, 0.43), UDim2.fromScale(0.17, 0.16), Color3.fromRGB(112, 184, 205))
                part("Window2", UDim2.fromScale(0.64, 0.43), UDim2.fromScale(0.17, 0.16), Color3.fromRGB(112, 184, 205))
                if obj.subtype and obj.subtype ~= "" then
                    makeLabel(holder, tostring(obj.subtype), UDim2.new(1, 44, 0, 14), UDim2.new(0, 0, 1, 0), Color3.fromRGB(245, 245, 235), 8)
                end
            elseif kind == "Rice Field" then
                local base = part("Field", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Color3.fromRGB(91, 143, 77))
                corner(base, 4)
                for x = 1, 3 do
                    part("PaddyRow", UDim2.new(x / 4, 0, 0.08, 0), UDim2.new(0, 2, 0.84, 0), Color3.fromRGB(177, 190, 105))
                end
                part("WaterChannel", UDim2.fromScale(0, 0.82), UDim2.fromScale(1, 0.12), Color3.fromRGB(91, 166, 184))
            elseif kind == "River" then
                part("RiverWater", UDim2.fromScale(0, 0.08), UDim2.fromScale(1, 0.84), Color3.fromRGB(48, 139, 190))
                part("RiverShimmer", UDim2.fromScale(0.08, 0.25), UDim2.fromScale(0.72, 0.07), Color3.fromRGB(160, 220, 235), 0.15)
            elseif kind == "Bridge" then
                part("BridgeDeck", UDim2.fromScale(0, 0.18), UDim2.fromScale(1, 0.64), Color3.fromRGB(166, 157, 139))
                part("BridgeRailTop", UDim2.fromScale(0, 0.05), UDim2.fromScale(1, 0.10), Color3.fromRGB(75, 83, 91))
                part("BridgeRailBottom", UDim2.fromScale(0, 0.85), UDim2.fromScale(1, 0.10), Color3.fromRGB(75, 83, 91))
                for x = 0, 4 do
                    part("DeckLine", UDim2.new(x / 5, 0, 0.20, 0), UDim2.new(0, 1, 0, (obj.h or 34) * 0.60), Color3.fromRGB(115, 108, 98), 0.25)
                end
            else
                local marker = part("LandmarkMarker", UDim2.fromScale(0.12, 0.12), UDim2.fromScale(0.76, 0.76), Color3.fromRGB(232, 177, 67))
                corner(marker, 20)
                makeLabel(holder, "★", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), Color3.fromRGB(60, 45, 20), 15)
            end

            if obj.name and obj.name ~= "" then
                makeLabel(holder, tostring(obj.name), UDim2.new(1, 30, 0, 14), UDim2.new(0, 0, 1, 0), Color3.fromRGB(245, 245, 235), 9)
            end
        end
    end
end
renderObjects()

local saveQueued = false
queueAutosave = function()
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

local function addObject(x, y)
    x = math.clamp(math.floor(x), 0, math.max(0, cfg.canvasWidth - 50))
    y = math.clamp(math.floor(y), 0, math.max(0, cfg.canvasHeight - 50))

    if selectedTool == "Erase" then
        for i = #mapData.objects, 1, -1 do
            local o = mapData.objects[i]
            if math.abs((o.x or 0) - x) < 45 and math.abs((o.y or 0) - y) < 45 then
                table.remove(mapData.objects, i)
                break
            end
        end
    else
        local dims = {
            ["Dirt Road"] = {w = 58, h = 22},
            ["Paving"] = {w = 58, h = 24},
            ["Asphalt"] = {w = 64, h = 28},
            Building = BUILDING_TYPES[selectedBuildingType] or {w = 48, h = 44},
            ["Rice Field"] = {w = 76, h = 58},
            River = {w = 80, h = 24},
            Bridge = {w = 64, h = 34},
            Landmark = {w = 24, h = 24}
        }
        local d = dims[selectedTool] or {w = 32, h = 24}
        local id = "CM-" .. string.format("%06d", tonumber(mapData.nextObjectId) or 1)
        mapData.nextObjectId = (tonumber(mapData.nextObjectId) or 1) + 1
        local isBuilding = selectedTool == "Building"
        local buildingInfo = isBuilding and BUILDING_TYPES[selectedBuildingType] or nil
        local objectName = isBuilding and selectedBuildingType or selectedTool
        local obj = {
            id = id,
            kind = selectedTool,
            category = buildingInfo and buildingInfo.category or selectedTool,
            subtype = isBuilding and selectedBuildingType or nil,
            x = x,
            y = y,
            w = d.w,
            h = d.h,
            rotation = 0,
            name = objectName .. " " .. id,
            address = "COR / " .. id,
            mapPosition = {x = x, y = y},
            entrance = {x = x + d.w / 2, y = y + d.h},
            footprint = {width = d.w, height = d.h}
        }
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
        local hit = findObjectAt(localX, localY)

        if selectedTool == "Select / Move" then
            selectObject(hit)
            if hit then
                status.Text = "Terpilih: " .. tostring(hit.name or hit.id) .. " | Gunakan kontrol gerak"
            else
                status.Text = "Tidak ada objek pada titik tersebut"
            end
        elseif selectedTool == "Erase" then
            if hit then
                for i = #mapData.objects, 1, -1 do
                    if mapData.objects[i].id == hit.id then
                        table.remove(mapData.objects, i)
                        break
                    end
                end
                if selectedObjectId == hit.id then selectedObjectId = nil end
                renderObjects()
                if updateMoveSelection then updateMoveSelection() end
                queueAutosave()
            end
        elseif hit then
            selectObject(hit)
        else
            addObject(localX, localY)
        end
    end
end)

saveButton.MouseButton1Click:Connect(function()
    local _, message = saveData()
    status.Text = message
end)

loadButton.MouseButton1Click:Connect(function()
    local ok, message = loadData()
    if ok then
        mapData.objects = mapData.objects or {}
        mapData.roadNodes = mapData.roadNodes or {}
        mapData.roadEdges = mapData.roadEdges or {}
        mapData.version = 10
        selectedObjectId = nil
        renderObjects()
        if updateMoveSelection then updateMoveSelection() end
    end
    status.Text = message
end)

showTextPopup = function(titleText, initialText, onSubmit)
    local popup = Instance.new("Frame")
    popup.AnchorPoint = Vector2.new(0.5, 0.5)
    popup.Size = UDim2.fromOffset(500, 330)
    popup.Position = UDim2.fromScale(0.5, 0.5)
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
            mapData.objects = mapData.objects or {}
            mapData.roadNodes = mapData.roadNodes or {}
            mapData.roadEdges = mapData.roadEdges or {}
            mapData.settings = mapData.settings or {}
            cfg = mapData.settings
            cfg.editorWidth = tonumber(cfg.editorWidth) or 820
            cfg.editorHeight = tonumber(cfg.editorHeight) or 520
            cfg.canvasWidth = tonumber(cfg.canvasWidth) or 1200
            cfg.canvasHeight = tonumber(cfg.canvasHeight) or 900
            cfg.transparency = tonumber(cfg.transparency) or 0.08
            cfg.scale = tonumber(cfg.scale) or 1
            mapData.version = 10
            selectedObjectId = nil
            renderObjects()
            if updateMoveSelection then updateMoveSelection() end
            queueAutosave()
            status.Text = "JSON berhasil diimpor"
        else
            status.Text = "JSON tidak valid"
        end
    end)
end)

-- PANEL PEMINDAHAN OBJEK: tombol arah dan joystick analog.
local movePanel = Instance.new("Frame")
movePanel.Name = "ObjectMovementPanel"
movePanel.Size = UDim2.fromOffset(190, 190)
movePanel.Position = UDim2.new(1, -202, 1, -202)
movePanel.BackgroundColor3 = Color3.fromRGB(25, 32, 43)
movePanel.BackgroundTransparency = 0.04
movePanel.ZIndex = 18
movePanel.Parent = main
corner(movePanel, 10)
stroke(movePanel, 0.2)

local moveTitle = label(movePanel, "GERAKKAN OBJEK", UDim2.new(1, -12, 0, 22), UDim2.fromOffset(8, 4), 10)
moveTitle.ZIndex = 19
local selectedLabel = label(movePanel, "Belum ada objek dipilih", UDim2.new(1, -12, 0, 18), UDim2.fromOffset(8, 25), 8)
selectedLabel.TextColor3 = Color3.fromRGB(170, 190, 210)
selectedLabel.ZIndex = 19

local buttonMode = button(movePanel, "TOMBOL", UDim2.fromOffset(78, 24), UDim2.fromOffset(8, 47))
local joystickMode = button(movePanel, "JOYSTICK", UDim2.fromOffset(88, 24), UDim2.fromOffset(92, 47))
buttonMode.ZIndex, joystickMode.ZIndex = 19, 19

local directionPad = Instance.new("Frame")
directionPad.Name = "DirectionPad"
directionPad.BackgroundTransparency = 1
directionPad.Size = UDim2.fromOffset(112, 104)
directionPad.Position = UDim2.fromOffset(8, 78)
directionPad.ZIndex = 19
directionPad.Parent = movePanel
local function directionButton(textValue, x, y, dx, dy)
    local b = button(directionPad, textValue, UDim2.fromOffset(32, 30), UDim2.fromOffset(x, y))
    b.ZIndex = 20
    b.MouseButton1Click:Connect(function() moveSelected(dx * moveStep, dy * moveStep) end)
    return b
end
directionButton("↑", 40, 0, 0, -1)
directionButton("←", 4, 34, -1, 0)
directionButton("↓", 40, 34, 0, 1)
directionButton("→", 76, 34, 1, 0)
local stepDown = button(directionPad, "−", UDim2.fromOffset(32, 25), UDim2.fromOffset(4, 72))
local stepValue = label(directionPad, "8 px", UDim2.fromOffset(42, 25), UDim2.fromOffset(39, 72), 9)
local stepUp = button(directionPad, "+", UDim2.fromOffset(32, 25), UDim2.fromOffset(82, 72))
stepDown.ZIndex, stepUp.ZIndex, stepValue.ZIndex = 20, 20, 20
stepDown.MouseButton1Click:Connect(function() moveStep = math.max(1, moveStep - 1); stepValue.Text = tostring(moveStep) .. " px" end)
stepUp.MouseButton1Click:Connect(function() moveStep = math.min(64, moveStep + 1); stepValue.Text = tostring(moveStep) .. " px" end)

local joystickBase = Instance.new("Frame")
joystickBase.Name = "AnalogJoystick"
joystickBase.Size = UDim2.fromOffset(92, 92)
joystickBase.Position = UDim2.fromOffset(49, 83)
joystickBase.BackgroundColor3 = Color3.fromRGB(43, 55, 70)
joystickBase.Visible = false
joystickBase.Active = true
joystickBase.ZIndex = 19
joystickBase.Parent = movePanel
corner(joystickBase, 46)
stroke(joystickBase, 0.15)
local joystickKnob = Instance.new("Frame")
joystickKnob.Size = UDim2.fromOffset(36, 36)
joystickKnob.AnchorPoint = Vector2.new(0.5, 0.5)
joystickKnob.Position = UDim2.fromScale(0.5, 0.5)
joystickKnob.BackgroundColor3 = Color3.fromRGB(83, 158, 205)
joystickKnob.ZIndex = 20
joystickKnob.Parent = joystickBase
corner(joystickKnob, 18)

updateMoveSelection = function()
    local found
    for _, obj in ipairs(mapData.objects) do
        if obj.id == selectedObjectId then found = obj break end
    end
    selectedLabel.Text = found and (tostring(found.name or found.id)) or "Belum ada objek dipilih"
end

local function setMoveMode(mode)
    moveMode = mode
    local buttonsMode = mode == "Buttons"
    directionPad.Visible = buttonsMode
    joystickBase.Visible = not buttonsMode
    buttonMode.BackgroundColor3 = buttonsMode and Color3.fromRGB(54, 105, 145) or Color3.fromRGB(48, 59, 76)
    joystickMode.BackgroundColor3 = not buttonsMode and Color3.fromRGB(54, 105, 145) or Color3.fromRGB(48, 59, 76)
end
buttonMode.MouseButton1Click:Connect(function() setMoveMode("Buttons") end)
joystickMode.MouseButton1Click:Connect(function() setMoveMode("Joystick") end)
setMoveMode("Buttons")

local joystickInput = nil
local joystickVector = Vector2.zero
local function updateJoystick(screenPosition)
    local center = joystickBase.AbsolutePosition + joystickBase.AbsoluteSize / 2
    local delta = Vector2.new(screenPosition.X - center.X, screenPosition.Y - center.Y)
    local radius = 28
    if delta.Magnitude > radius then delta = delta.Unit * radius end
    joystickKnob.Position = UDim2.fromOffset(46 + delta.X, 46 + delta.Y)
    joystickVector = Vector2.new(delta.X / radius, delta.Y / radius)
end
local function finishJoystick()
    joystickInput = nil
    joystickVector = Vector2.zero
    joystickKnob.Position = UDim2.fromScale(0.5, 0.5)
end
joystickBase.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        joystickInput = input
        updateJoystick(input.Position)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if joystickInput and ((joystickInput.UserInputType == Enum.UserInputType.Touch and input == joystickInput)
        or (joystickInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)) then
        updateJoystick(input.Position)
        if joystickVector.Magnitude > 0.18 then
            moveSelected(joystickVector.X * moveStep * 0.35, joystickVector.Y * moveStep * 0.35)
        end
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if joystickInput and (input == joystickInput or input.UserInputType == Enum.UserInputType.MouseButton1) then
        finishJoystick()
    end
end)

resetMapButton.MouseButton1Click:Connect(function()
    showTextPopup("RESET MAP - konfirmasi", "Ketik RESET untuk menghapus seluruh objek, node jalan, dan koneksi pada peta ini.", function(answer)
        if string.upper((answer or ""):gsub("%s+", "")) ~= "RESET" then
            status.Text = "Reset dibatalkan: konfirmasi tidak cocok"
            return
        end
        mapData.objects = {}
        mapData.roadNodes = {}
        mapData.roadEdges = {}
        mapData.nextObjectId = 1
        selectedObjectId = nil
        renderObjects()
        updateMoveSelection()
        queueAutosave()
        status.Text = "Peta berhasil direset"
    end)
end)

-- SETTINGS PAGE
local settingsPanel = Instance.new("Frame")
settingsPanel.Name = "SettingsPage"
settingsPanel.Size = UDim2.fromOffset(330, 365)
settingsPanel.AnchorPoint = Vector2.new(0.5, 0.5)
settingsPanel.Position = UDim2.fromScale(0.5, 0.5)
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

local settingsRows = {
    {key = "editorWidth", title = "Lebar jendela", min = 560, max = 1100, step = 40, unit = " px"},
    {key = "editorHeight", title = "Tinggi jendela", min = 380, max = 760, step = 30, unit = " px"},
    {key = "canvasWidth", title = "Lebar area peta", min = 600, max = 2400, step = 100, unit = " px"},
    {key = "canvasHeight", title = "Panjang area peta", min = 500, max = 2000, step = 100, unit = " px"},
    {key = "transparency", title = "Transparansi", min = 0, max = 0.7, step = 0.05, unit = ""},
    {key = "scale", title = "Skala UI", min = 0.6, max = 1.3, step = 0.05, unit = "x"}
}

local function rebuildGrid()
    buildGrid()
end

local function applySettings()
    main.Size = UDim2.fromOffset(cfg.editorWidth, cfg.editorHeight)
    main.BackgroundTransparency = cfg.transparency
    canvas.BackgroundTransparency = math.clamp(cfg.transparency + 0.05, 0, 0.85)
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local autoFit = math.min(0.82, viewport.X / (cfg.editorWidth + 40), viewport.Y / (cfg.editorHeight + 40))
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
        for _, obj in ipairs(settingsPanel:GetChildren()) do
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

-- Drag editor: AnchorPoint tengah dipertahankan, posisi digeser dari titik tengah.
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

-- Floating bubble remains available while the editor is minimized.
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

-- Launcher: 200x200 tepat di tengah layar.
local launcher = Instance.new("Frame")
launcher.Name = "CanvasMapsLauncher"
launcher.AnchorPoint = Vector2.new(0.5, 0.5)
launcher.Size = UDim2.fromOffset(200, 200)
launcher.Position = UDim2.fromScale(0.5, 0.5)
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

local openEditorButton = button(launcher, "MULAI", UDim2.new(1, -20, 0, 36), UDim2.fromOffset(10, 78))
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

-- Drag launcher dari header.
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
    settingsPanel.Visible = false
    bubble.Visible = true
end)
close.MouseButton1Click:Connect(function()
    saveData()
    main.Visible = false
    settingsPanel.Visible = false
    bubble.Visible = true
end)

if FILE_API then
    status.Text = "Auto Save aktif: " .. DATA_FILE
else
    status.Text = "File API tidak tersedia: gunakan Export JSON agar data tidak hilang"
end

-- Recalculate fit after settings and after viewport changes.
applySettings()
