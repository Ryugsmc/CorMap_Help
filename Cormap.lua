
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local Player = Players.LocalPlayer

local GUI = (gethui and gethui()) or game:GetService("CoreGui")
local old = GUI:FindFirstChild("CanvasMapsV20")
if old then old:Destroy() end

local Data = {
    version = 2,
    title = "Canvas Maps",
    mapId = "COR-MAP-" .. tostring(os.time()),
    settings = {
        length = 1000,
        width = 1000,
        height = 100,
        scale = 1,
        transparency = 0,
        area = 1000,
        movement = "Buttons"
    },
    objects = {},
    nextId = 1,
    slots = {},
    selected = {}
}

local Colors = {
    Background = Color3.fromRGB(19, 22, 29),
    Panel = Color3.fromRGB(28, 32, 42),
    Panel2 = Color3.fromRGB(36, 41, 53),
    Accent = Color3.fromRGB(65, 135, 230),
    Text = Color3.fromRGB(235, 238, 245),
    Muted = Color3.fromRGB(145, 153, 170),
    Danger = Color3.fromRGB(190, 65, 65),
    Green = Color3.fromRGB(65, 165, 115)
}

local Screen = Instance.new("ScreenGui")
Screen.Name = "CanvasMapsV20"
Screen.ResetOnSpawn = false
Screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Screen.Parent = GUI

local function Create(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props or {}) do
        obj[k] = v
    end
    obj.Parent = parent
    return obj
end

local function Corner(obj, radius)
    Create("UICorner", {CornerRadius = UDim.new(0, radius or 8)}, obj)
end

local function Stroke(obj, color, thickness)
    Create("UIStroke", {
        Color = color or Color3.fromRGB(58, 65, 80),
        Thickness = thickness or 1
    }, obj)
end

local function Label(parent, text, size, position, textSize, color)
    return Create("TextLabel", {
        BackgroundTransparency = 1,
        Text = text,
        Size = size,
        Position = position,
        Font = Enum.Font.Gotham,
        TextSize = textSize or 13,
        TextColor3 = color or Colors.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center
    }, parent)
end

local function Button(parent, text, size, position, callback, color)
    local b = Create("TextButton", {
        Size = size,
        Position = position,
        BackgroundColor3 = color or Colors.Panel2,
        Text = text,
        TextColor3 = Colors.Text,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        AutoButtonColor = true
    }, parent)
    Corner(b, 7)
    b.MouseButton1Click:Connect(function()
        if callback then callback() end
    end)
    return b
end

local function TextBox(parent, placeholder, value, position, size)
    local box = Create("TextBox", {
        Size = size or UDim2.new(1, -20, 0, 34),
        Position = position,
        BackgroundColor3 = Colors.Background,
        TextColor3 = Colors.Text,
        PlaceholderColor3 = Colors.Muted,
        PlaceholderText = placeholder,
        Text = tostring(value or ""),
        Font = Enum.Font.Gotham,
        TextSize = 12,
        ClearTextOnFocus = false
    }, parent)
    Corner(box, 6)
    Stroke(box)
    return box
end

local function Panel(parent, size, position)
    local p = Create("Frame", {
        Size = size,
        Position = position,
        BackgroundColor3 = Colors.Panel,
        BorderSizePixel = 0
    }, parent)
    Corner(p, 9)
    Stroke(p)
    return p
end

local function SaveLocal()
    local encoded = HttpService:JSONEncode(Data)
    if writefile then
        pcall(function()
            if not isfolder or not isfolder("CanvasMaps") then
                makefolder("CanvasMaps")
            end
            writefile("CanvasMaps/COR_Map.json", encoded)
        end)
    end
    return encoded
end

