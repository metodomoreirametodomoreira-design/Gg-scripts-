-- LocalScript en StarterPlayer > StarterPlayerScripts
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
if not player then return end

local playerGui = player:WaitForChild("PlayerGui", 10)
if not playerGui then
	warn("[HitboxUI] No se encontro PlayerGui")
	return
end

-- Keys requeridas
local NORMAL_KEY = "XAVIMELAPELA"
local PREMIUM_KEY = "DIDIMELAPELA"

local STEP_SIZE = 0.5
local MIN_SIZE = 0
local MAX_SIZE = 100

local currentSize = 0
local currentColor = Color3.fromRGB(0, 170, 255)
local currentTransparency = 0.6
local isVisible = false
local isMinimized = false
local isPremiumMode = false
local isPremiumUnlocked = false
local reachEnabled = true
local hitboxPart = nil
local weld = nil

local reachRemote = ReplicatedStorage:FindFirstChild("ReachBallEvent")

local BALL_KEYWORDS = { "ball", "balon", "balón", "bola", "soccer", "football", "fut", "orb", "sphere" }
local BALL_TAGS = { "Ball", "Balon", "SoccerBall" }

local function isBallPart(part)
	if not part or not part:IsA("BasePart") then return false end
	local char = player.Character
	if part == hitboxPart or (char and part:IsDescendantOf(char)) then
		return false
	end

	for _, tag in ipairs(BALL_TAGS) do
		if CollectionService:HasTag(part, tag) or (part.Parent and CollectionService:HasTag(part.Parent, tag)) then
			return true
		end
	end

	local nameLower = string.lower(part.Name)
	local parentNameLower = part.Parent and string.lower(part.Parent.Name) or ""
	for _, word in ipairs(BALL_KEYWORDS) do
		if string.find(nameLower, word, 1, true) or string.find(parentNameLower, word, 1, true) then
			return true
		end
	end

	if not part.Anchored and part.Shape == Enum.PartType.Ball then
		if not (part.Parent and part.Parent:FindFirstChildOfClass("Humanoid")) then
			return true
		end
	end

	return false
end

local function updateHitbox()
	if not hitboxPart or not hitboxPart.Parent then return end
	hitboxPart.Size = Vector3.new(currentSize, currentSize, currentSize)
	hitboxPart.Color = currentColor
	hitboxPart.Transparency = isVisible and currentTransparency or 1
	hitboxPart.CanTouch = currentSize > 0
end

local function setupHitbox(character)
	local hrp = character:WaitForChild("HumanoidRootPart", 8)
	if not hrp then return end

	if hitboxPart then
		hitboxPart:Destroy()
	end

	hitboxPart = Instance.new("Part")
	hitboxPart.Name = "CustomHitbox"
	hitboxPart.Size = Vector3.new(currentSize, currentSize, currentSize)
	hitboxPart.Color = currentColor
	hitboxPart.Material = Enum.Material.Neon
	hitboxPart.Transparency = isVisible and currentTransparency or 1
	hitboxPart.CanCollide = false
	hitboxPart.CanTouch = currentSize > 0
	hitboxPart.CanQuery = true
	hitboxPart.Massless = true
	hitboxPart.CastShadow = false
	hitboxPart.CFrame = hrp.CFrame
	hitboxPart.Parent = character

	weld = Instance.new("WeldConstraint")
	weld.Part0 = hrp
	weld.Part1 = hitboxPart
	weld.Parent = hitboxPart
end

if player.Character then
	task.spawn(setupHitbox, player.Character)
end
player.CharacterAdded:Connect(function(char)
	task.spawn(setupHitbox, char)
end)

local cooldowns = {}
local overlapParams = OverlapParams.new()
overlapParams.FilterType = Enum.RaycastFilterType.Exclude

