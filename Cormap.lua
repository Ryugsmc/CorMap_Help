
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Player = Players.LocalPlayer
local GuiParent = (gethui and gethui()) or game:GetService("CoreGui")

local GUI_NAME = "CanvasMaps_Rebuild"
local old = GuiParent:FindFirstChild(GUI_NAME)
if old then old:Destroy() end

local C = {
    bg = Color3.fromRGB(17, 20, 27),
    panel = Color3.fromRGB(25, 30, 39),
    panel2 = Color3.fromRGB(34, 40, 52),
    panel3 = Color3.fromRGB(43, 50, 64),
    line = Color3.fromRGB(59, 69, 86),
    accent = Color3.fromRGB(65, 132, 225),
    accent2 = Color3.fromRGB(42, 103, 190),
    text = Color3.fromRGB(235, 239, 247),
    muted = Color3.fromRGB(145, 155, 174),
    green = Color3.fromRGB(55, 155, 108),
    red = Color3.fromRGB(185, 65, 70),
    yellow = Color3.fromRGB(205, 165, 65),
    map = Color3.fromRGB(48, 62, 54),
    grid = Color3.fromRGB(65, 82, 70)
}

local function New(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props or {}) do
        obj[k] = v
    end
    obj.Parent = parent
    return obj
end

local function Round(obj, radius)
    New("UICorner", {CornerRadius = UDim.new(0, radius or 7)}, obj)
end

local function Border(obj, color, thickness)
    New("UIStroke", {
        Color = color or C.line,
        Thickness = thickness or 1
    }, obj)
end

local function MakeLabel(parent, text, size, pos, align, color, fontSize)
    return New("TextLabel", {
        BackgroundTransparency = 1,
        Size = size,
        Position = pos,
        Text = text or "",
        TextColor3 = color or C.text,
        Font = Enum.Font.Gotham,
        TextSize = fontSize or 12,
        TextXAlignment = align or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = true
    }, parent)
end

local function MakeButton(parent, text, size, pos, callback, color)
    local b = New("TextButton", {
        Size = size,
        Position = pos,
        BackgroundColor3 = color or C.panel2,
        Text = text,
        TextColor3 = C.text,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        AutoButtonColor = true,
        BorderSizePixel = 0
    }, parent)
    Round(b, 7)
    if callback then
        b.MouseButton1Click:Connect(callback)
    end
    return b
end

local function MakeBox(parent, title, value, pos, size)
    local box = New("TextBox", {
        Size = size or UDim2.new(1, -16, 0, 32),
        Position = pos,
        BackgroundColor3 = C.bg,
        TextColor3 = C.text,
        PlaceholderColor3 = C.muted,
        PlaceholderText = title,
        Text = tostring(value or ""),
        Font = Enum.Font.Gotham,
        TextSize = 12,
        ClearTextOnFocus = false,
        BorderSizePixel = 0
    }, parent)
    Round(box, 6)
    Border(box)
    return box
end

local function MakePanel(parent, size, pos)
    local p = New("Frame", {
        Size = size,
        Position = pos,
        BackgroundColor3 = C.panel,
        BorderSizePixel = 0
    }, parent)
    Round(p, 9)
    Border(p)
    return p
end

local function MakeScroll(parent, size, pos, direction)
    local s = New("ScrollingFrame", {
        Size = size,
        Position = pos,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = C.muted,
        ScrollingDirection = direction or Enum.ScrollingDirection.Y,
        CanvasSize = UDim2.fromOffset(0, 0)
    }, parent)
    return s
end

local function Copy(value)
    return HttpService:JSONDecode(HttpService:JSONEncode(value))
end

local function ClampNumber(value, default, min, max)
    local n = tonumber(value)
    if not n then return default end
    return math.clamp(n, min, max)
end

local function SafeName(value, fallback)
    value = tostring(value or "")
    if value == "" then return fallback end
    return value
end

local Palette = {
    Putih = Color3.fromRGB(230, 230, 230),
    Merah = Color3.fromRGB(190, 65, 65),
    Biru = Color3.fromRGB(65, 110, 190),
    Hijau = Color3.fromRGB(65, 145, 85),
    Kuning = Color3.fromRGB(210, 185, 65),
    Abu = Color3.fromRGB(125, 130, 140),
    Cokelat = Color3.fromRGB(125, 85, 55),
    Hitam = Color3.fromRGB(35, 35, 38),
    Tanah = Color3.fromRGB(116, 88, 58),
    Aspal = Color3.fromRGB(65, 67, 72),
    Paving = Color3.fromRGB(130, 130, 125),
    Air = Color3.fromRGB(55, 125, 190),
    Sawah = Color3.fromRGB(95, 145, 65),
    Rumput = Color3.fromRGB(75, 125, 65),
    Pasir = Color3.fromRGB(190, 170, 115)
}