local function LoadLocal()
    if not readfile or not isfile then return end
    local ok, result = pcall(function()
        if isfile("CanvasMaps/COR_Map.json") then
            return HttpService:JSONDecode(readfile("CanvasMaps/COR_Map.json"))
        end
    end)
    if ok and type(result) == "table" and type(result.objects) == "table" then
        Data = result
        Data.settings = Data.settings or {}
        Data.slots = Data.slots or {}
        Data.selected = {}
        Data.nextId = Data.nextId or (#Data.objects + 1)
    end
end

LoadLocal()

local Bubble = Button(
    Screen,
    "CM",
    UDim2.fromOffset(48, 48),
    UDim2.new(0, 20, 0.5, -24),
    nil,
    Colors.Accent
)
Bubble.TextSize = 15
Corner(Bubble, 24)
Stroke(Bubble, Color3.fromRGB(110, 170, 255), 1)

local Main = Create("Frame", {
    Size = UDim2.fromOffset(850, 550),
    Position = UDim2.new(0.5, -425, 0.5, -275),
    BackgroundColor3 = Colors.Background,
    BorderSizePixel = 0,
    Visible = false
}, Screen)
Corner(Main, 12)
Stroke(Main, Color3.fromRGB(65, 75, 95), 1)

local Header = Create("Frame", {
    Size = UDim2.new(1, 0, 0, 43),
    BackgroundColor3 = Colors.Panel,
    BorderSizePixel = 0
}, Main)
Corner(Header, 12)

Label(Header, "CANVAS MAPS", UDim2.new(1, -100, 1, 0), UDim2.fromOffset(16, 0), 14)

local Minimize = Button(Header, "−", UDim2.fromOffset(34, 30), UDim2.new(1, -78, 0, 6), nil)
local Close = Button(Header, "×", UDim2.fromOffset(34, 30), UDim2.new(1, -39, 0, 6), nil, Colors.Danger)

local Nav = Create("ScrollingFrame", {
    Size = UDim2.new(1, -16, 0, 42),
    Position = UDim2.fromOffset(8, 48),
    BackgroundColor3 = Colors.Panel,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollingDirection = Enum.ScrollingDirection.X,
    CanvasSize = UDim2.fromOffset(0, 0)
}, Main)
Corner(Nav, 8)

local NavLayout = Create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder
}, Nav)

local Content = Create("Frame", {
    Size = UDim2.new(1, -16, 1, -100),
    Position = UDim2.fromOffset(8, 96),
    BackgroundTransparency = 1
}, Main)

local Pages = {}
local PageButtons = {}
local CurrentPage = "Canvas"

local function NewPage(name)
    local page = Create("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false
    }, Content)
    Pages[name] = page
    return page
end

local function ShowPage(name)
    CurrentPage = name
    for pageName, page in pairs(Pages) do
        page.Visible = pageName == name
    end
    for pageName, button in pairs(PageButtons) do
        button.BackgroundColor3 = pageName == name and Colors.Accent or Colors.Panel2
    end
end

