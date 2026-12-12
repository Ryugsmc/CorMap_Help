local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

local ENV = (getgenv and getgenv()) or _G
local ROOT = "CanvasMaps"
local DATA_FILE = ROOT .. "/COR_Map.json"

local function safeCall(fn, ...)
    local ok, result = pcall(fn, ...)
    if ok then return result end
end

local function prepareStorage()
    if makefolder and isfolder then
        if not isfolder(ROOT) then
            pcall(makefolder, ROOT)
        end
    end
end

prepareStorage()

local function defaultMap()
    return {
        version = 2,
        mapId = HttpService:GenerateGUID(false),
        title = "COR World Map",
        settings = {
            length = 1000,
            width = 1000,
            height = 100,
            scale = 1,
            transparency = 0,
            area = 1000,
            movement = "Buttons",
            zoom = 1,
            offsetX = 0,
            offsetY = 0
        },
        nextObjectId = 1,
        objects = {},
        roadNodes = {},
        roadEdges = {},
        slots = {}
    }
end

local function clone(value)
    return HttpService:JSONDecode(HttpService:JSONEncode(value))
end

local function loadMap()
    if readfile and isfile and isfile(DATA_FILE) then
        local raw = safeCall(readfile, DATA_FILE)
        if raw then
            local decoded = safeCall(function()
                return HttpService:JSONDecode(raw)
            end)
            if decoded and type(decoded) == "table" then
                decoded.version = 2
                decoded.settings = decoded.settings or defaultMap().settings
                decoded.objects = decoded.objects or {}
                decoded.roadNodes = decoded.roadNodes or {}
                decoded.roadEdges = decoded.roadEdges or {}
                decoded.slots = decoded.slots or {}
                decoded.nextObjectId = decoded.nextObjectId or 1
                return decoded
            end
        end
    end
    return defaultMap()
end

local Data = loadMap()
local Selected = {}
local ActivePage = "Canvas"
local ActiveTool = "Select"
local CurrentCategory = "All"
local EditingObject = nil
local ObjectFrames = {}
local ObjectButtons = {}
local CanvasDragging = false
local ObjectDragging = false
local DragStart = nil
local DragObject = nil
local LastSave = 0
local PreviewMode = false
local MultiSelectMode = false

local function saveData()
    if not writefile then return false end
    local encoded = safeCall(function()
        return HttpService:JSONEncode(Data)
    end)
    if not encoded then return false end
    local ok = pcall(writefile, DATA_FILE, encoded)
    LastSave = os.clock()
    return ok
end

local function newId()
    local id = "COR-" .. tostring(Data.nextObjectId)
    Data.nextObjectId += 1
    return id
end

local function findObject(id)
    for _, object in ipairs(Data.objects) do
        if object.id == id then
            return object
        end
    end
end

local function isSelected(id)
    return Selected[id] == true
end

local function clearSelection()
    table.clear(Selected)
    EditingObject = nil
end

local function getSelectedObjects()
    local result = {}
    for _, object in ipairs(Data.objects) do
        if Selected[object.id] then
            table.insert(result, object)
        end
    end
    return result
end

local function selectObject(id, additive)
    if not additive then
        clearSelection()
    end
    if Selected[id] then
        Selected[id] = nil
    else
        Selected[id] = true
    end
    local list = getSelectedObjects()
    EditingObject = list[1]
end

local function make(class, props, parent)
    local obj = Instance.new(class)
    for key, value in pairs(props or {}) do
        pcall(function()
            obj[key] = value
        end)
    end
    obj.Parent = parent
    return obj
end

local function corner(parent, radius)
    return make("UICorner", {
        CornerRadius = UDim.new(0, radius or 8)
    }, parent)
end

local function stroke(parent, color, thickness, transparency)
    return make("UIStroke", {
        Color = color or Color3.fromRGB(65, 75, 95),
        Thickness = thickness or 1,
        Transparency = transparency or 0
    }, parent)
end

local function label(parent, text, size, color)
    return make("TextLabel", {
        BackgroundTransparency = 1,
        Text = text or "",
        TextColor3 = color or Color3.fromRGB(230, 235, 245),
        TextSize = size or 13,
        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center
    }, parent)
end

local function button(parent, text, callback, width, height)
    local b = make("TextButton", {
        Size = UDim2.fromOffset(width or 90, height or 32),
        BackgroundColor3 = Color3.fromRGB(39, 48, 65),
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = Color3.fromRGB(235, 240, 250),
        TextSize = 12,
        Font = Enum.Font.GothamMedium,
        AutoButtonColor = true
    }, parent)
    corner(b, 7)
    b.MouseButton1Click:Connect(function()
        if callback then callback() end
    end)
    return b
end

local function textbox(parent, text, width, height)
    local box = make("TextBox", {
        Size = UDim2.fromOffset(width or 120, height or 30),
        BackgroundColor3 = Color3.fromRGB(26, 33, 46),
        BorderSizePixel = 0,
        Text = tostring(text or ""),
        TextColor3 = Color3.fromRGB(240, 245, 255),
        PlaceholderColor3 = Color3.fromRGB(130, 140, 155),
        TextSize = 12,
        Font = Enum.Font.Gotham,
        ClearTextOnFocus = false
    }, parent)
    corner(box, 6)
    stroke(box, Color3.fromRGB(65, 75, 95), 1)
    return box
end

local function scroll(parent, size, position)
    local s = make("ScrollingFrame", {
        Size = size,
        Position = position,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Color3.fromRGB(100, 120, 150),
        CanvasSize = UDim2.new()
    }, parent)
    return s
end

