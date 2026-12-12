local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local parentGui = CoreGui
local oldGui = parentGui:FindFirstChild("CanvasMapsMobile")
if oldGui then
	oldGui:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CanvasMapsMobile"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = parentGui

local canvasSettings = {
	panjang = 800,
	lebar = 800,
	tinggi = 120,
	skala = 1,
	transparan = 0.2,
	jarakLangkah = 25,
	diameterDefault = 120,
	slotTerpilih = "Slot_1",
	modeKontrol = "Tombol"
}

local objects = {}
local selectedIds = {}
local counter = 0
local savedSlots = {
	Slot_1 = {
		nama = "Slot_1",
		settings = table.clone(canvasSettings),
		objects = {}
	}
}

local mainPanel = Instance.new("Frame")
mainPanel.Name = "MainPanel"
mainPanel.Size = UDim2.new(0.94, 0, 0.88, 0)
mainPanel.Position = UDim2.new(0.03, 0, 0.06, 0)
mainPanel.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
mainPanel.BorderSizePixel = 0
mainPanel.Active = true
mainPanel.Draggable = true
mainPanel.Parent = screenGui
Instance.new("UICorner", mainPanel).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", mainPanel).Color = Color3.fromRGB(54, 62, 78)

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 38)
header.BackgroundColor3 = Color3.fromRGB(26, 30, 38)
header.BorderSizePixel = 0
header.Parent = mainPanel
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 12)

local titleLbl = Instance.new("TextLabel")
titleLbl.Size = UDim2.new(1, -92, 1, 0)
titleLbl.Position = UDim2.new(0, 12, 0, 0)
titleLbl.BackgroundTransparency = 1
titleLbl.Text = "CANVAS MAPS (HP)"
titleLbl.TextColor3 = Color3.fromRGB(240, 244, 250)
titleLbl.TextSize = 13
titleLbl.Font = Enum.Font.GothamBold
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.Parent = header

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 34, 0, 28)
minBtn.Position = UDim2.new(1, -76, 0.5, -14)
minBtn.BackgroundColor3 = Color3.fromRGB(42, 47, 58)
minBtn.Text = "-"
minBtn.TextColor3 = Color3.fromRGB(240, 244, 250)
minBtn.TextSize = 16
minBtn.Font = Enum.Font.GothamBold
minBtn.BorderSizePixel = 0
minBtn.Parent = header
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 7)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 34, 0, 28)
closeBtn.Position = UDim2.new(1, -38, 0.5, -14)
closeBtn.BackgroundColor3 = Color3.fromRGB(168, 48, 56)
closeBtn.Text = "x"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.TextSize = 14
closeBtn.Font = Enum.Font.GothamBold
closeBtn.BorderSizePixel = 0
closeBtn.Parent = header
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 7)

local navBar = Instance.new("ScrollingFrame")
navBar.Size = UDim2.new(1, -12, 0, 36)
navBar.Position = UDim2.new(0, 6, 0, 42)
navBar.BackgroundColor3 = Color3.fromRGB(24, 28, 35)
navBar.BorderSizePixel = 0
navBar.ScrollBarThickness = 2
navBar.ScrollingDirection = Enum.ScrollingDirection.Horizontal
navBar.CanvasSize = UDim2.new(0, 0, 0, 0)
navBar.AutomaticCanvasSize = Enum.AutomaticSize.X
navBar.Parent = mainPanel
Instance.new("UICorner", navBar).CornerRadius = UDim.new(0, 8)

local navLayout = Instance.new("UIListLayout")
navLayout.FillDirection = Enum.FillDirection.Horizontal
navLayout.Padding = UDim.new(0, 6)
navLayout.VerticalAlignment = Enum.VerticalAlignment.Center
navLayout.Parent = navBar

local navPad = Instance.new("UIPadding")
navPad.PaddingLeft = UDim.new(0, 6)
navPad.PaddingRight = UDim.new(0, 6)
navPad.Parent = navBar

local pageHolder = Instance.new("Frame")
pageHolder.Size = UDim2.new(1, -12, 1, -86)
pageHolder.Position = UDim2.new(0, 6, 0, 82)
pageHolder.BackgroundTransparency = 1
pageHolder.Parent = mainPanel

local pageNames = { "Canvas", "Setting", "Preview", "Slot" }
local pages = {}
local navBtns = {}
local rebuildSlotList, refreshPreview

for i, pName in ipairs(pageNames) do
	local pf = Instance.new("Frame")
	pf.Size = UDim2.new(1, 0, 1, 0)
	pf.BackgroundTransparency = 1
	pf.Visible = (i == 1)
	pf.Parent = pageHolder
	pages[pName] = pf

	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, 92, 0, 28)
	b.LayoutOrder = i
	b.BackgroundColor3 = (i == 1) and Color3.fromRGB(64, 118, 224) or Color3.fromRGB(36, 41, 51)
	b.Text = pName
	b.TextColor3 = Color3.fromRGB(240, 244, 250)
	b.TextSize = 12
	b.Font = Enum.Font.GothamBold
	b.BorderSizePixel = 0
	b.Parent = navBar
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
	navBtns[pName] = b

	b.MouseButton1Click:Connect(function()
		for _, n in ipairs(pageNames) do
			pages[n].Visible = (n == pName)
			navBtns[n].BackgroundColor3 = (n == pName) and Color3.fromRGB(64, 118, 224) or Color3.fromRGB(36, 41, 51)
		end
		if pName == "Slot" and rebuildSlotList then
			rebuildSlotList()
		elseif pName == "Preview" and refreshPreview then
			refreshPreview()
		end
	end)
end

local canvasPage = pages["Canvas"]

local leftTools = Instance.new("ScrollingFrame")
leftTools.Size = UDim2.new(0, 96, 1, -74)
leftTools.Position = UDim2.new(0, 0, 0, 0)
leftTools.BackgroundColor3 = Color3.fromRGB(24, 28, 35)
leftTools.BorderSizePixel = 0
leftTools.ScrollBarThickness = 2
leftTools.CanvasSize = UDim2.new(0, 0, 0, 0)
leftTools.AutomaticCanvasSize = Enum.AutomaticSize.Y
leftTools.Parent = canvasPage
Instance.new("UICorner", leftTools).CornerRadius = UDim.new(0, 8)

local leftLayout = Instance.new("UIListLayout")
leftLayout.Padding = UDim.new(0, 5)
leftLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
leftLayout.Parent = leftTools

local leftPad = Instance.new("UIPadding")
leftPad.PaddingTop = UDim.new(0, 5)
leftPad.PaddingBottom = UDim.new(0, 5)
leftPad.PaddingLeft = UDim.new(0, 5)
leftPad.PaddingRight = UDim.new(0, 5)
leftPad.Parent = leftTools

local function makeLeftBtn(txt, col)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 32)
	b.BackgroundColor3 = col or Color3.fromRGB(38, 44, 55)
	b.Text = txt
	b.TextColor3 = Color3.fromRGB(240, 244, 250)
	b.TextSize = 11
	b.Font = Enum.Font.GothamBold
	b.BorderSizePixel = 0
	b.Parent = leftTools
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	return b
end

