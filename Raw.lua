if getgenv().HackerScriptLoaded then return end
getgenv().HackerScriptLoaded = true

-- ================================================
-- UNIVERSAL HACKER v2.0 - FULLY SELF-CONTAINED
-- Works in ANY Roblox game via Fluxus, Solara, Delta, Codex, etc.
-- 100% pure Lua, no external requires, no HttpGet
-- Heavily optimized for 60 FPS, zero lag, full cleanup
-- ================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- ================================================
-- GLOBAL STATE VARIABLES (heavily commented)
-- ================================================
local aimbotEnabled = false
local silentEnabled = false
local fovValue = 90
local smoothnessValue = 0.5
local selectedPart = "Head"
local teamCheckEnabled = true
local visibleCheckEnabled = true
local showFovCircleEnabled = true
local predictionEnabled = false

local espEnabled = false
local boxEnabled = true
local boxColor = Color3.fromRGB(0, 255, 255)
local nameEnabled = true
local nameColor = Color3.fromRGB(255, 255, 255)
local healthEnabled = true
local distanceEnabled = true
local teamColorMode = false
local visibleOnlyEsp = false
local boxThickness = 2

local speedHackEnabled = false
local speedMultiplier = 2.0
local jumpMultiplier = 1.0
local resetOnDeath = true
local useHiddenProperties = false
local originalWalkSpeed = 16
local originalJumpPower = 50

local currentBind = Enum.KeyCode.F
local guiVisible = true
local currentTargetPart = nil
local numTargetsInFov = 0

local connections = {}
local espObjects = {} -- [player] = {box, nameText, healthBg, healthFg, distanceText}
local drawings = {} -- global drawings for FOV + notification

local oldNamecall = nil
local bindListening = false
local lastStatusUpdate = 0

-- ================================================
-- NOTIFICATION (top-left fade out after 5s)
-- ================================================
local function createNotification()
    local notif = Drawing.new("Text")
    notif.Text = "Universal Hacker Loaded! Press Insert to open GUI"
    notif.Size = 18
    notif.Color = Color3.fromRGB(0, 255, 255)
    notif.Outline = true
    notif.OutlineColor = Color3.fromRGB(0, 0, 0)
    notif.Position = Vector2.new(10, 10)
    notif.Visible = true
    table.insert(drawings, notif)
    
    task.delay(5, function()
        if notif then
            notif.Visible = false
            notif:Remove()
        end
    end)
end

-- ================================================
-- GUI CREATION (ScreenGui in CoreGui with fallback)
-- ================================================
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "HackerGUI"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true

local coreSuccess, _ = pcall(function() screenGui.Parent = CoreGui end)
if not coreSuccess then
    screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Parent = screenGui
mainFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
mainFrame.BorderSizePixel = 0
mainFrame.Size = UDim2.new(0, 680, 0, 480)
mainFrame.Position = UDim2.new(0.5, -340, 0.5, -240)
mainFrame.ZIndex = 10

local uiCorner = Instance.new("UICorner")
uiCorner.CornerRadius = UDim.new(0, 12)
uiCorner.Parent = mainFrame

-- Title Bar
local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.Parent = mainFrame
titleBar.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
titleBar.BorderSizePixel = 0
titleBar.Size = UDim2.new(1, 0, 0, 50)
titleBar.ZIndex = 11

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 12)
titleCorner.Parent = titleBar

local titleLabel = Instance.new("TextLabel")
titleLabel.Parent = titleBar
titleLabel.BackgroundTransparency = 1
titleLabel.Size = UDim2.new(1, -120, 1, 0)
titleLabel.Position = UDim2.new(0, 20, 0, 0)
titleLabel.Text = "Universal Hacker v2.0"
titleLabel.TextColor3 = Color3.fromRGB(0, 255, 255)
titleLabel.TextScaled = true
titleLabel.Font = Enum.Font.GothamBold
titleLabel.ZIndex = 12

-- Hide/Show Toggle Button (top-right)
local hideBtn = Instance.new("TextButton")
hideBtn.Parent = titleBar
hideBtn.BackgroundColor3 = Color3.fromRGB(0, 255, 255)
hideBtn.Size = UDim2.new(0, 40, 0, 30)
hideBtn.Position = UDim2.new(1, -100, 0.5, -15)
hideBtn.Text = "−"
hideBtn.TextColor3 = Color3.fromRGB(15, 15, 15)
hideBtn.Font = Enum.Font.GothamBold
hideBtn.TextScaled = true
hideBtn.ZIndex = 12
hideBtn.MouseButton1Click:Connect(function()
    guiVisible = not guiVisible
    mainFrame.Visible = guiVisible
end)

-- Destroy Script Button
local destroyBtn = Instance.new("TextButton")
destroyBtn.Parent = titleBar
destroyBtn.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
destroyBtn.Size = UDim2.new(0, 40, 0, 30)
destroyBtn.Position = UDim2.new(1, -50, 0.5, -15)
destroyBtn.Text = "X"
destroyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
destroyBtn.Font = Enum.Font.GothamBold
destroyBtn.TextScaled = true
destroyBtn.ZIndex = 12

-- Tabs
local tabHolder = Instance.new("Frame")
tabHolder.Parent = mainFrame
tabHolder.BackgroundTransparency = 1
tabHolder.Size = UDim2.new(1, 0, 0, 40)
tabHolder.Position = UDim2.new(0, 0, 0, 50)
tabHolder.ZIndex = 11

local aimTabBtn = Instance.new("TextButton")
aimTabBtn.Parent = tabHolder
aimTabBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
aimTabBtn.Size = UDim2.new(0.333, 0, 1, 0)
aimTabBtn.Text = "Aimbot"
aimTabBtn.TextColor3 = Color3.fromRGB(0, 255, 255)
aimTabBtn.Font = Enum.Font.GothamBold
aimTabBtn.TextScaled = true
aimTabBtn.ZIndex = 12

local espTabBtn = Instance.new("TextButton")
espTabBtn.Parent = tabHolder
espTabBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
espTabBtn.Size = UDim2.new(0.333, 0, 1, 0)
espTabBtn.Position = UDim2.new(0.333, 0, 0, 0)
espTabBtn.Text = "ESP"
espTabBtn.TextColor3 = Color3.fromRGB(0, 255, 255)
espTabBtn.Font = Enum.Font.GothamBold
espTabBtn.TextScaled = true
espTabBtn.ZIndex = 12

