# Shared Debuffs for EllesmereUI CDM

Track debuff timers and stacks on your target even when another player applies or refreshes the spell. You can also track buffs other players cast on you.

Shared Debuffs adds **Track Aura From** to [EllesmereUI](https://www.curseforge.com/wow/addons/ellesmereui)’s Cooldown Manager in WoW Forever. Choose **Any Caster** for each spell you want to track this way on your CDM buff bars, eligible cooldown icons or Tracking Bars.

![Two active Tracking Bars above CDM icons showing a debuff timer and four stacks](https://github.com/user-attachments/assets/6d1e45cf-dbc1-4a91-965d-713b852e39b1)

## Installation

Install Shared Debuffs from [CurseForge](https://www.curseforge.com/wow/addons/shared-debuffs-for-ellesmereui-cdm) or [Wago Addons](https://addons.wago.io/addons/shareddebuffscdm), then enable EllesmereUI and its Cooldown Manager.

For a manual install, download the ZIP from [GitHub Releases](https://github.com/neonash67/SharedDebuffsCDM/releases/latest) and extract the inner `SharedDebuffsCDM` folder containing the `.toc` file into your game's `Interface/AddOns` folder.

## Setup

- **CDM Bars** — Select **Buffs** or your custom buff bar. Right-click the icon in the preview and choose **Track Aura From**.
- **Tracking Bars** — Select your bar and open **Display**. Enable **Hide When Inactive**, set **Visibility** to **Always** or **In Combat**, then choose **Track Aura From**.

See the [player guide](SharedDebuffsCDM/README.txt) for grouped bars, commands and troubleshooting.

## Experimental cooldown tracking

On eligible Cooldowns or Utility icons, choose **Track Aura From > Any Caster** and enable Duration Text. CDM retains your own cast timers, cooldowns, and glows. The new choices are opt-in; two-caster verification is still pending for several spells. The supported icons are Sunder Armor, Disarm, Riposte, Faerie Fire (caster ranks), Bash, Concussive Shot, Scare Beast, Cone of Cold, Frost Nova, Hammer of Justice, Repentance, Turn Undead, Expose Armor, Gouge, Frost Shock and Concussion Blow. Judgement and Thunder Clap retain their native cooldown displays. See the player guide for setup.

## Equivalent debuffs

Choose **Any Caster + Equivalents** under **Track Aura From** to show whichever debuff from a supported, mutually exclusive pair is active on your target. Works with CDM icons and Tracking Bars.

- **Sunder Armor / Expose Armor** — If a rogue’s Expose Armor replaces Sunder on your target, the same slot switches to Expose Armor’s icon and remaining time.
- **Thunder Clap / Hurricane** — If a druid’s Hurricane replaces Thunder Clap’s attack speed slow, the slot follows Hurricane’s debuff on that enemy. If Thunder Clap replaces it, the slot switches back.

Also supported: **Frostbolt / Cone of Cold** and **Hamstring (rank 3 only) / Piercing Howl**.

**New in 1.2.0:** Disarm and Riposte can also track equivalent disarms, including Chimera Shot - Scorpid and the bird-of-prey pet's Mine!, on eligible cooldown icons, Buffs icons and aura Tracking Bars. Cross-class replacement needs live verification. WoW chooses one matching aura; separate stacks are never added together.

Know two debuffs that replace each other or are exclusive? Suggest them in the [CurseForge comments](https://www.curseforge.com/wow/addons/shared-debuffs-for-ellesmereui-cdm/comments) or [on GitHub](https://github.com/neonash67/SharedDebuffsCDM/issues).

![CDM row with Expose Armor in the second slot, showing 17 seconds and no stack count](images/expose-armor-preview.png)

*Example of equivalent tracking when Expose Armor replaces Sunder Armor. The same slot shows Expose Armor’s icon and remaining time.*

## Reporting a problem

Open a GitHub issue with your Shared Debuffs and EllesmereUI versions, the spell, whether you used an icon or a Tracking Bar, and what happened. Include the first Lua error if you saw one.

[Changelog](CHANGELOG.md) · [Credits](CREDITS.md) · [MIT License](LICENSE)