local objBtn = makeLeftBtn("Objek", Color3.fromRGB(52, 108, 214))
local delBtn = makeLeftBtn("Delete", Color3.fromRGB(148, 46, 54))
local resetBtn = makeLeftBtn("Reset", Color3.fromRGB(92, 66, 42))
local listObjBtn = makeLeftBtn("List Objek", Color3.fromRGB(38, 44, 55))
local dataObjBtn = makeLeftBtn("Data Objek", Color3.fromRGB(45, 132, 92))
dataObjBtn.Visible = false
local saveBtn = makeLeftBtn("Save", Color3.fromRGB(38, 44, 55))
local saveSlotBtn = makeLeftBtn("Save Slot", Color3.fromRGB(38, 44, 55))

local bottomControlArea = Instance.new("Frame")
bottomControlArea.Size = UDim2.new(1, 0, 0, 68)
bottomControlArea.Position = UDim2.new(0, 0, 1, -68)
bottomControlArea.BackgroundColor3 = Color3.fromRGB(24, 28, 35)
bottomControlArea.BorderSizePixel = 0
bottomControlArea.Parent = canvasPage
Instance.new("UICorner", bottomControlArea).CornerRadius = UDim.new(0, 8)

local jarakInfoLbl = Instance.new("TextLabel")
jarakInfoLbl.Size = UDim2.new(1, -12, 0, 18)
jarakInfoLbl.Position = UDim2.new(0, 6, 0, 2)
jarakInfoLbl.BackgroundTransparency = 1
jarakInfoLbl.Text = "Jarak Antar 2 Objek Select: - | Diameter: -"
jarakInfoLbl.TextColor3 = Color3.fromRGB(140, 225, 185)
jarakInfoLbl.TextSize = 10
jarakInfoLbl.Font = Enum.Font.GothamBold
jarakInfoLbl.TextXAlignment = Enum.TextXAlignment.Left
jarakInfoLbl.Parent = bottomControlArea

local tombolModeFrame = Instance.new("ScrollingFrame")
tombolModeFrame.Size = UDim2.new(1, -8, 0, 44)
tombolModeFrame.Position = UDim2.new(0, 4, 0, 21)
tombolModeFrame.BackgroundTransparency = 1
tombolModeFrame.ScrollBarThickness = 2
tombolModeFrame.ScrollingDirection = Enum.ScrollingDirection.Horizontal
tombolModeFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
tombolModeFrame.AutomaticCanvasSize = Enum.AutomaticSize.X
tombolModeFrame.Parent = bottomControlArea

local tModeLayout = Instance.new("UIListLayout")
tModeLayout.FillDirection = Enum.FillDirection.Horizontal
tModeLayout.Padding = UDim.new(0, 5)
tModeLayout.VerticalAlignment = Enum.VerticalAlignment.Center
tModeLayout.Parent = tombolModeFrame

local moveDefs = {
	{ label = "Kiri", mx = -1, my = 0, rot = 0, dDelta = 0 },
	{ label = "Kanan", mx = 1, my = 0, rot = 0, dDelta = 0 },
	{ label = "Atas", mx = 0, my = -1, rot = 0, dDelta = 0 },
	{ label = "Bawah", mx = 0, my = 1, rot = 0, dDelta = 0 },
	{ label = "Rot -15", mx = 0, my = 0, rot = -15, dDelta = 0 },
	{ label = "Rot +15", mx = 0, my = 0, rot = 15, dDelta = 0 },
	{ label = "Diam -10", mx = 0, my = 0, rot = 0, dDelta = -10 },
	{ label = "Diam +10", mx = 0, my = 0, rot = 0, dDelta = 10 },
}

for idx, m in ipairs(moveDefs) do
	local mb = Instance.new("TextButton")
	mb.Size = UDim2.new(0, 62, 0, 36)
	mb.LayoutOrder = idx
	mb.BackgroundColor3 = Color3.fromRGB(36, 42, 53)
	mb.Text = m.label
	mb.TextColor3 = Color3.fromRGB(238, 242, 248)
	mb.TextSize = 10
	mb.Font = Enum.Font.GothamBold
	mb.BorderSizePixel = 0
	mb.Parent = tombolModeFrame
	Instance.new("UICorner", mb).CornerRadius = UDim.new(0, 6)
	m.button = mb
end

local analogModeFrame = Instance.new("Frame")
analogModeFrame.Size = UDim2.new(1, -8, 0, 44)
analogModeFrame.Position = UDim2.new(0, 4, 0, 21)
analogModeFrame.BackgroundTransparency = 1
analogModeFrame.Visible = false
analogModeFrame.Parent = bottomControlArea

local analogPad = Instance.new("Frame")
analogPad.Size = UDim2.new(0, 130, 0, 38)
analogPad.Position = UDim2.new(0, 4, 0, 3)
analogPad.BackgroundColor3 = Color3.fromRGB(32, 38, 48)
analogPad.BorderSizePixel = 0
analogPad.Parent = analogModeFrame
Instance.new("UICorner", analogPad).CornerRadius = UDim.new(0, 8)

local analogKnob = Instance.new("TextButton")
analogKnob.Size = UDim2.new(0, 30, 0, 30)
analogKnob.Position = UDim2.new(0.5, -15, 0.5, -15)
analogKnob.BackgroundColor3 = Color3.fromRGB(64, 118, 224)
analogKnob.Text = ""
analogKnob.BorderSizePixel = 0
analogKnob.Parent = analogPad
Instance.new("UICorner", analogKnob).CornerRadius = UDim.new(1, 0)

local analogRotLeft = Instance.new("TextButton")
analogRotLeft.Size = UDim2.new(0, 56, 0, 36)
analogRotLeft.Position = UDim2.new(0, 142, 0, 4)
analogRotLeft.BackgroundColor3 = Color3.fromRGB(36, 42, 53)
analogRotLeft.Text = "Rot -"
analogRotLeft.TextColor3 = Color3.fromRGB(240, 244, 250)
analogRotLeft.TextSize = 11
analogRotLeft.Font = Enum.Font.GothamBold
analogRotLeft.BorderSizePixel = 0
analogRotLeft.Parent = analogModeFrame
Instance.new("UICorner", analogRotLeft).CornerRadius = UDim.new(0, 6)

local analogRotRight = Instance.new("TextButton")
analogRotRight.Size = UDim2.new(0, 56, 0, 36)
analogRotRight.Position = UDim2.new(0, 204, 0, 4)
analogRotRight.BackgroundColor3 = Color3.fromRGB(36, 42, 53)
analogRotRight.Text = "Rot +"
analogRotRight.TextColor3 = Color3.fromRGB(240, 244, 250)
analogRotRight.TextSize = 11
analogRotRight.Font = Enum.Font.GothamBold
analogRotRight.BorderSizePixel = 0
analogRotRight.Parent = analogModeFrame
Instance.new("UICorner", analogRotRight).CornerRadius = UDim.new(0, 6)

