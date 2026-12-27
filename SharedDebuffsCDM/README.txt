Shared Debuffs 1.3.0 | WoW Forever
Shared Debuffs for EllesmereUI CDM

Track debuffs on your target and buffs on yourself even when another
player applies or refreshes them. See timers and stacks on existing CDM
icons and Tracking Bars. WoW selects one matching aura. Shared Debuffs
never adds together separate copies of a debuff.

Requires EllesmereUI and EllesmereUICooldownManager. Tested offline
with CDM 10.2.5 and WoW Forever interface 16001. Selected compatibility
checks also cover CDM 10.2.3.

COMMAND WINDOW

Type /sdb to open the command window. /cdmdebuffs also works. Click a
command on the left to add its reply to the same output. Reports show
the current state when you click the button or type the command.
Click Help at the bottom left for commands without a button. Type
/sdb help for the full command list in chat. Diagnostics help is
included when the optional recorder is loaded.

Drag to highlight the output, then press Ctrl+C. Use Select all to
highlight the whole visible result. Filter output searches the session
history. Clear empties it. The window keeps the latest 100 lines until
logout or reload. Drag its title to move it and press Escape to close.

  /sdb overview     Show versions, layout and icon status
  /sdb cooldowns    Show shared Cooldowns and Utility icons
  /sdb buffs        Show shared Buffs icons
  /sdb bars         Show Tracking Bar settings and conflicts
  /sdb messages     Open the command window

SPELL MENU HELP

Outside combat, open a spell menu on a Cooldowns, Utility or Buffs bar.
Hover over Shared Debuffs (Unavailable). If a submenu opens, hover
over Why unavailable? for the reason and a next step.
Hold Shift for technical details. If Blizzard hides the aura on a
cooldown (HideAura), look for that spell under Buffs. If listed,
add it there and choose Shared Debuffs > Any Caster.

For unexpected spell or CDM data, choose Report Spell Issue. Review the
selected text in the command window. Press Ctrl+C and paste it into a
GitHub issue or CurseForge comment using the address shown. Add the steps
that led to the problem. This report excludes earlier messages, character
names and profiles. Nothing is sent automatically. Use /sdb to return to
messages. If the whole menu is missing, use /sdb overview after opening
CDM options to check the installed versions and menu status.

The optional Shared Debuffs Diagnostics addon adds capture and testing
commands to this window. See the Diagnostics guide for usage.

COOLDOWN SHARING (BETA)

War Stomp is supported. Concussion Blow can overlap across warriors,
so its saved cooldown choice is inactive. New options start off.

Choose Shared Debuffs > Any Caster on these native CDM icons to see
another player's remaining debuff time on your selected enemy.

- Druid - Faerie Fire and Bash
- Hunter - Concussive Shot and Scare Beast
- Mage - Cone of Cold and Frost Nova
- Paladin - Hammer of Justice, Repentance and Turn Undead
- Rogue - Expose Armor and Gouge
- Shaman - Frost Shock
- Tauren - War Stomp

Each cooldown follows only ranks of that spell. Expose Armor ignores
Sunder Armor and Cone of Cold ignores Frostbolt on cooldown icons.
Buffs and Tracking Bars keep their separate choices.

RELATED EFFECTS (BETA)

On a Buffs icon or an aura Tracking Bar choose Shared Debuffs >
Any Caster + Related Effects. Pick one of the following spells.

- Disarm or Riposte includes both, Chimera Shot - Scorpid and Mine!
- Hammer of Justice, Kidney Shot, Bash, Concussion Blow or War Stomp
  includes all five stuns.
- Taunt, Growl, Mocking Blow, Challenging Shout or
  Challenging Roar includes all five forced targeting effects, including
  every rank of Mocking Blow. This option starts off and applies only to
  Buffs icons and single-aura Tracking Bars. Cooldowns stay native.

Effects can overlap. The game selects one timer. Another effect may
still be active when it ends. Use separate Any Caster slots for precise
chain timing. The selected bar name or custom label stays in place.
Existing grouped Disarm and Riposte aura choices keep their coverage.
Their cooldown icons now follow only the selected spell.

COOLDOWN ICONS