local miscTabBtn = Instance.new("TextButton")
miscTabBtn.Parent = tabHolder
miscTabBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
miscTabBtn.Size = UDim2.new(0.334, 0, 1, 0)
miscTabBtn.Position = UDim2.new(0.666, 0, 0, 0)
miscTabBtn.Text = "Misc"
miscTabBtn.TextColor3 = Color3.fromRGB(0, 255, 255)
miscTabBtn.Font = Enum.Font.GothamBold
miscTabBtn.TextScaled = true
miscTabBtn.ZIndex = 12

-- Section Containers (ScrollingFrames)
local aimSection = Instance.new("ScrollingFrame")
aimSection.Parent = mainFrame
aimSection.BackgroundTransparency = 1
aimSection.Size = UDim2.new(1, 0, 1, -90)
aimSection.Position = UDim2.new(0, 0, 0, 90)
aimSection.ScrollBarThickness = 6
aimSection.ScrollBarImageColor3 = Color3.fromRGB(0, 255, 255)
aimSection.Visible = true
aimSection.ZIndex = 10

local espSection = Instance.new("ScrollingFrame")
espSection.Parent = mainFrame
espSection.BackgroundTransparency = 1
espSection.Size = UDim2.new(1, 0, 1, -90)
espSection.Position = UDim2.new(0, 0, 0, 90)
espSection.ScrollBarThickness = 6
espSection.ScrollBarImageColor3 = Color3.fromRGB(0, 255, 255)
espSection.Visible = false
espSection.ZIndex = 10

local miscSection = Instance.new("ScrollingFrame")
miscSection.Parent = mainFrame
miscSection.BackgroundTransparency = 1
miscSection.Size = UDim2.new(1, 0, 1, -90)
miscSection.Position = UDim2.new(0, 0, 0, 90)
miscSection.ScrollBarThickness = 6
miscSection.ScrollBarImageColor3 = Color3.fromRGB(0, 255, 255)
miscSection.Visible = false
miscSection.ZIndex = 10

-- Tab switching logic
local function switchTab(tabName)
    aimSection.Visible = (tabName == "Aimbot")
    espSection.Visible = (tabName == "ESP")
    miscSection.Visible = (tabName == "Misc")
end

aimTabBtn.MouseButton1Click:Connect(function() switchTab("Aimbot") end)
espTabBtn.MouseButton1Click:Connect(function() switchTab("ESP") end)
miscTabBtn.MouseButton1Click:Connect(function() switchTab("Misc") end)

-- ================================================
-- DRAGGABLE TITLE BAR (UIS Drag)
-- ================================================
local dragging = false
local dragInput = nil
local dragStart = nil
local startPos = nil

titleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = mainFrame.Position
    end
end)

titleBar.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - dragStart
        mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

-- ================================================
-- AIMBOT SECTION UI ELEMENTS
-- ================================================
-- Master Toggle
local aimMasterToggle = Instance.new("TextButton")
aimMasterToggle.Parent = aimSection
aimMasterToggle.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
aimMasterToggle.Size = UDim2.new(0, 220, 0, 50)
aimMasterToggle.Position = UDim2.new(0, 20, 0, 20)
aimMasterToggle.Text = "AIMBOT: OFF"
aimMasterToggle.TextColor3 = Color3.fromRGB(255, 80, 80)
aimMasterToggle.Font = Enum.Font.GothamBold
aimMasterToggle.TextScaled = true
aimMasterToggle.ZIndex = 12
aimMasterToggle.MouseButton1Click:Connect(function()
    aimbotEnabled = not aimbotEnabled
    aimMasterToggle.Text = "AIMBOT: " .. (aimbotEnabled and "ON" or "OFF")
    aimMasterToggle.TextColor3 = aimbotEnabled and Color3.fromRGB(0, 255, 100) or Color3.fromRGB(255, 80, 80)
end)

-- Bind Change
local bindLabel = Instance.new("TextLabel")
bindLabel.Parent = aimSection
bindLabel.BackgroundTransparency = 1
bindLabel.Size = UDim2.new(0, 150, 0, 30)
bindLabel.Position = UDim2.new(0, 20, 0, 90)
bindLabel.Text = "Toggle Bind: F"
bindLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
bindLabel.TextScaled = true
bindLabel.Font = Enum.Font.Gotham
bindLabel.ZIndex = 12

local changeBindBtn = Instance.new("TextButton")
changeBindBtn.Parent = aimSection
changeBindBtn.BackgroundColor3 = Color3.fromRGB(0, 180, 255)
changeBindBtn.Size = UDim2.new(0, 140, 0, 30)
changeBindBtn.Position = UDim2.new(0, 180, 0, 90)
changeBindBtn.Text = "Change Bind"
changeBindBtn.TextColor3 = Color3.fromRGB(15, 15, 15)
changeBindBtn.Font = Enum.Font.GothamBold
changeBindBtn.TextScaled = true
changeBindBtn.ZIndex = 12
changeBindBtn.MouseButton1Click:Connect(function()
    bindListening = true
    changeBindBtn.Text = "Press any key..."
    changeBindBtn.BackgroundColor3 = Color3.fromRGB(255, 200, 0)
end)

-- FOV Circle (Drawing)
local fovCircle = Drawing.new("Circle")
fovCircle.Thickness = 2
fovCircle.NumSides = 64
fovCircle.Radius = fovValue
fovCircle.Color = Color3.fromRGB(0, 255, 255)
fovCircle.Transparency = 0.5
fovCircle.Filled = false
fovCircle.Visible = showFovCircleEnabled
table.insert(drawings, fovCircle)

-- FOV Slider
local fovLabel = Instance.new("TextLabel")
fovLabel.Parent = aimSection
fovLabel.BackgroundTransparency = 1
fovLabel.Size = UDim2.new(0, 120, 0, 25)
fovLabel.Position = UDim2.new(0, 20, 0, 140)
fovLabel.Text = "FOV: 90"
fovLabel.TextColor3 = Color3.fromRGB(0, 255, 255)
fovLabel.TextScaled = true
fovLabel.Font = Enum.Font.Gotham
fovLabel.ZIndex = 12

local fovSliderTrack = Instance.new("Frame")
fovSliderTrack.Parent = aimSection
fovSliderTrack.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
fovSliderTrack.Size = UDim2.new(0, 300, 0, 8)
fovSliderTrack.Position = UDim2.new(0, 150, 0, 148)
fovSliderTrack.ZIndex = 12

local fovSliderKnob = Instance.new("Frame")
fovSliderKnob.Parent = fovSliderTrack
fovSliderKnob.BackgroundColor3 = Color3.fromRGB(0, 255, 255)
fovSliderKnob.Size = UDim2.new(0, 16, 0, 16)
fovSliderKnob.Position = UDim2.new(0, (fovValue - 10) / (1800 - 10) * 284, 0, -4)
fovSliderKnob.ZIndex = 13

