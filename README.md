# Shared Debuffs for EllesmereUI CDM

**Buffs • Tracking Bars • Cooldowns**

Track buffs and debuffs applied by you and other players within your existing EllesmereUI CDM (EUI CDM) setup. Choose which spells to track and customise how their timers and stacks are displayed.

## Supported EUI CDM Categories

- **Buffs** — Monitor active buffs and debuffs from other players.
- **Tracking Bars** — Display shared durations and stacks on your existing bars.
- **Cooldowns** — Track shared effects alongside your ability cooldowns.

---

## Getting Started

Requires [EllesmereUI](https://www.curseforge.com/wow/addons/ellesmereui) with the Cooldown Manager enabled.

Available on [CurseForge](https://www.curseforge.com/wow/addons/shared-debuffs-for-ellesmereui-cdm), [Wago](https://addons.wago.io/addons/shareddebuffscdm) and [GitHub](https://github.com/neonash67/SharedDebuffsCDM/releases).

- **Buffs & Cooldowns** — Right-click a supported icon and select **Shared Debuffs**.
- **Tracking Bars** — Select a bar and open **Shared Debuffs** under Display.
- **Commands** — Type `/sdb` to open **Commands & Reports** or `/sdb summary` for a quick overview.

---

## Features & Customisation

### Shared Tracking

On standard Buff and Cooldown icons, tick **Other Casters** to include other players alongside your own casts.

For example, track Battle Shout applied by another warrior to avoid unnecessary refreshes.

On **Thunder Clap** and **Mortal Strike** cooldowns, choose each source independently. Tick both **My Casts** and **Other Casters** to track everyone.

### Buffs & Tracking Bars

Extend your existing Buff icons and Tracking Bars to track buffs and debuffs applied by other players, including equivalent debuffs and related effects.

For a Custom Spell with both options, choose **Any Caster (Target)** for an enemy debuff or **Any Caster (Player)** for a buff on you.

Tracking Bars support grouped layouts. Choose **Other Casters Only** to exclude debuffs applied by you and your pet. Clear all checkboxes under **Shared Debuffs** to restore **EUI CDM Default**.

![Tracking Bars above cooldown icons](images/gameplay.png)

### Equivalent Debuffs & Related Effects (Beta)

Both options track effects from any caster. If your Tracking Bar uses **Other Casters Only**, switch to **Any Caster** first. Choose **Any Caster (Target)** if both units appear. Clear the option to keep tracking just the original spell.

- **Equivalent Debuffs** — Automatically switch between supported equivalent debuffs in a single slot, e.g. Expose Armor replacing Sunder Armor.
- **Related Effects** — Track similar abilities from multiple classes, such as stuns, disarms and taunts, in a single slot.

![Expose Armor displayed in the Sunder Armor slot](images/expose-armor-preview.png)

### Timer Priority (Beta) — Cooldowns Only

Customise individual Cooldown icons with three timer display options.

- **Separate Timers** — Keep both timers in separate positions.
- **Cooldown Priority** — Prioritise your ability cooldown until it finishes.
- **Debuff Priority** — Prioritise the remaining debuff duration.

![Timer Priority menu with Debuff Priority selected](https://raw.githubusercontent.com/neonash67/SharedDebuffsCDM/2fa02a2420d8f5aed19ca35d80f371ce727cae44/images/timer-priority.png)

### Sunder Armor Stacks (Cooldowns Only)

Enable **Show Stacks** to display the current Sunder Armor stack count directly on your Cooldown icon. Combine with **Other Casters** to include stacks applied by other warriors.

### Additional Debuff Tracking (Beta) — Cooldowns & Utility

Enable **Duration Text** and open **Shared Debuffs**. For Thunder Clap and Mortal Strike, tick **My Casts**, **Other Casters** or both. Stormstrike and Blast Wave support **My Casts** only. Leave all boxes unticked to use **EUI CDM Default**.

---

## Feedback & Support

Feedback, bug reports and feature requests are welcome through [CurseForge Comments](https://www.curseforge.com/wow/addons/shared-debuffs-for-ellesmereui-cdm/comments) or [GitHub Issues](https://github.com/neonash67/SharedDebuffsCDM/issues).

Use **Generate Spell Report** where available, then press Ctrl+C to copy the selected report. Please include the following details.

- Your Shared Debuffs and EllesmereUI versions.
- The affected spell or ability.
- A brief description of the issue.
- Screenshots or `/sdb` reports where possible.

---

## Credits & Disclaimer

Shared Debuffs is an unofficial companion addon for EllesmereUI, developed for WoW Forever.

Spell data is sourced from Blizzard Entertainment via [Wago Tools](https://wago.tools/) and in-game research. Screenshots feature World of Warcraft and EllesmereUI by Ellesmere. Original code and documentation are released under the MIT License. Development and design were AI-assisted.
