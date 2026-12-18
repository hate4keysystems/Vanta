-- MM2 menu. Opens when you run it. Keybinds start empty.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local VirtualUser = game:GetService("VirtualUser")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local localPlayer = Players.LocalPlayer
local sharedEnv = {}
if typeof(getgenv) == "function" then
	local ok, env = pcall(getgenv)
	if ok and type(env) == "table" then
		sharedEnv = env
	end
end
if sharedEnv.MM2UserId == localPlayer.UserId and typeof(sharedEnv.MM2Unload) == "function" then
	pcall(sharedEnv.MM2Unload)
end
local camera = workspace.CurrentCamera

local flags = { aimbot = false, autoshoot = false, flight = false, farm = false, esp = false, fling = false, noclip = false, speed = false, infjump = false, clicktp = false, fullbright = false, antiafk = false }
local options = { flySpeed = 55, farmDepth = 3, farmSpeed = 36, walkSpeed = 28, farmFull = "fling" }
local keybinds = { menu = Enum.KeyCode.RightShift, aimbot = nil, autoshoot = nil, flight = nil, farm = nil, esp = nil, fling = nil }

local keyNames = {
	[Enum.KeyCode.RightShift] = "Right Shift",
	[Enum.KeyCode.LeftShift] = "Left Shift",
	[Enum.KeyCode.LeftControl] = "Left Ctrl",
	[Enum.KeyCode.RightControl] = "Right Ctrl",
	[Enum.KeyCode.Space] = "Space",
}

local function keyText(key)
	if not key then
		return "None"
	end
	return keyNames[key] or key.Name
end

local espByPlayer = {}
local toggleViews = {}
local connections = {}
local unloaded = false
local flinging = false
local flingCancel = false
local shooting = false
local listening = nil
local activeSlider = nil
local farmClock = os.clock()
local farmLookY = nil
local aimDistance = 0.5
local selectedId = nil

local function track(signal, callback)
	local connection = signal:Connect(callback)
	table.insert(connections, connection)
	return connection
end

local guiParent = localPlayer:WaitForChild("PlayerGui")
if typeof(gethui) == "function" then
	local ok, hidden = pcall(gethui)
	if ok and hidden then
		guiParent = hidden
	end
end

local screen = Instance.new("ScreenGui")
screen.Name = "MM2Menu"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.DisplayOrder = 999
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Parent = guiParent

local function corner(parent, radius)
	local uiCorner = Instance.new("UICorner")
	uiCorner.CornerRadius = UDim.new(0, radius)
	uiCorner.Parent = parent
end

local function stroke(parent, transparency)
	local uiStroke = Instance.new("UIStroke")
	uiStroke.Color = Color3.fromRGB(255, 255, 255)
	uiStroke.Transparency = transparency or 0.88
	uiStroke.Thickness = 1
	uiStroke.Parent = parent
end

local arrayList = Instance.new("Frame")
arrayList.Name = "ArrayList"
arrayList.AnchorPoint = Vector2.new(1, 0)
arrayList.Position = UDim2.new(1, -16, 0, 10)
arrayList.Size = UDim2.fromOffset(0, 0)
arrayList.AutomaticSize = Enum.AutomaticSize.XY
arrayList.BackgroundTransparency = 1
arrayList.ZIndex = 20
arrayList.Parent = screen

local arrayLayout = Instance.new("UIListLayout")
arrayLayout.Padding = UDim.new(0, 4)
arrayLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
arrayLayout.SortOrder = Enum.SortOrder.LayoutOrder
arrayLayout.Parent = arrayList

local theme = {
	base = Color3.fromRGB(0, 0, 0),
	surface = Color3.fromRGB(255, 255, 255),
	well = Color3.fromRGB(0, 0, 0),
	button = Color3.fromRGB(55, 55, 55),
	accent = Color3.fromRGB(255, 255, 255),
	text = Color3.fromRGB(255, 255, 255),
	subtle = Color3.fromRGB(194, 194, 194),
}

local function block(parent, x, y, width, height, color, radius)
	local box = Instance.new("Frame")
	box.Position = UDim2.fromOffset(x, y)
	box.Size = UDim2.fromOffset(width, height)
	box.BorderSizePixel = 0
	box.BackgroundColor3 = color
	box.Parent = parent
	if radius then corner(box, radius) end
	return box
end

local function caption(parent, text, x, y, width, height, size, color)
	local label = Instance.new("TextLabel")
	label.Position = UDim2.fromOffset(x, y)
	label.Size = UDim2.fromOffset(width, height)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.TextSize = size
	label.Text = text
	label.Parent = parent
	return label
end

-- Cosmetic profiles are independent of module flags and menu bindings.
-- R15 bundle clips from https://create.roblox.com/docs/animation/using
-- Run, walk, jump, three idle variants, fall, swim, swim idle, climb.
local packs = {
	{ "Original" },
	{ "Vampire", 1083462077, 1083473930, 1083455352, 1083445855, 1083450166, 1088037547, 1083443587, 1083464683, 1083467779, 1083439238 },
	{ "Toy", 782842708, 782843345, 782847020, 782841498, 782845736, 980952228, 782846423, 782844582, 782845186, 782843869 },
	{ "Werewolf", 1083216690, 1083178339, 1083218792, 1083195517, 1083214717, 1099492820, 1083189019, 1083222527, 1083225406, 1083182000 },
	{ "Zombie", 616163682, 616168032, 616161997, 616158929, 616160636, 885545458, 616157476, 616165109, 616166655, 616156119 },
	{ "Ninja", 656118852, 656121766, 656117878, 656117400, 656118341, 886742569, 656115606, 656119721, 656121397, 656114359 },
	{ "Mage", 707861613, 707897309, 707853694, 707742142, 707855907, 885508740, 707829716, 707876443, 707894699, 707826056 },
	{ "Knight", 657564596, 657552124, 658409194, 657595757, 657568135, 885499184, 657600338, 657560551, 657557095, 658360781 },
	{ "Pirate", 750783738, 750785693, 750782230, 750781874, 750782770, 885515365, 750780242, 750784579, 750785176, 750779899 },
	{ "Levitation", 616010382, 616013216, 616008936, 616006778, 616008087, 886862142, 616005863, 616011509, 616012453, 616003713 },
	{ "Stylish", 616140816, 616146177, 616139451, 616136790, 616138447, 886888594, 616134815, 616143378, 616144772, 616133594 },
	{ "Robot", 616091570, 616095330, 616090535, 616088211, 616089559, 885531463, 616087089, 616092998, 616094091, 616086039 },
	{ "Superhero", 616117076, 616122287, 616115533, 616111295, 616113536, 885535855, 616108001, 616119360, 616120861, 616104706 },
	{ "Rthro", 2510198475, 2510202577, 2510197830, 2510197257, 2510196951, 3711062489, 2510195892, 2510199791, 2510201162, 2510192778 },
	{ "Astronaut", 891636393, 891636393, 891627522, 891621366, 891633237, 1047759695, 891617961, 891639666, 891663592, 891609353 },
	{ "Elder", 845386501, 845403856, 845398858, 845397899, 845400520, 901160519, 845396048, 845401742, 845403127, 845392038 },
}
local function profilePack(raw)
	-- Older profiles used the order of the original six-pack picker.
	local old = { "Original", "Ninja", "Robot", "Stylish", "Levitation", "Bubbly", "Cartoony" }
	local name = raw.packName or old[raw.pack]
	for i, pack in packs do
		if name == pack[1] then return i end
	end
	return 1
end

