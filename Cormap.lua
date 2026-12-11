--[[
CANVAS MAPS v0.2
Manual world-map editor for COR.
Run as a client-side LocalScript in an environment where LocalPlayer is available.
This tool only draws a map overlay. It does not scan COR or change gameplay.

Tools: Select/Pan, Road, Path, Building, Area, Landmark, Eraser
Features: draggable floating bubble, layers, zoom, pan, JSON export/import.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
if not player then
    warn("[Canvas Maps] LocalPlayer unavailable. Run this as a client script.")
    return
end

local playerGui = player:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("CanvasMaps")
if old then old:Destroy() end

local C = {
    bg = Color3.fromRGB(9, 15, 22),
    panel = Color3.fromRGB(16, 25, 35),
    panel2 = Color3.fromRGB(23, 35, 48),
    line = Color3.fromRGB(43, 59, 74),
    text = Color3.fromRGB(231, 239, 246),
    muted = Color3.fromRGB(143, 161, 178),
    accent = Color3.fromRGB(94, 213, 190),
    road = Color3.fromRGB(224, 188, 119),
    path = Color3.fromRGB(119, 169, 235),
    building = Color3.fromRGB(115, 142, 163),
    area = Color3.fromRGB(63, 119, 104),
    landmark = Color3.fromRGB(245, 126, 126),
    white = Color3.fromRGB(245, 248, 250),
}

local gui = Instance.new("ScreenGui")
gui.Name = "CanvasMaps"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 900
gui.Parent = playerGui

local function make(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props or {}) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local function round(obj, radius)
    make("UICorner", {CornerRadius = UDim.new(0, radius or 8)}, obj)
end

local function outline(obj, color)
    make("UIStroke", {Color = color or C.line, Thickness = 1}, obj)
end

local function text(parent, value, size, color, font)
    return make("TextLabel", {
        BackgroundTransparency = 1,
        Text = value,
        TextColor3 = color or C.text,
        TextSize = size or 12,
        Font = font or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
    }, parent)
end

local function btn(parent, value, width, height)
    local b = make("TextButton", {
        Size = UDim2.fromOffset(width or 100, height or 32),
        BackgroundColor3 = C.panel2,
        Text = value,
        TextColor3 = C.text,
        TextSize = 11,
        Font = Enum.Font.GothamMedium,
        AutoButtonColor = true,
        BorderSizePixel = 0,
    }, parent)
    round(b, 7)
    outline(b)
    return b
end

local main = make("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(930, 570),
    Position = UDim2.new(0.5, -465, 0.5, -285),
    BackgroundColor3 = C.bg,
    BorderSizePixel = 0,
    ClipsDescendants = true,
}, gui)
round(main, 12)
outline(main, C.line)

local header = make("Frame", {
    Size = UDim2.new(1, 0, 0, 48),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
}, main)
text(header, "CANVAS MAPS", 14, C.accent, Enum.Font.GothamBold).Position = UDim2.fromOffset(16, 5)
text(header, "COR WORLD MAP EDITOR  /  v0.2", 9, C.muted).Position = UDim2.fromOffset(17, 25)

local minimize = btn(header, "—", 32, 30)
minimize.Position = UDim2.new(1, -78, 0, 9)
local close = btn(header, "×", 32, 30)
close.Position = UDim2.new(1, -40, 0, 9)
close.TextSize = 17

-- Drag window by header.
do
    local dragging, startInput, startPos
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            startInput = input.Position
            startPos = main.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - startInput
            main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

-- Floating bubble: remains visible while the editor is minimized and can be dragged.
local bubble = make("TextButton", {
    Name = "FloatingBubble",
    Size = UDim2.fromOffset(54, 54),
    Position = UDim2.new(0, 22, 0.55, -27),
    BackgroundColor3 = C.panel,
    BackgroundTransparency = 0.08,
    Text = "CM",
    TextColor3 = C.accent,
    TextSize = 15,
    Font = Enum.Font.GothamBold,
    BorderSizePixel = 0,
    Visible = false,
    AutoButtonColor = true,
    ZIndex = 100,
}, gui)
round(bubble, 27)
outline(bubble, C.accent)

local bubbleDragging = false
local bubbleMoved = false
local bubbleStartInput
local bubbleStartPos
bubble.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        bubbleDragging = true
        bubbleMoved = false
        bubbleStartInput = input.Position
        bubbleStartPos = bubble.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if bubbleDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - bubbleStartInput
        if delta.Magnitude > 5 then bubbleMoved = true end
        bubble.Position = UDim2.new(
            bubbleStartPos.X.Scale, bubbleStartPos.X.Offset + delta.X,
            bubbleStartPos.Y.Scale, bubbleStartPos.Y.Offset + delta.Y
        )
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        bubbleDragging = false
    end
end)