local Catalog = {
    {
        category = "Bentuk Dasar",
        items = {
            {name = "Kotak", type = "Shape", shape = "Square", color = "Putih", w = 60, h = 60},
            {name = "Persegi Panjang", type = "Shape", shape = "Rectangle", color = "Putih", w = 100, h = 60},
            {name = "Area Bebas", type = "Area", shape = "Rectangle", color = "Rumput", w = 120, h = 100}
        }
    },
    {
        category = "Jalan Tanah",
        items = {
            {name = "Tanah Lurus", type = "Road", shape = "Straight", color = "Tanah", w = 120, h = 28},
            {name = "Tanah Belok Kiri", type = "Road", shape = "TurnLeft", color = "Tanah", w = 80, h = 80},
            {name = "Tanah Belok Kanan", type = "Road", shape = "TurnRight", color = "Tanah", w = 80, h = 80}
        }
    },
    {
        category = "Jalan Paving",
        items = {
            {name = "Paving Lurus", type = "Road", shape = "Straight", color = "Paving", w = 120, h = 30},
            {name = "Paving Belok Kiri", type = "Road", shape = "TurnLeft", color = "Paving", w = 80, h = 80},
            {name = "Paving Belok Kanan", type = "Road", shape = "TurnRight", color = "Paving", w = 80, h = 80}
        }
    },
    {
        category = "Jalan Aspal 2 Jalur",
        items = {
            {name = "Aspal Lurus 2 Jalur", type = "Road", shape = "DoubleLane", color = "Aspal", w = 140, h = 48},
            {name = "Aspal Belok Kiri 2 Jalur", type = "Road", shape = "TurnLeft", color = "Aspal", w = 90, h = 90},
            {name = "Aspal Belok Kanan 2 Jalur", type = "Road", shape = "TurnRight", color = "Aspal", w = 90, h = 90}
        }
    },
    {
        category = "Rumah",
        items = {
            {name = "Rumah Kecil", type = "Building", shape = "Rectangle", color = "Putih", w = 55, h = 45},
            {name = "Rumah Sederhana", type = "Building", shape = "Rectangle", color = "Cokelat", w = 70, h = 55},
            {name = "Rumah Besar", type = "Building", shape = "Rectangle", color = "Abu", w = 90, h = 75},
            {name = "Rumah 2 Lantai", type = "Building", shape = "Rectangle", color = "Putih", w = 85, h = 70},
            {name = "Perumahan", type = "Building", shape = "Rectangle", color = "Kuning", w = 110, h = 85}
        }
    },
    {
        category = "Pertokoan",
        items = {
            {name = "Warung", type = "Building", shape = "Rectangle", color = "Kuning", w = 55, h = 45},
            {name = "Toko Kecil", type = "Building", shape = "Rectangle", color = "Putih", w = 70, h = 55},
            {name = "Ruko", type = "Building", shape = "Rectangle", color = "Abu", w = 85, h = 55},
            {name = "Minimarket", type = "Building", shape = "Rectangle", color = "Hijau", w = 90, h = 65},
            {name = "Pasar", type = "Building", shape = "Rectangle", color = "Kuning", w = 130, h = 100},
            {name = "Mall", type = "Building", shape = "Rectangle", color = "Abu", w = 170, h = 130}
        }
    },
    {
        category = "Bangunan Umum",
        items = {
            {name = "Sekolah", type = "Building", shape = "Rectangle", color = "Kuning", w = 130, h = 95},
            {name = "Rumah Sakit", type = "Building", shape = "Rectangle", color = "Putih", w = 140, h = 100},
            {name = "Kantor", type = "Building", shape = "Rectangle", color = "Abu", w = 110, h = 85},
            {name = "Kantor Desa", type = "Building", shape = "Rectangle", color = "Putih", w = 95, h = 75},
            {name = "Masjid", type = "Building", shape = "Rectangle", color = "Putih", w = 100, h = 90},
            {name = "Balai Warga", type = "Building", shape = "Rectangle", color = "Kuning", w = 105, h = 75},
            {name = "Terminal", type = "Building", shape = "Rectangle", color = "Abu", w = 150, h = 100},
            {name = "Stasiun", type = "Building", shape = "Rectangle", color = "Abu", w = 150, h = 95},
            {name = "Pabrik", type = "Building", shape = "Rectangle", color = "Abu", w = 160, h = 120}
        }
    },
    {
        category = "Lahan",
        items = {
            {name = "Sawah", type = "Land", shape = "Rectangle", color = "Sawah", w = 120, h = 90},
            {name = "Kebun", type = "Land", shape = "Rectangle", color = "Rumput", w = 100, h = 90},
            {name = "Ladang", type = "Land", shape = "Rectangle", color = "Tanah", w = 110, h = 85},
            {name = "Lapangan", type = "Land", shape = "Rectangle", color = "Rumput", w = 130, h = 100},
            {name = "Taman", type = "Land", shape = "Rectangle", color = "Hijau", w = 100, h = 80}
        }
    },
    {
        category = "Alam",
        items = {
            {name = "Sungai", type = "Water", shape = "River", color = "Air", w = 160, h = 45},
            {name = "Danau", type = "Water", shape = "Rectangle", color = "Air", w = 130, h = 110},
            {name = "Hutan", type = "Nature", shape = "Rectangle", color = "Hijau", w = 140, h = 120},
            {name = "Pantai", type = "Nature", shape = "Rectangle", color = "Pasir", w = 150, h = 90}
        }
    },
    {
        category = "Infrastruktur",
        items = {
            {name = "Jembatan Kecil", type = "Bridge", shape = "Rectangle", color = "Cokelat", w = 90, h = 35},
            {name = "Jembatan Besar", type = "Bridge", shape = "Rectangle", color = "Abu", w = 140, h = 45},
            {name = "Area Parkir", type = "Infrastructure", shape = "Rectangle", color = "Aspal", w = 120, h = 90},
            {name = "SPBU", type = "Building", shape = "Rectangle", color = "Merah", w = 110, h = 80},
            {name = "Halte", type = "Infrastructure", shape = "Rectangle", color = "Biru", w = 55, h = 35}
        }
    },
    {
        category = "Penanda Lokasi",
        items = {
            {name = "Landmark", type = "Landmark", shape = "Square", color = "Kuning", w = 45, h = 45},
            {name = "Titik Lokasi", type = "Marker", shape = "Square", color = "Merah", w = 24, h = 24},
            {name = "Area Khusus", type = "Area", shape = "Rectangle", color = "Biru", w = 100, h = 100}
        }
    }
}

local Data = {
    version = 2,
    schema = "CLARITY_MAPS_OBJECTS",
    title = "COR World Map",
    mapId = "COR-" .. tostring(os.time()),
    settings = {
        length = 1000,
        width = 1000,
        height = 100,
        scale = 1,
        transparency = 0,
        area = 1200,
        movement = "Buttons",
        grid = true,
        snap = false,
        snapSize = 10,
        zoom = 1
    },
    objects = {},
    slots = {},
    nextObjectId = 1,
    selectedSlot = "Main"
}

local function NormalizeObject(obj, index)
    obj.id = obj.id or ("OBJ-" .. string.format("%06d", index))
    obj.name = obj.name or obj.address and obj.address.name or "Objek"
    obj.type = obj.type or "Shape"
    obj.shape = obj.shape or "Rectangle"
    obj.position = obj.position or {x = 0, y = 0, z = 0}
    obj.size = obj.size or {length = 60, width = 40, height = 10}
    obj.rotation = obj.rotation or {x = 0, y = 0, z = 0}
    obj.appearance = obj.appearance or {color = "Putih", transparency = 0}
    obj.address = obj.address or {category = obj.type, name = obj.name}
    obj.metadata = obj.metadata or {}
    obj.position.x = tonumber(obj.position.x) or 0
    obj.position.y = tonumber(obj.position.y) or 0
    obj.position.z = tonumber(obj.position.z) or 0
    obj.size.length = tonumber(obj.size.length) or 60
    obj.size.width = tonumber(obj.size.width) or 40
    obj.size.height = tonumber(obj.size.height) or 10
    obj.rotation.z = tonumber(obj.rotation.z) or 0
    return obj
end