local function loadStudio()
	local filename = "mm2_style_" .. localPlayer.UserId .. ".json"
	local defaults = {
		grade = 1, sky = 1, pack = 1, trail = 1, fov = 0, scale = 100, opacity = 81,
		blur = false, cinema = false, boost = false, clean = false, meter = false,
		private = false, notices = true, volume = 30,
		specter = 1, prints = 1, finder = 1, obit = 1,
	}
	local bounds = { grade = {1, 4}, sky = {1, 5}, trail = {1, 4},
		specter = {1, 4}, prints = {1, 4}, finder = {1, 4}, obit = {1, 4},
		fov = {0, 100}, scale = {70, 125}, opacity = {55, 100}, volume = {0, 100} }
	local stored = sharedEnv[filename]
	if type(stored) ~= "table" and typeof(readfile) == "function" then
		local ok, value = pcall(function() return HttpService:JSONDecode(readfile(filename)) end)
		if ok then stored = value end
	end
	if type(stored) ~= "table" then stored = {} end
	local data = { slots = {}, selected = 1, favorites = {}, pins = {} }
	for i = 1, 3 do
		local slot = table.clone(defaults)
		local raw = type(stored.slots) == "table" and stored.slots[i]
		if type(raw) == "table" then
			for key, value in defaults do
				local v = raw[key]
				if type(v) == "boolean" and type(value) == "boolean" then
					slot[key] = v
				elseif bounds[key] and type(v) == "number" and v == v then
					slot[key] = math.clamp(math.floor(v), bounds[key][1], bounds[key][2])
				end
			end
			slot.pack = profilePack(raw)
			if slot.fov < 45 then slot.fov = 0 end
		end
		if stored.selected == i then data.selected = i end
		data.slots[i] = slot
		local fav = type(stored.favorites) == "table" and stored.favorites[i]
		if type(fav) == "table" and type(fav.id) == "string" and fav.id:match("^[1-9]%d*$")
			and #fav.id <= 16 and tonumber(fav.id) <= 9007199254740991 then
			table.insert(data.favorites, { id = fav.id, catalog = fav.catalog == true,
				name = if type(fav.name) == "string" and #fav.name <= 160 then fav.name else fav.id })
		end
	end
	if type(stored.pins) == "table" then
		for key, pinned in stored.pins do
			if defaults[key] ~= nil and pinned == true then data.pins[key] = true end
		end
	end
	local ui = { data = data, prefs = data.slots[data.selected], defaults = defaults, filters = {} }
	function ui.save()
		for _, slot in data.slots do slot.packName = packs[slot.pack][1] end
		sharedEnv[filename] = data
		if typeof(writefile) ~= "function" then return false end
		return pcall(function() writefile(filename, HttpService:JSONEncode(data)) end)
	end
	local aliases = {}
	local nextId = 0
	function ui.name(player)
		if not ui.prefs.private then return player.DisplayName end
		if not aliases[player.UserId] then
			nextId += 1
			aliases[player.UserId] = string.format("Player %02d", nextId)
		end
		return aliases[player.UserId]
	end
	function ui.playerQuery(player)
		return string.lower(if ui.prefs.private then ui.name(player) else player.Name .. " " .. player.DisplayName)
	end
	return ui
end
local studio = loadStudio()

local holder = block(screen, 0, 0, 560, 410, theme.base)
holder.Name = "Holder"
holder.AnchorPoint = Vector2.new(0.5, 0.5)
holder.Position = UDim2.fromScale(0.5, 0.5)
holder.BackgroundTransparency = 1

local menuScale = Instance.new("UIScale")
menuScale.Parent = holder
local function fitMenu()
	local size = screen.AbsoluteSize
	local width = holder.Size.X.Offset
	menuScale.Scale = math.clamp(math.min((size.X - 24) / width, (size.Y - 24) / 410), 0.1, studio.prefs.scale / 100)
	local roomX = math.max(0, (size.X - width * menuScale.Scale) / 2)
	local roomY = math.max(0, (size.Y - 410 * menuScale.Scale) / 2)
	local pos = holder.Position
	holder.Position = UDim2.new(0.5, math.clamp(pos.X.Offset, -roomX, roomX), 0.5, math.clamp(pos.Y.Offset, -roomY, roomY))
end
track(screen:GetPropertyChangedSignal("AbsoluteSize"), fitMenu)
fitMenu()

local frame = block(holder, 0, 0, 560, 410, theme.base, 24)
frame.Name = "Menu"
frame.BackgroundTransparency = (100 - studio.prefs.opacity) / 100
stroke(frame, 0.79)
block(frame, 24, 63, 512, 1, theme.text).BackgroundTransparency = 0.83

-- Drag from the top edge. A tap on the grip also toggles on touch screens.
local dragBar = Instance.new("TextButton")
dragBar.Name = "Drag"
dragBar.Size = UDim2.fromOffset(560, 22)
dragBar.BackgroundTransparency = 1
dragBar.Text = ""
dragBar.Parent = frame
block(dragBar, 259, 10, 42, 3, theme.text, 2).BackgroundTransparency = 0.55

local touchGrip = Instance.new("TextButton")
touchGrip.Name = "TouchGrip"
touchGrip.AnchorPoint = Vector2.new(0.5, 1)
touchGrip.Position = UDim2.fromScale(0.5, 1)
touchGrip.Size = UDim2.fromOffset(106, 42)
touchGrip.BackgroundTransparency = 1
touchGrip.Text = ""
touchGrip.Visible = false
touchGrip.Parent = screen
stroke(block(touchGrip, 29, 21, 48, 5, theme.base, 3), 0.28)

local function setMenuVisible(visible)
	if studio.animateMenu then studio.animateMenu(visible) else holder.Visible = visible end
	touchGrip.Visible = not visible and UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	activeSlider = nil
end
track(touchGrip.Activated, function() setMenuVisible(true) end)

-- Keep search reachable even when the content is scrolled.
local search = Instance.new("TextBox")
search.Name = "GlobalSearch"
search.Position = UDim2.fromOffset(323, 23)
search.Size = UDim2.fromOffset(215, 33)
search.BackgroundColor3 = theme.text
search.BackgroundTransparency = 0.91
search.BorderSizePixel = 0
search.ClearTextOnFocus = false
search.Font = Enum.Font.Gotham
search.PlaceholderText = "Search all modules"
search.PlaceholderColor3 = theme.subtle
search.Text = ""
search.TextColor3 = theme.text
search.TextSize = 13
search.TextXAlignment = Enum.TextXAlignment.Left
search.Parent = frame
corner(search, 12)
do
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 31)
	pad.PaddingRight = UDim.new(0, 32)
	pad.Parent = search
	local ring = block(frame, 334, 33, 10, 10, theme.text, 5)
	ring.BackgroundTransparency = 1
	stroke(ring, 0.22)
	block(frame, 341, 43, 6, 1, theme.subtle, 1).Rotation = 45
	local clear = Instance.new("TextButton")
	clear.Name = "ClearSearch"
	clear.Position = UDim2.fromOffset(505, 23)
	clear.Size = UDim2.fromOffset(33, 33)
	clear.BackgroundTransparency = 1
	clear.Text, clear.TextSize, clear.TextColor3 = "×", 18, theme.text
	clear.Visible = false
	clear.Parent = frame
	track(clear.Activated, function() search.Text = "" end)
	track(search:GetPropertyChangedSignal("Text"), function() clear.Visible = #search.Text > 0 end)
end

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(24, 74)
list.Size = UDim2.fromOffset(520, 294)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 2
list.ScrollBarImageColor3 = theme.subtle
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.fromOffset(0, 0)
list.Parent = frame

local listLayout = Instance.new("UIListLayout")
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Padding = UDim.new(0, 10)
listLayout.Parent = list

local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Position = UDim2.fromOffset(24, 377)
status.Size = UDim2.fromOffset(512, 17)
status.TextTruncate = Enum.TextTruncate.AtEnd
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextColor3 = theme.subtle
status.Text = "Use ... or right click for settings"
status.Parent = frame

local panel = Instance.new("Frame")
panel.Name = "ModuleSettings"
panel.Visible = false
panel.Position = UDim2.fromOffset(572, 0)
panel.Size = UDim2.fromOffset(276, 410)
panel.BackgroundTransparency = frame.BackgroundTransparency
panel.BackgroundColor3 = theme.base
track(panel:GetPropertyChangedSignal("Visible"), function()
	holder.Size = UDim2.fromOffset(if panel.Visible then 848 else 560, 410)
	fitMenu()
end)
panel.BorderSizePixel = 0
panel.Parent = holder
corner(panel, 24)
stroke(panel, 0.86)

local panelTitle = Instance.new("TextLabel")
panelTitle.BackgroundTransparency = 1
panelTitle.Position = UDim2.fromOffset(16, 12)
panelTitle.Size = UDim2.new(1, -48, 0, 22)
panelTitle.Font = Enum.Font.GothamBold
panelTitle.TextSize = 16
panelTitle.TextXAlignment = Enum.TextXAlignment.Left
panelTitle.TextColor3 = theme.text
panelTitle.Text = "Settings"
panelTitle.Parent = panel

local panelClose = Instance.new("TextButton")
panelClose.AnchorPoint = Vector2.new(1, 0)
panelClose.Position = UDim2.new(1, -10, 0, 10)
panelClose.Size = UDim2.fromOffset(24, 24)
panelClose.BackgroundTransparency = 1
panelClose.Font = Enum.Font.GothamBold
panelClose.TextSize = 16
panelClose.TextColor3 = theme.subtle
panelClose.Text = "×"
panelClose.Parent = panel

local panelDesc = Instance.new("TextLabel")
panelDesc.BackgroundTransparency = 1
panelDesc.Position = UDim2.fromOffset(16, 36)
panelDesc.Size = UDim2.new(1, -32, 0, 32)
panelDesc.Font = Enum.Font.Gotham
panelDesc.TextSize = 12
panelDesc.TextWrapped = true
panelDesc.TextXAlignment = Enum.TextXAlignment.Left
panelDesc.TextYAlignment = Enum.TextYAlignment.Top
panelDesc.TextColor3 = theme.subtle
panelDesc.Text = ""
panelDesc.Parent = panel

local panelBody = Instance.new("Frame")
panelBody.Position = UDim2.fromOffset(16, 74)
panelBody.Size = UDim2.new(1, -32, 1, -90)
panelBody.BackgroundTransparency = 1
panelBody.Parent = panel

local bodyLayout = Instance.new("UIListLayout")
bodyLayout.Padding = UDim.new(0, 12)
bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
bodyLayout.Parent = panelBody

local pages = {}
local tabButtons = {}

local function paintToggle(view, enabled)
	view.track.BackgroundColor3 = if enabled then theme.accent else theme.button
	view.knob.Position = if enabled then UDim2.new(1, -18, 0.5, 0) else UDim2.new(0, 2, 0.5, 0)
	view.knob.BackgroundColor3 = if enabled then theme.base else theme.text
end

local moduleOrder = { "aimbot", "autoshoot", "flight", "noclip", "speed", "infjump", "clicktp", "farm", "antiafk", "fling", "autowin", "tpgun", "esp", "gunesp", "fullbright" }
local moduleInfo = {
	aimbot = { name = "Aimbot", category = "Combat", description = "Pins your cursor to the murderer's body." },
	autoshoot = { name = "Auto Shoot", category = "Combat", description = "Equips gun and shoots the murderer (blinks behind walls)." },
	flight = { name = "Flight", category = "Blatant", description = "Fly through walls in the direction you face." },
	noclip = { name = "Noclip", category = "Blatant", description = "Walk through walls and floors." },
	speed = { name = "Speed", category = "Blatant", description = "Raises your walk speed." },
	infjump = { name = "Infinite Jump", category = "Blatant", description = "Jump again in midair." },
	clicktp = { name = "Click TP", category = "Blatant", description = "Click the world to teleport there." },
	farm = { name = "Auto Farm", category = "Blatant", description = "Glides just under the floor and picks up coins." },
	fling = { name = "Fling", category = "Blatant", description = "Stays on the murderer until they are thrown." },
	autowin = { name = "Auto Win", category = "Blatant", description = "As murderer, teleports to everyone and kills them." },
	tpgun = { name = "TP to Gun", category = "Blatant", description = "Teleports you onto the dropped sheriff gun." },
	esp = { name = "ESP", category = "Visuals", description = "Shows role, alive or dead, and distance." },
	gunesp = { name = "Gun Highlight", category = "Visuals", description = "Highlights the gun when the sheriff drops it." },
	fullbright = { name = "Fullbright", category = "Visuals", description = "Removes fog and turns the map bright." },
	antiafk = { name = "Anti AFK", category = "Blatant", description = "Simulates idle input. Disconnects are still possible." },
}

local categories = { "Avatar", "Game", "Visuals", "Utility" }
local currentCategory = "Avatar"
local playerRows = {}
local refreshPlayerList
local menuBind
local function refreshMenuBind()
	menuBind.Text = if listening == "menu" then "Press" else keyText(keybinds.menu)
end

-- Sections retain their original cards, so filtering never copies a control.
studio.sections = {}
studio.scroll = {}
studio.query = ""
local function showCategory(name)
	if studio.query == "" then studio.scroll[currentCategory] = list.CanvasPosition end
	currentCategory = name
	panel.Visible = false
	listening, activeSlider = nil, nil
	refreshMenuBind()
	search.Text = ""
	if name == "Game" and refreshPlayerList then refreshPlayerList() end
	studio.filter("")
	list.CanvasPosition = studio.scroll[name] or Vector2.zero
end

for index, name in categories do
	local tab = Instance.new("TextButton")
	tab.Name = name
	tab.Position = UDim2.fromOffset(12 + (index - 1) * 76, 22)
	tab.Size = UDim2.fromOffset(76, 41)
	tab.BackgroundTransparency = 1
	tab.Text, tab.TextSize, tab.Font = name, 14, Enum.Font.GothamMedium
	tab.TextColor3 = theme.subtle
	tab.Parent = frame
	block(tab, 12, 40, 52, 2, theme.text, 1).Name = "Mark"
	tabButtons[name] = tab
	track(tab.MouseEnter, function() tab.TextColor3 = theme.text end)
	track(tab.MouseLeave, function()
		if currentCategory ~= name then tab.TextColor3 = theme.subtle end
	end)
	track(tab.Activated, function() showCategory(name) end)
end

for index, entry in {
	{ "Avatar", "Character", "Movement & style" },
	{ "Avatar", "Emotes", "Emote player" },
	{ "Game", "Combat", "Combat" },
	{ "Game", "Blatant", "Movement & round tools" },
	{ "Game", "Cases", "Case files" },
	{ "Game", "Teleport", "Players" },
	{ "Visuals", "Visuals", "Lighting & camera" },
	{ "Utility", "Utility", "Session & audio" },
	{ "Utility", "Settings", "Menu & profiles" },
} do
	local group, id, title = entry[1], entry[2], entry[3]
	local page = Instance.new("Frame")
	page.Name, page.LayoutOrder = id, index
	page.Size = UDim2.fromScale(1, 0)
	page.AutomaticSize = Enum.AutomaticSize.Y
	page.BackgroundTransparency = 1
	page.Visible = false
	page.Parent = list
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = page
	local header = Instance.new("TextButton")
	header.Name = "SectionHeader"
	header.Size = UDim2.fromOffset(512, 27)
	header.LayoutOrder = -500
	header.BackgroundTransparency = 1
	header.Text = ""
	header.Parent = page
	local label = caption(header, title, 2, 0, 445, 27, 13, theme.text)
	local mark = caption(header, "−", 450, 0, 54, 27, 14, theme.subtle)
	mark.TextXAlignment = Enum.TextXAlignment.Right
	local section = { group = group, id = id, title = title, label = label, mark = mark, collapsed = false }
	studio.sections[id], pages[id] = section, page
	track(header.Activated, function()
		if studio.query ~= "" then return end
		section.collapsed = not section.collapsed
		studio.filter("")
	end)
end

local function makeCard(page, id)
	local info = moduleInfo[id]
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -8, 0, 80)
	card.BackgroundColor3 = theme.surface
	card.BackgroundTransparency = 0.935
	card.BorderSizePixel = 0
	card.Active = true
	card.Parent = page
	corner(card, 12)
	stroke(card, 0.9)

	local nameLabel = Instance.new("TextLabel")
	nameLabel.BackgroundTransparency = 1
	nameLabel.Position = UDim2.fromOffset(14, 12)
	nameLabel.Size = UDim2.new(1, -118, 0, 18)
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextSize = 16
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.TextColor3 = theme.text
	nameLabel.Text = info.name
	nameLabel.Parent = card

	local desc = Instance.new("TextLabel")
	desc.BackgroundTransparency = 1
	desc.Position = UDim2.fromOffset(14, 34)
	desc.Size = UDim2.new(1, -118, 0, 36)
	desc.Font = Enum.Font.Gotham
	desc.TextSize = 13
	desc.TextWrapped = true
	desc.TextXAlignment = Enum.TextXAlignment.Left
	desc.TextYAlignment = Enum.TextYAlignment.Top
	desc.TextColor3 = theme.subtle
	desc.Text = info.description
	desc.Parent = card

	local more = Instance.new("TextButton")
	more.AnchorPoint = Vector2.new(1, 0)
	more.Position = UDim2.new(1, -64, 0, 23)
	more.Size = UDim2.fromOffset(32, 30)
	more.BackgroundColor3 = theme.button
	more.BackgroundTransparency = 1
	more.Font = Enum.Font.GothamBold
	more.TextSize = 12
	more.TextColor3 = theme.text
	more.Text = "•••"
	more.AutoButtonColor = false
	more.Parent = card
	corner(more, 11)

	local track = Instance.new("TextButton")
	track.AnchorPoint = Vector2.new(1, 0)
	track.Position = UDim2.new(1, -14, 0, 30)
	track.Size = UDim2.fromOffset(40, 20)
	track.BackgroundColor3 = theme.button
	track.Text = ""
	track.AutoButtonColor = false
	track.Parent = card
	corner(track, 10)

	local knob = Instance.new("Frame")
	knob.AnchorPoint = Vector2.new(0, 0.5)
	knob.Position = UDim2.new(0, 2, 0.5, 0)
	knob.Size = UDim2.fromOffset(16, 16)
	knob.BackgroundColor3 = theme.text
	knob.BorderSizePixel = 0
	knob.Parent = track
	corner(knob, 8)

	local bindLabel = Instance.new("TextLabel")
	bindLabel.BackgroundTransparency = 1
	bindLabel.Position = UDim2.fromOffset(12, 50)
	bindLabel.Size = UDim2.new(1, -24, 0, 12)
	bindLabel.Font = Enum.Font.Gotham
	bindLabel.TextSize = 11
	bindLabel.TextXAlignment = Enum.TextXAlignment.Left
	bindLabel.TextColor3 = theme.subtle
	bindLabel.Text = "Bind: None"
	bindLabel.Visible = false
	bindLabel.Parent = card

	return { card = card, more = more, track = track, knob = knob, bindLabel = bindLabel }
end

local ROLE_COLORS = {
	Murderer = Color3.fromRGB(220, 50, 50),
	Sheriff = Color3.fromRGB(70, 140, 255),
	Hero = Color3.fromRGB(70, 140, 255),
	Innocent = Color3.fromRGB(70, 190, 110),
}

local roleCache = {}
local playerDataRemote = nil
local lastRemoteScan = 0

local function refreshRoleCache()
	local now = os.clock()
	if (not playerDataRemote or not playerDataRemote.Parent) and now - lastRemoteScan > 3 then
		lastRemoteScan = now
		playerDataRemote = ReplicatedStorage:FindFirstChild("GetPlayerData", true)
	end
	if not playerDataRemote or not playerDataRemote:IsA("RemoteFunction") then
		return
	end
	local ok, data = pcall(function()
		return playerDataRemote:InvokeServer()
	end)
	if not ok or type(data) ~= "table" then
		return
	end
	table.clear(roleCache)
	for key, info in data do
		if type(info) == "table" and type(info.Role) == "string" then
			roleCache[tostring(key)] = info.Role
		end
	end
end

local function hasTool(player, toolName)
	local character = player.Character
	local backpack = player:FindFirstChild("Backpack")
	return (character and character:FindFirstChild(toolName) ~= nil) or (backpack and backpack:FindFirstChild(toolName) ~= nil)
end

local function getRole(player)
	if hasTool(player, "Knife") then
		return "Murderer"
	end
	if hasTool(player, "Gun") then
		return "Sheriff"
	end
	local attrRole = player:GetAttribute("Role")
	if type(attrRole) == "string" and attrRole ~= "" then
		return attrRole
	end
	local cached = roleCache[player.Name] or roleCache[tostring(player.UserId)]
	if cached then
		return cached
	end
	return "Innocent"
end

local function clearEsp(player)
	local entry = espByPlayer[player]
	if not entry then
		return
	end
	entry.highlight:Destroy()
	entry.billboard:Destroy()
	espByPlayer[player] = nil
end

local function clearAllEsp()
	local players = {}
	for player in espByPlayer do
		table.insert(players, player)
	end
	for _, player in players do
		clearEsp(player)
	end
end

local function attachEsp(player, character)
	if not flags.esp or player == localPlayer then
		return
	end
	clearEsp(player)
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return
	end
	local role = getRole(player)
	local highlight = Instance.new("Highlight")
	highlight.Name = "ESP"
	highlight.Adornee = character
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.FillTransparency = 0.6
	highlight.OutlineTransparency = 0
	highlight.FillColor = ROLE_COLORS[role] or ROLE_COLORS.Innocent
	highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
	highlight.Parent = screen
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "ESPName"
	billboard.Adornee = root
	billboard.AlwaysOnTop = true
	billboard.Size = UDim2.fromOffset(220, 48)
	billboard.StudsOffset = Vector3.new(0, 3.2, 0)
	billboard.Parent = screen
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 14
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextStrokeTransparency = 0.4
	label.Parent = billboard
	espByPlayer[player] = { highlight = highlight, billboard = billboard, label = label, humanoid = humanoid }
end

local function refreshEsp()
	if not flags.esp then
		clearAllEsp()
		return
	end
	task.spawn(refreshRoleCache)
	for _, player in Players:GetPlayers() do
		if player.Character then
			attachEsp(player, player.Character)
		end
	end
end

local function watchPlayer(player)
	if player == localPlayer then
		return
	end
	track(player.CharacterAdded, function(character)
		task.wait(0.2)
		if not unloaded then
			attachEsp(player, character)
		end
	end)
	if player.Character then
		attachEsp(player, player.Character)
	end
end

for _, player in Players:GetPlayers() do
	watchPlayer(player)
end
track(Players.PlayerAdded, watchPlayer)
track(Players.PlayerRemoving, clearEsp)

local function aliveRoot(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and humanoid.Health > 0 then
		return root
	end
	return nil
end

local gunHighlight = nil
local gunScan = 0

local function heldByPlayer(object)
	local current = object
	while current and current ~= workspace do
		if current:IsA("Model") and Players:GetPlayerFromCharacter(current) then
			return true
		end
		if current:IsA("Backpack") then
			return true
		end
		current = current.Parent
	end
	return false
end

local function findDroppedGun()
	local function consider(object)
		if not object or heldByPlayer(object) then
			return nil, nil
		end
		if object.Name ~= "GunDrop" and object.Name ~= "Gun" then
			return nil, nil
		end
		local part = if object:IsA("BasePart") then object else object:FindFirstChild("Handle")
		if part then
			return object, part
		end
		return nil, nil
	end
	local direct = workspace:FindFirstChild("GunDrop") or workspace:FindFirstChild("Gun")
	local gun, part = consider(direct)
	if part then
		return gun, part
	end
	for _, child in workspace:GetChildren() do
		gun, part = consider(child:FindFirstChild("GunDrop") or child:FindFirstChild("Gun"))
		if part then
			return gun, part
		end
	end
	return nil, nil
end

local function updateGunHighlight()
	if not flags.gunesp then
		if gunHighlight then
			gunHighlight:Destroy()
			gunHighlight = nil
		end
		return
	end
	local gun, part = findDroppedGun()
	if not part then
		if gunHighlight then
			gunHighlight:Destroy()
			gunHighlight = nil
		end
		return
	end
	local adornee = if gun:IsA("Model") or gun:IsA("Tool") then gun else part
	if not gunHighlight then
		gunHighlight = Instance.new("Highlight")
		gunHighlight.Name = "DroppedGun"
		gunHighlight.FillColor = Color3.fromRGB(255, 210, 60)
		gunHighlight.OutlineColor = Color3.fromRGB(255, 255, 255)
		gunHighlight.FillTransparency = 0.25
		gunHighlight.OutlineTransparency = 0
	end
	gunHighlight.Adornee = adornee
	gunHighlight.Parent = adornee
end

local function tpToGun()
	local _, part = findDroppedGun()
	local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
	if toggleViews.tpgun then
		paintToggle(toggleViews.tpgun, false)
	end
	flags.tpgun = false
	if not part or not root then
		status.Text = "No dropped gun"
		return
	end
	root.CFrame = CFrame.new(part.Position + Vector3.new(0, 3, 0))
	status.Text = "Teleported to the gun"
end

local winning = false

local function autoWin()
	if winning then
		return
	end
	winning = true
	flags.autowin = true
	if toggleViews.autowin then
		paintToggle(toggleViews.autowin, true)
	end
	while flags.autowin and not unloaded do
		if getRole(localPlayer) ~= "Murderer" then
			status.Text = "Auto win needs the knife"
			task.wait(0.25)
			continue
		end
		local character = localPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local knife = character and character:FindFirstChild("Knife")
		if not knife and humanoid then
			local backpack = localPlayer:FindFirstChild("Backpack")
			knife = backpack and backpack:FindFirstChild("Knife")
			if knife then
				humanoid:EquipTool(knife)
				task.wait(0.05)
				knife = character and character:FindFirstChild("Knife")
			end
		end
		if not root or not knife or not humanoid or humanoid.Health <= 0 then
			task.wait(0.1)
			continue
		end
		local handle = knife:FindFirstChild("Handle")
		local attacked = false
		for _, player in Players:GetPlayers() do
			if not flags.autowin or unloaded then
				break
			end
			local theirRoot = player ~= localPlayer and aliveRoot(player)
			if theirRoot then
				attacked = true
				root.CFrame = theirRoot.CFrame * CFrame.new(0, 0, 1.5)
				knife:Activate()
				if handle and typeof(firetouchinterest) == "function" then
					firetouchinterest(theirRoot, handle, 0)
					firetouchinterest(theirRoot, handle, 1)
				end
				status.Text = "Killing " .. studio.name(player)
				task.wait(0.04)
			end
		end
		if not attacked then
			status.Text = "Everyone is down"
			flags.autowin = false
		end
	end
	winning = false
	flags.autowin = false
	if toggleViews.autowin then
		paintToggle(toggleViews.autowin, false)
	end
end

local function findMurderer()
	for _, player in Players:GetPlayers() do
		if player ~= localPlayer and getRole(player) == "Murderer" then
			local root = aliveRoot(player)
			if root then
				return player, root
			end
		end
	end
	return nil, nil
end

local function releaseCamera()
	camera = workspace.CurrentCamera
	if camera and not flags.farm and not flags.aimbot then
		camera.CameraType = Enum.CameraType.Custom
	end
end

local function getCoinContainer()
	local direct = workspace:FindFirstChild("CoinContainer")
	if direct then
		return direct
	end
	for _, child in workspace:GetChildren() do
		local nested = child:FindFirstChild("CoinContainer")
		if nested then
			return nested
		end
	end
	return nil
end

local function flatDistance(a, b)
	return (Vector3.new(a.X - b.X, 0, a.Z - b.Z)).Magnitude
end

local farmPose = nil
local farmPos = nil
local farmTarget = nil
local farmTargetKey = nil
local farmHeading = Vector3.new(0, 0, -1)
local farmStabilizer = nil

local function setFarmStabilizer(root, enabled)
	if not enabled or not root or not root.Parent then
		if farmStabilizer then
			farmStabilizer:Destroy()
			farmStabilizer = nil
		end
		return
	end
	if not farmStabilizer or farmStabilizer.Parent ~= root then
		if farmStabilizer then
			farmStabilizer:Destroy()
		end
		farmStabilizer = Instance.new("BodyVelocity")
		farmStabilizer.Name = "MM2FarmHold"
		farmStabilizer.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
		farmStabilizer.P = 1e5
		farmStabilizer.Velocity = Vector3.zero
		farmStabilizer.Parent = root
	end
end

local flyBodyVel = nil
local flyBodyGyro = nil

local function setFlightPhysics(root, enabled)
	if not enabled or not root or not root.Parent then
		if flyBodyVel then
			flyBodyVel:Destroy()
			flyBodyVel = nil
		end
		if flyBodyGyro then
			flyBodyGyro:Destroy()
			flyBodyGyro = nil
		end
		return
	end
	if not flyBodyVel or flyBodyVel.Parent ~= root then
		if flyBodyVel then
			flyBodyVel:Destroy()
		end
		flyBodyVel = Instance.new("BodyVelocity")
		flyBodyVel.Name = "MM2FlyVel"
		flyBodyVel.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
		flyBodyVel.P = 1e5
		flyBodyVel.Velocity = Vector3.zero
		flyBodyVel.Parent = root
	end
	if not flyBodyGyro or flyBodyGyro.Parent ~= root then
		if flyBodyGyro then
			flyBodyGyro:Destroy()
		end
		flyBodyGyro = Instance.new("BodyGyro")
		flyBodyGyro.Name = "MM2FlyGyro"
		flyBodyGyro.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
		flyBodyGyro.P = 3e4
		flyBodyGyro.D = 500
		flyBodyGyro.CFrame = root.CFrame
		flyBodyGyro.Parent = root
	end
end

local function layDown(position, travel)
	local flat = Vector3.new(travel.X, 0, travel.Z)
	if flat.Magnitude > 0.15 then
		farmHeading = flat.Unit
	end
	farmPose = CFrame.lookAt(position, position + Vector3.yAxis, farmHeading)
	return farmPose
end

local farmHold = false
local pausingFarm = false
local diedDuringRound = false
local coinsGoneAt = nil

local function playerIsAlive()
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return humanoid ~= nil and root ~= nil and humanoid.Health > 0
end

local function isInLobby(position)
	local container = getCoinContainer()
	if not container then
		return true
	end
	local lobby = workspace:FindFirstChild("Lobby")
	if lobby then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { lobby }
		local hit = workspace:Raycast(position + Vector3.new(0, 5, 0), Vector3.new(0, -60, 0), params)
		if hit then
			return true
		end
	end
	local mapModel = container.Parent
	if mapModel and mapModel ~= workspace and mapModel:IsA("Model") then
		local cf, size = mapModel:GetBoundingBox()
		local localPos = cf:PointToObjectSpace(position)
		if math.abs(localPos.X) > size.X * 0.5 + 45
			or math.abs(localPos.Z) > size.Z * 0.5 + 45
			or localPos.Y < -size.Y * 0.5 - 35
			or localPos.Y > size.Y * 0.5 + 45 then
			return true
		end
	end
	return false
end

local function canFarmNow()
	if not playerIsAlive() or diedDuringRound then
		return false
	end
	if getCoinContainer() == nil then
		return false
	end
	local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not root or isInLobby(root.Position) then
		return false
	end
	return true
end

local function farmActive()
	return flags.farm and canFarmNow()
end

local coinCache = {}
local coinCacheAt = 0
local skippedCoins = {}
local coinAttempt = nil
local coinAttemptAt = 0
local coinHadTouch = false
local coinsCollected = 0
local farmBagFull = false
local countedCoins = {}

local function getCoinRoot(object, container)
	local current = object
	while current and current.Parent and current.Parent ~= container do
		current = current.Parent
	end
	return current
end

local function coinHasTouch(coinRoot)
	if not coinRoot or not coinRoot.Parent then
		return false
	end
	return coinRoot:FindFirstChildWhichIsA("TouchTransmitter", true) ~= nil
end

local function nearestCoin(origin)
	local now = os.clock()
	local container = getCoinContainer()
	if not container then
		return nil, nil
	end
	if now - coinCacheAt > 0.35 then
		coinCacheAt = now
		table.clear(coinCache)
		local picked = {}
		for _, object in container:GetDescendants() do
			if object:IsA("BasePart") and object.Size.Magnitude < 40 then
				local key = getCoinRoot(object, container)
				if key and not skippedCoins[key] then
					local current = picked[key]
					if not current or object.Size.Magnitude > current.Size.Magnitude then
						picked[key] = object
					end
				end
			end
		end
		for key, part in picked do
			table.insert(coinCache, { key = key, part = part })
		end
	end
	local bestPart, bestKey, bestDistance = nil, nil, math.huge
	for index = #coinCache, 1, -1 do
		local entry = coinCache[index]
		if not entry.part:IsDescendantOf(workspace) or not entry.key:IsDescendantOf(workspace) or skippedCoins[entry.key] then
			if not entry.key:IsDescendantOf(workspace) then
				skippedCoins[entry.key] = nil
			end
			table.remove(coinCache, index)
		else
			local distance = flatDistance(origin, entry.part.Position)
			if distance < bestDistance then
				bestDistance = distance
				bestPart = entry.part
				bestKey = entry.key
			end
		end
	end
	return bestPart, bestKey
end

local function setCharacterCollision(character, canCollide)
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = canCollide and part.Name ~= "HumanoidRootPart"
		end
	end
end

local savedLight = nil

local function applyFullbright(enabled)
	if enabled then
		if not savedLight then
			if studio.setSky then studio.setSky(true) end
			savedLight = {
				Brightness = Lighting.Brightness,
				ClockTime = Lighting.ClockTime,
				FogEnd = Lighting.FogEnd,
				Ambient = Lighting.Ambient,
				OutdoorAmbient = Lighting.OutdoorAmbient,
			}
		end
		Lighting.Brightness = 2
		Lighting.ClockTime = 14
		Lighting.FogEnd = 1000000
		Lighting.Ambient = Color3.fromRGB(190, 190, 190)
		Lighting.OutdoorAmbient = Color3.fromRGB(190, 190, 190)
	elseif savedLight then
		Lighting.Brightness = savedLight.Brightness
		Lighting.ClockTime = savedLight.ClockTime
		Lighting.FogEnd = savedLight.FogEnd
		Lighting.Ambient = savedLight.Ambient
		Lighting.OutdoorAmbient = savedLight.OutdoorAmbient
		savedLight = nil
		if not unloaded and studio.setSky then studio.setSky(false) end
	end
end

local farmCruiseY = nil
local farmCruiseCoin = nil
local farmFloorY = nil
local farmPhase = "drop"
local savedHip = nil
local savedSpeed
local function restoreWalkSpeed(humanoid)
	if savedSpeed and savedSpeed.humanoid == humanoid then
		humanoid.WalkSpeed = savedSpeed.value
	end
	savedSpeed = nil
end

local function floorBelow(position)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	local container = getCoinContainer()
	if container then
		table.insert(ignore, container)
	end
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(position + Vector3.new(0, 1, 0), Vector3.new(0, -20, 0), params)
	if not hit then
		return position.Y - 2
	end
	return hit.Position.Y
end

local function placeOnSurface(root)
	if not root or not root.Parent or isInLobby(root.Position) then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	local container = getCoinContainer()
	if container then
		table.insert(ignore, container)
	end
	params.FilterDescendantsInstances = ignore
	local originY = (farmFloorY or root.Position.Y) + 6
	local hit = workspace:Raycast(Vector3.new(root.Position.X, originY, root.Position.Z), Vector3.new(0, -30, 0), params)
	if not hit then
		return
	end
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.CFrame = CFrame.new(hit.Position + Vector3.new(0, 3.5, 0))
end

local function hasLineOfSight(fromPos, toPos, ignoreList)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignoreList
	local hit = workspace:Raycast(fromPos, toPos - fromPos, params)
	return hit == nil
end

local function shootMurdererOnce()
	if shooting or flinging or unloaded then
		return false
	end
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not root or not humanoid or humanoid.Health <= 0 then
		return false
	end

	local gun = character:FindFirstChild("Gun")
	if not gun then
		local backpack = localPlayer:FindFirstChild("Backpack")
		gun = backpack and backpack:FindFirstChild("Gun")
		if not gun then
			return false
		end
		humanoid:EquipTool(gun)
		task.wait(0.12)
		gun = character:FindFirstChild("Gun")
		if not gun then
			return false
		end
	end

	local murderer, murdererRoot = findMurderer()
	if not murdererRoot or not murdererRoot.Parent then
		return false
	end

	shooting = true
	local aimPart = murdererRoot.Parent:FindFirstChild("UpperTorso") or murdererRoot.Parent:FindFirstChild("Torso") or murdererRoot
	local vel = murdererRoot.AssemblyLinearVelocity
	local lead = if vel.Magnitude > 1 then vel * 0.08 else Vector3.zero
	local aimPos = aimPart.Position + lead

	local ignore = { character, murdererRoot.Parent }
	local container = getCoinContainer()
	if container then
		table.insert(ignore, container)
	end

	local returnCF = nil
	if not hasLineOfSight(root.Position + Vector3.new(0, 1.5, 0), aimPos, ignore) then
		local offsets = {
			Vector3.new(0, 0, 8),
			Vector3.new(0, 0, -8),
			Vector3.new(8, 0, 0),
			Vector3.new(-8, 0, 0),
			Vector3.new(0, 8, 0),
		}
		local blinkPos = nil
		for _, offset in offsets do
			local candidate = aimPos + offset
			if hasLineOfSight(aimPos, candidate, ignore) then
				blinkPos = candidate
				break
			end
		end
		if blinkPos then
			returnCF = root.CFrame
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			root.CFrame = CFrame.lookAt(blinkPos, aimPos)
			RunService.Heartbeat:Wait()
		end
	end

	local beam = gun:FindFirstChild("CreateBeam", true)
	local remote = beam and beam:FindFirstChildOfClass("RemoteFunction")
	if remote then
		pcall(function()
			remote:InvokeServer(1, aimPos, "AH2")
		end)
	else
		camera = workspace.CurrentCamera
		local oldCamCF = camera and camera.CFrame
		if camera then
			camera.CFrame = CFrame.new(camera.CFrame.Position, aimPos)
			if typeof(mousemoveabs) == "function" then
				local screenPos = camera:WorldToViewportPoint(aimPos)
				if screenPos.Z > 0 then
					mousemoveabs(screenPos.X, screenPos.Y)
				end
			end
		end
		gun:Activate()
		task.wait(0.05)
		if camera and oldCamCF then
			camera.CFrame = oldCamCF
		end
	end

	if returnCF and root.Parent then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = returnCF
	end

	status.Text = "Shot " .. studio.name(murderer)
	shooting = false
	return true
end

task.spawn(function()
	while not unloaded do
		if flags.autoshoot and not flinging and not flags.farm then
			local fired = shootMurdererOnce()
			task.wait(if fired then 2.6 else 0.25)
		else
			task.wait(0.25)
		end
	end
end)

local function claimSimulation()
	pcall(function()
		sethiddenproperty(localPlayer, "SimulationRadius", 1e9)
		sethiddenproperty(localPlayer, "MaximumSimulationRadius", 1e9)
	end)
	pcall(function()
		if typeof(setsimulationradius) == "function" then
			setsimulationradius(1e9, 1e9)
		end
	end)
end

local function driveFling(root, humanoid, theirRoot, origin)
	local character = root.Parent
	local oldPriority = root.RootPriority
	local oldFallen = workspace.FallenPartsDestroyHeight
	local savedGroups = {}

	pcall(function()
		workspace.FallenPartsDestroyHeight = 0 / 0
	end)
	pcall(function()
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
	end)
	root.RootPriority = 127

	if character then
		for _, part in character:GetDescendants() do
			if part:IsA("BasePart") then
				savedGroups[part] = part.CollisionGroup
				part.CanCollide = true
				part.Massless = false
				part.CustomPhysicalProperties = PhysicalProperties.new(100, 0.3, 0.5)
				pcall(function()
					part.CollisionGroup = "Default"
				end)
			end
		end
	end

	local flingPos = function(offset, ang)
		if not root.Parent or not theirRoot.Parent then
			return
		end
		local cf = CFrame.new(theirRoot.Position) * offset * ang
		root.CFrame = cf
		if character and character.PrimaryPart then
			character:SetPrimaryPartCFrame(cf)
		end
		root.AssemblyLinearVelocity = Vector3.new(9e7, 9e8, 9e7)
		root.AssemblyAngularVelocity = Vector3.new(9e8, 9e8, 9e8)
	end

	local flung = false
	local started = os.clock()
	local awaySince = nil
	local angle = 0

	local function checkStop()
		if flingCancel or unloaded or not theirRoot.Parent or not root.Parent or humanoid.Health <= 0 then
			return true
		end
		if os.clock() - started >= 5.5 then
			return true
		end
		local theirHumanoid = theirRoot.Parent:FindFirstChildOfClass("Humanoid")
		if theirHumanoid and theirHumanoid.Health <= 0 then
			flung = true
			return true
		end
		local position = theirRoot.Position
		local dist = (position - origin).Magnitude
		local theirVel = theirRoot.AssemblyLinearVelocity.Magnitude
		local movedFar = dist > 90 or position.Y > origin.Y + 45 or position.Y < origin.Y - 35
		local flungFast = theirVel > 100 and dist > 25
		if movedFar or flungFast then
			awaySince = awaySince or os.clock()
			if os.clock() - awaySince > 0.2 then
				flung = true
				return true
			end
		else
			awaySince = nil
		end
		return false
	end

	local function stepFling(offset, ang)
		if checkStop() then
			return false
		end
		claimSimulation()
		if character then
			for _, part in character:GetDescendants() do
				if part:IsA("BasePart") then
					part.CanCollide = true
				end
			end
		end
		flingPos(offset, ang)
		RunService.Heartbeat:Wait()
		return true
	end

	while not checkStop() do
		local vel = theirRoot.AssemblyLinearVelocity
		local lead = if vel.Magnitude > 1 then vel.Unit * math.min(vel.Magnitude / 16, 1.5) else Vector3.zero
		angle = (angle + 100) % 360
		local ang1 = CFrame.Angles(math.rad(angle), 0, 0)
		local ang2 = CFrame.Angles(0, math.rad(angle), math.rad(angle))

		if not stepFling(CFrame.new(lead.X, 1.5 + lead.Y, lead.Z), ang1) then break end
		if not stepFling(CFrame.new(lead.X, -1.5 + lead.Y, lead.Z), ang2) then break end
		if not stepFling(CFrame.new(2.25 + lead.X, 1.5 + lead.Y, -2.25 + lead.Z), ang1) then break end
		if not stepFling(CFrame.new(-2.25 + lead.X, -1.5 + lead.Y, 2.25 + lead.Z), ang2) then break end
		if not stepFling(CFrame.new(lead.X, 1.5 + lead.Y, lead.Z), ang2) then break end
		if not stepFling(CFrame.new(lead.X, -1.5 + lead.Y, lead.Z), ang1) then break end
	end

	pcall(function()
		workspace.FallenPartsDestroyHeight = oldFallen
	end)
	pcall(function()
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
	end)
	root.RootPriority = oldPriority

	if character then
		for _, part in character:GetDescendants() do
			if part:IsA("BasePart") then
				part.CustomPhysicalProperties = nil
				if savedGroups[part] then
					pcall(function()
						part.CollisionGroup = savedGroups[part]
					end)
				end
			end
		end
	end

	return flung
end

local function restoreAfterFling(character, humanoid, root, returnCFrame)
	if character and not flags.noclip and not flags.flight and not flags.farm then
		setCharacterCollision(character, true)
	end
	if root and root.Parent then
		for _ = 1, 5 do
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			if returnCFrame then
				root.CFrame = returnCFrame
			end
			RunService.Heartbeat:Wait()
		end
	end
	if humanoid and humanoid.Parent and not flags.farm and not flags.flight then
		humanoid.PlatformStand = false
		if humanoid.Health > 0 then
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end
end

local function stopFling()
	flingCancel = true
	flags.fling = false
	status.Text = "Fling stopped"
end

local function glideTo(root, target, horizontalSpeed, verticalSpeed, dt, moveHorizontal)
	if not farmPos or (farmPos - root.Position).Magnitude > 25 then
		farmPos = root.Position
	end
	local offset = target - farmPos
	local flat = Vector3.new(offset.X, 0, offset.Z)
	if moveHorizontal and flat.Magnitude > 0.05 then
		local flatStep = math.min(horizontalSpeed * dt, flat.Magnitude)
		farmPos += flat.Unit * flatStep
	end
	local yStep = math.clamp(offset.Y, -verticalSpeed * dt, verticalSpeed * dt)
	farmPos = Vector3.new(farmPos.X, farmPos.Y + yStep, farmPos.Z)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.CFrame = layDown(farmPos, if moveHorizontal then flat else Vector3.zero)
end

local function flingMurderer()
	if flinging then
		return
	end
	flingCancel = false
	flinging = true
	flags.fling = true
	if toggleViews.fling then
		paintToggle(toggleViews.fling, true)
	end

	while flags.fling and not unloaded do
		local character = localPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 then
			status.Text = "Fling waiting for you"
			task.wait(0.2)
			continue
		end
		if getRole(localPlayer) == "Murderer" then
			status.Text = "You are the murderer"
			task.wait(0.3)
			continue
		end
		local murderer, murdererRoot = findMurderer()
		if not murdererRoot then
			status.Text = "Fling looking for murderer"
			task.wait(0.2)
			continue
		end

		local origin = murdererRoot.Position
		local returnCFrame = root.CFrame
		status.Text = "Flinging " .. studio.name(murderer)
		local flung = driveFling(root, humanoid, murdererRoot, origin)
		restoreAfterFling(character, humanoid, root, returnCFrame)
		status.Text = if flung then "Murderer flung" else "Fling finished"
		flags.fling = false
		break
	end

	flinging = false
	flags.fling = false
	if toggleViews.fling then
		paintToggle(toggleViews.fling, false)
	end
end

local function teleportToPlayer(player)
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local theirs = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not theirs then
		status.Text = "Can't reach " .. studio.name(player)
		return
	end
	root.CFrame = theirs.CFrame * CFrame.new(0, 0, 3)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	status.Text = "Teleported to " .. studio.name(player)
end

local function flingPlayer(player)
	if flinging then
		status.Text = "Already flinging"
		return
	end
	local theirCharacter = player.Character
	local theirRoot = theirCharacter and theirCharacter:FindFirstChild("HumanoidRootPart")
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not theirRoot or not root or not humanoid or humanoid.Health <= 0 then
		status.Text = "Can't fling " .. studio.name(player)
		return
	end
	flingCancel = false
	flinging = true
	local origin = theirRoot.Position
	local returnCFrame = root.CFrame
	status.Text = "Flinging " .. studio.name(player)
	local flung = driveFling(root, humanoid, theirRoot, origin)
	restoreAfterFling(character, humanoid, root, returnCFrame)
	flinging = false
	status.Text = if flung then "Flung " .. studio.name(player) else "Fling stopped"
end

local configName = "mm2_" .. tostring(localPlayer.UserId) .. ".json"
local loadingConfig = false

local function saveConfig()
	if loadingConfig or unloaded then
		return
	end
	local binds = {}
	for id, key in keybinds do
		if typeof(key) == "EnumItem" then
			binds[id] = key.Name
		end
	end
	local payload = {
		userId = localPlayer.UserId,
		flags = {
			aimbot = flags.aimbot == true,
			autoshoot = flags.autoshoot == true,
			flight = flags.flight == true,
			farm = flags.farm == true,
			esp = flags.esp == true,
			fling = flags.fling == true,
			autowin = flags.autowin == true,
			gunesp = flags.gunesp == true,
			noclip = flags.noclip == true,
			speed = flags.speed == true,
			infjump = flags.infjump == true,
			clicktp = flags.clicktp == true,
			fullbright = flags.fullbright == true,
			antiafk = flags.antiafk == true,
		},
		options = {
			flySpeed = options.flySpeed,
			farmDepth = options.farmDepth,
			farmSpeed = options.farmSpeed,
			walkSpeed = options.walkSpeed,
		},
		farmFull = options.farmFull,
		keybinds = binds,
	}
	sharedEnv.MM2Config = payload
	if typeof(writefile) == "function" then
		pcall(writefile, configName, HttpService:JSONEncode(payload))
	end
end

local function setFlag(id, enabled)
	if id == "fling" then
		flags.fling = enabled
		if toggleViews.fling then
			paintToggle(toggleViews.fling, enabled)
		end
		if enabled then
			status.Text = "Fling on"
			task.spawn(flingMurderer)
		else
			flingCancel = true
			status.Text = "Fling off"
		end
		saveConfig()
		return
	end
	if id == "autowin" then
		flags.autowin = enabled
		if toggleViews.autowin then
			paintToggle(toggleViews.autowin, enabled)
		end
		if enabled then
			status.Text = "Auto win on"
			task.spawn(autoWin)
		else
			status.Text = "Auto win off"
		end
		saveConfig()
		return
	end
	if id == "tpgun" then
		tpToGun()
		return
	end
	local wasFarm = flags.farm
	flags[id] = enabled
	if toggleViews[id] then
		paintToggle(toggleViews[id], enabled)
	end
	if id == "esp" then
		refreshEsp()
	elseif id == "autoshoot" then
		if enabled then
			task.spawn(refreshRoleCache)
		end
	elseif id == "farm" then
		if enabled then
			farmHold = true
			if not canFarmNow() then
				flags.farm = false
				if toggleViews.farm then
					paintToggle(toggleViews.farm, true)
				end
				status.Text = "Farm waiting for next round in map"
				saveConfig()
				return
			end
			local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
			farmLookY = if root then root.Position.Y else nil
			farmPos = if root then root.Position else nil
			farmTarget = nil
			farmTargetKey = nil
			farmCruiseCoin = nil
			farmCruiseY = nil
			farmFloorY = nil
			farmPhase = "drop"
			coinAttempt = nil
			coinHadTouch = false
		elseif wasFarm then
			local wasUnderground = farmPos ~= nil
			if not pausingFarm then
				farmHold = false
			end
			farmLookY = nil
			farmPose = nil
			farmPos = nil
			farmTarget = nil
			farmTargetKey = nil
			farmCruiseY = nil
			farmCruiseCoin = nil
			coinAttempt = nil
			coinHadTouch = false
			farmPhase = "drop"
			setFarmStabilizer(nil, false)
			table.clear(skippedCoins)
			local character = localPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if humanoid and savedHip then
				humanoid.HipHeight = savedHip
				savedHip = nil
			end
			if character and root and not flags.flight then
				if humanoid then
					humanoid.PlatformStand = false
					humanoid.AutoRotate = true
					if humanoid.Health > 0 then
						humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
					end
				end
				if not flags.noclip then
					setCharacterCollision(character, true)
				end
				if wasUnderground and playerIsAlive() then
					placeOnSurface(root)
				end
			end
			farmFloorY = nil
			if not flags.aimbot then
				releaseCamera()
			end
		end
	elseif id == "flight" and not enabled then
		setFlightPhysics(nil, false)
		local character = localPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and root and not flags.farm then
			humanoid.PlatformStand = false
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			if not flags.noclip then
				setCharacterCollision(character, true)
			end
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end
	elseif id == "noclip" and not enabled and not flags.flight and not flags.farm then
		local character = localPlayer.Character
		if character then
			setCharacterCollision(character, true)
		end
	elseif id == "speed" and not enabled then
		local humanoid = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
		restoreWalkSpeed(humanoid)
	elseif id == "fullbright" then
		applyFullbright(enabled)
	elseif id == "aimbot" then
		if enabled then
			camera = workspace.CurrentCamera
			if camera then
				aimDistance = (camera.CFrame.Position - camera.Focus.Position).Magnitude
			end
		else
			releaseCamera()
		end
	end
	if id == "farm" and not enabled and farmHold then
		status.Text = "Farm paused until the next round"
	else
		status.Text = moduleInfo[id].name .. (if enabled then " on" else " off")
	end
	saveConfig()
end

local function toggleFarm()
	if farmHold or flags.farm then
		farmHold = false
		setFlag("farm", false)
	else
		setFlag("farm", true)
	end
end

local function pauseFarm(reason)
	if not flags.farm then
		return
	end
	pausingFarm = true
	setFlag("farm", false)
	pausingFarm = false
	farmHold = true
	if toggleViews.farm then
		paintToggle(toggleViews.farm, true)
	end
	status.Text = reason or "Farm paused until the next round"
end

local function watchLocalCharacter(character)
	local humanoid = character:WaitForChild("Humanoid", 5)
	if not humanoid or unloaded then
		return
	end
	track(humanoid.Died, function()
		if getCoinContainer() ~= nil then
			diedDuringRound = true
		end
		if flags.farm then
			pauseFarm("Died this round, farm waits for the next one")
		end
	end)
end

if localPlayer.Character then
	watchLocalCharacter(localPlayer.Character)
end
track(localPlayer.CharacterAdded, watchLocalCharacter)

local bindButton
local function refreshBindButton()
	if bindButton and selectedId then
		bindButton.Text = if listening == selectedId then "Press" else keyText(keybinds[selectedId])
	end
	if selectedId and toggleViews[selectedId] then
		toggleViews[selectedId].bindLabel.Text = "Bind: " .. keyText(keybinds[selectedId])
	end
end

local function sliderValueText(id, value)
	if id == "aimSmooth" then
		return string.format("%.2f", value)
	end
	return tostring(math.floor(value * 10) / 10)
end

local function clearBody()
	for _, child in panelBody:GetChildren() do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
	bindButton = nil
	activeSlider = nil
end

local function addSlider(order, labelText, optionKey, minimum, maximum)
	local wrap = Instance.new("Frame")
	wrap.BackgroundTransparency = 1
	wrap.Size = UDim2.new(1, 0, 0, 36)
	wrap.LayoutOrder = order
	wrap.Parent = panelBody

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(0.6, 0, 0, 16)
	label.Font = Enum.Font.Gotham
	label.TextSize = 13
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = theme.text
	label.Text = labelText
	label.Parent = wrap

	local valueLabel = Instance.new("TextLabel")
	valueLabel.BackgroundTransparency = 1
	valueLabel.AnchorPoint = Vector2.new(1, 0)
	valueLabel.Position = UDim2.new(1, 0, 0, 0)
	valueLabel.Size = UDim2.fromOffset(70, 16)
	valueLabel.Font = Enum.Font.Gotham
	valueLabel.TextSize = 13
	valueLabel.TextXAlignment = Enum.TextXAlignment.Right
	valueLabel.TextColor3 = theme.text
	valueLabel.Parent = wrap

	local bar = Instance.new("TextButton")
	bar.Position = UDim2.fromOffset(0, 22)
	bar.Size = UDim2.new(1, 0, 0, 4)
	bar.BackgroundColor3 = theme.button
	bar.Text = ""
	bar.AutoButtonColor = false
	bar.Parent = wrap
	corner(bar, 4)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0.5, 1)
	fill.BackgroundColor3 = theme.accent
	fill.BorderSizePixel = 0
	fill.Parent = bar
	corner(fill, 4)

	local function refresh()
		local alpha = (options[optionKey] - minimum) / (maximum - minimum)
		fill.Size = UDim2.fromScale(math.clamp(alpha, 0, 1), 1)
		valueLabel.Text = sliderValueText(optionKey, options[optionKey])
	end
	local function applyFromX(x)
		local alpha = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
		options[optionKey] = minimum + (maximum - minimum) * alpha
		refresh()
		saveConfig()
	end
	bar.MouseButton1Down:Connect(function()
		activeSlider = { apply = applyFromX }
		applyFromX(UserInputService:GetMouseLocation().X)
	end)
	refresh()
end

local function addBindRow()
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 28)
	row.LayoutOrder = 20
	row.Parent = panelBody

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(0.5, 0, 1, 0)
	label.Font = Enum.Font.Gotham
	label.TextSize = 13
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = theme.text
	label.Text = "Bind"
	label.Parent = row

	bindButton = Instance.new("TextButton")
	bindButton.AnchorPoint = Vector2.new(1, 0.5)
	bindButton.Position = UDim2.new(1, 0, 0.5, 0)
	bindButton.Size = UDim2.fromOffset(76, 26)
	bindButton.BackgroundColor3 = theme.button
	bindButton.Font = Enum.Font.GothamMedium
	bindButton.TextSize = 13
	bindButton.TextColor3 = theme.text
	bindButton.Text = "None"
	bindButton.AutoButtonColor = true
	bindButton.Parent = row
	corner(bindButton, 6)
	bindButton.MouseButton1Click:Connect(function()
		listening = selectedId
		bindButton.Text = "Press"
		status.Text = "Press a key. Escape or Clear removes it."
	end)
	local clearBind = Instance.new("TextButton")
	clearBind.AnchorPoint = Vector2.new(1, 0.5)
	clearBind.Position = UDim2.new(1, -84, 0.5, 0)
	clearBind.Size = UDim2.fromOffset(44, 26)
	clearBind.BackgroundTransparency = 1
	clearBind.BackgroundColor3 = theme.button
	clearBind.Font = Enum.Font.GothamMedium
	clearBind.TextSize = 12
	clearBind.TextColor3 = theme.subtle
	clearBind.Text = "Clear"
	clearBind.Parent = row
	corner(clearBind, 6)
	clearBind.MouseButton1Click:Connect(function()
		if not selectedId then
			return
		end
		keybinds[selectedId] = nil
		listening = nil
		refreshBindButton()
		if toggleViews[selectedId] then
			toggleViews[selectedId].bindLabel.Text = "Bind: None"
		end
		status.Text = "Hotkey removed"
		saveConfig()
	end)
	refreshBindButton()
