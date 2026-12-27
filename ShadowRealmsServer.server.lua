-- Shadow Realms server systems. All rewards, damage, and progression are server-owned.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("ShadowRealms"):WaitForChild("Config"))
local Store = DataStoreService:GetDataStore(Config.DataStoreName)

local remotes = ReplicatedStorage:FindFirstChild("ShadowRealmsRemotes") or Instance.new("Folder")
remotes.Name = "ShadowRealmsRemotes"
remotes.Parent = ReplicatedStorage

local function remote(name)
    local item = remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
    item.Name = name
    item.Parent = remotes
    return item
end

local ActionRemote = remote("Action")
local StateRemote = remote("State")

local states, enemies, saveClock = {}, {}, {}
local function neededXP(level) return 100 + (level - 1) * 65 end
local function maxHP(level) return Config.Player.BaseMaxHealth + (level - 1) * Config.Player.HealthPerLevel end
local function maxSP(level) return Config.Player.BaseMaxStamina + (level - 1) * Config.Player.StaminaPerLevel end

local function publish(player)
    local s = states[player]
    if not s then return end
    StateRemote:FireClient(player, {
        level = s.level, xp = s.xp, xpNeeded = neededXP(s.level),
        stamina = s.stamina, maxStamina = maxSP(s.level),
        health = s.humanoid and s.humanoid.Health or 0,
        maxHealth = s.humanoid and s.humanoid.MaxHealth or maxHP(s.level),
        checkpoint = s.checkpoint,
    })
end

local function levelStats(player, refill)
    local s = states[player]
    if not s or not s.humanoid then return end
    s.humanoid.MaxHealth = maxHP(s.level)
    if refill then s.humanoid.Health = s.humanoid.MaxHealth end
    s.stamina = math.min(s.stamina, maxSP(s.level))
end

local function giveXP(player, amount)
    local s = states[player]
    if not s then return end
    s.xp += amount
    while s.xp >= neededXP(s.level) do
        s.xp -= neededXP(s.level)
        s.level += 1
        levelStats(player, true)
    end
    publish(player)
end

local function save(player)
    local s = states[player]
    if not s then return end
    local data = {version = 2, level = s.level, xp = s.xp, checkpoint = s.checkpoint}
    local ok, err = pcall(function()
        Store:UpdateAsync("p_" .. player.UserId, function()
            return data
        end)
    end)
    if not ok then warn("[ShadowRealms] Save error:", player.UserId, err) end
end

local function load(player)
    local ok, data = pcall(function() return Store:GetAsync("p_" .. player.UserId) end)
    if not ok then warn("[ShadowRealms] Load error:", player.UserId, data) end
    if ok and type(data) == "table" and data.version == 2 then return data end
    return {}
end

local function makePart(parent, name, size, pos, color, material)
    local p = Instance.new("Part")
    p.Name, p.Size, p.Position = name, size, pos
    p.Anchored = true
    p.Color = color
    p.Material = material or Enum.Material.Slate
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = parent
    return p
end

local function buildTestWorld()
    if Workspace:FindFirstChild("ShadowRealmsWorld") then return end
    local world = Instance.new("Folder")
    world.Name = "ShadowRealmsWorld"
    world.Parent = Workspace

    makePart(world, "AshenGround", Vector3.new(180, 2, 180), Vector3.new(0, -1, 0),
        Color3.fromRGB(43, 42, 48), Enum.Material.Basalt)

    local checkpoints = Instance.new("Folder")
    checkpoints.Name = "Checkpoints"
    checkpoints.Parent = world
    local cp = makePart(checkpoints, "Checkpoint_1", Vector3.new(8, 1, 8),
        Vector3.new(0, 0.5, 0), Color3.fromRGB(255, 170, 65), Enum.Material.Neon)
    cp:SetAttribute("CheckpointId", "Checkpoint_1")

    local spawns = Instance.new("Folder")
    spawns.Name = "EnemySpawns"
    spawns.Parent = world
    for name, pos in pairs({
        EnemySpawn = Vector3.new(22, 0.5, -12),
        BossSpawn = Vector3.new(-42, 0.5, -42),
    }) do
        local marker = makePart(spawns, name, Vector3.new(2, 1, 2), pos,
            Color3.fromRGB(120, 35, 35), Enum.Material.Neon)
        marker.Transparency, marker.CanCollide = 1, false
    end
end

local function checkpointPart(name)
    local world = Workspace:FindFirstChild("ShadowRealmsWorld")
    local folder = world and world:FindFirstChild("Checkpoints")
    local part = folder and folder:FindFirstChild(name, true)
    return part and part:IsA("BasePart") and part or nil
end

local function placeAtCheckpoint(player, character)
    local s = states[player]
    local cp = s and checkpointPart(s.checkpoint)
    if cp then character:PivotTo(cp.CFrame + Vector3.new(0, 4, 0)) end
end

