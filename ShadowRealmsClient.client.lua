-- Shadow Realms HUD and input. The server validates every action request.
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

local function label(name, size, pos, text, fontSize)
    local item = Instance.new("TextLabel")
    item.Name, item.Size, item.Position = name, size, pos
    item.BackgroundColor3 = Color3.fromRGB(22, 20, 25)
    item.BackgroundTransparency = 0.15
    item.BorderSizePixel = 0
    item.TextColor3 = Color3.fromRGB(245, 235, 220)
    item.Font = Enum.Font.GothamBold
    item.TextSize, item.Text = fontSize or 15, text
    item.Parent = gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = item
    return item
end

local function bar(name, pos, color)
    local back = label(name .. "Bar", UDim2.fromOffset(250, 19), pos, "", 12)
    back.BackgroundColor3 = Color3.fromRGB(45, 40, 45)
    local fill = Instance.new("Frame")
    fill.Name, fill.Size, fill.BackgroundColor3 = "Fill", UDim2.fromScale(1, 1), color
    fill.BorderSizePixel = 0
    fill.Parent = back
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = fill
    local text = Instance.new("TextLabel")
    text.BackgroundTransparency = 1
    text.Size = UDim2.fromScale(1, 1)
    text.Font, text.TextSize = Enum.Font.GothamBold, 12
    text.TextColor3, text.Text = Color3.new(1, 1, 1), name
    text.Parent = back
    return fill, text
end

local title = label("Title", UDim2.fromOffset(250, 34), UDim2.fromOffset(18, 18), "SHADOW REALMS", 18)
title.TextColor3 = Color3.fromRGB(255, 190, 110)
local level = label("Level", UDim2.fromOffset(250, 26), UDim2.fromOffset(18, 58), "Level 1  •  0 / 100 XP", 14)
local hpFill, hpText = bar("HEALTH", UDim2.fromOffset(18, 92), Color3.fromRGB(160, 45, 48))
local spFill, spText = bar("STAMINA", UDim2.fromOffset(18, 116), Color3.fromRGB(190, 155, 65))
label("ControlsHint", UDim2.fromOffset(310, 30), UDim2.new(0.5, -155, 1, -48),
    "LMB: Attack    Q: Dodge    R: Rest", 13)

local mobile = Instance.new("Frame")
mobile.Name, mobile.Size = "MobileControls", UDim2.fromOffset(190, 112)
mobile.Position, mobile.BackgroundTransparency = UDim2.new(1, -205, 1, -135), 1
mobile.Parent = gui

local function addButton(text, pos, action)
    local b = Instance.new("TextButton")
    b.Size, b.Position = UDim2.fromOffset(88, 48), pos
    b.BackgroundColor3, b.TextColor3 = Color3.fromRGB(55, 45, 45), Color3.fromRGB(255, 240, 220)
    b.Font, b.TextSize, b.Text = Enum.Font.GothamBold, 14, text
    b.Parent = mobile
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 10)
    c.Parent = b
    b.Activated:Connect(function() ActionRemote:FireServer(action) end)
end

addButton("ATTACK", UDim2.fromOffset(0, 0), "Attack")
addButton("DODGE", UDim2.fromOffset(96, 0), "Dodge")
addButton("REST", UDim2.fromOffset(48, 56), "Rest")
if not UserInputService.TouchEnabled then mobile.Visible = false end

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

StateRemote.OnClientEvent:Connect(function(s)
    if type(s) ~= "table" then return end
    level.Text = string.format("Level %d  •  %d / %d XP", s.level or 1, s.xp or 0, s.xpNeeded or 100)
    local h = math.clamp((s.health or 0) / math.max(s.maxHealth or 1, 1), 0, 1)
    local stamina = math.clamp((s.stamina or 0) / math.max(s.maxStamina or 1, 1), 0, 1)
    hpFill.Size, spFill.Size = UDim2.fromScale(h, 1), UDim2.fromScale(stamina, 1)
    hpText.Text = string.format("HEALTH  %d / %d", math.floor(s.health or 0), s.maxHealth or 0)
    spText.Text = string.format("STAMINA  %d / %d", math.floor(s.stamina or 0), s.maxStamina or 0)
end)