local fovDragging = false
fovSliderKnob.InputBegan:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 then fovDragging = true end
end)
fovSliderKnob.InputEnded:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 then fovDragging = false end
end)
UserInputService.InputChanged:Connect(function(inp)
    if fovDragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
        local relX = math.clamp(inp.Position.X - fovSliderTrack.AbsolutePosition.X, 0, 300)
        local percent = relX / 300
        fovValue = math.floor(10 + percent * 1790)
        fovLabel.Text = "FOV: " .. fovValue
        fovSliderKnob.Position = UDim2.new(0, relX - 8, 0, -4)
        fovCircle.Radius = fovValue
    end
end)

-- Target Part Selector (Dropdown)
local partLabel = Instance.new("TextLabel")
partLabel.Parent = aimSection
partLabel.BackgroundTransparency = 1
partLabel.Size = UDim2.new(0, 140, 0, 25)
partLabel.Position = UDim2.new(0, 20, 0, 180)
partLabel.Text = "Target Part:"
partLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
partLabel.TextScaled = true
partLabel.Font = Enum.Font.Gotham
partLabel.ZIndex = 12

local partDropdown = Instance.new("ScrollingFrame")
partDropdown.Parent = aimSection
partDropdown.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
partDropdown.Size = UDim2.new(0, 200, 0, 140)
partDropdown.Position = UDim2.new(0, 170, 0, 180)
partDropdown.ScrollBarThickness = 4
partDropdown.ZIndex = 13

