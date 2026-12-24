Shared Debuffs 1.0.1 | WoW Forever
Shared Debuffs for EllesmereUI CDM

Track debuffs on your target and buffs on yourself even when another
player applies or refreshes them. See timers and stacks on existing CDM
icons and Tracking Bars. WoW selects one matching aura. Shared Debuffs
never adds together separate copies of a debuff.

Requires EllesmereUI and EllesmereUICooldownManager. Tested offline
with CDM 10.2.3 and WoW Forever interface 16001.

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
/cdmdebuffs lists it as a target effect, select Any Caster again for
that spell.

FIRST RELEASE - 1.0.0

- Choose Track Aura From on Buffs bar icons and individual or grouped
  Tracking Bars. Sharing starts off for new installations.
- Track debuffs on your target or supported buffs on yourself.
- Grouped bars close gaps when auras expire. Hover over the amber dot
  beside Track Aura From for help with source or visibility conflicts.

INSTALL OR UPDATE

1. Close WoW. Keep EllesmereUI and its Cooldown Manager installed.
2. Extract SharedDebuffsCDM-1.0.1.zip into _forever_\Interface\AddOns.
   Check that SharedDebuffsCDM\SharedDebuffsCDM.toc is directly under
   AddOns. To upgrade, replace only the SharedDebuffsCDM folder.
   Leave your WTF folder intact to keep saved choices.
3. Enable Shared Debuffs for EllesmereUI CDM at character selection.
   Configure sharing outside combat. Close CDM options to see live auras.

Upgrading from 1.0.0 keeps your saved choices. To roll back, close WoW
and replace the addon folder with the copy from SharedDebuffsCDM-1.0.0.zip.
To uninstall, close WoW and remove only the SharedDebuffsCDM folder.

If you used the old personal build that patched CDM, follow its Restore
instructions before installing. Never restore old files over a newer CDM.
Disable EllesmereUI_SharedDebuffs. Shared Debuffs pauses if it is loaded.

CDM ICONS

Right-click an existing icon in the CDM Buffs bar preview. Choose Track
Aura From and select Any Caster for the desired aura. My Casts Only
returns control to CDM. Show When Missing pauses sharing on that icon.
A custom spell needs the real aura ID, no manual
timer and an eligible horizontal row. Use CDM Default to clear it.
Existing supported Buff Glow, stack and Bar Glows rules apply to icons.
Icon choices are saved per character and carry across profiles and specs.
Automatic layout can redraw the whole row to close gaps. Standard icons
you leave on My Casts Only still track your own casts. Redrawn icons have
no hover tooltips, so the mouse can pass through them. Unsupported rows
can fall back to fixed slots.

  /cdmdebuffs         Show status
  /cdmdebuffs auto    Compact eligible icon rows and retry failed layouts
  /cdmdebuffs fixed   Keep icon slots even while a debuff is absent
  /cdmdebuffs reset   Clear icon choices and layout only

TRACKING BARS

Outside combat, open CDM > Tracking Bars and select an individual bar
under Currently Editing. Find Track Aura From in the left column of
Display, directly below Visibility.

  CDM Default          Return control to EllesmereUI
  Any Caster (Target)  Show the matching debuff on your current enemy
  Any Caster (Player)  Show the matching buff on yourself

Close options to see real auras. The options preview remains CDM's own.
Opacity edits reuse the existing bar. Fill and background colours update
in place when AuraKit permits it. During combat, colour and smoothing
changes wait until combat ends. If a repaint is restricted outside combat,
the addon creates a replacement display. Smooth Bars > Buffs applies to
duration and stack fills across the profile.
When sharing is selected, visibility, stack threshold colors, timer
decimals, the icon divider and unsupported fill and border effects are
locked. Hover for details. Audio actions are hidden on the bar list.
Switch to CDM Default to edit those settings. Stack Based Bar and Enable
Max Stacks remain available. If Track Aura From is disabled, hover over
it and resolve the conflict before trying again.

Commands are still available. Replace 1 with the current bar number.

  /cdmdebuffs bars           List numbers, sources and limitations
  /cdmdebuffs bar 1 target   Track a debuff on the current enemy
  /cdmdebuffs bar 1 player   Track a buff on yourself
  /cdmdebuffs bar 1 default  Return the bar to CDM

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
2. Select each enabled member separately and use the same Track Aura From
   choice on each. Group settings do not have a source dropdown.
3. Close options and run /cdmdebuffs bars. CDM can renumber bars when
   their order changes. Each member should report shared. CDM keeps
   control until all enabled members support sharing and use the same
   source. Setting one to default returns the entire group to CDM.
   The other members retain their choices. To correct mismatched visibility,
   set Track Aura From to CDM Default on the bar you need to edit, match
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
  the active CDM profile. Close options and run /cdmdebuffs bars outside
  combat to see which bars are shared.
- If group sizes or scales differ, CDM keeps control until they match.
  New displays wait for combat to end. If a display fails to start,
  switch Track Aura From to CDM Default and reselect the shared source.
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