local canvasArea = Instance.new("ScrollingFrame")
canvasArea.Size = UDim2.new(1, -102, 1, -74)
canvasArea.Position = UDim2.new(0, 102, 0, 0)
canvasArea.BackgroundColor3 = Color3.fromRGB(15, 18, 23)
canvasArea.BorderSizePixel = 0
canvasArea.ScrollBarThickness = 4
canvasArea.CanvasSize = UDim2.new(0, canvasSettings.panjang, 0, canvasSettings.lebar)
canvasArea.Parent = canvasPage
Instance.new("UICorner", canvasArea).CornerRadius = UDim.new(0, 8)

local shapePanel = Instance.new("Frame")
shapePanel.Size = UDim2.new(0, 145, 0, 84)
shapePanel.Position = UDim2.new(0, 106, 0, 6)
shapePanel.BackgroundColor3 = Color3.fromRGB(30, 35, 44)
shapePanel.BorderSizePixel = 0
shapePanel.Visible = false
shapePanel.ZIndex = 12
shapePanel.Parent = canvasPage
Instance.new("UICorner", shapePanel).CornerRadius = UDim.new(0, 8)
Instance.new("UIStroke", shapePanel).Color = Color3.fromRGB(72, 84, 104)

local kotakBtn = Instance.new("TextButton")
kotakBtn.Size = UDim2.new(1, -14, 0, 34)
kotakBtn.Position = UDim2.new(0, 7, 0, 24)
kotakBtn.BackgroundColor3 = Color3.fromRGB(64, 118, 224)
kotakBtn.Text = "+ Kotak"
kotakBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
kotakBtn.TextSize = 12
kotakBtn.Font = Enum.Font.GothamBold
kotakBtn.BorderSizePixel = 0
kotakBtn.ZIndex = 13
kotakBtn.Parent = shapePanel
Instance.new("UICorner", kotakBtn).CornerRadius = UDim.new(0, 6)

local listObjPanel = Instance.new("Frame")
listObjPanel.Size = UDim2.new(0, 185, 0, 200)
listObjPanel.Position = UDim2.new(0, 106, 0, 96)
listObjPanel.BackgroundColor3 = Color3.fromRGB(30, 35, 44)
listObjPanel.BorderSizePixel = 0
listObjPanel.Visible = false
listObjPanel.ZIndex = 12
listObjPanel.Parent = canvasPage
Instance.new("UICorner", listObjPanel).CornerRadius = UDim.new(0, 8)
Instance.new("UIStroke", listObjPanel).Color = Color3.fromRGB(72, 84, 104)

local listObjScroll = Instance.new("ScrollingFrame")
listObjScroll.Size = UDim2.new(1, -10, 1, -10)
listObjScroll.Position = UDim2.new(0, 5, 0, 5)
listObjScroll.BackgroundTransparency = 1
listObjScroll.ScrollBarThickness = 2
listObjScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
listObjScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
listObjScroll.ZIndex = 13
listObjScroll.Parent = listObjPanel

local listObjLayout = Instance.new("UIListLayout")
listObjLayout.Padding = UDim.new(0, 4)
listObjLayout.Parent = listObjScroll

local dataObjPanel = Instance.new("ScrollingFrame")
dataObjPanel.Size = UDim2.new(0, 215, 1, -82)
dataObjPanel.Position = UDim2.new(1, -220, 0, 4)
dataObjPanel.BackgroundColor3 = Color3.fromRGB(30, 35, 44)
dataObjPanel.BorderSizePixel = 0
dataObjPanel.ScrollBarThickness = 3
dataObjPanel.CanvasSize = UDim2.new(0, 0, 0, 340)
dataObjPanel.Visible = false
dataObjPanel.ZIndex = 14
dataObjPanel.Parent = canvasPage
Instance.new("UICorner", dataObjPanel).CornerRadius = UDim.new(0, 8)
Instance.new("UIStroke", dataObjPanel).Color = Color3.fromRGB(72, 152, 112)

local function makeDataInput(ph, yPos)
	local tb = Instance.new("TextBox")
	tb.Size = UDim2.new(1, -14, 0, 28)
	tb.Position = UDim2.new(0, 7, 0, yPos)
	tb.BackgroundColor3 = Color3.fromRGB(20, 23, 29)
	tb.PlaceholderText = ph
	tb.Text = ""
	tb.TextColor3 = Color3.fromRGB(240, 244, 250)
	tb.TextSize = 11
	tb.Font = Enum.Font.Gotham
	tb.BorderSizePixel = 0
	tb.ZIndex = 15
	tb.Parent = dataObjPanel
	Instance.new("UICorner", tb).CornerRadius = UDim.new(0, 6)
	return tb
end

local widthBox = makeDataInput("Panjang (contoh: 70)", 8)
local heightBox = makeDataInput("Lebar (contoh: 70)", 40)
local diameterBox = makeDataInput("Diameter Area (contoh: 140)", 72)
local colorBox = makeDataInput("Warna R,G,B (215,165,95)", 104)

local alamatList = {
	{ jenis = "Rumah", kode = "ALM-RMH", kategori = "Hunian", diameter = 100, warna = Color3.fromRGB(215, 165, 95) },
	{ jenis = "Sawah", kode = "ALM-SWH", kategori = "Agrikultur", diameter = 240, warna = Color3.fromRGB(95, 185, 90) },
	{ jenis = "Jalan", kode = "ALM-JLN", kategori = "Infrastruktur", diameter = 80, warna = Color3.fromRGB(115, 122, 134) },
	{ jenis = "Toko", kode = "ALM-TKO", kategori = "Komersial", diameter = 140, warna = Color3.fromRGB(90, 145, 225) },
}

for idx, info in ipairs(alamatList) do
	local ab = Instance.new("TextButton")
	ab.Size = UDim2.new(0, 96, 0, 28)
	local col = (idx - 1) % 2
	local row = math.floor((idx - 1) / 2)
	ab.Position = UDim2.new(0, 7 + (col * 102), 0, 140 + (row * 32))
	ab.BackgroundColor3 = Color3.fromRGB(40, 46, 58)
	ab.Text = info.jenis
	ab.TextColor3 = Color3.fromRGB(240, 244, 250)
	ab.TextSize = 11
	ab.Font = Enum.Font.GothamBold
	ab.BorderSizePixel = 0
	ab.ZIndex = 15
	ab.Parent = dataObjPanel
	Instance.new("UICorner", ab).CornerRadius = UDim.new(0, 6)

	ab.MouseButton1Click:Connect(function()
		for id in pairs(selectedIds) do
			local it = objects[id]
			if it then
				it.data.alamat = info.jenis
				it.data.kodeAlamat = info.kode
				it.data.kategori = info.kategori
				it.data.diameter = info.diameter
				it.frame.BackgroundColor3 = info.warna
				it.ring.BackgroundColor3 = info.warna
				it.ringStroke.Color = info.warna
				it.tag.Text = string.format("%s\n%s\nD:%d", info.jenis, it.data.id, info.diameter)
				local bx = it.frame.Position.X.Offset
				local by = it.frame.Position.Y.Offset
				local bw = it.frame.Size.X.Offset
				local bh = it.frame.Size.Y.Offset
				it.ring.Size = UDim2.new(0, info.diameter, 0, info.diameter)
				it.ring.Position = UDim2.new(0, bx + (bw * 0.5) - (info.diameter * 0.5), 0, by + (bh * 0.5) - (info.diameter * 0.5))
			end
		end
	end)