local function NormalizeData(input)
    if type(input) ~= "table" then return end
    if type(input.objects) ~= "table" then input.objects = {} end
    input.settings = input.settings or {}
    input.slots = input.slots or {}
    input.nextObjectId = input.nextObjectId or input.nextId or (#input.objects + 1)
    input.mapId = input.mapId or ("COR-" .. tostring(os.time()))
    input.title = input.title or "COR World Map"
    for i, obj in ipairs(input.objects) do
        NormalizeObject(obj, i)
    end
    for k, v in pairs(Data.settings) do
        if input.settings[k] == nil then
            input.settings[k] = v
        end
    end
    return input
end

local function SaveFile()
    if not writefile then return false end
    local ok = pcall(function()
        if makefolder then
            if not isfolder or not isfolder("CanvasMaps") then
                makefolder("CanvasMaps")
            end
            if not isfolder or not isfolder("CanvasMaps/Slots") then
                makefolder("CanvasMaps/Slots")
            end
        end
        writefile("CanvasMaps/COR_Map.json", HttpService:JSONEncode(Data))
    end)
    return ok
end

local function LoadFile()
    if not readfile or not isfile then return end
    local ok, result = pcall(function()
        if isfile("CanvasMaps/COR_Map.json") then
            return HttpService:JSONDecode(readfile("CanvasMaps/COR_Map.json"))
        end
    end)
    if ok and type(result) == "table" then
        Data = NormalizeData(result) or Data
    end
end

LoadFile()

local Selected = {}
local Frames = {}
local CurrentTool = "Select"
local CurrentCatalogItem
local CurrentPage = "Canvas"
local ObjectCounter = 0
local Dirty = false
local MainVisible = false
local Zoom = tonumber(Data.settings.zoom) or 1
local CanvasSize = tonumber(Data.settings.area) or 1200
local GridEnabled = Data.settings.grid ~= false
local SnapEnabled = Data.settings.snap == true
local DraggingObject = nil
local DragStart = nil
local DragOrigin = nil
local MainDragging = false
local MainDragStart
local MainOrigin
local AnalogVector = Vector2.zero

local Screen = New("ScreenGui", {
    Name = GUI_NAME,
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, GuiParent)

local Bubble = MakeButton(Screen, "CM", UDim2.fromOffset(48, 48), UDim2.new(0, 18, 0.5, -24), nil, C.accent)
Bubble.TextSize = 15
Round(Bubble, 24)
Border(Bubble, Color3.fromRGB(110, 170, 255), 1)

local Main = New("Frame", {
    Size = UDim2.fromOffset(900, 590),
    Position = UDim2.new(0.5, -450, 0.5, -295),
    BackgroundColor3 = C.bg,
    BorderSizePixel = 0,
    Visible = false,
    ClipsDescendants = true
}, Screen)
Round(Main, 12)
Border(Main, C.line, 1)

local Header = New("Frame", {
    Size = UDim2.new(1, 0, 0, 44),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0
}, Main)
Round(Header, 12)

MakeLabel(Header, "CANVAS MAPS", UDim2.new(1, -150, 1, 0), UDim2.fromOffset(15, 0), nil, C.text, 14)
MakeLabel(Header, "COR WORLD EDITOR", UDim2.fromOffset(180, 24), UDim2.new(1, -280, 0, 10), nil, C.muted, 9)

local Minimize = MakeButton(Header, "−", UDim2.fromOffset(34, 30), UDim2.new(1, -78, 0, 7), nil)
local Close = MakeButton(Header, "×", UDim2.fromOffset(34, 30), UDim2.new(1, -39, 0, 7), nil, C.red)

local Nav = MakeScroll(Main, UDim2.new(1, -16, 0, 40), UDim2.fromOffset(8, 49), Enum.ScrollingDirection.X)
local NavLayout = New("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder
}, Nav)

local Content = New("Frame", {
    Size = UDim2.new(1, -16, 1, -100),
    Position = UDim2.fromOffset(8, 94),
    BackgroundTransparency = 1
}, Main)

local Pages = {}
local NavButtons = {}

local function CreatePage(name)
    local p = New("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false
    }, Content)
    Pages[name] = p
    return p
end

local CanvasPage = CreatePage("Canvas")
local SettingPage = CreatePage("Setting")
local PreviewPage = CreatePage("Preview")
local SlotPage = CreatePage("Slot")

local function ShowPage(name)
    CurrentPage = name
    for n, p in pairs(Pages) do
        p.Visible = n == name
    end
    for n, b in pairs(NavButtons) do
        b.BackgroundColor3 = n == name and C.accent or C.panel2
    end
    if name == "Preview" then
        task.defer(function()
            if _G.CanvasMapsRenderPreview then
                _G.CanvasMapsRenderPreview()
            end
        end)
    elseif name == "Slot" then
        if _G.CanvasMapsRefreshSlots then
            _G.CanvasMapsRefreshSlots()
        end
    end
end

for _, name in ipairs({"Canvas", "Setting", "Preview", "Slot"}) do
    local b = MakeButton(Nav, name, UDim2.fromOffset(115, 31), UDim2.fromOffset(0, 4), function()
        ShowPage(name)
    end)
    NavButtons[name] = b
end

local ToolPanel = MakePanel(CanvasPage, UDim2.new(0, 145, 1, 0), UDim2.fromOffset(0, 0))
local ToolScroll = MakeScroll(ToolPanel, UDim2.new(1, -8, 1, -8), UDim2.fromOffset(4, 4))
local ToolLayout = New("UIListLayout", {
    Padding = UDim.new(0, 5),
    SortOrder = Enum.SortOrder.LayoutOrder
}, ToolScroll)

local Workspace = MakePanel(CanvasPage, UDim2.new(1, -153, 1, 0), UDim2.fromOffset(153, 0))
local CanvasScroll = MakeScroll(Workspace, UDim2.new(1, -12, 1, -12), UDim2.fromOffset(6, 6))
CanvasScroll.BackgroundColor3 = C.map
CanvasScroll.BackgroundTransparency = 0
CanvasScroll.ClipsDescendants = true

local MapSurface = New("Frame", {
    Size = UDim2.fromOffset(CanvasSize, CanvasSize),
    BackgroundColor3 = C.map,
    BorderSizePixel = 0
}, CanvasScroll)

local GridLines = New("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ZIndex = 1
}, MapSurface)

local function DrawGrid()
    GridLines:ClearAllChildren()
    GridLines.Visible = GridEnabled
    if not GridEnabled then return end
    local step = 50
    for x = 0, CanvasSize, step do
        New("Frame", {
            Size = UDim2.new(0, 1, 1, 0),
            Position = UDim2.fromOffset(x, 0),
            BackgroundColor3 = C.grid,
            BackgroundTransparency = 0.55,
            BorderSizePixel = 0
        }, GridLines)
    end
    for y = 0, CanvasSize, step do
        New("Frame", {
            Size = UDim2.new(1, 0, 0, 1),
            Position = UDim2.fromOffset(0, y),
            BackgroundColor3 = C.grid,
            BackgroundTransparency = 0.55,
            BorderSizePixel = 0
        }, GridLines)
    end
end

local ObjectListPanel = MakePanel(CanvasPage, UDim2.fromOffset(235, 330), UDim2.new(1, -241, 0, 8))
ObjectListPanel.Visible = false
ObjectListPanel.ZIndex = 10
MakeLabel(ObjectListPanel, "DAFTAR OBJEK", UDim2.new(1, -45, 0, 34), UDim2.fromOffset(10, 0), nil, C.text, 12)
MakeButton(ObjectListPanel, "×", UDim2.fromOffset(28, 26), UDim2.new(1, -34, 0, 4), function()
    ObjectListPanel.Visible = false
end, C.red)

local ObjectSearch = MakeBox(ObjectListPanel, "Cari objek...", "", UDim2.fromOffset(8, 38), UDim2.new(1, -16, 0, 30))
local ObjectScroll = MakeScroll(ObjectListPanel, UDim2.new(1, -12, 1, -122), UDim2.fromOffset(6, 74))
local ObjectListLayout = New("UIListLayout", {
    Padding = UDim.new(0, 4),
    SortOrder = Enum.SortOrder.LayoutOrder
}, ObjectScroll)

