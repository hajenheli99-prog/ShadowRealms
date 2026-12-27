-- Shadow Realms: server-authoritative game systems.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("ShadowRealms"):WaitForChild("Config"))
local Store = DataStoreService:GetDataStore(Config.DataStoreName)

local remotes = ReplicatedStorage:FindFirstChild("ShadowRealmsRemotes") or Instance.new("Folder")
remotes.Name = "ShadowRealmsRemotes"
remotes.Parent = ReplicatedStorage

local function getRemote(name)
    local remote = remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
    remote.Name = name
    remote.Parent = remotes
    return remote
end

local ActionRemote = getRemote("Action")
local StateRemote = getRemote("State")

local playerState = {}
local enemyRecords = {}
local lastSave = {}

local function xpNeeded(level)
    return 100 + (level - 1) * 65
end

local function maxHealthFor(level)
    return Config.Player.BaseMaxHealth + (level - 1) * Config.Player.HealthPerLevel
end

local function maxStaminaFor(level)
    return Config.Player.BaseMaxStamina + (level - 1) * Config.Player.StaminaPerLevel
end

local function sendState(player)
    local state = playerState[player]
    if not state then return end
    StateRemote:FireClient(player, {
        level = state.level,
        xp = state.xp,
        xpNeeded = xpNeeded(state.level),
        stamina = state.stamina,
        maxStamina = maxStaminaFor(state.level),
        health = state.humanoid and state.humanoid.Health or 0,
        maxHealth = maxHealthFor(state.level),
        checkpoint = state.checkpoint,
    })
end

local function applyLevelStats(player, refill)
    local state = playerState[player]
    if not state or not state.humanoid then return end
    local humanoid = state.humanoid
    local oldMax = humanoid.MaxHealth
    humanoid.MaxHealth = maxHealthFor(state.level)
    if refill then
        humanoid.Health = humanoid.MaxHealth
    elseif oldMax > 0 then
        humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + (humanoid.MaxHealth - oldMax))
    end
    state.stamina = math.min(state.stamina, maxStaminaFor(state.level))
end

local function awardXP(player, amount)
    local state = playerState[player]
    if not state then return end
    state.xp += amount
    while state.xp >= xpNeeded(state.level) do
        state.xp -= xpNeeded(state.level)
        state.level += 1
        applyLevelStats(player, true)
    end
    sendState(player)
end

local function savePlayer(player)
    local state = playerState[player]
    if not state then return end
    local payload = {
        version = 1,
        level = state.level,
        xp = state.xp,
        checkpoint = state.checkpoint,
    }
    local ok, err = pcall(function()
        Store:SetAsync("player_" .. player.UserId, payload)
    end)
    if not ok then
        warn("[ShadowRealms] Save failed for " .. player.Name .. ": " .. tostring(err))
    end
end

local function loadPlayer(player)
    local data
    local ok, result = pcall(function()
        return Store:GetAsync("player_" .. player.UserId)
    end)
    if ok and type(result) == "table" and result.version == 1 then
        data = result
    elseif not ok then
        warn("[ShadowRealms] Load failed for " .. player.Name .. ": " .. tostring(result))
    end
    return data or {}
end

local function findCheckpoint(name)
    if not name then return nil end
    local folder = Workspace:FindFirstChild("ShadowRealmsWorld")
    local checkpoints = folder and folder:FindFirstChild("Checkpoints")
    return checkpoints and checkpoints:FindFirstChild(name, true)
end

local function moveToCheckpoint(player, character)
    local state = playerState[player]
    if not state then return end
    local checkpoint = findCheckpoint(state.checkpoint)
    if checkpoint and checkpoint:IsA("BasePart") then
        character:PivotTo(checkpoint.CFrame + Vector3.new(0, 4, 0))
    end
end

local function makePart(parent, name, size, position, color, material)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Position = position
    part.Anchored = true
    part.Color = color
    part.Material = material or Enum.Material.Slate
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Parent = parent
    return part
end

local function createTestWorld()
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
    local spawn = makePart(spawns, "EnemySpawn", Vector3.new(2, 1, 2),
        Vector3.new(22, 0.5, -12), Color3.fromRGB(120, 35, 35), Enum.Material.Neon)
    spawn.Transparency = 1
    spawn.CanCollide = false

    local bossSpawn = makePart(spawns, "BossSpawn", Vector3.new(2, 1, 2),
        Vector3.new(-42, 0.5, -42), Color3.fromRGB(120, 35, 35), Enum.Material.Neon)
    bossSpawn.Transparency = 1
    bossSpawn.CanCollide = false
end

