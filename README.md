# Blizzard Damage Meter Skin

This is a standalone addon that reskins the native WoW 12.0 damage meter UI.

Design goals:

- Keep Blizzard's native data collection, performance, and accuracy.
- Use hooks only. Do not modify Blizzard source files.
- Upgrade the panel into a cleaner HUD-style component with stronger visual hierarchy.

Current first version includes:

- Rebuilt outer frame, header treatment, and panel body styling.
- Reskinned source detail window with a dynamic side accent.
- Restyled meter rows with custom bar texture, row backing, icon frame, and local-player emphasis.
- Unified dark treatment for dropdown controls and scrollbars.

Installation:

1. Copy the `BlizzardDamageMeterSkin` folder into `World of Warcraft\\_retail_\\Interface\\AddOns`.
2. Enable the addon in game.
3. Open the native damage meter to see the new skin.

Good next steps for a v2:

- Add switchable color themes.
- Add a small settings panel.
- Add custom font options and stronger class-color tuning.