end

local function openSettings(id)
	selectedId = id
	listening = nil
	local info = moduleInfo[id]
	panelTitle.Text = info.name
	panelDesc.Text = info.description
	panel.Visible = true
	for otherId, view in toggleViews do
		local outline = view.card:FindFirstChildOfClass("UIStroke")
		if outline then
			local selected = otherId == id
			outline.Transparency = if selected then 0.62 else 0.9
			outline.Color = theme.text
		end
	end
	clearBody()
	if id == "flight" then
		addSlider(1, "Speed", "flySpeed", 20, 120)
	elseif id == "farm" then
		addSlider(1, "Depth", "farmDepth", 2, 5)
		addSlider(2, "Speed", "farmSpeed", 20, 48)
		local fullNote = Instance.new("TextLabel")
		fullNote.BackgroundTransparency = 1
		fullNote.Size = UDim2.new(1, 0, 0, 48)
		fullNote.Font = Enum.Font.Gotham
		fullNote.TextSize = 13
		fullNote.TextWrapped = true
		fullNote.TextXAlignment = Enum.TextXAlignment.Left
		fullNote.TextYAlignment = Enum.TextYAlignment.Top
		fullNote.TextColor3 = theme.subtle
		fullNote.Text = "Stops at 40 estimated coins without combat or a character reset."
		fullNote.LayoutOrder = 3
		fullNote.Parent = panelBody
	elseif id == "speed" then
		addSlider(1, "Walk speed", "walkSpeed", 16, 50)
	end
	addBindRow()
