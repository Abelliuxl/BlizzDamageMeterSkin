# BlizzDamageMeterSkin

BlizzDamageMeterSkin is a small standalone skin for Blizzard's native 12.0 damage meter.

It intentionally keeps a narrow scope and loads only:

- `BlizzDamageMeterSkin.lua`
- `BlizzDamageMeterSkin_DamageMeter.lua`

The skin is a clean-room, standalone implementation based on the behavior of
ElvUI's `Game/Mainline/Skins/DamageMeter.lua`. It does not embed ElvUI or depend
on the ElvUI framework.

Commands:

```lua
/bdms
/bdms refresh
/blizzdm
/blizzdm refresh
```

These commands reapply the damage meter skin to open native damage meter windows.

## Notes

The native damage meter uses secret combat data. This addon avoids replacing
Blizzard data logic and only adjusts visible textures after Blizzard creates or
updates the frames.

ElvUI's license is restrictive. Do not redistribute this addon as copied ElvUI
code. See `NOTICE-ElvUI.md` for the reference source and license note.