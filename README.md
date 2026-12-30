# Terraria-Style Hookshot for Starbound

A standalone Starbound movement mod that adds a hotkey-activated grappling hook as a body tech. Aim at a solid surface, fire the hook, and get pulled directly to the anchor. Stay attached to walls and ceilings, or chain grapples together to climb through caves and cross chasms.

## Features

- Direct, raycast-based grappling with a 42-block maximum range and a visible hook and tether.
- Automatic pull toward the anchor; remain attached on arrival.
- Hook spidering: fire again while attached to transfer to a new anchor, with a short gravity dip between shots.
- Jump to detach; the release logic attempts to avoid consuming a leg-tech air jump.
- Use weapons, mining tools, and other items while attached.
- Automatically detach when the supporting surface disappears.
- Uses the body tech slot, leaving head and leg tech slots available.
- No external mod dependencies. The in-game Controls menu exposes **Secondary Tech Action**.

## Installation

**Steam Workshop:** [Subscribe on Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3866214438).

**Manual:** Download the ZIP from the [GitHub releases page](https://github.com/qwixilver/TerrariaStyleHookshot/releases), close Starbound, and extract the enclosed `TerrariaStyleHookshot` folder into `Starbound/mods/`. Remove earlier manual copies before upgrading. Do not install a manual copy alongside the Workshop copy.

## Unlock the hookshot

Craft **Hookshot Tech** by hand:

| Ingredient | Quantity |
|---|---:|
| Iron Bar | 4 |
| Copper Wire | 2 |
| Plant Fibre | 8 |

Hold the installer and left-click to unlock the tech. Visit a tech console and equip **Hookshot Tech** in the body slot.

For admin testing, type `/admin`, `/spawnitem terrariahookshottech`, then `/admin` again to exit admin mode. Alternatively, use `/enabletech terrariahookshot` while in admin mode.

## Controls

Open **Options → Controls** and locate **Secondary Tech Action**. G is the recommended binding; assign it manually if it is unbound. You can choose another key, provided that it does not conflict with existing controls.

| Action | Input |
|---|---|
| Fire | Aim with the cursor and press Secondary Tech Action |
| Transfer to a new anchor | Aim elsewhere and press Secondary Tech Action while latched |
| Release | Jump |
| Cancel a shot in flight | Press Secondary Tech Action again or jump |

A missed transfer releases the previous anchor. The normal Starbound grappling hook is unchanged.

## Compatibility and scope

Designed for Starbound's standard Lua tech system, without OpenStarbound or other client extensions. A single body tech is provided. Other body techs cannot be equipped simultaneously. Mods that expose the same hidden tech action may add a duplicate entry to Controls. The jump-release logic is best effort, as other leg tech scripts can handle jump input independently. Multiplayer and all mod combinations have not been independently verified.

## Source and release

Version 1.0.0 is the public packaging of the user-tested v0.6 implementation; gameplay files are unchanged. This repository contains the original mod source and assets. Artwork is original promotional artwork, not an in-game screenshot.

Created by Qwixilver with assistance from ChatGPT. An independent fan mod; not affiliated with the developers of Starbound or Terraria.