local SelectionCount = MakeLabel(ObjectListPanel, "0 objek dipilih", UDim2.new(1, -16, 0, 20), UDim2.new(0, 8, 1, -43), nil, C.muted, 10)
local DataButton = MakeButton(ObjectListPanel, "DATA OBJEK TERPILIH", UDim2.new(1, -16, 0, 30), UDim2.new(0, 8, 1, -34), nil, C.accent)
DataButton.Visible = false

local DataPanel = MakePanel(CanvasPage, UDim2.fromOffset(260, 465), UDim2.new(1, -266, 0, 8))
DataPanel.Visible = false
DataPanel.ZIndex = 15
MakeLabel(DataPanel, "EDITOR DATA OBJEK", UDim2.new(1, -40, 0, 34), UDim2.fromOffset(10, 0), nil, C.text, 12)
MakeButton(DataPanel, "×", UDim2.fromOffset(28, 26), UDim2.new(1, -34, 0, 4), function()
    DataPanel.Visible = false
end, C.red)

local DataScroll = MakeScroll(DataPanel, UDim2.new(1, -10, 1, -82), UDim2.fromOffset(5, 38))
local DataFields = {}
local DataFieldOrder = {
    {"Nama", "name"},
    {"Kategori", "type"},
    {"Alamat", "address"},
    {"Panjang", "length"},
    {"Lebar", "width"},
    {"Tinggi", "height"},
    {"Warna", "color"},
    {"Transparansi", "transparency"},
    {"Rotasi", "rotation"}
}

local dataY = 0
for _, item in ipairs(DataFieldOrder) do
    MakeLabel(DataScroll, item[1], UDim2.new(1, -12, 0, 17), UDim2.fromOffset(6, dataY), nil, C.muted, 10)
    DataFields[item[2]] = MakeBox(DataScroll, item[1], "", UDim2.fromOffset(6, dataY + 18), UDim2.new(1, -12, 0, 29))
    dataY += 51
end
DataScroll.CanvasSize = UDim2.fromOffset(0, dataY + 4)

local ApplyData = MakeButton(DataPanel, "TERAPKAN PERUBAHAN", UDim2.new(1, -16, 0, 32), UDim2.new(0, 8, 1, -38), nil, C.green)

local CatalogPanel = MakePanel(CanvasPage, UDim2.fromOffset(245, 430), UDim2.fromOffset(150, 8))
CatalogPanel.Visible = false
CatalogPanel.ZIndex = 12
MakeLabel(CatalogPanel, "KATALOG OBJEK", UDim2.new(1, -40, 0, 34), UDim2.fromOffset(10, 0), nil, C.text, 12)
MakeButton(CatalogPanel, "×", UDim2.fromOffset(28, 26), UDim2.new(1, -34, 0, 4), function()
    CatalogPanel.Visible = false
end, C.red)

local CatalogSearch = MakeBox(CatalogPanel, "Cari jenis objek...", "", UDim2.fromOffset(8, 38), UDim2.new(1, -16, 0, 30))
local CatalogScroll = MakeScroll(CatalogPanel, UDim2.new(1, -10, 1, -78), UDim2.fromOffset(5, 74))

local function FindObject(id)
    for _, obj in ipairs(Data.objects) do
        if obj.id == id then return obj end
    end
end

local function SelectedCount()
    local count = 0
    for id in pairs(Selected) do
        if FindObject(id) then count += 1 end
    end
    return count
end

local function SelectedArray()
    local result = {}
    for id in pairs(Selected) do
        local obj = FindObject(id)
        if obj then table.insert(result, obj) end
    end
    return result
end

local function GetColor(name)
    return Palette[name] or Palette.Putih
end

local function Snap(value)
    if not SnapEnabled then return value end
    local step = tonumber(Data.settings.snapSize) or 10
    return math.floor(value / step + 0.5) * step
end

local function MarkDirty()
    Dirty = true
end

local function UpdateSelectionVisuals()
    local count = SelectedCount()
    SelectionCount.Text = tostring(count) .. " objek dipilih"
    DataButton.Visible = count > 0
    for id, frame in pairs(Frames) do
        if Selected[id] then
            frame.BorderSizePixel = 3
            frame.BorderColor3 = C.accent
        else
            frame.BorderSizePixel = 1
            frame.BorderColor3 = Color3.fromRGB(25, 25, 25)
        end
    end
end

local function SelectObject(id, additive)
    if not additive then
        Selected = {}
    end
    if additive and Selected[id] then
        Selected[id] = nil
    else
        Selected[id] = true
    end
    UpdateSelectionVisuals()
    if _G.CanvasMapsRefreshObjectList then
        _G.CanvasMapsRefreshObjectList()
    end
end

local function CreateObjectFrame(obj, parent, scale)
    scale = scale or 1
    local frame = New("TextButton", {
        Name = obj.id,
        Size = UDim2.fromOffset(obj.size.length * scale, obj.size.width * scale),
        Position = UDim2.fromOffset(obj.position.x * scale, obj.position.y * scale),
        BackgroundColor3 = GetColor(obj.appearance.color),
        BackgroundTransparency = tonumber(obj.appearance.transparency) or 0,
        BorderSizePixel = 1,
        BorderColor3 = Color3.fromRGB(25, 25, 25),
        Text = obj.name or obj.address.name or obj.type,
        TextColor3 = Color3.fromRGB(20, 20, 20),
        TextSize = math.clamp(10 * scale, 7, 13),
        Font = Enum.Font.GothamMedium,
        TextWrapped = true,
        Rotation = obj.rotation.z or 0,
        ZIndex = 3,
        AutoButtonColor = false
    }, parent)
    Round(frame, 2)
    return frame
end

local function RenderObject(obj)
    if Frames[obj.id] then
        Frames[obj.id]:Destroy()
        Frames[obj.id] = nil
    end
    local frame = CreateObjectFrame(obj, MapSurface, Zoom)
    Frames[obj.id] = frame

    frame.MouseButton1Click:Connect(function()
        local additive = UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)
        SelectObject(obj.id, additive)
    end)

    frame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            DraggingObject = obj.id
            DragStart = input.Position
            DragOrigin = Vector2.new(obj.position.x, obj.position.y)
            local additive = UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)
            if not Selected[obj.id] then
                SelectObject(obj.id, additive)
            end
        end
    end)

    UpdateSelectionVisuals()
end

local function RenderAll()
    for _, frame in pairs(Frames) do
        frame:Destroy()
    end
    Frames = {}
    for _, obj in ipairs(Data.objects) do
        NormalizeObject(obj, 1)
        RenderObject(obj)
    end
    DrawGrid()
    MarkDirty()
end