RunService.Heartbeat:Connect(function()
	if not reachEnabled or currentSize <= 0 or not hitboxPart or not hitboxPart.Parent then return end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	overlapParams.FilterDescendantsInstances = { char }
	local parts = workspace:GetPartBoundsInBox(hitboxPart.CFrame, hitboxPart.Size, overlapParams)

	local now = os.clock()
	for _, part in ipairs(parts) do
		if isBallPart(part) then
			local last = cooldowns[part] or 0
			if now - last > 0.12 then
				cooldowns[part] = now
				pcall(function()
					if firetouchinterest then
						firetouchinterest(hrp, part, 0)
						firetouchinterest(hrp, part, 1)
					end
				end)
				if not part.Anchored then
					local dir = part.Position - hrp.Position
					if dir.Magnitude > 0.01 then
						part.AssemblyLinearVelocity = part.AssemblyLinearVelocity + dir.Unit * 6
					end
				end
				if reachRemote and reachRemote:IsA("RemoteEvent") then
					reachRemote:FireServer(part, currentSize)
				end
			end
		end
	end
end)

local oldGui = playerGui:FindFirstChild("HitboxUI")
if oldGui then oldGui:Destroy() end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "HitboxUI"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 50
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Splash inicial: "GG SCRIPTS"
local splashLabel = Instance.new("TextLabel")
splashLabel.Name = "SplashLabel"
splashLabel.Size = UDim2.new(1, 0, 1, 0)
splashLabel.BackgroundTransparency = 1
splashLabel.Text = "GG SCRIPTS"
splashLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
splashLabel.Font = Enum.Font.GothamBlack
splashLabel.TextScaled = true
splashLabel.ZIndex = 100
splashLabel.Parent = screenGui

local splashStroke = Instance.new("UIStroke")
splashStroke.Color = Color3.fromRGB(0, 0, 0)
splashStroke.Thickness = 4
splashStroke.Transparency = 0.25
splashStroke.Parent = splashLabel

-- ==========================================
-- MODAL REUTILIZABLE PARA KEYS
-- ==========================================
local function createKeyModal(name, headerText, placeholderText, allowClose, onSuccess)
	local backdrop = Instance.new("Frame")
	backdrop.Name = name
	backdrop.Size = UDim2.new(1, 0, 1, 0)
	backdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	backdrop.BackgroundTransparency = 0.45
	backdrop.BorderSizePixel = 0
	backdrop.ZIndex = 80
	backdrop.Visible = false
	backdrop.Parent = screenGui

	local card = Instance.new("Frame")
	card.Size = UDim2.new(0, 300, 0, 178)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.new(0.5, 0, 0.5, 0)
	card.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
	card.BorderSizePixel = 0
	card.ZIndex = 81
	card.Parent = backdrop
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

	local cardStroke = Instance.new("UIStroke")
	cardStroke.Color = Color3.fromRGB(90, 90, 110)
	cardStroke.Thickness = 1.5
	cardStroke.Parent = card

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, allowClose and -58 or -24, 0, 32)
	lbl.Position = UDim2.new(0, 12, 0, 14)
	lbl.BackgroundTransparency = 1
	lbl.Text = headerText
	lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextSize = 15
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.ZIndex = 82
	lbl.Parent = card

	if allowClose then
		local closeBtn = Instance.new("TextButton")
		closeBtn.Size = UDim2.new(0, 28, 0, 28)
		closeBtn.Position = UDim2.new(1, -40, 0, 16)
		closeBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 72)
		closeBtn.Text = "X"
		closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		closeBtn.Font = Enum.Font.GothamBlack
		closeBtn.TextSize = 13
		closeBtn.ZIndex = 83
		closeBtn.Parent = card
		Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)
		closeBtn.MouseButton1Click:Connect(function()
			backdrop.Visible = false
		end)
	end

	local box = Instance.new("TextBox")
	box.Size = UDim2.new(1, -24, 0, 38)
	box.Position = UDim2.new(0, 12, 0, 54)
	box.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
	box.Text = ""
	box.PlaceholderText = placeholderText
	box.PlaceholderColor3 = Color3.fromRGB(130, 130, 145)
	box.TextColor3 = Color3.fromRGB(255, 255, 255)
	box.Font = Enum.Font.GothamBold
	box.TextSize = 14
	box.ClearTextOnFocus = false
	box.ZIndex = 82
	box.Parent = card
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)

	local statusLbl = Instance.new("TextLabel")
	statusLbl.Size = UDim2.new(1, -24, 0, 20)
	statusLbl.Position = UDim2.new(0, 12, 0, 96)
	statusLbl.BackgroundTransparency = 1
	statusLbl.Text = ""
	statusLbl.TextColor3 = Color3.fromRGB(255, 85, 85)
	statusLbl.Font = Enum.Font.GothamBold
	statusLbl.TextSize = 12
	statusLbl.ZIndex = 82
	statusLbl.Parent = card

	local submitBtn = Instance.new("TextButton")
	submitBtn.Size = UDim2.new(1, -24, 0, 38)
	submitBtn.Position = UDim2.new(0, 12, 0, 124)
	submitBtn.BackgroundColor3 = Color3.fromRGB(45, 130, 200)
	submitBtn.Text = "VALIDAR KEY"
	submitBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	submitBtn.Font = Enum.Font.GothamBlack
	submitBtn.TextSize = 13
	submitBtn.ZIndex = 82
	submitBtn.Parent = card
	Instance.new("UICorner", submitBtn).CornerRadius = UDim.new(0, 6)

	local function validate()
		local entered = string.match(box.Text or "", "^%s*(.-)%s*$")
		onSuccess(entered, statusLbl, backdrop, cardStroke)
	end

	submitBtn.MouseButton1Click:Connect(validate)
	box.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			validate()
		end
	end)

	return backdrop, box