local Screen = make("ScreenGui", {
    Name = "CanvasMapsV2",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, safeCall(function()
    return gethui()
end) or PlayerGui)

local Bubble = button(Screen, "CM", function()
    Main.Visible = not Main.Visible
end, 48, 48)
Bubble.Position = UDim2.new(0, 18, 0.5, -24)
Bubble.BackgroundColor3 = Color3.fromRGB(35, 105, 180)
Bubble.TextSize = 15
corner(Bubble, 24)

local Main = make("Frame", {
    Name = "MainPanel",
    Size = UDim2.new(0, 780, 0, 540),
    Position = UDim2.new(0.5, -390, 0.5, -270),
    BackgroundColor3 = Color3.fromRGB(18, 23, 33),
    BorderSizePixel = 0,
    Visible = false
}, Screen)
corner(Main, 12)
stroke(Main, Color3.fromRGB(65, 85, 115), 1)

local Header = make("Frame", {
    Size = UDim2.new(1, 0, 0, 42),
    BackgroundColor3 = Color3.fromRGB(25, 33, 47),
    BorderSizePixel = 0
}, Main)
corner(Header, 12)

label(Header, "CANVAS MAPS  /  COR WORLD EDITOR", 14).Position = UDim2.fromOffset(14, 0)
local Minimize = button(Header, "−", function()
    Main.Visible = false
    Bubble.Visible = true
end, 32, 28)
Minimize.Position = UDim2.new(1, -76, 0, 7)

local Close = button(Header, "X", function()
    saveData()
    Screen:Destroy()
end, 32, 28)
Close.Position = UDim2.new(1, -38, 0, 7)
Close.BackgroundColor3 = Color3.fromRGB(130, 48, 55)

local draggingHeader = false
local headerDragStart
local panelStart

Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        draggingHeader = true
        headerDragStart = input.Position
        panelStart = Main.Position
    end
end)

UIS.InputChanged:Connect(function(input)
    if draggingHeader and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - headerDragStart
        Main.Position = UDim2.new(
            panelStart.X.Scale,
            panelStart.X.Offset + delta.X,
            panelStart.Y.Scale,
            panelStart.Y.Offset + delta.Y
        )
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        draggingHeader = false
    end
end)

local Tabs = make("ScrollingFrame", {
    Size = UDim2.new(1, -20, 0, 38),
    Position = UDim2.fromOffset(10, 48),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollingDirection = Enum.ScrollingDirection.X,
    CanvasSize = UDim2.fromOffset(500, 0)
}, Main)

local TabLayout = make("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 7),
    SortOrder = Enum.SortOrder.LayoutOrder
}, Tabs)

local Content = make("Frame", {
    Size = UDim2.new(1, -20, 1, -98),
    Position = UDim2.fromOffset(10, 90),
    BackgroundTransparency = 1
}, Main)

local Pages = {}
local TabButtons = {}

for _, name in ipairs({"Canvas", "Setting", "Preview", "Slot"}) do
    local page = make("Frame", {
        Name = name,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = name == "Canvas"
    }, Content)
    Pages[name] = page
    local tab = button(Tabs, name, function()
        ActivePage = name
        for pageName, frame in pairs(Pages) do
            frame.Visible = pageName == name
        end
        for tabName, b in pairs(TabButtons) do
            b.BackgroundColor3 = tabName == name and Color3.fromRGB(40, 105, 170) or Color3.fromRGB(39, 48, 65)
        end
    end, 105, 31)
    TabButtons[name] = tab
end

local function setPage(name)
    ActivePage = name
    for pageName, frame in pairs(Pages) do
        frame.Visible = pageName == name
    end
    for tabName, b in pairs(TabButtons) do
        b.BackgroundColor3 = tabName == name and Color3.fromRGB(40, 105, 170) or Color3.fromRGB(39, 48, 65)
    end
end

local CanvasPage = Pages.Canvas
local Toolbar = make("Frame", {
    Size = UDim2.new(1, 0, 0, 38),
    BackgroundTransparency = 1
}, CanvasPage)

local Canvas = make("Frame", {
    Size = UDim2.new(1, -190, 1, -90),
    Position = UDim2.fromOffset(0, 43),
    BackgroundColor3 = Color3.fromRGB(30, 38, 51),
    BorderSizePixel = 0,
    ClipsDescendants = true
}, CanvasPage)
corner(Canvas, 8)
stroke(Canvas, Color3.fromRGB(70, 85, 110), 1)

local Grid = make("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    ZIndex = 1
}, Canvas)

local GridLines = {}

local function drawGrid()
    for _, item in ipairs(GridLines) do
        item:Destroy()
    end
    table.clear(GridLines)
    local spacing = math.max(20, math.floor(40 * Data.settings.zoom))
    for x = 0, Canvas.AbsoluteSize.X, spacing do
        local line = make("Frame", {
            Position = UDim2.fromOffset(x, 0),
            Size = UDim2.new(0, 1, 1, 0),
            BackgroundColor3 = Color3.fromRGB(48, 59, 76),
            BorderSizePixel = 0,
            ZIndex = 1
        }, Grid)
        table.insert(GridLines, line)
    end
    for y = 0, Canvas.AbsoluteSize.Y, spacing do
        local line = make("Frame", {
            Position = UDim2.fromOffset(0, y),
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = Color3.fromRGB(48, 59, 76),
            BorderSizePixel = 0,
            ZIndex = 1
        }, Grid)
        table.insert(GridLines, line)
    end
end

local ObjectLayer = make("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    ZIndex = 2
}, Canvas)

local Side = make("Frame", {
    Size = UDim2.new(0, 180, 1, -43),
    Position = UDim2.new(1, -180, 0, 43),
    BackgroundColor3 = Color3.fromRGB(24, 31, 44),
    BorderSizePixel = 0
}, CanvasPage)
corner(Side, 8)

label(Side, "OBJECT MANAGER", 12).Position = UDim2.fromOffset(10, 7)