end

for _, id in moduleOrder do
	local view = makeCard(pages[moduleInfo[id].category], id)
	toggleViews[id] = view
	paintToggle(view, false)
	local function open()
		openSettings(id)
	end
	view.more.MouseButton1Click:Connect(open)
	view.card.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			open()
		end
	end)
	view.track.MouseButton1Click:Connect(function()
		if id == "fling" or id == "autowin" then
			setFlag(id, not flags[id])
		elseif id == "tpgun" then
			setFlag("tpgun", true)
		elseif id == "farm" then
			toggleFarm()
		else
			setFlag(id, not flags[id])
		end
	end)
end

local menuCard = Instance.new("Frame")
menuCard.Size = UDim2.new(1, -8, 0, 72)
menuCard.BackgroundColor3 = theme.surface
menuCard.BackgroundTransparency = 0.93
menuCard.BorderSizePixel = 0
menuCard.Parent = pages.Settings
corner(menuCard, 12)
stroke(menuCard, 0.9)

local menuTitle = Instance.new("TextLabel")
menuTitle.BackgroundTransparency = 1
menuTitle.Position = UDim2.fromOffset(12, 8)
menuTitle.Size = UDim2.new(1, -24, 0, 18)
menuTitle.Font = Enum.Font.GothamBold
menuTitle.TextSize = 15
menuTitle.TextXAlignment = Enum.TextXAlignment.Left
menuTitle.TextColor3 = theme.text
menuTitle.Text = "Menu key"
menuTitle.Parent = menuCard

menuBind = Instance.new("TextButton")
menuBind.Position = UDim2.fromOffset(12, 32)
menuBind.Size = UDim2.fromOffset(120, 22)
menuBind.BackgroundColor3 = theme.button
menuBind.Font = Enum.Font.GothamMedium
menuBind.TextSize = 13
menuBind.TextColor3 = theme.text
menuBind.Text = "None"
menuBind.Parent = menuCard
corner(menuBind, 6)
menuBind.MouseButton1Click:Connect(function()
	listening = "menu"
	menuBind.Text = "Press"
	status.Text = "Press a key for the menu. Escape cancels."
end)

local unloadButton = Instance.new("TextButton")
unloadButton.Size = UDim2.new(1, -8, 0, 40)
unloadButton.BackgroundColor3 = theme.surface
unloadButton.BackgroundTransparency = 0.78
unloadButton.Font = Enum.Font.GothamBold
unloadButton.TextSize = 14
unloadButton.TextColor3 = Color3.fromRGB(255, 255, 255)
unloadButton.Text = "Unload"
unloadButton.Parent = pages.Settings
corner(unloadButton, 12)

-- Keep asset IDs as strings until an API requires a number.
local function parseEmoteId(text)
	local value = string.lower(text:match("^%s*(.-)%s*$"))
	local id = value:match("^(%d+)$") or value:match("^rbxassetid://(%d+)$")
	local catalog = false
	if not id then
		local path = value:match("^https?://www%.roblox%.com/(.+)$")
			or value:match("^https?://roblox%.com/(.+)$")
			or value:match("^https?://create%.roblox%.com/(.+)$")
		if not path then return nil end
		path = path:gsub("^[a-z][a-z]%-[a-z][a-z]/", ""):gsub("^[a-z][a-z]/", "")
		path = path:match("^[^?#]*")
		id = (path .. "/"):match("^catalog/(%d+)/")
		catalog = id ~= nil
		id = id or (path .. "/"):match("^library/(%d+)/") or (path .. "/"):match("^store/asset/(%d+)/")
	end
	if not id then return nil end
	id = id:gsub("^0+", "")
	if id == "" or #id > 16 or tonumber(id) > 9007199254740991 then return nil end
	return id, catalog
end

local function createEmotePlayer(page)
	local marketplace = game:GetService("MarketplaceService")
	local accent, muted, ink = theme.accent, theme.subtle, theme.well
	local card = block(page, 0, 0, 512, 309, theme.base)
	card.Name = "EmotePlayer"
	studio.emoteCard = card
	card.BackgroundTransparency = 1

	local function button(name, text, x, y, width, height)
		local item = Instance.new("TextButton")
		item.Name = name
		item.Position = UDim2.fromOffset(x, y)
		item.Size = UDim2.fromOffset(width, height)
		item.BorderSizePixel = 0
		item.BackgroundTransparency = 1
		item.Font = Enum.Font.GothamMedium
		item.TextColor3 = theme.text
		item.TextSize = 13
		item.Text = text
		item.Parent = card
		return item
	end

	local inputBar = block(card, 1, 1, 510, 50, accent, 16)
	inputBar.BackgroundTransparency = 0.9
	stroke(inputBar, 0.84)
	local field = Instance.new("TextBox")
	field.Name = "AssetId"
	field.Position = UDim2.fromOffset(16, 0)
	field.Size = UDim2.fromOffset(388, 50)
	field.BackgroundTransparency = 1
	field.Text = ""
	field.Font = Enum.Font.GothamMedium
	field.TextColor3 = theme.text
	field.TextSize = 15
	field.PlaceholderText = "Paste an emote ID or Roblox link"
	field.PlaceholderColor3 = muted
	field.ClearTextOnFocus = false
	field.TextXAlignment = Enum.TextXAlignment.Left
	field.ClipsDescendants = true
	field.Parent = inputBar

	local play = button("Play", "Play", 421, 8, 83, 36)
	play.BackgroundTransparency = 0
	play.BackgroundColor3, play.TextColor3 = accent, ink
	play.Font = Enum.Font.GothamBold
	corner(play, 12)

	local message = caption(card, "Emote player", 1, 66, 394, 38, 21, accent)
	message.Name = "Playback"
	local clock = caption(card, "0:00 / 0:00", 406, 74, 104, 23, 12, muted)
	clock.TextXAlignment = Enum.TextXAlignment.Right
	clock.Font = Enum.Font.GothamMedium
	local timeline = button("Timeline", "", 1, 99, 510, 24)
	local rail = block(timeline, 0, 10, 510, 4, accent, 2)
	rail.BackgroundTransparency = 0.76
	local progress = block(rail, 0, 0, 0, 4, accent, 2)
	local freeze = button("Freeze", "Freeze", 0, 124, 70, 34)
	freeze.TextXAlignment = Enum.TextXAlignment.Left
	freeze.TextColor3 = muted
	local loop = button("Loop", "Loop on", 82, 124, 87, 34)
	loop.TextXAlignment = Enum.TextXAlignment.Left
	local rate = button("Speed", "1×", 221, 124, 94, 34)
	rate.TextXAlignment = Enum.TextXAlignment.Right
	local slider = button("RateSlider", "", 332, 124, 174, 34)
	local speedBar = block(slider, 0, 15, 174, 4, accent, 2)
	speedBar.BackgroundTransparency = 0.76
	local thumb = block(speedBar, 0, 2, 12, 12, accent, 6)
	thumb.AnchorPoint = Vector2.new(0.5, 0.5)

	block(card, 1, 167, 510, 1, accent).BackgroundTransparency = 0.84
	local viewButton = button("FavoriteView", "Recent", 0, 170, 74, 31)
	viewButton.TextXAlignment = Enum.TextXAlignment.Left
	local favButton = button("Favorites", "Favorites", 76, 170, 92, 31)
	local shuffle = button("Shuffle", "Shuffle", 300, 170, 108, 31)
	local saveButton = button("SaveDance", "Save", 410, 170, 100, 31)
	saveButton.TextXAlignment = Enum.TextXAlignment.Right
	local favorites = studio.data.favorites
	local showFavorites, shuffleOn, shuffleTime = false, false, 0
	local recent = {
		{ id = "3576686446", name = "Hello", catalog = true },
		{ id = "3360692915", name = "Tilt", catalog = true },
		{ id = "3576968026", name = "Shrug", catalog = true },
	}
	local rows = {}
	local current, pendingText, resume
	local catalogBusy = false
	local speed, looping = 1, true

	local function savedIndex(id)
		for i, entry in favorites do
			if entry.id == id then return i end
		end
	end

	local function renderRecent()
		viewButton.TextColor3 = if showFavorites then muted else accent
		favButton.TextColor3 = if showFavorites then accent else muted
		shuffle.Text = if shuffleOn then "Shuffle on" else "Shuffle"
		saveButton.Text = if current and savedIndex(current.id) then "Remove" else "Save"
		saveButton.TextColor3 = if current and current.ready then accent else muted
		for i, row in rows do
			local entry = (if showFavorites then favorites else recent)[i]
			row.title.Text = if entry then entry.name else "Play a dance, then tap Save"
			row.number.Text = if showFavorites then "Alt + " .. i else entry.id
			local playing = current and entry and current.id == entry.id
			row.dot.Visible = playing
			row.title.Position = UDim2.fromOffset(if playing then 17 else 1, 0)
			row.title.Font = if playing then Enum.Font.GothamBold else Enum.Font.GothamMedium
		end
	end

	local function remember(session)
		for i, entry in recent do
			if entry.id == session.id then
				table.remove(recent, i)
				break
			end
		end
		table.insert(recent, 1, {
			id = session.id, name = session.name, catalog = session.catalog,
			uri = session.animation.AnimationId,
		})
		recent[4] = nil
		renderRecent()
	end

	local function clearSession(session)
		if session.ended then session.ended:Disconnect() end
		if session.died then session.died:Disconnect() end
		if session.description then
			pcall(function() session.description:RemoveEmote(session.key) end)
			session.description = nil
		end
		if session.track then
			session.track:Stop(0.1)
			if session.animation then session.track:Destroy() end
			session.track = nil
		end
		if session.animation then
			session.animation:Destroy()
			session.animation = nil
		end
	end

	local function showMessage(text, detail)
		message.Text = text
		message.TextSize = if detail then 13 else 21
		message.TextWrapped = detail == true
		message.Font = if detail then Enum.Font.GothamMedium else Enum.Font.GothamBold
		message.Size = UDim2.fromOffset(if detail then 510 else 394, 38)
		clock.Visible = not detail
	end

	local function stopPlayback(reason, switching)
		if not switching then shuffleOn = false end
		shuffleTime = 0
		pendingText, resume = nil, nil
		local previous = current
		current = nil
		if previous then clearSession(previous) end
		renderRecent()
		clock.Text = "0:00 / 0:00"
		progress.Size = UDim2.fromScale(0, 1)
		play.Text = "Play"
		freeze.Text = "Freeze"
		freeze.TextColor3 = muted
		showMessage(reason or "Emote player", reason ~= nil and #reason > 22)
	end

	local function updatePlayback()
		local session = current
		rate.Text = "Speed   " .. tostring(speed) .. "×"
		thumb.Position = UDim2.new((speed - 0.25) / 2.75, 0, 0.5, 0)
		loop.Text = if looping then "Loop on" else "Loop off"
		loop.TextColor3 = if looping then accent else muted
		if not session or not session.ready then return end
		session.track.Looped = looping
		session.track:AdjustSpeed(if session.frozen then 0 else speed)
		freeze.Text = if session.frozen then "Resume" else "Freeze"
		freeze.TextColor3 = accent
		showMessage(session.name)
	end

	-- Resolve the catalog wrapper once. The default Animate script can stop
	-- its own emote on movement, so playback uses a separate track.
	local function resolveCatalog(session, humanoid, animator)
		local description = humanoid:FindFirstChildOfClass("HumanoidDescription")
		if not description or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
			return "Catalog emotes need an R15 avatar with a HumanoidDescription."
		end
		session.key = "Vanta" .. HttpService:GenerateGUID(false)
		session.description = description
		description:AddEmote(session.key, tonumber(session.id))
		local before = {}
		for _, playing in animator:GetPlayingAnimationTracks() do before[playing] = true end
		local played = humanoid:PlayEmoteAsync(session.key)
		if not played then return "Cannot start this emote. Try it once while idle." end
		local candidate
		for _, playing in animator:GetPlayingAnimationTracks() do
			if not before[playing] and playing.IsPlaying and playing.Animation
				and playing.Priority ~= Enum.AnimationPriority.Movement
				and playing.Priority ~= Enum.AnimationPriority.Idle then
				if candidate then return "Several tracks started together. Please retry." end
				candidate = playing
			end
		end
		if not candidate then return "Couldn't identify this emote. Try once while idle." end
		session.uri = candidate.Animation.AnimationId
		candidate:Stop(0.1)
		if session.description then
			description:RemoveEmote(session.key)
			session.description = nil
		end
	end

	local function loadTrack(session, humanoid, animator)
		for _, entry in recent do
			if entry.id == session.id then
				session.name, session.catalog, session.uri = entry.name, entry.catalog, entry.uri
				break
			end
		end
		if not session.uri and not session.catalog then
			local ok, info = pcall(function()
				return marketplace:GetProductInfoAsync(tonumber(session.id), Enum.InfoType.Asset)
			end)
			if current ~= session then return end
			if ok and info then
				session.catalog = info.AssetTypeId == Enum.AvatarAssetType.EmoteAnimation.Value
				if not session.catalog and info.AssetTypeId ~= Enum.AssetType.Animation.Value then
					return "That item is not an emote or animation."
				end
				session.name = info.Name
			end
		end
		while catalogBusy and current == session do task.wait() end
		if current ~= session then return end
		if session.catalog and not session.uri then
			catalogBusy = true
			local success, problem = pcall(resolveCatalog, session, humanoid, animator)
			catalogBusy = false
			if not success then return "Could not start this emote. Check avatar and permissions." end
			if problem then return problem end
			if current ~= session then return end
		end

		local animation = Instance.new("Animation")
		session.animation = animation
		animation.AnimationId = session.uri or "rbxassetid://" .. session.id
		local dance = animator:LoadAnimation(animation)
		if current ~= session then dance:Destroy() return end
		session.track = dance
		dance.Priority = Enum.AnimationPriority.Action
		dance.Looped = looping
		dance:Play(0.12, 1, if session.frozen then 0 else speed)
		while current == session and dance.Length == 0 do task.wait(0.05) end
		if current ~= session then return end
		if not dance.IsPlaying then return "Playback stopped. Check asset permissions and rig." end
		session.ended = dance.Stopped:Connect(function()
			if current ~= session or humanoid.Health <= 0 or unloaded then return end
			if not looping then stopPlayback("Finished") return end
			-- Recover from an interruption without fighting a permanent rejection.
			local now = os.clock()
			if not session.window or now - session.window > 2 then
				session.window, session.restarts = now, 0
			end
			session.restarts += 1
			if session.restarts > 3 then
				stopPlayback("Playback interrupted repeatedly. Press Play to retry.")
				return
			end
			task.defer(function()
				if current ~= session or humanoid.Health <= 0 or unloaded or dance.IsPlaying then return end
				if not looping then stopPlayback("Finished") return end
				dance:Play(0.08, 1, if session.frozen then 0 else speed)
				if session.position then dance.TimePosition = math.min(session.position, dance.Length) end
			end)
		end)
		session.ready = true
		updatePlayback()
		remember(session)
	end

	local function detach()
		if not current then return end
		local previous = current
		stopPlayback("Stopped on respawn")
		if looping and previous.ready and not unloaded then
			resume = { id = previous.id, catalog = previous.catalog, frozen = previous.frozen }
			play.Text = "Stop"
			showMessage("Waiting for your avatar. Stop to cancel.", true)
		end
	end

	local function start(id, catalog, frozen)
		if unloaded then return end
		stopPlayback(nil, true)
		if not id then
			showMessage("Enter an animation ID or a Roblox link.", true)
			return
		end
		local character = localPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
		if not animator or humanoid.Health <= 0 then
			showMessage("Wait for your avatar to spawn, then press Play.", true)
			return
		end
		local session = { id = id, name = id, catalog = catalog, frozen = frozen }
		current = session
		play.Text = "Stop"
		showMessage("Loading…")
		session.died = humanoid.Died:Connect(function()
			if current == session then detach() end
		end)
		task.delay(10, function()
			if current == session and not session.ready then
				stopPlayback("Load timed out. Check the ID, permissions and avatar rig.")
			end
		end)
		local ok, problem = pcall(loadTrack, session, humanoid, animator)
		if current ~= session then
			clearSession(session)
		elseif not ok then
			stopPlayback("Can't play this asset. Check the ID, permissions and avatar rig.")
		elseif problem then
			stopPlayback(problem)
		end
	end

	local function replay(entry)
		if not entry then return end
		field.Text = entry.id
		start(entry.id, entry.catalog)
	end
	studio.favoriteKey = function(input)
		if not (UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt) or UserInputService:IsKeyDown(Enum.KeyCode.RightAlt)) then return false end
		local slot = table.find({ Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three }, input.KeyCode)
		local entry = slot and favorites[slot]
		if not entry then return false end
		if current and current.id == entry.id then stopPlayback() else replay(entry) end
		return true
	end
	track(viewButton.Activated, function() showFavorites = false renderRecent() end)
	track(favButton.Activated, function() showFavorites = true renderRecent() end)
	track(saveButton.Activated, function()
		if not current or not current.ready then showMessage("Play a dance first to save it.", true) return end
		local i = savedIndex(current.id)
		if i then
			table.remove(favorites, i)
		elseif #favorites == 3 then
			showFavorites = true
			showMessage("Favorites full. Play a saved dance and tap Remove.", true)
			renderRecent()
			return
		else
			table.insert(favorites, { id = current.id, name = current.name, catalog = current.catalog })
		end
		local persisted = studio.save()
		showFavorites = true
		renderRecent()
		showMessage(if persisted then "Favorites saved" else "Favorites updated for this session", true)
	end)
	track(shuffle.Activated, function()
		shuffleOn, shuffleTime = not shuffleOn, 0
		if shuffleOn then
			looping = true
			if not current then replay(favorites[1] or recent[1]) end
		end
		updatePlayback()
		renderRecent()
	end)
	for i = 1, 3 do
		local row = button("Recent" .. i, "", 0, 201 + (i - 1) * 36, 512, 36)
		local title = caption(row, "", 1, 0, 316, 36, 14, accent)
		local number = caption(row, "", 344, 0, 165, 36, 12, muted)
		number.TextXAlignment = Enum.TextXAlignment.Right
		number.Font = Enum.Font.Gotham
		local dot = block(row, 1, 15, 6, 6, accent, 3)
		rows[i] = { dot = dot, title = title, number = number }
		track(row.MouseEnter, function() number.TextColor3 = accent end)
		track(row.MouseLeave, function() number.TextColor3 = muted end)
		track(row.Activated, function()
			replay((if showFavorites then favorites else recent)[i])
		end)
	end
	renderRecent()
	track(field:GetPropertyChangedSignal("Text"), function()
		pendingText = nil
		if not field:IsFocused() then return end
		local id, catalog = parseEmoteId(field.Text)
		if not id or #id < 6 then return end
		local edit = {}
		pendingText = edit
		task.delay(0.65, function()
			if pendingText == edit and page.Visible and holder.Visible then start(id, catalog) end
		end)
	end)
	track(field.FocusLost, function(enter)
		if enter then start(parseEmoteId(field.Text)) end
	end)
	track(play.Activated, function()
		if current or resume then
			stopPlayback()
		else
			start(parseEmoteId(field.Text))
		end
	end)
	track(timeline.Activated, function(input)
		if not current or not current.ready or not input then return end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local fraction = (input.Position.X - timeline.AbsolutePosition.X) / math.max(1, timeline.AbsoluteSize.X)
		current.track.TimePosition = current.track.Length * math.clamp(fraction, 0, 0.999)
		current.position = current.track.TimePosition
	end)
	local function duration(seconds)
		return string.format("%d:%02d", math.floor(seconds / 60), math.floor(seconds % 60))
	end
	local elapsed = 0
	track(RunService.Heartbeat, function(dt)
		if not current or not current.ready then return end
		if shuffleOn and not current.frozen then
			shuffleTime += dt
			if shuffleTime >= 15 then
				shuffleTime = 0
				local pool = if #favorites >= 2 then favorites else recent
				local candidates = {}
				for _, entry in pool do
					if entry.id ~= current.id then table.insert(candidates, entry) end
				end
				if #candidates > 0 then replay(candidates[math.random(#candidates)]) end
				return
			end
		end
		elapsed += dt
		if elapsed < 0.05 then return end
		elapsed = 0
		local animation = current.track
		if animation.IsPlaying then current.position = animation.TimePosition end
		if not page.Visible or not holder.Visible then return end
		clock.Text = duration(animation.TimePosition) .. " / " .. duration(animation.Length)
		progress.Size = UDim2.fromScale(math.clamp(animation.TimePosition / math.max(animation.Length, 0.001), 0, 1), 1)
	end)
	track(freeze.Activated, function()
		if current and current.ready then
			current.frozen = not current.frozen
			updatePlayback()
		end
	end)
	track(loop.Activated, function()
		looping = not looping
		if not looping then shuffleOn = false renderRecent() end
		if resume and not looping then stopPlayback() end
		updatePlayback()
	end)
	local function setSpeed(value)
		speed = math.clamp(value, 0.25, 3)
		updatePlayback()
	end
	local function setSpeedAt(x)
		local fraction = math.clamp((x - slider.AbsolutePosition.X) / math.max(slider.AbsoluteSize.X, 1), 0, 1)
		setSpeed(0.25 * (1 + math.floor(fraction * 11 + 0.5)))
	end
	track(slider.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			activeSlider = { apply = setSpeedAt, input = input }
			setSpeedAt(input.Position.X)
		end
	end)
	track(rate.Activated, function() setSpeed(1) end)
	updatePlayback()
	track(localPlayer.CharacterRemoving, detach)
	track(localPlayer.CharacterAdded, function(character)
		local request = resume
		if not request then return end
		local humanoid = character:WaitForChild("Humanoid", 8)
		local animator = humanoid and humanoid:WaitForChild("Animator", 8)
		if unloaded or resume ~= request or localPlayer.Character ~= character then return end
		if not animator then stopPlayback("Avatar not ready. Press Play to retry.") return end
		start(request.id, request.catalog, request.frozen)
	end)
	return stopPlayback