end

local applyDataBtn = Instance.new("TextButton")
applyDataBtn.Size = UDim2.new(1, -14, 0, 32)
applyDataBtn.Position = UDim2.new(0, 7, 0, 212)
applyDataBtn.BackgroundColor3 = Color3.fromRGB(52, 145, 98)
applyDataBtn.Text = "Terapkan Diameter & Data"
applyDataBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
applyDataBtn.TextSize = 11
applyDataBtn.Font = Enum.Font.GothamBold
applyDataBtn.BorderSizePixel = 0
applyDataBtn.ZIndex = 15
applyDataBtn.Parent = dataObjPanel
Instance.new("UICorner", applyDataBtn).CornerRadius = UDim.new(0, 6)

local function syncRing(it)
	local bx = it.frame.Position.X.Offset
	local by = it.frame.Position.Y.Offset
	local bw = it.frame.Size.X.Offset
	local bh = it.frame.Size.Y.Offset
	local d = it.data.diameter
	it.ring.Size = UDim2.new(0, d, 0, d)
	it.ring.Position = UDim2.new(0, bx + (bw * 0.5) - (d * 0.5), 0, by + (bh * 0.5) - (d * 0.5))
	it.tag.Text = string.format("%s\n%s\nD:%d", it.data.alamat, it.data.id, d)
end

local function updateDistanceReadout()
	local selList = {}
	for id in pairs(selectedIds) do
		if objects[id] then
			table.insert(selList, objects[id])
		end
	end
	if #selList == 1 then
		local d = selList[1].data.diameter
		jarakInfoLbl.Text = string.format("Objek: %s | Diameter: %d (Radius: %.1f)", selList[1].data.id, d, d * 0.5)
	elseif #selList >= 2 then
		local a, b = selList[1], selList[2]
		local ax = a.frame.Position.X.Offset + (a.frame.Size.X.Offset * 0.5)
		local ay = a.frame.Position.Y.Offset + (a.frame.Size.Y.Offset * 0.5)
		local bx = b.frame.Position.X.Offset + (b.frame.Size.X.Offset * 0.5)
		local by = b.frame.Position.Y.Offset + (b.frame.Size.Y.Offset * 0.5)
		local dist = math.sqrt(((bx - ax) ^ 2) + ((by - ay) ^ 2))
		local gap = dist - ((a.data.diameter * 0.5) + (b.data.diameter * 0.5))
		jarakInfoLbl.Text = string.format("Jarak Pusat: %.1f | Selisih Diameter: %.1f", dist, gap)
	else
		jarakInfoLbl.Text = "Jarak Antar 2 Objek Select: - | Diameter: -"
	end
end

local function isSelected(id)
	return selectedIds[id] == true
end

local function refreshSelection()
	local count = 0
	for id, it in pairs(objects) do
		local sel = isSelected(id)
		if sel then
			count += 1
		end
		it.stroke.Color = sel and Color3.fromRGB(255, 220, 75) or Color3.fromRGB(255, 255, 255)
		it.stroke.Thickness = sel and 2.5 or 1
		if it.listBtn then
			it.listBtn.BackgroundColor3 = sel and Color3.fromRGB(64, 118, 224) or Color3.fromRGB(38, 44, 55)
		end
	end
	dataObjBtn.Visible = (count > 0)
	if count == 0 then
		dataObjPanel.Visible = false
	elseif count == 1 then
		for id in pairs(selectedIds) do
			local it = objects[id]
			if it then
				widthBox.Text = tostring(math.floor(it.frame.Size.X.Offset))
				heightBox.Text = tostring(math.floor(it.frame.Size.Y.Offset))
				diameterBox.Text = tostring(math.floor(it.data.diameter))
				local c = it.frame.BackgroundColor3
				colorBox.Text = string.format("%d,%d,%d", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255))
			end
		end
	end
	updateDistanceReadout()
end

local function toggleSelect(id)
	if selectedIds[id] then
		selectedIds[id] = nil
	else
		selectedIds[id] = true
	end
	refreshSelection()
end

local function rebuildListObj()
	for _, ch in ipairs(listObjScroll:GetChildren()) do
		if ch:IsA("TextButton") then
			ch:Destroy()
		end
	end
	for id, it in pairs(objects) do
		local row = Instance.new("TextButton")
		row.Size = UDim2.new(1, 0, 0, 30)
		row.BackgroundColor3 = isSelected(id) and Color3.fromRGB(64, 118, 224) or Color3.fromRGB(38, 44, 55)
		row.Text = string.format("%s [%s] D:%d", it.data.alamat, it.data.id, it.data.diameter)
		row.TextColor3 = Color3.fromRGB(240, 244, 250)
		row.TextSize = 11
		row.Font = Enum.Font.GothamSemibold
		row.BorderSizePixel = 0
		row.ZIndex = 14
		row.Parent = listObjScroll
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
		it.listBtn = row
		row.MouseButton1Click:Connect(function()
			toggleSelect(id)
		end)
	end
end

