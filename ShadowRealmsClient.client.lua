-- Shadow Realms client HUD and input. Server validates every requested action.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("ShadowRealmsRemotes")
local ActionRemote = remotes:WaitForChild("Action")
local StateRemote = remotes:WaitForChild("State")

local gui = Instance.new("ScreenGui")
gui.Name = "ShadowRealmsHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function makeLabel(name, size, position, text, textSize)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.Size = size
    label.Position = position
    label.BackgroundColor3 = Color3.fromRGB(22, 20, 25)
    label.BackgroundTransparency = 0.15
    label.BorderSizePixel = 0
    label.TextColor3 = Color3.fromRGB(245, 235, 220)
    label.Font = Enum.Font.GothamBold
    label.TextSize = textSize or 16
    label.Text = text
    label.Parent = gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = label
    return label
end

local function makeBar(name, position, color)
    local back = makeLabel(name .. "Back", UDim2.fromOffset(250, 18), position, "", 12)
    back.BackgroundColor3 = Color3.fromRGB(45, 40, 45)
    local fill = Instance.new("Frame")
    fill.Name = "Fill"
    fill.Size = UDim2.fromScale(1, 1)
    fill.BackgroundColor3 = color
    fill.BorderSizePixel = 0
    fill.Parent = back
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = fill
    local text = Instance.new("TextLabel")
    text.BackgroundTransparency = 1
    text.Size = UDim2.fromScale(1, 1)
    text.Font = Enum.Font.GothamBold
    text.TextSize = 12
    text.TextColor3 = Color3.new(1, 1, 1)
    text.Text = name
    text.Parent = back
    return fill, text
end

local title = makeLabel("Title", UDim2.fromOffset(250, 34), UDim2.fromOffset(18, 18),
    "SHADOW REALMS", 18)
title.TextColor3 = Color3.fromRGB(255, 190, 110)

local levelLabel = makeLabel("Level", UDim2.fromOffset(250, 26), UDim2.fromOffset(18, 58),
    "Level 1  •  0 / 100 XP", 14)
local healthFill, healthText = makeBar("Health", UDim2.fromOffset(18, 92), Color3.fromRGB(160, 45, 48))
local staminaFill, staminaText = makeBar("Stamina", UDim2.fromOffset(18, 116), Color3.fromRGB(190, 155, 65))

local hint = makeLabel("Hint", UDim2.fromOffset(310, 30), UDim2.new(0.5, -155, 1, -48),
    "LMB: Attack    Q: Dodge    R: Rest", 13)
hint.BackgroundTransparency = 0.25

local buttonHolder = Instance.new("Frame")
buttonHolder.Name = "MobileControls"
buttonHolder.Size = UDim2.fromOffset(190, 112)
buttonHolder.Position = UDim2.new(1, -205, 1, -135)
buttonHolder.BackgroundTransparency = 1
buttonHolder.Parent = gui

local function mobileButton(text, position, action)
    local button = Instance.new("TextButton")
    button.Size = UDim2.fromOffset(88, 48)
    button.Position = position
    button.BackgroundColor3 = Color3.fromRGB(55, 45, 45)
    button.TextColor3 = Color3.fromRGB(255, 240, 220)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 14
    button.Text = text
    button.Parent = buttonHolder
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = button
    button.Activated:Connect(function()
        ActionRemote:FireServer(action)
    end)
end

mobileButton("ATTACK", UDim2.fromOffset(0, 0), "Attack")
mobileButton("DODGE", UDim2.fromOffset(96, 0), "Dodge")
mobileButton("REST", UDim2.fromOffset(48, 56), "Rest")

if not UserInputService.TouchEnabled then
    buttonHolder.Visible = false
end

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        ActionRemote:FireServer("Attack")
    elseif input.KeyCode == Enum.KeyCode.Q then
        ActionRemote:FireServer("Dodge")
    elseif input.KeyCode == Enum.KeyCode.R then
        ActionRemote:FireServer("Rest")
    end
end)

StateRemote.OnClientEvent:Connect(function(state)
    if type(state) ~= "table" then return end
    levelLabel.Text = string.format("Level %d  •  %d / %d XP",
        state.level or 1, state.xp or 0, state.xpNeeded or 100)

    local healthRatio = math.clamp((state.health or 0) / math.max(state.maxHealth or 1, 1), 0, 1)
    local staminaRatio = math.clamp((state.stamina or 0) / math.max(state.maxStamina or 1, 1), 0, 1)
    healthFill.Size = UDim2.fromScale(healthRatio, 1)
    staminaFill.Size = UDim2.fromScale(staminaRatio, 1)
    healthText.Text = string.format("HEALTH  %d / %d", math.floor(state.health or 0), state.maxHealth or 0)
    staminaText.Text = string.format("STAMINA  %d / %d", math.floor(state.stamina or 0), state.maxStamina or 0)
end)