local partsList = {"Head", "UpperTorso", "HumanoidRootPart", "LowerTorso", "RightHand", "LeftHand", "RightFoot", "LeftFoot"}
for _, partName in ipairs(partsList) do
    local btn = Instance.new("TextButton")
    btn.Parent = partDropdown
    btn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    btn.Size = UDim2.new(1, 0, 0, 25)
    btn.Position = UDim2.new(0, 0, 0, (#partDropdown:GetChildren() - 1) * 25)
    btn.Text = partName
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.Gotham
    btn.TextScaled = true
    btn.ZIndex = 14
    btn.MouseButton1Click:Connect(function()
        selectedPart = partName
        for _, child in pairs(partDropdown:GetChildren()) do
            if child:IsA("TextButton") then
                child.BackgroundColor3 = (child.Text == partName) and Color3.fromRGB(0, 180, 255) or Color3.fromRGB(40, 40, 40)
            end
        end
    end)
end
partDropdown.CanvasSize = UDim2.new(0, 0, 0, #partsList * 25)

-- Smoothness Slider
local smoothLabel = Instance.new("TextLabel")
smoothLabel.Parent = aimSection
smoothLabel.BackgroundTransparency = 1
smoothLabel.Size = UDim2.new(0, 140, 0, 25)
smoothLabel.Position = UDim2.new(0, 20, 0, 340)
smoothLabel.Text = "Smoothness: 0.50"
smoothLabel.TextColor3 = Color3.fromRGB(0, 255, 255)
smoothLabel.TextScaled = true
smoothLabel.Font = Enum.Font.Gotham
smoothLabel.ZIndex = 12

local smoothTrack = Instance.new("Frame")
smoothTrack.Parent = aimSection
smoothTrack.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
smoothTrack.Size = UDim2.new(0, 300, 0, 8)
smoothTrack.Position = UDim2.new(0, 170, 0, 348)
smoothTrack.ZIndex = 12

local smoothKnob = Instance.new("Frame")
smoothKnob.Parent = smoothTrack
smoothKnob.BackgroundColor3 = Color3.fromRGB(0, 255, 255)
smoothKnob.Size = UDim2.new(0, 16, 0, 16)
smoothKnob.Position = UDim2.new(0, smoothnessValue * 284, 0, -4)
smoothKnob.ZIndex = 13

local smoothDragging = false
smoothKnob.InputBegan:Connect(function(inp) if inp.UserInputType == Enum.UserInputType.MouseButton1 then smoothDragging = true end end)
smoothKnob.InputEnded:Connect(function(inp) if inp.UserInputType == Enum.UserInputType.MouseButton1 then smoothDragging = false end end)
UserInputService.InputChanged:Connect(function(inp)
    if smoothDragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
        local relX = math.clamp(inp.Position.X - smoothTrack.AbsolutePosition.X, 0, 300)
        smoothnessValue = math.floor((relX / 300) * 100) / 100
        smoothLabel.Text = "Smoothness: " .. string.format("%.2f", smoothnessValue)
        smoothKnob.Position = UDim2.new(0, relX - 8, 0, -4)
    end
end)

-- Silent Aimbot Toggle + Warning
local silentToggle = Instance.new("TextButton")
silentToggle.Parent = aimSection
silentToggle.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
silentToggle.Size = UDim2.new(0, 220, 0, 40)
silentToggle.Position = UDim2.new(0, 400, 0, 20)
silentToggle.Text = "Silent Aimbot: OFF"
silentToggle.TextColor3 = Color3.fromRGB(255, 80, 80)
silentToggle.Font = Enum.Font.GothamBold
silentToggle.TextScaled = true
silentToggle.ZIndex = 12
silentToggle.MouseButton1Click:Connect(function()
    silentEnabled = not silentEnabled
    silentToggle.Text = "Silent Aimbot: " .. (silentEnabled and "ON" or "OFF")
    silentToggle.TextColor3 = silentEnabled and Color3.fromRGB(0, 255, 100) or Color3.fromRGB(255, 80, 80)
end)

local silentWarning = Instance.new("TextLabel")
silentWarning.Parent = aimSection
silentWarning.BackgroundTransparency = 1
silentWarning.Size = UDim2.new(0, 220, 0, 60)
silentWarning.Position = UDim2.new(0, 400, 0, 70)
silentWarning.Text = "Silent Mode - No visible mouse movement.\nHooks FireServer remotes.\nMay not work in every game."
silentWarning.TextColor3 = Color3.fromRGB(255, 180, 50)
silentWarning.TextScaled = true
silentWarning.Font = Enum.Font.Gotham
silentWarning.TextWrapped = true
silentWarning.ZIndex = 12

-- Extra Aimbot Toggles
local function createToggle(parent, yPos, text, default)
    local tog = Instance.new("TextButton")
    tog.Parent = parent
    tog.BackgroundColor3 = default and Color3.fromRGB(0, 255, 100) or Color3.fromRGB(255, 80, 80)
    tog.Size = UDim2.new(0, 180, 0, 35)
    tog.Position = UDim2.new(0, 20, 0, yPos)
    tog.Text = text .. ": " .. (default and "ON" or "OFF")
    tog.TextColor3 = Color3.fromRGB(15, 15, 15)
    tog.Font = Enum.Font.GothamBold
    tog.TextScaled = true
    tog.ZIndex = 12
    local state = default
    tog.MouseButton1Click:Connect(function()
        state = not state
        tog.BackgroundColor3 = state and Color3.fromRGB(0, 255, 100) or Color3.fromRGB(255, 80, 80)
        tog.Text = text .. ": " .. (state and "ON" or "OFF")
        if text == "Team Check" then teamCheckEnabled = state
        elseif text == "Visible Check" then visibleCheckEnabled = state
        elseif text == "Show FOV Circle" then showFovCircleEnabled = state; fovCircle.Visible = state
        elseif text == "Prediction" then predictionEnabled = state end
    end)
    return tog
end

createToggle(aimSection, 380, "Team Check", true)
createToggle(aimSection, 420, "Visible Check", true)
createToggle(aimSection, 460, "Show FOV Circle", true)
createToggle(aimSection, 500, "Prediction", false)

-- ================================================
-- ESP SECTION UI ELEMENTS
-- ================================================
local espMasterToggle = Instance.new("TextButton")
espMasterToggle.Parent = espSection
espMasterToggle.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
espMasterToggle.Size = UDim2.new(0, 220, 0, 50)
espMasterToggle.Position = UDim2.new(0, 20, 0, 20)
espMasterToggle.Text = "ESP: OFF"
espMasterToggle.TextColor3 = Color3.fromRGB(255, 80, 80)
espMasterToggle.Font = Enum.Font.GothamBold
espMasterToggle.TextScaled = true
espMasterToggle.ZIndex = 12
espMasterToggle.MouseButton1Click:Connect(function()
    espEnabled = not espEnabled
    espMasterToggle.Text = "ESP: " .. (espEnabled and "ON" or "OFF")
    espMasterToggle.TextColor3 = espEnabled and Color3.fromRGB(0, 255, 100) or Color3.fromRGB(255, 80, 80)
end)

-- Box, Name, Health, Distance toggles with simple RGB pickers
local function createEspToggle(parent, y, label, defaultColor)
    local container = Instance.new("Frame")
    container.Parent = parent
    container.BackgroundTransparency = 1
    container.Size = UDim2.new(1, -40, 0, 50)
    container.Position = UDim2.new(0, 20, 0, y)
    container.ZIndex = 12

    local togBtn = Instance.new("TextButton")
    togBtn.Parent = container
    togBtn.BackgroundColor3 = Color3.fromRGB(0, 255, 100)
    togBtn.Size = UDim2.new(0, 120, 0, 35)
    togBtn.Position = UDim2.new(0, 0, 0, 8)
    togBtn.Text = label .. ": ON"
    togBtn.TextColor3 = Color3.fromRGB(15, 15, 15)
    togBtn.Font = Enum.Font.GothamBold
    togBtn.TextScaled = true
    local togState = true
    togBtn.MouseButton1Click:Connect(function()
        togState = not togState
        togBtn.Text = label .. ": " .. (togState and "ON" or "OFF")
        togBtn.BackgroundColor3 = togState and Color3.fromRGB(0, 255, 100) or Color3.fromRGB(255, 80, 80)
        if label == "Box" then boxEnabled = togState
        elseif label == "Name" then nameEnabled = togState
        elseif label == "Health" then healthEnabled = togState
        elseif label == "Distance" then distanceEnabled = togState end
    end)

    -- Simple RGB picker
    local rBox = Instance.new("TextBox")
    rBox.Parent = container
    rBox.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    rBox.Size = UDim2.new(0, 40, 0, 30)
    rBox.Position = UDim2.new(0, 140, 0, 10)
    rBox.Text = tostring(math.floor(defaultColor.R * 255))
    rBox.TextColor3 = Color3.fromRGB(255, 255, 255)
    rBox.Font = Enum.Font.Gotham
    rBox.TextScaled = true
    rBox.ZIndex = 13

    local gBox = Instance.new("TextBox")
    gBox.Parent = container
    gBox.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    gBox.Size = UDim2.new(0, 40, 0, 30)
    gBox.Position = UDim2.new(0, 190, 0, 10)
    gBox.Text = tostring(math.floor(defaultColor.G * 255))
    gBox.TextColor3 = Color3.fromRGB(255, 255, 255)
    gBox.Font = Enum.Font.Gotham
    gBox.TextScaled = true
    gBox.ZIndex = 13

    local bBox = Instance.new("TextBox")
    bBox.Parent = container
    bBox.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    bBox.Size = UDim2.new(0, 40, 0, 30)
    bBox.Position = UDim2.new(0, 240, 0, 10)
    bBox.Text = tostring(math.floor(defaultColor.B * 255))
    bBox.TextColor3 = Color3.fromRGB(255, 255, 255)
    bBox.Font = Enum.Font.Gotham
    bBox.TextScaled = true
    bBox.ZIndex = 13

    local preview = Instance.new("Frame")
    preview.Parent = container
    preview.BackgroundColor3 = defaultColor
    preview.Size = UDim2.new(0, 40, 0, 30)
    preview.Position = UDim2.new(0, 290, 0, 10)
    preview.ZIndex = 13

    local function updateColor()
        local r = tonumber(rBox.Text) or 255
        local g = tonumber(gBox.Text) or 255
        local b = tonumber(bBox.Text) or 255
        local newColor = Color3.fromRGB(math.clamp(r, 0, 255), math.clamp(g, 0, 255), math.clamp(b, 0, 255))
        preview.BackgroundColor3 = newColor
        if label == "Box" then boxColor = newColor
        elseif label == "Name" then nameColor = newColor
        elseif label == "Health" then -- health uses gradient, ignore
        end
    end

    rBox.FocusLost:Connect(updateColor)
    gBox.FocusLost:Connect(updateColor)
    bBox.FocusLost:Connect(updateColor)

    -- Preset buttons
    for i, preset in ipairs({Color3.fromRGB(255,0,0), Color3.fromRGB(0,255,0), Color3.fromRGB(0,0,255), Color3.fromRGB(255,255,255)}) do
        local pBtn = Instance.new("TextButton")
        pBtn.Parent = container
        pBtn.BackgroundColor3 = preset
        pBtn.Size = UDim2.new(0, 25, 0, 25)
        pBtn.Position = UDim2.new(0, 340 + (i-1)*30, 0, 12)
        pBtn.Text = ""
        pBtn.ZIndex = 13
        pBtn.MouseButton1Click:Connect(function()
            rBox.Text = tostring(math.floor(preset.R*255))
            gBox.Text = tostring(math.floor(preset.G*255))
            bBox.Text = tostring(math.floor(preset.B*255))
            updateColor()
        end)
    end
end

createEspToggle(espSection, 90, "Box", Color3.fromRGB(0, 255, 255))
createEspToggle(espSection, 150, "Name", Color3.fromRGB(255, 255, 255))
createEspToggle(espSection, 210, "Health", Color3.fromRGB(0, 255, 0))
createEspToggle(espSection, 270, "Distance", Color3.fromRGB(255, 255, 255))

-- Team Color Mode + Visible Only + Thickness
local teamColorToggle = Instance.new("TextButton")
teamColorToggle.Parent = espSection
teamColorToggle.BackgroundColor3 = Color3.fromRGB(0, 255, 100)
teamColorToggle.Size = UDim2.new(0, 200, 0, 35)
teamColorToggle.Position = UDim2.new(0, 20, 0, 340)
teamColorToggle.Text = "Team Color Mode: ON"
teamColorToggle.TextColor3 = Color3.fromRGB(15, 15, 15)
teamColorToggle.Font = Enum.Font.GothamBold
teamColorToggle.TextScaled = true
teamColorToggle.ZIndex = 12
local tcmState = true
teamColorToggle.MouseButton1Click:Connect(function()
    tcmState = not tcmState
    teamColorMode = tcmState
    teamColorToggle.Text = "Team Color Mode: " .. (tcmState and "ON" or "OFF")
    teamColorToggle.BackgroundColor3 = tcmState and Color3.fromRGB(0, 255, 100) or Color3.fromRGB(255, 80, 80)
end)

local visOnlyToggle = Instance.new("TextButton")
visOnlyToggle.Parent = espSection
visOnlyToggle.BackgroundColor3 = Color3.fromRGB(255, 80, 80)
visOnlyToggle.Size = UDim2.new(0, 200, 0, 35)
visOnlyToggle.Position = UDim2.new(0, 240, 0, 340)
visOnlyToggle.Text = "Visible Only: OFF"
visOnlyToggle.TextColor3 = Color3.fromRGB(15, 15, 15)
visOnlyToggle.Font = Enum.Font.GothamBold
visOnlyToggle.TextScaled = true
visOnlyToggle.ZIndex = 12
local voState = false
visOnlyToggle.MouseButton1Click:Connect(function()
    voState = not voState
    visibleOnlyEsp = voState
    visOnlyToggle.Text = "Visible Only: " .. (voState and "ON" or "OFF")
    visOnlyToggle.BackgroundColor3 = voState and Color3.fromRGB(0, 255, 100) or Color3.fromRGB(255, 80, 80)
end)

local thickLabel = Instance.new("TextLabel")
thickLabel.Parent = espSection
thickLabel.BackgroundTransparency = 1
thickLabel.Size = UDim2.new(0, 120, 0, 25)
thickLabel.Position = UDim2.new(0, 20, 0, 390)
thickLabel.Text = "Box Thickness: 2"
thickLabel.TextColor3 = Color3.fromRGB(0, 255, 255)
thickLabel.TextScaled = true
thickLabel.Font = Enum.Font.Gotham
thickLabel.ZIndex = 12

local thickSlider = Instance.new("Frame")
thickSlider.Parent = espSection
thickSlider.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
thickSlider.Size = UDim2.new(0, 200, 0, 8)
thickSlider.Position = UDim2.new(0, 150, 0, 398)
thickSlider.ZIndex = 12

local thickKnob = Instance.new("Frame")
thickKnob.Parent = thickSlider
thickKnob.BackgroundColor3 = Color3.fromRGB(0, 255, 255)
thickKnob.Size = UDim2.new(0, 16, 0, 16)
thickKnob.Position = UDim2.new(0, 80, 0, -4)
thickKnob.ZIndex = 13

local thickDrag = false
thickKnob.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then thickDrag = true end end)
thickKnob.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then thickDrag = false end end)
UserInputService.InputChanged:Connect(function(i)
    if thickDrag and i.UserInputType == Enum.UserInputType.MouseMovement then
        local x = math.clamp(i.Position.X - thickSlider.AbsolutePosition.X, 0, 200)
        boxThickness = math.clamp(math.floor(x / 40) + 1, 1, 5)
        thickLabel.Text = "Box Thickness: " .. boxThickness
        thickKnob.Position = UDim2.new(0, x - 8, 0, -4)
    end
end)

-- ================================================
-- MISC SECTION (Speed Hack)
-- ================================================
local speedMasterToggle = Instance.new("TextButton")
speedMasterToggle.Parent = miscSection
speedMasterToggle.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
speedMasterToggle.Size = UDim2.new(0, 220, 0, 50)
speedMasterToggle.Position = UDim2.new(0, 20, 0, 20)
speedMasterToggle.Text = "SPEED HACK: OFF"
speedMasterToggle.TextColor3 = Color3.fromRGB(255, 80, 80)
speedMasterToggle.Font = Enum.Font.GothamBold
speedMasterToggle.TextScaled = true
speedMasterToggle.ZIndex = 12
speedMasterToggle.MouseButton1Click:Connect(function()
    speedHackEnabled = not speedHackEnabled
    speedMasterToggle.Text = "SPEED HACK: " .. (speedHackEnabled and "ON" or "OFF")
    speedMasterToggle.TextColor3 = speedHackEnabled and Color3.fromRGB(0, 255, 100) or Color3.fromRGB(255, 80, 80)
    if speedHackEnabled then
        originalWalkSpeed = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") and LocalPlayer.Character.Humanoid.WalkSpeed or 16
        originalJumpPower = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") and LocalPlayer.Character.Humanoid.JumpPower or 50
    end
end)

-- Speed Slider
local speedLabel = Instance.new("TextLabel")
speedLabel.Parent = miscSection
speedLabel.BackgroundTransparency = 1
speedLabel.Size = UDim2.new(0, 120, 0, 25)
speedLabel.Position = UDim2.new(0, 20, 0, 90)
speedLabel.Text = "Speed: 2.0x"
speedLabel.TextColor3 = Color3.fromRGB(0, 255, 255)
speedLabel.TextScaled = true
speedLabel.Font = Enum.Font.Gotham
speedLabel.ZIndex = 12

local speedTrack = Instance.new("Frame")
speedTrack.Parent = miscSection
speedTrack.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
speedTrack.Size = UDim2.new(0, 300, 0, 8)
speedTrack.Position = UDim2.new(0, 150, 0, 98)
speedTrack.ZIndex = 12

local speedKnob = Instance.new("Frame")
speedKnob.Parent = speedTrack
speedKnob.BackgroundColor3 = Color3.fromRGB(0, 255, 255)
speedKnob.Size = UDim2.new(0, 16, 0, 16)
speedKnob.Position = UDim2.new(0, 60, 0, -4)
speedKnob.ZIndex = 13

local speedDrag = false
speedKnob.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then speedDrag = true end end)
speedKnob.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then speedDrag = false end end)
UserInputService.InputChanged:Connect(function(i)
    if speedDrag and i.UserInputType == Enum.UserInputType.MouseMovement then
        local rel = math.clamp(i.Position.X - speedTrack.AbsolutePosition.X, 0, 300)
        speedMultiplier = 1.0 + (rel / 300) * 99
        speedMultiplier = math.floor(speedMultiplier * 10) / 10
        speedLabel.Text = "Speed: " .. speedMultiplier .. "x"
        speedKnob.Position = UDim2.new(0, rel - 8, 0, -4)
    end
end)