local ToolRow = scroll(Side, UDim2.new(1, -12, 0, 62), UDim2.fromOffset(6, 30))
ToolRow.ScrollingDirection = Enum.ScrollingDirection.X
local ToolLayout = make("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 5)
}, ToolRow)

local ObjectList = scroll(Side, UDim2.new(1, -12, 1, -142), UDim2.fromOffset(6, 100))
local ObjectListLayout = make("UIListLayout", {
    Padding = UDim.new(0, 4),
    SortOrder = Enum.SortOrder.LayoutOrder
}, ObjectList)

local function objectColor(object)
    if object.color then
        local c = object.color
        if type(c) == "table" then
            return Color3.fromRGB(
                math.clamp(tonumber(c[1]) or 180, 0, 255),
                math.clamp(tonumber(c[2]) or 180, 0, 255),
                math.clamp(tonumber(c[3]) or 180, 0, 255)
            )
        end
    end
    local colors = {
        road = Color3.fromRGB(80, 85, 92),
        building = Color3.fromRGB(190, 150, 110),
        field = Color3.fromRGB(100, 155, 75),
        water = Color3.fromRGB(55, 125, 190),
        bridge = Color3.fromRGB(145, 125, 100),
        landmark = Color3.fromRGB(180, 170, 100)
    }
    return colors[object.category] or Color3.fromRGB(160, 165, 175)
end

local function objectPosition(object)
    local zoom = Data.settings.zoom or 1
    return Vector2.new(
        (tonumber(object.x) or 0) * zoom + (Data.settings.offsetX or 0),
        (tonumber(object.y) or 0) * zoom + (Data.settings.offsetY or 0)
    )
end

local function objectSize(object)
    local zoom = Data.settings.zoom or 1
    return Vector2.new(
        math.max(6, (tonumber(object.width) or 40) * zoom),
        math.max(6, (tonumber(object.height) or 40) * zoom)
    )
end

local function clearObjectFrames()
    for _, frame in pairs(ObjectFrames) do
        frame:Destroy()
    end
    table.clear(ObjectFrames)
end

local function refreshObjectList()
    for _, child in ipairs(ObjectList:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    for index, object in ipairs(Data.objects) do
        local selected = isSelected(object.id)
        local item = button(ObjectList, (selected and "✓ " or "") .. object.name .. "  [" .. object.id .. "]", function()
            selectObject(object.id, MultiSelectMode)
            refreshAll()
        end, 155, 29)
        item.TextXAlignment = Enum.TextXAlignment.Left
        item.BackgroundColor3 = selected and Color3.fromRGB(45, 100, 155) or Color3.fromRGB(36, 45, 60)
        item.LayoutOrder = index
    end
    ObjectList.CanvasSize = UDim2.fromOffset(0, #Data.objects * 33)
end

local function startObjectDrag(object, input)
    if ActiveTool ~= "Select" then return end
    if not isSelected(object.id) then
        selectObject(object.id, MultiSelectMode)
    end
    ObjectDragging = true
    DragObject = object
    DragStart = {
        pointer = input.Position,
        positions = {}
    }
    for _, selected in ipairs(getSelectedObjects()) do
        DragStart.positions[selected.id] = {
            x = selected.x,
            y = selected.y
        }
    end
end

local function renderObject(object)
    local pos = objectPosition(object)
    local size = objectSize(object)
    local selected = isSelected(object.id)
    local frame = make("Frame", {
        Name = object.id,
        Position = UDim2.fromOffset(pos.X, pos.Y),
        Size = UDim2.fromOffset(size.X, size.Y),
        BackgroundColor3 = objectColor(object),
        BackgroundTransparency = math.clamp(tonumber(object.transparency) or 0, 0, 1),
        BorderSizePixel = 0,
        Rotation = tonumber(object.rotation) or 0,
        ZIndex = 3 + (tonumber(object.layer) or 0)
    }, ObjectLayer)
    ObjectFrames[object.id] = frame
    corner(frame, object.category == "road" and 2 or 4)
    if selected then
        stroke(frame, Color3.fromRGB(70, 190, 255), 2)
    end
    if object.shape == "turn-left" or object.shape == "turn-right" then
        local segment = make("Frame", {
            Size = UDim2.new(0.35, 0, 1, 0),
            Position = UDim2.new(0.65, 0, 0, 0),
            BackgroundColor3 = objectColor(object),
            BorderSizePixel = 0,
            ZIndex = frame.ZIndex + 1
        }, frame)
        corner(segment, 2)
    end
    local text = make("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = object.shortName or "",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 9,
        Font = Enum.Font.GothamBold,
        TextWrapped = true,
        ZIndex = frame.ZIndex + 2
    }, frame)
    frame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            startObjectDrag(object, input)
        end
    end)
end

local function renderCanvas()
    clearObjectFrames()
    drawGrid()
    for _, object in ipairs(Data.objects) do
        renderObject(object)
    end
end

local function refreshAll()
    renderCanvas()
    refreshObjectList()
end