minimize.MouseButton1Click:Connect(function()
    main.Visible = false
    bubble.Visible = true
end)
bubble.Activated:Connect(function()
    if not bubbleMoved then
        main.Visible = true
        bubble.Visible = false
    end
end)
close.MouseButton1Click:Connect(function() gui:Destroy() end)

local left = make("Frame", {
    Position = UDim2.fromOffset(0, 48),
    Size = UDim2.new(0, 174, 1, -48),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
}, main)

local right = make("Frame", {
    Position = UDim2.new(1, -178, 0, 48),
    Size = UDim2.new(0, 178, 1, -48),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
}, main)

local view = make("Frame", {
    Position = UDim2.fromOffset(184, 58),
    Size = UDim2.new(1, -372, 1, -92),
    BackgroundColor3 = Color3.fromRGB(8, 14, 20),
    ClipsDescendants = true,
    BorderSizePixel = 0,
}, main)
round(view, 8)
outline(view)

local canvas = make("Frame", {
    Name = "MapCanvas",
    Size = UDim2.fromOffset(1400, 1000),
    Position = UDim2.new(0.5, -700, 0.5, -500),
    BackgroundColor3 = Color3.fromRGB(11, 19, 26),
    BorderSizePixel = 0,
}, view)

-- Subtle map grid.
for x = 0, 1400, 40 do
    make("Frame", {
        Position = UDim2.fromOffset(x, 0),
        Size = UDim2.new(0, 1, 1, 0),
        BackgroundColor3 = Color3.fromRGB(23, 36, 46),
        BorderSizePixel = 0,
    }, canvas)
end
for y = 0, 1000, 40 do
    make("Frame", {
        Position = UDim2.fromOffset(0, y),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = Color3.fromRGB(23, 36, 46),
        BorderSizePixel = 0,
    }, canvas)
end