local function AddNav(name)
    local b = Button(Nav, name, UDim2.fromOffset(105, 32), UDim2.fromOffset(0, 5), function()
        ShowPage(name)
    end)
    PageButtons[name] = b
    Nav.CanvasSize = UDim2.fromOffset(#PageButtons * 111, 0)
end

local CanvasPage = NewPage("Canvas")
local SettingPage = NewPage("Setting")
local PreviewPage = NewPage("Preview")
local SlotPage = NewPage("Slot")

for _, name in ipairs({"Canvas", "Setting", "Preview", "Slot"}) do
    AddNav(name)
end

local ToolPanel = Panel(CanvasPage, UDim2.fromOffset(142, 1), UDim2.fromOffset(0, 0))
ToolPanel.Size = UDim2.new(0, 142, 1, 0)

local ToolScroll = Create("ScrollingFrame", {
    Size = UDim2.new(1, -8, 1, -8),
    Position = UDim2.fromOffset(4, 4),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    CanvasSize = UDim2.fromOffset(0, 400)
}, ToolPanel)

local ToolLayout = Create("UIListLayout", {
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder
}, ToolScroll)

local Workspace = Panel(CanvasPage, UDim2.new(1, -154, 1, 0), UDim2.fromOffset(154, 0))

local CanvasScroll = Create("ScrollingFrame", {
    Size = UDim2.new(1, -12, 1, -12),
    Position = UDim2.fromOffset(6, 6),
    BackgroundColor3 = Color3.fromRGB(22, 28, 35),
    BorderSizePixel = 0,
    ScrollBarThickness = 6,
    CanvasSize = UDim2.fromOffset(1000, 1000),
    ScrollingEnabled = true
}, Workspace)
Corner(CanvasScroll, 6)

local MapSurface = Create("Frame", {
    Size = UDim2.fromOffset(1000, 1000),
    BackgroundColor3 = Color3.fromRGB(49, 64, 57),
    BorderSizePixel = 0
}, CanvasScroll)

local Grid = Create("UIGridLayout", {
    CellSize = UDim2.fromOffset(50, 50),
    CellPadding = UDim2.fromOffset(0, 0),
    SortOrder = Enum.SortOrder.LayoutOrder
}, MapSurface)
Grid.Enabled = false

local ObjectListPanel = Panel(CanvasPage, UDim2.fromOffset(220, 300), UDim2.new(1, -226, 0, 8))
ObjectListPanel.Visible = false
ObjectListPanel.ZIndex = 5

Label(ObjectListPanel, "DAFTAR OBJEK", UDim2.new(1, -40, 0, 32), UDim2.fromOffset(10, 2), 12)
local ListClose = Button(ObjectListPanel, "×", UDim2.fromOffset(28, 26), UDim2.new(1, -34, 0, 4), function()
    ObjectListPanel.Visible = false
end, Colors.Danger)

local ObjectScroll = Create("ScrollingFrame", {
    Size = UDim2.new(1, -12, 1, -82),
    Position = UDim2.fromOffset(6, 36),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    CanvasSize = UDim2.fromOffset(0, 0)
}, ObjectListPanel)

local ObjectLayout = Create("UIListLayout", {
    Padding = UDim.new(0, 4)
}, ObjectScroll)

local DataButton = Button(ObjectListPanel, "DATA OBJEK", UDim2.new(1, -12, 0, 32), UDim2.new(0, 6, 1, -38), nil, Colors.Accent)
DataButton.Visible = false

local DataPanel = Panel(CanvasPage, UDim2.fromOffset(250, 390), UDim2.new(1, -256, 0, 8))
DataPanel.Visible = false
DataPanel.ZIndex = 8

Label(DataPanel, "DATA OBJEK TERPILIH", UDim2.new(1, -40, 0, 32), UDim2.fromOffset(10, 2), 11)
local DataClose = Button(DataPanel, "×", UDim2.fromOffset(28, 26), UDim2.new(1, -34, 0, 4), function()
    DataPanel.Visible = false
end, Colors.Danger)

local DataFields = {}
local fieldNames = {"Nama", "Kategori", "Panjang", "Lebar", "Tinggi", "Warna", "Alamat"}
for i, name in ipairs(fieldNames) do
    Label(DataPanel, name, UDim2.new(1, -20, 0, 17), UDim2.fromOffset(10, 35 + (i - 1) * 45), 11, Colors.Muted)
    DataFields[name] = TextBox(
        DataPanel,
        name,
        "",
        UDim2.fromOffset(10, 53 + (i - 1) * 45),
        UDim2.new(1, -20, 0, 30)
    )
    DataFields[name].ZIndex = 9
end

local ApplyData = Button(DataPanel, "TERAPKAN", UDim2.new(1, -20, 0, 32), UDim2.new(0, 10, 1, -40), nil, Colors.Accent)
ApplyData.ZIndex = 9

local selectedObjects = {}
local objectFrames = {}

local function IsSelected(id)
    return selectedObjects[id] == true
end

local function RefreshSelection()
    local count = 0
    for id in pairs(selectedObjects) do
        if objectFrames[id] then
            count += 1
            objectFrames[id].BorderSizePixel = 2
            objectFrames[id].BorderColor3 = Colors.Accent
        else
            selectedObjects[id] = nil
        end
    end
    for id, frame in pairs(objectFrames) do
        if not selectedObjects[id] then
            frame.BorderSizePixel = 1
            frame.BorderColor3 = Color3.fromRGB(20, 20, 20)
        end
    end
    DataButton.Visible = count > 0
end

local function FindObject(id)
    for _, obj in ipairs(Data.objects) do
        if obj.id == id then return obj end
    end
end

local function SelectObject(id, additive)
    if not additive then
        selectedObjects = {}
    end
    selectedObjects[id] = not selectedObjects[id] or nil
    RefreshSelection()
end

local function ObjectColor(name)
    local palette = {
        Putih = Color3.fromRGB(230, 230, 230),
        Merah = Color3.fromRGB(190, 65, 65),
        Biru = Color3.fromRGB(65, 110, 190),
        Hijau = Color3.fromRGB(65, 145, 85),
        Kuning = Color3.fromRGB(210, 185, 65),
        Abu = Color3.fromRGB(125, 130, 140),
        Cokelat = Color3.fromRGB(125, 85, 55),
        Hitam = Color3.fromRGB(35, 35, 38)
    }
    return palette[name] or palette.Putih
end

local function RenderObject(obj)
    local oldFrame = objectFrames[obj.id]
    if oldFrame then oldFrame:Destroy() end

    local frame = Create("TextButton", {
        Name = obj.id,
        Size = UDim2.fromOffset(obj.size.length, obj.size.width),
        Position = UDim2.fromOffset(obj.position.x, obj.position.y),
        BackgroundColor3 = ObjectColor(obj.appearance.color),
        BackgroundTransparency = tonumber(obj.appearance.transparency) or 0,
        BorderSizePixel = 1,
        BorderColor3 = Color3.fromRGB(20, 20, 20),
        Text = obj.name or obj.address.name or obj.type,
        TextColor3 = Color3.fromRGB(20, 20, 20),
        TextSize = 10,
        Font = Enum.Font.GothamMedium,
        Rotation = obj.rotation.z or 0,
        ZIndex = 2
    }, MapSurface)

    objectFrames[obj.id] = frame
    frame.MouseButton1Click:Connect(function()
        SelectObject(obj.id, UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl))
    end)

    local dragging = false
    local dragStart
    local startPosition

    frame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = frame.Position
            SelectObject(obj.id, UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl))
        end
    end)

    frame.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            local x = math.max(0, startPosition.X.Offset + delta.X)
            local y = math.max(0, startPosition.Y.Offset + delta.Y)
            frame.Position = UDim2.fromOffset(x, y)
            obj.position.x = x
            obj.position.y = y
        end
    end)

    RefreshSelection()