local Catalog = {
    {
        name = "Jalan Tanah Lurus",
        shortName = "TANAH",
        category = "road",
        shape = "straight",
        width = 100,
        height = 24,
        color = {115, 95, 70}
    },
    {
        name = "Jalan Tanah Belok Kiri",
        shortName = "T-KIRI",
        category = "road",
        shape = "turn-left",
        width = 75,
        height = 75,
        color = {115, 95, 70}
    },
    {
        name = "Jalan Tanah Belok Kanan",
        shortName = "T-KANAN",
        category = "road",
        shape = "turn-right",
        width = 75,
        height = 75,
        color = {115, 95, 70}
    },
    {
        name = "Paving Lurus",
        shortName = "PAVING",
        category = "road",
        shape = "straight",
        width = 100,
        height = 26,
        color = {155, 155, 150}
    },
    {
        name = "Paving Belok Kiri",
        shortName = "P-KIRI",
        category = "road",
        shape = "turn-left",
        width = 75,
        height = 75,
        color = {155, 155, 150}
    },
    {
        name = "Paving Belok Kanan",
        shortName = "P-KANAN",
        category = "road",
        shape = "turn-right",
        width = 75,
        height = 75,
        color = {155, 155, 150}
    },
    {
        name = "Aspal Dua Jalur",
        shortName = "ASPAL",
        category = "road",
        shape = "straight",
        width = 120,
        height = 36,
        color = {55, 58, 65}
    },
    {
        name = "Aspal Belok Kiri",
        shortName = "A-KIRI",
        category = "road",
        shape = "turn-left",
        width = 85,
        height = 85,
        color = {55, 58, 65}
    },
    {
        name = "Aspal Belok Kanan",
        shortName = "A-KANAN",
        category = "road",
        shape = "turn-right",
        width = 85,
        height = 85,
        color = {55, 58, 65}
    },
    {
        name = "Rumah Kecil",
        shortName = "RUMAH",
        category = "building",
        addressType = "Rumah",
        width = 48,
        height = 42,
        color = {190, 145, 105}
    },
    {
        name = "Rumah Besar",
        shortName = "R-BESAR",
        category = "building",
        addressType = "Rumah",
        width = 70,
        height = 60,
        color = {180, 135, 100}
    },
    {
        name = "Toko",
        shortName = "TOKO",
        category = "building",
        addressType = "Toko",
        width = 55,
        height = 45,
        color = {100, 155, 190}
    },
    {
        name = "Pasar",
        shortName = "PASAR",
        category = "building",
        addressType = "Pasar",
        width = 90,
        height = 65,
        color = {175, 135, 90}
    },
    {
        name = "Sekolah",
        shortName = "SEKOLAH",
        category = "building",
        addressType = "Sekolah",
        width = 100,
        height = 75,
        color = {190, 170, 115}
    },
    {
        name = "Rumah Sakit",
        shortName = "RS",
        category = "building",
        addressType = "Rumah Sakit",
        width = 105,
        height = 80,
        color = {210, 210, 215}
    },
    {
        name = "Kantor",
        shortName = "KANTOR",
        category = "building",
        addressType = "Kantor",
        width = 80,
        height = 65,
        color = {120, 145, 175}
    },
    {
        name = "Masjid",
        shortName = "MASJID",
        category = "building",
        addressType = "Tempat Ibadah",
        width = 75,
        height = 65,
        color = {105, 165, 135}
    },
    {
        name = "Gudang",
        shortName = "GUDANG",
        category = "building",
        addressType = "Gudang",
        width = 85,
        height = 60,
        color = {135, 125, 110}
    },
    {
        name = "Sawah",
        shortName = "SAWAH",
        category = "field",
        addressType = "Sawah",
        width = 120,
        height = 90,
        color = {90, 145, 75}
    },
    {
        name = "Kebun",
        shortName = "KEBUN",
        category = "field",
        addressType = "Kebun",
        width = 100,
        height = 80,
        color = {65, 125, 65}
    },
    {
        name = "Sungai",
        shortName = "SUNGAI",
        category = "water",
        addressType = "Sungai",
        width = 150,
        height = 32,
        color = {55, 130, 190}
    },
    {
        name = "Danau",
        shortName = "DANAU",
        category = "water",
        addressType = "Danau",
        width = 115,
        height = 90,
        color = {45, 120, 185}
    },
    {
        name = "Jembatan",
        shortName = "JEMBATAN",
        category = "bridge",
        addressType = "Jembatan",
        width = 100,
        height = 35,
        color = {145, 125, 100}
    },
    {
        name = "Landmark",
        shortName = "LANDMARK",
        category = "landmark",
        addressType = "Landmark",
        width = 50,
        height = 50,
        color = {190, 170, 70}
    },
    {
        name = "Taman",
        shortName = "TAMAN",
        category = "field",
        addressType = "Taman",
        width = 90,
        height = 75,
        color = {65, 145, 85}
    },
    {
        name = "Parkiran",
        shortName = "PARKIR",
        category = "landmark",
        addressType = "Parkiran",
        width = 100,
        height = 65,
        color = {110, 115, 125}
    }
}

local function addObject(template)
    local object = clone(template)
    object.id = newId()
    object.name = template.name
    object.x = 80
    object.y = 80
    object.rotation = 0
    object.layer = 1
    object.transparency = Data.settings.transparency or 0
    object.address = {
        type = template.addressType or template.name,
        name = template.name,
        description = "",
        code = object.id
    }
    object.width = template.width or 40
    object.height = template.height or 40
    object.depth = 10
    table.insert(Data.objects, object)
    clearSelection()
    Selected[object.id] = true
    EditingObject = object
    saveData()
    refreshAll()
end

local function deleteSelected()
    local keep = {}
    for _, object in ipairs(Data.objects) do
        if not Selected[object.id] then
            table.insert(keep, object)
        end
    end
    Data.objects = keep
    clearSelection()
    saveData()
    refreshAll()
end

local function duplicateSelected()
    local originals = getSelectedObjects()
    clearSelection()
    for _, object in ipairs(originals) do
        local copy = clone(object)
        copy.id = newId()
        copy.x += 30
        copy.y += 30
        table.insert(Data.objects, copy)
        Selected[copy.id] = true
    end
    EditingObject = getSelectedObjects()[1]
    saveData()
    refreshAll()
end

local function moveSelected(dx, dy)
    for _, object in ipairs(getSelectedObjects()) do
        object.x += dx
        object.y += dy
    end
    saveData()
    refreshAll()