local axisX = make("Frame", {Position = UDim2.fromOffset(0, 500), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(53, 76, 91), BorderSizePixel = 0}, canvas)
local axisY = make("Frame", {Position = UDim2.fromOffset(700, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = Color3.fromRGB(53, 76, 91), BorderSizePixel = 0}, canvas)
text(canvas, "0, 0", 10, C.muted).Position = UDim2.fromOffset(708, 482)

local toolTitle = text(left, "DRAWING TOOLS", 10, C.muted, Enum.Font.GothamBold)
toolTitle.Position = UDim2.fromOffset(13, 13)
toolTitle.Size = UDim2.fromOffset(145, 18)

local toolDefs = {
    {"Select / Pan", "Select"},
    {"Draw road", "Road"},
    {"Draw path", "Path"},
    {"Building", "Building"},
    {"Area", "Area"},
    {"Landmark", "Landmark"},
    {"Eraser", "Eraser"},
}
local toolButtons = {}
for i, def in ipairs(toolDefs) do
    local b = btn(left, def[1], 148, 31)
    b.Position = UDim2.fromOffset(13, 39 + (i - 1) * 37)
    toolButtons[def[2]] = b
end

local zoomLabel = text(left, "CANVAS VIEW", 10, C.muted, Enum.Font.GothamBold)
zoomLabel.Position = UDim2.fromOffset(13, 310)
zoomLabel.Size = UDim2.fromOffset(140, 18)
local zoomIn = btn(left, "Zoom +", 70, 30)
zoomIn.Position = UDim2.fromOffset(13, 334)
local zoomOut = btn(left, "Zoom −", 70, 30)
zoomOut.Position = UDim2.fromOffset(91, 334)
local undoBtn = btn(left, "Undo", 70, 30)
undoBtn.Position = UDim2.fromOffset(13, 372)
local clearBtn = btn(left, "Clear", 70, 30)
clearBtn.Position = UDim2.fromOffset(91, 372)
local exportBtn = btn(left, "Export map JSON", 148, 32)
exportBtn.Position = UDim2.fromOffset(13, 414)
exportBtn.BackgroundColor3 = Color3.fromRGB(24, 75, 69)

local rightTitle = text(right, "MAP LAYERS", 10, C.muted, Enum.Font.GothamBold)
rightTitle.Position = UDim2.fromOffset(13, 13)
rightTitle.Size = UDim2.fromOffset(150, 18)

local layerNames = {"Roads", "Paths", "Buildings", "Areas", "Landmarks"}
local layerEnabled = {Roads = true, Paths = true, Buildings = true, Areas = true, Landmarks = true}
local layerRows = {}
local layerY = 40
for _, name in ipairs(layerNames) do
    local row = make("Frame", {
        Position = UDim2.fromOffset(10, layerY),
        Size = UDim2.fromOffset(158, 30),
        BackgroundColor3 = C.panel2,
        BorderSizePixel = 0,
    }, right)
    round(row, 6)
    local nameLabel = text(row, name, 10, C.text)
    nameLabel.Position = UDim2.fromOffset(9, 0)
    nameLabel.Size = UDim2.new(1, -48, 1, 0)
    local toggle = btn(row, "ON", 34, 22)
    toggle.Position = UDim2.new(1, -39, 0.5, -11)
    toggle.TextSize = 9
    layerRows[name] = toggle
    toggle.MouseButton1Click:Connect(function()
        layerEnabled[name] = not layerEnabled[name]
        toggle.Text = layerEnabled[name] and "ON" or "OFF"
        toggle.TextColor3 = layerEnabled[name] and C.accent or C.muted
        for _, record in ipairs(records) do
            if record.layer == name then record.gui.Visible = layerEnabled[name] end
        end
    end)
    layerY = layerY + 36
end

local propsTitle = text(right, "SELECTED OBJECT", 10, C.muted, Enum.Font.GothamBold)
propsTitle.Position = UDim2.fromOffset(13, 238)
propsTitle.Size = UDim2.fromOffset(150, 18)
local selectedInfo = text(right, "No object selected", 10, C.muted)
selectedInfo.Position = UDim2.fromOffset(13, 263)
selectedInfo.Size = UDim2.fromOffset(150, 48)
selectedInfo.TextWrapped = true
selectedInfo.TextYAlignment = Enum.TextYAlignment.Top

local help = text(right, "Draw: click and drag\nRoad / Path: freehand\nBuilding / Area: rectangle\nLandmark: click once\nPan: Select tool + drag\nZoom: buttons or mouse wheel", 9, C.muted)
help.Position = UDim2.fromOffset(13, 330)
help.Size = UDim2.fromOffset(151, 105)
help.TextWrapped = true
help.TextYAlignment = Enum.TextYAlignment.Top

local footer = text(main, "TOOL: SELECT  ·  CANVAS UNITS  ·  MANUAL MAP EDITOR", 9, C.muted)
footer.Position = UDim2.new(0, 186, 1, -25)
footer.Size = UDim2.new(1, -370, 0, 15)

local records = {}
local selectedTool = "Select"
local zoom = 1
local dragPan = nil
local drawStart = nil
local activeStroke = nil
local undoStack = {}

local function setTool(tool)
    selectedTool = tool
    for name, b in pairs(toolButtons) do
        b.BackgroundColor3 = name == tool and Color3.fromRGB(25, 66, 65) or C.panel2
        b.TextColor3 = name == tool and C.accent or C.text
    end
    footer.Text = "TOOL: " .. string.upper(tool) .. "  ·  CANVAS UNITS  ·  MANUAL MAP EDITOR"
end
for name, b in pairs(toolButtons) do
    b.MouseButton1Click:Connect(function() setTool(name) end)
end
setTool("Select")

local function pointFromInput(input)
    local p = input.Position
    local a = canvas.AbsolutePosition
    return Vector2.new((p.X - a.X) / zoom, (p.Y - a.Y) / zoom)
end

local function layerFor(tool)
    if tool == "Road" then return "Roads" end
    if tool == "Path" then return "Paths" end
    if tool == "Building" then return "Buildings" end
    if tool == "Area" then return "Areas" end
    if tool == "Landmark" then return "Landmarks" end
    return nil
end

local function remember(guiObject, kind, data)
    local layer = layerFor(kind)
    local rec = {gui = guiObject, kind = kind, data = data, layer = layer}
    table.insert(records, rec)
    table.insert(undoStack, rec)
    guiObject.Parent = canvas
    if layer and layerEnabled[layer] == false then guiObject.Visible = false end
    return rec
end

local function lineBetween(a, b, color, thickness, kind)
    local delta = b - a
    local len = delta.Magnitude
    if len < 1 then return end
    local line = make("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromOffset(a.X, a.Y),
        Size = UDim2.fromOffset(len, thickness),
        Rotation = math.deg(math.atan2(delta.Y, delta.X)),
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        ZIndex = 4,
    }, canvas)
    round(line, math.max(2, thickness / 2))
    remember(line, kind, {x1 = a.X, y1 = a.Y, x2 = b.X, y2 = b.Y, thickness = thickness})
