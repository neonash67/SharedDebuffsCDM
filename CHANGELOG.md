# Changelog

## 1.3.1

Choose whose casts to track directly under **Shared Debuffs**. Your existing settings carry over.

### Buffs & Cooldowns

- On standard icons, tick **Other Casters** to include other players alongside your own casts.
- On **Thunder Clap** and **Mortal Strike** cooldowns, tick **My Casts**, **Other Casters** or both. Clear both to restore **EUI CDM Default**. Your **Timer Priority** setting stays the same.
- On Buff icons, tick **Equivalent Debuffs** or **Related Effects** to include matching effects from any caster.

### Tracking Bars

- Open **Display → Shared Debuffs**. The checklist stays open while you make changes. Clear all boxes to restore **EUI CDM Default**.
- **Other Casters Only** excludes you and your pet. Switch to **Any Caster** to unlock **Equivalent Debuffs** or **Related Effects**.

### Commands & Reports

- Type `/sdb summary` for a quick overview. `/sdb overview` still works.
- If a spell is unavailable, hover for an explanation or choose **Generate Spell Report** where available.

## 1.3.0

See when your ability is ready and how long the debuff will last on the same Cooldown icon. New tracking options start off. Right-click a supported icon and open **Shared Debuffs** to get started.

### Cooldowns & Utility (Beta)

- Under **Timer Priority**, choose **Separate Timers** (default), **Cooldown Priority** to put the cooldown first until it finishes, or **Debuff Priority** to keep the debuff in the main position.
- **Sunder Armor** can now show stacks in the bottom-right corner. Enable **Show Stacks** and choose **Any Caster** to include stacks from other warriors.
- **Additional Debuff Tracking (Beta)** — For **Thunder Clap** and **Mortal Strike**, enable **Duration Text** and open **Aura Tracking**. Select **Track My Debuffs (Extended)**, **Track Other Players' Debuffs** or both for **Any Caster**. **Blast Wave** and **Stormstrike** support your own debuffs only.
- **War Stomp** now supports **Shared Tracking**. **Disarm** and **Riposte** each track only the selected spell on Cooldown icons. **Concussion Blow** sharing is disabled on Cooldown icons because casts can overlap.

### Buffs & Tracking Bars

Choose **Any Caster + Related Effects** (Beta) to follow one active effect from a group in a single slot. If effects overlap, the game picks one timer.

- **Disarms** — Disarm, Riposte, Chimera Shot – Scorpid and the pet ability Mine!
- **Stuns** — Hammer of Justice, Kidney Shot, Bash, Concussion Blow and War Stomp.
- **Taunts** — Taunt, Growl, Mocking Blow, Challenging Shout and Challenging Roar.

On Tracking Bars, **Other Casters Only** (labelled **Other Players Only** in 1.3.0) excludes debuffs from you and your pet. Under **Duration Text**, choose when to show tenths of a second. Whole seconds now appear without the “s” suffix.

### Help & compatibility

- Type `/sdb` for **Commands & Reports**. If tracking is unavailable, hover over the menu for an explanation. Hold **Shift** for details or select **Report Spell Issue** (the **Generate Spell Report** action in 1.3.0) where available. Press Ctrl+C to copy the report.
- Updated cooldown overflow and specialisation visibility for EllesmereUI 10.2.5.

## 1.2.0

You can now see another player’s debuff timer on supported **Cooldowns** and **Utility** icons (Beta). For **Aura Tracking**, right-click an icon and choose **Track Aura From → Any Caster** in 1.2.0. Sharing starts off and your existing settings carry over.

### Supported spells

- **Druid** — Faerie Fire (caster ranks) and Bash.
- **Hunter** — Concussive Shot and Scare Beast.
- **Mage** — Cone of Cold and Frost Nova.
- **Paladin** — Hammer of Justice, Repentance and Turn Undead.
- **Rogue** — Riposte, Expose Armor and Gouge.
- **Shaman** — Frost Shock.
- **Warrior** — Sunder Armor, Disarm and Concussion Blow.

EUI CDM still handles your own casts, cooldowns, global cooldown and glows. Judgement and Thunder Clap keep their usual cooldown displays. Buffs and Tracking Bars have separate settings.

### Disarm & Riposte

Choose **Any Caster + Equivalents** (Beta) on Disarm or Riposte to follow either spell, Chimera Shot – Scorpid or the pet ability Mine! in one slot. Choose **Any Caster** to track just the selected spell.

## 1.1.1

### Tracking fixes

- Adding a spell to a Cooldown bar no longer resets or pauses its Aura Tracking.
- Personal glows return when you recast a buff in combat. A paired icon can no longer take over a spell that has its own inactive icon on the same row.
- Death Wish, Reckless Swings and Arcane Blast keep their EUI CDM timers. To clear an old sharing choice, select **My Casts Only**.

### Tracking Bars & settings

- EUI CDM takes over a group when two bars track overlapping spell ranks. Remove the duplicate ranks to resume sharing.
- Open icon menus now respect the lock while you edit specialisation overrides.
- Loading screens and UI scale changes no longer trigger repeated attempts to reconnect a Tracking Bar that failed to initialise.

## 1.1.0

### Equivalent Debuffs (Beta)

Track two alternative debuffs in one Buff icon or Tracking Bar. For example, when Expose Armor replaces Sunder Armor, the same slot switches to Expose Armor’s timer.

For **Aura Tracking**, choose **Track Aura From → Any Caster + Equivalents** on either spell in a pair. Your existing settings stay unchanged until you opt in.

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

- With **Automatic Layout**, Buff icons now close gaps when a shared debuff expires or you switch targets.
- Centred bars no longer flicker or shift sideways when timers such as Reckless Swings appear or expire.
- Improved tracking for linked spell variants on Tracking Bars and fixed lingering glows.
- Tracking Bar commands now respect the lock while you edit specialisation overrides.

## 1.0.0

The first release of Shared Debuffs for WoW Forever lets you track buffs on yourself and debuffs on your target, even when another player casts them.

- For **Aura Tracking**, choose **Track Aura From → Any Caster** on a supported Buff icon or Tracking Bar. Sharing starts off and you can enable it spell by spell.
- See the remaining time and stack count for the active effect.
- Use individual Tracking Bars or group them so active bars close gaps as effects expire.
- Choose **Automatic Layout** to close gaps or **Fixed Layout** to keep Buff icons in place.
