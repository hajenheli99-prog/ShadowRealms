local Config = {}

Config.DataStoreName = "ShadowRealms_PlayerData_v1"

Config.Player = {
    StartingLevel = 1,
    StartingXP = 0,
    BaseMaxHealth = 120,
    BaseMaxStamina = 100,
    HealthPerLevel = 12,
    StaminaPerLevel = 5,
    StaminaRegenPerSecond = 22,
    StaminaRegenDelay = 1.0,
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
    Basic = {
        Name = "Hollow",
        MaxHealth = 90,
        Damage = 14,
        DetectionRange = 48,
        AttackRange = 5,
        AttackCooldown = 1.7,
        WalkSpeed = 11,
        XPReward = 35,
        RespawnSeconds = 8,
    },
    Boss = {
        Name = "The Ashen Warden",
        MaxHealth = 650,
        Damage = 26,
        DetectionRange = 75,
        AttackRange = 8,
        AttackCooldown = 2.2,
        WalkSpeed = 9,
        XPReward = 250,
        RespawnSeconds = 18,
    },
}

Config.CheckpointNames = {
    "Checkpoint_1",
    "Checkpoint_2",
    "Checkpoint_3",
}

return Config
