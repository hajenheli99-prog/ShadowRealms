# Shadow Realms

An original, dark-fantasy Soulslike starter game for **Roblox Studio**.

This repository contains a playable foundation: server-authoritative melee combat, stamina, dodging, enemy AI, boss-style enemy scaling, checkpoints, XP/level progression, saving, and a simple HUD. It uses Luau and the [Rojo](https://rojo.space/) project format.

> This is a complete playable **starter game**, not a finished commercial-scale game. You still need to build or import your own map, animations, sound, VFX, and polished assets in Roblox Studio.

## Features

- Server-validated light attacks with cooldowns and stamina costs
- Dodge roll with temporary invulnerability
- Enemy pursuit, attacks, and respawning
- Enemy health bars and player HUD
- XP, levels, max health, and max stamina progression
- Checkpoints that become active when touched
- DataStore saving for player progression and checkpoint selection
- Basic boss enemy configuration
- No external packages required at runtime

## Controls

| Input | Action |
|---|---|
| Left mouse button | Light attack |
| Q | Dodge |
| R | Rest at an activated checkpoint |
| Mobile | Use the on-screen Attack, Dodge, and Rest buttons |

## Quick start

### Option A — Rojo (recommended)

1. Install Roblox Studio.
2. Install Rojo and the Rojo plugin for Roblox Studio: https://rojo.space/
3. Extract this repository.
4. In a terminal, open the `ShadowRealms` folder and run:

   ```bash
   rojo serve
   ```

5. In Roblox Studio, create a new **Baseplate** experience.
6. Open the Rojo plugin, connect to the running server, and sync the project.
7. Press **Play**.

### Option B — Manual installation

Create the following instances in Studio and paste each script into the matching Script or ModuleScript:

- `ReplicatedStorage/ShadowRealms/Config` — ModuleScript from `src/ReplicatedStorage/ShadowRealms/Config.lua`
- `ServerScriptService/ShadowRealmsServer` — Script from `src/ServerScriptService/ShadowRealmsServer.server.lua`
- `StarterPlayer/StarterPlayerScripts/ShadowRealmsClient` — LocalScript from `src/StarterPlayer/StarterPlayerScripts/ShadowRealmsClient.client.lua`

The server script creates the required RemoteEvents and a simple test arena if none exists.

## Studio setup

1. Publish the experience (File → Publish to Roblox) before testing saving.
2. For DataStore testing in Studio, open **Game Settings → Security** and enable **Enable Studio Access to API Services**. Use a separate test experience where possible.
3. In `Config.lua`, set `DataStoreName` to a new name before releasing a major incompatible save-data change.
4. For a real game, replace the generated test arena with your own level geometry and add checkpoints named `Checkpoint_1`, `Checkpoint_2`, etc. Each checkpoint should be a BasePart.
5. Add enemy spawn markers as Parts named `EnemySpawn` or `BossSpawn`. The server can also create a small test enemy if no markers exist.

## Project layout

```text
ShadowRealms/
├── default.project.json
├── README.md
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

## Security notes

- Damage, stamina spending, cooldowns, XP, enemy health, and saving are handled on the server.
- The client only requests actions; it does not decide whether a hit succeeds.
- Do not trust client-provided damage, target health, or reward values.
- Keep DataStore keys and save schemas versioned when expanding the game.

## Suggested next development milestones

- Add custom character animations and weapon models.
- Build a hub, interconnected regions, shortcuts, and boss arenas.
- Add enemy variants, telegraphed attacks, loot drops, and equipment.
- Add audio, hit effects, controller support, accessibility options, and playtesting.
- Add moderation, exploit testing, and performance profiling before public release.

## License

MIT. See `LICENSE`.
