# Haqi

This is a standalone addon that reskins the native WoW 12.0 damage meter UI.

Design goals:

- Keep Blizzard's native data collection, performance, and accuracy.
- Use hooks only. Do not modify Blizzard source files.
- Upgrade the panel into a cleaner HUD-style component with stronger visual hierarchy.

Current version includes:

- A built-in `Codex HUD` profile (the current custom skin).
- A built-in `Blizzard Default` profile (native Blizzard visuals).
- A settings page in the ESC -> AddOns panel for live profile switching.
- A small registration API so other addons can contribute additional skin profiles.

Installation:

1. Copy the `Haqi` folder into `World of Warcraft\\_retail_\\Interface\\AddOns`.
2. Enable the addon in game.
3. Open the native damage meter to see the new skin.

External skin addons can register their own profile after this addon loads:

```lua
HaqiAPI.RegisterSkin("my-addon:clean", {
	name = "My Clean Skin",
	description = "An extra profile supplied by another addon.",
	order = 50,
	applyButton = function(button)
		-- Optional: style dropdowns / scrollbars.
	end,
	applyEntry = function(frame)
		-- Optional: style meter rows.
	end,
	applySourceWindow = function(sourceWindow)
		-- Optional: style the source detail panel.
	end,
	applySessionWindow = function(sessionWindow)
		-- Optional: style the main meter window.
	end,
})
```

All profile changes are applied immediately to any open Blizzard damage meter windows.