end

-- ==========================================
-- MENÚ PRINCIPAL
-- ==========================================
local BAR_HEIGHT = 32
local FULL_HEIGHT = 275

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 258, 0, FULL_HEIGHT)
mainFrame.Position = UDim2.new(0.05, 0, 0.2, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.ClipsDescendants = true
mainFrame.ZIndex = 1
mainFrame.Visible = false
mainFrame.Parent = screenGui

Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(65, 65, 78)
stroke.Thickness = 1.5
stroke.Parent = mainFrame

local hackerBg = Instance.new("Frame")
hackerBg.Name = "HackerBg"
hackerBg.Size = UDim2.new(1, 0, 1, 0)
hackerBg.BackgroundColor3 = Color3.fromRGB(5, 14, 8)
hackerBg.BorderSizePixel = 0
hackerBg.ZIndex = 1
hackerBg.Visible = false
hackerBg.Parent = mainFrame

local matrixColumns = {}
local MATRIX_CHARS = { "0", "1", "7", "9", "0", "1", "8", "3" }
for i = 0, 11 do
	local col = Instance.new("TextLabel")
	col.Size = UDim2.new(0, 24, 1.8, 0)
	col.Position = UDim2.new(0, i * 22, -0.4, 0)
	col.BackgroundTransparency = 1
	col.TextColor3 = Color3.fromRGB(0, 255, 110)
	col.TextTransparency = 0.72
	col.Font = Enum.Font.Code
	col.TextSize = 13
	col.TextWrapped = true
	col.TextYAlignment = Enum.TextYAlignment.Top
	col.ZIndex = 1
	col.Parent = hackerBg
	table.insert(matrixColumns, { label = col, offset = math.random() * 60 })
end

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, BAR_HEIGHT)
topBar.BackgroundColor3 = Color3.fromRGB(42, 42, 52)
topBar.BorderSizePixel = 0
topBar.ZIndex = 2
topBar.Parent = mainFrame
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -44, 1, 0)
title.Position = UDim2.new(0, 10, 0, 0)
title.BackgroundTransparency = 1
title.Text = "Hitbox & Reach"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 3
title.Parent = topBar

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 26, 0, 24)
minBtn.Position = UDim2.new(1, -31, 0, 4)
minBtn.BackgroundColor3 = Color3.fromRGB(70, 70, 84)
minBtn.Text = "-"
minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 16
minBtn.ZIndex = 3
minBtn.Parent = topBar
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)

local content = Instance.new("ScrollingFrame")
content.Size = UDim2.new(1, 0, 1, -BAR_HEIGHT)
content.Position = UDim2.new(0, 0, 0, BAR_HEIGHT)
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.ScrollBarThickness = 6
content.ScrollBarImageColor3 = Color3.fromRGB(130, 130, 155)
content.VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Left
content.CanvasSize = UDim2.new(0, 0, 0, 420)
content.ZIndex = 2
content.Parent = mainFrame

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = content

layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	content.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 24)
end)