-- Jump Slider
local jumpLabel = Instance.new("TextLabel")
jumpLabel.Parent = miscSection
jumpLabel.BackgroundTransparency = 1
jumpLabel.Size = UDim2.new(0, 120, 0, 25)
jumpLabel.Position = UDim2.new(0, 20, 0, 140)
jumpLabel.Text = "Jump: 1.0x"
jumpLabel.TextColor3 = Color3.fromRGB(0, 255, 255)
jumpLabel.TextScaled = true
jumpLabel.Font = Enum.Font.Gotham
jumpLabel.ZIndex = 12

local jumpTrack = Instance.new("Frame")
jumpTrack.Parent = miscSection
jumpTrack.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
jumpTrack.Size = UDim2.new(0, 300, 0, 8)
jumpTrack.Position = UDim2.new(0, 150, 0, 148)
jumpTrack.ZIndex = 12

local jumpKnob = Instance.new("Frame")
jumpKnob.Parent = jumpTrack
jumpKnob.BackgroundColor3 = Color3.fromRGB(0, 255, 255)
jumpKnob.Size = UDim2.new(0, 16, 0, 16)
jumpKnob.Position = UDim2.new(0, 0, 0, -4)
jumpKnob.ZIndex = 13

local jumpDrag = false
jumpKnob.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then jumpDrag = true end end)
jumpKnob.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then jumpDrag = false end end)
UserInputService.InputChanged:Connect(function(i)
    if jumpDrag and i.UserInputType == Enum.UserInputType.MouseMovement then
        local rel = math.clamp(i.Position.X - jumpTrack.AbsolutePosition.X, 0, 300)
        jumpMultiplier = 1.0 + (rel / 300) * 49
        jumpMultiplier = math.floor(jumpMultiplier * 10) / 10
        jumpLabel.Text = "Jump: " .. jumpMultiplier .. "x"
        jumpKnob.Position = UDim2.new(0, rel - 8, 0, -4)
    end
end)