end

local function rotateSelected(degrees)
    for _, object in ipairs(getSelectedObjects()) do
        object.rotation = ((object.rotation or 0) + degrees) % 360
    end
    saveData()
    refreshAll()
end

local function buildToolbar()
    local actions = {
        {"Objek", function()
            setPage("Canvas")
            CatalogPanel.Visible = not CatalogPanel.Visible
        end},
        {"Select", function()
            ActiveTool = "Select"
        end},
        {"Multi", function()
            MultiSelectMode = not MultiSelectMode
            MultiButton.BackgroundColor3 = MultiSelectMode and Color3.fromRGB(45, 115, 170) or Color3.fromRGB(39, 48, 65)
        end},
        {"Hapus", deleteSelected},
        {"Duplikat", duplicateSelected},
        {"Reset", function()
            if #Data.objects == 0 then return end
            Data.objects = {}
            clearSelection()
            saveData()
            refreshAll()
        end},
        {"Putar 90°", function()
            rotateSelected(90)
        end},
        {"Simpan", function()
            saveData()
        end}
    }
    for _, action in ipairs(actions) do
        local b = button(Toolbar, action[1], action[2], 82, 32)
        b.Parent = Toolbar
    end
end

local MultiButton = button(Toolbar, "Multi", function()
    MultiSelectMode = not MultiSelectMode
    MultiButton.BackgroundColor3 = MultiSelectMode and Color3.fromRGB(45, 115, 170) or Color3.fromRGB(39, 48, 65)
end, 65, 32)
MultiButton.Position = UDim2.fromOffset(0, 0)

local CatalogPanel = make("Frame", {
    Size = UDim2.new(0, 260, 1, -43),
    Position = UDim2.fromOffset(0, 43),
    BackgroundColor3 = Color3.fromRGB(22, 29, 42),
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 20
}, CanvasPage)
corner(CatalogPanel, 8)
stroke(CatalogPanel, Color3.fromRGB(75, 90, 115), 1)

label(CatalogPanel, "KATALOG OBJEK", 13).Position = UDim2.fromOffset(10, 7)

local CategoryScroll = scroll(CatalogPanel, UDim2.new(1, -12, 0, 34), UDim2.fromOffset(6, 30))
CategoryScroll.ScrollingDirection = Enum.ScrollingDirection.X
local CategoryLayout = make("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 4)
}, CategoryScroll)

local CatalogList = scroll(CatalogPanel, UDim2.new(1, -12, 1, -74), UDim2.fromOffset(6, 68))
local CatalogLayout = make("UIListLayout", {
    Padding = UDim.new(0, 4)
}, CatalogList)

