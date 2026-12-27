# Shadow Realms

A dark-fantasy Roblox action RPG starter project built with Luau.

## Current playable systems
- Server-authoritative light melee attacks and dodge requests
- Stamina costs, regeneration, and cooldowns
- Enemy pursuit and melee attacks
- XP and level progression
- Checkpoint activation, resting, and respawn placement
- DataStore persistence for level, XP, and checkpoint
- Desktop and touch HUD controls
- Rojo project layout

This is an expandable game foundation. It is not a finished commercial game: custom maps, animation, audio, art, balancing, and extensive multiplayer testing are still needed.

## Controls
- Left mouse: attack
- Q: dodge
- R: rest at your activated checkpoint
- Touch devices: on-screen Attack, Dodge, Rest buttons

## Install with Roblox Studio
1. Install Roblox Studio.
2. Install Rojo and its Studio plugin: https://rojo.space/
3. Extract this repository.
4. Open a terminal in this folder and run `rojo serve`.
5. Create a new Baseplate experience in Roblox Studio.
6. Connect using the Rojo plugin and sync.
7. Press Play to test.

## DataStore setup
Publish the experience first. For Studio testing, enable **Game Settings → Security → Enable Studio Access to API Services**. Use a separate test experience where possible.

## Project tree
```text
ShadowRealms/
├── default.project.json
├── README.md
├── LICENSE
└── src/
    ├── ReplicatedStorage/
    │   └── ShadowRealms/
    │       └── Config.lua
    ├── ServerScriptService/
    │   └── ShadowRealmsServer.server.lua
    └── StarterPlayer/
        └── StarterPlayerScripts/
            └── ShadowRealmsClient.client.lua
```

## GitHub
Keep the `src` folders intact when uploading. Do not flatten the files into the repository root. The Rojo project file expects the paths shown above.

## Next milestones
1. Add authored levels, shortcuts, and boss arenas.
2. Add animation assets and weapon models.
3. Add enemy variants, loot, equipment, and quests.
4. Add sound, VFX, accessibility, controller support, and playtesting.
5. Perform exploit, save-data, and performance testing before public release.

## License
MIT. See `LICENSE`.