Right-click Sunder Armor, Disarm, Riposte or one of the spells above
in Cooldowns or Utility. Riposte and the new spells require CDM to report
a target aura. Extended timers have separate rules below.
Choose Shared Debuffs, enable Duration Text and target an enemy.
By default the upper-left number shows another caster's time. CDM handles
your casts, spell cooldown, global cooldown, glows and spell availability.
Sunder's cooldown icon tracks Sunder Armor alone.

Choose My Casts Only to stop sharing, even when a saved entry loses
its aura eligibility. Buffs icon and Tracking Bar choices are independent.
Use /sdb cooldowns for status.

COOLDOWN DISPLAY OPTIONS (BETA)

Right-click the spell and open Shared Debuffs (formerly Track Aura From).
Hover over Aura Tracking or Timer Priority to open its choices.
Select an option to apply it immediately. Click outside to close.
Spells without timer priority show the source choices directly.

- Sunder Armor - Check Show Stacks to put the target's stack count
  at the bottom right. It follows My Casts Only or Any Caster and works
  with Duration Text off. The game formats the count as on Buffs icons.
  Uncheck Show Stacks to remove it. Expose Armor never counts as Sunder.
- Spells with a cooldown - Choose Timer Priority for this spell. This
  applies to the extra timer only. Selecting a position never enables
  tracking. All ranks share the same preference on this character.

Separate Timers (default) keeps the debuff in the upper left.
Cooldown Priority moves it to the normal timer position when ready.
Debuff Priority reserves the main position for the debuff. While the
spell is cooling down, CDM hides its countdown number and Shared Debuffs
shows the cooldown in the upper left until it ends, even if the debuff
expires first. Keep your usual Duration Text settings. The original
swipe and glows continue. While waiting for CDM to hide the number, or
if the game restricts the required data, the timers stay separate.

EXTENDED DURATION (BETA)

Right-click the native spell in Cooldowns or Utility outside combat.
Open Shared Debuffs, enable Duration Text and select the sources you
want. The checkboxes start off. Uncheck both to return to CDM alone.

- Thunder Clap and Mortal Strike offer Track My Debuffs (Extended)
  and Track Other Players' Debuffs. Choose either or both. The game
  selects one timer for the matching spell, including its other ranks.
  Thunder Clap does not borrow Hurricane's timer.
- Stormstrike and Blast Wave offer Track My Debuffs (Extended) only.
  Stormstrikes can overlap. Blast Wave needs more multiplayer testing.

The extra number tracks your enemy target. CDM keeps
the normal cooldown, swipe and glows. If the native viewer stops hiding
aura duration, the extra timer pauses. Use CDM Default to clear a paused
choice. Previously saved Thunder Clap cooldown settings do not opt you
in. Buffs icons and Tracking Bars keep their own settings.

CHANGES IN 1.1.1

- Cooldown bars no longer pause or reset aura tracking for the same spell.
- Personal glows return when you recast a buff during combat.
- Death Wish, Reckless Swings and Arcane Blast keep their CDM timers.
  Old sharing choices for these timers are ignored. You can clear them
  with My Casts Only.
- A group with overlapping aura filters stays under CDM control. Remove
  duplicate ranks from the group to resume sharing.
- A separate personal icon on the Buffs row keeps its spell even while
  inactive. A paired icon will not take over that spell.
- Open icon menus respect the spec override edit lock.
- Loading screens and UI scale changes no longer retry failed bindings.

CHANGES IN 1.1.0

- Added beta Any Caster + Equivalents for four debuff pairs.
  It starts off. Existing tracking choices stay the same.
- Fixed an unwanted stack count on the centred Death Wish timer.

EQUIVALENT DEBUFFS (BETA)

Choose Shared Debuffs > Any Caster + Equivalents on a Buffs icon or
Tracking Bar to follow either debuff in one slot. These pairs work in
both directions.

- Sunder Armor and Expose Armor
- Thunder Clap and Hurricane (the slow on your enemy)
- Frostbolt and Cone of Cold
- Hamstring (rank 3 only) and Piercing Howl

On Frost Shock, Equivalents also includes Hamstring rank 3. Starting
from Hamstring keeps the Piercing Howl pair. The three are never merged.

The active debuff supplies the timer and stacks. Automatic bar names and
icons follow that debuff. Custom names and icon overrides stay as set.
Spell-specific glow rules still refer to the spell you configured.
Select ordinary Any Caster to go back to tracking a single ability.

If the other spell has its own icon on the same row, the icons track
separately. Another enabled aura Tracking Bar for the other spell blocks
the paired choice. A paired bar can share a group with other Target bars.