local function spawnObj(preset)
	counter += 1
	local id = (preset and preset.id) or ("OBJ-" .. tostring(counter))
	local w = (preset and preset.panjang) or 64
	local h = (preset and preset.lebar) or 64
	local diam = (preset and preset.diameter) or canvasSettings.diameterDefault
	local x = (preset and preset.x) or (60 + ((counter - 1) * canvasSettings.jarakLangkah) % math.max(120, canvasSettings.panjang - 140))
	local y = (preset and preset.y) or (60 + ((counter - 1) * canvasSettings.jarakLangkah) % math.max(120, canvasSettings.lebar - 140))
	local rgb = (preset and preset.warna) or { 85, 130, 210 }
	local alamat = (preset and preset.alamat) or "Belum Ditandai"
	local kode = (preset and preset.kodeAlamat) or "NONE"
	local kat = (preset and preset.kategori) or "Umum"
	local rot = (preset and preset.rotasi) or 0
	local baseCol = Color3.fromRGB(rgb[1], rgb[2], rgb[3])

	local ring = Instance.new("Frame")
	ring.Name = id .. "_Diameter"
	ring.Size = UDim2.new(0, diam, 0, diam)
	ring.Position = UDim2.new(0, x + (w * 0.5) - (diam * 0.5), 0, y + (h * 0.5) - (diam * 0.5))
	ring.BackgroundColor3 = baseCol
	ring.BackgroundTransparency = 0.84
	ring.BorderSizePixel = 0
	ring.Parent = canvasArea
	Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)

	local ringStroke = Instance.new("UIStroke")
	ringStroke.Color = baseCol
	ringStroke.Thickness = 1.5
	ringStroke.Parent = ring

	local box = Instance.new("Frame")
	box.Name = id
	box.Size = UDim2.new(0, w, 0, h)
	box.Position = UDim2.new(0, x, 0, y)
	box.BackgroundColor3 = baseCol
	box.BackgroundTransparency = canvasSettings.transparan
	box.Rotation = rot
	box.BorderSizePixel = 0
	box.ZIndex = 3
	box.Parent = canvasArea
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 255, 255)
	stroke.Thickness = 1
	stroke.Parent = box

	local tag = Instance.new("TextLabel")
	tag.Size = UDim2.new(1, -4, 1, -4)
	tag.Position = UDim2.new(0, 2, 0, 2)
	tag.BackgroundTransparency = 1
	tag.Text = string.format("%s\n%s\nD:%d", alamat, id, diam)
	tag.TextColor3 = Color3.fromRGB(255, 255, 255)
	tag.TextSize = 9
	tag.Font = Enum.Font.GothamBold
	tag.TextWrapped = true
	tag.ZIndex = 4
	tag.Parent = box

	local hit = Instance.new("TextButton")
	hit.Size = UDim2.new(1, 0, 1, 0)
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.ZIndex = 5
	hit.Parent = box

	objects[id] = {
		frame = box,
		ring = ring,
		ringStroke = ringStroke,
		stroke = stroke,
		tag = tag,
		data = {
			id = id,
			shape = "Kotak",
			alamat = alamat,
			kodeAlamat = kode,
			kategori = kat,
			diameter = diam,
			rotasi = rot
		}
	}

	hit.MouseButton1Click:Connect(function()
		toggleSelect(id)
	end)

	return id
end

local function moveSelectedBy(dx, dy, rotDelta, diamDelta)
	for id in pairs(selectedIds) do
		local it = objects[id]
		if it then
			local nx = math.clamp(it.frame.Position.X.Offset + dx, 0, math.max(0, canvasSettings.panjang - it.frame.Size.X.Offset))
			local ny = math.clamp(it.frame.Position.Y.Offset + dy, 0, math.max(0, canvasSettings.lebar - it.frame.Size.Y.Offset))
			it.frame.Position = UDim2.new(0, nx, 0, ny)
			if rotDelta ~= 0 then
				it.data.rotasi = (it.data.rotasi + rotDelta) % 360
				it.frame.Rotation = it.data.rotasi
			end
			if diamDelta ~= 0 then
				it.data.diameter = math.clamp(it.data.diameter + diamDelta, 20, 1500)
			end
			syncRing(it)
		end
	end
	updateDistanceReadout()
end

for _, m in ipairs(moveDefs) do
	m.button.MouseButton1Click:Connect(function()
		local step = canvasSettings.jarakLangkah
		moveSelectedBy(m.mx * step, m.my * step, m.rot, m.dDelta)
	end)
end

local analogDir = Vector2.zero
local analogActive = false

analogKnob.MouseButton1Down:Connect(function()
	analogActive = true
end)

analogPad.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		analogActive = false
		analogDir = Vector2.zero
		analogKnob.Position = UDim2.new(0.5, -15, 0.5, -15)
	end
end)

analogPad.InputChanged:Connect(function(input)
	if analogActive and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
		local center = analogPad.AbsolutePosition + (analogPad.AbsoluteSize * 0.5)
		local offset = Vector2.new(input.Position.X - center.X, input.Position.Y - center.Y)
		local clamped = Vector2.new(math.clamp(offset.X, -45, 45), math.clamp(offset.Y, -10, 10))
		analogKnob.Position = UDim2.new(0.5, clamped.X - 15, 0.5, clamped.Y - 15)
		analogDir = Vector2.new(clamped.X / 45, clamped.Y / 10)
	end
end)

analogRotLeft.MouseButton1Click:Connect(function()
	moveSelectedBy(0, 0, -15, 0)
end)

analogRotRight.MouseButton1Click:Connect(function()
	moveSelectedBy(0, 0, 15, 0)
end)

RunService.Heartbeat:Connect(function(dt)
	if analogActive and analogDir.Magnitude > 0.1 then
		local speed = canvasSettings.jarakLangkah * 4 * dt
		moveSelectedBy(analogDir.X * speed, analogDir.Y * speed, 0, 0)
	end
end)

objBtn.MouseButton1Click:Connect(function()
	shapePanel.Visible = not shapePanel.Visible
end)

kotakBtn.MouseButton1Click:Connect(function()
	local newId = spawnObj(nil)
	rebuildListObj()
	selectedIds = { [newId] = true }
	refreshSelection()
end)

listObjBtn.MouseButton1Click:Connect(function()
	listObjPanel.Visible = not listObjPanel.Visible
	rebuildListObj()
end)

dataObjBtn.MouseButton1Click:Connect(function()
	dataObjPanel.Visible = not dataObjPanel.Visible
	refreshSelection()
end)

applyDataBtn.MouseButton1Click:Connect(function()
	local w = tonumber(widthBox.Text)
	local h = tonumber(heightBox.Text)
	local d = tonumber(diameterBox.Text)
	local rStr, gStr, bStr = string.match(colorBox.Text, "^%s*(%d+)%s*,%s*(%d+)%s*,%s*(%d+)%s*$")
	local r, g, b = tonumber(rStr), tonumber(gStr), tonumber(bStr)

	for id in pairs(selectedIds) do
		local it = objects[id]
		if it then
			if w then
				it.frame.Size = UDim2.new(0, math.clamp(w, 20, 600), 0, it.frame.Size.Y.Offset)
			end
			if h then
				it.frame.Size = UDim2.new(0, it.frame.Size.X.Offset, 0, math.clamp(h, 20, 600))
			end
			if d then
				it.data.diameter = math.clamp(d, 20, 1500)
			end
			if r and g and b then
				local col = Color3.fromRGB(math.clamp(r, 0, 255), math.clamp(g, 0, 255), math.clamp(b, 0, 255))
				it.frame.BackgroundColor3 = col
				it.ring.BackgroundColor3 = col
				it.ringStroke.Color = col
			end
			syncRing(it)
		end
	end
	rebuildListObj()
	updateDistanceReadout()
end)

delBtn.MouseButton1Click:Connect(function()
	for id in pairs(selectedIds) do
		local it = objects[id]
		if it then
			it.frame:Destroy()
			it.ring:Destroy()
			objects[id] = nil
		end
		selectedIds[id] = nil
	end
	rebuildListObj()
	refreshSelection()
end)

resetBtn.MouseButton1Click:Connect(function()
	for id, it in pairs(objects) do
		it.frame:Destroy()
		it.ring:Destroy()
		objects[id] = nil
	end
	selectedIds = {}
	counter = 0
	rebuildListObj()
	refreshSelection()
end)