end

local stopEmote = createEmotePlayer(pages.Emotes)

-- Effects only own the objects they create. Record game properties before
-- changing them, and leave newer values alone if the experience updates them.
local function installStudio()
	local tweenService = game:GetService("TweenService")
	local data = studio.data
	local notices = caption(screen, "", 0, 0, 340, 34, 13, theme.text)
	notices.AnchorPoint = Vector2.new(0.5, 1)
	notices.Position = UDim2.new(0.5, 0, 1, -38)
	notices.BackgroundColor3 = theme.base
	notices.BackgroundTransparency = 0.18
	notices.TextXAlignment = Enum.TextXAlignment.Center
	notices.Visible = false
	notices.ZIndex = 30
	corner(notices, 12)
	local menuTween
	function studio.animateMenu(visible)
		if menuTween then menuTween:Cancel() end
		if not tweenService then holder.Visible = visible return end
		if visible then
			fitMenu()
			holder.Visible = true
		end
		local target = menuScale.Scale
		if visible then menuScale.Scale = target * 0.95 end
		local tween = tweenService:Create(menuScale, TweenInfo.new(0.12), { Scale = if visible then target else target * 0.95 })
		menuTween = tween
		tween.Completed:Once(function(state)
			if not unloaded and menuTween == tween and state == Enum.PlaybackState.Completed then
				holder.Visible = visible
				menuTween = nil
			end
		end)
		tween:Play()
	end
	local noticeId = 0
	local function notify(text)
		status.Text = text
		if not studio.prefs.notices or studio.prefs.clean or unloaded then return end
		noticeId += 1
		local id = noticeId
		notices.Text, notices.Visible = text, true
		notices.TextTransparency = 0
		task.delay(2.1, function()
			if unloaded or id ~= noticeId then return end
			tweenService:Create(notices, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
			task.delay(0.26, function()
				if not unloaded and id == noticeId then notices.Visible = false end
			end)
		end)
	end

	local saved, graphics, trailParts = {}, {}, {}
	local function restore(group)
		for obj, changes in group do
			if obj.Parent then
				for property, state in changes do
					if obj[property] == state.applied then obj[property] = state.original end
				end
			end
		end
		table.clear(group)
	end
	local function override(group, object, property, value)
		group[object] = group[object] or {}
		local changes = group[object]
		if changes[property] == nil then changes[property] = { original = object[property] } end
		object[property] = value
		changes[property].applied = object[property]
	end
	local function create(objects, className, parent, props)
		local obj = Instance.new(className)
		table.insert(objects, obj)
		obj.Name = "Menu_" .. className
		for key, value in props do obj[key] = value end
		obj.Parent = parent
		return obj
	end
	local function destroy(objects)
		for i = #objects, 1, -1 do objects[i]:Destroy() end
		table.clear(objects)
	end

	local grades = {
		{ "Original" },
		{ "Warm film", 255, 234, 211, 0.08, 0.12 },
		{ "Crisp", 242, 249, 255, 0.13, 0.18 },
		{ "Soft dusk", 237, 214, 255, 0.045, 0.06 },
	}
	local times = { 0, 6.6, 13, 17.8, 0.25 }
	local sky = {}
	function studio.setSky(suspended)
		restore(sky)
		if not suspended and studio.prefs.sky > 1 then
			override(sky, Lighting, "ClockTime", times[studio.prefs.sky])
		end
	end
	local blur, previousLook, sceneCamera, fovTween, originalFov, goalFov
	local function releaseFov()
		local inProgress = fovTween and fovTween.PlaybackState == Enum.PlaybackState.Playing
		if fovTween then fovTween:Cancel() end
		if sceneCamera and originalFov and sceneCamera.Parent and (inProgress or math.abs(sceneCamera.FieldOfView - goalFov) < 0.1) then
			sceneCamera.FieldOfView = originalFov
		end
		sceneCamera, originalFov, fovTween, goalFov, previousLook = nil, nil, nil, nil, nil
	end
	local function applyFov()
		local cam = workspace.CurrentCamera
		local p = studio.prefs
		if cam ~= sceneCamera then releaseFov() end
		if not cam or (p.fov == 0 and not p.cinema) then releaseFov() return end
		if fovTween then fovTween:Cancel() end
		sceneCamera = cam
		originalFov = originalFov or cam.FieldOfView
		goalFov = if p.fov > 0 then p.fov else 58
		fovTween = tweenService:Create(cam, TweenInfo.new(0.35), { FieldOfView = goalFov })
		fovTween:Play()
	end
	local function visuals()
		restore(saved)
		destroy(graphics)
		blur, previousLook = nil, nil
		local p = studio.prefs
		studio.setSky(flags.fullbright)
		if p.boost then
			override(saved, Lighting, "GlobalShadows", false)
			for _, effect in Lighting:GetChildren() do
				if effect:IsA("BloomEffect") or effect:IsA("SunRaysEffect") or effect:IsA("DepthOfFieldEffect") then
					override(saved, effect, "Enabled", false)
				end
			end
		end
		local g = grades[p.grade]
		if p.grade > 1 then
			create(graphics, "ColorCorrectionEffect", Lighting, {
				TintColor = Color3.fromRGB(g[2], g[3], g[4]), Contrast = g[5], Saturation = g[6], Brightness = 0.02,
			})
			if not p.boost then
				create(graphics, "BloomEffect", Lighting, { Intensity = 0.22, Size = 22, Threshold = 1.1 })
				create(graphics, "SunRaysEffect", Lighting, { Intensity = 0.07, Spread = 0.6 })
			end
		end
		if p.blur and not p.boost then blur = create(graphics, "BlurEffect", Lighting, { Size = 0 }) end
		if p.cinema then
			local layer = create(graphics, "ScreenGui", guiParent, {
				DisplayOrder = screen.DisplayOrder - 1, IgnoreGuiInset = true, ResetOnSpawn = false,
			})
			for _, y in { 0, 0.915 } do
				create(graphics, "Frame", layer, { BorderSizePixel = 0, BackgroundColor3 = theme.base,
					Size = UDim2.fromScale(1, 0.085), Position = UDim2.fromScale(0, y) })
			end
		end
		applyFov()
	end

	local originals, watched, added = {}, nil, nil
	local function applyAnimations(character)
		local p = studio.prefs
		if p.pack == 1 then return end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local animate = character:FindFirstChild("Animate")
		if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 or not animate then return end
		local pack = packs[p.pack]
		local states = { run = 2, walk = 3, jump = 4, idle = 5, fall = 8, swim = 9, swimidle = 10, climb = 11 }
		for state, index in states do
			local group = animate:FindFirstChild(state)
			if group then
				for _, clip in group:GetChildren() do
					if not clip:IsA("Animation") then continue end
					local slot = index
					if state == "idle" then
						if clip.Name == "Animation2" then slot = 6 end
						if clip.Name == "Animation3" then slot = 7 end
					end
					override(originals, clip, "AnimationId", "rbxassetid://" .. pack[slot])
				end
			end
		end
	end
	local function applyTrail(character)
		local root = character:FindFirstChild("HumanoidRootPart")
		local mode = studio.prefs.trail
		if mode == 1 or not root or #trailParts > 0 then return end
		local a = create(trailParts, "Attachment", root, { Position = Vector3.new(0, 0.3, 0.8) })
		local b = create(trailParts, "Attachment", root, { Position = Vector3.new(0, -0.45, 0.8) })
		local color = ColorSequence.new(theme.text)
		if mode == 3 then
			local keys = {}
			for i = 0, 6 do keys[i+1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 0.8, 1)) end
			color = ColorSequence.new(keys)
		elseif mode == 4 then
			color = ColorSequence.new(Color3.fromRGB(111, 221, 255), Color3.fromRGB(176, 104, 255))
		end
		create(trailParts, "Trail", a, { Attachment0 = a, Attachment1 = b, Color = color,
			FaceCamera = true, LightEmission = 0.7, Lifetime = 0.6, MinLength = 0.04,
			WidthScale = NumberSequence.new(1, 0), Transparency = NumberSequence.new(0.12, 1) })
	end
	local function avatar(character)
		if added then added:Disconnect() added = nil end
		restore(originals)
		destroy(trailParts)
		watched = character
		if not character or (studio.prefs.pack == 1 and studio.prefs.trail == 1) then return end
		applyAnimations(character)
		applyTrail(character)
		added = character.DescendantAdded:Connect(function(child)
			if child:IsA("Animation") or child:IsA("Humanoid") or child.Name == "Animate" or child.Name == "HumanoidRootPart" then
				task.defer(function()
					if unloaded or watched ~= character then return end
					applyAnimations(character)
					applyTrail(character)
				end)
			end
		end)
	end
	local respawns = 0
	track(localPlayer.CharacterAdded, function(character)
		respawns += 1
		avatar(character)
	end)
	track(localPlayer.CharacterRemoving, function() avatar(nil) end)

	local order = 0
	local function button(parent, id, text, x, y, w, h)
		local b = Instance.new("TextButton")
		b.Name, b.Text = id, text
		b.Position, b.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
		b.Font, b.TextSize, b.TextColor3 = Enum.Font.GothamMedium, 13, theme.text
		b.BackgroundTransparency, b.BorderSizePixel = 1, 0
		b.Parent = parent
		return b
	end
	local function card(page, title, h)
		order += 1
		local box = block(pages[page], 0, 0, 512, h, theme.text, 12)
		box.BackgroundTransparency = 0.935
		box.LayoutOrder = order - 100
		table.insert(studio.filters, { box = box, title = title, page = page, order = box.LayoutOrder })
		return box
	end
	local function cycleLabel(list, value)
		local choice = list[value]
		return if type(choice) == "table" then choice[1] else choice
	end
	local repaint, musicVolume
	local function changed(key)
		local p = studio.prefs
		if key == "pack" or key == "trail" then
			avatar(localPlayer.Character)
		elseif key == "grade" or key == "sky" or key == "boost" or key == "blur" or key == "cinema" then
			visuals()
		elseif key == "fov" then
			applyFov()
		elseif key == "private" then
			panel.Visible = false
			if refreshPlayerList and (currentCategory == "Game" or studio.query ~= "") then refreshPlayerList() end
		end
		repaint()
		studio.save()
	end
	local function setting(page, key, name, detail, choices)
		local box = card(page, name, 58)
		local spec = studio.filters[#studio.filters]
		spec.key = key
		spec.aliases = detail
		local pin = button(box, "Pin_" .. key, "☆", 0, 8, 38, 42)
		pin.TextSize = 18
		caption(box, name, 40, 9, 300, 19, 14, theme.text)
		local hint = caption(box, detail, 40, 29, 334, 19, 12, theme.subtle)
		hint.Font = Enum.Font.Gotham
		local value = button(box, "Option_" .. key, "", 370, 7, 129, 44)
		value.TextXAlignment = Enum.TextXAlignment.Right
		spec.draw = function()
			local v = studio.prefs[key]
			local pinned = data.pins[key]
			pin.Text = if pinned then "★" else "☆"
			pin.TextColor3 = if pinned then theme.text else theme.subtle
			box.LayoutOrder = spec.order - (if pinned then 100 else 0)
			value.Text = if choices then cycleLabel(choices, v) .. "   ›" else (if v then "On" else "Off")
			value.TextColor3 = if v == false then theme.subtle else theme.text
			if key == "blur" and studio.prefs.boost then hint.Text = "Paused while FPS Boost is on"
			elseif key == "sky" and flags.fullbright then hint.Text = "Turn off Fullbright to see the sky"
			else hint.Text = detail end
		end
		track(pin.Activated, function()
			data.pins[key] = if data.pins[key] then nil else true
			spec.draw()
			list.CanvasPosition = Vector2.zero
			studio.save()
		end)
		track(value.Activated, function()
			local p = studio.prefs
			p[key] = if choices then p[key] % #choices + 1 else not p[key]
			changed(key)
			notify(name .. "   /   " .. (if choices then cycleLabel(choices, p[key]) else value.Text))
		end)
	end
	local function slider(page, key, title, minimum, maximum, step, suffix)
		local box = card(page, title, 52)
		local spec = studio.filters[#studio.filters]
		spec.key = key
		caption(box, title, 14, 0, 160, 52, 14, theme.text)
		local reset = button(box, "Reset_" .. key, "", 421, 4, 80, 44)
		reset.TextXAlignment = Enum.TextXAlignment.Right
		local bar = button(box, "Adjust_" .. key, "", 181, 6, 232, 40)
		local rail = block(bar, 0, 18, 232, 4, theme.text, 2)
		rail.BackgroundTransparency = 0.7
		local thumb = block(rail, 0, 0, 12, 12, theme.text, 6)
		thumb.AnchorPoint = Vector2.new(0.5, 0.5)
		spec.draw = function()
			local v = studio.prefs[key]
			reset.Text = if key == "fov" and v == 0 then "Default" else v .. suffix
			thumb.Position = UDim2.fromScale(math.clamp((v - minimum) / (maximum - minimum), 0, 1), 0.5)
		end
		local function slide(x)
			local f = math.clamp((x - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1)
			local v = minimum + math.floor(f * (maximum - minimum) / step + 0.5) * step
			if v == studio.prefs[key] then return end
			studio.prefs[key] = v
			spec.draw()
			if key == "opacity" then
				frame.BackgroundTransparency = (100 - v) / 100
				panel.BackgroundTransparency = frame.BackgroundTransparency
			elseif key == "volume" then musicVolume()
			elseif key == "fov" then applyFov() end
		end
		track(bar.InputBegan, function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
			activeSlider = { input = input, apply = slide, finish = function() fitMenu() studio.save() end }
			slide(input.Position.X)
		end)
		track(reset.Activated, function()
			studio.prefs[key] = studio.defaults[key]
			changed(key)
		end)
	end

	local profile = card("Settings", "Profiles", 58)
	caption(profile, "Style profile", 14, 6, 160, 22, 14, theme.text)
	local profileNote = caption(profile, "", 14, 29, 302, 18, 12, theme.subtle)
	profileNote.Font = Enum.Font.Gotham
	local slots = {}
	for i = 1, 3 do
		local slot = button(profile, "Profile" .. i, tostring(i), 347 + (i-1) * 52, 9, 44, 40)
		slot.BackgroundColor3 = theme.text
		corner(slot, 10)
		slots[i] = slot
		track(slot.Activated, function()
			if i == data.selected then return end
			data.selected = i
			studio.prefs = data.slots[i]
			visuals()
			avatar(localPlayer.Character)
			repaint()
			local savedToDisk = studio.save()
			notify("Profile " .. i .. (if savedToDisk then " selected" else " selected for this session"))
		end)
	end
	setting("Visuals", "grade", "Shaders", "Color, bloom and soft sunlight", grades)
	setting("Visuals", "sky", "Sky lighting", "Change the local time of day", { "Original", "Sunrise", "Day", "Sunset", "Night" })
	setting("Visuals", "boost", "FPS Boost", "Reduce shadows, bloom and lens effects")
	slider("Visuals", "fov", "Field of view", 45, 100, 1, "°")
	setting("Visuals", "blur", "Motion blur", "Subtle blur while turning the camera")
	setting("Visuals", "cinema", "Cinema", "Letterbox with a smooth zoom")
	-- A compact picker opens in place. Search can also reveal a pack directly.
	do
		local box = card("Character", "Animation pack", 58)
		local spec = studio.filters[#studio.filters]
		spec.key = "pack"
		spec.aliases = "r15 animations packs idle run walk jump fall climb swim"
		local pin = button(box, "Pin_pack", "☆", 0, 8, 38, 42)
		pin.TextSize = 18
		local open = button(box, "Option_pack", "", 38, 0, 460, 58)
		open.TextXAlignment = Enum.TextXAlignment.Right
		caption(open, "Animation pack", 2, 8, 260, 20, 14, theme.text)
		local detail = caption(open, "Choose a movement style", 2, 28, 325, 20, 12, theme.subtle)
		detail.Font = Enum.Font.Gotham
		local expanded, matches = false, nil
		local tiles = {}
		spec.draw = function()
			local pinned = data.pins.pack
			box.LayoutOrder = spec.order - (if pinned then 100 else 0)
			pin.Text = if pinned then "★" else "☆"
			pin.TextColor3 = if pinned then theme.text else theme.subtle
			local selected = studio.prefs.pack
			local visible = expanded or matches ~= nil
			open.Text = packs[selected][1] .. (if visible then "   −" else "   +")
			detail.Text = if visible then "Select a pack or restore your original style" else "15 R15 styles for movement and idle"
			local n = 0
			for i, tile in tiles do
				tile.Visible = visible and (not matches or matches[i] == true)
				if tile.Visible then
					tile.Position = UDim2.fromOffset(12 + n % 4 * 124, 58 + math.floor(n / 4) * 40)
					n += 1
				end
				tile.BackgroundTransparency = if selected == i then 0 else 0.92
				tile.TextColor3 = if selected == i then theme.base else theme.text
			end
			box.Size = UDim2.fromOffset(512, if n == 0 then 58 else 64 + math.ceil(n / 4) * 40)
		end
		spec.reveal = function(found)
			matches = found
			spec.draw()
		end
		track(pin.Activated, function()
			data.pins.pack = if data.pins.pack then nil else true
			spec.draw()
			studio.save()
		end)
		track(open.Activated, function()
			if matches then
				expanded = true
				showCategory("Avatar")
				list.CanvasPosition = Vector2.zero
			else
				expanded = not expanded
			end
			spec.draw()
		end)
		for i, pack in packs do
			local tile = button(box, "Pack_" .. pack[1], pack[1], 0, 0, 116, 34)
			tile.BackgroundColor3 = theme.text
			corner(tile, 10)
			tiles[i] = tile
			track(tile.Activated, function()
				local character = localPlayer.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if i ~= 1 and humanoid and humanoid.RigType ~= Enum.HumanoidRigType.R15 then
					notify("Movement packs require an R15 avatar.")
					return
				end
				studio.prefs.pack = i
				expanded = false
				changed("pack")
				if i == 1 then
					notify("Original animations restored")
				elseif not character or not character:FindFirstChild("Animate") then
					notify(pack[1] .. " saved. Waiting for Animate.")
				else
					notify(pack[1] .. " selected. Move to see the change.")
				end
			end)
		end
	end
	setting("Character", "trail", "Trail", "A fading ribbon behind your avatar", { "Off", "White", "Rainbow", "Ice" })
	local hints = card("Emotes", "Emote favorites and shuffle", 76)
	hints.LayoutOrder = 5
	caption(hints, "Emote favorites", 14, 8, 350, 20, 14, theme.text)
	caption(hints, "Save three dances. Alt + 1, 2 or 3 plays or stops a favorite.", 14, 30, 488, 18, 12, theme.subtle)
	caption(hints, "Shuffle changes dances every 15 seconds. Freeze pauses the timer.", 14, 49, 488, 18, 12, theme.subtle)
	local session = card("Utility", "Session stats", 74)
	local summary = caption(session, "Session", 14, 7, 482, 27, 16, theme.text)
	local stats = caption(session, "Measuring frame rate...", 14, 38, 482, 23, 13, theme.subtle)
	stats.Font = Enum.Font.GothamMedium
	setting("Utility", "meter", "FPS and ping", "Show a compact performance counter")
	setting("Utility", "clean", "Clean HUD", "Hide script overlays and notifications")
	setting("Utility", "private", "Streamer mode", "Alias player names in this menu and its labels")
	slider("Settings", "opacity", "Menu opacity", 55, 100, 1, "%")
	slider("Settings", "scale", "Menu size", 70, 125, 5, "%")
	setting("Settings", "notices", "Notifications", "Show brief messages below the menu")
	menuCard.LayoutOrder = 1
	unloadButton.LayoutOrder = 2

	local audio = card("Utility", "Music playlist", 68)
	local input = Instance.new("TextBox")
	input.Name = "AudioIds"
	input.Size = UDim2.fromOffset(324, 34)
	input.Position = UDim2.fromOffset(14, 1)
	input.BackgroundTransparency = 1
	input.ClearTextOnFocus = false
	input.TextXAlignment = Enum.TextXAlignment.Left
	input.ClipsDescendants = true
	input.Font, input.TextSize, input.TextColor3 = Enum.Font.GothamMedium, 14, theme.text
	input.PlaceholderText, input.PlaceholderColor3 = "Audio IDs, separated by commas", theme.subtle
	input.Text = ""
	input.Parent = audio
	local songLabel = caption(audio, "Use audio allowed in this experience.", 14, 35, 324, 22, 12, theme.subtle)
	local play = button(audio, "MusicPlay", "Play", 342, 12, 76, 44)
	local nextSong = button(audio, "MusicNext", "Next", 422, 12, 76, 44)
	local playlist, index, sound = {}, 0, nil
	local function stopSong()
		if sound then sound:Destroy() sound = nil end
		play.Text, songLabel.Text = "Play", "Stopped"
	end
	musicVolume = function()
		if sound then sound.Volume = studio.prefs.volume / 100 end
	end
	local function advance()
		stopSong()
		if #playlist == 0 or unloaded then return end
		index = index % #playlist + 1
		local title = index .. " / " .. #playlist .. "     " .. playlist[index]
		songLabel.Text, play.Text = "Loading " .. title, "Stop"
		local item = Instance.new("Sound")
		sound = item
		item.SoundId = "rbxassetid://" .. playlist[index]
		item.Parent = game:GetService("SoundService")
		musicVolume()
		item.Ended:Connect(function()
			if sound ~= item then return end
			if index < #playlist then advance() else stopSong() end
		end)
		item.Loaded:Connect(function() if sound == item then songLabel.Text = title end end)
		item:Play()
		if item.IsLoaded then songLabel.Text = title end
		task.delay(10, function()
			if sound == item and not item.IsLoaded then
				stopSong()
				songLabel.Text = "Unavailable audio. Check permission or tap Next."
			end
		end)
	end
	track(play.Activated, function()
		if sound then stopSong() return end
		local parsed = {}
		for token in input.Text:gmatch("[^,%s]+") do
			local id = parseEmoteId(token)
			if not id or #parsed >= 20 then songLabel.Text = "Enter up to 20 valid IDs." return end
			table.insert(parsed, id)
		end
		if #parsed == 0 then songLabel.Text = "Enter at least one audio ID." return end
		playlist, index = parsed, 0
		advance()
	end)
	track(nextSong.Activated, advance)
	slider("Utility", "volume", "Music volume", 0, 100, 5, "%")

	-- Local case files. One open card at a time, with session progress kept
	-- across tab switches and respawns. These never read other players' data.
	local function installCases()
		local rng = Random.new()
		local function shuffled(source)
			local copy = table.clone(source)
			for i = #copy, 2, -1 do
				local j = rng:NextInteger(1, i)
				copy[i], copy[j] = copy[j], copy[i]
			end
			return copy
		end
		local function ink(b, selected)
			b.BackgroundTransparency = if selected then 0 else 0.91
			b.TextColor3 = if selected then theme.base else theme.text
		end
		local function key(box, id, title, x, y, width, onClick)
			local b = button(box, id, title, x, y, width, 35)
			b.BackgroundColor3 = theme.text
			corner(b, 9)
			ink(b, false)
			track(b.Activated, onClick)
			return b
		end
		local function line(box, text, y)
			local label = caption(box, text, 14, y, 484, 20, 13, theme.subtle)
			label.Font = Enum.Font.Gotham
			return label
		end
		local active
		local function file(id, title, subtitle, aliases, height)
			local box = card("Cases", title, 58)
			local spec = studio.filters[#studio.filters]
			spec.aliases = subtitle .. " " .. aliases
			box.Name = id
			local header = button(box, id .. "Open", "+", 0, 0, 496, 58)
			header.TextXAlignment, header.TextSize = Enum.TextXAlignment.Right, 18
			caption(header, title, 14, 7, 448, 21, 14, theme.text)
			caption(header, subtitle, 14, 27, 448, 21, 12, theme.subtle).Font = Enum.Font.Gotham
			local body = block(box, 0, 58, 512, height, theme.text)
			body.Visible, body.BackgroundTransparency = false, 1
			local function expand(open)
				body.Visible = open
				header.Text = if open then "−" else "+"
				box.Size = UDim2.fromOffset(512, 58 + (if open then height else 0))
			end
			track(header.Activated, function()
				local open = not body.Visible
				if active then active(false) end
				active = if open then expand else nil
				expand(open)
				if open then
					task.defer(function()
						if unloaded or not body.Visible or not box.Visible or not pages.Cases.Visible then return end
						local y = (box.AbsolutePosition.Y - list.AbsolutePosition.Y) / math.max(menuScale.Scale, 0.1)
						list.CanvasPosition = Vector2.new(0, math.max(0, list.CanvasPosition.Y + y))
					end)
				end
			end)
			return body
		end

		do
			local box = file("Casebook", "Round journal", "Log your own results by role. Last 50 entries this session.",
				"casebook sheriff innocent murderer hero win streak history stats", 130)
			local roles = { "Innocent", "Sheriff", "Murderer", "Hero" }
			local role, history = 1, {}
			local summary = line(box, "", 49)
			local recent = line(box, "", 78)
			local pick
			local function draw()
				local wins, played, roleWins, streak = 0, 0, 0, 0
				local marks = {}
				for i, row in history do
					if row.won then wins += 1 end
					if row.role == role then
						played += 1
						if row.won then roleWins += 1 end
					end
					if i == streak + 1 and row.won then streak += 1 end
					if i <= 5 then table.insert(marks, roles[row.role]:sub(1, 1) .. (if row.won then " W" else " L")) end
				end
				pick.Text = roles[role] .. "   ›"
				summary.Text = string.format("%d / %d wins overall     ·     %d in a row     ·     %s   %d / %d", wins, #history, streak, roles[role], roleWins, played)
				recent.Text = if #marks == 0 then "Choose your role and tap Win or Loss after a round." else "Newest first      " .. table.concat(marks, "     /     ")
			end
			local function log(won)
				table.insert(history, 1, { role = role, won = won })
				history[51] = nil
				draw()
			end
			pick = key(box, "JournalRole", "", 14, 2, 150, function()
				role = role % #roles + 1
				draw()
			end)
			key(box, "JournalWin", "Win", 172, 2, 102, function() log(true) end)
			key(box, "JournalLoss", "Loss", 282, 2, 102, function() log(false) end)
			key(box, "JournalUndo", "Undo", 392, 2, 106, function()
				if history[1] then
					table.remove(history, 1)
					draw()
				end
			end)
			draw()
		end

		do
			local box = file("Bingo", "Lobby bingo", "Mark sights across rounds. Complete rows, columns or diagonals.",
				"challenge board observation checklist scavenger", 182)
			local pool = { "Matching outfits", "Gold weapon", "Dancing duo", "Floating pet", "A radio", "Pumpkin head",
				"Two sheriffs' hats", "A secret door", "Snow effect", "A trade request", "Tiny avatar", "Rainbow trail",
				"A beach ball", "A teddy bear", "A bacon hair", "A skateboard", "A lobby fountain", "A sword on a back",
				"Same map twice", "A ghost costume", "A hero victory", "A coin in a vent", "A jukebox", "A full coin bag" }
			local patterns = { {1,2,3}, {4,5,6}, {7,8,9}, {1,4,7}, {2,5,8}, {3,6,9}, {1,5,9}, {3,5,7} }
			local tiles, marks = {}, {}
			local score = line(box, "", 138)
			local function draw()
				local n = 0
				for _, row in patterns do
					if marks[row[1]] and marks[row[2]] and marks[row[3]] then n += 1 end
				end
				for i, tile in tiles do ink(tile, marks[i]) end
				score.Text = if n == 0 then "Tap to mark or undo a sighting." else "BINGO     /     " .. n .. " of 8 lines"
			end
			local function reset()
				local deck = shuffled(pool)
				marks = { [5] = true }
				for i, tile in tiles do tile.Text = if i == 5 then "FREE" else deck[i] end
				draw()
			end
			for i = 1, 9 do
				tiles[i] = key(box, "Bingo" .. i, "", 14 + (i-1)%3*164, 2 + math.floor((i-1)/3)*42, 156, function()
					if i ~= 5 then
						marks[i] = not marks[i]
						draw()
					end
				end)
			end
			key(box, "BingoReset", "New board", 370, 130, 128, reset)
			reset()
		end

		do
			local box = file("Vault", "Bank safe", "Crack three different digits from 0 to 5 in six tries.",
				"safecracker vault bank mystery code logic puzzle mastermind", 212)
			local secret, guess, wheels, rows = {}, {}, {}, {}
			local tries, done = 0, false
			local hint = line(box, "", 46)
			local function reset()
				secret = shuffled({0,1,2,3,4,5})
				guess, tries, done = {0,1,2}, 0, false
				for i, b in wheels do b.Text = tostring(guess[i]) end
				for _, row in rows do row.Text = "" end
				hint.Text = "Tap digits to cycle. Exact = right spot. Misplaced = wrong spot."
			end
			local function check()
				if done then return end
				if guess[1] == guess[2] or guess[1] == guess[3] or guess[2] == guess[3] then
					hint.Text = "Each digit must be different. No attempt used."
					return
				end
				local exact, misplaced = 0, 0
				for i, digit in guess do
					for j = 1, 3 do
						if digit == secret[j] then
							if i == j then exact += 1 else misplaced += 1 end
						end
					end
				end
				tries += 1
				rows[tries].Text = string.format("%02d      %d  %d  %d          %d exact     /     %d misplaced", tries, guess[1], guess[2], guess[3], exact, misplaced)
				done = exact == 3 or tries == 6
				if exact == 3 then hint.Text = "Vault open! Solved in " .. tries .. " / 6."
				elseif done then hint.Text = "Locked out. The combination was " .. table.concat(secret, " ", 1, 3) .. "."
				else hint.Text = (6 - tries) .. " guesses left. Tap digits to adjust your code." end
			end
			for i = 1, 3 do
				wheels[i] = key(box, "Dial" .. i, "", 14 + (i-1)*70, 2, 62, function()
					if done then return end
					guess[i] = (guess[i] + 1) % 6
					wheels[i].Text = tostring(guess[i])
				end)
			end
			for i = 1, 6 do rows[i] = line(box, "", 68 + (i-1)*21) end
			ink(key(box, "VaultCheck", "Try code", 224, 2, 142, check), true)
			key(box, "VaultReset", "New safe", 374, 2, 124, reset)
			reset()
		end

		do
			local box = file("Pairs", "Evidence pairs", "Match six pairs of evidence cards. Beat your best move count.",
				"memory game lobby flip matching clues", 180)
			local cards, deck, matched = {}, {}, {}
			local first, pending, best
			local moves, found = 0, 0
			local score = line(box, "", 138)
			local function draw()
				for i, b in cards do
					local face = matched[i] or first == i or pending == i
					b.Text = if face then deck[i] else "?"
					ink(b, matched[i])
				end
				score.Text = string.format("%d / 6 pairs    ·    %d moves    ·    Best   %s", found, moves, tostring(best or "—"))
			end
			local function reset()
				local pool = shuffled({ "Sheriff", "Coin", "Knife", "Key", "Footprint", "Safe", "Radio", "Vent", "Mask", "Badge", "Pet", "Glove" })
				for i = 1, 6 do pool[i + 6] = pool[i] end
				deck, matched, first, pending = shuffled(pool), {}, nil, nil
				moves, found = 0, 0
				draw()
			end
			local function flip(i)
				if pending or matched[i] or first == i then return end
				if not first then
					first = i
					draw()
					return
				end
				moves += 1
				if deck[first] == deck[i] then
					matched[first], matched[i] = true, true
					found += 1
					first = nil
					if found == 6 then
						best = math.min(best or moves, moves)
						notify("Evidence matched in " .. moves .. " moves")
					end
				else
					pending = i
					local round = deck
					task.delay(0.8, function()
						if unloaded or round ~= deck then return end
						first, pending = nil, nil
						draw()
					end)
				end
				draw()
			end
			for i = 1, 12 do
				cards[i] = key(box, "Pair" .. i, "", 14 + (i-1)%4*123, 2 + math.floor((i-1)/4)*42, 115, function() flip(i) end)
			end
			key(box, "PairsReset", "New deal", 370, 130, 128, reset)
			reset()
		end

		do
			local box = file("Whodunit", "Whodunit", "One fictional culprit. Use four statements to solve the case.",
				"detective logic alibi suspects deduction puzzle testimonies", 210)
			local names, clues, labels, choices = { "Ash", "Kit", "Rae", "Fox" }, {}, {}, {}
			local culprit, solved, streak = 1, false, 0
			local prompt, result = line(box, "", 0), line(box, "", 172)
			local function truth(i, accused)
				local claim = clues[i]
				return if claim > 0 then claim == accused else -claim ~= accused
			end
			local function reset()
				-- Exhaust the four possible culprits. Only offer a unique solution.
				local total
				for attempt = 1, 25 do
					for i = 1, 4 do
						clues[i] = rng:NextInteger(1, 4) * (if rng:NextInteger(0, 1) == 0 then 1 else -1)
					end
					if attempt == 25 then clues = {1,1,-2,-3} end
					local counts = {0,0,0,0}
					for who = 1, 4 do
						for i = 1, 4 do if truth(i, who) then counts[who] += 1 end end
					end
					for _, who in shuffled({1,2,3,4}) do
						local n = counts[who]
						if n == 0 or n == 4 then continue end
						local unique = true
						for other, count in counts do
							if who ~= other and n == count then unique = false end
						end
						if unique then
							culprit, total = who, n
							break
						end
					end
					if total then break end
				end
				solved = false
				prompt.Text = "Exactly " .. total .. (if total == 1 then " statement is true." else " statements are true.") .. " Who did it?"
				for i, claim in clues do
					local name = names[math.abs(claim)]
					local say = if math.abs(claim) == i then (if claim > 0 then "I did it." else "I am innocent.")
						else name .. (if claim > 0 then " did it." else " is innocent.")
					labels[i].Text = names[i] .. "     /     " .. say
					ink(choices[i], false)
				end
				result.Text = "Pick one suspect.     Streak   " .. streak
			end
			local function accuse(who)
				if solved then return end
				solved = true
				streak = if who == culprit then streak + 1 else 0
				ink(choices[culprit], true)
				for i, label in labels do label.Text ..= if truth(i, culprit) then "     ·     TRUE" else "     ·     FALSE" end
				result.Text = (if who == culprit then "Correct!   " else "It was " .. names[culprit] .. ".   ") .. "Streak   " .. streak
			end
			for i, name in names do
				labels[i] = line(box, "", 23 + (i-1)*23)
				choices[i] = key(box, "Accuse" .. i, name, 14 + (i-1)*123, 122, 115, function() accuse(i) end)
			end
			key(box, "CaseReset", "New case", 370, 164, 128, reset)
			reset()
		end
	end
	installCases()

	-- Profile effects only touch our own character, temporary scenery and HUD.
	local function installLocalEffects()
		setting("Character", "specter", "Pocket ghost", "A floating shoulder companion with three faces", { "Off", "Boo", "Sleepy", "Shade" })
		setting("Character", "prints", "Phantom footprints", "Leave fading shoe prints on the ground", { "Off", "Chalk", "Ink", "Ice" })
		setting("Visuals", "finder", "Evidence camera", "Screenshot frames with a live timer or thirds grid", { "Off", "CCTV", "Film", "Grid" })
		setting("Visuals", "obit", "Last words", "Show a knockout card when your avatar dies", { "Off", "Case file", "Noir", "Comedy" })

		local rng = Random.new()
		local character, human, root, born, dead
		local died, added, removed, walking, float
		local friend, report, finder, clockLabel, clockStart
		local face, footprints, lens = 1, 1, 1
		local pool = {}
		local function clearGhost()
			if float then
				float:Cancel()
				float = nil
			end
			if friend then
				friend:Destroy()
				friend = nil
			end
			face = 1
		end
		local function ghost(mode)
			clearGhost()
			if mode == 1 then return end
			face = mode
			friend = Instance.new("BillboardGui")
			friend.Name, friend.Adornee = "PocketGhost", root
			friend.Size = UDim2.fromOffset(48, 52)
			friend.StudsOffset = Vector3.new(1.85, 1.1, 0)
			friend.LightInfluence, friend.MaxDistance = 0, 55
			friend.Parent = localPlayer:FindFirstChildOfClass("PlayerGui") or guiParent
			local shell = if mode == 4 then theme.button else theme.text
			local eyes = if mode == 4 then theme.text else theme.base
			block(friend, 6, 4, 36, 36, shell, 18)
			block(friend, 6, 21, 36, 18, shell)
			for i = 0, 2 do block(friend, 6 + i*12, 33, 12, 13, shell, 6) end
			for _, x in {14, 28} do
				local eye = block(friend, x, 18, 6, if mode == 3 then 2 else 8, eyes, 3)
				if mode == 4 then eye.Rotation = if x == 14 then -24 else 24 end
			end
			block(friend, 22, 27, 4, if mode == 2 then 6 else 2, eyes, 2)
			if mode == 3 then caption(friend, "z", 35, 0, 12, 14, 12, theme.text) end
			float = tweenService:Create(friend, TweenInfo.new(1.25, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ StudsOffset = Vector3.new(1.85, 1.58, 0) })
			float:Play()
		end

		local function clearSteps()
			if walking then
				walking:Disconnect()
				walking = nil
			end
			for _, piece in pool do
				piece.fade:Cancel()
				piece.part:Destroy()
			end
			table.clear(pool)
			footprints = 1
		end
		local function steps(mode)
			clearSteps()
			if mode == 1 then return end
			footprints = mode
			local paint = if mode == 2 then theme.text elseif mode == 3 then theme.base else Color3.fromRGB(150, 227, 255)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { character }
			params.RespectCanCollide = true
			local previous, elapsed, cursor, side = root.Position, 0, 0, 1
			-- Recycle at most twelve two-piece soles. No touch, query or collision.
			local function stamp(cf, length)
				cursor = cursor % 24 + 1
				local item = pool[cursor]
				if not item then
					local part = Instance.new("Part")
					part.Name, part.Anchored, part.CastShadow = "LocalFootprint", true, false
					part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
					part.Size, part.Color = Vector3.new(0.38, 0.025, length), paint
					part.Material = Enum.Material.SmoothPlastic
					item = { part = part, fade = tweenService:Create(part, TweenInfo.new(1.6, Enum.EasingStyle.Linear), { Transparency = 1 }) }
					pool[cursor] = item
				end
				item.fade:Cancel()
				item.part.CFrame, item.part.Transparency = cf, 0.23
				item.part.Parent = workspace
				item.fade:Play()
			end
			walking = RunService.Heartbeat:Connect(function(dt)
				elapsed += dt
				if elapsed < 0.1 or not root or not root.Parent or not human or not human.Parent then return end
				elapsed = 0
				local pos = root.Position
				local motion = (pos - previous) * Vector3.new(1, 0, 1)
				if human.FloorMaterial == Enum.Material.Air or human.Sit or motion.Magnitude > 9 then
					previous = pos
					return
				end
				if motion.Magnitude < 2.5 then return end
				previous = pos
				local right = motion.Unit:Cross(Vector3.yAxis)
				local hit = workspace:Raycast(pos + right * (0.35 * side), Vector3.new(0, -6, 0), params)
				if not hit or hit.Normal.Y < 0.65 then return end
				local normal = hit.Normal
				local lateral = motion:Cross(normal).Unit
				local cf = CFrame.fromMatrix(hit.Position + normal * 0.035, lateral, normal)
				stamp(cf * CFrame.new(0, 0, -0.16), 0.51)
				stamp(cf * CFrame.new(0, 0, 0.31), 0.24)
				side = -side
			end)
		end

		local function timecode(t)
			local seconds = math.floor(os.clock() - t)
			return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
		end
		local function clearReport()
			if report then
				report:Destroy()
				report = nil
			end
		end
		local function knockout()
			if dead or unloaded then return end
			dead = true
			clearGhost()
			clearSteps()
			local mode = studio.prefs.obit
			if mode == 1 or studio.prefs.clean then return end
			local lines = {
				[2] = { "Case closed", "Witness unavailable", "End of statement" },
				[3] = { "The hallway fell silent.", "The last clue was mine.", "A shadow took the stand." },
				[4] = { "I was just here for the coins.", "Tell my pet I tried.", "That was my good side." },
			}
			local choices = lines[mode]
			local box = block(screen, 0, 0, 310, 70, theme.base, 15)
			box.Name, box.AnchorPoint, box.Position = "KnockoutCard", Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.16)
			box.BackgroundTransparency, box.ZIndex = 0.17, 25
			stroke(box, 0.7)
			local title = caption(box, choices[rng:NextInteger(1, #choices)], 10, 9, 290, 26, 16, theme.text)
			local detail = caption(box, "TIME OBSERVED     /     " .. timecode(born), 10, 36, 290, 22, 11, theme.subtle)
			title.TextXAlignment, detail.TextXAlignment = Enum.TextXAlignment.Center, Enum.TextXAlignment.Center
			report = box
			task.delay(4, function() if report == box then clearReport() end end)
		end
		local function tickClock()
			if clockLabel then clockLabel.Text = "CAM  01     /     " .. timecode(clockStart) end
		end
		local function frameCamera(mode)
			if finder then
				finder:Destroy()
				finder, clockLabel = nil, nil
			end
			lens = mode
			if mode == 1 then return end
			finder = block(screen, 0, 0, 0, 0, theme.text)
			finder.Name, finder.Size, finder.BackgroundTransparency = "EvidenceFrame", UDim2.fromScale(1, 1), 1
			finder.ZIndex = 0
			local function mark(x, y, w, h, alpha)
				local edge = block(finder, 0, 0, w, h, theme.text)
				edge.AnchorPoint, edge.Position = Vector2.new(x, y), UDim2.fromScale(0.05 + x*0.9, 0.09 + y*0.82)
				edge.BackgroundTransparency = alpha
				return edge
			end
			for x = 0, 1 do
				for y = 0, 1 do
					mark(x, y, 28, 2, 0.2)
					mark(x, y, 2, 28, 0.2)
				end
			end
			if mode == 2 then
				clockLabel = caption(finder, "", 0, 0, 184, 28, 14, theme.text)
				clockLabel.Font, clockLabel.TextStrokeTransparency = Enum.Font.Code, 0.25
				clockLabel.Position = UDim2.new(0.05, 14, 0.91, -40)
				clockStart = os.clock()
				tickClock()
			elseif mode == 3 then
				for x = 0, 1 do
					for i = 1, 16 do
						local hole = mark(x, 0, 9, 15, 0.3)
						hole.Position = UDim2.fromScale(0.02 + x*0.96, i/17 - 0.01)
					end
				end
				local tag = caption(finder, "MM2    /    35 MM", 0, 0, 170, 20, 13, theme.text)
				tag.Position, tag.TextStrokeTransparency = UDim2.new(0.05, 14, 0.91, -32), 0.25
			else
				for i = 1, 2 do
					mark(i/3, 0, 1, 0, 0.67).Size = UDim2.new(0, 1, 0.82, 0)
					mark(0, i/3, 0, 1, 0.67).Size = UDim2.new(0.9, 0, 0, 1)
				end
			end
		end

		local obit
		local function sync()
			local p = studio.prefs
			local mode = if p.clean then 1 else p.finder
			if mode ~= lens then frameCamera(mode) end
			if p.clean or obit ~= p.obit then clearReport() end
			obit = p.obit
			local live = root and human and not dead and human.Health > 0
			local wantedFace = if live then p.specter else 1
			local wantedPrints = if live then p.prints else 1
			if wantedFace ~= face then ghost(wantedFace) end
			if wantedPrints ~= footprints then steps(wantedPrints) end
		end
		local function refreshRig()
			if not character or unloaded then return end
			local nextRoot = character:FindFirstChild("HumanoidRootPart")
			local nextHuman = character:FindFirstChildOfClass("Humanoid")
			if root == nextRoot and human == nextHuman then return end
			clearGhost()
			clearSteps()
			if human ~= nextHuman then
				if died then
					died:Disconnect()
					died = nil
				end
				human = nextHuman
				if human then
					dead = human.Health <= 0
					died = human.Died:Connect(knockout)
				end
			end
			root = nextRoot
			sync()
		end
		local function bind(nextCharacter)
			if died then
				died:Disconnect()
				died = nil
			end
			if added then
				added:Disconnect()
				added = nil
			end
			if removed then
				removed:Disconnect()
				removed = nil
			end
			clearGhost()
			clearSteps()
			character, human, root = nextCharacter, nil, nil
			if not character then return end
			clearReport()
			born, dead = os.clock(), false
			added = character.ChildAdded:Connect(refreshRig)
			removed = character.ChildRemoved:Connect(refreshRig)
			refreshRig()
		end
		track(localPlayer.CharacterAdded, bind)
		track(localPlayer.CharacterRemoving, function(old)
			if old == character then bind(nil) end
		end)
		bind(localPlayer.Character)
		return {
			sync = sync,
			tickClock = tickClock,
			close = function()
				bind(nil)
				clearReport()
				frameCamera(1)
			end,
		}
	end
	local localEffects = installLocalEffects()

	local meter = caption(screen, "", 14, 80, 174, 28, 12, theme.text)
	meter.Name = "Performance"
	meter.BackgroundColor3, meter.BackgroundTransparency = theme.base, 0.3
	meter.TextXAlignment = Enum.TextXAlignment.Center
	corner(meter, 9)
	repaint = function()
		local p = studio.prefs
		localEffects.sync()
		for _, spec in studio.filters do if spec.draw then spec.draw() end end
		for i, slot in slots do
			slot.BackgroundTransparency = if i == data.selected then 0 else 0.92
			slot.TextColor3 = if i == data.selected then theme.base else theme.text
		end
		profileNote.Text = if typeof(writefile) == "function" then "Auto-save   /   Visuals, character and UI" else "Session only   /   Visuals, character and UI"
		meter.Visible = p.meter and not p.clean
		arrayList.Visible = not p.clean
		if p.clean or not p.notices then noticeId += 1 notices.Visible = false end
		frame.BackgroundTransparency = (100 - p.opacity) / 100
		panel.BackgroundTransparency = frame.BackgroundTransparency
		musicVolume()
		fitMenu()
	end

	local seconds, frames, elapsed = 0, 0, 0
	local rounds, lastMap = 0, nil
	local lastFullbright = flags.fullbright
	track(RunService.RenderStepped, function(dt)
		local cam = workspace.CurrentCamera
		local p = studio.prefs
		if cam ~= sceneCamera and (p.cinema or p.fov > 0) then applyFov() end
		if blur and cam then
			local look = cam.CFrame.LookVector
			local amount = if previousLook then math.clamp((look - previousLook).Magnitude / math.max(dt, 0.001) * 1.7, 0, 8) else 0
			blur.Size += (amount - blur.Size) * math.min(dt * 11, 1)
			previousLook = look
		end
		seconds += dt
		frames += 1
		elapsed += dt
		if elapsed < 1 then return end
		local fps = math.floor(frames / elapsed + 0.5)
		localEffects.tickClock()
		frames, elapsed = 0, 0
		if lastFullbright ~= flags.fullbright then
			lastFullbright = flags.fullbright
			repaint()
		end
		local map = getCoinContainer()
		if map and map ~= lastMap then
			rounds += 1
			lastMap = map
		end
		if not meter.Visible and not (holder.Visible and pages.Utility.Visible) then return end
		local ok, ping = pcall(function() return localPlayer:GetNetworkPing() end)
		local latency = if ok and type(ping) == "number" then math.floor(ping * 1000 + 0.5) .. " ms" else "—"
		meter.Text = fps .. " FPS    /    " .. latency
		summary.Text = string.format("%d:%02d:%02d    /    %d rounds (est.)    /    %d respawns",
			math.floor(seconds / 3600), math.floor(seconds / 60) % 60, math.floor(seconds) % 60, rounds, respawns)
		stats.Text = meter.Text .. "    /    " .. #Players:GetPlayers() .. " players"
	end)

	-- A single search index for all views. A query temporarily unfolds matches.
	local empty = caption(frame, "No matches. Try a shorter name.", 24, 176, 512, 38, 15, theme.subtle)
	empty.TextXAlignment = Enum.TextXAlignment.Center
	empty.Visible = false
	local summaryLabel = caption(frame, "", 24, 376, 512, 18, 12, theme.subtle)
	summaryLabel.Visible = false
	local function register(page, box, title, aliases)
		table.insert(studio.filters, {page = page, box = box, title = title, aliases = aliases})
	end
	register("Settings", menuCard, "Menu key", "hotkey keybind right shift")
	register("Settings", unloadButton, "Unload", "close")
	register("Emotes", studio.emoteCard, "Emote player", "animation ID dance playback favorites shuffle loop speed freeze")
	for id, view in toggleViews do
		local info = moduleInfo[id]
		register(info.category, view.card, info.name, id)
	end
	local function normalize(text)
		return string.lower(text):gsub("[%s_%-]+", "")
	end
	for _, spec in studio.filters do
		local section = studio.sections[spec.page]
		spec.index = normalize(table.concat({spec.title, spec.aliases or "", spec.key or "", section.title, spec.page, section.group}, "|"))
	end
	function studio.filter(text)
		local query = normalize(text)
		local words = {}
		for word in string.lower(text):gmatch("[^%s_%-]+") do table.insert(words, word) end
		local searching = query ~= ""
		if studio.query ~= query then
			if studio.query == "" then studio.scroll[currentCategory] = list.CanvasPosition end
			panel.Visible, listening, activeSlider = false, nil, nil
			refreshMenuBind()
			list.CanvasPosition = if searching then Vector2.zero else studio.scroll[currentCategory] or Vector2.zero
		end
		studio.query = query
		local counts, total = {}, 0
		local function matches(index)
			if not searching or string.find(index, query, 1, true) then return true end
			for _, word in words do
				if not string.find(index, word, 1, true) then return false end
			end
			return true
		end
		local function display(id, object, hit)
			local section = studio.sections[id]
			object.Visible = hit and (searching or not section.collapsed)
			if hit then
				counts[id] = (counts[id] or 0) + 1
				total += 1
			end
		end
		for _, spec in studio.filters do
			local hit = matches(spec.index)
			if spec.reveal then
				local found
				if searching then
					for i, pack in packs do
						if matches(normalize(pack[1])) or (not hit and matches(normalize(pack[1]) .. "|" .. spec.index)) then
							found = found or {}
							found[i] = true
						end
					end
					if not found and (query == "pack" or query == "packs" or query == "animationpack" or query == "animationpacks" or query == "animations") then
						found = {}
						for i in packs do found[i] = true end
					end
				end
				spec.reveal(found)
				hit = hit or found ~= nil
			end
			display(spec.page, spec.box, hit)
		end
		for player, row in playerRows do
			display("Teleport", row, matches(normalize("game players teleport " .. studio.playerQuery(player))))
		end
		for id, section in studio.sections do
			local n = counts[id] or 0
			pages[id].Visible = if searching then n > 0 else section.group == currentCategory
			section.label.Text = if searching then section.group .. "   /   " .. section.title else section.title
			section.mark.Text = if searching then tostring(n) elseif section.collapsed then "+" else "−"
		end
		for name, tab in tabButtons do
			local selected = not searching and currentCategory == name
			tab.Mark.Visible = selected
			tab.TextColor3 = if selected then theme.text else theme.subtle
			tab.Font = if selected then Enum.Font.GothamBold else Enum.Font.GothamMedium
		end
		status.Visible = not searching
		empty.Visible = searching and total == 0
		summaryLabel.Visible = searching
		summaryLabel.Text = total .. (if total == 1 then " match" else " matches") .. " across all tabs"
	end
	visuals()
	avatar(localPlayer.Character)
	repaint()
	return function()
		if menuTween then menuTween:Cancel() end
		stopSong()
		localEffects.close()
		avatar(nil)
		restore(sky)
		restore(saved)
		destroy(graphics)
		releaseFov()
	end
end

local closeStudio = installStudio()

local function unload()
	if unloaded then
		return
	end
	unloaded = true
	stopEmote()
	closeStudio()
	local wasMoving = flags.farm or flags.flight or flinging
	local restoreCollision = wasMoving or flags.noclip
	local restoreCamera = flags.farm or flags.aimbot
	farmHold = false
	flags.aimbot = false
	flags.autoshoot = false
	flags.flight = false
	flags.farm = false
	flags.esp = false
	flags.fling = false
	flags.autowin = false
	flags.gunesp = false
	flags.noclip = false
	flags.speed = false
	flags.infjump = false
	flags.clicktp = false
	flags.fullbright = false
	flags.antiafk = false
	flingCancel = true
	flinging = false
	farmPos = nil
	farmTarget = nil
	farmTargetKey = nil
	setFarmStabilizer(nil, false)
	setFlightPhysics(nil, false)
	applyFullbright(false)
	clearAllEsp()
	if gunHighlight then
		gunHighlight:Destroy()
		gunHighlight = nil
	end
	if restoreCamera then releaseCamera() end
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	restoreWalkSpeed(humanoid)
	if humanoid and wasMoving then
		humanoid.AutoRotate = true
		humanoid.PlatformStand = false
		if humanoid.Health > 0 then humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end
	end
	if character and restoreCollision then
		for _, part in character:GetDescendants() do
			if part:IsA("BasePart") then
				part.CustomPhysicalProperties = nil
			end
		end
		setCharacterCollision(character, true)
	end
	if root and wasMoving then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end
	for _, connection in connections do
		connection:Disconnect()
	end
	pcall(function()
		RunService:UnbindFromRenderStep("MM2AimLock")
	end)
	screen:Destroy()
	if sharedEnv.MM2Unload == unload then
		sharedEnv.MM2Unload = nil
	end
end
sharedEnv.MM2Unload = unload
sharedEnv.MM2UserId = localPlayer.UserId
unloadButton.MouseButton1Click:Connect(unload)
panelClose.MouseButton1Click:Connect(function()
	panel.Visible = false
	listening = nil
	activeSlider = nil
end)

local function openPlayerActions(player)
	selectedId = nil
	listening = nil
	panelTitle.Text = studio.name(player)
	panelDesc.Text = "@" .. player.Name
	panel.Visible = true
	clearBody()
	local function addAction(order, text, callback)
		local button = Instance.new("TextButton")
		button.Size = UDim2.new(1, 0, 0, 36)
		button.BackgroundColor3 = theme.button
		button.Font = Enum.Font.GothamMedium
		button.TextSize = 14
		button.TextColor3 = theme.text
		button.Text = text
		button.AutoButtonColor = false
		button.LayoutOrder = order
		button.Parent = panelBody
		corner(button, 8)
		button.MouseButton1Click:Connect(callback)
	end
	addAction(1, "Teleport to", function()
		teleportToPlayer(player)
	end)
	addAction(2, "Fling", function()
		task.spawn(flingPlayer, player)
	end)
	addAction(3, "Stop fling", function()
		stopFling()
	end)
end

refreshPlayerList = function()
	local page = pages.Teleport
	if not page then
		return
	end
	for _, child in page:GetChildren() do
		if not child:IsA("UIListLayout") and child.Name ~= "SectionHeader" then
			child:Destroy()
		end
	end
	table.clear(playerRows)
	local roster = Players:GetPlayers()
	table.sort(roster, function(a, b)
		return string.lower(a.DisplayName) < string.lower(b.DisplayName)
	end)
	for _, player in roster do
		if player ~= localPlayer then
			local card = Instance.new("TextButton")
			card.Size = UDim2.new(1, -8, 0, 62)
			card.BackgroundColor3 = theme.surface
			card.BackgroundTransparency = 0.93
			card.Text = ""
			card.AutoButtonColor = false
			card.Parent = page
			corner(card, 12)
			stroke(card, 0.9)

			local avatar = Instance.new("ImageLabel")
			avatar.BackgroundColor3 = theme.button
			avatar.Position = UDim2.fromOffset(10, 10)
			avatar.Size = UDim2.fromOffset(42, 42)
			avatar.Image = if studio.prefs.private then "" else "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150"
			avatar.Parent = card
			corner(avatar, 21)

			local display = Instance.new("TextLabel")
			display.BackgroundTransparency = 1
			display.Position = UDim2.fromOffset(64, 12)
			display.Size = UDim2.new(1, -76, 0, 18)
			display.Font = Enum.Font.GothamBold
			display.TextSize = 15
			display.TextXAlignment = Enum.TextXAlignment.Left
			display.TextColor3 = theme.text
			display.Text = studio.name(player)
			display.Parent = card

			local username = Instance.new("TextLabel")
			username.BackgroundTransparency = 1
			username.Position = UDim2.fromOffset(64, 32)
			username.Size = UDim2.new(1, -76, 0, 16)
			username.Font = Enum.Font.Gotham
			username.TextSize = 13
			username.TextXAlignment = Enum.TextXAlignment.Left
			username.TextColor3 = theme.subtle
			username.Text = if studio.prefs.private then "Private" else "@" .. player.Name
			username.Parent = card

			card.MouseButton1Click:Connect(function()
				openPlayerActions(player)
			end)
			playerRows[player] = card
		end
	end
	if not unloaded then studio.filter(search.Text) end
end

track(Players.PlayerAdded, function()
	if currentCategory == "Game" or studio.query ~= "" then refreshPlayerList() end
end)
track(Players.PlayerRemoving, function()
	task.defer(function()
		if not unloaded and (currentCategory == "Game" or studio.query ~= "") then refreshPlayerList() end
	end)
end)

showCategory(categories[1])
refreshMenuBind()

local dragInput, dragStart, startPosition, moved
local arrayDrag, arrayOffset
track(arrayList.InputBegan, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		arrayDrag, arrayOffset = input, input.Position - Vector3.new(arrayList.AbsolutePosition.X + arrayList.AbsoluteSize.X, arrayList.AbsolutePosition.Y, 0)
	end
end)
track(dragBar.InputBegan, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragInput, dragStart, startPosition = input, input.Position, holder.Position
		moved = false
	end
end)
track(UserInputService.InputChanged, function(input)
	local mouse = input.UserInputType == Enum.UserInputType.MouseMovement
	if arrayDrag and (input == arrayDrag or (mouse and arrayDrag.UserInputType == Enum.UserInputType.MouseButton1)) then
		local pos = input.Position - arrayOffset
		local size = screen.AbsoluteSize
		arrayList.Position = UDim2.fromOffset(math.clamp(pos.X, math.min(size.X, arrayList.AbsoluteSize.X), size.X),
			math.clamp(pos.Y, 0, math.max(0, size.Y - arrayList.AbsoluteSize.Y)))
	elseif dragInput and (input == dragInput or (mouse and dragInput.UserInputType == Enum.UserInputType.MouseButton1)) then
		local delta = input.Position - dragStart
		if delta.Magnitude > 6 then moved = true end
		holder.Position = UDim2.new(0.5, startPosition.X.Offset + delta.X, 0.5, startPosition.Y.Offset + delta.Y)
		fitMenu()
	elseif activeSlider and (mouse or input == activeSlider.input) then
		activeSlider.apply(input.Position.X)
	end
end)
track(UserInputService.InputEnded, function(input)
	if input == arrayDrag then arrayDrag = nil end
	if input == dragInput then
		if not moved and input.UserInputType == Enum.UserInputType.Touch and not UserInputService.KeyboardEnabled then setMenuVisible(false) end
		dragInput = nil
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or (activeSlider and input == activeSlider.input) then
		if activeSlider and activeSlider.finish then activeSlider.finish() end
		activeSlider = nil
	end
end)

local function loadConfig()
	local data = nil
	if typeof(readfile) == "function" and typeof(isfile) == "function" and isfile(configName) then
		local ok, raw = pcall(readfile, configName)
		if ok and type(raw) == "string" then
			local decodedOk, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
			if decodedOk and type(decoded) == "table" then
				data = decoded
			end
		end
	end
	if type(data) ~= "table" and type(sharedEnv.MM2Config) == "table" then
		data = sharedEnv.MM2Config
	end
	if type(data) ~= "table" or tonumber(data.userId) ~= localPlayer.UserId then
		return
	end
	loadingConfig = true
	if type(data.options) == "table" then
		for key, value in data.options do
			if options[key] ~= nil and type(value) == "number" then
				options[key] = value
			end
		end
		options.farmSpeed = math.clamp(options.farmSpeed, 20, 48)
		options.farmDepth = math.clamp(options.farmDepth, 2, 5)
		options.walkSpeed = math.clamp(options.walkSpeed or 28, 16, 50)
	end
	if data.farmFull == "fling" or data.farmFull == "reset" or data.farmFull == "both" then
		options.farmFull = data.farmFull
	end
	if type(data.keybinds) == "table" then
		for id, name in data.keybinds do
			if (id == "menu" or moduleInfo[id]) and type(name) == "string" then
				local keyOk, key = pcall(function()
					return Enum.KeyCode[name]
				end)
				if keyOk and key then
					keybinds[id] = key
				end
			end
		end
	end
	for id, view in toggleViews do
		view.bindLabel.Text = "Bind: " .. keyText(keybinds[id])
	end
	refreshMenuBind()
	if type(data.flags) == "table" then
		for _, id in moduleOrder do
			if data.flags[id] == true then
				setFlag(id, true)
			end
		end
	end
	loadingConfig = false
	status.Text = "Loaded your settings"
end
loadConfig()
refreshMenuBind()

local mouseScaleX = 1
local mouseScaleY = 1

local function lockOntoBody()
	if unloaded or not flags.aimbot then
		return
	end
	local _, body = findMurderer()
	camera = workspace.CurrentCamera
	if not body or not camera then
		return
	end
	if camera.CameraType == Enum.CameraType.Scriptable and not flags.farm then
		camera.CameraType = Enum.CameraType.Custom
	end
	local aimPart = body.Parent:FindFirstChild("UpperTorso") or body.Parent:FindFirstChild("Torso") or body
	local screenPos = camera:WorldToViewportPoint(aimPart.Position)
	if screenPos.Z < 0 then
		return
	end
	local goalX = screenPos.X
	local goalY = screenPos.Y
	if typeof(mousemoveabs) == "function" then
		mousemoveabs(goalX, goalY)
		return
	end
	local mouse = UserInputService:GetMouseLocation()
	local dx = goalX - mouse.X
	local dy = goalY - mouse.Y
	if math.abs(dx) < 0.5 and math.abs(dy) < 0.5 then
		return
	end
	if typeof(mousemoverel) == "function" then
		mousemoverel(dx * mouseScaleX, dy * mouseScaleY)
		local after = UserInputService:GetMouseLocation()
		local movedX = after.X - mouse.X
		local movedY = after.Y - mouse.Y
		if math.abs(movedX) > 1 and math.abs(dx) > 1 then
			mouseScaleX = math.clamp((dx * mouseScaleX) / movedX, 0.25, 12)
		end
		if math.abs(movedY) > 1 and math.abs(dy) > 1 then
			mouseScaleY = math.clamp((dy * mouseScaleY) / movedY, 0.25, 12)
		end
		local remainX = goalX - after.X
		local remainY = goalY - after.Y
		if math.abs(remainX) > 1 or math.abs(remainY) > 1 then
			mousemoverel(remainX * mouseScaleX, remainY * mouseScaleY)
		end
	else
		pcall(function()
			game:GetService("VirtualInputManager"):SendMouseMoveEvent(goalX, goalY, game)
		end)
	end
end

RunService:BindToRenderStep("MM2AimLock", Enum.RenderPriority.Last.Value, lockOntoBody)

track(UserInputService.InputBegan, function(input, processed)
	if UserInputService:GetFocusedTextBox() then return end
	if not processed and not listening and input.UserInputType == Enum.UserInputType.Keyboard and studio.favoriteKey(input) then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		lockOntoBody()
		if flags.clicktp and not processed then
			local character = localPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local mouse = localPlayer:GetMouse()
			if root and mouse and mouse.Target and not mouse.Target:IsDescendantOf(character) then
				root.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 4, 0))
				root.AssemblyLinearVelocity = Vector3.zero
			end
		end
	end
	if flags.infjump and input.KeyCode == Enum.KeyCode.Space then
		local humanoid = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
		local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
		if humanoid and root and humanoid.Health > 0 then
			humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
			root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, math.max(humanoid.JumpPower, 50), root.AssemblyLinearVelocity.Z)
		end
	end
	if input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	if not listening and keybinds.menu and input.KeyCode == keybinds.menu then
		setMenuVisible(not holder.Visible)
		return
	end
	if processed and not listening then
		return
	end
	if listening then
		if input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode ~= Enum.KeyCode.Escape then
			keybinds[listening] = input.KeyCode
			status.Text = "Bound to " .. keyText(input.KeyCode)
		elseif input.KeyCode == Enum.KeyCode.Escape then
			if listening ~= "menu" then
				keybinds[listening] = nil
			end
			status.Text = "Keybind cleared"
		end
		local boundId = listening
		listening = nil
		refreshBindButton()
		refreshMenuBind()
		if boundId ~= "menu" and toggleViews[boundId] then
			toggleViews[boundId].bindLabel.Text = "Bind: " .. keyText(keybinds[boundId])
		end
		saveConfig()
		return
	end
	for id, key in keybinds do
		if id ~= "menu" and key and key == input.KeyCode then
			if id == "fling" or id == "autowin" then
				setFlag(id, not flags[id])
			elseif id == "tpgun" then
				setFlag("tpgun", true)
			elseif id == "farm" then
				toggleFarm()
			else
				setFlag(id, not flags[id])
			end
			return
		end
	end
end)

track(search:GetPropertyChangedSignal("Text"), function()
	if search.Text ~= "" and studio.query == "" then
		refreshPlayerList()
	else
		studio.filter(search.Text)
	end
end)
track(search.FocusLost, function(_, input)
	if input and input.KeyCode == Enum.KeyCode.Escape then search.Text = "" end
end)

track(RunService.RenderStepped, function()
	camera = workspace.CurrentCamera
	if not camera then
		return
	end
	if not flags.flight or flags.farm or flinging then
		setFlightPhysics(nil, false)
	end
	if flags.gunesp and os.clock() - gunScan > 0.4 then
		gunScan = os.clock()
		updateGunHighlight()
	elseif not flags.gunesp and gunHighlight then
		gunHighlight:Destroy()
		gunHighlight = nil
	end
	if not flags.esp and not flags.flight and not flags.farm and not flags.aimbot and not flags.speed then
		return
	end
	if flags.esp then
		local myRoot = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
		for _, player in Players:GetPlayers() do
			if player ~= localPlayer and not espByPlayer[player] and player.Character then
				attachEsp(player, player.Character)
			end
		end
		for player, entry in espByPlayer do
			local character = player.Character
			if not player.Parent or not character or not character.Parent or not entry.humanoid.Parent then
				clearEsp(player)
				continue
			end
			local role = getRole(player)
			local alive = entry.humanoid.Health > 0
			entry.highlight.FillColor = if alive then (ROLE_COLORS[role] or ROLE_COLORS.Innocent) else Color3.fromRGB(90, 90, 90)
			local theirRoot = character:FindFirstChild("HumanoidRootPart")
			local distance = "?"
			if myRoot and theirRoot then
				distance = string.format("%dm", (myRoot.Position - theirRoot.Position).Magnitude)
			end
			entry.label.Text = string.format("%s | %s | %s\n%s", role, if alive then "Alive" else "Dead", distance, studio.name(player))
		end
	end
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if farmActive() and not flags.aimbot and not flinging and root then
		local focusPos = farmPos or root.Position
		local flatLook = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
		if flatLook.Magnitude < 0.15 then
			flatLook = Vector3.new(0, 0, -1)
		else
			flatLook = flatLook.Unit
		end
		local from = focusPos - flatLook * 12 + Vector3.new(0, 4, 0)
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			camera.CameraType = Enum.CameraType.Scriptable
		end
		camera.CFrame = CFrame.new(from, focusPos + Vector3.new(0, 1.5, 0))
	end
	if flags.flight and not flags.farm and not flinging and root then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			if not humanoid.PlatformStand then
				humanoid.PlatformStand = true
			end
			setCharacterCollision(character, false)
			setFlightPhysics(root, true)
			local move = Vector3.zero
			if UserInputService:IsKeyDown(Enum.KeyCode.W) then
				move += camera.CFrame.LookVector
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then
				move -= camera.CFrame.LookVector
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then
				move -= camera.CFrame.RightVector
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then
				move += camera.CFrame.RightVector
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
				move += Vector3.yAxis
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
				move -= Vector3.yAxis
			end
			if move.Magnitude > 0 then
				move = move.Unit
			end
			flyBodyVel.Velocity = move * options.flySpeed
			flyBodyGyro.CFrame = CFrame.lookAt(root.Position, root.Position + camera.CFrame.LookVector)
			root.AssemblyAngularVelocity = Vector3.zero
		else
			setFlightPhysics(nil, false)
		end
	end
	if flags.speed and not flags.flight and not flags.farm and character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.WalkSpeed ~= options.walkSpeed then
			if not savedSpeed or savedSpeed.humanoid ~= humanoid then
				savedSpeed = { humanoid = humanoid, value = humanoid.WalkSpeed }
			end
			humanoid.WalkSpeed = options.walkSpeed
		end
	end
end)

track(RunService.Stepped, function()
	if flinging then
		return
	end
	local farming = farmActive()
	if not flags.flight and not flags.noclip and not farming then
		return
	end
	local character = localPlayer.Character
	if not character then
		return
	end
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") and part.CanCollide then
			part.CanCollide = false
		end
	end
	if not farming or not farmPose then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid then
		humanoid.PlatformStand = true
		humanoid.AutoRotate = false
		if humanoid:GetState() ~= Enum.HumanoidStateType.Physics then
			humanoid:ChangeState(Enum.HumanoidStateType.Physics)
		end
	end
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = farmPose
	end
end)

local function stayActive()
	if not flags.antiafk or unloaded then
		return
	end
	VirtualUser:CaptureController()
	VirtualUser:ClickButton2(Vector2.new())
end

local function onBagFull()
	farmBagFull = true
	setFlag("farm", false)
	status.Text = "Farm stopped at 40 estimated coins"
end

local arraySignature = ""

local function refreshArray()
	local names = {}
	for _, id in moduleOrder do
		local enabled = flags[id] == true or (id == "farm" and farmHold)
		if enabled and id ~= "tpgun" then
			table.insert(names, moduleInfo[id].name)
		end
	end
	local signature = table.concat(names, "\n")
	if signature == arraySignature then
		return
	end
	arraySignature = signature
	for _, child in arrayList:GetChildren() do
		if child.Name == "ArrayRow" then
			child:Destroy()
		end
	end
	for index, name in names do
		local row = Instance.new("TextLabel")
		row.Name = "ArrayRow"
		row.AutomaticSize = Enum.AutomaticSize.X
		row.Size = UDim2.fromOffset(0, 24)
		row.BackgroundColor3 = theme.base
		row.BackgroundTransparency = 0.34
		row.Font = Enum.Font.GothamBold
		row.TextSize = 14
		row.TextXAlignment = Enum.TextXAlignment.Right
		row.TextColor3 = Color3.fromRGB(255, 255, 255)
		row.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		row.TextStrokeTransparency = 0.2
		row.Text = "  " .. name .. "  "
		row.LayoutOrder = index + 1
		row.ZIndex = 21
		row.Parent = arrayList
		corner(row, 4)
	end
end

task.spawn(function()
	local lastRolePoll = 0
	while not unloaded do
		refreshArray()
		local now = os.clock()
		if (flags.esp or flags.aimbot or flags.autoshoot or flags.fling) and now - lastRolePoll > 0.6 then
			lastRolePoll = now
			refreshRoleCache()
		end
		task.wait(0.3)
		if unloaded then
			return
		end
		local container = getCoinContainer()
		if container then
			coinsGoneAt = nil
		else
			if not coinsGoneAt then
				coinsGoneAt = os.clock()
			elseif os.clock() - coinsGoneAt > 1.0 then
				coinsCollected = 0
				farmBagFull = false
				diedDuringRound = false
				table.clear(countedCoins)
			end
		end
		if flags.farm and not flinging and not canFarmNow() then
			if not playerIsAlive() and container then
				diedDuringRound = true
				pauseFarm("Died this round, farm waits for the next one")
			else
				pauseFarm()
			end
		elseif farmHold and not flags.farm and not flinging and not farmBagFull and canFarmNow() then
			setFlag("farm", true)
		end
	end
end)

track(localPlayer.Idled, stayActive)
task.spawn(function()
	while not unloaded do
		task.wait(600)
		stayActive()
	end
end)

track(RunService.Heartbeat, function()
	local now = os.clock()
	local dt = math.clamp(now - farmClock, 0.01, 0.1)
	farmClock = now
	if flinging then
		return
	end
	if not flags.farm or not farmActive() then
		setFarmStabilizer(nil, false)
		farmPos = nil
		farmTarget = nil
		farmTargetKey = nil
		if flags.farm and not canFarmNow() then
			if not playerIsAlive() and getCoinContainer() ~= nil then
				diedDuringRound = true
				pauseFarm("Died this round, farm waits for the next one")
			else
				pauseFarm()
			end
		end
		return
	end
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not root or not humanoid or humanoid.Health <= 0 then
		setFarmStabilizer(nil, false)
		farmPos = nil
		farmTarget = nil
		farmTargetKey = nil
		return
	end

	humanoid.PlatformStand = true
	humanoid.AutoRotate = false
	if humanoid:GetState() ~= Enum.HumanoidStateType.Physics then
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	end
	setFarmStabilizer(root, true)

	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.AssemblyLinearVelocity = Vector3.zero
			part.AssemblyAngularVelocity = Vector3.zero
		end
	end

	local targetGone = farmTargetKey and (not farmTargetKey:IsDescendantOf(workspace) or (coinHadTouch and not coinHasTouch(farmTargetKey)))
	if targetGone then
		if not countedCoins[farmTargetKey] then
			countedCoins[farmTargetKey] = true
			coinsCollected += 1
			status.Text = coinsCollected .. "/40 coins"
		end
		skippedCoins[farmTargetKey] = true
		farmTarget = nil
		farmTargetKey = nil
		coinAttempt = nil
		coinHadTouch = false
		farmPhase = "drop"
		if coinsCollected >= 40 then
			onBagFull()
			return
		end
	end

	if not farmTarget or not farmTargetKey or skippedCoins[farmTargetKey] then
		farmTarget, farmTargetKey = nearestCoin(farmPos or root.Position)
		coinAttempt = nil
		coinHadTouch = if farmTargetKey then coinHasTouch(farmTargetKey) else false
	end

	local depth = math.clamp(options.farmDepth, 2, 5)
	local currentPos = farmPos or root.Position
	local coin = farmTarget
	if not coin then
		farmFloorY = floorBelow(currentPos)
		local idleCruise = farmFloorY - depth
		local goal = Vector3.new(currentPos.X, idleCruise, currentPos.Z)
		if status.Text ~= "Waiting underground (no coins)" then
			status.Text = "Waiting underground (no coins)"
		end
		glideTo(root, goal, options.farmSpeed, math.max(options.farmSpeed, 36), dt, false)
		return
	end

	if farmCruiseCoin ~= coin or not farmCruiseY or not farmFloorY then
		farmCruiseCoin = coin
		farmFloorY = floorBelow(coin.Position)
		farmCruiseY = farmFloorY - depth
	end

	local flat = flatDistance(currentPos, coin.Position)
	local cruise = farmCruiseY
	local atCruise = math.abs(currentPos.Y - cruise) <= 0.35

	if farmPhase == "drop" then
		if atCruise then
			farmPhase = "under"
		end
	elseif farmPhase == "under" then
		if flat <= 1.4 and atCruise then
			farmPhase = "grab"
		end
	elseif farmPhase == "grab" then
		if flat > 3 then
			farmPhase = "drop"
		end
	end

	local grabbing = farmPhase == "grab"
	local dropping = farmPhase == "drop"

	if grabbing then
		if coinAttempt ~= coin then
			coinAttempt = coin
			coinAttemptAt = now
		elseif now - coinAttemptAt > 0.55 then
			skippedCoins[farmTargetKey] = true
			farmTarget = nil
			farmTargetKey = nil
			coinAttempt = nil
			coinHadTouch = false
			farmPhase = "drop"
			return
		end

		local grabY = math.min(farmFloorY - 0.1, coin.Position.Y - 0.6)
		local goal = Vector3.new(coin.Position.X, grabY, coin.Position.Z)

		if status.Text ~= "Collecting coin" then
			status.Text = "Collecting coin"
		end
		glideTo(root, goal, options.farmSpeed, 28, dt, true)

		if typeof(firetouchinterest) == "function" then
			local function touch(part)
				if part:IsA("BasePart") then
					firetouchinterest(root, part, 0)
					firetouchinterest(root, part, 1)
				end
			end
			touch(coin)
			if farmTargetKey then
				if farmTargetKey:IsA("BasePart") then
					touch(farmTargetKey)
				end
				for _, child in farmTargetKey:GetDescendants() do
					touch(child)
				end
			end
		end
	elseif dropping then
		coinAttempt = nil
		local goal = Vector3.new(currentPos.X, cruise, currentPos.Z)
		if status.Text ~= "Going under map" then
			status.Text = "Going under map"
		end
		glideTo(root, goal, options.farmSpeed, math.max(options.farmSpeed, 36), dt, false)
	else
		coinAttempt = nil
		local goal = Vector3.new(coin.Position.X, cruise, coin.Position.Z)
		if status.Text ~= "Gliding under map" then
			status.Text = "Gliding under map"
		end
		glideTo(root, goal, options.farmSpeed, 28, dt, true)
	end
end)