end

local function addLandmark(p)
    local dot = make("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(p.X, p.Y),
        Size = UDim2.fromOffset(15, 15),
        BackgroundColor3 = C.landmark,
        BorderSizePixel = 0,
        ZIndex = 6,
    }, canvas)
    round(dot, 8)
    outline(dot, C.white)
    local tag = make("TextLabel", {
        Position = UDim2.fromOffset(p.X + 12, p.Y - 10),
        Size = UDim2.fromOffset(120, 22),
        BackgroundColor3 = C.panel,
        Text = "Landmark",
        TextColor3 = C.text,
        TextSize = 10,
        Font = Enum.Font.GothamMedium,
        BorderSizePixel = 0,
        ZIndex = 6,
    }, canvas)
    round(tag, 5)
    local rec = remember(dot, "Landmark", {x = p.X, y = p.Y, name = "Landmark"})
    rec.label = tag
    table.insert(undoStack, {gui = tag, kind = "Label", data = {}})
end

local function addRectangle(a, b, kind)
    local x, y = math.min(a.X, b.X), math.min(a.Y, b.Y)
    local w, h = math.max(8, math.abs(b.X - a.X)), math.max(8, math.abs(b.Y - a.Y))
    local color = kind == "Building" and C.building or C.area
    local box = make("Frame", {
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h),
        BackgroundColor3 = color,
        BackgroundTransparency = kind == "Building" and 0.22 or 0.55,
        BorderSizePixel = 0,
        ZIndex = 3,
    }, canvas)
    round(box, 5)
    outline(box, color)
    local tag = make("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
        Text = kind == "Building" and "BUILDING" or "AREA",
        TextColor3 = C.text,
        TextSize = 9,
        Font = Enum.Font.GothamBold,
        ZIndex = 4,
    }, box)
    local rec = remember(box, kind, {x = x, y = y, w = w, h = h})
    rec.label = tag
end

local function eraseAt(p)
    for i = #records, 1, -1 do
        local r = records[i]
        local g = r.gui
        if g and g.Parent then
            local pos = g.AbsolutePosition
            local size = g.AbsoluteSize
            if p.X * zoom + canvas.AbsolutePosition.X >= pos.X - 8
                and p.X * zoom + canvas.AbsolutePosition.X <= pos.X + size.X + 8
                and p.Y * zoom + canvas.AbsolutePosition.Y >= pos.Y - 8
                and p.Y * zoom + canvas.AbsolutePosition.Y <= pos.Y + size.Y + 8 then
                g:Destroy()
                if r.label then r.label:Destroy() end
                table.remove(records, i)
                selectedInfo.Text = "Object erased"
                return
            end
        end
    end
end