local function serializeObjects()
	local out = {}
	for _, it in pairs(objects) do
		table.insert(out, {
			id = it.data.id,
			shape = it.data.shape,
			alamat = it.data.alamat,
			kodeAlamat = it.data.kodeAlamat,
			kategori = it.data.kategori,
			x = math.floor(it.frame.Position.X.Offset),
			y = math.floor(it.frame.Position.Y.Offset),
			panjang = math.floor(it.frame.Size.X.Offset),
			lebar = math.floor(it.frame.Size.Y.Offset),
			diameter = math.floor(it.data.diameter),
			rotasi = it.data.rotasi,
			warna = {
				math.floor(it.frame.BackgroundColor3.R * 255),
				math.floor(it.frame.BackgroundColor3.G * 255),
				math.floor(it.frame.BackgroundColor3.B * 255)
			}
		})
	end
	return out
end

local function loadObjects(list)
	for id, it in pairs(objects) do
		it.frame:Destroy()
		it.ring:Destroy()
		objects[id] = nil
	end
	selectedIds = {}
	counter = 0
	for _, item in ipairs(list or {}) do
		spawnObj(item)
	end
	rebuildListObj()
	refreshSelection()
end

local settingPage = Instance.new("ScrollingFrame")
settingPage.Size = UDim2.new(1, 0, 1, 0)
settingPage.BackgroundColor3 = Color3.fromRGB(24, 28, 35)
settingPage.BorderSizePixel = 0
settingPage.ScrollBarThickness = 3
settingPage.CanvasSize = UDim2.new(0, 0, 0, 390)
settingPage.Parent = pages["Setting"]
Instance.new("UICorner", settingPage).CornerRadius = UDim.new(0, 8)

local function makeSetField(lblTxt, val, yPos)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(0.48, 0, 0, 28)
	l.Position = UDim2.new(0, 10, 0, yPos)
	l.BackgroundTransparency = 1
	l.Text = lblTxt
	l.TextColor3 = Color3.fromRGB(225, 232, 242)
	l.TextSize = 11
	l.Font = Enum.Font.GothamBold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = settingPage

	local b = Instance.new("TextBox")
	b.Size = UDim2.new(0.46, 0, 0, 28)
	b.Position = UDim2.new(0.51, 0, 0, yPos)
	b.BackgroundColor3 = Color3.fromRGB(16, 19, 24)
	b.Text = tostring(val)
	b.TextColor3 = Color3.fromRGB(245, 248, 252)
	b.TextSize = 12
	b.Font = Enum.Font.Gotham
	b.BorderSizePixel = 0
	b.Parent = settingPage
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	return b
end

local pBox = makeSetField("Panjang Peta", canvasSettings.panjang, 10)
local lBox = makeSetField("Lebar Peta", canvasSettings.lebar, 44)
local tBox = makeSetField("Tinggi Peta", canvasSettings.tinggi, 78)
local sBox = makeSetField("Skala Peta", canvasSettings.skala, 112)
local trBox = makeSetField("Transparan (0-0.9)", canvasSettings.transparan, 146)
local jrBox = makeSetField("Jarak Langkah", canvasSettings.jarakLangkah, 180)
local dmBox = makeSetField("Diameter Default", canvasSettings.diameterDefault, 214)
local slBox = makeSetField("Slot Aktif", canvasSettings.slotTerpilih, 248)

local luasLbl = Instance.new("TextLabel")
luasLbl.Size = UDim2.new(1, -20, 0, 28)
luasLbl.Position = UDim2.new(0, 10, 0, 282)
luasLbl.BackgroundColor3 = Color3.fromRGB(18, 22, 28)
luasLbl.Text = string.format("Luas: %d | Jarak: %d | Diameter: %d", canvasSettings.panjang * canvasSettings.lebar, canvasSettings.jarakLangkah, canvasSettings.diameterDefault)
luasLbl.TextColor3 = Color3.fromRGB(130, 225, 175)
luasLbl.TextSize = 11
luasLbl.Font = Enum.Font.GothamBold
luasLbl.Parent = settingPage
Instance.new("UICorner", luasLbl).CornerRadius = UDim.new(0, 6)

local modeToggleBtn = Instance.new("TextButton")
modeToggleBtn.Size = UDim2.new(1, -20, 0, 32)
modeToggleBtn.Position = UDim2.new(0, 10, 0, 316)
modeToggleBtn.BackgroundColor3 = Color3.fromRGB(48, 56, 72)
modeToggleBtn.Text = "Kontrol: Tombol (Tap ke Analog)"
modeToggleBtn.TextColor3 = Color3.fromRGB(245, 248, 252)
modeToggleBtn.TextSize = 11
modeToggleBtn.Font = Enum.Font.GothamBold
modeToggleBtn.BorderSizePixel = 0
modeToggleBtn.Parent = settingPage
Instance.new("UICorner", modeToggleBtn).CornerRadius = UDim.new(0, 6)

local function applyControlModeUI()
	local isAnalog = (canvasSettings.modeKontrol == "Analog")
	tombolModeFrame.Visible = not isAnalog
	analogModeFrame.Visible = isAnalog
	modeToggleBtn.Text = isAnalog and "Kontrol: Analog (Tap ke Tombol)" or "Kontrol: Tombol (Tap ke Analog)"
	modeToggleBtn.BackgroundColor3 = isAnalog and Color3.fromRGB(58, 125, 92) or Color3.fromRGB(48, 56, 72)
end

modeToggleBtn.MouseButton1Click:Connect(function()
	canvasSettings.modeKontrol = (canvasSettings.modeKontrol == "Tombol") and "Analog" or "Tombol"
	applyControlModeUI()
end)

local saveSetBtn = Instance.new("TextButton")
saveSetBtn.Size = UDim2.new(1, -20, 0, 34)
saveSetBtn.Position = UDim2.new(0, 10, 0, 354)
saveSetBtn.BackgroundColor3 = Color3.fromRGB(64, 118, 224)
saveSetBtn.Text = "Simpan Pengaturan"
saveSetBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
saveSetBtn.TextSize = 12
saveSetBtn.Font = Enum.Font.GothamBold
saveSetBtn.BorderSizePixel = 0
saveSetBtn.Parent = settingPage
Instance.new("UICorner", saveSetBtn).CornerRadius = UDim.new(0, 6)

local function syncSettings()
	pBox.Text = tostring(canvasSettings.panjang)
	lBox.Text = tostring(canvasSettings.lebar)
	tBox.Text = tostring(canvasSettings.tinggi)
	sBox.Text = tostring(canvasSettings.skala)
	trBox.Text = tostring(canvasSettings.transparan)
	jrBox.Text = tostring(canvasSettings.jarakLangkah)
	dmBox.Text = tostring(canvasSettings.diameterDefault)
	slBox.Text = tostring(canvasSettings.slotTerpilih)
	canvasArea.CanvasSize = UDim2.new(0, canvasSettings.panjang * canvasSettings.skala, 0, canvasSettings.lebar * canvasSettings.skala)
	luasLbl.Text = string.format(
		"Luas: %d | Jarak: %d | Diameter: %d",
		math.floor(canvasSettings.panjang * canvasSettings.lebar),
		canvasSettings.jarakLangkah,
		canvasSettings.diameterDefault
	)
	applyControlModeUI()
	for _, it in pairs(objects) do
		it.frame.BackgroundTransparency = canvasSettings.transparan
	end