local function RefreshObjectList()
    for _, child in ipairs(ObjectScroll:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    local query = string.lower(ObjectSearch.Text or "")
    local order = 0
    for _, obj in ipairs(Data.objects) do
        local text = string.lower((obj.name or "") .. " " .. (obj.id or "") .. " " .. (obj.type or "") .. " " .. (obj.address.name or ""))
        if query == "" or string.find(text, query, 1, true) then
            order += 1
            local title = obj.name or obj.address.name or obj.type
            local b = MakeButton(ObjectScroll, obj.id .. "  |  " .. title, UDim2.new(1, -5, 0, 30), UDim2.fromOffset(0, 0), function()
                SelectObject(obj.id, true)
            end, Selected[obj.id] and C.accent or C.panel2)
            b.LayoutOrder = order
        end
    end
    ObjectScroll.CanvasSize = UDim2.fromOffset(0, order * 34)
    UpdateSelectionVisuals()
end

_G.CanvasMapsRefreshObjectList = RefreshObjectList
ObjectSearch:GetPropertyChangedSignal("Text"):Connect(RefreshObjectList)

local function CreateNewObject(item)
    local id = "OBJ-" .. string.format("%06d", Data.nextObjectId)
    Data.nextObjectId += 1
    local center = CanvasScroll.CanvasPosition
    local x = Snap(math.max(0, center.X / Zoom + 80))
    local y = Snap(math.max(0, center.Y / Zoom + 80))
    local obj = {
        id = id,
        name = item.name,
        type = item.type,
        shape = item.shape,
        address = {
            category = item.type,
            name = item.name
        },
        position = {x = x, y = y, z = 0},
        size = {
            length = item.w or 60,
            width = item.h or 40,
            height = 10
        },
        rotation = {x = 0, y = 0, z = 0},
        appearance = {
            color = item.color or "Putih",
            transparency = 0
        },
        metadata = {
            source = "CanvasMaps",
            createdAt = os.time()
        }
    }
    table.insert(Data.objects, obj)
    Selected = {[id] = true}
    RenderObject(obj)
    RefreshObjectList()
    MarkDirty()
end

local function RefreshCatalog()
    for _, child in ipairs(CatalogScroll:GetChildren()) do
        if child:IsA("TextButton") or child:IsA("TextLabel") or child:IsA("Frame") then
            child:Destroy()
        end
    end
    local query = string.lower(CatalogSearch.Text or "")
    local y = 0
    for _, group in ipairs(Catalog) do
        local matching = {}
        for _, item in ipairs(group.items) do
            if query == "" or string.find(string.lower(item.name), query, 1, true) or string.find(string.lower(group.category), query, 1, true) then
                table.insert(matching, item)
            end
        end
        if #matching > 0 then
            MakeLabel(CatalogScroll, group.category, UDim2.new(1, -10, 0, 22), UDim2.fromOffset(5, y), nil, C.accent, 11)
            y += 25
            for _, item in ipairs(matching) do
                local b = MakeButton(CatalogScroll, item.name, UDim2.new(1, -10, 0, 31), UDim2.fromOffset(5, y), function()
                    CreateNewObject(item)
                    CatalogPanel.Visible = false
                end)
                b.TextXAlignment = Enum.TextXAlignment.Left
                b.Text = "   " .. item.name
                y += 35
            end
            y += 5
        end
    end
    CatalogScroll.CanvasSize = UDim2.fromOffset(0, y + 10)
end

CatalogSearch:GetPropertyChangedSignal("Text"):Connect(RefreshCatalog)
RefreshCatalog()

local function ToolButton(name, callback, color)
    local b = MakeButton(ToolScroll, name, UDim2.new(1, -4, 0, 34), UDim2.fromOffset(0, 0), callback, color)
    b.LayoutOrder = #ToolScroll:GetChildren()
    return b
end

ToolButton("Objek", function()
    CatalogPanel.Visible = not CatalogPanel.Visible
    ObjectListPanel.Visible = false
    DataPanel.Visible = false
    RefreshCatalog()
end, C.accent)

ToolButton("Pilih / Geser", function()
    CurrentTool = "Select"
end)

ToolButton("Hapus Objek", function()
    local remaining = {}
    for _, obj in ipairs(Data.objects) do
        if not Selected[obj.id] then
            table.insert(remaining, obj)
        else
            if Frames[obj.id] then
                Frames[obj.id]:Destroy()
                Frames[obj.id] = nil
            end
        end
    end
    Data.objects = remaining
    Selected = {}
    RefreshObjectList()
    UpdateSelectionVisuals()
    MarkDirty()
end, C.red)

ToolButton("Reset Canvas", function()
    Data.objects = {}
    Selected = {}
    RenderAll()
    RefreshObjectList()
end, C.red)

ToolButton("List Objek", function()
    ObjectListPanel.Visible = not ObjectListPanel.Visible
    CatalogPanel.Visible = false
    DataPanel.Visible = false
    RefreshObjectList()
end)

ToolButton("Data Objek", function()
    if SelectedCount() > 0 then
        DataPanel.Visible = not DataPanel.Visible
        CatalogPanel.Visible = false
        ObjectListPanel.Visible = true
        RefreshObjectList()
    end
end, C.accent)

ToolButton("Rotasi +15°", function()
    for _, obj in ipairs(SelectedArray()) do
        obj.rotation.z = ((obj.rotation.z or 0) + 15) % 360
        RenderObject(obj)
    end
    MarkDirty()
end)

ToolButton("Rotasi -15°", function()
    for _, obj in ipairs(SelectedArray()) do
        obj.rotation.z = ((obj.rotation.z or 0) - 15) % 360
        RenderObject(obj)
    end
    MarkDirty()
end)

ToolButton("Duplikat", function()
    local originals = SelectedArray()
    Selected = {}
    for _, original in ipairs(originals) do
        local copy = Copy(original)
        copy.id = "OBJ-" .. string.format("%06d", Data.nextObjectId)
        Data.nextObjectId += 1
        copy.position.x += 25
        copy.position.y += 25
        copy.metadata = copy.metadata or {}
        copy.metadata.createdAt = os.time()
        table.insert(Data.objects, copy)
        Selected[copy.id] = true
        RenderObject(copy)
    end
    RefreshObjectList()
    MarkDirty()
end)

ToolButton("Naik Layer", function()
    for _, obj in ipairs(SelectedArray()) do
        obj.metadata.layer = (tonumber(obj.metadata.layer) or 0) + 1
    end
    MarkDirty()
end)

ToolButton("Turun Layer", function()
    for _, obj in ipairs(SelectedArray()) do
        obj.metadata.layer = (tonumber(obj.metadata.layer) or 0) - 1
    end
    MarkDirty()
end)

ToolButton("Save", function()
    SaveFile()
    Dirty = false
end, C.green)

ToolButton("Save Slot", function()
    local index = 1
    while Data.slots["Slot " .. index] do
        index += 1
    end
    Data.slots["Slot " .. index] = {
        title = Data.title,
        mapId = Data.mapId,
        settings = Copy(Data.settings),
        objects = Copy(Data.objects),
        nextObjectId = Data.nextObjectId,
        savedAt = os.time()
    }
    SaveFile()
    if _G.CanvasMapsRefreshSlots then
        _G.CanvasMapsRefreshSlots()
    end
end, C.green)

ToolButton("Zoom +", function()
    Zoom = math.clamp(Zoom + 0.1, 0.3, 3)
    Data.settings.zoom = Zoom
    MapSurface.Size = UDim2.fromOffset(CanvasSize * Zoom, CanvasSize * Zoom)
    for _, obj in ipairs(Data.objects) do RenderObject(obj) end
end)

ToolButton("Zoom -", function()
    Zoom = math.clamp(Zoom - 0.1, 0.3, 3)
    Data.settings.zoom = Zoom
    MapSurface.Size = UDim2.fromOffset(CanvasSize * Zoom, CanvasSize * Zoom)
    for _, obj in ipairs(Data.objects) do RenderObject(obj) end
end)

ToolButton("Grid On / Off", function()
    GridEnabled = not GridEnabled
    Data.settings.grid = GridEnabled
    DrawGrid()
end)

ToolButton("Snap On / Off", function()
    SnapEnabled = not SnapEnabled
    Data.settings.snap = SnapEnabled
end)

local MovePanel = MakePanel(CanvasPage, UDim2.fromOffset(142, 112), UDim2.new(0, 5, 1, -117))
MovePanel.ZIndex = 6
MakeLabel(MovePanel, "PERGERAKAN", UDim2.new(1, -10, 0, 20), UDim2.fromOffset(6, 2), nil, C.muted, 9)

local function MoveSelected(dx, dy)
    for _, obj in ipairs(SelectedArray()) do
        obj.position.x = math.max(0, obj.position.x + dx)
        obj.position.y = math.max(0, obj.position.y + dy)
        RenderObject(obj)
    end
    MarkDirty()
end

MakeButton(MovePanel, "▲", UDim2.fromOffset(38, 27), UDim2.fromOffset(52, 25), function()
    MoveSelected(0, -10)
end)
MakeButton(MovePanel, "▼", UDim2.fromOffset(38, 27), UDim2.fromOffset(52, 81), function()
    MoveSelected(0, 10)
end)
MakeButton(MovePanel, "◀", UDim2.fromOffset(38, 27), UDim2.fromOffset(10, 53), function()
    MoveSelected(-10, 0)
end)
MakeButton(MovePanel, "▶", UDim2.fromOffset(38, 27), UDim2.fromOffset(94, 53), function()
    MoveSelected(10, 0)
end)

local AnalogPanel = MakePanel(CanvasPage, UDim2.fromOffset(142, 150), UDim2.new(0, 5, 1, -267))
AnalogPanel.Visible = false
AnalogPanel.ZIndex = 7
MakeLabel(AnalogPanel, "ANALOG CONTROL", UDim2.new(1, -10, 0, 22), UDim2.fromOffset(6, 2), nil, C.muted, 9)

local AnalogBase = New("Frame", {
    Size = UDim2.fromOffset(100, 100),
    Position = UDim2.fromOffset(21, 34),
    BackgroundColor3 = C.panel3,
    BorderSizePixel = 0,
    Active = true
}, AnalogPanel)
Round(AnalogBase, 50)
Border(AnalogBase)

local AnalogKnob = New("Frame", {
    Size = UDim2.fromOffset(38, 38),
    Position = UDim2.fromOffset(31, 31),
    BackgroundColor3 = C.accent,
    BorderSizePixel = 0,
    Active = true
}, AnalogBase)
Round(AnalogKnob, 50)

local AnalogDragging = false
local function SetAnalog(input)
    local center = Vector2.new(50, 50)
    local localPos = Vector2.new(input.Position.X - AnalogBase.AbsolutePosition.X, input.Position.Y - AnalogBase.AbsolutePosition.Y)
    local delta = localPos - center
    if delta.Magnitude > 30 then
        delta = delta.Unit * 30
    end
    AnalogVector = Vector2.new(delta.X / 30, delta.Y / 30)
    AnalogKnob.Position = UDim2.fromOffset(31 + delta.X, 31 + delta.Y)
end

AnalogBase.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        AnalogDragging = true
        SetAnalog(input)
    end
end)