local pad = Instance.new("UIPadding")
pad.PaddingTop = UDim.new(0, 8)
pad.PaddingLeft = UDim.new(0, 16)
pad.PaddingRight = UDim.new(0, 10)
pad.PaddingBottom = UDim.new(0, 12)
pad.Parent = content

local sizeSection = Instance.new("Frame")
sizeSection.LayoutOrder = 1
sizeSection.Size = UDim2.new(1, 0, 0, 62)
sizeSection.BackgroundTransparency = 1
sizeSection.Parent = content

local sizeLabel = Instance.new("TextLabel")
sizeLabel.Size = UDim2.new(1, 0, 0, 18)
sizeLabel.BackgroundTransparency = 1
sizeLabel.Text = "Tamaño (pasos de 0.5):"
sizeLabel.TextColor3 = Color3.fromRGB(210, 210, 220)
sizeLabel.Font = Enum.Font.Gotham
sizeLabel.TextSize = 12
sizeLabel.TextXAlignment = Enum.TextXAlignment.Left
sizeLabel.Parent = sizeSection

local minusBtn = Instance.new("TextButton")
minusBtn.Size = UDim2.new(0, 38, 0, 34)
minusBtn.Position = UDim2.new(0, 0, 0, 22)
minusBtn.BackgroundColor3 = Color3.fromRGB(65, 65, 78)
minusBtn.Text = "-"
minusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minusBtn.Font = Enum.Font.GothamBold
minusBtn.TextSize = 18
minusBtn.Parent = sizeSection
Instance.new("UICorner", minusBtn).CornerRadius = UDim.new(0, 6)

local sizeBox = Instance.new("TextBox")
sizeBox.Size = UDim2.new(1, -88, 0, 34)
sizeBox.Position = UDim2.new(0, 44, 0, 22)
sizeBox.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
sizeBox.TextColor3 = Color3.fromRGB(255, 255, 255)
sizeBox.Text = string.format("%.1f", currentSize)
sizeBox.Font = Enum.Font.GothamBold
sizeBox.TextSize = 14
sizeBox.ClearTextOnFocus = false
sizeBox.Parent = sizeSection
Instance.new("UICorner", sizeBox).CornerRadius = UDim.new(0, 6)

local plusBtn = Instance.new("TextButton")
plusBtn.Size = UDim2.new(0, 38, 0, 34)
plusBtn.Position = UDim2.new(1, -38, 0, 22)
plusBtn.BackgroundColor3 = Color3.fromRGB(65, 65, 78)
plusBtn.Text = "+"
plusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
plusBtn.Font = Enum.Font.GothamBold
plusBtn.TextSize = 18
plusBtn.Parent = sizeSection
Instance.new("UICorner", plusBtn).CornerRadius = UDim.new(0, 6)

local colorSection = Instance.new("Frame")
colorSection.LayoutOrder = 2
colorSection.Size = UDim2.new(1, 0, 0, 74)
colorSection.BackgroundTransparency = 1
colorSection.Parent = content

local colorLabel = Instance.new("TextLabel")
colorLabel.Size = UDim2.new(1, 0, 0, 18)
colorLabel.BackgroundTransparency = 1
colorLabel.Text = "Color de Hitbox:"
colorLabel.TextColor3 = Color3.fromRGB(210, 210, 220)
colorLabel.Font = Enum.Font.Gotham
colorLabel.TextSize = 12
colorLabel.TextXAlignment = Enum.TextXAlignment.Left
colorLabel.Parent = colorSection

local paletteFrame = Instance.new("Frame")
paletteFrame.Size = UDim2.new(1, 0, 0, 52)
paletteFrame.Position = UDim2.new(0, 0, 0, 22)
paletteFrame.BackgroundTransparency = 1
paletteFrame.Parent = colorSection

local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0, 48, 0, 22)
grid.CellPadding = UDim2.new(0, 6, 0, 6)
grid.Parent = paletteFrame

local paletteColors = {
	Color3.fromRGB(0, 170, 255),
	Color3.fromRGB(235, 64, 52),
	Color3.fromRGB(60, 195, 105),
	Color3.fromRGB(245, 195, 40),
	Color3.fromRGB(165, 85, 247),
	Color3.fromRGB(245, 125, 35),
	Color3.fromRGB(35, 220, 220),
	Color3.fromRGB(245, 245, 250),
}

