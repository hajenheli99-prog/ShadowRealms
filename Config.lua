local Config = {}

Config.DataStoreName = "ShadowRealms_PlayerData_v2"

Config.Player = {
    StartingLevel = 1,
    StartingXP = 0,
    BaseMaxHealth = 120,
    BaseMaxStamina = 100,
    HealthPerLevel = 12,
    StaminaPerLevel = 5,
    StaminaRegenPerSecond = 22,
    StaminaRegenDelay = 1,
}

Config.Combat = {
    AttackDamage = 28,
    AttackRange = 8,
    AttackAngleDegrees = 110,
    AttackCooldown = 0.75,
    AttackStaminaCost = 20,
    DodgeStaminaCost = 28,
    DodgeDuration = 0.38,
    DodgeSpeed = 54,
    DodgeCooldown = 0.8,
}

Config.Enemies = {
    Hollow = {
        Name = "Hollow",
        MaxHealth = 90,
        Damage = 14,
        DetectionRange = 48,
        AttackRange = 5,
        AttackCooldown = 1.7,
        WalkSpeed = 11,
        XPReward = 35,
        RespawnSeconds = 8,
        Size = Vector3.new(2, 3, 2),
    },
    AshenWarden = {
        Name = "The Ashen Warden",
        MaxHealth = 650,
        Damage = 26,
        DetectionRange = 75,
        AttackRange = 8,
        AttackCooldown = 2.2,
        WalkSpeed = 9,
        XPReward = 250,
        RespawnSeconds = 18,
        Size = Vector3.new(4, 5, 3),
    },
}

return Config
