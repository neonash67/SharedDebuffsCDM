# Changelog

## 1.3.1

- Redesigned the **Shared Debuffs** menus with clearer caster selection and consistent naming across Buff icons, Cooldown icons and Tracking Bars.
- Tracking Bar selections now stay open while settings are adjusted.
- **Equivalent Debuffs** and **Related Effects** (Beta) now have dedicated checkboxes on supported displays.
- Added `/sdb summary` and improved explanations and reporting for unavailable tracking options.
- Existing tracking choices and **Timer Priority** settings are preserved.

## 1.3.0

### Cooldowns & Utility

- Added **Timer Priority** (Beta), with separate timers and options to prioritise the ability cooldown or debuff duration.
- Added Sunder Armor stack display and shared tracking for War Stomp cooldown icons.
- Added **Additional Debuff Tracking** (Beta) for Thunder Clap and Mortal Strike from any caster, and for personal Blast Wave and Stormstrike debuffs.
- Disarm and Riposte cooldown icons now track their own spells only. Concussion Blow shared cooldown tracking is disabled due to overlapping casts.

### Buffs & Tracking Bars

- Added **Related Effects** (Beta) for supported disarms, stuns and taunts, displaying one active effect at a time.
- Added **Other Players Only** tracking on enemy Tracking Bars, excluding your own and your pet's effects.
- Added configurable decimal timing. Whole-second durations no longer display the seconds suffix.

### Help & compatibility

- Added a **Shared Debuffs** menu, improved explanations for unavailable spells, and added spell reporting and a command window.
- Updated compatibility with EllesmereUI 10.2.5, including cooldown overflow and specialisation visibility.
- New tracking options are off by default.

## 1.2.0

- Added opt-in shared debuff timers on supported Cooldown and Utility icons (Beta), covering 16 spells across seven classes.
- Added equivalent tracking for Disarm and Riposte (Beta), including Chimera Shot - Scorpid and the pet ability Mine!
- Cooldown tracking remains separate from Buff icons and Tracking Bars, preserving native cooldowns, global cooldowns, glows and personal casts.
- Existing tracking choices carry over.

## 1.1.1

- Fixed Cooldown bar assignments resetting or pausing aura tracking.
- Restored personal glows on combat recasts and prevented paired icons from taking over independently assigned spells.
- Preserved native EUI CDM timers for Death Wish, Reckless Swings and Arcane Blast.
- Improved Tracking Bar conflict handling for groups with overlapping spell ranks.
- Improved menu locking during specialisation overrides and prevented repeated binding attempts after loading screens or UI scale changes.

## 1.1.0

- Added optional **Equivalent Debuffs** (Beta) on Buff icons and Tracking Bars, covering Sunder Armor / Expose Armor, Thunder Clap / Hurricane, Frostbolt / Cone of Cold and Hamstring (rank 3) / Piercing Howl.
- Timers, stacks and automatic names and icons now follow the active equivalent debuff; custom names and icons are preserved.
- Fixed an unwanted stack count on the centred Death Wish timer.

## 1.0.1

- Improved shared tracking for Battle Shout, Prayer of Fortitude and Gift of the Wild.
- Fixed gaps between Buff icons when shared debuffs expire or targets change.
- Fixed flicker and sideways shifts on centred Buff rows.
- Improved tracking for linked spell variants and fixed lingering glows.
- Fixed Tracking Bar command locking during specialisation overrides.

## 1.0.0

- Initial release for WoW Forever.
- Added opt-in tracking of buffs and debuffs from other players on supported EUI CDM Buff icons and Tracking Bars.
- Added shared duration and stack displays.
- Added individual and grouped Tracking Bars, with automatic and fixed Buff icon layouts.