local function refreshCatalog()
    for _, child in ipairs(CatalogList:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    local count = 0
    for _, item in ipairs(Catalog) do
        if CurrentCategory == "All" or item.category == CurrentCategory then
            count += 1
            local b = button(CatalogList, item.name, function()
                addObject(item)
            end, 230, 32)
            b.TextXAlignment = Enum.TextXAlignment.Left
            b.LayoutOrder = count
        end
    end
    CatalogList.CanvasSize = UDim2.fromOffset(0, count * 36)
end

for _, category in ipairs({
    {"Semua", "All"},
    {"Jalan", "road"},
    {"Bangunan", "building"},
    {"Lahan", "field"},
    {"Air", "water"},
    {"Jembatan", "bridge"},
    {"Lainnya", "landmark"}
}) do
    local b = button(CategoryScroll, category[1], function()
        CurrentCategory = category[2]
        refreshCatalog()
    end, 72, 28)
end

refreshCatalog()

local Movement = make("Frame", {
    Size = UDim2.new(1, -190, 0, 42),
    Position = UDim2.new(0, 0, 1, -43),
    BackgroundTransparency = 1
}, CanvasPage)

local function movementButton(text, x, y, dx, dy)
    local b = button(Movement, text, function()
        moveSelected(dx, dy)
    end, 35, 30)
    b.Position = UDim2.fromOffset(x, y)
    return b
end

movementButton("↑", 42, 0, 0, -10)
movementButton("↓", 42, 0, 0, 10).Position = UDim2.fromOffset(42, 0)
movementButton("←", 4, 0, -10, 0)
movementButton("→", 80, 0, 10, 0)

local function makeField(parent, title, value, y, callback)
    local l = label(parent, title, 11)
    l.Position = UDim2.fromOffset(10, y)
    l.Size = UDim2.fromOffset(110, 28)
    local box = textbox(parent, value, 120, 27)
    box.Position = UDim2.fromOffset(125, y)
    box.FocusLost:Connect(function()
        local n = tonumber(box.Text)
        if n and callback then callback(n) end
    end)
    return box
end

local SettingPage = Pages.Setting
local SettingPanel = make("Frame", {
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundColor3 = Color3.fromRGB(24, 31, 44),
    BorderSizePixel = 0
}, SettingPage)
corner(SettingPanel, 8)

label(SettingPanel, "PENGATURAN PETA", 14).Position = UDim2.fromOffset(12, 8)

makeField(SettingPanel, "Panjang peta", Data.settings.length, 42, function(v)
    Data.settings.length = math.max(1, v)
    saveData()
end)

makeField(SettingPanel, "Lebar peta", Data.settings.width, 76, function(v)
    Data.settings.width = math.max(1, v)
    saveData()
end)

makeField(SettingPanel, "Tinggi peta", Data.settings.height, 110, function(v)
    Data.settings.height = math.max(1, v)
    saveData()
end)

makeField(SettingPanel, "Skala editor", Data.settings.scale, 144, function(v)
    Data.settings.scale = math.max(0.1, v)
    Data.settings.zoom = math.clamp(v, 0.2, 3)
    refreshAll()
    saveData()
end)

makeField(SettingPanel, "Luas peta", Data.settings.area, 178, function(v)
    Data.settings.area = math.max(1, v)
    saveData()
end)

makeField(SettingPanel, "Transparansi", Data.settings.transparency, 212, function(v)
    Data.settings.transparency = math.clamp(v, 0, 1)
    for _, object in ipairs(Data.objects) do
        if Selected[object.id] then
            object.transparency = Data.settings.transparency
        end
    end
    refreshAll()
    saveData()
end)

local movementLabel = label(SettingPanel, "Mode kontrol", 11)
movementLabel.Position = UDim2.fromOffset(10, 250)

local ButtonMode = button(SettingPanel, "Tombol", function()
    Data.settings.movement = "Buttons"
    ButtonMode.BackgroundColor3 = Color3.fromRGB(45, 110, 170)
    AnalogMode.BackgroundColor3 = Color3.fromRGB(39, 48, 65)
    saveData()
end, 100, 30)
ButtonMode.Position = UDim2.fromOffset(125, 250)

local AnalogMode = button(SettingPanel, "Analog", function()
    Data.settings.movement = "Analog"
    AnalogMode.BackgroundColor3 = Color3.fromRGB(45, 110, 170)
    ButtonMode.BackgroundColor3 = Color3.fromRGB(39, 48, 65)
    saveData()
end, 100, 30)
AnalogMode.Position = UDim2.fromOffset(235, 250)

local ObjectDataPage = make("Frame", {
    Size = UDim2.new(0, 300, 1, 0),
    Position = UDim2.new(1, -300, 0, 0),
    BackgroundColor3 = Color3.fromRGB(22, 29, 42),
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 15
}, CanvasPage)
corner(ObjectDataPage, 8)

label(ObjectDataPage, "DATA OBJEK TERPILIH", 13).Position = UDim2.fromOffset(10, 8)

local DataFields = make("Frame", {
    Size = UDim2.new(1, -12, 1, -44),
    Position = UDim2.fromOffset(6, 38),
    BackgroundTransparency = 1
}, ObjectDataPage)

local function applyToSelection(key, value)
    for _, object in ipairs(getSelectedObjects()) do
        if key == "addressName" then
            object.address = object.address or {}
            object.address.name = tostring(value)
        elseif key == "addressType" then
            object.address = object.address or {}
            object.address.type = tostring(value)
        elseif key == "addressDescription" then
            object.address = object.address or {}
            object.address.description = tostring(value)
        elseif key == "color" then
            object.color = value
        else
            object[key] = value
        end
    end
    saveData()
    refreshAll()
end

local function refreshObjectData()
    for _, child in ipairs(DataFields:GetChildren()) do
        child:Destroy()
    end
    local selected = getSelectedObjects()
    if #selected == 0 then
        label(DataFields, "Pilih objek untuk mengedit datanya.", 12).Position = UDim2.fromOffset(8, 10)
        return
    end
    local first = selected[1]
    local y = 0
    local function field(title, key, value, convert)
        local l = label(DataFields, title, 10)
        l.Position = UDim2.fromOffset(5, y)
        l.Size = UDim2.fromOffset(105, 26)
        local box = textbox(DataFields, value, 155, 26)
        box.Position = UDim2.fromOffset(115, y)
        box.FocusLost:Connect(function()
            local v = convert and convert(box.Text) or box.Text
            if v ~= nil then
                applyToSelection(key, v)
            end
        end)
        y += 32
    end
    field("Nama", "name", first.name)
    field("Panjang", "width", first.width, tonumber)
    field("Lebar", "height", first.height, tonumber)
    field("Tinggi", "depth", first.depth or 10, tonumber)
    field("Rotasi", "rotation", first.rotation or 0, tonumber)
    field("Alamat", "addressName", first.address and first.address.name or "")
    field("Jenis alamat", "addressType", first.address and first.address.type or "")
    field("Deskripsi", "addressDescription", first.address and first.address.description or "")
    field("Layer", "layer", first.layer or 1, tonumber)

    local colorTitle = label(DataFields, "Warna RGB", 10)
    colorTitle.Position = UDim2.fromOffset(5, y)
    local red = textbox(DataFields, first.color and first.color[1] or 160, 42, 26)
    local green = textbox(DataFields, first.color and first.color[2] or 160, 42, 26)
    local blue = textbox(DataFields, first.color and first.color[3] or 160, 42, 26)
    red.Position = UDim2.fromOffset(115, y)
    green.Position = UDim2.fromOffset(161, y)
    blue.Position = UDim2.fromOffset(207, y)
    local function setRGB()
        local r, g, b = tonumber(red.Text), tonumber(green.Text), tonumber(blue.Text)
        if r and g and b then
            applyToSelection("color", {
                math.clamp(r, 0, 255),
                math.clamp(g, 0, 255),
                math.clamp(b, 0, 255)
            })
        end
    end
    red.FocusLost:Connect(setRGB)
    green.FocusLost:Connect(setRGB)
    blue.FocusLost:Connect(setRGB)
end

local DataButton = button(Side, "Data Objek", function()
    ObjectDataPage.Visible = not ObjectDataPage.Visible
    refreshObjectData()
end, 155, 30)
DataButton.Position = UDim2.new(0, 8, 1, -37)

local PreviewPage = Pages.Preview
local PreviewCanvas = make("Frame", {
    Size = UDim2.new(1, 0, 1, -42),
    BackgroundColor3 = Color3.fromRGB(30, 38, 51),
    BorderSizePixel = 0,
    ClipsDescendants = true
}, PreviewPage)
corner(PreviewCanvas, 8)

local PreviewTitle = label(PreviewPage, "PREVIEW PETA", 13)
PreviewTitle.Size = UDim2.new(1, 0, 0, 32)

local PreviewObjects = make("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1
}, PreviewCanvas)