UIS.InputChanged:Connect(function(input)
    if AnalogDragging and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
        SetAnalog(input)
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        AnalogDragging = false
        AnalogVector = Vector2.zero
        AnalogKnob.Position = UDim2.fromOffset(31, 31)
    end
end)

DataButton.MouseButton1Click:Connect(function()
    local list = SelectedArray()
    if #list == 0 then return end
    local first = list[1]
    DataFields.name.Text = first.name or ""
    DataFields.type.Text = first.type or ""
    DataFields.address.Text = first.address.name or ""
    DataFields.length.Text = tostring(first.size.length)
    DataFields.width.Text = tostring(first.size.width)
    DataFields.height.Text = tostring(first.size.height)
    DataFields.color.Text = first.appearance.color or "Putih"
    DataFields.transparency.Text = tostring(first.appearance.transparency or 0)
    DataFields.rotation.Text = tostring(first.rotation.z or 0)
    DataPanel.Visible = true
end)

ApplyData.MouseButton1Click:Connect(function()
    local targets = SelectedArray()
    if #targets == 0 then return end
    local name = DataFields.name.Text
    local typ = DataFields.type.Text
    local address = DataFields.address.Text
    local length = tonumber(DataFields.length.Text)
    local width = tonumber(DataFields.width.Text)
    local height = tonumber(DataFields.height.Text)
    local color = DataFields.color.Text
    local transparency = tonumber(DataFields.transparency.Text)
    local rotation = tonumber(DataFields.rotation.Text)

    for _, obj in ipairs(targets) do
        if name ~= "" then obj.name = name end
        if typ ~= "" then obj.type = typ end
        if address ~= "" then
            obj.address.name = address
            obj.name = name ~= "" and name or address
        end
        if length then obj.size.length = math.clamp(length, 1, 4000) end
        if width then obj.size.width = math.clamp(width, 1, 4000) end
        if height then obj.size.height = math.clamp(height, 0, 1000) end
        if Palette[color] then obj.appearance.color = color end
        if transparency then obj.appearance.transparency = math.clamp(transparency, 0, 1) end
        if rotation then obj.rotation.z = rotation % 360 end
        obj.address.category = obj.type
        RenderObject(obj)
    end
    RefreshObjectList()
    MarkDirty()
end)

local function SettingRow(parent, title, key, y)
    MakeLabel(parent, title, UDim2.fromOffset(180, 30), UDim2.fromOffset(12, y), nil, C.text, 11)
    local box = MakeBox(parent, title, Data.settings[key], UDim2.fromOffset(195, y), UDim2.fromOffset(180, 30))
    box.FocusLost:Connect(function()
        local value = tonumber(box.Text)
        if value then
            Data.settings[key] = value
            MarkDirty()
        else
            box.Text = tostring(Data.settings[key])
        end
    end)
    return box
end

MakeLabel(SettingPage, "PENGATURAN PETA", UDim2.new(1, 0, 0, 32), UDim2.fromOffset(10, 2), nil, C.text, 14)
SettingRow(SettingPage, "Panjang peta", "length", 43)
SettingRow(SettingPage, "Lebar peta", "width", 81)
SettingRow(SettingPage, "Tinggi peta", "height", 119)
SettingRow(SettingPage, "Skala peta", "scale", 157)
SettingRow(SettingPage, "Transparansi", "transparency", 195)
SettingRow(SettingPage, "Luas kanvas", "area", 233)
SettingRow(SettingPage, "Ukuran Snap", "snapSize", 271)