-- Extra toggles
local resetToggle = Instance.new("TextButton")
resetToggle.Parent = miscSection
resetToggle.BackgroundColor3 = Color3.fromRGB(0, 255, 100)
resetToggle.Size = UDim2.new(0, 220, 0, 35)
resetToggle.Position = UDim2.new(0, 20, 0, 190)
resetToggle.Text = "Reset on Death: ON"
resetToggle.TextColor3 = Color3.fromRGB(15, 15, 15)
resetToggle.Font = Enum.Font.GothamBold
resetToggle.TextScaled = true
resetToggle.ZIndex = 12
resetToggle.MouseButton1Click:Connect(function()
    resetOnDeath = not resetOnDeath
    resetToggle.Text = "Reset on Death: " .. (resetOnDeath and "ON" or "OFF")
    resetToggle.BackgroundColor3 = resetOnDeath and Color3.fromRGB(0, 255, 100) or Color3.fromRGB(255, 80, 80)
end)

local hiddenToggle = Instance.new("TextButton")
hiddenToggle.Parent = miscSection
hiddenToggle.BackgroundColor3 = Color3.fromRGB(255, 80, 80)
hiddenToggle.Size = UDim2.new(0, 220, 0, 35)
hiddenToggle.Position = UDim2.new(0, 260, 0, 190)
hiddenToggle.Text = "Hidden Properties: OFF"
hiddenToggle.TextColor3 = Color3.fromRGB(15, 15, 15)
hiddenToggle.Font = Enum.Font.GothamBold
hiddenToggle.TextScaled = true
hiddenToggle.ZIndex = 12
hiddenToggle.MouseButton1Click:Connect(function()
    useHiddenProperties = not useHiddenProperties
    hiddenToggle.Text = "Hidden Properties: " .. (useHiddenProperties and "ON" or "OFF")
    hiddenToggle.BackgroundColor3 = useHiddenProperties and Color3.fromRGB(0, 255, 100) or Color3.fromRGB(255, 80, 80)
end)

-- Status Label (live)
local statusLabel = Instance.new("TextLabel")
statusLabel.Parent = mainFrame
statusLabel.BackgroundTransparency = 1
statusLabel.Size = UDim2.new(1, -20, 0, 25)
statusLabel.Position = UDim2.new(0, 10, 1, -30)
statusLabel.Text = "Aimbot: OFF | Silent: NO | Targets: 0 | Speed: 1.0x"
statusLabel.TextColor3 = Color3.fromRGB(0, 255, 255)
statusLabel.TextScaled = true
statusLabel.Font = Enum.Font.Gotham
statusLabel.ZIndex = 15

-- ================================================
-- AIMBOT LOGIC (RenderStepped)
-- ================================================
local function isValidPart(character, partName)
    if not character then return false end
    return character:FindFirstChild(partName) ~= nil
end