end

local function RenderAll()
    for _, frame in pairs(objectFrames) do
        frame:Destroy()
    end
    objectFrames = {}
    for _, obj in ipairs(Data.objects) do
        RenderObject(obj)
    end
end

local function AddObject(shape, kind, address)
    local id = "OBJ-" .. string.format("%06d", Data.nextId)
    Data.nextId += 1

    local obj = {
        id = id,
        name = address,
        shape = shape,
        type = kind,
        address = {
            category = kind,
            name = address
        },
        position = {x = 100, y = 100},
        size = {length = 60, width = shape == "Square" and 60 or 40, height = 10},
        rotation = {x = 0, y = 0, z = 0},
        appearance = {color = "Putih", transparency = 0},
        metadata = {}
    }

    table.insert(Data.objects, obj)
    RenderObject(obj)
    selectedObjects = {[id] = true}
    RefreshSelection()
end

local function ClearLayout(parent)
    for _, child in ipairs(parent:GetChildren()) do
        if child:IsA("TextButton") or child:IsA("TextLabel") then
            child:Destroy()
        end
    end
end

local function RefreshObjectList()
    ClearLayout(ObjectScroll)
    local count = 0
    for _, obj in ipairs(Data.objects) do
        count += 1
        local b = Button(ObjectScroll, obj.id .. " | " .. (obj.address.name or obj.type), UDim2.new(1, -6, 0, 30), UDim2.fromOffset(0, 0), function()
            SelectObject(obj.id, true)
        end)
        b.BackgroundColor3 = IsSelected(obj.id) and Colors.Accent or Colors.Panel2
        b.LayoutOrder = count
    end
    ObjectScroll.CanvasSize = UDim2.fromOffset(0, count * 34)
end

local function Tool(name, callback, color)
    local b = Button(ToolScroll, name, UDim2.new(1, -4, 0, 34), UDim2.fromOffset(0, 0), callback, color)
    b.LayoutOrder = #ToolScroll:GetChildren()
    return b
end

local ObjectMenu = Panel(CanvasPage, UDim2.fromOffset(220, 300), UDim2.fromOffset(150, 8))
ObjectMenu.Visible = false
ObjectMenu.ZIndex = 6
Label(ObjectMenu, "PILIH OBJEK", UDim2.new(1, -40, 0, 32), UDim2.fromOffset(10, 2), 12)
Button(ObjectMenu, "×", UDim2.fromOffset(28, 26), UDim2.new(1, -34, 0, 4), function()
    ObjectMenu.Visible = false
end, Colors.Danger)

