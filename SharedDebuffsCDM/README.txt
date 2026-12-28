Shared Debuffs 1.3.1 | WoW Forever
Shared Debuffs for EllesmereUI CDM

Track debuffs on your target and buffs on yourself even when another
player applies or refreshes them. See timers and stacks on existing EllesmereUI CDM (EUI CDM)
icons and Tracking Bars. WoW selects one matching aura. Shared Debuffs
never adds together separate copies of a debuff.

Requires EllesmereUI and EllesmereUICooldownManager. Tested offline
with EUI CDM 10.2.5 and WoW Forever interface 16001. Selected compatibility
checks also cover EUI CDM 10.2.3.

CHANGES IN 1.3.1

- The Tracking Bar checklist stays open as you change sources. Each
  change applies immediately. Click outside the menu to close it.
- On Tracking Bars, choose Any Caster before enabling Equivalent Debuffs
  or Related Effects. Both options include your casts and your pet's.
- Tracking Bar options return to full brightness as soon as they unlock.
- Check Other Casters on standard icons to include other players.
  EUI CDM keeps tracking your casts. Tracking Bars use the native
  checklist where available. No saved choices need to be changed.

- Thunder Clap and Mortal Strike cooldowns now show My Casts and Other
  Casters directly under Shared Debuffs. Tick both to include everyone.
- EUI CDM means EllesmereUI's Cooldown Manager. Blizzard CDM refers
  to the game's underlying spell catalogue and viewer entries.
- Menus and reports now use the same tracking names. Existing choices
  carry over. My Casts Only and EUI CDM Default retain their own roles.
- Use /sdb summary for the Summary report. /sdb overview still works.
- Diagnostics uses full-width buttons. Detailed recording returns to
  Passive Mode when the timer ends. Stop Recording ends the session.
  Use /reload or log out to save the data to disk.

TRACKING STATUS

Tracking Active means the display is ready, even if the effect is absent.
Tracking Paused means a saved choice is temporarily inactive.
Waiting for Layout means the icon has no layout status yet.
Unavailable means tracking cannot currently be enabled for the spell.

COMMANDS & REPORTS

Type /sdb to open Commands & Reports. /cdmdebuffs also works. Click a
command on the left to add its reply to the same output. Reports show
the current state when you click the button or type the command.
Click Help at the bottom left for commands without a button. Type
/sdb help for the full command list in chat. Diagnostics help is
included when the optional recorder is loaded.

Drag to highlight the output, then press Ctrl+C. Use Select All to
highlight the whole visible result. Filter output searches the session
history. Clear empties it. The window keeps the latest 100 lines until
logout or reload. Drag its title to move it and press Escape to close.

  /sdb summary      Show Summary (versions, layout and icon status)
  /sdb cooldowns    Show Cooldowns & Utility
  /sdb buffs        Show shared Buff icons
  /sdb bars         Show Tracking Bar settings and conflicts
  /sdb messages     Open Commands & Reports

SPELL MENU HELP

Outside combat, open a spell menu on a Cooldowns, Utility or Buffs bar.
Hover over Shared Debuffs (Unavailable). If a submenu opens, hover
over Why unavailable? for the reason and a next step.
Hold Shift for technical details. If Blizzard hides the aura on a
cooldown (HideAura), look for that spell under Buffs. If listed,
add it there and check Other Casters under Shared Debuffs.

For unexpected spell or Blizzard CDM data, choose Generate Spell Report. Review the
selected text in Commands & Reports. Press Ctrl+C and paste it into a
GitHub issue or CurseForge comment using the address shown. Add the steps
that led to the problem. This report excludes earlier messages, character
names and profiles. Nothing is sent automatically. Use /sdb to return to
messages. If the whole menu is missing, use /sdb summary after opening
EUI CDM options to check the installed versions and menu status.

The optional Shared Debuffs Diagnostics addon adds capture and testing
commands to this window. See the Diagnostics guide for usage.

COOLDOWN SHARING (BETA)

War Stomp is supported. Concussion Blow can overlap across warriors,
so its saved cooldown choice is inactive. New options start off.

Choose Shared Debuffs > Other Casters on these native EUI CDM icons to see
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

On a Buff icon or an aura Tracking Bar choose Shared Debuffs >
Related Effects. Pick one of the following spells.

- Disarm or Riposte includes both, Chimera Shot - Scorpid and Mine!
- Hammer of Justice, Kidney Shot, Bash, Concussion Blow or War Stomp
  includes all five stuns.