local function createEnemyModel(position, boss)
    local settings = boss and Config.Enemies.Boss or Config.Enemies.Basic
    local model = Instance.new("Model")
    model.Name = settings.Name

    local root = Instance.new("Part")
    root.Name = "HumanoidRootPart"
    root.Size = boss and Vector3.new(4, 5, 3) or Vector3.new(2, 3, 2)
    root.Position = position + Vector3.new(0, boss and 3 or 2, 0)
    root.Color = boss and Color3.fromRGB(75, 35, 35) or Color3.fromRGB(65, 65, 75)
    root.Material = Enum.Material.Slate
    root.Anchored = false
    root.CanCollide = true
    root.Parent = model

    local head = Instance.new("Part")
    head.Name = "Head"
    head.Shape = Enum.PartType.Ball
    head.Size = boss and Vector3.new(2.5, 2.5, 2.5) or Vector3.new(1.5, 1.5, 1.5)
    head.Position = root.Position + Vector3.new(0, boss and 3.2 or 2, 0)
    head.Color = Color3.fromRGB(150, 65, 55)
    head.Material = Enum.Material.Slate
    head.Anchored = false
    head.CanCollide = false
    head.Parent = model

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = root
    weld.Part1 = head
    weld.Parent = root

    local humanoid = Instance.new("Humanoid")
    humanoid.MaxHealth = settings.MaxHealth
    humanoid.Health = settings.MaxHealth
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

local function spawnEnemy(spawnPart, boss)
    local model, settings = createEnemyModel(spawnPart.Position, boss)
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    local root = model.PrimaryPart
    local record = {model = model, settings = settings, boss = boss, alive = true}
    enemyRecords[model] = record

    humanoid.Died:Connect(function()
        if not record.alive then return end
        record.alive = false
        local creator = humanoid:FindFirstChild("creator")
        if creator and creator.Value and creator.Value:IsA("Player") then
            awardXP(creator.Value, settings.XPReward)
        end
        task.delay(3, function()
            if model.Parent then model:Destroy() end
            task.delay(settings.RespawnSeconds, function()
                if spawnPart.Parent then spawnEnemy(spawnPart, boss) end
            end)
        end)
    end)

    task.spawn(function()
        local lastAttack = 0
        while model.Parent and humanoid.Health > 0 do
            local nearest, nearestDistance
            for _, player in ipairs(Players:GetPlayers()) do
                local character = player.Character
                local targetHumanoid = character and character:FindFirstChildOfClass("Humanoid")
                local targetRoot = character and character:FindFirstChild("HumanoidRootPart")
                if targetHumanoid and targetRoot and targetHumanoid.Health > 0 then
                    local distance = (targetRoot.Position - root.Position).Magnitude
                    if distance <= settings.DetectionRange and (not nearestDistance or distance < nearestDistance) then
                        nearest, nearestDistance = player, distance
                    end
                end
            end

            if nearest and nearest.Character then
                local targetRoot = nearest.Character:FindFirstChild("HumanoidRootPart")
                local targetHumanoid = nearest.Character:FindFirstChildOfClass("Humanoid")
                if targetRoot and targetHumanoid then
                    if nearestDistance > settings.AttackRange then
                        humanoid:MoveTo(targetRoot.Position)
                    elseif os.clock() - lastAttack >= settings.AttackCooldown then
                        lastAttack = os.clock()
                        local targetState = playerState[nearest]
                        if targetState and os.clock() >= (targetState.invulnerableUntil or 0) then
                            targetHumanoid:TakeDamage(settings.Damage)
                        end
                    end
                end
            end
            task.wait(0.25)
        end
    end)
end

local function tagCreator(humanoid, player)
    local old = humanoid:FindFirstChild("creator")
    if old then old:Destroy() end
    local tag = Instance.new("ObjectValue")
    tag.Name = "creator"
    tag.Value = player
    tag.Parent = humanoid
    game:GetService("Debris"):AddItem(tag, 2)
end

local function performAttack(player)
    local state = playerState[player]
    local character = player.Character
    if not state or not character or not state.humanoid or state.humanoid.Health <= 0 then return end
    local now = os.clock()
    if now - state.lastAttack < Config.Combat.AttackCooldown then return end
    if state.stamina < Config.Combat.AttackStaminaCost then return end

    state.lastAttack = now
    state.stamina -= Config.Combat.AttackStaminaCost
    state.lastStaminaUse = now

    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local halfAngle = math.rad(Config.Combat.AttackAngleDegrees / 2)

    for model, record in pairs(enemyRecords) do
        local humanoid = model:FindFirstChildOfClass("Humanoid")
        local enemyRoot = model.PrimaryPart
        if record.alive and humanoid and humanoid.Health > 0 and enemyRoot then
            local offset = enemyRoot.Position - root.Position
            local distance = offset.Magnitude
            if distance <= Config.Combat.AttackRange and distance > 0 then
                local dot = root.CFrame.LookVector:Dot(offset.Unit)
                if dot >= math.cos(halfAngle) then
                    tagCreator(humanoid, player)
                    humanoid:TakeDamage(Config.Combat.AttackDamage)
                end
            end
        end
    end
    sendState(player)
end