end

saveSetBtn.MouseButton1Click:Connect(function()
	canvasSettings.panjang = math.clamp(tonumber(pBox.Text) or canvasSettings.panjang, 200, 3000)
	canvasSettings.lebar = math.clamp(tonumber(lBox.Text) or canvasSettings.lebar, 200, 3000)
	canvasSettings.tinggi = math.clamp(tonumber(tBox.Text) or canvasSettings.tinggi, 10, 1000)
	canvasSettings.skala = math.clamp(tonumber(sBox.Text) or canvasSettings.skala, 0.2, 10)
	canvasSettings.transparan = math.clamp(tonumber(trBox.Text) or canvasSettings.transparan, 0, 0.9)
	canvasSettings.jarakLangkah = math.clamp(tonumber(jrBox.Text) or canvasSettings.jarakLangkah, 5, 500)
	canvasSettings.diameterDefault = math.clamp(tonumber(dmBox.Text) or canvasSettings.diameterDefault, 20, 1500)
	if slBox.Text ~= "" then
		canvasSettings.slotTerpilih = slBox.Text
	end
	syncSettings()
end)

local prevScroll = Instance.new("ScrollingFrame")
prevScroll.Size = UDim2.new(1, 0, 1, 0)
prevScroll.BackgroundColor3 = Color3.fromRGB(15, 18, 23)
prevScroll.BorderSizePixel = 0
prevScroll.ScrollBarThickness = 4
prevScroll.Parent = pages["Preview"]
Instance.new("UICorner", prevScroll).CornerRadius = UDim.new(0, 8)

refreshPreview = function()
	for _, ch in ipairs(prevScroll:GetChildren()) do
		if ch:IsA("Frame") then
			ch:Destroy()
		end
	end
	local s = canvasSettings.skala
	prevScroll.CanvasSize = UDim2.new(0, (canvasSettings.panjang * s) + 40, 0, (canvasSettings.lebar * s) + 40)
	for _, obj in ipairs(serializeObjects()) do
		local cFrame = Instance.new("Frame")
		cFrame.Size = UDim2.new(0, obj.diameter * s, 0, obj.diameter * s)
		cFrame.Position = UDim2.new(0, (obj.x + (obj.panjang * 0.5) - (obj.diameter * 0.5)) * s, 0, (obj.y + (obj.lebar * 0.5) - (obj.diameter * 0.5)) * s)
		cFrame.BackgroundColor3 = Color3.fromRGB(obj.warna[1], obj.warna[2], obj.warna[3])
		cFrame.BackgroundTransparency = 0.65
		cFrame.BorderSizePixel = 0
		cFrame.Parent = prevScroll
		Instance.new("UICorner", cFrame).CornerRadius = UDim.new(1, 0)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text = string.format("%s (%s)\nD:%d", obj.alamat, obj.id, obj.diameter)
		lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		lbl.TextSize = 10
		lbl.Font = Enum.Font.GothamBold
		lbl.TextWrapped = true
		lbl.Parent = cFrame
	end
end

local slotPage = pages["Slot"]
local slotListScroll = Instance.new("ScrollingFrame")
slotListScroll.Size = UDim2.new(0.45, -4, 1, 0)
slotListScroll.BackgroundColor3 = Color3.fromRGB(24, 28, 35)
slotListScroll.BorderSizePixel = 0
slotListScroll.ScrollBarThickness = 3
slotListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
slotListScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
slotListScroll.Parent = slotPage
Instance.new("UICorner", slotListScroll).CornerRadius = UDim.new(0, 8)

local slotListLayout = Instance.new("UIListLayout")
slotListLayout.Padding = UDim.new(0, 5)
slotListLayout.Parent = slotListScroll

local slotPad = Instance.new("UIPadding")
slotPad.PaddingTop = UDim.new(0, 6)
slotPad.PaddingBottom = UDim.new(0, 6)
slotPad.PaddingLeft = UDim.new(0, 6)
slotPad.PaddingRight = UDim.new(0, 6)
slotPad.Parent = slotListScroll

local ioPanel = Instance.new("Frame")
ioPanel.Size = UDim2.new(0.55, -2, 1, 0)
ioPanel.Position = UDim2.new(0.45, 2, 0, 0)
ioPanel.BackgroundColor3 = Color3.fromRGB(24, 28, 35)
ioPanel.BorderSizePixel = 0
ioPanel.Parent = slotPage
Instance.new("UICorner", ioPanel).CornerRadius = UDim.new(0, 8)

local exportBtn = Instance.new("TextButton")
exportBtn.Size = UDim2.new(0.5, -8, 0, 32)
exportBtn.Position = UDim2.new(0, 6, 0, 6)
exportBtn.BackgroundColor3 = Color3.fromRGB(52, 145, 98)
exportBtn.Text = "Ekspor"
exportBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
exportBtn.TextSize = 11
exportBtn.Font = Enum.Font.GothamBold
exportBtn.BorderSizePixel = 0
exportBtn.Parent = ioPanel
Instance.new("UICorner", exportBtn).CornerRadius = UDim.new(0, 6)

local importBtn = Instance.new("TextButton")
importBtn.Size = UDim2.new(0.5, -8, 0, 32)
importBtn.Position = UDim2.new(0.5, 2, 0, 6)
importBtn.BackgroundColor3 = Color3.fromRGB(64, 118, 224)
importBtn.Text = "Import"
importBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
importBtn.TextSize = 11
importBtn.Font = Enum.Font.GothamBold
importBtn.BorderSizePixel = 0
importBtn.Parent = ioPanel
Instance.new("UICorner", importBtn).CornerRadius = UDim.new(0, 6)

local jsonBox = Instance.new("TextBox")
jsonBox.Size = UDim2.new(1, -12, 1, -46)
jsonBox.Position = UDim2.new(0, 6, 0, 42)
jsonBox.BackgroundColor3 = Color3.fromRGB(15, 18, 23)
jsonBox.Text = ""
jsonBox.PlaceholderText = "JSON peta..."
jsonBox.TextColor3 = Color3.fromRGB(215, 235, 225)
jsonBox.TextSize = 10
jsonBox.Font = Enum.Font.Code
jsonBox.MultiLine = true
jsonBox.ClearTextOnFocus = false
jsonBox.TextXAlignment = Enum.TextXAlignment.Left
jsonBox.TextYAlignment = Enum.TextYAlignment.Top
jsonBox.TextWrapped = true
jsonBox.BorderSizePixel = 0
jsonBox.Parent = ioPanel
Instance.new("UICorner", jsonBox).CornerRadius = UDim.new(0, 6)