- Taunt, Growl, Mocking Blow, Challenging Shout or
  Challenging Roar includes all five forced targeting effects, including
  every rank of Mocking Blow. This option starts off and applies only to
  Buff icons and single-aura Tracking Bars. Cooldowns stay native.

Effects can overlap. The game selects one timer. Another effect may
still be active when it ends. Use separate Any Caster slots for precise
chain timing. The selected bar name or custom label stays in place.
Existing grouped Disarm and Riposte aura choices keep their coverage.
Their cooldown icons now follow only the selected spell.

COOLDOWN ICONS

Right-click Sunder Armor, Disarm, Riposte or one of the spells above
in Cooldowns or Utility. Riposte and the new spells require Blizzard CDM to report
a target aura. Additional debuff timers have separate rules below.
Choose Shared Debuffs, enable Duration Text and target an enemy.
By default the upper-left number shows another caster's time. EUI CDM handles
your casts, spell cooldown, global cooldown, glows and spell availability.
Sunder's cooldown icon tracks Sunder Armor alone.

Clear Other Casters to stop sharing. Use My Casts Only if an entry loses
its aura eligibility. Buff icon and Tracking Bar choices are independent.
Use /sdb cooldowns for status.

COOLDOWN DISPLAY OPTIONS (BETA)

Right-click the spell and open Shared Debuffs.
Check a source or hover over Timer Priority (Beta) for timer choices.
Select an option to apply it immediately. Click outside to close.
Spells without timer priority show the source choices directly.

- Sunder Armor - Check Show Stacks to put the target's stack count
  at the bottom right. It follows My Casts Only or Any Caster and works
  with Duration Text off. The game formats the count as on Buff icons.
  Uncheck Show Stacks to remove it. Expose Armor never counts as Sunder.
- Spells with a cooldown - Choose Timer Priority (Beta) for this spell. This
  applies to the extra timer only. Selecting a position never enables
  tracking. All ranks share the same preference on this character.

Separate Timers (default) keeps the debuff in the upper left.
Cooldown Priority moves it to the normal timer position when ready.
Debuff Priority reserves the main position for the debuff. While the
spell is cooling down, EUI CDM hides its countdown number and Shared Debuffs
shows the cooldown in the upper left until it ends, even if the debuff
expires first. Keep your usual Duration Text settings. The original
swipe and glows continue. While waiting for EUI CDM to hide the number, or
if the game restricts the required data, the timers stay separate.

ADDITIONAL DEBUFF TRACKING (BETA)

Right-click the native spell in Cooldowns or Utility outside combat.
Enable Duration Text. Open Shared Debuffs and check the sources you want.
Leave all sources unchecked for EUI CDM Default. Timer Priority is separate.

- Thunder Clap and Mortal Strike offer My Casts and Other Casters.
  Check both for Any Caster. Other Casters excludes you and your pet.
  The game selects one timer for the matching spell across ranks.
  Thunder Clap does not borrow Hurricane's timer.
- Stormstrike and Blast Wave offer My Casts only.
  Stormstrikes can overlap. Blast Wave needs more multiplayer testing.

The extra number tracks your enemy target. EUI CDM keeps
the normal cooldown, swipe and glows. If the native viewer stops hiding
aura duration, the extra timer pauses. Use EUI CDM Default to clear a paused
choice. Previously saved Thunder Clap cooldown settings do not opt you
in. Buff icons and Tracking Bars keep their own settings.

CHANGES IN 1.1.1

- Cooldown bars no longer pause or reset aura tracking for the same spell.
- Personal glows return when you recast a buff during combat.
- Death Wish, Reckless Swings and Arcane Blast keep their EUI CDM timers.
  Old sharing choices for these timers are ignored. You can clear them
  with My Casts Only.
- A group with overlapping aura filters stays under EUI CDM control. Remove
  duplicate ranks from the group to resume sharing.
- A separate personal icon on the Buffs row keeps its spell even while
  inactive. A paired icon will not take over that spell.
- Open icon menus respect the spec override edit lock.
- Loading screens and UI scale changes no longer retry failed bindings.

CHANGES IN 1.1.0

- Added Any Caster + Equivalents (Beta) for four debuff pairs.
  It starts off. Existing tracking choices stay the same.
- Fixed an unwanted stack count on the centred Death Wish timer.