CHANGES IN 1.0.1

- Fixed gaps in CDM buff bars when a shared debuff expires or you switch
  targets.
- Fixed a brief flicker and a sideways shift on centred bars when timers
  such as Reckless Swings appear or expire.
- Improved tracking for Battle Shout, Prayer of Fortitude and Gift of
  the Wild, plus linked spell variants on Tracking Bars.
- Fixed glow cleanup and made Tracking Bar commands respect the lock
  while editing spec overrides.

If you already use Any Caster for one of those three group buffs and
/sdb buffs lists it as a target effect, select Any Caster again for
that spell.

FIRST RELEASE - 1.0.0

- Choose Shared Debuffs on Buffs bar icons and individual or grouped
  Tracking Bars. Sharing starts off for new installations.
- Track debuffs on your target or supported buffs on yourself.
- Grouped bars close gaps when auras expire. Hover over the amber dot
  beside Shared Debuffs for help with source or visibility conflicts.

INSTALL OR UPDATE

1. Close WoW. Keep EllesmereUI and its Cooldown Manager installed.
2. Extract SharedDebuffsCDM-1.3.0.zip into _forever_\Interface\AddOns.
   Check that SharedDebuffsCDM\SharedDebuffsCDM.toc is directly under
   AddOns. To upgrade, replace only the SharedDebuffsCDM folder.
   Leave your WTF folder intact to keep saved choices.
3. Enable Shared Debuffs for EllesmereUI CDM at character selection.
   Configure sharing outside combat. Close CDM options to see live auras.

To roll back, close WoW and restore the addon folder from the previous
stable release SharedDebuffsCDM-1.2.0.zip.
Upgrading from 1.1.1 keeps your saved choices. To roll back, close WoW
and replace the addon folder with the copy from SharedDebuffsCDM-1.1.1.zip.

If you need to roll back further to 1.0.1, first switch
paired Tracking Bars to Any Caster (Target) in each profile and spec you
changed. Otherwise those bars revert to CDM Default in 1.0.1. Paired icons
track the configured spell only in 1.0.1. Close WoW and replace the
addon folder with the copy from SharedDebuffsCDM-1.0.1.zip.
To uninstall, close WoW and remove only the SharedDebuffsCDM folder.

If you used the old personal build that patched CDM, follow its Restore
instructions before installing. Never restore old files over a newer CDM.
Disable EllesmereUI_SharedDebuffs. Shared Debuffs pauses if it is loaded.

CDM ICONS

Right-click an existing icon in the CDM Buffs bar preview. Choose
Shared Debuffs > Any Caster for the desired aura. My Casts Only
returns control to CDM. Show When Missing pauses sharing on that icon.
A custom spell needs the real aura ID, no manual
timer and an eligible horizontal row. Use CDM Default to clear it.
Existing supported Buff Glow, stack and Bar Glows rules apply to icons.
Icon choices are saved per character and carry across profiles and specs.
Automatic layout can redraw the whole row to close gaps. Standard icons
you leave on My Casts Only still track your own casts. Redrawn icons have
no hover tooltips, so the mouse can pass through them. Unsupported rows
can fall back to fixed slots.

  /sdb         Open the command window
  /sdb auto    Compact eligible icon rows and retry failed layouts
  /sdb fixed   Keep icon slots even while a debuff is absent
  /sdb reset   Clear icon choices and layout only

TRACKING BARS

Outside combat, open CDM > Tracking Bars and select an individual bar
under Currently Editing. Find Shared Debuffs in the left column of
Display, directly below Visibility.

  CDM Default          Return control to EllesmereUI
  Any Caster (Target)  Show the matching debuff on your current enemy
  Other Players Only   Exclude your own and your pet's debuffs on that enemy
  Any Caster (Player)  Show the matching buff on yourself
  Any Caster + Equivalents  Follow a supported pair on the enemy
  Any Caster + Related Effects  Show one matching disarm or stun

Close options to see real auras. The options preview remains CDM's own.
Opacity edits reuse the existing bar. Fill and background colours update
in place when AuraKit permits it. During combat, colour and smoothing
changes wait until combat ends. If a repaint is restricted outside combat,
the addon creates a replacement display. Smooth Bars > Buffs applies to
duration and stack fills across the profile.

