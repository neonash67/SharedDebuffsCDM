# Changelog

## 1.3.0

See when your ability is ready and how long the debuff will last on the same Cooldown icon. New tracking options start off. Right-click a supported icon and open **Shared Debuffs** to get started.

### Cooldowns & Utility (Beta)

- Under **Timer Priority**, choose **Separate Timers** (default), **Cooldown Priority** to put the cooldown first until it finishes, or **Debuff Priority** to keep the debuff in the main position.
- **Sunder Armor** can now show stacks in the bottom-right corner. Enable **Show Stacks** and choose **Any Caster** to include stacks from other warriors.
- For **Thunder Clap** and **Mortal Strike**, enable **Duration Text** and choose your casts, other players’ casts or both. **Blast Wave** and **Stormstrike** support your own debuffs only.
- **War Stomp** now supports shared tracking. **Disarm** and **Riposte** each track only the selected spell on Cooldown icons. **Concussion Blow** sharing is disabled on Cooldown icons because casts can overlap.

### Buffs & Tracking Bars

Choose **Any Caster + Related Effects** (Beta) to follow one active effect from a group in a single slot. If effects overlap, the game picks one timer.

- **Disarms** — Disarm, Riposte, Chimera Shot – Scorpid and the pet ability Mine!
- **Stuns** — Hammer of Justice, Kidney Shot, Bash, Concussion Blow and War Stomp.
- **Taunts** — Taunt, Growl, Mocking Blow, Challenging Shout and Challenging Roar.

On Tracking Bars, **Other Players Only** excludes debuffs from you and your pet. Under **Duration Text**, choose when to show tenths of a second. Whole seconds now appear without the “s” suffix.

### Help & compatibility

- Type `/sdb` to open the command window. If tracking is unavailable, hover over the menu for an explanation. Hold **Shift** for details or use **Report Spell Issue** to copy a report where available.
- Updated cooldown overflow and specialisation visibility for EllesmereUI 10.2.5.

## 1.2.0

You can now see another player’s debuff timer on supported **Cooldowns** and **Utility** icons (Beta). Right-click an icon and choose **Track Aura From → Any Caster**. Sharing starts off and your existing settings carry over.

### Supported spells

- **Druid** — Faerie Fire (caster ranks) and Bash.
- **Hunter** — Concussive Shot and Scare Beast.
- **Mage** — Cone of Cold and Frost Nova.
- **Paladin** — Hammer of Justice, Repentance and Turn Undead.
- **Rogue** — Riposte, Expose Armor and Gouge.
- **Shaman** — Frost Shock.
- **Warrior** — Sunder Armor, Disarm and Concussion Blow.

CDM still handles your own casts, cooldowns, global cooldown and glows. Judgement and Thunder Clap keep their usual cooldown displays. Buffs and Tracking Bars have separate settings.

### Disarm & Riposte

Choose **Any Caster + Equivalents** (Beta) on Disarm or Riposte to follow either spell, Chimera Shot – Scorpid or the pet ability Mine! in one slot. Choose **Any Caster** to track just the selected spell.

## 1.1.1

### Tracking fixes

- Adding a spell to a Cooldown bar no longer resets or pauses its aura tracking.
- Personal glows return when you recast a buff in combat. A paired icon can no longer take over a spell that has its own inactive icon on the same row.
- Death Wish, Reckless Swings and Arcane Blast keep their CDM timers. To clear an old sharing choice, select **My Casts Only**.

### Tracking Bars & settings

- CDM takes over a group when two bars track overlapping spell ranks. Remove the duplicate ranks to resume sharing.
- Open icon menus now respect the lock while you edit specialisation overrides.
- Loading screens and UI scale changes no longer trigger repeated attempts to reconnect a Tracking Bar that failed to initialise.

## 1.1.0

### Equivalent debuffs (Beta)

Track two alternative debuffs in one Buff icon or Tracking Bar. For example, when Expose Armor replaces Sunder Armor, the same slot switches to Expose Armor’s timer.

Choose **Track Aura From → Any Caster + Equivalents** on either spell in a pair. Your existing settings stay unchanged until you opt in.

- Sunder Armor and Expose Armor
- Thunder Clap and Hurricane’s slow on the enemy
- Frostbolt and Cone of Cold
- Hamstring (rank 3 only) and Piercing Howl

The timer, stacks, automatic name and icon follow the active debuff. Custom names and icons stay as you set them.

### Fix

- Removed an unwanted stack count from the centred Death Wish timer.

## 1.0.1

### Group buffs

Improved tracking for Battle Shout, Prayer of Fortitude and Gift of the Wild. If `/cdmdebuffs` lists one of these buffs as a target effect, select **Any Caster** again for that spell.

### Display & tracking fixes

- Buff bars now close gaps when a shared debuff expires or you switch targets.
- Centred bars no longer flicker or shift sideways when timers such as Reckless Swings appear or expire.
- Improved tracking for linked spell variants on Tracking Bars and fixed lingering glows.
- Tracking Bar commands now respect the lock while you edit specialisation overrides.

## 1.0.0

The first release of Shared Debuffs for WoW Forever lets you track buffs on yourself and debuffs on your target, even when another player casts them.

- Choose **Track Aura From → Any Caster** on a supported Buff icon or Tracking Bar. Sharing starts off and you can enable it spell by spell.
- See the remaining time and stack count for the active effect.
- Use individual Tracking Bars or group them so active bars close gaps as effects expire.
- Choose automatic spacing or keep Buff icons in fixed positions.