local function buildExportPayload()
	local nodes = {}
	for _, o in ipairs(serializeObjects()) do
		table.insert(nodes, {
			id = o.id,
			shape = o.shape,
			address = {
				label = o.alamat,
				code = o.kodeAlamat,
				category = o.kategori
			},
			metrics = {
				x = o.x,
				y = o.y,
				width = o.panjang,
				depth = o.lebar,
				diameter = o.diameter,
				radius = o.diameter * 0.5,
				stepDistance = canvasSettings.jarakLangkah,
				rotation = o.rotasi
			},
			style = {
				color = { r = o.warna[1], g = o.warna[2], b = o.warna[3] },
				transparency = canvasSettings.transparan
			}
		})
	end
	return {
		source = "CanvasMaps",
		format = "ClarityMaps",
		version = "2.0",
		slot = canvasSettings.slotTerpilih,
		map = {
			width = canvasSettings.panjang,
			depth = canvasSettings.lebar,
			height = canvasSettings.tinggi,
			scale = canvasSettings.skala,
			transparency = canvasSettings.transparan,
			stepDistance = canvasSettings.jarakLangkah,
			defaultDiameter = canvasSettings.diameterDefault,
			controlMode = canvasSettings.modeKontrol
		},
		nodes = nodes
	}
end

local function importPayload(raw)
	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not ok or type(decoded) ~= "table" or decoded.format ~= "ClarityMaps" then
		return
	end
	local m = decoded.map or {}
	canvasSettings.panjang = tonumber(m.width) or canvasSettings.panjang
	canvasSettings.lebar = tonumber(m.depth) or canvasSettings.lebar
	canvasSettings.tinggi = tonumber(m.height) or canvasSettings.tinggi
	canvasSettings.skala = tonumber(m.scale) or canvasSettings.skala
	canvasSettings.transparan = tonumber(m.transparency) or canvasSettings.transparan
	canvasSettings.jarakLangkah = tonumber(m.stepDistance) or canvasSettings.jarakLangkah
	canvasSettings.diameterDefault = tonumber(m.defaultDiameter) or canvasSettings.diameterDefault
	canvasSettings.modeKontrol = m.controlMode or canvasSettings.modeKontrol
	canvasSettings.slotTerpilih = decoded.slot or canvasSettings.slotTerpilih

	local loaded = {}
	for _, n in ipairs(decoded.nodes or {}) do
		local addr = n.address or {}
		local met = n.metrics or {}
		local st = n.style or {}
		local col = st.color or {}
		table.insert(loaded, {
			id = n.id,
			shape = n.shape or "Kotak",
			alamat = addr.label or "Belum Ditandai",
			kodeAlamat = addr.code or "NONE",
			kategori = addr.category or "Umum",
			x = tonumber(met.x) or 0,
			y = tonumber(met.y) or 0,
			panjang = tonumber(met.width) or 64,
			lebar = tonumber(met.depth) or 64,
			diameter = tonumber(met.diameter) or canvasSettings.diameterDefault,
			rotasi = tonumber(met.rotation) or 0,
			warna = { tonumber(col.r) or 85, tonumber(col.g) or 130, tonumber(col.b) or 210 }
		})
	end

	syncSettings()
	loadObjects(loaded)
	savedSlots[canvasSettings.slotTerpilih] = {
		nama = canvasSettings.slotTerpilih,
		settings = table.clone(canvasSettings),
		objects = loaded
	}
	rebuildSlotList()
end

rebuildSlotList = function()
	for _, ch in ipairs(slotListScroll:GetChildren()) do
		if ch:IsA("Frame") then
			ch:Destroy()
		end
	end
	for sName, sData in pairs(savedSlots) do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 56)
		row.BackgroundColor3 = (sName == canvasSettings.slotTerpilih) and Color3.fromRGB(38, 52, 78) or Color3.fromRGB(34, 39, 49)
		row.BorderSizePixel = 0
		row.Parent = slotListScroll
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -10, 0, 20)
		lbl.Position = UDim2.new(0, 6, 0, 3)
		lbl.BackgroundTransparency = 1
		lbl.Text = string.format("%s (%d)", sName, #(sData.objects or {}))
		lbl.TextColor3 = Color3.fromRGB(240, 244, 250)
		lbl.TextSize = 11
		lbl.Font = Enum.Font.GothamBold
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = row

		local loadB = Instance.new("TextButton")
		loadB.Size = UDim2.new(1, -12, 0, 24)
		loadB.Position = UDim2.new(0, 6, 0, 27)
		loadB.BackgroundColor3 = Color3.fromRGB(64, 118, 224)
		loadB.Text = "Muat"
		loadB.TextColor3 = Color3.fromRGB(255, 255, 255)
		loadB.TextSize = 11
		loadB.Font = Enum.Font.GothamBold
		loadB.BorderSizePixel = 0
		loadB.Parent = row
		Instance.new("UICorner", loadB).CornerRadius = UDim.new(0, 5)

		loadB.MouseButton1Click:Connect(function()
			canvasSettings.slotTerpilih = sName
			if sData.settings then
				for k, v in pairs(sData.settings) do
					canvasSettings[k] = v
				end
			end
			syncSettings()
			loadObjects(sData.objects)
			rebuildSlotList()
		end)
	end
end

saveBtn.MouseButton1Click:Connect(function()
	savedSlots[canvasSettings.slotTerpilih] = {
		nama = canvasSettings.slotTerpilih,
		settings = table.clone(canvasSettings),
		objects = serializeObjects()
	}
end)

saveSlotBtn.MouseButton1Click:Connect(function()
	local idx = 1
	while savedSlots["Slot_" .. tostring(idx)] do
		idx += 1
	end
	local name = "Slot_" .. tostring(idx)
	canvasSettings.slotTerpilih = name
	savedSlots[name] = {
		nama = name,
		settings = table.clone(canvasSettings),
		objects = serializeObjects()
	}
	rebuildSlotList()
end)

exportBtn.MouseButton1Click:Connect(function()
	local enc = HttpService:JSONEncode(buildExportPayload())
	jsonBox.Text = enc
	if setclipboard then
		pcall(setclipboard, enc)
	end
end)

importBtn.MouseButton1Click:Connect(function()
	importPayload(jsonBox.Text)
end)

local isMin = false
local fullSz = mainPanel.Size
local minSz = UDim2.new(0.94, 0, 0, 38)

minBtn.MouseButton1Click:Connect(function()
	isMin = not isMin
	navBar.Visible = not isMin
	pageHolder.Visible = not isMin
	TweenService:Create(mainPanel, TweenInfo.new(0.16), { Size = isMin and minSz or fullSz }):Play()
	minBtn.Text = isMin and "+" or "-"
end)

closeBtn.MouseButton1Click:Connect(function()
	screenGui:Destroy()
end)

syncSettings()
rebuildSlotList()