local function refreshPreview()
    PreviewObjects:ClearAllChildren()
    for _, object in ipairs(Data.objects) do
        local pos = objectPosition(object)
        local size = objectSize(object)
        local frame = make("Frame", {
            Position = UDim2.fromOffset(pos.X, pos.Y),
            Size = UDim2.fromOffset(size.X, size.Y),
            BackgroundColor3 = objectColor(object),
            BackgroundTransparency = math.clamp(tonumber(object.transparency) or 0, 0, 1),
            BorderSizePixel = 0,
            Rotation = object.rotation or 0
        }, PreviewObjects)
        corner(frame, 3)
        make("TextLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Text = object.shortName or object.name,
            TextColor3 = Color3.new(1, 1, 1),
            TextSize = 9,
            TextWrapped = true,
            Font = Enum.Font.Gotham
        }, frame)
    end
end

local PreviewRefresh = button(PreviewPage, "Perbarui Preview", refreshPreview, 140, 30)
PreviewRefresh.Position = UDim2.new(1, -145, 0, 0)

local SlotPage = Pages.Slot
local SlotPanel = make("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(24, 31, 44),
    BorderSizePixel = 0
}, SlotPage)
corner(SlotPanel, 8)

label(SlotPanel, "PENYIMPANAN PETA", 14).Position = UDim2.fromOffset(12, 8)

local SlotName = textbox(SlotPanel, "Map Slot", 180, 30)
SlotName.Position = UDim2.fromOffset(12, 42)

local SlotList = scroll(SlotPanel, UDim2.new(1, -24, 1, -130), UDim2.fromOffset(12, 82))
local SlotLayout = make("UIListLayout", {
    Padding = UDim.new(0, 6)
}, SlotList)

local function saveSlot()
    local name = SlotName.Text
    if name == "" then name = "Slot " .. tostring(#Data.slots + 1) end
    Data.slots[name] = clone({
        title = Data.title,
        settings = Data.settings,
        objects = Data.objects,
        roadNodes = Data.roadNodes,
        roadEdges = Data.roadEdges,
        nextObjectId = Data.nextObjectId
    })
    saveData()
end

local function loadSlot(name)
    local slot = Data.slots[name]
    if not slot then return end
    Data.title = slot.title or Data.title
    Data.settings = slot.settings or Data.settings
    Data.objects = slot.objects or {}
    Data.roadNodes = slot.roadNodes or {}
    Data.roadEdges = slot.roadEdges or {}
    Data.nextObjectId = slot.nextObjectId or Data.nextObjectId
    clearSelection()
    saveData()
    refreshAll()
end

local function deleteSlot(name)
    Data.slots[name] = nil
    saveData()
    refreshSlots()
end

function refreshSlots()
    for _, child in ipairs(SlotList:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end
    local index = 0
    for name in pairs(Data.slots) do
        index += 1
        local row = make("Frame", {
            Size = UDim2.new(1, -4, 0, 38),
            BackgroundColor3 = Color3.fromRGB(35, 44, 60),
            BorderSizePixel = 0,
            LayoutOrder = index
        }, SlotList)
        corner(row, 6)
        local l = label(row, name, 11)
        l.Position = UDim2.fromOffset(8, 0)
        l.Size = UDim2.new(1, -150, 1, 0)
        local load = button(row, "Muat", function()
            loadSlot(name)
        end, 55, 27)
        load.Position = UDim2.new(1, -120, 0, 5)
        local del = button(row, "Hapus", function()
            deleteSlot(name)
        end, 55, 27)
        del.Position = UDim2.new(1, -60, 0, 5)
        del.BackgroundColor3 = Color3.fromRGB(125, 48, 55)
    end
    SlotList.CanvasSize = UDim2.fromOffset(0, index * 44)
end

local SaveSlotButton = button(SlotPanel, "Simpan Slot", saveSlot, 110, 30)
SaveSlotButton.Position = UDim2.fromOffset(205, 42)

local ExportButton = button(SlotPanel, "Export JSON", function()
    local encoded = safeCall(function()
        return HttpService:JSONEncode(Data)
    end)
    if encoded then
        if setclipboard then
            pcall(setclipboard, encoded)
        end
    end
end, 110, 30)
ExportButton.Position = UDim2.fromOffset(325, 42)

local ImportButton = button(SlotPanel, "Import JSON", function()
    if not getclipboard then return end
    local raw = safeCall(getclipboard)
    if not raw then return end
    local imported = safeCall(function()
        return HttpService:JSONDecode(raw)
    end)
    if type(imported) ~= "table" or type(imported.objects) ~= "table" then return end
    Data = imported
    Data.version = 2
    Data.settings = Data.settings or defaultMap().settings
    Data.slots = Data.slots or {}
    Data.roadNodes = Data.roadNodes or {}
    Data.roadEdges = Data.roadEdges or {}
    Data.nextObjectId = Data.nextObjectId or 1
    clearSelection()
    saveData()
    refreshAll()
    refreshSlots()
end, 110, 30)
ImportButton.Position = UDim2.fromOffset(445, 42)

local function createRoadNode(x, y)
    local id = "NODE-" .. HttpService:GenerateGUID(false)
    local node = {
        id = id,
        x = x,
        y = y
    }
    table.insert(Data.roadNodes, node)
    return node
end

local function connectRoadNodes(a, b, roadType)
    local edge = {
        id = "EDGE-" .. HttpService:GenerateGUID(false),
        from = a.id,
        to = b.id,
        type = roadType or "road"
    }
    table.insert(Data.roadEdges, edge)
    return edge
end

local function createRoadNetworkForObject(object)
    if object.category ~= "road" then return end
    local a = createRoadNode(object.x, object.y)
    local b = createRoadNode(object.x + object.width, object.y + object.height)
    connectRoadNodes(a, b, object.name)
    object.roadNodeStart = a.id
    object.roadNodeEnd = b.id
end

local oldAddObject = addObject
addObject = function(template)
    oldAddObject(template)
    local object = EditingObject
    if object then
        createRoadNetworkForObject(object)
        saveData()
    end
end

local function updateCanvasInput(input)
    if not ObjectDragging or not DragObject or not DragStart then return end
    local delta = input.Position - DragStart.pointer
    local zoom = math.max(0.1, Data.settings.zoom or 1)
    for _, object in ipairs(getSelectedObjects()) do
        local original = DragStart.positions[object.id]
        if original then
            object.x = original.x + delta.X / zoom
            object.y = original.y + delta.Y / zoom
        end
    end
    renderCanvas()
end

UIS.InputChanged:Connect(function(input)
    if ObjectDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        updateCanvasInput(input)
    end
end)

UIS.InputEnded:Connect(function(input)
    if ObjectDragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
        ObjectDragging = false
        DragObject = nil
        DragStart = nil
        saveData()
        refreshAll()
    end
end)

Canvas.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        CanvasDragging = true
        DragStart = {
            pointer = input.Position,
            offsetX = Data.settings.offsetX,
            offsetY = Data.settings.offsetY
        }
    end
end)

UIS.InputChanged:Connect(function(input)
    if CanvasDragging and input.UserInputType == Enum.UserInputType.MouseMovement and DragStart then
        local delta = input.Position - DragStart.pointer
        Data.settings.offsetX = DragStart.offsetX + delta.X
        Data.settings.offsetY = DragStart.offsetY + delta.Y
        renderCanvas()
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        CanvasDragging = false
        DragStart = nil
        saveData()
    end
end)

Canvas.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseWheel then
        local direction = input.Position.Z
        Data.settings.zoom = math.clamp((Data.settings.zoom or 1) + direction * 0.1, 0.2, 3)
        refreshAll()
    end
end)