local ObjectMenuScroll = Create("ScrollingFrame", {
    Size = UDim2.new(1, -12, 1, -42),
    Position = UDim2.fromOffset(6, 36),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    CanvasSize = UDim2.fromOffset(0, 500)
}, ObjectMenu)

local ObjectTypes = {
    {"Bentuk", "Square", "Rectangle"},
    {"Jalan", "Dirt Road", "Paving", "Asphalt"},
    {"Bangunan", "Rumah Kecil", "Toko", "Bangunan Besar"},
    {"Lahan", "Sawah"},
    {"Alam", "Sungai"},
    {"Infrastruktur", "Jembatan"},
    {"Lainnya", "Landmark"}
}

local menuY = 0
for _, group in ipairs(ObjectTypes) do
    local heading = Label(ObjectMenuScroll, group[1], UDim2.new(1, -8, 0, 22), UDim2.fromOffset(4, menuY), 11, Colors.Accent)
    menuY += 24
    for i = 2, #group do
        local item = group[i]
        local shape = item == "Square" and "Square" or "Rectangle"
        local kind = item
        local address = item
        local b = Button(ObjectMenuScroll, item, UDim2.new(1, -8, 0, 30), UDim2.fromOffset(4, menuY), function()
            if item == "Square" or item == "Rectangle" then
                AddObject(item, "Shape", item)
            elseif item == "Dirt Road" or item == "Paving" or item == "Asphalt" then
                AddObject("Rectangle", "Road", item)
            elseif item == "Rumah Kecil" or item == "Toko" or item == "Bangunan Besar" then
                AddObject("Rectangle", "Building", item)
            else
                AddObject("Rectangle", item, item)
            end
            ObjectMenu.Visible = false
            RefreshObjectList()
        end)
        b.ZIndex = 7
        menuY += 34
    end
    menuY += 6
end
ObjectMenuScroll.CanvasSize = UDim2.fromOffset(0, menuY)

Tool("Objek", function()
    ObjectMenu.Visible = not ObjectMenu.Visible
    ObjectListPanel.Visible = false
    DataPanel.Visible = false
end, Colors.Accent)

Tool("Delete", function()
    local newObjects = {}
    for _, obj in ipairs(Data.objects) do
        if not selectedObjects[obj.id] then
            table.insert(newObjects, obj)
        else
            local frame = objectFrames[obj.id]
            if frame then frame:Destroy() end
            objectFrames[obj.id] = nil
        end
    end
    Data.objects = newObjects
    selectedObjects = {}
    RefreshSelection()
    RefreshObjectList()
end, Colors.Danger)

Tool("Reset", function()
    Data.objects = {}
    selectedObjects = {}
    RenderAll()
    RefreshObjectList()
end, Colors.Danger)

Tool("List Objek", function()
    ObjectListPanel.Visible = not ObjectListPanel.Visible
    DataPanel.Visible = false
    RefreshObjectList()
end)

Tool("Data Objek", function()
    DataButton.Visible = true
    DataPanel.Visible = not DataPanel.Visible
end)

Tool("Rotasi +15°", function()
    for id in pairs(selectedObjects) do
        local obj = FindObject(id)
        if obj then
            obj.rotation.z = ((obj.rotation.z or 0) + 15) % 360
            RenderObject(obj)
        end
    end
end)

Tool("Rotasi -15°", function()
    for id in pairs(selectedObjects) do
        local obj = FindObject(id)
        if obj then
            obj.rotation.z = ((obj.rotation.z or 0) - 15) % 360
            RenderObject(obj)
        end
    end
end)

Tool("Save", function()
    SaveLocal()
end, Colors.Green)