local function createEnemy(position, boss)
    local settings = boss and Config.Enemies.AshenWarden or Config.Enemies.Hollow
    local model = Instance.new("Model")
    model.Name = settings.Name

    -- Simple welded humanoid rig for the prototype. Replace with an authored rig later.
    local root = Instance.new("Part")
    root.Name = "HumanoidRootPart"
    root.Size = settings.Size
    root.Position = position + Vector3.new(0, settings.Size.Y / 2 + 0.5, 0)
    root.Color = boss and Color3.fromRGB(75, 35, 35) or Color3.fromRGB(65, 65, 75)
    root.Material = Enum.Material.Slate
    root.Anchored = false
    root.CanCollide = true
    root.Parent = model

    local head = Instance.new("Part")
    head.Name = "Head"
    head.Shape = Enum.PartType.Ball
    head.Size = boss and Vector3.new(2.5, 2.5, 2.5) or Vector3.new(1.5, 1.5, 1.5)
    head.Position = root.Position + Vector3.new(0, settings.Size.Y / 2 + 0.8, 0)
    head.Color = Color3.fromRGB(150, 65, 55)
    head.Material = Enum.Material.Slate
    head.Anchored = false
    head.CanCollide = false
    head.Parent = model

    local weld = Instance.new("WeldConstraint")
    weld.Part0, weld.Part1, weld.Parent = root, head, root

    local humanoid = Instance.new("Humanoid")
    humanoid.MaxHealth, humanoid.Health = settings.MaxHealth, settings.MaxHealth
    humanoid.WalkSpeed = settings.WalkSpeed
    humanoid.DisplayName = settings.Name
    humanoid.Parent = model

    model.PrimaryPart = root
    model:SetAttribute("IsShadowRealmsEnemy", true)
    model:SetAttribute("IsBoss", boss == true)
    model.Parent = Workspace
    model:PivotTo(CFrame.new(position))
    return model, settings
end

local function tagAttacker(humanoid, player)
    local old = humanoid:FindFirstChild("creator")
    if old then old:Destroy() end
    local tag = Instance.new("ObjectValue")
    tag.Name, tag.Value, tag.Parent = "creator", player, humanoid
    Debris:AddItem(tag, 3)
end

local function spawnEnemy(marker, boss)
    local model, settings = createEnemy(marker.Position, boss)
    local humanoid, root = model:FindFirstChildOfClass("Humanoid"), model.PrimaryPart
    local record = {alive = true, settings = settings, boss = boss}
    enemies[model] = record

    humanoid.Died:Connect(function()
        if not record.alive then return end
        record.alive = false
        local tag = humanoid:FindFirstChild("creator")
        if tag and tag.Value and tag.Value:IsA("Player") then giveXP(tag.Value, settings.XPReward) end
        task.delay(3, function()
            if model.Parent then model:Destroy() end
            task.delay(settings.RespawnSeconds, function()
                if marker.Parent then spawnEnemy(marker, boss) end
            end)
        end)
    end)

    task.spawn(function()
        local lastHit = 0
        while model.Parent and humanoid.Health > 0 do
            local target, targetRoot, distance
            for _, player in ipairs(Players:GetPlayers()) do
                local char = player.Character
                local h = char and char:FindFirstChildOfClass("Humanoid")
                local r = char and char:FindFirstChild("HumanoidRootPart")
                if h and r and h.Health > 0 then
                    local d = (r.Position - root.Position).Magnitude
                    if d <= settings.DetectionRange and (not distance or d < distance) then
                        target, targetRoot, distance = player, r, d
                    end
                end
            end
            if target and targetRoot then
                if distance > settings.AttackRange then
                    humanoid:MoveTo(targetRoot.Position)
                elseif os.clock() - lastHit >= settings.AttackCooldown then
                    lastHit = os.clock()
                    local s = states[target]
                    if s and os.clock() >= (s.invulnerableUntil or 0) then
                        local targetHumanoid = target.Character and target.Character:FindFirstChildOfClass("Humanoid")
                        if targetHumanoid then targetHumanoid:TakeDamage(settings.Damage) end
                    end
                end
            end
            task.wait(0.25)
        end
    end)
end

local function attack(player)
    local s, char = states[player], player.Character
    if not s or not char or not s.humanoid or s.humanoid.Health <= 0 then return end
    local now = os.clock()
    if now - s.lastAttack < Config.Combat.AttackCooldown or s.stamina < Config.Combat.AttackStaminaCost then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end

    s.lastAttack, s.lastStaminaUse = now, now
    s.stamina -= Config.Combat.AttackStaminaCost
    local minDot = math.cos(math.rad(Config.Combat.AttackAngleDegrees / 2))
    for model, record in pairs(enemies) do
        local h, enemyRoot = model:FindFirstChildOfClass("Humanoid"), model.PrimaryPart
        if record.alive and h and h.Health > 0 and enemyRoot then
            local offset = enemyRoot.Position - root.Position
            if offset.Magnitude <= Config.Combat.AttackRange and offset.Magnitude > 0
                and root.CFrame.LookVector:Dot(offset.Unit) >= minDot then
                tagAttacker(h, player)
                h:TakeDamage(Config.Combat.AttackDamage)
            end
        end
    end
    publish(player)