EQUIVALENT DEBUFFS (BETA)

Check Shared Debuffs > Equivalent Debuffs on a Buff icon or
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
Clear Equivalent Debuffs to keep sharing just the original ability.

If the other spell has its own icon on the same row, the icons track
separately. Another enabled aura Tracking Bar for the other spell blocks
the paired choice. A paired bar can share a group with other Target bars.

CHANGES IN 1.0.1

- Fixed gaps in EUI CDM buff bars when a shared debuff expires or you switch
  targets.
- Fixed a brief flicker and a sideways shift on centred bars when timers
  such as Reckless Swings appear or expire.
- Improved tracking for Battle Shout, Prayer of Fortitude and Gift of
  the Wild, plus linked spell variants on Tracking Bars.
- Fixed glow cleanup and made Tracking Bar commands respect the lock
  while editing spec overrides.

If you already use Any Caster for one of those three group buffs and
/sdb buffs lists it as a target effect, toggle Other Casters off and on for
that spell.

FIRST RELEASE - 1.0.0

- Choose Shared Debuffs on Buffs bar icons and individual or grouped
  Tracking Bars. Sharing starts off for new installations.
- Track debuffs on your target or supported buffs on yourself.
- Grouped bars close gaps when auras expire. Hover over the amber dot
  beside Shared Debuffs for help with source or visibility conflicts.

INSTALL OR UPDATE

1. Close WoW. Keep EllesmereUI and its Cooldown Manager installed.
2. Extract SharedDebuffsCDM-1.3.1.zip into _forever_\Interface\AddOns.
   Check that SharedDebuffsCDM\SharedDebuffsCDM.toc is directly under
   AddOns. To upgrade, replace only the SharedDebuffsCDM folder.
   Leave your WTF folder intact to keep saved choices.
3. Enable Shared Debuffs for EllesmereUI CDM at character selection.
   Configure sharing outside combat. Close EUI CDM options to see live auras.

To roll back, close WoW and restore the addon folder from the previous
stable release SharedDebuffsCDM-1.3.0.zip.

If you need to roll back further to 1.0.1, first switch
paired Tracking Bars to Any Caster (Target) in each profile and spec you
changed. Otherwise those bars revert to EUI CDM Default in 1.0.1. Paired icons
track the configured spell only in 1.0.1. Close WoW and replace the
addon folder with the copy from SharedDebuffsCDM-1.0.1.zip.
To uninstall, close WoW and remove only the SharedDebuffsCDM folder.

If you used the old personal build that patched EUI CDM, follow its Restore
instructions before installing. Never restore old files over a newer EUI CDM.
Disable EllesmereUI_SharedDebuffs. Shared Debuffs pauses if it is loaded.

EUI CDM ICONS

Right-click an existing icon in the EUI CDM Buffs bar preview. Choose
Shared Debuffs > Other Casters to enable sharing. Clear it to return
control to EUI CDM. Show When Missing pauses sharing on that icon.
A Custom Spell needs the real aura ID, no manual timer and an eligible
horizontal row. Choose Any Caster (Target) for an enemy debuff or
Any Caster (Player) for a buff on you. Clear the selected source to reset it.
Existing supported Buff Glow, stack and Bar Glows rules apply to icons.
Icon choices are saved per character and carry across profiles and specs.
Automatic Layout can redraw the whole row to close gaps. Standard icons
you leave on My Casts Only still track your own casts. Redrawn icons have
no hover tooltips, so the mouse can pass through them. Unsupported rows
can fall back to Fixed Layout.

  /sdb         Open Commands & Reports
  /sdb auto    Automatic Layout - Compact eligible icon rows and retry failed layouts
  /sdb fixed   Fixed Layout - Keep icon slots even while a debuff is absent
  /sdb reset   Clear icon choices and layout only

TRACKING BARS

Outside combat, open EUI CDM > Tracking Bars and select an individual bar
under Currently Editing. Find Shared Debuffs in the left column of
Display, directly below Visibility. Hover over an option for details.
Known enemy debuffs and group buffs show Any Caster for the relevant
unit. When both units are available, choose Target or Player explicitly.

  EUI CDM Default      Clear all checkboxes to return control
  Any Caster (Target)  Show the matching debuff on your current enemy
  Other Casters Only   Exclude your own and your pet's debuffs on that enemy
  Any Caster (Player)  Show the matching buff on yourself
  Equivalent Debuffs   Follow a supported pair on the enemy
  Related Effects      Show one disarm, stun or taunt