Tool("Save Slot", function()
    local slot = "Slot " .. tostring(#Data.slots + 1)
    Data.slots[slot] = HttpService:JSONDecode(HttpService:JSONEncode({
        title = Data.title,
        mapId = Data.mapId,
        settings = Data.settings,
        objects = Data.objects,
        nextId = Data.nextId
    }))
    SaveLocal()
end, Colors.Green)

DataButton.MouseButton1Click:Connect(function()
    DataPanel.Visible = true
    local first
    local count = 0
    for id in pairs(selectedObjects) do
        local obj = FindObject(id)
        if obj then
            first = first or obj
            count += 1
        end
    end
    if first then
        DataFields.Nama.Text = first.name or ""
        DataFields.Kategori.Text = first.type or ""
        DataFields.Panjang.Text = tostring(first.size.length)
        DataFields.Lebar.Text = tostring(first.size.width)
        DataFields.Tinggi.Text = tostring(first.size.height)
        DataFields.Warna.Text = first.appearance.color or "Putih"
        DataFields.Alamat.Text = first.address.name or ""
    end
end)

ApplyData.MouseButton1Click:Connect(function()
    for id in pairs(selectedObjects) do
        local obj = FindObject(id)
        if obj then
            obj.name = DataFields.Nama.Text
            obj.type = DataFields.Kategori.Text
            obj.size.length = math.max(1, tonumber(DataFields.Panjang.Text) or obj.size.length)
            obj.size.width = math.max(1, tonumber(DataFields.Lebar.Text) or obj.size.width)
            obj.size.height = math.max(1, tonumber(DataFields.Tinggi.Text) or obj.size.height)
            obj.appearance.color = DataFields.Warna.Text
            obj.address.name = DataFields.Alamat.Text
            obj.address.category = obj.type
            obj.metadata = obj.metadata or {}
            RenderObject(obj)
        end
    end
    RefreshObjectList()
end)

local function SettingField(name, key, y)
    Label(SettingPage, name, UDim2.fromOffset(180, 30), UDim2.fromOffset(12, y), 12)
    local box = TextBox(SettingPage, name, Data.settings[key], UDim2.fromOffset(200, y), UDim2.fromOffset(180, 30))
    box.FocusLost:Connect(function()
        local n = tonumber(box.Text)
        if n then
            Data.settings[key] = n
        else
            box.Text = tostring(Data.settings[key])
        end
    end)
end

Label(SettingPage, "PENGATURAN PETA", UDim2.new(1, 0, 0, 30), UDim2.fromOffset(12, 4), 14)
SettingField("Panjang", "length", 48)
SettingField("Lebar", "width", 88)
SettingField("Tinggi", "height", 128)
SettingField("Scale", "scale", 168)
SettingField("Transparansi", "transparency", 208)
SettingField("Luas Peta", "area", 248)

Label(SettingPage, "Mode Pergerakan", UDim2.fromOffset(180, 30), UDim2.fromOffset(12, 296), 12)
local MovementButton = Button(SettingPage, Data.settings.movement, UDim2.fromOffset(180, 32), UDim2.fromOffset(200, 296), function()
    Data.settings.movement = Data.settings.movement == "Buttons" and "Analog" or "Buttons"
    MovementButton.Text = Data.settings.movement
end, Colors.Accent)

Button(SettingPage, "Terapkan Ukuran Canvas", UDim2.fromOffset(200, 34), UDim2.fromOffset(12, 350), function()
    local s = tonumber(Data.settings.area) or 1000
    s = math.clamp(s, 300, 4000)
    MapSurface.Size = UDim2.fromOffset(s, s)
    CanvasScroll.CanvasSize = UDim2.fromOffset(s, s)
end, Colors.Green)

Label(PreviewPage, "PREVIEW PETA", UDim2.new(1, 0, 0, 30), UDim2.fromOffset(8, 4), 14)
local PreviewFrame = Panel(PreviewPage, UDim2.new(1, -16, 1, -48), UDim2.fromOffset(8, 40))
local PreviewScroll = Create("ScrollingFrame", {
    Size = UDim2.new(1, -12, 1, -12),
    Position = UDim2.fromOffset(6, 6),
    BackgroundColor3 = Color3.fromRGB(49, 64, 57),
    BorderSizePixel = 0,
    ScrollBarThickness = 5,
    CanvasSize = UDim2.fromOffset(1000, 1000)
}, PreviewFrame)
local PreviewSurface = Create("Frame", {
    Size = UDim2.fromOffset(1000, 1000),
    BackgroundTransparency = 1
}, PreviewScroll)

local function RenderPreview()
    for _, child in ipairs(PreviewSurface:GetChildren()) do
        child:Destroy()
    end
    for _, obj in ipairs(Data.objects) do
        Create("Frame", {
            Size = UDim2.fromOffset(obj.size.length, obj.size.width),
            Position = UDim2.fromOffset(obj.position.x, obj.position.y),
            BackgroundColor3 = ObjectColor(obj.appearance.color),
            BackgroundTransparency = tonumber(obj.appearance.transparency) or 0,
            BorderSizePixel = 1,
            Rotation = obj.rotation.z or 0
        }, PreviewSurface)
    end
end

Button(PreviewPage, "Perbarui Preview", UDim2.fromOffset(150, 32), UDim2.new(1, -158, 0, 4), RenderPreview, Colors.Accent)

Label(SlotPage, "PENYIMPANAN PETA", UDim2.new(1, 0, 0, 30), UDim2.fromOffset(8, 4), 14)
local SlotScroll = Create("ScrollingFrame", {
    Size = UDim2.new(1, -16, 1, -95),
    Position = UDim2.fromOffset(8, 40),
    BackgroundColor3 = Colors.Panel,
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    CanvasSize = UDim2.fromOffset(0, 0)
}, SlotPage)
Corner(SlotScroll, 8)
local SlotLayout = Create("UIListLayout", {
    Padding = UDim.new(0, 6)
}, SlotScroll)

local function RefreshSlots()
    for _, child in ipairs(SlotScroll:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end
    local y = 0
    for name, slot in pairs(Data.slots) do
        local row = Panel(SlotScroll, UDim2.new(1, -8, 0, 44), UDim2.fromOffset(4, y))
        Label(row, name .. " | " .. tostring(#(slot.objects or {})) .. " objek", UDim2.new(1, -145, 1, 0), UDim2.fromOffset(10, 0), 11)
        Button(row, "Muat", UDim2.fromOffset(55, 30), UDim2.new(1, -135, 0, 7), function()
            Data.title = slot.title or "Canvas Maps"
            Data.mapId = slot.mapId or Data.mapId
            Data.settings = slot.settings or Data.settings
            Data.objects = slot.objects or {}
            Data.nextId = slot.nextId or (#Data.objects + 1)
            selectedObjects = {}
            RenderAll()
            RefreshObjectList()
        end, Colors.Accent)
        Button(row, "Hapus", UDim2.fromOffset(65, 30), UDim2.new(1, -72, 0, 7), function()
            Data.slots[name] = nil
            RefreshSlots()
            SaveLocal()
        end, Colors.Danger)
        y += 50
    end
    SlotScroll.CanvasSize = UDim2.fromOffset(0, y)
end

Button(SlotPage, "Simpan Slot Baru", UDim2.fromOffset(145, 34), UDim2.fromOffset(8, 0), function()
    local index = 1
    while Data.slots["Slot " .. index] do
        index += 1
    end
    Data.slots["Slot " .. index] = HttpService:JSONDecode(HttpService:JSONEncode({
        title = Data.title,
        mapId = Data.mapId,
        settings = Data.settings,
        objects = Data.objects,
        nextId = Data.nextId
    }))
    RefreshSlots()
    SaveLocal()
end, Colors.Green)

Button(SlotPage, "Export JSON", UDim2.fromOffset(120, 34), UDim2.new(1, -128, 0, 0), function()
    local encoded = SaveLocal()
    if setclipboard then
        pcall(setclipboard, encoded)
    end
end, Colors.Accent)

local draggingMain = false
local dragInput
local dragStartMain
local startMainPosition

Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        draggingMain = true
        dragStartMain = input.Position
        startMainPosition = Main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                draggingMain = false
            end
        end)
    end
end)

UIS.InputChanged:Connect(function(input)
    if draggingMain and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStartMain
        Main.Position = UDim2.new(
            startMainPosition.X.Scale,
            startMainPosition.X.Offset + delta.X,
            startMainPosition.Y.Scale,
            startMainPosition.Y.Offset + delta.Y
        )
    end
end)

Bubble.MouseButton1Click:Connect(function()
    Main.Visible = not Main.Visible
end)

Minimize.MouseButton1Click:Connect(function()
    Main.Visible = false
    Bubble.Visible = true
end)

Close.MouseButton1Click:Connect(function()
    Main.Visible = false
    Bubble.Visible = true
end)

Main:GetPropertyChangedSignal("Visible"):Connect(function()
    Bubble.Visible = not Main.Visible
end)

ShowPage("Canvas")
RenderAll()
RefreshObjectList()
RefreshSlots()
