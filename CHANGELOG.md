# Changelog

## 1.3.0

- Extended cooldown tracking (Beta) offers your debuffs and other playersâ€™ debuffs for Thunder Clap and Mortal Strike, and your own debuffs for Blast Wave and Stormstrike.
- Choose Separate Timers, Cooldown Priority or Debuff Priority on supported cooldown icons. Sunder Armor can also show the targetâ€™s stack count.
- Added War Stomp to cooldown sharing. Concussion Blow cooldown sharing is inactive because casts can overlap. Disarm and Riposte cooldown icons follow the selected spell.
- On Buffs icons and aura Tracking Bars, Any Caster + Related Effects follows one matching disarm, stun or taunt from a supported group. Disarm tracking covers Disarm, Riposte, Chimera Shot â€“ Scorpid and the pet ability Mine! Stuns cover Hammer of Justice, Kidney Shot, Bash, Concussion Blow and War Stomp. Taunts cover Taunt, Growl, Mocking Blow, Challenging Shout and Challenging Roar.
- Tracking Bars now support decimals, a decimal threshold and Other Players Only. Shared timers display whole seconds without a suffix.
- The Shared Debuffs menu explains unavailable tracking. Hold Shift for details and use Report Spell Issue where available to copy a report. Use /sdb for the command window.
- Updated compatibility with EllesmereUI 10.2.5, including cooldown overflow and spec visibility. New tracking options start off.

## 1.2.0

- Beta, opt-in **Any Caster** tracking on eligible CDM Cooldowns and Utility icons: Sunder Armor, Disarm, Riposte, Faerie Fire (caster ranks), Bash, Concussive Shot, Scare Beast, Cone of Cold, Frost Nova, Hammer of Justice, Repentance, Turn Undead, Expose Armor, Gouge, Frost Shock and Concussion Blow.
- Native cooldowns, global cooldowns, glows and personal casts remain under CDM control. Cooldown tracking is separate from Buffs and Tracking Bars. Judgement and Thunder Clap keep native cooldown displays.
- Beta Disarm/Riposte equivalent tracking also covers Chimera Shot - Scorpid and the bird-of-prey pet's Mine!
- Existing equivalent pairs remain supported: Sunder Armor / Expose Armor, Thunder Clap / Hurricane, Frostbolt / Cone of Cold, and Hamstring (rank 3 only) / Piercing Howl.
- Sharing starts off for the new choices; existing settings carry forward.

## 1.1.1

- Cooldown bars preserve aura tracking choices for the same spell. Groups with overlapping aura filters fall back to native CDM.
- Personal glows return on combat recasts. Paired icons respect inactive personal icons on the same row.
- Death Wish, Reckless Swings and Arcane Blast keep their native timers. Older sharing choices are ignored and can still be cleared.
- Open icon pickers respect the spec override edit lock. Loading screens and UI scale changes preserve failed Tracking Bar binding guards.

Existing settings carry forward. All 133 offline cases passed on the source and extracted ZIP with the WoW Forever 1.60.1 and CDM 10.2.3 fixtures. In-game verification on 1.60.2 is pending.

## 1.1.0

- **Experimental** — Choose **Track Aura From → Any Caster + Equivalents** to follow either debuff in one buff bar icon or Tracking Bar. Supported pairs are Sunder Armor / Expose Armor, Thunder Clap / Hurricane’s enemy slow, Frostbolt / Cone of Cold, and Hamstring (rank 3 only) / Piercing Howl.
- The timer, stacks, automatic name and icon follow the active debuff. Custom names and icon overrides stay as configured.
- Fixed an unwanted stack count on the centred Death Wish timer.

Existing choices stay unchanged. Equivalent tracking is opt-in and has been tested offline only. Before rolling back to 1.0.1, switch paired Tracking Bars to **Any Caster (Target)** in each affected profile and spec.

## 1.0.1

- Fixed gaps in CDM buff bars when a shared debuff expires or you switch targets.
- Fixed a brief flicker and a sideways shift on centred bars when timers such as Reckless Swings appear or expire.
- Improved tracking for Battle Shout, Prayer of Fortitude and Gift of the Wild, plus linked spell variants on Tracking Bars.
- Fixed glow cleanup and made Tracking Bar commands respect the lock while editing spec overrides.

If you already use Any Caster for one of those three group buffs and /cdmdebuffs lists it as a target effect, select Any Caster again for that spell.

## 1.0.0

First public version for World of Warcraft Forever.

- Choose whose casts to track for each supported spell on CDM buff bars.
- Track buffs and debuffs on individual or grouped Tracking Bars.
- Show remaining time and stack counts for matching auras.
- Choose automatic spacing or fixed icon positions.

Tested with WoW Forever 1.60.1 and EllesmereUI CDM 10.2.3.