MakeLabel(SettingPage, "Mode Pergerakan", UDim2.fromOffset(180, 30), UDim2.fromOffset(12, 316), nil, C.text, 11)
local MovementButton
MovementButton = MakeButton(SettingPage, Data.settings.movement, UDim2.fromOffset(180, 32), UDim2.fromOffset(195, 315), function()
    Data.settings.movement = Data.settings.movement == "Buttons" and "Analog" or "Buttons"
    MovementButton.Text = Data.settings.movement
    MovePanel.Visible = Data.settings.movement == "Buttons"
    AnalogPanel.Visible = Data.settings.movement == "Analog"
    MarkDirty()
end, C.accent)

local ApplySettings = MakeButton(SettingPage, "TERAPKAN SETTING", UDim2.fromOffset(180, 34), UDim2.fromOffset(12, 365), function()
    CanvasSize = math.clamp(tonumber(Data.settings.area) or 1200, 300, 4000)
    MapSurface.Size = UDim2.fromOffset(CanvasSize * Zoom, CanvasSize * Zoom)
    CanvasScroll.CanvasSize = UDim2.fromOffset(CanvasSize * Zoom, CanvasSize * Zoom)
    DrawGrid()
    MarkDirty()
end, C.green)

local GridButton = MakeButton(SettingPage, "Grid: ON", UDim2.fromOffset(120, 32), UDim2.fromOffset(205, 365), function()
    GridEnabled = not GridEnabled
    Data.settings.grid = GridEnabled
    GridButton.Text = GridEnabled and "Grid: ON" or "Grid: OFF"
    DrawGrid()
    MarkDirty()
end)

local SnapButton = MakeButton(SettingPage, "Snap: OFF", UDim2.fromOffset(120, 32), UDim2.fromOffset(335, 365), function()
    SnapEnabled = not SnapEnabled
    Data.settings.snap = SnapEnabled
    SnapButton.Text = SnapEnabled and "Snap: ON" or "Snap: OFF"
    MarkDirty()
end)

local function CreatePreview()
    local previewPanel = MakePanel(PreviewPage, UDim2.new(1, -16, 1, -50), UDim2.fromOffset(8, 42))
    local previewScroll = MakeScroll(previewPanel, UDim2.new(1, -12, 1, -12), UDim2.fromOffset(6, 6))
    previewScroll.BackgroundColor3 = C.map
    previewScroll.BackgroundTransparency = 0
    local surface = New("Frame", {
        Size = UDim2.fromOffset(CanvasSize, CanvasSize),
        BackgroundColor3 = C.map,
        BorderSizePixel = 0
    }, previewScroll)
    local function Refresh()
        surface.Size = UDim2.fromOffset(CanvasSize * Zoom, CanvasSize * Zoom)
        previewScroll.CanvasSize = UDim2.fromOffset(CanvasSize * Zoom, CanvasSize * Zoom)
        surface:ClearAllChildren()
        for _, obj in ipairs(Data.objects) do
            local frame = CreateObjectFrame(obj, surface, Zoom)
            frame.Active = false
            frame.Selectable = false
        end
    end
    return Refresh
end

MakeLabel(PreviewPage, "PREVIEW PETA", UDim2.new(1, -160, 0, 30), UDim2.fromOffset(8, 4), nil, C.text, 14)
local RefreshPreview = CreatePreview()
_G.CanvasMapsRenderPreview = RefreshPreview

MakeButton(PreviewPage, "PERBARUI", UDim2.fromOffset(130, 30), UDim2.new(1, -138, 0, 4), RefreshPreview, C.accent)

MakeLabel(SlotPage, "SLOT PENYIMPANAN", UDim2.new(1, -10, 0, 30), UDim2.fromOffset(8, 2), nil, C.text, 14)
local SlotScroll = MakeScroll(SlotPage, UDim2.new(1, -16, 1, -105), UDim2.fromOffset(8, 42))
local SlotLayout = New("UIListLayout", {
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder
}, SlotScroll)

local SlotNameBox = MakeBox(SlotPage, "Nama slot baru", "", UDim2.fromOffset(8, 0), UDim2.fromOffset(210, 32))
local SlotStatus = MakeLabel(SlotPage, "Penyimpanan lokal", UDim2.fromOffset(200, 28), UDim2.new(1, -208, 1, -34), nil, C.muted, 10)

local function SaveSlot(name)
    name = SafeName(name, "Slot " .. tostring(os.time()))
    Data.slots[name] = {
        title = Data.title,
        mapId = Data.mapId,
        settings = Copy(Data.settings),
        objects = Copy(Data.objects),
        nextObjectId = Data.nextObjectId,
        savedAt = os.time()
    }
    Data.selectedSlot = name
    SaveFile()
    return name
end

