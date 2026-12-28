if EUI_CLIENT_BLOCKED then return end

local _, S = ...

-- Build the lookup tables once, after SharedDebuffs validates CDM and rank data.
function S.initAuraRules(ns, I, rankOf, secret)
    local function valid(id)
        return not secret(id) and type(id) == "number" and id > 0 and id % 1 == 0
    end
    S.valid = valid
    function S.eligible(bd)
        return bd and bd.enabled and not bd.isGhostBar and bd.key ~= ns.FOCUSKICK_BAR_KEY
            and (bd.barType == "buffs" or bd.barType == "cooldowns" or bd.barType == "utility")
    end

    -- Keep the original five-rank filter isolated
    -- from linked abilities, matching EUI_Nameplates_AuraContainers.
    local exactRanks = rankOf[7386]
    -- Bind once per spell family. A cooldown's linked spells can include other
    -- effects, so only use the reviewed rank list for Any Caster.
    local cooldownByRank = {}
    local function registerCooldown(spell, style, requireTarget, ranks)
        local rule = {spell=spell, style=style, ids={}, requireTarget=requireTarget}
        for _, rank in ipairs(ranks or rankOf[spell] or {spell}) do
            rule.ids[rank] = true
            cooldownByRank[rank] = rule
        end
        return rule
    end
    -- Stack bindings use a different slot from duration. The native timer
    -- still owns personal casts, even when showing stacks from any caster.
    local function stacking(rule)
        rule.myStacks = {spell=rule.spell, ids=rule.ids, stacks=true, owner=true, style=rule.style .. "Mine"}
        rule.allStacks = {spell=rule.spell, ids=rule.ids, stacks=true, style=rule.style .. "All"}
    end
    stacking(registerCooldown(7386, "sunder"))
    registerCooldown(770, "faerieFire", true)
    registerCooldown(8647, "exposeArmor", true)
    registerCooldown(120, "coneOfCold", true)
    registerCooldown(122, "frostNova", true)
    registerCooldown(853, "hammerOfJustice", true)
    registerCooldown(20066, "repentance", true)
    registerCooldown(2878, "turnUndead", true)
    -- Scare Beast is absent from RankData. Use only the three ranks on viewer 200532.
    registerCooldown(1513, "scareBeast", true, {1513, 14326, 14327})
    registerCooldown(20549, "warStomp", true, {20549})
    registerCooldown(1776, "gouge", true)
    registerCooldown(5116, "concussiveShot", true)
    registerCooldown(8056, "frostShock", true)
    registerCooldown(5211, "bash", true)

    registerCooldown(676, "disarm", false, {676})
    registerCooldown(14251, "riposte", true, {14251})

    -- Extended is a separate opt-in for reviewed HideAura entries. Never
    -- interpret an old numeric cooldown choice as permission to add a timer.
    local extendedByRank = {}
    local function extended(viewer, flags, ranks, allowOthers)
        local family = {viewer=viewer, flags=flags, spell=ranks[1], ids={}}
        for _, id in ipairs(ranks) do
            extendedByRank[id], family.ids[id] = family, true
        end
        -- One fixed filter per mode. Switching never edits a live protected slot.
        local function mode(source, owner)
            return {spell=family.spell, ids=family.ids, viewer=viewer, owner=owner,
                style="extended" .. viewer .. source, source=source}
        end
        family.personal = mode("personal", true)
        if allowOthers then
            family.others = mode("others", false)
            family.both = mode("both", nil)
        end
    end
    extended(199582, 5, {6343,8198,8204,8205,11580,11581}, true) -- Thunder Clap
    extended(199585, 5, {12294,21551,21552,21553}, true) -- Mortal Strike
    extended(199188, 5, {11113,13018,13019,13020,13021}, false) -- Blast Wave
    extended(200315, 1, {17364}, false) -- Stormstrike, not its linked strike 410156
    function S.extendedRule(sid)
        if valid(sid) then return extendedByRank[sid] end
    end
    function S.cooldownSpell(sid)
        local rule = valid(sid) and cooldownByRank[sid]
        if rule then return rule.spell end
    end
    function S.cooldownRule(selection)
        if valid(selection) then return cooldownByRank[selection] end
        if secret(selection) or type(selection) ~= "table" then return end
        local family = S.extendedRule(selection.sid)
        local mine, others = selection.personal, selection.others
        if not family or secret(mine) or secret(others) or type(mine) ~= "boolean"
            or type(others) ~= "boolean" or secret(selection.equivalent) or selection.equivalent ~= nil then return end
        if mine and others then return family.both end
        if mine then return family.personal end
        if others then return family.others end
    end

    function S.timerSpell(sid)
        local family = S.extendedRule(sid)
        local spell = family and family.spell or S.cooldownSpell(sid)
        if spell ~= 7386 and spell ~= 770 and spell ~= 8647 then return spell end
    end
    function S.stackRule(cd)
        local rule = S.cooldownRule(S.stackIcons[cd])
        if rule then
            if S.cooldownRule(S.cooldownIcons[cd]) == rule then return rule.allStacks end
            return rule.myStacks
        end
    end

    -- See docs/DEBUFF_INTERACTIONS.md for replacement evidence and trials.
    -- Index configured spells separately from the harmful auras they produce.
    -- In particular, a channel on the player is never an enemy debuff.
    local bySpell = {}
    local function family(spell, auras, allowedRanks)
        local ranks = allowedRanks or rankOf[spell] or {spell}
        local member = {id=auras and auras[1] or spell, ids={}}
        for _, id in ipairs(ranks) do bySpell[id] = member end
        for _, id in ipairs(auras or ranks) do
            member.ids[id], bySpell[id] = true, member
        end
        return member
    end
    local function pair(a, b)
        local ids = {}
        for id in pairs(a.ids) do ids[id] = true end
        for id in pairs(b.ids) do ids[id] = true end
        a.partner, b.partner = b, a
        a.candidates, b.candidates = ids, ids
        a.signature, b.signature = "pair:" .. a.id, "pair:" .. b.id
    end
    pair(family(7386), family(8647))
    pair(family(6343), family(16914, {1278965, 1278968, 1278759}))
    pair(family(116), family(120)) -- Frostbolt / Cone of Cold
    -- Only Hamstring rank 3 matches Piercing Howl's 50% slow.
    pair(family(7373, nil, {7373}), family(12323))
    -- Start from Frost Shock so existing Hamstring choices still mean Piercing Howl.
    local shock = family(8056, nil, {8056,8058,10472,10473})
    local hamstring = bySpell[7373]
    shock.partner, shock.signature = hamstring, "pair:8056"
    shock.candidates = {[7373]=true}
    for id in pairs(shock.ids) do shock.candidates[id] = true end

    -- Overlapping effects use one game-selected slot, never separate name slots.
    local function related(group, sources, candidates)
        for _, ranks in ipairs(sources) do
            local member = family(ranks[1], nil, ranks)
            member.related, member.candidates = group, candidates
            member.signature = group .. ":" .. member.id
            for id in pairs(member.ids) do candidates[id] = true end
        end
    end
    related("disarms", {{676}, {14251}}, {
        [409495]=true, [1265054]=true, [1265055]=true, [1265056]=true,
        [1265057]=true, [1265058]=true,
    })
    related("stuns", {{853,5588,5589,10308}, {408,8643}, {5211,6798,8983}, {12809}, {20549}}, {})

    -- Forced targeting is a shared display only. Mocking Blow has five ranks.
    related("taunts", {{355}, {6795}, {694,7400,7402,20559,20560}, {1161}, {5209}}, {})

    function S.pairMember(sid)
        return valid(sid) and bySpell[sid] or nil
    end
    function S.equivalent(sid)
        local member = S.pairMember(sid)
        return member and member.partner and member.partner.id or nil
    end
    function S.pairConflict(sid, other, grouped)
        local member = S.pairMember(sid)
        if not member or not valid(other) then return false end
        -- Both pairs can claim Hamstring. Keep the original Howl slot first.
        if grouped and member == shock and other == 12323 then return true end
        if not member.partner then return member.candidates[other] and not member.ids[other] end
        -- An ordinary lower-rank Hamstring slot still covers rank 3.
        local ranks = rankOf[member.partner.id]
        return bySpell[other] == member.partner or (ranks ~= nil and rankOf[other] == ranks)
    end
    function S.equivalentHint(sid, compact)
        local member = S.pairMember(sid)
        if member and member.related then
            local names = member.related == "disarms"
                and "Disarm, Riposte, Chimera Shot - Scorpid and Mine!"
                or member.related == "taunts"
                and "Taunt, Growl, Mocking Blow, Challenging Shout and Challenging Roar"
                or "Hammer of Justice, Kidney Shot, Bash, Concussion Blow and War Stomp"
            return "Tracks " .. names .. ". Effects can overlap. The game picks one timer, which may end before the others."
        end
        local id = S.equivalent(sid)
        local partner = id and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
        if not secret(partner) and type(partner) == "string" and partner ~= "" then
            return (compact and "Also tracks " or "Any Caster + Equivalents (Beta) also tracks ") .. partner .. " on your enemy."
        end
    end

    -- EUI_CDM_ForeverLinkedAura handles these harmful effects on the player.
    -- The normal player buff filter cannot reproduce their timers.
    -- Arcane Blast uses the cast ID for recast bars and the aura ID on older viewers.
    -- CDM supplies the actual time left,
    -- including recasts where the reported duration is only the remainder.
    local nativeTimers = {[12328]=30, [1329555]=8, [400573]=18, [400574]=18}
    function S.nativeTimerLength(info, display)
        return nativeTimers[display] or (info and (
            (valid(info.spellID) and nativeTimers[info.spellID]) or
            (valid(info.overrideSpellID) and nativeTimers[info.overrideSpellID])))
    end
    function S.needsNativeTimer(info, display)
        return not not S.nativeTimerLength(info, display)
    end

    -- An inactive personal buff can have no placeholder. Use the same viewer
    -- membership and routing as CDM. Display order can retain removed IDs.
    local function viewerPartner(rule, key)
        local pool = BuffIconCooldownViewer and BuffIconCooldownViewer.itemFramePool
        if not (pool and pool.EnumerateActive and I.IsFrameIncluded and I.CategorizeFrame) then return end
        for frame in pool:EnumerateActive() do
            local cd = frame.cooldownID
            if valid(cd) and cd ~= rule.cd then
                local included = I.IsFrameIncluded(frame)
                if not secret(included) and included then
                    local route, display, base = I.CategorizeFrame(frame, "buffs")
                    local other = S.entries[cd]
                    local grouped = other and other.equivalent
                    if not secret(route) and route == key
                        and (S.pairConflict(rule.sid, display, grouped) or S.pairConflict(rule.sid, base, grouped)) then
                        return true
                    end
                end
            end
        end
    end

    -- A separate icon on this row takes precedence over inferred coverage.
    -- Check public configuration as well as the current set of viewer frames.
    function S.iconPair(rule, key, sd)
        if not rule or not rule.equivalent then return end
        local member = bySpell[rule.sid]
        rule.conflict = nil
        if sd and sd.assignedSpells then
            for _, id in ipairs(sd.assignedSpells) do
                local other = valid(id) and S.custom[id]
                if S.pairConflict(rule.sid, id, other and other.equivalent) then rule.conflict = true; return end
            end
        end
        local icons = ns.cdmBarIcons[key]
        if icons then
            for _, icon in ipairs(icons) do
                local cd = icon.cooldownID
                if valid(cd) and cd ~= rule.cd then
                    local fc = ns._ecmeFC[icon]
                    local id = icon._phSpellID
                    if not valid(id) then id = fc and fc.spellID end
                    if not valid(id) then
                        local info = S.info(cd)
                        id = info and info.spellID
                    end
                    local other = S.entries[cd]
                    if S.pairConflict(rule.sid, id, other and other.equivalent) then rule.conflict = true; return end
                end
            end
        end
        if key == "buffs" and viewerPartner(rule, key) then rule.conflict = true; return end
        return member
    end

    -- Separate display candidates from the spell's identity. Explicit spell
    -- glows, placeholder ownership and picker matching must stay on one family.
    function S.iconFilters(owner, member, sid, display, info)
        owner.member = member
        if member then
            owner.ids, owner.sig = member.ids, "own:" .. member.id
            owner.candidates, owner.candidateSig = member.candidates, member.signature
        else
            owner.ids, owner.sig = S.filters(sid, display, info)
            owner.candidates, owner.candidateSig = owner.ids, owner.sig
        end
    end

    -- Compare two known public IDs using CDM's localized name and icon key.
    -- Either ID can be missing from the enumerated ranks at first placement.
    function S.sameRankFamily(a, b)
        if a == b then return true end
        local aRanks, bRanks = rankOf[a], rankOf[b]
        if aRanks and bRanks then return aRanks == bRanks end
        -- Apply the strict family's membership to inferred picker and slot matches.
        if exactRanks and (aRanks == exactRanks or bRanks == exactRanks) then return false end
        if ns.CDMRankName then
            local key = ns.CDMRankName(a)
            return key and key == ns.CDMRankName(b)
        end
        local family = ns.CDMRankFamily and ns.CDMRankFamily(a)
        return family and family.forms and family.forms[b]
    end

    -- One classification for the picker and personal icons on a shared row.
    -- An unknown unit leaves the picker free to offer both choices.
    function S.unitOf(info, sid)
        -- A raid-wide buff also lands on the caster. CDM can mark it as
        -- non-self even though the icon should follow the player's copy.
        local ranks = rankOf[sid]
        if ranks and ranks.raidBuff then return "player" end
        if info and not secret(info.selfAura) and type(info.selfAura) == "boolean" then
            return info.selfAura and "player" or "target"
        end
        if ranks and ranks.enemy then return "target" end
        if C_Spell.IsSpellHarmful then
            local harmful = C_Spell.IsSpellHarmful(sid)
            if not secret(harmful) and harmful then return "target" end
        end
    end

    -- A personal target group can only follow harmful auras on enemies.
    -- Leave friendly-target spells (including dual-purpose spells) with CDM.
    -- Known target ranks already describe the debuff, even for AoE casts.
    function S.personalUnit(info, sid)
        local unit = S.unitOf(info, sid) or "player"
        if unit == "target" and not (rankOf[sid] and rankOf[sid].enemy) and C_Spell.IsSpellHelpful then
            local helpful = C_Spell.IsSpellHelpful(sid)
            if not secret(helpful) and helpful then return nil end
        end
        return unit
    end

    function S.info(cd)
        local get = C_CooldownViewer and C_CooldownViewer.GetCooldownViewerCooldownInfo
        if get and valid(cd) then
            local ok, info = pcall(get, cd)
            if ok and type(info) == "table" and not secret(info) then return info end
        end
    end

    local function cooldownBar(key)
        if secret(key) or type(key) ~= "string" then return false end
        local bd = ns.barDataByKey[key]
        return S.eligible(bd) and (bd.barType == "cooldowns" or bd.barType == "utility")
    end

    local function plainSlot(data, sid)
        -- CDM treats unmarked legacy hosted buffs as the plain slot.
        if data.hostedBuffSpellIDs and data.hostedBuffSpellIDs[sid]
            and not (ns.ListHasHostedMarker and data.assignedSpells
                and ns.ListHasHostedMarker(data.assignedSpells, sid)) then return false, "hosted" end
        if data.customSpellIDs and data.customSpellIDs[sid] then return false, "custom" end
        if data.customSpellGroups and data.customSpellGroups[sid] then return false, "group" end
        if (data.customSpellDurations and data.customSpellDurations[sid])
            or (data.spellDurations and (data.spellDurations[sid] or 0) > 0) then return false, "duration" end
        return true
    end
    local function plainCooldown(sid, key, display, base)
        local ok, data = pcall(ns.GetBarSpellData, key)
        if not ok or secret(data) or type(data) ~= "table" then return false, "barData" end
        local allowed, why = plainSlot(data, sid)
        if allowed and display and display ~= sid then allowed, why = plainSlot(data, display) end
        if allowed and base and base ~= sid and base ~= display then return plainSlot(data, base) end
        return allowed, why
    end
    S.plainCooldown = plainCooldown
    local function targetProblem(info)
        if secret(info.hasAura) or info.hasAura ~= true then return "aura" end
        if secret(info.selfAura) then return "target" end
        if info.selfAura ~= false then return info.selfAura == true and "selfAura" or "target" end
    end
    function S.extendedEligible(cd, sid, key, display)
        local family = S.extendedRule(sid)
        if not family or not valid(cd) or cd ~= family.viewer or not cooldownBar(key) then return false end
        if secret(display) or (display ~= nil and S.extendedRule(display) ~= family) then return false end
        local info = S.info(cd)
        if not info then return false, "metadata" end
        if S.extendedRule(info.spellID) ~= family then return false, "mismatch" end
        if secret(info.category) or info.category ~= 0 then return false, "category" end
        local why = targetProblem(info)
        if why then return false, why end
        if secret(info.flags) or info.flags ~= family.flags then return false, "flags" end
        local hide = Enum and Enum.CooldownSetSpellFlags and Enum.CooldownSetSpellFlags.HideAura
        if not valid(hide) or not bit or not bit.band or bit.band(info.flags, hide) == 0 then return false, "flags" end
        local override, tip = info.overrideSpellID, info.overrideTooltipSpellID
        if secret(override) or secret(tip) or (override ~= nil and S.extendedRule(override) ~= family)
            or (tip ~= nil and S.extendedRule(tip) ~= family) then return false, "mismatch" end
        return plainCooldown(sid, key, display, info.spellID)
    end
    function S.cooldownIconEligible(cd, sid, key)
        local rule = valid(sid) and cooldownByRank[sid]
        if not valid(cd) or not rule or not cooldownBar(key) then return false end
        local info = S.info(cd)
        if not info then return false, "metadata" end
        if S.cooldownSpell(info.spellID) ~= rule.spell then return false, "mismatch" end
        -- Offline predictions cannot establish live aura metadata. Keep the
        -- observed Sunder and Disarm behavior on clients with incomplete data.
        if rule.requireTarget then
            local why = targetProblem(info)
            if why then return false, why end
            local category = info.category
            if secret(category) or (category ~= nil and category ~= 0 and category ~= 1) then return false, "category" end
        end
        local flags = info.flags
        if secret(flags) then return false, "flags" end
        if flags ~= nil and flags ~= 0 then
            local hideAura = Enum and Enum.CooldownSetSpellFlags and Enum.CooldownSetSpellFlags.HideAura
            if not valid(flags) or not valid(hideAura) or not bit or not bit.band then return false, "flags" end
            if bit.band(flags, hideAura) ~= 0 then return false, "hideAura" end
        end
        return plainCooldown(sid, key)
    end

    -- Combine public CDM data and the generated ranks. Only expand IDs
    -- supplied directly by the viewer, never a chain of inferred links.
    local function expand(ids, id)
        if ns.CdmAddAuraID then ns.CdmAddAuraID(ids, id) end
        local ranks = rankOf[id]
        local family = ns.CDMRankFamily and ns.CDMRankFamily(id)
        if family and family.forms then
            -- Two effects can share a name and icon. Preserve explicit viewer
            -- links, but do not infer a link between distinct known effects.
            for rank in pairs(family.forms) do
                if valid(rank) and (not ranks or not rankOf[rank] or rankOf[rank] == ranks) then
                    ids[rank] = true
                end
            end
        end
        if ranks and ranks ~= exactRanks then
            for _, rank in ipairs(ranks) do ids[rank] = true end
        end
    end

    local function viewerIDs(info, add)
        if not info then return end
        add(info.spellID)
        add(info.overrideSpellID)
        add(info.overrideTooltipSpellID)
        local linked = info.linkedSpellIDs
        if not secret(linked) and type(linked) == "table" then
            for i = 1, #linked do add(linked[i]) end
        end
    end

    function S.filters(sid, display, info, canonical, claimed)
        local ids = {}
        -- Only the selected spell can constrain the filter. A secondary
        -- link from a different entry must never replace the selection.
        local ranks = valid(sid) and rankOf[sid]
        if ranks and ranks == exactRanks then
            for _, rank in ipairs(ranks) do ids[rank] = true end
            return ids, table.concat(ranks, ",")
        end
        local seeds = {}
        local function add(id)
            if valid(id) and not ids[id] then
                ids[id] = true
                seeds[#seeds+1] = id
            end
        end
        add(sid)
        add(display)
        if claimed then
            -- Tracking Bars share a viewer entry across variants. Match CDM's
            -- explicit links and base/override IDs without claiming a neighbour's
            -- configured spell or deriving another rank family from a link.
            local extra = {}
            local function link(id)
                if not valid(id) or claimed[id] then return end
                extra[id] = true
                if ns.CdmAddAuraID then ns.CdmAddAuraID(extra, id) end
            end
            link(canonical)
            viewerIDs(info, link)
            for id in pairs(extra) do
                if not claimed[id] then ids[id] = true end
            end
        else
            viewerIDs(info, add)
        end
        for _, id in ipairs(seeds) do expand(ids, id) end
        local sorted = {}
        for id in pairs(ids) do sorted[#sorted + 1] = id end
        table.sort(sorted)
        assert(#sorted > 0, "No aura IDs")
        return ids, table.concat(sorted, ",")
    end

    -- A custom tag alone can outlive its slot. Check the current assignment
    -- before offering a choice and again when saving it.
    function S.isCustomAura(data, sid)
        if not (data and data.customSpellIDs and data.customSpellIDs[sid] and data.assignedSpells)
            or (data.spellDurations and (data.spellDurations[sid] or 0) > 0) then return end
        for _, id in ipairs(data.assignedSpells) do
            if id == sid then return true end
        end
    end

    return valid, cooldownBar
end
