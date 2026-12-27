# Loot Fireworks

Fireworks on your screen whenever you loot something good. The rarer the item, the bigger the show. Made for WoW: Forever (1.60.1).

![Logo](assets/logo.png)

## Features

- Fireworks in the item's quality color, from uncommon to legendary
- Golden fireworks for level-ups, and for achievements where the client supports them
- A one-minute New Year's show at midnight on New Year's Eve
- Reacts only to your own loot, not your group's
- Settings menu under Options > AddOns: intensity, minimum quality, and separate switches for loot, level-ups, achievements and the New Year's show

## Commands

| Command | Effect |
| --- | --- |
| `/fireworks` | Open the settings (not in combat) |
| `/fireworks test` | Play a demo |
| `/fireworks show` | Play the New Year's show |
| `/fireworks 2` to `/fireworks 5` | Preview uncommon, rare, epic or legendary |
| `/fireworks min 3` | Only celebrate rare items and better (2-5) |
| `/fireworks intensity 150` | Set the number of sparks in percent (25-200, default 100) |
| `/fireworks on` / `/fireworks off` | Turn it on or off |

## Development

Clone this repository as `LootFireworks` into `World of Warcraft/_forever_/Interface/AddOns`. After changing the code, type `/reload` in game.

## License

MIT, see [LICENSE.txt](LICENSE.txt).