local function LoadSlot(name)
    local slot = Data.slots[name]
    if type(slot) ~= "table" then return false end
    Data.title = slot.title or Data.title
    Data.mapId = slot.mapId or Data.mapId
    Data.settings = slot.settings or Data.settings
    Data.objects = slot.objects or {}
    Data.nextObjectId = slot.nextObjectId or (#Data.objects + 1)
    Data.selectedSlot = name
    Data.settings = Data.settings or {}
    NormalizeData(Data)
    Selected = {}
    Zoom = tonumber(Data.settings.zoom) or 1
    CanvasSize = tonumber(Data.settings.area) or 1200
    MapSurface.Size = UDim2.fromOffset(CanvasSize * Zoom, CanvasSize * Zoom)
    CanvasScroll.CanvasSize = UDim2.fromOffset(CanvasSize * Zoom, CanvasSize * Zoom)
    RenderAll()
    RefreshObjectList()
    RefreshPreview()
    SaveFile()
    return true
end

local function RefreshSlots()
    for _, child in ipairs(SlotScroll:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end
    local names = {}
    for name in pairs(Data.slots) do
        table.insert(names, name)
    end
    table.sort(names)
    local y = 0
    for _, name in ipairs(names) do
        local slot = Data.slots[name]
        local row = MakePanel(SlotScroll, UDim2.new(1, -8, 0, 58), UDim2.fromOffset(4, y))
        MakeLabel(row, name, UDim2.new(1, -230, 0, 24), UDim2.fromOffset(9, 3), nil, C.text, 11)
        MakeLabel(row, tostring(#(slot.objects or {})) .. " objek", UDim2.new(1, -230, 0, 20), UDim2.fromOffset(9, 29), nil, C.muted, 9)
        MakeButton(row, "MUAT", UDim2.fromOffset(55, 30), UDim2.new(1, -180, 0, 14), function()
            LoadSlot(name)
        end, C.accent)
        MakeButton(row, "TIMPA", UDim2.fromOffset(55, 30), UDim2.new(1, -120, 0, 14), function()
            SaveSlot(name)
            RefreshSlots()
        end, C.green)
        MakeButton(row, "HAPUS", UDim2.fromOffset(55, 30), UDim2.new(1, -60, 0, 14), function()
            Data.slots[name] = nil
            SaveFile()
            RefreshSlots()
        end, C.red)
        y += 64
    end
    SlotScroll.CanvasSize = UDim2.fromOffset(0, y)
    SlotStatus.Text = tostring(#names) .. " slot tersimpan"
end

_G.CanvasMapsRefreshSlots = RefreshSlots

MakeButton(SlotPage, "SIMPAN SLOT BARU", UDim2.fromOffset(150, 32), UDim2.fromOffset(225, 0), function()
    local name = SafeName(SlotNameBox.Text, "Slot " .. tostring(os.time()))
    if Data.slots[name] then
        name = name .. " " .. tostring(os.time())
    end
    SaveSlot(name)
    SlotNameBox.Text = ""
    RefreshSlots()
end, C.green)

MakeButton(SlotPage, "EXPORT JSON", UDim2.fromOffset(120, 32), UDim2.fromOffset(382, 0), function()
    local encoded = HttpService:JSONEncode(Data)
    if setclipboard then
        pcall(setclipboard, encoded)
        SlotStatus.Text = "JSON disalin ke clipboard"
    else
        SlotStatus.Text = "Clipboard tidak tersedia"
    end
end, C.accent)

MakeButton(SlotPage, "IMPORT JSON", UDim2.fromOffset(120, 32), UDim2.fromOffset(508, 0), function()
    if not getclipboard then
        SlotStatus.Text = "Clipboard tidak tersedia"
        return
    end
    local ok, imported = pcall(function()
        return HttpService:JSONDecode(getclipboard())
    end)
    if ok and type(imported) == "table" and type(imported.objects) == "table" then
        Data = NormalizeData(imported)
        Selected = {}
        CanvasSize = tonumber(Data.settings.area) or 1200
        Zoom = tonumber(Data.settings.zoom) or 1
        MapSurface.Size = UDim2.fromOffset(CanvasSize * Zoom, CanvasSize * Zoom)
        CanvasScroll.CanvasSize = UDim2.fromOffset(CanvasSize * Zoom, CanvasSize * Zoom)
        RenderAll()
        RefreshObjectList()
        RefreshSlots()
        RefreshPreview()
        SaveFile()
        SlotStatus.Text = "Import berhasil"
    else
        SlotStatus.Text = "JSON tidak valid"
    end
end, C.accent)

local function SaveExportFile()
    if not writefile then return end
    pcall(function()
        if makefolder and (not isfolder or not isfolder("CanvasMaps")) then
            makefolder("CanvasMaps")
        end
        writefile("CanvasMaps/ClarityMaps_Export.json", HttpService:JSONEncode({
            schema = "CLARITY_MAPS_OBJECTS",
            version = 1,
            mapId = Data.mapId,
            title = Data.title,
            settings = Data.settings,
            objects = Data.objects,
            exportedAt = os.time()
        }))
    end)
end

MakeButton(SlotPage, "EXPORT CLARITY MAPS", UDim2.fromOffset(170, 32), UDim2.fromOffset(634, 0), function()
    SaveExportFile()
    local payload = HttpService:JSONEncode({
        schema = "CLARITY_MAPS_OBJECTS",
        version = 1,
        mapId = Data.mapId,
        title = Data.title,
        settings = Data.settings,
        objects = Data.objects,
        exportedAt = os.time()
    })
    if setclipboard then
        pcall(setclipboard, payload)
    end
    SlotStatus.Text = "Data ekspor Clarity Maps dibuat"
end, C.green)

local function UpdateDrag(input)
    if not DraggingObject or not DragStart or not DragOrigin then return end
    local delta = input.Position - DragStart
    local dx = delta.X / Zoom
    local dy = delta.Y / Zoom
    local target = FindObject(DraggingObject)
    if not target then return end
    local newX = Snap(math.max(0, DragOrigin.X + dx))
    local newY = Snap(math.max(0, DragOrigin.Y + dy))
    local shiftX = newX - target.position.x
    local shiftY = newY - target.position.y
    if Selected[DraggingObject] then
        for _, obj in ipairs(SelectedArray()) do
            obj.position.x = math.max(0, obj.position.x + shiftX)
            obj.position.y = math.max(0, obj.position.y + shiftY)
            local frame = Frames[obj.id]
            if frame then
                frame.Position = UDim2.fromOffset(obj.position.x * Zoom, obj.position.y * Zoom)
            end
        end
    else
        target.position.x = newX
        target.position.y = newY
        local frame = Frames[target.id]
        if frame then
            frame.Position = UDim2.fromOffset(newX * Zoom, newY * Zoom)
        end
    end
    MarkDirty()
end

UIS.InputChanged:Connect(function(input)
    if DraggingObject and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        UpdateDrag(input)
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        if DraggingObject then
            DraggingObject = nil
            DragStart = nil
            DragOrigin = nil
            RefreshObjectList()
        end
    end
end)

Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        MainDragging = true
        MainDragStart = input.Position
        MainOrigin = Main.Position
    end
end)

UIS.InputChanged:Connect(function(input)
    if MainDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - MainDragStart
        Main.Position = UDim2.new(
            MainOrigin.X.Scale,
            MainOrigin.X.Offset + delta.X,
            MainOrigin.Y.Scale,
            MainOrigin.Y.Offset + delta.Y
        )
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        MainDragging = false
    end
end)

Bubble.MouseButton1Click:Connect(function()
    Main.Visible = not Main.Visible
    MainVisible = Main.Visible
    Bubble.Visible = not Main.Visible
end)

Minimize.MouseButton1Click:Connect(function()
    Main.Visible = false
    Bubble.Visible = true
    MainVisible = false
end)

Close.MouseButton1Click:Connect(function()
    Main.Visible = false
    Bubble.Visible = true
    MainVisible = false
end)

local function SyncMovementMode()
    local analog = Data.settings.movement == "Analog"
    MovePanel.Visible = not analog
    AnalogPanel.Visible = analog
end

local lastAnalogMove = 0
RunService.RenderStepped:Connect(function(dt)
    if not Main.Visible then return end
    if Data.settings.movement == "Analog" and AnalogVector.Magnitude > 0.1 then
        lastAnalogMove += dt
        if lastAnalogMove >= 0.05 then
            lastAnalogMove = 0
            MoveSelected(AnalogVector.X * 5, AnalogVector.Y * 5)
        end
    end
end)

task.spawn(function()
    while Screen.Parent do
        task.wait(5)
        if Dirty then
            SaveFile()
            Dirty = false
        end
    end
end)

local function UpdateCanvasFromSettings()
    CanvasSize = math.clamp(tonumber(Data.settings.area) or 1200, 300, 4000)
    Zoom = math.clamp(tonumber(Data.settings.zoom) or 1, 0.3, 3)
    MapSurface.Size = UDim2.fromOffset(CanvasSize * Zoom, CanvasSize * Zoom)
    CanvasScroll.CanvasSize = UDim2.fromOffset(CanvasSize * Zoom, CanvasSize * Zoom)
    DrawGrid()
end

UpdateCanvasFromSettings()
SyncMovementMode()
RenderAll()
RefreshObjectList()
RefreshSlots()
RefreshPreview()
ShowPage("Canvas")
