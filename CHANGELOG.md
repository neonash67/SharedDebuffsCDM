# Changelog

## 1.2.0

- Experimental, opt-in **Any Caster** tracking on eligible CDM Cooldowns and Utility icons: Sunder Armor, Disarm, Riposte, Faerie Fire (caster ranks), Bash, Concussive Shot, Scare Beast, Cone of Cold, Frost Nova, Hammer of Justice, Repentance, Turn Undead, Expose Armor, Gouge, Frost Shock and Concussion Blow.
- Native cooldowns, global cooldowns, glows and personal casts remain under CDM control. Cooldown tracking is separate from Buffs and Tracking Bars. Judgement and Thunder Clap keep native cooldown displays.
- Experimental Disarm/Riposte equivalent tracking also covers Chimera Shot - Scorpid and the bird-of-prey pet's Mine!
- Sharing starts off for the new choices; existing settings carry forward.

Verified all 139 offline checks on source and again on the extracted package, using Forever 1.60.1 and CDM 10.2.3 fixtures. Cross-caster and cross-class behavior is not fully verified in-game; 1.60.2 live verification remains pending. For rollback, replace the addon with public version 1.1.1.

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