Close options to see real auras. The options preview remains EUI CDM's own.
Opacity edits reuse the existing bar. Fill and background colours update
in place when AuraKit permits it. During combat, colour and smoothing
changes wait until combat ends. If a repaint is restricted outside combat,
the addon creates a replacement display. Smooth Bars > Buffs applies to
duration and stack fills across the profile.

Shared timers show seconds without a suffix, for example 27. In the
Duration Text cog, turn on Decimals to show tenths such as 4.9 below
Decimal Threshold (1 to 120 seconds, default 5). If the client refuses
custom formatting, the timer falls back to the available engine format.

Other Casters Only tracks the selected debuff, including matching ranks.
It excludes you and your pet. Other sources, including other pets, can
still count. To use Equivalent Debuffs or Related Effects, switch from
Other Casters Only to Any Caster first. If both units appear, choose
Any Caster (Target). These options include your casts and your pet's.

When sharing is selected, visibility, stack threshold colors, the
icon divider and unsupported fill and border effects are
locked. Hover for details. Audio actions are hidden on the bar list.
Clear all checkboxes under Shared Debuffs to edit those settings.
On older dropdowns, choose EUI CDM Default. Stack Based Bar and Enable
Max Stacks remain available. If Shared Debuffs is disabled, hover over
it and resolve the conflict before trying again.

Commands are still available. Replace 1 with the current bar number.

  /sdb bars           List numbers, sources and limitations
  /sdb bar 1 target   Track a debuff on the current enemy
  /sdb bar 1 others   Exclude your own and your pet's target debuffs
  /sdb bar 1 equivalent   Track a pair or related effects on the enemy
  /sdb bar 1 player   Track a buff on yourself
  /sdb bar 1 default  Return the bar to EUI CDM

Choices follow the spell ID within this character, EUI CDM profile and spec. Reusing
the spell can reactivate the choice. Clear it before deleting the bar.

Use one aura per bar with a unique spell ID, Hide When Inactive on,
and Always or In Combat visibility. Cooldowns, presets, native timers, gain
and loss sounds, extra visibility rules and stack color thresholds are
unsupported. The bar list explains when EUI CDM keeps control. An invalid
aura ID or the wrong source can show nothing. Use default to undo it.

GROUPED TRACKING BARS

1. Group the bars in EUI CDM as usual. Use matching dimensions, scale and
   visibility. Keep Hide When Inactive on for each enabled member.
2. Choose a source for each enabled member. Keep the group on one unit.
   All enemy tracking choices can share a group, including Other Casters Only.
   Group settings do not have a source dropdown.
3. Close options and run /sdb bars. EUI CDM can renumber bars when
   their order changes. Each member should report Tracking Active. EUI CDM keeps
   control until all enabled members support sharing and use the same
   source. Setting one to default returns the entire group to EUI CDM.
   The other members retain their choices. To correct mismatched visibility,
   clear all Shared Debuffs checkboxes on the bar you need to edit, match
   Visibility to the rest of the group, then reselect the shared source.

The first enabled bar supplies the origin. Active auras compact in EUI CDM
order with the group's spacing and direction. Other UI elements anchored
to the moving edge still follow EUI CDM's native size and can overlap a
shared group. Keep that edge clear.

If EUI CDM cannot report a position, native bars keep control. Initial placement
gets up to three automatic retries. Previously shared bars retry once.
After that, moving or resizing the first enabled bar or rebuilding the
bars can restore sharing. New displays wait for combat to end. While EUI CDM
has control you may see only your own casts.

The companion uses EUI CDM's position, size, opacity, basic colors, text,
texture and icon settings. Advanced artwork, gradients, glows, fades
and timer formatting may differ. EUI CDM draws its own editing previews.
An internal EUI CDM frame opacity field hides the original display while
sharing is active. Updates can change this behavior. This integration
uses private functions and is unofficial.

TROUBLESHOOTING

- If a bar is missing after switching profiles, check that it exists in
  the active EUI CDM profile. Close options and run /sdb bars outside
  combat to see which bars are shared.
- If group sizes or scales differ, EUI CDM keeps control until they match.
  New displays wait for combat to end. If a display fails to start,
  clear all Shared Debuffs checkboxes and reselect the shared source.
- When reporting a problem, include the Shared Debuffs and EUI CDM versions,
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
