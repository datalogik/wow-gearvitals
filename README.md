# GearVitals

A World of Warcraft addon that displays item level and durability directly on character equipment slots.

## Features

- Shows item level at the bottom of each equipment slot
- Shows durability percentage at the top of each equipment slot
- Color-coded durability: green (80%+), yellow (50%+), orange (25%+), red (below 25%)
- Automatically updates when equipment changes or durability changes
- Toggle on/off with a slash command
- Settings persist across sessions

## Usage

Open your character panel to see item levels and durability on each slot.

Type `/gv` or `/gearvitals` to toggle the display on or off.

## API for other addons

GearVitals exposes a global `GearVitals` table so any addon can put the same overlays on its own equipment buttons. Add `## OptionalDeps: GearVitals` to your TOC, then:

```lua
if GearVitals then
    GearVitals.AttachSlot(myButton, INVSLOT_HEAD, { infoPosition = "right", infoOffset = 4 })
end
```

Overlays size themselves from the button, refresh automatically on equipment and durability changes, and hide when the button is not visible. See `API.lua` for the full list of functions and `GV.AttachSlot` in `Overlay.lua` for the option fields.

## Installation

Copy the `GearVitals` folder into your `World of Warcraft/_retail_/Interface/AddOns/` directory.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