local function performDodge(player)
    local state = playerState[player]
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not state or not root or not state.humanoid or state.humanoid.Health <= 0 then return end
    local now = os.clock()
    if now - state.lastDodge < Config.Combat.DodgeCooldown then return end
    if state.stamina < Config.Combat.DodgeStaminaCost then return end

    state.lastDodge = now
    state.lastStaminaUse = now
    state.stamina -= Config.Combat.DodgeStaminaCost
    state.invulnerableUntil = now + Config.Combat.DodgeDuration
    local direction = state.humanoid.MoveDirection
    if direction.Magnitude < 0.1 then direction = root.CFrame.LookVector end
    direction = Vector3.new(direction.X, 0, direction.Z).Unit
    root.AssemblyLinearVelocity = Vector3.new(direction.X * Config.Combat.DodgeSpeed,
        root.AssemblyLinearVelocity.Y, direction.Z * Config.Combat.DodgeSpeed)
    sendState(player)
end

local function restAtCheckpoint(player)
    local state = playerState[player]
    if not state then return end
    local checkpoint = findCheckpoint(state.checkpoint)
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not checkpoint or not root or (root.Position - checkpoint.Position).Magnitude > 14 then return end
    if state.humanoid then state.humanoid.Health = state.humanoid.MaxHealth end
    state.stamina = maxStaminaFor(state.level)
    -- Resting revives enemies in the area by design; the normal spawn loop handles respawns.
    sendState(player)
    savePlayer(player)
end

ActionRemote.OnServerEvent:Connect(function(player, action)
    if type(action) ~= "string" then return end
    if action == "Attack" then
        performAttack(player)
    elseif action == "Dodge" then
        performDodge(player)
    elseif action == "Rest" then
        restAtCheckpoint(player)
    end
end)

local function setupCheckpoints()
    local world = Workspace:FindFirstChild("ShadowRealmsWorld")
    local folder = world and world:FindFirstChild("Checkpoints")
    if not folder then return end
    for _, part in ipairs(folder:GetDescendants()) do
        if part:IsA("BasePart") then
            part.Touched:Connect(function(hit)
                local character = hit:FindFirstAncestorOfClass("Model")
                local player = character and Players:GetPlayerFromCharacter(character)
                local state = player and playerState[player]
                if state then
                    state.checkpoint = part.Name
                    sendState(player)
                    savePlayer(player)
                end
            end)
        end
    end
end

local function setupPlayer(player)
    local saved = loadPlayer(player)
    playerState[player] = {
        level = math.max(1, tonumber(saved.level) or Config.Player.StartingLevel),
        xp = math.max(0, tonumber(saved.xp) or Config.Player.StartingXP),
        checkpoint = type(saved.checkpoint) == "string" and saved.checkpoint or "Checkpoint_1",
        stamina = Config.Player.BaseMaxStamina,
        lastAttack = 0,
        lastDodge = 0,
        lastStaminaUse = 0,
        invulnerableUntil = 0,
    }

    player.CharacterAdded:Connect(function(character)
        local state = playerState[player]
        local humanoid = character:WaitForChild("Humanoid")
        state.humanoid = humanoid
        applyLevelStats(player, true)
        task.wait(0.15)
        moveToCheckpoint(player, character)
        humanoid.Died:Connect(function()
            task.wait(Players.RespawnTime)
            if player.Parent then
                -- Roblox respawns automatically; the next CharacterAdded handles checkpoint placement.
            end
        end)
        sendState(player)
    end)
    if player.Character then
        task.spawn(function()
            local humanoid = player.Character:WaitForChild("Humanoid")
            playerState[player].humanoid = humanoid
            applyLevelStats(player, true)
            moveToCheckpoint(player, player.Character)
            sendState(player)
        end)
    end
end

createTestWorld()
setupCheckpoints()

local world = Workspace:FindFirstChild("ShadowRealmsWorld")
local spawns = world and world:FindFirstChild("EnemySpawns")
if spawns then
    for _, marker in ipairs(spawns:GetChildren()) do
        if marker:IsA("BasePart") then
            spawnEnemy(marker, marker.Name == "BossSpawn")
        end
    end
end

Players.PlayerAdded:Connect(setupPlayer)
Players.PlayerRemoving:Connect(function(player)
    savePlayer(player)
    playerState[player] = nil
    lastSave[player] = nil
end)

for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(setupPlayer, player)
end

-- Stamina regeneration and periodic saving.
RunService.Heartbeat:Connect(function(dt)
    for player, state in pairs(playerState) do
        if state.humanoid and state.humanoid.Health > 0
            and os.clock() - state.lastStaminaUse >= Config.Player.StaminaRegenDelay then
            state.stamina = math.min(maxStaminaFor(state.level),
                state.stamina + Config.Player.StaminaRegenPerSecond * dt)
        end
        if os.clock() - (lastSave[player] or 0) >= 90 then
            lastSave[player] = os.clock()
            task.spawn(savePlayer, player)
        end
    end
end)

game:BindToClose(function()
    for _, player in ipairs(Players:GetPlayers()) do
        savePlayer(player)
    end
end)