local Analog = make("Frame", {
    Size = UDim2.fromOffset(90, 90),
    Position = UDim2.new(1, -100, 1, -100),
    BackgroundColor3 = Color3.fromRGB(35, 45, 60),
    BackgroundTransparency = 0.15,
    BorderSizePixel = 0,
    Visible = Data.settings.movement == "Analog",
    ZIndex = 10
}, CanvasPage)
corner(Analog, 45)
stroke(Analog, Color3.fromRGB(90, 110, 140), 1)

local AnalogKnob = make("Frame", {
    Size = UDim2.fromOffset(32, 32),
    Position = UDim2.new(0.5, -16, 0.5, -16),
    BackgroundColor3 = Color3.fromRGB(70, 125, 185),
    BorderSizePixel = 0,
    ZIndex = 11
}, Analog)
corner(AnalogKnob, 20)

local AnalogActive = false
local AnalogOrigin

Analog.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        AnalogActive = true
        AnalogOrigin = Analog.AbsolutePosition + Analog.AbsoluteSize / 2
    end
end)

UIS.InputChanged:Connect(function(input)
    if not AnalogActive then return end
    if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
    local delta = input.Position - AnalogOrigin
    local limit = 27
    local x = math.clamp(delta.X, -limit, limit)
    local y = math.clamp(delta.Y, -limit, limit)
    AnalogKnob.Position = UDim2.new(0.5, x - 16, 0.5, y - 16)
    if math.abs(x) > 8 or math.abs(y) > 8 then
        moveSelected(x / limit * 2, y / limit * 2)
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        AnalogActive = false
        AnalogKnob.Position = UDim2.new(0.5, -16, 0.5, -16)
    end
end)

local function updateMovementMode()
    Analog.Visible = Data.settings.movement == "Analog"
    Movement.Visible = Data.settings.movement ~= "Analog"
end

local function refreshAllPages()
    refreshAll()
    refreshObjectData()
    refreshPreview()
    refreshSlots()
    updateMovementMode()
end

local originalRefreshAll = refreshAll
refreshAll = function()
    originalRefreshAll()
    if ObjectDataPage.Visible then
        refreshObjectData()
    end
end

local function updateCanvasSize()
    task.wait(0.1)
    drawGrid()
    renderCanvas()
end

Canvas:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateCanvasSize)

local function autosaveLoop()
    task.spawn(function()
        while Screen.Parent do
            task.wait(15)
            saveData()
        end
    end)
end

local function buildToolbarButtons()
    local definitions = {
        {"Objek", function()
            CatalogPanel.Visible = not CatalogPanel.Visible
        end},
        {"Select", function()
            ActiveTool = "Select"
        end},
        {"Hapus", deleteSelected},
        {"Duplikat", duplicateSelected},
        {"Reset", function()
            Data.objects = {}
            Data.roadNodes = {}
            Data.roadEdges = {}
            clearSelection()
            saveData()
            refreshAll()
        end},
        {"Putar", function()
            rotateSelected(90)
        end},
        {"Simpan", saveData}
    }
    for index, definition in ipairs(definitions) do
        local b = button(Toolbar, definition[1], definition[2], 75, 32)
        b.Position = UDim2.fromOffset((index - 1) * 80, 0)
    end
end

buildToolbarButtons()
refreshAllPages()
setPage("Canvas")
autosaveLoop()

ENV.CanvasMapsV2 = {
    Data = Data,
    Save = saveData,
    Refresh = refreshAll,
    AddObject = addObject,
    DeleteSelected = deleteSelected,
    SelectObject = selectObject,
    SetPage = setPage,
    Export = function()
        return HttpService:JSONEncode(Data)
    end
}

Main.Visible = true
Bubble.Visible = true
