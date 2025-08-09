# Ultimate Roblox Game Maker (URGM)

URGM lets you describe a Roblox game in plain English and instantly scaffolds it in Roblox Studio. It can rapidly create obbies, terrain, spawn points, swords, collectible coins, leaderstats, and more. It is delivered as a Command Bar script for immediate use, with a plugin-ready code structure planned for a later iteration.

Important: URGM will not clone/copy other creators’ games. It focuses on generating original content and common mechanics. You can ask for features “like an obby with 10 stages and coins,” but not to reproduce a specific copyrighted experience.

## Quick Start (Command Bar)

1. Open Roblox Studio and your place.
2. Open the Command Bar (View → Command Line). If you don’t see it, enable it in View first.
3. Open `roblox-game-maker/CommandBar/GameMakerCommandBar.lua` and copy its entire contents.
4. Paste into the Roblox Studio Command Bar and press Enter. It will define a global function `GameMaker(description :: string)`.
5. Use it like this:

```lua
GameMaker("create an obby with 12 stages, grassy terrain, coins to collect, add leaderstats for Coins and Wins, add 3 spawn points, and give players a sword")
```

URGM will:
- Plan tasks from your request
- Build everything into the place (with undo waypoints)
- Print a short summary of what was created

Tip: Undo works normally with Ctrl+Z. URGM also creates waypoints in the change history.

## What It Can Make Today

- Obby/parkour with configurable number of stages and checkpoints
- Collectible coins that increment leaderstats
- Leaderstats for common stats (Coins, Wins, Gems, etc.)
- Basic sword tool in `StarterPack` with damage logic and cooldowns
- Spawn locations
- Simple terrain presets (grassy, desert, snow, lava)
- Lighting presets (day, night)
- Minimal DataStore scaffolding for selected stats (optional)

## Safety and Copyright

- URGM refuses prompts that ask to copy/clone/replicate commercial or user-created games you do not own rights to.
- It transforms such requests into generic, original features or asks you to provide a non-infringing description.
- You are responsible for assets you import and any third-party IP.

## Advanced: Customization

- You can run `GameMaker("obby 20 stages, coins, sword, 5 spawns, night lighting")` repeatedly. URGM will add/merge items; use Undo if needed.
- If you want stricter cleanup behavior (e.g., replace previous content), add phrases like “replace previous obby” or “cleanup old coins.”

## Planned (Plugin Build)

This repo ships with a Command Bar script first for instant usability. A Studio Plugin with a docked UI, prompt history, and fine-grained controls is planned next. It will reuse the same core generators.

## Troubleshooting

- Command Bar not visible: View → Command Line
- Terrain not appearing: Ensure you’re in Studio Edit mode, not Play Here; terrain is written to `Workspace.Terrain`.
- Coins not incrementing: Make sure the leaderstats script was generated (check `ServerScriptService.Leaderstats`).
- Sword not dealing damage: Confirm R6/R15 starter rigs and that the Tool’s Handle makes contact.

## License

Provided “as is” for educational and prototyping purposes. You are responsible for testing and compliance with Roblox’s Terms of Use and applicable laws.