for _, col in ipairs(paletteColors) do
	local swatch = Instance.new("TextButton")
	swatch.Text = ""
	swatch.BackgroundColor3 = col
	swatch.Parent = paletteFrame
	Instance.new("UICorner", swatch).CornerRadius = UDim.new(0, 5)
	local sStroke = Instance.new("UIStroke")
	sStroke.Color = Color3.fromRGB(255, 255, 255)
	sStroke.Thickness = 1
	sStroke.Transparency = 0.65
	sStroke.Parent = swatch

	swatch.MouseButton1Click:Connect(function()
		currentColor = col
		updateHitbox()
	end)
end

local transSection = Instance.new("Frame")
transSection.LayoutOrder = 3
transSection.Size = UDim2.new(1, 0, 0, 44)
transSection.BackgroundTransparency = 1
transSection.Parent = content

local transLabel = Instance.new("TextLabel")
transLabel.Size = UDim2.new(1, 0, 0, 18)
transLabel.BackgroundTransparency = 1
transLabel.Text = string.format("Transparencia: %.2f", currentTransparency)
transLabel.TextColor3 = Color3.fromRGB(210, 210, 220)
transLabel.Font = Enum.Font.Gotham
transLabel.TextSize = 12
transLabel.TextXAlignment = Enum.TextXAlignment.Left
transLabel.Parent = transSection

local sliderBg = Instance.new("Frame")
sliderBg.Size = UDim2.new(1, 0, 0, 18)
sliderBg.Position = UDim2.new(0, 0, 0, 24)
sliderBg.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
sliderBg.Parent = transSection
Instance.new("UICorner", sliderBg).CornerRadius = UDim.new(0, 6)

local sliderFill = Instance.new("Frame")
sliderFill.Size = UDim2.new(currentTransparency, 0, 1, 0)
sliderFill.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
sliderFill.Parent = sliderBg
Instance.new("UICorner", sliderFill).CornerRadius = UDim.new(0, 6)

local draggingSlider = false

local function setTransparencyFromInput(inputPosX)
	local rel = math.clamp((inputPosX - sliderBg.AbsolutePosition.X) / sliderBg.AbsoluteSize.X, 0, 1)
	currentTransparency = math.floor(rel * 100 + 0.5) / 100
	sliderFill.Size = UDim2.new(currentTransparency, 0, 1, 0)
	transLabel.Text = string.format("Transparencia: %.2f", currentTransparency)
	if currentTransparency < 1 then
		isVisible = true
	end
	updateHitbox()
end

sliderBg.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		draggingSlider = true
		setTransparencyFromInput(input.Position.X)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		draggingSlider = false
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if draggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		setTransparencyFromInput(input.Position.X)
	end
end)

local visBtn = Instance.new("TextButton")
visBtn.LayoutOrder = 4
visBtn.Size = UDim2.new(1, 0, 0, 32)
visBtn.BackgroundColor3 = Color3.fromRGB(180, 60, 60)
visBtn.Text = "Hitbox: Invisible"
visBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
visBtn.Font = Enum.Font.GothamBold
visBtn.TextSize = 13
visBtn.Parent = content
Instance.new("UICorner", visBtn).CornerRadius = UDim.new(0, 6)

local reachBtn = Instance.new("TextButton")
reachBtn.LayoutOrder = 5
reachBtn.Size = UDim2.new(1, 0, 0, 32)
reachBtn.BackgroundColor3 = Color3.fromRGB(45, 130, 200)
reachBtn.Text = "Reach Balones: ON"
reachBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
reachBtn.Font = Enum.Font.GothamBold
reachBtn.TextSize = 13
reachBtn.Parent = content
Instance.new("UICorner", reachBtn).CornerRadius = UDim.new(0, 6)

local promoBox = Instance.new("TextLabel")
promoBox.Name = "PromoBox"
promoBox.LayoutOrder = 6
promoBox.Size = UDim2.new(1, 0, 0, 42)
promoBox.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
promoBox.Text = "¿Quieres comprar premium?\nDM TO : epstein_tps on tiktok"
promoBox.TextColor3 = Color3.fromRGB(235, 235, 245)
promoBox.Font = Enum.Font.GothamBold
promoBox.TextSize = 11
promoBox.TextWrapped = true
promoBox.Parent = content
Instance.new("UICorner", promoBox).CornerRadius = UDim.new(0, 6)