end

local function dodge(player)
    local s = states[player]
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not s or not root or not s.humanoid or s.humanoid.Health <= 0 then return end
    local now = os.clock()
    if now - s.lastDodge < Config.Combat.DodgeCooldown or s.stamina < Config.Combat.DodgeStaminaCost then return end

    s.lastDodge, s.lastStaminaUse = now, now
    s.stamina -= Config.Combat.DodgeStaminaCost
    s.invulnerableUntil = now + Config.Combat.DodgeDuration
    local direction = s.humanoid.MoveDirection
    if direction.Magnitude < 0.1 then direction = root.CFrame.LookVector end
    direction = Vector3.new(direction.X, 0, direction.Z)
    if direction.Magnitude > 0 then
        direction = direction.Unit
        root.AssemblyLinearVelocity = Vector3.new(direction.X * Config.Combat.DodgeSpeed,
            root.AssemblyLinearVelocity.Y, direction.Z * Config.Combat.DodgeSpeed)
    end
    publish(player)
end

local function rest(player)
    local s = states[player]
    local cp = s and checkpointPart(s.checkpoint)
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not s or not cp or not root or (root.Position - cp.Position).Magnitude > 14 then return end
    if s.humanoid then s.humanoid.Health = s.humanoid.MaxHealth end
    s.stamina = maxSP(s.level)
    publish(player)
    task.spawn(save, player)
end

ActionRemote.OnServerEvent:Connect(function(player, action)
    if action == "Attack" then attack(player)
    elseif action == "Dodge" then dodge(player)
    elseif action == "Rest" then rest(player) end
end)

local function connectCheckpoints()
    local world = Workspace:FindFirstChild("ShadowRealmsWorld")
    local folder = world and world:FindFirstChild("Checkpoints")
    if not folder then return end
    for _, part in ipairs(folder:GetDescendants()) do
        if part:IsA("BasePart") then
            part.Touched:Connect(function(hit)
                local char = hit:FindFirstAncestorOfClass("Model")
                local player = char and Players:GetPlayerFromCharacter(char)
                local s = player and states[player]
                if s and s.checkpoint ~= part.Name then
                    s.checkpoint = part.Name
                    publish(player)
                    task.spawn(save, player)
                end
            end)
        end
    end
end

local function setupPlayer(player)
    local data = load(player)
    states[player] = {
        level = math.max(1, tonumber(data.level) or 1),
        xp = math.max(0, tonumber(data.xp) or 0),
        checkpoint = type(data.checkpoint) == "string" and data.checkpoint or "Checkpoint_1",
        stamina = Config.Player.BaseMaxStamina,
        lastAttack = 0, lastDodge = 0, lastStaminaUse = 0, invulnerableUntil = 0,
    }
    player.CharacterAdded:Connect(function(character)
        local s = states[player]
        local humanoid = character:WaitForChild("Humanoid")
        s.humanoid = humanoid
        levelStats(player, true)
        task.wait(0.2)
        placeAtCheckpoint(player, character)
        publish(player)
    end)
    if player.Character then
        task.spawn(function()
            local h = player.Character:WaitForChild("Humanoid")
            states[player].humanoid = h
            levelStats(player, true)
            placeAtCheckpoint(player, player.Character)
            publish(player)
        end)
    end
end

buildTestWorld()
connectCheckpoints()

local world = Workspace:FindFirstChild("ShadowRealmsWorld")
local spawnFolder = world and world:FindFirstChild("EnemySpawns")
if spawnFolder then
    for _, marker in ipairs(spawnFolder:GetChildren()) do
        if marker:IsA("BasePart") then spawnEnemy(marker, marker.Name == "BossSpawn") end
    end
end

Players.PlayerAdded:Connect(setupPlayer)
Players.PlayerRemoving:Connect(function(player)
    save(player)
    states[player], saveClock[player] = nil, nil
end)
for _, player in ipairs(Players:GetPlayers()) do task.spawn(setupPlayer, player) end

RunService.Heartbeat:Connect(function(dt)
    for player, s in pairs(states) do
        if s.humanoid and s.humanoid.Health > 0
            and os.clock() - s.lastStaminaUse >= Config.Player.StaminaRegenDelay then
            s.stamina = math.min(maxSP(s.level), s.stamina + Config.Player.StaminaRegenPerSecond * dt)
        end
        if os.clock() - (saveClock[player] or 0) >= 90 then
            saveClock[player] = os.clock()
            task.spawn(save, player)
        end
    end
end)

game:BindToClose(function()
    for _, player in ipairs(Players:GetPlayers()) do save(player) end
end)
