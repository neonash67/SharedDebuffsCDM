# Shared Debuffs for EllesmereUI CDM

Track debuff timers and stacks on your target even when another player applies or refreshes the spell. You can also track buffs other players cast on you.

Shared Debuffs adds **Track Aura From** to [EllesmereUI](https://www.curseforge.com/wow/addons/ellesmereui)’s Cooldown Manager in WoW Forever. Choose **Any Caster** for each spell you want to track this way on your CDM buff bars or Tracking Bars.

![Two active Tracking Bars above CDM icons showing a debuff timer and four stacks](https://github.com/user-attachments/assets/6d1e45cf-dbc1-4a91-965d-713b852e39b1)

## Installation

Install [Shared Debuffs on CurseForge](https://www.curseforge.com/wow/addons/shared-debuffs-for-ellesmereui-cdm) and enable EllesmereUI and its Cooldown Manager. For a manual install from this repository, copy the inner `SharedDebuffsCDM` folder containing the `.toc` file into your game's `Interface/AddOns` folder.

## Setup

- **CDM Bars** — Select **Buffs** or your custom buff bar. Right-click the icon in the preview and choose **Track Aura From**.
- **Tracking Bars** — Select your bar and open **Display**. Enable **Hide When Inactive**, set **Visibility** to **Always** or **In Combat**, then choose **Track Aura From**.

See the [player guide](SharedDebuffsCDM/README.txt) for grouped bars, commands and troubleshooting.

## Experimental equivalent debuffs

Choose **Track Aura From → Any Caster + Equivalents** on a supported buff bar icon or Tracking Bar. One slot follows the active debuff on your enemy, including its timer and stacks. When Expose Armor replaces Sunder Armor, the slot switches to Expose Armor and clears the Sunder stacks.

- Sunder Armor / Expose Armor
- Thunder Clap / Hurricane’s enemy slow
- Frostbolt / Cone of Cold
- Hamstring (rank 3 only) / Piercing Howl

![CDM row with Expose Armor in the second slot, showing 17 seconds and no stack count](images/expose-armor-preview.png)

*Developer preview. The second icon shows Expose Armor artwork over Sunder Armor’s live timer. The four stacks belong to the next icon.*

This option starts off. Custom names and icon overrides stay as configured. Choose ordinary **Any Caster** to track one spell again. If you already track both spells separately, keep those slots or remove the second one before pairing.

## Reporting a problem

Open a GitHub issue with your Shared Debuffs and EllesmereUI versions, the spell, whether you used an icon or a Tracking Bar, and what happened. Include the first Lua error if you saw one.

[Changelog](CHANGELOG.md) · [Credits](CREDITS.md) · [MIT License](LICENSE)