local promoStroke = Instance.new("UIStroke")
promoStroke.Color = Color3.fromRGB(80, 80, 96)
promoStroke.Thickness = 1
promoStroke.Parent = promoBox

local premiumBtn = Instance.new("TextButton")
premiumBtn.Name = "PremiumToggleBtn"
premiumBtn.LayoutOrder = 7
premiumBtn.Size = UDim2.new(1, 0, 0, 36)
premiumBtn.BackgroundColor3 = Color3.fromRGB(20, 140, 75)
premiumBtn.Text = "Versión premium"
premiumBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
premiumBtn.Font = Enum.Font.GothamBlack
premiumBtn.TextSize = 12
premiumBtn.Visible = true
premiumBtn.Parent = content
Instance.new("UICorner", premiumBtn).CornerRadius = UDim.new(0, 6)

local premiumBtnStroke = Instance.new("UIStroke")
premiumBtnStroke.Color = Color3.fromRGB(0, 255, 120)
premiumBtnStroke.Thickness = 1.2
premiumBtnStroke.Transparency = 0.35
premiumBtnStroke.Parent = premiumBtn

local function refreshVisButton()
	if isPremiumMode then
		visBtn.Text = isVisible and "HITBOX : VISIBLE" or "HITBOX : INVISIBLE"
		visBtn.BackgroundColor3 = isVisible and Color3.fromRGB(0, 130, 65) or Color3.fromRGB(35, 65, 45)
	else
		visBtn.Text = isVisible and "Hitbox: Visible" or "Hitbox: Invisible"
		visBtn.BackgroundColor3 = isVisible and Color3.fromRGB(60, 170, 90) or Color3.fromRGB(180, 60, 60)
	end
end

local function refreshReachButton()
	if isPremiumMode then
		reachBtn.Text = reachEnabled and "REACH : ACTIVE" or "REACH : OFFLINE"
		reachBtn.BackgroundColor3 = reachEnabled and Color3.fromRGB(0, 105, 55) or Color3.fromRGB(20, 38, 28)
	else
		reachBtn.Text = reachEnabled and "Reach Balones: ON" or "Reach Balones: OFF"
		reachBtn.BackgroundColor3 = reachEnabled and Color3.fromRGB(45, 130, 200) or Color3.fromRGB(90, 90, 100)
	end
end