local function getClosestTarget()
    local closest = nil
    local closestDist = math.huge
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    numTargetsInFov = 0

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.Health > 0 then
            local char = player.Character
            local part = char:FindFirstChild(selectedPart)
            if not part and isValidPart(char, "HumanoidRootPart") then part = char.HumanoidRootPart end -- fallback
            if part and isValidPart(char, selectedPart) then
                local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen then
                    local dist2D = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                    local valid = dist2D < fovValue

                    -- Team Check
                    if teamCheckEnabled and player.Team == LocalPlayer.Team then valid = false end

                    -- Visible Check (raycast)
                    if valid and visibleCheckEnabled then
                        local rayOrigin = Camera.CFrame.Position
                        local rayDir = (part.Position - rayOrigin).Unit * (part.Position - rayOrigin).Magnitude
                        local raycastParams = RaycastParams.new()
                        raycastParams.FilterDescendantsInstances = {LocalPlayer.Character}
                        raycastParams.FilterType = Enum.RaycastFilterType.Exclude
                        local result = Workspace:Raycast(rayOrigin, rayDir, raycastParams)
                        if result and result.Instance:IsDescendantOf(char) == false then
                            valid = false
                        end
                    end

                    if valid then
                        numTargetsInFov = numTargetsInFov + 1
                        if dist2D < closestDist then
                            closestDist = dist2D
                            closest = part
                        end
                    end
                end
            end
        end
    end
    return closest
end

local aimbotConnection
aimbotConnection = RunService.RenderStepped:Connect(function()
    if not aimbotEnabled then
        currentTargetPart = nil
        return
    end

    currentTargetPart = getClosestTarget()

    if currentTargetPart then
        local targetScreen, onScreen = Camera:WorldToViewportPoint(currentTargetPart.Position)
        if onScreen then
            local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
            local delta = (Vector2.new(targetScreen.X, targetScreen.Y) - center)

            if not silentEnabled then
                -- Smooth mouse movement (0 = instant, 1 = very smooth)
                local moveFactor = 1 - smoothnessValue
                mousemoverel(delta.X * moveFactor, delta.Y * moveFactor)
            end
        end
    end

    -- Update FOV circle position every frame
    if fovCircle.Visible then
        fovCircle.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    end

    -- Live status update (throttled)
    if tick() - lastStatusUpdate > 0.5 then
        local speedStr = string.format("%.1fx", speedMultiplier)
        statusLabel.Text = string.format("Aimbot: %s | Silent: %s | Targets: %d | Speed: %s", 
            aimbotEnabled and "ON" or "OFF",
            silentEnabled and "YES" or "NO",
            numTargetsInFov,
            speedStr)
        lastStatusUpdate = tick()
    end
end)
table.insert(connections, aimbotConnection)

-- ================================================
-- SILENT AIMBOT HOOK (universal FireServer hook)
-- ================================================
local function setupSilentHook()
    if oldNamecall then return end
    oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        local method = getnamecallmethod()
        local args = {...}

        if method == "FireServer" and silentEnabled and aimbotEnabled and currentTargetPart then
            local nameLower = self.Name:lower()
            if nameLower:find("shoot") or nameLower:find("hit") or nameLower:find("fire") or nameLower:find("bullet") or nameLower:find("damage") or nameLower:find("update") then
                local newArgs = {}
                for i, v in ipairs(args) do
                    if typeof(v) == "Vector3" then
                        local offset = predictionEnabled and (currentTargetPart.Velocity * 0.1) or Vector3.new(0, 0, 0)
                        newArgs[i] = currentTargetPart.Position + offset
                    else
                        newArgs[i] = v
                    end
                end
                return oldNamecall(self, unpack(newArgs))
            end
        end

        return oldNamecall(self, ...)
    end))
end

-- Enable silent hook when silent is toggled on (with pcall safety)
local silentHookConn = silentToggle.MouseButton1Click:Connect(function()
    if silentEnabled then
        pcall(setupSilentHook)
    end
end)
table.insert(connections, silentHookConn)

-- ================================================
-- ESP LOGIC (RenderStepped)
-- ================================================
local function createEspForPlayer(player)
    if espObjects[player] then return end
    local objects = {}

    -- Box (Quad)
    objects.box = Drawing.new("Quad")
    objects.box.Thickness = boxThickness
    objects.box.Color = boxColor
    objects.box.Transparency = 1
    objects.box.Filled = false
    objects.box.Visible = false
    table.insert(drawings, objects.box)

    -- Name
    objects.nameText = Drawing.new("Text")
    objects.nameText.Size = 16
    objects.nameText.Color = nameColor
    objects.nameText.Outline = true
    objects.nameText.Center = true
    objects.nameText.Visible = false
    table.insert(drawings, objects.nameText)

    -- Health Bar BG
    objects.healthBg = Drawing.new("Line")
    objects.healthBg.Thickness = 4
    objects.healthBg.Color = Color3.fromRGB(30, 30, 30)
    objects.healthBg.Transparency = 1
    objects.healthBg.Visible = false
    table.insert(drawings, objects.healthBg)

    -- Health Bar FG
    objects.healthFg = Drawing.new("Line")
    objects.healthFg.Thickness = 4
    objects.healthFg.Transparency = 1
    objects.healthFg.Visible = false
    table.insert(drawings, objects.healthFg)

    -- Distance
    objects.distanceText = Drawing.new("Text")
    objects.distanceText.Size = 14
    objects.distanceText.Color = Color3.fromRGB(255, 255, 255)
    objects.distanceText.Outline = true
    objects.distanceText.Center = true
    objects.distanceText.Visible = false
    table.insert(drawings, objects.distanceText)

    espObjects[player] = objects
end

local function removeEspForPlayer(player)
    local objs = espObjects[player]
    if objs then
        for _, d in pairs(objs) do
            if d and d.Remove then d:Remove() end
        end
        espObjects[player] = nil
    end
end