Shared timers show seconds without a suffix, for example 27. In the
Duration Text cog, turn on Decimals to show tenths such as 4.9 below
Decimal Threshold (1 to 120 seconds, default 5). If the client refuses
custom formatting, the timer falls back to the available engine format.

Other Players Only tracks the selected debuff, including matching ranks.
It excludes you and your pet. Other sources, including other pets, can
still count. Choose Any Caster + Related Effects separately to follow a
group of disarms or stuns from any caster.

When sharing is selected, visibility, stack threshold colors, the
icon divider and unsupported fill and border effects are
locked. Hover for details. Audio actions are hidden on the bar list.
Switch to CDM Default to edit those settings. Stack Based Bar and Enable
Max Stacks remain available. If Shared Debuffs is disabled, hover over
it and resolve the conflict before trying again.

Commands are still available. Replace 1 with the current bar number.

  /sdb bars           List numbers, sources and limitations
  /sdb bar 1 target   Track a debuff on the current enemy
  /sdb bar 1 others   Exclude your own and your pet's target debuffs
  /sdb bar 1 equivalent   Track a pair or related effects on the enemy
  /sdb bar 1 player   Track a buff on yourself
  /sdb bar 1 default  Return the bar to CDM

Choices follow the spell ID within this character, CDM profile and spec. Reusing
the spell can reactivate the choice. Clear it before deleting the bar.

Use one aura per bar with a unique spell ID, Hide When Inactive on,
and Always or In Combat visibility. Cooldowns, presets, native timers, gain
and loss sounds, extra visibility rules and stack color thresholds are
unsupported. The bar list explains when CDM keeps control. An invalid
aura ID or the wrong source can show nothing. Use default to undo it.

GROUPED TRACKING BARS

1. Group the bars in CDM as usual. Use matching dimensions, scale and
   visibility. Keep Hide When Inactive on for each enabled member.
2. Choose a source for each enabled member. Keep the group on one unit.
   All enemy tracking choices can share a group, including Other Players Only.
   Group settings do not have a source dropdown.
3. Close options and run /sdb bars. CDM can renumber bars when
   their order changes. Each member should report shared. CDM keeps
   control until all enabled members support sharing and use the same
   source. Setting one to default returns the entire group to CDM.
   The other members retain their choices. To correct mismatched visibility,
   set Shared Debuffs to CDM Default on the bar you need to edit, match
   Visibility to the rest of the group, then reselect the shared source.

The first enabled bar supplies the origin. Active auras compact in CDM
order with the group's spacing and direction. Other UI elements anchored
to the moving edge still follow CDM's native size and can overlap a
shared group. Keep that edge clear.

If CDM cannot report a position, native bars keep control. Initial placement
gets up to three automatic retries. Previously shared bars retry once.
After that, moving or resizing the first enabled bar or rebuilding the
bars can restore sharing. New displays wait for combat to end. While CDM
has control you may see only your own casts.

The companion uses CDM's position, size, opacity, basic colors, text,
texture and icon settings. Advanced artwork, gradients, glows, fades
and timer formatting may differ. CDM draws its own editing previews.
An internal CDM frame opacity field hides the original display while
sharing is active. Updates can change this behavior. This integration
uses private functions and is unofficial.

TROUBLESHOOTING

- If a bar is missing after switching profiles, check that it exists in
  the active CDM profile. Close options and run /sdb bars outside
  combat to see which bars are shared.
- If group sizes or scales differ, CDM keeps control until they match.
  New displays wait for combat to end. If a display fails to start,
  switch Shared Debuffs to CDM Default and reselect the shared source.
- When reporting a problem, include the Shared Debuffs and CDM versions,
  spell, display type, what happened and any first Lua error.

CREDITS AND LICENSE

Shared Debuffs is an unofficial companion. EllesmereUI and its Cooldown
Manager are separate addons. Shared Debuffs uses artwork from your
installed copy of EllesmereUI and the game.

RankData.lua contains 738 spell IDs across 153 spell families and nine
classes. We grouped the IDs and classified enemy effects and group buffs
using World of Warcraft Forever 1.60.1.71542 data from Blizzard Entertainment,
accessed through Wago Tools (https://wago.tools/). The addon works
without connecting to Wago Tools.

The MIT License below covers our original code and documentation.
Third-party game data, artwork, software and trademarks remain subject
to their respective owners' rights.

MIT License

Copyright (c) 2026 Shared Debuffs contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