local function applyTheme()
	hackerBg.Visible = isPremiumMode and not isMinimized
	if isPremiumMode then
		mainFrame.BackgroundColor3 = Color3.fromRGB(6, 16, 10)
		stroke.Color = Color3.fromRGB(0, 255, 115)
		stroke.Thickness = 2
		topBar.BackgroundColor3 = Color3.fromRGB(8, 28, 16)
		title.Text = "GG SCRIPTS // PREMIUM"
		title.TextColor3 = Color3.fromRGB(120, 255, 165)
		title.Font = Enum.Font.GothamBlack
		minBtn.BackgroundColor3 = Color3.fromRGB(12, 65, 36)
		minBtn.TextColor3 = Color3.fromRGB(120, 255, 165)
		content.ScrollBarImageColor3 = Color3.fromRGB(0, 255, 115)
		sizeLabel.Text = "SIZE // STEP 0.5"
		sizeLabel.TextColor3 = Color3.fromRGB(120, 255, 165)
		sizeLabel.Font = Enum.Font.GothamBlack
		colorLabel.Text = "HITBOX COLOR"
		colorLabel.TextColor3 = Color3.fromRGB(120, 255, 165)
		colorLabel.Font = Enum.Font.GothamBlack
		transLabel.Text = string.format("ALPHA // %.2f", currentTransparency)
		transLabel.TextColor3 = Color3.fromRGB(120, 255, 165)
		transLabel.Font = Enum.Font.GothamBlack
		minusBtn.BackgroundColor3 = Color3.fromRGB(10, 52, 28)
		minusBtn.TextColor3 = Color3.fromRGB(0, 255, 115)
		plusBtn.BackgroundColor3 = Color3.fromRGB(10, 52, 28)
		plusBtn.TextColor3 = Color3.fromRGB(0, 255, 115)
		sizeBox.BackgroundColor3 = Color3.fromRGB(4, 18, 9)
		sizeBox.TextColor3 = Color3.fromRGB(0, 255, 115)
		sizeBox.Font = Enum.Font.GothamBlack
		sliderBg.BackgroundColor3 = Color3.fromRGB(4, 18, 9)
		sliderFill.BackgroundColor3 = Color3.fromRGB(0, 255, 115)
		visBtn.Font = Enum.Font.GothamBlack
		reachBtn.Font = Enum.Font.GothamBlack
		promoBox.BackgroundColor3 = Color3.fromRGB(4, 18, 9)
		promoBox.TextColor3 = Color3.fromRGB(120, 255, 165)
		promoBox.Font = Enum.Font.GothamBlack
		promoStroke.Color = Color3.fromRGB(0, 255, 115)
		premiumBtn.Text = "Volver a versión normal"
		premiumBtn.BackgroundColor3 = Color3.fromRGB(28, 34, 30)
		premiumBtn.TextColor3 = Color3.fromRGB(180, 255, 205)
	else
		mainFrame.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
		stroke.Color = Color3.fromRGB(65, 65, 78)
		stroke.Thickness = 1.5
		topBar.BackgroundColor3 = Color3.fromRGB(42, 42, 52)
		title.Text = "Hitbox & Reach"
		title.TextColor3 = Color3.fromRGB(255, 255, 255)
		title.Font = Enum.Font.GothamBold
		minBtn.BackgroundColor3 = Color3.fromRGB(70, 70, 84)
		minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		content.ScrollBarImageColor3 = Color3.fromRGB(130, 130, 155)
		sizeLabel.Text = "Tamaño (pasos de 0.5):"
		sizeLabel.TextColor3 = Color3.fromRGB(210, 210, 220)
		sizeLabel.Font = Enum.Font.Gotham
		colorLabel.Text = "Color de Hitbox:"
		colorLabel.TextColor3 = Color3.fromRGB(210, 210, 220)
		colorLabel.Font = Enum.Font.Gotham
		transLabel.Text = string.format("Transparencia: %.2f", currentTransparency)
		transLabel.TextColor3 = Color3.fromRGB(210, 210, 220)
		transLabel.Font = Enum.Font.Gotham
		minusBtn.BackgroundColor3 = Color3.fromRGB(65, 65, 78)
		minusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		plusBtn.BackgroundColor3 = Color3.fromRGB(65, 65, 78)
		plusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		sizeBox.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
		sizeBox.TextColor3 = Color3.fromRGB(255, 255, 255)
		sizeBox.Font = Enum.Font.GothamBold
		sliderBg.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
		sliderFill.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
		visBtn.Font = Enum.Font.GothamBold
		reachBtn.Font = Enum.Font.GothamBold
		promoBox.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
		promoBox.TextColor3 = Color3.fromRGB(235, 235, 245)
		promoBox.Font = Enum.Font.GothamBold
		promoStroke.Color = Color3.fromRGB(80, 80, 96)
		premiumBtn.Text = "Versión premium"
		premiumBtn.BackgroundColor3 = Color3.fromRGB(20, 140, 75)
		premiumBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	end
	refreshVisButton()
	refreshReachButton()
end

-- Modales de Key
local normalKeyBackdrop, normalKeyBox = createKeyModal(
	"NormalKeyModal",
	"INTRODUCIR KEY:",
	"INGRESE LA KEY",
	false,
	function(entered, statusLbl, backdrop, cardStroke)
		if entered == NORMAL_KEY then
			statusLbl.TextColor3 = Color3.fromRGB(80, 255, 140)
			statusLbl.Text = "Key correcta. Abriendo menú..."
			cardStroke.Color = Color3.fromRGB(0, 255, 115)
			task.wait(0.25)
			backdrop.Visible = false
			mainFrame.Visible = true
		else
			statusLbl.TextColor3 = Color3.fromRGB(255, 85, 85)
			statusLbl.Text = "Key incorrecta. Acceso denegado."
			cardStroke.Color = Color3.fromRGB(255, 70, 70)
			mainFrame.Visible = false
		end
	end
)