local function updateEsp()
    if not espEnabled then
        for _, objs in pairs(espObjects) do
            for _, d in pairs(objs) do d.Visible = false end
        end
        return
    end

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.Health > 0 then
            local char = player.Character
            local root = char:FindFirstChild("HumanoidRootPart")
            local head = char:FindFirstChild("Head")
            if not root or not head then continue end

            createEspForPlayer(player)
            local objs = espObjects[player]

            -- Get 2D box points (simple but accurate approximation)
            local rootPos = Camera:WorldToViewportPoint(root.Position - Vector3.new(0, 2.5, 0))
            local headPos = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
            if rootPos.Z < 0 or headPos.Z < 0 then
                objs.box.Visible = false
                objs.nameText.Visible = false
                objs.healthBg.Visible = false
                objs.healthFg.Visible = false
                objs.distanceText.Visible = false
                continue
            end

            local height = (headPos.Y - rootPos.Y) * 1.1
            local width = height * 0.6
            local topLeft = Vector2.new(headPos.X - width / 2, headPos.Y)
            local topRight = Vector2.new(headPos.X + width / 2, headPos.Y)
            local botLeft = Vector2.new(rootPos.X - width / 2, rootPos.Y)
            local botRight = Vector2.new(rootPos.X + width / 2, rootPos.Y)

            -- Box
            if boxEnabled then
                local color = teamColorMode and player.TeamColor.Color or boxColor
                objs.box.PointA = topLeft
                objs.box.PointB = topRight
                objs.box.PointC = botRight
                objs.box.PointD = botLeft
                objs.box.Thickness = boxThickness
                objs.box.Color = color
                objs.box.Visible = true
            else
                objs.box.Visible = false
            end

            -- Name
            if nameEnabled then
                local color = teamColorMode and player.TeamColor.Color or nameColor
                objs.nameText.Text = player.Name
                objs.nameText.Position = Vector2.new(headPos.X, headPos.Y - 20)
                objs.nameText.Color = color
                objs.nameText.Visible = true
            else
                objs.nameText.Visible = false
            end

            -- Health
            if healthEnabled then
                local hum = char.Humanoid
                local healthPct = hum.Health / hum.MaxHealth
                local barHeight = height
                local barX = topLeft.X - 8
                local topY = topLeft.Y
                local botY = botLeft.Y

                objs.healthBg.From = Vector2.new(barX, topY)
                objs.healthBg.To = Vector2.new(barX, botY)
                objs.healthBg.Visible = true

                objs.healthFg.From = Vector2.new(barX, botY - barHeight * healthPct)
                objs.healthFg.To = Vector2.new(barX, botY)
                objs.healthFg.Color = Color3.fromRGB(255 - (255 * healthPct), 255 * healthPct, 0)
                objs.healthFg.Visible = true
            else
                objs.healthBg.Visible = false
                objs.healthFg.Visible = false
            end

            -- Distance
            if distanceEnabled then
                local dist = (root.Position - Camera.CFrame.Position).Magnitude
                objs.distanceText.Text = string.format("%.0f studs", dist)
                objs.distanceText.Position = Vector2.new(botLeft.X + width / 2, botLeft.Y + 8)
                objs.distanceText.Visible = true
            else
                objs.distanceText.Visible = false
            end

            -- Visible Only filter for ESP
            if visibleOnlyEsp then
                local rayParams = RaycastParams.new()
                rayParams.FilterDescendantsInstances = {LocalPlayer.Character}
                rayParams.FilterType = Enum.RaycastFilterType.Exclude
                local res = Workspace:Raycast(Camera.CFrame.Position, (root.Position - Camera.CFrame.Position).Unit * 1000, rayParams)
                local isVisible = res and res.Instance:IsDescendantOf(char)
                if not isVisible then
                    for _, d in pairs(objs) do d.Visible = false end
                end
            end
        else
            removeEspForPlayer(player)
        end
    end
end

local espConnection = RunService.RenderStepped:Connect(updateEsp)
table.insert(connections, espConnection)

-- Player join/leave for ESP
local playerAddedConn = Players.PlayerAdded:Connect(function(plr)
    if espEnabled then
        plr.CharacterAdded:Connect(function() task.wait(0.5) createEspForPlayer(plr) end)
    end
end)
table.insert(connections, playerAddedConn)

local playerRemovingConn = Players.PlayerRemoving:Connect(function(plr)
    removeEspForPlayer(plr)
end)
table.insert(connections, playerRemovingConn)

-- ================================================
-- SPEED HACK LOGIC (Heartbeat)
-- ================================================
local speedConnection
local function applySpeed()
    if not LocalPlayer.Character or not LocalPlayer.Character:FindFirstChild("Humanoid") then return end
    local hum = LocalPlayer.Character.Humanoid
    local ws = originalWalkSpeed * speedMultiplier
    local jp = originalJumpPower * jumpMultiplier

    if useHiddenProperties then
        pcall(function() sethiddenproperty(hum, "WalkSpeed", ws) end)
        pcall(function() sethiddenproperty(hum, "JumpPower", jp) end)
    else
        hum.WalkSpeed = ws
        hum.JumpPower = jp
    end
end

speedConnection = RunService.Heartbeat:Connect(function()
    if speedHackEnabled and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
        applySpeed()
    end
end)
table.insert(connections, speedConnection)

-- Reset on death
local charAddedConn = LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(0.5)
    if speedHackEnabled and resetOnDeath then
        originalWalkSpeed = 16
        originalJumpPower = 50
        applySpeed()
    end
end)
table.insert(connections, charAddedConn)

-- ================================================
-- BIND SYSTEM (F key + custom)
-- ================================================
local bindConnection = UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if bindListening then
        currentBind = input.KeyCode
        bindLabel.Text = "Toggle Bind: " .. currentBind.Name
        bindListening = false
        changeBindBtn.Text = "Change Bind"
        changeBindBtn.BackgroundColor3 = Color3.fromRGB(0, 180, 255)
        return
    end

    if input.KeyCode == currentBind then
        aimbotEnabled = not aimbotEnabled
        if aimMasterToggle then
            aimMasterToggle.Text = "AIMBOT: " .. (aimbotEnabled and "ON" or "OFF")
            aimMasterToggle.TextColor3 = aimbotEnabled and Color3.fromRGB(0, 255, 100) or Color3.fromRGB(255, 80, 80)
        end
    end

    if input.KeyCode == Enum.KeyCode.Insert then
        guiVisible = not guiVisible
        mainFrame.Visible = guiVisible
    end
end)
table.insert(connections, bindConnection)

-- ================================================
-- DESTROY SCRIPT (full cleanup)
-- ================================================
destroyBtn.MouseButton1Click:Connect(function()
    -- Disconnect everything
    for _, conn in ipairs(connections) do
        if conn and conn.Disconnect then pcall(conn.Disconnect, conn) end
    end

    -- Remove all drawings
    for _, d in ipairs(drawings) do
        if d and d.Remove then pcall(d.Remove, d) end
    end

    -- Remove ESP
    for _, objs in pairs(espObjects) do
        for _, d in pairs(objs) do
            if d and d.Remove then pcall(d.Remove, d) end
        end
    end

    -- Unhook namecall if exists
    if oldNamecall then
        pcall(function() hookmetamethod(game, "__namecall", oldNamecall) end)
    end

    -- Reset speed if enabled
    if speedHackEnabled and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
        local hum = LocalPlayer.Character.Humanoid
        hum.WalkSpeed = originalWalkSpeed
        hum.JumpPower = originalJumpPower
    end

    -- Destroy GUI
    if screenGui then screenGui:Destroy() end

    getgenv().HackerScriptLoaded = nil
end)

-- ================================================
-- FINAL INITIALIZATION
-- ================================================
createNotification()
setupSilentHook() -- pre-hook silently (safe)
mainFrame.Visible = true

-- Status updater runs in main loop already
print("Universal Hacker v2.0 Loaded Successfully!")