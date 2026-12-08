# Sieve

A loot filter for WoW Forever. Pick the kinds of loot that never go in your bags; they stay on the corpse.

Type `/sieve` to open the window. Every category is a chip: click it to switch between **loot** and **SKIP**.

- **Weapons & Armor**: keep all gear, or leave grey (or grey and white) gear behind.
- **Junk**: all grey items.
- **Consumables**: Food and Drinks are separate, so you can keep water and leave bread. Food that also restores mana counts as a drink.
- **Trade Goods, Reagents, Recipes, Ammo, Miscellaneous, Other**: every category your client has, each with Skip all / Loot all.
- **Specific items**: drag an item from your bags onto *Always loot* or *Never loot*. These win over every category. Right-click an icon to remove it.

Quest items and coins are always looted. Hold **Shift** while looting to take everything.

## Commands

| Command | |
| --- | --- |
| `/sieve` | open or close the window |
| `/sieve never [item]` | never loot an item (shift-click it into chat) |
| `/sieve always [item]` | always loot an item |
| `/sieve on`, `/sieve off` | switch Sieve on or off |

## Notes

- Sieve turns the game's own auto loot off while it is on (the game would otherwise take everything first) and turns it back on when you switch Sieve off.
- Other "loot everything" features defeat the filter. EllesmereUI's **Quick Loot** is one: turn it off. Sieve warns at login when it is on.

## License

MIT