local function updateZoom(newZoom, anchor)
    newZoom = math.clamp(newZoom, 0.35, 2.5)
    local oldZoom = zoom
    if anchor then
        local relative = anchor - canvas.AbsolutePosition
        local localPoint = relative / oldZoom
        zoom = newZoom
        local newPos = anchor - localPoint * newZoom
        canvas.Position = UDim2.fromOffset(newPos.X - view.AbsolutePosition.X, newPos.Y - view.AbsolutePosition.Y)
    else
        zoom = newZoom
        canvas.Size = UDim2.fromOffset(1400 * zoom, 1000 * zoom)
        canvas.Position = UDim2.new(0.5, -700 * zoom, 0.5, -500 * zoom)
    end
    if anchor then
        canvas.Size = UDim2.fromOffset(1400 * zoom, 1000 * zoom)
    end
    footer.Text = "TOOL: " .. string.upper(selectedTool) .. "  ·  ZOOM: " .. math.floor(zoom * 100) .. "%"
end

zoomIn.MouseButton1Click:Connect(function() updateZoom(zoom * 1.2) end)
zoomOut.MouseButton1Click:Connect(function() updateZoom(zoom / 1.2) end)

local function startDraw(input)
    local p = pointFromInput(input)
    if selectedTool == "Select" then
        dragPan = {input = input, start = input.Position, pos = canvas.Position}
    elseif selectedTool == "Landmark" then
        addLandmark(p)
    elseif selectedTool == "Eraser" then
        eraseAt(p)
    else
        drawStart = p
        if selectedTool == "Road" or selectedTool == "Path" then
            activeStroke = {last = p, kind = selectedTool}
        end
    end
end

view.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        startDraw(input)
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragPan and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragPan.start
        canvas.Position = UDim2.new(dragPan.pos.X.Scale, dragPan.pos.X.Offset + d.X, dragPan.pos.Y.Scale, dragPan.pos.Y.Offset + d.Y)
    elseif activeStroke and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local p = pointFromInput(input)
        local color = activeStroke.kind == "Road" and C.road or C.path
        local thick = activeStroke.kind == "Road" and 9 or 4
        lineBetween(activeStroke.last, p, color, thick, activeStroke.kind)
        activeStroke.last = p
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        if drawStart and (selectedTool == "Building" or selectedTool == "Area") then
            local p = pointFromInput(input)
            addRectangle(drawStart, p, selectedTool)
        end
        drawStart = nil
        activeStroke = nil
        dragPan = nil
    end
end)

-- Undo last created visual record.
undoBtn.MouseButton1Click:Connect(function()
    local rec = table.remove(undoStack)
    if rec and rec.gui and rec.gui.Parent then rec.gui:Destroy() end
    for i = #records, 1, -1 do
        if records[i].gui == (rec and rec.gui) then
            if records[i].label then records[i].label:Destroy() end
            table.remove(records, i)
            break
        end
    end
end)

clearBtn.MouseButton1Click:Connect(function()
    for _, r in ipairs(records) do
        if r.gui then r.gui:Destroy() end
        if r.label then r.label:Destroy() end
    end
    records = {}
    undoStack = {}
    selectedInfo.Text = "Canvas cleared"
end)

-- Export as JSON in a popup textbox; copy/save it using the executor's supported method if available.
local function exportData()
    local data = {
        app = "Canvas Maps",
        version = "0.2",
        mapName = "COR World Draft",
        canvas = {width = 1400, height = 1000, unit = "canvas_unit"},
        objects = {},
    }
    for _, r in ipairs(records) do
        if r.gui and r.gui.Parent and r.kind ~= "Label" then
            local d = {}
            for k, v in pairs(r.data) do d[k] = v end
            d.type = r.kind
            table.insert(data.objects, d)
        end
    end
    local encoded = HttpService:JSONEncode(data)
    local popup = make("Frame", {
        Size = UDim2.fromOffset(560, 330),
        Position = UDim2.new(0.5, -280, 0.5, -165),
        BackgroundColor3 = C.panel,
        BorderSizePixel = 0,
        ZIndex = 20,
    }, gui)
    round(popup, 10)
    outline(popup, C.accent)
    local heading = text(popup, "EXPORT MAP DATA · JSON", 12, C.accent, Enum.Font.GothamBold)
    heading.Position = UDim2.fromOffset(14, 9)
    heading.Size = UDim2.fromOffset(400, 24)
    local box = make("TextBox", {
        Position = UDim2.fromOffset(14, 40),
        Size = UDim2.new(1, -28, 1, -92),
        BackgroundColor3 = C.bg,
        TextColor3 = C.text,
        TextSize = 11,
        Font = Enum.Font.Code,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = false,
        ClearTextOnFocus = false,
        MultiLine = true,
        Text = encoded,
        ZIndex = 21,
    }, popup)
    outline(box)
    local closePopup = btn(popup, "Close", 90, 30)
    closePopup.Position = UDim2.new(1, -104, 1, -40)
    closePopup.ZIndex = 22
    closePopup.MouseButton1Click:Connect(function() popup:Destroy() end)
    local hint = text(popup, "Select all text and copy it to save your map JSON.", 9, C.muted)
    hint.Position = UDim2.new(0, 14, 1, -39)
    hint.Size = UDim2.fromOffset(360, 28)
    hint.ZIndex = 22
    box:CaptureFocus()