local premiumKeyBackdrop, premiumKeyBox = createKeyModal(
	"PremiumKeyModal",
	"INTRODUCIR KEY:",
	"INGRESE LA KEY",
	true,
	function(entered, statusLbl, backdrop, cardStroke)
		if entered == PREMIUM_KEY then
			isPremiumUnlocked = true
			isPremiumMode = true
			statusLbl.TextColor3 = Color3.fromRGB(80, 255, 140)
			statusLbl.Text = "Key premium válida."
			cardStroke.Color = Color3.fromRGB(0, 255, 115)
			task.wait(0.2)
			backdrop.Visible = false
			applyTheme()
		else
			statusLbl.TextColor3 = Color3.fromRGB(255, 85, 85)
			statusLbl.Text = "Key incorrecta."
			cardStroke.Color = Color3.fromRGB(255, 70, 70)
		end
	end
)

local matrixTimer = 0
RunService.RenderStepped:Connect(function(dt)
	if not isPremiumMode or isMinimized then return end
	matrixTimer += dt
	if matrixTimer < 0.09 then return end
	matrixTimer = 0
	for _, entry in ipairs(matrixColumns) do
		local lines = {}
		for r = 1, 22 do
			local idx = ((r + math.floor(entry.offset)) % #MATRIX_CHARS) + 1
			table.insert(lines, MATRIX_CHARS[idx])
		end
		entry.label.Text = table.concat(lines, "\n")
		entry.offset += math.random(1, 3)
	end
end)

local function setSize(newSize)
	currentSize = math.clamp(math.floor(newSize * 2 + 0.5) / 2, MIN_SIZE, MAX_SIZE)
	sizeBox.Text = string.format("%.1f", currentSize)
	updateHitbox()
end

minusBtn.MouseButton1Click:Connect(function() setSize(currentSize - STEP_SIZE) end)
plusBtn.MouseButton1Click:Connect(function() setSize(currentSize + STEP_SIZE) end)
sizeBox.FocusLost:Connect(function()
	local num = tonumber(sizeBox.Text)
	if num then setSize(num) else sizeBox.Text = string.format("%.1f", currentSize) end
end)

visBtn.MouseButton1Click:Connect(function()
	isVisible = not isVisible
	refreshVisButton()
	updateHitbox()
end)

reachBtn.MouseButton1Click:Connect(function()
	reachEnabled = not reachEnabled
	refreshReachButton()
end)

premiumBtn.MouseButton1Click:Connect(function()
	if isPremiumMode then
		isPremiumMode = false
		applyTheme()
	elseif isPremiumUnlocked then
		isPremiumMode = true
		applyTheme()
	else
		premiumKeyBox.Text = ""
		premiumKeyBackdrop.Visible = true
		premiumKeyBox:CaptureFocus()
	end
end)

minBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	content.Visible = not isMinimized
	hackerBg.Visible = isPremiumMode and not isMinimized
	mainFrame.Size = isMinimized and UDim2.new(0, 258, 0, BAR_HEIGHT) or UDim2.new(0, 258, 0, FULL_HEIGHT)
	minBtn.Text = isMinimized and "+" or "-"
end)

local dragging, dragInput, dragStart, startPos
topBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = mainFrame.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then dragging = false end
		end)
	end
end)

topBar.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		dragInput = input
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if input == dragInput and dragging then
		local delta = input.Position - dragStart
		mainFrame.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + delta.X,
			startPos.Y.Scale,
			startPos.Y.Offset + delta.Y
		)
	end
end)

task.spawn(function()
	task.wait(3)
	local fadeInfo = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local textTween = TweenService:Create(splashLabel, fadeInfo, { TextTransparency = 1 })
	local strokeTween = TweenService:Create(splashStroke, fadeInfo, { Transparency = 1 })
	textTween:Play()
	strokeTween:Play()
	textTween.Completed:Wait()
	if splashLabel and splashLabel.Parent then splashLabel:Destroy() end
	normalKeyBackdrop.Visible = true
	normalKeyBox:CaptureFocus()
end)