end
exportBtn.MouseButton1Click:Connect(exportData)

-- Import JSON pasted into the popup textbox.
local importBtn = btn(right, "Import JSON", 150, 30)
importBtn.Position = UDim2.fromOffset(13, 465)
importBtn.MouseButton1Click:Connect(function()
    local popup = make("Frame", {
        Size = UDim2.fromOffset(560, 330),
        Position = UDim2.new(0.5, -280, 0.5, -165),
        BackgroundColor3 = C.panel,
        BorderSizePixel = 0,
        ZIndex = 20,
    }, gui)
    round(popup, 10)
    outline(popup, C.accent)
    local heading = text(popup, "IMPORT MAP DATA · JSON", 12, C.accent, Enum.Font.GothamBold)
    heading.Position = UDim2.fromOffset(14, 9)
    heading.Size = UDim2.fromOffset(400, 24)
    local box = make("TextBox", {
        Position = UDim2.fromOffset(14, 40),
        Size = UDim2.new(1, -28, 1, -92),
        BackgroundColor3 = C.bg,
        TextColor3 = C.text,
        TextSize = 11,
        Font = Enum.Font.Code,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = false,
        ClearTextOnFocus = false,
        MultiLine = true,
        Text = "",
        PlaceholderText = "Paste exported Canvas Maps JSON here...",
        ZIndex = 21,
    }, popup)
    outline(box)
    local load = btn(popup, "Load", 80, 30)
    load.Position = UDim2.new(1, -184, 1, -40)
    load.ZIndex = 22
    local cancel = btn(popup, "Cancel", 80, 30)
    cancel.Position = UDim2.new(1, -94, 1, -40)
    cancel.ZIndex = 22
    cancel.MouseButton1Click:Connect(function() popup:Destroy() end)
    load.MouseButton1Click:Connect(function()
        local ok, data = pcall(function() return HttpService:JSONDecode(box.Text) end)
        if not ok or type(data) ~= "table" or type(data.objects) ~= "table" then
            heading.Text = "INVALID JSON — CHECK THE DATA"
            heading.TextColor3 = C.landmark
            return
        end
        for _, r in ipairs(records) do
            if r.gui then r.gui:Destroy() end
            if r.label then r.label:Destroy() end
        end
        records, undoStack = {}, {}
        for _, obj in ipairs(data.objects) do
            local kind = obj.type
            if kind == "Road" or kind == "Path" then
                local color = kind == "Road" and C.road or C.path
                lineBetween(Vector2.new(obj.x1, obj.y1), Vector2.new(obj.x2, obj.y2), color, obj.thickness or 5, kind)
            elseif kind == "Building" or kind == "Area" then
                addRectangle(Vector2.new(obj.x, obj.y), Vector2.new(obj.x + obj.w, obj.y + obj.h), kind)
            elseif kind == "Landmark" then
                addLandmark(Vector2.new(obj.x, obj.y))
            end
        end
        popup:Destroy()
    end)
    box:CaptureFocus()
end)

-- Mouse-wheel zoom on desktop.
view.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseWheel then
        local factor = input.Position.Z > 0 and 1.12 or 0.89
        updateZoom(zoom * factor, UserInputService:GetMouseLocation())
    end
end)

-- Initial state hint.
selectedInfo.Text = "Belum ada objek.\nPilih tool di kiri, lalu gambar pada canvas."
print("[Canvas Maps] v0.1 loaded. Manual map editor ready.")
